"""olhar.py — olha o hotel de todos os lugares em que a câmera pode estar, com as malhas exatas do kit e o que o celular deixa desenhado.

node tests/run_t.js tests/dump_vista.lua > d.txt                      (depois de tests/converter.sh)
python3 tools/olhar.py d.txt [--n 24] [--semente N] [--saida achados.json] | [--tabela] | [--peso]
--semente N = outros raios e cada ponto de vista um passo (ou um pulo) fora do lugar.
Acha: FALTA = a 1ª coisa que o olho encontraria está escondida (vira vazio); BURACO = o olho não encontra nada (o céu, na rampa, é certo);
FRESTAS = o olho sai de um ambiente por onde não há vão;
JUNTAS = duas superfícies no mesmo plano (piscam); TRAS = parte vista pelo avesso (transparente no Roblox).
--peso = só conta os triângulos que o celular desenha (ambientes à vista, dentro do quadro da câmera) no pior ponto de cada ambiente.
--tabela = reescreve Shared/Visibilidade.luau: de cada ambiente, o que se vê sempre e o que se vê por cada conjunto de portas abertas. São os raios de
todo ponto de vista mais uma varredura por toda sequência de vãos que uma reta atravessa. Use --n 40 (uns 3 min).
Story: FACELESS-SISTEMAS
"""
import argparse
import ctypes
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
sys.path.insert(0, os.path.join(AQUI, "modelagem"))
sys.dont_write_bytecode = True
VAZADO = ("vidro_sujo", "folha_seca")  # materiais com alfa: o olho passa
CACHE = os.path.join(tempfile.gettempdir(), "faceless_olhar")


def _malha(chave):
    import kit_enviar as E
    return chave, [(q[0], (np.asarray(q[2], np.float32)[:, [0, 2, 1]] * (1, 1, -1)).astype(np.float32), np.asarray(q[5], np.int32)) for q in E.objetos(chave)]


def malhas(chaves):
    """{chave: [(nome, pos no Roblox, tri)]}, com cache pela assinatura do código do kit."""
    d = os.path.join(AQUI, "modelagem")
    h = hashlib.sha1(b"".join(open(os.path.join(d, f), "rb").read() for f in sorted(os.listdir(d)) if f.startswith("kit_") and f.endswith(".py"))).hexdigest()[:12]
    os.makedirs(CACHE, exist_ok=True)
    arq = os.path.join(CACHE, h + ".npz")
    r = {}
    if os.path.exists(arq):
        z = np.load(arq)
        for k in z.files:
            c, i, nome, o = k.split("|")
            r.setdefault(c, {}).setdefault((int(i), nome), {})[o] = z[k]
        r = {c: [(n, q["p"], q["t"]) for (i, n), q in sorted(l.items())] for c, l in r.items()}
    falta = sorted(set(chaves) - set(r))
    if falta:
        with ProcessPoolExecutor(4) as ex:
            r.update(ex.map(_malha, falta, chunksize=4))
        np.savez(arq, **{f"{c}|{i}|{n}|{o}": v for c, l in r.items() for i, (n, p, t) in enumerate(l) for o, v in (("p", p), ("t", t))})
    return r


def bloco(forma, tam):
    x, y, z = np.array(tam) / 2
    if forma == "Wedge":
        v = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (x, y, z), (-x, y, z)]
        f = [(0, 1, 2, 3), (3, 2, 4, 5), (0, 5, 4, 1), (1, 4, 2), (0, 3, 5)]
    elif forma == "Cylinder":
        n, a = 14, np.arange(14) * 2 * np.pi / 14
        v = [(s * x, y * np.cos(q), z * np.sin(q)) for s in (-1, 1) for q in a]
        f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
    else:
        v = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
        f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    v = np.array(v, np.float32)
    t = []
    for q in f:
        c, n = v[list(q)].mean(0), np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]])
        q = q if n @ (c - v.mean(0)) > 0 else q[::-1]  # para fora
        t += [(q[0], q[i], q[i + 1]) for i in range(1, len(q) - 1)]
    return v, np.array(t, np.int32)


