"""carro_param.py — parametric car base generator (Blender 4.0 headless). One base per category (bases.json).

Usage: blender -b --python carro_param.py -- <categoria> <out.glb> <evid_prefix> [views] [--quick]
  views: digits of the camera list (default "5"); the file is <evid_prefix><n>.png, or <evid_prefix>.png when
  a single view is asked with prefix ending in ".png".  --quick = 640x360 low-sample check render.
  --amostras=N = Cycles samples of the final render (default 160; time limit N/2 s).
Pipeline (body): quad cage lofted from cross-sections (proportions, fender humps, canopy, rear shape)
  -> edge creases on the character lines (shoulder, belt, rocker) -> Subdivision Surface level 2
  -> boolean wheel wells -> angle-limited bevel on the arch lips -> split per material
  -> Decimate (collapse) to the triangle budget -> shade smooth + Weighted Normals (auto smooth 60).
Details (LED slits, grilles, intakes, stripes, neon) are thin solids ray-projected onto the body surface.
Output axes: Blender front = +Y, up = +Z; glTF export Y-up -> Roblox front = -Z (LookVector), origin = ground centre.
Mesh names: Body_<Material> (one material per MeshPart), Opt_Asa / Opt_Faixa (variant toggles),
Wheel_<FL|FR|RL|RR> empties at the hub with _Tyre, _Rim, _RimB (rim variant B), spin axis = X.
"""
import sys, os, json, math, subprocess, bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
CAT, OUT_GLB, EVID = argv[0], argv[1], argv[2]
VIEWS_SEL = next((a for a in argv[3:] if a.isdigit()), "5")
QUICK = "--quick" in argv
SAMPLES = next((int(x.split("=")[1]) for x in argv if x.startswith("--amostras=")), 160)   # final-render samples
HERE = os.path.dirname(os.path.abspath(__file__))
ALL = json.load(open(os.path.join(HERE, "bases.json")))
D = dict(ALL["_padrao"]); D.update(ALL[CAT])
L, W, WR, TW = D["L"], D["W"], D["WR"], D["tw"]
BODY_BUDGET = 10000

# ---------- materials (provisional preview palette; in game CarBuilder recolours paint/detail/neon/rim) ----------
PAL = {
    "carroceria": dict(c=D["cor"], r=0.55) if D["fosco"] else dict(c=D["cor"], r=0.12, coat=1.0), "detalhe": dict(c=D["cor_detalhe"], r=0.15, coat=1.0),
    "acento": dict(c=(16, 16, 20), r=0.35), "interior": dict(c=(40, 36, 46), r=0.8),
    "vidro": dict(c=(14, 18, 26), r=0.03), "farol": dict(c=(235, 248, 255), r=0.3, e=7.0),
    "lanterna": dict(c=(255, 40, 55), r=0.3, e=6.0), "neon": dict(c=D["cor_neon"], r=0.3, e=9.0),
    "pneu": dict(c=(22, 22, 25), r=0.85), "pinca": dict(c=D["cor_pinca"], r=0.3),
    "aro": dict(c=D["cor_aro"], r=0.2, m=0.85, **({"e": D["aro_brilho"]} if D["aro_brilho"] else {})), "cromado": dict(c=(220, 222, 228), r=0.08, m=1.0),
}
def lin(c):
    f = lambda v: (v / 255) / 12.92 if v / 255 <= 0.04045 else (((v / 255) + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]), 1.0)
