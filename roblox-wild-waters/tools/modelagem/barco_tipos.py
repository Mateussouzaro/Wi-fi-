"""barco_tipos.py — WILD-BARCOS: the six non-jon boats on one parametric hull + a kit of fittings (Blender 4.0 headless).

Called by barco_param.py when barcos.json[<nome>] has a "tipo" (jon14 keeps its own code path, unchanged).
Same contract as the approved jon14 pilot (1 unit = 1 stud; origin = keel bottom at mid-length; front = +Y Blender =
-Z Roblox; one material + one baked texture per mesh; Motor empty on the steering axis; Propeller empty at the hub) plus:
  Seat_Driver                      the driver's seat as its own mesh
  SeatDriver, SeatPassenger1..n    empties (attachments) at the top of each seat cushion
  Esteira (stern, waterline, behind the propeller) and Proa (bow, waterline): empties
  Motor2/Propeller2 + Motor_Plastic2/Motor_Metal2/Propeller_Blades2 on twin-engine boats (same materials as engine 1)
  <nome>_info.json: dimensions, draft, seats, attachments, motors, per-mesh box centres and buoyancy sample points,
  in Blender AND Roblox axes (Roblox = (x, z, -y)).
Hull: stations along Y; each half-section runs keel -> (rounded) chine -> sheer and is sampled at a fixed count so the
stations loft. 'bojo' 0.05 = hard chine .. 1 = round bilge; 'tabuas' > 0 = clinker planks; 'tira' = bottom strakes.
Story: WILD-BARCOS
"""
import os, json, math, bpy
from mathutils import Vector, Matrix
from wild_comum import (Geo, se_ring, split_by_material, smart_uv, tris, empty, parent_keep, bake_emit, save_png,
                        final_mat, stage, camera, render, lin)

PAINT, DECK, TRIM, METAL, CHROME, GLASS, WOOD, SEAT = range(8)
NOMES = ["Hull_Paint", "Hull_Deck", "Trim_Plastic", "Fittings_Metal", "Rails_Chrome", "Glass", "Wood", "Seat_Driver"]
TEX = {"Hull_Paint": 1024, "Hull_Deck": 1024, "Trim_Plastic": 512, "Fittings_Metal": 512, "Rails_Chrome": 256,
       "Glass": 256, "Wood": 1024, "Seat_Driver": 256, "Motor_Plastic": 512, "Motor_Metal": 512, "Propeller_Blades": 128}
MAX_TRIS = 10000
MPL, MME = 0, 1


def sstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0); return t * t * (3 - 2 * t)


def inward(path):
    out = []
    for k in range(len(path)):
        a, b = path[max(k - 1, 0)], path[min(k + 1, len(path) - 1)]
        tx, tz = b[0] - a[0], b[1] - a[1]; l = math.hypot(tx, tz) or 1e-9
        out.append((-tz / l, tx / l))
    return out


def offset(path, d):
    return [(x + d * nx, z + d * nz) for (x, z), (nx, nz) in zip(path, inward(path))]


def mirror(h): return [(-x, z) for x, z in reversed(h[1:])] + h


# ------------------------------------------------------------------ hull ---------------------------------------------
class Casco:
    def __init__(s, P):
        s.P = P; s.L = P["L"]; s.HL = s.L / 2; s.B = P["boca"]; s.th = P.get("chapa", 0.06)

    def u(s, y): return min(max((y + s.HL) / s.L, 0.0), 1.0)

    def bs(s, y):
        """Half beam at the sheer (plan view)."""
        P = s.P; u = s.u(y)
        aft = P["espelho"] + (1 - P["espelho"]) * sstep(0, P.get("popa_trecho", 0.2), u)
        t = max((u - P["proa_ini"]) / (1 - P["proa_ini"]), 0)
        return max(s.B / 2 * aft * max(1 - t ** P.get("proa_exp", 2.0), 0) ** 0.5, 0.07)

    def bc(s, y): return s.bs(y) * (s.P["quina"] - s.P.get("quina_proa", 0.3) * sstep(0.5, 1.0, s.u(y)))

    def zk(s, y):
        t = max((s.u(y) - s.P["pe"]) / (1 - s.P["pe"]), 0); return s.P["proa_sobe"] * t ** s.P.get("proa_curva", 2.0)

    def zs(s, y): return s.P["pontal"] + s.P["tosamento"] * s.u(y) ** 2.2

    def zc(s, y):
        u = s.u(y); dr = math.radians(s.P["v_popa"] + (s.P["v_proa"] - s.P["v_popa"]) * u ** 1.5)
        return min(s.zk(y) + s.bc(y) * math.tan(dr), s.zk(y) + 0.6 * (s.zs(y) - s.zk(y)))

    def _curva(s, y):
        P0 = Vector((0, s.zk(y))); C = Vector((s.bc(y), s.zc(y))); P3 = Vector((s.bs(y), s.zs(y))); r = s.P["bojo"]
        A = P0.lerp(C, 1 - r); Bq = C.lerp(P3, r)
        l1, l3 = (A - P0).length, (P3 - Bq).length; l2 = max(((C - A).length + (Bq - C).length) * 0.85, 1e-6)
        tot = l1 + l2 + l3

        def at(t):
            d = t * tot
            if d <= l1 and l1 > 1e-9: return P0.lerp(A, d / l1)
            d -= l1
            if d <= l2: w = d / l2; return (1 - w) ** 2 * A + 2 * (1 - w) * w * C + w * w * Bq
            return Bq.lerp(P3, min((d - l2) / max(l3, 1e-9), 1.0))
        return at, l1 / tot, (l1 + l2) / tot

    def amostras(s, ta, tb):
        """[(t, outward offset)] — the same count at every station."""
        P = s.P
        if P.get("tabuas"):
            n, lap = P["tabuas"], P["lap"]; out = [(0.0, 0.0)]
            for k in range(n):
                t0, t1 = k / n, (k + 1) / n
                if k: out.append((t0, lap))
                out += [((t0 + t1) / 2, lap * 0.45 if k else 0.0), (t1, 0.0)]
            return out
        if P["bojo"] >= 0.95:
            return [(k / 12, 0.0) for k in range(13)]
        st = P.get("tira", 0.0)
        bot = [(0, 0), (.3, 0), (.34, st), (.6, 0), (.64, st), (1, 0)] if st else [(0, 0), (.5, 0), (1, 0)]
        out = [(ta * f, o) for f, o in bot]
        out += [(ta + (tb - ta) * k / 4, 0.0) for k in (1, 2, 3)]
        out += [(tb + (1 - tb) * f, 0.0) for f in (0.0, .3, .6, .85, 1.0)]
        return out

    def secao(s, y, lap=True):
        at, ta, tb = s._curva(y); out = []
        for t, o in s.amostras(ta, tb):
            p = at(t)
            if o and lap:
                d = at(min(t + 1e-3, 1)) - at(max(t - 1e-3, 0)); p = p + Vector((d.y, -d.x)).normalized() * o
            out.append((p.x, p.y))
        return out

    def meia(s, y, z):
        """Inner half width at height z (clear of the shell)."""
        h = s.secao(y, False)
        for (x0, z0), (x1, z1) in zip(h, h[1:]):
            if z0 <= z <= z1 and z1 > z0:
                return max(x0 + (x1 - x0) * (z - z0) / (z1 - z0) - s.th - 0.02, 0.05)
        return max((h[-1][0] if z > h[-1][1] else 0.0) - s.th - 0.02, 0.05)

    def construir(s, g, K):
        P = s.P; us = [0, .02, .08, .16, .25, .35, .45, .55, .64, .72, .79, .85, .9, .94, .97, .99, 1.0]
        s.ys = [-s.HL + s.L * u for u in us]; rings = []
        for y in s.ys:
            o = mirror(s.secao(y)); i = offset(mirror(s.secao(y, False)), s.th)
            rings.append([Vector((x, y, z)) for x, z in o] + [Vector((x, y, z)) for x, z in reversed(i)])
        NO = len(o); im = NOMES.index(P.get("mat_interno", "Hull_Deck"))
        R = g.loft(rings, (*K["interior"][:3], 0.0), lambda i, j: PAINT if 0 <= j < NO - 1 else im)
        for ring in (R[0], R[-1]):
            m = len(ring)
            for k in range(NO - 1): g.face((ring[k], ring[k + 1], ring[m - 2 - k], ring[m - 1 - k]), mat=PAINT)
        # transom plate (outer face paint)
        pts = offset(mirror(s.secao(-s.HL, False)), s.th + 0.006)
        for yy, mt in ((-s.HL, PAINT), (-s.HL + 0.12, im)):
            I = [g.vert(Vector((x, yy, z)), (*K["interior"][:3], 0.0)) for x, z in pts]
            c = g.vert(sum((Vector((x, yy, z)) for x, z in pts), Vector()) / len(pts), (*K["interior"][:3], 0.0))
            for k in range(len(I)): g.face((c, I[k], I[(k + 1) % len(I)]), mat=mt)
        # rub rail along the sheer and across the transom
        vm = P.get("verdugo_mat", TRIM); vc = (*K[P.get("verdugo_cor", "verdugo")][:3], 0.0); vr = P.get("verdugo", 0.09)
        for sg in (1, -1):
            rr = []
            for y in s.ys[:-1] + [s.HL - 0.02]:
                x, z = s.bs(y), s.zs(y)
                rr.append([Vector((sg * (x + dx), y, z + dz)) for dx, dz in ((-0.16, -vr), (vr * 0.8, -vr), (vr, 0.0), (vr * 0.8, vr * 0.7), (-0.16, vr * 0.7))])
            g.loft(rr, vc, vm, True, True, True)
        w = s.bs(-s.HL); z = s.zs(-s.HL)
        g.box((0, -s.HL + 0.04, z + 0.02), (2 * w + 0.1, 0.16, vr * 1.6), vc, vm)
        # stem band
        stem = [Vector((0, y, s.zk(y) - 0.01)) for y in s.ys[9:]] + [Vector((0, s.HL + 0.02, s.zs(s.HL) - 0.05))]
        g.tube(stem, 0.06, 6, (*K["metal"][:3], 0.0), METAL)
        if P.get("quilha"):   # keel / skeg
            q = P["quilha"]; rr = []
            for y in s.ys[1:12]:
                d = q * (1 - 0.7 * s.u(y)); z0 = s.zk(y) + 0.05
                rr.append([Vector((-0.09, y, z0)), Vector((0.09, y, z0)), Vector((0.05, y, z0 - d)), Vector((-0.05, y, z0 - d))])
            g.loft(rr, (*K["interior"][:3], 0.0), PAINT, True, True, True)
        return NO

    def placa(s, g, y0, y1, zf, e, col, mat, recuo=0.0, n=6):
        rings = []
        for k in range(n + 1):
            y = y0 + (y1 - y0) * k / n; z = zf(y) if callable(zf) else zf
            xt = max(s.meia(y, z) - recuo, 0.04); xb = max(s.meia(y, z - e) - recuo, 0.04)
            rings.append([Vector((-xb, y, z - e)), Vector((xb, y, z - e)), Vector((xt, y, z)), Vector((-xt, y, z))])
        return g.loft(rings, col, mat, True, True, True)

    def borda(s, y, sg=1, dentro=0.12):
        """Point on the gunwale top (inside the rub rail)."""
        return Vector((sg * (s.bs(y) - dentro), y, s.zs(y) + 0.02))


