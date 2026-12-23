"""faceless_montagem.py — stage 2 of the game mesh: pieces in world space, folds inside the face, analytic weights (4 influences),
mirrored left limbs, hidden faces removed, inner cloth faces, loose threads, seam labels. Writes montagem.npz and rig.json.
Usage: python3 faceless_montagem.py --out=dir            Story: FACELESS-MONSTRO"""
import json, os, sys, ctypes as C
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy.spatial import cKDTree
import faceless_sdf as S, faceless_anatomia as A, faceless_escultura as E, faceless_detalhe as D, faceless_rig as R
from faceless_base import comprimir
from faceless_sdf import F, V, unit, sstep, perlin

B = E.OUT; T = E.TORCAO; ESP = np.array([-1, 1, 1], F)
RIG = R.construir(T); NB = len(RIG.nomes); I = RIG.i


def ler(n): return dict(np.load(os.path.join(B, n + ".npz")))


# ------------------------------------------------------------------ weights ------------------------------------------
def junta(q, J, a, b, r): w = unit(unit(a) + unit(b)); return sstep(-r, r, (q - np.asarray(J, F)) @ np.asarray(w, F)).astype(F)


def tronco(q):
    """Weights along the spine, clavicle and shoulder for points in straight space (dense)."""
    W = np.zeros((len(q), NB), F); r = q * np.column_stack([np.where(q[:, 0] >= 0, 1, -1), np.ones(len(q)), np.ones(len(q))]).astype(F); ax = r[:, 0]
    J = [(0, -.085, 5.80), (0, -.15, 6.40), (0, -.28, 7.00), (0, -.235, 8.00), (0, -.07, 8.32), (0, .06, 8.62)]; ds = [V(0, -.03, 1), V(0, -.1, 1), V(0, -.2, 1), V(0, .02, 1), V(0, .5, 1), V(0, .4, 1), V(0, .05, 1)]; rr = (.24, .26, .30, .15, .15, .11); acc = np.ones(len(q), F)
    nm = ("LowerTorso", "Spine1", "Spine2", "UpperTorso", "Neck1", "Neck2", "Head")
    for i in range(6): t = junta(q, J[i], ds[i], ds[i + 1], rr[i]) * (1 - (1 - sstep(.62, .36, ax)) * sstep(8.55, 8.28, q[:, 2]) if i >= 3 else 1); t = t if i < 5 else sstep(-.13, .05, (q[:, 1] - F(.06)) * F(.385) + (q[:, 2] - F(8.575)) * F(.923)).astype(F); W[:, I[nm[i]]] = acc * (1 - t); acc = acc * t
    W[:, I["Head"]] = acc; queixo = np.asarray(sstep(.12, .34, q[:, 1]) * sstep(8.36, 8.46, q[:, 2]), F)[:, None]; H = np.zeros(NB, F); H[I["Head"]] = 1; return W * (1 - queixo) + H * queixo, r


def mover(W, de, para, t, lado):
    """Moves the fraction t of what is on bones `de` to the side bone `para` (Right/Left by lado)."""
    tot = W[:, [I[d] for d in de]].sum(1) * t
    for d in de: W[:, I[d]] *= (1 - t)
    for s, P in ((1, "Right"), (-1, "Left")): m = lado == s; W[m, I[(P if para[0] != "*" else "") + para.lstrip("*") + ("" if para[0] != "*" else P[0])]] += tot[m]


def pesos(v, roupa=None, n=None):
    """roupa: None (skin), 'casaco' or 'calca'."""
    c = D.Corpo(v, n if n is not None else np.zeros_like(v), T); q = c.q; lado = c.lado; W, r = tronco(q); ax, y, z = r.T; col_ = ("LowerTorso", "Spine1", "Spine2", "UpperTorso")
    braco = c.em("braco", "antebraco", "palma", *A.DEDOS) if roupa != "calca" else np.zeros(len(v), bool); perna = c.em("coxa", "canela", "pe", "artelhos", "calcanhar") | ((roupa == "calca") & (z < 5.4))
    if roupa != "calca":
        cl = np.asarray(sstep(.26, .72, ax) * sstep(6.95, 7.55, z), F) * .85; mover(W, col_, "Shoulder", cl, lado); om = np.maximum(junta(r, A.SHO, V(1, 0, -.15), A.ARM.w, .17), 0) * np.where(braco, 1, sstep(.70, .90, ax) * sstep(6.3, 6.9, z)); om = np.where(c.em("antebraco", "palma", *A.DEDOS), 1, om)
        mover(W, ("Shoulder",) if 0 else col_ + ("RightShoulder", "LeftShoulder"), "UpperArm", om, lado)
        if braco.any():
            te = junta(r, A.ELB, A.ARM.w, A.FORE.w, .12) * braco; mover(W, ("RightUpperArm", "LeftUpperArm"), "LowerArm", te, lado); tw = junta(r, A.WRI, A.FORE.w, A.HDIR, .10) * (braco if roupa is None else 0); mover(W, ("RightLowerArm", "LeftLowerArm"), "Hand", tw, lado)
        if roupa is None and c.em("palma", *A.DEDOS).any(): dedos(W, c, r, lado)
    if perna.any():
        th = np.asarray(sstep(5.32, 4.92, z) * sstep(.0, .11, ax), F) * perna; mover(W, col_, "UpperLeg", th, lado); tk = junta(r, A.KNEE, A.THIGH.w, A.SHIN.w, .14) * perna; mover(W, ("RightUpperLeg", "LeftUpperLeg"), "LowerLeg", tk, lado)
        if roupa is None: pe = np.asarray(sstep(.56, .34, z - .12 * np.clip(-y - .10, 0, .3)), F) * perna; mover(W, ("RightLowerLeg", "LeftLowerLeg"), "Foot", pe, lado); mover(W, ("RightFoot", "LeftFoot"), "Toes", junta(r, A.BALL, A.BALL - A.ANK * V(1, 1, .4), A.TOE - A.BALL, .10) * perna, lado)
    if roupa == "casaco":
        ab = np.asarray(sstep(7.15, 6.50, z) * sstep(.86, .66, ax), F) * .92 * ~braco; fr = np.asarray(sstep(-.22, -.02, y), F); mover(W, col_, "*CoatF", ab * fr, lado); mover(W, col_, "*CoatB", np.where(ab * fr < 1, ab * (1 - fr) / np.maximum(1 - ab * fr, 1e-6), 0), lado)
    return W