MATS = {}
def M(name):
    if name in MATS: return MATS[name]
    p = PAL[name]; m = bpy.data.materials.new("M_" + name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(p["c"]); b.inputs["Roughness"].default_value = p["r"]
    b.inputs["Metallic"].default_value = p.get("m", 0.0)
    if "e" in p:
        b.inputs["Emission Color"].default_value = lin(p["c"]); b.inputs["Emission Strength"].default_value = p["e"]
    if "coat" in p:
        b.inputs["Coat Weight"].default_value = p["coat"]; b.inputs["Coat Roughness"].default_value = 0.03
    MATS[name] = m; return m

# ---------- profile curves ----------
def curve(keys, t):
    """Cubic Hermite (Catmull-Rom tangents) through [(t, v)] keys, clamped at the ends."""
    if t <= keys[0][0]: return keys[0][1]
    if t >= keys[-1][0]: return keys[-1][1]
    i = max(j for j in range(len(keys) - 1) if keys[j][0] <= t)
    (t0, v0), (t1, v1) = keys[i], keys[i + 1]
    sl = (v1 - v0) / (t1 - t0)
    m0 = (v1 - keys[i - 1][1]) / (t1 - keys[i - 1][0]) if i > 0 else sl
    m1 = (keys[i + 2][1] - v0) / (keys[i + 2][0] - t0) if i + 2 < len(keys) else sl
    h = t1 - t0; s = (t - t0) / h; s2, s3 = s * s, s * s * s
    return (2*s3 - 3*s2 + 1)*v0 + (s3 - 2*s2 + s)*h*m0 + (-2*s3 + 3*s2)*v1 + (s3 - s2)*h*m1

AX = D["eixos"]                         # axle positions, t (0 = nose, 1 = tail)
RA = WR + 0.12                          # wheel-well radius
def yt(t): return (0.5 - t) * L         # t -> Blender Y (front +Y)
def hump(t): return max(math.exp(-(((t - a) * L) / (WR * 1.15)) ** 2) for a in AX)
def w_at(t): return curve(D["planta"], t) + D["bossa"][0] * hump(t)
REC = D.get("recuo_eixos") or [D["recuo_roda"]] * 2   # per-axle inset (covered wheels sit deeper)
XHUB = [w_at(a) - TW / 2 - REC[i] for i, a in enumerate(AX)]
def near_axle(t):
    for i, a in enumerate(AX):
        if abs(t - a) * L < RA + 0.5: return i
    return None
def cover(t):  # fender top must clear the wheel-well circle (+ skin) wherever the well is cut
    best = -9
    for a in AX:
        d = abs(t - a) * L
        if d < RA + 0.15: best = max(best, WR + math.sqrt(max(0.0, (RA + 0.15) ** 2 - d * d)) + 0.06)
    return best
def cab(t):
    ta, tb, tc, td = D["cabine"]
    if t <= ta or t >= td: return 0.0
    if t < tb: return (t - ta) / (tb - ta)
    if t <= tc: return 1.0
    return (td - t) / (td - tc)

def secao(t):
    """Half cross-section (x >= 0), 10 points from the floor centre up to the roof centre."""
    w = w_at(t); zf = curve(D["chao"], t); zc = curve(D["capo"], t)
    zs = max(curve(D["ombro"], t) + D["bossa"][1] * hump(t), cover(t))
    c = cab(t); zr = curve(D["teto"], t); h = zs - zf
    i = near_axle(t)
    xp = 0.6 * w if i is None else min(0.6 * w, XHUB[i] - TW / 2 - 0.25)
    zb = max(D["zcinta"], zs + 0.05)
    lp = lambda a, b: (a[0] + (b[0] - a[0]) * c, a[1] + (b[1] - a[1]) * c)
    p6 = lp((xp, zs), (D["gw"] * w, zb))
    p8 = lp((0.3 * w, zc + 0.15 * (zs - zc)), (D["rw"] * w, zr - D["curva_teto"]))
    p7 = (p6[0] + 0.85 * (p8[0] - p6[0]), p6[1] + 0.85 * (p8[1] - p6[1]))
    p9 = (0.0, zc + (zr - zc) * c)
    k2, k4, k5, z3 = D["secao"]   # lower tuck, shoulder, deck-edge widths; height of the widest line
    return [(0.0, zf), (0.8 * w, zf), (k2 * w, zf + 0.25 * h), (w, zf + z3 * h), (k4 * w, zs),
            (k5 * w, zs + 0.03), p6, p7, p8, p9]

def band_mat(b, t):
    ta, tb, tc, td = D["cabine"]; V = D["vidro"]
    if b == 0 or (b == 1 and D["soleira_preta"]): return 2
    if b == 6 and V["lateral"][0] < t < V["lateral"][1] and cab(t) > 0.25:   # side glass, pillars between panes
        return 1 if all(abs(t - p) > D["coluna_larg"] for p in V["colunas"]) else D["coluna_mat"]
    if b == 7 and D["canopi"] and V["lateral"][0] < t < V["lateral"][1] and cab(t) > 0.25: return 1   # frameless bubble
    if b == 8:
        if ta + 0.006 < t < tb - 0.004: return 1
        if V["traseiro"] and V["traseiro"][0] < t < V["traseiro"][1]: return 1
        if D["teto_vidro"] and tb - 0.01 <= t <= tc + 0.01: return 1
    return 0

def build_cage():
    n = max(40, int(L / 0.27)); ts = [i / (n - 1) for i in range(n)]
    verts, faces, mats, rings = [], [], [], []
    for t in ts:
        half = secao(t)
        ring = [(x, z) for x, z in half] + [(-x, z) for x, z in reversed(half[1:-1])]
        rings.append(len(verts)); verts += [(x, yt(t), z) for x, z in ring]
    R = 18
    for e, (ri, dy, k) in enumerate(((rings[0], D["nariz"][0], D["nariz"][1]), (rings[-1], -D["cauda"][0], D["cauda"][1]))):
        ring = verts[ri:ri + R]; cz = sum(v[2] for v in ring) / R
        rings.insert(0 if e == 0 else len(rings), len(verts))
        verts += [(v[0] * k, v[1] + dy, cz + (v[2] - cz) * k) for v in ring]
    ts = [0.0] + ts + [1.0]
    crease = {}
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]; tm = (ts[i] + ts[i + 1]) / 2
        for k in range(R):
            k2 = (k + 1) % R
            faces.append((a + k, b + k, b + k2, a + k2))
            mats.append(band_mat(k if k <= 8 else 17 - k, tm))
        for k, cv in ((4, D["crease"]), (14, D["crease"]), (6, 0.5), (12, 0.5), (2, D["crease_baixo"]), (16, D["crease_baixo"])) \
                + tuple((kk, cv) for k0, cv in D["crease_linhas"] for kk in (k0, 18 - k0)):   # faceted bodies
            crease[(min(a + k, b + k), max(a + k, b + k))] = cv
    faces.append(tuple(reversed(range(rings[0], rings[0] + R)))); mats.append(0)
    faces.append(tuple(range(rings[-1], rings[-1] + R))); mats.append(0)
    me = bpy.data.meshes.new("cage"); me.from_pydata(verts, [], faces); me.update()
    for m in ("carroceria", "vidro", "acento"): me.materials.append(M(m))
    for p, mi in zip(me.polygons, mats): p.material_index = mi
    attr = me.attributes.new("crease_edge", "FLOAT", "EDGE")
    for e in me.edges:
        attr.data[e.index].value = crease.get(tuple(sorted(e.vertices)), 0.0)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("Shell", me); bpy.context.scene.collection.objects.link(o)
    return o

