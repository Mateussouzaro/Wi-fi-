#!/usr/bin/env python3
"""gerar.py — encadeia as regiões e grava o mapa inteiro (precisa do kit.json com os pontos).
  src/ReplicatedStorage/Shared/RotaDados.luau    eixo das duas rotas, paradas, regiões e pontos com nome (os dois lados leem)
  src/ServerStorage/Mapas/RegiaoN.luau           peças e lotes de cada região, por trecho de 100 studs (só o servidor)
  src/ServerStorage/Mapas/Terminal.luau          o terminal das salas (lobby), de terminal.py
uso: python3 tools/mapa/gerar.py        Story: LASTBUS-CIDADE"""
import glob
import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *

n_ = lambda v: ("%.2f" % v).rstrip("0").rstrip(".") if v % 1 else str(int(v))
giro_ = lambda g: n_((g - 90 + 180) % 360 - 180)
pos = lambda q: f"{n_(q['v'])}, {n_(q['z'])}, {n_(q['u'])}, {giro_(q['g'])}"


def regioes():
    """(número, módulo, Mapa, trilha A, trilha B) de cada região, uma começando onde a outra acaba."""
    kit, s, v, r = le_kit(), 0.0, 0.0, []
    for k in range(1, 9):
        if not os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), f"regiao{k}.py")):
            break
        mod = importlib.import_module(f"regiao{k}")
        M, A, B = mod.monta(kit, s, v)
        for a, b in zip((A.s, A.v, A.u, A.h), (B.s, B.v, B.u, B.h)):
            assert abs(a - b) < 1e-6, f"região {k}: as duas rotas não se encontram"
        assert abs(A.u) < 1e-6 and abs(A.h) < 1e-6, f"região {k}: não termina no eixo"
        r.append((k, mod, M, A, B))
        s, v = A.s, A.v
    return r


def separadas(A, B):
    """s em que os dois braços já estão a mais de 6 studs um do outro, e o último em que ainda estão."""
    d = [p[0] for p, q in zip(pontos_da_rota(A), pontos_da_rota(B)) if abs(p[1] - q[1]) > 6]
    return (d[0], d[-1]) if d else None


def pecas(fonte, M):
    chaves = sorted({q["k"] for q in M.P})
    ix = {c: i + 1 for i, c in enumerate(chaves)}
    T = {}
    for q in M.P:
        fim = (f', "{q["m"]}"' if q["m"] or q["so"] else "") + (f', "{q["so"]}"' if q["so"] else "")
        T.setdefault(math.floor(q["v"] / 100), ([], []))[0].append(f"{{{ix[q['k']]}, {pos(q)}{fim}}}")
    for q in M.lotes:
        fim = f", 0, {q['b']}" if q.get("b") else ", 1" if q["t"] == "liso" else ""
        T.setdefault(math.floor(q["v"] / 100), ([], []))[1].append(f"{{{q['w']}, {n_(q['v'])}, {n_(getattr(M, 'ALTURA_LOTE', .5))}, {n_(q['u'])}, {giro_(q['g'])}{fim}}}")
    lotes = getattr(M, "LOTES", LOTES)
    o = [f"-- GERADO por tools/mapa/gerar.py ({fonte}.py). NÃO EDITAR. Story: LASTBUS-CIDADE",
         "-- trechos[n] = { p = peças { chave, x, y, z, giro, marca, destino }, l = lotes { largura, x, y, z, giro, 1 = só prédio sem toldo, bloco = lotes de mesmo número saem iguais } } com x de 100*n a 100*(n+1)",
         "local M = {}", "M.CHAVES = { " + ", ".join(f'"{c}"' for c in chaves) + " }",
         "M.LOTES = { " + ", ".join(f"[{w}] = {{ " + ", ".join(f'"{c}"' for c in L) + " }" for w, L in lotes.items()) + " }",
         "M.LISOS = { " + ", ".join(f"[{w}] = {{ " + ", ".join(f'"{c}"' for c in L if c not in TOLDO) + " }" for w, L in lotes.items()) + " }", "M.trechos = {"]
    for t in sorted(T):
        o.append(f"\t[{t}] = {{ p = {{ {', '.join(T[t][0])} }}, l = {{ {', '.join(T[t][1])} }} }},")
    return "\n".join(o + ["}", "return M"]) + "\n"


