"""sombra_geo.py — geometry of O Sombra (NOITE SEM NATAL): skeleton joints, skinned body base (Skin modifier),
coat skirt with jagged burnt hem, fur clumps, boots, belt + bell, droopy hat, porcelain mask (3 expressions), eyes.

Everything here is pure construction (no baking, no export): sombra_param.py drives it. Units: studs, Z up,
front = +Y, character right = +X (so Roblox "Left*" bones are on -X). Story: NOITE-SOMBRA
"""
import math, random
import bpy, bmesh
from mathutils import Vector, Matrix
from noite_comum import Geo

MATS = ["Pelo", "Casaco", "Mascara", "Olhos", "Botas", "Metal", "Gorro"]
MI = {n: i for i, n in enumerate(MATS)}
# region codes (base colour attribute R = code / 16): per material
REG = {"pele": 1, "tufo": 2, "mao": 3, "garra": 4, "cabelo": 5, "costela": 6,   # Pelo
       "veludo": 1, "forro": 2, "gola": 3,                                # Casaco
       "porcelana": 1, "boca": 2, "dente": 3,                             # Mascara
       "olho": 1,                                                          # Olhos
       "couro": 1, "sola": 2, "tira": 3,                                  # Botas
       "cinto": 1, "latao": 2, "sino": 3,                                 # Metal
       "gorro": 1, "faixa": 2, "pompom": 3}                               # Gorro
# card-atlas strips (u0, u1) per material: fur clumps share these UV strips (painted strand textures)
STRIPS = {"Pelo": {"geada": (0.68, 0.78), "geada2": (0.79, 0.89), "cabelo": (0.90, 0.995)},
          "Casaco": {"cinza": (0.76, 0.87), "cinza2": (0.88, 0.995)},
          "Gorro": {"cinza": (0.66, 0.82), "branco": (0.83, 0.995)}}
UMAX = {"Pelo": 0.66, "Casaco": 0.74, "Gorro": 0.64}   # baked islands live in u < UMAX


def V(*a):
    return Vector(a)


def sstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ skeleton -------------------------------------------
# v3 (NOITE-SOMBRA-V3): ~12 units to the head top (x ESCALA 0.86 in game = ~10.5 studs), emaciated, arms to the knees,
# long spindly fingers, narrow chest, slightly digitigrade legs (knee forward, shin sloping back, heel raised)
J = {"pelvis": V(0, 0, 6.70), "waist": V(0, 0.05, 7.50), "spine1": V(0, 0.14, 8.30), "chest": V(0, 0.30, 9.05),
     "upchest": V(0, 0.50, 9.70), "neck": V(0, 0.80, 10.22), "neck2": V(0, 1.00, 10.62), "headc": V(0, 1.14, 11.02),
     "headtop": V(0, 1.18, 11.56),
     "clav": V(0.30, 0.50, 9.84), "shoulder": V(0.64, 0.46, 9.74), "elbow": V(1.00, 0.86, 7.55),
     "wrist": V(1.24, 1.20, 5.30), "knuck": V(1.31, 1.30, 4.86),
     "hip": V(0.30, 0.0, 6.62), "knee": V(0.36, 0.40, 3.90), "ankle": V(0.40, -0.16, 0.92), "toe": V(0.42, 0.60, 0.10)}
DZ_HEAD = J["headc"] - V(0, 0.80, 7.34)   # v2 head centre -> v3 (hat, mask, hair move with it)
BOOT_TOP = 2.30
SLEEVE_END = 0.36   # the sleeve ends this far down the forearm (elbow -> wrist): the bony forearm shows
def side(p, s):
    """Mirror a right-side (+X) point to side s (+1 right, -1 left)."""
    return V(p.x * s, p.y, p.z)


def finger_chains(s):
    """4 fingers per hand: list of [p0, p1, p2, p3] joints + claw path. Palm faces the body (-X on the right hand)."""
    w, k = side(J["wrist"], s), side(J["knuck"], s)
    a = (k - w).normalized()
    palm = V(-s, -0.15, 0.0).normalized()
    palm = (palm - a * palm.dot(a)).normalized()
    spread = a.cross(palm).normalized()
    out = []
    for i, (off, sc_, fan) in enumerate(((-0.16, 0.86, -0.16), (-0.055, 1.0, -0.05), (0.055, 0.98, 0.05), (0.16, 0.82, 0.15))):
        p = k + spread * off + a * (0.02 if abs(off) < 0.1 else -0.03)
        d = (a + spread * fan).normalized()
        pts = [p]
        for L, curl in ((0.50, 0.14), (0.44, 0.22), (0.34, 0.30)):
            d = (d * math.cos(curl) + palm * math.sin(curl)).normalized()
            p = p + d * L * sc_
            pts.append(p)
        claw = [p]
        cd = d
        for k2 in range(5):
            cd = (cd * math.cos(0.30) + palm * math.sin(0.30)).normalized()
            claw.append(claw[-1] + cd * 0.13 * sc_)
        out.append((pts, claw, palm))
    return out


def bone_specs():
    """[(name, head, tail, parent, deform_by_heat)] R15-like + fingers + coat tails + hat tip."""
    B = [("HumanoidRootPart", J["pelvis"], J["pelvis"] + V(0, 0, 0.4), None, False),
         ("LowerTorso", J["pelvis"], J["waist"], "HumanoidRootPart", True),
         ("UpperTorso", J["waist"], J["neck"], "LowerTorso", True),
         ("Head", J["neck"], J["headtop"], "UpperTorso", True)]
    for s, nm in ((1, "Right"), (-1, "Left")):
        B += [(nm + "UpperArm", side(J["shoulder"], s), side(J["elbow"], s), "UpperTorso", True),
              (nm + "LowerArm", side(J["elbow"], s), side(J["wrist"], s), nm + "UpperArm", True),
              (nm + "Hand", side(J["wrist"], s), side(J["knuck"], s), nm + "LowerArm", True)]
        for i, (pts, claw, _) in enumerate(finger_chains(s)):
            par = nm + "Hand"
            for j in range(3):
                tail = pts[j + 1] if j < 2 else claw[-1]
                B.append((f"{nm}Finger{i + 1}_{j + 1}", pts[j], tail, par, True)); par = f"{nm}Finger{i + 1}_{j + 1}"
        B += [(nm + "UpperLeg", side(J["hip"], s), side(J["knee"], s), "LowerTorso", True),
              (nm + "LowerLeg", side(J["knee"], s), side(J["ankle"], s), nm + "UpperLeg", True),
              (nm + "Foot", side(J["ankle"], s), side(J["toe"], s), nm + "LowerLeg", True)]
    for nm, th in COAT.items():
        a, b, c = coat_pts(th)
        B += [(nm + "1", a, b, "LowerTorso", False), (nm + "2", b, c, nm + "1", False)]
    B += [("HatTip1", HAT_PATH[2], HAT_PATH[4], "Head", False), ("HatTip2", HAT_PATH[4], HAT_PATH[-1], "HatTip1", False)]
    return B


COAT = {"CoatFrontR": 0.62, "CoatBackR": 2.45, "CoatBackL": 2 * math.pi - 2.45, "CoatFrontL": 2 * math.pi - 0.62}


def coat_pts(th):
    return (V(math.sin(th) * 0.46, math.cos(th) * 0.38, 7.20), V(math.sin(th) * 0.74, math.cos(th) * 0.58, 5.30),
            V(math.sin(th) * 1.00, math.cos(th) * 0.76, 3.30))


