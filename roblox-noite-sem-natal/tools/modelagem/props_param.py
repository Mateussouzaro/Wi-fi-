"""props_param.py — NOITE SEM NATAL village prop kit (Blender 4.0 headless, Cycles CPU bake + night previews). Story: NOITE-VILA.

  blender -b --factory-startup --python tools/modelagem/props_param.py -- [poste,cerca,...] [--sem-render] [--rapido]
  (run from roblox-noite-sem-natal/ after vila_texturas.py)

Each prop = one main mesh (named after the prop) with ONE baked colour texture (<= 1024) + optional emissive parts
(Luz, Estrela, Luzes_<cor>) left untextured (Neon in game). Geometry = vila_base.Geo; every vertex carries an RGBA
'base' attribute: RGB = albedo, A = material code (TIPOS). One bake shader (shader()) turns that into wood grain,
rust, paper stripes, candy-cane stripes, carved text, porcelain cracks ..., adds snow on up-facing surfaces (props
used outdoors) and ambient occlusion. Outputs: assets/exportado/<k>.glb, <k>_info.json,
production/qa/evidence/noite-vila-<k>-1.png (night moon + warm lamp). Pivot = ground under the prop centre.
Blender (x, y, z) -> Roblox (x, z, -y); prop front = +Y Blender = -Z Roblox.
"""
import json, math, os, random, sys
import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vila_base as W
import casa_param as CP
from vila_base import Geo, Nd
from vila_kit import rb

ROOT, EXP, EVID, TEXD = CP.ROOT, CP.EXP, CP.EVID, CP.TEXD
TIPOS = {"madeira": 0, "ferro": 1, "pintura": 2, "tecido": 3, "papel": 4, "neve": 5, "carvao": 6, "latao": 7, "vidro": 8,
         "porcelana": 9, "folhas": 10, "bengala": 11, "cromo": 12, "borracha": 13, "texto": 14, "liso": 15}
LUZ = CP.LUZ_CORES


def C(rgb, tipo):
    l = W.lin(rgb); return (l[0], l[1], l[2], (TIPOS[tipo] + 0.5) / 16)


FR = {"z": (Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, 1, 0))), "x": (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
      "y": (Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)))}


def lathe(G, prof, n, col, c=(0, 0, 0), ax="z", cap0=True, cap1=True, rot0=0.0, jit=0.0, sx=1.0, sy=1.0, rnd=None):
    c = Vector(c); a_, n1, n2 = FR[ax] if isinstance(ax, str) else ax; rnd = rnd or random
    rings = []
    for r, h in prof:
        rings.append([c + a_ * h + n1 * (r * (1 + (jit * (rnd.random() - 0.5) * 2 if jit else 0)) * math.cos(rot0 + 2 * math.pi * j / n) * sx)
                      + n2 * (r * (1 + (jit * (rnd.random() - 0.5) * 2 if jit else 0)) * math.sin(rot0 + 2 * math.pi * j / n) * sy) for j in range(n)])
    return G.loft(rings, col, 0, True, cap0, cap1)


def esfera(G, c, r, n, m, col, jit=0.0, sz=1.0, rnd=None, ax="z"):
    prof = [(r * math.sin(math.pi * k / m), -r * math.cos(math.pi * k / m) * sz) for k in range(1, m)]
    return lathe(G, prof, n, col, c, ax, True, True, jit=jit, rnd=rnd)


def xf(G, i0, M, piv=(0, 0, 0)):
    piv = Vector(piv)
    for i in range(i0, len(G.v)): G.v[i] = tuple(piv + M @ (Vector(G.v[i]) - piv))


def cat(a, b, sag, n=8):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, t / n) - Vector((0, 0, sag * 4 * (t / n) * (1 - t / n))) for t in range(n + 1)]


def bulbo(G, c, rnd):
    tip = Vector(c) + Vector((rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), -0.4))
    lathe(G, [(0.1, 0.0), (0.12, -0.12), (0.07, -0.3)], 5, (1, 1, 1, 1), Vector(c), "z", True, True)
    i = len(G.v); G.vert(tip); return tip


# ============================================================== bake shader
def shader(T, neve=True, texto_img=None):
    col, a = T.attr("base")
    t = a * 16.0
    x, y, z = T.pos(); nx, ny, nz = T.nrm(); Pp = T.vec(x, y, z)
    m = lambda k: (t - (k + 0.5)).abs().lt(0.5)
    n1 = T.noise(Pp, 1.4, 4); n2 = T.noise(Pp, 7.0, 3)
    f = (1.0 + m(0) * ((T.noise(T.vec(x * 5, y * 5, z * 0.5), 1.2, 3) * 0.6 + 0.62) - 1.0) + m(1) * (n2 * 0.35 - 0.2) + m(2) * (n1 * 0.3 - 0.15)
         + m(3) * (n2 * 0.35 - 0.2) + m(5) * (n1 * 0.12 - 0.06) + m(6) * (n2 * 0.9 - 0.55) + m(7) * (n1 * 0.45 - 0.25) + m(9) * (n1 * 0.08 - 0.04)
         + m(10) * (T.noise(Pp, 14.0, 2) * 0.9 - 0.4) + m(12) * (n2 * 0.5 - 0.3) + m(13) * (n2 * 0.3 - 0.2) + m(15) * (n1 * 0.22 - 0.11) + m(14) * ((T.noise(T.vec(x * 0.4, y * 5, z * 5), 1.2, 3) * 0.6 + 0.62) - 1.0))
    c = T.mul(col, f)
    stripe = ((x + y * 0.6 + z * 0.8) * 3.2).fract().lt(0.22)
    c = T.mix(m(4) * stripe, c, T.mul((0.3, 0.2, 0.05), n2 * 0.5 + 0.6))
    c = T.mix(m(4) * T.noise(Pp, 2.5, 4).ss(0.55, 0.75) * 0.6, c, (0.12, 0.1, 0.07))   # damp stains on the paper
    u, v = T.uv("param")
    cane = (u * 9.0 + v * 1.0).fract().lt(0.5)
    c = T.mix(m(11), c, T.mix(cane, (0.72, 0.68, 0.62), (0.5, 0.012, 0.016)))
    rust = (T.noise(T.vec(x * 0.9, y * 0.9, z * 0.9), 1.0, 5)).ss(0.53, 0.68) * (m(1) * 0.7 + m(2) + m(12) * 0.85)
    c = T.mix(rust, c, T.mul((0.16, 0.05, 0.018), n2 * 0.8 + 0.5))
    crack = T.voronoi(T.vec(x * 2, y * 2, z * 2), 1.1, "DISTANCE_TO_EDGE").lt(0.014) * m(9) * T.noise(T.vec(x * 2, y * 2, z * 2), 1.5, 3).ss(0.48, 0.58)
    c = T.mix(m(5) * T.noise(T.vec(x * 1.7, y * 1.7, z * 1.7), 1.0, 5).ss(0.52, 0.72) * 0.55, c, (0.2, 0.18, 0.15))   # grimy snow
    c = T.mix(crack, c, (0.05, 0.04, 0.035))
    if texto_img is not None:
        tn = T.n("ShaderNodeTexImage"); tn.image = texto_img; uvn = T.n("ShaderNodeUVMap"); uvn.uv_map = "param"
        T.nt.links.new(uvn.outputs[0], tn.inputs[0]); mask = Nd(T, tn.outputs["Color"])
        c = T.mix(m(14) * ny.gt(0.5) * mask, c, (0.03, 0.02, 0.012))
    if neve:
        cov = nz.ss(0.42, 0.78) * T.noise(T.vec(x * 1.3, y * 1.3, z * 1.3), 1.0, 4).ss(0.36, 0.52) * (1.0 - m(8)) * (1.0 - m(6)) * (1.0 - m(10) * 0.7)
        c = T.mix(cov, c, T.mul((0.66, 0.73, 0.84), n1 * 0.12 + 0.92))
    ao = T.ao(1.2, 16)
    return T.mul(c, ao * 0.75 + 0.25)


