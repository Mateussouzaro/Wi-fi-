"""faceless_roupa_sim.py — drapes the garment shells over the body with the XPBD kernel (faceless_pano.c).
Usage: python3 faceless_roupa_sim.py --out=dir [--so=casaco|calca] [--passos=1500]      Story: FACELESS-MONSTRO"""
import os, sys, ctypes as C, hashlib, subprocess, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy.spatial import cKDTree
import faceless_escultura as E, faceless_sdf as S
from faceless_sdf import F


def nucleo():
    src = os.path.join(HERE, "faceless_pano.c"); so = os.path.join(tempfile.gettempdir(), "faceless_pano_%s.so" % hashlib.sha1(open(src, "rb").read()).hexdigest()[:12])
    if not os.path.exists(so): subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", so, src, "-lm"], check=True)
    return C.CDLL(so)


def ligas(d, rng):
    """Constraint pairs: edges, opposite vertices (bending) and a coarser net that sets the size of the folds."""
    v, f = d["q"], d["f"]; e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); op = np.concatenate([f[:, 2], f[:, 0], f[:, 1]]); k = e[:, 0].astype(np.int64) * len(v) + e[:, 1]; o = np.argsort(k); k, e, op = k[o], e[o], op[o]
    par = np.nonzero(k[1:] == k[:-1])[0]; dob = np.column_stack([op[par], op[par + 1]]); ar = e[np.r_[True, k[1:] != k[:-1]]]
    # coarse net: two-edge-deep hops along straight lines (vertices of the 4th ring)
    n = len(v); A_ = S.adjacencia(f, n); A2 = ((A_ > 0).astype(F) @ (A_ > 0).astype(F)); A4 = (A2 @ A2).tocoo(); m = A4.row < A4.col; i, j = A4.row[m], A4.col[m]; l = np.linalg.norm(v[i] - v[j], axis=1); med = np.median(np.linalg.norm(v[ar[:, 0]] - v[ar[:, 1]], axis=1))
    ok = (l > 3.0 * med) & (l < 4.2 * med); i, j = i[ok], j[ok]; s = rng.random(len(i)) < (5.0 * n / max(1, len(i))); return ar, dob, np.column_stack([i[s], j[s]])


def repouso(d, e):
    a, b = e.T; w = d["q"][b] - d["q"][a]; m = lambda k: (d[k][a] + d[k][b]) * .5; u = d["eixo"][a] + d["eixo"][b]; u /= np.linalg.norm(u, axis=1, keepdims=True); du = (w * u).sum(1); c = w - du[:, None] * u; dc = np.linalg.norm(c, axis=1)
    # sign of the across direction: counter-clockwise around the axis seen from the hand / foot
    p = (d["q"][a] + d["q"][b]) * .5; nn = (d["n"][a] + d["n"][b]); s = np.sign((np.cross(u, nn) * c).sum(1)); return np.sqrt(((1 + m("gu")) * du) ** 2 + ((1 + m("gc")) * dc * s + m("tau") * du * .5) ** 2 + 1e-12)


CFG = {"casaco": dict(g=-3.2, esp=.022, cola=.60), "calca": dict(g=-2.6, esp=.022, cola=.72)}      # gravity, thickness, wet-cloth stickiness on contact


def simular(nome, pasta, passos):
    d = dict(np.load(os.path.join(pasta, nome + "_base.npz"))); z = np.load(os.path.join(pasta, "colisor.npz")); rng = np.random.default_rng(5); d["n"] = S.normais(d["q"], d["f"])
    ar, dob, gr = ligas(d, rng); e = np.vstack([ar, dob, gr]); L = repouso(d, e).astype(F); L0 = np.linalg.norm(d["v"][e[:, 0]] - d["v"][e[:, 1]], axis=1).astype(F)
    k = np.concatenate([np.full(len(ar), .95), np.full(len(dob), .10), np.full(len(gr), .010)]); kc = np.concatenate([np.full(len(ar), .75), np.full(len(dob), .22), np.full(len(gr), .030)])
    ordem = np.concatenate([len(ar) + rng.permutation(len(dob) + len(gr)), rng.permutation(len(ar))]); e, L, L0, k, kc = e[ordem], L[ordem], L0[ordem], k[ordem], kc[ordem]
    x = np.ascontiguousarray(d["v"], F).copy(); w = np.ascontiguousarray(1 - d["pino"], F); vol = np.ascontiguousarray(z["vol"], F); lo = z["lo"].astype(F); c = CFG[nome]
    x += d["n"] * F(.004) * rng.standard_normal(len(x))[:, None].astype(F) * w[:, None]; p = lambda a, t=C.c_float: a.ctypes.data_as(C.POINTER(t)); fl = C.c_float; e = np.ascontiguousarray(e, np.int32); L, L0, k, kc = [np.ascontiguousarray(a, F) for a in (L, L0, k, kc)]; vento = np.array([.6, -.4, 0], F)
    nucleo().pano(p(x), p(w), len(x), p(e, C.c_int), p(L0), p(L), p(k), p(kc), len(e), p(vol), *vol.shape, p(lo), fl(float(z["h"])), passos, 4, fl(1 / 240), fl(c["g"]), fl(.985), fl(c["esp"]), fl(c["cola"]), fl(.017), p(vento))
    mov = np.linalg.norm(x - d["v"], axis=1); np.savez(os.path.join(pasta, nome + "_sim.npz"), v=x, f=d["f"], q=d["q"], furo=d["furo"]); E.diz("sim", nome, len(x), "ligas", len(e), "mov med %.3f p95 %.3f max %.3f" % (np.median(mov), np.percentile(mov, 95), mov.max()))


if __name__ == "__main__":
    for nome in ([E.opt["so"]] if "so" in E.opt else list(CFG)): simular(nome, E.OUT, int(E.opt.get("passos", "900")))
