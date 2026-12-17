"""barco_param.py — parametric aluminium jon boat + tiller outboard (Blender 4.0 headless). Params: barcos.json.

Usage: blender -b --factory-startup --python barco_param.py -- <nome> <out_dir> <evid_prefix> [--rapido] [--sem-render]
  out_dir gets <nome>.glb, <nome>.fbx, <nome>_info.json and texturas/<nome>_*.png; the .blend goes to
  ../../assets/fonte/barco_<nome>.blend.  --rapido = 640x360 low-sample renders.
Output hierarchy (1 unit = 1 stud, origin = bottom centre of the hull, front = +Y -> Roblox -Z):
  Boat (empty)
    Hull_Paint, Hull_Aluminium, Seats_Wood, Deck_Metal, Deck_Plastic   (one material + one texture each)
    Motor (empty at the vertical steering axis; rotate about local Z/Roblox Y to steer)
      Motor_Plastic, Motor_Metal
      Propeller (empty at the hub; spin about local Y/Roblox Z) -> Propeller_Blades
Textures are procedural shader graphs (wild_comum DSL) baked with Cycles, AO included.
"""
import sys, os, json, math, bpy
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from wild_comum import *  # noqa

argv = sys.argv[sys.argv.index("--") + 1:]
NOME, OUT, EVID = argv[0], argv[1], argv[2]
RAPIDO, SEM_RENDER = "--rapido" in argv, "--sem-render" in argv
P = json.load(open(os.path.join(HERE, "barcos.json")))[NOME]
if P.get("tipo"):   # WILD-BARCOS: the six other hull types (barco_tipos.py); jon14 below is unchanged
    import barco_tipos; barco_tipos.gerar(NOME, OUT, EVID, P, RAPIDO, SEM_RENDER); sys.exit(0)
K = {k: lin(v) for k, v in P["cores"].items()}
L = P["L"]; HL = L / 2; TH = P["chapa"]; Y0 = HL - P["proa_trecho"]
sc = reset()

# ------------------------------------------------------------------ hull lines -----------------------------------------
def rock(y): return min(max((y - Y0) / P["proa_trecho"], 0.0), 1.0)
def zb(y): return P["proa_sobe"] * rock(y) ** 1.8                       # bottom (rocker toward the bow)
def hb(y): return P["fundo"] / 2 * (1 - (1 - P["proa_fundo"]) * rock(y) ** 1.3)
def ht(y): return P["boca"] / 2 * (1 - (1 - P["proa_topo"]) * rock(y) ** 1.6)
def zt(y): return P["pontal"] + P["tosamento"] * rock(y) ** 2           # sheer

SIDE_S = ((0.3, 0), (0.35, 1), (0.4, 0), (0.66, 0), (0.71, 1), (0.76, 0), (1.0, 0))
def half(y):
    """Starboard outer section (x, z) from the keel line to the sheer: flat bottom, rounded chine, flared side
    with two pressed strakes."""
    b, z0, w, z1 = hb(y), zb(y), ht(y), zt(y)
    pts = [(0, z0), (0.45 * b, z0), (0.82 * b, z0), (b - 0.09, z0 + 0.006), (b - 0.02, z0 + 0.045), (b, z0 + 0.11)]
    for s, bump in SIDE_S:
        pts.append((b + (w - b) * s + P["friso"] * bump, z0 + 0.11 + (z1 - z0 - 0.11) * s))
    return pts

def full(y):
    h = half(y); return [(-x, z) for x, z in reversed(h[1:])] + h

def inward(path):
    out = []
    for k in range(len(path)):
        a, b = path[max(k - 1, 0)], path[min(k + 1, len(path) - 1)]
        tx, tz = b[0] - a[0], b[1] - a[1]; l = math.hypot(tx, tz)
        out.append((-tz / l, tx / l))
    return out

def offset(path, d):
    return [(x + d * nx, z + d * nz) for (x, z), (nx, nz) in zip(path, inward(path))]

def side_x(y, z):
    """Inner half width of the hull at height z (straight side line, strakes ignored)."""
    b, z0, w, z1 = hb(y), zb(y), ht(y), zt(y)
    s = (z - z0 - 0.11) / (z1 - z0 - 0.11)
    return b + (w - b) * min(max(s, 0), 1) - TH - 0.012