def dedos(W, c, r, lado):
    T0 = {}; pl = c.em("palma"); dist = {}
    for d in A.DEDOS:
        J, fr = A.eixo_dedo(d); own = c.em(d); T0[d] = junta(r, J[0], (J[0] - A.WRI) if d != "Thumb" else A.HDIR, J[1] - J[0], .085 if d != "Thumb" else .10); e = unit(J[0] - A.WRI); x = r - J[0].astype(F); dist[d] = np.where(own, 0, np.where(pl, np.linalg.norm(x - np.outer(np.clip(x @ e.astype(F), -9, 9), e).astype(F), axis=1), 9))
    M = np.exp(-(np.column_stack([dist[d] for d in A.DEDOS]) / .085) ** 2); M /= np.maximum(M.sum(1, keepdims=True), 1.0)
    for k, d in enumerate(A.DEDOS):
        J, fr = A.eixo_dedo(d); t = T0[d] * M[:, k].astype(F); t = np.where(c.em(d), np.maximum(t, sstep(-.02, .10, (r - J[0].astype(F)) @ unit(J[1] - J[0]).astype(F))), t); restante = 1 - sum(W[:, I[P + x + "1"]] for x in A.DEDOS for P in ("Right", "Left")); t = np.clip(t / np.maximum(restante, 1e-4), 0, 1) if k else t; mover(W, ("RightHand", "LeftHand"), d + "1", t.astype(F), lado)
    for d in A.DEDOS:
        J, fr = A.eixo_dedo(d)
        for i in range(1, len(J) - 1): mover(W, ("Right%s%d" % (d, i), "Left%s%d" % (d, i)), "%s%d" % (d, i + 1), junta(r, J[i], J[i] - J[i - 1], J[i + 1] - J[i], .040), lado)


def finalizar(W, f, n, voltas):
    A_ = S.adjacencia(f, n)
    for _ in range(voltas): W = W * F(.5) + F(.5) * np.asarray(A_ @ W)
    return quatro(W)


def quatro(W):
    k = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, k, 1); w[w < .012] = 0; w /= w.sum(1, keepdims=True); return k.astype(np.int16), w.astype(F)


# ------------------------------------------------------------------ the face -------------------------------------------
def pontas(v, lado):
    """Heights of the two ends of the slit = just beyond the lowest and highest split vertex pair."""
    q = S.torcer(v.astype(F), T); m = np.nonzero((np.abs(q[:, 0]) < 2.5e-3) & (q[:, 1] > .2) & (q[:, 2] > 8.55) & (q[:, 2] < 9.80))[0]; dd, _ = cKDTree(v[m]).query(v[m], k=2); par = dd[:, 1] < 1e-4; z = np.sort(q[m][:, 2]); a, b = q[m][par][:, 2].min(), q[m][par][:, 2].max(); return z[z < a - 1e-3].max(), z[z > b + 1e-3].min()


def abas(v, lado):
    """Face flap weights on the outer skin: almond profile along the slit (round at the top), quadratic Bezier split between the 3 bones (no corners)."""
    q = S.torcer(v.astype(F), T); x, y, z = q.T; z0, z1 = pontas(v, lado); s = np.where(lado != 0, lado, np.sign(x)); t = np.clip((z - z0) / (z1 - z0), 0, 1); g = np.clip(np.sin(np.pi * t), 0, 1) ** (.72 - .20 * np.asarray(sstep(.55, 1.0, t))) * (1 - sstep(.015, .44, np.abs(x))) * sstep(.30, .50, y); W = np.zeros((len(v), NB), F)
    for i, h in enumerate((t ** 2, 2 * t * (1 - t), (1 - t) ** 2)):
        for sg, L in ((1, "R"), (-1, "L")): W[:, I["Face%s%d" % (L, i + 1)]] = np.where(s == sg, h * g, 0)
    return W


# profile of the opened face from the lip to the throat: x (1 = lip), depth (0 lip .. 1 throat), follows the flap (1 lip .. 0 skull)
PERFIL = np.array([(1.00, .000, 1.00), (.978, -.022, 1.00), (.935, -.006, 1.00), (.955, .240, .90), (.735, .110, .76), (.750, .410, .60), (.505, .270, .46), (.490, .620, .32), (.255, .470, .20), (.20, .800, .07), (.0, .960, .0)])