# ============================================================== props
def poste(G, X, r):
    ferro = C((30, 36, 33), "ferro")
    lathe(G, [(1.0, 0), (1.0, 0.35), (0.8, 0.55), (0.72, 1.3), (0.48, 1.7), (0.36, 2.2)], 8, ferro, rot0=math.pi / 8)
    lathe(G, [(0.36, 2.2), (0.27, 2.5), (0.24, 8.8), (0.34, 9.1), (0.34, 9.35), (0.2, 9.6), (0.2, 10.2)], 8, ferro, rot0=math.pi / 8)
    G.box((0, 0, 9.0), (2.2, 0.14, 0.14), ferro)
    for s in (-1, 1): G.tube([(s * 1.1, 0, 9.0), (s * 1.15, 0, 9.25), (s * 1.0, 0, 9.4)], 0.07, 5, ferro)
    lathe(G, [(0.22, 10.2), (0.55, 10.4), (0.8, 10.5), (0.8, 10.62)], 4, ferro, rot0=math.pi / 4)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        p0 = Vector((0.6 * math.cos(a) * 1.414 / 1.414, 0.6 * math.sin(a), 10.62)); p1 = Vector((0.86 * math.cos(a), 0.86 * math.sin(a), 12.05))
        p0 = Vector((0.62 * math.cos(a), 0.62 * math.sin(a), 10.62))
        G.tube([p0, p1], 0.06, 4, ferro)
    lathe(G, [(1.0, 12.05), (1.04, 12.15), (0.55, 12.75), (0.18, 13.15), (0.12, 13.5)], 4, ferro, rot0=math.pi / 4)
    esfera(G, (0, 0, 13.68), 0.2, 6, 4, ferro)
    lathe(G, [(0.9, 12.25), (0.5, 12.8), (0.2, 13.15)], 4, C((214, 224, 238), "neve"), rot0=math.pi / 4 + 0.08, jit=0.12, rnd=r)
    vidro = Geo(); lathe(vidro, [(0.6, 10.62), (0.86, 12.05)], 4, (1, 1, 1, 1), rot0=math.pi / 4)
    X["Luz"] = (vidro, (1.0, 0.72, 0.38), 6.0)
    return {"luz_roblox": rb(Vector((0, 0, 11.3))), "luz_sugerida": {"tipo": "PointLight", "cor_rgb": [255, 184, 110], "range": 22, "brightness": 2.2},
            "dica": "Luz = vidro do lampião (Neon âmbar, Transparency 0.2)."}


def cerca(G, X, r):
    mad = C((112, 100, 86), "madeira")
    for s in (-1, 1):
        G.box((s * 4, 0, 2.3), (0.5, 0.5, 4.6), mad)
        lathe(G, [(0.36, 4.6), (0.01, 5.0)], 4, mad, (s * 4, 0, 0), rot0=math.pi / 4)
        lathe(G, [(0.3, 4.62), (0.05, 4.9)], 4, C((214, 224, 238), "neve"), (s * 4, 0, 0), rot0=math.pi / 4)
    for zz in (1.0, 3.0):
        G.box((0, 0.3, zz), (8.0, 0.14, 0.36), mad)
        G.box((r.uniform(-1, 1), 0.33, zz + 0.25), (r.uniform(4, 6.5), 0.2, 0.14), C((214, 224, 238), "neve"))
    for i in range(11):
        if i == 7: continue                       # a missing picket
        x = -3.5 + i * 0.7; h = 3.9 + r.uniform(-0.15, 0.15)
        if i == 3: h = 2.3                         # broken short
        ring_f, ring_b = [], []
        for (px, pz) in ((-0.24, 0.0), (0.24, 0.0), (0.24, h - 0.3), (0.0, h), (-0.24, h - 0.3)):
            ring_f.append(Vector((x + px, 0.46, pz))); ring_b.append(Vector((x + px, 0.38, pz)))
        i0 = len(G.v); G.loft([ring_f, ring_b], mad, 0, True, True, True)
        if i == 9: xf(G, i0, Matrix.Rotation(math.radians(8), 3, "Y"), (x, 0.4, 0))
    return {}


def banco(G, X, r):
    ferro = C((22, 24, 24), "ferro"); mad = C((96, 66, 44), "madeira")
    for s in (-1, 1):
        x = s * 2.7
        G.tube([(x, 0.9, 0), (x, 0.85, 0.8), (x, 0.7, 1.55)], 0.1, 6, ferro)
        G.tube([(x, -0.9, 0), (x, -0.8, 0.8), (x, -0.75, 1.55), (x, -0.95, 2.6), (x, -1.15, 3.6)], 0.1, 6, ferro)
        G.tube([(x, -0.8, 2.5), (x, 0.2, 2.55), (x, 0.85, 2.35), (x, 0.95, 2.05), (x, 0.8, 1.7)], 0.09, 6, ferro)
        G.box((x, 0, 1.5), (0.16, 1.8, 0.16), ferro)
        for (y, z) in ((0.9, 0.08), (-0.9, 0.08)): G.box((x, y, z), (0.4, 0.5, 0.16), ferro)
    for k in range(5):
        G.box((0, 0.65 - k * 0.32, 1.66), (6.0, 0.27, 0.11), mad)
    for k in range(3):
        G.box((0, -0.86 - k * 0.1, 2.25 + k * 0.48), (6.0, 0.1, 0.38), mad, rot=Matrix.Rotation(math.radians(-14), 3, "X"))
    snow = Geo(); lathe(snow, [(1.0, 0.0), (0.92, 0.5), (0.6, 0.85), (0.01, 1.0)], 10, C((214, 224, 238), "neve"), (-0.6, -0.05, 1.71), sx=2.6, sy=0.75, jit=0.1, rnd=r)
    for i in range(len(snow.v)): vv = Vector(snow.v[i]); G.vert((vv.x, vv.y, 1.71 + (vv.z - 1.71) * 0.28), snow.col[i])
    off = len(G.v) - len(snow.v)
    for f, uv, mt in zip(snow.f, snow.uv, snow.mat): G.face([i + off for i in f], uv, mt)
    return {"assento_roblox": [rb(Vector((s, 0.1, 1.75))) for s in (-1.5, 0.0, 1.5)]}