# ------------------------------------------------------------------ kit ----------------------------------------------
def rbox(g, c, size, col, mat, p=5.0, bev=0.25, rot=None, n=16):
    """Rounded box: superellipse plan, chamfered top and bottom edges."""
    sx, sy, sz = size; e = max(min(sz * bev, 0.3 * min(sx, sy)), 0.005); rings = []
    for z, k in ((-sz / 2, e), (-sz / 2 + e, 0), (sz / 2 - e, 0), (sz / 2, e)):
        r = se_ring((0, 0, z), max(sx / 2 - k, 0.01), max(sy / 2 - k, 0.01), n, p, "xy")
        rings.append([Vector(c) + (rot @ v if rot is not None else v) for v in r])
    return g.loft(rings, col, mat, True, True, True)


def cil(g, a, b, r, col, mat, n=8, caps=True): return g.tube([Vector(a), Vector(b)], r, n, col, mat, caps)


def circulo(c, R, nrm, n=16, a0=0.0, a1=2 * math.pi):
    nrm = Vector(nrm).normalized(); ref = Vector((0, 0, 1)) if abs(nrm.z) < 0.9 else Vector((1, 0, 0))
    e1 = nrm.cross(ref).normalized(); e2 = nrm.cross(e1)
    return [Vector(c) + R * (math.cos(a) * e1 + math.sin(a) * e2) for a in (a0 + (a1 - a0) * k / n for k in range(n + 1))]


def disco(g, c, r, nrm, e, col, mat, n=12):
    nv = Vector(nrm).normalized(); a = circulo(c, r, nv, n)[:-1]; b = [p + nv * e for p in a]
    return g.loft([a, b], col, mat, True, True, True)


def elipsoide(g, c, rx, ry, rz, col, mat, n=12, m=7, rot=None):
    rings = []
    for k in range(1, m):
        a = math.pi * k / m; z, r = -math.cos(a), math.sin(a)
        ring = [Vector((rx * r * math.cos(2 * math.pi * j / n), ry * r * math.sin(2 * math.pi * j / n), rz * z)) for j in range(n)]
        rings.append([Vector(c) + (rot @ v if rot is not None else v) for v in ring])
    return g.loft(rings, col, mat, True, True, True)


def boia_salva(g, c, nrm, R, r, c1, c2, mat):
    """Lifebuoy ring with four alternating colour arcs."""
    for k in range(4):
        g.tube(circulo(c, R, nrm, 6, k * math.pi / 2, (k + 1) * math.pi / 2 + 0.02), r, 7, c1 if k % 2 == 0 else c2, mat, caps=False)


def assento(g, c, w, d, col, mat, encosto=0.85, rot=0.0, esp=0.26):
    """Upholstered seat: cushion top at c.z + esp; backrest toward -Y (rotated by rot about Z)."""
    R = Matrix.Rotation(rot, 3, "Z"); C = Vector(c)
    rbox(g, C + R @ Vector((0, 0, esp / 2)), (w, d, esp), col, mat, 4, 0.35, R)
    if encosto:
        rbox(g, C + R @ Vector((0, -d / 2 + 0.12, esp + encosto / 2 - 0.05)), (w * 0.95, 0.24, encosto), col, mat, 4, 0.3,
             R @ Matrix.Rotation(-0.2, 3, "X"))
    return C + Vector((0, 0, esp))


def volante(g, c, r, nrm, col, mat):
    nv = Vector(nrm).normalized(); ring = circulo(c, r, nv, 16)
    g.tube(ring, 0.05, 6, col, mat, caps=False)
    for k in (0, 5, 11):
        cil(g, c, ring[k], 0.025, col, mat, 5)
    cil(g, Vector(c) - nv * 0.25, Vector(c) + nv * 0.05, 0.07, col, mat, 8)


def porta_vara(g, base, sg, col, mat, incl=(0.25, -0.5, 0.84)):
    dv = Vector((sg * incl[0], incl[1], incl[2])).normalized()
    g.tube([base - dv * 0.25, base + dv * 0.2, base + dv * 0.45, base + dv * 0.48], [0.06, 0.06, 0.065, 0.08], 8, col, mat)
    g.box(base + Vector((0, 0, -0.01)), (0.14, 0.24, 0.05), col, mat)


def cunho(g, p, col, mat, rot=0.0):
    R = Matrix.Rotation(rot, 3, "Z")
    g.box(Vector(p) + Vector((0, 0, 0.04)), (0.08, 0.16, 0.08), col, mat, R)
    g.box(Vector(p) + Vector((0, 0, 0.1)), (0.07, 0.46, 0.05), col, mat, R)


def corrimao(g, pts, h, col, mat, r=0.04, cada=2):
    top = [p + Vector((0, 0, h)) for p in pts]
    g.tube(top, r, 8, col, mat)
    for k, p in enumerate(pts):
        if k % cada == 0 or k == len(pts) - 1: cil(g, p, top[k], r * 0.85, col, mat, 6)


def parabrisa(g, y, w, z, h, incl, curva, col, mat, fcol, fmat):
    """Wrap-around windscreen: base at height z across +-w, edges swept back by 'curva', raked back by 'incl'."""
    G = []
    for i in range(9):
        x = -w + 2 * w * i / 8; yy = y - curva * (x / w) ** 2; row = []
        for j in range(3):
            v = j / 2; row.append(Vector((x * (1 - 0.06 * v), yy - incl * h * v, z + h * v)))
        G.append(row)
    g.sheet(G, lambda i, j: Vector((0, 0.012, 0.004)), col, mat)
    g.tube([G[i][2] + Vector((0, 0, 0.03)) for i in range(9)], 0.035, 6, fcol, fmat)
    for i in (0, 8): g.tube([G[i][0], G[i][2] + Vector((0, 0, 0.03))], 0.035, 6, fcol, fmat)


def quad_casa(b, t):
    """Faces of a deckhouse hexa (b, t = 4 corners each: (-x,y0), (+x,y0), (-x,y1), (+x,y1)) as (q0, q1, q2, q3)
    = bottom-a, bottom-b, top-b, top-a."""
    return {"frente": (b[3], b[2], t[2], t[3]), "tras": (b[0], b[1], t[1], t[0]),
            "bb": (b[1], b[3], t[3], t[1]), "be": (b[2], b[0], t[0], t[2])}


def casa(g, y0, y1, w0, w1, z0, z1, frente, tras, col, mat):
    b = [Vector((-w0, y0, z0)), Vector((w0, y0, z0)), Vector((-w0, y1, z0)), Vector((w0, y1, z0))]
    t = [Vector((-w1, y0 + tras, z1)), Vector((w1, y0 + tras, z1)), Vector((-w1, y1 - frente, z1)), Vector((w1, y1 - frente, z1))]
    g.hexa(b + t, col, mat)
    return quad_casa(b, t), (sum(b + t, Vector()) / 8)


def painel(g, q, ctr, u0, u1, v0, v1, e0, e1, col, mat):
    """Thin panel on a sub-rectangle (u, v in 0..1) of quad q, pushed out of the house by e0..e1 (windows, doors)."""
    F = lambda u, v: q[0].lerp(q[1], u).lerp(q[3].lerp(q[2], u), v)
    n = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
    if n.dot((q[0] + q[2]) / 2 - ctr) < 0: n = -n
    P = [F(u0, v0), F(u1, v0), F(u0, v1), F(u1, v1)]
    g.hexa([p + n * e0 for p in P] + [p + n * e1 for p in P], col, mat)


def janelas(g, q, ctr, us, v0, v1, cg, cf, mg=GLASS, mf=TRIM):
    for u0, u1 in us:
        painel(g, q, ctr, u0 - 0.015, u1 + 0.015, v0 - 0.03, v1 + 0.03, 0.0, 0.02, cf, mf)
        painel(g, q, ctr, u0, u1, v0, v1, 0.0, 0.035, cg, mg)


# ------------------------------------------------------------------ engines ------------------------------------------
def popa(m, MP, sc, GZ, K, tiller=False):
    """Outboard motor (the jon14 shapes, scaled about the steering pivot MP). Cowl alpha 1 = gets the side band."""
    Z = MP.z; cy = MP.y - 0.5 * sc; cw = (*K["carenagem"][:3], 1.0); mm = (*K["metal_motor"][:3], 0.0)
    cr = lambda dz, a, b: se_ring((MP.x, cy, Z + dz * sc), a * sc, b * sc, 20, 2.7, "xy", 1.12)
    m.loft([cr(*r) for r in ((0.35, 0.40, 0.6), (0.57, 0.52, 0.78), (0.97, 0.56, 0.85), (0.97, 0.6, 0.9), (1.01, 0.61, 0.91),
                             (1.39, 0.6, 0.9), (1.67, 0.53, 0.8), (1.8, 0.38, 0.6), (1.85, 0.16, 0.3))], cw, MPL, cap0=True, cap1=True)
    ly = MP.y - 0.28 * sc; zb = GZ + 0.38 * sc
    leg = [(Z + 0.39 * sc, 0.34, 0.55), (Z + 0.15 * sc, 0.26, 0.45), (Z - 0.25 * sc, 0.17, 0.38), ((Z + zb) / 2, 0.15, 0.34), (zb, 0.15, 0.34)]
    m.loft([se_ring((MP.x, ly, z), a * sc, b * sc, 12, 2.2, "xy", 1.25) for z, a, b in leg], mm, MME, cap0=True, cap1=True)
    m.loft([se_ring((MP.x, MP.y - 0.42 * sc, zb - dz * sc), 0.36 * sc, 0.52 * sc, 14, 3, "xy", 1.1) for dz in (0.0, 0.05)], mm, MME, cap0=True, cap1=True)
    m.loft([se_ring((MP.x, MP.y + dy * sc, GZ), r * sc, r * sc, 10, 2, "xz") for dy, r in
            ((0.18, 0.03), (0.12, 0.1), (0.01, 0.15), (-0.24, 0.165), (-0.54, 0.15), (-0.66, 0.12))], mm, MME, cap0=True, cap1=True)
    m.hexa([Vector((MP.x + dx * sc, MP.y + dy * sc, GZ + dz * sc)) for dx, dy, dz in
            ((-0.025, -0.1, -0.11), (0.025, -0.1, -0.11), (-0.025, -0.6, -0.11), (0.025, -0.6, -0.11),
             (-0.02, -0.42, -0.44), (0.02, -0.42, -0.44), (-0.02, -0.62, -0.42), (0.02, -0.62, -0.42))], mm, MME)
    m.box((MP.x, MP.y + 0.03 * sc, Z), (0.36 * sc, 0.3 * sc, 0.62 * sc), mm, MME)
    m.box((MP.x, cy - 0.95 * sc, Z + 1.03 * sc), (0.22 * sc, 0.08 * sc, 0.1 * sc), (*K["mangueira"][:3], 0.0), MPL)
    if tiller:
        m.tube([(MP.x, cy + 0.95 * sc, Z + 0.72 * sc), (MP.x, cy + 2.0 * sc, Z + 0.95 * sc)], 0.07 * sc, 8, mm, MME)
    else:   # hydraulic steering ram + cables into the transom
        m.tube([(MP.x - 0.25 * sc, MP.y + 0.25 * sc, Z + 0.25 * sc), (MP.x + 0.25 * sc, MP.y + 0.25 * sc, Z + 0.25 * sc)], 0.05 * sc, 8, mm, MME)
        m.tube([(MP.x, cy + 0.9 * sc, Z + 0.5 * sc), (MP.x + 0.1, MP.y + 0.6 * sc, Z + 0.45 * sc), (MP.x + 0.15, MP.y + 0.9 * sc, Z + 0.3 * sc)],
               0.06 * sc, 6, (*K["mangueira"][:3], 0.0), MPL)
    return Vector((MP.x, MP.y - 0.82 * sc, GZ)), Z + 1.23 * sc


