"""kit_base.py — modelador das peças do LAST BUS (numpy puro; o Blender só entra na prévia). Copiado do FACELESS.

Eixos do Blender: x = largura, y = frente (+), z = cima; 1 unidade = 1 stud. No Roblox vira (x, z, -y).
Cada peça é uma Peca: polígonos agrupados por (parte, material). UV automática na escala do material
(assets/materiais/receitas.json), com o veio da madeira seguindo a tábua. Normais suaves por ângulo;
quinas chanfradas levam a normal da face grande, então a luz desenha a aresta sem gastar malha.
solido() e ponto() guardam as caixas de colisão e os pontos de uso junto da peça. Story: LASTBUS-KIT
"""
import json
import math
import os
import random
import struct
import zlib
from contextlib import contextmanager

import numpy as np

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
STUDS = {k: v["studs"] for k, v in json.load(open(os.path.join(RAIZ, "assets/materiais/receitas.json"))).items()}
GRAO_V = {"madeira_pintada", "madeira_velha", "teto_ondulado", "zinco", "telha", "casca"}  # fotos cujo veio corre em V
UP = np.array([0.0, 0.0, 1.0])
X, Y, Z = np.eye(3)
PECAS = {}


def peca(*chaves):
    """Registra uma função geradora para uma ou mais chaves do kit (a função recebe a Peca vazia)."""
    def deco(f):
        for c in chaves:
            PECAS[c] = f
        return f
    return deco


def constroi(chave):
    p = Peca(chave)
    PECAS[chave](p)
    return p


def vec(*a):
    return np.array(a, float)


def uni(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-12)


def normal_pol(P):
    q = np.roll(P, -1, 0)
    n = np.array([((P[:, 1] - q[:, 1]) * (P[:, 2] + q[:, 2])).sum(), ((P[:, 2] - q[:, 2]) * (P[:, 0] + q[:, 0])).sum(),
                  ((P[:, 0] - q[:, 0]) * (P[:, 1] + q[:, 1])).sum()])
    return n / 2  # comprimento = área


def rot(eixo, graus):
    a = math.radians(graus)
    x, y, z = uni(eixo)
    c, s, t = math.cos(a), math.sin(a), 1 - math.cos(a)
    m = np.eye(4)
    m[:3, :3] = [[t * x * x + c, t * x * y - s * z, t * x * z + s * y], [t * x * y + s * z, t * y * y + c, t * y * z - s * x],
                 [t * x * z - s * y, t * y * z + s * x, t * z * z + c]]
    return m


def mov(x, y, z):
    m = np.eye(4)
    m[:3, 3] = (x, y, z)
    return m


def esc(x, y=None, z=None):
    return np.diag([x, x if y is None else y, x if z is None else z, 1.0])


def eixos_uv(mat, n, veio):
    """Eixos U e V no plano da face: V para cima em parede; com veio, a madeira acompanha a tábua."""
    if veio is not None:
        g = np.asarray(veio, float) - n * np.dot(veio, n)
        if np.linalg.norm(g) < 0.25:  # topo da tábua
            e = np.eye(3)[int(np.argmin(np.abs(n)))]
            g = e - n * np.dot(e, n)
        g = uni(g)
        return (np.cross(g, n), g) if mat in GRAO_V else (g, np.cross(n, g))
    if abs(n[2]) < 0.92:
        t = uni(np.cross(UP, n))
        return t, np.cross(n, t)
    return X.copy(), np.cross(n, X)


