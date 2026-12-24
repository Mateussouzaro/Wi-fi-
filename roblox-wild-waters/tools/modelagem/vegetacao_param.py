"""vegetacao_param.py — Emerald River environment assets (Story: WILD-AMBIENTE). Blender 4.0, headless:

  blender -b --factory-startup -P tools/modelagem/vegetacao_param.py -- [--sem-render]

Builds (1 Blender unit = 1 stud, +Z up, origin = the point that sits ON the ground / water surface):
  veg_arvores  Abeto1-3 (spruce; 3 = tall, bare-trunk pine form), Betula1-2 (birch; 2 = twin trunk), Amieiro1-3 (alder)
               trunk = bark tube (CC0 bark photo strip), crown = drooping needle sprays / leaf-cluster cards whose
               silhouette is cut in the geometry (opaque atlas, see vegetacao_texturas.py), custom normals pointing out
               of the crown (volumetric shading), every tree <= 3000 tris.
  veg_rochas   Pedra1-5 (river rocks/boulders) + Falesia1-2 (cliff chunks): noise-displaced high poly -> decimated low
               poly, colour (rock + Moss002 on top + AO of the high poly) baked selected-to-active.
  veg_margem   Grama1-2 (tufts), Junco1 (reeds + cattails), Samambaia1-2 (ferns), Ninfeia1-2 (lily pads, 1 with flower),
               Tronco1 (fallen log, bark + moss baked).
Writes assets/exportado/veg_*.glb (JPEG textures inside), texturas/veg_*.png (+ tinted *_b twins for runtime variety),
vegetacao_info.json, src/ServerStorage/Modules/VegetacaoCatalogo.luau (sizes/centres/tris in Roblox axes), and the
Cycles contact sheet production/qa/evidence/wild-vegetacao-assets.png.
"""
import bpy, bmesh, math, os, sys, json, random
from mathutils import Vector, Matrix, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import wild_comum as W
import vegetacao_texturas as VT
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
EXP = os.path.join(ROOT, "assets", "exportado")
TEX = os.path.join(EXP, "texturas")
EVID = os.path.abspath(os.path.join(ROOT, "..", "production", "qa", "evidence"))
TMP = os.path.join(EXP, "_previews_vegetacao")
SEM_RENDER = "--sem-render" in sys.argv
MAX_TRIS_ARVORE = 3000
for d in (TEX, TMP): os.makedirs(d, exist_ok=True)


# ------------------------------------------------------------------ mesh accumulator (UVMap + custom normals) -------
class Msh:
    def __init__(s): s.v, s.n, s.f, s.uv = [], [], [], []

    def vert(s, p, n=None):
        s.v.append(tuple(p)); s.n.append(tuple(Vector(n).normalized()) if n is not None else None); return len(s.v) - 1

    def face(s, idx, uv):
        s.f.append(tuple(idx)); s.uv.append([tuple(u) for u in uv])

    def quad2(s, P, UV, n_top, n_bot):
        """Double-sided quad/tri (DoubleSided is off on uploaded MeshParts): own verts per side, no merging."""
        a = [s.vert(p, n_top) for p in P]; s.face(a, UV)
        b = [s.vert(p, n_bot) for p in P]; s.face(b[::-1], UV[::-1])

    def tube(s, path, radii, sides, uvbox, v0=None, v1=None, cap=False):
        u0, bv0, u1, bv1 = uvbox
        v0 = bv0 if v0 is None else v0; v1 = bv1 if v1 is None else v1
        L = [0.0]
        for k in range(1, len(path)): L.append(L[-1] + (Vector(path[k]) - Vector(path[k - 1])).length)
        rings = []
        for k, p in enumerate(path):
            p = Vector(p); t = (Vector(path[min(k + 1, len(path) - 1)]) - Vector(path[max(k - 1, 0)])).normalized()
            ref = Vector((0, 0, 1)) if abs(t.z) < 0.95 else Vector((1, 0, 0))
            a = t.cross(ref).normalized(); b = t.cross(a)
            ring = []
            for j in range(sides + 1):
                ang = 2 * math.pi * j / sides; d = math.cos(ang) * a + math.sin(ang) * b
                ring.append((s.vert(p + radii[k] * d), (u0 + (u1 - u0) * j / sides, v0 + (v1 - v0) * L[k] / max(L[-1], 1e-6))))
            rings.append(ring)
        for k in range(len(rings) - 1):
            for j in range(sides):
                A, B, C, D = rings[k][j], rings[k][j + 1], rings[k + 1][j + 1], rings[k + 1][j]
                s.face((A[0], B[0], C[0], D[0]), (A[1], B[1], C[1], D[1]))
        if cap:
            c = s.vert(Vector(path[-1]) + (Vector(path[-1]) - Vector(path[-2])).normalized() * radii[-1] * 0.6)
            for j in range(sides):
                s.face((rings[-1][j][0], rings[-1][j + 1][0], c), (rings[-1][j][1], rings[-1][j + 1][1], ((u0 + u1) / 2, v1)))

    def build(s, name, mat):
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f); me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly, uvs in zip(me.polygons, s.uv):
            for li, uv in zip(poly.loop_indices, uvs): uvl.data[li].uv = uv
        for p in me.polygons: p.use_smooth = True
        me.use_auto_smooth = True; me.auto_smooth_angle = math.pi
        me.normals_split_custom_set([Vector(s.n[l.vertex_index]) if s.n[l.vertex_index] else me.vertices[l.vertex_index].normal.copy() for l in me.loops])
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        me.materials.append(mat)
        return o


