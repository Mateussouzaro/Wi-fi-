"""casa_param.py — the three enterable village houses of NOITE SEM NATAL (Blender 4.0 headless, Cycles CPU). Story: NOITE-VILA.

  blender -b --factory-startup --python tools/modelagem/casa_param.py -- [casa_vila,chale,loja] [--sem-render] [--rapido]
  (run from roblox-noite-sem-natal/; textures first: python3 tools/modelagem/vila_texturas.py)

Variants (same kit, different parameters/layout):
  casa_vila  two storeys + porch + balcony + cross gable + exterior brick chimney (owner reference casa_vila.png)
             ground: living room (fireplace), hall + stairs, kitchen (back door); upper: 2 bedrooms, landing, balcony door
  chale      small one-storey cottage, gable roof, stoop, chimney on the gable end: living/kitchen + bedroom
  loja       two-storey toy shop, gable to the street, display window + painted sign "Brinquedos", awning;
             ground: shop room + stairs; upper: bedroom + storage
Parts (one MeshPart each): Madeira, Telhado, Neve, Gelo, Tijolo, Vidro, Decor, Luzes_<cor>, Door, Door_Back,
HidingSpot_Wardrobe, HidingSpot_Bed, Collision_Walls/Floors/Furniture/Door/Door_Back (untextured proxies).
Outputs: assets/exportado/<nome>.glb, <nome>_info.json, assets/fonte/casa_<nome>.blend,
         production/qa/evidence/noite-vila-<nome>-{1-frente,2-tras,3-planta[,4-andar2]}.png
"""
import json, math, os, sys
import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vila_kit as VK
from vila_kit import Kit, P, S, rb, rb_cframe, newell

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
TEXD = os.path.join(ROOT, "assets/exportado/texturas")
EXP = os.path.join(ROOT, "assets/exportado")
FONTE = os.path.join(ROOT, "assets/fonte")
EVID = os.path.normpath(os.path.join(ROOT, "../production/qa/evidence"))
TJ = json.load(open(os.path.join(TEXD, "vila_texturas.json")))
TILE, REG = TJ["tile_studs"], {k: tuple(v) for k, v in TJ["regioes_decor"].items()}
TILE.update({"vidro": 1.0, "gelo": 1.0, "decor": 1.0})
MAX_TRIS = 15000
T = 0.5        # exterior wall thickness
TI = 0.35      # interior wall thickness
LUZ_CORES = {"Vermelho": (1.0, 0.09, 0.05), "Verde": (0.08, 0.75, 0.18), "Amarelo": (1.0, 0.62, 0.15), "Azul": (0.15, 0.3, 1.0)}
JA = {"Madeira": "madeira", "Telhado": "telhado", "Neve": "neve", "Tijolo": "tijolo", "Vidro": "vidro", "Gelo": "gelo"}


def tex_of(part):
    if part.startswith("Collision") or part.startswith("Luzes"): return None
    if part in ("Decor", "Door", "Door_Back") or part.startswith("HidingSpot"): return "decor"
    return JA[part]


def rot_dir(e):
    x = Vector(e).normalized(); z = Vector((0, 0, 1)); z = (z - x * z.dot(x)).normalized(); y = z.cross(x)
    return Matrix((x, y, z)).transposed()


# ============================================================== features
def janela(k, eixo, fixo, sg, u, zc, w, h, estado):
    """Window in the wall plane (eixo: wall runs along X or Y at fixo; sg = outward sign). Returns the wall hole."""
    tw, nc = 0.3, fixo + sg * 0.12
    for d in (-1, 1):
        k.box("Madeira", P(eixo, u + d * (w / 2 + tw / 2), nc, zc), S(eixo, tw, T + 0.24, h + 2 * tw))
    k.box("Madeira", P(eixo, u, nc + sg * 0.04, zc + h / 2 + tw + 0.12), S(eixo, w + 2 * tw + 0.5, T + 0.36, 0.3))
    k.box("Madeira", P(eixo, u, fixo + sg * 0.3, zc - h / 2 - 0.12), S(eixo, w + 2 * tw + 0.3, T + 0.6, 0.22))
    k.box("Neve", P(eixo, u + k.r.uniform(-0.3, 0.3), fixo + sg * 0.42, zc - h / 2 + 0.03), S(eixo, w * k.r.uniform(0.7, 1.0), 0.45, 0.16))
    k.box("Neve", P(eixo, u, nc + sg * 0.06, zc + h / 2 + tw + 0.33), S(eixo, w + 0.6, T + 0.3, 0.14))
    k.box("Madeira", P(eixo, u, fixo, zc), S(eixo, 0.14, 0.18, h))
    k.box("Madeira", P(eixo, u, fixo, zc + 0.3), S(eixo, w, 0.18, 0.14))
    panes = [(u - w / 2, u - 0.07, zc - h / 2, zc + 0.23), (u + 0.07, u + w / 2, zc - h / 2, zc + 0.23),
             (u - w / 2, u - 0.07, zc + 0.37, zc + h / 2), (u + 0.07, u + w / 2, zc + 0.37, zc + h / 2)]
    for i, (a0, a1, b0, b1) in enumerate(panes):
        st = estado if estado != "quebrada" else k.r.choice(("ok", "cacos", "cacos", "vazio") if i else ("cacos", "vazio"))
        if estado == "tabuas": st = "cacos" if i % 2 else "vazio"
        if st == "ok":
            k.quad2("Vidro", [P(eixo, a0, fixo, b0), P(eixo, a1, fixo, b0), P(eixo, a1, fixo, b1), P(eixo, a0, fixo, b1)][::sg if eixo == "x" else -sg],
                    [(0, 0), (1, 0), (1, 1), (0, 1)][::sg if eixo == "x" else -sg])
        elif st == "cacos":
            for (cu, cz, du, dz) in ((a0, b0, 1, 1), (a1, b0, -1, 1), (a1, b1, -1, -1), (a0, b1, 1, -1)):
                if k.r.random() < 0.35: continue
                lu = (a1 - a0) * k.r.uniform(0.25, 0.75); lz = (b1 - b0) * k.r.uniform(0.25, 0.8)
                j = (cu + du * lu * k.r.uniform(0.25, 0.55), cz + dz * lz * k.r.uniform(0.25, 0.55))
                pts = [(cu, cz), (cu + du * lu, cz), j, (cu, cz + dz * lz)]
                if du * dz < 0: pts = pts[::-1]
                if eixo == "y": pts = pts[::-1]
                if sg < 0: pts = pts[::-1]
                k.quad2("Vidro", [P(eixo, a, fixo, b) for a, b in pts], [((a - a0) / (a1 - a0), (b - b0) / (b1 - b0)) for a, b in pts])
    if estado == "tabuas":
        ax = "Y" if eixo == "x" else "X"
        for zz, ang in ((zc + h * 0.28, 14), (zc - 0.1, -9), (zc - h * 0.3, 21)):
            k.box("Madeira", P(eixo, u + k.r.uniform(-0.2, 0.2), fixo + sg * (T / 2 + 0.12), zz), S(eixo, w + 1.0, 0.14, 0.62),
                  Matrix.Rotation(math.radians(ang * (1 if eixo == "x" else -1)), 3, ax))
    return (u - w / 2, u + w / 2, zc - h / 2, zc + h / 2)


def coroa(k, c, eixo, sg, R=0.85, laco_=True):
    """Wreath: lumpy torus in the wall plane + small bow."""
    path = [c + P(eixo, R * math.cos(a), 0, R * math.sin(a)) - P(eixo, 0, 0, 0) for a in [2 * math.pi * i / 14 for i in range(14)]]
    k.tubo("Decor", path, 0.27, 6, REG["folhas"], caps=False, fechado=True, up=P(eixo, 0, 1, 0), jit=0.35)
    if laco_: laco(k, c + Vector((0, 0, -R)) + P(eixo, 0, sg * 0.25, 0) - P(eixo, 0, 0, 0), eixo, sg, 0.45)


def laco(k, c, eixo, sg, s=1.0):
    """Ribbon bow (two loops, knot, two tails) in the plane of the wall, facing sg."""
    c = Vector(c); up = P(eixo, 0, sg, 0) - P(eixo, 0, 0, 0)
    for d in (-1, 1):
        path = [c + P(eixo, d * (0.55 * s + 0.5 * s * math.cos(a)), 0, 0.32 * s * math.sin(a)) - P(eixo, 0, 0, 0) for a in [2 * math.pi * i / 10 for i in range(10)]]
        k.tubo("Decor", path, 0.11 * s, 4, REG["fita"], caps=False, fechado=True, up=up)
        ax = "Y" if eixo == "x" else "X"
        k.box("Decor", c + P(eixo, d * 0.35 * s, 0, -0.75 * s) - P(eixo, 0, 0, 0), S(eixo, 0.32 * s, 0.06 * s, 1.3 * s),
              Matrix.Rotation(math.radians(-d * 18 * (1 if eixo == "x" else -1)), 3, ax), uv=REG["fita"])
    k.box("Decor", c, S(eixo, 0.36 * s, 0.3 * s, 0.36 * s), uv=REG["fita"])