def _laco(G, c, col, s=1.0, achatado=1.0):
    c = Vector(c)
    for d in (-1, 1):
        path = [c + Vector((d * (0.5 * s + 0.45 * s * math.cos(a)), 0.12 * s * math.sin(a), (0.3 * s * math.sin(a) + 0.25 * s) * achatado)) for a in [2 * math.pi * i / 10 for i in range(11)]]
        G.tube(path, 0.09 * s, 5, col)
        G.tube([c, c + Vector((d * 0.35 * s, 0.25 * s * d, -0.05)), c + Vector((d * 0.7 * s, 0.55 * s * d, -0.15))], 0.06 * s, 4, col)
    esfera(G, c + Vector((0, 0, 0.1 * s)), 0.18 * s, 6, 4, col)


def presente_embrulhado(G, X, r):
    pap = C((120, 16, 22), "papel"); fita = C((200, 168, 70), "liso")
    G.box((0, 0, 0.8), (2.0, 2.0, 1.6), pap)
    G.box((0, 0, 0.8), (2.04, 0.34, 1.64), fita); G.box((0, 0, 0.8), (0.34, 2.04, 1.64), fita)
    _laco(G, (0, 0, 1.62), fita, 0.9)
    return {}


def presente_rasgado(G, X, r):
    pap = C((26, 70, 46), "papel"); fita = C((150, 20, 24), "liso"); dentro = C((70, 56, 40), "liso")
    G.box((0, 0, 0.05), (2.0, 2.0, 0.1), dentro)
    for s in (-1, 1):
        G.box((s * 0.95, 0, 0.8), (0.1, 2.0, 1.6), pap); G.box((0, s * 0.95, 0.8), (1.8, 0.1, 1.6), pap)
    for k in range(5):                         # torn flaps hanging outwards from the rim
        ang = r.uniform(0, 2 * math.pi); side = r.choice((0, 1, 2, 3))
        e = [Vector((1, 0, 0)), Vector((-1, 0, 0)), Vector((0, 1, 0)), Vector((0, -1, 0))][side]; t = Vector((-e.y, e.x, 0))
        base = e * 1.02 + t * r.uniform(-0.6, 0.6) + Vector((0, 0, 1.6)); w = r.uniform(0.4, 0.8)
        Gp = [[base + t * (w * (jj / 2 - 0.5) * (1 - 0.4 * ii / 3)) + e * (0.25 * ii) - Vector((0, 0, 0.32 * ii * ii / 3 + 0.05 * jj * ii)) for jj in range(3)] for ii in range(4)]
        G.sheet(Gp, lambda i, j: e * 0.015, pap)
    i0 = len(G.v)                              # lid lying on the ground, tilted
    G.box((0, 0, 0.0), (2.1, 2.1, 0.12), pap); G.box((0, 0, 0.0), (2.14, 0.34, 0.16), fita)
    xf(G, i0, Matrix.Rotation(math.radians(24), 3, "Y") @ Matrix.Rotation(math.radians(35), 3, "Z"))
    for i in range(i0, len(G.v)): G.v[i] = tuple(Vector(G.v[i]) + Vector((2.0, 0.6, 0.45)))
    G.tube([(1.0, -0.6, 0.02), (1.6, -1.2, 0.04), (2.1, -1.0, 0.02), (2.7, -1.5, 0.04), (3.0, -1.3, 0.03)], 0.05, 4, fita)
    return {"dica": "Caixa aberta e vazia (rasgada por dentro)."}


def presente_amassado(G, X, r):
    pap = C((40, 52, 110), "papel"); fita = C((190, 190, 180), "liso")
    rings = []
    for k in range(6):
        h = k / 5; z = 1.5 * h
        ring = []
        for j in range(16):
            s_ = j // 4; f = (j % 4) / 4
            P0 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][s_]; P1 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][(s_ + 1) % 4]
            x = P0[0] + (P1[0] - P0[0]) * f; y = P0[1] + (P1[1] - P0[1]) * f
            bulge = 1 + 0.12 * math.sin(math.pi * h) + r.uniform(-0.05, 0.05)
            zz = z - (0.55 * h ** 2 * (1 - 0.5 * (abs(x) + abs(y)) / 2)) + r.uniform(-0.04, 0.04) * h
            ring.append(Vector((x * bulge, y * bulge, max(zz, 0))))
        rings.append(ring)
    G.loft(rings, pap, 0, True, True, False)
    c = sum(rings[-1], Vector()) / 16 - Vector((0, 0, 0.35)); G.loft([rings[-1], [p.lerp(c, 0.6) for p in rings[-1]]], pap, 0, True, False, True)
    _laco(G, c + Vector((0.2, 0, 0.05)), fita, 0.8, 0.35)
    i0 = 0; xf(G, i0, Matrix.Rotation(math.radians(-7), 3, "X") @ Matrix.Rotation(math.radians(5), 3, "Y"))
    return {}


