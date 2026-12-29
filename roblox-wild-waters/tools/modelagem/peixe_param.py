"""peixe_param.py — parametric fish species (carp, bass, trout, salmon, catfish, pike, koi, mythics) with one bone
chain + skin weights (Blender 4.0 headless). Story: WILD-PEIXES.

Usage: blender -b --factory-startup --python peixe_param.py -- <key> <out_dir> <evid_prefix> [--rapido] [--sem-render] [--sem-nado] [--fbx]
Out: <key>.glb [+ <key>.fbx with --fbx] (skinned mesh 'Fish' under armature 'FishRig'), texturas/<key>_cor.png (RGBA, alpha =
fin membrane / body translucency) + <key>_normal.png (OpenGL) + <key>_rugosidade.png (G = roughness, B = metal)
[+ <key>_emissivo.png when "padrao.emissivo"], <key>_info.json, ../../assets/fonte/peixe_<key>.blend.
Species = peixes.json[<key>]; "herda" deep-merges a parent species (lists are replaced whole).
Rig: Root (origin, no skin influence) -> Head (pivot at the gill line, points to the snout) -> Spine1..Spine4 -> Tail.
At most 2 influences per vertex (weights by position along the body). Swim = Bone.Transform yaw wave
(src/ReplicatedStorage/Shared/NadoPeixe.luau, peixes.json "nado"). Front = +Y (Roblox -Z), up = +Z, origin = centre.
Vertex colour 'base' = tint (RGB) + part flag (A): body, moss, cavity, tooth, scute, eye, barbel, alga, adipose, spine
fin, soft fin. The texture graphs read the flag to pick the material of each part.
"""
import sys, os, json, math, random, bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from wild_comum import *  # noqa

argv = sys.argv[sys.argv.index("--") + 1:]
NOME, OUT, EVID = argv[0], argv[1], argv[2]
RAPIDO, SEM_RENDER, SEM_NADO = "--rapido" in argv, "--sem-render" in argv, "--sem-nado" in argv
ALL = json.load(open(os.path.join(HERE, "peixes.json")))

def merge(a, b):
    o = dict(a)
    for k, v in b.items(): o[k] = merge(a[k], v) if isinstance(v, dict) and isinstance(a.get(k), dict) else v
    return o

def spec(n):
    s = ALL[n]
    return merge(spec(s["herda"]), {k: v for k, v in s.items() if k != "herda"}) if "herda" in s else s

P = spec(NOME)
K = {k: lin(v) for k, v in P["cores"].items()}
PD = P.get("padrao", {})
LB = P["CT"] / (1 + P["cauda"])                  # body length (snout -> caudal base)
YS = LB * (1 + P["cauda"]) / 2                 # snout y: whole fish (with the caudal fin) centred on the origin
SC = P["CT"] / 2.2                             # size relative to the carp (pattern frequencies, preview cameras)
RNG = random.Random(P.get("semente", 7))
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
def mid(t): tt = min(t, 1.0); return (top(tt) + bot(tt)) / 2
TG = P["opercula_t"]
M = 24
BOCA = P.get("boca", {})
QX, QZ = BOCA.get("queixo", [0.0, 0.0])        # lower jaw pushed forward / up at the snout (bass, pike, salmon kype)
CAIXA = P.get("caixa")                         # superellipse exponent along the body (<1 = boxier, flat head)

def spow(c, p): return math.copysign(abs(c) ** p, c)

def surf(t, a, k=1.0):
    """One continuous body surface (no operculum cut: the gill cover lives in the normal + colour maps)."""
    md, hz = (top(t) + bot(t)) / 2, (top(t) - bot(t)) / 2
    p = curve(CAIXA, t) if CAIXA else 1.0
    ca, sa = spow(math.cos(a), p), spow(math.sin(a), p)
    x = wid(t) * sa * (1 - 0.15 * max(ca, 0) ** 2) * (1 + 0.05 * max(-ca, 0))
    low = max(-math.cos(a), 0) ** 1.5 * max(0.0, 1 - t / 0.07)
    return Vector((x * k, Y(t) + QX * LB * low, md + hz * ca * k + QZ * LB * low))

def ring(t, k=1.0): return [surf(t, 2 * math.pi * j / M, k) for j in range(M)]

def outward(t, a, sgn=1):
    q = surf(t, a); return Vector((sgn * abs(q.x), 0, q.z - mid(t))).normalized()

# part flags (vertex colour alpha); the texture graphs select by band. BODY and CAV share merged lip-ring vertices, so
# they must be adjacent values (interpolating 0 -> 0.2 used to cross MOSS and striped the mouth)
FL = dict(BODY=0.0, CAV=0.1, MOSS=0.2, TOOTH=0.3, SCUTE=0.4, EYE=0.5, BARB=0.6, ALGA=0.7, ADI=0.8, SPINE=0.9, FIN=1.0)
g = Geo()

# ------------------------------------------------------------------ body + mouth ------------------------------------
TS = [0.006, 0.016, 0.03, 0.048, 0.07, 0.095, 0.125, 0.16, 0.2, 0.24, 0.28, 0.32, 0.36, 0.41, 0.46, 0.51, 0.56,
      0.61, 0.66, 0.71, 0.76, 0.81, 0.86, 0.9, 0.94, 0.97, 1.0]
mz = (top(0) + bot(0)) / 2
def lipring(dy, kx, kz, dz): return [Vector((p.x * kx, p.y + dy * LB, mz + (p.z - mz) * kz + dz * LB)) for p in ring(0.0)]
if BOCA.get("tipo") == "fechada":       # pointed rostrum (sturgeon): the mouth is a separate tube underneath
    g.loft([ring(t) for t in [0.0] + TS[1:]], (1, 1, 1, FL["BODY"]), cap0=True, cap1=True)
else:                                   # mouth cavity -> rolled lips -> body
    LIPS = BOCA.get("labios", [[-0.025, 0.32, 0.32, -0.004], [0.01, 0.72, 0.72, -0.008], [0.005, 1.0, 1.0, -0.006], [-0.002, 1.04, 1.04, -0.003]])
    LR = [lipring(*l) for l in LIPS]
    g.loft(LR[:2], (*K["boca"][:3], FL["CAV"]), cap0=True)
    g.loft(LR[1:] + [ring(t) for t in TS], (1, 1, 1, FL["BODY"]), cap1=True)
