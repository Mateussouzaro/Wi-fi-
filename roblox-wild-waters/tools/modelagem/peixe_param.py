"""peixe_param.py — parametric fish (common carp first) with a bone chain + skin weights (Blender 4.0 headless).

Usage: blender -b --python peixe_param.py -- <nome> <out_dir> <evid_prefix> [--rapido] [--sem-render] [--sem-nado]
Out: <nome>.glb + <nome>.fbx (skinned mesh 'Fish' under armature 'FishRig'), texturas/<nome>_cor.png (RGBA, alpha =
fin membrane) + <nome>_normal.png (OpenGL tangent space), <nome>_info.json, ../../assets/fonte/peixe_<nome>.blend.
Rig: Root (origin, no skin influence) -> Head (pivot at the gill line, points to the snout) -> Spine1..Spine4 -> Tail.
At most 2 influences per vertex. Swim = procedural Bone.Transform yaw wave (src/ReplicatedStorage/Shared/NadoPeixe.luau
uses the same numbers, peixes.json "nado"); the preview renders that wave over 2 s (48 frames).
Front = +Y (Roblox -Z), up = +Z, origin = body centre, 1 unit = 1 stud.
"""
import sys, os, json, math, subprocess, bpy
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from wild_comum import *  # noqa

argv = sys.argv[sys.argv.index("--") + 1:]
NOME, OUT, EVID = argv[0], argv[1], argv[2]
RAPIDO, SEM_RENDER, SEM_NADO = "--rapido" in argv, "--sem-render" in argv, "--sem-nado" in argv
P = json.load(open(os.path.join(HERE, "peixes.json")))[NOME]
K = {k: lin(v) for k, v in P["cores"].items()}
LB = P["CT"] / (1 + P["cauda"])                  # body length (snout -> caudal base)
YS = LB * (1 + P["cauda"]) / 2                 # snout y: whole fish (with the caudal fin) centred on the origin
sc = reset()

def curve(keys, t):
    if t <= keys[0][0]: return keys[0][1]
    if t >= keys[-1][0]: return keys[-1][1]
    i = max(j for j in range(len(keys) - 1) if keys[j][0] <= t)
    (t0, v0), (t1, v1) = keys[i], keys[i + 1]
    m0 = (v1 - keys[i - 1][1]) / (t1 - keys[i - 1][0]) if i > 0 else (v1 - v0) / (t1 - t0)
    m1 = (keys[i + 2][1] - v0) / (keys[i + 2][0] - t0) if i + 2 < len(keys) else (v1 - v0) / (t1 - t0)
    h = t1 - t0; s = (t - t0) / h; s2, s3 = s * s, s * s * s
    return (2*s3 - 3*s2 + 1)*v0 + (s3 - 2*s2 + s)*h*m0 + (-2*s3 + 3*s2)*v1 + (s3 - s2)*h*m1

def Y(t): return YS - t * LB
def top(t): return curve(P["topo"], t) * LB
def bot(t): return curve(P["base"], t) * LB
def wid(t): return curve(P["largura"], t) * LB
TG = P["opercula_t"]
def gill(t):  # operculum lip: slightly proud just ahead of the gill line, then steps in
    return 1 + 0.014 * math.exp(-((t - TG + 0.012) / 0.014) ** 2) - 0.004 * math.exp(-((t - TG - 0.01) / 0.01) ** 2)

M = 20
def surf(t, a, k=1.0):
    mid, hz = (top(t) + bot(t)) / 2, (top(t) - bot(t)) / 2
    ca, sa = math.cos(a), math.sin(a)
    x = wid(t) * sa * (1 - 0.3 * max(ca, 0) ** 2) * (1 + 0.06 * max(-ca, 0))
    return Vector((x * k * gill(t), Y(t), mid + hz * ca * k * (1 + 0.5 * (gill(t) - 1))))

def ring(t, k=1.0): return [surf(t, 2 * math.pi * j / M, k) for j in range(M)]

FIN, EYE, CAV, BARB, BODY = 1.0, 0.5, 0.25, 0.75, 0.0
g = Geo()
# mouth cavity -> lips -> body
TS = [0.004, 0.012, 0.03, 0.06, 0.09, 0.12, 0.16, 0.2, TG - 0.02, TG - 0.008, TG + 0.004, TG + 0.016, 0.31, 0.35,
      0.4, 0.45, 0.5, 0.55, 0.6, 0.65, 0.7, 0.75, 0.8, 0.85, 0.89, 0.93, 0.97, 1.0]
