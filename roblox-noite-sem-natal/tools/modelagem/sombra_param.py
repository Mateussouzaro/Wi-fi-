"""sombra_param.py — O Sombra (NOITE SEM NATAL main monster), Blender 4.0.2 headless generator.

Usage: blender -b --factory-startup --python sombra_param.py -- [--rapido] [--sem-bake]
  --rapido   256 px textures (iteration)        --sem-bake  flat colours, no textures (shape check only)
Out (roblox-noite-sem-natal/):
  assets/fonte/sombra.blend              source: rig + ONE skinned body mesh 'Sombra' (7 material slots) + 3 masks
  assets/exportado/sombra_corpo.glb      export: the body split per material slot (Roblox: one SurfaceAppearance per
                                         MeshPart), all skinned to the same armature
  assets/exportado/mascara_{costurada,rasgando,mandibula}.glb   rigid masks (weld to the Head bone)
  assets/exportado/texturas/sombra_<mat>_{cor,normal,rugosidade}.png (+ sombra_olhos_emissivo.png), 1024
  assets/exportado/sombra_rig.json       rest pose (Blender and Roblox axes), sombra_info.json
Story: NOITE-SOMBRA
"""
import sys, os, json, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, bmesh
from mathutils import Vector, Matrix, kdtree, bvhtree
from noite_comum import reset, lin, tris
import sombra_geo as SG
from sombra_geo import V, J, MATS, MI, REG, sstep, side

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAPIDO, SEM_BAKE = "--rapido" in argv, "--sem-bake" in argv
S = 256 if RAPIDO else 1024
PROJ = os.path.normpath(os.path.join(HERE, "../.."))
OUT = os.path.join(PROJ, "assets/exportado"); TEX = os.path.join(OUT, "texturas"); FONTE = os.path.join(PROJ, "assets/fonte")
for d in (OUT, TEX, FONTE): os.makedirs(d, exist_ok=True)
rng = random.Random(1225)
sc = reset()
for c in list(bpy.data.collections): bpy.data.collections.remove(c)

# ------------------------------------------------------------------ rig ----------------------------------------------
arm = bpy.data.armatures.new("SombraRig"); rig = bpy.data.objects.new("SombraRig", arm); sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode="EDIT")
SPECS = SG.bone_specs(); EB = {}
for name, h, t, par, _ in SPECS:
    b = arm.edit_bones.new(name); b.head, b.tail = h, t; b.roll = 0.0
    if par: b.parent = EB[par]; b.use_connect = False
    EB[name] = b
bpy.ops.object.mode_set(mode="OBJECT")
HEAT = {n for n, *_, d in SPECS if d}
BONES = [n for n, *_ in SPECS]

# ------------------------------------------------------------------ materials (placeholders, replaced after baking) ----
FLAT = {"Pelo": (18, 17, 19), "Casaco": (40, 12, 16), "Mascara": (222, 216, 205), "Olhos": (255, 40, 24),
        "Botas": (62, 40, 26), "Metal": (150, 110, 50), "Gorro": (94, 14, 24)}
mats = []
for n in MATS:
    m = bpy.data.materials.new(n); m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = lin(FLAT[n]); mats.append(m)

# ------------------------------------------------------------------ body + heat weights --------------------------------
body = SG.body_skin(2400)
for m in mats: body.data.materials.append(m)
for b in arm.bones: b.use_deform = b.name in HEAT
bpy.ops.object.select_all(action="DESELECT"); body.select_set(True); rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
for b in arm.bones: b.use_deform = True
for n in BONES:
    if n not in body.vertex_groups: body.vertex_groups.new(name=n)
GI = {vg.index: vg.name for vg in body.vertex_groups}
BW = []
segs = {n: (Vector(h), Vector(t)) for n, h, t, *_ in SPECS}


def seg_dist(p, a, b):
    ab = b - a; t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared)); return (a + ab * t - p).length


