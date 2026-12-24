"""faceless_base.py — undetailed body pieces (straight space) that become the low-poly: right arm, right leg, head, trunk.
Usage: python3 faceless_base.py --out=dir [--so=tronco,cabeca]            Story: FACELESS-MONSTRO"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
import faceless_sdf as S, faceless_anatomia as A, faceless_escultura as E
from faceless_sdf import F, V, sstep
from faceless_roupa_base import membro, cortar, limpar

# axial compression of the straight limbs before the remesh: fewer, longer quads there, small ones on fingers and toes
COMP = {"mao": (A.WRI, A.FORE.w, -.22, 2.6), "pe": (A.ANK, A.SHIN.w, -.30, 3.0)}


def comprimir(q, nome, volta=False):
    if nome not in COMP: return q
    J, w, s0, k = COMP[nome]; s = (q - J.astype(F)) @ w.astype(F); c = np.where(s < s0, s0 + (s - s0) * k, s) if volta else np.where(s < s0, s0 + (s - s0) / k, s); return (q + (c - s)[:, None] * w.astype(F)).astype(F)


def pecas():
    yield "mao", ((1.15, -.75, 1.70), (3.20, 1.10, 6.55), .0100), lambda q: membro(q, 1, A.ARM)[0] - .70
    yield "pe", ((.0, -.70, -.05), (1.10, 1.40, 3.35), .0105), lambda q: 3.16 - q[:, 2]
    yield "cabeca", ((-.75, -.80, 7.70), (.75, 1.00, 10.1), .0160), lambda q: np.minimum(q[:, 2] - 7.93 - .10 * np.clip(-q[:, 1], -.3, .3), .40 - np.abs(q[:, 0]) + 9 * sstep(8.1, 8.3, q[:, 2]))
    yield "tronco", ((-1.0, -.90, 5.0), (1.0, .75, 8.2), .0200), lambda q: np.minimum(np.minimum(q[:, 2] - 5.22, 7.98 - q[:, 2]), .66 - np.abs(q[:, 0]))


if __name__ == "__main__":
    for nome, (lo, hi, h), corte in pecas():
        if nome not in E.opt.get("so", nome).split(","): continue
        vol, lo = E.forma(lo, hi, h, borrar=.9); v, f = S.malha(vol, lo, h); q = S.torcer(v, E.TORCAO); v2, f = cortar(q, f, corte(q)); v2, f, _ = limpar(v2, f, .2); c = comprimir(v2, nome)
        np.savez(os.path.join(E.OUT, "base_" + nome + ".npz"), v=c, f=f, q=v2); E.diz("base", nome, len(v2), len(f))