HAT_PATH = [p + DZ_HEAD + V(0, -0.03, 0.13) for p in (V(0, 0.80, 7.60), V(0.04, 0.76, 8.02), V(-0.10, 0.64, 8.40), V(-0.48, 0.52, 8.52),
                                   V(-0.84, 0.44, 8.26), V(-1.00, 0.40, 7.86), V(-1.04, 0.38, 7.40), V(-1.02, 0.40, 6.90))]
HAT_R = [0.44, 0.39, 0.31, 0.23, 0.16, 0.11, 0.075, 0.045]


# ------------------------------------------------------------------ body (Skin modifier) -------------------------------
def body_skin(target_tris=3600):
    """Skin-modifier body: one manifold mesh (spine, head, arms, hands + fingers, legs down to the toes)."""
    nodes, edges = [], []

    def add(p, rx, ry=None):
        nodes.append((Vector(p), rx, ry if ry is not None else rx)); return len(nodes) - 1

    def chain(pts, radii, start=None):
        idx = [] if start is None else [start]
        for p, r in zip(pts, radii):
            i = add(p, *(r if isinstance(r, tuple) else (r,)))
            if idx: edges.append((idx[-1], i))
            idx.append(i)
        return idx

    sp = chain([J["pelvis"], J["waist"], J["spine1"], J["chest"], J["upchest"], J["neck"], J["neck2"], J["headc"],
                (J["headc"] + J["headtop"]) / 2, J["headtop"]],
               [(0.32, 0.25), (0.27, 0.20), (0.31, 0.23), (0.37, 0.27), (0.38, 0.26), 0.11, 0.10, (0.31, 0.34), (0.28, 0.30), 0.15])
    for s in (1, -1):
        sh, el, wr, kn = (side(J[n], s) for n in ("shoulder", "elbow", "wrist", "knuck"))
        arm = chain([side(J["clav"], s), sh, sh.lerp(el, 0.5), el.lerp(sh, 0.08), el, el.lerp(wr, 0.12), el.lerp(wr, 0.5), wr.lerp(el, 0.1), wr, kn],
                    [0.13, 0.14, 0.10, 0.085, 0.105, 0.08, 0.075, 0.06, 0.065, (0.095, 0.04)], start=sp[4])
        for pts, claw, _ in finger_chains(s):
            f0 = add(pts[0], 0.034)
            edges.append((arm[-1], f0))
            chain([pts[1].lerp(pts[0], 0.06), pts[1], pts[2].lerp(pts[1], 0.06), pts[2], pts[3]], [0.024, 0.03, 0.021, 0.026, 0.017], start=f0)
        hp, kn_, an, to = (side(J[n], s) for n in ("hip", "knee", "ankle", "toe"))
        chain([hp, hp.lerp(kn_, 0.5), kn_.lerp(hp, 0.1), kn_, kn_.lerp(an, 0.4), an, an.lerp(to, 0.5), to], [0.17, 0.12, 0.09, 0.105, 0.075, 0.08, 0.07, 0.05], start=sp[0])
    me = bpy.data.meshes.new("CorpoBase"); me.from_pydata([n[0] for n in nodes], edges, [])
    o = bpy.data.objects.new("Corpo", me); bpy.context.scene.collection.objects.link(o)
    sk = o.modifiers.new("Skin", "SKIN"); sk.branch_smoothing = 0.4; sk.use_smooth_shade = True
    if not me.skin_vertices: me.skin_vertices.new()
    for i, (_, rx, ry) in enumerate(nodes):
        d = me.skin_vertices[0].data[i]; d.radius = (rx, ry); d.use_root = (i == 0)
    sub = o.modifiers.new("Sub", "SUBSURF"); sub.levels = 2; sub.render_levels = 2
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier="Skin"); bpy.ops.object.modifier_apply(modifier="Sub")
    me.calc_loop_triangles(); n = len(me.loop_triangles)
    if n > target_tris:
        dec = o.modifiers.new("Dec", "DECIMATE"); dec.ratio = target_tris / n; dec.use_collapse_triangulate = False
        bpy.ops.object.modifier_apply(modifier="Dec")
    for p in me.polygons: p.use_smooth = True
    return o


# ------------------------------------------------------------------ weighted geometry builder ---------------------------
class GeoW(Geo):
    """Geo + a weight spec per vertex (s.spec is stamped on every new vertex) + an orientation reference per face
    (s.ref = (point, sign): the face normal must point away from point when sign > 0, towards it when sign < 0)."""
    def __init__(s):
        super().__init__(); s.ws, s.fref = [], []; s.spec = ("fix", {"HumanoidRootPart": 1.0}); s.ref = None

    def vert(s, p, col=(1, 1, 1, 1)):
        s.ws.append(s.spec); return super().vert(p, col)

    def face(s, idx, uv=None, mat=0):
        s.fref.append(s.ref); super().face(idx, uv, mat)

    def obj(s, name, mats=()):
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f)
        uvp = me.uv_layers.new(name="param")
        for poly, uvs in zip(me.polygons, s.uv):
            for li, uv in zip(poly.loop_indices, uvs): uvp.data[li].uv = uv
            poly.material_index = s.mat[poly.index]
        ca = me.color_attributes.new("base", "FLOAT_COLOR", "CORNER")
        for li, l in enumerate(me.loops): ca.data[li].color = s.col[l.vertex_index]
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        for m in mats: me.materials.append(m)
        bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bm.normal_update()
        flip = []
        for f, r in zip(bm.faces, s.fref):
            if r is None: continue
            pt, sg = r; d = f.calc_center_median() - Vector(pt)
            if d.dot(f.normal) * sg < 0: flip.append(f)
        bmesh.ops.reverse_faces(bm, faces=flip)
        bm.to_mesh(me); bm.free()
        for p in me.polygons: p.use_smooth = True
        return o


def col(reg, g=0.0, b=None, rng=None):
    return (REG[reg] / 16.0, g, b if b is not None else (rng.random() if rng else 0.5), 1.0)