def porta(k, eixo, fixo, sg, u, zf, w, h, nome, guirl=False, coll=True):
    """Door opening + frame + hinged door mesh (part nome, pivot = bottom of the hinge axis). Returns (hole, info)."""
    tw = 0.35
    for d in (-1, 1):
        k.box("Madeira", P(eixo, u + d * (w / 2 + tw / 2), fixo + sg * 0.1, zf + h / 2), S(eixo, tw, T + 0.2, h + tw))
    k.box("Madeira", P(eixo, u, fixo + sg * 0.14, zf + h + tw / 2 + 0.05), S(eixo, w + 2 * tw + 0.4, T + 0.3, tw + 0.1))
    k.box("Neve", P(eixo, u, fixo + sg * 0.16, zf + h + tw + 0.17), S(eixo, w + 0.8, T + 0.2, 0.14))
    nd = fixo + sg * (T / 2 - 0.2)
    hinge = P(eixo, u - w / 2 + 0.06, nd, zf + 0.03)
    k.pivo[nome] = hinge
    k.box(nome, P(eixo, u, nd, zf + h / 2), S(eixo, w - 0.12, 0.26, h - 0.1), uv=REG["porta"])
    for s2 in (-1, 1):
        k.box(nome, P(eixo, u + w / 2 - 0.5, nd + s2 * 0.2, zf + 3.6), S(eixo, 0.22, 0.16, 0.22), uv=REG["latao"])
    if guirl:
        coroa_c = P(eixo, u, nd + sg * 0.3, zf + h * 0.7)
        R = 0.85; path = [coroa_c + P(eixo, R * math.cos(a), 0, R * math.sin(a)) - P(eixo, 0, 0, 0) for a in [2 * math.pi * i / 14 for i in range(14)]]
        k.tubo(nome, path, 0.27, 6, REG["folhas"], caps=False, fechado=True, up=P(eixo, 0, 1, 0) - P(eixo, 0, 0, 0), jit=0.35)
        bc = coroa_c + Vector((0, 0, -R)) + P(eixo, 0, sg * 0.2, 0) - P(eixo, 0, 0, 0)
        k.box(nome, bc, S(eixo, 0.3, 0.25, 0.3), uv=REG["fita"])
        for d in (-1, 1):
            k.box(nome, bc + P(eixo, d * 0.32, 0, 0.05) - P(eixo, 0, 0, 0), S(eixo, 0.5, 0.12, 0.34), uv=REG["fita"])
            k.box(nome, bc + P(eixo, d * 0.18, 0, -0.45) - P(eixo, 0, 0, 0), S(eixo, 0.16, 0.06, 0.7), uv=REG["fita"])
    if coll:
        k.colbox("Collision_" + nome, P(eixo, u, nd, zf + h / 2), S(eixo, w - 0.12, 0.26, h - 0.1))
    inward = P(eixo, 0, -sg, 0) - P(eixo, 0, 0, 0)
    info = {"nome": nome, "dobradica_roblox": rb(hinge), "eixo_roblox": [0, 1, 0], "largura": round(w - 0.12, 3), "altura": round(h - 0.1, 3),
            "espessura": 0.26, "abre_para_roblox": rb(inward), "centro_fechada_roblox": rb(P(eixo, u, nd, zf + h / 2)),
            "fora_roblox": rb(P(eixo, u, fixo + sg * 3.0, zf + 2.5))}
    return (u - w / 2, u + w / 2, zf, zf + h, True), info


def guarda(k, p0, p1, z, h=3.0, esp=0.7, coll=True, posts=True, part="Madeira"):
    """Railing from p0 to p1 (xy) standing on z."""
    p0, p1 = Vector((p0[0], p0[1], z)), Vector((p1[0], p1[1], z)); e = p1 - p0; L = e.length; R = rot_dir(e); m = (p0 + p1) / 2
    k.box(part, m + Vector((0, 0, h)), (L, 0.32, 0.2), R)
    k.box("Neve", m + Vector((0, 0, h + 0.15)) + e.normalized() * k.r.uniform(-0.3, 0.3), (L * k.r.uniform(0.55, 0.9), 0.3, 0.12), R)
    k.box(part, m + Vector((0, 0, 0.45)), (L, 0.22, 0.18), R)
    n = max(1, int(L / esp))
    for i in range(1, n):
        if k.r.random() < 0.06: continue                                    # a missing baluster here and there
        q = p0 + e * (i / n)
        k.box(part, q + Vector((0, 0, (h + 0.45) / 2)), (0.14, 0.14, h - 0.45), R, caps=False)
    if posts:
        for q in (p0, p1): k.box(part, q + Vector((0, 0, h / 2 + 0.1)), (0.42, 0.42, h + 0.2))
    if coll: k.colbox("Collision_Walls", m + Vector((0, 0, h / 2)), (L, 0.3, h), R, nome="guarda")


def escada(k, x0, x1, ya, yb, z0, z1, n):
    """Straight stair along Y from ya (bottom) to yb (top): solid steps + stringer + handrail + collision ramp."""
    d = 1 if yb > ya else -1; run = abs(yb - ya) / n; rise = (z1 - z0) / n
    for i in range(n):
        yc = ya + d * run * (i + 0.5); top = z0 + rise * (i + 1)
        k.box("Madeira", ((x0 + x1) / 2, yc, (z0 + top) / 2), (x1 - x0, run + 0.04, top - z0))
        k.box("Madeira", ((x0 + x1) / 2, yc - d * 0.02 + d * run * 0.5, top - 0.04), (x1 - x0 + 0.1, 0.12, 0.12))
    a = math.atan2(z1 - z0, abs(yb - ya)); L = math.hypot(z1 - z0, abs(yb - ya))
    Rr = Matrix.Rotation(a * d, 3, "X")
    mid = Vector(((x0 + x1) / 2, (ya + yb) / 2, (z0 + z1) / 2))
    nrm = Rr @ Vector((0, 0, 1))
    k.colbox("Collision_Floors", mid - nrm * 0.5 + Vector((0, 0, 0.05)), (x1 - x0, L, 1.0), Rr, nome="escada")
    # handrail on the open side (x0), posts at the ends
    for yy, zz in ((ya, z0), (yb, z1)):
        k.box("Madeira", (x0 + 0.15, yy, zz + 1.8), (0.35, 0.35, 3.6))
    k.box("Madeira", mid + Vector((x0 - mid.x + 0.15, 0, 3.4)), (0.18, L, 0.2), Rr)
    k.box("Madeira", mid + Vector((x0 - mid.x + 0.05, 0, -0.6)), (0.12, L, 1.6), Rr)
    return {"x": [x0, x1], "y": [ya, yb], "z": [z0, z1]}


def neve_sheet(k, A, B, C, D, lift, th, nu=7, nv=4, ins=(0.02, 0.02, 0.1), parte="Neve"):
    A, B, C, D = map(Vector, (A, B, C, D))
    n = newell([A, B, C] if (C - D).length < 1e-6 else [A, B, C, D])
    if n.z < 0: n = -n
    du, dv = (B - A), (D - A)
    flip = du.cross(dv).dot(n) < 0
    def pp(u, v): return A.lerp(B, u).lerp(D.lerp(C, u), v)
    base, top = {}, {}
    for i in range(nu + 1):
        for j in range(nv + 1):
            u = ins[0] + (1 - ins[0] - ins[1]) * i / nu; v = -0.015 + (1 - ins[2] + 0.015) * j / nv
            if i in (0, nu) or j == nv:
                u += k.r.uniform(-0.025, 0.025); v += k.r.uniform(-0.05, 0.0) if j == nv else k.r.uniform(-0.03, 0.03)
            u, v = min(max(u, 0.0), 1.0), min(max(v, -0.02), 1.0)
            p = pp(u, v) + n * lift
            t = th * (0.6 + 0.8 * k.r.random()) * (0.45 if j == 0 else 1.0) * (0.35 if (i in (0, nu) or j == nv) else 1.0)
            base[i, j] = p - (n * 0.12 if j == 0 else Vector()); top[i, j] = p + n * t
    U = du.normalized(); Vv = n.cross(U); ts = TILE["neve"]
    f = lambda p: (p.dot(U) / ts, p.dot(Vv) / ts)
    for i in range(nu):
        for j in range(nv):
            q = [top[i, j], top[i + 1, j], top[i + 1, j + 1], top[i, j + 1]]
            if flip: q = q[::-1]
            if newell_area(q) > 1e-6: k.face(parte, q, [f(p) for p in q])
    loop = [(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)] + [(i, nv) for i in range(nu, 0, -1)] + [(0, j) for j in range(nv, 0, -1)]
    if flip: loop = loop[::-1]
    for a, b in zip(loop, loop[1:] + loop[:1]):
        q = [base[a], base[b], top[b], top[a]]
        if newell_area(q) > 1e-6: k.face(parte, q, [f(p) for p in q])


def newell_area(q):
    n = Vector()
    for i, a in enumerate(q):
        b = q[(i + 1) % len(q)]; n += a.cross(b)
    return n.length / 2


def fascia(k, p, q, h=0.45):
    p, q = Vector(p), Vector(q); k.box("Madeira", (p + q) / 2 + Vector((0, 0, -h / 2 + 0.1)), ((q - p).length + 0.1, 0.16, h), rot_dir(q - p))


def pingentes(k, p, q, z_off=-0.35, step=0.5):
    """Icicles hanging under an eave segment (part Gelo)."""
    p, q = Vector(p), Vector(q); L = (q - p).length; n = int(L / step)
    for i in range(n):
        if k.r.random() < 0.18: continue
        t = (i + k.r.uniform(0.1, 0.9)) / n; c = p.lerp(q, t) + Vector((0, 0, z_off))
        ln = 0.25 + 1.5 * k.r.random() ** 2.3 + (1.2 if k.r.random() < 0.05 else 0)
        k.cone("Gelo", c, c + Vector((k.r.uniform(-0.05, 0.05), k.r.uniform(-0.05, 0.05), -ln)), 0.06 + 0.05 * ln, 4)


def luzes(k, ancoras, info, sag=0.45, step=0.95, pular=0.1):
    """String lights: catenary wire (Decor, iron region) through the anchors + C9 bulbs split by colour (Luzes_<cor>)."""
    cores = list(LUZ_CORES)
    for a, b in zip(ancoras, ancoras[1:]):
        a, b = Vector(a), Vector(b); L = (b - a).length
        pts = [a.lerp(b, t / 6) - Vector((0, 0, sag * 4 * (t / 6) * (1 - t / 6))) for t in range(7)]
        k.tubo("Decor", pts, 0.035, 3, REG["ferro"], caps=False)
        n = max(1, int(L / step))
        for i in range(n):
            t = (i + 0.5) / n; c = a.lerp(b, t) - Vector((0, 0, sag * 4 * t * (1 - t) + 0.06))
            info["_i"] = info.get("_i", 0) + 1
            if k.r.random() < pular: continue
            cor = cores[info["_i"] % 4]; part = "Luzes_" + cor
            tip = c + Vector((k.r.uniform(-0.08, 0.08), k.r.uniform(-0.08, 0.08), -0.42))
            k.cone(part, c + Vector((0, 0, -0.08)), tip, 0.11, 4)
            k.cone(part, c + Vector((0, 0, -0.08)), c + Vector((0, 0, 0.02)), 0.11, 4)
            info.setdefault(cor, []).append(rb(c + Vector((0, 0, -0.22))))