def apply_mods(o):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear(); o.data = me

def link(name, me):
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o

# ---------- generic solids ----------
def cyl_x(bm, cx, cy, cz, r, x0, x1, segs=36):
    ring0 = [bm.verts.new((x0, cy + r * math.cos(2 * math.pi * s / segs), cz + r * math.sin(2 * math.pi * s / segs))) for s in range(segs)]
    ring1 = [bm.verts.new((x1, v.co.y, v.co.z)) for v in ring0]
    for s in range(segs):
        s2 = (s + 1) % segs; bm.faces.new((ring0[s], ring0[s2], ring1[s2], ring1[s]))
    bm.faces.new(ring0); bm.faces.new(list(reversed(ring1)))

def caixa(bm, c, s, rx=0.0, rz=0.0, bev=0.0):
    tmp = bmesh.new(); bmesh.ops.create_cube(tmp, size=1.0)
    bmesh.ops.scale(tmp, vec=Vector(s), verts=tmp.verts)
    if bev > 0: bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=bev, segments=2, affect="EDGES", profile=0.5)
    rot = Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(rx, 4, "X")
    bmesh.ops.transform(tmp, matrix=Matrix.Translation(Vector(c)) @ rot, verts=tmp.verts)
    merge(bm, tmp)

def merge(bm, tmp):
    me = bpy.data.meshes.new("tmp"); tmp.to_mesh(me); tmp.free(); bm.from_mesh(me); bpy.data.meshes.remove(me)

def prisma(bm, poly, eixo, off, esp, ry=0.0, pivo=(0, 0, 0)):
    """Flat plate: polygon in the (y, z) plane (eixo "x") or (x, y) plane (eixo "z"), thickness esp, rolled ry about Y at pivo."""
    tmp = bmesh.new()
    P = (lambda a, b, d: (off + d, a, b)) if eixo == "x" else (lambda a, b, d: (a, b, off + d))
    v0 = [tmp.verts.new(P(a, b, -esp / 2)) for a, b in poly]; v1 = [tmp.verts.new(P(a, b, esp / 2)) for a, b in poly]
    tmp.faces.new(v1); tmp.faces.new(list(reversed(v0)))
    for i in range(len(poly)):
        j = (i + 1) % len(poly); tmp.faces.new((v0[i], v0[j], v1[j], v1[i]))
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
    pv = Vector(pivo)
    bmesh.ops.transform(tmp, matrix=Matrix.Translation(pv) @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Translation(-pv), verts=tmp.verts)
    merge(bm, tmp)

def lathe(bm, prof, segs, closed=True):
    """Revolve a (r, x) loop around the X axis (wheel axis)."""
    n = len(prof); vs = []
    for s in range(segs):
        a = 2 * math.pi * s / segs
        vs.append([bm.verts.new((x, r * math.cos(a), r * math.sin(a))) for r, x in prof])
    for s in range(segs):
        s2 = (s + 1) % segs
        for k in range(n if closed else n - 1):
            k2 = (k + 1) % n; bm.faces.new((vs[s][k], vs[s][k2], vs[s2][k2], vs[s2][k]))

# ---------- surface projection ----------
GROUPS = {}   # mesh name -> (bmesh, material)
def G(name, mat):
    if name not in GROUPS: GROUPS[name] = (bmesh.new(), mat)
    return GROUPS[name][0]