def eletrico(m, MP, GZ, K):
    """Transom-mount electric trolling motor: head + tiller, composite shaft, torpedo pod."""
    hd = (*K["carenagem"][:3], 1.0); sh = (*K["metal_motor"][:3], 0.0)
    rbox(m, MP + Vector((0, -0.05, 0.42)), (0.42, 0.62, 0.34), hd, MPL, 4, 0.35)
    m.tube([MP + Vector((0, 0.15, 0.45)), MP + Vector((0, 0.9, 0.55)), MP + Vector((0, 1.35, 0.6))], [0.05, 0.05, 0.065], 8, hd, MPL)
    cil(m, MP + Vector((0, 0, 0.3)), Vector((MP.x, MP.y, GZ + 0.1)), 0.055, sh, MME, 8)
    m.box(MP + Vector((0, 0.12, -0.05)), (0.22, 0.2, 0.3), sh, MME)
    elipsoide(m, Vector((MP.x, MP.y - 0.05, GZ)), 0.13, 0.42, 0.13, sh, MME, 10, 6)
    m.hexa([Vector((MP.x + dx, MP.y + dy, GZ + dz)) for dx, dy, dz in
            ((-0.015, 0.1, -0.08), (0.015, 0.1, -0.08), (-0.015, -0.2, -0.08), (0.015, -0.2, -0.08),
             (-0.012, 0.05, -0.3), (0.012, 0.05, -0.3), (-0.012, -0.12, -0.28), (0.012, -0.12, -0.28))], sh, MME)
    return Vector((MP.x, MP.y - 0.5, GZ)), MP.z + 0.42


def helice(pr, HUB, d, passo, pas, col):
    RMAX = d / 2; k = d / 0.9
    pr.loft([se_ring(HUB + Vector((0, dy * k, 0)), r * k, r * k, 10, 2, "xz") for dy, r in
             ((0.17, 0.115), (0.0, 0.12), (-0.18, 0.1), (-0.26, 0.06), (-0.29, 0.02))], col, 0, cap0=True, cap1=True)
    for bl in range(pas):
        th0 = 2 * math.pi * bl / pas; G = []
        for i in range(6):
            rn = i / 5; r = 0.1 * k + (RMAX - 0.1 * k) * rn
            span = max(0.62 * math.sin(math.pi * (0.18 + 0.78 * rn)) ** 0.6, 0.1) * (3 / pas) ** 0.5; row = []
            for j in range(5):
                ph = th0 + span * (j / 4 - 0.5) * 1.6 + 0.12 * rn
                row.append(HUB + Vector((r * math.cos(ph), -passo * (ph - th0) / (2 * math.pi) - 0.04 * rn * k, r * math.sin(ph))))
            G.append(row)
        pr.sheet(G, lambda i, j: Vector((0, 0.012 * k * (1 - 0.5 * i / 5), 0)), col, 0)


# ------------------------------------------------------------------ boat layouts -------------------------------------
def C(K, n, f=0.0): return (*K[n][:3], f)


def lay_canoa(H, g, K, P):
    HL = H.HL; w = C(K, "madeira"); mt = C(K, "metal")
    for yr in [-HL + 0.7 + 0.8 * k for k in range(13)]:   # steam-bent ribs over the inner planking
        sm = mirror(H.secao(yr, False)); inn = offset(sm, H.th); path = inn[1:-1:2] if len(inn) > 6 else inn
        nrm = inward(path); ring = []
        for (x, z), (nx, nz) in zip(path, nrm):
            ring.append([Vector((x, yr - 0.06, z)), Vector((x, yr + 0.06, z)), Vector((x + 0.06 * nx, yr + 0.05, z + 0.06 * nz)), Vector((x + 0.06 * nx, yr - 0.05, z + 0.06 * nz))])
        g.loft(ring, w, WOOD, True, True, True)
    for sg in (1, -1):   # inwale riser that carries the thwarts
        rr = []
        for y in H.ys[1:-2]:
            z = H.zs(y) - 0.42; x = H.meia(y, z)
            rr.append([Vector((sg * (x - dx), y, z + dz)) for dx, dz in ((0, -0.05), (0.1, -0.05), (0.1, 0.03), (0, 0.03))])
        g.loft(rr, w, WOOD, True, True, True)
    for x in (-0.48, 0.0, 0.48):   # floorboards
        g.box((x, -0.6, 0.3), (0.36, 8.4, 0.05), w, WOOD)
    seats = []
    for k, (y, d) in enumerate(((-HL + 1.45, 1.1), (-0.5, 0.9), (3.4, 0.8))):
        z = H.zs(y) - 0.4; x = H.meia(y, z) + 0.06
        g.box((0, y, z + 0.04), (2 * x, d, 0.09), w, WOOD)
        seats.append(Vector((0 if k else 0.0, y, z + 0.09)))
    for sg in (1, -1):   # oarlocks, cleats
        p = H.borda(0.45, sg, 0.02)
        g.tube(circulo(p + Vector((0, 0, 0.2)), 0.13, Vector((1, 0, 0)), 8, 0, math.pi), 0.025, 5, mt, METAL, caps=False)
        cil(g, p + Vector((0, 0, -0.15)), p + Vector((0, 0, 0.08)), 0.04, mt, METAL, 6)
        cunho(g, H.borda(-HL + 0.6, sg, 0.15), mt, METAL)
    for sg, dy in ((1, 0.0), (-1, 0.35)):   # two oars lying on the thwarts, blades forward
        a = Vector((sg * 0.95, -HL + 2.3 + dy, seats[0].z + 0.1)); b = Vector((sg * 0.75, 4.6 + dy, seats[2].z + 0.12))
        d = (b - a).normalized()
        g.tube([a, a + d * 0.5, b], [0.07, 0.055, 0.05], 7, C(K, "madeira_escura"), WOOD)
        rbox(g, b + d * 0.9, (0.07, 1.8, 0.42), w, WOOD, 2.2, 0.3, Matrix.Rotation(math.atan2(-d.x, d.y), 3, "Z") @ Matrix.Rotation(1.35, 3, "Y"))
    # battery box + cable, bow painter coil, bow eye
    tz = 0.34; g.box((0, -HL + 2.45, tz + 0.25), (0.9, 0.55, 0.5), C(K, "bateria"), TRIM)
    g.box((0, -HL + 2.45, tz + 0.53), (0.95, 0.6, 0.06), C(K, "bateria"), TRIM)
    g.tube([(0.2, -HL + 2.25, tz + 0.55), (0.3, -HL + 1.5, 0.9), (0.15, -HL + 0.6, H.zs(-HL) + 0.25), (0.0, -HL + 0.2, H.zs(-HL) + 0.5)], 0.03, 5, C(K, "mangueira"), TRIM)
    yb = HL - 1.8; zf = H.zk(yb) + 0.15
    g.tube(circulo((0, yb, zf + 0.06), 0.3, (0, 0, 1), 14), 0.05, 6, C(K, "corda"), TRIM, caps=False)
    g.tube([Vector((0.25, yb + 0.15, zf + 0.06)), Vector((0.1, HL - 0.7, H.zs(HL) - 0.2)), Vector((0, HL - 0.2, H.zs(HL) - 0.05))], 0.03, 5, C(K, "corda"), TRIM)
    cunho(g, Vector((0, HL - 0.9, H.zs(HL - 0.9) - 0.12)), mt, METAL, math.pi / 2)
    # driver = boat cushion on the stern thwart; passengers on the rowing and bow thwarts
    drv = Vector((0.0, seats[0].y, seats[0].z)); rbox(g, drv + Vector((0, 0, 0.07)), (1.25, 0.95, 0.14), C(K, "almofada"), SEAT, 4, 0.4)
    MP = Vector((0, -HL - 0.05, H.zs(-HL) + 0.05))
    g.box((0, -HL - 0.06, MP.z - 0.12), (0.5, 0.14, 0.42), mt, METAL)
    return {"seats": [drv + Vector((0, 0, 0.14)), seats[1], seats[2]],
            "motores": [{"tipo": "eletrico", "pivo": MP, "GZ": -0.35, "helice": (0.55, 0.5, 2)}]}


def cockpit_seats_back(H, g, K, y, z, w):
    rbox(g, (0, y, z + 0.17), (w, 1.05, 0.34), C(K, "estofado"), TRIM, 4, 0.35)
    rbox(g, (0, y - 0.5, z + 0.75), (w, 0.25, 0.85), C(K, "estofado"), TRIM, 4, 0.3)