STATIONS = [-HL, -5.6, -3.7, -1.8, 0.1, Y0] + [Y0 + (HL - Y0) * k / 9 for k in range(1, 10)]
PAINT, ALU, WOOD, DMET, DPLA = range(5)
g = Geo()
rings = []
for y in STATIONS:
    o = full(y); i = offset(o, TH)
    rings.append([Vector((x, y, z)) for x, z in o] + [Vector((x, y, z)) for x, z in reversed(i)])
NO = len(full(0))
R = g.loft(rings, mat=lambda i, j: PAINT if 0 <= j < NO - 1 else ALU)
for ring in (R[0], R[-1]):                                   # close the thin U section at both ends
    m = len(ring)
    for k in range(NO - 1):
        g.face((ring[k], ring[k + 1], ring[m - 2 - k], ring[m - 1 - k]), mat=PAINT)

def plate(y_out, y_in, face_mat):
    """Transom / bow plate inside the shell outline: outer face paint, inner face + rim aluminium."""
    pts = offset(full(y_out), TH + 0.006)
    r0 = [Vector((x, y_out, z)) for x, z in pts]; r1 = [Vector((x, y_in, z)) for x, z in pts]
    I0 = [g.vert(p) for p in r0]; I1 = [g.vert(p) for p in r1]; n = len(pts)
    for k in range(n):
        g.face((I0[k], I0[(k + 1) % n], I1[(k + 1) % n], I1[k]), mat=ALU)
    for I, rr, mt in ((I0, r0, face_mat), (I1, r1, ALU)):
        c = g.vert(sum(rr, Vector()) / n)
        for k in range(n): g.face((c, I[k], I[(k + 1) % n]), mat=mt)
plate(-HL, -HL + 0.1, PAINT); plate(HL, HL - 0.1, PAINT)

# gunwale rails (extruded aluminium cap), transom cap, bow cap
for sgn in (1, -1):
    rr = []
    for y in STATIONS:
        x, z = ht(y) - 0.02, zt(y)
        rr.append([Vector((sgn * (x + dx), y, z + dz)) for dx, dz in ((-0.11, -0.05), (0.07, -0.05), (0.07, 0.09), (-0.11, 0.09))])
    g.loft(rr, mat=ALU, cap0=True, cap1=True)
for y in (-HL + 0.05, HL - 0.05):
    w = ht(y); z = zt(y)
    g.box((0, y, z + 0.02), (2 * w - 0.05, 0.2, 0.14), mat=ALU)

# ribs (hat-channel frames over the floor and up the sides)
RIB_IDX = [0, 2, 4, 5, 8, 9]
for yr in P["cavernas"]:
    h = half(yr); inn = offset(full(yr), TH); n0 = NO // 2
    path = [inn[n0 - k] for k in reversed(RIB_IDX[1:])] + [inn[n0 + k] for k in RIB_IDX]
    nrm = inward(path); ring = []
    for (x, z), (nx, nz) in zip(path, nrm):
        ring.append([Vector((x, yr - 0.07, z)), Vector((x, yr + 0.07, z)),
                     Vector((x + 0.08 * nx, yr + 0.06, z + 0.08 * nz)), Vector((x + 0.08 * nx, yr - 0.06, z + 0.08 * nz))])
    g.loft(ring, mat=ALU, cap0=True, cap1=True)

# bench seats: aluminium box + two wood planks
ZS = P["banco_z"]
for yc, d in P["bancos"]:
    y_a, y_b = yc - d / 2, yc + d / 2; zf = zb(yc) + TH; zt_ = ZS - 0.07
    Pts = []
    for zz in (zf, zt_):
        for yy in (y_a, y_b):
            xx = (hb(yy) - 0.13) if zz == zf else side_x(yy, zz)
            Pts += [Vector((-xx, yy, zz)), Vector((xx, yy, zz))]
    g.hexa(Pts, mat=ALU)
    gap = 0.04; pd = (d + 0.08 - gap) / 2
    for k in range(2):
        ya = y_a - 0.04 + k * (pd + gap); yb = ya + pd; Q = []
        for zz in (zt_, ZS):
            for yy in (ya, yb):
                xx = side_x(yy, zz) - 0.01
                Q += [Vector((-xx, yy, zz)), Vector((xx, yy, zz))]
        g.hexa(Q, mat=WOOD)