# ------------------------------------------------------------------ fur clump --------------------------------------------
def clump(g, base, n, flow, L, W, reg, mat, strip, rng, droop=0.6, out=0.55, segs=2, embed=0.02, twist=None, ridge=0.16):
    """Hair CARD (v2): a curved, slightly V-folded opaque ribbon (3 verts across: two edges + a low ridge), wide at the
    root and tapering only to ~45 %, ending in a RAGGED bundle tip (the three tip points at different lengths), bending
    from the surface normal towards 'flow'. UV: a strip of the card atlas (u across, v root->tip); the painted strands
    darken towards the edges and break up at the tip, so the opaque card reads like a lock of hair.
    Colour attribute G = 0 (root) .. 1 (tip)."""
    n = Vector(n).normalized(); flow = Vector(flow).normalized()
    d0 = (n * out + flow * (1 - out)).normalized()
    wv = n.cross(d0)
    if wv.length < 1e-4: wv = n.cross(V(1, 0, 0.3))
    wv.normalize()
    if twist: wv = (wv * math.cos(twist) + d0.cross(wv) * math.sin(twist)).normalized()
    b0 = Vector(base) - n * embed
    bb = rng.random()
    ts = [i / segs for i in range(segs + 1)]
    pts = [b0]; d = d0; dirs = [d0]
    for k in range(1, segs + 1):
        d = (d.lerp(flow, droop / segs)).normalized(); dirs.append(d)
        pts.append(pts[-1] + d * (L / segs))
    th = d0.cross(wv).normalized()
    if th.dot(n) < 0: th = -th
    idx = []
    for k, (t, c) in enumerate(zip(ts, pts)):
        w = W * (1.0 - 0.55 * t) * 0.5 * (0.8 + 0.4 * ((bb * 7.3 + k * 3.1) % 1.0))   # v3: irregular widths
        rid = th * W * ridge * (1 - 0.7 * t)
        if k == segs:   # ragged tip: edges shorter than the centre, by random amounts
            l1, l2 = rng.uniform(0.08, 0.3) * L / segs, rng.uniform(0.08, 0.3) * L / segs
            P = [c + wv * w - dirs[k] * l1, c + rid + wv * (rng.random() - 0.5) * w * 0.6, c - wv * w - dirs[k] * l2]
        else:
            sway = wv * math.sin(k * 1.7 + bb * 6) * W * 0.15 * t
            P = [c + wv * w + sway, c + rid + sway, c - wv * w + sway]
        idx.append([g.vert(p, col(reg, t, bb)) for p in P])
    u0, u1 = STRIPS[mat][strip]
    off = rng.random() * 0.4
    us = [u0 + (u1 - u0) * (0.04 + 0.92 * f) for f in (0.0, 0.5, 1.0)]
    for k in range(segs):
        A, Bv = idx[k], idx[k + 1]
        ta, tb = ts[k] * 0.97 + 0.015, ts[k + 1] * 0.97 + 0.015
        axis_pt = pts[k].lerp(pts[k + 1], 0.5) - th * W * 0.4
        # front faces: edge-ridge-edge (u 0 -> 0.5 -> 1); back face: edge to edge (u 1 -> 0)
        g.ref = (axis_pt, 1)
        g.face((A[0], A[1], Bv[1], Bv[0]), [(us[0], ta), (us[1], ta), (us[1], tb), (us[0], tb)], MI[mat])
        g.face((A[1], A[2], Bv[2], Bv[1]), [(us[1], ta), (us[2], ta), (us[2], tb), (us[1], tb)], MI[mat])
        g.ref = (pts[k].lerp(pts[k + 1], 0.5) + th * W, 1)
        g.face((A[2], A[0], Bv[0], Bv[2]), [(us[2], ta), (us[0], ta), (us[0], tb), (us[2], tb)], MI[mat])
    g.ref = None


# ------------------------------------------------------------------ simple solids ----------------------------------------
def loft_rings(g, rings, colr, mat, ref_pts=None, closed=True, cap0=False, cap1=False, sign=1, uv=None):
    """Quad strip between rings with outward orientation from per-segment axis points (ref_pts[i] for segment i)."""
    R = [[g.vert(p, colr(i, j) if callable(colr) else colr) for j, p in enumerate(r)] for i, r in enumerate(rings)]
    n, m = len(R), len(R[0]); segs = m if closed else m - 1
    cen = [sum(r, Vector()) / len(r) for r in rings]
    for i in range(n - 1):
        g.ref = ((ref_pts[i] if ref_pts else cen[i].lerp(cen[i + 1], 0.5)), sign)
        for j in range(segs):
            j1 = (j + 1) % m
            fuv = uv(i, j) if uv else None
            g.face((R[i][j], R[i + 1][j], R[i + 1][j1], R[i][j1]), fuv, mat)
    for flag, ring, c in ((cap0, R[0], cen[0]), (cap1, R[-1], cen[-1])):
        if flag:
            other = cen[1] if ring is R[0] else cen[-2]
            ci = g.vert(c, colr(0, 0) if callable(colr) else colr)
            g.ref = (other, 1)
            for j in range(m): g.face((ci, ring[j], ring[(j + 1) % m]), mat=mat)
    g.ref = None
    return R


def ring_xy(c, rx, ry, n, phase=0.0, p=2.0):
    out = []
    for j in range(n):
        t = 2 * math.pi * j / n + phase; ct, st = math.cos(t), math.sin(t)
        out.append(Vector((c[0] + rx * math.copysign(abs(ct) ** (2 / p), ct), c[1] + ry * math.copysign(abs(st) ** (2 / p), st), c[2])))
    return out


def ring_frame(c, axis, r, n, ref=V(0, 0, 1), jitter=None):
    axis = Vector(axis).normalized()
    if abs(axis.dot(ref)) > 0.95: ref = V(1, 0, 0)
    a = axis.cross(ref).normalized(); b = axis.cross(a)
    out = []
    for j in range(n):
        t = 2 * math.pi * j / n
        rr = r * (1 + (jitter(j) if jitter else 0))
        out.append(Vector(c) + (a * math.cos(t) + b * math.sin(t)) * rr)
    return out


def box(g, c, size, colr, mat, rot=None):
    hx, hy, hz = (v / 2 for v in size)
    P = [Vector((x, y, z)) for z in (-hz, hz) for y in (-hy, hy) for x in (-hx, hx)]
    if rot is not None: P = [rot @ p for p in P]
    I = [g.vert(Vector(c) + p, colr) for p in P]
    g.ref = (Vector(c), 1)
    for q in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
        g.face([I[k] for k in q], mat=mat)
    g.ref = None


def sphere(g, c, r, colr, mat, nu=10, nv=6, scale=(1, 1, 1), rot=None):
    rings = []
    for i in range(1, nv):
        ph = math.pi * i / nv
        ring = []
        for j in range(nu):
            th = 2 * math.pi * j / nu
            p = Vector((math.sin(ph) * math.cos(th) * scale[0], math.sin(ph) * math.sin(th) * scale[1], math.cos(ph) * scale[2])) * r
            if rot is not None: p = rot @ p
            ring.append(Vector(c) + p)
        rings.append(ring)
    R = [[g.vert(p, colr) for p in ring] for ring in rings]
    top = g.vert(Vector(c) + ((rot @ V(0, 0, r * scale[2])) if rot else V(0, 0, r * scale[2])), colr)
    bot = g.vert(Vector(c) + ((rot @ V(0, 0, -r * scale[2])) if rot else V(0, 0, -r * scale[2])), colr)
    g.ref = (Vector(c), 1)
    for i in range(len(R) - 1):
        for j in range(nu):
            j1 = (j + 1) % nu; g.face((R[i][j], R[i + 1][j], R[i + 1][j1], R[i][j1]), mat=mat)
    for j in range(nu):
        j1 = (j + 1) % nu; g.face((top, R[0][j], R[0][j1]), mat=mat); g.face((bot, R[-1][j1], R[-1][j]), mat=mat)
    g.ref = None