def lay_cabine(H, g, K, P):
    HL = H.HL; mt = C(K, "metal"); wh = C(K, "gel_conves"); fl = P["piso_z"]
    H.placa(g, -HL + 0.12, 1.4, fl, 0.12, C(K, "piso", 1), DECK, n=4)
    yc = 1.2; zd = lambda y: H.zs(y) - 0.08
    H.placa(g, yc, HL - 0.15, zd, 0.14, wh, DECK, n=8)
    g.box((0, yc + 0.02, (fl + zd(yc)) / 2), (2 * H.meia(yc, fl), 0.1, zd(yc) - fl), wh, DECK)   # cuddy bulkhead
    # cabin trunk on the foredeck
    y0, y1 = yc, HL * 0.62; z0 = zd(yc) - 0.02; tr = []
    for z, ins in ((z0, 0), (z0 + 0.7, 0.08), (z0 + 0.86, 0.24), (z0 + 0.92, 0.5)):
        a = H.meia((y0 + y1) / 2, H.zs(0)) - 0.55 - ins; b = (y1 - y0) / 2 - ins
        tr.append(se_ring((0, (y0 + y1) / 2 - ins * 0.4, z), a, b, 24, 5, "xy"))
    g.loft(tr, wh, DECK, True, False, True)
    a0 = H.meia((y0 + y1) / 2, H.zs(0)) - 0.55
    for sg in (1, -1):
        rbox(g, (sg * (a0 - 0.035), (y0 + y1) / 2 - 0.2, z0 + 0.42), (0.1, (y1 - y0) * 0.55, 0.26), C(K, "vidro"), GLASS, 6, 0.3)
        corrimao(g, [Vector((sg * (a0 - 0.45), y, z0 + 0.92)) for y in (y0 + 0.6, (y0 + y1) / 2, y1 - 1.2)], 0.12, C(K, "metal"), METAL, 0.03, 1)
    g.box((0, y1 - 1.0, z0 + 0.93), (1.1, 1.0, 0.06), C(K, "estofado"), TRIM)   # forward hatch
    g.box((0, HL - 1.3, zd(HL - 1.3) + 0.02), (0.9, 0.8, 0.05), C(K, "estofado"), TRIM)   # anchor locker
    g.box((0, y0 - 0.04, z0 + 0.3), (1.0, 0.06, 0.95), C(K, "porta"), TRIM)       # companionway door
    parabrisa(g, y0 + 0.1, H.meia(y0, zd(y0)) - 0.05, zd(y0) + 0.02, 0.72, 0.55, 0.55, C(K, "vidro"), GLASS, mt, METAL)
    # helm (starboard) + passenger seat (port), rear bench
    hx = 1.55; g.box((hx, yc - 0.45, fl + 0.6), (1.3, 0.8, 1.2), wh, DECK)
    rbox(g, (hx, yc - 0.55, fl + 1.25), (1.3, 0.6, 0.18), C(K, "painel"), TRIM, 5, 0.3, Matrix.Rotation(0.5, 3, "X"))
    volante(g, Vector((hx, yc - 0.95, fl + 1.45)), 0.38, (0, -0.85, 0.5), C(K, "painel"), TRIM)
    cil(g, (hx + 0.5, yc - 0.85, fl + 1.2), (hx + 0.5, yc - 1.05, fl + 1.55), 0.035, mt, METAL, 6)
    seats = []
    for sg, mat, col in ((1, SEAT, C(K, "assento")), (-1, TRIM, C(K, "estofado"))):
        p = Vector((sg * hx, -1.4, fl + 1.05)); cil(g, (p.x, p.y, fl), p, 0.1, mt, METAL, 8)
        seats.append(assento(g, p, 1.05, 0.95, col, mat, 0.8))
    zb = fl + 0.75; cockpit_seats_back(H, g, K, -HL + 1.0, fl + 0.4, 2 * H.meia(-HL + 1.0, zb) - 0.2)
    seats += [Vector((-1.3, -HL + 1.0, fl + 0.74)), Vector((1.3, -HL + 1.0, fl + 0.74))]
    # cooler, rod holders, cleats, bow rail, anchor locker
    rbox(g, (0, -2.6, fl + 0.42), (1.7, 1.0, 0.84), C(K, "caixa_termica"), TRIM, 6, 0.12)
    rbox(g, (0, -2.6, fl + 0.88), (1.78, 1.08, 0.14), C(K, "tampa"), TRIM, 6, 0.3)
    for sg in (1, -1):
        for yh in (-HL + 2.2, -HL + 3.6, -0.6):
            porta_vara(g, H.borda(yh, sg, 0.16), sg, mt, METAL)
        cunho(g, H.borda(-HL + 0.7, sg, 0.2), mt, METAL); cunho(g, H.borda(HL - 2.2, sg, 0.25), mt, METAL)
        corrimao(g, [H.borda(y, sg, 0.18) for y in (HL * 0.55, HL * 0.7, HL * 0.83, HL * 0.93)] + [Vector((0, HL - 0.25, H.zs(HL) + 0.02))], 0.65, mt, METAL, 0.035)
    MP = Vector((0, -HL - 0.12, H.zs(-HL) - 0.05))
    g.box((0, -HL - 0.08, MP.z - 0.3), (0.8, 0.18, 0.7), mt, METAL)
    return {"seats": seats, "motores": [{"tipo": "popa", "pivo": MP, "sc": 1.25, "GZ": -0.7, "helice": (1.15, 1.3, 3)}]}


def lay_lancha(H, g, K, P):
    HL = H.HL; mt = C(K, "metal"); fl = P["piso_z"]; cp = C(K, "carpete", 1)
    yf, ya = 1.7, -HL + 3.2
    H.placa(g, ya, yf, fl, 0.12, cp, DECK, n=3)
    zf = lambda y: H.zs(y) - 0.22
    H.placa(g, yf, HL - 0.12, zf, 0.16, cp, DECK, n=8)
    H.placa(g, -HL + 0.12, ya, lambda y: H.zs(y) - 0.26, 0.16, cp, DECK, n=2)
    for yy in (yf, ya):   # deck step faces
        z1 = zf(yf) if yy == yf else H.zs(ya) - 0.26
        g.box((0, yy, (fl + z1) / 2), (2 * H.meia(yy, fl) - 0.02, 0.08, z1 - fl), C(K, "gel_conves"), DECK)
    for yy, xx in ((HL * 0.55, -1.2), (HL * 0.55, 1.2), (-HL + 1.5, 1.6)):   # locker lids with latches
        g.box((xx, yy, zf(yy) + 0.012 if yy > 0 else H.zs(yy) - 0.248), (1.3, 1.6, 0.03), C(K, "carpete", 1), DECK)
        g.box((xx, yy - 0.8, zf(yy) + 0.03 if yy > 0 else H.zs(yy) - 0.23), (0.25, 0.06, 0.04), mt, METAL)
    # consoles: driver starboard (wheel + gauges), passenger port; low tinted screens
    seats = []
    for sg, hx in ((1, 2.0), (-1, -2.0)):
        cy = 0.9; xo = min(H.meia(cy - 0.5, fl + 0.02), H.meia(cy + 0.5, fl + 0.02)) - 0.06   # keep the console inside the V
        g.box(((abs(hx) - 0.8 + xo) / 2 * sg, cy, fl + 0.55), (xo - abs(hx) + 0.8, 1.0, 1.1), C(K, "gel_conves"), DECK)
        rbox(g, (hx, cy - 0.1, fl + 1.15), (1.65, 1.0, 0.16), C(K, "painel"), TRIM, 5, 0.3, Matrix.Rotation(0.35, 3, "X"))
        G = [[Vector((hx - 0.8 + 1.6 * i / 4, cy + 0.2 - 0.35 * j - 0.08 * abs(i - 2), fl + 1.25 + 0.42 * j)) for j in range(2)] for i in range(5)]
        g.sheet(G, lambda i, j: Vector((0, 0.012, 0.004)), C(K, "vidro"), GLASS)
        if sg == 1:
            volante(g, Vector((hx, cy - 0.62, fl + 1.28)), 0.36, (0, -0.8, 0.6), C(K, "painel"), TRIM)
            for k in range(3): disco(g, (hx - 0.45 + 0.3 * k, cy - 0.3, fl + 1.3), 0.09, (0, -0.4, 1), 0.02, C(K, "vidro"), GLASS, 10)
            cil(g, (hx + 0.62, cy - 0.5, fl + 1.2), (hx + 0.62, cy - 0.7, fl + 1.55), 0.035, mt, METAL, 6)
        else:
            g.tube([Vector((hx - 0.6, cy - 0.55, fl + 1.25)), Vector((hx, cy - 0.65, fl + 1.32)), Vector((hx + 0.6, cy - 0.55, fl + 1.25))], 0.04, 6, mt, METAL)
    sz = fl + 0.45
    seats.append(assento(g, Vector((2.0, -0.85, sz)), 1.25, 1.05, C(K, "assento"), SEAT, 1.0))
    for x in (-2.0, 0.0):
        seats.append(assento(g, Vector((x, -0.85, sz)), 1.25 if x else 1.0, 1.05, C(K, "estofado"), TRIM, 0.75))
    g.box((0, -0.85, fl + 0.22), (2 * min(H.meia(-1.3, fl + 0.02), H.meia(-0.4, fl + 0.02)) - 0.12, 0.9, 0.44), C(K, "gel_conves"), DECK)
    # pedestal seats on the casting decks
    for yy, zz in ((HL * 0.42, zf(HL * 0.42)), (-HL + 1.6, H.zs(-HL + 1.6) - 0.26)):
        cil(g, (0, yy, zz), (0, yy, zz + 0.75), 0.07, mt, METAL, 8); cil(g, (0, yy, zz), (0, yy, zz + 0.04), 0.3, mt, METAL, 10)
        seats.append(assento(g, Vector((0, yy, zz + 0.75)), 1.0, 0.9, C(K, "estofado"), TRIM, 0.55, math.pi if yy > 0 else 0.0))
    # bow trolling motor (stowed: shaft along the deck, pod aft, head at the bow mount)
    yb = HL - 0.9; zb = zf(yb)
    g.box((0.9, yb, zb + 0.08), (0.5, 0.9, 0.14), C(K, "painel"), TRIM)
    cil(g, (0.9, yb, zb + 0.3), (0.9, yb - 4.2, zb + 0.3), 0.06, C(K, "painel"), TRIM, 8)
    rbox(g, (0.9, yb + 0.25, zb + 0.33), (0.45, 0.6, 0.3), C(K, "painel"), TRIM, 4, 0.35)
    elipsoide(g, Vector((0.9, yb - 4.25, zb + 0.32)), 0.15, 0.45, 0.15, C(K, "painel"), TRIM, 10, 6)
    g.box((0.9, yb - 4.25, zb + 0.08), (0.4, 0.3, 0.14), mt, METAL)
    for sg in (1, -1):
        cunho(g, H.borda(-HL + 0.9, sg, 0.22), mt, METAL); cunho(g, H.borda(HL - 3.0, sg, 0.25), mt, METAL)
        for yh in (-HL + 2.4, -0.2):
            porta_vara(g, H.borda(yh, sg, 0.18), sg, mt, METAL)
    disco(g, (0, HL - 0.35, H.zs(HL) + 0.02), 0.1, (0, 0, 1), 0.08, C(K, "luz_nav"), TRIM, 8)
    MP = Vector((0, -HL - 0.55, H.zs(-HL) - 0.2))
    g.box((0, -HL - 0.28, MP.z - 0.2), (0.9, 0.5, 0.75), mt, METAL)   # jack plate
    return {"seats": seats, "motores": [{"tipo": "popa", "pivo": MP, "sc": 1.75, "GZ": -0.7, "helice": (1.45, 1.8, 3)}]}