BI = P.get("boca_inferior")
if BI:   # ventral protrusible mouth: fleshy lip tube + dark opening
    c = surf(BI["t"], math.pi); c.z += 0.012 * LB; r = BI["r"] * LB
    d = Vector((0, 0.3, -1)).normalized() * BI["comp"] * LB
    g.tube([c, c + d * 0.6, c + d], [r * 0.85, r, r * 0.8], 10, (*K["labio"][:3], FL["BARB"]))
    e = c + d; g.tube([e - d * 0.35, e + d * 0.1], [r * 0.5, r * 0.45], 10, (*K["boca"][:3], FL["CAV"]))

# eyes: domes facing +/-X, proud of the skin so they catch a wet highlight
TE, RE, AE = P["olho_t"], P["olho_r"] * LB, P.get("olho_ang", 1.1)
s0 = surf(TE, AE); EYE_C = (abs(s0.x) - P.get("olho_fundo", 0.5) * RE, s0.y, s0.z)   # how deep the dome sits
for sgn in (1, -1):
    c = Vector((sgn * EYE_C[0], EYE_C[1], EYE_C[2])); rings_e = []
    for k in range(1, 6):
        ph = math.radians(21 * k)
        rings_e.append([c + Vector((sgn * RE * math.cos(ph), RE * math.sin(ph) * math.cos(2 * math.pi * j / 12),
                                    RE * math.sin(ph) * math.sin(2 * math.pi * j / 12))) for j in range(12)])
    pole = g.vert(c + Vector((sgn * RE, 0, 0)), (0, 0, 0, FL["EYE"]))
    R = g.loft(rings_e, (0, 0, 0, FL["EYE"]), cap1=True)
    for j in range(12): g.face((pole, R[0][j], R[0][(j + 1) % 12]))

# barbels: tapered tubes that droop (queda) and curl outward (curva); t = 0 -> on the lip ring
for bb in P.get("barbilhoes", []):
    for sgn in (1, -1):
        if bb.get("t", 0) == 0:
            p0 = lipring(0.003, 1.0, 1.0, -0.006)[int(round(bb["ang"] / (2 * math.pi) * M)) % M]
        else:
            p0 = surf(bb["t"], bb["ang"])
        b0 = Vector((sgn * abs(p0.x), p0.y, p0.z)); dx, dy, dz = bb["dir"]
        d = Vector((sgn * dx, dy, dz)).normalized(); Lb = bb["comp"] * LB; rb = bb["raio"] * LB; ns = bb.get("seg", 5)
        path, radii = [], []
        for k in range(ns):
            s = k / (ns - 1)
            path.append(b0 + d * Lb * (1.15 * s - 0.15) + Vector((0, 0, -1)) * Lb * bb.get("queda", 0.6) * s * s
                        + Vector((sgn, 0, 0)) * Lb * bb.get("curva", 0.0) * s * s + Vector((0, -1, 0)) * Lb * bb.get("tras", 0.0) * s * s)
            radii.append(rb * (1 - 0.86 * s ** 0.9))
        g.tube(path, radii, bb.get("lados", 6), (*K.get("barbilhao", K["labio"])[:3], FL["BARB"]))

# teeth along the lower jaw, just under the gape line (pike)
GP = P.get("fenda")
def gape_a(t): return GP["a"][0] + (GP["a"][1] - GP["a"][0]) * min(max(t / GP["t"], 0.0), 1.0)
DT = P.get("dentes")
if DT:
    for sgn in (1, -1):
        for k in range(DT["n"]):
            t = DT["t"][0] + (DT["t"][1] - DT["t"][0]) * k / (DT["n"] - 1)
            p = surf(t, gape_a(t) + 0.05); p.x = sgn * abs(p.x)
            dv = (outward(t, gape_a(t), sgn) * 0.5 + Vector((0, 0.2, 1))).normalized()
            h = DT["comp"] * LB * (0.6 + 0.8 * RNG.random()) * (0.7 + 0.6 * k / DT["n"]); r = DT["raio"] * LB
            g.tube([p - dv * h * 0.4, p + dv * h], [r, r * 0.06], 4, (*K.get("dente", (0.8, 0.78, 0.7, 1))[:3], FL["TOOTH"]))

# bony scutes (sturgeon): keeled rhombic plates in rows
for row in P.get("escudos", []):
    a = row["a"]
    for sgn in ((1,) if a == 0 else (1, -1)):
        for k in range(row["n"]):
            s = k / (row["n"] - 1); t = row["t"][0] + (row["t"][1] - row["t"][0]) * s
            sz = 1 - 0.4 * abs(2 * s - 1) ** 2; dt = row["tam"][0] * sz; da = row["tam"][1] * sz
            def Q(tt, aa):
                q = surf(tt, aa)
                if a != 0: q.x = sgn * abs(q.x)
                return q - outward(tt, a, sgn) * 0.002 * LB
            no = outward(t, a, sgn) if a != 0 else Vector((0, 0, 1)); h = row["alt"] * LB * sz
            F, Bk, Lf, Rt = Q(t - dt, a), Q(t + dt, a), Q(t, a - da), Q(t, a + da)
            P0 = F.lerp(Bk, 0.25) + no * h * 0.45; P1 = F.lerp(Bk, 0.6) + no * h + Vector((0, -0.25 * h, 0))
            I = [g.vert(p, (*K["escudo"][:3], FL["SCUTE"])) for p in (F, Rt, Bk, Lf, P0, P1)]
            for f in ((0, 1, 4), (0, 4, 3), (3, 4, 5), (1, 5, 4), (3, 5, 2), (1, 2, 5), (0, 3, 2, 1)):
                g.face([I[i] for i in f])