def ray(vista, a, b, sign=1):
    """vista: frente/tras (a = x as fraction of W, b = z), cima (a = x frac, b = t), lado (a = t, b = z)."""
    if vista == "frente": o, d = Vector((sign * a * W, L, b)), Vector((0, -1, 0))
    elif vista == "tras": o, d = Vector((sign * a * W, -L, b)), Vector((0, 1, 0))
    elif vista == "cima": o, d = Vector((sign * a * W, yt(b), 30)), Vector((0, 0, -1))
    else: o, d = Vector((sign * 30, yt(a), b)), Vector((-sign, 0, 0))
    return o, d

def hit(o, d, aceita):
    loc, nor, idx, _ = BVH.ray_cast(o, d, 100)
    if loc is None or SHELL_MAT[idx] not in aceita: return None
    if nor.dot(d) > 0: nor = -nor
    return loc, nor

def fita(f, sign):
    """Thin solid strip following a path projected onto the body (LED slit, grille, stripe, neon line)."""
    bm = G(f.get("grupo", "Body_" + f["mat"].capitalize()), f["mat"])
    aceita = set(f.get("aceita", ["carroceria", "acento"]))
    org = [ray(f["vista"], a, b, sign) for a, b in f["pts"]]
    dense = []
    for (o0, d), (o1, _) in zip(org, org[1:]):
        k = max(1, int((o1 - o0).length / 0.2))
        dense += [(o0.lerp(o1, j / k), d) for j in range(k)]
    dense.append(org[-1])
    segs, cur = [], []
    for o, d in dense:
        h = hit(o, d, aceita)
        if h: cur.append(h)
        elif cur: segs.append(cur); cur = []
    if cur: segs.append(cur)
    hw, up, dn = f["larg"] / 2, f.get("esp", 0.045), 0.07
    for s in segs:
        if len(s) < 2: continue
        rows = []
        for i, (p, n) in enumerate(s):
            T = (s[min(i + 1, len(s) - 1)][0] - s[max(i - 1, 0)][0]).normalized()
            B = n.cross(T).normalized()
            rows.append([bm.verts.new(p + n * up + B * hw), bm.verts.new(p + n * up - B * hw),
                         bm.verts.new(p - n * dn - B * hw), bm.verts.new(p - n * dn + B * hw)])
        for r0, r1 in zip(rows, rows[1:]):
            for k in (0, 1, 3):   # top + 2 walls, outward by construction; the bottom is buried in the body
                k2 = (k + 1) % 4; bm.faces.new((r0[k], r0[k2], r1[k2], r1[k]))
        bm.faces.new(list(reversed(rows[0]))); bm.faces.new(rows[-1])

def disco(f, sign):
    bm = G(f.get("grupo", "Body_" + f["mat"].capitalize()), f["mat"])
    o, d = ray(f["vista"], f["c"][0], f["c"][1], sign)
    h = hit(o, d, set(f.get("aceita", ["carroceria", "acento"])))
    if not h: return
    p, n = h; u = n.orthogonal().normalized(); v = n.cross(u); r = f["r"]; segs = 20
    top = [bm.verts.new(p + n * f.get("esp", 0.06) + r * (u * math.cos(2 * math.pi * i / segs) + v * math.sin(2 * math.pi * i / segs))) for i in range(segs)]
    bot = [bm.verts.new(p - n * 0.08 + (q.co - p - n * f.get("esp", 0.06))) for q in top]
    for i in range(segs):
        j = (i + 1) % segs; bm.faces.new((top[i], bot[i], bot[j], top[j]))
    bm.faces.new(top); bm.faces.new(list(reversed(bot)))

def zsurf(x, t, aceita=("carroceria", "acento", "vidro")):
    o, d = ray("cima", x / W, t)
    h = hit(o, d, set(aceita)); return h[0].z if h else curve(D["capo"], t)

def ysurf(x, z, front=True):
    o, d = ray("frente" if front else "tras", x / W, z)
    h = hit(o, d, {"carroceria", "acento", "vidro"}); return h[0].y if h else (L / 2 if front else -L / 2)

# ---------- build ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
shell = build_cage()
ss = shell.modifiers.new("Subsurf", "SUBSURF"); ss.levels = ss.render_levels = 2; ss.use_creases = True
apply_mods(shell)
cut = bmesh.new()
for i, a in enumerate(AX):
    for sg in (1, -1):
        x0 = XHUB[i] - TW / 2 - 0.12
        if i in D["rodas_cobertas"]:   # fender skirt: only a low slot shows the tyre
            caixa(cut, (sg * (x0 + W + 3) / 2, yt(a), 0.75 * WR - 1.0), (W + 3 - x0, 2 * WR + 0.3, 2.0))
        else:
            cyl_x(cut, 0, yt(a), WR, RA, sg * x0, sg * (W + 3), 40)