def lay_traineira(H, g, K, P):
    HL = H.HL; mt = C(K, "metal"); dk = P["piso_z"]; wh = C(K, "casaria")
    H.placa(g, -HL + 0.14, HL - 0.5, lambda y: dk + 0.6 * H.u(y) ** 3, 0.2, C(K, "piso", 1), DECK, n=8)
    # wheelhouse
    y0, y1, w = 0.6, 6.6, 2.9; z0, z1 = dk, dk + 3.3
    Q, ct = casa(g, y0, y1, w, w - 0.2, z0, z1, 0.55, 0.0, wh, DECK)
    rbox(g, (0, (y0 + y1) / 2 - 0.15, z1 + 0.12), (2 * w + 0.5, y1 - y0 + 0.2, 0.26), wh, DECK, 8, 0.3)
    cg, cf = C(K, "vidro"), C(K, "moldura")
    janelas(g, Q["frente"], ct, ((0.06, 0.3), (0.37, 0.63), (0.7, 0.94)), 0.55, 0.88, cg, cf)
    for sd in ("bb", "be"):
        janelas(g, Q[sd], ct, ((0.5, 0.68), (0.74, 0.92)), 0.55, 0.86, cg, cf)
        painel(g, Q[sd], ct, 0.08, 0.36, 0.02, 0.9, 0.0, 0.03, C(K, "porta"), TRIM)
        painel(g, Q[sd], ct, 0.12, 0.32, 0.6, 0.82, 0.0, 0.045, cg, GLASS)
    painel(g, Q["tras"], ct, 0.3, 0.7, 0.45, 0.85, 0.0, 0.03, cg, GLASS)
    for sg in (1, -1):   # lifebuoys on the wheelhouse sides
        boia_salva(g, Vector((sg * (w - 0.05), 2.6, dk + 1.7)), (sg, 0, 0), 0.5, 0.13, C(K, "boia"), C(K, "branco"), TRIM)
    # helm inside (visible through the windows)
    g.box((0, y1 - 0.9, dk + 0.6), (3.8, 0.7, 1.2), C(K, "painel"), TRIM)
    volante(g, Vector((1.1, y1 - 1.35, dk + 1.45)), 0.5, (0, -1, 0.15), C(K, "madeira_escura"), TRIM)
    seats = []
    p = Vector((1.1, y1 - 2.4, dk + 1.05)); cil(g, (p.x, p.y, dk), p, 0.1, mt, METAL, 8)
    seats.append(assento(g, p, 1.0, 0.95, C(K, "assento"), SEAT, 0.8))
    p = Vector((-1.2, y1 - 2.6, dk + 0.75)); g.box((p.x, p.y, dk + 0.37), (1.2, 1.0, 0.74), C(K, "painel"), TRIM)
    seats.append(assento(g, p, 1.2, 1.0, C(K, "estofado"), TRIM, 0.7))
    # mast with crosstree, lights, radar dome, antennas, floodlights
    mz = z1 + 0.25; mx = 0.0; my = 3.0
    cil(g, (mx, my, mz), (mx, my, mz + 6.4), 0.14, mt, METAL, 8)
    cil(g, (-1.6, my, mz + 4.3), (1.6, my, mz + 4.3), 0.07, mt, METAL, 6)
    for sg, cn in ((1, "luz_verde"), (-1, "luz_verm")):
        g.box((sg * 1.55, my, mz + 4.5), (0.18, 0.18, 0.3), C(K, cn), TRIM)
        cil(g, (sg * 1.6, my, mz + 4.3), (sg * 2.7, -HL + 1.5, H.zs(-HL) + 0.1), 0.02, C(K, "cabo"), TRIM, 4, False)
    g.box((mx, my + 0.2, mz + 6.5), (0.2, 0.2, 0.25), C(K, "branco"), TRIM)
    elipsoide(g, Vector((1.4, 1.6, mz + 0.45)), 0.6, 0.6, 0.3, C(K, "branco"), TRIM, 14, 5)
    cil(g, (1.4, 1.6, mz), (1.4, 1.6, mz + 0.3), 0.1, mt, METAL, 6)
    for sg in (1, -1):
        cil(g, (sg * 2.4, 1.0, mz), (sg * 2.4, 1.0, mz + 3.2), 0.035, C(K, "branco"), TRIM, 6)
        rbox(g, (sg * 2.6, y1 - 0.35, mz + 0.25), (0.45, 0.3, 0.35), C(K, "painel"), TRIM, 4, 0.2)
        cil(g, (0, my, mz + 6.0), (sg * 0.6, y1 - 0.5, mz + 0.1), 0.02, C(K, "cabo"), TRIM, 4, False)
    # net gantry (A-frame) at the stern, nets hanging, blocks
    gy = -HL + 1.6; gz = dk + 5.2; gw = H.meia(gy, dk) - 0.25
    for sg in (1, -1):
        g.tube([Vector((sg * gw, gy - 0.7, dk)), Vector((sg * (gw - 0.25), gy, gz))], 0.16, 8, C(K, "portico"), METAL)
        g.tube([Vector((sg * gw, gy + 0.9, dk)), Vector((sg * (gw - 0.25), gy, gz))], 0.14, 8, C(K, "portico"), METAL)
        g.tube([Vector((sg * gw, gy - 0.4, dk + 2.2)), Vector((sg * gw, gy + 0.55, dk + 2.2))], 0.08, 6, C(K, "portico"), METAL)
    cil(g, (-gw + 0.1, gy, gz), (gw - 0.1, gy, gz), 0.17, C(K, "portico"), METAL, 8)
    for k, x in enumerate((-1.8, -0.4, 1.2)):
        top = Vector((x, gy - 0.15, gz - 0.25)); L_ = 2.6 + 0.4 * (k % 2)
        rings = []
        for j, (dz, r) in enumerate(((0, 0.12), (0.4, 0.38), (1.1, 0.5), (1.8, 0.46), (L_ - 0.2, 0.33), (L_, 0.12))):
            rings.append([top + Vector((r * math.cos(t) * (1 + 0.15 * math.sin(3 * t + k)), 0.85 * r * math.sin(t), -dz)) for t in (2 * math.pi * q / 10 for q in range(10))])
        g.loft(rings, C(K, "rede", 1), TRIM, True, True, True)
        g.box(top + Vector((0, 0, 0.18)), (0.25, 0.25, 0.35), C(K, "moldura"), METAL)
    # winch: base + two drums with flanges, cable to the gantry
    wy = -1.6; wz = dk
    g.box((0, wy, wz + 0.35), (2.6, 1.1, 0.7), C(K, "guincho"), METAL)
    g.box((0.95, wy - 0.1, wz + 1.0), (0.6, 0.7, 0.7), C(K, "guincho"), METAL)
    for x in (-0.75, 0.25):
        cil(g, (x - 0.38, wy, wz + 1.05), (x + 0.38, wy, wz + 1.05), 0.36, C(K, "cabo_aco"), METAL, 12)
        for dx in (-0.42, 0.42): cil(g, (x + dx - 0.04, wy, wz + 1.05), (x + dx + 0.04, wy, wz + 1.05), 0.55, C(K, "guincho"), METAL, 12)
        cil(g, (x, wy - 0.3, wz + 1.3), (x * 0.5, gy + 0.1, gz - 0.1), 0.03, C(K, "cabo_aco"), METAL, 4, False)
    # fish crates, bitts, buoys on the hull sides, bulwark rail
    for k, (x, y) in enumerate(((-2.4, -HL + 3.6), (-2.4, -HL + 4.6), (2.3, -HL + 4.0))):
        g.box((x, y, dk + 0.28 + 0.56 * (k == 1)), (1.1, 0.85, 0.55), C(K, "caixa1" if k != 2 else "caixa2"), TRIM)
    for sg in (1, -1):
        for yy in (-HL + 0.8, HL - 3.0):
            for d in (-0.25, 0.25): cil(g, (sg * (H.meia(yy, dk) - 0.4), yy + d, dk), (sg * (H.meia(yy, dk) - 0.4), yy + d, dk + 0.5), 0.12, mt, METAL, 8)
        for yy in (-HL + 5.0, 0.0, 7.5):
            b = H.borda(yy, sg, -0.12); hz = H.zs(yy) - 1.1
            elipsoide(g, Vector((b.x + sg * 0.2, yy, hz)), 0.34, 0.34, 0.48, C(K, "boia_casco"), TRIM, 10, 6)
            cil(g, Vector((b.x + sg * 0.2, yy, hz + 0.45)), b + Vector((0, 0, 0.1)), 0.025, C(K, "cabo"), TRIM, 4, False)
    # crew bench along the port bulwark (passengers 2-3)
    g.box((-H.meia(-HL + 6.5, dk + 0.6) + 0.45, -HL + 6.7, dk + 0.3), (0.8, 2.6, 0.6), C(K, "caixa2"), TRIM)
    bx = -H.meia(-HL + 6.5, dk + 0.6) + 0.45
    seats += [Vector((bx, -HL + 6.1, dk + 0.6)), Vector((bx, -HL + 7.3, dk + 0.6))]
    # inboard: rudder steers (Motor), propeller on the shaft (fixed to the hull)
    MP = Vector((0, -HL + 0.55, 1.5)); HUB = Vector((0, -HL + 1.45, -0.05))
    cil(g, HUB + Vector((0, 0.15, 0)), HUB + Vector((0, 2.6, 0.45)), 0.09, mt, METAL, 8)
    return {"seats": seats, "motores": [{"tipo": "interno", "pivo": MP, "hub": HUB, "helice": (1.5, 1.3, 4)}]}