# ------------------------------------------------------------------ coat skirt --------------------------------------------
def skirt(g, rng, ztop, rx0, ry0):
    """Open-front coat skirt from the belt to a jagged, burnt hem; double-sided sheet (velvet out, lining in),
    5 burnt holes, folds. Returns (front-edge points for the lapel fur, hem points for tufts)."""
    NC, NR = 32, 9
    zhem = ZHEM
    jag = []
    for j in range(NC):
        big = (j % 2 == 0)
        backf = 1 - abs(2 * j / (NC - 1) - 1)          # v3: longer rotten tatters at the back
        jag.append((rng.uniform(0.45, 1.05) if big else rng.uniform(0.0, 0.22)) * (1 + 0.7 * backf))
    holes = set()
    for _ in range(6):
        holes.add((rng.randint(4, NR - 3), rng.randint(3, NC - 4)))
    hole_c = []
    grid_o, grid_i, meta = [], [], []
    for i in range(NR):
        v = i / (NR - 1)
        row_o, row_i, rm = [], [], []
        for j in range(NC):
            u = j / (NC - 1)
            z0 = ztop + (zhem - ztop) * v
            if i == NR - 1: z0 = zhem - jag[j]
            elif i == NR - 2: z0 = z0 - jag[j] * 0.35
            za = min(max((ztop - z0) / (ztop - zhem + 0.2), 0), 1)
            ha = 0.34 + 0.36 * za ** 1.2              # front opening half-angle widens to the hem
            th = ha + (2 * math.pi - 2 * ha) * u
            fold = 1 + 0.10 * za * math.sin(th * 9 + 1.3) + 0.04 * za * math.sin(th * 23)
            rx = (rx0 + 0.62 * za ** 0.85) * fold; ry = (ry0 + 0.44 * za ** 0.85) * fold
            p = V(math.sin(th) * rx, math.cos(th) * ry, z0)
            if i == NR - 1: p += V(math.sin(th), math.cos(th), 0) * rng.uniform(-0.03, 0.05)
            nrm = V(math.sin(th) / rx, math.cos(th) / ry, 0.22).normalized()
            burnt = sstep(0.55, 0.0, z0 - (zhem - jag[j]) + (0.0 if i < NR - 1 else 0))
            row_o.append(p); row_i.append(p - nrm * 0.028); rm.append((th, z0, burnt, u))
        grid_o.append(row_o); grid_i.append(row_i); meta.append(rm)
    for (hi, hj) in holes:
        hole_c.append(grid_o[hi][hj].lerp(grid_o[hi + 1][hj + 1], 0.5))
        for (a, b) in ((hi, hj), (hi + 1, hj), (hi, hj + 1), (hi + 1, hj + 1)):     # ragged hole corners
            jit = V(rng.uniform(-0.06, 0.06), rng.uniform(-0.06, 0.06), rng.uniform(-0.07, 0.07))
            grid_o[a][b] += jit; grid_i[a][b] += jit
    A, Bi = [], []
    for i in range(NR):
        ra, rb = [], []
        for j in range(NC):
            th, z0, burnt, u = meta[i][j]
            hb = max([sstep(0.32, 0.05, (grid_o[i][j] - hc).length) for hc in hole_c] + [0])
            gb = min(1.0, max(burnt, hb))
            g.spec = ("skirt", th, z0)
            ra.append(g.vert(grid_o[i][j], col("veludo", gb, rng.random())))
            rb.append(g.vert(grid_i[i][j], col("forro", gb, rng.random())))
        A.append(ra); Bi.append(rb)
    m = MI["Casaco"]
    for i in range(NR - 1):
        for j in range(NC - 1):
            if (i, j) in holes: continue
            axis = V(0, 0, (meta[i][j][1] + meta[i + 1][j][1]) / 2)
            g.ref = (axis, 1); g.face((A[i][j], A[i + 1][j], A[i + 1][j + 1], A[i][j + 1]), mat=m)
            g.ref = (axis, -1); g.face((Bi[i][j], Bi[i][j + 1], Bi[i + 1][j + 1], Bi[i + 1][j]), mat=m)
    loop = [(i, 0) for i in range(NR)] + [(NR - 1, j) for j in range(1, NC)] + \
           [(i, NC - 1) for i in range(NR - 2, -1, -1)] + [(0, j) for j in range(NC - 2, 0, -1)]
    for k in range(len(loop)):
        (i0, j0), (i1, j1) = loop[k], loop[(k + 1) % len(loop)]
        mid = (grid_o[i0][j0] + grid_o[i1][j1]) / 2
        if i0 == i1 == NR - 1: ref = mid + V(0, 0, 0.3)
        elif i0 == i1 == 0: ref = mid - V(0, 0, 0.3)
        elif j0 == j1 == 0: ref = grid_o[min(i0, i1)][1]
        else: ref = grid_o[min(i0, i1)][NC - 2]
        g.ref = (ref, 1)
        g.face((A[i0][j0], A[i1][j1], Bi[i1][j1], Bi[i0][j0]), mat=m)
    g.ref = None
    edges = [(grid_o[i][0], meta[i][0]) for i in range(NR)] + [(grid_o[i][NC - 1], meta[i][NC - 1]) for i in range(NR)]
    hem = [(grid_o[NR - 1][j], meta[NR - 1][j]) for j in range(NC)]
    return edges, hem, hole_c


ZHEM = 3.75


def tatters(g, rng, hem, n=26):
    """v3: long rotten strips hanging from the hem (double-sided ribbons, 3 segments, twisting, frayed narrow tips).
    Colour G = 1 (burnt/rotten edge, frost at the tip). Weighted like the skirt below the hem."""
    pts = rng.sample(hem, min(n, len(hem)))
    for p, (th, z, burnt, u) in pts:
        backf = 1 - abs(2 * u - 1)
        L = rng.uniform(0.5, 1.0) * (1 + 0.9 * backf); W = rng.uniform(0.07, 0.15)
        nrm = skirt_normal(th); tg = V(math.cos(th), -math.sin(th), 0)
        tw = rng.uniform(-0.6, 0.6); rows = []
        for k in range(4):
            f = k / 3
            c = p + V(0, 0, 0.12) - V(0, 0, L * f) + nrm * (0.05 * f + 0.03 * math.sin(f * 4 + th))
            a = tw * f; w = W * (1 - 0.75 * f)
            d = tg * math.cos(a) + nrm * math.sin(a)
            g.spec = ("skirt", th, z - L * f)
            rows.append([g.vert(c + d * w * 0.5, col("veludo", 0.65 + 0.35 * f, rng.random())),
                         g.vert(c - d * w * 0.5, col("veludo", 0.65 + 0.35 * f, rng.random()))])
        for k in range(3):
            A, B = rows[k], rows[k + 1]
            mid = (Vector(g.v[A[0]]) + Vector(g.v[B[1]])) / 2
            g.ref = (mid - nrm, 1); g.face((A[0], B[0], B[1], A[1]), mat=MI["Casaco"])
            g.ref = (mid + nrm, 1); g.face((A[1], B[1], B[0], A[0]), mat=MI["Casaco"])
    g.ref = None


def skirt_normal(th, rx=1.0, ry=0.8):
    return V(math.sin(th) / rx, math.cos(th) / ry, 0.0).normalized()


