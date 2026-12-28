#!/usr/bin/env python3
"""O que flutua ou afunda: para cada peça do kit posta no hotel, o quanto falta entre ela e o chão, a parede ou o teto (conforme o pivô).

  node tests/run_t.js tests/dump_vista.lua > vista.txt     (ou tests/dump_lobby.lua)
  python3 tools/apoio.py vista.txt

FLUTUA = nenhum ponto de apoio encosta; BEIRA = menos de um terço encosta; AFUNDA = a base está dentro do que a segura."""
import re
import sys

import numpy as np

import olhar as O

ESTRUTURA = re.compile(r"^(parede|piso|teto|friso|rodape|quina|escada|porta|janela|balaustrada|pilar|painel_patamar|pendente|corrimao|duto|passa_|armario_boca|elevador_moldura|portao|arco|coluna|degrau)")
FOLGA, FUNDO = 0.10, 0.12


def pivos():
    r = {}
    for ln in open(O.RAIZ + "/design/kit.md", encoding="utf-8"):
        m = re.match(r"\| `(\w+)` \|[^|]*\| (\w+) \|", ln)
        if m:
            r[m[1]] = m[2]
    return r


def pecas(cena):
    """Índices das partes de cada exemplar (as linhas de um modelo vêm juntas no dump)."""
    r, nomes = [], set()
    for i, p in enumerate(cena.partes):
        if p["chave"] == "-" or p["est"] == "1":
            continue
        if not r or cena.partes[r[-1][-1]]["chave"] != p["chave"] or p["nome"] in nomes or i - r[-1][-1] > 2:
            r.append([])
            nomes = set()
        r[-1].append(i)
        nomes.add(p["nome"])
    return r


def main():
    T, _, _, _, A, _ = O.le(sys.argv[1])
    cena, piv = O.Cena(T), pivos()
    ordem = np.argsort(cena.dono, kind="stable")
    ini = np.searchsorted(cena.dono[ordem], np.arange(len(cena.partes) + 1))
    base = cena.ativo(set())
    olhos, dirs, qual, masc, inst = [], [], [], [], []
    for q in pecas(cena):
        ch = cena.partes[q[0]]["chave"]
        pv = piv.get(ch) or piv.get(re.sub(r"_b$", "", ch))
        if pv not in ("chao", "parede", "teto") or ESTRUTURA.match(ch):
            continue
        V = np.unique(np.concatenate([cena.tris[ordem[ini[i]:ini[i + 1]]].reshape(-1, 3) for i in q]).round(3), axis=0)
        R = np.array(cena.partes[q[0]]["m"][3:]).reshape(3, 3)
        d = {"chao": np.array([0, -1.0, 0]), "teto": np.array([0, 1.0, 0]), "parede": R[2]}[pv]
        h = V @ d
        P = V[h > h.max() - 0.05]
        P = P[np.linspace(0, len(P) - 1, min(len(P), 40)).astype(int)]
        for rec in (0.06, 0.6):  # de perto = falta apoio; de longe = está enterrada
            olhos.append(P - d * (P @ d - h.max() + rec)[:, None])
            dirs.append(np.repeat(d[None], len(P), 0))
            qual.append(np.full(len(P), len(masc)))
        m = base.copy()
        m[q] = 0
        masc.append(m)
        inst.append((ch, pv, len(P), P.mean(0).round(1).tolist()))
    o, d = np.concatenate(olhos).astype(np.float32), np.concatenate(dirs).astype(np.float32)[:, None]
    r = cena.olha(o, d, np.array(masc), np.concatenate(qual))
    dist, parte = np.where(r["parte"][:, 0] >= 0, r["dist"][:, 0], 99.0), r["parte"][:, 0]
    k = 0
    saida = []
    sala = lambda p: next((n for n, (x0, z0, x1, z1, y, alt) in A.items() if x0 <= p[0] <= x1 and z0 <= p[2] <= z1 and y - 1 <= p[1] <= y + alt + 1), "?")
    for ch, pv, n, c in inst:
        perto, longe = dist[k:k + n] - 0.06, dist[k + n:k + 2 * n] - 0.6
        em = parte[k:k + n][np.argmin(perto)]
        k += 2 * n
        lugar = f"{ch:26s} {pv:7s} {sala(c):16s} {c}"
        sobre = cena.partes[em]["chave"] if em >= 0 else "nada"
        falta = np.minimum(perto, np.where(np.abs(longe) < 0.55, np.maximum(longe, 0), 99))  # apoio acima da base = está dentro, não flutua
        perto = falta
        if perto.min() > FOLGA:
            saida.append((-perto.min(), f"FLUTUA {perto.min():6.2f}  {lugar} acima de {sobre}"))
        elif (perto < FOLGA + 0.05).mean() < 0.34:
            saida.append((-0.05, f"BEIRA  {(perto < FOLGA + 0.05).mean():6.0%}  {lugar} em {sobre}"))
        fundo = -longe
        if np.median(fundo) > FUNDO:
            saida.append((-np.median(fundo), f"AFUNDA {np.median(fundo):6.2f}  {lugar}"))
    print(f"{len(inst)} peças; {len(saida)} avisos")
    print(*(s for _, s in sorted(saida, key=lambda q: (q[1][:6], q[0]))), sep="\n")


if __name__ == "__main__":
    main()