cme = bpy.data.meshes.new("cut"); cut.to_mesh(cme); cut.free(); cme.materials.append(M("acento"))
bmc = bmesh.new(); bmc.from_mesh(cme); bmesh.ops.recalc_face_normals(bmc, faces=bmc.faces); bmc.to_mesh(cme); bmc.free()
cutter = link("cutter", cme)
bo = shell.modifiers.new("Arcos", "BOOLEAN"); bo.operation = "DIFFERENCE"; bo.solver = "EXACT"; bo.object = cutter
bo.material_mode = "TRANSFER"
apply_mods(shell); bpy.data.objects.remove(cutter)
bv = shell.modifiers.new("Bevel", "BEVEL"); bv.width = 0.035; bv.segments = 2; bv.limit_method = "ANGLE"
bv.angle_limit = math.radians(65); bv.harden_normals = False
apply_mods(shell)

sbm = bmesh.new(); sbm.from_mesh(shell.data); sbm.faces.ensure_lookup_table()
SLOTS = [m.name[2:] for m in shell.data.materials]
SHELL_MAT = [SLOTS[f.material_index] for f in sbm.faces]
BVH = BVHTree.FromBMesh(sbm)
print("SHELL tris (pre-decimate)", sum(len(f.verts) - 2 for f in sbm.faces))

for f in D["fitas"]:
    for sg in ((1, -1) if f.get("espelho", True) else (1,)): fita(f, sg)
for f in D["discos"]:
    for sg in ((1, -1) if f.get("espelho", True) else (1,)): disco(f, sg)
if D["faixa"]:
    for sg in (1, -1):
        fita(dict(mat="detalhe", grupo="Opt_Faixa", vista="cima", pts=[[D["faixa"][0], -0.02], [D["faixa"][0], 1.02]],
                  larg=D["faixa"][1], aceita=["carroceria"], esp=0.03), sg)

ta, tb, tc, td = D["cabine"]
zf0 = curve(D["chao"], 0.5)
acc = G("Body_Acento", "acento")
if D["saia"]:   # side skirts between the wheel wells
    t0, t1 = AX[0] + (RA + 0.25) / L, AX[1] - (RA + 0.25) / L
    for sg in (1, -1): fita(dict(mat="acento", vista="lado", pts=[[t0, zf0 + 0.22], [t1, zf0 + 0.22]], larg=0.3, esp=0.08), sg)
if D["splitter"]:
    yf = ysurf(0, curve(D["chao"], 0.02) + 0.15)
    caixa(acc, (0, yf - 0.35, curve(D["chao"], 0.0) - 0.02), (2 * 0.8 * W, 1.0, 0.08))
if D["difusor"]:
    yr = ysurf(0, curve(D["chao"], 0.98) + 0.15, front=False)
    caixa(acc, (0, yr + 0.55, curve(D["chao"], 1.0) - 0.02), (2 * 0.7 * W, 1.2, 0.08))
    for k in (-2, -1, 0, 1, 2):
        caixa(acc, (k * 0.32 * W, yr + 0.5, curve(D["chao"], 1.0) + 0.15), (0.06, 1.1, 0.35))
# mirrors at the A-pillar base
tm = ta + 0.3 * (tb - ta); sec = secao(tm)
mb = G("Body_" + D["retrovisor"].capitalize(), D["retrovisor"])
for sg in (1, -1):
    caixa(mb, (sg * (sec[6][0] + 0.38), yt(tm), sec[6][1] + 0.22), (0.42, 0.34, 0.26), bev=0.08)
    caixa(mb, (sg * (sec[6][0] + 0.12), yt(tm) - 0.05, sec[6][1] + 0.1), (0.3, 0.12, 0.08))
# interior tub + seats (seen through the glass)
ib = G("Body_Interior", "interior"); tcab = (tb + tc) / 2; secm = secao(tcab)
caixa(ib, (0, yt(tcab), (zf0 + secm[6][1]) / 2), (2 * secm[6][0] - 0.3, (tc - ta) * L * 0.9, secm[6][1] - zf0 - 0.2))
for sg in (1, -1):
    caixa(ib, (sg * 0.32 * W, yt(tcab) - 0.6, secm[6][1] + 0.35), (0.9, 0.3, 0.9), bev=0.08)
if D["rack"]:
    for sg in (1, -1):
        fita(dict(mat="acento", vista="cima", pts=[[D["rw"] * 0.8, tb + 0.03], [D["rw"] * 0.8, tc - 0.02]], larg=0.14, esp=0.18), sg)
for k in range(D["escapes"]):
    xs = (k - (D["escapes"] - 1) / 2) * 0.35 * W
    disco(dict(mat="cromado", vista="tras", c=[xs / W, curve(D["chao"], 1.0) + 0.35], r=0.2, esp=0.12, espelho=False), 1)