# ------------------------------------------------------------------ boots ------------------------------------------------
def boot(g, s, rng):
    """v3 rotten boot on a slightly digitigrade foot: slim shaft along the backward-sloping shin with a torn rim, the foot
    rising from the toe to a raised heel, a worn sole under the ball, 2 straps, and 3 black hooked claws bursting out of
    the split toe cap. Returns [shaft top centre]."""
    an, kn, to = side(J["ankle"], s), side(J["knee"], s), side(J["toe"], s)
    g.spec = ("copy", None)
    ax = (kn - an).normalized()
    tb = (BOOT_TOP - an.z) / (kn.z - an.z)
    shaft = []
    NS = 7
    for k in range(NS):
        t = -0.03 + (tb + 0.03) * k / (NS - 1)
        c = an.lerp(kn, t)
        r = 0.165 + 0.02 * k / NS + (0.025 if k == NS - 1 else 0)
        last = k == NS - 1
        shaft.append(ring_frame(c, ax, r, 12, ref=V(1, 0, 0),
                                jitter=lambda j, k=k, last=last: 0.07 * math.sin(j * 1.7 + k * 2.1) * (0.6 if 1 <= k else 0)
                                + (0.12 * math.sin(j * 3.9) if last else 0)))
    top_c = an.lerp(kn, tb)
    shaft.append([top_c + (p - top_c) * 0.78 - ax * 0.12 for p in shaft[-1]])
    loft_rings(g, shaft, lambda i, j: col("couro", min(1.0, i / NS) * 0.6, rng.random()), MI["Botas"],
               ref_pts=[an.lerp(kn, -0.03 + (tb + 0.03) * min(i, NS - 1) / (NS - 1)) for i in range(len(shaft) - 1)])
    # foot: heel (raised, behind the ankle) -> toe on the ground
    fd = (to - an); fd.z = 0; fd.normalize()
    path = [an - fd * 0.22 + V(0, 0, 0.02), an + fd * 0.05 - V(0, 0, 0.05), an.lerp(to, 0.35) - V(0, 0, 0.12),
            an.lerp(to, 0.62) + V(0, 0, -0.12), an.lerp(to, 0.82) + V(0, 0, -0.02), to + V(0, 0, 0.04), to + fd * 0.07 + V(0, 0, 0.05)]
    W = [0.13, 0.18, 0.19, 0.21, 0.21, 0.18, 0.11]
    H = [0.17, 0.25, 0.25, 0.21, 0.16, 0.13, 0.08]
    rings = []
    for k, (c, w, h) in enumerate(zip(path, W, H)):
        a = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        side_v = a.cross(V(0, 0, 1)).normalized(); up = side_v.cross(a).normalized()
        ring = []
        for j in range(12):
            t = 2 * math.pi * j / 12
            ring.append(c + side_v * math.cos(t) * w + up * math.sin(t) * h * (1.0 if math.sin(t) > 0 else 0.7))
        rings.append(ring)
    for k in range(len(rings)):
        for j in range(12):
            if rings[k][j].z < 0.0: rings[k][j].z = 0.0
    loft_rings(g, rings, lambda i, j: col("sola" if math.sin(2 * math.pi * j / 12) < -0.5 else "couro", 0.2, rng.random()), MI["Botas"],
               ref_pts=[path[i].lerp(path[i + 1], 0.5) for i in range(len(path) - 1)], cap0=True, cap1=True)
    # straps + a brass buckle on the outer side
    for t in (0.25, 0.62):
        c = an.lerp(kn, t * tb); r = 0.2
        rings = [ring_frame(c + ax * dz, ax, r + dr, 14, ref=V(1, 0, 0)) for dz, dr in ((-0.045, 0.0), (-0.045, 0.025), (0.045, 0.025), (0.045, 0.0))]
        loft_rings(g, rings, col("tira", 0.0, 0.5), MI["Botas"], ref_pts=[c] * 3)
        box(g, c + V(s * (r + 0.03), 0.0, 0), (0.03, 0.11, 0.1), col("latao", 0.0, 0.3), MI["Metal"])
    # claws out of the split toe
    for k in (-1, 0, 1):
        base = to + fd * 0.06 + V(0, 0, 0.06) + V(k * 0.075 * s, 0, 0) * 1.0 + fd.cross(V(0, 0, 1)) * (k * 0.07)
        d = (fd + V(0, 0, 0.25)).normalized(); pts = [base]
        for q in range(3):
            d = (d * math.cos(0.45) + V(0, 0, -1) * math.sin(0.45)).normalized(); pts.append(pts[-1] + d * 0.07)
        rr = [ring_frame(p, (pts[min(q + 1, 3)] - pts[max(q - 1, 0)]).normalized(), 0.032 * (1 - q / 3) + 0.004, 5) for q, p in enumerate(pts)]
        R = loft_rings(g, rr, lambda i, j: col("garra", i / 3, 0.5), MI["Pelo"], ref_pts=[pts[q].lerp(pts[q + 1], 0.5) for q in range(3)])
        ti = g.vert(pts[-1] + d * 0.05, col("garra", 1.0, 0.5)); g.ref = (pts[-2], 1)
        for j in range(5): g.face((R[-1][j], R[-1][(j + 1) % 5], ti), mat=MI["Pelo"])
        g.ref = None
    return [top_c]


# ------------------------------------------------------------------ belt + bell -------------------------------------------
def belt(g, zc, rx, ry, rng):
    g.spec = ("fix", {"LowerTorso": 1.0})
    c = V(0, 0.03, zc)
    rings = [ring_xy(c + V(0, 0, dz), rx + dr, ry + dr, 28, phase=math.pi / 2) for dz, dr in
             ((-0.14, 0.0), (-0.14, 0.05), (0.14, 0.05), (0.14, 0.0))]
    loft_rings(g, rings, col("cinto", 0.0, 0.5), MI["Metal"], ref_pts=[c] * 3)
    fy = c.y + ry + 0.06
    # buckle frame (4 bars) + prong
    for (dx, dz, sx, sz) in ((-0.15, 0, 0.05, 0.30), (0.15, 0, 0.05, 0.30), (0, 0.13, 0.35, 0.05), (0, -0.13, 0.35, 0.05), (0.02, 0, 0.18, 0.03)):
        box(g, V(dx, fy + 0.01, zc + dz), (sx, 0.05, sz), col("latao", 0.0, 0.5), MI["Metal"])
    # bell on the character's left front hip, hanging from a short strap
    th = -0.75
    bp = V(math.sin(th) * (rx + 0.07), math.cos(th) * (ry + 0.07) + c.y, zc - 0.12)
    box(g, bp + V(0, 0, -0.06), (0.05, 0.03, 0.16), col("cinto", 0.0, 0.5), MI["Metal"])
    prof = [(0.0, 0.0), (0.03, -0.02), (0.06, -0.05), (0.075, -0.10), (0.085, -0.16), (0.11, -0.22), (0.125, -0.25), (0.10, -0.255)]
    top = bp + V(0, 0, -0.13)
    rings = [ring_xy(top + V(0, 0, dz), r + 1e-3, r + 1e-3, 12) for r, dz in prof]
    loft_rings(g, rings, col("sino", 0.0, 0.5), MI["Metal"], ref_pts=[top + V(0, 0, (a[1] + b[1]) / 2) for a, b in zip(prof, prof[1:])])
    sphere(g, top + V(0, 0, -0.25), 0.035, col("sino", 0.0, 0.5), MI["Metal"], 6, 4)
    box(g, top + V(0, 0, 0.02), (0.04, 0.02, 0.04), col("sino", 0.0, 0.5), MI["Metal"])
    return fy


# ------------------------------------------------------------------ hat -------------------------------------------------
def catmull(P, n):
    out = []
    for k in range(n):
        t = k / (n - 1) * (len(P) - 1); i = min(int(t), len(P) - 2); f = t - i
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (-p0 + 3 * p1 - 3 * p2 + p3) * f ** 3))
    return out