def refinar_labio(v, f, lado, acima=0):
    """Splits every edge of the slit (above the height `acima`) once; the new points lie on a smooth curve through the old ones, equal on both sides, so the
    opened rim is round and the closed face stays watertight."""
    from scipy.interpolate import CubicSpline
    q = S.torcer(v.astype(F), T); lab = (np.abs(q[:, 0]) < 2.5e-3) & (q[:, 1] > .2) & (q[:, 2] > 8.58) & (q[:, 2] < 9.78); e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); quem = np.tile(np.arange(len(f)), 3); s = np.sort(e, 1); _, inv, ct = np.unique(s, axis=0, return_inverse=True, return_counts=True); m = (ct[inv.ravel()] == 1) & lab[e].all(1) & (q[e, 2].min(1) > acima)
    z, i = np.unique(np.round(q[lab, 2], 4), return_index=True); y = CubicSpline(z, q[lab, 1][i]); nv, nl, nf = [v], [lado], [f.copy()]; n = len(v); sf = nf[0]
    for (a, b), t in zip(e[m], quem[m]):
        zm = (q[a, 2] + q[b, 2]) / 2; p = S.destorcer(np.array([[0, float(y(zm)), zm]], F), T); nv.append(p); l = np.sign(q[sf[t]].mean(0)[0]); nl.append(np.array([l], lado.dtype)); c = [x for x in f[t] if x != a and x != b][0]; sf[t] = [a, n, c]; nf.append(np.array([[n, b, c]], f.dtype)); n += 1
    print("lip", int(m.sum()), "edges split"); return np.vstack(nv).astype(v.dtype), np.vstack(nf), np.concatenate(nl)


def dobras_rosto(cab, Wc, fino=False):
    """Layered folds behind the lips, modelled in the opened pose and brought back to rest through the inverse of the skinning."""
    Mx = RIG.mundo(R.ABERTO); v, lado = cab["v"], cab["lado"]; q = S.torcer(v.astype(F), T); saida = []
    for s in (1, -1):
        nl = (np.abs(q[:, 0]) < 2.5e-3) & (q[:, 1] > .2) & (q[:, 2] > 8.58) & (q[:, 2] < 9.78); m = np.nonzero(nl & (lado == s))[0]; o = np.nonzero(nl & (lado == -s))[0]; so = np.linalg.norm(v[o][:, None] - v[m][None], axis=2).min(1) > 1e-4; m = np.r_[m, o[so]]; m = m[np.argsort(q[m, 2])]; P0 = q[m].astype(float); W0 = Wc[m]
        if fino: u = np.linspace(0, len(m) - 1, 260); a = np.minimum(u.astype(int), len(m) - 2); t = (u - a)[:, None]; P0 = P0[a] * (1 - t) + P0[a + 1] * t; W0 = W0[a] * (1 - t) + W0[a + 1] * t
        P0 = S.destorcer(P0.astype(F), T).astype(float); ref = R.Rig.pele; H = np.zeros(NB); H[I["Head"]] = 1; gl = W0[:, [I["Face%s%d" % (c, i)] for c in "RL" for i in (1, 2, 3)]].sum(1); k = np.arange(NB)[None].repeat(len(P0), 0); Po = RIG.pele(P0, k, W0, Mx); Pc = (Po + 0); n_u = len(P0)
        meio = S.destorcer(np.column_stack([np.zeros(n_u), P0[:, 1], P0[:, 2]]).astype(F), T)[:, 0]; a_ = np.abs(Po[:, 0] - meio); fundo = .92 * (a_ / .48) ** .55; pf = PERFIL
        if fino: x = np.linspace(0, len(pf) - 1, 300); pf = np.column_stack([S.catmull(PERFIL, 34)[np.linspace(0, S.catmull(PERFIL, 34).shape[0] - 1, 300).astype(int)]])
        nv = len(pf); vv = np.linspace(0, len(PERFIL) - 1, nv); G = np.empty((n_u, nv, 3)); WW = np.empty((n_u, nv, NB), F)
        for j, (X, dp, g) in enumerate(pf):
            fv = vv[j]; on = min(1, max(0, (fv - 1.2) / 1.5)); zz = P0[:, 2]; X2 = X + on * (1 if X > .02 else 0) * .055 * np.sin(zz * 8.0 + fv * 2.1 + s); d2 = dp + on * .035 * np.sin(zz * 6.1 - fv * 1.7 + 2 * s)
            G[:, j] = np.column_stack([meio + s * X2 * a_, Po[:, 1] - d2 * fundo, Po[:, 2] + (9.17 - Po[:, 2]) * .10 * dp]); WW[:, j] = W0 * g + H * (1 - W0.sum(1, keepdims=True) * g) if False else (W0 * g + H[None] * (1 - g))
        P = G.reshape(-1, 3); Wd = WW.reshape(-1, NB); f = []
        for i in range(n_u - 1):
            a = i * nv + np.arange(nv - 1); q4 = np.column_stack([a, a + 1, a + nv + 1, a + nv]); f.append(q4 if s > 0 else q4[:, ::-1])
        f = np.vstack(f); f = np.vstack([f[:, [0, 1, 2]], f[:, [0, 2, 3]]]); saida.append(dict(aberto=P, W=Wd, f=f, uv=np.column_stack([np.repeat(np.linspace(0, 1, n_u), nv), np.tile(vv / (len(PERFIL) - 1), n_u)]), lado=s, borda=P0, v_=np.tile(vv, n_u) * np.repeat(np.clip(a_ / .10, 0, 1), nv)))
    return saida