def lay_vip_esportiva(H, g, K, P):
    HL = H.HL; ch = C(K, "cromo"); fl = P["piso_z"]; wh = C(K, "gel_conves")
    H.placa(g, -HL + 0.12, HL - 3.0, fl, 0.12, C(K, "piso", 1), DECK, n=6)
    zf = lambda y: H.zs(y) - 0.5
    H.placa(g, HL - 3.0, HL - 0.12, zf, 0.14, C(K, "piso", 1), DECK, n=5)
    g.box((0, HL - 3.0, (fl + zf(HL - 3.0)) / 2), (2 * H.meia(HL - 3.0, fl), 0.08, zf(HL - 3.0) - fl), wh, DECK)
    # centre console + windscreen + wheel, console front seat
    cy, cw, cd = 0.9, 2.6, 2.1
    rbox(g, (0, cy, fl + 1.0), (cw, cd, 2.0), wh, DECK, 7, 0.05)
    rbox(g, (0, cy - 0.35, fl + 2.05), (cw - 0.1, 1.3, 0.2), C(K, "painel"), TRIM, 7, 0.3, Matrix.Rotation(0.35, 3, "X"))
    parabrisa(g, cy + 0.55, cw / 2 - 0.05, fl + 2.05, 0.75, 0.6, 0.4, C(K, "vidro"), GLASS, ch, CHROME)
    volante(g, Vector((0.35, cy - 0.95, fl + 2.15)), 0.36, (0, -0.8, 0.6), C(K, "painel"), TRIM)
    for k in range(2): rbox(g, (-0.45 + 0.4 * k, cy - 0.55, fl + 2.2), (0.32, 0.03, 0.22), C(K, "vidro"), GLASS, 6, 0.2, Matrix.Rotation(0.35, 3, "X"))
    rbox(g, (0, cy + cd / 2 + 0.45, fl + 0.4), (cw - 0.3, 0.8, 0.8), wh, DECK, 6, 0.1)
    rbox(g, (0, cy + cd / 2 + 0.45, fl + 0.88), (cw - 0.2, 0.85, 0.18), C(K, "estofado"), TRIM, 5, 0.4)
    rbox(g, (0, cy + cd / 2 + 0.1, fl + 1.35), (cw - 0.4, 0.22, 0.75), C(K, "estofado"), TRIM, 5, 0.3)
    seats = []
    # leaning post: frame + two seats (driver starboard), tackle drawers
    py = -1.6; g.box((0, py, fl + 0.5), (2.6, 1.0, 1.0), wh, DECK)
    seats.append(assento(g, Vector((0.65, py, fl + 1.0)), 1.15, 0.95, C(K, "assento"), SEAT, 0.8))
    seats.append(assento(g, Vector((-0.65, py, fl + 1.0)), 1.15, 0.95, C(K, "estofado"), TRIM, 0.8))
    for k in range(3): g.box((0, py - 0.52, fl + 0.2 + 0.27 * k), (1.6, 0.04, 0.2), C(K, "painel"), TRIM)
    # T-top: four chrome legs, hardtop, rocket-launcher rod holders, light
    tz = fl + 4.9; ty0, ty1 = py - 0.3, cy + 0.9
    for sx in (-1.25, 1.25):
        for yy in (ty0, ty1):
            g.tube([Vector((sx, yy, fl + (2.0 if yy == ty1 else 1.0))), Vector((sx * 1.05, yy, tz - 1.2)), Vector((sx * 1.1, yy, tz))], 0.07, 8, ch, CHROME)
        cil(g, (sx * 1.1, ty0, tz - 0.05), (sx * 1.1, ty1, tz - 0.05), 0.06, ch, CHROME, 6)
    rbox(g, (0, (ty0 + ty1) / 2, tz + 0.1), (3.4, ty1 - ty0 + 1.2, 0.22), wh, DECK, 8, 0.3)
    for k in range(5): porta_vara(g, Vector((-1.2 + 0.6 * k, ty0 - 0.45, tz + 0.2)), 0, ch, CHROME, (0, -0.3, 1))
    disco(g, (0, (ty0 + ty1) / 2, tz - 0.02), 0.22, (0, 0, -1), 0.04, C(K, "vidro"), GLASS, 10)
    # bow seating (U lounge), cooler-seat aft, bow rail, rod holders, cleats, swim ladder
    zb = zf(HL - 3.0)
    for sg in (1, -1):
        rbox(g, (sg * (H.meia(HL - 4.6, zb) - 0.4), HL - 4.6, zb + 0.18), (0.75, 2.4, 0.36), C(K, "estofado"), TRIM, 5, 0.4)
    seats.append(Vector((-H.meia(HL - 4.6, zb) + 0.4, HL - 4.6, zb + 0.36)))
    seats.append(Vector((0, cy + cd / 2 + 0.45, fl + 0.97)))
    for sg in (1, -1):
        corrimao(g, [H.borda(y, sg, 0.18) for y in (HL * 0.3, HL * 0.48, HL * 0.64, HL * 0.78, HL * 0.9)] + [Vector((0, HL - 0.3, H.zs(HL) + 0.02))], 0.8, ch, CHROME, 0.04)
        for yh in (-HL + 1.6, -HL + 3.0, -HL + 4.4): porta_vara(g, H.borda(yh, sg, 0.17), sg, ch, CHROME)
        cunho(g, H.borda(-HL + 0.8, sg, 0.22), ch, CHROME); cunho(g, H.borda(HL - 2.0, sg, 0.25), ch, CHROME)
    rbox(g, (0, -HL + 1.5, fl + 0.4), (1.6, 0.9, 0.8), C(K, "tampa"), TRIM, 6, 0.15)
    for sg in (1, -1): cil(g, (sg * 2.6 + 0.0, -HL - 0.1, H.zs(-HL) - 0.6), (sg * 2.6, -HL - 0.1, H.zs(-HL) + 0.6), 0.04, ch, CHROME, 6)
    mz = H.zs(-HL) - 0.1
    motores = []
    for x in (1.35, -1.35):
        MP = Vector((x, -HL - 0.45, mz)); g.box((x, -HL - 0.22, mz - 0.25), (0.7, 0.5, 0.7), C(K, "metal"), METAL)
        motores.append({"tipo": "popa", "pivo": MP, "sc": 1.55, "GZ": -0.75, "helice": (1.35, 1.7, 3)})
    return {"seats": seats, "motores": motores}


def lay_vip_exploracao(H, g, K, P):
    HL = H.HL; mt = C(K, "metal"); fl = P["piso_z"]; ph = C(K, "casaria")
    H.placa(g, -HL + 0.12, HL - 0.15, lambda y: fl + 1.2 * max(H.u(y) - 0.75, 0) ** 1.5, 0.14, C(K, "piso", 1), DECK, n=8)
    # pilothouse (welded plate): big raked windscreen panes, side windows, rear door
    y0, y1, w = -1.8, 3.4, H.meia(0.8, fl + 1) - 0.35; z0, z1 = fl, fl + 3.6
    w0 = min(w, H.meia(y0, z0 + 0.02), H.meia(y1, z0 + 0.02)) - 0.05   # base inside the hull
    Q, ct = casa(g, y0, y1, w0, w - 0.25, z0, z1, 1.0, 0.1, ph, DECK)
    cg, cf = C(K, "vidro"), C(K, "moldura")
    janelas(g, Q["frente"], ct, ((0.04, 0.33), (0.36, 0.64), (0.67, 0.96)), 0.42, 0.95, cg, cf)
    for sd in ("bb", "be"): janelas(g, Q[sd], ct, ((0.08, 0.46), (0.52, 0.86)), 0.45, 0.9, cg, cf)
    painel(g, Q["tras"], ct, 0.3, 0.7, 0.02, 0.92, 0.0, 0.03, cf, TRIM)
    painel(g, Q["tras"], ct, 0.36, 0.64, 0.45, 0.85, 0.0, 0.05, cg, GLASS)
    ry0, ry1 = y0 - 0.25, y1 - 0.75
    rbox(g, (0, (ry0 + ry1) / 2, z1 + 0.1), (2 * w + 0.4, ry1 - ry0, 0.2), ph, DECK, 9, 0.3)
    # roof rack + kayak + straps, searchlight, antennas
    rz = z1 + 0.2
    for sx in (-w + 0.2, w - 0.2):
        cil(g, (sx, ry0 + 0.3, rz + 0.35), (sx, ry1 - 0.3, rz + 0.35), 0.06, C(K, "rack"), METAL, 6)
    for yy in (ry0 + 0.5, (ry0 + ry1) / 2, ry1 - 0.5):
        cil(g, (-w + 0.2, yy, rz + 0.35), (w - 0.2, yy, rz + 0.35), 0.06, C(K, "rack"), METAL, 6)
        for sx in (-w + 0.2, w - 0.2): cil(g, (sx, yy, rz), (sx, yy, rz + 0.35), 0.05, C(K, "rack"), METAL, 6)
    kx, kz, kl = -0.55, rz + 0.62, 9.2; rings = []
    for j in range(11):
        t = j / 10; yk = (ry0 + ry1) / 2 - kl / 2 + kl * t; s_ = math.sin(math.pi * t) ** 0.6
        rings.append(se_ring((kx, yk, kz), 0.42 * s_ + 0.02, 0.22 * s_ + 0.02, 10, 2.4, "xz"))
    g.loft(rings, C(K, "caiaque"), TRIM, True, True, True)
    g.tube(circulo((kx, (ry0 + ry1) / 2 - 0.4, kz + 0.2), 0.3, (0, 0, 1), 12), 0.04, 5, C(K, "painel"), TRIM, caps=False)
    for yy in (ry0 + 0.5, ry1 - 0.5): g.tube(circulo((kx, yy, kz), 0.47, (0, 1, 0), 10, math.pi, 2 * math.pi), 0.025, 4, C(K, "painel"), TRIM, caps=False)
    sl = Vector((0.9, ry1 - 0.25, rz + 0.3))
    cil(g, sl - Vector((0, 0, 0.3)), sl - Vector((0, 0, 0.1)), 0.1, mt, METAL, 8)
    g.tube(circulo(sl, 0.26, (1, 0, 0), 8, 0, math.pi), 0.03, 5, mt, METAL, caps=False)
    cil(g, sl + Vector((0, -0.25, 0)), sl + Vector((0, 0.2, 0)), 0.24, C(K, "painel"), TRIM, 12)
    disco(g, sl + Vector((0, 0.2, 0)), 0.2, (0, 1, 0), 0.03, C(K, "lente"), GLASS, 12)
    for sx in (-w + 0.1, w - 0.1):
        cil(g, (sx, ry0 + 0.2, rz), (sx, ry0 + 0.2, rz + 0.25), 0.06, mt, METAL, 6)
        cil(g, (sx, ry0 + 0.2, rz + 0.25), (sx * 0.95, ry0 + 0.1, rz + 4.2), 0.03, C(K, "branco"), TRIM, 6)
    cil(g, (w - 0.5, ry1 - 0.2, rz), (w - 0.5, ry1 - 0.2, rz + 0.18), 0.12, C(K, "branco"), TRIM, 8)
    # helm inside, seats; aft bench; bow rail, anchor roller, fenders, cleats
    g.box((0, y1 - 1.3, fl + 0.55), (2 * w - 0.4, 0.6, 1.1), C(K, "painel"), TRIM)
    volante(g, Vector((1.1, y1 - 1.7, fl + 1.35)), 0.36, (0, -0.85, 0.5), C(K, "painel"), TRIM)
    seats = []
    for sg, mat, col in ((1, SEAT, C(K, "assento")), (-1, TRIM, C(K, "estofado"))):
        p = Vector((sg * 1.1, 0.0, fl + 1.0)); cil(g, (p.x, p.y, fl), p, 0.1, mt, METAL, 8)
        seats.append(assento(g, p, 1.05, 0.95, col, mat, 0.8))
    g.box((0, -HL + 1.1, fl + 0.3), (2 * H.meia(-HL + 1.1, fl + 0.6) - 0.1, 1.0, 0.6), ph, DECK)
    rbox(g, (0, -HL + 1.1, fl + 0.68), (2 * H.meia(-HL + 1.1, fl + 0.6) - 0.3, 1.0, 0.16), C(K, "estofado"), TRIM, 5, 0.4)
    seats += [Vector((-1.4, -HL + 1.1, fl + 0.76)), Vector((1.4, -HL + 1.1, fl + 0.76))]
    for sg in (1, -1):
        corrimao(g, [H.borda(y, sg, 0.2) for y in (HL * 0.38, HL * 0.55, HL * 0.7, HL * 0.84)] + [Vector((sg * 0.3, HL - 0.6, H.zs(HL) + 0.02))], 0.75, mt, METAL, 0.05, 1)
        cunho(g, H.borda(-HL + 0.8, sg, 0.24), mt, METAL); cunho(g, H.borda(HL - 2.4, sg, 0.26), mt, METAL)
        for yy in (-HL + 3.0, 1.5):
            b = H.borda(yy, sg, -0.15); elipsoide(g, Vector((b.x + sg * 0.12, yy, H.zs(yy) - 0.85)), 0.22, 0.22, 0.55, C(K, "defensa"), TRIM, 10, 6)
        porta_vara(g, H.borda(-HL + 2.4, sg, 0.2), sg, mt, METAL)
    g.box((0, HL - 0.1, H.zs(HL) - 0.02), (0.35, 0.9, 0.18), mt, METAL)
    cil(g, (-0.12, HL + 0.25, H.zs(HL) + 0.02), (0.12, HL + 0.25, H.zs(HL) + 0.02), 0.1, C(K, "painel"), TRIM, 8)
    MP = Vector((0, -HL - 0.55, H.zs(-HL) - 0.15))
    g.box((0, -HL - 0.28, MP.z - 0.3), (1.0, 0.5, 0.9), mt, METAL)
    return {"seats": seats, "motores": [{"tipo": "popa", "pivo": MP, "sc": 1.65, "GZ": -0.75, "helice": (1.4, 1.7, 3)}]}


LAYOUT = {"canoa": lay_canoa, "cabine": lay_cabine, "lancha": lay_lancha, "traineira": lay_traineira,
          "vip_esportiva": lay_vip_esportiva, "vip_exploracao": lay_vip_exploracao}