# transom motor board (wood) and bow deck (aluminium)
g.box((0, -HL + 0.14, 1.3), (1.5, 0.08, 0.84), mat=WOOD)
yd0, yd1 = HL - 1.05, HL - 0.1; zd = zt(HL) - 0.16
D = []
for zz in (zd - 0.05, zd):
    for yy in (yd0, yd1):
        xx = side_x(yy, zz); D += [Vector((-xx, yy, zz)), Vector((xx, yy, zz))]
g.hexa(D, mat=ALU)

# hardware: bow eye, stern cleats, rod holders, anchor, rope, cooler, fuel tank + hose
def circle(c, r, n, axis="y"):
    out = []
    for k in range(n + 1):
        a = 2 * math.pi * k / n
        out.append(Vector(c) + (Vector((r * math.cos(a), 0, r * math.sin(a))) if axis == "y" else Vector((r * math.cos(a), r * math.sin(a), 0))))
    return out
g.tube(circle((0, HL + 0.06, 1.55), 0.08, 8), 0.022, 6, K["metal"], DMET, caps=False)
for sgn in (1, -1):
    x = sgn * (ht(-HL + 0.5) - 0.02); z = zt(-HL) + 0.11
    g.box((x, -HL + 0.5, z + 0.02), (0.07, 0.16, 0.06), K["metal"], DMET)
    g.box((x, -HL + 0.5, z + 0.08), (0.06, 0.42, 0.045), K["metal"], DMET)
for yh, sgn in P["porta_varas"]:
    base = Vector((sgn * (ht(yh) - 0.03), yh, zt(yh) + 0.08)); dv = Vector((sgn * 0.22, -0.5, 0.84)).normalized()
    g.tube([base - dv * 0.2, base + dv * 0.25, base + dv * 0.5, base + dv * 0.53], [0.055, 0.055, 0.06, 0.075], 8, K["metal"], DMET)
    g.box(base + Vector((0, 0, -0.02)), (0.12, 0.22, 0.1), K["metal"], DMET)
ya = 4.55; za = zb(ya) + TH + 0.045; ax = Vector((-1.0, ya, za))
g.tube([ax, ax + Vector((0.75, 0.05, 0))], 0.04, 6, K["ancora"], DMET)
g.tube(circle(ax + Vector((-0.08, 0, 0)), 0.07, 8, "y"), 0.018, 5, K["ancora"], DMET, caps=False)
for k in range(4):
    a = math.radians(45 + 90 * k); d = Vector((0, math.cos(a), math.sin(a) * 0.35 + 0.05))
    tip = ax + Vector((0.75, 0.05, 0)); g.tube([tip, tip + d * 0.3 + Vector((0.12, 0, 0)), tip + d * 0.38 + Vector((0.22, 0, 0.06))], [0.03, 0.025, 0.012], 4, K["ancora"], DMET)
g.tube(circle((-0.55, ya + 0.45, za + 0.01), 0.27, 14, "z"), 0.05, 6, K["corda"], DPLA, caps=False)
g.tube([ax + Vector((-0.15, 0, 0.0)), ax + Vector((-0.3, 0.25, 0.02)), Vector((-0.55, ya + 0.18, za + 0.02))], 0.025, 5, K["corda"], DPLA)
rot = Matrix.Rotation(math.radians(12), 4, "Z").to_3x3()
cz = zb(1.6) + TH; cc = Vector((0.95, 1.65, 0))
g.box(cc + Vector((0, 0, cz + 0.38)), (1.55, 0.95, 0.76), K["caixa_termica"], DPLA, rot)
g.box(cc + Vector((0, 0, cz + 0.83)), (1.62, 1.02, 0.15), K["tampa"], DPLA, rot)
for sgn in (1, -1):
    g.box(cc + rot @ Vector((sgn * 0.82, 0, cz + 0.6)), (0.06, 0.45, 0.1), K["mangueira"], DPLA, rot)