def mat_img(name, path_or_img, rough=0.88):
    img = path_or_img if isinstance(path_or_img, bpy.types.Image) else bpy.data.images.load(path_or_img)
    m = W.final_mat(name, img, rough=rough, spec=0.3)
    return m


def tri_count(o): return W.tris(o)


# ------------------------------------------------------------------ trees ------------------------------------------
def trunk_path(r, H, n, lean=(0, 0), wob=0.35, base=(0, 0, 0)):
    P = []
    for k in range(n + 1):
        t = k / n
        P.append(Vector((base[0] + lean[0] * t * t * H + wob * math.sin(t * 7 + r.random()) * t,
                         base[1] + lean[1] * t * t * H + wob * math.cos(t * 5 + r.random()) * t, base[2] + t * H)))
    P[0].z -= 0.8   # root under the ground
    return P


def trunk_radii(n, r0, flare=1.4, tip=0.06):
    return [(r0 * (1 - k / n) ** 0.85 + tip) * (1 + (flare - 1) * max(0, 1 - k / n * 6) ** 2) for k in range(n + 1)]


def point_on(P, t):
    f = t * (len(P) - 1); k = min(int(f), len(P) - 2); return P[k].lerp(P[k + 1], f - k)


def abeto(seed, H, r0, bare, whorls, Lmax, droop, nome):
    r = random.Random(seed); m = Msh()
    P = trunk_path(r, H, 10, (r.uniform(-0.01, 0.01), r.uniform(-0.01, 0.01)), 0.25)
    m.tube(P, trunk_radii(10, r0), 7, VT.BARK_UV)
    S = 3
    for i in range(whorls):
        g = i / (whorls - 1)
        t = bare + (0.985 - bare) * g ** 0.92
        o = point_on(P, t)
        frac = 1 - g                                                     # 1 = bottom of the crown
        L = Lmax * (0.1 + 0.9 * frac ** 0.8) * r.uniform(0.85, 1.12) + 0.8
        k = 4 + round(3 * frac ** 0.7)
        a0 = r.uniform(0, 2 * math.pi)
        for j in range(k):
            a = a0 + 2 * math.pi * j / k + r.uniform(-0.35, 0.35)
            out = Vector((math.cos(a), math.sin(a), 0)); side = Vector((-math.sin(a), math.cos(a), 0))
            dr = droop * (0.4 + 0.9 * frac) * r.uniform(0.8, 1.2); up0 = 0.32 - 0.25 * frac
            Wd = L * 0.95
            row = min(3, int(frac * 3.0 + r.random() * 0.9)); col = r.randrange(3)
            u0, v0, u1, v1 = VT.TILE(col, row)
            rows = []
            for q in range(S + 1):
                tt = q / S
                c = o + out * (L * tt + 0.3) + Vector((0, 0, L * (up0 * tt - dr * tt * tt)))
                hw = 0.45 * (1 - 0.6 * tt)
                crease = Vector((0, 0, Wd * hw * 0.22))
                rows.append((c - side * Wd * hw, c + crease, c + side * Wd * hw, tt, hw))
            nt = (out * 0.55 + Vector((0, 0, 0.85))); nb = (out * 0.8 + Vector((0, 0, -0.25)))
            for q in range(S):
                (l0, c0, r0_, t0, h0), (l1, c1, r1, t1, h1) = rows[q], rows[q + 1]
                U = lambda uu, tt: (u0 + (u1 - u0) * uu, v0 + (v1 - v0) * tt)
                m.quad2((l0, c0, c1, l1), (U(0.5 - h0, t0), U(0.5, t0), U(0.5, t1), U(0.5 - h1, t1)), nt, nb)
                m.quad2((c0, r0_, r1, c1), (U(0.5, t0), U(0.5 + h0, t0), U(0.5 + h1, t1), U(0.5, t1)), nt, nb)
    # leader: two crossed narrow sprays pointing up
    top = P[-1]; u0, v0, u1, v1 = VT.TILE(0, 1)
    for a in (0, math.pi / 2):
        sd = Vector((math.cos(a), math.sin(a), 0)) * 0.9
        b = top - Vector((0, 0, 2.0)); e = top + Vector((0, 0, 0.6))
        m.quad2((b - sd, b + sd, e + sd * 0.15, e - sd * 0.15), ((u0, v0), (u1, v0), (u1, v1), (u0, v1)), Vector((0, 0, 1)) + Vector((math.sin(a), -math.cos(a), 0)), Vector((0, 0, 1)) - Vector((math.sin(a), -math.cos(a), 0)))
    return m, {"especie": "abeto", "raioTronco": r0 * 1.15, "alturaTronco": H * max(bare, 0.35)}