nofix = 0
for v in body.data.vertices:
    w = {GI[g.group]: g.weight for g in v.groups if g.weight > 1e-4}
    if sum(w.values()) < 1e-3:   # heat failed here: nearest bone segment
        best = min(HEAT, key=lambda n: seg_dist(v.co, *segs[n])); w = {best: 1.0}; nofix += 1
    BW.append(w)
print("BODY verts", len(BW), "heat fallbacks", nofix)
dom = [max(w, key=w.get) for w in BW]
kd = kdtree.KDTree(len(BW))
for i, v in enumerate(body.data.vertices): kd.insert(v.co, i)
kd.balance()
bvh = bvhtree.BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())


def near(p):
    co, idx, d = kd.find(p); return idx


def surf(p):
    """Closest point on the body surface + normal."""
    loc, nrm, idx, d = bvh.find_nearest(p); return loc, nrm


def extent(z, dz=0.08, bones=("LowerTorso", "UpperTorso")):
    pts = [v.co for i, v in enumerate(body.data.vertices) if abs(v.co.z - z) < dz and dom[i] in bones]
    return max(abs(p.x) for p in pts), max(p.y for p in pts), min(p.y for p in pts)


# body face regions -> material + colour attribute
def opening(c):
    if c.z < 7.45: return abs(c.x) < 0.15 and c.y > 0.02
    return c.y > SG.spine_y(c.z) + 0.06 and abs(c.x) < 0.10 + (c.z - 7.45) * 0.06


def under_hole(c):
    return any((c - h).length < 0.42 for h in SG.COAT_HOLES)


def forearm_t(c, s):
    el, wr = side(J["elbow"], s), side(J["wrist"], s)
    ab = wr - el
    return (c - el).dot(ab) / ab.length_squared


me = body.data
ca = me.color_attributes.new("base", "FLOAT_COLOR", "CORNER")
uvp = me.uv_layers.new(name="param")
for p in me.polygons:
    ws = {}
    for vi in p.vertices:
        for k, w in BW[vi].items(): ws[k] = ws.get(k, 0) + w
    d = max(ws, key=ws.get); c = p.center
    if "Finger" in d or d.endswith("Hand"):
        m, reg = "Pelo", "mao"
    elif d.endswith("LowerArm") and forearm_t(c, 1 if c.x > 0 else -1) > SG.SLEEVE_END - 0.06:
        m, reg = "Pelo", "mao"            # v3: the long bony forearm shows below the torn sleeve
    elif d.endswith("UpperArm") or d.endswith("LowerArm"):
        m, reg = "Casaco", "veludo"
    elif d in ("UpperTorso", "LowerTorso"):
        m, reg = ("Pelo", "costela") if c.z <= 10.1 else ("Pelo", "pele")   # ribs/spine show through the holes
    else:
        m, reg = "Pelo", "pele"
    p.material_index = MI[m]
    for li in p.loop_indices:
        ca.data[li].color = (REG[reg] / 16, 0.0, rng.random(), 1.0)

# ------------------------------------------------------------------ attached pieces ----------------------------------
g = SG.GeoW()
TORSO = [i for i, d in enumerate(dom) if d in ("UpperTorso", "LowerTorso") or d.endswith("UpperArm")]
kdt = kdtree.KDTree(len(TORSO))
for i in TORSO: kdt.insert(me.vertices[i].co, i)
kdt.balance()
BELT_RX, BELT_RY = 0.49, 0.40
collar_pts, lapels = SG.coat_upper(g, rng)
SG.COAT_HOLES_KEEP = list(SG.COAT_HOLES)
cuffs = [SG.sleeve(g, s_, nm, rng) for s_, nm in ((1, "Right"), (-1, "Left"))]
skirt_edges, skirt_hem, holes = SG.skirt(g, rng, 7.30, 0.46, 0.38)
SG.tatters(g, rng, skirt_hem)
SG.belt(g, 7.42, BELT_RX, BELT_RY, rng)
boot_tops = []
for s in (1, -1):
    boot_tops += SG.boot(g, s, rng)
hat_path = SG.hat(g, rng)
SG.mask(g, "costurada", rng)
SG.eyes(g)