tz = zb(-6.3) + TH
g.box((-1.15, -6.32, tz + 0.38), (1.5, 1.0, 0.76), K["tanque"], DPLA)
g.box((-1.15, -6.32, tz + 0.86), (0.7, 0.16, 0.2), K["tanque"], DPLA)
g.tube([(-0.6, -6.5, tz + 0.76), (-0.6, -6.5, tz + 0.86)], 0.09, 8, K["mangueira"], DPLA)
g.tube([(-0.6, -6.5, tz + 0.86), (-0.5, -6.75, 1.35), (-0.35, -6.95, 2.0), (-0.22, -7.1, 2.28), (-0.12, -7.2, 2.36)], 0.035, 6, K["mangueira"], DPLA)
# transom clamp bracket (static: bolted to the transom)
MP = Vector(P["motor"]["pivo"])
g.box((0, -HL - 0.07, 1.5), (0.66, 0.12, 0.62), K["metal_motor"], DMET)
g.box((0, -HL + 0.02, zt(-HL) + 0.13), (0.66, 0.36, 0.08), K["metal_motor"], DMET)
for sgn in (1, -1):
    g.tube([(sgn * 0.2, -HL + 0.1, 1.45), (sgn * 0.2, -HL + 0.42, 1.45)], 0.035, 6, K["metal"], DMET)
    g.box((sgn * 0.2, -HL + 0.43, 1.45), (0.32, 0.05, 0.06), K["metal"], DMET)
    g.box((sgn * 0.2, -HL + 0.13, 1.45), (0.16, 0.04, 0.16), K["metal"], DMET)

# ------------------------------------------------------------------ outboard motor ----------------------------------
m = Geo(); MPL, MME = 0, 1
cy = MP.y - 0.5
def cowl_ring(z, a, b): return se_ring((0, cy, z), a, b, 20, 2.7, "xy", 1.12)
m.loft([cowl_ring(*r) for r in ((2.1, 0.40, 0.6), (2.32, 0.52, 0.78), (2.72, 0.56, 0.85), (2.72, 0.6, 0.9), (2.76, 0.61, 0.91),
        (3.14, 0.6, 0.9), (3.42, 0.53, 0.8), (3.55, 0.38, 0.6), (3.6, 0.16, 0.3))],
       col=K["carenagem"] + (), mat=MPL, cap0=True, cap1=True)
m.col = [(*c[:3], 1.0) for c in m.col]                       # alpha 1 = cowl (gets the side band in the bake)
leg = [((0, MP.y - 0.28, z), a, b) for z, a, b in ((2.14, 0.34, 0.55), (1.9, 0.26, 0.45), (1.5, 0.17, 0.38), (0.6, 0.15, 0.34), (-0.06, 0.15, 0.34))]
m.loft([se_ring(c, a, b, 12, 2.2, "xy", 1.25) for c, a, b in leg], (*K["metal_motor"][:3], 0), MME, cap0=True, cap1=True)
m.loft([se_ring((0, MP.y - 0.42, z), 0.36, 0.52, 14, 3, "xy", 1.1) for z in (-0.06, -0.11)], (*K["metal_motor"][:3], 0), MME, cap0=True, cap1=True)
m.loft([se_ring((0, MP.y - 0.3, z), 0.11, 0.3, 10, 2.2, "xy", 1.3) for z in (-0.1, -0.38)], (*K["metal_motor"][:3], 0), MME, cap0=True, cap1=True)
GZ = -0.44
m.loft([se_ring((0, MP.y + dy, GZ), r, r, 10, 2, "xz") for dy, r in ((0.18, 0.03), (0.12, 0.1), (0.01, 0.15), (-0.24, 0.165), (-0.54, 0.15), (-0.66, 0.12))],
       (*K["metal_motor"][:3], 0), MME, cap0=True, cap1=True)