def card_cluster(m, r, c, R, crown_c, row_of, ncards=2, spikes=10):
    for k in range(ncards):
        nrm = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1) + 0.6)).normalized()
        ref = Vector((0, 0, 1)) if abs(nrm.z) < 0.9 else Vector((1, 0, 0))
        a = nrm.cross(ref).normalized(); b = nrm.cross(a)
        out = (c - crown_c); out = (out.normalized() if out.length > 1e-3 else Vector((0, 0, 1)))
        nv = (out * 0.75 + Vector((0, 0, 0.45))).normalized()
        row = row_of(c); col = r.randrange(3)
        u0, v0, u1, v1 = VT.TILE(col, row); uc, vc, hu, hv = (u0 + u1) / 2, (v0 + v1) / 2, (u1 - u0) / 2, (v1 - v0) / 2
        rot = r.uniform(0, 2 * math.pi)
        rim = []
        for i in range(spikes):
            ang = 2 * math.pi * i / spikes + r.uniform(-0.2, 0.2); rad = R * (1.0 if i % 2 == 0 else 0.6) * r.uniform(0.85, 1.0)
            p = c + (math.cos(ang) * a + math.sin(ang) * b) * rad + nrm * r.uniform(-0.25, 0.25) * R
            rim.append((p, (uc + hu * 0.94 * rad / R * math.cos(ang + rot), vc + hv * 0.94 * rad / R * math.sin(ang + rot))))
        for side in (1, -1):
            n_ = nv if side > 0 else (nv * 0.7 - nrm * 0.0).normalized()
            ci = m.vert(c + nrm * 0.15 * R * side * 0, n_)
            R_ = [m.vert(p, n_) for p, _ in rim]
            for i in range(spikes):
                i1 = (i + 1) % spikes
                if side > 0: m.face((ci, R_[i], R_[i1]), ((uc, vc), rim[i][1], rim[i1][1]))
                else: m.face((ci, R_[i1], R_[i]), ((uc, vc), rim[i1][1], rim[i][1]))


def folhosa(seed, especie, H, r0, nclusters, Rc, crown, twin=False, fork=False):
    """Birch / alder. crown = (z centre fraction, horizontal radius, vertical radius)."""
    r = random.Random(seed); m = Msh()
    lean = (r.uniform(-0.04, 0.04), r.uniform(-0.04, 0.04))
    trunks = []
    if twin:
        for sx in (-1, 1):
            trunks.append(trunk_path(r, H * r.uniform(0.92, 1.0), 9, (sx * 0.06 + lean[0], lean[1] + r.uniform(-0.02, 0.02)), 0.3, (sx * 0.5, 0, 0)))
    else:
        trunks.append(trunk_path(r, H, 9, lean, 0.4))
    for k, P in enumerate(trunks):
        m.tube(P, trunk_radii(9, r0 * (0.8 if twin else 1), 1.35 if especie == "amieiro" else 1.2), 7 if especie == "amieiro" else 6, VT.BARK_UV)
    cz, crx, crz = crown
    cc = Vector((sum(P[-1].x for P in trunks) / len(trunks) * 0.6, sum(P[-1].y for P in trunks) / len(trunks) * 0.6, H * cz))
    tips = []
    nb = 9 if especie == "betula" else 8
    for i in range(nb):                                   # main branches: up and out
        P = trunks[i % len(trunks)]
        t = r.uniform(0.38, 0.85) if not fork else r.uniform(0.42, 0.62)
        o = point_on(P, t); a = r.uniform(0, 2 * math.pi) if not twin else (i * 2.4)
        up = r.uniform(0.55, 1.0) if especie == "betula" else r.uniform(0.35, 0.8)
        L = crx * r.uniform(0.75, 1.05) * (1.15 - 0.5 * t)
        d = Vector((math.cos(a), math.sin(a), up)).normalized()
        mid = o + d * L * 0.5 + Vector((0, 0, L * 0.08)); end = o + d * L + Vector((0, 0, L * (0.0 if especie == "betula" else 0.12)))
        rb = r0 * (0.32 if especie == "amieiro" else 0.26) * (1.2 - t)
        m.tube([o, mid, end], [rb, rb * 0.6, rb * 0.25], 5, VT.BARK_UV, 0.2, 0.55)
        tips.append((o, mid, end))
    def row_of(p):
        h = (p.z - (cc.z - crz)) / (2 * crz); depth = ((p - cc) * Vector((1 / crx, 1 / crx, 1 / crz))).length
        v = (1 - h) * 2.2 + (1 - min(1, depth)) * 1.6
        return int(max(0, min(3, v + r.uniform(-0.5, 0.5))))
    pts = []
    for o, mid, end in tips:
        pts += [end, mid.lerp(end, 0.55)]
    while len(pts) < nclusters:                            # fill the crown ellipsoid, denser outside (shell)
        v = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized() * (r.random() ** 0.35)
        pts.append(cc + Vector((v.x * crx, v.y * crx, v.z * crz)))
    for p in pts[:nclusters]:
        card_cluster(m, r, p, Rc * r.uniform(0.8, 1.15), cc, row_of)
    return m, {"especie": especie, "raioTronco": r0 * (1.6 if twin else 1.15), "alturaTronco": H * 0.45}