def pintar_dobras(P, f, uu, vv, prof, lado):
    """High-poly folds: wrinkles across the layers, strings along them, wet, cold, almost black grey (no pink: it must never read as flesh); only the pale rim keeps the colour of the skin."""
    from faceless_detalhe import col, mix, dobras, gs
    n = S.normais(P.astype(F), f); Q = P.astype(F) + F(lado * 5.0); cr = .5 - .5 * np.cos((vv - 1) * np.pi); cr = np.where(vv < 2, 1, cr).astype(F); z = P[:, 2].astype(F); en = dobras(z + .05 * np.sin(vv * 2.0) + .018 * perlin(Q * F(9), 501), .040, 502, Q, .55); en2 = dobras(z, .0145, 503, Q, .8); lo = S.crista(np.column_stack([vv * 1.6, z * 1.4, np.full(len(z), lado * 3.0)]), 504, 3, .5, 2.2); k = sstep(.4, 2.6, vv) * (1 - .6 * sstep(7.5, 10, vv))
    solto = np.clip(.35 + 1.1 * perlin(Q * F(6), 509), .05, 1); d = ((en - .75) * .0050 * solto + (en2 - .75) * .0016 * solto + (lo - .45) * .0135) * k + .0024 * S.fbm(Q * F(14), 505, 3); c = np.zeros((len(P), 3), F); st = [(0, (126, 119, 114)), (.06, (116, 111, 108)), (.12, (72, 75, 79)), (.20, (65, 70, 76)), (.30, (47, 51, 56)), (.40, (60, 65, 71)), (.50, (35, 38, 42)), (.60, (41, 45, 50)), (.70, (15, 17, 19)), (.80, (13, 15, 17)), (.90, (4, 5, 6)), (1, (2, 2, 3))]; x = np.clip(prof + .05 * S.fbm(Q * F(5), 506, 3), 0, 1); T_ = np.array([s[0] for s in st]); C_ = np.array([col(*s[1]) for s in st])
    for i in range(3): c[:, i] = np.interp(x, T_, C_[:, i])
    c = c * (.62 + .62 * cr)[:, None]; c = mix(c, c * F(.55), .35 * (1 - en) * k * solto); c = mix(c, c * F(.5), .6 * (1 - lo) ** 1.5 * k); c = mix(c, col(84, 90, 97), .30 * sstep(.75, 1, cr) * sstep(.45, .9, lo) * (1 - prof)); ve = gs(S.crista(Q * np.array([3, 3, 5], F), 507, 2, .5, 1.0) - 1, .10); c = mix(c, col(22, 25, 30), .5 * ve * (1 - prof)); c = mix(c, np.repeat((c @ np.array([.2126, .7152, .0722], F))[:, None], 3, 1), .5 * sstep(.07, .15, prof)); r = .36 + .12 * S.fbm(Q * F(8), 508, 3) - .07 * cr + .20 * sstep(.75, 1, prof)
    return (P + n * d[:, None]).astype(F), np.clip(c, .0008, .9).astype(F), np.clip(r, .13, .7).astype(F)


def dentro(P, v, f, folga):
    """Pushes points that are closer than `folga` to the surface (or outside it) to the inner side."""
    vv = np.vstack([v[f].mean(1), v[f] .reshape(-1, 3) * .6 + np.repeat(v[f].mean(1), 3, 0) * .4]); nn = nface(v, f); nn = np.vstack([nn, np.repeat(nn, 3, 0)]); d, i = cKDTree(vv).query(P, k=4); s = np.einsum("nkj,nkj->nk", P[:, None] - vv[i], nn[i]); w = 1 / (d + .01) ** 2; w /= w.sum(1, keepdims=True); s = (s * w).sum(1); n = (nn[i] * w[..., None]).sum(1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    return P - n * np.clip(s + folga, 0, .25)[:, None]


def repouso(P, W, pele_, folga):
    """Rest position of points modelled in the opened pose (inverse of the blended matrix), kept inside the head both closed and opened.
    pele_: dict(v, f, wi, wv) of the outer skin; folga: clearance per point. -> opened, rest, influences"""
    k, w = quatro(W); Mx = RIG.mundo(R.ABERTO); M = np.einsum("nk,nkij->nij", w.astype(float), Mx[k]); va = RIG.pele(pele_["v"].astype(float), pele_["wi"], pele_["wv"], Mx)
    for _ in range(4): P = dentro(P, va, pele_["f"], folga); r = np.linalg.solve(M[:, :3, :3], (P - M[:, :3, 3])[..., None])[..., 0]; r = dentro(r, pele_["v"].astype(float), pele_["f"], folga); P = (M[:, :3, :3] @ r[..., None])[..., 0] + M[:, :3, 3]
    return P, r, k, w


# ------------------------------------------------------------------ visibility ------------------------------------------
def visivel(o, n, tri, nd=140, faixa=None):
    i = np.arange(nd) + .5; ph = np.arccos(1 - 2 * i / nd); th = np.pi * (1 + 5 ** .5) * i; d = np.ascontiguousarray(np.column_stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)]), F); d = d if faixa is None else np.ascontiguousarray(d[(d[:, 2] > np.sin(np.radians(faixa[0]))) & (d[:, 2] < np.sin(np.radians(faixa[1])))]); nd = len(d); o, n, tri = [np.ascontiguousarray(a, F) for a in (o, n, tri)]; out = np.zeros(len(o), F); p = lambda a: a.ctypes.data_as(C.POINTER(C.c_float)); S.nucleo().visivel(p(o), p(n), len(o), p(tri), len(tri), p(d), nd, p(out)); return out