m.hexa([Vector(p) for p in ((-0.025, MP.y - 0.1, -0.55), (0.025, MP.y - 0.1, -0.55), (-0.025, MP.y - 0.6, -0.55), (0.025, MP.y - 0.6, -0.55))] +
       [Vector(p) for p in ((-0.02, MP.y - 0.42, -0.88), (0.02, MP.y - 0.42, -0.88), (-0.02, MP.y - 0.62, -0.86), (0.02, MP.y - 0.62, -0.86))],
       (*K["metal_motor"][:3], 0), MME)
# swivel bracket, tiller arm + grip, small cowl details
m.box((0, MP.y + 0.03, 1.75), (0.36, 0.3, 0.62), (*K["metal_motor"][:3], 0), MME)
m.box((0, MP.y - 0.12, 2.02), (0.3, 0.3, 0.2), (*K["metal_motor"][:3], 0), MME)
m.box((0, cy + 0.88, 2.46), (0.32, 0.28, 0.22), (*K["carenagem"][:3], 0), MPL)
m.tube([(0.03, cy + 0.95, 2.47), (0.06, cy + 1.6, 2.6), (0.08, cy + 2.05, 2.7)], [0.075, 0.068, 0.062], 8, (*K["metal_motor"][:3], 0), MME)
m.tube([(0.08, cy + 2.05, 2.7), (0.09, cy + 2.3, 2.75), (0.1, cy + 2.55, 2.8), (0.1, cy + 2.6, 2.81)], [0.085, 0.09, 0.088, 0.06], 8, (*K["mangueira"][:3], 0), MPL)
m.box((0.0, cy + 0.92, 2.9), (0.14, 0.12, 0.08), (*K["mangueira"][:3], 0), MPL)          # starter handle
m.box((0.5, cy + 0.35, 2.45), (0.06, 0.22, 0.08), (*K["mangueira"][:3], 0), MPL)         # gear lever
m.box((0.0, cy - 0.95, 2.78), (0.22, 0.08, 0.1), (*K["mangueira"][:3], 0), MPL)          # rear latch

# propeller (separate part, origin at the hub)
pr = Geo(); HUB = Vector((0, MP.y - 0.82, GZ)); RMAX = P["motor"]["helice_d"] / 2; PITCH = P["motor"]["passo"]
pr.loft([se_ring(HUB + Vector((0, dy, 0)), r, r, 10, 2, "xz") for dy, r in ((0.17, 0.115), (0.0, 0.12), (-0.18, 0.1), (-0.26, 0.06), (-0.29, 0.02))],
        K["helice"], 0, cap0=True, cap1=True)
for bl in range(P["motor"]["pas"]):
    th0 = 2 * math.pi * bl / P["motor"]["pas"]; G = []
    for i in range(6):
        rn = i / 5; r = 0.1 + (RMAX - 0.1) * rn
        span = max(0.62 * math.sin(math.pi * (0.18 + 0.78 * rn)) ** 0.6, 0.1); row = []
        for j in range(5):
            ph = th0 + span * (j / 4 - 0.5) * 1.6 + 0.12 * rn
            row.append(HUB + Vector((r * math.cos(ph), -PITCH * (ph - th0) / (2 * math.pi) - 0.04 * rn, r * math.sin(ph))))
        G.append(row)
    pr.sheet(G, lambda i, j: Vector((0, 0.012 * (1 - 0.5 * i / 5), 0)), K["helice"], 0)

# ------------------------------------------------------------------ objects, UVs, bake --------------------------------
NAMES = ["Hull_Paint", "Hull_Aluminium", "Seats_Wood", "Deck_Metal", "Deck_Plastic"]
mats = [bpy.data.materials.new("tmp_" + n) for n in NAMES]
parts = split_by_material(g.obj("hull_all", mats, 32), NAMES)
mm = split_by_material(m.obj("motor_all", [bpy.data.materials.new("tmp_mp"), bpy.data.materials.new("tmp_mm")], 35), ["Motor_Plastic", "Motor_Metal"])
parts.update(mm)
parts["Propeller_Blades"] = pr.obj("Propeller_Blades", [bpy.data.materials.new("tmp_pr")], 50)
for n in ("Seats_Wood", "Deck_Plastic"):
    bv = parts[n].modifiers.new("Bevel", "BEVEL"); bv.width = 0.02 if n == "Seats_Wood" else 0.05
    bv.segments = 1; bv.limit_method = "ANGLE"; bv.angle_limit = math.radians(50); bv.harden_normals = True
    bpy.context.view_layer.objects.active = parts[n]; bpy.ops.object.modifier_apply(modifier="Bevel")
