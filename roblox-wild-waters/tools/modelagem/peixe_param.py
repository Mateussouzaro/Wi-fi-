"""peixe_param.py — parametric fish (common carp first) with a bone chain + skin weights (Blender 4.0 headless).

Usage: blender -b --factory-startup --python peixe_param.py -- <nome> <out_dir> <evid_prefix> [--rapido] [--sem-render] [--sem-nado]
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
M = 24
def surf(t, a, k=1.0):
    """One continuous body surface (no operculum cut: the gill cover lives in the normal + colour maps)."""
    mid, hz = (top(t) + bot(t)) / 2, (top(t) - bot(t)) / 2
    ca, sa = math.cos(a), math.sin(a)
    x = wid(t) * sa * (1 - 0.15 * max(ca, 0) ** 2) * (1 + 0.05 * max(-ca, 0))
    return Vector((x * k, Y(t), mid + hz * ca * k))

def ring(t, k=1.0): return [surf(t, 2 * math.pi * j / M, k) for j in range(M)]

FIN, EYE, CAV, BARB, BODY = 1.0, 0.5, 0.25, 0.75, 0.0
g = Geo()
# mouth cavity -> rolled fleshy lips -> body (slightly downturned: lip rings sit lower and tilt down)
TS = [0.006, 0.016, 0.03, 0.048, 0.07, 0.095, 0.125, 0.16, 0.2, 0.24, 0.28, 0.32, 0.36, 0.41, 0.46, 0.51, 0.56,
      0.61, 0.66, 0.71, 0.76, 0.81, 0.86, 0.9, 0.94, 0.97, 1.0]
mz = (top(0) + bot(0)) / 2
def lipring(dy, k, dz): return [Vector((p.x * k, Y(0) + dy * LB, mz + (p.z - mz) * k + dz * LB)) for p in ring(0.0)]
cav = lipring(-0.025, 0.32, -0.004)
g.loft([cav, lipring(0.01, 0.72, -0.008)], (*K["boca"][:3], CAV), cap0=True)
g.loft([lipring(0.01, 0.72, -0.008), lipring(0.005, 1.0, -0.006), lipring(-0.002, 1.04, -0.003)] + [ring(t) for t in TS],
       (1, 1, 1, BODY), cap1=True)

# eyes: domes facing +/-X, a bit low and forward, proud of the skin so they catch a wet highlight
TE, RE, AE = P["olho_t"], P["olho_r"] * LB, P.get("olho_ang", 1.1)
s0 = surf(TE, AE); EYE_C = (abs(s0.x) - 0.3 * RE, s0.y, s0.z)
for sgn in (1, -1):
    c = Vector((sgn * EYE_C[0], EYE_C[1], EYE_C[2])); rings_e = []
    for k in range(1, 6):
        ph = math.radians(21 * k)
        rings_e.append([c + Vector((sgn * RE * math.cos(ph), RE * math.sin(ph) * math.cos(2 * math.pi * j / 12),
                                    RE * math.sin(ph) * math.sin(2 * math.pi * j / 12))) for j in range(12)])
    pole = g.vert(c + Vector((sgn * RE, 0, 0)), (0, 0, 0, EYE))
    R = g.loft(rings_e, (0, 0, 0, EYE), cap1=True)
    for j in range(12): g.face((pole, R[0][j], R[0][(j + 1) % 12]))

# barbels: two pairs at the mouth corners (long lower pair, short upper pair)
for sgn in (1, -1):
    for a0, ln, rr, dz in ((2.15, 0.08, 0.0105, -0.55), (1.45, 0.045, 0.0075, -0.3)):
        p0 = lipring(0.003, 1.0, -0.006)[int(round(a0 / (2 * math.pi) * M)) % M]
        b0 = Vector((sgn * abs(p0.x), p0.y, p0.z))
        d = Vector((sgn * 0.35, -0.5, dz)).normalized() * ln * LB
        dn = Vector((0, 0, -1)) * ln * LB                     # soft droop: bends further down toward the tip
        g.tube([b0 - d * 0.15, b0 + d * 0.3 + dn * 0.05, b0 + d * 0.58 + dn * 0.2, b0 + d * 0.82 + dn * 0.42, b0 + d + dn * 0.65],
               [rr * LB, rr * LB * 0.72, rr * LB * 0.5, rr * LB * 0.33, rr * LB * 0.14], 6, (*K["labio"][:3], BARB))

# fins: fan of rays (base point + direction * length), thin closed sheets; rows = base -> edge, cols along base
def fin(base_pts, edge_pts, rows, tint, thick=0.0025, cup=Vector(), ruffle=0.006, curl=0.012):
    """Membrane with a slight bend (curl) and a pleated ruffle that grows toward the free edge."""
    nrm = (edge_pts[len(edge_pts) // 2] - base_pts[len(base_pts) // 2]).cross(base_pts[-1] - base_pts[0]).normalized()
    m = len(base_pts); waves = max(1.5, (m - 1) / 3); G = []
    for i in range(rows):
        q = i / (rows - 1)
        G.append([b.lerp(e, q) + cup * math.sin(math.pi * q)
                  + nrm * LB * (ruffle * q ** 1.5 * math.sin(2 * math.pi * waves * j / (m - 1)) + curl * q * q)
                  for j, (b, e) in enumerate(zip(base_pts, edge_pts))])
    g.sheet(G, lambda i, j: nrm * thick * LB * (1 - 0.6 * i / (rows - 1)), (*tint[:3], FIN))

def fan(n, base_fn, dir_fn, len_fn):
    bs, es = [], []
    for j in range(n):
        s = j / (n - 1); b = base_fn(s); bs.append(b); es.append(b + dir_fn(s).normalized() * len_fn(s) * LB)
    return bs, es

def rnd(s, front=0.18):   # rounded outline factor (short at the very ends)
    return math.sin(math.pi / 2 * min(s / front, 1.0)) ** 0.5 if s < front else 1.0
# dorsal: long and low with a stout leading spine
bs, es = fan(12, lambda s: Vector((0, Y(0.4 + 0.4 * s), top(0.4 + 0.4 * s) - 0.006 * LB)),
             lambda s: Vector((0, -0.45 - 0.25 * s, 0.9)),
             lambda s: curve([[0, 0.05], [0.05, 0.155], [0.13, 0.115], [0.3, 0.075], [0.7, 0.055], [1, 0.04]], s))
fin(bs, es, 5, K["nadadeira"])
# caudal: deeply forked, rounded lobes
tb = 0.975; LC, HC = P["cauda"] * LB, 0.205 * LB
bs, es = [], []
for j in range(13):
    s = j / 12; zb_ = bot(tb) + (top(tb) - bot(tb)) * (1 - s)
    bs.append(Vector((0, Y(tb), zb_ * 0.9)))
    e = abs(2 * s - 1); reach = LC * (0.42 + 0.58 * e ** 1.15) * (0.94 if s > 0.5 else 1.0)
    tip = min(s, 1 - s); reach *= 0.8 + 0.2 * math.sin(math.pi / 2 * min(tip / 0.12, 1.0))
    es.append(Vector((0, Y(tb) - reach, (0.5 - s) * 2 * HC * (0.9 + 0.1 * math.cos(math.pi * s)))))
fin(bs, es, 5, tuple(a * 0.5 + b * 0.5 for a, b in zip(K["nadadeira"], K["nadadeira_baixa"])))
# anal: rounded, front rays longest
bs, es = fan(7, lambda s: Vector((0, Y(0.75 + 0.09 * s), bot(0.75 + 0.09 * s) + 0.006 * LB)),
             lambda s: Vector((0, -0.45 - 0.5 * s, -0.9 + 0.35 * s)), lambda s: 0.135 * (1 - 0.5 * s) * rnd(s))
fin(bs, es, 4, K["nadadeira_baixa"])
# paired fins: rounded paddles
for sgn in (1, -1):
    def pb(s, t0=0.46, a=math.pi - 0.38):
        b = surf(t0 + 0.06 * s, a); b.x = sgn * abs(b.x) * 0.92; b.z += 0.004 * LB; return b
    bs, es = fan(6, pb, lambda s: Vector((sgn * 0.32, -0.7 - 0.3 * s, -0.62 + 0.2 * s)), lambda s: 0.145 * (1 - 0.4 * s) * rnd(s, 0.25))
    fin(bs, es, 4, K["nadadeira_baixa"], cup=Vector((sgn * 0.008 * LB, 0, 0)))
    def pp(s):
        b = surf(TG + 0.02 + 0.035 * s, math.pi - 0.72); b.x = sgn * abs(b.x) * 0.95; return b
    bs, es = fan(7, pp, lambda s: Vector((sgn * 0.42, -0.75 - 0.25 * s, -0.5 + 0.25 * s)), lambda s: 0.17 * (1 - 0.35 * s) * rnd(s, 0.25))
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
    """Imbricated scales on a half-offset lattice in (length, angle): rows follow the body contour, the length axis is
    warped so scales shrink toward the tail; the girth shrinks them toward back/belly. Visible scale = the most
    ANTERIOR disc covering the point (anterior scales overlap posterior ones), so each shows a crescent free edge.
    Returns e (0 centre .. 1 rim) and du (position along the visible scale, -R .. +R, + = free edge)."""
    U = (t + 0.3 * t * t) * NU; V = v * NV; r0 = V.floor()
    RU, RV = 0.8, 1.0; best_key = None; cands = []
    for dr in (-1.0, 0.0, 1.0):
        rho = r0 + dr; off = (rho - 2.0 * (rho / 2.0).floor()) * 0.5; av = rho + 0.5
        a1 = (U - off).floor() + off
        for au in (a1, a1 + 1.0):
            du = U - au; e = (du / RU) ** 2.0 + ((V - av) / RV) ** 2.0
            key = au + (dr + 1.0) * 0.001 + e.gt(1.0) * 100.0
            cands.append((key, e, du)); best_key = key if best_key is None else best_key.min(key)
    E = None; DU = None
    for key, e, du in cands:
        sel = (key - best_key).abs().lt(0.0001)
        E = e * sel if E is None else E + e * sel
        DU = du * sel if DU is None else DU + du * sel
    return E.min(1.0), DU

def frame(T, t, v):
    cv = (v * 6.2831853).cos()                                       # +1 dorsal ridge, -1 belly
    flank = (v * 6.2831853).sin().abs()
    tg = TG - 0.015 + 0.03 * flank ** 2.0                            # operculum edge bows back at mid-flank
    op = t - tg
    sc_on = op.ss(-0.005, 0.085) * (-cv).ss(0.9, 0.55)
    return cv, flank, op, sc_on

def rays(T, u, v, nr=22.0):
    rd = ((v * nr).fract() - 0.5).abs()
    return rd.ss(0.09, 0.025), rd, u

NOS = surf(0.052, 0.72)
def nostrils(T, x, y, z):
    """Paired nares on the upper snout (two small pits per side, front one larger)."""
    out = None
    for dy, r in ((0.0, 0.0065), (-0.011, 0.0045)):
        d = (((x.abs() - abs(NOS.x)) ** 2.0) + ((y - (NOS.y + dy * LB)) ** 2.0) + ((z - NOS.z) ** 2.0)).sqrt()
        n = d.ss(r * LB, r * LB * 0.45); out = n if out is None else out.max(n)
    return out

def g_color(T):
    x, y, z, u, v, base, fl, t, is_fin, is_eye, is_cav, is_barb, body = common(T)
    cv, flank, op, sc_on = frame(T, t, v)
    dors = cv.ss(0.05, 0.9); belly = (-cv).ss(0.2, 0.85)
    col = T.mix(dors, K["flanco"], K["dorso"]); col = T.mix(belly, col, K["ventre"])
    col = T.mul(col, T.noise(T.vec(x * 2, y, z * 2), 4, 5) * 0.24 + 0.88)
    e, du = scales(T, t, v)
    centre = T.mix(0.4, col, K["ouro"])
    sc = T.mix((1.0 - e) ** 0.7 * 0.8, col, centre)                  # lighter golden centre
    under = du.ss(-0.15, -0.55) * 0.35                                 # shadowed part tucked under the scale ahead
    sc = T.mul(sc, 1.0 - under)
    rim = e.ss(0.62, 0.95) * du.gt(-0.1) * (0.55 + dors * 0.35 - belly * 0.4)
    sc = T.mix(rim.clamp(), sc, K["borda_escama"])
    col = T.mix(sc_on, col, sc)
    ll = (flank - 0.97).ss(0.0, 0.02) * (e.ss(0.35, 0.1)) * sc_on    # lateral-line pores
    col = T.mul(col, 1.0 - ll * 0.5)
    head = op.ss(0.02, -0.03)
    hcol = T.mix(0.45 * flank * (1.0 - dors), col, K["cabeca"])
    blot = T.noise(T.vec(x * 3, y * 3, z * 3), 9, 5, 0.55).ss(0.42, 0.68)
    hcol = T.mix(blot * 0.45, hcol, K["dorso"])
    hcol = T.mix(T.noise(T.vec(x * 5, y * 5, z * 5), 26, 4).ss(0.55, 0.75) * 0.35, hcol, K["ouro"])
    pores = T.voronoi(T.vec(x, y, z), 170.0).ss(0.2, 0.04) * 0.22
    hcol = T.mul(hcol, 1.0 - pores)
    col = T.mix(head * 0.75, col, hcol)
    fold = op.ss(-0.004, 0.004) * op.ss(0.035, 0.0) * flank.ss(0.25, 0.7)     # soft shadow behind the gill-cover fold
    lit = op.ss(-0.03, -0.006) * op.ss(0.0, -0.006) * flank.ss(0.25, 0.7)
    col = T.mul(col, 1.0 - fold * 0.32 + lit * 0.1)
    ns = nostrils(T, x, y, z)
    col = T.mul(col, 1.0 - ns * 0.85)
    col = T.mix(t.ss(0.02, -0.004) * body, col, K["labio"])
    ray, rd, q = rays(T, u, v)
    memb = T.mul(base, 1.6); fcol = T.mix(ray * (0.3 + 0.45 * q.ss(0.5, 1.0)), memb, T.mul(base, 0.55))
    fcol = T.mul(fcol, 1.0 - q.ss(0.75, 1.0) * ray * 0.35)
    col = T.mix(is_fin, col, fcol)
    d = (((y - EYE_C[1]) ** 2.0) + ((z - EYE_C[2]) ** 2.0)).sqrt() / RE
    iris = T.mul(K["iris"], T.noise(T.vec(x * 60, y * 60, z * 60), 3, 3) * 0.5 + 0.75)
    ecol = T.mix(d.ss(0.38, 0.44), (0.004, 0.004, 0.005, 1), iris)
    ecol = T.mul(ecol, 1.0 - d.ss(0.55, 0.85) * 0.5)
    ecol = T.mix(d.ss(0.86, 0.98), ecol, (0.09, 0.07, 0.03, 1))
    col = T.mix(is_eye, col, ecol)
    col = T.mix(is_cav, col, K["boca"]); col = T.mix(is_barb, col, T.mul(K["labio"], T.noise(T.vec(x * 40, y * 40, z * 40), 3, 3) * 0.2 + 0.85))
    return T.mul(col, T.ao(0.12, 16, True) * 0.3 + 0.7)

def g_alpha(T):
    x, y, z, u, v, base, fl, t, is_fin, *_ = common(T)
    ray, rd, q = rays(T, u, v)
    a = (0.55 + 0.17 * ray) * (1.0 - q.ss(0.6, 1.0) * 0.3)
    a = a * q.ss(0.995 - 0.03 * rd, 0.96 - 0.03 * rd).max(ray * 0.6)
    a = a.max(q.ss(0.22, 0.0))
    a = a * is_fin + (1.0 - is_fin)
    return T.vec(a, a, a)

def g_rough(T):
    x, y, z, u, v, base, fl, t, is_fin, is_eye, is_cav, is_barb, body = common(T)
    cv, flank, op, sc_on = frame(T, t, v)
    wet = T.noise(T.vec(x * 4, y * 4, z * 4), 6, 5).ss(0.35, 0.65)
    rb = (0.62 - 0.3 * wet) * (1.0 - sc_on) + (0.42 - 0.08 * wet) * sc_on
    r = body * rb + is_fin * 0.5 + is_eye * 0.04 + is_cav * 0.8 + is_barb * 0.55
    return T.vec(r, r, r)

def g_height(T):
    x, y, z, u, v, base, fl, t, is_fin, is_eye, is_cav, is_barb, body = common(T)
    cv, flank, op, sc_on = frame(T, t, v)
    e, du = scales(T, t, v)
    h = ((du + 0.8) / 1.6).clamp() ** 1.3 * 0.75 + (1.0 - e) * 0.25
    h = h * sc_on * body
    h = h + op.ss(-0.045, -0.004) * op.ss(0.025, -0.002) * flank.ss(0.25, 0.7) * 0.6 * body
    h = h + (T.noise(T.vec(x * 30, y * 30, z * 30), 4, 4) * 0.06 - T.voronoi(T.vec(x, y, z), 170.0).ss(0.2, 0.04) * 0.12) * (1.0 - sc_on) * body
    h = h - nostrils(T, x, y, z) * 0.5
    ray, rd, q = rays(T, u, v)
    return h + ray * is_fin * 0.7

TEXDIR = os.path.join(OUT, "texturas"); os.makedirs(TEXDIR, exist_ok=True)
S = 1024
import numpy as np
cimg = bake_emit(fish, g_color, S, f"{NOME}_cor", samples=8, alpha=True)
aimg = bake_emit(fish, g_alpha, S, f"{NOME}_alpha", samples=1)
px = np.array(cimg.pixels[:]).reshape(-1, 4); px[:, 3] = np.array(aimg.pixels[:]).reshape(-1, 4)[:, 0]
cimg.pixels[:] = px.ravel(); save_png(cimg, os.path.join(TEXDIR, f"{NOME}_cor.png"))
rimg = bake_emit(fish, g_rough, S, f"{NOME}_rugosidade", samples=1); rimg.colorspace_settings.name = "Non-Color"
pr_ = np.array(rimg.pixels[:]).reshape(-1, 4); out_ = np.zeros_like(pr_); out_[:, 0] = 1.0; out_[:, 1] = pr_[:, 0]; out_[:, 3] = 1.0
rimg.pixels[:] = out_.ravel(); save_png(rimg, os.path.join(TEXDIR, f"{NOME}_rugosidade.png"))   # glTF layout: G = roughness, B = metal 0
nimg = bake_normal(fish, g_height, S, f"{NOME}_normal", strength=0.7, dist=0.005)
save_png(nimg, os.path.join(TEXDIR, f"{NOME}_normal.png"))
for im in (aimg,): bpy.data.images.remove(im)
fish.data.materials.clear(); fish.data.materials.append(final_mat("M_" + NOME, cimg, 0.45, 0.0, nimg, alpha=True, spec=0.5, rough_img=rimg))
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
    sun.data.energy = 5.5; sun.data.angle = math.radians(8); sun.rotation_euler = (math.radians(30), math.radians(-20), math.radians(20))
    fill = bpy.data.objects.new("Fill", bpy.data.lights.new("Fill", "SUN")); sc.collection.objects.link(fill)
    fill.data.energy = 1.6; fill.data.angle = math.radians(30); fill.rotation_euler = (math.radians(70), 0, math.radians(200))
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
    for tag, loc, tg in (("1-lado", (0.02, 0.0, 0.0), None), ("2-topo", (0.0, 0.0, 0.0), None), ("3-34", (2.4, 2.3, 0.75), (0, -0.1, 0)), ("4-cabeca", (0.95, 1.75, 0.18), (0, 0.85, 0.0))):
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
