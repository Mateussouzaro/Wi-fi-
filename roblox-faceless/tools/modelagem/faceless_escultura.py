"""faceless_escultura.py — builds the high-poly sculpt of the FACELESS (system Python: numpy, scipy, skimage, gcc).
Usage: python3 faceless_escultura.py [--h=0.0125] [--so-forma] [--out=dir]
Story: FACELESS-MONSTRO"""
import os, sys, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy import ndimage as nd
import faceless_sdf as S
import faceless_anatomia as A
from faceless_sdf import F, sstep, V
opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if "=" in a)
H = float(opt.get("h", "0.0125"))
TORCAO = 0.040      # slow organic distortion: nothing is mathematically straight or symmetric (soles stay flat)
OUT = opt.get("out", os.path.join(HERE, "../../assets/fonte/_alta")); os.makedirs(OUT, exist_ok=True)
T0 = time.time()


def diz(*a): print("[%6.1fs]" % (time.time() - T0), *a, flush=True)


def eixos(vol, lo, h): return [lo[i] + np.arange(vol.shape[i], dtype=F) * F(h) for i in range(3)]


def pele(vol, lo, h):
    """Skin over the anatomy: only the hollows between bones and tendons are lifted (a blurred distance field is lower
    than the field in concave places and higher on ridges), so ridges stay sharp and the valleys become taut webs."""
    X, Y, Z = np.meshgrid(*eixos(vol, lo, h), indexing="ij", sparse=True); ax = np.abs(X)
    longe = lambda c, r0, r1: sstep(r0, r1, np.sqrt((ax - F(c[0])) ** 2 + (Y - F(c[1])) ** 2 + (Z - F(c[2])) ** 2))
    corpo = sstep(4.7, 5.2, Z) * (1 - sstep(.95, 1.15, ax)); maos = longe(A.mao(0, .75, 0), .95, 1.15); pes = sstep(.42, .62, Z)
    for sg, c0, c1 in ((.022, .000, .003), (.050, .000, .024), (.085, .004, .070)):    # sigma, offset on trunk, offset on limbs
        g = S.borrar(vol, sg / h)
        g += (F(c1) + (F(c0) - F(c1)) * corpo.astype(F)) + F(.05) * (1 - maos * pes).astype(F) * F(min(1, sg / .03))
        vol = S.smin(vol, g, F(sg * .5)); del g
    return vol


def forma(lo, hi, h, fecha=True, borrar=1.0):
    vol, lo = S.volume(A.modelo(), lo, hi, h, torcao=TORCAO)
    if fecha: vol = pele(vol, lo, h)
    if borrar: vol = nd.gaussian_filter(vol, borrar, truncate=3)
    return vol, lo


REGIOES = {   # name: (box lo, box hi, voxel) ; left side = mirrored box
    "maos": ((1.62, -.60, 1.70), (3.20, 1.10, 5.45), .0045), "cabeca": ((-.75, -.80, 7.85), (.75, 1.00, 10.1), .0068), "pes": ((.0, -.70, -.05), (1.10, 1.40, 2.20), .0062),
    "corpo": ((-3.05, -.95, 2.0), (3.05, .80, 8.6), .0110)}


def esculpir(nome, escala=1.0, lados=(1, -1)):
    """High-poly mesh of a region with all its directed detail -> list of dicts (v, f, masks)."""
    import faceless_detalhe as D
    lo0, hi0, h = REGIOES[nome]; h *= escala; out = []
    for s in (lados if nome in ("maos", "pes") else (0,)):
        lo, hi = (lo0, hi0) if s >= 0 else ((-hi0[0], lo0[1], lo0[2]), (-lo0[0], hi0[1], hi0[2]))
        vol, lo = forma(lo, hi, h, borrar=.0050 / h); v, f = S.malha(vol, lo, h); v, f = S.maior_componente(v, f, .03); n = S.normais(v, f); diz(nome, s, "base", len(v))
        c = D.Corpo(v, n, TORCAO); d, mask = D.deslocar(c, np.random.default_rng(100 + s)); unha = S.distancia([p for p in UNHAS()], v, TORCAO); mask["unha"] = 1 - sstep(.001, .0045, unha)
        d = d * (1 - mask["unha"]); v2 = v + n * d[:, None]; diz(nome, s, "detail", round(float(np.abs(d).max()), 4))
        import faceless_pintura as P
        cor, rug = P.pele(c, mask, d, v2.astype(F), f); out.append(dict(v=v2.astype(F), f=f, d=d.astype(F), q=c.q, seg=c.seg, cor=cor, rug=rug, **{"m_" + k: x.astype(F) for k, x in mask.items()}))
    return out


_U = []


def UNHAS():
    if not _U: _U.extend(p for g in A.modelo() for p in g.prims if p.tag == "unha")
    return _U


if __name__ == "__main__":
    e = float(opt.get("escala", "1"))
    for nome in opt.get("regioes", "maos,cabeca,pes,corpo").split(","):
        for i, m in enumerate(esculpir(nome, e, (1,) if "--um-lado" in sys.argv else (1, -1))): np.savez(os.path.join(OUT, nome + ("" if i == 0 else "_L") + ".npz"), **m)
