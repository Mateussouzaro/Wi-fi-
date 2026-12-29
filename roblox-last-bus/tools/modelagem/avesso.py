"""Acha faces viradas do avesso (o Roblox só desenha a frente; a prévia do Blender desenha os dois lados e não mostra o erro).

blender -b --python tools/modelagem/avesso.py -- [regex] [--parte i/n]
Atira raios em cada peça de fora (em volta, de cima e de baixo) e de dentro: o primeiro triângulo que o raio acha tem de estar de frente.
Imprime peça, parte__material, quanto do que se vê está do avesso e de que lado. Face escondida de propósito (encostada na parede) também aparece.

blender -b --python tools/modelagem/avesso.py -- --cena cena.txt ... : o mesmo, mas de dentro do jogo: atira da câmera de cada cena despejada
(tools/foto/foto.sh despeja) para todos os lados e só acusa o que o jogador veria do avesso. Story: LASTBUS-KIT
"""
import importlib
import json
import math
import os
import re
import sys

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import kit_base as K  # noqa: E402

for m in sorted(f[:-3] for f in os.listdir(AQUI) if f.startswith("lb_") and f.endswith(".py")):
    importlib.import_module(m)

a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
DOIS_LADOS = re.compile("|".join(json.load(open(os.path.join(AQUI, "../../config/dois_lados.json")))["regras"]))    # MeshPart.DoubleSided no jogo


VAZADO = ("vidro", "tela", "folhagem", "funil", "funil_nevoa", "poeirao")


def esfera(k):
    for q in range(k):
        h = 1 - 2 * (q + .5) / k
        r, t = math.sqrt(1 - h * h), q * 2.399963
        yield Vector((r * math.cos(t), r * math.sin(t), h))


def cenas(arquivos, longe=700.0, raios=26000):
    pecas = {}

    def malhas(c):
        if c not in pecas:
            pecas[c] = {}
            for (parte, mat, tom), (pos, nor, uv, tri) in K.junta_tons(K.constroi(c).final()).items():
                q = np.asarray(pos, float)[:, [0, 2, 1]] * (1, 1, -1)
                lo, hi = q.min(0), q.max(0)
                pecas[c][K.nome_obj(parte, mat, tom)] = (q - (lo + hi) / 2, np.maximum(hi - lo, 1e-6), np.asarray(tri, int), mat)
        return pecas[c]

    soma = {}
    for arq in arquivos:
        L = open(arq, encoding="utf-8").read().splitlines()
        cam = np.array([float(v) for v in L[0].split(";")[1].split(",")][:3])
        Vs, Fs, dono, base = [], [], [], 0
        for l in L[1:]:
            tipo, c, n, cf, tam, tr = l.split(";")[:6]
            x, t = np.array([float(v) for v in cf.split(",")]), np.array([float(v) for v in tam.split(",")])
            if float(tr) > .98 or np.linalg.norm(x[:3] - cam) - np.linalg.norm(t) / 2 > longe:
                continue
            if tipo != "K":
                h = t / 2                                  # peça simples: caixa, sempre de frente
                V = np.array([(i, j, k) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]) * h
                T = np.array([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)])
                nome = "caixa"
            else:
                m = malhas(c).get(n)
                if m is None:
                    continue
                V, T, nome = m[0] * (t / m[1]), m[2], f"{c} {n}"
                if m[3] in VAZADO:
                    continue                               # vê-se através: não tampa nem acusa
                if DOIS_LADOS.search(f"{c}/{n}"):
                    nome = "caixa"                         # tampa, e está de frente para todo lado
            Vs.append(V @ x[3:].reshape(3, 3).T + x[:3])
            Fs.append(T + base)
            base += len(V)
            dono += [nome] * len(T)
        V, T = np.concatenate(Vs), np.concatenate(Fs)
        N = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
        arv = BVHTree.FromPolygons(V.tolist(), T.tolist())
        vistos, tras, pts = 0, {}, {}
        for d in esfera(raios):
            _, _, k, dist = arv.ray_cast(Vector(cam), d)
            if k is None or dono[k] == "caixa":
                continue
            vistos += 1
            if float(np.dot(N[k], d)) > 0 and dono[k] != "caixa":
                # o motor pula a face de costas; se logo atrás dela há uma de frente, ninguém nota
                o, resta, bom = dist, .4, False
                while resta > 0:
                    _, _, j, e = arv.ray_cast(Vector(cam) + d * (o + .002), d, resta)
                    if j is None:
                        break
                    if float(np.dot(N[j], d)) < 0 or dono[j] == "caixa":
                        bom = True
                        break
                    o, resta = o + e + .002, resta - e - .002
                if bom:
                    continue
                q = tras.setdefault(dono[k], [0, 1e9])
                q[0] += 1
                q[1] = min(q[1], dist)
                pts.setdefault(dono[k], []).append(np.array(cam) + np.array(d) * dist)
        for n, (q, dist) in sorted(tras.items(), key=lambda z: -z[1][0]):
            if q >= 3:
                w = soma.setdefault(n, [0, 1e9, []])
                w[0] += q
                w[1] = min(w[1], dist)
                w[2].append(os.path.basename(arq)[:-4])
        for n, q in pts.items():
            if len(q) >= 3:
                q = np.array(q)
                print(f"  onde {n}: câmera {np.round(cam, 1)}, de {np.round(q.min(0), 1)} a {np.round(q.max(0), 1)}")
        print(f"CENA {os.path.basename(arq)[:-4]}: {vistos} raios em peças, {sum(q for q, _ in tras.values())} do avesso")
    for n, (q, dist, onde) in sorted(soma.items(), key=lambda z: -z[1][0]):
        print(f"AVESSO {n}: {q} raios, o mais perto a {dist:.1f}; em {' '.join(onde[:6])}")