# ------------------------------------------------------------------ shore plants -----------------------------------
def blade(m, r, base, a, h, w, lean, uvbox, segs=2, normal_up=0.7):
    out = Vector((math.cos(a), math.sin(a), 0)); side = Vector((-math.sin(a), math.cos(a), 0))
    u0, v0, u1, v1 = uvbox; uc = (u0 + u1) / 2
    pts = []
    for q in range(segs + 1):
        t = q / segs
        c = base + out * (lean * h * t ** 1.6) + Vector((0, 0, h * t * (1 - 0.25 * lean * t)))
        pts.append((c, w * (1 - t) ** 0.9 / 2, t))
    n_ = (out * (1 - normal_up) + Vector((0, 0, normal_up)))
    for q in range(segs):
        (c0, h0, t0), (c1, h1, t1) = pts[q], pts[q + 1]
        if q == segs - 1:
            m.quad2((c0 - side * h0, c0 + side * h0, c1), ((u0, v0 + (v1 - v0) * t0), (u1, v0 + (v1 - v0) * t0), (uc, v1)), n_, n_)
        else:
            m.quad2((c0 - side * h0, c0 + side * h0, c1 + side * h1, c1 - side * h1),
                    ((u0, v0 + (v1 - v0) * t0), (u1, v0 + (v1 - v0) * t0), (u1, v0 + (v1 - v0) * t1), (u0, v0 + (v1 - v0) * t1)), n_, n_)


def grama(seed, n, hmin, hmax, uvkey):
    r = random.Random(seed); m = Msh()
    for i in range(n):
        a = r.uniform(0, 2 * math.pi); rr = r.uniform(0, 0.55)
        blade(m, r, Vector((math.cos(a) * rr, math.sin(a) * rr, -0.15)), a + r.uniform(-0.6, 0.6), r.uniform(hmin, hmax), r.uniform(0.18, 0.3), r.uniform(0.15, 0.5), VT.SHORE[uvkey])
    return m, {}


def junco(seed):
    r = random.Random(seed); m = Msh()
    for i in range(22):
        a = r.uniform(0, 2 * math.pi); rr = r.uniform(0, 1.2)
        blade(m, r, Vector((math.cos(a) * rr, math.sin(a) * rr, -0.4)), a + r.uniform(-0.5, 0.5), r.uniform(3.8, 6.8), r.uniform(0.16, 0.26),
              r.uniform(0.05, 0.3), VT.SHORE["junco" if i % 3 else "taboa_folha"], segs=3, normal_up=0.5)
    for i in range(5):
        a = r.uniform(0, 2 * math.pi); rr = r.uniform(0, 0.9); b = Vector((math.cos(a) * rr, math.sin(a) * rr, -0.4))
        h = r.uniform(5.2, 7.2); tilt = Vector((r.uniform(-0.25, 0.25), r.uniform(-0.25, 0.25), 1)).normalized()
        top = b + tilt * h
        m.tube([b, b + tilt * h * 0.5, top - tilt * 1.2], [0.07, 0.06, 0.05], 4, VT.SHORE["haste"])
        m.tube([top - tilt * 1.25, top - tilt * 1.0, top - tilt * 0.25, top], [0.06, 0.2, 0.19, 0.07], 6, VT.SHORE["taboa"])
        m.tube([top, top + tilt * 0.7], [0.03, 0.012], 3, VT.SHORE["haste"])
    return m, {}


def samambaia(seed, uvkey, nf, L):
    r = random.Random(seed); m = Msh(); u0, v0, u1, v1 = VT.SHORE[uvkey]
    S = 5
    for i in range(nf):
        a = 2 * math.pi * i / nf + r.uniform(-0.25, 0.25); Lf = L * r.uniform(0.75, 1.1)
        out = Vector((math.cos(a), math.sin(a), 0)); side = Vector((-math.sin(a), math.cos(a), 0))
        rise = r.uniform(1.0, 1.4); Wd = Lf * 0.36
        rows = []
        for q in range(S + 1):
            t = q / S
            c = out * (Lf * 0.85 * t + 0.1) + Vector((0, 0, Lf * (rise * t - 0.95 * t * t) * 0.9))
            hw = 0.48 * math.sin(math.pi * min(1, t * 1.15 + 0.08)) ** 0.7
            rows.append((c - side * Wd * hw, c + Vector((0, 0, Wd * hw * 0.18)), c + side * Wd * hw, t, hw))
        nt = out * 0.4 + Vector((0, 0, 0.9)); nb = out * 0.6 + Vector((0, 0, -0.2))
        U = lambda uu, tt: (u0 + (u1 - u0) * uu, v0 + (v1 - v0) * tt)
        for q in range(S):
            (l0, c0, r0, t0, h0), (l1, c1, r1, t1, h1) = rows[q], rows[q + 1]
            m.quad2((l0, c0, c1, l1), (U(0.5 - h0, t0), U(0.5, t0), U(0.5, t1), U(0.5 - h1, t1)), nt, nb)
            m.quad2((c0, r0, r1, c1), (U(0.5, t0), U(0.5 + h0, t0), U(0.5 + h1, t1), U(0.5, t1)), nt, nb)
    return m, {}