mz = (top(0) + bot(0)) / 2
cav = [Vector((0.6 * (p.x), Y(0) - 0.035 * LB, mz + 0.6 * (p.z - mz))) for p in ring(0.0, 0.55)]
lip = [Vector((p.x * 1.15, Y(0) + 0.004 * LB, mz + (p.z - mz) * 1.15)) for p in ring(0.0)]
g.loft([cav, lip], (*K["boca"][:3], CAV), cap0=True)
g.loft([lip] + [ring(t) for t in TS], (1, 1, 1, BODY), cap1=True)

# eyes (outward-facing domes around +/-X), carp eye ~ 4% of body length
TE, RE = P["olho_t"], P["olho_r"] * LB
AE = 0.95
for sgn in (1, -1):
    s0 = surf(TE, AE); c = Vector((sgn * abs(s0.x) - sgn * 0.45 * RE, s0.y, s0.z))
    rings_e = []
    for k in range(1, 6):
        ph = math.radians(22 * k)
        rings_e.append([c + Vector((sgn * RE * math.cos(ph), RE * math.sin(ph) * math.cos(2 * math.pi * j / 12),
                                    RE * math.sin(ph) * math.sin(2 * math.pi * j / 12))) for j in range(12)])
    pole = g.vert(c + Vector((sgn * RE, 0, 0)), (0, 0, 0, EYE))
    R = g.loft(rings_e, (0, 0, 0, EYE), cap1=True)
    for j in range(12): g.face((pole, R[0][j], R[0][(j + 1) % 12]))
EYE_C = (abs(surf(TE, AE).x) - 0.45 * RE, surf(TE, AE).y, surf(TE, AE).z)

# barbels: long pair at the mouth corners, short pair on the upper lip
for sgn in (1, -1):
    for t0, a0, ln, rr in ((0.012, 1.9, 0.07, 0.006), (0.006, 1.1, 0.035, 0.004)):
        b0 = Vector((sgn * abs(surf(t0, a0).x), surf(t0, a0).y, surf(t0, a0).z))
        d = Vector((sgn * 0.35, -0.6, -0.75)).normalized() * ln * LB
        g.tube([b0 - d * 0.2, b0 + d * 0.35, b0 + d * 0.7 + Vector((0, -0.01 * LB, 0)), b0 + d], [rr * LB, rr * LB * 0.8, rr * LB * 0.55, rr * LB * 0.25], 5, (*K["barbilhao"][:3], BARB))