class Peca:
    def __init__(s, chave):
        s.chave, s.g, s.parte, s.tom, s._m = chave, {}, "Fixo", None, [np.eye(4)]
        s.r = random.Random(zlib.crc32(chave.encode()))
        s.cols, s.pts = [], []

    # -------------------------------------------------------------- estado
    @contextmanager
    def em(s, *ms):
        """Aplica transformações locais (da esquerda para a direita) ao que for desenhado dentro."""
        m = s._m[-1]
        for k in ms:
            m = m @ k
        s._m.append(m)
        yield
        s._m.pop()

    @contextmanager
    def como(s, parte):
        a, s.parte = s.parte, parte
        yield
        s.parte = a

    @contextmanager
    def cor(s, tom):
        """Tinge o que for desenhado dentro ('#RRGGBB'): vira SurfaceAppearance.Color, que multiplica a foto."""
        a, s.tom = s.tom, tom.lstrip("#").upper()
        yield
        s.tom = a

    def deforma(s, parte, f):
        """Aplica f(P) (n x 3 -> n x 3) à parte e refaz as normais."""
        for k in s.g:
            if k[0] == parte:
                s.g[k] = [(f(P), uv, None) for P, uv, _ in s.g[k]]

    def _giro(s, giro):
        """(matriz atual, ângulo em graus ao redor de z já somado ao da transformação)."""
        m = s._m[-1]
        return m, math.degrees(math.atan2(m[1, 0], m[0, 0])) + giro

    def solido(s, x0, x1, y0, y1, z0, z1, giro=0, tipo=""):
        """Caixa de colisão invisível. tipo: '' parede/móvel, 'chao' (dá para andar em cima), 'leve' (some no estrago 3)."""
        m, g = s._giro(giro)
        c = m[:3, :3] @ vec((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2) + m[:3, 3]
        k = np.linalg.norm(m[:3, :3], axis=0)
        s.cols.append(([float(v) for v in c], [abs(x1 - x0) * k[0], abs(y1 - y0) * k[1], abs(z1 - z0) * k[2]], g, tipo))

    def ponto(s, nome, x, y, z, giro=0):
        """Ponto com nome (luz, item, uso, assento). giro = para onde olha, em graus ao redor de z (0 = +y)."""
        m, g = s._giro(giro)
        s.pts.append((nome, [float(v) for v in m[:3, :3] @ vec(x, y, z) + m[:3, 3]], g))

    def acaso(s):
        return (s.r.random(), s.r.random())

    # -------------------------------------------------------------- polígono
    def poly(s, mat, P, n=None, uv=None, veio=None, desl=(0, 0)):
        P = np.asarray(P, float)
        a = normal_pol(P)
        L = np.linalg.norm(a)
        if L < 1e-9:
            return
        if uv is None:
            t, b = eixos_uv(mat, a / L, veio)
            st = STUDS.get(mat, 4)
            uv = np.stack([P @ t / st + desl[0], P @ b / st + desl[1]], -1)
        m = s._m[-1]
        Q = P @ m[:3, :3].T + m[:3, 3]
        if n is not None:
            n = np.broadcast_to(np.asarray(n, float), P.shape) @ np.linalg.inv(m[:3, :3])
            n = n / np.linalg.norm(n, axis=1, keepdims=True)
        uv = np.asarray(uv, float)
        if np.linalg.det(m[:3, :3]) < 0:  # espelhado: refaz o sentido
            Q, uv, n = Q[::-1], uv[::-1], None if n is None else n[::-1]
        s.g.setdefault((s.parte, mat, s.tom), []).append((Q, uv, n))

    # -------------------------------------------------------------- caixa chanfrada
    def caixa(s, mat, x0, x1, y0, y1, z0, z1, ch=0.04, sem="", veio=None, desl=None):
        """Caixa com quinas chanfradas. sem = faces ausentes, ex.: 'y- z-'."""
        lo, hi = np.array([x0, y0, z0], float), np.array([x1, y1, z1], float)
        ch = min(ch, 0.45 * float((hi - lo).min()))
        falta = set(sem.split())
        tem = {(a, d): f"{'xyz'[a]}{'+' if d > 0 else '-'}" not in falta for a in range(3) for d in (-1, 1)}
        desl = s.acaso() if desl is None else desl
        if veio is None and mat in ("mogno", "madeira_velha", "madeira_pintada"):
            veio = np.eye(3)[int(np.argmax(hi - lo))]
        ini = [lo[a] + (ch if tem[(a, -1)] else 0) for a in range(3)]
        fim = [hi[a] - (ch if tem[(a, 1)] else 0) for a in range(3)]
        B = lambda a, d: hi[a] if d > 0 else lo[a]
        E = lambda a, d: fim[a] if d > 0 else ini[a]
        nor = lambda a, d: np.eye(3)[a] * d

        def ponto(**k):
            return [k["xyz"[i]] for i in range(3)]

        def emite(P, N, ref):
            P, N = np.array(P, float), np.array(N, float)
            if np.dot(normal_pol(P), ref) < 0:
                P, N = P[::-1], N[::-1]
            t, b = eixos_uv(mat, uni(N[0]), veio)
            st = STUDS.get(mat, 4)
            s.poly(mat, P, N, np.stack([P @ t / st + desl[0], P @ b / st + desl[1]], -1))

        for a in range(3):
            b, c = [i for i in range(3) if i != a]
            for d in (-1, 1):
                if tem[(a, d)]:
                    q = []
                    for u, v in ((ini[b], ini[c]), (fim[b], ini[c]), (fim[b], fim[c]), (ini[b], fim[c])):
                        p = np.zeros(3)
                        p[a], p[b], p[c] = B(a, d), u, v
                        q.append(p)
                    emite(q, [nor(a, d)] * 4, nor(a, d))
        for a, b in ((0, 1), (0, 2), (1, 2)):
            c = 3 - a - b
            for da in (-1, 1):
                for db in (-1, 1):
                    if tem[(a, da)] and tem[(b, db)]:
                        q = []
                        for (pa, pb, w) in ((B(a, da), E(b, db), ini[c]), (E(a, da), B(b, db), ini[c]), (E(a, da), B(b, db), fim[c]), (B(a, da), E(b, db), fim[c])):
                            p = np.zeros(3)
                            p[a], p[b], p[c] = pa, pb, w
                            q.append(p)
                        A, D = nor(a, da), nor(b, db)
                        emite(q, [A, D, D, A], A + D)
        for dx in (-1, 1):
            for dy in (-1, 1):
                for dz in (-1, 1):
                    if tem[(0, dx)] and tem[(1, dy)] and tem[(2, dz)]:
                        q = [vec(B(0, dx), E(1, dy), E(2, dz)), vec(E(0, dx), B(1, dy), E(2, dz)), vec(E(0, dx), E(1, dy), B(2, dz))]
                        emite(q, [nor(0, dx), nor(1, dy), nor(2, dz)], vec(dx, dy, dz))

    # -------------------------------------------------------------- moldura varrida
    def perfil(s, mat, caminho, secao, normal=Y, fechado=False, tampas=False, desl=None):
        """Varre a seção [(a, b)] pelo caminho plano, com meia-esquadria. Caminho para a direita de quem olha
        (−x numa parede): a = para cima, b = para fora da parede (na direção de normal)."""
        C = np.asarray(caminho, float)
        n, sec = uni(normal), np.asarray(secao, float)
        N = len(C)
        seg = [uni(C[(i + 1) % N] - C[i]) for i in range(N if fechado else N - 1)]
        q = []
        for i in range(N):
            ant = seg[i - 1] if (fechado or i > 0) else seg[0]
            pro = seg[i % len(seg)] if (fechado or i < N - 1) else seg[-1]
            q1, q2 = np.cross(n, ant), np.cross(n, pro)
            q.append((q1 + q2) / max(1 + np.dot(q1, q2), 0.15))
        G = np.array([[C[i] + q[i] * a + n * b for a, b in sec] for i in range(N)])
        vv = np.r_[0, np.cumsum(np.hypot(*np.diff(sec, axis=0).T))]
        desl = s.acaso() if desl is None else desl
        st, ac = STUDS.get(mat, 4), 0.0
        for i, t in enumerate(seg):
            j = (i + 1) % N
            for k in range(len(sec) - 1):
                P = np.array([G[i, k], G[j, k], G[j, k + 1], G[i, k + 1]])
                u = (ac + (P - C[i]) @ t) / st
                v = np.array([vv[k], vv[k], vv[k + 1], vv[k + 1]]) / st
                uv = np.stack([-v, u] if mat in GRAO_V else [u, v], -1) + desl
                s.poly(mat, P, None, uv)
            ac += float(np.linalg.norm(C[j] - C[i]))
        if tampas and not fechado:
            s.tampa(mat, G[0][::-1], -seg[0])
            s.tampa(mat, G[-1], seg[-1])

    def tampa(s, mat, P, fora):
        """Fecha uma seção (leque a partir do centro) virada para 'fora'."""
        P = np.asarray(P, float)
        c = P.mean(0)
        for i in range(len(P)):
            t = np.array([c, P[i], P[(i + 1) % len(P)]])
            if np.dot(normal_pol(t), fora) < 0:
                t = t[::-1]
            s.poly(mat, t, uni(fora))

    # -------------------------------------------------------------- almofada (anéis retangulares)
    def aneis(s, mat, x0, x1, z0, z1, passos, veio=Z, y0=0.0, miolo=None):
        """Retângulos concêntricos [(recuo, y)]: moldura e campo saltado de uma almofada, de frente para +y."""
        k = min(1.0, (min(x1 - x0, z1 - z0) / 2 - 0.05) / max(passos[-1][0], 1e-6))
        passos = [(r * k, a * k) for r, a in passos] if k < 1 else passos
        d1, d2 = s.acaso(), s.acaso()
        ret = lambda r: (vec(x1 - r, 0, z0 + r), vec(x0 + r, 0, z0 + r), vec(x0 + r, 0, z1 - r), vec(x1 - r, 0, z1 - r))
        for (r0, a), (r1, b) in zip(passos[:-1], passos[1:]):
            A, B = ret(r0), ret(r1)
            for i in range(4):
                j = (i + 1) % 4
                s.poly(mat, [A[i] + Y * (y0 + a), A[j] + Y * (y0 + a), B[j] + Y * (y0 + b), B[i] + Y * (y0 + b)], veio=(X, Z)[i % 2], desl=d1)
        r, b = passos[-1]
        s.poly(miolo or mat, [q + Y * (y0 + b) for q in ret(r)], veio=veio, desl=d2)

    def quadro(s, mat, xs, zs, y, mont=0.42, trav=0.34, passos=None, bordas=(1, 1, 1, 1), veio=Z, miolo=None):
        """Montantes e travessas com uma almofada por célula. xs, zs = eixos das divisões (crescentes).
        bordas = fator da peça nas pontas (esq, dir, baixo, cima): 0.5 quando emenda com o módulo vizinho."""
        passos = passos or [(0, 0), (0.05, -0.06), (0.09, -0.08), (0.13, -0.08), (0.36, -0.01), (0.385, 0.0)]
        fx = lambda i: (bordas[0] if i == 0 else 0.5, bordas[1] if i == len(xs) - 1 else 0.5)
        ex = []  # faixa ocupada por cada montante
        for i, x in enumerate(xs):
            if i == 0:
                ex.append((x, x + mont * bordas[0]))
            elif i == len(xs) - 1:
                ex.append((x - mont * bordas[1], x))
            else:
                ex.append((x - mont / 2, x + mont / 2))
        ez = []
        for i, z in enumerate(zs):
            if i == 0:
                ez.append((z, z + trav * bordas[2]))
            elif i == len(zs) - 1:
                ez.append((z - trav * bordas[3], z))
            else:
                ez.append((z - trav / 2, z + trav / 2))
        F = lambda a, b, c, d, v: s.poly(mat, [(b, y, c), (a, y, c), (a, y, d), (b, y, d)], veio=v, desl=s.acaso())
        for a, b in ex:
            F(a, b, zs[0], zs[-1], Z)
        for i in range(len(xs) - 1):
            a, b = ex[i][1], ex[i + 1][0]
            for c, d in ez:
                F(a, b, c, d, X)
            for k in range(len(zs) - 1):
                s.aneis(mat, a, b, ez[k][1], ez[k + 1][0], passos, veio, y, miolo)

    # -------------------------------------------------------------- plano com vãos
    def placa(s, mat, x0, x1, z0, z1, y=0.0, vaos=(), desl=(0, 0), veio=None):
        """Pano vertical de frente para +y, recortado por vãos retangulares (x0, x1, z0, z1)."""
        zs = sorted({z0, z1, *[min(max(v[i], z0), z1) for v in vaos for i in (2, 3)]})
        for a, b in zip(zs[:-1], zs[1:]):
            m = (a + b) / 2
            cortes = sorted((max(v[0], x0), min(v[1], x1)) for v in vaos if v[2] < m < v[3])
            x = x0
            for c, d in cortes + [(x1, x1)]:
                if c - x > 1e-6:
                    s.poly(mat, [(c, y, a), (x, y, a), (x, y, b), (c, y, b)], desl=desl, veio=veio)
                x = max(x, d)

    def chao(s, mat, x0, x1, y0, y1, z=0.0, desl=(0, 0), baixo=False, veio=None):
        P = [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]
        s.poly(mat, P[::-1] if baixo else P, desl=desl, veio=veio)

    # -------------------------------------------------------------- torneado, tubo e superfícies
    def torno(s, mat, pontos, c=(0, 0, 0), eixo=Z, seg=16, a0=0.0, a1=360.0, veio=False, ondas=None, desl=None):
        """Revolução do perfil [(raio, altura)] de baixo para cima. ondas=(n, amp): borda ondulada (amp cresce com a altura)."""
        w = uni(eixo)
        u = uni(np.cross(w, X) if abs(w[0]) < 0.9 else np.cross(w, Y)) if abs(w[2]) < 0.99 else X * 1.0
        v = np.cross(w, u)
        p = np.asarray(pontos, float)
        cheio = abs(a1 - a0 - 360) < 1e-6
        ang = np.radians(np.linspace(a0, a1, seg + 1))
        L = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
        st = STUDS.get(mat, 4)
        giros = max(1, round(2 * math.pi * p[:, 0].max() / st)) * (1 if cheio else (a1 - a0) / 360)
        desl = s.acaso() if desl is None else desl
        c = np.asarray(c, float)

        def P(i, j):
            r, h = p[j]
            if ondas:
                r = r * (1 + ondas[1] * (j / (len(p) - 1)) ** 2 * math.cos(ondas[0] * ang[i]))
            return c + (u * math.cos(ang[i]) + v * math.sin(ang[i])) * r + w * h

        for i in range(seg):
            for j in range(len(p) - 1):
                Q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]
                a, b = i / seg * giros, (i + 1) / seg * giros
                T = [(a, L[j] / st), (b, L[j] / st), (b, L[j + 1] / st), (a, L[j + 1] / st)]
                if veio:
                    T = [(y, x) for x, y in T]
                if p[j, 0] < 1e-6:
                    Q, T = [Q[0], Q[2], Q[3]], [T[0], T[2], T[3]]
                elif p[j + 1, 0] < 1e-6:
                    Q, T = Q[:3], T[:3]
                s.poly(mat, Q, None, np.array(T) + desl)

    def tubo(s, mat, caminho, r, seg=8, pontas=True, fechado=False, desl=None, raios=None):
        """Cano pelo caminho 3D (transporte paralelo). raios = raio em cada ponto (opcional)."""
        C = np.asarray(caminho, float)
        n = len(C)
        T = np.array([uni((C[(i + 1) % n] if fechado or i < n - 1 else C[i]) - (C[i - 1] if fechado or i > 0 else C[i])) for i in range(n)])
        e = np.cross(T[0], Z) if abs(T[0][2]) < 0.9 else np.cross(T[0], X)
        e = uni(e)
        E = [e]
        for i in range(1, n):
            e = uni(E[-1] - T[i] * np.dot(E[-1], T[i]))
            E.append(e)
        ang = np.linspace(0, 2 * math.pi, seg + 1)
        R = [r] * n if raios is None else raios
        A = np.array([[C[i] + R[i] * (E[i] * math.cos(a) + np.cross(T[i], E[i]) * math.sin(a)) for a in ang] for i in range(n)])
        st = STUDS.get(mat, 4)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))] / st
        g = max(1, round(2 * math.pi * r / st))
        desl = s.acaso() if desl is None else desl
        for i in range(n if fechado else n - 1):
            k = (i + 1) % n
            l1 = L[i + 1] if i + 1 < n else L[i] + float(np.linalg.norm(C[0] - C[-1])) / st
            for j in range(seg):
                Q = [A[i, j], A[i, j + 1], A[k, j + 1], A[k, j]]
                uv = np.array([(L[i], j / seg * g), (L[i], (j + 1) / seg * g), (l1, (j + 1) / seg * g), (l1, j / seg * g)])
                s.poly(mat, Q, None, (uv[:, ::-1] if mat in GRAO_V else uv) + desl)
        if pontas and not fechado:
            s.tampa(mat, A[0][:-1][::-1], -T[0])
            s.tampa(mat, A[-1][:-1], T[-1])

    def malha(s, mat, G, uv=None, inverte=False, dupla=0.0, desl=(0, 0), escala=None):
        """Grade de pontos G[i][j] -> quadriláteros. dupla > 0 desenha também o verso, deslocado (tecido)."""
        G = np.asarray(G, float)
        ni, nj = G.shape[:2]
        if uv is None:
            st = escala or STUDS.get(mat, 4)
            du = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2).mean(1))] / st
            dv = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=1), axis=2).mean(0))] / st
            uv = np.stack(np.meshgrid(du, dv, indexing="ij"), -1)
        uv = np.asarray(uv, float) + desl
        for i in range(ni - 1):
            for j in range(nj - 1):
                ids = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                if inverte:
                    ids = ids[::-1]
                P, T = [G[k] for k in ids], [uv[k] for k in ids]
                if dupla:
                    n = uni(normal_pol(np.array(P))) * dupla
                    s.poly(mat, P, None, T)
                    s.poly(mat, [q - n for q in P[::-1]], None, T[::-1])
                else:
                    s.poly(mat, P, None, T)

    def macia(s, mat, x0, x1, y0, y1, z0, z1, r=0.25, estufa=0.0, meio=2, sem="", f=None, desl=None, leve=False):
        """Caixa estofada: cantos redondos, faces estufadas. f(P) deforma os pontos (vincos, afundado)."""
        lo, hi = vec(x0, y0, z0), vec(x1, y1, z1)
        r = min(r, 0.49 * float((hi - lo).min()))
        falta, desl = set(sem.split()), s.acaso() if desl is None else desl
        cs = []
        for a in range(3):
            m = list(np.linspace(lo[a] + r, hi[a] - r, meio + 1))
            cs.append([lo[a]] + m + [hi[a]] if leve else [lo[a], lo[a] + 0.35 * r] + m + [hi[a] - 0.35 * r, hi[a]])

        def pos(p):
            q = np.clip(p, lo + r, hi - r)
            d = p - q
            L = np.linalg.norm(d)
            return q + d / L * r if L > 1e-9 else p

        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for d in (-1, 1):
                if f"{'xyz'[a]}{'+' if d > 0 else '-'}" in falta:
                    continue
                G = np.zeros((len(cs[b]), len(cs[c]), 3))
                for i, u in enumerate(cs[b]):
                    for j, v in enumerate(cs[c]):
                        p = np.zeros(3)
                        p[a], p[b], p[c] = (hi if d > 0 else lo)[a], u, v
                        q = pos(p)
                        ku, kv = (2 * (u - lo[b]) / (hi[b] - lo[b]) - 1), (2 * (v - lo[c]) / (hi[c] - lo[c]) - 1)
                        q[a] += d * estufa * (1 - ku ** 2) * (1 - kv ** 2)
                        G[i, j] = q if f is None else f(q)
                n = np.eye(3)[a] * d
                t, bb = eixos_uv(mat, n, None)
                st = STUDS.get(mat, 4)
                s.malha(mat, G, np.stack([G @ t / st, G @ bb / st], -1), inverte=d < 0, desl=desl)

    def rebite(s, mat, p, r=0.06, eixo=Y, seg=6):
        s.torno(mat, [(r, 0), (r * 0.75, r * 0.45), (0, r * 0.62)], p, eixo, seg)

    # -------------------------------------------------------------- saída
    def final(s, ang=38.0):
        """{(parte, mat, tom): (pos, nor, uv, tri)} já com normais e triângulos."""
        out, cosm = {}, math.cos(math.radians(ang))
        for k, polys in s.g.items():
            fn = [normal_pol(P) for P, _, _ in polys]
            viz = {}
            for i, (P, _, n) in enumerate(polys):
                if n is None:
                    for v in P:
                        viz.setdefault(tuple(np.round(v, 3)), []).append(i)
            un = [uni(a) for a in fn]
            pos, nor, uv, tri, idx = [], [], [], [], {}
            for i, (P, T, n) in enumerate(polys):
                ids = []
                for j, v in enumerate(P):
                    if n is None:
                        w = sum(fn[q] for q in viz[tuple(np.round(v, 3))] if np.dot(un[q], un[i]) > cosm)
                        w = uni(w)
                    else:
                        w = n[j]
                    ch = (*np.round(v, 4), *np.round(w, 2), *np.round(T[j], 4))
                    if ch not in idx:
                        idx[ch] = len(pos)
                        pos.append(v)
                        nor.append(w)
                        uv.append(T[j])
                    ids.append(idx[ch])
                tri += [(ids[0], ids[q], ids[q + 1]) for q in range(1, len(ids) - 1) if len({ids[0], ids[q], ids[q + 1]}) == 3]
            out[k] = (np.array(pos), np.array(nor), np.array(uv), np.array(tri, int))
        return out


