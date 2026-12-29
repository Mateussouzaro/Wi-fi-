"""Modelos e planta da rua, sem Blender (Story: LASTBUS-KIT). O Roblox só desenha a frente de cada face: peça do avesso some no jogo e não na prévia.
Confere: tornado e nuvem virados para quem olha, contornos e pneus para fora, e nada da calçada enfiado em fachada (com TODOS os prédios que podem cair em cada lote)."""
import concurrent.futures as cf
import json
import math
import os
import re
import sys

import numpy as np

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path[:0] = [os.path.join(RAIZ, "tools/modelagem"), os.path.join(RAIZ, "tools/mapa")]
import detalhe as D  # noqa: E402
import kit_base as K  # noqa: E402
import kit_util as U  # noqa: E402
import lb_itens  # noqa: E402,F401
import lb_moveis  # noqa: E402,F401
import lb_onibus  # noqa: E402,F401
import lb_props  # noqa: E402,F401
import regiao1  # noqa: E402

feitos, falhas = 0, 0


def check(nome, ok, extra=""):
    global feitos, falhas
    feitos += 1
    if not ok:
        falhas += 1
        print("FAIL", nome, extra)


def furo(peca):
    """Parte da fachada que viraria céu quando a miudeza some de longe."""
    v = json.load(open(os.path.join(RAIZ, "assets/modelos/detalhe.json"), encoding="utf-8"))[peca]
    return D.buracos(D.malhas(peca), {n for _, n in v[1:]}, nx=37, nz=26)[0] if v[0] > D.GRANDE and len(v) > 1 else 0


def faces(peca):
    """{parte__material: (centros, normais com o tamanho da área)} em coordenadas da peça (z para cima)."""
    o = {}
    for (parte, mat, tom), (pos, _, _, tri) in K.junta_tons(peca.final()).items():
        P = np.asarray(pos, float)[np.asarray(tri, int)]
        o[K.nome_obj(parte, mat, tom)] = (P.mean(1), np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]) / 2)
    return o


def de_frente(N, para):
    """Quanto da área olha para o lado dado (vetor por face)."""
    a = np.linalg.norm(N, axis=1)
    return float(a[(N * para).sum(1) > 0].sum() / max(a.sum(), 1e-9))


def volume(C, N):
    """Volume com sinal: positivo = casca fechada virada para fora."""
    return float((C * N).sum() / 3)


# tornado e nuvem ------------------------------------------------------------------------------------------------------------
T = faces(K.constroi("tornado"))
check("o tornado tem os 22 pedaços", len(T) == 22, len(T))
for n, (C, N) in T.items():
    fora = C * (1, 1, 0)
    check(f"tornado: {n} virado para fora", de_frente(N, fora) > .98, round(de_frente(N, fora), 3))
for n, (C, N) in faces(K.constroi("nuvem_teto")).items():
    check(f"nuvem: {n} virada para o chão", de_frente(N, np.array([[0, 0, -1.0]])) > .98)
Q = {n[:6]: np.degrees(np.arctan2(C[:, 1], C[:, 0])) % 360 for n, (C, _) in faces(K.constroi("nuvem_teto")).items()}
P = K.constroi("nuvem_teto").final()
beira = {k[0]: np.degrees(np.arctan2(np.asarray(v[0])[:, 1], np.asarray(v[0])[:, 0])) for k, v in P.items()}
for j in "12":
    a, b = beira[f"Teto{j}A"], beira[f"Teto{j}B"]
    check(f"nuvem {j}: um quarto entra no outro (sem risco de céu na emenda)", a[np.abs(a) < 170].max() > b[b > 0].min() + .5, (a.max(), b.min()))

# contorno em qualquer sentido e pneus -----------------------------------------------------------------------------------------
quad = [(0, 0), (0, 4), (6, 4), (6, 0)]
for nome, pts in (("horário", quad), ("anti-horário", quad[::-1])):
    p = K.Peca("t")
    U.prisma(p, "liso", pts, 0, 2, cima=True, baixo=True)
    C, N = (np.concatenate(x) for x in zip(*faces(p).values()))
    check(f"prisma com contorno {nome} fica para fora", volume(C, N) > 47, round(volume(C, N), 1))
p = K.Peca("t")
lb_moveis.pneu3d(p, (0, 0, 0))
C, N = (np.concatenate(x) for x in zip(*faces(p).values()))
check("pneu solto para fora", volume(C, N) > .5, round(volume(C, N), 2))
for c in ("carro_hatch", "carro_sedan", "carro_perua", "carro_picape", "caminhao"):
    C, N = faces(K.constroi(c))["Fixo__borracha"]
    chao = C[:, 2] < .35            # a borracha encostada no chão tem de olhar para baixo
    check(f"{c}: pneus de fora", chao.sum() > 6 and de_frente(N[chao], np.array([[0, 0, -1.0]])) > .8, (int(chao.sum()), round(de_frente(N[chao], np.array([[0, 0, -1.0]])), 2)))