def estrada(R):
    o = ["-- GERADO por tools/mapa/gerar.py. NÃO EDITAR. Story: LASTBUS-CIDADE",
         "-- regioes = { ini, fim (s), x0, x1, chao, cor, y }; paradas = { separa, junta (s da bifurcação), ini, fim, s (da parada), A, B = lugares }; rotas = { s, x, z, rumo };",
         "-- pontos = { nome, x, y, z, giro, destino }", "local M = {}", f"M.KM = {n_(KM)}", f"M.MEIA_PISTA = {n_(MEIA)}"]
    fim = {}
    for _, mod, _, A, _ in R:
        fim.update({d: s for d, s in getattr(mod, "fins", lambda A: {})(A).items()})
    fim.setdefault("longa", fim["curta"])
    o.append("M.FIM = { " + ", ".join(f"{d} = {n_(round(s, 2))}" for d, s in fim.items()) + " }")
    o.append("M.regioes = {")
    for k, _, M, A, _ in R:
        c = getattr(M, "chao", ("terra", "FFFFFF", 0))
        o.append(f"\t{{ ini = {n_(round(A[0]['s'], 2))}, fim = {n_(round(A.s, 2))}, x0 = {n_(round(A[0]['v'], 2))}, x1 = {n_(round(A.v, 2))}, chao = \"{c[0]}\", cor = 0x{c[1]}, y = {n_(c[2])} }},")
    o += ["}", "M.paradas = {"]
    for k, _, M, A, B in R:
        q = getattr(M, "parada", None)
        if q:
            sep = separadas(A, B)
            lug = "".join(f", {l} = {{ " + ", ".join(f'"{x}"' for x in q[l]) + " }" for l in "AB" if l in q)
            o.append(f"\t{{ regiao = {k}, " + (f"separa = {n_(round(sep[0], 2))}, junta = {n_(round(sep[1], 2))}, " if sep else "") + f"ini = {n_(q['ini'])}, fim = {n_(q['fim'])}, s = {n_(q['s'])}{lug} }},")
    o += ["}", "M.pontos = {"]
    for q in sorted((q for r in R for q in r[2].pontos), key=lambda q: q["n"]):
        o.append(f"\t{{ \"{q['n']}\", {pos(q)}{', ' + chr(34) + q['so'] + chr(34) if q['so'] else ''} }},")
    o += ["}", "M.rotas = {"]
    for nome, i in (("A", 3), ("B", 4)):
        P = []
        for r in R:
            P += [p for p in pontos_da_rota(r[i]) if not P or p[0] > P[-1][0] + 1e-6]
        o.append(f"\t{nome} = {{ " + ", ".join(f"{{{n_(round(s_, 2))}, {n_(round(v, 2))}, {n_(round(u, 2))}, {n_(round(h, 2))}}}" for s_, u, v, h in P) + " },")
    return "\n".join(o + ["}", "return M"]) + "\n"


if __name__ == "__main__":
    R = regioes()
    pasta = os.path.join(RAIZ, "src/ServerStorage/Mapas")
    os.makedirs(pasta, exist_ok=True)
    for f in glob.glob(pasta + "/Regiao*.luau"):
        if int(os.path.basename(f)[6:-5]) > len(R):
            os.remove(f)
    for k, _, M, A, _ in R:
        t = pecas(f"regiao{k}", M)
        assert len(t) < 200000, f"região {k}: {len(t)} caracteres (o Studio aceita até 200 mil)"
        open(f"{pasta}/Regiao{k}.luau", "w").write(t)
        print(f"região {k}: {len(M.P)} peças, {len(M.lotes)} lotes, {len(M.pontos)} pontos, km {A[0]['s'] / KM:.2f} a {A.s / KM:.2f}, {len(t) // 1024} KB")
    M = importlib.import_module("terminal").monta(le_kit())
    open(f"{pasta}/Terminal.luau", "w").write(pecas("terminal", M))
    print(f"terminal: {len(M.P)} peças")
    t = estrada(R)
    assert len(t) < 200000
    open(os.path.join(RAIZ, "src/ReplicatedStorage/Shared/RotaDados.luau"), "w").write(t)
    print("estrada:", len(t) // 1024, "KB")