def guirlanda(k, ancoras, sag=0.9, r=0.32):
    for a, b in zip(ancoras, ancoras[1:]):
        a, b = Vector(a), Vector(b)
        pts = [a.lerp(b, t / 8) - Vector((0, 0, sag * 4 * (t / 8) * (1 - t / 8))) for t in range(9)]
        k.tubo("Decor", pts, lambda t: r * (0.75 + 0.5 * math.sin(t * math.pi)), 6, REG["folhas"], caps=True, jit=0.3)


def chamine(k, x0, x1, y0, y1, ztop, zbase=0.0, larga=None):
    """Brick chimney: wide firebox base up to larga[2], shaft to ztop, cap, dark flue, snow."""
    if larga:
        k.box("Tijolo", ((larga[0] + larga[1]) / 2, (y0 + y1) / 2, (zbase + larga[2]) / 2), (larga[1] - larga[0], y1 - y0 + 0.8, larga[2] - zbase))
    k.box("Tijolo", ((x0 + x1) / 2, (y0 + y1) / 2, (zbase + ztop) / 2), (x1 - x0, y1 - y0, ztop - zbase))
    for zz, g in ((ztop - 0.8, 0.5), (ztop + 0.15, 0.7)):
        k.box("Tijolo", ((x0 + x1) / 2, (y0 + y1) / 2, zz), (x1 - x0 + g, y1 - y0 + g, 0.5))
    k.box("Decor", ((x0 + x1) / 2, (y0 + y1) / 2, ztop + 0.42), (x1 - x0 - 0.5, y1 - y0 - 0.5, 0.06), uv=REG["fuligem"])
    k.box("Neve", ((x0 + x1) / 2 + 0.3, (y0 + y1) / 2, ztop + 0.5), (0.5, y1 - y0 + 0.4, 0.2))


def telhado_hip(k, x0, x1, y0, y1, zt, e, sl, esp=0.35, frente_lacuna=None):
    """Hip roof over [x0,x1]x[y0,y1] (wall top zt). Returns eave segments (outer bottom edges)."""
    X0, X1, Y0, Y1 = x0 - e, x1 + e, y0 - e, y1 + e; ze = zt - e * sl
    h = (Y1 - Y0) / 2; ym = (Y0 + Y1) / 2; rx0, rx1 = X0 + h, X1 - h; zr = ze + h * sl
    pans = [((X0, Y1, ze), (X1, Y1, ze), (rx1, ym, zr), (rx0, ym, zr)), ((X1, Y0, ze), (X0, Y0, ze), (rx0, ym, zr), (rx1, ym, zr)),
            ((X0, Y0, ze), (X0, Y1, ze), (rx0, ym, zr), (rx0, ym, zr)), ((X1, Y1, ze), (X1, Y0, ze), (rx1, ym, zr), (rx1, ym, zr))]
    for A, B, C, D in pans:
        pts = [A, B, C] if C == D else [A, B, C, D]
        k.placa("Telhado", pts, esp, uaxis=Vector(B) - Vector(A))
        neve_sheet(k, A, B, C, D, esp + 0.01, 0.55, 8 if C != D else 6, 4)
        fascia(k, A, B)
    k.box("Telhado", ((rx0 + rx1) / 2, ym, zr + esp + 0.1), (rx1 - rx0 + 0.3, 0.6, 0.3))
    return [(p[0], p[1]) for p in pans], ze, zr


def telhado_gable(k, eixo, a0, a1, b0, b1, zt, e, e_end, sl, esp=0.35, empenas=True, bm=None):
    """Gable roof, ridge along eixo ('x' or 'y') over a in [a0,a1], across b in [b0,b1]; gable triangles in Madeira."""
    A0, A1, B0, B1 = a0 - e_end, a1 + e_end, b0 - e, b1 + e; ze = zt - e * sl; bm = (b0 + b1) / 2 if bm is None else bm
    zr = ze + (B1 - bm) * sl
    Q = (lambda a, b, z: Vector((a, b, z))) if eixo == "x" else (lambda a, b, z: Vector((b, a, z)))
    pans = [(Q(A0, B1, ze), Q(A1, B1, ze), Q(A1, bm, zr), Q(A0, bm, zr)), (Q(A1, B0, ze), Q(A0, B0, ze), Q(A0, bm, zr), Q(A1, bm, zr))]
    for A, B, C, D in pans:
        k.placa("Telhado", [A, B, C, D], esp, uaxis=B - A)
        neve_sheet(k, A, B, C, D, esp + 0.01, 0.6, 8, 4)
        fascia(k, A, B)
    ztop = zt + (b1 - bm) * sl
    if empenas:
        for a, sg in ((a0, -1), (a1, 1)):
            tri = [Q(a, b0, zt), Q(a, b1, zt), Q(a, bm, ztop)]
            k.placa("Madeira", tri, T, up=Q(-sg, 0, 0) if eixo == "x" else Vector((0, -sg, 0)))
    for a in (A0, A1):   # bargeboards along the rakes
        for bb in (B0, B1):
            p, q = Q(a, bb, ze + esp), Q(a, bm, zr + esp)
            k.box("Madeira", (p + q) / 2 + Vector((0, 0, -0.15)), ((q - p).length, 0.2, 0.55), rot_dir(q - p))
    k.box("Telhado", (Q(A0, bm, zr + esp + 0.1) + Q(A1, bm, zr + esp + 0.1)) / 2, S(eixo, A1 - A0, 0.6, 0.3))
    return pans, ze, zr


# ============================================================== furniture (Decor atlas unless noted)
def mesa(k, c, w, d, h=2.9, z0=0.0, part="Decor"):
    x, y = c
    k.box(part, (x, y, z0 + h - 0.1), (w, d, 0.2), uv=REG["movel"])
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box(part, (x + sx * (w / 2 - 0.25), y + sy * (d / 2 - 0.25), z0 + (h - 0.2) / 2), (0.25, 0.25, h - 0.2), uv=REG["movel"])
    k.colbox("Collision_Furniture", (x, y, z0 + h / 2), (w, d, h))


def cadeira(k, c, ang=0.0, caida=False):
    x, y, z = c; R = Matrix.Rotation(ang, 3, "Z")
    if caida: R = R @ Matrix.Rotation(math.radians(90), 3, "X")
    off = Vector((0, 0, 1.6 if not caida else 0.65))
    for p, s in (((0, 0, 0), (1.6, 1.6, 0.18)), ((0, -0.72, 1.5), (1.6, 0.16, 2.8))):
        k.box("Decor", Vector((x, y, z)) + off + R @ Vector(p), s, R, uv=REG["movel"])
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box("Decor", Vector((x, y, z)) + off + R @ Vector((sx * 0.65, sy * 0.65, -0.8)), (0.16, 0.16, 1.6), R, uv=REG["movel"])


def sofa(k, c, ang, z0):
    x, y = c; R = Matrix.Rotation(ang, 3, "Z"); o = Vector((x, y, z0))
    for p, s in (((0, 0, 0.9), (5.5, 2.6, 1.0)), ((0, -1.05, 2.1), (5.5, 0.6, 2.4)), ((-2.5, 0, 1.6), (0.6, 2.6, 1.4)), ((2.5, 0, 1.6), (0.6, 2.6, 1.4))):
        k.box("Decor", o + R @ Vector(p), s, R, uv=REG["veludo"])
    k.colbox("Collision_Furniture", o + R @ Vector((0, -0.2, 1.4)), (5.5, 2.8, 2.8), R)


def cama(k, c, ang, z0, w=4.6, L=8.0):
    """Hiding spot under the bed (part HidingSpot_Bed): legs, frame, mattress, blanket hanging down, headboard."""
    x, y = c; R = Matrix.Rotation(ang, 3, "Z"); o = Vector((x, y, z0)); pt = "HidingSpot_Bed"
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box(pt, o + R @ Vector((sx * (w / 2 - 0.25), sy * (L / 2 - 0.25), 1.0)), (0.4, 0.4, 2.0), R, uv=REG["movel"])
        k.box(pt, o + R @ Vector((sx * (w / 2 - 0.1), 0, 2.15)), (0.2, L, 0.5), R, uv=REG["movel"])
    k.box(pt, o + R @ Vector((0, 0, 2.3)), (w - 0.3, L - 0.4, 0.2), R, uv=REG["movel"])
    k.box(pt, o + R @ Vector((0, 0.1, 2.85)), (w - 0.4, L - 0.6, 0.9), R, uv=REG["tecido"])
    k.box(pt, o + R @ Vector((0, 0.6, 3.38)), (w + 0.2, L - 1.6, 0.18), R, uv=REG["tecido"])
    for sx in (-1, 1):
        k.box(pt, o + R @ Vector((sx * (w / 2 + 0.12), 0.6, 2.7)), (0.1, L - 1.6, 1.3), R, uv=REG["tecido"])
    k.box(pt, o + R @ Vector((0, -L / 2 + 1.0, 3.5)), (w - 1.0, 1.2, 0.45), R, uv=REG["tecido"])
    k.box(pt, o + R @ Vector((0, -L / 2 + 0.1, 2.6)), (w + 0.2, 0.3, 5.2), R, uv=REG["movel"])
    k.box(pt, o + R @ Vector((0, L / 2 - 0.1, 1.9)), (w + 0.2, 0.3, 3.4), R, uv=REG["movel"])
    k.colbox("Collision_Furniture", o + R @ Vector((0, 0, 2.8)), (w, L, 1.4), R, nome="cama")
    return {"nome": pt, "tipo": "debaixo_da_cama", "centro_roblox": rb(o + R @ Vector((0, 0.3, 0.9))),
            "entrada_roblox": rb(o + R @ Vector((-(w / 2 + 1.6), 0.3, 0.0))), "tamanho_vao": [round(w - 0.6, 2), 1.8, round(L - 0.8, 2)],
            "frente_roblox": rb(R @ Vector((-1, 0, 0)))}