for o in parts.values(): smart_uv(o, 0.004 if o.name.startswith("Hull") else 0.008)

TEX = {"Hull_Paint": 1024, "Hull_Aluminium": 1024, "Seats_Wood": 512, "Deck_Metal": 256, "Deck_Plastic": 512,
       "Motor_Plastic": 512, "Motor_Metal": 512, "Propeller_Blades": 128}
FINAL = {"Hull_Paint": (0.5, 0.0), "Hull_Aluminium": (0.42, 0.8), "Seats_Wood": (0.78, 0.0), "Deck_Metal": (0.35, 0.85),
         "Deck_Plastic": (0.45, 0.0), "Motor_Plastic": (0.32, 0.0), "Motor_Metal": (0.4, 0.3), "Propeller_Blades": (0.25, 0.95)}

def rivets(T, x, y, z, zrow_list, cols):
    """1 on a rivet head, ring = dark annulus. Rows: z = zrow (pitch 0.3); columns at rib stations (pitch 0.25)."""
    best = None
    for zr in zrow_list:
        dy = ((y / 0.3).fract() - 0.5) * 0.3; dz = z - zr; d = (dy * dy + dz * dz).sqrt()
        best = d if best is None else best.min(d)
    dyr = None
    for yc in cols:
        e = (y - yc).abs(); dyr = e if dyr is None else dyr.min(e)
    dz = ((z / 0.25).fract() - 0.5) * 0.25; d = (dyr * dyr + dz * dz).sqrt(); best = best.min(d)
    head = best.ss(0.03, 0.02); ring = best.ss(0.046, 0.034) - head
    return head, ring

def hull_frame(T):
    x, y, z = T.pos(); r = ((y - Y0) / P["proa_trecho"]).clamp(); z0 = P["proa_sobe"] * (r ** 1.8)
    zs = P["pontal"] + P["tosamento"] * r * r
    return x, y, z, r, z0, zs

def g_paint(T):
    x, y, z, r, z0, zs = hull_frame(T); h = z - z0
    band = h.ss(P["faixa_z"] - 0.012, P["faixa_z"] + 0.012)
    col = T.mix(band, K["pintura_baixa"], K["pintura"])
    col = T.mul(col, T.noise(T.vec(x * 0.5, y * 0.2, z * 0.5), 1.2, 5) * 0.28 + 0.86)
    chalk = T.noise(T.vec(x, y * 0.3, z * 2), 2.5, 6).ss(0.45, 0.75) * h.ss(0.9, 1.7) * 0.35
    col = T.mix(chalk, col, (0.62, 0.42, 0.3, 1))
    n1 = T.noise(T.vec(x * 1.3, y * 0.9, z * 1.6), 2.4, 12, 0.68)
    edge = (z - zs + 0.14).ss(0.0, 0.14) * 0.26 + h.ss(0.03, 0.11) * h.ss(0.24, 0.12) * 0.24 + (y - HL + 0.9).ss(0.0, 0.9) * 0.12 - h.ss(0.03, 0.0) * 0.3
    wear = (n1 + edge).ss(0.7, 0.73)
    scr = T.noise(T.vec(x * 2, y * 0.5, z * 30), 3.0, 2).ss(0.71, 0.74) * T.noise(T.vec(x, y, z), 1.5, 2).ss(0.5, 0.6)
    w = wear.max(scr * 0.85)
    col = T.mix(w, col, K["aluminio"])
    grime = h.ss(P["linha_dagua"] + 0.06, P["linha_dagua"] - 0.1) * (T.noise(T.vec(x, y * 0.6, z * 4), 3, 4) * 0.5 + 0.5)
    col = T.mix(grime * 0.7, col, K["sujeira"])
    head, ring = rivets(T, x, y, z, [z0 + 0.11, zs - 0.07], P["cavernas"])
    col = T.mul(col, 1.0 - ring * 0.45)
    col = T.mix(head * 0.35, col, (0.9, 0.75, 0.6, 1))
    lap = ((h - 0.17).abs()).ss(0.008, 0.0) * 0.35
    col = T.mul(col, 1.0 - lap)
    return T.mul(col, T.ao(0.9, 16) * 0.5 + 0.5)