def ninfeia(seed, flor):
    r = random.Random(seed); m = Msh(); u0, v0, u1, v1 = VT.SHORE["ninfeia"]; uc, vc, hu = (u0 + u1) / 2, (v0 + v1) / 2, (u1 - u0) / 2
    pads = [(Vector((0, 0, 0)), 1.5), (Vector((2.4, 0.9, 0)), 1.1), (Vector((-1.2, 2.3, 0)), 1.25), (Vector((1.0, -2.3, 0)), 0.9)]
    for c, R in pads[: 4 if flor else 3]:
        notch = r.uniform(0, 2 * math.pi); ci = m.vert(c + Vector((0, 0, 0.04)), (0, 0, 1)); rim = []
        for i in range(13):
            ang = notch + 0.35 + (2 * math.pi - 0.7) * i / 12
            p = c + Vector((math.cos(ang) * R, math.sin(ang) * R, 0.06 + 0.04 * r.random()))
            rim.append((m.vert(p, (0, 0, 1)), (uc + hu * 0.96 * math.cos(ang), vc + hu * 0.96 * math.sin(ang))))
        for i in range(12):
            m.face((ci, rim[i][0], rim[i + 1][0]), ((uc, vc), rim[i][1], rim[i + 1][1]))
    if flor:
        fc = Vector((0.6, 0.4, 0.1)); pu0, pv0, pu1, pv1 = VT.SHORE["petala"]
        for layer, (n, L, rise) in enumerate(((8, 0.75, 0.35), (8, 0.55, 0.75))):
            for i in range(n):
                a = 2 * math.pi * (i + 0.5 * layer) / n; out = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-math.sin(a), math.cos(a), 0))
                b = fc + Vector((0, 0, 0.05 * layer)); mid = b + out * L * 0.55 + Vector((0, 0, L * rise * 0.45)); tip = b + out * L + Vector((0, 0, L * rise))
                w = 0.17
                m.quad2((b - sd * 0.05, b + sd * 0.05, mid + sd * w, mid - sd * w), ((pu0, pv0), (pu1, pv0), (pu1, (pv0 + pv1) / 2), (pu0, (pv0 + pv1) / 2)), Vector((0, 0, 1)) + out * 0.3, Vector((0, 0, 1)) - out * 0.3)
                m.quad2((mid - sd * w, mid + sd * w, tip), ((pu0, (pv0 + pv1) / 2), (pu1, (pv0 + pv1) / 2), ((pu0 + pu1) / 2, pv1)), Vector((0, 0, 1)) + out * 0.3, Vector((0, 0, 1)) - out * 0.3)
        m.tube([fc, fc + Vector((0, 0, 0.32))], [0.16, 0.08], 6, VT.SHORE["miolo"], cap=True)
    return m, {}


# ------------------------------------------------------------------ baked assets (rocks, cliffs, log) --------------
def tex_box(T, path, scale, blend=0.35):
    img = bpy.data.images.get(os.path.basename(path)) or bpy.data.images.load(path)
    tc = T.n("ShaderNodeTexCoord"); vm = T.n("ShaderNodeVectorMath", operation="SCALE")
    T.nt.links.new(tc.outputs["Object"], vm.inputs[0]); vm.inputs["Scale"].default_value = scale
    t = T.n("ShaderNodeTexImage", projection="BOX"); t.projection_blend = blend; t.image = img
    T.nt.links.new(vm.outputs[0], t.inputs[0])
    return W.Nd(T, t.outputs["Color"])


MOSS = os.path.join(VT.CC0, "Moss002_1K_Color.jpg")
BARK = os.path.join(VT.CC0, "bark_brown_02_diff_1k.jpg")


def rock_color(T, moss=0.55, strata=False):
    x, y, z = T.pos(); nx, ny, nz = T.nrm(); P = T.vec(x, y, z)
    n1 = T.noise(P, 0.18, 5, 0.55); n2 = T.noise(P, 1.6, 4, 0.6); n3 = T.noise(P, 5.0, 2, 0.5)
    base = T.mix(n1.ss(0.35, 0.65), W.lin((96, 93, 86)), W.lin((128, 124, 114)))
    base = T.mix(n2.ss(0.45, 0.7) * 0.5, base, W.lin((76, 74, 70)))
    if strata:
        st = (z * 1.3 + n1 * 6.0).sin() * 0.5 + 0.5
        base = T.mix(st * 0.35, base, W.lin((110, 96, 80)))
    lich = n3.ss(0.68, 0.74) * 0.6
    base = T.mix(lich, base, W.lin((168, 162, 140)))
    mm = nz.ss(0.35, 0.78) * T.noise(P, 0.45, 4, 0.6).ss(0.36, 0.55) * moss
    mcol = T.mul(tex_box(T, MOSS, 0.12), 0.85)
    col = T.mix(mm.clamp(), base, mcol)
    wet = nz.ss(-0.15, -0.65) * 0.45
    col = T.mul(col, 1.0 - wet)
    ao = T.ao(2.0, 16)
    return T.mul(col, ao * 0.6 + 0.4)