def arvore(G, X, r):
    agulha = C((26, 50, 32), "folhas"); casca = C((52, 38, 28), "madeira")
    lathe(G, [(1.3, 0), (1.1, 3.0), (0.6, 30.0)], 8, casca, cap0=True)
    tiers = 14; pontas = []
    for k in range(tiers):
        f = k / (tiers - 1); zb = 3.0 + k * 2.1; R = 11.5 * (1 - f) ** 0.95 + 1.4; h = 4.4
        n = 22 if k < 7 else 14
        top = [Vector((0.6 * math.cos(2 * math.pi * j / n), 0.6 * math.sin(2 * math.pi * j / n), zb + h)) for j in range(n)]
        mid = [Vector((0.78 * R * math.cos(2 * math.pi * j / n), 0.78 * R * math.sin(2 * math.pi * j / n), zb + h * 0.32 + r.uniform(-0.25, 0.25))) for j in range(n)]
        tip = []
        for j in range(n):
            a = 2 * math.pi * (j + r.uniform(-0.15, 0.15)) / n; rr = R * (1.0 if j % 2 == 0 else 0.8) * r.uniform(0.92, 1.05)
            p = Vector((rr * math.cos(a), rr * math.sin(a), zb - 0.6 + (0.55 if j % 2 else 0) - r.uniform(0, 0.5))); tip.append(p)
            if j % 2 == 0: pontas.append(p)
        und = [Vector((0.55 * R * math.cos(2 * math.pi * j / n), 0.55 * R * math.sin(2 * math.pi * j / n), zb + 0.45)) for j in range(n)]
        inn = [Vector((0.7 * math.cos(2 * math.pi * j / n), 0.7 * math.sin(2 * math.pi * j / n), zb + 1.1)) for j in range(n)]
        G.loft([top, mid, tip, und, inn], agulha, 0, True, True, True)
    lathe(G, [(1.4, 32.4), (0.9, 34.5), (0.25, 37.0)], 8, agulha, jit=0.15, rnd=r)
    # ornaments at the branch tips
    cores = [((150, 14, 18), "pintura"), ((190, 150, 60), "latao"), ((24, 40, 120), "pintura"), ((170, 172, 176), "cromo")]
    r.shuffle(pontas)
    for p in pontas[:58]:
        col, tp = r.choice(cores); q = Vector((p.x * 0.96, p.y * 0.96, p.z - 0.55))
        esfera(G, q, 0.5 if Vector((p.x, p.y)).length > 6 else 0.38, 5, 3, C(col, tp))
        G.tube([q + Vector((0, 0, 0.3)), Vector((p.x * 0.95, p.y * 0.95, p.z + 0.1))], 0.03, 3, C((150, 120, 60), "latao"), caps=False)
    # wire spiral + bulbs (bulbs split by colour into Luzes_<cor>)
    spiral, info_l = [], {}
    for i in range(160):
        t = i / 159; z = 4.0 + t * 30.5; R = (11.5 * max(0.0, 1 - (z - 3) / 30) ** 0.95 + 1.0) * 0.9
        a = t * 2 * math.pi * 6.5; spiral.append(Vector((R * math.cos(a), R * math.sin(a), z - 0.6)))
    G.tube(spiral, 0.06, 3, C((20, 34, 22), "ferro"))
    bul = {c: Geo() for c in LUZ}; nomes = list(LUZ)
    for i, p in enumerate(spiral[2::2]):
        if r.random() < 0.08: continue
        cor = nomes[i % 4]; lathe(bul[cor], [(0.17, 0.0), (0.18, -0.2), (0.08, -0.5)], 4, (1, 1, 1, 1), p, "z")
        info_l.setdefault(cor, []).append(rb(p - Vector((0, 0, 0.25))))
    for c in LUZ: X["Luzes_" + c] = (bul[c], LUZ[c], 14.0)
    est = Geo(); pts_f, pts_b = [], []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5; rr = 1.6 if k % 2 == 0 else 0.68
        pts_f.append(Vector((rr * math.cos(a), 0.22, 38.2 + rr * math.sin(a)))); pts_b.append(Vector((rr * math.cos(a), -0.22, 38.2 + rr * math.sin(a))))
    est.loft([pts_f, pts_b], (1, 1, 1, 1), 0, True, True, True)
    X["Estrela"] = (est, (1.0, 0.78, 0.3), 10.0)
    G.tube([(0, 0, 36.8), (0, 0, 37.5)], 0.18, 5, C((150, 120, 60), "latao"))
    todas = [p for v in info_l.values() for p in v]
    return {"lampadas_por_cor_roblox": info_l, "estrela_roblox": rb(Vector((0, 0, 38.2))),
            "pointlight_sugeridas_roblox": todas[::max(1, len(todas) // 6)][:6] + [rb(Vector((0, 0, 38.2)))],
            "dica": "Luzes_<cor> e Estrela = Neon; poucas PointLights (Range 12) nas posições sugeridas; piscar por script."}


def boneco_neve(G, X, r):
    neve = C((176, 180, 186), "neve"); carv = C((12, 11, 11), "carvao")
    esfera(G, (0, 0, 1.9), 2.05, 14, 9, neve, jit=0.06, sz=0.93, rnd=r)
    esfera(G, (0.05, 0, 4.75), 1.5, 14, 9, neve, jit=0.06, rnd=r)
    i0 = len(G.v)
    esfera(G, (0, 0, 7.0), 1.08, 14, 9, neve, jit=0.05, rnd=r)
    for s, rr, zz in ((-1, 0.25, 7.32), (1, 0.15, 7.42)):       # uneven, sunken dead coal eyes
        esfera(G, (s * 0.36, 0.9, zz), rr, 7, 5, carv, jit=0.25, rnd=r)
    for k in range(19):                         # far too wide coal grin, up to the cheeks
        t = (k / 18 - 0.5) * 2; a = t * 1.45
        p = Vector((0.98 * math.sin(a), 0.98 * math.cos(a), 6.6 + 0.42 * t * t + r.uniform(-0.04, 0.04)))
        esfera(G, p, 0.1 + r.uniform(0, 0.05), 5, 3, carv)
    G.tube([(0, 0.98, 7.0), (0.12, 1.5, 6.95), (0.35, 1.95, 6.78)], [0.16, 0.1, 0.02], 6, C((190, 80, 20), "liso"))
    hat = C((16, 15, 15), "tecido")
    lathe(G, [(1.25, 7.85), (1.25, 7.95), (0.74, 7.98), (0.74, 9.3), (0.6, 9.36)], 12, hat, cap1=True)
    G.loft([[Vector((0.765 * math.cos(2 * math.pi * j / 12), 0.765 * math.sin(2 * math.pi * j / 12), z)) for j in range(12)] for z in (8.0, 8.3)], C((90, 14, 18), "tecido"), 0, True, True, True)
    xf(G, i0, Matrix.Rotation(math.radians(-14), 3, "Z") @ Matrix.Rotation(math.radians(26), 3, "Y") @ Matrix.Rotation(math.radians(-10), 3, "X"), (0, 0, 6.0))
    G.tube([Vector((1.4 * math.cos(a), 1.4 * math.sin(a), 5.95)) for a in [2 * math.pi * i / 12 for i in range(13)]], 0.28, 6, C((110, 20, 24), "tecido"), caps=False)
    G.tube([(0.7, 1.15, 5.9), (0.9, 1.35, 5.0), (1.0, 1.45, 4.1)], 0.22, 5, C((110, 20, 24), "tecido"))
    for k in range(3): esfera(G, (0.0, 1.48 - k * 0.04, 5.3 - k * 0.55), 0.12, 6, 4, carv)
    galho = C((54, 40, 30), "madeira")
    for s, up, fw in ((-1, -0.2, 0.4), (1, 0.9, 2.2)):
        b = Vector((s * 1.35, 0, 5.0)); e = b + Vector((s * 1.6, fw, up)); G.tube([b, (b + e) / 2 + Vector((0, 0, 0.2)), e], [0.1, 0.07, 0.05], 5, galho)
        for k in range(3):
            d = Vector((s * 0.7, (k - 1) * 0.35, 0.25 + 0.25 * k)); G.tube([e, e + d * 0.6, e + d + Vector((0, 0, -0.15))], [0.045, 0.03, 0.01], 4, galho)
    return {"dica": "Sorriso de carvão largo demais e cabeça inclinada: pode virar a cabeça (parte única; girar o Model inteiro)."}


def caminhonete(G, X, r):
    tinta = C((66, 96, 90), "pintura"); cromo = C((150, 146, 138), "cromo"); pneu = C((22, 21, 21), "borracha")
    vid = C((24, 30, 34), "vidro"); esc = C((26, 24, 22), "ferro"); nv = C((214, 224, 238), "neve")
    for (x, y) in ((2.9, 4.6), (-2.9, 4.6), (2.9, -5.4), (-2.9, -5.4)):
        s = 1 if x > 0 else -1; ax = (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))
        lathe(G, [(0.55, -0.45), (1.12, -0.48), (1.3, -0.36), (1.36, 0.0), (1.3, 0.36), (1.12, 0.48), (0.55, 0.45)], 14, pneu, (x, y, 1.35), ax, True, True)
        lathe(G, [(0.75, 0.5 * s), (0.55, 0.56 * s), (0.2, 0.6 * s)], 10, cromo, (x, y, 1.35), ax, False, True)
    G.box((0, -0.4, 1.35), (3.8, 13.4, 0.6), esc)
    for y in (4.6, -5.4): G.box((0, y, 1.35), (5.4, 0.3, 0.3), esc)
    # hood (front y 6.7 -> cowl 2.5) + grille face
    rings = []
    for k in range(7):
        t = k / 6; y = 6.7 - 4.2 * t; top = 3.95 + 0.35 * t
        ring = W.se_ring((0, y, (top + 2.2) / 2), 2.0 + 0.12 * t, (top - 2.2) / 2, 18, 3.2, "xz"); rings.append(ring)
    G.loft(rings, tinta, 0, True, True, True)
    # fenders (front + rear stepside pontoons)
    for x0, (ya, yb), wd in ((2.55, (7.0, 2.2), 1.35), (-2.55, (7.0, 2.2), 1.35), (3.05, (-3.5, -7.3), 1.1), (-3.05, (-3.5, -7.3), 1.1)):
        rr = []
        for k in range(11):
            t = k / 10; y = ya + (yb - ya) * t; arc = math.sin(math.pi * min(max((t - 0.05) / 0.9, 0), 1)) ** 0.55
            zc = 1.2 + 1.85 * arc; b = 0.25 + 0.55 * arc; a = wd * (0.55 + 0.45 * arc) / 2
            rr.append(W.se_ring((x0, y, zc), a, b, 12, 2.6, "xz"))
        G.loft(rr, tinta, 0, True, True, True)
    for s in (-1, 1): G.box((s * 3.0, -0.6, 1.25), (1.0, 5.8, 0.14), esc)
    # cab: lower body + greenhouse, lofted along Y
    def perfil(gh, y):
        half = [(2.75, 1.7), (2.82, 3.2), (2.8, 4.35), (2.55, 4.5)]
        top = [(2.5 - 0.25 * gh, 4.5 + 1.75 * gh), (1.7, 4.55 + 2.0 * gh), (0.0, 4.6 + 2.08 * gh)] if gh > 0.05 else [(1.7, 4.55), (0.0, 4.6)]
        pts = half + top
        ring = [Vector((x, y, z)) for x, z in pts] + [Vector((-x, y, z)) for x, z in reversed(pts[:-1])]
        ring += [Vector((-2.0, y, 1.6)), Vector((0, y, 1.55)), Vector((2.0, y, 1.6))]
        return ring
    cab = [perfil(0.1, 2.5), perfil(1.0, 1.45), perfil(1.0, 0.2), perfil(0.97, -1.3), perfil(0.9, -1.75)]
    n0 = len(cab[0]); cab = [c[:n0] for c in cab]
    G.loft(cab, tinta, 0, True, True, True)
    for s in (-1, 1):
        G.box((s * 1.02, 2.0, 5.35), (1.85, 0.06, 1.75), vid, rot=Matrix.Rotation(math.radians(31), 3, "X"))
        G.box((s * 2.42, 0.05, 5.3), (0.06, 2.4, 1.25), vid, rot=Matrix.Rotation(math.radians(-10 * s), 3, "Y"))
        G.box((s * 2.95, 2.1, 4.85), (0.4, 0.12, 0.3), cromo); G.box((s * 2.86, 0.4, 3.9), (0.1, 0.5, 0.1), cromo)
    G.box((0, -1.78, 5.4), (2.6, 0.06, 0.95), vid)
    # bed (stepside)
    G.box((0, -4.6, 2.25), (5.0, 5.2, 0.2), tinta)
    for s in (-1, 1): G.box((s * 2.48, -4.6, 3.0), (0.14, 5.2, 1.6), tinta); G.box((s * 2.48, -4.6, 3.85), (0.3, 5.3, 0.12), tinta)
    G.box((0, -2.05, 3.0), (5.0, 0.14, 1.6), tinta); G.box((0, -7.15, 3.0), (5.0, 0.16, 1.6), tinta)
    # grille, bumpers, headlights
    G.box((0, 6.78, 3.05), (2.9, 0.16, 1.55), esc)
    for k in range(9): G.box((-1.2 + k * 0.3, 6.86, 3.05), (0.1, 0.12, 1.5), cromo)
    G.box((0, 6.9, 3.85), (3.1, 0.14, 0.14), cromo); G.box((0, 6.9, 2.28), (3.1, 0.14, 0.14), cromo)
    G.box((0, 7.35, 1.55), (6.3, 0.45, 0.5), cromo); G.box((0, -7.5, 1.6), (5.6, 0.35, 0.4), cromo)
    for s in (-1, 1):
        ax = (Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)))
        lathe(G, [(0.48, -0.3), (0.55, 0.0), (0.5, 0.18)], 10, cromo, (s * 2.55, 6.85, 3.05), ax, True, False)
        lathe(G, [(0.5, 0.18), (0.38, 0.26), (0.01, 0.3)], 10, vid, (s * 2.55, 6.85, 3.05), ax, False, False)
        G.box((s * 2.2, -7.25, 2.7), (0.4, 0.1, 0.5), C((90, 14, 14), "liso"))
    # snow blobs on roof, hood, bed, fenders
    for c, rx, ry, h in (((0, -0.05, 6.55), 2.0, 1.55, 0.55), ((0, 4.6, 4.15), 1.9, 2.0, 0.42), ((0, -4.6, 2.3), 2.25, 2.4, 1.45),
                         ((2.6, 5.0, 3.0), 0.55, 1.2, 0.3), ((-2.6, 5.0, 3.0), 0.55, 1.2, 0.3), ((3.05, -5.4, 2.9), 0.45, 1.1, 0.25)):
        lathe(G, [(1.0, 0.0), (0.93, 0.35), (0.7, 0.7), (0.38, 0.93), (0.05, 1.0)], 12, nv, (c[0], c[1], c[2]), "z", True, True, sx=rx, sy=ry, jit=0.12, rnd=r)
        i0 = len(G.v) - 12 * 5 - 2
        for i in range(i0, len(G.v)):
            v = Vector(G.v[i]); G.v[i] = (v.x, v.y, c[2] + (v.z - c[2]) * h)
    # abandoned: sunk front-left, a little rolled
    xf(G, 0, Matrix.Rotation(math.radians(-2.2), 3, "Y") @ Matrix.Rotation(math.radians(1.2), 3, "X"))
    return {"dica": "Sem marca nem logotipo. Colisão sugerida: caixa do tamanho do info (ou Hull)."}