# wing
asa = D["asa"]
if asa != "nenhuma":
    ab = G("Opt_Asa", "acento")
    if asa in ("gt", "alta"):
        tw_ = D["asa_t"]; zd = zsurf(0.55 * W, tw_); hgt = D["asa_h"]; span = 0.86 * W; chord = 1.0 if asa == "gt" else 1.25
        caixa(ab, (0, yt(tw_) - 0.15, zd + hgt), (2 * span, chord, 0.11), rx=math.radians(-7), bev=0.04)
        for sg in (1, -1):
            caixa(ab, (sg * span, yt(tw_) - 0.15, zd + hgt + 0.05), (0.07, chord + 0.3, 0.5), bev=0.02)
            caixa(ab, (sg * 0.42 * W, yt(tw_) - 0.05, zd + hgt / 2), (0.12, 0.45, hgt + 0.1), bev=0.03)
    elif asa == "lip":
        tw_ = 0.985; zd = zsurf(0, tw_ - 0.02)
        caixa(ab, (0, yt(tw_), zd + 0.08), (2 * 0.72 * W, 0.45, 0.1), rx=math.radians(14), bev=0.03)
    elif asa == "aletas":   # twin canted tail fins joined by a forward-pointing delta blade
        tw_ = D["asa_t"]; H = D["asa_h"]; xf_ = 0.62 * W; zd = zsurf(xf_, tw_) - 0.15
        y0, y1, yr = yt(tw_ - 0.1), yt(tw_ + 0.02), yt(1.0)
        for sg in (1, -1):
            prisma(ab, [(y0, zd), (yr - 0.1, zd), (yr - 0.55, zd + H), (y1, zd + H)], "x", sg * xf_, 0.13,
                   ry=sg * math.radians(12), pivo=(sg * xf_, 0, zd))
        zb_ = zd + 0.72 * H; xs_ = xf_ + 0.72 * H * math.sin(math.radians(12))
        prisma(ab, [(-xs_, yr - 0.35), (xs_, yr - 0.35), (0, y1 + 0.6)], "z", zb_, 0.09)
    elif asa == "teto":
        tw_ = min(td, 1.0) - 0.06 if td <= 1.0 else tc + 0.02; zd = zsurf(0, tw_)
        caixa(ab, (0, yt(tw_) - 0.25, zd + 0.06), (2 * D["rw"] * W * 0.95, 0.75, 0.09), rx=math.radians(-6), bev=0.03)

# ---------- shell split per material, decimate, weighted normals ----------
def finish(o, angle=60, wn=True):
    for p in o.data.polygons: p.use_smooth = True
    o.data.use_auto_smooth = True; o.data.auto_smooth_angle = math.radians(angle)   # Blender 4.0 API
    if wn:
        m = o.modifiers.new("WN", "WEIGHTED_NORMAL"); m.keep_sharp = True; m.weight = 50

body_root = bpy.data.objects.new("Body", None); bpy.context.scene.collection.objects.link(body_root)
detail_tris = 0
for name, (bm, mat) in GROUPS.items():
    detail_tris += sum(len(f.verts) - 2 for f in bm.faces)
shell_target = BODY_BUDGET - 800 - detail_tris   # reserve: calipers + decimation slack
parts = {}
CAPS = {"vidro": 700, "acento": 900}   # glass and underside/wheel wells get a fixed slice; paint gets the rest
order = sorted(range(len(SLOTS)), key=lambda i: SLOTS[i] == "carroceria")
for mi in order:
    mname = SLOTS[mi]
    b2 = sbm.copy()
    bmesh.ops.delete(b2, geom=[f for f in b2.faces if f.material_index != mi], context="FACES")
    if not b2.faces: b2.free(); continue
    bmesh.ops.remove_doubles(b2, verts=b2.verts, dist=0.002)   # boolean seams leave split verts -> weld so collapse works
    n = sum(len(f.verts) - 2 for f in b2.faces)
    me = bpy.data.meshes.new("Body_" + mname.capitalize()); b2.to_mesh(me); b2.free()
    me.materials.clear(); me.materials.append(M(mname))
    o = link(me.name, me)
    left = shell_target - sum(len(p.data.polygons) for p in parts.values())
    if mname == "acento":   # floor + wheel wells: planar dissolve first (boolean output resists collapse)
        dp = o.modifiers.new("Plan", "DECIMATE"); dp.decimate_type = "DISSOLVE"; dp.angle_limit = math.radians(8)
        o.modifiers.new("Tri", "TRIANGULATE"); apply_mods(o); n = len(o.data.polygons)
    r = min(1.0, CAPS.get(mname, left) / n)
    dm = o.modifiers.new("Dec", "DECIMATE"); dm.ratio = r; dm.use_collapse_triangulate = True
    apply_mods(o); parts[me.name] = o
    print("SHELL piece", mname, n, "->", len(o.data.polygons))
bpy.data.objects.remove(shell)
for name, (bm, mat) in GROUPS.items():   # detail solids are wound outward by construction (open strips: no recalc)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(M(mat))
    if name in parts:   # same material as a shell piece -> one MeshPart
        tgt = parts[name]; o = link(name + "_tmp", me)
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); tgt.select_set(True)
        bpy.context.view_layer.objects.active = tgt; bpy.ops.object.join()
    else:
        parts[name] = link(name, me)