# vidro do ônibus: só tem o lado de fora. De dentro ele não é desenhado, e quem dirige vê a estrada limpa.
kit = json.load(open(os.path.join(RAIZ, "assets/modelos/kit.json")))
dois = re.compile("|".join(json.load(open(os.path.join(RAIZ, "config/dois_lados.json")))["regras"]))
turvos = [f"{c}/{q['nome']}" for c in kit if c.startswith("onibus_") for q in kit[c]["partes"] if q["nome"].endswith("__vidro") and dois.search(f"{c}/{q['nome']}")]
check("vidro do ônibus não tapa a vista de dentro", not turvos, turvos)
C, N = faces(K.constroi("onibus_casco"))["ParaBrisa__vidro"]
check("para-brisa virado para a frente do ônibus", de_frente(N, np.array([[0, 1.0, 0]])) > .98, round(de_frente(N, np.array([[0, 1.0, 0]])), 2))

# calçada x fachadas ---------------------------------------------------------------------------------------------------------
M, _, _ = regiao1.monta(regiao1.le_kit())
PAREDE = re.compile("parede|tijolo|bloco|zinco|porta_aco|lona|azulejo")
RUA = re.compile("^(placa_|poste|orelhao|lixeira|ponto|banca$|totem|cavalete|hidrante|outdoor)")


def giro(g):
    c, s = math.cos(math.radians(g)), math.sin(math.radians(g))
    return np.array([[c, -s], [s, c]])


def caixas(chave, u, v, z, g, filtro):
    """(centro, meias medidas, giro) de cada parte, na planta (u, v, altura)."""
    G = giro(g)
    for q in kit[chave]["partes"]:
        if filtro(q):
            x, y, zz = q["pos"]
            a = G @ np.array([x, -zz])
            yield q["nome"], np.array([u + a[0], v + a[1], z + y]), np.array([q["tam"][0], q["tam"][2], q["tam"][1]]) / 2, G


paredes = []
for l in M.lotes:
    for c in regiao1.LOTES[l["w"]]:
        if l["t"] == "liso" and c in regiao1.TOLDO:
            continue
        for n, o, h, G in caixas(c, l["u"], l["v"], .5, l["g"], lambda q: PAREDE.search(q["nome"]) and max(q["tam"]) > 6 and min(q["tam"]) < 3.2):
            paredes.append((c + " " + n, o, h, G))
cen = np.array([w[1] for w in paredes])
rai = np.array([np.linalg.norm(w[2]) for w in paredes])
nuvem_de = {}


def pontos(chave):
    """Pontos na superfície de cada parte da peça (vértices, meios de aresta e miolo dos triângulos), na planta."""
    if chave not in nuvem_de:
        T = np.concatenate([np.asarray(v[0], float)[np.asarray(v[3], int)] for v in K.constroi(chave).final().values()])
        nuvem_de[chave] = np.concatenate([T[:, 0], T.mean(1)] + [T[:, a] * (1 - t) + T[:, b] * t for a, b in ((0, 1), (1, 2), (2, 0)) for t in (.1, .25, .4, .55, .7, .85)])
    return nuvem_de[chave]


batem, vistos = {}, 0
for q in M.P:
    if not RUA.match(q["k"]) or q["m"].split(".")[0] in regiao1.MOVEIS:
        continue
    vistos += 1
    W = pontos(q["k"])
    W = np.concatenate([W[:, :2] @ giro(q["g"]).T, W[:, 2:]], 1) + (q["u"], q["v"], q["z"])
    o, r = W.mean(0), np.linalg.norm(W - W.mean(0), axis=1).max()
    for i in np.nonzero(np.linalg.norm(cen - o, axis=1) < rai + r)[0]:
        nome, o2, h2, G2 = paredes[i]
        d = W - o2
        d = np.concatenate([d[:, :2] @ G2, d[:, 2:]], 1)
        if ((np.abs(d) - h2).max(1) < -.02).any():
            batem.setdefault((q["k"], round(q["u"]), round(q["v"])), nome)
check("achou os objetos da calçada", vistos > 60, vistos)
check("nada da calçada entra em fachada ou toldo, com nenhum dos prédios possíveis", not batem, sorted(batem.items())[:12])

# detalhe por distância: escondendo tudo que some de longe, a fachada não abre buraco -----------------------------------------------
MIUDAS, KIT = (json.load(open(os.path.join(RAIZ, "assets/modelos", a), encoding="utf-8")) for a in ("detalhe.json", "kit.json"))
check("toda peça do kit tem a lista de detalhe em dia (tools/modelagem/detalhe.py)", set(MIUDAS) == set(KIT) and all({n for _, n in v[1:]} <= {q["nome"] for q in KIT[p]["partes"]} for p, v in MIUDAS.items()),
      set(KIT) ^ set(MIUDAS))
with cf.ProcessPoolExecutor() as ex:  # grade diferente da que a ferramenta usou
    furos = dict(zip(MIUDAS, ex.map(furo, MIUDAS)))
furadas = {p: round(f, 3) for p, f in furos.items() if f > .012}
check("escondendo a miudeza, nenhuma fachada abre buraco", sum(MIUDAS[p][0] > D.GRANDE for p in MIUDAS) > 30 and not furadas, furadas)

print(f"{feitos} checks, {falhas} falhas")
print("ALL OK" if falhas == 0 else "FALHOU")