def nface(v, f): n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


TETO = 17980        # triangles of the whole monster


def borda_livre(f, nv):
    """1 on the free edges of the cloth (hems, holes): there both sides almost meet, so no gap shows between them."""
    e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True); o = np.zeros(nv); o[u[c == 1].ravel()] = 1; return o


def verso_visivel(P, n, corpo):
    """How exposed the inner side of every cloth face is, from the heights a player looks from, taking the worst of
    the rest pose and of the key poses (poses.json of an earlier run)."""
    p = P[n]; f = p["f"]; nf = nface(p["v"], f); olho = dict(nd=260, faixa=(-55, 30)); vis = visivel(p["v"][f].mean(1) - nf * .006, -nf, corpo, **olho); arq = os.path.join(B, "poses.json")
    for pose in (json.load(open(arq)).values() if os.path.exists(arq) else ()):
        M = RIG.mundo(pose); pos = lambda q: RIG.pele(P[q]["v"].astype(float), P[q]["wi"], P[q]["wv"], M); c = np.vstack([pos(q)[P[q]["f"]].reshape(-1, 9) for q in ("tronco", "mao", "pe", "cabeca", "mao_L", "pe_L", "casaco", "calca")]); v = pos(n); nf = nface(v, f); vis = np.maximum(vis, visivel(v[f].mean(1) - nf * .006, -nf, c, **olho))
    return vis


def vizinhas(f, sel, voltas=1):
    """Grows a face selection by vertex neighbours."""
    for _ in range(voltas): u = np.zeros(f.max() + 1, bool); u[f[sel]] = True; sel = u[f].any(1)
    return sel


def maioria(f, r, voltas=3):
    """Smooths face labels by the vote of the faces that share an edge."""
    e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); k = e[:, 0].astype(np.int64) * (f.max() + 1) + e[:, 1]; o = np.argsort(k); par = np.nonzero(k[o][1:] == k[o][:-1])[0]; a, b = o[par] % len(f), o[par + 1] % len(f); area = None
    for _ in range(voltas): s = r * 1.2; np.add.at(s, a, r[b]); np.add.at(s, b, r[a]); r = np.where(s >= 0, 1.0, -1.0)
    return r


# ------------------------------------------------------------------ assembly ---------------------------------------------
def compactar(p):
    """Drops unused vertices."""
    us = np.unique(p["f"]); mp = np.full(len(p["v"]), -1); mp[us] = np.arange(len(us)); p["f"] = mp[p["f"]]
    for k in ("v", "wi", "wv"): p[k] = p[k][us]
    return p


def espelhar(p):
    """Left limb from the right one: mirrored in straight space, warped again (so it is not an exact copy), same UVs."""
    q = S.torcer(p["v"].astype(F), T) * ESP; v = S.destorcer(q, T); troca = np.array([I[n.replace("Right", "Left")] for n in RIG.nomes]); return dict(v=v, f=p["f"][:, ::-1].copy(), wi=troca[p["wi"]].astype(np.int16), wv=p["wv"].copy(), rot=p["rot"] * 0 - 1, fonte=np.arange(len(p["f"])), espelho=True)


def dedo_de(c, f):
    """1 = palm, 3..7 = finger: every finger gets its own two strips."""
    k = np.ones(len(f))
    for i, d in enumerate(A.DEDOS): k[maioria(f, np.where(c.em(d), 1.0, -1.0), 2) > 0] = 3 + i
    return k


def rotulo_mao(v, f):
    c = D.Corpo(v[f].mean(1).astype(F), nface(v, f).astype(F), T); r = c.r; nl = c.n; g = np.zeros(len(f), F); m = c.em("palma"); g[m] = (r[m] - A.WRI.astype(F)) @ A.HN.astype(F) + .02 + .05 * (nl[m] @ A.HN.astype(F))
    for mb, nm in ((A.FORE, "antebraco"), (A.ARM, "braco")):
        m = c.em(nm); w = mb.w; N_ = unit(A.HN - w * (A.HN @ w)).astype(F); x = r[m] - mb.A.astype(F); g[m] = x @ N_
    for d in A.DEDOS:
        J, fr = A.eixo_dedo(d)
        for i in range(len(J) - 1): m = c.em("%s%d" % (d, i)); g[m] = (r[m] - J[i].astype(F)) @ fr[i][1].astype(F)
    s = (r - A.WRI.astype(F)) @ A.FORE.w.astype(F); return maioria(f, np.where(g >= 0, 1.0, -1.0), 4) * np.where(maioria(f, np.where(s > -.10, 1.0, -1.0), 3) > 0, dedo_de(c, f), 2)