def guarda_roupa(k, c, ang, z0, w=5.0, d=2.6, h=8.4):
    """Hollow wardrobe (part HidingSpot_Wardrobe): back, sides, top, base, two closed doors with a gap, knobs, crown."""
    x, y = c; R = Matrix.Rotation(ang, 3, "Z"); o = Vector((x, y, z0)); pt = "HidingSpot_Wardrobe"
    def b(p, s, reg="movel"): k.box(pt, o + R @ Vector(p), s, R, uv=REG[reg])
    b((0, -d / 2 + 0.1, h / 2 + 0.4), (w, 0.2, h - 0.8))
    for sx in (-1, 1): b((sx * (w / 2 - 0.1), 0, h / 2 + 0.2), (0.2, d, h - 0.4))
    b((0, 0, h - 0.1), (w, d, 0.2)); b((0, 0.05, h + 0.15), (w + 0.4, d + 0.3, 0.3)); b((0, 0, 0.6), (w, d, 0.4))
    for sx in (-1, 1):
        b((sx * w / 4, d / 2 - 0.08, h / 2 + 0.4), (w / 2 - 0.12, 0.16, h - 1.2))
        b((sx * 0.35, d / 2 + 0.06, h / 2 + 0.2), (0.16, 0.14, 0.4), "latao")
    for sx in (-1, 1):
        for sy in (-1, 1): b((sx * (w / 2 - 0.25), sy * (d / 2 - 0.25), 0.2), (0.3, 0.3, 0.4))
    k.colbox("Collision_Furniture", o + R @ Vector((0, 0, h / 2)), (w, d, h), R, nome="guarda_roupa")
    return {"nome": pt, "tipo": "guarda_roupa", "centro_roblox": rb(o + R @ Vector((0, 0, 3.2))),
            "entrada_roblox": rb(o + R @ Vector((0, d / 2 + 1.8, 0.0))), "tamanho_vao": [round(w - 0.4, 2), round(h - 1.2, 2), round(d - 0.4, 2)],
            "frente_roblox": rb(R @ Vector((0, 1, 0)))}


def balcao(k, x0, x1, y0, y1, z0, h=3.2, reg="movel"):
    k.box("Decor", ((x0 + x1) / 2, (y0 + y1) / 2, z0 + (h - 0.2) / 2), (x1 - x0 - 0.2, y1 - y0 - 0.2, h - 0.2), uv=REG[reg])
    k.box("Decor", ((x0 + x1) / 2, (y0 + y1) / 2, z0 + h - 0.1), (x1 - x0, y1 - y0, 0.2), uv=REG["movel"])
    k.colbox("Collision_Furniture", ((x0 + x1) / 2, (y0 + y1) / 2, z0 + h / 2), (x1 - x0, y1 - y0, h))


def lareira(k, eixo, fixo, sg, u, z0, w=4.6):
    """Interior fireplace against a wall (sg = direction into the room)."""
    n0 = fixo + sg * 0.7
    for d in (-1, 1): k.box("Tijolo", P(eixo, u + d * (w / 2 - 0.4), n0, z0 + 2.2), S(eixo, 0.8, 1.4, 4.4))
    k.box("Tijolo", P(eixo, u, n0, z0 + 3.8), S(eixo, w, 1.4, 1.2))
    k.box("Decor", P(eixo, u, fixo + sg * 0.1, z0 + 1.6), S(eixo, w - 1.6, 0.2, 3.2), uv=REG["fuligem"])
    k.box("Tijolo", P(eixo, u, n0 + sg * 0.5, z0 + 0.1), S(eixo, w + 1.0, 2.4, 0.2))
    k.box("Decor", P(eixo, u, n0 + sg * 0.2, z0 + 4.55), S(eixo, w + 0.8, 1.9, 0.3), uv=REG["movel"])
    k.colbox("Collision_Furniture", P(eixo, u, n0, z0 + 2.2), S(eixo, w, 1.4, 4.4))


def prateleira(k, eixo, fixo, sg, u, z0, w=6.0, h=7.0, d=1.4):
    n0 = fixo + sg * d / 2
    for dd in (-1, 1): k.box("Decor", P(eixo, u + dd * (w / 2 - 0.1), n0, z0 + h / 2), S(eixo, 0.2, d, h), uv=REG["movel"])
    for i in range(4):
        k.box("Decor", P(eixo, u, n0, z0 + 0.3 + i * (h - 0.4) / 3), S(eixo, w, d, 0.18), uv=REG["movel"])
        for j in range(3):   # a few dusty boxes / toys on the shelves (colour from the atlas)
            if k.r.random() < 0.35: continue
            reg = k.r.choice(("fita", "tecido", "veludo", "latao", "papel"))
            sz = k.r.uniform(0.5, 1.1)
            k.box("Decor", P(eixo, u - w / 3 + j * w / 3 + k.r.uniform(-0.4, 0.4), n0, z0 + 0.39 + i * (h - 0.4) / 3 + sz / 2), (sz, sz * 0.8, sz), uv=REG[reg])
    k.colbox("Collision_Furniture", P(eixo, u, n0, z0 + h / 2), S(eixo, w, d, h))


