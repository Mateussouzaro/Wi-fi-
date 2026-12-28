#!/usr/bin/env python3
"""Acha as lâmpadas dentro das malhas "luz" das peças e escreve src/ReplicatedStorage/Shared/LuzesDados.luau.

python3 tools/modelagem/luzes.py            As malhas vêm juntas por peça; aqui elas se separam em lâmpadas (pedaços ligados) com centro e
tamanho, para o jogo pôr luz de verdade só nas mais próximas da câmera. Story: LASTBUS-CIDADE
"""
import importlib
import json
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "..")]
import kit_base as K  # noqa: E402

for m in sorted(f[:-3] for f in os.listdir(AQUI) if f.startswith("lb_") and f.endswith(".py")):
    importlib.import_module(m)
RAIZ = os.path.normpath(os.path.join(AQUI, "../.."))
JUNTA = 1.6  # pedaços a menos disto são a mesma lâmpada


def lampadas(pos, tri):
    """Pedaços ligados da malha -> [(centro, tamanho)] em coordenadas do Roblox."""
    chave = {}
    ident = np.array([chave.setdefault(tuple(np.round(v, 2)), len(chave)) for v in pos])
    pai = list(range(len(chave)))

    def raiz(i):
        while pai[i] != i:
            pai[i] = pai[pai[i]]
            i = pai[i]
        return i

    for a, b, c in ident[np.asarray(tri)]:
        pai[raiz(a)] = raiz(b)
        pai[raiz(b)] = raiz(c)
    grupos = {}
    for v, i in zip(pos, ident):
        grupos.setdefault(raiz(i), []).append(v)
    caixas = [(np.min(g, 0), np.max(g, 0)) for g in grupos.values()]
    mudou = True
    while mudou:  # junta pedaços encostados (vidro + soquete da mesma lâmpada)
        mudou = False
        for i in range(len(caixas)):
            for j in range(i + 1, len(caixas)):
                (a, b), (c, d) = caixas[i], caixas[j]
                if np.all(c <= b + JUNTA) and np.all(a <= d + JUNTA):
                    caixas[i] = (np.minimum(a, c), np.maximum(b, d))
                    del caixas[j]
                    mudou = True
                    break
            if mudou:
                break
    r = []
    for a, b in caixas:
        c, t = (a + b) / 2, b - a
        r.append(((c[0], c[2], -c[1]), (t[0], t[2], t[1])))
    return sorted(r, key=lambda q: (round(q[0][2], 1), round(q[0][0], 1)))


def main():
    pecas = json.load(open(os.path.join(RAIZ, "assets/modelos/kit.json")))
    linhas, n = [], 0
    for chave in sorted(pecas):
        if chave.startswith("onibus_") or chave.startswith("item_") or not any("__luz" in q["nome"] for q in pecas[chave]["partes"]):
            continue
        partes = {}
        for (parte, mat, tom), (pos, nor, uv, tri) in K.junta_tons(K.constroi(chave).final()).items():
            if mat == "luz":
                partes.setdefault(parte, []).extend((c, t, tom) for c, t in lampadas(pos, tri))
        q = []
        for parte, l in sorted(partes.items()):
            n += len(l)
            q.append(f"{parte} = {{ " + ", ".join("{ %.1f, %.1f, %.1f, %.1f, %.1f }" % (*c, max(t[0], t[2]), t[1]) for c, t, _ in l) + " }")
            print(chave, parte, len(l), [tuple(round(float(v), 1) for v in c) for c, _, _ in l][:6])
        linhas.append(f"\t{chave} = {{ " + ", ".join(q) + " },")
    with open(os.path.join(RAIZ, "src/ReplicatedStorage/Shared/LuzesDados.luau"), "w") as f:
        f.write("-- GERADO por tools/modelagem/luzes.py. NÃO EDITAR. Lâmpadas de cada peça: parte = { { x, y, z, comprimento, altura }, ... }\nreturn {\n" + "\n".join(linhas) + "\n}\n")
    print(n, "lâmpadas em", len(linhas), "peças")


if __name__ == "__main__":
    main()