if "--cena" in a:
    cenas([v for v in a if v.endswith(".txt")])
    raise SystemExit
i, n = (int(v) for v in a[a.index("--parte") + 1].split("/")) if "--parte" in a else (0, 1)
filtro = next((v for v in a if not v.startswith("--") and "/" not in v), ".")
chaves = [c for c in sorted(K.PECAS) if re.search(filtro, c)][i::n]


for c in chaves:
    V, F, dono = [], [], []
    for (parte, mat, tom), (pos, nor, uv, tri) in K.junta_tons(K.constroi(c).final()).items():
        base = len(V)
        V += [tuple(map(float, p)) for p in pos]
        F += [tuple(int(k) + base for k in t) for t in tri]
        dono += [f"{parte}__{mat}"] * len(tri)
    if not F:
        continue
    A = np.array(V)
    T = np.array(F)
    N = np.cross(A[T[:, 1]] - A[T[:, 0]], A[T[:, 2]] - A[T[:, 0]])
    arv = BVHTree.FromPolygons(V, F)
    lo, hi = A.min(0), A.max(0)
    meio, R = Vector((lo + hi) / 2), float(np.linalg.norm(hi - lo)) / 2 + .5
    conta = {}

    def atira(o, d, lado):
        _, _, k, _ = arv.ray_cast(o, d)
        if k is None:
            return None
        tras = float(np.dot(N[k], d)) > 0
        q = conta.setdefault((dono[k], lado), [0, 0])
        q[0] += 1
        q[1] += tras
        return tras

    g = 21
    for lado, elev in (("lado", 4), ("cima", 40), ("alto", 80), ("baixo", -30)):
        for az in range(0, 360, 45):
            e, z = math.radians(elev), math.radians(az)
            d = -Vector((math.cos(e) * math.cos(z), math.cos(e) * math.sin(z), math.sin(e)))
            u = d.cross(Vector((0, 0, 1))).normalized()
            w = u.cross(d)
            for p in np.linspace(-R, R, g):
                for q in np.linspace(-R, R, g):
                    atira(meio - d * (R + 5) + u * float(p) + w * float(q), d, lado)
    # de dentro: pontos soltos na caixa; o que nasce dentro de uma coisa maciça vê quase tudo do avesso e não conta
    rnd = np.random.default_rng(7)
    for p in lo + (hi - lo) * rnd.random((60, 3)):
        guarda = {k: list(v) for k, v in conta.items()}
        r = [atira(Vector(p), d, "dentro") for d in esfera(40)]
        r = [x for x in r if x is not None]
        if not r or sum(r) > .45 * len(r):
            conta = guarda
    total = {}
    for (d, lado), (q, t) in conta.items():
        total[lado] = total.get(lado, 0) + q
    for (d, lado), (q, t) in sorted(conta.items()):
        if DOIS_LADOS.search(f"{c}/{d}"):
            continue
        if t >= 6 and t > .03 * q and t > .004 * total[lado]:
            print(f"AVESSO {c} {d} {lado}: {t} de {q} ({100 * t / q:.0f}%)")
print("AVESSO fim", len(chaves), "peças")