def g_alu(T):
    x, y, z, r, z0, zs = hull_frame(T); h = z - z0
    base, _ = T.attr()
    col = T.mul(K["aluminio"], T.noise(T.vec(x, y * 0.5, z), 1.6, 8) * 0.3 + 0.82)
    ox = T.noise(T.vec(x * 3, y * 3, z * 3), 4, 6).ss(0.55, 0.8) * 0.25
    col = T.mix(ox, col, (0.55, 0.55, 0.5, 1))
    floor = h.ss(0.22, 0.04) * (T.noise(T.vec(x, y, z), 1.2, 4) * 0.6 + 0.4)
    col = T.mix(floor * 0.75, col, K["sujeira"])
    streak = T.noise(T.vec(x * 4, y * 4, z * 0.4), 2.5, 5).ss(0.5, 0.75) * 0.35
    col = T.mix(streak, col, (0.2, 0.19, 0.16, 1))
    scuff = T.noise(T.vec(x * 6, y * 0.8, z), 2, 3).ss(0.68, 0.72) * h.ss(0.3, 0.05)
    col = T.mix(scuff * 0.5, col, (0.7, 0.7, 0.7, 1))
    head, ring = rivets(T, x, y, z, [z0 + 0.11, zs - 0.07], P["cavernas"])
    col = T.mul(col, 1.0 - ring * 0.5); col = T.mix(head * 0.5, col, (0.85, 0.86, 0.88, 1))
    return T.mul(col, T.ao(0.9, 16) * 0.6 + 0.4)

def g_wood(T):
    x, y, z = T.pos()
    gr = T.wave(T.vec(x * 0.12, y * 3.0, z * 3.0), 2.2, 11, 5, "Y").ss(0.15, 0.85)
    col = T.mix(gr, K["madeira_escura"], K["madeira"])
    col = T.mul(col, T.noise(T.vec(x * 0.3, y * 6, z * 6), 3, 6) * 0.35 + 0.8)
    weather = T.noise(T.vec(x * 0.8, y * 2, z), 2, 5).ss(0.5, 0.7) * 0.45
    col = T.mix(weather, col, (0.34, 0.31, 0.27, 1))
    return T.mul(col, T.ao(0.5, 16) * 0.55 + 0.45)

def g_plastic(T, band=True):
    x, y, z = T.pos(); base, fl = T.attr()
    col = T.mul(base, T.noise(T.vec(x, y, z), 3, 6) * 0.16 + 0.92)
    if band:
        stripe = (z - 2.98).ss(-0.06, -0.05) * (z - 2.98).ss(0.06, 0.05) * fl
        col = T.mix(stripe, col, K["faixa_motor"])
        thin = (z - 2.9).abs().ss(0.007, 0.0) * fl
        col = T.mix(thin, col, (0.6, 0.1, 0.05, 1))
    dirt = T.noise(T.vec(x * 2, y * 2, z * 2), 2, 6).ss(0.62, 0.8) * 0.3
    col = T.mix(dirt, col, K["sujeira"])
    return T.mul(col, T.ao(0.5, 16) * 0.55 + 0.45)

def g_metal(T):
    x, y, z = T.pos(); base, _ = T.attr()
    col = T.mul(base, T.noise(T.vec(x * 2, y * 2, z * 2), 4, 8) * 0.3 + 0.82)
    spots = T.noise(T.vec(x, y, z), 9, 4).ss(0.66, 0.74) * 0.3
    col = T.mix(spots, col, (0.2, 0.17, 0.12, 1))
    return T.mul(col, T.ao(0.5, 16) * 0.55 + 0.45)

def g_prop(T):
    x, y, z = T.pos()
    return T.mul(K["helice"], T.noise(T.vec(x * 8, y * 8, z * 8), 3, 4) * 0.2 + 0.85)