def le(arq):
    """T = partes, C = pontos de vista, V = o que o cliente mostra {(sala, estado)}, E = portas abertas {estado}, A = ambientes,
    W = vãos {id: (tipo, porta, eixo, c, pos, y, a, b, meia, base, topo, vazado)}."""
    T, C, V, W, A, E = [], [], {}, {}, {}, {"fechadas": set(), "abertas": set()}
    for ln in open(arq, encoding="utf-8"):
        f = ln.rstrip("\n").split("\t")
        if f[0] == "T":
            T.append(dict(forma=f[1], chave=f[2], nome=f[3], grupo=f[4], vao=f[5], vaza=f[6] == "1", tam=tuple(map(float, f[7].split())), m=list(map(float, f[8].split())), m1=list(map(float, f[9].split())) if len(f) > 9 and f[9] else None))
        elif f[0] == "C":
            C.append((tuple(map(float, f[1].split())), f[2], f[3]))
        elif f[0] == "V":
            V[f[1], f[2]] = set(f[3].split(","))
        elif f[0] == "W":
            W[f[1]] = (f[2], f[3], f[4], *map(float, f[5:8]), f[8], f[9], *map(float, f[12:15]), f[11] == "1")
        elif f[0] == "E":
            E[f[1]] = set(f[2].split(",")) - {""}
        elif f[0] == "A":
            A[f[1]] = tuple(map(float, f[2:8]))
    return T, C, V, W, A, E


def fecha(w):
    """Este vão some de vista quando a folha está fechada? (as com visor, as arrombadas e as que são só batente deixam ver sempre)"""
    return (w[1].startswith("porta_") or w[1] == "secreta") and not w[11]


def dentro_da_porta(p, w):
    """A câmera está no plano desta porta? Com ela fechada ninguém fica ali."""
    _, _, eixo, c, pos, y = w[:6]
    u, d = (p[0] - c, p[2] - pos) if eixo == "z" else (p[2] - c, p[0] - pos)
    return abs(d) < 1.25 and abs(u) < 3 and -1 < p[1] - y < 9


class Vazamentos:
    """Raio que sai de um ambiente por onde não há vão = fresta entre paredes, piso ou teto. (A rua, que fica fora da rampa, é aberta.)"""

    def __init__(self, W, A):
        self.nomes = list(A)
        self.idx = {n: i for i, n in enumerate(self.nomes)}
        self.caixa = np.array([(x0, y, z0, x1, y + alt, z1) for x0, z0, x1, z1, y, alt in A.values()], np.float32)
        self.W = [(0 if w[2] == "x" else 2, w[4], w[3], w[5], *w[8:11], self.idx.get(w[6], -1), self.idx.get(w[7], -1)) for w in W.values()]
        self.onde = {}
        self.n = Counter()

    def ve(self, sala, o, d, dist, est, folga=0.12):
        """o [3], d [n, 3], dist [n] (inf = nada) de uma câmera que está em `sala`."""
        if sala not in self.idx:
            return
        atual = np.full(len(d), self.idx[sala])
        vivo = np.ones(len(d), bool)
        for _ in range(6):
            b = self.caixa[atual]
            with np.errstate(divide="ignore", invalid="ignore"):
                ts = np.where(d > 0, (b[:, 3:] - o) / d, np.where(d < 0, (b[:, :3] - o) / d, np.inf))
            eixo = ts.argmin(1)
            t = ts[np.arange(len(d)), eixo]
            vivo &= (dist - t) * np.abs(d[np.arange(len(d)), eixo]) > 1.1  # senão parou dentro do ambiente ou na espessura da parede e do forro
            if not vivo.any():
                return
            p = o + t[:, None] * d
            prox = np.full(len(d), -2)
            for ex, pos, c, y, m, y0, y1, a, bb in self.W:
                u = p[:, 2 if ex == 0 else 0]
                k = vivo & (eixo == ex) & (np.abs(p[:, ex] - pos) < 0.1) & (np.abs(u - c) < m + folga) & (p[:, 1] > y + y0 - folga) & (p[:, 1] < y + y1 + folga) & ((atual == a) | (atual == bb))
                prox[k] = np.where(atual[k] == a, bb, a)
            fora = vivo & (prox == -2) & (atual != self.idx.get("rampa", -9))
            for j in np.nonzero(fora)[0]:
                k = (self.nomes[atual[j]], *(int(round(float(v))) for v in p[j]))
                self.n[k] += 1
                self.onde.setdefault(k, (o.round(2).tolist(), d[j].round(4).tolist(), est, p[j].round(2).tolist()))
            vivo &= prox >= 0
            atual = np.where(vivo, prox, atual)