# ------------------------------------------------------------------ baked texture graphs -----------------------------
def graphs(H, P, K, band_z):
    HL, L = H.HL, H.L; wl = P["linha_dagua"]; dg = P.get("desgaste", 0.5); fin = P.get("acabamento", "gel")

    def g_casco(T):
        x, y, z = T.pos(); u = ((y + HL) / L).clamp(); zs = P["pontal"] + P["tosamento"] * (u ** 2.2); dz = zs - z
        col = K["casco"]
        if fin == "aluminio":   # brushed plate + weld seams every plate width and along the chine line
            col = T.mul(col, T.noise(T.vec(x * 0.6, y * 0.08, z * 18), 3, 6) * 0.22 + 0.86)
            sy = ((y / 2.4 + 0.5).fract() - 0.5).abs() * 2.4; sz = ((z / 1.1 + 0.5).fract() - 0.5).abs() * 1.1
            seam = sy.min(sz).ss(0.035, 0.0)
            col = T.mix(seam * 0.55, col, (0.32, 0.33, 0.33, 1)); col = T.mix(sy.min(sz).ss(0.012, 0.0) * 0.5, col, (0.75, 0.76, 0.78, 1))
        if fin == "madeira":   # paint over planks: grain telegraphs through
            col = T.mul(col, T.wave(T.vec(x * 0.1, y * 2.5, z * 3), 1.6, 9, 4, "Y") * 0.12 + 0.92)
        if "faixa2" in K:
            a0, a1 = P["faixa2_z"]; d = dz - P.get("faixa2_incl", 0.0) * u
            col = T.mix(d.ss(a0 - 0.01, a0 + 0.01) * d.ss(a1 + 0.01, a1 - 0.01), col, K["faixa2"])
        if "faixa3" in K:   # thin pin stripe above the accent band
            d = dz - P.get("faixa2_incl", 0.0) * u; a = P["faixa2_z"][0] - 0.08
            col = T.mix(d.ss(a - 0.035, a - 0.025) * d.ss(a + 0.035, a + 0.025), col, K["faixa3"])
        hb = P.get("faixa_h", 0.12)
        if "faixa" in K:
            col = T.mix(z.ss(wl + 0.05, wl + 0.06) * z.ss(wl + 0.07 + hb, wl + 0.06 + hb), col, K["faixa"])
        fz = wl + P.get("fundo_sobe", 0.0); fy = fz + P.get("fundo_incl", 0.0) * u
        col = T.mix((z - fy).ss(0.06, 0.05), col, K["fundo"])
        col = T.mul(col, T.noise(T.vec(x * 0.5, y * 0.2, z * 0.5), 1.2, 5) * (0.1 + 0.2 * dg) + (0.95 - 0.1 * dg))
        chalk = T.noise(T.vec(x, y * 0.3, z * 2), 5.0, 6).ss(0.5, 0.75) * z.ss(wl + 0.4, wl + 1.4) * 0.3 * dg
        col = T.mix(chalk, col, T.mix(0.35, col, K.get("giz", (0.8, 0.8, 0.78, 1))))
        n1 = T.noise(T.vec(x * 1.3, y * 0.9, z * 1.6), 3.6, 12, 0.68)
        edge = (z - zs + 0.18).ss(0.0, 0.18) * 0.26 + (y - HL + 1.5).ss(0.0, 1.5) * 0.12 + (z - wl).abs().ss(0.12, 0.0) * 0.1
        thr = 0.9 - 0.2 * dg
        wear = (n1 + edge).ss(thr, thr + 0.03)
        scr = T.noise(T.vec(x * 2, y * 0.5, z * 30), 3.0, 2).ss(0.71, 0.74) * T.noise(T.vec(x, y, z), 1.5, 2).ss(0.5, 0.6) * dg
        col = T.mix(wear.max(scr * 0.85), col, K["base"])
        streak = T.noise(T.vec(x * 2.5, y * 2.5, z * 0.12), 3, 4).ss(0.56, 0.8) * z.ss(wl, wl + 0.6) * (0.25 + 0.45 * dg)
        col = T.mix(streak, col, K.get("escorrido", K["sujeira"]))
        grime = z.ss(wl + 0.16, wl - 0.12) * z.ss(wl - 0.5, wl - 0.2) * (T.noise(T.vec(x, y * 0.6, z * 4), 3, 4) * 0.5 + 0.5)
        col = T.mix(grime * (0.35 + 0.45 * dg), col, K["sujeira"])
        return T.mul(col, T.ao(0.9, 16) * 0.5 + 0.5)

    def g_deck(T):
        x, y, z = T.pos(); base, fl = T.attr(); piso = P.get("piso", "antiderrapante")
        if piso == "carpete":
            pat = T.mul(base, T.noise(T.vec(x, y, z), 90, 2) * 0.3 + 0.82)
            pat = T.mul(pat, T.noise(T.vec(x, y, z), 2.5, 4).ss(0.3, 0.7) * 0.15 + 0.9)
        elif piso == "chapa":   # diamond checker plate
            a = ((x + y) * 3.2).fract() - 0.5; b = ((x - y) * 3.2).fract() - 0.5
            dia = (a.abs() * 2.2 + b.abs() * 0.6).ss(0.25, 0.15)
            pat = T.mix(dia * 0.45, base, (0.62, 0.62, 0.6, 1))
        else:   # moulded non-skid dots
            dots = T.voronoi(T.vec(x, y, z * 0.2), 22).ss(0.22, 0.12)
            pat = T.mul(base, 0.93 - dots * 0.12)
        col = T.mix(fl, base, pat)
        col = T.mul(col, T.noise(T.vec(x * 0.8, y * 0.8, z), 2, 5) * (0.08 + 0.12 * dg) + 0.96 - 0.06 * dg)
        dirt = T.noise(T.vec(x * 1.5, y * 1.5, z * 1.5), 2.2, 6).ss(0.55, 0.8) * (0.2 + 0.4 * dg)
        col = T.mix(dirt, col, K["sujeira"])
        if "ferrugem" in K:
            rust = T.noise(T.vec(x * 3, y * 3, z * 0.25), 3, 5).ss(0.62, 0.8) * 0.6 + T.noise(T.vec(x * 4, y * 4, z * 4), 6, 3).ss(0.7, 0.75) * 0.6
            col = T.mix(rust.clamp(), col, K["ferrugem"])
        return T.mul(col, T.ao(0.8, 16) * 0.55 + 0.45)

    def g_trim(T):
        x, y, z = T.pos(); base, fl = T.attr()
        col = T.mul(base, T.noise(T.vec(x, y, z), 4, 6) * 0.16 + 0.92)
        a = ((x + z) * 7).fract() - 0.5; b = ((x - z) * 7).fract() - 0.5; c = ((y + z) * 7).fract() - 0.5
        net = a.abs().min(b.abs()).min(c.abs()).ss(0.1, 0.03)
        col = T.mix(fl * (1 - net) * 0.75, col, (0.02, 0.025, 0.05, 1))
        col = T.mix(T.noise(T.vec(x * 2, y * 2, z * 2), 2, 6).ss(0.62, 0.8) * (0.15 + 0.3 * dg), col, K["sujeira"])
        return T.mul(col, T.ao(0.5, 16) * 0.55 + 0.45)

    def g_metal(T):
        x, y, z = T.pos(); base, _ = T.attr()
        col = T.mul(base, T.noise(T.vec(x * 2, y * 2, z * 2), 4, 8) * 0.25 + 0.85)
        spots = T.noise(T.vec(x, y, z), 9, 4).ss(0.68, 0.76) * (0.15 + 0.4 * dg)
        col = T.mix(spots, col, K.get("ferrugem", (0.2, 0.17, 0.12, 1)))
        return T.mul(col, T.ao(0.5, 16) * 0.55 + 0.45)

    def g_cromo(T):
        x, y, z = T.pos(); base, _ = T.attr()
        col = T.mul(base, T.noise(T.vec(x * 3, y * 3, z * 3), 5, 4) * 0.12 + 0.9)
        return T.mul(col, T.ao(0.4, 8) * 0.3 + 0.7)

    def g_vidro(T):
        x, y, z = T.pos(); base, _ = T.attr()
        col = T.mul(base, T.noise(T.vec(x * 0.5, y * 0.5, z * 2), 2, 3) * 0.3 + 0.85)
        salt = T.noise(T.vec(x * 6, y * 6, z * 6), 4, 6).ss(0.62, 0.78) * 0.35
        return T.mix(salt, col, (0.55, 0.58, 0.58, 1))

    def g_madeira(T):
        x, y, z = T.pos(); base, _ = T.attr()
        gr = T.wave(T.vec(x * 0.12, y * 3.0, z * 3.0), 2.2, 11, 5, "Y").ss(0.15, 0.85)
        col = T.mix(gr, T.mul(base, 0.45), base)
        col = T.mul(col, T.noise(T.vec(x * 0.3, y * 6, z * 6), 3, 6) * 0.35 + 0.8)
        weather = T.noise(T.vec(x * 0.8, y * 2, z), 2, 5).ss(0.5, 0.7) * (0.2 + 0.4 * dg)
        col = T.mix(weather, col, (0.34, 0.31, 0.27, 1))
        return T.mul(col, T.ao(0.5, 16) * 0.55 + 0.45)

    def g_assento(T):
        x, y, z = T.pos(); base, _ = T.attr()
        col = T.mul(base, T.noise(T.vec(x * 3, y * 3, z * 3), 6, 4) * 0.12 + 0.93)
        q = ((y / 0.28).fract() - 0.5).abs().ss(0.04, 0.0) * 0.35 + ((z / 0.28).fract() - 0.5).abs().ss(0.04, 0.0) * 0.2
        col = T.mul(col, 1.0 - q)
        return T.mul(col, T.ao(0.4, 16) * 0.5 + 0.5)

    def g_motor(T):
        x, y, z = T.pos(); base, fl = T.attr()
        col = T.mul(base, T.noise(T.vec(x, y, z), 3, 6) * 0.14 + 0.93)
        st = (z - band_z).ss(-0.07, -0.06) * (z - band_z).ss(0.07, 0.06) * fl
        col = T.mix(st, col, K["faixa_motor"])
        col = T.mix((z - band_z - 0.1).abs().ss(0.012, 0.0) * fl, col, K.get("friso_motor", K["faixa_motor"]))
        col = T.mix(T.noise(T.vec(x * 2, y * 2, z * 2), 2, 6).ss(0.64, 0.8) * (0.1 + 0.3 * dg), col, K["sujeira"])
        return T.mul(col, T.ao(0.5, 16) * 0.55 + 0.45)

    def g_helice(T):
        x, y, z = T.pos(); return T.mul(K["helice"], T.noise(T.vec(x * 8, y * 8, z * 8), 3, 4) * 0.2 + 0.85)

    return {"Hull_Paint": g_casco, "Hull_Deck": g_deck, "Trim_Plastic": g_trim, "Fittings_Metal": g_metal, "Rails_Chrome": g_cromo,
            "Glass": g_vidro, "Wood": g_madeira, "Seat_Driver": g_assento, "Motor_Plastic": g_motor, "Motor_Metal": g_metal,
            "Propeller_Blades": g_helice}