def tri_samples(pred, n):
    me.calc_loop_triangles()
    cand = []
    for t in me.loop_triangles:
        P = [me.vertices[i].co for i in t.vertices]
        c = (P[0] + P[1] + P[2]) / 3
        dd = {}
        for i in t.vertices:
            for k, w in BW[i].items(): dd[k] = dd.get(k, 0) + w
        if pred(c, max(dd, key=dd.get), t.normal): cand.append((t.area, P, t.normal.copy()))
    tot = sum(a for a, *_ in cand); out = []
    for _ in range(n):
        r = rng.random() * tot; acc = 0
        for a, P, nn in cand:
            acc += a
            if acc >= r: break
        u, v = rng.random(), rng.random()
        if u + v > 1: u, v = 1 - u, 1 - v
        out.append((P[0] + (P[1] - P[0]) * u + (P[2] - P[0]) * v, nn))
    return out


DOWN = V(0, 0, -1)
GE = lambda: rng.choice(("geada", "geada2")); CZ = lambda: rng.choice(("cinza", "cinza2"))
# legs: shaggy black locks with frost tips (seen in the coat's front split and under the hem)
for p, nrm in tri_samples(lambda c, d, n: ("Leg" in d) and SG.BOOT_TOP - 0.1 < c.z < 6.2, 64):
    g.spec = ("copy", p.copy())
    SG.clump(g, p, nrm, DOWN + nrm * 0.15, rng.uniform(0.3, 0.5), rng.uniform(0.10, 0.17), "tufo", "Pelo", GE(), rng,
             droop=0.75, out=0.35, twist=rng.uniform(-0.8, 0.8))
# chest fur in the coat opening
for p, nrm in tri_samples(lambda c, d, n: d in ("UpperTorso", "LowerTorso") and opening(c) and 7.5 < c.z < 8.6, 6):
    g.spec = ("copy", p.copy())
    SG.clump(g, p, nrm, DOWN, rng.uniform(0.24, 0.34), rng.uniform(0.13, 0.18), "tufo", "Pelo", "geada2", rng, droop=0.55, out=0.45)
# long dark hair: behind the head + wisps framing the mask, falling over the collar
HZ, HY = SG.DZ_HEAD.z, SG.DZ_HEAD.y
for p, nrm in tri_samples(lambda c, d, n: d == "Head" and c.z > 6.95 + HZ and c.y < 0.80 + HY, 30):
    g.spec = ("copy", p.copy())
    SG.clump(g, p, nrm, DOWN + V(0, -0.15, 0) + V(p.x, 0, 0) * 0.4, rng.uniform(1.0, 1.6), rng.uniform(0.09, 0.14), "cabelo", "Pelo",
             "cabelo", rng, droop=0.95, out=0.25, segs=3, twist=rng.uniform(-0.6, 0.6))
# long wet stringy hair hanging from under the hat: framing the mask and falling OVER it (v3)
for k in range(24):
    s_ = 1 if k % 2 else -1
    z = rng.uniform(7.15, 7.6) + HZ
    p = V(s_ * rng.uniform(0.34, 0.46), rng.uniform(0.74, 1.0) + HY, z)
    g.spec = ("fix", {"Head": 1.0})
    SG.clump(g, p, V(s_, 0.2, 0.2), DOWN + V(s_ * 0.08, 0.06, 0), rng.uniform(0.9, 1.5), rng.uniform(0.07, 0.12), "cabelo", "Pelo",
             "cabelo", rng, droop=0.95, out=0.2, segs=3, embed=0.0, twist=rng.uniform(-0.6, 0.6))
mo = SG.MASK_O
for k in range(7):
    x = (1 if k % 2 else -1) * rng.uniform(0.2, 0.36)
    p = V(x, mo.y + SG.m_depth(x, 0.3) + 0.03, mo.z + 0.40 + rng.uniform(-0.02, 0.05))
    g.spec = ("fix", {"Head": 1.0})
    SG.clump(g, p, V(0, 1, 0.3), DOWN + V(0, 0.12, 0), rng.uniform(0.45, 0.95), rng.uniform(0.05, 0.09), "cabelo", "Pelo",
             "cabelo", rng, droop=0.95, out=0.15, segs=3, embed=0.0, twist=rng.uniform(-0.4, 0.4))