def bake_sel(high, low, build, size, name):
    img = bpy.data.images.new(name, size, size)
    mh = bpy.data.materials.new(name + "_hi"); mh.use_nodes = True; nt = mh.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); T = W.Tree(nt)
    em = T.n("ShaderNodeEmission"); T.feed(build(T), em.inputs["Color"]); nt.links.new(em.outputs[0], out.inputs[0])
    high.data.materials.clear(); high.data.materials.append(mh)
    ml = bpy.data.materials.new(name + "_lo"); ml.use_nodes = True; tn = ml.node_tree.nodes.new("ShaderNodeTexImage"); tn.image = img
    ml.node_tree.nodes.active = tn; low.data.materials.clear(); low.data.materials.append(ml)
    bpy.ops.object.select_all(action="DESELECT"); high.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
    bpy.context.scene.cycles.samples = 16
    bpy.ops.object.bake(type="EMIT", use_selected_to_active=True, cage_extrusion=0.25, max_ray_distance=0.8, margin=8, uv_layer="UVMap")
    return img


def rock_mesh(name, seed, size, sub, ang, target, sink, strata=False):
    r = random.Random(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1.0); hi = bpy.context.object; hi.name = name + "_hi"
    me = hi.data; off = Vector((r.uniform(0, 100), r.uniform(0, 100), r.uniform(0, 100)))
    for v in me.vertices:
        p = v.co.copy(); d = p.normalized()
        f = noise.fractal(p * 0.9 + off, 0.55, 2.0, 4) * 0.28 + noise.fractal(p * 3.2 + off, 0.6, 2.0, 3) * 0.06
        if ang:   # flat facets: clamp against a few random planes
            for k in range(6):
                pl = Vector((math.sin(k * 2.1 + seed), math.cos(k * 1.7 + seed), math.sin(k * 0.9 + seed * 0.3))).normalized()
                f = min(f, (0.55 + 0.15 * math.sin(k + seed)) / max(0.2, d.dot(pl)) - 1) if d.dot(pl) > 0.2 else f
        p = d * (1 + f)
        if strata: p.z += 0.05 * math.sin(p.z * 9 + noise.noise(p * 2 + off) * 2)
        v.co = Vector((p.x * size[0] / 2, p.y * size[1] / 2, p.z * size[2] / 2))
    zmin = min(v.co.z for v in me.vertices)
    for v in me.vertices:
        v.co.z -= zmin + size[2] * sink
        if v.co.z < -size[2] * sink + 0.05: v.co.z = -size[2] * sink   # flat bottom (sits in the ground)
    me.update()
    lo = hi.copy(); lo.data = hi.data.copy(); lo.name = name; lo.data.name = name; bpy.context.scene.collection.objects.link(lo)
    bpy.context.view_layer.objects.active = lo; dm = lo.modifiers.new("dec", "DECIMATE"); dm.ratio = target / len(me.polygons)
    bpy.ops.object.select_all(action="DESELECT"); lo.select_set(True); bpy.ops.object.modifier_apply(modifier="dec")
    for p in lo.data.polygons: p.use_smooth = True
    lo.data.use_auto_smooth = True; lo.data.auto_smooth_angle = math.radians(50 if ang or strata else 70)
    W.smart_uv(lo, margin=0.008, angle=55)
    return hi, lo


def tronco_caido(seed):
    r = random.Random(seed); m = Msh(); L = 16; n = 12
    path = [Vector((-L / 2 + L * k / n, 0.25 * math.sin(k * 0.7), 0.95 + 0.06 * math.sin(k * 1.3))) for k in range(n + 1)]
    radii = [1.15 - 0.3 * k / n + 0.05 * math.sin(k * 2.3) for k in range(n + 1)]
    m.tube(path, radii, 10, (0, 0, 1, 1))
    for k, a in ((3, 0.9), (8, -1.2)):
        o = path[k]; d = Vector((0.2, math.sin(a), math.cos(a) * 0.6 + 0.5)).normalized()
        m.tube([o, o + d * 2.0], [0.32, 0.18], 6, (0, 0, 1, 1), cap=True)
    for end, k in ((0, 0), (1, n)):          # broken ends: jagged fan
        c = m.vert(path[k] + Vector(((-1 if end == 0 else 1) * 0.15, 0, 0)))
        ring = []
        for j in range(10):
            ang = 2 * math.pi * j / 10
            ring.append(m.vert(path[k] + Vector(((-1 if end == 0 else 1) * r.uniform(-0.35, 0.2), math.cos(ang) * radii[k] * 0.98, math.sin(ang) * radii[k] * 0.98))))
        for j in range(10):
            f = (c, ring[j], ring[(j + 1) % 10]) if end else (c, ring[(j + 1) % 10], ring[j])
            m.face(f, ((0.5, 0.5),) * 3)
    return m


def log_color(T):
    x, y, z = T.pos(); nx, ny, nz = T.nrm(); P = T.vec(x, y, z)
    bark = T.mul(tex_box(T, BARK, 0.09, 0.2), 0.8)
    ringsN = ((y * y + (z - 0.95) * (z - 0.95)).sqrt() * 9.0).sin() * 0.5 + 0.5
    wood = T.mix(ringsN * 0.4, W.lin((176, 140, 98)), W.lin((120, 86, 56)))
    endm = nx.abs().ss(0.65, 0.85)
    col = T.mix(endm, bark, wood)
    mm = nz.ss(0.25, 0.7) * T.noise(P, 0.35, 4, 0.6).ss(0.3, 0.55)
    col = T.mix((mm * (1.0 - endm)).clamp(), col, T.mul(tex_box(T, MOSS, 0.14), 0.9))
    return T.mul(col, T.ao(1.5, 16) * 0.55 + 0.45)