# fins: point grids (rows = base -> edge, cols along the base), thin closed sheets
def fin(base_pts, edge_pts, rows, tint, thick=0.004, cup=Vector()):
    G = []
    for i in range(rows):
        q = i / (rows - 1)
        G.append([b.lerp(e, q) + cup * math.sin(math.pi * q) for b, e in zip(base_pts, edge_pts)])
    nrm = (edge_pts[len(edge_pts) // 2] - base_pts[len(base_pts) // 2]).cross(base_pts[-1] - base_pts[0]).normalized()
    g.sheet(G, lambda i, j: nrm * thick * LB * (1 - 0.6 * i / (rows - 1)), (*tint[:3], FIN))

def lerp_keys(keys, s): return curve(keys, s)
# dorsal: long base t 0.42 -> 0.8, tall serrated spine at the front
n = 11; bs, es = [], []
for j in range(n):
    s = j / (n - 1); t = 0.42 + 0.38 * s
    h = lerp_keys([[0, 0.05], [0.07, 0.15], [0.2, 0.1], [0.4, 0.065], [0.7, 0.05], [1, 0.035]], s) * LB
    b = Vector((0, Y(t), top(t) - 0.006 * LB)); bs.append(b); es.append(b + Vector((0, -0.5 * h - 0.015 * LB, h)))
fin(bs, es, 4, K["nadadeira"])
# caudal: forked, slightly rounded lobes
n = 11; bs, es = [], []
LC, HC = P["cauda"] * LB, 0.21 * LB
for j in range(n):
    s = j / (n - 1); tb = 0.975
    zb_ = bot(tb) + (top(tb) - bot(tb)) * (1 - s)
    bs.append(Vector((0, Y(tb), zb_ * 0.9)))
    reach = LC * (0.52 + 0.48 * abs(2 * s - 1) ** 1.3) * (0.93 if s > 0.5 else 1.0)
    es.append(Vector((0, Y(tb) - reach, (0.5 - s) * 2 * HC * (0.92 + 0.08 * math.cos(math.pi * s)))))
fin(bs, es, 5, K["nadadeira_baixa"].__class__((a * 0.5 + b * 0.5 for a, b in zip(K["nadadeira"], K["nadadeira_baixa"]))))
# anal: short, tall front
n = 6; bs, es = [], []
for j in range(n):
    s = j / (n - 1); t = 0.76 + 0.1 * s; h = (0.1 - 0.065 * s) * LB
    b = Vector((0, Y(t), bot(t) + 0.006 * LB)); bs.append(b); es.append(b + Vector((0, -0.55 * h, -h)))
fin(bs, es, 4, K["nadadeira_baixa"])
# paired fins
for sgn in (1, -1):
    n = 5; bs, es = [], []
    for j in range(n):          # pelvic (belly, t ~ 0.5)
        s = j / (n - 1); t = 0.48 + 0.06 * s; h = (0.11 - 0.06 * s) * LB
        b = surf(t, math.pi - 0.42); b.x = sgn * abs(b.x) * 0.9; b.z += 0.004 * LB
        bs.append(b); es.append(b + Vector((sgn * 0.35 * h, -0.75 * h, -0.55 * h)))
    fin(bs, es, 4, K["nadadeira_baixa"], cup=Vector((sgn * 0.01 * LB, 0, 0)))
    n = 6; bs, es = [], []
    for j in range(n):          # pectoral (low behind the gill)
        s = j / (n - 1); t = TG + 0.015 + 0.04 * s; h = (0.15 - 0.08 * s) * LB
        b = surf(t, math.pi - 0.75); b.x = sgn * abs(b.x) * 0.96
        bs.append(b); es.append(b + Vector((sgn * 0.42 * h, -0.8 * h, -0.42 * h)))
    fin(bs, es, 4, K["nadadeira"], cup=Vector((0, 0, -0.008 * LB)))

fish = g.obj("Fish", [bpy.data.materials.new("tmp_fish")], 40)
smart_uv(fish, 0.004, 66, fill=True)

# ------------------------------------------------------------------ texture graphs ----------------------------------
NU, NV = P["escamas"]
def common(T):
    x, y, z = T.pos(); u, v = T.uv("param"); base, fl = T.attr()
    t = (YS - y) / LB
    is_fin = fl.ss(0.85, 0.95); is_eye = fl.ss(0.4, 0.45) * fl.ss(0.6, 0.55)
    is_cav = fl.ss(0.15, 0.2) * fl.ss(0.35, 0.3); is_barb = fl.ss(0.65, 0.7) * fl.ss(0.85, 0.8)
    body = 1.0 - is_fin.max(is_eye).max(is_cav).max(is_barb)
    return x, y, z, u, v, base, fl, t, is_fin, is_eye, is_cav, is_barb, body

def scales(T, t, v):
    row = (v * NV).floor(); par = row - 2.0 * (row / 2.0).floor()
    fu = (t * NU + par * 0.5).fract(); fv = (v * NV).fract()
    eA = fu * fu + ((fv - 0.5) / 0.74) ** 2.0
    def side(av):
        e = (fu - 0.5) ** 2.0 + ((fv - av) / 0.74) ** 2.0
        inside = e.lt(1.0) * fu.gt(0.5)
        return e * inside + (1.0 - inside) * 9.0
    ebc = side(0.0).min(side(1.0)); m = ebc.lt(1.0)
    e = (eA * (1.0 - m) + ebc * m).min(1.0)
    return e, fu

def rays(T, u, v, nr=14.0):
    rd = ((v * nr).fract() - 0.5).abs()
    return rd.ss(0.16, 0.05), rd, u

def g_color(T):
    x, y, z, u, v, base, fl, t, is_fin, is_eye, is_cav, is_barb, body = common(T)
    cv = (v * 6.2831853).cos()                                  # +1 dorsal ridge, -1 belly
    dors = cv.ss(0.1, 0.95); belly = (-cv).ss(0.25, 0.85)
    col = T.mix(dors, K["flanco"], K["dorso"]); col = T.mix(belly, col, K["ventre"])
    col = T.mul(col, T.noise(T.vec(x * 3, y, z * 3), 5, 5) * 0.3 + 0.85)
    e, fu = scales(T, t, v)
    sc_on = t.ss(TG + 0.012, TG + 0.04) * belly.ss(0.95, 0.6)
    rim = e.ss(0.5, 0.97) * sc_on
    sc_col = T.mul(col, (1.0 - e) * 0.5 + 0.92)
    col = T.mix(sc_on, col, sc_col)
    col = T.mix(rim * (0.7 + dors * 0.25), col, K["borda_escama"])
    ll = ((v - 0.25).abs().ss(0.012, 0.004) + (v - 0.75).abs().ss(0.012, 0.004)) * (fu - 0.55).abs().ss(0.16, 0.05) * sc_on
    col = T.mul(col, 1.0 - ll * 0.45)
    head = (t - 0.024 * (v * 6.2831853).sin() ** 2.0).ss(TG + 0.01, TG - 0.03)
    hcol = T.mix(dors * 0.75, K["cabeca"], K["dorso"]); hcol = T.mix(belly, hcol, K["ventre"])
    cheek = (v - 0.25).abs().min((v - 0.75).abs()).ss(0.12, 0.02) * 0.35
    hcol = T.mix(cheek, hcol, (0.55, 0.38, 0.13, 1))
    hcol = T.mul(hcol, T.noise(T.vec(x * 4, y * 4, z * 4), 8, 6) * 0.25 + 0.88)
    col = T.mix(head, col, hcol)
    gl = (t - TG + 0.012 - 0.024 * (v * 6.2831853).sin() ** 2.0).abs()
    col = T.mul(col, 1.0 - gl.ss(0.005, 0.0) * 0.6 * belly.ss(0.95, 0.7))
    col = T.mix(t.ss(0.02, 0.0) * body * 0.6, col, K["labio"])
    # fins: dark rays over translucent membrane, warmer toward the tips
    ray, rd, q = rays(T, u, v)
    fcol = T.mul(base, 1.25 + q * 0.3); fcol = T.mix(ray * 0.45, fcol, T.mul(base, 0.7))
    col = T.mix(is_fin, col, fcol)
    # eye: black pupil, golden iris with radial streaks, dark rim
    d = (((y - EYE_C[1]) ** 2.0) + ((z - EYE_C[2]) ** 2.0)).sqrt() / RE
    iris = T.mul(K["iris"], T.noise(T.vec(x * 40, y * 40, z * 40), 3, 3) * 0.5 + 0.7)
    ecol = T.mix(d.ss(0.4, 0.46), (0.005, 0.005, 0.006, 1), iris)
    ecol = T.mix(d.ss(0.8, 0.95), ecol, (0.05, 0.04, 0.02, 1))
    col = T.mix(is_eye, col, ecol)
    col = T.mix(is_cav, col, K["boca"]); col = T.mix(is_barb, col, K["barbilhao"])
    return T.mul(col, T.ao(0.15, 16, True) * 0.35 + 0.65)

def g_alpha(T):
    x, y, z, u, v, base, fl, t, is_fin, *_ = common(T)
    ray, rd, q = rays(T, u, v)
    thr = 0.97 - 0.045 * (rd * 2.0) ** 2.0
    a = (0.84 + 0.16 * ray) * q.ss(thr + 0.015, thr - 0.015) * (1.0 - q.ss(0.0, 0.25) * 0.0)
    a = a.max(q.ss(0.3, 0.0))                              # opaque near the fin base
    a = a * is_fin + (1.0 - is_fin)
    return T.vec(a, a, a)

def g_height(T):
    x, y, z, u, v, base, fl, t, is_fin, is_eye, is_cav, is_barb, body = common(T)
    e, fu = scales(T, t, v)
    cv = (v * 6.2831853).cos(); belly = (-cv).ss(0.25, 0.85)
    h = e ** 1.5 * t.ss(TG + 0.012, TG + 0.04) * belly.ss(0.95, 0.6) * body
    gl = (t - TG + 0.012 - 0.024 * (v * 6.2831853).sin() ** 2.0)
    h = h + gl.ss(-0.02, 0.0) * gl.ss(0.004, 0.0) * 1.5 * body
    ray, rd, q = rays(T, u, v)
    return h + ray * is_fin * 0.8

TEXDIR = os.path.join(OUT, "texturas"); os.makedirs(TEXDIR, exist_ok=True)
S = 1024
cimg = bake_emit(fish, g_color, S, f"{NOME}_cor", samples=8, alpha=True)
aimg = bake_emit(fish, g_alpha, S, f"{NOME}_alpha", samples=1)
import numpy as np
px = np.array(cimg.pixels[:]).reshape(-1, 4); px[:, 3] = np.array(aimg.pixels[:]).reshape(-1, 4)[:, 0]
cimg.pixels[:] = px.ravel(); save_png(cimg, os.path.join(TEXDIR, f"{NOME}_cor.png"))
nimg = bake_normal(fish, g_height, S, f"{NOME}_normal", strength=0.6, dist=0.004)
save_png(nimg, os.path.join(TEXDIR, f"{NOME}_normal.png"))
bpy.data.images.remove(aimg)
fish.data.materials.clear(); fish.data.materials.append(final_mat("M_" + NOME, cimg, 0.38, 0.0, nimg, alpha=True, spec=0.6))
fish.data.uv_layers.remove(fish.data.uv_layers["param"])
for a in [a for a in fish.data.color_attributes]: fish.data.color_attributes.remove(a)

# ------------------------------------------------------------------ rig + weights ----------------------------------
arm = bpy.data.armatures.new("FishRig"); rig = bpy.data.objects.new("FishRig", arm); sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode="EDIT")
def mid(t): tt = min(t, 1.0); return (top(tt) + bot(tt)) / 2
root = arm.edit_bones.new("Root"); root.head = (0, 0, 0); root.tail = (0, 0.12 * LB, 0)
prev = root; EB = {}
for name, t0, t1 in P["ossos"]:
    b = arm.edit_bones.new(name)
    if name == "Head":
        b.head = (0, Y(t1), mid(t1)); b.tail = (0, Y(0.02), mid(0.02)); b.parent = root
    else:
        b.head = (0, Y(t0), mid(t0)); b.tail = (0, Y(t1), mid(min(t1, 1.0)))
        b.parent = EB.get(prev_name, root) if name != "Spine1" else EB["Head"]
    b.roll = 0; EB[name] = b; prev_name = name
bpy.ops.object.mode_set(mode="OBJECT")
SPANS = P["ossos"]; BL = 0.045
for name, *_ in SPANS: fish.vertex_groups.new(name=name)
def sstep(a, b, x):
    s = min(max((x - a) / (b - a), 0.0), 1.0); return s * s * (3 - 2 * s)
inf_max = 0
for v in fish.data.vertices:
    t = (YS - v.co.y) / LB; ws = []
    for k, (name, t0, t1) in enumerate(SPANS):
        w_in = 1.0 if k == 0 else sstep(t0 - BL, t0 + BL, t)
        w_out = 1.0 if k == len(SPANS) - 1 else 1.0 - sstep(t1 - BL, t1 + BL, t)
        w = w_in * w_out
        if w > 1e-4: ws.append((name, w))
    tot = sum(w for _, w in ws); inf_max = max(inf_max, len(ws))
    for name, w in ws: fish.vertex_groups[name].add([v.index], w / tot, "REPLACE")
fish.parent = rig; mod = fish.modifiers.new("Armature", "ARMATURE"); mod.object = rig

info = {"nome": P["nome"], "tris": tris(fish), "textura_cor": [S, S, "RGBA (alpha = membrana)"], "textura_normal": [S, S, "OpenGL tangente"],
        "ossos": ["Root"] + [b[0] for b in SPANS], "influencias_max": inf_max, "comprimento_studs": P["CT"],
        "frente": "Blender +Y = Roblox -Z", "nado": P["nado"]}
pts = [v.co for v in fish.data.vertices]
info["dims_studs_xyz"] = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
print("INFO", json.dumps(info))
json.dump(info, open(os.path.join(OUT, f"{NOME}_info.json"), "w"), indent=1, ensure_ascii=False)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"{NOME}.glb"), export_format="GLB", export_yup=True, export_apply=False,
                          export_skins=True, export_animations=False, export_cameras=False, export_lights=False)
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, f"{NOME}.fbx"), path_mode="COPY", embed_textures=True,
                         apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", add_leaf_bones=False,
                         bake_anim=False, object_types={"ARMATURE", "MESH"})