# backs of the hands / wrists
for p, nrm in tri_samples(lambda c, d, n: d.endswith("Hand") and n.dot(V(c.x, 0, 0).normalized()) > -0.2, 8):
    g.spec = ("copy", p.copy())
    hand_dir = (side(J["knuck"], 1 if p.x > 0 else -1) - side(J["wrist"], 1 if p.x > 0 else -1)).normalized()
    SG.clump(g, p, nrm, hand_dir, rng.uniform(0.14, 0.2), rng.uniform(0.08, 0.11), "tufo", "Pelo", "geada", rng, droop=0.5, out=0.4)
# claws: long curved talons from the fingertips, weighted to the last finger bone
for s, nm in ((1, "Right"), (-1, "Left")):
    for i, (pts, claw, palm) in enumerate(SG.finger_chains(s)):
        g.spec = ("fix", {f"{nm}Finger{i + 1}_3": 1.0})
        rings = []
        for k, c in enumerate(claw):
            a = (claw[min(k + 1, len(claw) - 1)] - claw[max(k - 1, 0)]).normalized()
            r = 0.027 * (1 - k / (len(claw) - 1)) ** 0.9 + 0.002
            rings.append(SG.ring_frame(c, a, r, 6, ref=palm))
        tipv = claw[-1] + (claw[-1] - claw[-2]).normalized() * 0.09
        R = SG.loft_rings(g, rings, lambda ii, jj: SG.col("garra", ii / (len(claw) - 1), 0.5), MI["Pelo"],
                          ref_pts=[claw[k].lerp(claw[k + 1], 0.5) for k in range(len(claw) - 1)], cap0=False)
        ti = g.vert(tipv, SG.col("garra", 1.0, 0.5)); g.ref = (claw[-1], 1)
        for jj in range(6): g.face((R[-1][jj], ti, R[-1][(jj + 1) % 6]), mat=MI["Pelo"])
        g.ref = None
# thick fur ruff on the coat's collar rows (dense) + down the lapels
cen_c = V(0, 0.70, 10.0)
for row, (rr, nmax) in enumerate(((0, 30), (1, 26))):
    ring = collar_pts[rr * 26:(rr + 1) * 26]
    for k in range(nmax):
        f = k / nmax * 25; j = int(f); p = ring[j].lerp(ring[min(j + 1, 25)], f - j)
        outw = (p - cen_c); outw.z = 0; outw = (outw.normalized() + V(0, 0, 0.7 - row * 0.4)).normalized()
        g.spec = ("torso", p.copy())
        SG.clump(g, p, outw, DOWN, rng.uniform(0.38, 0.58), rng.uniform(0.18, 0.28), "gola", "Casaco", CZ(), rng,
                 droop=0.6, out=0.55, embed=0.0, twist=rng.uniform(-0.9, 0.9))
for (pl, pr) in lapels[:-2]:
    for p in (pl, pr):
        sgn = 1 if p.x > 0 else -1
        g.spec = ("torso", p.copy())
        SG.clump(g, p, V(-sgn * 0.5, 1, 0.2), DOWN, rng.uniform(0.32, 0.44), rng.uniform(0.24, 0.3), "gola", "Casaco", CZ(), rng,
                 droop=0.5, out=0.7, embed=0.0, twist=rng.uniform(-0.6, 0.6))
# thick fur cuffs on the bell sleeves
for (c, a, r), nm in zip(cuffs, ("Right", "Left")):
    for row in range(1):
        for k in range(12):
            t = 2 * math.pi * (k + 0.5 * row) / 14
            ref = V(0, 1, 0); u = a.cross(ref).normalized(); w2 = a.cross(u)
            d = u * math.cos(t) + w2 * math.sin(t)
            p = c - a * (0.05 + 0.1 * row) + d * (r - 0.01)
            g.spec = ("arm", nm, 1.92)
            SG.clump(g, p, (d + a * 0.6).normalized(), a + DOWN * 0.3, rng.uniform(0.3, 0.4), rng.uniform(0.22, 0.28), "gola", "Casaco",
                     CZ(), rng, droop=0.45, out=0.75, embed=0.0, twist=rng.uniform(-0.6, 0.6))