def hat(g, rng):
    NR = 16
    path = catmull(HAT_PATH, NR)
    radii = catmull([V(r, 0, 0) for r in HAT_R], NR)
    rings, refs = [], []
    for k, p in enumerate(path):
        a = (path[min(k + 1, NR - 1)] - path[max(k - 1, 0)]).normalized()
        if k == 0: a = V(0, -0.08, 1).normalized()
        s = k / (NR - 1)
        tear = (lambda j, s=s: -0.25 * (j % 3 == 0) * sstep(0.55, 0.8, s) * sstep(1.0, 0.85, s))
        ring = ring_frame(p, a, radii[k].x, 14, ref=V(1, 0, 0),
                          jitter=lambda j, k=k, s=s: 0.07 * math.sin(j * 2.3 + k * 1.7) * sstep(0.05, 0.4, s) + tear(j))
        rings.append(ring)
    R = []
    for k, ring in enumerate(rings):
        s = k / (NR - 1); g.spec = ("hat", s)
        R.append([g.vert(p, col("gorro", s, rng.random())) for p in ring])
    for k in range(NR - 1):
        g.ref = (path[k].lerp(path[k + 1], 0.5), 1)
        for j in range(14):
            j1 = (j + 1) % 14; g.face((R[k][j], R[k + 1][j], R[k + 1][j1], R[k][j1]), mat=MI["Gorro"])
    g.spec = ("hat", 1.0); tip = g.vert(path[-1] + (path[-1] - path[-2]).normalized() * 0.03, col("gorro", 1.0, 0.5))
    g.ref = (path[-2], 1)
    for j in range(14): g.face((R[-1][j], tip, R[-1][(j + 1) % 14]), mat=MI["Gorro"])
    # fur band around the base
    g.spec = ("fix", {"Head": 1.0})
    base = HAT_PATH[0] + V(0, 0, -0.02); ax = V(0, -0.08, 1).normalized()
    band = []
    for k in range(5):
        a = 2 * math.pi * k / 5
        band.append(ring_frame(base + ax * (math.sin(a) * 0.09), ax, 0.46 + math.cos(a) * 0.08, 16, ref=V(1, 0, 0)))
    band.append(band[0])
    loft_rings(g, band, col("faixa", 0.0, 0.5), MI["Gorro"], ref_pts=[base] * 5, sign=1)
    trims = []
    for row, (rr, dz, n) in enumerate(((0.58, 0.08, 18), (0.6, -0.01, 20))):
        for k in range(n):
            t = 2 * math.pi * (k + 0.5 * row) / n + rng.uniform(-0.08, 0.08)
            ring_dir = V(math.cos(t), math.sin(t) * 0.95, 0)
            p = base + ring_dir * (rr - 0.07) + V(0, 0, dz)
            trims.append((p, ring_dir + V(0, 0, rng.uniform(-0.3, 0.5))))
    for p, nrm in trims:
        clump(g, p, nrm, V(0, 0, -1), rng.uniform(0.15, 0.22), rng.uniform(0.16, 0.22), "faixa", "Gorro", "cinza", rng,
              droop=0.25, out=0.85, embed=0.0, twist=rng.uniform(-0.6, 0.6))
    # pom-pom
    g.spec = ("fix", {"HatTip2": 1.0})
    pc = path[-1] + V(0.0, 0.0, -0.14)
    sphere(g, pc, 0.21, col("pompom", 0.0, 0.5), MI["Gorro"], 10, 6)
    for k in range(20):
        u = rng.uniform(-1, 1); a = rng.uniform(0, 2 * math.pi)
        d = V(math.sqrt(1 - u * u) * math.cos(a), math.sqrt(1 - u * u) * math.sin(a), u)
        clump(g, pc + d * 0.18, d, V(0, 0, -1), rng.uniform(0.1, 0.15), rng.uniform(0.13, 0.17), "pompom", "Gorro", "branco", rng,
              droop=0.25, out=0.85, embed=0.0, twist=rng.uniform(-1, 1))
    return path


# ------------------------------------------------------------------ mask ------------------------------------------------
MASK_O = V(0, 0.83, 7.30) + DZ_HEAD
MASK_TILT = math.radians(-7)
PHI_S = math.radians(14)


def mask_frame():
    return Matrix.Translation(MASK_O) @ Matrix.Rotation(MASK_TILT, 4, "X")


def m_outline(phi):
    """Mask outline (mask-local x, z) as a polar curve around (0, -0.03): wide cheekbones, flat-ish forehead,
    long pointed chin (no snout, no nose bulb)."""
    s = math.sin(phi)
    if s >= 0:
        r = 0.37 + 0.17 * abs(s) ** 2.2
    else:
        a = (phi % (2 * math.pi)) - 1.5 * math.pi
        r = 0.37 + 0.27 * max(0.0, 1 - abs(a) / (0.5 * math.pi)) ** 2.4
    return r * math.cos(phi), -0.03 + r * s


def m_split(x, xr):
    """Smile / jaw split line z(x): deep center, rising to the cheeks."""
    return -0.20 + 0.30 * (x / xr) ** 2 - 0.02 * (x / xr) ** 4


def m_depth(x, z):
    """Mask surface depth (local y, forward) at (x, z)."""
    base = 0.30 * max(0.0, 1 - (x / 0.50) ** 2) ** 0.75 * max(0.0, 1 - ((z + 0.04) / 0.78) ** 2) ** 0.45
    ridge = 0.028 * math.exp(-(x / 0.04) ** 2) * sstep(-0.16, -0.06, z) * sstep(0.26, 0.12, z)
    ax = abs(x)
    zb = 0.215 + 0.30 * (ax - 0.05)                       # brows: inner end low -> angry
    brow = 0.030 * math.exp(-((z - zb) / 0.035) ** 2) * sstep(0.03, 0.08, ax) * sstep(0.34, 0.26, ax)
    ex, ez = ax - 0.155, z - 0.125
    ca, sa = math.cos(-0.38), math.sin(-0.38)
    rx_, rz_ = ex * ca - ez * sa, ex * sa + ez * ca
    sock = -0.13 * math.exp(-((rx_ / 0.105) ** 2 + (rz_ / 0.06) ** 2) ** 1.4)   # v3: deep hollow sockets
    cheek = 0.025 * math.exp(-(((ax - 0.22) / 0.09) ** 2 + ((z + 0.03) / 0.08) ** 2))
    return base + ridge + brow + sock + cheek


def eye_local(s):
    """Socket centre (mask-local) for side s (+1 = character right)."""
    return V(0.155 * s, m_depth(0.155, 0.125) - 0.07, 0.125)   # v3: a tiny pupil deep inside the hollow