# ------------------------------------------------------------------ build all ------------------------------------
def main():
    sc = W.reset()
    atlases = {}
    for sp, tint in (("abeto", (0.86, 1.02, 0.96)), ("betula", (1.12, 1.02, 0.78)), ("amieiro", (0.92, 1.0, 0.86))):
        VT.tree_atlas(sp, seed=3).save(os.path.join(TEX, f"veg_{sp}.png"))
        VT.tree_atlas(sp, seed=3, tint=tint).save(os.path.join(TEX, f"veg_{sp}_b.png"))
        atlases[sp] = mat_img("M_" + sp, os.path.join(TEX, f"veg_{sp}.png"))
    VT.shore_atlas().save(os.path.join(TEX, "veg_margem.png"))
    m_margem = mat_img("M_margem", os.path.join(TEX, "veg_margem.png"), 0.8)

    assets = []   # (obj, pack, tipo, extra)
    trees = [
        ("Abeto1", abeto(11, 46, 1.05, 0.12, 18, 11.0, 0.42, "Abeto1")),
        ("Abeto2", abeto(12, 38, 0.9, 0.08, 17, 10.0, 0.38, "Abeto2")),
        ("Abeto3", abeto(13, 56, 1.2, 0.4, 16, 9.0, 0.32, "Abeto3")),
        ("Betula1", folhosa(21, "betula", 36, 0.62, 62, 2.9, (0.7, 8.0, 9.5))),
        ("Betula2", folhosa(22, "betula", 33, 0.62, 60, 2.8, (0.72, 9.5, 8.5), twin=True)),
        ("Amieiro1", folhosa(31, "amieiro", 30, 1.0, 64, 3.9, (0.66, 12.0, 8.5))),
        ("Amieiro2", folhosa(32, "amieiro", 26, 0.9, 62, 3.7, (0.62, 10.5, 7.5), fork=True)),
        ("Amieiro3", folhosa(33, "amieiro", 34, 1.05, 64, 3.9, (0.7, 11.0, 10.0))),
    ]
    for nome, (m, extra) in trees:
        o = m.build(nome, atlases[extra["especie"]]); assets.append((o, "veg_arvores", "arvore", extra))
    for nome, (m, extra) in (("Grama1", grama(41, 16, 1.4, 2.6, "grama")), ("Grama2", grama(42, 14, 2.4, 4.2, "grama_seca")),
                             ("Junco1", junco(43)), ("Samambaia1", samambaia(44, "samambaia1", 9, 4.2)),
                             ("Samambaia2", samambaia(45, "samambaia2", 7, 3.2)), ("Ninfeia1", ninfeia(46, True)), ("Ninfeia2", ninfeia(47, False))):
        tipo = {"Gr": "grama", "Ju": "junco", "Sa": "samambaia", "Ni": "ninfeia"}[nome[:2]]
        assets.append((m.build(nome, m_margem), "veg_margem", tipo, {}))
    # baked: log, rocks, cliffs
    lg = tronco_caido(48).build("Tronco1", bpy.data.materials.new("tmp")); W.smart_uv(lg, 0.01, 60)
    img = W.bake_emit(lg, log_color, 512, "veg_tronco1", samples=16)
    W.save_png(img, os.path.join(TEX, "veg_tronco1.png")); lg.data.materials.clear(); lg.data.materials.append(W.final_mat("M_tronco1", img, 0.9, spec=0.3))
    assets.append((lg, "veg_margem", "tronco", {}))
    rocks = [("Pedra1", 51, (4.6, 3.4, 1.9), 5, False, 420, 0.22, 512), ("Pedra2", 52, (7.5, 6.2, 4.6), 5, False, 560, 0.22, 512),
             ("Pedra3", 53, (13, 10.5, 7.5), 6, False, 760, 0.2, 512), ("Pedra4", 54, (5.5, 4.4, 3.8), 5, True, 480, 0.2, 512),
             ("Pedra5", 55, (9, 6, 4), 5, True, 600, 0.25, 512), ("Falesia1", 61, (30, 16, 15), 6, True, 1300, 0.12, 1024),
             ("Falesia2", 62, (22, 14, 20), 6, True, 1300, 0.12, 1024)]
    for nome, seed, size, sub, ang, target, sink, res in rocks:
        hi, lo = rock_mesh(nome, seed, size, sub, ang, target, sink, strata=nome.startswith("Fal"))
        img = bake_sel(hi, lo, lambda T, s=nome: rock_color(T, 0.7 if s.startswith("Pedra") else 0.45, s.startswith("Fal")), res, "veg_" + nome.lower())
        W.save_png(img, os.path.join(TEX, f"veg_{nome.lower()}.png"))
        lo.data.materials.clear(); lo.data.materials.append(W.final_mat("M_" + nome, img, 0.85, spec=0.35))
        bpy.data.objects.remove(hi)
        assets.append((lo, "veg_rochas", "falesia" if nome.startswith("Fal") else "pedra", {}))

    # ---- info + catalogue (Roblox axes: x, z, -y)
    info = {}
    for o, pack, tipo, extra in assets:
        o.data.name = o.name
        bb = [Vector(c) for c in o.bound_box]
        lo_ = Vector((min(c.x for c in bb), min(c.y for c in bb), min(c.z for c in bb))); hi_ = Vector((max(c.x for c in bb), max(c.y for c in bb), max(c.z for c in bb)))
        c = (lo_ + hi_) / 2; s = hi_ - lo_
        nt = tri_count(o)
        if tipo == "arvore": assert nt <= MAX_TRIS_ARVORE, (o.name, nt)
        info[o.name] = dict(pacote=pack, tipo=tipo, tris=nt, tamanho=[round(s.x, 3), round(s.z, 3), round(s.y, 3)],
                            centro=[round(c.x, 3), round(c.z, 3), round(-c.y, 3)], **{k: round(v, 3) if isinstance(v, float) else v for k, v in extra.items()})
        print("ASSET", o.name, pack, nt, "tris", [round(v, 1) for v in s])
    json.dump(info, open(os.path.join(EXP, "vegetacao_info.json"), "w"), indent=1, ensure_ascii=False)
    lua = ["-- GERADO por tools/modelagem/vegetacao_param.py (Blender). NÃO EDITAR. Story: WILD-AMBIENTE.",
           "-- Por malha: pacote (Ids.modelos), tipo, tris, tamanho (studs, eixos do Roblox) e centro = centro da caixa",
           "-- relativo ao ponto de apoio (chão / superfície da água). Árvores: raio e altura do colisor do tronco.", "return {"]
    for nome in sorted(info):
        d = info[nome]; ex = "".join(f", {k} = {d[k]}" for k in ("raioTronco", "alturaTronco") if k in d)
        esp = f', especie = "{d["especie"]}"' if "especie" in d else ""
        lua.append(f'\t{nome} = {{ pacote = "{d["pacote"]}", tipo = "{d["tipo"]}"{esp}, tris = {d["tris"]}, '
                   f'tamanho = Vector3.new({d["tamanho"][0]}, {d["tamanho"][1]}, {d["tamanho"][2]}), '
                   f'centro = Vector3.new({d["centro"][0]}, {d["centro"][1]}, {d["centro"][2]}){ex} }},')
    lua.append("}")
    open(os.path.join(ROOT, "src", "ServerStorage", "Modules", "VegetacaoCatalogo.luau"), "w").write("\n".join(lua) + "\n")

    # ---- export one GLB per pack
    for pack in ("veg_arvores", "veg_rochas", "veg_margem"):
        bpy.ops.object.select_all(action="DESELECT")
        for o, p, _, _ in assets:
            if p == pack: o.select_set(True)
        kw = dict(filepath=os.path.join(EXP, pack + ".glb"), export_format="GLB", use_selection=True, export_yup=True,
                  export_apply=True, export_image_format="JPEG", export_normals=True, export_texcoords=True, export_materials="EXPORT")
        try: bpy.ops.export_scene.gltf(export_jpeg_quality=88, **kw)
        except TypeError: bpy.ops.export_scene.gltf(**kw)
        print("GLB", pack, os.path.getsize(kw["filepath"]))

    if SEM_RENDER: return
    # ---- Cycles previews -> contact sheet
    made = W.stage(water=True, water_z=0.0, floor_z=-0.0001, sun_elev=24, sun_rot=135, strength=0.45, sun_energy=3.6, size=200, murk=0.7)
    water = [o for o in made if o.name == "Water"][0]
    cam, tgt = W.camera(50)
    tiles = []
    for o, pack, tipo, _ in assets:
        for x, _, _, _ in assets: x.hide_render = x is not o
        water.hide_render = tipo != "ninfeia"
        bb = [o.matrix_world @ Vector(c) for c in o.bound_box]; c = sum(bb, Vector()) / 8
        R = max((b - c).length for b in bb)
        tgt.location = c
        d = R / math.tan(math.radians(19)) * 1.05
        el = math.radians(55 if tipo in ("ninfeia",) else 16)
        cam.location = c + Vector((math.cos(math.radians(-60)) * math.cos(el), math.sin(math.radians(-60)) * math.cos(el), math.sin(el))) * d
        f = os.path.join(TMP, o.name + ".png")
        W.render(f, (480, 480), 28)
        tiles.append((o.name, info[o.name]["tris"], f))
    cols = 6; T_ = 480; rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * T_, 60 + rows * T_), (18, 20, 22)); dr = ImageDraw.Draw(sheet)
    try: fnt = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 24); fs = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 20)
    except OSError: fnt = fs = ImageFont.load_default()
    dr.text((12, 16), "Wild Waters - vegetacao do Rio Esmeralda (Cycles, Blender 4.0) - WILD-AMBIENTE", fill=(235, 235, 235), font=fnt)
    for k, (nome, nt, f) in enumerate(tiles):
        x, y = (k % cols) * T_, 60 + (k // cols) * T_
        sheet.paste(Image.open(f).convert("RGB"), (x, y)); dr.text((x + 10, y + 8), f"{nome}  {nt} tris", fill=(255, 255, 255), font=fs)
    os.makedirs(EVID, exist_ok=True)
    sheet.save(os.path.join(EVID, "wild-vegetacao-assets.png")); print("SHEET", sheet.size)


main()