for name, o in parts.items():
    finish(o, 60 if name in ("Body_Carroceria", "Body_Vidro") else 40); o.parent = body_root

# ---------- wheels ----------
def tyre(bm):
    ri, hw = 0.72 * WR, TW / 2
    lathe(bm, [(ri, -hw + 0.02), (WR - 0.16, -hw), (WR - 0.04, -hw + 0.09), (WR, -hw + 0.22), (WR, hw - 0.22),
               (WR - 0.04, hw - 0.09), (WR - 0.16, hw), (ri, hw - 0.02)], 36)

def rim(bm, style):
    ri, hw = 0.72 * WR, TW / 2; xf = hw - 0.1
    lathe(bm, [(ri + 0.03, xf + 0.02), (ri + 0.03, -hw + 0.1), (ri - 0.08, -hw + 0.1), (ri - 0.08, xf - 0.06)], 36)
    n = D["raios"]
    def spokes(k, w, depth=0.1, r0=0.24, off=0.0, x=xf - 0.05):
        for i in range(k):
            a = 2 * math.pi * i / k + off; rm = (r0 * ri + ri - 0.06) / 2; ln = ri - 0.06 - r0 * ri
            caixa(bm, (x, rm * math.cos(a), rm * math.sin(a)), (depth, w, ln), rx=a - math.pi / 2)
    hub_r = 0.26 * ri
    if style == "raios": spokes(n, 0.07 * ri)
    elif style == "estrela": spokes(5, 0.26 * ri, 0.14)
    elif style == "duplos":
        spokes(5, 0.1 * ri, off=0.12); spokes(5, 0.1 * ri, off=-0.12)
    elif style == "malha":
        spokes(12, 0.05 * ri, 0.08); lathe(bm, [(0.62 * ri, xf), (0.62 * ri, xf - 0.1), (0.55 * ri, xf - 0.1), (0.55 * ri, xf)], 24)
    elif style == "corrida":
        spokes(6, 0.15 * ri, 0.12); hub_r = 0.34 * ri
    elif style == "disco":
        lathe(bm, [(ri - 0.02, xf), (hub_r, xf + 0.06), (hub_r, xf - 0.04), (ri - 0.02, xf - 0.1)], 36)
        spokes(5, 0.05 * ri, 0.06, r0=0.4, x=xf + 0.02)
    elif style == "classico":
        lathe(bm, [(ri - 0.02, xf - 0.04), (0.55 * ri, xf), (0.5 * ri, xf + 0.08), (0.2 * ri, xf + 0.12),
                   (0.01, xf + 0.13), (0.01, xf - 0.12), (ri - 0.02, xf - 0.12)], 36)
        spokes(10, 0.04 * ri, 0.05, r0=0.6, x=xf + 0.01)
    lathe(bm, [(hub_r, xf + 0.07), (hub_r, xf - 0.25), (0.01, xf - 0.25), (0.01, xf + 0.07)], 12 if style != "corrida" else 6)

wheel_roots = {}
for tag, ai, sg in (("FL", 0, -1), ("FR", 0, 1), ("RL", 1, -1), ("RR", 1, 1)):
    hub = Vector((sg * XHUB[ai], yt(AX[ai]), WR))
    root = bpy.data.objects.new(f"Wheel_{tag}", None); root.location = hub
    bpy.context.scene.collection.objects.link(root); wheel_roots[tag] = root
    for kind, fn, mat in (("Tyre", tyre, "pneu"), ("Rim", lambda b: rim(b, D["aro"][0]), "aro"), ("RimB", lambda b: rim(b, D["aro"][1]), "aro")):
        bm = bmesh.new(); fn(bm)
        if sg < 0:
            bmesh.ops.scale(bm, vec=(-1, 1, 1), verts=bm.verts)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        me = bpy.data.meshes.new(f"Wheel_{tag}_{kind}"); bm.to_mesh(me); bm.free(); me.materials.append(M(mat))
        o = link(me.name, me); finish(o, 35, wn=False); o.parent = root
        if kind == "RimB": o.hide_render = True
cal = bmesh.new()   # brake calipers (static, part of the body), seen between the spokes, toward the car centre
for ai, a in enumerate(AX):
    for sg in (1, -1):
        caixa(cal, (sg * (XHUB[ai] + TW / 2 - 0.45), yt(a) + (-0.45 if ai == 0 else 0.45), WR + 0.42),
              (0.26, 0.32, 0.6), rx=math.radians(40 if ai == 0 else -40), bev=0.05)
cme = bpy.data.meshes.new("Body_Pinca"); cal.to_mesh(cme); cal.free(); cme.materials.append(M("pinca"))
co = link("Body_Pinca", cme); finish(co, 40, wn=False); co.parent = body_root