# ============================================================== the variants
def casa_vila(k):
    W, D, base, H, sl = 26.0, 22.0, 1.6, 10.5, 0.9
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    z1, z2 = base + H, base + 2 * H                       # 12.1 upper floor, 22.6 wall top
    k.z0 = 0.0
    inf = {"portas": [], "esconderijos": [], "comodos": [], "luzes": {}}
    # foundation, floors, ceilings
    k.box("Tijolo", (0, 0, base / 2 - 0.05), (W + 0.3, D + 0.3, base - 0.1))
    k.box("Madeira", (0, 0, base - 0.2), (W - 2 * T, D - 2 * T, 0.4), coll="Collision_Floors")
    for (a0, a1, b0, b1) in ((x0 + T, 0, y0 + T, y1 - T), (4, x1 - T, y0 + T, y1 - T), (0, 4, 5, y1 - T), (0, 4, y0 + T, -7)):
        k.box("Madeira", ((a0 + a1) / 2, (b0 + b1) / 2, z1 - 0.3), (a1 - a0, b1 - b0, 0.6), coll="Collision_Floors")
    k.box("Madeira", (0, 0, z2 - 0.2), (W - 2 * T, D - 2 * T, 0.4), coll="Collision_Floors")
    # exterior walls (both storeys in one run, all openings)
    fr, bk, lf, rt = [], [], [], []
    h, d = porta(k, "x", y1 - T / 2, 1, 0, base, 4.6, 8.2, "Door", guirl=True); fr.append(h); inf["portas"].append(d)
    h, d = porta(k, "x", y0 + T / 2, -1, 8, base, 4.2, 8.0, "Door_Back"); bk.append(h); inf["portas"].append(d)
    tw_, tr_ = 0.35, 0.0
    # balcony door: opening + frame, no door mesh (always open)
    for dd in (-1, 1): k.box("Madeira", (dd * 2.15, y1 - T / 2 + 0.1, z1 + 3.9), (0.35, T + 0.2, 7.8))
    k.box("Madeira", (0, y1 - T / 2 + 0.14, z1 + 7.9), (5.0, T + 0.3, 0.45)); fr.append((-2.0, 2.0, z1, z1 + 7.7, True))
    for u, est in ((-8.5, "tabuas"), (8.5, "quebrada")): fr.append(janela(k, "x", y1 - T / 2, 1, u, base + 4.9, 4.2, 5.0, est))
    for u, est in ((-8.5, "quebrada"), (8.5, "quebrada")): fr.append(janela(k, "x", y1 - T / 2, 1, u, z1 + 4.7, 4.2, 5.0, est))
    for u, zc, est in ((-7, base + 4.9, "ok"), (-7, z1 + 4.7, "quebrada"), (7, z1 + 4.7, "tabuas")):
        bk.append(janela(k, "x", y0 + T / 2, -1, u, zc, 4.0, 5.0, est))
    for u, zc, w, est in ((5, base + 4.9, 4.0, "quebrada"), (-9.4, base + 4.9, 2.4, "ok"), (5, z1 + 4.7, 4.0, "ok"), (-9.4, z1 + 4.7, 2.4, "quebrada")):
        lf.append(janela(k, "y", x0 + T / 2, -1, u, zc, w, 5.0, est))
    for u, zc, est in ((5, base + 4.9, "ok"), (-5, base + 4.9, "quebrada"), (5, z1 + 4.7, "tabuas"), (-5, z1 + 4.7, "quebrada")):
        rt.append(janela(k, "y", x1 - T / 2, 1, u, zc, 4.0, 5.0, est))
    k.parede("Madeira", "x", y1 - T / 2, x0, x1, base, z2, T, fr, coll="Collision_Walls", collnome="parede_frente")
    k.parede("Madeira", "x", y0 + T / 2, x0, x1, base, z2, T, bk, coll="Collision_Walls", collnome="parede_fundos")
    k.parede("Madeira", "y", x0 + T / 2, y0 + T, y1 - T, base, z2, T, lf, coll="Collision_Walls", collnome="parede_esquerda")
    k.parede("Madeira", "y", x1 - T / 2, y0 + T, y1 - T, base, z2, T, rt, coll="Collision_Walls", collnome="parede_direita")
    for xx in (x0, x1):      # corner boards
        for yy in (y0, y1): k.box("Madeira", (xx, yy, (base + z2) / 2), (0.7, 0.7, z2 - base))
    k.box("Madeira", (0, y1 + 0.05, z1 - 0.2), (W + 0.4, 0.4, 0.5))          # belt board between storeys
    # interior walls
    for xx, ops in ((-4, [(6, 10, base, base + 8.2, True)]), (4, [(6, 10, base, base + 8.2, True)])):
        k.parede("Madeira", "y", xx, y0 + T, y1 - T, base, z1 - 0.6, TI, ops, coll="Collision_Walls", collnome="parede_interna")
    for xx, ops in ((-4, [(-2, 2, z1, z1 + 8.0, True)]), (4, [(6.5, 10.5, z1, z1 + 8.0, True)])):
        k.parede("Madeira", "y", xx, y0 + T, y1 - T, z1, z2 - 0.4, TI, ops, coll="Collision_Walls", collnome="parede_interna")
    inf["escada"] = escada(k, 0.25, 3.82, 5.0, -7.0, base, z1, 14)
    guarda(k, (0.1, -7.0), (0.1, 5.0), z1, 3.0); guarda(k, (0.1, 5.0), (3.85, 5.0), z1, 3.0)
    # rooms + furniture
    lareira(k, "y", x0 + T / 2, 1, -5.1, base)
    sofa(k, (-8.2, -5.1), math.radians(90), base)
    mesa(k, (-8.5, 4.5), 3.2, 2.2, 2.0, base)
    balcao(k, x1 - T - 1.9, x1 - T, y0 + T, -1.2, base)
    k.box("Decor", (x1 - T - 1.2, 0.3, base + 1.7), (2.2, 2.6, 3.4), uv=REG["ferro"]); k.colbox("Collision_Furniture", (x1 - T - 1.2, 0.3, base + 1.7), (2.2, 2.6, 3.4))
    mesa(k, (8.2, 3.5), 4.2, 3.0, 2.9, base)
    cadeira(k, (8.2, 1.2, base), 0.0); cadeira(k, (6.0, 6.5, base), 0.6, caida=True)
    inf["esconderijos"].append(guarda_roupa(k, (-8.5, y0 + T + 1.35), 0.0, z1))
    inf["esconderijos"].append(cama(k, (9.7, -5.0), 0.0, z1))
    mesa(k, (6.0, -9.4), 1.8, 1.6, 2.4, z1)
    inf["comodos"] = [{"nome": n, "centro_roblox": rb(Vector(c)), "tamanho": s} for n, c, s in (
        ("sala", (-8.5, 0, base), [8.8, 9.9, 21]), ("corredor_escada", (0, 0, base), [7.6, 9.9, 21]), ("cozinha", (8.5, 0, base), [8.8, 9.9, 21]),
        ("quarto_1", (-8.5, 0, z1), [8.8, 10.1, 21]), ("corredor_cima", (0, 0, z1), [7.6, 10.1, 21]), ("quarto_2", (8.5, 0, z1), [8.8, 10.1, 21]))]
    # chimney (exterior, left wall) — goes through the hip eave
    chamine(k, x0 - 2.0, x0, -7.3, -3.0, 33.6, 0.0, larga=(x0 - 2.6, x0, 9.0))
    # small shed canopy over the back door (as in the reference back view)
    cb = [(4.6, y0 - 3.2, 9.4), (11.4, y0 - 3.2, 9.4), (11.4, y0, 10.6), (4.6, y0, 10.6)]
    k.placa("Telhado", cb, 0.25, uaxis=Vector((1, 0, 0))); neve_sheet(k, *cb, 0.26, 0.4, 5, 2); fascia(k, cb[0], cb[1]); pingentes(k, cb[0], cb[1], -0.35)
    for xx in (4.9, 11.1): k.box("Madeira", (xx, y0 - 3.0, (base + 9.4) / 2 - 0.4), (0.4, 0.4, 9.4 - base - 0.8)); k.box("Tijolo", (xx, y0 - 3.0, 0.4), (0.7, 0.7, 0.8))
    k.box("Madeira", (8.0, y0 - 1.6, base - 0.2), (6.4, 3.2, 0.4), coll="Collision_Floors")
    # porch
    py1 = y1 + 7.2
    k.box("Madeira", (0, (y1 + py1) / 2, base - 0.2), (W + 1.0, py1 - y1, 0.4), coll="Collision_Floors")
    for xx in (x0 - 0.5, x1 + 0.5): k.box("Madeira", (xx, (y1 + py1) / 2, (base - 0.4) / 2), (0.2, py1 - y1, base - 0.4))
    for a, b in ((x0 - 0.5, -3.0), (3.0, x1 + 0.5)): k.box("Madeira", ((a + b) / 2, py1, (base - 0.4) / 2), (b - a, 0.2, base - 0.4))
    posts = [x0 - 0.3, -8.5, -3.3, 3.3, 8.5, x1 + 0.3]
    for xx in posts:
        k.box("Madeira", (xx, py1 - 0.4, (base + 9.8) / 2), (0.55, 0.55, 9.8 - base))
        k.box("Madeira", (xx, py1 - 0.4, base + 0.35), (0.85, 0.85, 0.7)); k.box("Madeira", (xx, py1 - 0.4, 9.5), (0.8, 0.8, 0.4))
        k.box("Tijolo", (xx, py1 - 0.4, (base - 0.4) / 2), (0.9, 0.9, base - 0.4))
        for dd in (-1, 1):
            k.box("Madeira", (xx + dd * 0.8, py1 - 0.4, 8.8), (1.7, 0.22, 0.25), Matrix.Rotation(math.radians(-dd * 40), 3, "Y"))
    k.box("Madeira", (0, py1 - 0.4, 9.55), (W + 1.2, 0.4, 0.55))             # porch beam
    for a, b in zip(posts, posts[1:]):
        if a < 0 < b: continue
        guarda(k, (a + 0.3, py1 - 0.4), (b - 0.3, py1 - 0.4), base, 2.9, posts=False)
    for xx in (x0 - 0.3, x1 + 0.3): guarda(k, (xx, y1 + 0.3), (xx, py1 - 0.7), base, 2.9, posts=False)
    for i in range(3):   # steps
        top = base - (i + 1) * base / 3 + base / 3
        k.box("Madeira", (0, py1 + 0.45 + i * 0.9, top / 2), (6.0, 0.9, top))
        k.box("Neve", (k.r.uniform(-1, 1), py1 + 0.45 + i * 0.9, top + 0.06), (k.r.uniform(2.5, 4.5), 0.7, 0.12))
    a = math.atan2(base, 2.7); Rr = Matrix.Rotation(-a, 3, "X")
    k.colbox("Collision_Floors", (0, py1 + 1.35, base / 2 - 0.45), (6.0, math.hypot(base, 2.7), 0.9), Rr, nome="degraus")
    for xx in (-3.3, 3.3): k.box("Madeira", (xx, py1 + 2.4, 1.6), (0.5, 0.5, 3.2))
    # porch roof (hipped shed) + balcony on top
    pe, pw = py1 + 0.6, 11.75
    PR = [((x0 - 1.2, pe, 9.8), (x1 + 1.2, pe, 9.8), (6.9, y1, pw), (-6.9, y1, pw)), ((x0 - 1.2, y1, 9.8), (x0 - 1.2, pe, 9.8), (-6.9, y1, pw), (-6.9, y1, pw)),
          ((x1 + 1.2, pe, 9.8), (x1 + 1.2, y1, 9.8), (6.9, y1, pw), (6.9, y1, pw))]
    for A, B, C, D in PR:
        k.placa("Telhado", [A, B, C] if C == D else [A, B, C, D], 0.3, uaxis=Vector(B) - Vector(A))
        neve_sheet(k, A, B, C, D, 0.31, 0.5, 8 if C != D else 4, 3)
        fascia(k, A, B); pingentes(k, A, B, -0.4)
    by1 = y1 + 4.8
    k.box("Madeira", (0, (y1 + by1) / 2, 11.55), (11.0, by1 - y1, 1.3), coll="Collision_Floors")
    neve_sheet(k, (-5.4, by1 - 0.1, 12.2), (5.4, by1 - 0.1, 12.2), (5.4, y1 + 0.3, 12.2), (-5.4, y1 + 0.3, 12.2), 0.0, 0.25, 5, 2, ins=(0.05, 0.05, 0.05))
    for p, q in (((-5.4, by1 - 0.2), (5.4, by1 - 0.2)), ((-5.4, y1 + 0.2), (-5.4, by1 - 0.2)), ((5.4, y1 + 0.2), (5.4, by1 - 0.2))):
        guarda(k, p, q, 12.2, 3.0)
    gp = [(-5.4, by1 - 0.05, 15.2), (-1.8, by1 - 0.05, 15.2), (1.8, by1 - 0.05, 15.2), (5.4, by1 - 0.05, 15.2)]
    guirlanda(k, gp, 1.0); laco(k, Vector((0, by1 + 0.25, 14.6)), "x", 1, 1.5)
    for p in gp: laco(k, Vector(p) + Vector((0, 0.25, -0.1)), "x", 1, 0.5)
    # main hip roof + cross gable over the front + gable window
    pans, ze, zr = telhado_hip(k, x0, x1, y0, y1, z2, 1.2, sl)
    for A, B in pans: pingentes(k, A, B, -0.4)
    gy1 = y1 + 2.6; gs = 1.15; gz = ze + 6.6 * gs
    for A, B, C, D in (((-6.6, gy1, ze), (-6.6, 1.5, ze), (0, 1.5, gz), (0, gy1, gz)), ((6.6, 1.5, ze), (6.6, gy1, ze), (0, gy1, gz), (0, 1.5, gz))):
        k.placa("Telhado", [A, B, C, D], 0.35, uaxis=Vector(B) - Vector(A)); neve_sheet(k, A, B, C, D, 0.36, 0.55, 6, 4)
        fascia(k, A, B)
    gt = z2 + 5.4 * gs
    k.placa("Madeira", [(-5.4, y1, z2), (5.4, y1, z2), (0, y1, gt)], T, up=Vector((0, -1, 0)))
    k.placa("Madeira", [(-5.4, y1 + 0.02, z2), (5.4, y1 + 0.02, z2), (0, y1 + 0.02, gt)], 0.0, up=Vector((0, 1, 0)))
    for sgx in (-1, 1):
        p, q = Vector((sgx * 6.6, gy1, ze + 0.35)), Vector((0, gy1, gz + 0.35))
        k.box("Madeira", (p + q) / 2 + Vector((0, 0, -0.15)), ((q - p).length, 0.2, 0.6), rot_dir(q - p))
    k.box("Telhado", (0, (gy1 + 1.5) / 2, gz + 0.45), (0.6, gy1 - 1.5, 0.3))
    janela(k, "x", y1 + 0.1, 1, 0, z2 + 2.6, 2.4, 2.6, "quebrada")
    # string lights: porch eave, main front eaves, cross-gable rakes
    L = inf["luzes"]
    luzes(k, [(x0 - 1.1, pe + 0.1, 9.45 + 0.0)] + [(x, pe + 0.1, 9.45) for x in (-9, -4.5, 0, 4.5, 9)] + [(x1 + 1.1, pe + 0.1, 9.45)], L)
    luzes(k, [(x0 - 1.1, y1 + 1.3, ze - 0.3), (-10.5, y1 + 1.3, ze - 0.3), (-6.7, y1 + 1.3, ze - 0.3)], L)
    luzes(k, [(6.7, y1 + 1.3, ze - 0.3), (10.5, y1 + 1.3, ze - 0.3), (x1 + 1.1, y1 + 1.3, ze - 0.3)], L)
    luzes(k, [(-6.5, gy1 + 0.15, ze - 0.2), (-3.2, gy1 + 0.15, ze + 3.5), (0, gy1 + 0.15, gz - 0.25), (3.2, gy1 + 0.15, ze + 3.5), (6.5, gy1 + 0.15, ze - 0.2)], L, sag=0.3)
    inf["spawn_frente_roblox"] = rb(Vector((0, py1 + 6, 0)))
    return inf