class Caminhos:
    """O que se vê de cada ambiente e por quais portas o olhar passa: junta raio a raio e escreve Shared/Visibilidade.luau."""
    ARQ = os.path.join(RAIZ, "src/ReplicatedStorage/Shared/Visibilidade.luau")
    RARO = 1 / 20000  # sem sequência de vãos até lá (só o duto, que não é caixa, ou uma fresta): vale a partir desta fração dos raios

    def __init__(self, W, A):
        self.A, self.W = A, W
        self.portas = sorted(k for k, w in W.items() if fecha(w))
        self.bit = {k: 1 << i for i, k in enumerate(self.portas)}
        self.plano = [(0 if W[k][2] == "x" else 2, W[k][4], W[k][3], W[k][5], *W[k][8:11]) for k in self.portas]
        self.ve = defaultdict(set)  # (de, para) -> máscaras de portas
        self.pares = {}  # (de, "a|b", máscara) -> ponto atingido, vindo de
        self.pode = defaultdict(set)  # (de, para) -> máscaras das sequências de vãos que uma reta atravessa
        self.raios, self.sorte = Counter(), Counter()

    def junta(self, sala, nomes, g, o, d, dist, certo=False):
        """Raios de câmeras em `sala` [n] que bateram no grupo nomes[g[n]]. certo = passaram por uma sequência de vãos (varre)."""
        m = np.zeros(len(d), np.int64)
        for i, (e, pos, c, y, meia, y0, y1) in enumerate(self.plano):
            with np.errstate(divide="ignore", invalid="ignore"):
                s = (pos - o[:, e]) / d[:, e]
                u, h = o[:, 2 - e] + s * d[:, 2 - e], o[:, 1] + s * d[:, 1]
            m |= ((s > 0) & (s < dist) & (abs(u - c) < meia + .3) & (h > y + y0 - .3) & (h < y + y1 + .3)).astype(np.int64) << i
        salas = sorted(set(sala))
        si = np.searchsorted(salas, sala).astype(np.int64)
        ch, prim, quantos = np.unique((si * len(nomes) + g) << 32 | m, return_index=True, return_counts=True)
        for k, j, n in zip(ch.tolist(), prim.tolist(), quantos.tolist()):
            de, para, mask = str(salas[(k >> 32) // len(nomes)]), nomes[(k >> 32) % len(nomes)], k & 0xFFFFFFFF
            self.raios[de] += 0 if certo else n
            if para not in ("-", de):
                self.sorte[de, para, mask] += 10 ** 12 if certo else n
                if "|" in para:
                    self.pares.setdefault((de, para, mask), o[j] + d[j] * max(dist[j] - .4, 0))

    def soma(self):
        """Fecha as pontas: porta vista de longe conta para o ambiente do lado de cá; quem é atravessado também aparece; ver é mútuo."""
        for (de, para, m), n in self.sorte.items():
            if n < self.RARO * self.raios[de] and not any(c & m == c for s in para.split("|") for x in ((de, s), (s, de)) for c in self.pode[x]):
                self.pares.pop((de, para, m), None)
            elif "|" not in para:
                self.ve[de, para].add(m)
        for (de, para, m), p in self.pares.items():
            a, b = para.split("|")
            if de in (a, b) or any(k & m == k for x in (a, b) for k in self.ve.get((de, x), ())):
                continue
            c = self.A.get(a)
            perto = c and c[0] - .6 <= p[0] <= c[2] + .6 and c[1] - .6 <= p[2] <= c[3] + .6 and c[4] - 1 <= p[1] <= c[4] + c[5] + 1
            self.ve[de, a if perto else b].add(m)
        for (de, para), l in list(self.ve.items()):
            for m in list(l):
                for k in self.portas:
                    if m & self.bit[k]:
                        for s in self.W[k][6:8]:
                            if s not in (de, "-"):
                                self.ve[de, s].add(m)
        for (a, b), l in list(self.ve.items()):
            self.ve[b, a] |= l
        for k, w in self.W.items():  # quem está do outro lado do vão, com ele aberto
            if "-" not in w[6:8]:
                for a, b in (w[6:8], w[7:5:-1]):
                    self.ve[a, b].add(self.bit.get(k, 0))
        suite = lambda s: (re.match(r"q\d+", s) or [s])[0]
        for a in self.A:
            for b in self.A:
                if a != b and suite(a) == suite(b):  # quarto, hall e banheiro andam juntos
                    self.ve[a, b].add(0)
        for k, l in self.ve.items():
            menor = []
            for m in sorted(l, key=lambda m: (m.bit_count(), m)):
                if not any(x & m == x for x in menor):
                    menor.append(m)
            self.ve[k] = set(menor)

    def grava(self):
        de = defaultdict(dict)
        for (a, b), l in self.ve.items():
            if l:
                de[a][b] = "true" if 0 in l else "{ " + ", ".join("{ " + ", ".join(f'"{k}"' for k in self.portas if m & self.bit[k]) + " }" for m in sorted(l, key=lambda m: (m.bit_count(), m))) + " }"
        corpo = "".join(f"\t{a} = {{ " + ", ".join(f"{b} = {c}" for b, c in sorted(l.items())) + " },\n" for a, l in sorted(de.items()))
        open(self.ARQ, "w", encoding="utf-8").write(
            "-- GERADO por tools/olhar.py --tabela (refaça ao mudar paredes, vãos ou peças grandes em HotelDados). NÃO EDITAR.\n"
            "-- De cada ambiente, os outros que aparecem: true = sempre; senão, os conjuntos de portas (ids dos vãos) que, abertas, deixam ver até lá.\nreturn {\n" + corpo + "}\n")
        return sum(len(l) for l in de.values()), sum(len(l) for l in self.ve.values())


def correntes(A, W, abre):
    """Toda sequência de vãos que uma reta consegue atravessar saindo de cada ambiente. Os ambientes são caixas: a reta nunca volta ao mesmo.
    Ficam de fora as janelas e as portas que nunca abrem (as que não estão em `abre`); a boca do duto leva ao ambiente de mesmo nome."""
    P = {k: (0 if w[2] == "x" else 2, w[4], w[3], w[8], w[5] + w[9], w[5] + w[10], *((x if x != "-" else k) for x in w[6:8])) for k, w in W.items() if (w[0] == "duto" or "-" not in w[6:8]) and (not fecha(w) or k in abre)}

    def reta(l):  # na planta: se existe uma reta por todos os segmentos, existe uma que passa por duas pontas
        s = [P[k] for k in l]
        pt = lambda q, u: (q[1], u) if q[0] == 0 else (u, q[1])
        for i in range(len(s)):
            for j in range(i + 1, len(s)):
                for u in (-1, 1):
                    for v in (-1, 1):
                        (ax, az), (bx, bz) = pt(s[i], s[i][2] + u * s[i][3]), pt(s[j], s[j][2] + v * s[j][3])
                        dx, dz, ok = bx - ax, bz - az, True
                        for q in s:
                            d, o, e, f = (dx, ax, dz, az) if q[0] == 0 else (dz, az, dx, ax)
                            if abs(d) < 1e-6 or abs(f + e * (q[1] - o) / d - q[2]) > q[3] + .02:
                                ok = False
                                break
                        if ok:
                            return True
        return len(s) == 1

    r = []

    def anda(de, sala, l, vistos):
        for k, q in P.items():
            if sala in q[6:8] and k not in l:
                para = q[7] if q[6] == sala else q[6]
                if para in vistos or (l and P[l[-1]][:2] == q[:2]) or not reta(l + [k]):
                    continue
                r.append((de, l + [k]))
                anda(de, para, l + [k], vistos | {para})

    for a in A:
        anda(a, a, [], {a})
    return P, r


def varre(cena, cam, A, W, C, abre, nomeg, gp, n):
    """Olha por cada sequência de vãos, com as folhas dela fora do caminho, de qualquer lugar onde a câmera cabe (de pé, agachada ou no pulo)."""
    P, ls = correntes(A, W, abre)
    voxel = {}
    for (x, y, z), s, _ in C:
        if s in A:
            v = voxel.setdefault(s, np.zeros((int(A[s][2] - A[s][0]) + 1, 30, int(A[s][3] - A[s][1]) + 1), bool))
            i, j, k = x - A[s][0], y - A[s][4], z - A[s][1]
            v[max(int(i - 1.5), 0):int(i + 2.5), max(int(j - .6), 0):int(j + 5.6), max(int(k - 1.5), 0):int(k + 2.5)] = True
    rng, total = np.random.default_rng(5), 0

    def ponto(q, m):
        p = np.empty((m, 3))
        p[:, q[0]], p[:, 1], p[:, 2 - q[0]] = q[1], rng.uniform(q[4], q[5], m), rng.uniform(q[2] - q[3], q[2] + q[3], m)
        return p

    for de, l in ls:
        s, m = de, 0
        for k in l:
            s, m = P[k][7] if P[k][6] == s else P[k][6], m | cam.bit.get(k, 0)
        cam.pode[de, s].add(m)
        if de not in voxel:
            continue
        x0, z0, x1, z1, y, alt = A[de]
        q = [P[k] for k in l]
        a = ponto(q[0], n)
        if len(q) == 1:
            o = np.stack([rng.uniform(x0, x1, n), rng.uniform(y, y + alt, n), rng.uniform(z0, z1, n)], 1)
            d = a - o
        else:
            b = ponto(q[-1], n)
            d = b - a
            ok = np.ones(n, bool)
            for e, pos, c, meia, y0, y1, _, _ in q[1:-1]:
                with np.errstate(divide="ignore", invalid="ignore"):
                    s = (pos - a[:, e]) / d[:, e]
                    ok &= (abs(a[:, 2 - e] + s * d[:, 2 - e] - c) < meia) & (a[:, 1] + s * d[:, 1] > y0) & (a[:, 1] + s * d[:, 1] < y1)
            a, d = a[ok], d[ok]
            with np.errstate(divide="ignore", invalid="ignore"):
                fim = np.where(d > 0, (a - (x0, y, z0)) / d, np.where(d < 0, (a - (x1, y + alt, z1)) / d, np.inf)).min(1)
            o = a - d * (rng.uniform(0, 1, len(a)) * fim)[:, None]
        i = (o - (x0, y, z0)).astype(int)
        ok = (i >= 0).all(1) & (i[:, 0] < voxel[de].shape[0]) & (i[:, 1] < 30) & (i[:, 2] < voxel[de].shape[2]) & (abs(o[:, q[0][0]] - q[0][1]) > .1)
        ok[ok] = voxel[de][tuple(i[ok].T)]
        o, d = o[ok].astype(np.float32), d[ok]
        if not len(o):
            continue
        d = (d / np.linalg.norm(d, axis=1, keepdims=True)).astype(np.float32)
        at = cena.ativo(set(l)) & np.array([not (p["est"] == "1" and p["vao"] in l) for p in cena.partes])
        r = cena.olha(o, d[:, None], at.astype(np.uint8)[None], np.zeros(len(o)))
        passa = {s for k in l for s in P[k][6:8]}  # o que se vê por uma fresta de outro cômodo não conta
        ok = np.nonzero((r["parte"][:, 0] >= 0) & np.array([bool(passa & set(g.split("|"))) for g in nomeg])[gp[r["parte"][:, 0]]])[0]
        total += len(o)
        if len(ok):
            cam.junta(np.full(len(ok), de), nomeg, gp[r["parte"][ok, 0]], o[ok], d[ok], r["dist"][ok, 0], True)
    print(f"{len(ls)} sequências de vãos, {total / 1e6:.1f} milhões de raios por elas")


def aplica(m, p):
    r = np.array(m[3:]).reshape(3, 3)  # linhas = eixos X, Y e Z da peça no mundo
    return (p @ r + np.array(m[:3])).astype(np.float32)


class Cena:
    """Partes do hotel em triângulos do mundo; cada folha de porta entra duas vezes (fechada e aberta)."""

    def __init__(self, T):
        M = malhas({t["chave"] for t in T if t["chave"] != "-"})
        self.partes, tris, dono, sem = [], [], [], Counter()
        for t in T:
            v = tri = None
            if t["chave"] != "-" and t["forma"] == "Malha":
                l = M[t["chave"]]
                q = [x for x in l if x[0] == t["nome"]]
                if not q:  # mesmo molde com outro material (build.py REVESTIR): a parte do mesmo grupo e tamanho
                    g = t["nome"].split("__")[0]
                    q = sorted((x for x in l if x[0].split("__")[0] == g), key=lambda x: np.abs(np.ptp(x[1], 0) - np.array(t["tam"])).sum())
                if q:
                    v, tri = q[0][1], q[0][2]
                    k = np.array(t["tam"]).max() / max(np.ptp(v, 0).max(), 1e-6)  # escala da peça
                    v = (v - (v.min(0) + v.max(0)) / 2) * k  # o CFrame da MeshPart é o meio da malha
            if v is None:
                if t["forma"] == "Malha":
                    sem[t["chave"] + "/" + t["nome"]] += 1
                v, tri = bloco(t["forma"], t["tam"])
            for est, m in (("0", t["m"]), ("1", t["m1"])):
                if m is None:
                    continue
                tris.append(aplica(m, v)[tri].reshape(-1, 9))
                dono.append(np.full(len(tri), len(self.partes), np.int32))
                self.partes.append(dict(t, est=est if t["m1"] else "-"))
        self.tris, self.dono, self.sem = np.concatenate(tris), np.concatenate(dono), sem
        self.vaza = np.array([p["vaza"] or any(p["nome"].split("__")[1:2] == [x] for x in VAZADO) for p in self.partes])
        so = os.path.join(CACHE, "olhar.so")
        fonte = os.path.join(AQUI, "olhar.c")
        if not os.path.exists(so) or os.path.getmtime(so) < os.path.getmtime(fonte):
            subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-fno-finite-math-only", "-fopenmp", "-shared", "-fPIC", "-o", so, fonte, "-lm"], check=True)
        self.c = ctypes.CDLL(so)
        self.nos = self.c.monta(len(self.dono), self.tris.astype(np.float32).ctypes.data_as(ctypes.c_void_p), self.dono.ctypes.data_as(ctypes.c_void_p))

    def ativo(self, aberto):
        """Partes opacas presentes com os vãos de `aberto` abertos."""
        return np.array([not z and (p["est"] == "-" or (p["est"] == "1") == (p["vao"] in aberto)) for p, z in zip(self.partes, self.vaza)], np.uint8)

    def olha(self, olhos, dirs, ativos, qual, junto=0.0):
        nc, nd = dirs.shape[:2]
        o, d = np.ascontiguousarray(olhos, np.float32), np.ascontiguousarray(dirs, np.float32)
        at, qual = np.ascontiguousarray(ativos, np.uint8), np.ascontiguousarray(qual, np.int32)
        r = [np.empty((nc, nd), t) for t in (np.int32, np.float32, np.int32, np.int32, np.int32)]
        P = lambda a: a.ctypes.data_as(ctypes.c_void_p)
        self.c.olha(nc, nd, P(o), P(d), P(at), P(qual), at.shape[1], ctypes.c_float(junto), *map(P, r))
        return dict(zip(("parte", "dist", "tri", "gemea", "tras"), r))


def direcoes(nc, n, semente=7):
    """nc cubos de 6 faces n×n, cada um girado ao acaso: juntos cobrem todas as direções."""
    a = (np.arange(n) + .5) / n * 2 - 1
    u, v = np.meshgrid(a, a)
    um = np.ones_like(u)
    base = np.concatenate([np.stack(q, -1).reshape(-1, 3) for q in ((um, u, v), (-um, u, v), (u, um, v), (u, -um, v), (u, v, um), (u, v, -um))])
    base /= np.linalg.norm(base, axis=1, keepdims=True)
    q = np.random.default_rng(semente).normal(size=(nc, 4))
    q /= np.linalg.norm(q, axis=1, keepdims=True)
    w, x, y, z = q.T
    R = np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1).reshape(-1, 3, 3)
    return np.einsum("cij,dj->cdi", R, base).astype(np.float32)


def passo(cena, olhos, C, A, semente):
    """Outros pontos de vista: cada um dá um passo de até 1,2 para um lado (um em três também pula), sem atravessar nada nem mudar de ambiente."""
    rng = np.random.default_rng(semente)
    u = rng.uniform(-1.2, 1.2, olhos.shape)
    u[:, 1] = [rng.uniform(.5, 5) if c[2] == "pe" and rng.random() < .33 else 0 for c in C]
    d = np.linalg.norm(u, axis=1)
    r = cena.olha(olhos, (u / d[:, None])[:, None], cena.ativo(set())[None], np.zeros(len(olhos)))
    novo = olhos + u
    caixa = np.array([(A[c[1]][0], A[c[1]][4], A[c[1]][1], A[c[1]][2], A[c[1]][4] + A[c[1]][5], A[c[1]][3]) if c[1] in A else (0,) * 6 for c in C])
    ok = ((r["parte"][:, 0] < 0) | (r["dist"][:, 0] > d + .4)) & (novo > caixa[:, :3] + .05).all(1) & (novo < caixa[:, 3:] - .05).all(1)
    print(f"{ok.sum()} pontos de vista mudaram de lugar")
    return np.where(ok[:, None], novo, olhos).astype(np.float32)


def peso(cena, C, V):
    """O que o aparelho desenha: partes de grupos à vista dentro do cone da câmera (75° na vertical, tela 19,5:9), olhando para 12 lados."""
    n = len(cena.partes)
    tri = np.bincount(cena.dono, minlength=n)
    v = cena.tris.reshape(-1, 3)
    d = np.repeat(cena.dono, 3)
    lo, hi = np.full((n, 3), np.inf), np.full((n, 3), -np.inf)
    np.minimum.at(lo, d, v)
    np.maximum.at(hi, d, v)
    meio, raio = (lo + hi) / 2, np.linalg.norm(hi - lo, axis=1) / 2
    grupos = [None if p["grupo"] == "-" else set(p["grupo"].split("|")) for p in cena.partes]
    mv = np.radians(75) / 2
    mh = np.arctan(np.tan(mv) * 19.5 / 9)
    r = {}
    for est in ("fechadas", "abertas"):
        lado = np.array([p["est"] == "-" or (p["est"] == "1") == (est == "abertas") for p in cena.partes])
        ve = {s: lado & np.array([g is None or bool(g & V[s, est]) for g in grupos]) for s in {c[1] for c in C} if (s, est) in V}
        for o, s, _ in C:
            if s not in ve:
                continue
            q = np.nonzero(ve[s])[0]
            u = meio[q] - o
            for k in range(12):
                a = k * np.pi / 6
                pf, pl = u[:, 0] * np.sin(a) + u[:, 2] * np.cos(a), u[:, 0] * np.cos(a) - u[:, 2] * np.sin(a)
                x = (pf > -raio[q]) & (abs(pl) * np.cos(mh) - pf * np.sin(mh) < raio[q]) & (abs(u[:, 1]) * np.cos(mv) - pf * np.sin(mv) < raio[q])
                w = int(tri[q[x]].sum())
                if w > r.get((s, est), (0,))[0]:
                    r[s, est] = (w, int(x.sum()), np.round(o, 1).tolist(), k * 30)
    for (s, est), (w, m, o, k) in sorted(r.items(), key=lambda e: -e[1][0]):
        print(f"{s:18s} {est:9s} {w:7d} triângulos em {m:4d} partes   de {o} virado {k}°")
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dump")
    ap.add_argument("--n", type=int, default=24)
    ap.add_argument("--saida")
    ap.add_argument("--tabela", action="store_true")
    ap.add_argument("--semente", type=int, default=0)
    ap.add_argument("--peso", action="store_true")
    a = ap.parse_args()
    T, C, V, W, A, E = le(a.dump)
    vaza = Vazamentos(W, A)
    cena = Cena(T)
    partes = cena.partes
    print(f"{len(T)} partes, {len(cena.dono)} triângulos, {len(C)} pontos de vista; malhas trocadas por bloco: {dict(cena.sem)}", flush=True)
    if a.peso:
        return peso(cena, C, V)
    grupos = [set(p["grupo"].split("|")) if p["grupo"] != "-" else None for p in partes]
    olhos = np.array([c[0] for c in C], np.float32)
    salas = [c[1] for c in C]
    if a.semente:
        olhos = passo(cena, olhos, C, A, a.semente)
    na_porta = [{k for k, w in W.items() if (w[1].startswith("porta_") or w[1] == "secreta") and dentro_da_porta(o, w)} for o in olhos]
    lados = defaultdict(set)  # vão -> ambientes dos dois lados
    for p in partes:
        if p["vao"] != "-" and p["grupo"] != "-":
            lados[p["vao"]] |= set(p["grupo"].split("|"))
    todos = range(len(C))
    if a.tabela:
        cam = Caminhos(W, A)
        jobs = [("fechadas", E["fechadas"], todos), ("abertas", E["abertas"], todos), ("mista", {v for v in E["abertas"] if v in W and fecha(W[v])}, todos)]
    else:
        jobs = [(e, l, todos if len(l) != 1 else [i for i, s in enumerate(salas) if s in lados[next(iter(l))]]) for e, l in E.items()]
    falta, buraco, juntas, tras, ondet = Counter(), [], Counter(), Counter(), defaultdict(list)
    onde, ondej = {}, {}
    raios = 0
    idx = {g: i for i, g in enumerate(sorted({p["grupo"] for p in partes}))}
    gp = np.array([idx[p["grupo"]] for p in partes])
    nomeg = sorted(idx, key=idx.get)
    for est, aberto, quais in jobs:
        quais = np.array([i for i in quais if salas[i] != "-" and not na_porta[i] - aberto])
        if not len(quais):
            continue
        at = cena.ativo(aberto)[None]
        geral = len(aberto) != 1
        for ini in range(0, len(quais), 600):
            q = quais[ini:ini + 600]
            d = direcoes(len(q), a.n, 1000 + 7919 * a.semente + ini + (0 if est == "fechadas" else 1))
            r = cena.olha(olhos[q], d, at, np.zeros(len(q)), 0.004 if est == "fechadas" else 0)
            raios += d.shape[0] * d.shape[1]
            if a.tabela:
                for ii in range(0, len(q), 100):
                    k = q[ii:ii + 100]
                    pt = r["parte"][ii:ii + 100].ravel()
                    ok = np.nonzero(pt >= 0)[0]
                    cam.junta(np.array(salas)[k].repeat(d.shape[1])[ok], nomeg, gp[pt[ok]], olhos[k].repeat(d.shape[1], 0)[ok], d[ii:ii + 100].reshape(-1, 3)[ok], r["dist"][ii:ii + 100].ravel()[ok])
                continue
            for k, i in enumerate(q):
                ve = V[salas[i], est]
                pt = r["parte"][k]
                ok = pt >= 0
                longe = np.nonzero(~ok | (r["dist"][k] > 3))[0]
                if est in ("fechadas", "abertas"):
                    vaza.ve(salas[i], olhos[i], d[k][longe], np.where(ok[longe], r["dist"][k][longe], np.inf), est)
                g = np.bincount(gp[pt[ok]], minlength=len(idx))
                for gi in np.nonzero(g)[0]:
                    nome = nomeg[gi]
                    if nome == "-":
                        continue
                    if not (set(nome.split("|")) & ve):
                        falta[salas[i], est if geral else "só " + est, nome] += int(g[gi])
                        onde.setdefault((salas[i], nome), (C[i], d[k][np.nonzero(ok & (gp[np.maximum(pt, 0)] == gi))[0][0]].tolist()))
                if (~ok).any():
                    buraco += [(i, est, d[k][j]) for j in np.nonzero(~ok)[0]]
                if est == "fechadas":
                    for j in np.nonzero(r["gemea"][k] >= 0)[0]:
                        x, y = partes[pt[j]], partes[r["gemea"][k][j]]
                        ch = tuple(sorted(((x["chave"], x["nome"]), (y["chave"], y["nome"]))))
                        juntas[ch] += 1
                        ondej.setdefault(ch, []).append((olhos[i] + d[k][j] * r["dist"][k][j]).round(2).tolist())
                    for j in np.nonzero(r["tras"][k] >= 0)[0]:
                        c = (partes[r["tras"][k][j]]["chave"], partes[r["tras"][k][j]]["nome"])
                        tras[c] += 1
                        ondet[c].append([olhos[i].tolist(), d[k][j].round(4).tolist(), round(float(r["dist"][k][j]), 2)])
    print(f"{raios / 1e6:.1f} milhões de raios")
    if a.tabela:
        varre(cena, cam, A, W, C, E["abertas"], nomeg, gp, 4000 * a.n)
        cam.soma()
        return print("Visibilidade: %d pares de ambientes, %d caminhos" % cam.grava())
    print(f"\nFALTA ({len(falta)} casos): ambiente da câmera, portas, o que está escondido e devia aparecer, raios")
    for k, n in falta.most_common(60):
        c, dr = onde[k[0], k[2]]
        print("  %-16s %-22s %-28s %6d   de %s (%s) para %s" % (*k, n, c[0], c[2], np.round(dr, 2).tolist()))
    # buracos: onde o raio deixa o último ambiente
    cx = Counter()
    ex = {}
    for i, est, dr in buraco:
        p = olhos[i] + dr * 0.0
        k = (salas[i], est, tuple(int(v) for v in np.round(dr * 2)))
        cx[k] += 1
        ex.setdefault(k, (C[i][0], np.round(dr, 3).tolist()))
    print(f"\nBURACO: {len(buraco)} raios sem nada na frente")
    if a.saida:
        json.dump(dict(falta=[[*k, n, onde[k[0], k[2]]] for k, n in falta.most_common()], buraco=[[C[i][0], salas[i], est, dr.tolist()] for i, est, dr in buraco],
                       juntas=[[*map(list, k), n, ondej[k][:: max(1, len(ondej[k]) // 40)]] for k, n in juntas.most_common()], tras=[[*k, n, ondet[k][:: max(1, len(ondet[k]) // 12)][:12]] for k, n in tras.most_common()],
                       frestas=[[*k, n, *vaza.onde[k]] for k, n in vaza.n.most_common()]), open(a.saida, "w"))
    print(f"\nFRESTAS: {sum(vaza.n.values())} raios saem de um ambiente por onde não há vão, em {len(vaza.n)} lugares: (ambiente, x, y, z) raios, câmera, direção, portas, ponto")
    for k, n in vaza.n.most_common(60):
        print("  %-52s %5d  %s" % (k, n, vaza.onde[k]))
    print("\nJUNTAS (raios):")
    for k, n in juntas.most_common(25):
        print("  %6d  %s/%s  =  %s/%s   em %s" % (n, *k[0], *k[1], ondej[k][len(ondej[k]) // 2]))
    print("\nTRAS (raios):", ", ".join(f"{c}/{n} {q}" for (c, n), q in tras.most_common(20)))


if __name__ == "__main__":
    main()