# ------------------------------------------------------------------ fins --------------------------------------------
def fin(base_pts, edge_pts, rows, tint, flag=FL["FIN"], thick=0.0025, cup=Vector(), ruffle=0.0035, curl=0.012, raios=18):
    """Membrane with a slight bend (curl) and a soft ruffle toward the free edge; 'param' v is scaled so the ray
    texture shows `raios` rays whose centres sit on the grid columns."""
    nrm = (edge_pts[len(edge_pts) // 2] - base_pts[len(base_pts) // 2]).cross(base_pts[-1] - base_pts[0]).normalized()
    m = len(base_pts); waves = max(1.5, (m - 1) / 3); G = []
    for i in range(rows):
        q = i / (rows - 1)
        G.append([b.lerp(e, q) + cup * math.sin(math.pi * q)
                  + nrm * LB * (ruffle * q ** 1.5 * math.sin(2 * math.pi * waves * j / (m - 1)) + curl * q * q)
                  for j, (b, e) in enumerate(zip(base_pts, edge_pts))])
    g.sheet(G, lambda i, j: nrm * thick * LB * (1 - 0.6 * i / (rows - 1)), (*tint[:3], flag),
            uv=lambda i, j: (i / (rows - 1), (j / (m - 1)) * raios / 22.0 + 0.5 / 22.0))

def rnd(s, front=0.18):   # rounded outline factor (short at the very ends)
    return math.sin(math.pi / 2 * min(s / front, 1.0)) ** 0.5 if s < front else 1.0

def lerp2(d0, d1, s): return [a + (b - a) * s for a, b in zip(d0, d1)]

def median(f):
    t0, t1 = f["t"]; n = f.get("n", 10); dors = f["tipo"] == "dorsal"; bs, es = [], []
    for j in range(n):
        s = j / (n - 1); t = t0 + (t1 - t0) * s
        b = Vector((0, Y(t), top(t) - 0.006 * LB if dors else bot(t) + 0.006 * LB))
        dy, dz = lerp2(*f["dir"], s); L = curve(f["comp"], s) * (rnd(s, f["rnd"]) if f.get("rnd") else 1.0)
        bs.append(b); es.append(b + Vector((0, dy, dz)).normalized() * L * LB)
    if f.get("espinhos"):   # spiny fin: membrane notched between the spine tips
        nb, ne = [bs[0]], [es[0]]
        for j in range(1, n):
            bm = (bs[j - 1] + bs[j]) / 2; em = (es[j - 1] + es[j]) / 2
            nb += [bm, bs[j]]; ne += [bm + (em - bm) * f.get("entalhe", 0.6), es[j]]
        fin(nb, ne, f.get("linhas", 5), K[f.get("cor", "nadadeira")], FL["SPINE"], ruffle=0.0, raios=n - 1)
    else:
        fin(bs, es, f.get("linhas", 5), K[f.get("cor", "nadadeira")], ruffle=f.get("babado", 0.0035), raios=f.get("raios", 16))

def adiposa(f):
    t0, t1 = f["t"]; bs, es = [], []
    for j in range(6):
        s = j / 5; t = t0 + (t1 - t0) * s; b = Vector((0, Y(t), top(t) - 0.004 * LB))
        h = f["alt"] * math.sin(math.pi * (0.12 + 0.8 * s)) ** 0.6
        bs.append(b); es.append(b + Vector((0, -0.55 - 0.4 * s, 1)).normalized() * h * LB)
    fin(bs, es, 3, K.get("adiposa", K["dorso"]), FL["ADI"], thick=0.006, ruffle=0.0, curl=0.004, raios=4)

def caudal(f):
    tb = f.get("tb", 0.975); LC = P["cauda"] * LB; n = f.get("n", 13)
    au, ad = (a * LB for a in f.get("alt", [0.205, 0.205])); garfo = f.get("garfo", 0.58)
    lob = f.get("lobos", [0.94, 1.0]); incl = f.get("inclina", 0.0); pt = f.get("ponta", 0.12); bs, es = [], []
    for j in range(n):
        s = j / (n - 1); zb = bot(tb) + (top(tb) - bot(tb)) * (1 - s); md = mid(tb)
        bs.append(Vector((0, Y(tb), md + (zb - md) * 0.9)))
        e = abs(2 * s - 1)
        reach = LC * (1 - 0.3 * e ** 2) if f.get("forma") == "redonda" else LC * ((1 - garfo) + garfo * e ** 1.15)
        reach *= lob[0] if s < 0.5 else lob[1]
        tip = min(s, 1 - s); reach *= 0.8 + 0.2 * math.sin(math.pi / 2 * min(tip / pt, 1.0))
        z = (0.5 - s) * 2 * (au if s < 0.5 else ad) * (0.9 + 0.1 * math.cos(math.pi * s)) + incl * reach * max(0.0, 1 - 2 * s)
        es.append(Vector((0, Y(tb) - reach, md + z)))
    fin(bs, es, 5, K[f.get("cor", "nadadeira_cauda")] if f.get("cor", "nadadeira_cauda") in K else
        tuple(a * 0.5 + b * 0.5 for a, b in zip(K["nadadeira"], K["nadadeira_baixa"])), raios=f.get("raios", 20))

def par(f):
    for sgn in (1, -1):
        t0, dt, a, xk, n = f["t"], f.get("dt", 0.05), f["ang"], f.get("xk", 0.93), f.get("n", 6); bs, es = [], []
        for j in range(n):
            s = j / (n - 1); b = surf(t0 + dt * s, a); b.x = sgn * abs(b.x) * xk; b.z += f.get("dz", 0.0) * LB
            dx, dy, dz = lerp2(*f["dir"], s); L = curve(f["comp"], s) * rnd(s, f.get("rnd", 0.25))
            bs.append(b); es.append(b + Vector((sgn * dx, dy, dz)).normalized() * L * LB)
        cu = f.get("cup", [0, 0, 0])
        fin(bs, es, 4, K[f.get("cor", "nadadeira_baixa")], cup=Vector((sgn * cu[0], cu[1], cu[2])) * LB, raios=f.get("raios", 14))

for f in P["nadadeiras"]:
    {"dorsal": median, "anal": median, "adiposa": adiposa, "caudal": caudal, "par": par}[f["tipo"]](f)

# moss tufts + trailing algae (mossy pike)
MU = P.get("musgo")
if MU:
    for k in range(MU["tufos"]):
        t = RNG.uniform(*MU["t"]); a = min(abs(RNG.gauss(0, MU.get("espalha", 0.75))), 1.9); sgn = RNG.choice((1, -1))
        q = surf(t, a); q.x = sgn * abs(q.x); no = outward(t, a, sgn) if a > 0.05 else Vector((0, 0, 1))
        t1 = no.cross(Vector((0, 1, 0))).normalized(); t2 = no.cross(t1)
        r = RNG.uniform(0.011, 0.026) * LB; h = r * RNG.uniform(0.3, 0.65); I = []
        for j in range(5):
            ang = 2 * math.pi * j / 5 + RNG.random() * 0.4
            I.append(g.vert(q - no * 0.3 * r + (t1 * math.cos(ang) + t2 * math.sin(ang)) * r * RNG.uniform(0.75, 1.2), (1, 1, 1, FL["MOSS"])))
        ap = g.vert(q + no * h + Vector((0, -0.3 * r, 0)), (1, 1, 1, FL["MOSS"]))
        for j in range(5): g.face((I[j], I[(j + 1) % 5], ap))
        g.face(tuple(reversed(I)))
    for k in range(MU["algas"]):
        t = RNG.uniform(0.25, 0.9); a = RNG.uniform(0.35, 2.7); sgn = RNG.choice((1, -1))
        q = surf(t, a); q.x = sgn * abs(q.x) * 0.97; Ln = RNG.uniform(0.08, 0.2) * LB; w0 = RNG.uniform(0.006, 0.012) * LB
        ph = RNG.random() * 6.28; G = []
        for i in range(6):
            s = i / 5; c = q + Vector((sgn * 0.004 * LB * s, -Ln * s, -0.25 * Ln * s * s + 0.01 * LB * math.sin(ph + 5 * s)))
            w = w0 * (1 - 0.6 * s); G.append([c + Vector((0, 0, w)), c - Vector((0, 0, w))])
        g.sheet(G, lambda i, j: Vector((0.0012 * LB, 0, 0)), (*K["alga"][:3], FL["ALGA"]))

fish = g.obj("Fish", [bpy.data.materials.new("tmp_fish")], 40)
smart_uv(fish, 0.004, 66, fill=True)

# ------------------------------------------------------------------ texture graphs ----------------------------------
NU, NV = P["escamas"]; SV = PD.get("escamas", 1.0)

def band(fl, c): return fl.ss(c - 0.045, c - 0.025) * fl.ss(c + 0.045, c + 0.025)

def common(T):
    x, y, z = T.pos(); u, v = T.uv("param"); base, fl = T.attr()
    C = {k: band(fl, c) for k, c in FL.items()}
    C.update(x=x, y=y, z=z, xn=x * (1 / SC), yn=y * (1 / SC), zn=z * (1 / SC), u=u, v=v, base=base, t=(YS - y) / LB)
    C["fin"] = C["FIN"] + C["SPINE"]
    return C

def scales(T, t, v):
    """Imbricated scales on a half-offset lattice in (length, angle): rows follow the body contour, the length axis is
    warped so scales shrink toward the tail. Visible scale = the most ANTERIOR disc covering the point, so each shows
    a crescent free edge. Returns e (0 centre .. 1 rim) and du (position along the visible scale, + = free edge)."""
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
    sc_on = op.ss(-0.005, 0.085) * (-cv).ss(0.9, 0.55) * SV
    return cv, flank, op, sc_on

def rays(T, u, v, nr=22.0):
    rd = ((v * nr).fract() - 0.5).abs()
    return rd.ss(0.09, 0.025), rd, u

NT = P.get("narina", [0.052, 0.72]); NOS = surf(*NT)
def nostrils(T, x, y, z):
    """Paired nares on the upper snout (two small pits per side, front one larger)."""
    out = None
    for dy, r in ((0.0, 0.0065), (-0.011, 0.0045)):
        d = (((x.abs() - abs(NOS.x)) ** 2.0) + ((y - (NOS.y + dy * LB)) ** 2.0) + ((z - NOS.z) ** 2.0)).sqrt()
        n = d.ss(r * LB, r * LB * 0.45); out = n if out is None else out.max(n)
    return out

def gape(T, t, v):
    """Mouth slit from the snout back past the eye (bass, pike, trout): line, maxilla plate above, lower jaw below."""
    if not GP: return None
    av = v * 6.2831853; avs = av.min(6.2831853 - av)
    ag = GP["a"][0] + (GP["a"][1] - GP["a"][0]) * (t * (1 / GP["t"])).clamp()
    on = t.ss(GP["t"] + 0.004, GP["t"] - 0.006); dd = avs - ag
    line = dd.abs().ss(0.065, 0.02) * on
    maxila = dd.ss(0.0, -0.04) * dd.ss(-0.3, -0.2) * t.ss(GP["t"] - 0.09, GP["t"] - 0.05) * on
    queixo = dd.ss(0.02, 0.1) * dd.ss(0.7, 0.5) * on
    return line, maxila, queixo

def hue_rgb(T, h):
    h6 = h.fract() * 6.0
    return T.vec(((h6 - 3.0).abs() - 1.0).clamp(), (2.0 - (h6 - 2.0).abs()).clamp(), (2.0 - (h6 - 4.0).abs()).clamp())

def irid(T, C, t, cv, e):
    IR = PD["iridescente"]
    h = t * IR["voltas"] + cv * 0.22 + T.noise(T.vec(C["xn"] * 3, C["yn"] * 3, C["zn"] * 3), 2.5, 3) * 0.35 + e * 0.1 + IR.get("fase", 0.0)
    return T.mix(1.0 - IR["sat"], hue_rgb(T, h), (1, 1, 1, 1))

HP = sum((a - b).length for a, b in zip(ring(0.45)[:M // 2], ring(0.45)[1:M // 2 + 1])) / SC   # half girth (carp-normalised studs)
def vor2(T, vec, scale):
    nd = T.voronoi(vec, scale); nd.o.node.voronoi_dimensions = "2D"; return nd

def spots(T, C, sp):
    """2D Voronoi spots (scale = cells per carp-normalised stud), radius jittered, optional elongation (pike beans).
    Body: (length, girth arc) mirrored at the back/belly lines, so the spots keep their size all round the body;
    fins: side projection. Returns the spot mask for the body and for the fins."""
    ex, ey = sp.get("esc", [1.0, 1.0])
    arc = C["v"].min(1.0 - C["v"]) * (2 * HP)
    w = T.noise(T.vec(C["xn"] * 5, C["yn"] * 5, C["zn"] * 5), 3, 2) * 0.05
    r = sp["raio"] * (T.noise(T.vec(C["xn"] * 9, C["yn"] * 9, C["zn"] * 9), 4, 2) * 0.7 + 0.65)
    out = []
    for a, b in ((C["yn"] * ey + w, arc * ex - w), (C["yn"] * ey + w, C["zn"] * ex - w)):
        s = vor2(T, T.vec(a, b, 0.0), sp["escala"]).ss(r, r * 0.6)
        if sp.get("x"):   # salmon: small X / irregular cross spots
            s = s.max(vor2(T, T.vec(a + b * 0.35, b - a * 0.35 + 0.37, 0.0), sp["escala"]).ss(r * 0.7, r * 0.35))
        out.append(s)
    return out

def mossmask(T, C, cv):
    MU = P["musgo"]
    n = T.noise(T.vec(C["xn"] * 3, C["yn"] * 3, C["zn"] * 3), 3.5, 5, 0.6)
    return ((cv - MU.get("cv", 0.1)).ss(-0.25, 0.25) + (n - 0.5) * 1.4).clamp() * C["t"].ss(0.03, 0.1)

def g_color(T):
    C = common(T); x, y, z, u, v, base, t = (C[k] for k in ("x", "y", "z", "u", "v", "base", "t"))
    body = C["BODY"]; cv, flank, op, sc_on = frame(T, t, v)
    dors = cv.ss(0.05, 0.9); belly = (-cv).ss(0.2, 0.85)
    col = T.mix(dors, K["flanco"], K["dorso"]); col = T.mix(belly, col, K["ventre"])
    col = T.mul(col, T.noise(T.vec(C["xn"] * 2, C["yn"], C["zn"] * 2), 4, 5) * 0.24 + 0.88)
    MQ = PD.get("mosqueado", 0.0)
    if MQ:
        mq = T.noise(T.vec(C["xn"] * 1.5, C["yn"] * 1.5, C["zn"] * 1.5), 7, 4, 0.6).ss(0.47, 0.66) * (1.0 - belly)
        col = T.mul(col, 1.0 - mq * MQ)
    LS = PD.get("listra")
    if LS:   # rainbow trout: pink band along the lateral line, cheek included
        w = LS["larg"] * (T.noise(T.vec(C["xn"] * 2, C["yn"] * 4, C["zn"] * 2), 3, 3) * 0.4 + 0.8)
        lb = (cv - LS.get("cv", -0.02)).abs().ss(w, w * 0.35) * t.ss(LS["t"][0], LS["t"][0] + 0.06)
        col = T.mix(lb * LS.get("forca", 0.75), col, K[LS["cor"]])
    if "koi" in PD:   # golden koi: gold ground, platinum-white and orange patches
        n1 = T.noise(T.vec(C["xn"] * 1.1, C["yn"] * 1.4, C["zn"] * 1.1), 2.4, 3, 0.5, 0.3)
        n2 = T.noise(T.vec(C["xn"] * 1.3 + 5, C["yn"] * 1.2, C["zn"] * 1.3), 2.0, 3)
        col = T.mix(n2.ss(0.5, 0.45) * (1.0 - belly * 0.3), col, K["branco"])
        col = T.mix(n1.ss(0.5, 0.54) * (1.0 - belly * 0.6), col, K["laranja"])
    e, du = scales(T, t, v)
    centre = T.mix(0.4, col, K["ouro"])
    scl = T.mix((1.0 - e) ** 0.7 * 0.8, col, centre)                 # lighter centre
    scl = T.mul(scl, 1.0 - du.ss(-0.15, -0.55) * 0.35)                # shadowed part tucked under the scale ahead
    rim = e.ss(0.62, 0.95) * du.gt(-0.1) * (0.55 + dors * 0.35 - belly * 0.4)
    scl = T.mix(rim.clamp(), scl, K["borda_escama"])
    if "iridescente" in PD:
        scl = T.mix(sc_on.ss(0.0, 0.2) * PD["iridescente"]["forca"] * (1.0 - e * 0.35), scl, T.mix(1.0, irid(T, C, t, cv, e), K["flanco"], "MULTIPLY"))
    col = T.mix(sc_on, col, scl)
    FX = PD.get("faixa")
    if FX:   # black bass: dark blotchy midlateral band (eye -> tail)
        w = FX["larg"] * (T.noise(T.vec(C["xn"] * 2, C["yn"] * 3, C["zn"] * 2), 3, 3) * 0.6 + 0.7)
        blot = T.noise(T.vec(C["xn"] * 4, C["yn"] * 5, C["zn"] * 4), 4.5, 3).ss(0.34, 0.58)
        fb = (cv - FX.get("cv", 0.05)).abs().ss(w, w * 0.4) * t.ss(FX["t"][0], FX["t"][0] + 0.04) * (0.25 + 0.75 * blot)
        col = T.mix(fb * FX.get("forca", 0.85), col, K[FX["cor"]])
    for sp in PD.get("feijoes", []):   # pike: pale beans in loose rows on the flanks
        s = spots(T, C, sp)[0] * (cv - sp["cv"][0]).ss(0.0, 0.15) * (sp["cv"][1] - cv).ss(0.0, 0.15) * t.ss(sp["t"], sp["t"] + 0.05)
        col = T.mix(s * body, col, K[sp["cor"]])
    ll = (flank - 0.97).ss(0.0, 0.02) * e.ss(0.35, 0.1) * sc_on      # lateral-line pores
    col = T.mul(col, 1.0 - ll * 0.5)
    LL = PD.get("linha")
    if LL:   # scaleless: pale lateral line
        col = T.mix((cv - 0.08).abs().ss(0.035, 0.01) * t.ss(TG, TG + 0.05) * LL, col, K["ventre"])
    head = op.ss(0.04, -0.07)
    hcol = T.mix(0.45 * flank * (1.0 - dors), col, K["cabeca"])
    blot = T.noise(T.vec(C["xn"] * 3, C["yn"] * 3, C["zn"] * 3), 9, 5, 0.55).ss(0.42, 0.68)
    hcol = T.mix(blot * 0.35, hcol, K["dorso"])
    hcol = T.mix(T.noise(T.vec(C["xn"] * 5, C["yn"] * 5, C["zn"] * 5), 26, 4).ss(0.55, 0.75) * 0.3, hcol, K["ouro"])
    pores = T.voronoi(T.vec(C["xn"], C["yn"], C["zn"]), 170.0).ss(0.2, 0.04) * 0.22
    hcol = T.mul(hcol, 1.0 - pores)
    col = T.mix(head * PD.get("cabeca", 0.75), col, hcol)
    fold = op.ss(-0.004, 0.004) * op.ss(0.035, 0.0) * flank.ss(0.25, 0.7)     # soft shadow behind the gill-cover fold
    lit = op.ss(-0.03, -0.006) * op.ss(0.0, -0.006) * flank.ss(0.25, 0.7)
    col = T.mul(col, 1.0 - fold * 0.32 + lit * 0.1)
    if LS:   # pink gill cover
        col = T.mix(op.ss(-0.12, -0.02) * op.ss(0.0, -0.015) * flank.ss(0.3, 0.8) * 0.55, col, K[LS["cor"]])
    gp = gape(T, t, v)
    if gp:
        line, maxila, queixo = gp
        col = T.mix(queixo * 0.35, col, K["ventre"]); col = T.mix(maxila * 0.3, col, K["cabeca"])
        col = T.mul(col, 1.0 - line * 0.8)
    col = T.mul(col, 1.0 - nostrils(T, x, y, z) * 0.85)
    col = T.mix(t.ss(0.02, -0.004) * body, col, K["labio"])
    if "musgo" in P:
        mm = mossmask(T, C, cv)
        mc = T.mix(T.noise(T.vec(C["xn"] * 20, C["yn"] * 20, C["zn"] * 20), 6, 4).ss(0.4, 0.7), K["musgo"], K["musgo2"])
        col = T.mix(mm * body, col, mc)
        col = T.mix(C["MOSS"], col, T.mul(mc, T.noise(T.vec(C["xn"] * 40, C["yn"] * 40, C["zn"] * 40), 3, 3) * 0.5 + 0.75))
        col = T.mix(C["ALGA"], col, T.mul(base, T.noise(T.vec(C["xn"] * 30, C["yn"] * 30, C["zn"] * 30), 3, 3) * 0.4 + 0.8))
    # fins: lighter membrane, soft rays (spines stouter and darker), paler toward the free edge
    ray, rd, q = rays(T, u, v)
    memb = T.mul(base, 1.35); rcol = T.mul(base, 0.8)
    fcol = T.mix(ray * (0.3 + 0.3 * q.ss(0.5, 1.0)), memb, rcol)
    fcol = T.mix(C["SPINE"] * ray * 0.6, fcol, T.mul(base, 0.55))
    fcol = T.mix(q.ss(0.6, 1.0) * 0.18, fcol, T.mul(base, 1.6))
    if "iridescente" in PD:
        fcol = T.mix(0.5 * q, fcol, T.mul(irid(T, C, u * 0.4 + t, v * 0.0 + 0.3, u * 0.0), base))
    col = T.mix(C["fin"], col, fcol)
    col = T.mix(C["ADI"], col, T.mul(base, T.noise(T.vec(C["xn"] * 30, C["yn"] * 30, C["zn"] * 30), 3, 3) * 0.2 + 0.85))
    for sp in PD.get("pintas", []):
        sb, sf = spots(T, C, sp)
        on = sb * body * (cv - sp["cv"][0]).ss(0.0, sp["cv"][1] - sp["cv"][0]) * t.ss(sp.get("t", 0.0), sp.get("t", 0.0) + 0.04) \
            * (1.0 - float(sp.get("so_nadadeiras", 0))) + sf * (C["fin"] + C["ADI"]) * sp.get("nadadeiras", 0.0)
        col = T.mix(on, col, K[sp["cor"]])
    d = (((y - EYE_C[1]) ** 2.0) + ((z - EYE_C[2]) ** 2.0)).sqrt() / RE
    iris = T.mul(K["iris"], T.noise(T.vec(x * 60, y * 60, z * 60), 3, 3) * 0.5 + 0.75)
    ecol = T.mix(d.ss(0.38, 0.44), (0.004, 0.004, 0.005, 1), iris)
    ecol = T.mul(ecol, 1.0 - d.ss(0.55, 0.85) * 0.5)
    ecol = T.mix(d.ss(0.86, 0.98), ecol, T.mul(K["cabeca"], 0.4))
    col = T.mix(C["EYE"], col, ecol)
    col = T.mix(C["CAV"], col, K["boca"])
    col = T.mix(C["BARB"], col, T.mul(base, T.noise(T.vec(x * 40, y * 40, z * 40), 3, 3) * 0.2 + 0.85))
    col = T.mix(C["TOOTH"], col, base)
    if "escudo" in K:   # weathered ivory plates, darker at the base, worn keel
        wn = T.noise(T.vec(C["xn"] * 25, C["yn"] * 25, C["zn"] * 25), 4, 4)
        col = T.mix(C["SCUTE"], col, T.mul(base, wn * 0.45 + 0.65))
    bodyish = body + C["SCUTE"] + C["MOSS"]                           # AO only where it is not a thin sheet
    return T.mul(col, 1.0 - bodyish * (1.0 - T.ao(0.12, 16, True)) * 0.3)

AC = P.get("alpha_corpo", 1.0); AF = P.get("alpha_nadadeira", 1.0)
def g_alpha(T):
    C = common(T); u, v, t = C["u"], C["v"], C["t"]
    ray, rd, q = rays(T, u, v)
    a = (0.66 + 0.16 * ray) * (1.0 - q.ss(0.6, 1.0) * 0.25)
    a = a * q.ss(0.995 - 0.012 * rd, 0.955 - 0.012 * rd).max(ray * 0.7)
    a = a.max(q.ss(0.22, 0.0)) * AF
    al = 0.85
    rest = 1.0 - C["fin"] - C["ALGA"]
    restA = rest * AC if AC < 1.0 else rest
    if AC < 1.0:   # translucent body: the eye stays solid, edges (fresnel-free bake) a bit denser toward the back
        restA = restA + C["EYE"] * (1.0 - AC) + C["BODY"] * (C["v"] * 6.2831853).cos().ss(0.3, 1.0) * 0.08
    a = a * C["fin"] + C["ALGA"] * al + restA
    return T.vec(a, a, a)

def g_rough(T):
    C = common(T); t, v = C["t"], C["v"]; body = C["BODY"]
    cv, flank, op, sc_on = frame(T, t, v)
    dors = cv.ss(0.1, 0.8)
    wet = T.noise(T.vec(C["xn"] * 4, C["yn"] * 4, C["zn"] * 4), 6, 5).ss(0.35, 0.65)
    skin = PD.get("rug_pele", 0.6)
    rb = (skin - 0.12 * wet + 0.2 * dors) * (1.0 - sc_on) + (0.47 - 0.05 * wet + 0.2 * dors) * sc_on   # matte back: no specular streak
    r = body * rb + C["fin"] * 0.5 + C["EYE"] * 0.04 + C["CAV"] * 0.8 + C["BARB"] * 0.55 + C["TOOTH"] * 0.3 \
        + C["SCUTE"] * 0.6 + C["MOSS"] * 0.95 + C["ALGA"] * 0.55 + C["ADI"] * 0.5
    if "musgo" in P:
        r = r + mossmask(T, C, cv) * body * (0.92 - r)
    return T.vec(r, r, r)

def g_metal(T):
    C = common(T); t, v = C["t"], C["v"]
    cv, flank, op, sc_on = frame(T, t, v)
    e, du = scales(T, t, v)
    mt = PD.get("metal", 0.0)
    m = C["BODY"] * mt * (sc_on.ss(0.0, 0.3) * (1.0 - e * 0.3) + 0.4 * (1.0 - sc_on)) * (1.0 - (-cv).ss(0.5, 0.95) * 0.6)
    m = m + C["fin"] * PD.get("metal_nadadeira", 0.0)
    return T.vec(m, m, m)

def g_emit(T):
    C = common(T); t, v, u = C["t"], C["v"], C["u"]; EM = PD["emissivo"]
    cv, flank, op, sc_on = frame(T, t, v)
    e, du = scales(T, t, v)
    ray, rd, q = rays(T, u, v)
    m = C["BODY"] * (cv - 0.08).abs().ss(0.045, 0.012) * t.ss(TG - 0.05, TG + 0.02) * EM.get("linha", 0.0)
    m = m + C["BODY"] * e.ss(0.6, 0.95) * sc_on.ss(0.0, 0.3) * EM.get("escamas", 0.0)
    m = m + C["fin"] * (ray * 0.7 + q.ss(0.7, 1.0) * 0.5) * EM.get("raios", 0.0)
    for sp in PD.get("pintas", []):
        sb, sf = spots(T, C, sp)
        m = m + (sb * C["BODY"] * (cv - sp["cv"][0]).ss(0.0, 0.3) + sf * C["fin"] * sp.get("nadadeiras", 0.0)) * EM.get("pintas", 0.0)
    d = (((C["y"] - EYE_C[1]) ** 2.0) + ((C["z"] - EYE_C[2]) ** 2.0)).sqrt() / RE
    m = (m + C["EYE"] * d.ss(0.5, 0.38) * EM.get("olho", 0.0)).clamp()
    if EM.get("cor") == "iridescente":
        return T.mul(irid(T, C, t, cv, e), m)
    return T.mul(K[EM["cor"]], m)

def g_height(T):
    C = common(T); x, y, z, u, v, t = (C[k] for k in ("x", "y", "z", "u", "v", "t")); body = C["BODY"]
    cv, flank, op, sc_on = frame(T, t, v)
    e, du = scales(T, t, v)
    h = ((du + 0.8) / 1.6).clamp() ** 1.3 * 0.75 + (1.0 - e) * 0.25
    h = h * sc_on * body * (1.0 - cv.ss(0.75, 1.0) * 0.5)                # flatter relief on the dorsal ridge
    h = h + op.ss(-0.045, -0.004) * op.ss(0.025, -0.002) * flank.ss(0.25, 0.7) * 0.6 * body
    h = h + (T.noise(T.vec(C["xn"] * 30, C["yn"] * 30, C["zn"] * 30), 4, 4) * 0.06
             - T.voronoi(T.vec(C["xn"], C["yn"], C["zn"]), 170.0).ss(0.2, 0.04) * 0.12) * (1.0 - sc_on) * body
    if PD.get("granulos"):   # sturgeon skin: fine bony granules
        h = h + T.voronoi(T.vec(C["xn"], C["yn"], C["zn"]), 90.0).ss(0.35, 0.0) * 0.25 * body
    h = h - nostrils(T, x, y, z) * 0.5
    gp = gape(T, t, v)
    if gp:
        line, maxila, queixo = gp
        h = h - line * 0.7 + maxila * 0.25
    if "musgo" in P:
        h = h + mossmask(T, C, cv) * T.noise(T.vec(C["xn"] * 35, C["yn"] * 35, C["zn"] * 35), 5, 5) * 0.8 * body
        h = h + C["MOSS"] * T.noise(T.vec(C["xn"] * 60, C["yn"] * 60, C["zn"] * 60), 4, 4) * 0.6
    h = h + C["SCUTE"] * T.noise(T.vec(C["xn"] * 25, C["yn"] * 25, C["zn"] * 25), 4, 4) * 0.5
    ray, rd, q = rays(T, u, v)
    return h + ray * C["fin"] * 0.55 + ray * C["SPINE"] * 0.4

TEXDIR = os.path.join(OUT, "texturas"); os.makedirs(TEXDIR, exist_ok=True)
S = 1024
import numpy as np
cimg = bake_emit(fish, g_color, S, f"{NOME}_cor", samples=8, alpha=True)
aimg = bake_emit(fish, g_alpha, S, f"{NOME}_alpha", samples=1)
px = np.array(cimg.pixels[:]).reshape(-1, 4); px[:, 3] = np.array(aimg.pixels[:]).reshape(-1, 4)[:, 0]
cimg.pixels[:] = px.ravel(); save_png(cimg, os.path.join(TEXDIR, f"{NOME}_cor.png"))
rimg = bake_emit(fish, g_rough, S, f"{NOME}_rugosidade", samples=1)
pr_ = np.array(rimg.pixels[:]).reshape(-1, 4)   # read BEFORE the colourspace switch: it regenerates the buffer (was all-zero
rimg.colorspace_settings.name = "Non-Color"     # roughness = mirror-glossy fish = the carp's back specular streak)
def s2l(c): return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)   # emit bake lands sRGB-encoded in a byte image
out_ = np.zeros_like(pr_); out_[:, 0] = 1.0; out_[:, 1] = s2l(pr_[:, 0]); out_[:, 3] = 1.0
if PD.get("metal") or PD.get("metal_nadadeira"):
    mimg = bake_emit(fish, g_metal, S, f"{NOME}_metal", samples=1); out_[:, 2] = s2l(np.array(mimg.pixels[:]).reshape(-1, 4)[:, 0])
    bpy.data.images.remove(mimg)
rimg.pixels[:] = out_.ravel(); save_png(rimg, os.path.join(TEXDIR, f"{NOME}_rugosidade.png"))   # glTF layout: G = roughness, B = metal
nimg = bake_normal(fish, g_height, S, f"{NOME}_normal", strength=0.7, dist=0.005)
save_png(nimg, os.path.join(TEXDIR, f"{NOME}_normal.png"))
eimg = None
if "emissivo" in PD:
    eimg = bake_emit(fish, g_emit, S, f"{NOME}_emissivo", samples=4); save_png(eimg, os.path.join(TEXDIR, f"{NOME}_emissivo.png"))
for im in (aimg,): bpy.data.images.remove(im)
mat = final_mat("M_" + NOME, cimg, 0.45, 0.0, nimg, alpha=True, spec=0.4, rough_img=rimg)
if eimg is not None:   # glTF emissiveTexture (strength 1: no KHR_materials_emissive_strength extension)
    nt = mat.node_tree; te = nt.nodes.new("ShaderNodeTexImage"); te.image = eimg
    nt.links.new(te.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Emission Color"])
    nt.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.0
fish.data.materials.clear(); fish.data.materials.append(mat)
fish.data.uv_layers.remove(fish.data.uv_layers["param"])
for a in [a for a in fish.data.color_attributes]: fish.data.color_attributes.remove(a)

# ------------------------------------------------------------------ rig + weights ----------------------------------
arm = bpy.data.armatures.new("FishRig"); rig = bpy.data.objects.new("FishRig", arm); sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode="EDIT")
SPANS = P.get("ossos") or [["Head", 0.0, 0.3], ["Spine1", 0.3, 0.45], ["Spine2", 0.45, 0.6], ["Spine3", 0.6, 0.74],
                           ["Spine4", 0.74, 0.88], ["Tail", 0.88, 1.0 + P["cauda"]]]
root = arm.edit_bones.new("Root"); root.head = (0, 0, 0); root.tail = (0, 0.12 * LB, 0)
EB = {}
for name, t0, t1 in SPANS:
    b = arm.edit_bones.new(name)
    if name == "Head":
        b.head = (0, Y(t1), mid(t1)); b.tail = (0, Y(0.02), mid(0.02)); b.parent = root
    else:
        b.head = (0, Y(t0), mid(t0)); b.tail = (0, Y(t1), mid(min(t1, 1.0)))
        b.parent = EB["Head"] if name == "Spine1" else EB[prev_name]
    b.roll = 0; EB[name] = b; prev_name = name
bpy.ops.object.mode_set(mode="OBJECT")
BL = 0.045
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

NADO = P["nado"]
info = {"chave": NOME, "nome": P["nome"], "tris": tris(fish), "textura_cor": [S, S, "RGBA (alpha = membrana" + (" + corpo translucido" if AC < 1 else "") + ")"],
        "textura_normal": [S, S, "OpenGL tangente"], "textura_rugosidade": [S, S, "G = rugosidade, B = metal"],
        "emissivo": eimg is not None, "ossos": ["Root"] + [b[0] for b in SPANS], "influencias_max": inf_max,
        "comprimento_studs": P["CT"], "frente": "Blender +Y = Roblox -Z", "nado": NADO}
if eimg is not None: info["textura_emissiva"] = [S, S, f"texturas/{NOME}_emissivo.png (ligar Neon/glow no jogo)"]
if "especie" in P: info["especie"] = P["especie"]
pts = [v.co for v in fish.data.vertices]
info["dims_studs_xyz"] = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
print("INFO", json.dumps(info, ensure_ascii=False))
json.dump(info, open(os.path.join(OUT, f"{NOME}_info.json"), "w"), indent=1, ensure_ascii=False)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"{NOME}.glb"), export_format="GLB", export_yup=True, export_apply=False,
                          export_skins=True, export_animations=False, export_cameras=False, export_lights=False)
if "--fbx" in argv:
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, f"{NOME}.fbx"), path_mode="COPY", embed_textures=True,
                             apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", add_leaf_bones=False,
                             bake_anim=False, object_types={"ARMATURE", "MESH"})