def rotulo_pe(v, f):
    c = D.Corpo(v[f].mean(1).astype(F), nface(v, f).astype(F), T); r = c.r; t = np.clip((r[:, 1] + .05) / .45, 0, 1) * np.asarray(sstep(.60, .35, r[:, 2])); d = np.column_stack([np.zeros(len(f)), 1 - t, t]); d /= np.linalg.norm(d, axis=1, keepdims=True); return maioria(f, np.where((c.n * d).sum(1) + .15 * np.sign(r[:, 2] - .10) * t >= 0, 1.0, -1.0), 5) * np.where(maioria(f, np.where(r[:, 2] < .66, 1.0, -1.0), 3) > 0, 1, 2)


def fiapos(p, pal, rng, total, comp, larg, material):
    """Cards with loose threads hanging from the torn borders (geometry on both sides)."""
    v, f = p["v"], p["f"]; e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, ct = np.unique(e, axis=0, return_counts=True); b = u[ct == 1]; mei = v[b].mean(1); L = np.linalg.norm(v[b[:, 0]] - v[b[:, 1]], axis=1); w = L * pal(S.torcer(mei.astype(F), T)); w = w / w.sum(); vs, fs, uv, wi, wv, ns = [], [], [], [], [], []
    A_ = S.normais(v.astype(F), f)
    for i in rng.choice(len(b), total, replace=False, p=w):
        a, c = v[b[i, 0]], v[b[i, 1]]; t = unit(c - a); d = unit(V(rng.normal(0, .22), rng.normal(0, .22), -1) + .35 * A_[b[i, 0]]); la = rng.uniform(*larg); co = rng.uniform(*comp); m = mei[i] + V(0, 0, .02); cel = rng.integers(0, 4); u0, u1 = cel / 4 + .01, (cel + 1) / 4 - .01; u0, u1 = (u0, u1) if rng.random() < .5 else (u1, u0); v0, v1 = (material + 1) / 3 - .01, material / 3 + .01; k = len(vs) * 8; nc = np.cross(t, d); nn = A_[b[i, 0]]; nn = unit(nn + .4 * unit(nc) * (1 if nc @ nn > 0 else -1)) * (1 if nc @ nn > 0 else -1)
        vs.append([m - t * la / 2, m + t * la / 2, m + t * la * .42 + d * co, m - t * la * .42 + d * co] * 2); uv.append([(u0, v0), (u1, v0), (u1, v1), (u0, v1)] * 2); ns.append([nn] * 4 + [-nn] * 4); fs += [(k, k + 1, k + 2), (k, k + 2, k + 3), (k + 4, k + 6, k + 5), (k + 4, k + 7, k + 6)]; wi.append(np.repeat(p["wi"][b[i, 0]][None], 8, 0)); wv.append(np.repeat(p["wv"][b[i, 0]][None], 8, 0))
    return dict(v=np.array(vs).reshape(-1, 3), f=np.array(fs), uv=np.array(uv).reshape(-1, 2), wi=np.vstack(wi), wv=np.vstack(wv), n=np.array(ns, F).reshape(-1, 3))


