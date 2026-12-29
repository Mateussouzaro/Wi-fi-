"""O que deixa de ser desenhado de longe em cada peça do kit (Story: LASTBUS-CELULAR). Grava assets/modelos/detalhe.json:
  peça: [área total, [área que conta na tela, malha], ...]   em studs², da menor para a maior.
Malha fora da lista só some junto com a peça toda. Quem decide é um teste de raios: nada que feche buraco de fachada entra na lista.
Uso: python3 -I tools/modelagem/detalhe.py [peça...]   (sem nomes, refaz todas; ~20 s)"""
import concurrent.futures as cf
import importlib
import json
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, "../.."))
sys.path[:0] = [AQUI, os.path.join(RAIZ, "tools/mapa")]
import kit_base as K  # noqa: E402

for m in sorted(f[:-3] for f in os.listdir(AQUI) if f.startswith("lb_") and f.endswith(".py")):
    importlib.import_module(m)
SAIDA = os.path.join(RAIZ, "assets/modelos/detalhe.json")
# material que é enfeite em cima de outra coisa -> quanto ele chama a atenção (luz acesa e placa se enxergam de mais longe)
MIUDO = {"luz": 16, "placas": 3, "placas2": 3, "lona": 2, **dict.fromkeys(("vidro", "ferro", "inox", "cromado", "borracha", "metal_pintado", "plastico_bege", "tecido_cortina", "madeira_pintada", "porcelana",
                                                            "azulejo_verde", "chapa_xadrez", "folha_seca", "papelao"), 1)}
GRANDE = 1500  # área de peça que tem fachada (as menores são móveis e objetos: não têm buraco para abrir)
PERDE = .002  # parte dos raios que pode passar a ver o céu (ponta de telha, folha)


def malhas(peca):
    """{nome da malha: triângulos (n, 3, 3)} em coordenadas da peça (x direita, y frente, z cima)."""
    return {K.nome_obj(parte, mat, tom): np.asarray(pos, float)[np.asarray(tri, int)] for (parte, mat, tom), (pos, _, _, tri) in K.junta_tons(K.constroi(peca).final()).items()}


def area(t):
    return float(np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1).sum() / 2)


def distancias(t, o, d):
    """Até onde vai cada raio (origens o, mesma direção d) antes de bater na frente de um triângulo; inf = passa direto."""
    e1, e2 = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    f = np.cross(e1, e2) @ d < -1e-9
    a, e1, e2 = t[f, 0], e1[f], e2[f]
    r = np.full(len(o), np.inf)
    if not len(a):
        return r
    h = np.cross(d, e2)
    det = (e1 * h).sum(1)
    for i in range(0, len(o), 200):
        s = o[i:i + 200, None] - a
        u = (s * h).sum(2) / det
        q = np.cross(s, e1)
        v, z = (q @ d) / det, (q * e2).sum(2) / det
        r[i:i + 200] = np.where((u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (z > 0), z, np.inf).min(1)
    return r


def raios(tri, fica, nx=46, nz=32):
    """De três lados da frente, uma grade de raios que cobre tudo que nunca some."""
    p = np.concatenate([tri[n].reshape(-1, 3) for n in fica])
    lo, hi = p.min(0), p.max(0)
    x, z = np.meshgrid(np.linspace(lo[0] + .6, hi[0] - .6, nx), np.linspace(1.1, max(hi[2] - .5, 1.2), nz))
    for g in np.radians((0, 27, -27)):
        d = np.array([np.sin(g), -np.cos(g), 0.0])
        yield np.stack([x.ravel(), np.full(x.size, hi[1]), z.ravel()], 1) - d * 150, d


def buracos(tri, some, **k):
    """(parte dos raios que hoje batem na peça e veriam o céu sem as malhas `some`, {malha que tapava: quantos raios})."""
    batem, abertos, culpa = 0, 0, {}
    for o, d in raios(tri, [n for n in tri if n not in some], **k):
        dist = {n: distancias(t, o, d) for n, t in tri.items()}
        nomes = list(dist)
        D = np.stack([dist[n] for n in nomes])
        fica = np.stack([dist[n] for n in nomes if n not in some]).min(0)
        ab = np.isfinite(D.min(0)) & ~np.isfinite(fica)
        batem, abertos = batem + int(np.isfinite(D.min(0)).sum()), abertos + int(ab.sum())
        for i in D[:, ab].argmin(0):
            culpa[nomes[i]] = culpa.get(nomes[i], 0) + 1
    return abertos / max(batem, 1), culpa


def lista(peca):
    """(peça, [área total, [área que conta, malha]...])"""
    tri = malhas(peca)
    A = {n: area(t) for n, t in tri.items()}
    total, some = sum(A.values()), {}
    for n, a in A.items():
        mat = n.split("__")[1]
        # friso, moldura e grade são feitos de faces pequenas; parede, laje e o fundo escuro da janela ("liso") ficam
        if mat in MIUDO or mat != "liso" and a < .08 * total and a / len(tri[n]) < 1.5:
            some[n] = a * MIUDO.get(mat, 1)
    if total > GRANDE and len(some) == len(tri):  # peça grande nunca some inteira: a maior malha fica
        some.pop(max(A, key=A.get))
    for nx, nz in ((46, 32), (71, 49)):  # a grade fina confere a grossa: cerca e ripa passam entre raios espaçados
        while total > GRANDE and some:
            parte, culpa = buracos(tri, some, nx=nx, nz=nz)
            if parte <= PERDE:
                break
            some.pop(max(culpa, key=culpa.get))
    return peca, [round(total)] + sorted([round(a, 1), n] for n, a in some.items() if a < min(total, 1200))


if __name__ == "__main__":
    kit = json.load(open(os.path.join(RAIZ, "assets/modelos/kit.json"), encoding="utf-8"))
    tudo = json.load(open(SAIDA, encoding="utf-8")) if len(sys.argv) > 1 and os.path.exists(SAIDA) else {}
    with cf.ProcessPoolExecutor() as ex:
        tudo.update(ex.map(lista, sys.argv[1:] or sorted(kit)))
    with open(SAIDA, "w", encoding="utf-8") as f:
        f.write("{\n" + ",\n".join(f' "{k}": {json.dumps(tudo[k], separators=(",", ":"))}' for k in sorted(tudo)) + "\n}\n")
    print(len(tudo), "peças,", sum(len(v) - 1 for v in tudo.values()), "de", sum(len(v["partes"]) for v in kit.values()), "malhas somem de longe")