def _rgb(t):
    return np.array([int((t or "FFFFFF").lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)], float)


def junta_tons(f, minimo=16.0, perto=11.0):
    """Junta, dentro da mesma parte e material, os tons de área pequena ou quase iguais ao tom mais próximo: menos malhas, menos desenho
    na placa de vídeo. f = o que Peca.final() devolve. Materiais que acendem ('luz') e as partes nomeadas de uso ficam como estão."""
    grupos = {}
    for (parte, mat, tom), d in f.items():
        a = float(np.linalg.norm(np.cross(d[0][d[3][:, 1]] - d[0][d[3][:, 0]], d[0][d[3][:, 2]] - d[0][d[3][:, 0]]), axis=1).sum() / 2)
        grupos.setdefault((parte, mat), []).append([tom, a, [d]])
    minimo = min(minimo, .03 * sum(q[1] for L in grupos.values() for q in L))    # peça pequena guarda os detalhes de cor
    r = {}
    for (parte, mat), L in grupos.items():
        while len(L) > 1 and mat != "luz":
            L.sort(key=lambda q: q[1])
            i, j, dist = min(((i, j, np.abs(_rgb(L[i][0]) - _rgb(L[j][0])).mean()) for i in range(len(L)) for j in range(i + 1, len(L))),
                             key=lambda q: q[2] if L[q[0]][1] >= minimo else q[2] * .25 + (-1000 if L[q[0]][1] < minimo and q[0] == 0 else 0))
            if L[i][1] >= minimo and dist > perto:
                break
            L[j][1] += L[i][1]
            L[j][2] += L[i][2]
            L.pop(i)
        for tom, _, D in L:
            n, tri = 0, []
            for d in D:
                tri.append(d[3] + n)
                n += len(d[0])
            r[(parte, mat, tom)] = tuple(np.concatenate([d[k] for d in D]) for k in range(3)) + (np.concatenate(tri),)
    return r