# boot cuffs
for c in boot_tops:
    for k in range(10):
        t = 2 * math.pi * k / 10
        d = V(math.cos(t), math.sin(t), 0)
        p = c + d * 0.2 + V(0, 0, 0.02 + rng.uniform(-0.03, 0.03))
        g.spec = ("copy", p.copy())
        SG.clump(g, p, d + V(0, 0, 0.4), DOWN + d * 0.3, rng.uniform(0.24, 0.34), rng.uniform(0.2, 0.26), "gola", "Casaco", CZ(), rng,
                 droop=0.5, out=0.75, embed=0.0, twist=rng.uniform(-0.6, 0.6))
# lapel fur down the skirt's front edges + ragged tufts along the hem
for k, (p, (th, z, burnt, u)) in enumerate(skirt_edges):
    if z < SG.ZHEM + 0.3: continue
    g.spec = ("skirt", th, z)
    sgn = 1 if p.x > 0 else -1
    SG.clump(g, p, (SG.skirt_normal(th) + V(-sgn * 0.6, 0.5, 0)).normalized(), DOWN, rng.uniform(0.32, 0.44), rng.uniform(0.24, 0.3),
             "gola", "Casaco", CZ(), rng, droop=0.5, out=0.7, embed=0.0, twist=rng.uniform(-0.6, 0.6))
for p, (th, z, burnt, u) in skirt_hem[::3]:
    g.spec = ("skirt", th, z)
    SG.clump(g, p + V(0, 0, 0.08), SG.skirt_normal(th), DOWN, rng.uniform(0.18, 0.26), rng.uniform(0.1, 0.14), "gola", "Casaco",
             "cinza2", rng, droop=0.7, out=0.4, embed=0.0)

pieces = g.obj("Pecas", mats)
print("pieces built", len(g.v), "verts")


# ------------------------------------------------------------------ piece weights ------------------------------------
def skirt_w(th, z):
    ch = sorted(SG.COAT.items(), key=lambda kv: kv[1])
    ang = [a for _, a in ch]
    if th <= ang[0]: aw = {ch[0][0]: 1.0}
    elif th >= ang[-1]: aw = {ch[-1][0]: 1.0}
    else:
        for k in range(len(ang) - 1):
            if ang[k] <= th <= ang[k + 1]:
                f = (th - ang[k]) / (ang[k + 1] - ang[k]); f = f * f * (3 - 2 * f)
                aw = {ch[k][0]: 1 - f, ch[k + 1][0]: f}; break
    a = sstep(6.75, 7.2, z); b = 1 - sstep(4.9, 5.5, z)
    w = {"LowerTorso": a} if a > 0 else {}
    for n, f in aw.items():
        if (1 - a) * (1 - b) > 0: w[n + "1"] = w.get(n + "1", 0) + (1 - a) * (1 - b) * f
        if (1 - a) * b > 0: w[n + "2"] = w.get(n + "2", 0) + (1 - a) * b * f
    return w


def hat_w(s):
    h1 = sstep(0.18, 0.38, s); h2 = sstep(0.55, 0.75, s)
    return {"Head": 1 - h1, "HatTip1": h1 * (1 - h2), "HatTip2": h1 * h2}


