"""vila_kit.py — geometry kit for the NOITE SEM NATAL village houses (Blender 4.0, bpy + mathutils). Story: NOITE-VILA.

Kit accumulates faces per PART (one part = one Roblox MeshPart = one material/texture) with UVs:
  uv="tile"          world projection in the face's own (rotated) frame / tile size of the part's texture (seamless repeat)
  uv=(u0, v0, u1, v1) the face's local 0..1 coords squeezed into an atlas region (vila_decor.png)
Winding is built outward by construction (no recalc: Roblox culls back faces). Two-sided panes use quad2.
Collision boxes are kept apart (Kit.col) and also emitted as Collision_* parts (untextured boxes).
1 unit = 1 stud. Blender (x, y, z) -> Roblox (x, z, -y). House front = +Y Blender = -Z Roblox (LookVector).
"""
import math, random
import bpy
from mathutils import Vector, Matrix

C_RB = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))     # Blender -> Roblox basis


def rb(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def rb_cframe(c, R):
    Rr = C_RB @ R @ C_RB.transposed()
    return rb(c) + [round(Rr[i][j], 5) for i in range(3) for j in range(3)]


def P(eixo, u, n, z):
    return Vector((u, n, z)) if eixo == "x" else Vector((n, u, z))


def S(eixo, su, sn, sz):
    return (su, sn, sz) if eixo == "x" else (sn, su, sz)


def newell(pts):
    n = Vector()
    for i, a in enumerate(pts):
        b = pts[(i + 1) % len(pts)]
        n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
    return n.normalized()


class Kit:
    def __init__(s, seed, tex_of, tile):
        s.p, s.col, s.pivo = {}, [], {}
        s.r = random.Random(seed)
        s.tex_of, s.tile = tex_of, tile          # tex_of(part) -> texture key or None; tile[key] = studs per repeat

    def _P(s, part):
        return s.p.setdefault(part, ([], [], []))

    def face(s, part, pts, uvs):
        V, F, U = s._P(part); i0 = len(V)
        V.extend(tuple(p) for p in pts); F.append(tuple(range(i0, i0 + len(pts)))); U.append([tuple(u) for u in uvs])

    def quad2(s, part, pts, uvs):
        s.face(part, pts, uvs); s.face(part, pts[::-1], uvs[::-1])

    def _ts(s, part):
        k = s.tex_of(part); return s.tile.get(k, 1.0) if k else 1.0

    # ---------------------------------------------------------------- box
    def box(s, part, c, size, rot=None, uv="tile", caps=True, coll=None, uvswap=False):
        c = Vector(c); R = rot.to_3x3() if rot is not None else Matrix.Identity(3); h = [x / 2 for x in size]
        ts = s._ts(part)
        for k in range(3):
            a, b = (k + 1) % 3, (k + 2) % 3
            if k == 2 and not caps: continue
            U, Vv = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[k]
            if uvswap: U, Vv = Vv, U
            for sg in (-1, 1):
                corners = []
                for (sa, sb) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    l = [0, 0, 0]; l[k] = sg * h[k]; l[a] = sa * h[a]; l[b] = sb * h[b]; corners.append(l)
                if sg < 0: corners = corners[::-1]
                pts = [c + R @ Vector(l) for l in corners]
                if uv == "tile":
                    eu, ev = R @ Vector([1 if i == U else 0 for i in range(3)]), R @ Vector([1 if i == Vv else 0 for i in range(3)])
                    uvs = [(p.dot(eu) / ts, p.dot(ev) / ts) for p in pts]
                elif uv is None:
                    uvs = [(0.5, 0.5)] * 4
                else:
                    u0, v0, u1, v1 = uv
                    fu = -1 if (k == 1 and sg > 0) or (k == 0 and sg < 0) else 1     # read left-to-right from outside
                    uvs = [(u0 + (fu * l[U] / size[U] + 0.5) * (u1 - u0), v0 + (l[Vv] / size[Vv] + 0.5) * (v1 - v0)) for l in corners]
                s.face(part, pts, uvs)
        if coll: s.colbox(coll, c, size, R)

    def colbox(s, part, c, size, R=None, nome=None):
        R = R if R is not None else Matrix.Identity(3)
        s.col.append({"parte": part, "nome": nome or part, "c": Vector(c), "size": tuple(size), "R": R.copy()})
        s.box(part, c, size, R, uv=None)

    # ---------------------------------------------------------------- prism from a polygon (roof panels, gables)
    def placa(s, part, pts, esp, up=Vector((0, 0, 1)), uv="tile", uaxis=None):
        pts = [Vector(p) for p in pts]
        n = newell(pts)
        if n.dot(up) < 0: pts = pts[::-1]; n = -n
        U = (uaxis or (pts[1] - pts[0])).normalized(); U = (U - n * U.dot(n)).normalized(); Vv = n.cross(U)
        ts = s._ts(part); off = n * esp
        f = (lambda p: (p.dot(U) / ts, p.dot(Vv) / ts)) if uv == "tile" else (lambda p: (0.5, 0.5))
        top = [p + off for p in pts]
        s.face(part, top, [f(p) for p in top]); s.face(part, pts[::-1], [f(p) for p in pts[::-1]])
        m = len(pts)
        for i in range(m):
            a, b = pts[i], pts[(i + 1) % m]
            if (b - a).length < 1e-6: continue
            e = (b - a).normalized(); L = (b - a).length
            q = [a, b, b + off, a + off]
            s.face(part, q, [(0, 0), (L / ts, 0), (L / ts, esp / ts), (0, esp / ts)] if uv == "tile" else [(0.5, 0.5)] * 4)
        return n

    # ---------------------------------------------------------------- tubes / cones
    def tubo(s, part, path, raio, lados=6, uv=(0, 0, 1, 1), caps=True, fechado=False, up=Vector((0, 0, 1)), jit=0.0):
        path = [Vector(p) for p in path]; n = len(path)
        rings = []
        for i, p in enumerate(path):
            if fechado:
                t = (path[(i + 1) % n] - path[(i - 1) % n]).normalized()
            else:
                t = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
            ref = up if abs(t.dot(up)) < 0.95 else Vector((1, 0, 0))
            n1 = t.cross(ref).normalized(); n2 = t.cross(n1)
            r = raio(i / max(n - 1, 1)) if callable(raio) else raio
            ring = []
            for j in range(lados):
                a = 2 * math.pi * j / lados; rr = r * (1 + jit * (s.r.random() - 0.5) * 2)
                ring.append(p + rr * (math.cos(a) * n1 + math.sin(a) * n2))
            rings.append(ring)
        u0, v0, u1, v1 = uv
        segs = n if fechado else n - 1
        for i in range(segs):
            i1 = (i + 1) % n
            for j in range(lados):
                j1 = (j + 1) % lados
                q = [rings[i][j], rings[i][j1], rings[i1][j1], rings[i1][j]]
                uu = [(u0 + (u1 - u0) * j / lados, v0 + (v1 - v0) * i / segs), (u0 + (u1 - u0) * (j + 1) / lados, v0 + (v1 - v0) * i / segs),
                      (u0 + (u1 - u0) * (j + 1) / lados, v0 + (v1 - v0) * (i + 1) / segs), (u0 + (u1 - u0) * j / lados, v0 + (v1 - v0) * (i + 1) / segs)]
                if (rings[i1][j] - rings[i][j]).length < 1e-7 and (rings[i1][j1] - rings[i][j1]).length < 1e-7: continue
                s.face(part, q, uu)
        if caps and not fechado:
            cu = ((u0 + u1) / 2, (v0 + v1) / 2)
            if raio(0) if callable(raio) else raio: s.face(part, rings[0][::-1], [cu] * lados)
            if (raio(1) if callable(raio) else raio) > 1e-6: s.face(part, rings[-1], [cu] * lados)

    def cone(s, part, base, tip, r, lados=4, uv=(0, 0, 1, 1), cap=False):
        base, tip = Vector(base), Vector(tip); t = (tip - base).normalized()
        ref = Vector((0, 0, 1)) if abs(t.z) < 0.95 else Vector((1, 0, 0))
        n1 = t.cross(ref).normalized(); n2 = t.cross(n1); ph = s.r.random() * 6.28
        ring = [base + r * (math.cos(ph + 2 * math.pi * j / lados) * n1 + math.sin(ph + 2 * math.pi * j / lados) * n2) for j in range(lados)]
        u0, v0, u1, v1 = uv
        for j in range(lados):
            j1 = (j + 1) % lados
            s.face(part, [ring[j], ring[j1], tip], [(u0 + (u1 - u0) * j / lados, v1), (u0 + (u1 - u0) * (j + 1) / lados, v1), ((u0 + u1) / 2, v0)])
        if cap: s.face(part, ring[::-1], [((u0 + u1) / 2, (v0 + v1) / 2)] * lados)

    # ---------------------------------------------------------------- walls with holes
    def parede(s, part, eixo, fixo, u0, u1, z0, z1, t, buracos, coll=None, collnome=None):
        buracos = [tuple(b) for b in buracos]
        cuts = sorted({u0, u1} | {min(max(x, u0), u1) for b in buracos for x in b[:2]})
        strips = []
        for p, q in zip(cuts, cuts[1:]):
            if q - p < 1e-6: continue
            hs = sorted((bb[2], bb[3]) for bb in buracos if bb[0] <= p + 1e-6 and bb[1] >= q - 1e-6)
            z, segs = z0, []
            for za, zb in hs:
                if za > z + 1e-6: segs.append((z, min(za, z1)))
                z = max(z, zb)
            if z < z1 - 1e-6: segs.append((z, z1))
            if strips and strips[-1][2] == segs and abs(strips[-1][1] - p) < 1e-6: strips[-1][1] = q
            else: strips.append([p, q, segs])
        for p, q, segs in strips:
            for a, b in segs:
                s.box(part, P(eixo, (p + q) / 2, fixo, (a + b) / 2), S(eixo, q - p, t, b - a))
        if coll:   # collision: same wall, only the holes that reach the floor (doors)
            portas = [b[:4] for b in buracos if len(b) > 4 and b[4]]   # 5th item True = walkable opening (door)
            cuts2 = sorted({u0, u1} | {min(max(x, u0), u1) for b in portas for x in b[:2]})
            for p, q in zip(cuts2, cuts2[1:]):
                hs = [(za, zb) for a, b, za, zb in portas if a <= p + 1e-6 and b >= q - 1e-6]
                z, segs = z0, []
                for za, zb in sorted(hs):
                    if za > z + 1e-6: segs.append((z, za))
                    z = max(z, zb)
                if z < z1 - 1e-6: segs.append((z, z1))
                for a, b in segs:
                    s.colbox(coll, P(eixo, (p + q) / 2, fixo, (a + b) / 2), S(eixo, q - p, t, b - a), nome=collnome)

    # ---------------------------------------------------------------- export to Blender objects
    def objetos(s, mats):
        out = {}
        for part, (V, F, U) in s.p.items():
            if not F: continue
            me = bpy.data.meshes.new(part); piv = s.pivo.get(part, Vector())
            me.from_pydata([tuple(Vector(v) - piv) for v in V], [], F)
            uvl = me.uv_layers.new(name="UVMap")
            for poly, uvs in zip(me.polygons, U):
                for li, uv in zip(poly.loop_indices, uvs): uvl.data[li].uv = uv
            for poly in me.polygons: poly.use_smooth = True
            me.use_auto_smooth = True; me.auto_smooth_angle = math.radians(50)
            me.validate(); me.update()
            o = bpy.data.objects.new(part, me); o.location = piv; bpy.context.scene.collection.objects.link(o)
            me.materials.append(mats(part)); out[part] = o
        return out