def nome_obj(parte, mat, tom=None):
    """Fixo__pintura, Porta__pintura__D9A441. Materiais sem foto (vidro, luz, liso, tela) também levam o nome."""
    return f"{parte}__{mat}" + (f"__{tom}" if tom else "")


# ------------------------------------------------------------------------------------------ GLB
def glb(objs, caminho):
    """Escreve um GLB com um nó por objeto. objs = [(nome, material, pos, nor, uv, tri, (dx, dy, dz) em eixos do Roblox)].
    Os vértices saem girados 180° em Y: a importação do Roblox gira de volta e a peça chega na orientação do kit."""
    buf, views, acc, mats, meshes, nodes = bytearray(), [], [], [], [], []

    def ac(a, comp, tipo, alvo, mm=False):
        while len(buf) % 4:
            buf.append(0)
        b = a.tobytes()
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), "target": alvo})
        buf.extend(b)
        d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a) if tipo != "SCALAR" else a.size, "type": tipo}
        if mm:
            d["min"], d["max"] = [float(v) for v in a.min(0)], [float(v) for v in a.max(0)]
        acc.append(d)
        return len(acc) - 1

    for nome, mat, pos, nor, uv, tri, off in objs:
        rb = lambda a: np.stack([-a[:, 0], a[:, 2], a[:, 1]], -1)  # (x, z, -y) girado 180°: (-x, z, y)
        if mat not in mats:
            mats.append(mat)
        t = tri.astype(np.uint32 if len(pos) > 65000 else np.uint16)
        pr = {"attributes": {"POSITION": ac(rb(pos).astype("<f4"), 5126, "VEC3", 34962, True), "NORMAL": ac(rb(nor).astype("<f4"), 5126, "VEC3", 34962),
                             "TEXCOORD_0": ac(np.stack([uv[:, 0], 1 - uv[:, 1]], -1).astype("<f4"), 5126, "VEC2", 34962)},
              "indices": ac(t.reshape(-1), 5125 if t.dtype == np.uint32 else 5123, "SCALAR", 34963), "material": mats.index(mat)}
        meshes.append({"name": nome, "primitives": [pr]})
        nodes.append({"name": nome, "mesh": len(meshes) - 1, "translation": [float(v) for v in off]})
    while len(buf) % 4:
        buf.append(0)
    j = {"asset": {"version": "2.0", "generator": "kit_base"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
         "materials": [{"name": m, "pbrMetallicRoughness": {"metallicFactor": 0}} for m in mats], "accessors": acc, "bufferViews": views,
         "buffers": [{"byteLength": len(buf)}]}
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(caminho, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(buf)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(buf), b"BIN\0") + buf)