def mask(g, variant, rng, spec=("fix", {"Head": 1.0})):
    """Porcelain mask in two pieces (upper face / jaw) split along the stitched smile. variant: 'costurada',
    'rasgando' (thread tearing: the right side of the jaw drops), 'mandibula' (jaw open, fangs, mouth cavity).
    'param' UV = mask-local rest coords (x + 0.5, z + 0.65) so the textures line up in every variant."""
    g.spec = spec
    M = mask_frame()
    xr_pt = m_outline(PHI_S); xl_pt = m_outline(math.pi - PHI_S); xr = xr_pt[0]
    NC = 22
    TH = 0.032

    def S(u):
        x = -xr + 2 * xr * u
        return x, m_split(x, xr) if abs(x) < xr - 1e-6 else xr_pt[1]

    def U(u):
        return m_outline((math.pi - PHI_S) + u * (2 * PHI_S - math.pi))

    def Jw(u):
        return m_outline((math.pi - PHI_S) + u * (math.pi + 2 * PHI_S))

    # make the split's ends meet the outline
    def S2(u):
        x, z = S(u)
        e = sstep(0.8, 1.0, abs(2 * u - 1))
        return x, z * (1 - e) + xr_pt[1] * e

    pieces = {"cima": (lambda u, v: [a + (b - a) * v ** 0.95 for a, b in zip(S2(u), U(u))], 13),
              "queixo": (lambda u, v: [a + (b - a) * v for a, b in zip(Jw(u), S2(u))], 9)}

    def jaw_xf(p, x):
        if variant == "rasgando":
            ang = -0.16 * sstep(-0.15, 0.33, x)
            piv = V(x, -0.12, 0.06)
        elif variant == "mandibula":
            ang = -0.50; piv = V(0, -0.16, 0.10)
        else:
            return p
        q = p - piv
        q = V(q.x, q.y * math.cos(ang) - q.z * math.sin(ang), q.y * math.sin(ang) + q.z * math.cos(ang))
        return piv + q

    seam = {}
    for name, (fn, NR) in pieces.items():
        Ao, Bi, XZ = [], [], []
        for i in range(NR):
            v = i / (NR - 1)
            ro, ri, rxz = [], [], []
            for j in range(NC + 1):
                u = j / NC
                x, z = fn(u, v)
                y = m_depth(x, z)
                if variant in ("costurada", "rasgando", "quebrada"):
                    sz = m_split(x, xr) if abs(x) < xr else 9
                    y -= 0.010 * math.exp(-((z - sz) / 0.012) ** 2)
                p_o, p_i = V(x, y, z), V(x, y - TH, z)
                if name == "queixo":
                    p_o, p_i = jaw_xf(p_o, x), jaw_xf(p_i, x)
                rxz.append((x, z)); ro.append(p_o); ri.append(p_i)
            Ao.append(ro); Bi.append(ri); XZ.append(rxz)
        IA = [[g.vert(M @ Ao[i][j], col("porcelana", 0.0, 0.5)) for j in range(NC + 1)] for i in range(NR)]
        IB = [[g.vert(M @ Bi[i][j], col("porcelana", 0.0, 0.5)) for j in range(NC + 1)] for i in range(NR)]
        UV = lambda i, j: (XZ[i][j][0] + 0.5, XZ[i][j][1] + 0.65)
        far_back, far_front = M @ V(0, -6, 0), M @ V(0, 6, 0)
        mi = MI["Mascara"]
        broken = lambda xs, zs: variant == "quebrada" and xs < brk(zs)
        for i in range(NR - 1):
            for j in range(NC):
                q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                if broken(sum(XZ[a][b][0] for a, b in q) / 4, sum(XZ[a][b][1] for a, b in q) / 4): continue
                fb = M @ V(0, -6, (XZ[i][j][1] + XZ[i + 1][j][1]) / 2)
                g.ref = (fb, 1); g.face([IA[a][b] for a, b in q], [UV(a, b) for a, b in q], mi)
                g.ref = (M @ V(0, 6, XZ[i][j][1]), 1); g.face([IB[a][b] for a, b in reversed(q)], [UV(a, b) for a, b in reversed(q)], mi)
        loop = [(i, 0) for i in range(NR)] + [(NR - 1, j) for j in range(1, NC + 1)] + \
               [(i, NC) for i in range(NR - 2, -1, -1)] + [(0, j) for j in range(NC - 1, 0, -1)]
        cen = M @ (sum((Ao[i][j] for i in range(NR) for j in range(NC + 1)), Vector()) / (NR * (NC + 1)) - V(0, 0.15, 0))
        for k in range(len(loop)):
            (i0, j0), (i1, j1) = loop[k], loop[(k + 1) % len(loop)]
            mid = M @ ((Ao[i0][j0] + Ao[i1][j1]) / 2)
            if broken((XZ[i0][j0][0] + XZ[i1][j1][0]) / 2, (XZ[i0][j0][1] + XZ[i1][j1][1]) / 2): continue
            g.ref = (cen, 1)
            g.face((IA[i0][j0], IA[i1][j1], IB[i1][j1], IB[i0][j0]), [UV(i0, j0), UV(i1, j1), UV(i1, j1), UV(i0, j0)], mi)
        seam[name] = (Ao[0] if name == "cima" else Ao[-1], Bi[0] if name == "cima" else Bi[-1], XZ[0] if name == "cima" else XZ[-1])
    g.ref = None
    if variant == "quebrada":
        quebrada_void(g, M, xr, rng)
    if variant in ("rasgando", "mandibula"):
        # mouth cavity: dark curved wall behind the opening (faces the viewer)
        up_o, up_i, up_xz = seam["cima"]; lo_o, lo_i, lo_xz = seam["queixo"]
        rows = []
        for w in (0.0, 0.5, 1.0):
            row = []
            for j in range(NC + 1):
                a, b = up_i[j], lo_i[j]
                p = a.lerp(b, w) - V(0, 0.14 * math.sin(math.pi * w) * (1 - abs(2 * j / NC - 1) ** 2), 0) - V(0, 0.004, 0)
                row.append(M @ p)
            rows.append(row)
        I = [[g.vert(p, col("boca", w * 0.5, 0.5)) for p in row] for w, row in zip((0, 1, 2), rows)]
        for i in range(2):
            for j in range(NC):
                g.ref = (M @ V(0, -6, 0), 1)
                xz = lambda jj: (up_xz[jj][0] + 0.5, up_xz[jj][1] + 0.65 - 0.02 * (i + 1))
                g.face((I[i][j], I[i + 1][j], I[i + 1][j + 1], I[i][j + 1]), [xz(j), xz(j), xz(j + 1), xz(j + 1)], MI["Mascara"])
        g.ref = None
    if variant == "mandibula":
        # fangs along both lips (cone with 5 sides)
        for piece, sgn, n in (("cima", -1, 15), ("queixo", 1, 13)):
            o_row, i_row, xz_row = seam[piece]
            for k in range(n):
                u = 0.1 + 0.8 * (k + 0.5) / n
                j = u * NC; j0 = min(int(j), NC - 1); f = j - j0
                base = o_row[j0].lerp(o_row[j0 + 1], f).lerp(i_row[j0].lerp(i_row[j0 + 1], f), 0.55)
                cx = abs(2 * u - 1)
                L = (0.07 + 0.08 * (1 - cx) ** 0.7) * rng.uniform(0.75, 1.15) * (1.15 if k % 3 == 1 else 0.85)
                d = V(0, -0.25, sgn * 1.0)
                if piece == "queixo":
                    d = jaw_xf(base + d, base.x) - jaw_xf(base, base.x) if False else V(0, -0.2, 1.0)
                d = d.normalized()
                rr = 0.022 + 0.01 * (1 - cx)
                ring = ring_frame(base, d, rr, 5, ref=V(1, 0, 0))
                ti = g.vert(M @ (base + d * L), col("dente", 1.0, 0.5))
                ri = [g.vert(M @ p, col("dente", 0.0, 0.5)) for p in ring]
                g.ref = (M @ (base + d * L * 0.3), 1)
                tu = (base.x + 0.5, base.z + 0.65)
                for q in range(5): g.face((ri[q], ri[(q + 1) % 5], ti), [tu, tu, tu], MI["Mascara"])
        g.ref = None
    return xr


def brk(z):
    """'quebrada': jagged break line (mask-local x as a function of z): everything left of it has fallen off."""
    return -0.02 + 0.055 * math.sin(z * 23.0 + 1.0) + 0.03 * math.sin(z * 57.0) + 0.05 * z


def quebrada_void(g, M, xr, rng):
    """Behind the broken-off half: a recessed pitch-dark surface (no flesh: just darkness) split by a wide mouth with two
    rows of needle teeth on each jaw. 'boca' region (G = 1: darkest), teeth = 'dente'."""
    NX, NZ = 12, 14
    rows = []
    for i in range(NZ + 1):
        z = -0.60 + 1.02 * i / NZ
        row = []
        for j in range(NX + 1):
            x = -0.47 + (brk(z) + 0.05 + 0.47) * j / NX
            y = m_depth(x, z) * 0.8 - 0.045
            row.append((x, y, z))
        rows.append(row)
    I = [[g.vert(M @ V(*p), col("boca", 1.0, 0.5)) for p in row] for row in rows]
    for i in range(NZ):
        for j in range(NX):
            q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            x, z = rows[i][j][0], rows[i][j][2]
            ox, oz = m_outline(math.atan2(z + 0.03, x)) if True else (0, 0)
            if x * x + (z + 0.03) ** 2 > ox * ox + (oz + 0.03) ** 2 + 0.004: continue
            g.ref = (M @ V(x, -6, z), 1)
            g.face([I[a][b] for a, b in q], [(rows[a][b][0] + 0.5, rows[a][b][2] + 0.65) for a, b in q], MI["Mascara"])
    g.ref = None
    # needle teeth along the gash (the stitched smile line continued into the dark half), two rows per jaw
    for jaw, sgn in (("cima", -1), ("baixo", 1)):
        for row_k, (back, lmul, n) in enumerate(((0.0, 1.0, 13), (0.035, 0.7, 11))):
            for k in range(n):
                x = -0.40 + (0.36 + 0.02 * row_k) * (k + 0.5 * row_k + 0.3) / n
                zs = m_split(x, xr) - sgn * 0.07
                y = m_depth(x, zs) * 0.8 - 0.035 - back
                base = V(x, y, zs)
                L = rng.uniform(0.055, 0.105) * lmul
                d = V(rng.uniform(-0.12, 0.12), 0.35, sgn * 1.0).normalized()
                ring = ring_frame(base, d, rng.uniform(0.008, 0.012), 4, ref=V(1, 0, 0))
                ri = [g.vert(M @ p, col("dente", 0.0, 0.5)) for p in ring]
                ti = g.vert(M @ (base + d * L), col("dente", 1.0, 0.5))
                g.ref = (M @ (base + d * L * 0.3), 1)
                tu = (x + 0.5, zs + 0.65)
                for q in range(4): g.face((ri[q], ri[(q + 1) % 4], ti), [tu, tu, tu], MI["Mascara"])
    g.ref = None