# ------------------------------------------------------------------ swim wave (same formula as NadoPeixe.luau) -------
N = P["nado"]; FPS = 24; FR = 48
sc.render.fps = FPS; sc.frame_start, sc.frame_end = 1, FR
order = [b[0] for b in SPANS]
for f in range(1, FR + 1):
    tm = (f - 1) / FPS
    for k, name in enumerate(order):
        pb = rig.pose.bones[name]; pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0, 0, N["amp_rad"][name] * math.sin(2 * math.pi * N["freq_hz"] * tm - N["fase_rad"] * k))
        pb.keyframe_insert("rotation_euler", frame=f)
FONTE = os.path.normpath(os.path.join(HERE, "../../assets/fonte")); os.makedirs(FONTE, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(FONTE, f"peixe_{NOME}.blend"), compress=True)

# ------------------------------------------------------------------ previews -----------------------------------------
if not SEM_RENDER:
    w = bpy.data.worlds.new("Agua"); sc.world = w; w.use_nodes = True
    T = Tree(w.node_tree)
    grad = T.n("ShaderNodeSeparateXYZ"); w.node_tree.links.new(T.n("ShaderNodeTexCoord").outputs["Window"], grad.inputs[0])
    wy = Nd(T, grad.outputs[1])
    T.feed(T.mix(wy.ss(0.0, 1.0), (0.02, 0.07, 0.07, 1), (0.16, 0.32, 0.3, 1)), w.node_tree.nodes["Background"].inputs[0])
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
    sun.data.energy = 4.5; sun.data.angle = math.radians(6); sun.rotation_euler = (math.radians(25), math.radians(-15), 0)
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, -0.75)); fl = bpy.context.object
    fm = bpy.data.materials.new("Leito"); fm.use_nodes = True; TT = Tree(fm.node_tree); x, y, z = TT.pos()
    pb_ = fm.node_tree.nodes["Principled BSDF"]
    peb = TT.voronoi(TT.vec(x, y, z), 9.0).ss(0.12, 0.3)
    TT.feed(TT.mul(TT.mix(peb, (0.09, 0.08, 0.05, 1), (0.16, 0.14, 0.09, 1)), TT.noise(TT.vec(x, y, z), 2, 4) * 0.6 + 0.6), pb_.inputs["Base Color"])
    pb_.inputs["Roughness"].default_value = 0.9; fl.data.materials.append(fm)
    sc.frame_set(1)
    for pbn in order: rig.pose.bones[pbn].rotation_euler = (0, 0, 0)
    rig.animation_data_clear()
    cam, tgt = camera(50, (0, 0, 0))
    res, smp = ((640, 360), 32) if RAPIDO else ((1280, 720), 128)
    for tag, loc, tg in (("1-lado", (0.02, 0.0, 0.0), None), ("2-topo", (0.0, 0.0, 0.0), None), ("3-34", (2.4, 2.3, 0.75), (0, -0.1, 0))):
        if tag == "1-lado": cam.location = (3.4, -0.08, 0.05); tgt.location = (0, -0.08, 0.02)
        elif tag == "2-topo": cam.location = (0.35, -0.08, 3.6); tgt.location = (0, -0.08, 0)
        else: cam.location = loc; tgt.location = tg
        render(f"{EVID}-{tag}.png", res, smp)
    if not SEM_NADO:   # 2 s swim cycle, top view, deformation proof
        frames = os.path.join(os.path.dirname(EVID), "_nado"); os.makedirs(frames, exist_ok=True)
        cam.location = (0.25, -0.08, 3.4); tgt.location = (0, -0.08, 0)
        for f in range(1, FR + 1):
            tm = (f - 1) / FPS
            for k, name in enumerate(order):
                rig.pose.bones[name].rotation_euler = (0, 0, N["amp_rad"][name] * math.sin(2 * math.pi * N["freq_hz"] * tm - N["fase_rad"] * k))
            render(os.path.join(frames, f"f{f:03d}.png"), (480, 270), 10)