# ------------------------------------------------------------------ main ---------------------------------------------
def rbx(v): return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def gerar(NOME, OUT, EVID, P, RAPIDO=False, SEM_RENDER=False):
    K = {k: lin(v) for k, v in P["cores"].items()}
    from wild_comum import reset
    reset()
    H = Casco(P); g = Geo()
    H.construir(g, K)
    lay = LAYOUT[P["tipo"]](H, g, K, P)
    wl = P["linha_dagua"]
    # engines: engine 1 is built, the others are copies translated in X (same mesh shape, same baked texture)
    m1 = lay["motores"][0]; m = Geo(); pr = Geo(); MP = Vector(m1["pivo"])
    d, passo, pas = m1["helice"]
    if m1["tipo"] == "popa":
        HUB, band_z = popa(m, MP, m1["sc"], m1["GZ"], K)
    elif m1["tipo"] == "eletrico":
        HUB, band_z = eletrico(m, MP, m1["GZ"], K)
    else:   # inboard: rudder blade on the stock (steers), propeller on the shaft
        HUB = Vector(m1["hub"]); band_z = -99
        mm = (*K["metal_motor"][:3], 0.0); top = MP; bot = Vector((MP.x, MP.y, -0.55))
        cil(m, top + Vector((0, 0, 0.1)), bot, 0.08, mm, MME, 8)
        m.hexa([Vector(p) for p in ((-0.06, MP.y + 0.1, -0.6), (0.06, MP.y + 0.1, -0.6), (-0.06, MP.y - 1.0, -0.55), (0.06, MP.y - 1.0, -0.55),
                                    (-0.08, MP.y + 0.1, 0.9), (0.08, MP.y + 0.1, 0.9), (-0.06, MP.y - 0.9, 0.85), (0.06, MP.y - 0.9, 0.85))], mm, MME)
    helice(pr, HUB, d, passo, pas, K["helice"])
    mats = [bpy.data.materials.new("tmp_" + n) for n in NOMES]
    parts = split_by_material(g.obj("hull_all", mats, 32), NOMES)
    if m.f:
        mnames = ["Motor_Plastic", "Motor_Metal"]
        parts.update(split_by_material(m.obj("motor_all", [bpy.data.materials.new("tmp_mp"), bpy.data.materials.new("tmp_mm")], 35), mnames))
    parts["Propeller_Blades"] = pr.obj("Propeller_Blades", [bpy.data.materials.new("tmp_pr")], 50)
    for o in parts.values(): smart_uv(o, 0.003 if o.name.startswith("Hull") else 0.006)
    GR = graphs(H, P, K, band_z)
    FINAL = {"Hull_Paint": tuple(P.get("acabamento_final", (0.32, 0.0))), "Hull_Deck": (0.75 if P.get("piso") == "carpete" else 0.55, 0.0),
             "Trim_Plastic": (0.55, 0.0), "Fittings_Metal": (0.42, 0.6), "Rails_Chrome": (0.12, 1.0), "Glass": (0.06, 0.0),
             "Wood": (0.62, 0.0), "Seat_Driver": (0.45, 0.0), "Motor_Plastic": (0.3, 0.0), "Motor_Metal": (0.4, 0.3),
             "Propeller_Blades": (0.25, 0.95)}
    TEXDIR = os.path.join(OUT, "texturas"); os.makedirs(TEXDIR, exist_ok=True)
    texpx = {}
    for n, o in parts.items():
        texpx[n] = TEX[n]
        img = bake_emit(o, GR[n], TEX[n], f"{NOME}_{n}", samples=1 if n in ("Propeller_Blades", "Glass") else 12)
        save_png(img, os.path.join(TEXDIR, f"{NOME}_{n}.png"))
        o.data.materials.clear(); o.data.materials.append(final_mat("M_" + NOME + "_" + n, img, *FINAL[n], spec=0.9 if n == "Glass" else 0.5))
        o.data.uv_layers.remove(o.data.uv_layers["param"])
        for a in [a for a in o.data.color_attributes]: o.data.color_attributes.remove(a)

    # hierarchy: Boat > static meshes, Motor[k] > motor meshes + Propeller[k] > blades; attachments as empties
    boat = empty("Boat", (0, 0, 0))
    for n in parts:
        if not n.startswith(("Motor_", "Propeller")): parts[n].parent = boat
    motores_info = []; orig = {b: parts[b] for b in ("Motor_Plastic", "Motor_Metal", "Propeller_Blades") if b in parts}; copias = {}
    for k, mo in enumerate(lay["motores"][1:], 1):   # twins: copies of the untouched engine-1 meshes, shifted in X
        dx = Vector((mo["pivo"][0] - m1["pivo"][0], 0, 0))
        for base, src in orig.items():
            o = src.copy(); o.data = src.data.copy(); o.name = o.data.name = base + str(k + 1)
            bpy.context.scene.collection.objects.link(o); o.data.transform(Matrix.Translation(dx)); copias[(k, base)] = o
    for k, mo in enumerate(lay["motores"]):
        suf = "" if k == 0 else str(k + 1); dx = Vector((mo["pivo"][0] - m1["pivo"][0], 0, 0))
        piv = empty("Motor" + suf, Vector(mo["pivo"]), boat); piv.empty_display_type = "SINGLE_ARROW"
        hub = HUB + dx; inboard = mo["tipo"] == "interno"
        prop = empty("Propeller" + suf, hub, boat if inboard else piv)
        if inboard: prop.location = hub
        else: prop.location = hub - Vector(mo["pivo"])
        names = []
        for base in ("Motor_Plastic", "Motor_Metal", "Propeller_Blades"):
            if base not in parts: continue
            o = orig[base] if k == 0 else copias[(k, base)]
            if base == "Propeller_Blades":
                o.data.transform(Matrix.Translation(-hub)); o.parent = prop
            else:
                parent_keep(o, piv)
            names.append(o.name)
        motores_info.append({"pivo_empty": piv.name, "helice_empty": prop.name, "malhas": names, "tipo": mo["tipo"],
                             "pivo": list(map(lambda v: round(v, 3), mo["pivo"])), "hub": [round(v, 3) for v in hub],
                             "pivo_roblox": rbx(mo["pivo"]), "hub_roblox": rbx(hub), "helice_gira_com_motor": not inboard})
    bpy.context.view_layer.update()
    seats = lay["seats"]; anex = {"SeatDriver": seats[0]}
    for k, p in enumerate(seats[1:]): anex[f"SeatPassenger{k + 1}"] = p
    yprop = min(mi["hub"][1] for mi in motores_info)
    anex["Esteira"] = Vector((0, yprop - 0.8, wl)); yb = H.HL
    for k in range(200):
        yy = H.HL - k * 0.05
        if H.zk(yy) <= wl: yb = yy; break
    anex["Proa"] = Vector((0, yb + 0.05, wl))
    for n, p in anex.items():
        e = empty(n, p, boat); e.empty_display_type = "PLAIN_AXES"; e.empty_display_size = 0.3

    allparts = {o.name: o for o in bpy.data.objects if o.type == "MESH" and o.name not in ("Water", "Floor")}
    info = {"nome": P["nome"], "tipo": P["tipo"], "tris": {n: tris(o) for n, o in allparts.items()},
            "texturas_px": texpx, "linha_dagua_z": wl, "calado": wl, "frente": "Blender +Y = Roblox -Z",
            "eixo_motor": "vertical (Blender Z / Roblox Y)", "eixo_helice": "Blender Y / Roblox Z",
            "pivo_motor": motores_info[0]["pivo"], "hub_helice": motores_info[0]["hub"], "motores": motores_info,
            "anexos": {n: {"blender": [round(v, 3) for v in p], "roblox": rbx(p)} for n, p in anex.items()},
            "assentos": {"motorista": "SeatDriver", "passageiros": [n for n in anex if n.startswith("SeatPassenger")]}}
    info["tris_total"] = sum(info["tris"].values())
    pts = [o.matrix_world @ v.co for o in allparts.values() for v in o.data.vertices]
    lo = [min(p[i] for p in pts) for i in range(3)]; hi = [max(p[i] for p in pts) for i in range(3)]
    info["dims_studs_xyz"] = [round(hi[i] - lo[i], 2) for i in range(3)]
    info["comprimento"] = round(hi[1] - lo[1], 2); info["comprimento_casco"] = H.L; info["boca"] = round(2 * H.bs(0) + 0.2, 2)
    info["pontal"] = P["pontal"]; info["altura_total"] = round(hi[2] - lo[2], 2)
    info["caixa_colisao_roblox"] = [round(2 * H.bs(0) * 0.96, 2), round(H.zs(0) * 0.8, 2), round(H.L * 0.97, 2)]
    pc = []
    for y in (-H.HL + 0.12 * H.L, 0.0, H.HL - 0.3 * H.L):
        for sg in (-1, 1): pc.append(rbx(Vector((sg * H.bc(y) * 0.85, y, H.zk(y)))))
    pc += [rbx(Vector((0, -H.HL + 0.04 * H.L, 0))), rbx(Vector((0, H.HL - 0.12 * H.L, H.zk(H.HL - 0.12 * H.L))))]
    info["pontos_casco_roblox"] = pc
    cent = {}
    for n, o in allparts.items():
        vs = [o.matrix_world @ v.co for v in o.data.vertices]
        cent[n] = rbx(Vector([(min(v[i] for v in vs) + max(v[i] for v in vs)) / 2 for i in range(3)]))
    info["centro_caixa_roblox"] = cent
    print("INFO", json.dumps(info))
    os.makedirs(OUT, exist_ok=True)
    json.dump(info, open(os.path.join(OUT, f"{NOME}_info.json"), "w"), indent=1, ensure_ascii=False)
    if info["tris_total"] > MAX_TRIS:
        raise SystemExit(f"ERRO: {NOME} tem {info['tris_total']} tris (> {MAX_TRIS})")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"{NOME}.glb"), export_format="GLB", export_yup=True,
                              export_apply=True, export_cameras=False, export_lights=False)
    FONTE = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fonte"))
    os.makedirs(FONTE, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(FONTE, f"barco_{NOME}.blend"), compress=True)

    if not SEM_RENDER:
        top = hi[2]; k = max(H.L, 1.3 * top) / 14.0
        stage(water_z=wl, sun_elev=24, sun_rot=135, floor_z=-9)
        cam, tgt = camera(38, (0, 0, 1.2))
        res, smp = ((640, 360), 24) if RAPIDO else ((1280, 720), 80)
        tz = min(top * 0.35, 3.0)
        VIEWS = [("1-34frente", (11.5 * k, 15.5 * k, 5.6 * k), (0, 0.6 * k, tz)), ("2-lado", (20 * k, -0.5 * k, 3.4 * k), (0, 0, tz)),
                 ("3-34tras", (-9.5 * k, -14.5 * k, 7.2 * k), (0, -1.5 * k, tz))]
        only = os.environ.get("VISTAS")
        for tag, loc, tg in VIEWS:
            if only and tag[0] not in only: continue
            cam.location = loc; tgt.location = tg
            render(f"{EVID}-{tag}.png", res, smp)