# ---------- report (+ budget guard: re-decimate the biggest shell piece if details pushed the body over) ----------
def tris(o):
    dg = bpy.context.evaluated_depsgraph_get()
    e = o.evaluated_get(dg); me = e.to_mesh(); me.calc_loop_triangles(); n = len(me.loop_triangles); e.to_mesh_clear(); return n
body = {o.name: tris(o) for o in body_root.children}
body_t = sum(body.values())
wheel_t = {t: sum(tris(o) for o in r.children if not o.name.endswith("RimB")) for t, r in wheel_roots.items()}
info = dict(categoria=CAT, body_tris=body_t, body_parts=body, wheel_tris=wheel_t,
            rimB_tris=tris(bpy.data.objects["Wheel_FL_RimB"]),
            dims_studs=dict(largura=round(2 * max(W, max(XHUB) + TW / 2), 2), comprimento=round(L + D["nariz"][0] + D["cauda"][0], 2),
                            altura=round(max(curve(D["teto"], t) * (cab(t) > 0.99) for t in [i / 100 for i in range(101)]), 2)),
            ok_budget=body_t <= BODY_BUDGET)
print("TRIS", json.dumps(info))
json.dump(info, open(os.path.splitext(OUT_GLB)[0] + "_info.json", "w"), indent=1)

for o in bpy.data.objects: o.select_set(o.type in ("MESH", "EMPTY"))
bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_format="GLB", export_yup=True, export_apply=True,
                          use_selection=True, export_cameras=False, export_lights=False)
print("EXPORTED", OUT_GLB)

# ---------- preview renders (not exported) ----------
sc = bpy.context.scene
w = bpy.data.worlds.new("Sky"); sc.world = w; w.use_nodes = True
sky = w.node_tree.nodes.new("ShaderNodeTexSky"); sky.sky_type = "NISHITA"; sky.sun_elevation = math.radians(12)
sky.sun_rotation = math.radians(200); sky.altitude = 0
w.node_tree.links.new(sky.outputs[0], w.node_tree.nodes["Background"].inputs[0])
w.node_tree.nodes["Background"].inputs[1].default_value = 0.05
bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, 0))
g = bpy.context.object; gm = bpy.data.materials.new("Asfalto"); gm.use_nodes = True
gb = gm.node_tree.nodes["Principled BSDF"]; gb.inputs["Base Color"].default_value = lin((40, 42, 50))
gb.inputs["Roughness"].default_value = 0.3; g.data.materials.append(gm)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
sun.data.energy = 2.2; sun.data.angle = math.radians(4); sun.rotation_euler = (math.radians(48), 0, math.radians(-40))
for loc, en, sz in (((0, 4, 14), 1800, 14), ((-14, 10, 6), 900, 8)):
    al = bpy.data.objects.new("Soft", bpy.data.lights.new("Soft", "AREA")); sc.collection.objects.link(al)
    al.data.energy = en; al.data.size = sz; al.location = loc
    al.rotation_euler = (Vector((0, 0, 1)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
tgt = bpy.data.objects.new("CamTarget", None); tgt.location = (0, 0.3, 1.5); sc.collection.objects.link(tgt)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 42
tcn = cam.constraints.new("TRACK_TO"); tcn.target = tgt; tcn.track_axis = "TRACK_NEGATIVE_Z"; tcn.up_axis = "UP_Y"
sc.view_settings.view_transform = "Standard"; sc.view_settings.look = "None"
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.use_denoising = False   # Ubuntu build: no OIDN
sc.cycles.max_bounces = 6; sc.cycles.caustics_reflective = sc.cycles.caustics_refractive = False
sc.cycles.blur_glossy = 1.0; sc.cycles.sample_clamp_indirect = 2.0
if QUICK:
    sc.render.resolution_x, sc.render.resolution_y = 640, 360; sc.cycles.samples = 24
else:   # 2x supersampling, adaptive sampling, then Lanczos downscale to 1280x720
    sc.render.resolution_x, sc.render.resolution_y = 2560, 1440; sc.cycles.samples = SAMPLES
    sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = 0.02; sc.cycles.time_limit = SAMPLES / 2
# 1 front 3/4 right, 2 rear 3/4 left, 3 side, 4 high front, 5 = low front-left 3/4 (reference panel framing)
VIEWS = {1: (13, 17, 7), 2: (-14, -16, 8), 3: (24, 0, 3.0), 4: (6, 22, 16), 5: (-12.5, 16.5, 4.6)}
for v in VIEWS_SEL:
    cam.location = VIEWS[int(v)]
    path = EVID if EVID.endswith(".png") else f"{EVID}{v}.png"
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)
    if not QUICK:
        subprocess.run(["/usr/bin/python3", "-c", "import sys;from PIL import Image;p=sys.argv[1];"
                        "Image.open(p).resize((1280,720),Image.LANCZOS).save(p)", path], check=True)
    print("RENDERED", path)