def chale(k):
    W, D, base, H, sl = 18.0, 14.0, 1.2, 10.0, 1.0
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2; zt = base + H
    k.z0 = 0.0
    inf = {"portas": [], "esconderijos": [], "comodos": [], "luzes": {}}
    k.box("Tijolo", (0, 0, base / 2 - 0.05), (W + 0.3, D + 0.3, base - 0.1))
    k.box("Madeira", (0, 0, base - 0.2), (W - 2 * T, D - 2 * T, 0.4), coll="Collision_Floors")
    k.box("Madeira", (0, 0, zt - 0.2), (W - 2 * T, D - 2 * T, 0.4), coll="Collision_Floors")
    fr, bk, lf, rt = [], [], [], []
    h, d = porta(k, "x", y1 - T / 2, 1, -3.0, base, 4.4, 8.0, "Door", guirl=True); fr.append(h); inf["portas"].append(d)
    h, d = porta(k, "x", y0 + T / 2, -1, -5.5, base, 4.0, 7.8, "Door_Back"); bk.append(h); inf["portas"].append(d)
    fr.append(janela(k, "x", y1 - T / 2, 1, -7.0, base + 4.8, 2.6, 4.6, "quebrada"))
    fr.append(janela(k, "x", y1 - T / 2, 1, 4.5, base + 4.8, 4.2, 4.6, "tabuas"))
    bk.append(janela(k, "x", y0 + T / 2, -1, 3.5, base + 4.8, 4.0, 4.6, "quebrada"))
    lf.append(janela(k, "y", x0 + T / 2, -1, -4.0, base + 4.8, 4.0, 4.6, "ok"))
    rt.append(janela(k, "y", x1 - T / 2, 1, 2.8, base + 4.8, 3.0, 4.6, "quebrada"))
    k.parede("Madeira", "x", y1 - T / 2, x0, x1, base, zt, T, fr, coll="Collision_Walls", collnome="parede_frente")
    k.parede("Madeira", "x", y0 + T / 2, x0, x1, base, zt, T, bk, coll="Collision_Walls", collnome="parede_fundos")
    k.parede("Madeira", "y", x0 + T / 2, y0 + T, y1 - T, base, zt, T, lf, coll="Collision_Walls", collnome="parede_esquerda")
    k.parede("Madeira", "y", x1 - T / 2, y0 + T, y1 - T, base, zt, T, rt, coll="Collision_Walls", collnome="parede_direita")
    for xx in (x0, x1):
        for yy in (y0, y1): k.box("Madeira", (xx, yy, (base + zt) / 2), (0.7, 0.7, zt - base))
    k.parede("Madeira", "y", 1.5, y0 + T, y1 - T, base, zt - 0.4, TI, [(-1.0, 3.0, base, base + 8.0, True)], coll="Collision_Walls", collnome="parede_interna")
    # living/kitchen (left) + bedroom (right)
    lareira(k, "y", x0 + T / 2, 1, 3.0, base, 4.0)
    balcao(k, -2.4, 1.3, y0 + T, y0 + T + 1.9, base)
    mesa(k, (-3.5, 1.8), 3.4, 2.4, 2.9, base)
    cadeira(k, (-3.5, -0.3, base), 0.0); cadeira(k, (-1.0, 4.4, base), -1.2, caida=True)
    inf["esconderijos"].append(cama(k, (6.4, -2.6), 0.0, base, 4.2, 7.4))
    inf["esconderijos"].append(guarda_roupa(k, (3.9, y1 - T - 1.35), math.pi, base, 4.4, 2.6, 8.0))
    inf["comodos"] = [{"nome": n, "centro_roblox": rb(Vector(c)), "tamanho": s} for n, c, s in (
        ("sala_cozinha", (-3.8, 0, base), [10.0, 9.4, 13]), ("quarto", (5.3, 0, base), [7.0, 9.4, 13]))]
    pans, ze, zr = telhado_gable(k, "x", x0, x1, y0, y1, zt, 1.4, 1.0, sl)
    for A, B, C, D in pans: pingentes(k, A, B, -0.4)
    chamine(k, x1, x1 + 1.6, -3.5, 0.0, zr + 2.5, 0.0, larga=(x1, x1 + 2.0, 7.0))
    # stoop with a little gable roof over the front door
    k.box("Madeira", (-3.0, y1 + 1.6, base - 0.2), (7.0, 3.2, 0.4), coll="Collision_Floors")
    for i in range(2):
        top = base * (1 - (i + 1) / 3)
        k.box("Madeira", (-3.0, y1 + 3.6 + i * 0.9, top / 2 + 0.2), (5.0, 0.9, top + 0.4))
    k.colbox("Collision_Floors", (-3.0, y1 + 4.0, base / 2 - 0.3), (5.0, 2.6, 0.8), Matrix.Rotation(-math.atan2(base, 2.4), 3, "X"), nome="degraus")
    for xx in (-6.2, 0.2):
        k.box("Madeira", (xx, y1 + 2.9, (base + 9.3) / 2), (0.45, 0.45, 9.3 - base))
    sp, _, szr = telhado_gable(k, "y", y1 - 0.5, y1 + 3.2, -6.6, 0.6, 9.4, 0.5, 0.3, 0.8, 0.3, empenas=False, bm=-3.0)
    for A, B, C, D in sp: pingentes(k, A, B, -0.3, 0.45)
    k.placa("Madeira", [(-6.5, y1 + 3.3, 9.4), (0.5, y1 + 3.3, 9.4), (-3.0, y1 + 3.3, 9.4 + 3.5 * 0.8)], 0.3, up=Vector((0, 1, 0)))
    guirlanda(k, [(-6.2, y1 + 3.6, 9.0), (-3.0, y1 + 3.6, 9.0), (0.2, y1 + 3.6, 9.0)], 0.7, 0.26)
    laco(k, Vector((-3.0, y1 + 3.85, 8.4)), "x", 1, 0.9)
    L = inf["luzes"]
    luzes(k, [(x0 - 1.3, y1 + 1.5, ze - 0.3), (-6.8, y1 + 1.5, ze - 0.3)], L)
    luzes(k, [(0.8, y1 + 1.5, ze - 0.3), (4.5, y1 + 1.5, ze - 0.3), (x1 + 1.3, y1 + 1.5, ze - 0.3)], L)
    luzes(k, [(x1 + 1.1, y1 + 1.5, ze), (x1 + 1.1, 0, zr - 0.2), (x1 + 1.1, y0 - 1.5, ze)], L, sag=0.35)
    inf["spawn_frente_roblox"] = rb(Vector((-3.0, y1 + 9, 0)))
    return inf


