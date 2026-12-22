"""faceless_metal.py — brass pieces of the uniform (buttons, badge, epaulettes) as parametric surfaces laid on the simulated jacket.
Each piece is written twice: high (relief + colour) and low (same surface, few triangles, UVs of its own island).
Usage: python3 faceless_metal.py --out=dir            Story: FACELESS-MONSTRO"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy.spatial import cKDTree
import faceless_sdf as S, faceless_escultura as E
from faceless_sdf import F, V, unit, sstep, perlin, fbm
from faceless_detalhe import mix, gs
from faceless_roupa_alta import VINHO, VINHO_MOLHADO, LATAO, LATAO_ESC, ZINABRE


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
    z = np.where(R > .97, -.16, z); return np.column_stack([R * np.cos(T), R * np.sin(T), z]), grade(na, nr, True), np.column_stack([.5 + .47 * R * np.cos(T), .5 + .47 * R * np.sin(T)]), rel


def base(n, cima=V(0, 0, 1)):
    x = unit(np.cross(cima, n)); return np.array([x, np.cross(n, x), n])


def placa(alto, larg, h):
    """Rounded badge plate: z = relief."""
    nu, nv = (90, 40) if alto else (4, 3); u, v = np.meshgrid(np.linspace(-1, 1, nu) if alto else np.array([-1, -.9, .9, 1]), np.linspace(-1, 1, nv) if alto else np.array([-1, 0, 1]), indexing="ij"); u, v = u.ravel(), v.ravel(); b = np.maximum(np.abs(u) ** 6, np.abs(v) ** 6); rel = sstep(.95, .55, b); z = .016 * rel
    if alto: ris = np.sin(u * 46 + 3 * np.sin(u * 9)) * (np.abs(np.abs(v) - .30) < .16) * (np.abs(u) < .72); z = z - .0022 * (ris > .1) + .0016 * gs(b - .5, .15); rel = rel * .6 - .5 * (ris > .1)
    return np.column_stack([u * larg, v * h, z]), grade(nu, nv), np.column_stack([.5 + .48 * u, .5 + .48 * v]), rel


def dragona(cas, lado, alto):
    """Shoulder board that follows the shoulder; the left one is broken and hangs."""
    nu, nv = (150, 74) if alto else (7, 5); u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(-1, 1, nv) if alto else np.array([-1, -.94, 0, .94, 1]), indexing="ij"); u, v = u.ravel(), v.ravel(); u0 = 0 if lado > 0 else .30
    uu = u0 + (1 - u0) * u; larg = .105 + .050 * sstep(.45, .95, uu); ponta = np.sqrt(np.clip(1 - np.clip((uu - .86) / .14, 0, 1) ** 2, .10, 1)); x = .40 + .62 * uu; y = -.135 + v * larg * ponta + .02 * uu; P = np.column_stack([lado * x, y, np.zeros_like(x)]); p, n = cas.pousa(P, 2, 1)
    borda = np.maximum(sstep(.94, 1.0, np.abs(v)), np.maximum(sstep(.02, 0, u), sstep(.98, 1.0, u))); al = .040 * (1 - borda) - .004; s = v * larg; rel = np.zeros(len(u)); gal = np.zeros(len(u)); L = .62 * (1 - u0)
    if alto:
        e = np.abs(np.abs(v) - .74); g1 = sstep(.22, .19, e); tr = np.sin(uu * L * 2 * np.pi / .030 + e * 9); lua = sstep(.79, .81, uu); tl = np.sin(np.hypot((uu - .8) * .6, s) * 2 * np.pi / .034); gal = np.maximum(g1, lua); rel = np.where(lua > .5, .5 + .5 * tl, g1 * (.5 + .5 * tr)); al = al + (.008 * gal + .0045 * rel) * (1 - borda) + .003 * fbm(p * F(12), 401, 3)
        if lado < 0: al = al - .02 * sstep(.10, 0, u + .10 * perlin(np.column_stack([v * 5, v * 0, v * 0]), 402))
    if lado < 0: al = al + .16 * (1 - u) ** 2.2 * (1 - borda * .0); p = p - np.array([0, .10, 0], F) * ((1 - u) ** 2)[:, None]      # torn from the collar, curls up
    q = p + n * al[:, None].astype(F); return q.astype(F), grade(nu, nv), np.column_stack([.01 + .98 * u, .5 + .49 * v]), rel, gal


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
            v, f, uv, rel, gal = dragona(cas, lado, alto); f = f if lado > 0 else f[:, ::-1]; c, r = latao(v, rel, 440, .8); n2 = fbm(v * F(14), 441, 3); pano = VINHO_MOLHADO * (1.5 + 1.2 * n2)[:, None]; c = mix(pano, c, gal); junta(lst, v, f, uv, ilha="dragona" + ("D" if lado > 0 else "E"), copia=False, cor=c, rug=(.86 * (1 - gal) + r * gal).astype(F), metal=(.4 * gal).astype(F))
    # high: a single mesh; low: list of pieces
    nv = np.cumsum([0] + [len(x["v"]) for x in hi]); np.savez(os.path.join(pasta, "metal_alta.npz"), v=np.vstack([x["v"] for x in hi]), f=np.vstack([x["f"] + k for x, k in zip(hi, nv)]), **{k: np.concatenate([np.asarray(x[k], F) for x in hi]) for k in ("cor", "rug", "metal")})
    nv = np.cumsum([0] + [len(x["v"]) for x in lo]); np.savez(os.path.join(pasta, "metal_baixa.npz"), v=np.vstack([x["v"] for x in lo]), f=np.vstack([x["f"] + k for x, k in zip(lo, nv)]), uv=np.vstack([x["uv"] for x in lo]), peca=np.concatenate([np.full(len(x["v"]), i) for i, x in enumerate(lo)]), nomes=np.array([x["ilha"] for x in lo]), copia=np.array([x["copia"] for x in lo]))
    E.diz("metal: alta", sum(len(x["f"]) for x in hi), "baixa", sum(len(x["f"]) for x in lo))


if __name__ == "__main__": montar(E.OUT)