if __name__ == "__main__":
    P = {}; Q = lambda n: S.destorcer(comprimir(ler("red_" + n)["v"], n, True), T); RIG.salvar(os.path.join(B, "rig.json"))
    # skin
    for n, rot in (("mao", rotulo_mao), ("pe", rotulo_pe)):
        v, f = Q(n), ler("red_" + n)["f"]; wi, wv = finalizar(pesos(v, None, S.normais(v, f)), f, len(v), 1); P[n] = dict(v=v, f=f, wi=wi, wv=wv, rot=rot(v, f))
    v, f = Q("tronco"), ler("red_tronco")["f"]; wi, wv = finalizar(pesos(v, None, S.normais(v, f)), f, len(v), 1); c = S.torcer(v[f].mean(1).astype(F), T); P["tronco"] = dict(v=v, f=f, wi=wi, wv=wv, rot=maioria(f, np.where(c[:, 1] > -.10 - .10 * sstep(6.4, 7.2, c[:, 2]), 1.0, -1.0), 3))
    # head + folds
    d = ler("red_cabeca"); v, f, lado = refinar_labio(Q("cabeca"), d["f"], d["lado"]); v, f, lado = refinar_labio(v, f, lado, pontas(v, lado)[1] - .115); W = tronco(S.torcer(v, T))[0]; ab = abas(v, lado); ga = ab.sum(1, keepdims=True); W = W * (1 - ga) + ab; wi, wv = quatro(W); cx = S.torcer(v[f].mean(1).astype(F), T)[:, 0]; P["cabeca"] = dict(v=v, f=f, wi=wi, wv=wv, rot=np.where(cx >= 0, 1.0, -1.0)); cab = dict(v=v, lado=lado); folga = lambda vv: np.interp(vv, [0, 1, 2, 3], [0, .007, .020, .045]) - 1e-3 * (vv <= 0)
    for k, x in enumerate(dobras_rosto(cab, W)): ab_, r, wi, wv = repouso(x["aberto"], x["W"], P["cabeca"], folga(x["v_"])); b0 = np.arange(len(x["borda"])) * len(PERFIL); r[b0] = x["borda"]; ab_[b0] = RIG.pele(r[b0], wi[b0], wv[b0], RIG.mundo(R.ABERTO)); P["dobras" + "RL"[k]] = dict(v=r.astype(F), f=x["f"], wi=wi, wv=wv, rot=np.full(len(x["f"]), 5.0 + k), uv=x["uv"], aberto=ab_.astype(F))
    fim = {k: np.arange(len(P[k]["v"]) // len(PERFIL)) * len(PERFIL) + len(PERFIL) - 1 for k in ("dobrasR", "dobrasL")}; meio = (P["dobrasR"]["v"][fim["dobrasR"]] + P["dobrasL"]["v"][fim["dobrasL"]]) / 2
    for k, s in (("dobrasR", -1), ("dobrasL", 1)): p = P[k]; j = fim[k]; p["v"][j] = meio + np.array([s * .012, 0, 0], F); p["aberto"][j] = RIG.pele(p["v"][j].astype(float), p["wi"][j], p["wv"][j], RIG.mundo(R.ABERTO))      # the two sides overlap at the bottom: nobody sees through the head
    for k, x in enumerate(dobras_rosto(cab, W, True)): ab_ = repouso(x["aberto"], x["W"], P["cabeca"], folga(x["v_"]))[0]; vv_ = x["uv"][:, 1] * (len(PERFIL) - 1); pv, pc, pr = pintar_dobras(ab_, x["f"], x["uv"][:, 0], vv_.astype(F), x["uv"][:, 1].astype(F), x["lado"]); np.savez(os.path.join(B, "dobras_alta_%s.npz" % "RL"[k]), v=pv, f=x["f"], cor=pc, rug=pr)
    # cloth
    for n in ("casaco", "calca"):
        d = ler("red_" + n); v, f = d["v"], d["f"]; wi, wv = finalizar(pesos(v, n, S.normais(v, f)), f, len(v), 4); c = D.Corpo(v[f].mean(1).astype(F), nface(v, f).astype(F), T); q = c.q
        if n == "casaco":
            br = c.em("braco", "antebraco", "palma"); s = np.where(q[:, 0] > 0, 1, -1); tt = [c.limb(m)[1] for m in (A.ARM, A.FORE)]; an = np.where(c.em("braco"), tt[0], tt[1]); fr = maioria(f, np.where(q[:, 1] > -.06, 1.0, -1.0), 3); mg = maioria(f, np.where(br, 1.0, -1.0), 4) > 0; meia = maioria(f, np.where(np.cos(an - .9) > 0, 1.0, -1.0), 4); eixo_ = np.where(fr > 0, q[:, 0] > .075, q[:, 0] > 0); rot = np.where(mg, 10 * s + meia, fr * (1 + (maioria(f, np.where(eixo_, 1.0, -1.0), 3) > 0)))      # panels: placket and back seam are real seams
        else: rot = maioria(f, np.where(q[:, 1] > np.interp(q[:, 2], [1.5, 2.76, 5.1], [.0, .09, -.03]), 1.0, -1.0), 4) * np.where(maioria(f, np.where(q[:, 2] > 4.78, 1.0, -1.0), 4) > 0, 1, np.where(q[:, 0] > 0, 2, 3))
        P[n] = dict(v=v, f=f, wi=wi, wv=wv, rot=rot)
    d = ler("metal_baixa"); cas = P["casaco"]; arv = cKDTree(cas["v"]); v = d["v"]; wi = np.empty((len(v), 4), np.int16); wv = np.empty((len(v), 4), F)
    for i in range(len(d["nomes"])):
        m = d["peca"] == i; nm = str(d["nomes"][i]); pn, ar = (P["calca"], cKDTree(P["calca"]["v"])) if nm.startswith("corda") else (cas, arv); _, j = ar.query(v[m]) if nm.startswith(("dragona", "corda")) and nm != "corda_no" else ar.query(v[m].mean(0)); wi[m], wv[m] = pn["wi"][j], pn["wv"][j]
        if nm.startswith("dragona"):      # a strap is stiff: its tip follows the shoulder more than the arm
            W = np.zeros((m.sum(), NB), F); np.add.at(W, (np.arange(len(W))[:, None], wi[m]), wv[m]); ax = np.abs(v[m][:, 0]).reshape(-1, 5); i0 = np.maximum((ax < .74).sum(0) - 1, 0); W = W.reshape(-1, 5, NB); ref = W[i0, np.arange(5)][None]; k = (.80 * sstep(.62, .82, ax))[..., None]; wi[m], wv[m] = quatro((W * (1 - k) + ref * k).reshape(-1, NB))
    P["metal"] = dict(v=v, f=d["f"], wi=wi, wv=wv, uv=d["uv"], rot=20.0 + d["peca"][d["f"][:, 0]], copia=d["copia"][d["peca"][d["f"][:, 0]]], origem=np.array([i if not d["copia"][i] else min(j for j in range(len(d["nomes"])) if d["nomes"][j] == d["nomes"][i] and not d["copia"][j]) for i in range(len(d["nomes"]))])[d["peca"][d["f"][:, 0]]])
    # what the cloth hides disappears; the inner side of the cloth appears where it can be seen
    tri = lambda *n: np.vstack([P[k]["v"][P[k]["f"]].reshape(-1, 9) for k in n]); panos = tri("casaco", "calca")
    for n, minimo in (("tronco", .070), ("mao", .055), ("pe", .055), ("cabeca", .010)):
        p = P[n]; nf = nface(p["v"], p["f"]); vis = visivel(p["v"][p["f"]].mean(1) + nf * .004, nf, panos); k = vizinhas(p["f"], vis > minimo, 1); a = len(k); p["f"], p["rot"] = p["f"][k], p["rot"][k]; compactar(p); E.diz(n, a, "->", int(k.sum()))
    for n in ("mao", "pe"): P[n + "_L"] = espelhar(P[n])
    corpo = tri("tronco", "mao", "pe", "cabeca", "mao_L", "pe_L", "casaco", "calca")
    verso = {n: verso_visivel(P, n, corpo) for n in ("casaco", "calca")}; livre = TETO - 352 - sum(len(p["f"]) for p in P.values()); corte = max(.035, np.sort(np.concatenate(list(verso.values())))[::-1][livre]); E.diz("inner faces: room for", livre, "least visible kept %.3f" % corte)
    for n in ("casaco", "calca"):
        p = P[n]; k = verso[n] > corte; src = np.nonzero(k)[0]; vn = S.normais(p["v"].astype(F), p["f"]) * (1 - .72 * borda_livre(p["f"], len(p["v"])))[:, None].astype(F); f2 = p["f"][src]; us = np.unique(f2); mp = np.full(len(p["v"]), -1); mp[us] = np.arange(len(us)); P[n + "_dentro"] = dict(v=p["v"][us] - vn[us] * F(.010), f=mp[f2][:, ::-1].copy(), wi=p["wi"][us], wv=p["wv"][us], rot=np.full(len(src), -1.0), fonte=src, orig=us); E.diz(n, "inner faces", len(src), "of", len(k))
    rng = np.random.default_rng(3); hem = lambda q: ((q[:, 2] < 7.02) & (np.abs(q[:, 0]) < .8)) * 1.0 + (np.abs(q[:, 0]) > 1.3) * 1.5 + ((q[:, 1] < -.2) & (np.abs(q[:, 0]) < .4)) * .6 + .02; cards = [fiapos(P["casaco"], hem, rng, 44, (.10, .34), (.07, .15), 0), fiapos(P["calca"], lambda q: (q[:, 2] < 3.2) * 1.0 + .01, rng, 24, (.12, .40), (.07, .15), 1)]
    m = P["metal"]; dr = np.isin(np.round(m["rot"]).astype(int) - 20, [i for i, x in enumerate(ler("metal_baixa")["nomes"]) if str(x).startswith("dragona")]); q0 = dict(v=m["v"], f=m["f"][dr], wi=m["wi"], wv=m["wv"]); cards.append(fiapos(q0, lambda q: (np.abs(q[:, 0]) > .93) * 1.0 + 1e-4, rng, 14, (.13, .20), (.08, .12), 2))
    pt = np.isin(np.round(m["rot"]).astype(int) - 20, [i for i, x in enumerate(ler("metal_baixa")["nomes"]) if str(x) == "corda_ponta"]); q1 = dict(v=m["v"], f=m["f"][pt], wi=m["wi"], wv=m["wv"]); fim = [m["v"][m["f"][np.round(m["rot"]).astype(int) - 20 == i]].reshape(-1, 3)[:, 2].min() for i, x in enumerate(ler("metal_baixa")["nomes"]) if str(x) == "corda_ponta"]; cards.append(fiapos(q1, lambda q: np.max([np.abs(q[:, 2] - z) < .03 for z in fim], 0) * 1.0 + 1e-5, rng, 6, (.07, .13), (.05, .08), 2)); k = np.cumsum([0] + [len(x["v"]) for x in cards]); P["fiapos"] = {**{a: np.vstack([x[a] for x in cards]) for a in ("v", "uv", "wi", "wv", "n")}, "f": np.vstack([x["f"] + a for x, a in zip(cards, k)])}; P["fiapos"]["rot"] = np.zeros(len(P["fiapos"]["f"]))
    for n, p in P.items():
        if n in ("casaco_dentro", "calca_dentro", "fiapos"): continue
        base = p["aberto"] if "aberto" in p else p["v"]; g = np.unique(np.round(p["v"] / 2e-4).astype(np.int64), axis=0, return_inverse=True)[1].ravel() if n == "cabeca" else np.arange(len(base)); fc = np.cross(base[p["f"][:, 1]] - base[p["f"][:, 0]], base[p["f"][:, 2]] - base[p["f"][:, 0]]); N_ = np.zeros((g.max() + 1, 3))
        for k in range(3): np.add.at(N_, g[p["f"][:, k]], fc)
        nn = N_[g]; p["n"] = (nn / (np.linalg.norm(nn, axis=1, keepdims=True) + 1e-12)).astype(F)
        if n == "metal": p["n"] = S.normais(p["v"].astype(F), p["f"]).astype(F)
    for n in ("casaco", "calca"): q = P[n + "_dentro"]; q["n"] = -P[n]["n"][q.pop("orig")]
    for k in range(2): q = P["dobras" + "RL"[k]]; k_, w_ = q["wi"], q["wv"]; Mx = RIG.mundo(R.ABERTO); Mb = np.einsum("nk,nkij->nij", w_.astype(float), Mx[k_])[:, :3, :3]; q["n_aberto"] = q["n"].copy(); q["n"] = np.einsum("nji,nj->ni", Mb, q["n"].astype(float)).astype(F)      # opened normals taken back to rest
    tot = sum(len(p["f"]) for p in P.values()); E.diz("TRIS", {n: len(p["f"]) for n, p in P.items()}, "total", tot); np.savez(os.path.join(B, "montagem.npz"), **{"%s|%s" % (n, k): v for n, p in P.items() for k, v in p.items()})