# ------------------------------------------------------------------ swim wave (same formula as NadoPeixe.luau) -------
FPS = 24; FR = 48
sc.render.fps = FPS; sc.frame_start, sc.frame_end = 1, FR
order = [b[0] for b in SPANS]
def pose(tm):
    for k, name in enumerate(order):
        pb = rig.pose.bones[name]; pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0, 0, NADO["amp_rad"][name] * math.sin(2 * math.pi * NADO["freq_hz"] * tm - NADO["fase_rad"] * k))
for f in range(1, FR + 1):
    pose((f - 1) / FPS)
    for name in order: rig.pose.bones[name].keyframe_insert("rotation_euler", frame=f)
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
    bpy.ops.mesh.primitive_plane_add(size=40 * SC, location=(0, 0, -0.75 * SC)); fl = bpy.context.object
    fm = bpy.data.materials.new("Leito"); fm.use_nodes = True; TT = Tree(fm.node_tree); x, y, z = TT.pos()
    pb_ = fm.node_tree.nodes["Principled BSDF"]
    xs, ys, zs = x * (1 / SC), y * (1 / SC), z * (1 / SC)
    peb = TT.voronoi(TT.vec(xs, ys, zs), 9.0).ss(0.12, 0.3)
    TT.feed(TT.mul(TT.mix(peb, (0.09, 0.08, 0.05, 1), (0.16, 0.14, 0.09, 1)), TT.noise(TT.vec(xs, ys, zs), 2, 4) * 0.6 + 0.6), pb_.inputs["Base Color"])
    pb_.inputs["Roughness"].default_value = 0.9; fl.data.materials.append(fm)
    sc.frame_set(1)
    for pbn in order: rig.pose.bones[pbn].rotation_euler = (0, 0, 0)
    rig.animation_data_clear()
    cam, tgt = camera(50, (0, 0, 0))
    res, smp = ((640, 360), 32) if RAPIDO else ((1280, 720), 96)
    hy, hz = Y(0.12), mid(0.12)
    views = [("1-lado", (3.4, -0.08, 0.05), (0, -0.08, 0.02)), ("2-topo", (0.35, -0.08, 3.6), (0, -0.08, 0)),
             ("3-34", (2.4, 2.3, 0.75), (0, -0.1, 0))]
    for tag, loc, tg in views:
        cam.location = Vector(loc) * SC; tgt.location = Vector(tg) * SC
        render(f"{EVID}-{tag}.png", res, smp)
    cam.location = Vector((0.95 * SC, hy + 0.9 * SC, hz + 0.18 * SC)); tgt.location = (0, hy, hz)
    render(f"{EVID}-4-cabeca.png", res, smp)
    if not SEM_NADO:   # 2 s swim cycle, top view, deformation proof
        frames = os.path.join(os.path.dirname(EVID), "_nado"); os.makedirs(frames, exist_ok=True)
        cam.location = Vector((0.25, -0.08, 3.4)) * SC; tgt.location = Vector((0, -0.08, 0)) * SC
        for f in range(1, FR + 1):
            pose((f - 1) / FPS); render(os.path.join(frames, f"f{f:03d}.png"), (480, 270), 10)