for n in BONES: pieces.vertex_groups.new(name=n)
for vi, (spec, v) in enumerate(zip(g.ws, pieces.data.vertices)):
    k = spec[0]
    if k == "fix": w = spec[1]
    elif k == "copy": w = BW[near(spec[1] if spec[1] is not None else v.co)]
    elif k == "skirt": w = skirt_w(spec[1], spec[2])
    elif k == "hat": w = hat_w(spec[1])
    elif k == "torso": w = BW[kdt.find(spec[1])[1]]
    elif k == "arm":
        nm, sp = spec[1], spec[2]
        f0 = sstep(0.0, 0.14, sp); f1 = sstep(0.9, 1.1, sp)
        w = {"UpperTorso": 1 - f0, nm + "UpperArm": f0 * (1 - f1), nm + "LowerArm": f0 * f1}
    for n, x in w.items():
        if x > 1e-4: pieces.vertex_groups[n].add([vi], x, "REPLACE")

# delete body faces hidden inside the boots, then join everything into ONE skinned mesh
bm = bmesh.new(); bm.from_mesh(me)
bm.verts.ensure_lookup_table()
def _dom(f):
    acc = {}
    for v in f.verts:
        for k, w in BW[v.index].items(): acc[k] = acc.get(k, 0) + w
    return max(acc, key=acc.get)
kill = []
for f in bm.faces:
    c = f.calc_center_median(); d = _dom(f)
    if all(v.co.z < SG.BOOT_TOP - 0.12 for v in f.verts) and abs(c.x) > 0.12: kill.append(f)   # inside the boots
    elif d.endswith("UpperArm"): kill.append(f)                                          # inside the sleeves
    elif d.endswith("LowerArm") and forearm_t(c, 1 if c.x > 0 else -1) < SG.SLEEVE_END - 0.1: kill.append(f)
    elif d in ("UpperTorso", "LowerTorso") and c.z < 10.0 and not opening(c) and not under_hole(c): kill.append(f)
bmesh.ops.delete(bm, geom=kill, context="FACES"); bm.to_mesh(me); bm.free()
pieces.parent = rig
bpy.ops.object.select_all(action="DESELECT"); pieces.select_set(True); body.select_set(True)
bpy.context.view_layer.objects.active = body; bpy.ops.object.join()
corpo = body; corpo.name = corpo.data.name = "Sombra"
bm = bmesh.new(); bm.from_mesh(corpo.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(corpo.data); bm.free()
# <= 4 influences, normalised
VG = {vg.index: vg.name for vg in corpo.vertex_groups}
inf_max = 0
for v in corpo.data.vertices:
    gs = sorted(((g_.weight, g_.group) for g_ in v.groups if g_.weight > 1e-4), reverse=True)
    keep, drop = gs[:4], gs[4:]
    tot = sum(w for w, _ in keep) or 1.0
    for w, gi in drop: corpo.vertex_groups[VG[gi]].remove([v.index])
    for w, gi in keep: corpo.vertex_groups[VG[gi]].add([v.index], w / tot, "REPLACE")
    for g_ in v.groups:
        if g_.weight <= 1e-4: corpo.vertex_groups[VG[g_.group]].remove([v.index])
    inf_max = max(inf_max, len(keep))
for vg in list(corpo.vertex_groups):   # no empty groups
    pass
TRIS = tris(corpo)
print("SOMBRA tris", TRIS, "verts", len(corpo.data.vertices), "max influences", inf_max)

# masks (separate rigid meshes, mask-frame origin) -------------------------------------------------------------------
MASKS = {}
for var in ("costurada", "rasgando", "mandibula", "quebrada"):
    gm = SG.GeoW(); SG.mask(gm, var, random.Random(99))
    o = gm.obj("Mascara_" + var, [mats[MI["Mascara"]]])
    for p in o.data.polygons: p.material_index = 0
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(o.data); bm.free()
    MASKS[var] = o
    print("MASK", var, "tris", tris(o))

state = {"tris": TRIS, "inf_max": inf_max, "holes": [list(h) for h in holes], "belt": [BELT_RX, BELT_RY]}
json.dump(state, open(os.path.join(OUT, "_sombra_estado.json"), "w"))
if SEM_BAKE:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(FONTE, "sombra_forma.blend"), compress=True)
    print("saved shape-only blend"); sys.exit(0)

import sombra_tex
sombra_tex.run(corpo, MASKS, rig, S, TEX, OUT, FONTE, state)
