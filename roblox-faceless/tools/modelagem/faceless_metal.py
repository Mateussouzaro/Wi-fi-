"""faceless_metal.py — brass pieces of the uniform (buttons, badge, epaulettes) and the cord that holds the trousers up, as parametric
surfaces laid on the simulated cloth.
Each piece is written twice: high (relief + colour) and low (same surface, few triangles, UVs of its own island).
Usage: python3 faceless_metal.py --out=dir            Story: FACELESS-MONSTRO"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy.spatial import cKDTree
import faceless_sdf as S, faceless_escultura as E
from faceless_sdf import F, V, unit, sstep, perlin, fbm
from faceless_detalhe import col, mix, gs
from faceless_roupa_alta import VINHO, VINHO_MOLHADO, LATAO, LATAO_ESC, ZINABRE
from faceless_roupa_base import corda_z

CORDA, CORDA_ESC, R_CORDA = col(118, 103, 80), col(46, 38, 30), .025


class Casaco:
    """Smooth jacket surface queried by rays along an axis."""
    def __init__(s, pasta):
        d = np.load(os.path.join(pasta, "casaco_sim.npz")); s.v, f = d["v"].astype(F), d["f"]; A_ = S.adjacencia(f, len(s.v)); w = s.v.copy()
        for _ in range(14): w = w + F(.5) * (A_ @ w - w)
        s.n = S.normais(w, f); s.w = w

    def pousa(s, P, eixo, sinal):
        """Nearest surface point seen from +/-eixo for points with the other two coordinates given."""
        ot = [i for i in range(3) if i != eixo]; m = s.n[:, eixo] * sinal > .15; t = cKDTree(s.w[m][:, ot]); d, i = t.query(np.atleast_2d(P)[:, ot], k=6); k = np.argmax(s.w[m][i][..., eixo] * sinal, axis=1); j = i[np.arange(len(i)), k]
        w = 1 / (d + 1e-3) ** 2; w /= w.sum(1, keepdims=True); perto = np.abs(s.w[m][i][..., eixo] - s.w[m][j][:, eixo][:, None]) < .06; w = w * perto; w /= w.sum(1, keepdims=True)
        q = np.atleast_2d(P).astype(F).copy(); q[:, eixo] = (s.w[m][i][..., eixo] * w).sum(1); n = (s.n[m][i] * w[..., None]).sum(1); return q, n / np.linalg.norm(n, axis=1, keepdims=True)


def grade(nu, nv, fecha_u=False):
    """Triangles of a (nu x nv) vertex grid."""
    f = []; mu = nu if fecha_u else nu - 1
    for i in range(mu):
        for j in range(nv - 1): a, b, c, d = i * nv + j, ((i + 1) % nu) * nv + j, ((i + 1) % nu) * nv + j + 1, i * nv + j + 1; f += [(a, b, c), (a, c, d)]
    return np.array(f, np.int32)


def latao(P, relevo, seed, brilho=1.0):
    n1, n2 = fbm(P * F(9), seed, 3), fbm(P * F(40), seed + 1, 3); alto = np.clip(relevo, 0, 1); c = mix(np.broadcast_to(LATAO_ESC, (len(P), 3)), LATAO * F(brilho), np.clip(.30 + .55 * alto + 1.1 * n1 + .5 * n2, 0, 1)); c = mix(c, ZINABRE, .55 * sstep(.12, .35, n2 - .3 * n1) * (1 - .6 * alto)); return c, np.clip(.50 - .16 * alto + .35 * n1 + .3 * n2, .24, .85)


def botao(alto):
    """Domed button of radius 1 on z: -> verts, faces, uv, relief."""
    nr, na = (30, 72) if alto else (3, 8); r = np.linspace(0, 1, nr) if alto else np.array([0, .66, 1.0]); a = np.arange(na) * 2 * np.pi / na; R, T = np.meshgrid(r, a); R, T = R.ravel(), T.ravel()
    z = .46 * np.sqrt(np.clip(1 - (R * .93) ** 2, 0, 1)) - .10; rel = np.zeros(len(R))
    if alto:
        x, y = R * np.cos(T), R * np.sin(T); aro = gs(R - .84, .06); chave = np.maximum.reduce([gs(np.hypot(x, y - .30) - .17, .055), gs(x, .06) * (np.abs(y + .12) < .34), gs(y + .36, .055) * (x > 0) * (x < .24), gs(y + .22, .05) * (x > 0) * (x < .17)]); rel = np.maximum(aro, chave); z = z + .075 * rel - .05 * gs(R - .72, .05)
    z = np.where(R > .97, -.16, z); return np.column_stack([R * np.cos(T), R * np.sin(T), z]), grade(na, nr, True)[:, ::-1].copy(), np.column_stack([.5 + .47 * R * np.cos(T), .5 + .47 * R * np.sin(T)]), rel


def base(n, cima=V(0, 0, 1)):
    x = unit(np.cross(cima, n)); return np.array([x, np.cross(n, x), n])


def placa(alto, larg, h):
    """Rounded badge plate: z = relief."""
    nu, nv = (90, 40) if alto else (4, 3); u, v = np.meshgrid(np.linspace(-1, 1, nu) if alto else np.array([-1, -.9, .9, 1]), np.linspace(-1, 1, nv) if alto else np.array([-1, 0, 1]), indexing="ij"); u, v = u.ravel(), v.ravel(); b = np.maximum(np.abs(u) ** 6, np.abs(v) ** 6); rel = sstep(.95, .55, b); z = .016 * rel
    if alto: ris = np.sin(u * 46 + 3 * np.sin(u * 9)) * (np.abs(np.abs(v) - .30) < .16) * (np.abs(u) < .72); z = z - .0022 * (ris > .1) + .0016 * gs(b - .5, .15); rel = rel * .6 - .5 * (ris > .1)
    return np.column_stack([u * larg, v * h, z]), grade(nu, nv), np.column_stack([.5 + .48 * u, .5 + .48 * v]), rel


def envoltoria(x, z):
    """Upper convex hull of z(x): what a stiff strap does over a fold."""
    h = []
    for p in zip(x, z):
        while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) >= (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]): h.pop()
        h.append(p)
    h = np.array(h); return np.interp(x, h[:, 0], h[:, 1])


def dragona(cas, lado, alto):
    """Shoulder strap: bridges the folds of the cloth, edges closed on it; the left one is torn from the collar and slips to the front."""
    nu, nv = (150, 74) if alto else (7, 5); u, v = np.meshgrid(np.linspace(0, 1, nu) if alto else np.array([0, .22, .46, .68, .83, .93, 1]), np.linspace(-1, 1, nv) if alto else np.array([-1, -.94, 0, .94, 1]), indexing="ij"); u, v = u.ravel(), v.ravel(); u0 = 0 if lado > 0 else .30
    uu = u0 + (1 - u0) * u; larg = .102 + .018 * sstep(.40, .90, uu); ponta = np.sqrt(np.clip(1 - np.clip((uu - .78) / .22, 0, 1) ** 2, .12, 1)); x = .40 + .62 * uu; solta = (lambda k: .19 * (1 - k) ** 1.5 + .012 * np.sin(k * 8 + 1)) if lado < 0 else (lambda k: 0 * k); y = -.158 + v * larg * ponta + .01 * uu + solta(u); P = np.column_stack([lado * x, y, np.zeros_like(x)]); p, n = cas.pousa(P, 2, 1)
    uf = np.linspace(0, 1, 61); vs = v[:nv]; xf = .40 + .62 * (u0 + (1 - u0) * uf); lf = .102 + .018 * sstep(.40, .90, u0 + (1 - u0) * uf); ponte = np.zeros(len(u))
    for j, vj in enumerate(vs): zf = cas.pousa(np.column_stack([lado * xf, -.158 + vj * lf + .01 * (u0 + (1 - u0) * uf) + solta(uf), 0 * xf]), 2, 1)[0][:, 2]; ponte[j::nv] = np.interp(u[j::nv], uf, envoltoria(xf, zf.astype(float)) - zf)
    borda = np.maximum(sstep(.94, 1.0, np.abs(v)), np.maximum(sstep(.02, 0, u), sstep(.98, 1.0, u))); al = .040 * (1 - borda) - .004; s = v * larg; rel = np.zeros(len(u)); gal = np.zeros(len(u)); L = .62 * (1 - u0)
    if alto:
        e = np.abs(np.abs(v) - .74); g1 = sstep(.22, .19, e); tr = np.sin(uu * L * 2 * np.pi / .030 + e * 9); lua = sstep(.79, .81, uu); tl = np.sin(np.hypot((uu - .8) * .6, s) * 2 * np.pi / .034); gal = np.maximum(g1, lua); rel = np.where(lua > .5, .5 + .5 * tl, g1 * (.5 + .5 * tr)); al = al + (.008 * gal + .0045 * rel) * (1 - borda) + .003 * fbm(p * F(12), 401, 3)
        if lado < 0: al = al - .02 * sstep(.10, 0, u + .10 * perlin(np.column_stack([v * 5, v * 0, v * 0]), 402))
    if lado < 0: al = al + (.030 * (1 - u) ** 1.5 + .012 * np.sin(u * 7 + v * 1.3)) * (1 - borda)      # loose cloth
    q = p + n * al[:, None].astype(F); q[:, 2] += (.85 * np.minimum(ponte, .07) * (1 - borda) * sstep(1.0, .80, u)).astype(F); return q.astype(F), grade(nu, nv), np.column_stack([.01 + .98 * u, .5 + .49 * v]), rel, gal


class Cintura:
    """Line of the cord on the pinched waistband of the simulated trousers, and the front of the cloth below it."""
    def __init__(s, pasta):
        d = np.load(os.path.join(pasta, "calca_sim.npz")); s.v, q = d["v"].astype(float), d["q"]; nn = S.normais(d["v"].astype(F), d["f"]).astype(float); an = np.arctan2(q[:, 0], q[:, 1] + .05); k = np.abs(q[:, 2] - corda_z(an)) < .026; a = np.linspace(-np.pi, np.pi, 720, endpoint=False)
        W = np.exp(-(((a[:, None] - an[k][None] + np.pi) % (2 * np.pi) - np.pi) / .05) ** 2); W /= W.sum(1, keepdims=True); p = W @ s.v[k]; n = W @ nn[k]; n /= np.linalg.norm(n, axis=1, keepdims=True); p = p + n * R_CORDA * .80; L = np.r_[0, np.cumsum(np.linalg.norm(np.roll(p, -1, 0) - p, axis=1))]; s.L, s.u = L[-1], L / L[-1]; s.p, s.n = np.vstack([p, p[:1]]), np.vstack([n, n[:1]]); s.frente = s.v[nn[:, 1] > .25]

    def em(s, u): u = np.asarray(u) % 1.0; return np.column_stack([np.interp(u, s.u, s.p[:, i]) for i in range(3)]), np.column_stack([np.interp(u, s.u, s.n[:, i]) for i in range(3)])

    def pano(s, x, z): d = np.hypot(s.frente[:, 0] - x, s.frente[:, 2] - z); j = np.argsort(d)[:8]; return s.frente[j, 1].max()


def tubo(c, n, r0, voltas, alto, lados, seed):
    """Cord along the line c with outward normals n: three twisted strands with fibres (high) or a plain prism (low). Seam on the inside."""
    t = np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); n = n - t * (n * t).sum(1, keepdims=True); n /= np.linalg.norm(n, axis=1, keepdims=True); b = np.cross(t, n); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]; na = 60 if alto else lados; th = np.linspace(-np.pi, np.pi, na + 1); S_, T = np.meshgrid(s, th, indexing="ij"); rel = np.zeros(S_.shape); r = np.full(S_.shape, r0 * (1 if alto else 1.04))
    if alto: fa = 1.5 * (T - 2 * np.pi * voltas * S_ / s[-1]); rel = np.abs(np.cos(fa)) ** .75; fib = perlin(np.column_stack([np.sin(2 * fa / 1.5).ravel() * 5, np.cos(2 * fa / 1.5).ravel() * 5, S_.ravel() * 26]).astype(F), seed).reshape(S_.shape); r = r0 * (.80 + .24 * rel + .055 * fib * rel); rel = np.clip(rel * .8 + .45 * fib, 0, 1)
    P = c[:, None] + (np.cos(T) * r)[..., None] * n[:, None] + (np.sin(T) * r)[..., None] * b[:, None]; return P.reshape(-1, 3), grade(len(c), na + 1)[:, ::-1], np.column_stack([S_.ravel(), (T.ravel() + np.pi) * r0]), rel.ravel()


def no(alto, seed):
    """Knot, unit size: a trefoil of cord (high) / a flattened ball (low)."""
    if alto:
        t = np.linspace(0, 2 * np.pi, 420); c = np.column_stack([np.sin(t) + 2 * np.sin(2 * t), np.cos(t) - 2 * np.cos(2 * t), -np.sin(3 * t) * .9]) / 3.0; v, f, uv, rel = tubo(c, c / np.linalg.norm(c, axis=1, keepdims=True), .36, 14, True, 0, seed); return v * np.array([.80, .92, .72]), f, uv, rel
    a, b = np.meshgrid(np.linspace(-np.pi, np.pi, 9), np.linspace(-1.25, 1.35, 5), indexing="ij"); a, b = a.ravel(), b.ravel(); v = np.column_stack([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)]) * np.array([.98, 1.08, .74]); return v, grade(9, 5), np.column_stack([a, b * 1.1]), np.zeros(len(a))


def cordao(pasta, junta, hi, lo):
    """Waist cord in four equal arcs (one owns the texture), a knot off centre and two uneven ends."""
    k = Cintura(pasta); u0 = k.u[np.argmin(np.abs(k.p[:, 0] - .045) + 9 * (k.p[:, 1] < 0))]; voltas = max(1, round(k.L / 4 / .165)); suja = lambda v, rel: mix(mix(np.broadcast_to(CORDA_ESC, (len(v), 3)), CORDA, np.clip(.10 + .85 * rel + .9 * fbm(v.astype(F) * F(7), 451, 3), 0, 1)), VINHO_MOLHADO, .30 * sstep(.0, .3, fbm(v.astype(F) * F(4), 452, 3)))
    def poe(lst, v, f, uv, rel, **o): junta(lst, v, f, uv, cor=suja(v, rel), rug=np.full(len(v), .90, F), metal=np.zeros(len(v), F), **o)
    for i in range(4):
        for alto, lst in ((True, hi), (False, lo)): c, n = k.em(u0 + (i + np.linspace(0, 1, 300 if alto else 10)) / 4); poe(lst, *tubo(c, n, R_CORDA, voltas, alto, 5, 460), ilha="corda", copia=i > 0)
    p, n = k.em([u0]); p, n = p[0] + n[0] * .020, n[0]; B_ = base(n).T; B_ = S.rot(n, .5) @ B_
    for alto, lst in ((True, hi), (False, lo)): v, f, uv, rel = no(alto, 461); poe(lst, (B_ @ (v * .060).T).T + p, f, uv * .060, rel, ilha="corda_no", copia=False)
    for i, (dx, comp) in enumerate(((.075, .52), (-.085, .36))):
        t = np.linspace(0, 1, 40); x = p[0] + dx * np.sin(t * 1.7) + .018 * np.sin(t * 6 + i); z = p[2] - .02 - comp * t; y = np.empty(40); ant = p[1] - .004
        for j in range(40): y[j] = ant = max(k.pano(x[j], z[j]) + R_CORDA * 1.05, ant - .10 * comp / 39)
        c = np.column_stack([x, nd1(y, 2.0), z]); nn = np.broadcast_to(V(0, 1, .05), c.shape).astype(float)
        for alto, lst in ((True, hi), (False, lo)): m = np.linspace(0, 39, 200 if alto else 7); cc = np.column_stack([np.interp(m, np.arange(40), c[:, a]) for a in range(3)]); poe(lst, *tubo(cc, nn[:len(cc)] if len(cc) <= 40 else np.broadcast_to(V(0, 1, .05), cc.shape).astype(float), R_CORDA * .92, round(comp / .165), alto, 4, 462), ilha="corda_ponta", copia=i > 0)


def nd1(x, s): from scipy.ndimage import gaussian_filter1d; return gaussian_filter1d(x, s, mode="nearest")


def montar(pasta):
    cas = Casaco(pasta); hi, lo = [], []; ilha = 0
    def junta(lst, v, f, uv, **k): lst.append(dict(v=np.asarray(v, F), f=f, uv=np.asarray(uv, F), **k))
    # buttons: some are gone, one hangs from its thread
    for i, (sx, z, giro, cai) in enumerate([(1, 7.76, .2, 0), (1, 7.53, 1.1, 0), (1, 7.30, .5, 0), (1, 6.86, 2.0, 0), (-1, 7.76, .9, 0), (-1, 7.30, 2.2, 1), (-1, 7.09, 1.6, 0)]):
        p, n = cas.pousa(V(sx * .205 + .02, 0, z - (.045 if cai else 0)), 1, 1); n = unit(n[0] + (V(.25, 0, -.75) if cai else 0)); B = S.rot(n, giro) @ base(n).T
        for alto, lst in ((True, hi), (False, lo)):
            v, f, uv, rel = botao(alto); w = (B @ (v * .056).T).T + p[0] + n * (.016 if cai else .010); c, r = latao(w.astype(F), rel, 410 + i); junta(lst, w, f, uv, ilha="botao", copia=i > 0, cor=c, rug=r, metal=np.full(len(v), .95, F))
    p, n = cas.pousa(V(-.50, 0, 7.46), 1, 1); B = S.rot(n[0], -.16) @ base(n[0]).T
    for alto, lst in ((True, hi), (False, lo)):
        v, f, uv, rel = placa(alto, .115, .042); w = (B @ v.T).T + p[0] + n[0] * .012; c, r = latao(w.astype(F), rel, 430); junta(lst, w, f, uv, ilha="placa", copia=False, cor=c, rug=r, metal=np.full(len(v), .95, F))
    for lado in (1, -1):
        for alto, lst in ((True, hi), (False, lo)):
            v, f, uv, rel, gal = dragona(cas, lado, alto); f = f if lado > 0 else f[:, ::-1]; c, r = latao(v, rel, 440, .8); n2 = fbm(v * F(14), 441, 3); pano = VINHO * (.95 + .9 * n2)[:, None]; c = mix(pano, c, gal); junta(lst, v, f, uv, ilha="dragona" + ("D" if lado > 0 else "E"), copia=False, cor=c, rug=(.86 * (1 - gal) + r * gal).astype(F), metal=(.4 * gal).astype(F))
    cordao(pasta, junta, hi, lo)
    # high: a single mesh; low: list of pieces
    nv = np.cumsum([0] + [len(x["v"]) for x in hi]); np.savez(os.path.join(pasta, "metal_alta.npz"), v=np.vstack([x["v"] for x in hi]), f=np.vstack([x["f"] + k for x, k in zip(hi, nv)]), **{k: np.concatenate([np.asarray(x[k], F) for x in hi]) for k in ("cor", "rug", "metal")})
    nv = np.cumsum([0] + [len(x["v"]) for x in lo]); np.savez(os.path.join(pasta, "metal_baixa.npz"), v=np.vstack([x["v"] for x in lo]), f=np.vstack([x["f"] + k for x, k in zip(lo, nv)]), uv=np.vstack([x["uv"] for x in lo]), peca=np.concatenate([np.full(len(x["v"]), i) for i, x in enumerate(lo)]), nomes=np.array([x["ilha"] for x in lo]), copia=np.array([x["copia"] for x in lo]))
    E.diz("metal: alta", sum(len(x["f"]) for x in hi), "baixa", sum(len(x["f"]) for x in lo))


if __name__ == "__main__": montar(E.OUT)