GRAPH = {"Hull_Paint": g_paint, "Hull_Aluminium": g_alu, "Seats_Wood": g_wood, "Deck_Metal": g_metal,
         "Deck_Plastic": lambda T: g_plastic(T, False), "Motor_Plastic": g_plastic, "Motor_Metal": g_metal, "Propeller_Blades": g_prop}
TEXDIR = os.path.join(OUT, "texturas"); os.makedirs(TEXDIR, exist_ok=True)
for n, o in parts.items():
    img = bake_emit(o, GRAPH[n], TEX[n], f"{NOME}_{n}", samples=1 if n == "Propeller_Blades" else 12)
    save_png(img, os.path.join(TEXDIR, f"{NOME}_{n}.png"))
    o.data.materials.clear(); o.data.materials.append(final_mat("M_" + n, img, *FINAL[n]))
    o.data.uv_layers.remove(o.data.uv_layers["param"])
    for a in [a for a in o.data.color_attributes]: o.data.color_attributes.remove(a)

# ------------------------------------------------------------------ hierarchy + export --------------------------------
boat = empty("Boat", (0, 0, 0))
motor = empty("Motor", MP, boat); motor.empty_display_type = "SINGLE_ARROW"
prop = empty("Propeller", HUB, motor)
for n in NAMES: parts[n].parent = boat
for n in ("Motor_Plastic", "Motor_Metal"): parent_keep(parts[n], motor)
parts["Propeller_Blades"].data.transform(Matrix.Translation(-HUB)); parts["Propeller_Blades"].parent = prop
prop.location = HUB - MP
bpy.context.view_layer.update()

info = {"nome": P["nome"], "tris": {n: tris(o) for n, o in parts.items()}, "texturas_px": TEX,
        "pivo_motor": list(MP), "eixo_motor": "vertical (Blender Z / Roblox Y)", "hub_helice": list(HUB),
        "eixo_helice": "Blender Y / Roblox Z", "linha_dagua_z": P["linha_dagua"], "frente": "Blender +Y = Roblox -Z"}
info["tris_total"] = sum(info["tris"].values())
pts = [o.matrix_world @ v.co for o in parts.values() for v in o.data.vertices]
info["dims_studs_xyz"] = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 2) for i in range(3)]
print("INFO", json.dumps(info))
os.makedirs(OUT, exist_ok=True)
json.dump(info, open(os.path.join(OUT, f"{NOME}_info.json"), "w"), indent=1, ensure_ascii=False)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"{NOME}.glb"), export_format="GLB", export_yup=True,
                          export_apply=True, export_cameras=False, export_lights=False)
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, f"{NOME}.fbx"), path_mode="COPY", embed_textures=True,
                         apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", add_leaf_bones=False,
                         bake_anim=False, use_mesh_modifiers=True)
FONTE = os.path.normpath(os.path.join(HERE, "../../assets/fonte")); os.makedirs(FONTE, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(FONTE, f"barco_{NOME}.blend"), compress=True)

# ------------------------------------------------------------------ previews -----------------------------------------
if not SEM_RENDER:
    stage(water_z=P["linha_dagua"], sun_elev=24, sun_rot=135, floor_z=-7)
    cam, tgt = camera(38, (0, 0.2, 1.2))
    res, smp = ((640, 360), 24) if RAPIDO else ((1280, 720), 80)
    VIEWS = [("1-34frente", (11.5, 15.5, 5.6), (0, 0.6, 1.2)), ("2-lado", (20, -0.5, 3.4), (0, 0, 1.1)),
             ("3-34tras", (-9.5, -14.5, 7.2), (0, -1.5, 1.0))]
    for tag, loc, tg in VIEWS:
        cam.location = loc; tgt.location = tg
        render(f"{EVID}-{tag}.png", res, smp)
    bpy.data.objects["Water"].hide_render = True; bpy.data.objects["Floor"].location.z = -0.9
    cam.location = (8.5, -14.5, 0.9); tgt.location = (0, -4.5, 0.4)
    render(f"{EVID}-4-estudio.png", res, smp)