def eyes(g):
    """Two glowing almond eyes sitting in the mask sockets (Head bone, Olhos material)."""
    g.spec = ("fix", {"Head": 1.0})
    M = mask_frame()
    for s in (1, -1):
        c = M @ eye_local(s)
        rot = (M.to_3x3() @ Matrix.Rotation(-0.38 * s, 3, "Y")) @ Matrix.Rotation(math.pi / 2, 3, "X")
        sphere(g, c, 0.026, col("olho", 0.0, 0.5), MI["Olhos"], 8, 5, scale=(1.0, 1.0, 0.8), rot=rot)


# ------------------------------------------------------------------ v2: loose coat shell + baggy sleeves ----------------
def spine_y(z):
    P = [(6.70, 0.0), (7.50, 0.05), (8.30, 0.14), (9.05, 0.30), (9.70, 0.50), (10.22, 0.80)]
    for (z0, y0), (z1, y1) in zip(P, P[1:]):
        if z <= z1: return y0 + (y1 - y0) * max(0.0, (z - z0) / (z1 - z0))
    return P[-1][1]


def coat_upper(g, rng):
    """Loose upper coat (double-sided: velvet out, lining in), open at the front, padded wide shoulders closing up to
    a collar; folds. Vertices copy weights from the nearest torso/arm body vertex. Returns the collar ring points."""
    rows = [(7.25, 0.46, 0.38, 0.34), (7.75, 0.44, 0.37, 0.36), (8.25, 0.48, 0.39, 0.40), (8.75, 0.55, 0.42, 0.44),
            (9.15, 0.66, 0.44, 0.48), (9.45, 0.78, 0.44, 0.54), (9.70, 0.84, 0.41, 0.62), (9.92, 0.66, 0.36, 0.72),
            (10.10, 0.38, 0.30, 0.90)]
    HOLES = {(2, 5), (3, 5), (3, 6), (3, 20), (4, 19), (2, 12), (4, 12), (4, 13), (5, 12), (1, 16), (5, 7)}   # v3: torn holes
    NC, NR = 26, len(rows)
    O, I = [], []
    for i, (z, rx, ry, ha) in enumerate(rows):
        ro, ri = [], []
        for j in range(NC):
            th = ha + (2 * math.pi - 2 * ha) * j / (NC - 1)
            fold = 1 + 0.05 * math.sin(th * 7 + i * 0.9) + 0.03 * math.sin(th * 15 + i) + 0.02 * math.sin(th * 31 + i * 2.3)
            p = V(math.sin(th) * rx * fold, spine_y(z) + math.cos(th) * ry * fold, z)
            nrm = V(math.sin(th) / rx, math.cos(th) / ry, 0.0).normalized()
            g.spec = ("torso", p.copy())
            ro.append(g.vert(p, col("veludo", 0.0, rng.random())))
            ri.append(g.vert(p - nrm * 0.03, col("forro", 0.0, rng.random())))
            O.append((i, j, p))
        O_i = ro; I.append((ro, ri))
    m = MI["Casaco"]
    pts = {(i, j): p for i, j, p in O}
    for i in range(NR - 1):
        for j in range(NC - 1):
            ax = V(0, spine_y(rows[i][0]), (rows[i][0] + rows[i + 1][0]) / 2)
            A, B = I[i], I[i + 1]
            if (i, j) in HOLES: continue
            g.ref = (ax, 1); g.face((A[0][j], B[0][j], B[0][j + 1], A[0][j + 1]), mat=m)
            g.ref = (ax, -1); g.face((A[1][j], A[1][j + 1], B[1][j + 1], B[1][j]), mat=m)
    for i in range(NR - 1):     # front edges (lapels) and the hem/top rims
        for j, jn in ((0, 1), (NC - 1, NC - 2)):
            g.ref = (pts[(i, jn)], 1)
            g.face((I[i][0][j], I[i + 1][0][j], I[i + 1][1][j], I[i][1][j]), mat=m)
    for i, dz in ((0, -0.3), (NR - 1, 0.3)):
        for j in range(NC - 1):
            g.ref = (pts[(i, j)] + V(0, 0, -dz), 1)
            g.face((I[i][0][j], I[i][0][j + 1], I[i][1][j + 1], I[i][1][j]), mat=m)
    g.ref = None
    global COAT_HOLES
    COAT_HOLES = [pts[(i, j)].lerp(pts[(i + 1, j + 1)], 0.5) for (i, j) in HOLES]
    return [pts[(NR - 2, j)] for j in range(NC)] + [pts[(NR - 1, j)] for j in range(NC)], \
           [(pts[(i, 0)], pts[(i, NC - 1)]) for i in range(NR)]


COAT_HOLES = []


def sleeve(g, s, nm, rng):
    """Baggy sleeve from inside the padded shoulder to a flared bell cuff, with an inner lining lip."""
    sh, el, wr = side(J["shoulder"], s), side(J["elbow"], s), side(J["wrist"], s)
    path, sp = [], []
    for k in range(5):
        t = k / 4; path.append(sh.lerp(el, t) + V(0, 0, 0.10 * (1 - t))); sp.append(t)
    for k in range(1, 4):
        t = k / 3; path.append(el.lerp(wr, t * SLEEVE_END)); sp.append(1 + t * SLEEVE_END)
    radii = [0.21, 0.19, 0.17, 0.16, 0.155, 0.16, 0.18, 0.21]
    rings = []
    for k, (p, r) in enumerate(zip(path, radii)):
        a = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        last = k == len(path) - 1
        rings.append(ring_frame(p, a, r, 10, ref=V(0, 1, 0),
                                jitter=lambda j, k=k, last=last: 0.06 * math.sin(j * 2.1 + k * 1.3) + (0.1 * math.sin(j * 4.7) if last else 0)))
    a_end = (path[-1] - path[-2]).normalized()
    rings.append([path[-1] + (q - path[-1]) * 0.8 - a_end * 0.16 for q in rings[-1]])   # lining lip into the sleeve
    R = []
    for k, ring in enumerate(rings):
        g.spec = ("arm", nm, sp[min(k, len(sp) - 1)])
        R.append([g.vert(q, col("veludo" if k < len(rings) - 1 else "forro", 0.0, rng.random())) for q in ring])
    for k in range(len(R) - 1):
        g.ref = (path[min(k, len(path) - 1)].lerp(path[min(k + 1, len(path) - 1)], 0.5) + (a_end * 0.6 + (rings[-1][0] - path[-1]) * 3 if k == len(R) - 2 else V(0, 0, 0)), 1)
        for j in range(10):
            j1 = (j + 1) % 10; g.face((R[k][j], R[k + 1][j], R[k + 1][j1], R[k][j1]), mat=MI["Casaco"])
    g.ref = None
    return path[-1], a_end, radii[-1]