def loja(k):
    W, D, base, H, sl = 20.0, 18.0, 1.0, 10.5, 1.1
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2; z1, z2 = base + H, base + 2 * H
    k.z0 = 0.0
    inf = {"portas": [], "esconderijos": [], "comodos": [], "luzes": {}}
    k.box("Tijolo", (0, 0, base / 2 - 0.05), (W + 0.3, D + 0.3, base - 0.1))
    k.box("Madeira", (0, 0, base - 0.2), (W - 2 * T, D - 2 * T, 0.4), coll="Collision_Floors")
    for (a0, a1, b0, b1) in ((x0 + T, 5.9, y0 + T, y1 - T), (5.9, x1 - T, 6.0, y1 - T), (5.9, x1 - T, y0 + T, -5.0)):
        k.box("Madeira", ((a0 + a1) / 2, (b0 + b1) / 2, z1 - 0.3), (a1 - a0, b1 - b0, 0.6), coll="Collision_Floors")
    k.box("Madeira", (0, 0, z2 - 0.2), (W - 2 * T, D - 2 * T, 0.4), coll="Collision_Floors")
    fr, bk, lf, rt = [], [], [], []
    h, d = porta(k, "x", y1 - T / 2, 1, 3.0, base, 4.4, 8.2, "Door", guirl=True); fr.append(h); inf["portas"].append(d)
    h, d = porta(k, "x", y0 + T / 2, -1, -6.0, base, 4.0, 7.8, "Door_Back"); bk.append(h); inf["portas"].append(d)
    # display window: 3 x 2 panes, low sill, sign board "Brinquedos" above (atlas region placa_loja)
    vx0, vx1, vz0, vz1 = -8.6, -1.4, base + 1.4, base + 8.0
    for dd in (-1, 1): k.box("Madeira", ((vx0 + vx1) / 2 + dd * ((vx1 - vx0) / 2 + 0.2), y1 - T / 2 + 0.12, (vz0 + vz1) / 2), (0.4, T + 0.3, vz1 - vz0 + 0.6))
    k.box("Madeira", ((vx0 + vx1) / 2, y1 - T / 2 + 0.3, vz0 - 0.15), (vx1 - vx0 + 0.9, T + 0.7, 0.3))
    k.box("Neve", ((vx0 + vx1) / 2 + 0.4, y1 - T / 2 + 0.45, vz0 + 0.05), (vx1 - vx0 - 1.2, 0.5, 0.16))
    for i in range(1, 3): k.box("Madeira", (vx0 + i * (vx1 - vx0) / 3, y1 - T / 2, (vz0 + vz1) / 2), (0.16, 0.2, vz1 - vz0))
    k.box("Madeira", ((vx0 + vx1) / 2, y1 - T / 2, vz0 + 4.4), (vx1 - vx0, 0.2, 0.16))
    for i in range(3):
        for j, (b0, b1) in enumerate(((vz0, vz0 + 4.32), (vz0 + 4.48, vz1))):
            a0, a1 = vx0 + i * (vx1 - vx0) / 3 + 0.08, vx0 + (i + 1) * (vx1 - vx0) / 3 - 0.08
            if (i, j) in ((1, 0),):    # one big pane smashed
                for (cu, cz, du, dz) in ((a0, b0, 1, 1), (a1, b1, -1, -1), (a1, b0, -1, 1)):
                    lu, lz = (a1 - a0) * k.r.uniform(0.3, 0.6), (b1 - b0) * k.r.uniform(0.3, 0.6)
                    jj = (cu + du * lu * 0.4, cz + dz * lz * 0.4); pts = [(cu, cz), (cu + du * lu, cz), jj, (cu, cz + dz * lz)]
                    if du * dz < 0: pts = pts[::-1]
                    k.quad2("Vidro", [Vector((a, y1 - T / 2, b)) for a, b in pts], [((a - a0) / (a1 - a0), (b - b0) / (b1 - b0)) for a, b in pts])
                continue
            k.quad2("Vidro", [Vector((a0, y1 - T / 2, b0)), Vector((a1, y1 - T / 2, b0)), Vector((a1, y1 - T / 2, b1)), Vector((a0, y1 - T / 2, b1))], [(0, 0), (1, 0), (1, 1), (0, 1)])
    fr.append((vx0, vx1, vz0, vz1))
    k.box("Decor", (-1.5, y1 + 0.3, base + 11.6), (14.0, 0.3, 3.4), uv=REG["placa_loja"])
    k.box("Madeira", (-1.5, y1 + 0.35, base + 13.45), (14.6, 0.5, 0.3)); k.box("Neve", (-1.2, y1 + 0.4, base + 13.67), (12.5, 0.5, 0.16))
    for u, est in ((-5.0, "quebrada"), (5.0, "tabuas")): fr.append(janela(k, "x", y1 - T / 2, 1, u, z1 + 5.7, 3.8, 4.8, est))
    bk.append(janela(k, "x", y0 + T / 2, -1, 3.0, z1 + 4.8, 3.8, 5.0, "quebrada"))
    lf.append(janela(k, "y", x0 + T / 2, -1, -2.0, z1 + 4.8, 4.0, 5.0, "ok"))
    rt.append(janela(k, "y", x1 - T / 2, 1, 6.0, z1 + 4.8, 3.6, 5.0, "quebrada"))
    rt.append(janela(k, "y", x1 - T / 2, 1, -5.0, base + 4.9, 3.6, 5.0, "tabuas"))
    k.parede("Madeira", "x", y1 - T / 2, x0, x1, base, z2, T, fr, coll="Collision_Walls", collnome="parede_frente")
    k.parede("Madeira", "x", y0 + T / 2, x0, x1, base, z2, T, bk, coll="Collision_Walls", collnome="parede_fundos")
    k.parede("Madeira", "y", x0 + T / 2, y0 + T, y1 - T, base, z2, T, lf, coll="Collision_Walls", collnome="parede_esquerda")
    k.parede("Madeira", "y", x1 - T / 2, y0 + T, y1 - T, base, z2, T, rt, coll="Collision_Walls", collnome="parede_direita")
    for xx in (x0, x1):
        for yy in (y0, y1): k.box("Madeira", (xx, yy, (base + z2) / 2), (0.7, 0.7, z2 - base))
    # interior: shop room + stairs (right wall); upstairs bedroom (left) | storage (right)
    inf["escada"] = escada(k, 6.2, x1 - T - 0.05, 6.0, -5.0, base, z1, 14)
    guarda(k, (5.95, -5.0), (5.95, 6.0), z1, 3.0); guarda(k, (5.95, 6.0), (x1 - T, 6.0), z1, 3.0)
    k.parede("Madeira", "y", 0.0, y0 + T, y1 - T, z1, z2 - 0.4, TI, [(-8.0, -4.0, z1, z1 + 8.0, True)], coll="Collision_Walls", collnome="parede_interna")
    balcao(k, -3.0, 3.6, -3.4, -1.6, base)
    prateleira(k, "y", x0 + T / 2, 1, 1.5, base); prateleira(k, "y", x0 + T / 2, 1, -5.5, base)
    prateleira(k, "x", y0 + T / 2, 1, 1.0, base, 5.0)
    inf["esconderijos"].append(cama(k, (-6.0, 2.0), math.pi, z1, 4.4, 7.6))
    inf["esconderijos"].append(guarda_roupa(k, (-6.2, y0 + T + 1.35), 0.0, z1, 4.6, 2.6, 8.2))
    mesa(k, (3.0, 6.0), 2.4, 2.0, 2.6, z1)
    inf["comodos"] = [{"nome": n, "centro_roblox": rb(Vector(c)), "tamanho": s} for n, c, s in (
        ("loja", (0, 0, base), [19.0, 9.9, 17]), ("quarto", (-5, 0, z1), [9.3, 10.1, 17]), ("deposito_escada", (5, 0, z1), [9.3, 10.1, 17]))]
    pans, ze, zr = telhado_gable(k, "y", y0, y1, x0, x1, z2, 1.2, 1.3, sl)
    for A, B, C, D in pans: pingentes(k, A, B, -0.4)
    janela(k, "x", y1 + 0.05, 1, 0, z2 + 4.0, 2.6, 3.4, "quebrada")
    chamine(k, -6.5, -3.8, -4.0, -1.5, zr + 2.0, z2 - 0.5)
    # awning over the shop front
    aw = [(x0 - 0.3, y1 + 3.4, base + 8.6), (x1 + 0.3, y1 + 3.4, base + 8.6), (x1 + 0.3, y1 + 0.3, base + 9.6), (x0 - 0.3, y1 + 0.3, base + 9.6)]
    k.placa("Telhado", aw, 0.25, uaxis=Vector((1, 0, 0))); neve_sheet(k, *aw, 0.26, 0.45, 8, 2); fascia(k, aw[0], aw[1]); pingentes(k, aw[0], aw[1], -0.4)
    for xx in (x0 + 0.2, x1 - 0.2):
        k.box("Decor", (xx, y1 + 1.9, base + 9.0), (0.12, 3.0, 0.12), Matrix.Rotation(math.radians(-18), 3, "X"), uv=REG["ferro"])
    guirlanda(k, [(x0 + 0.5, y1 + 3.55, base + 8.25), (-5.0, y1 + 3.55, base + 8.25), (0.0, y1 + 3.55, base + 8.25), (5.0, y1 + 3.55, base + 8.25), (x1 - 0.5, y1 + 3.55, base + 8.25)], 0.6, 0.24)
    laco(k, Vector((3.0, y1 + 3.8, base + 7.7)), "x", 1, 0.9)
    L = inf["luzes"]
    luzes(k, [(x0 - 1.2, y1 + 1.4, ze - 0.2), (-5, y1 + 1.4, ze + 4.6), (0, y1 + 1.4, zr - 0.3), (5, y1 + 1.4, ze + 4.6), (x1 + 1.2, y1 + 1.4, ze - 0.2)], L, sag=0.35)
    luzes(k, [(x0, y1 + 3.6, base + 8.3), (-3.3, y1 + 3.6, base + 8.3), (3.3, y1 + 3.6, base + 8.3), (x1, y1 + 3.6, base + 8.3)], L, sag=0.35)
    inf["spawn_frente_roblox"] = rb(Vector((3.0, y1 + 9, 0)))
    return inf


VARIANTES = {"casa_vila": casa_vila, "chale": chale, "loja": loja}


# ============================================================== materials, render, export
def materiais():
    imgs = {}
    def img(key, fn):
        if key not in imgs: imgs[key] = bpy.data.images.load(os.path.join(TEXD, fn))
        return imgs[key]
    cache = {}
    def mat(part):
        key = "Luzes_" + part.split("_")[1] if part.startswith("Luzes") else ("Collision" if part.startswith("Collision") else tex_of(part))
        if key in cache: return cache[key]
        m = bpy.data.materials.new("M_" + str(key)); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
        if key.startswith("Luzes"):
            c = LUZ_CORES[key.split("_")[1]]
            b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = 18.0
        elif key == "Collision":
            b.inputs["Base Color"].default_value = (0.5, 0.1, 0.5, 1)
        else:
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = img(key, f"vila_{key}.png"); nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
            b.inputs["Roughness"].default_value = {"madeira": 0.88, "telhado": 0.8, "neve": 0.6, "tijolo": 0.9, "vidro": 0.06, "gelo": 0.12, "decor": 0.7}[key]
            b.inputs["Specular IOR Level"].default_value = 0.5 if key not in ("vidro", "gelo") else 0.9
            if key == "gelo":
                b.inputs["Transmission Weight"].default_value = 0.5
        cache[key] = m; return m
    return mat


