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
REG = {"pele": 1, "tufo": 2, "mao": 3, "garra": 4, "cabelo": 5,          # Pelo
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
J = {"pelvis": V(0, 0, 3.92), "waist": V(0, 0.03, 4.6), "spine1": V(0, 0.09, 5.25), "chest": V(0, 0.22, 5.85),
     "upchest": V(0, 0.38, 6.33), "neck": V(0, 0.56, 6.74), "neck2": V(0, 0.68, 7.0), "headc": V(0, 0.80, 7.34),
     "headtop": V(0, 0.84, 7.78),
     "clav": V(0.40, 0.36, 6.40), "shoulder": V(0.78, 0.34, 6.30), "elbow": V(1.38, 0.62, 4.76),
     "wrist": V(1.90, 1.02, 3.22), "knuck": V(2.02, 1.14, 2.80),
     "hip": V(0.36, 0.0, 3.86), "knee": V(0.43, 0.18, 2.24), "ankle": V(0.45, -0.02, 0.62), "toe": V(0.47, 0.80, 0.22)}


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
        for L, curl in ((0.36, 0.18), (0.30, 0.26), (0.23, 0.30)):
            d = (d * math.cos(curl) + palm * math.sin(curl)).normalized()
            p = p + d * L * sc_
            pts.append(p)
        claw = [p]
        cd = d
        for k2 in range(5):
            cd = (cd * math.cos(0.22) + palm * math.sin(0.22)).normalized()
            claw.append(claw[-1] + cd * 0.115 * sc_)
        out.append((pts, claw, palm))
    return out


def bone_specs():
    """[(name, head, tail, parent, deform_by_heat)] R15-like + fingers + coat tails + hat tip."""
    B = [("HumanoidRootPart", V(0, 0, 3.92), V(0, 0, 4.32), None, False),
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
    return (V(math.sin(th) * 0.5, math.cos(th) * 0.42, 4.35), V(math.sin(th) * 0.78, math.cos(th) * 0.62, 3.05),
            V(math.sin(th) * 1.02, math.cos(th) * 0.78, 1.78))


HAT_PATH = [V(0, 0.80, 7.60), V(0.04, 0.76, 8.02), V(-0.10, 0.64, 8.40), V(-0.48, 0.52, 8.52), V(-0.84, 0.44, 8.26),
            V(-1.00, 0.40, 7.86), V(-1.04, 0.38, 7.40)]
HAT_R = [0.44, 0.39, 0.31, 0.23, 0.16, 0.105, 0.06]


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
               [(0.40, 0.30), (0.44, 0.34), (0.42, 0.31), (0.50, 0.34), (0.47, 0.32), 0.17, 0.15, (0.33, 0.35), (0.30, 0.31), 0.16])
    for s in (1, -1):
        sh, el, wr, kn = (side(J[n], s) for n in ("shoulder", "elbow", "wrist", "knuck"))
        arm = chain([side(J["clav"], s), sh, sh.lerp(el, 0.5), el, el.lerp(wr, 0.5), wr.lerp(el, 0.12), wr, kn],
                    [0.21, 0.215, 0.195, 0.17, 0.185, 0.2, 0.085, (0.12, 0.06)], start=sp[4])
        for pts, claw, _ in finger_chains(s):
            f0 = add(pts[0], 0.042)
            edges.append((arm[-1], f0))
            chain(pts[1:], [0.034, 0.03, 0.024], start=f0)
        hp, kn_, an, to = (side(J[n], s) for n in ("hip", "knee", "ankle", "toe"))
        chain([hp, hp.lerp(kn_, 0.5), kn_, kn_.lerp(an, 0.45), an, to], [0.21, 0.175, 0.135, 0.145, 0.11, 0.09], start=sp[0])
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
        w = W * (1.0 - 0.55 * t) * 0.5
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
    zhem = 1.78
    jag = []
    for j in range(NC):
        big = (j % 2 == 0)
        jag.append(rng.uniform(0.3, 0.72) if big else rng.uniform(0.0, 0.16))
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
            za = min(max((ztop - z0) / (ztop - 1.6), 0), 1)
            ha = 0.34 + 0.36 * za ** 1.2              # front opening half-angle widens to the hem
            th = ha + (2 * math.pi - 2 * ha) * u
            fold = 1 + 0.10 * za * math.sin(th * 9 + 1.3) + 0.04 * za * math.sin(th * 23)
            rx = (rx0 + 0.78 * za ** 0.85) * fold; ry = (ry0 + 0.52 * za ** 0.85) * fold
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


def skirt_normal(th, rx=1.0, ry=0.8):
    return V(math.sin(th) / rx, math.cos(th) / ry, 0.0).normalized()


# ------------------------------------------------------------------ boots ------------------------------------------------
def boot(g, s, rng):
    """Worn leather boot: shaft (follows the shin), foot loft with toe cap, sole slab, 3 buckle straps."""
    an, kn = side(J["ankle"], s), side(J["knee"], s)
    x0 = an.x
    g.spec = ("copy", None)
    shaft = []
    zs = [0.42, 0.62, 0.82, 1.02, 1.22, 1.40, 1.50]
    for k, z in enumerate(zs):
        t = (z - an.z) / (kn.z - an.z)
        c = an.lerp(kn, t); c.z = z
        r = 0.205 + 0.02 * k / len(zs) + (0.03 if k == len(zs) - 1 else 0)
        wob = lambda j, k=k: 0.025 * math.sin(j * 1.7 + k * 2.1) if 1 <= k <= 4 else 0
        ring = ring_xy(c, r * 1.0, r * 1.08, 12, p=2.1)
        ring = [p + (p - c).normalized() * wob(j) for j, p in enumerate(ring)]
        shaft.append(ring)
    inner_top = [c + (p - c) * 0.8 - V(0, 0, 0.12) for p, c in zip(shaft[-1], [sum(shaft[-1], Vector()) / 12] * 12)]
    shaft.append(inner_top)
    for ring in shaft:
        for p in ring: pass
    R = loft_rings(g, shaft, lambda i, j: col("couro", 0.0, rng.random()), MI["Botas"])
    # foot: rings in the XZ plane along Y (heel -> toe)
    ys = [-0.34, -0.26, -0.12, 0.05, 0.22, 0.40, 0.58, 0.72, 0.84, 0.92]
    W = [0.17, 0.205, 0.215, 0.21, 0.215, 0.235, 0.24, 0.225, 0.19, 0.12]
    H = [0.36, 0.48, 0.55, 0.50, 0.40, 0.30, 0.26, 0.23, 0.20, 0.13]
    rings = []
    for y, w, h in zip(ys, W, H):
        zc = 0.13 + h / 2 + (0.02 if y > 0.75 else 0)
        ring = []
        for j in range(12):
            t = 2 * math.pi * j / 12; ct, st = math.cos(t), math.sin(t)
            zz = st * (h / 2) * (abs(st) ** 0.3 if st < 0 else 1.0)
            ring.append(V(x0 + s * 0.0 + ct * w, y, zc + zz - (0.04 if st < 0 else 0) * abs(st)))
        rings.append(ring)
    loft_rings(g, rings, lambda i, j: col("couro", 0.0, rng.random()), MI["Botas"], cap0=True, cap1=True)
    # sole: footprint outline extruded 0..0.14 (heel block)
    outline = []
    for k in range(20):
        t = 2 * math.pi * k / 20
        y = 0.29 + 0.66 * math.sin(t)
        w = 0.25 if math.sin(t) > -0.4 else 0.21
        outline.append(V(x0 + math.cos(t) * w * (0.85 if math.sin(t) > 0.85 else 1.0), y, 0.0))
    bot = [g.vert(p, col("sola", 0.0, 0.5)) for p in outline]
    top = [g.vert(p + V(0, 0, 0.15), col("sola", 0.0, 0.5)) for p in outline]
    cen = V(x0, 0.29, 0.07)
    g.ref = (cen, 1)
    for k in range(20):
        k1 = (k + 1) % 20; g.face((bot[k], bot[k1], top[k1], top[k]), mat=MI["Botas"])
    g.face(list(reversed(bot)), mat=MI["Botas"]); g.face(top, mat=MI["Botas"])
    g.ref = None
    # straps (+ brass buckles on the outer side)
    for z in (0.78, 1.16):
        t = (z - an.z) / (kn.z - an.z); c = an.lerp(kn, t); c.z = z
        r = 0.232 + 0.012 * (z > 1)
        rings = [ring_xy(c + V(0, 0, dz), r + dr, (r + dr) * 1.08, 14) for dz, dr in ((-0.05, 0.0), (-0.05, 0.03), (0.05, 0.03), (0.05, 0.0))]
        loft_rings(g, rings, col("tira", 0.0, 0.5), MI["Botas"], ref_pts=[c] * 3)
        bk = c + V(s * (r + 0.04), 0.02, 0)
        g.spec = ("copy", None)
        box(g, bk, (0.035, 0.13, 0.12), col("latao", 0.0, 0.3), MI["Metal"])
    # instep strap over the foot
    rings = []
    for dy, dr in ((-0.045, 0.0), (-0.045, 0.03), (0.045, 0.03), (0.045, 0.0)):
        y = 0.12 + dy; ring = []
        for j in range(12):
            t = math.pi * j / 11
            ring.append(V(x0 + math.cos(t) * (0.235 + dr), y, 0.13 + math.sin(t) * (0.52 + dr) * 0.95))
        rings.append(ring)
    loft_rings(g, rings, col("tira", 0.0, 0.5), MI["Botas"], ref_pts=[V(x0, 0.12, 0.3)] * 3, closed=False)
    box(g, V(x0 + s * 0.255, 0.12, 0.32), (0.035, 0.12, 0.11), col("latao", 0.0, 0.3), MI["Metal"])
    return [sum(shaft[-2], Vector()) / 12]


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
    for row, (rr, dz, n) in enumerate(((0.58, 0.08, 18), (0.6, -0.02, 20), (0.57, -0.11, 16))):
        for k in range(n):
            t = 2 * math.pi * (k + 0.5 * row) / n + rng.uniform(-0.08, 0.08)
            ring_dir = V(math.cos(t), math.sin(t) * 0.95, 0)
            p = base + ring_dir * (rr - 0.07) + V(0, 0, dz)
            trims.append((p, ring_dir + V(0, 0, rng.uniform(-0.3, 0.5))))
    for p, nrm in trims:
        clump(g, p, nrm, V(0, 0, -1), rng.uniform(0.22, 0.32), rng.uniform(0.19, 0.25), "faixa", "Gorro", "cinza", rng,
              droop=0.3, out=0.8, embed=0.0, twist=rng.uniform(-0.6, 0.6))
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
MASK_O = V(0, 0.83, 7.30)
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
    sock = -0.08 * math.exp(-((rx_ / 0.10) ** 2 + (rz_ / 0.054) ** 2) ** 1.4)
    cheek = 0.025 * math.exp(-(((ax - 0.22) / 0.09) ** 2 + ((z + 0.03) / 0.08) ** 2))
    return base + ridge + brow + sock + cheek


def eye_local(s):
    """Socket centre (mask-local) for side s (+1 = character right)."""
    return V(0.155 * s, m_depth(0.155, 0.125) - 0.01, 0.125)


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
                if variant == "costurada" or variant == "rasgando":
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
        for i in range(NR - 1):
            for j in range(NC):
                q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                fb = M @ V(0, -6, (XZ[i][j][1] + XZ[i + 1][j][1]) / 2)
                g.ref = (fb, 1); g.face([IA[a][b] for a, b in q], [UV(a, b) for a, b in q], mi)
                g.ref = (M @ V(0, 6, XZ[i][j][1]), 1); g.face([IB[a][b] for a, b in reversed(q)], [UV(a, b) for a, b in reversed(q)], mi)
        loop = [(i, 0) for i in range(NR)] + [(NR - 1, j) for j in range(1, NC + 1)] + \
               [(i, NC) for i in range(NR - 2, -1, -1)] + [(0, j) for j in range(NC - 1, 0, -1)]
        cen = M @ (sum((Ao[i][j] for i in range(NR) for j in range(NC + 1)), Vector()) / (NR * (NC + 1)) - V(0, 0.15, 0))
        for k in range(len(loop)):
            (i0, j0), (i1, j1) = loop[k], loop[(k + 1) % len(loop)]
            mid = M @ ((Ao[i0][j0] + Ao[i1][j1]) / 2)
            g.ref = (cen, 1)
            g.face((IA[i0][j0], IA[i1][j1], IB[i1][j1], IB[i0][j0]), [UV(i0, j0), UV(i1, j1), UV(i1, j1), UV(i0, j0)], mi)
        seam[name] = (Ao[0] if name == "cima" else Ao[-1], Bi[0] if name == "cima" else Bi[-1], XZ[0] if name == "cima" else XZ[-1])
    g.ref = None
    if variant != "costurada":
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


def eyes(g):
    """Two glowing almond eyes sitting in the mask sockets (Head bone, Olhos material)."""
    g.spec = ("fix", {"Head": 1.0})
    M = mask_frame()
    for s in (1, -1):
        c = M @ eye_local(s)
        rot = (M.to_3x3() @ Matrix.Rotation(-0.38 * s, 3, "Y")) @ Matrix.Rotation(math.pi / 2, 3, "X")
        sphere(g, c, 0.062, col("olho", 0.0, 0.5), MI["Olhos"], 10, 6, scale=(1.25, 0.66, 0.45), rot=rot)


# ------------------------------------------------------------------ v2: loose coat shell + baggy sleeves ----------------
def spine_y(z):
    P = [(3.92, 0.0), (4.6, 0.03), (5.25, 0.09), (5.85, 0.22), (6.33, 0.38), (6.74, 0.56)]
    for (z0, y0), (z1, y1) in zip(P, P[1:]):
        if z <= z1: return y0 + (y1 - y0) * max(0.0, (z - z0) / (z1 - z0))
    return P[-1][1]


def coat_upper(g, rng):
    """Loose upper coat (double-sided: velvet out, lining in), open at the front, padded wide shoulders closing up to
    a collar; folds. Vertices copy weights from the nearest torso/arm body vertex. Returns the collar ring points."""
    rows = [(4.40, 0.56, 0.45, 0.30), (4.78, 0.58, 0.46, 0.32), (5.18, 0.63, 0.47, 0.36), (5.58, 0.70, 0.49, 0.40),
            (5.92, 0.80, 0.50, 0.45), (6.16, 0.94, 0.50, 0.50), (6.36, 1.00, 0.48, 0.58), (6.53, 0.84, 0.43, 0.68),
            (6.68, 0.46, 0.34, 0.86)]
    NC, NR = 26, len(rows)
    O, I = [], []
    for i, (z, rx, ry, ha) in enumerate(rows):
        ro, ri = [], []
        for j in range(NC):
            th = ha + (2 * math.pi - 2 * ha) * j / (NC - 1)
            fold = 1 + 0.035 * math.sin(th * 7 + i * 0.9) + 0.02 * math.sin(th * 15 + i)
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
    return [pts[(NR - 2, j)] for j in range(NC)] + [pts[(NR - 1, j)] for j in range(NC)], \
           [(pts[(i, 0)], pts[(i, NC - 1)]) for i in range(NR)]


def sleeve(g, s, nm, rng):
    """Baggy sleeve from inside the padded shoulder to a flared bell cuff, with an inner lining lip."""
    sh, el, wr = side(J["shoulder"], s), side(J["elbow"], s), side(J["wrist"], s)
    path, sp = [], []
    for k in range(5):
        t = k / 4; path.append(sh.lerp(el, t) + V(0, 0, 0.12 * (1 - t))); sp.append(t)
    for k in range(1, 6):
        t = k / 5; path.append(el.lerp(wr, t * 0.94)); sp.append(1 + t)
    radii = [0.25, 0.25, 0.235, 0.22, 0.215, 0.22, 0.235, 0.25, 0.28, 0.31]
    rings = []
    for k, (p, r) in enumerate(zip(path, radii)):
        a = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        rings.append(ring_frame(p, a, r, 10, ref=V(0, 1, 0), jitter=lambda j, k=k: 0.06 * math.sin(j * 2.1 + k * 1.3)))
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