def coreto(G, X, r):
    tij = C((110, 56, 44), "pintura"); mad = C((120, 104, 86), "madeira"); telha = C((70, 22, 24), "liso"); nv = C((214, 224, 238), "neve")
    n = 8; R0 = 7.2
    lathe(G, [(R0 + 0.4, 0.0), (R0 + 0.4, 0.4), (R0, 0.5), (R0, 2.0)], n, tij, rot0=math.pi / 8, cap1=False)
    lathe(G, [(R0 + 0.25, 2.0), (R0 + 0.25, 2.25)], n, mad, rot0=math.pi / 8)
    for i in range(3):
        G.box((0, -R0 - 0.6 - i * 0.85, (2.0 - (i + 1) * 0.55) / 2 + 0.1), (4.0, 0.85, 2.0 - (i + 1) * 0.55 + 0.2), tij)
    posts = []
    for k in range(n):
        a = math.pi / 8 + k * 2 * math.pi / n
        p = Vector((6.4 * math.cos(a), 6.4 * math.sin(a), 2.25)); posts.append(p)
        G.loft([[p + Vector((0.32 * math.cos(2 * math.pi * j / 8), 0.32 * math.sin(2 * math.pi * j / 8), z)) for j in range(8)] for z in (0, 2.5, 5.0, 7.3)],
               C((200, 200, 200), "bengala"), 0, True, True, True)
        out = Vector((math.cos(a), math.sin(a), 0))       # candy-cane hook bracket at the top
        hook = [p + Vector((0, 0, 7.3)) - out * 0.0 + Vector((0, 0, 0))]
        for t in range(1, 8):
            ang = math.pi * t / 7; hook.append(p + Vector((0, 0, 7.3)) - out * (0.55 - 0.55 * math.cos(ang)) + Vector((0, 0, 0.55 * math.sin(ang))))
        G.tube(hook, 0.22, 7, C((200, 200, 200), "bengala"))
    for k in range(n):   # railings except at the entrance (posts facing -Y)
        p, q = posts[k], posts[(k + 1) % n]
        if (p + q).y < -6.0: continue
        e = q - p; Rm = Matrix((e.normalized(), Vector((0, 0, 1)).cross(e.normalized()), Vector((0, 0, 1)))).transposed()
        for zz, hh in ((3.0, 0.2), (0.4, 0.14)):
            G.box((p + q) / 2 + Vector((0, 0, zz)), (e.length - 0.6, 0.22, hh), mad, rot=Rm)
        for t in range(1, 7):
            G.box(p.lerp(q, t / 7) + Vector((0, 0, 1.7)), (0.12, 0.12, 2.6), mad, rot=Rm)
        G.box((p + q) / 2 + Vector((0, 0, 3.16)), (e.length * 0.7, 0.24, 0.1), nv, rot=Rm)
    # roof: octagonal cone with eave band, snow cap, finial
    lathe(G, [(R0 + 0.9, 9.4), (R0 + 0.9, 9.9), (R0 + 0.55, 10.15), (4.0, 12.6), (1.2, 14.6), (0.35, 15.4)], n, telha, rot0=math.pi / 8, cap0=True, cap1=True)
    lathe(G, [(R0 + 0.6, 10.25), (4.2, 12.75), (1.4, 14.7), (0.3, 15.5)], n * 2, nv, rot0=math.pi / 8, cap0=True, cap1=True, jit=0.06, rnd=r)
    G.loft([[Vector((R0 * 0.98 * math.cos(math.pi / 8 + 2 * math.pi * j / n), R0 * 0.98 * math.sin(math.pi / 8 + 2 * math.pi * j / n), z)) for j in range(n)] for z in (9.0, 9.4)], mad, 0, True, True, True)
    lathe(G, [(0.25, 15.4), (0.25, 16.0), (0.4, 16.2), (0.05, 16.9)], 6, C((170, 140, 70), "latao"))
    esfera(G, (0, 0, 17.1), 0.3, 6, 4, C((170, 140, 70), "latao"))
    for p in posts:
        G.box(Vector((p.x / 2, p.y / 2, 9.25)), (6.3, 0.25, 0.3), mad, rot=Matrix.Rotation(math.atan2(p.y, p.x), 3, "Z"))
    # garland swags + string lights under the eave
    bul = {c: Geo() for c in LUZ}; nomes = list(LUZ); info_l = {}; cnt = 0
    for k in range(n):
        a1 = math.pi / 8 + k * 2 * math.pi / n; a2 = a1 + 2 * math.pi / n
        pa = Vector((7.85 * math.cos(a1), 7.85 * math.sin(a1), 9.3)); pb = Vector((7.85 * math.cos(a2), 7.85 * math.sin(a2), 9.3))
        G.tube(cat(pa, pb, 0.9, 8), [0.26 * (0.8 + 0.4 * math.sin(math.pi * t / 8)) for t in range(9)], 6, C((26, 50, 32), "folhas"))
        wire = cat(pa + Vector((0, 0, 0.35)), pb + Vector((0, 0, 0.35)), 0.4, 6); G.tube(wire, 0.04, 3, C((20, 34, 22), "ferro"))
        for t in range(1, 6):
            cnt += 1; q = wire[t] - Vector((0, 0, 0.05)); cor = nomes[cnt % 4]
            lathe(bul[cor], [(0.11, 0.0), (0.12, -0.12), (0.06, -0.38)], 4, (1, 1, 1, 1), q, "z")
            info_l.setdefault(cor, []).append(rb(q - Vector((0, 0, 0.2))))
    for c in LUZ: X["Luzes_" + c] = (bul[c], LUZ[c], 14.0)
    todas = [p for v in info_l.values() for p in v]
    return {"lampadas_por_cor_roblox": info_l, "pointlight_sugeridas_roblox": todas[::max(1, len(todas) // 4)][:4] + [rb(Vector((0, 0, 8.5)))],
            "entrada_roblox": rb(Vector((0, -R0 - 3.0, 0))), "piso_roblox_y": 2.25}


def placa_vila(G, X, r):
    tora = C((70, 52, 36), "madeira"); nv = C((214, 224, 238), "neve")
    for s in (-1, 1):
        G.tube([(s * 4.3, 0, 0), (s * 4.3, 0, 3.5), (s * 4.32, 0.03, 7.2)], [0.4, 0.37, 0.34], 8, tora)
        lathe(G, [(0.36, 7.2), (0.25, 7.45), (0.05, 7.55)], 8, nv, (s * 4.32, 0.03, 0), jit=0.15, rnd=r)
    G.box((0, 0, 6.6), (9.4, 0.5, 0.45), tora)
    nI = 14
    Gp = [[Vector((3.9 - 7.8 * i / (nI - 1), 0.0, 3.6 + (2.6 + 0.45 * math.sin(math.pi * i / (nI - 1))) * j)) for j in range(2)] for i in range(nI)]
    G.sheet(Gp, lambda i, j: Vector((0, 0.22, 0)), C((120, 86, 52), "texto"))
    for s in (-1, 1):
        G.tube([(s * 3.3, 0, 6.4), (s * 3.25, 0, 6.0 + 0.4 * 0)], 0.05, 4, C((40, 38, 36), "ferro"))
    G.tube([Gp[i][1] + Vector((0, 0, 0.12)) for i in range(nI)], 0.16, 5, nv)
    return {"texto": "Vila do Natal", "frente_roblox": [0, 0, -1], "placa_centro_roblox": rb(Vector((0, 0.22, 5.0)))}


def guirlanda_p(G, X, r):
    agulha = C((26, 50, 32), "folhas")
    path = [Vector((1.35 * math.cos(a), 0, 1.6 + 1.35 * math.sin(a))) for a in [2 * math.pi * i / 22 for i in range(22)]]
    rings = []
    for i, p in enumerate(path):
        t = (path[(i + 1) % 22] - path[i - 1]).normalized(); n1 = t.cross(Vector((0, 1, 0))).normalized(); n2 = t.cross(n1)
        rr = 0.42 * (1 + 0.25 * math.sin(i * 2.7) + r.uniform(-0.1, 0.1))
        rings.append([p + rr * (math.cos(2 * math.pi * j / 9) * n1 * 1.0 + math.sin(2 * math.pi * j / 9) * n2 * 0.8) * (1 + r.uniform(-0.18, 0.18)) for j in range(9)])
    rings.append(rings[0])
    G.loft(rings, agulha, 0, True, False, False)
    for k in range(10):
        a = r.uniform(0, 2 * math.pi); p = Vector((1.35 * math.cos(a), 0.38, 1.6 + 1.35 * math.sin(a)))
        if k < 4: G.tube([p, p + Vector((0, 0.25, -0.05))], [0.14, 0.02], 6, C((96, 62, 34), "madeira"))
        else:
            for d in range(3): esfera(G, p + Vector((d * 0.12 - 0.12, 0.05, (d % 2) * 0.1)), 0.09, 5, 3, C((150, 10, 14), "liso"))
    _laco(G, (0, 0.35, 0.3), C((140, 14, 20), "tecido"), 1.0)
    return {"dica": "Pendure na porta: centro do aro em y = 1.6 do pivô."}


def boneca(G, X, r):
    por = C((214, 196, 180), "porcelana"); ves = C((150, 120, 126), "tecido"); esc = C((10, 9, 9), "liso")
    jag = []
    for j in range(16):
        a = 2 * math.pi * j / 16; rr = 0.75 * (1 + (0.15 if j % 2 else -0.05) + r.uniform(-0.08, 0.08))
        jag.append((rr, a))
    rings = [[Vector((rr * math.cos(a), rr * math.sin(a), 0.05 + r.uniform(0, 0.12))) for rr, a in jag]]
    for (rr, z) in ((0.55, 0.6), (0.32, 1.15), (0.3, 1.45)):
        rings.append([Vector((rr * math.cos(2 * math.pi * j / 16), rr * math.sin(2 * math.pi * j / 16), z)) for j in range(16)])
    G.loft(rings, ves, 0, True, True, True)
    i0 = len(G.v)
    esfera(G, (0, 0, 1.95), 0.46, 12, 8, por)
    esfera(G, (0, -0.02, 1.95), 0.4, 8, 5, esc)                  # dark inside, shows through the broken chunk
    esfera(G, (-0.16, 0.38, 2.0), 0.09, 6, 4, esc)                 # empty eye socket
    esfera(G, (0.16, 0.39, 2.0), 0.085, 6, 4, C((40, 90, 160), "vidro"))
    for k in range(9):
        a = r.uniform(-2.4, 2.4); G.tube([Vector((0.38 * math.sin(a), -0.38 * math.cos(a) * 0.9, 2.2)), Vector((0.5 * math.sin(a), -0.5 * math.cos(a), 1.6 - r.uniform(0, 0.5)))], [0.12, 0.03], 4, C((70, 48, 30), "tecido"))
    xf(G, i0, Matrix.Rotation(math.radians(24), 3, "Y") @ Matrix.Rotation(math.radians(10), 3, "X"), (0, 0, 1.5))
    G.tube([(0.3, 0, 1.38), (0.62, 0.15, 1.0), (0.75, 0.3, 0.55)], [0.1, 0.08, 0.07], 6, por)
    esfera(G, (-0.32, 0.0, 1.36), 0.1, 6, 4, por)                 # broken arm stump
    for s in (-1, 1):
        G.tube([(s * 0.22, 0.2, 0.2), (s * 0.28, 0.9, 0.12)], 0.1, 6, por)
    esfera(G, (0.28, 0.98, 0.12), 0.12, 6, 4, esc)
    G.tube([(-0.9, 0.5, 0.06), (-1.1, 0.7, 0.07)], 0.08, 6, por)  # the missing arm, on the floor
    return {"dica": "Boneca de porcelana quebrada (sem braço esquerdo, olho vazado). Sem neve: fica dentro das casas."}


def chave(G, X, r):
    lat = C((168, 124, 52), "latao")
    G.tube([Vector((-1.05 + 0.48 * math.cos(a), 0, 0.48 * math.sin(a))) for a in [2 * math.pi * i / 16 for i in range(17)]], 0.07, 6, lat, caps=False)
    for k in range(3):
        a = k * 2 * math.pi / 3 + math.pi
        c = Vector((-1.05 + 0.33 * math.cos(a), 0, 0.33 * math.sin(a)))
        G.tube([c + Vector((0.2 * math.cos(b), 0, 0.2 * math.sin(b))) for b in [2 * math.pi * i / 10 for i in range(11)]], 0.045, 5, lat, caps=False)
    esfera(G, (-1.05, 0, 0), 0.12, 6, 4, lat)
    G.tube([(-0.56, 0, 0), (1.15, 0, 0)], 0.075, 8, lat)
    for x in (-0.5, -0.38, 0.95): lathe(G, [(0.12, 0.0), (0.12, 0.07)], 8, lat, (x, 0, 0), "x")
    for (x, h) in ((1.0, 0.36), (0.86, 0.26), (0.72, 0.36)): G.box((x, 0, -h / 2), (0.1, 0.08, h), lat)
    G.box((0.86, 0, -0.36), (0.38, 0.08, 0.08), lat)
    for i in range(len(G.v)): G.v[i] = tuple(Vector(G.v[i]) + Vector((0, 0, 0.5)))
    return {"pegar_roblox": rb(Vector((0, 0, 0.5))), "dica": "Item de gameplay: PointLight âmbar fraca (Range 6) + brilho; ProximityPrompt no centro (pegar_roblox)."}


PROPS = {  # key: (function, texture size, snow on top, render distance factor)
    "poste": (poste, 512, True), "cerca": (cerca, 512, True), "banco": (banco, 512, True),
    "presente_embrulhado": (presente_embrulhado, 512, True), "presente_rasgado": (presente_rasgado, 512, True), "presente_amassado": (presente_amassado, 512, True),
    "arvore": (arvore, 1024, True), "boneco_neve": (boneco_neve, 1024, False), "caminhonete": (caminhonete, 1024, True),
    "coreto": (coreto, 1024, True), "placa_vila": (placa_vila, 1024, True), "guirlanda": (guirlanda_p, 512, False),
    "boneca": (boneca, 512, False), "chave": (chave, 512, False),
}
LIMITE = {"arvore": 8000, "caminhonete": 8000, "coreto": 6000}


def construir(nome, sem_render=False, rapido=False):
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras, bpy.data.images, bpy.data.worlds):
        for d_ in list(coll): coll.remove(d_)
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.use_denoising = False; sc.render.bake.margin = 8
    fn, size, neve = PROPS[nome]; r = random.Random(sum(map(ord, nome)))
    G = Geo(); X = {}; extra = fn(G, X, r) or {}
    nomeobj = "".join(p.capitalize() for p in nome.split("_"))
    o = G.obj(nomeobj, smooth_angle=40)
    W.smart_uv(o, 0.004, 62)
    texto = bpy.data.images.load(os.path.join(TEXD, "vila_placa_texto.png")) if nome == "placa_vila" else None
    img = W.bake_emit(o, lambda T: shader(T, neve, texto), size, f"vila_{nome}", samples=24)
    os.makedirs(os.path.join(TEXD), exist_ok=True); W.save_png(img, os.path.join(TEXD, f"vila_{nome}.png"))
    o.data.materials.clear(); o.data.materials.append(W.final_mat("M_" + nome, img, 0.72))
    objs = {nomeobj: o}
    for pn, (g, cor, emis) in X.items():
        ob = g.obj(pn, smooth_angle=50)
        m = bpy.data.materials.new("M_" + pn); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*cor, 1); b.inputs["Emission Color"].default_value = (*cor, 1); b.inputs["Emission Strength"].default_value = emis
        ob.data.materials.append(m); objs[pn] = ob
    tris = {n: sum(len(p.vertices) - 2 for p in ob.data.polygons) for n, ob in objs.items()}
    tot = sum(tris.values()); lim = LIMITE.get(nome, 2000)
    print("TRIS", nome, tot, tris, "LIMITE", lim, "OK" if tot <= lim else "ACIMA")
    vs = [ob.matrix_world @ v.co for ob in objs.values() for v in ob.data.vertices]
    lo = Vector([min(v[i] for v in vs) for i in range(3)]); hi = Vector([max(v[i] for v in vs) for i in range(3)])
    partes = {}
    for n, ob in objs.items():
        pv = [v.co for v in ob.data.vertices]; a = Vector([min(v[i] for v in pv) for i in range(3)]); b = Vector([max(v[i] for v in pv) for i in range(3)])
        partes[n] = {"tris": tris[n], "centro_caixa_roblox": rb((a + b) / 2), "tamanho_roblox": [round(b.x - a.x, 3), round(b.z - a.z, 3), round(b.y - a.y, 3)],
                     "textura": f"vila_{nome}.png" if n == nomeobj else None}
        if n != nomeobj: partes[n]["neon_rgb"] = [round(c * 255) for c in X[n][1]]
    info = {"nome": nome, "story": "NOITE-VILA", "tris": tot, "limite_tris": lim, "textura_px": size,
            "tamanho_studs_roblox": [round(hi.x - lo.x, 2), round(hi.z - lo.z, 2), round(hi.y - lo.y, 2)],
            "origem": "pivô no chão sob o centro do prop (y = 0). Roblox = (x, z, -y) do Blender; frente do prop = -Z Roblox.",
            "aviso_upload": "O upload pode girar o Model e descarta attachments: encaixe pelas caixas e crie luzes/pontos pelas posições deste arquivo.",
            "partes": partes, **extra}
    json.dump(info, open(os.path.join(EXP, f"{nome}_info.json"), "w"), indent=1, ensure_ascii=False)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objs.values(): ob.select_set(True)
    kw = dict(filepath=os.path.join(EXP, f"{nome}.glb"), export_format="GLB", use_selection=True, export_yup=True, export_apply=True,
              export_image_format="JPEG", export_cameras=False, export_lights=False)
    try: bpy.ops.export_scene.gltf(export_jpeg_quality=90, **kw)
    except TypeError: bpy.ops.export_scene.gltf(**kw)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(CP.FONTE, f"prop_{nome}.blend"), compress=True)
    if sem_render: return info
    sz = hi - lo; c = (hi + lo) / 2; R = max(sz.length * 0.62, 1.0)
    CP.cena_noite((c.x + R * 1.1, c.y + R * 1.3, c.z + R * 0.9), 120 * R ** 2 / 4, solo=max(60, R * 20))
    bpy.context.scene.view_settings.exposure = 0.9
    for n, ob in objs.items():
        if n != nomeobj:
            bb = [ob.matrix_world @ Vector(v) for v in ob.bound_box]; cc = sum(bb, Vector()) / 8
            l = bpy.data.objects.new("pl", bpy.data.lights.new("pl", "POINT")); bpy.context.scene.collection.objects.link(l)
            l.data.energy = 40 if n == "Luz" else 25; l.data.color = X[n][1]; l.location = cc + (Vector((0, 0, 0)) if n == "Luz" else Vector((0, 2.0, 0)))
            if n == "Luz": l.data.energy = 120
    CP.camera((c.x + R * 1.25, c.y + R * 2.1, c.z + R * 0.55), (c.x, c.y, c.z - sz.z * 0.05), 40)
    res, smp = ((480, 480), 24) if rapido else ((720, 720), 64)
    CP.render(os.path.join(EVID, f"noite-vila-{nome}-1.png"), res, smp)
    return info


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    quais = [a for a in argv if not a.startswith("--")]
    quais = quais[0].split(",") if quais else list(PROPS)
    for n in quais:
        construir(n, "--sem-render" in argv, "--rapido" in argv)