def cena_noite(lamp=None, lamp_w=2600, solo=300):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("Noite"); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (0.02, 0.03, 0.065, 1); bg.inputs[1].default_value = 1.0
    moon = bpy.data.objects.new("Lua", bpy.data.lights.new("Lua", "SUN")); sc.collection.objects.link(moon)
    moon.data.energy = 0.55; moon.data.color = (0.6, 0.72, 1.0); moon.data.angle = math.radians(1.0)
    moon.rotation_euler = (math.radians(52), 0, math.radians(-150))
    if lamp:
        l = bpy.data.objects.new("Lampiao", bpy.data.lights.new("Lampiao", "POINT")); sc.collection.objects.link(l)
        l.data.energy = lamp_w; l.data.color = (1.0, 0.6, 0.3); l.data.shadow_soft_size = 0.4; l.location = lamp
    bpy.ops.mesh.primitive_plane_add(size=solo, location=(0, 0, 0)); g = bpy.context.object; g.name = "Chao"
    m = bpy.data.materials.new("ChaoNeve"); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(TEXD, "vila_neve.png"))
    tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (0.1, 0.1, 0.1)
    nt.links.new(tc.outputs["Object"], mp.inputs[0]); nt.links.new(mp.outputs[0], t.inputs[0]); nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.65
    g.data.materials.append(m)
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.use_denoising = False
    sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = 1.3
    return g


def camera(loc, alvo, lens=32, orto=None, clip=None):
    sc = bpy.context.scene
    cam = sc.camera or bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    sc.camera = cam; cam.location = loc
    d = Vector(alvo) - Vector(loc); cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens; cam.data.clip_end = 3000; cam.data.clip_start = clip or 0.1
    cam.data.type = "ORTHO" if orto else "PERSP"
    if orto: cam.data.ortho_scale = orto
    return cam


def render(path, res, samples):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.cycles.samples = samples; sc.cycles.max_bounces = 5; sc.cycles.use_adaptive_sampling = True
    sc.cycles.sample_clamp_indirect = 4.0
    sc.render.filepath = path; bpy.ops.render.render(write_still=True); print("RENDERED", path)


def tri_count(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def construir(nome, sem_render=False, rapido=False):
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras, bpy.data.images, bpy.data.worlds):
        for d_ in list(coll): coll.remove(d_)
    k = Kit({"casa_vila": 1225, "chale": 2412, "loja": 3112}[nome], tex_of, TILE)
    inf = VARIANTES[nome](k)
    objs = k.objetos(materiais())
    bpy.context.view_layer.update()
    tris = {n: tri_count(o) for n, o in objs.items()}
    vis = {n: t for n, t in tris.items() if not n.startswith("Collision")}
    tot = sum(vis.values()); print("TRIS", nome, tot, json.dumps(tris))
    lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3); partes = {}
    for n, o in objs.items():
        vs = [o.matrix_world @ v.co for v in o.data.vertices]
        a = Vector([min(v[i] for v in vs) for i in range(3)]); b = Vector([max(v[i] for v in vs) for i in range(3)])
        if not n.startswith("Collision"): lo = Vector(map(min, lo, a)); hi = Vector(map(max, hi, b))
        key = tex_of(n)
        partes[n] = {"tris": tris[n], "centro_caixa_roblox": rb((a + b) / 2), "tamanho_roblox": [round(b.x - a.x, 3), round(b.z - a.z, 3), round(b.y - a.y, 3)],
                     "pivo_roblox": rb(o.location), "textura": f"vila_{key}.png" if key else None,
                     "material_sugerido": {"madeira": "Wood", "telhado": "WoodPlanks", "neve": "Snow", "tijolo": "Brick", "vidro": "Glass", "gelo": "Ice", "decor": "Fabric"}.get(key, "Neon" if n.startswith("Luzes") else "SmoothPlastic"),
                     "colisao": n.startswith("Collision"), "visivel": not n.startswith("Collision")}
        if n.startswith("Luzes"): partes[n]["cor_neon_rgb"] = [round(c * 255) for c in LUZ_CORES[n.split("_")[1]]]
    luz = inf.pop("luzes"); luz.pop("_i", None)
    todas = [p for c in luz.values() for p in c]
    sug = todas[:: max(1, len(todas) // 8)][:8]
    info = {"nome": nome, "story": "NOITE-VILA", "tris_visiveis": tot, "tris_colisao": sum(t for n, t in tris.items() if n.startswith("Collision")),
            "tamanho_studs_roblox": [round(hi.x - lo.x, 2), round(hi.z - lo.z, 2), round(hi.y - lo.y, 2)],
            "origem": "chão (y = 0) no centro da planta das paredes. Roblox = (x, z, -y) do Blender. Frente da casa (porta principal) = -Z Roblox (LookVector).",
            "aviso_upload": "O upload Open Cloud pode girar o Model e descarta attachments: encaixe cada MeshPart pelo centro_caixa_roblox/tamanho_roblox deste arquivo e crie portas/esconderijos/luzes pelas posições abaixo.",
            "partes": partes, **inf,
            "luzes": {"lampadas_por_cor_roblox": luz, "pointlight_sugeridas_roblox": sug, "cores_neon_rgb": {c: [round(v * 255) for v in LUZ_CORES[c]] for c in LUZ_CORES},
                      "dica": "Luzes_<cor> = Material Neon; no máximo ~8 PointLights (Range 8, Brightness 1.5) nas posições sugeridas."},
            "colisao": [{"nome": c["nome"], "parte": c["parte"], "cframe_roblox": rb_cframe(c["c"], c["R"]), "tamanho_roblox": [round(c["size"][0], 3), round(c["size"][2], 3), round(c["size"][1], 3)]} for c in k.col],
            "colisao_dica": "Collision_* = proxies (Transparency 1, CanCollide true); todas as outras MeshParts CanCollide false. A lista 'colisao' tem as mesmas caixas como CFrame/Size para montar Parts se preferir."}
    os.makedirs(EXP, exist_ok=True)
    json.dump(info, open(os.path.join(EXP, f"{nome}_info.json"), "w"), indent=1, ensure_ascii=False)
    if tot > MAX_TRIS: print(f"AVISO: {nome} {tot} tris > {MAX_TRIS}")
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs.values(): o.select_set(True)
    kw = dict(filepath=os.path.join(EXP, f"{nome}.glb"), export_format="GLB", use_selection=True, export_yup=True, export_apply=True,
              export_image_format="JPEG", export_cameras=False, export_lights=False)
    try: bpy.ops.export_scene.gltf(export_jpeg_quality=90, **kw)
    except TypeError: bpy.ops.export_scene.gltf(**kw)
    print("GLB", nome, os.path.getsize(kw["filepath"]))
    os.makedirs(FONTE, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(FONTE, f"casa_{nome}.blend"), compress=True)
    if sem_render: return info
    for n, o in objs.items(): o.hide_render = n.startswith("Collision")
    sz = hi - lo; c = (hi + lo) / 2; R = max(sz.x, sz.y, sz.z)
    lamp = (c.x + sz.x * 0.55, hi.y + 9, 11.0)
    cena_noite(lamp, 2600 * (R / 30) ** 2)
    pl = []
    for cor, ps in luz.items():   # a few small coloured lights so the bulbs read as lights
        for p in ps[::6]:
            l = bpy.data.objects.new("pl", bpy.data.lights.new("pl", "POINT")); bpy.context.scene.collection.objects.link(l)
            l.data.energy = 6; l.data.color = LUZ_CORES[cor]; l.data.shadow_soft_size = 0.2; l.location = (p[0], -p[2], p[1]); pl.append(l)
    res, smp = ((640, 400), 24) if rapido else ((1280, 800), 96)
    pre = os.path.join(EVID, f"noite-vila-{nome}")
    camera((c.x + R * 0.95, hi.y + R * 1.25, R * 0.42), (c.x, c.y, sz.z * 0.36), 30); render(pre + "-1-frente.png", res, smp)
    camera((c.x - R * 1.15, lo.y - R * 1.05, R * 0.55), (c.x, c.y, sz.z * 0.4), 30); render(pre + "-2-tras.png", res, smp)
    # floor plans: ortho from above, camera clip just above the cut so the roof/upper floor are removed
    for o in objs.values():
        if o.name.startswith("Luzes"): o.hide_render = True
    sun_plan = bpy.data.objects.new("SolPlanta", bpy.data.lights.new("SolPlanta", "SUN")); bpy.context.scene.collection.objects.link(sun_plan)
    sun_plan.data.energy = 1.6; sun_plan.data.color = (1.0, 0.85, 0.7); sun_plan.rotation_euler = (math.radians(20), 0, math.radians(30))
    andares = [("3-planta", 7.5)] + ([("4-andar2", 7.5 + 10.5)] if "escada" in info else [])
    for tag, zc in andares:
        # hide everything above the cut that would shadow the plan: render with a cut light below and camera clip
        topz = 200.0
        camera((c.x, c.y, topz), (c.x, c.y, 0), 50, orto=max(sz.x, sz.y) * 1.08, clip=topz - zc)
        for o in objs.values():   # no shadows from the clipped upper geometry; cut walls drawn by the dark wall proxy
            o.visible_shadow = False
        cw = objs["Collision_Walls"]; cw.hide_render = False; cw.data.materials.clear(); cw.location.z = 0.06   # lift off the coplanar floor
        mcut = bpy.data.materials.get("Corte") or bpy.data.materials.new("Corte"); mcut.use_nodes = True; mcut["corte"] = 1
        mcut.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.03, 0.025, 0.02, 1); cw.data.materials.append(mcut)
        for m in bpy.data.materials:
            if m.get("corte") or not m.use_nodes or m.name == "ChaoNeve": continue
            nt = m.node_tree; out = nt.nodes["Material Output"]; src = out.inputs[0].links[0].from_socket
            mx = nt.nodes.new("ShaderNodeMixShader"); em = nt.nodes.new("ShaderNodeEmission"); em.inputs[0].default_value = (0.02, 0.015, 0.012, 1)
            gm = nt.nodes.new("ShaderNodeNewGeometry"); nt.links.new(gm.outputs["Backfacing"], mx.inputs[0])
            nt.links.new(src, mx.inputs[1]); nt.links.new(em.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], out.inputs[0]); m["corte"] = 1
        render(pre + f"-{tag}.png", (900, 900) if not rapido else (500, 500), smp // 2)
    return info


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    quais = [a for a in argv if not a.startswith("--")]
    quais = quais[0].split(",") if quais else list(VARIANTES)
    for n in quais:
        construir(n, "--sem-render" in argv, "--rapido" in argv)
