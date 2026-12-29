"""kit_garagem.py — carros abandonados, guarita, portão e cancela. Frente = +y (Roblox −Z). Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_util import *

LATA, PRETO = "metal_pintado", "borracha"
ESPELHA = esc(-1, 1, 1)


def dos_dois(p):
    """Itera pelos dois lados do carro: desenhe o lado +x; o outro sai espelhado."""
    for m in (np.eye(4), ESPELHA):
        with p.em(m):
            yield


def roda(p, x, y, lado, R=1.10, eixo=.90, murcho=1.0, calota=True, seg=20):
    """Roda com pneu; murcho esmaga a base no chão. lado = +1 para a face externa em +x."""
    k = R / 1.10

    def faz(q):
        q.torno(PRETO, [(r * k, h) for r, h in ((.66, -.28), (.74, -.34), (.92, -.35), (1.04, -.31), (1.10, -.22), (1.10, .22), (1.04, .31), (.92, .35), (.74, .34), (.66, .28))], (0, 0, 0), X, seg)
        q.torno("ferro", [(r * k, h) for r, h in ((.68, .27), (.67, .22), (.60, .15), (.42, .12), (.36, .17))], (0, 0, 0), X, seg)
        if calota:
            q.torno("cromado", [(r * k, h) for r, h in ((.40, .16), (.38, .23), (.26, .28), (.10, .29), (0, .29))], (0, 0, 0), X, 14)
        else:
            q.torno("ferrugem", [(r * k, h) for r, h in ((.36, .17), (.20, .17), (.18, .26), (0, .27))], (0, 0, 0), X, 12)
            for i in range(5):
                a = 2 * math.pi * i / 5
                q.torno("ferro", [(.05, .17), (.05, .24), (0, .245)], (0, .28 * k * math.cos(a), .28 * k * math.sin(a)), X, 5)
        for i in range(8):
            a = 2 * math.pi * i / 8 + .2
            q.torno(PRETO, [(.075 * k, .155), (0, .16)], (0, .51 * k * math.cos(a), .51 * k * math.sin(a)), X, 6)

    def f(P):
        P = P.copy()
        z = P[:, 2] + eixo
        c = np.exp(-np.clip(z, 0, None) / .26) * murcho * (np.hypot(P[:, 1], P[:, 2]) > .72 * k)
        P[:, 0] += np.sign(P[:, 0]) * .13 * c
        P[:, 1] *= 1 + .05 * c
        P[:, 2] = np.maximum(z, .0) - eixo
        return P
    with p.em(mov(x, y, eixo), esc(lado, 1, 1)):
        dobra(p, faz, f)


def flanco(p, mat, surf, ys, arcos, sol, linhas, amassa=None):
    """Lateral +x da carroceria: colunas em y, recortada pelos arcos das rodas [(centro, raio)]."""
    cols = [y for y in ys if all(abs(y - c) > r + .02 for c, r in arcos)]
    for c, r in arcos:
        cols += [c + r * math.cos(a) for a in np.linspace(0, math.pi, 13)]
    cols.sort()

    def base(y):
        for c, r in arcos:
            if abs(y - c) < r:
                return sol + math.sqrt(r * r - (y - c) ** 2)
        return sol
    G = []
    for y in cols:
        L, b = linhas(y), base(y)
        G.append([(surf(y, z), y, z) for z in [b, b + (L[0] - b) * .5] + L])
    G = np.array(G)
    if amassa:
        def faz(q):
            from kit_portas import divide
            q.malha(mat, G, G[:, :, 1:] / STUDS[mat])
            for k in list(q.g):
                q.g[k] = [w for P, uv, _ in q.g[k] for w in divide(P, uv, .75)]
        dobra(p, faz, amassa)
    else:
        p.malha(mat, G, G[:, :, 1:] / STUDS[mat])


def caixa_roda(p, surf, c, R, sol, xin, mat=LATA):
    """Interior escuro do para-lama e o friso do arco."""
    A = [(c + R * math.cos(a), sol + R * math.sin(a)) for a in np.linspace(0, math.pi, 13)]
    for (y0, z0), (y1, z1) in zip(A[:-1], A[1:]):
        vira(p, PRETO, [(surf(y0, z0), y0, z0), (xin, y0, z0), (xin, y1, z1), (surf(y1, z1), y1, z1)], (0, c - (y0 + y1) / 2, sol - (z0 + z1) / 2))
    vira(p, PRETO, [(xin, y, z) for y, z in A], X)
    p.tubo(mat, [(surf(y, z) + .005, y, z) for y, z in A], .05, 4, False)


def risco(p, surf, pts, larg=.035, mat=PRETO, folga=.020, amassa=None):
    """Linha escura (fresta de porta) sobre a lataria, pelos pontos (y, z)."""
    pts = [vec(*q) for q in pts]
    for a, b in zip(pts[:-1], pts[1:]):
        n = max(1, round(float(np.linalg.norm(b - a)) / .9))
        d = uni(b - a)
        w = vec(-d[1], d[0]) * larg / 2
        for i in range(n):
            q0, q1 = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
            P = np.array([(surf(*(q + s * w)) + folga, *(q + s * w)) for q, s in ((q0, 1), (q0, -1), (q1, -1), (q1, 1))])
            vira(p, mat, amassa(P) if amassa else P, X)


def frisa(p, pts, r=.05, mat=PRETO, seg=4):
    p.tubo(mat, pts, r, seg, False, True)


def para_choque(p, W, y, z, H=.62, volta_y=1.25):
    """Para-choque cromado com borrachão, dando a volta nas quinas (frente = +y)."""
    C = [(-W, y - volta_y), (-W, y - .52), (-W + .22, y - .16), (-W + .60, y), (W - .60, y), (W - .22, y - .16), (W, y - .52), (W, y - volta_y)]
    volta(p, "cromado", C, z, [(0, -.10), (0, .02), (.05, .10), (H * .36, .12)])
    volta(p, PRETO, C, z, [(H * .36, .10), (H * .36, .17), (H * .64, .17), (H * .64, .10)])
    volta(p, "cromado", C, z, [(H * .64, .12), (H - .05, .10), (H, .02), (H, -.14)])
    for s in (-1, 1):
        vira(p, PRETO, [(s * (W - .10), y - volta_y, z), (s * (W + .14), y - volta_y, z), (s * (W + .14), y - volta_y, z + H), (s * (W - .10), y - volta_y, z + H)], -Y)
        p.caixa(PRETO, *sorted((s * 1.25, s * 1.50)), y + .02, y + .19, z - .06, z + H + .08, .03, "y-")


def vidro(p, P, ref, quebrado=False, r=None, dupla=False):
    """Vidro sujo; quebrado deixa só cacos presos na borracha."""
    P = np.asarray(P, float)
    if not quebrado:
        vira(p, "vidro_sujo", P, ref)
        return
    c = P.mean(0)
    n = len(P)
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]
        m = max(2, round(float(np.linalg.norm(b - a)) / .5))
        for k in range(m):
            if r.random() < .22:
                continue
            q0, q1 = a + (b - a) * k / m, a + (b - a) * (k + 1) / m
            t = q0 + (q1 - q0) * r.uniform(.2, .8)
            vira(p, "vidro_sujo", [q0, q1, t + (c - t) * r.uniform(.10, .48)], ref)


def banco(p, x, y, z, larg, tom="#6B5F58", enc=True, giro=0):
    with p.cor(tom), p.em(mov(x, y, z), rot(Z, giro)):
        p.macia("lona", -larg / 2, larg / 2, -.80, .85, 0, .62, .14, .05, 1, "z-")
        with p.em(mov(0, -.72, .48), rot(X, 11)):
            p.macia("lona", -larg / 2 + .04, larg / 2 - .04, -.24, .24, 0, 1.85, .15, .04, 1, "z-")
            if enc:
                p.macia("lona", -.42, .42, -.15, .15, 1.95, 2.45, .11, .02, 1)
                for s in (-.2, .2):
                    p.tubo("cromado", [(s, 0, 1.8), (s, 0, 2.0)], .03, 4, False)


def direcao(p, x, y, z, R=.55):
    with p.em(mov(x, y, z), rot(X, -28)):
        p.tubo(PRETO, [(R * math.cos(a), 0, R * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 17)[:-1]], .05, 5, False, True)
        p.tubo(PRETO, [(-R, 0, 0), (0, .10, -.05), (R, 0, 0)], .06, 5, False)
        p.torno(PRETO, [(.18, -.02), (.15, .05), (0, .06)], (0, .08, -.04), -Y, 9)
        p.tubo(PRETO, [(0, .1, -.05), (0, 1.0, -.25)], .09, 6, False)


# ------------------------------------------------------------------------------------------------ sedã
@peca("carro_a", "carro_a_b")
@queimado
def carro_a(p):
    """Sedã quadradão dos anos 80, sem marca, pneus vazios. _b: capô solto, para-brisa quebrado, lateral amassada."""
    dano, r = p.chave.endswith("_b"), p.r
    cor = "#74423C" if dano else "#6F8088"
    sol, arcos = 1.0, [(4.95, 1.32), (-4.85, 1.32)]
    W = lambda y: float(np.interp(y, [-7.62, -7.5, -7.2, -6.6, -5, 4.6, 6.4, 7.1, 7.45, 7.62], [2.72, 2.95, 3.10, 3.18, 3.22, 3.22, 3.16, 3.06, 2.90, 2.68]))
    zs = lambda y: float(np.interp(y, [-7.62, -4.3, 3.1, 6.9, 7.62], [3.36, 3.48, 3.40, 3.04, 2.90]))
    surf = lambda y, z: W(y) * float(np.interp(z, [1.0, 2.42, 2.54, zs(y) - .12, zs(y)], [.95, 1.0, .984, .964, .915]))
    linhas = lambda y: [2.42, 2.54, zs(y) - .12, zs(y)]
    ys = [-7.62, -7.5, -7.2, -6.6, -3.2, -1.8, -.4, 1.2, 2.9, 6.6, 7.1, 7.45, 7.62]

    def bate(P):
        return P - np.outer(.42 * np.exp(-((P[:, 1] - .9) / 1.15) ** 2 - ((P[:, 2] - 2.1) / .75) ** 2) + .10 * np.exp(-((P[:, 1] + 1.6) / .5) ** 2 - ((P[:, 2] - 2.6) / .5) ** 2), X)
    for i, _ in enumerate(dos_dois(p)):
        am = bate if dano and i == 0 else None
        with p.cor(cor):
            flanco(p, LATA, surf, ys, arcos, sol, linhas, am)
            for c, R in arcos:
                caixa_roda(p, surf, c, R, sol, 2.05)
        # frestas das portas, friso, maçanetas e fechadura do tanque
        for pts in ([(2.95, 1.12), (2.95, 3.36)], [(-.42, 1.12), (-.42, 3.40)], [(-3.36, 2.35), (-3.30, 3.42)], [(-3.32, 1.98), (-3.36, 2.35)], [(2.95, 1.12), (-3.30, 1.12)]):
            risco(p, surf, pts, amassa=am)
        if not am:
            p.perfil(PRETO, [(3.225, 3.55, 2.02), (3.225, -3.45, 2.02)], [(0, 0), (.02, .045), (.14, .045), (.16, 0)], X)
            p.perfil("cromado", [(3.225, 3.55, 2.06), (3.225, -3.45, 2.06)], [(0, .04), (.02, .055), (.06, .055), (.08, .04)], X)
        for y in (.05, -2.95):
            p.caixa("cromado", 3.06, 3.17, y - .26, y + .26, 2.92, 3.06, .03, "x-")
        # luz de direção na quina e lanterna lateral
        for y0, y1, tom in ((7.58, 7.02, "#B4602A"), (-7.58, -7.10, "#7A1712")):
            n = 3
            for k in range(n):
                a, b = y0 + (y1 - y0) * k / n, y0 + (y1 - y0) * (k + 1) / n
                with p.cor(tom):
                    vira(p, "porcelana", [(surf(a, 2.30) + .015, a, 2.30), (surf(b, 2.30) + .015, b, 2.30), (surf(b, 2.78) + .02, b, 2.78), (surf(a, 2.78) + .02, a, 2.78)], (1, 0, 0) if abs(y0) < 1 else (1, np.sign(y0) * .4, 0))
        # cabine: colunas, vidros e borrachas
        xg = lambda z: float(np.interp(z, [3.40, 5.10], [2.98, 2.36]))
        T = lambda Q: [(xg(z), y, z) for y, z in Q]
        A0, A1, C1, C0 = (3.12, 3.40), (1.28, 5.10), (-2.55, 5.10), (-4.38, 3.48)
        J1 = [(2.55, 3.54), (1.16, 4.90), (-.28, 4.90), (-.28, 3.54)]
        J2 = [(-.52, 3.54), (-.52, 4.90), (-2.38, 4.90), (-3.25, 3.54)]
        with p.cor(cor):
            for Q in ([A0, J1[0], J1[1], A1], [A1, J1[1], J2[2], C1], [J1[3], J1[2], J2[1], J2[0]], [J2[3], J2[2], C1, C0], [A0, J1[0], J2[3], C0]):
                P = np.array(T(Q))
                P = P if normal_pol(P)[0] > 0 else P[::-1]
                p.poly(LATA, P)
                p.poly(LATA, P[::-1] - X * .10)
        for k, J in enumerate((J1, J2)):
            frisa(p, [(x - .02, y, z) for x, y, z in T(J)], .055)
            vidro(p, [(x - .04, y, z) for x, y, z in T(J)], X, dano and k == 0 and i == 0, r)
        p.tubo("cromado", [(xg(5.10) + .02, 1.3, 5.12), (xg(5.10) + .02, -2.55, 5.12)], .04, 4)
        # coluna dianteira e traseira vistas de frente
        with p.cor(cor):
            for (yb, zb, yt, zt, d) in ((3.12, 3.40, 1.28, 5.10, .07), (-4.38, 3.48, -2.55, 5.10, -.07)):
                vira(p, LATA, [(xg(zb), yb, zb), (xg(zb) - .20, yb + d, zb), (xg(zt) - .16, yt + d, zt), (xg(zt), yt, zt)], (0, d, .05))
        # retrovisor
        if not (dano and i == 0):
            with p.cor(cor):
                p.macia(LATA, 3.08, 3.50, 2.28, 2.52, 3.44, 3.74, .08, 0, 1)
            vira(p, "cromado", [(3.13, 2.275, 3.48), (3.46, 2.275, 3.48), (3.46, 2.275, 3.70), (3.13, 2.275, 3.70)], -Y)
            p.caixa(PRETO, 2.86, 3.12, 2.34, 2.46, 3.42, 3.54, .02)
        roda(p, 2.86, 4.95, 1, murcho=1, calota=not dano)
        roda(p, 2.86, -4.85, 1, murcho=1, calota=not (dano and i))
        # soleira por baixo
        vira(p, PRETO, [(2.05, -3.5, 1.02), (3.05, -3.5, 1.02), (3.05, 3.6, 1.02), (2.05, 3.6, 1.02)], -Z)
    p.chao(PRETO, -2.06, 2.06, -7.5, 7.5, 1.02, baixo=True)
    # capô, tampa traseira e teto
    U = [-1, -.74, -.68, 0, .68, .74, 1]

    def tampo(yy, coroa, vinco):
        return np.array([[(u * W(y) * .915, y, zs(y) + coroa * (1 - u * u) + (vinco if abs(u) < .7 else 0)) for y in yy] for u in U])
    solto = [mov(0, 3.56, 3.40), rot(X, 10), mov(0, -3.56, -3.40)] if dano else []
    with p.cor(cor):
        with p.em(*solto):
            G = tampo([3.56, 5.2, 6.8, 7.35, 7.60], .10, .05)
            G[:, -1, 2] -= .10
            p.malha(LATA, G, G[:, :, :2] / 5)
            if dano:
                p.malha(PRETO, G[::-1] - Z * .05)
        G = tampo([-7.60, -7.35, -6.6, -5.2, -4.42], .08, .03)
        G[:, 0, 2] -= .10
        p.malha(LATA, G, G[:, :, :2] / 5)
        G = np.array([[(u * 2.38, y, 5.10 + .20 * (1 - u ** 4) + .05 * (1 - ((y + .63) / 1.92) ** 2) - (.05 if abs(u) == 1 else 0)) for y in (-2.62, -1.7, -.6, .5, 1.36)] for u in (-1, -.93, -.6, 0, .6, .93, 1)])
        p.malha(LATA, G, G[:, :, :2] / 5)
    p.chao("lona", -2.3, 2.3, -2.5, 1.2, 5.02, baixo=True)
    if dano:  # cofre do motor
        oco(p, PRETO, -2.75, 2.75, 3.6, 7.45, 1.4, 3.1, "z+")
        p.placa(PRETO, -2.75, 2.75, 2.3, 3.1, 7.47)  # o painel da frente visto de fora, pela fresta do capô
        p.caixa("ferro", -.9, .9, 4.2, 6.4, 1.5, 2.65, .10)
        p.torno("ferrugem", [(.72, 2.65), (.74, 2.70), (.74, 2.90), (.68, 2.96), (.1, 2.98), (0, 3.02)], (0, 5.2, 0), Z, 16)
        p.caixa(PRETO, 1.5, 2.3, 4.3, 5.1, 1.6, 2.7, .05)
        cano(p, PRETO, [(-.6, 6.3, 2.5), (-1.2, 6.9, 2.6), (-1.8, 7.3, 2.4)], .12, 6)
    else:
        for x in (-1.4, .3):  # limpadores
            p.tubo(PRETO, [(x + 1.0, 3.42, 3.50), (x, 3.22, 3.56), (x - .62, 2.72, 3.98)], .025, 4)
    vira(p, PRETO, [(-2.8, 3.60, 3.42), (2.8, 3.60, 3.42), (2.8, 3.12, 3.40), (-2.8, 3.12, 3.40)], Z)
    # para-brisa e vidro traseiro curvos
    for y0, z0, y1, z1, s in ((3.16, 3.42, 1.32, 5.12, 1), (-4.42, 3.50, -2.60, 5.12, -1)):
        q = lambda u, v: (s * (1 - 2 * u) * (2.80 + (2.22 - 2.80) * v), y0 + (y1 - y0) * v + s * .17 * (1 - (2 * u - 1) ** 2) * (1 - .5 * v), z0 + (z1 - z0) * v)
        G = np.array([[q(u, v) for v in (0, .5, 1)] for u in np.linspace(0, 1, 6)])
        borda = [q(u, 0) for u in np.linspace(0, 1, 6)] + [q(1, .5)] + [q(u, 1) for u in np.linspace(1, 0, 6)] + [q(0, .5)]
        frisa(p, borda, .07)
        with p.cor(cor):
            for a, b in zip(np.linspace(0, 1, 6)[:-1], np.linspace(0, 1, 6)[1:]):
                teto = lambda u: (q(u, 1)[0] * 1.03, 1.36 if s > 0 else -2.62, 5.10 + .20 * (1 - (q(u, 1)[0] / 2.38) ** 4) + .012)
                vira(p, LATA, [q(a, 1), q(b, 1), teto(b), teto(a)], (0, s, .4))
        if dano and s > 0:
            vidro(p, np.array([q(0, 0), q(.5, 0), q(1, 0), q(1, 1), q(.5, 1), q(0, 1)]), Y, True, r)
        else:
            p.malha("vidro_sujo", G)
    # frente: grade, faróis e saia
    with p.cor(cor):
        p.placa(LATA, -2.66, 2.66, 1.90, 2.93, 7.60, [(-2.62, -1.72, 2.10, 2.82), (-1.62, 1.62, 2.10, 2.82), (1.72, 2.62, 2.10, 2.82)])
        p.placa(LATA, -2.72, 2.72, .95, 1.92, 7.52)
    oco(p, PRETO, -1.62, 1.62, 7.30, 7.60, 2.10, 2.82)
    p.perfil("cromado", [(1.62, 7.60, 2.10), (1.62, 7.60, 2.82), (-1.62, 7.60, 2.82), (-1.62, 7.60, 2.10)], [(-.05, -.02), (-.05, .03), (.01, .05), (.03, .0)], Y, True)
    for i in range(6):
        p.caixa("cromado", -1.60, 1.60, 7.50, 7.57, 2.16 + .11 * i, 2.20 + .11 * i, .01, "x- x+ y-")
    for x in (-.55, .55):
        p.caixa("ferro", x - .02, x + .02, 7.46, 7.54, 2.10, 2.82, .005, "z- z+")
    for s in (-1, 1):
        a, b = sorted((s * 1.72, s * 2.62))
        oco(p, "cromado", a, b, 7.42, 7.60, 2.10, 2.82)
        p.perfil(PRETO, [(b, 7.60, 2.10), (b, 7.60, 2.82), (a, 7.60, 2.82), (a, 7.60, 2.10)], [(-.03, 0), (-.02, .03), (.03, .03), (.04, 0)], Y, True)
        if dano and s < 0:
            p.torno("cromado", [(0, -.10), (.20, -.06), (.30, .02)], (s * 2.17, 7.48, 2.46), Y, 12)
            continue
        with p.como("LuzFarol"):
            tela(p, a + .03, b - .03, 2.13, 2.79, 7.565, "LuzFarol", .03, 4, 2)
        for k in range(1, 5):
            p.caixa("cromado", a + (b - a) * k / 5 - .006, a + (b - a) * k / 5 + .006, 7.57, 7.605, 2.13, 2.79, .002, "z- z+ y-")
    for k in list(p.g):  # a lente usa o material de luz
        if k[0] == "LuzFarol" and k[1] == "tela":
            p.g.setdefault(("LuzFarol", "luz", None), []).extend(p.g.pop(k))
    para_choque(p, 3.16, 7.80, 1.24)
    # traseira
    with p.em(rot(Z, 180)):
        with p.cor(cor):
            p.placa(LATA, -2.70, 2.70, 1.85, 3.40, 7.60)
            p.placa(LATA, -2.72, 2.72, .95, 1.90, 7.52)
        for s in (-1, 1):
            a, b = sorted((s * 1.35, s * 2.64))
            p.perfil("cromado", [(b, 7.60, 2.32), (b, 7.60, 3.02), (a, 7.60, 3.02), (a, 7.60, 2.32)], [(-.02, 0), (-.02, .06), (.03, .06), (.04, 0)], Y, True)
            for k, (q0, q1, tom) in enumerate(((0, .22, "#B4602A"), (.22, .40, "#B9B0A0"), (.40, 1, "#7A1712"))):
                m0, m1 = (a + (b - a) * q0, a + (b - a) * q1) if s > 0 else (b + (a - b) * q0, b + (a - b) * q1)
                with p.cor(tom):
                    for j in range(3):
                        p.caixa("porcelana", *sorted((m0, m1)), 7.58, 7.66, 2.34 + .225 * j, 2.555 + .225 * j, .025, "y-")
        p.placa("plastico_bege", -.75, .75, 2.32, 2.78, 7.615)
        p.perfil("cromado", [(.75, 7.60, 2.32), (.75, 7.60, 2.78), (-.75, 7.60, 2.78), (-.75, 7.60, 2.32)], [(-.02, 0), (-.02, .03), (.03, .03), (.04, 0)], Y, True)
        p.torno("cromado", [(.07, 0), (.07, .04), (0, .045)], (0, 7.60, 3.05), Y, 8)
        para_choque(p, 3.16, 7.80, 1.24)
        p.tubo("ferrugem", [(-1.7, 6.6, .92), (-1.7, 7.75, .88)], .12, 8, False)
        p.torno(PRETO, [(.10, 0), (0, 0)], (-1.7, 7.70, .88), Y, 8)
    # interior
    with p.cor("#5A524C"):
        oco(p, "lona", -2.72, 2.72, -3.53, 3.0, 1.35, 3.42, "z+")  # acaba antes da caixa da roda: pelo arco se via o forro
    p.macia(PRETO, -2.68, 2.68, 2.25, 3.1, 2.65, 3.46, .16, 0, 1)
    p.poly(PRETO, [(-2.7, -4.35, 3.47), (2.7, -4.35, 3.47), (2.7, -3.55, 3.40), (-2.7, -3.55, 3.40)])
    for s in (-1, 1):
        banco(p, s * 1.28, .35, 1.75, 1.95, giro=6 if dano and s > 0 else 0)
    banco(p, 0, -2.55, 1.75, 5.1, enc=False)
    direcao(p, -1.28, 1.72, 3.30)
    p.tubo(PRETO, [(0, .9, 1.6), (0, 1.05, 2.45)], .045, 5)
    p.caixa("cromado", -.38, .38, 1.10, 1.18, 4.62, 4.84, .02)


# ------------------------------------------------------------------------------------------------ furgão do hotel
@peca("carro_b")
@queimado
def carro_b(p):
    """Furgão do hotel: teto alto, faróis redondos, faixa vinho e o emblema em latão nas laterais."""
    r, cor, vinho = p.r, "#C2BBA8", "#6A2028"
    sol, arcos = 1.0, [(5.35, 1.38), (-5.0, 1.38)]
    W = lambda y: float(np.interp(y, [-8.0, -7.85, -7.4, 5.5, 7.1, 7.7, 7.95], [3.26, 3.40, 3.46, 3.46, 3.36, 3.14, 2.86]))
    zs = lambda y: float(np.interp(y, [-8.0, 5.0, 6.85, 7.95], [4.10, 4.10, 4.02, 3.52]))
    fz = lambda y, z: float(np.interp(z, [1.0, 2.55, 2.67, zs(y) - .12, zs(y) + .001, 6.5, 6.9], [.962, 1.0, .988, .985, .97, .93, .90]))
    surf = lambda y, z: W(y) * fz(y, z)
    linhas = lambda y: [2.55, 2.67, zs(y) - .12, zs(y)]
    ys = [-8.0, -7.85, -7.4, -3.3, -1.0, 1.0, 2.6, 3.8, 6.9, 7.3, 7.7, 7.95]
    A0, A1 = (6.90, 4.02), (5.20, 6.86)
    J = [(6.12, 4.28), (4.72, 6.42), (3.02, 6.42), (3.02, 4.28)]
    B0, B1 = (2.72, 4.10), (2.72, 6.90)
    for i, _ in enumerate(dos_dois(p)):
        T = lambda Q: np.array([(surf(y, z), y, z) for y, z in Q])
        with p.cor(cor):
            flanco(p, LATA, surf, ys, arcos, sol, linhas)
            for c, R in arcos:
                caixa_roda(p, surf, c, R, sol, 2.2)
            yy, zz = [-8.0, -7.85, -7.4, -4.9, -2.4, 0, 2.72], [4.10, 5.3, 6.5, 6.9]
            G = np.array([[(surf(y, z), y, z) for z in zz] for y in yy])
            p.malha(LATA, G, G[:, :, 1:] / 5)
            for Q in ([A0, J[0], J[1], A1], [A1, J[1], J[2], B1], [J[3], J[2], B1, B0], [A0, J[0], J[3], B0]):
                P = T(Q)
                P = P if normal_pol(P)[0] > 0 else P[::-1]
                p.poly(LATA, P)
                p.poly(LATA, P[::-1] - X * .10)
        frisa(p, T(J) - X * .02, .06)
        vidro(p, T(J) - X * .04, X)
        p.tubo(PRETO, [tuple(q) for q in T([(5.28, 4.28), (5.28, 5.56)])], .04, 4, False)  # quebra-vento
        for pts in ([(6.62, 2.45), (6.55, 3.96)], [(2.86, 1.12), (2.86, 6.72)], [(-.55, 1.12), (-.55, 6.72)], [(3.90, 1.12), (2.86, 1.12), (-.55, 1.12)], [(2.86, 6.72), (-.55, 6.72)]):
            risco(p, surf, pts)
        p.perfil("ferro", [(3.40, -.55, 4.30), (3.40, -7.2, 4.30)], [(0, 0), (.02, .05), (.14, .05), (.16, 0)], X)  # trilho da porta
        for y in (3.25, 2.35):
            p.caixa("cromado", surf(y, 3.55) - .02, surf(y, 3.55) + .10, y - .26, y + .26, 3.48, 3.62, .03, "x-")
        with p.cor(vinho):  # faixa vinho seguindo a lataria
            cols = [-7.95, -7.85, -7.4, -4.5, -1.5, 1.5, 3.8, 5.5, 6.9, 7.3, 7.7]
            for a, b in zip(cols[:-1], cols[1:]):
                q = lambda y, z: (surf(y, z) + .010, y, z)
                t0, t1 = min(3.86, zs(a) - .14), min(3.86, zs(b) - .14)
                vira(p, LATA, [q(a, t0 - .62), q(b, t1 - .62), q(b, t1), q(a, t0)], (1, .3 if a > 7 else 0, 0))
        with p.em(mov(surf(-3.9, 5.45) + .01, -3.9, 5.45), rot(Z, -90), rot(X, 3.2)):
            emblema3d(p, "latao", 1.02, 0, 1, 5)
        p.torno(PRETO, [(.16, 0), (.16, .02), (0, .025)], (surf(-6.6, 3.3) + .0, -6.6, 3.0), X, 9)
        # retrovisor de haste
        p.tubo("cromado", [(3.24, 5.9, 4.35), (3.55, 6.05, 4.5), (3.55, 6.05, 5.2), (3.20, 5.75, 5.1)], .03, 4)
        with p.cor("#3A3835"):
            p.macia(LATA, 3.40, 3.66, 5.96, 6.10, 4.52, 5.18, .06, 0, 1)
        vira(p, "cromado", [(3.43, 5.955, 4.56), (3.63, 5.955, 4.56), (3.63, 5.955, 5.14), (3.43, 5.955, 5.14)], -Y)
        roda(p, 3.08, 5.35, 1, 1.16, .94)
        roda(p, 3.08, -5.0, 1, 1.16, .94, calota=False)
        vira(p, PRETO, [(2.2, -3.6, 1.02), (3.3, -3.6, 1.02), (3.3, 3.95, 1.02), (2.2, 3.95, 1.02)], -Z)
        with p.cor(cor):  # coluna do para-brisa vista de frente
            vira(p, LATA, [(surf(*A0), *A0), (surf(*A0) - .22, A0[0] + .10, A0[1]), (surf(*A1) - .16, A1[0] + .10, A1[1]), (surf(*A1), *A1)], (0, 1, .3))
    p.chao(PRETO, -2.21, 2.21, -7.9, 7.8, 1.02, baixo=True)
    with p.cor(cor):
        S = [(1, 6.90), (.965, 7.13), (.88, 7.28), (.6, 7.40), (0, 7.46)]  # teto arredondado
        S = [(-a, z) for a, z in S] + [(a, z) for a, z in S[:-1][::-1]]
        G = np.array([[(a * W(y) * .90, y, z - (.10 if y > 5 else 0) * (z > 6.95)) for y in (-8.0, -7.85, -7.4, -4, 0, 3.5, 4.9, 5.26)] for a, z in S])
        p.malha(LATA, G, G[:, :, :2] / 5)
        for y in (-6.2, -4.2, -2.2, -.2, 1.8):  # nervuras do teto
            p.tubo(LATA, [(a * W(y) * .90 * .97, y, z + .01) for a, z in S[1:-1]], .05, 4, False)
        G = np.array([[(u * W(y) * .97, y, zs(y) + .10 * (1 - u * u)) for y in (6.86, 7.3, 7.7, 7.95)] for u in (-1, -.6, 0, .6, 1)])
        p.malha(LATA, G, G[:, :, :2] / 5)  # capô curto
        # nariz
        p.placa(LATA, -2.78, 2.78, 1.85, 3.54, 7.95, [(-1.35, 1.35, 2.35, 3.25)])
        p.placa(LATA, -2.85, 2.85, .95, 1.90, 7.85)
    oco(p, PRETO, -1.35, 1.35, 7.65, 7.95, 2.35, 3.25)
    p.perfil("cromado", [(1.35, 7.95, 2.35), (1.35, 7.95, 3.25), (-1.35, 7.95, 3.25), (-1.35, 7.95, 2.35)], [(-.06, -.02), (-.05, .04), (.02, .06), (.04, 0)], Y, True)
    for i in range(5):
        p.caixa("cromado", -1.33, 1.33, 7.84, 7.92, 2.44 + .16 * i, 2.51 + .16 * i, .015, "x- x+ y-")
    for s in (-1, 1):
        p.torno("cromado", [(.50, 0), (.50, .10), (.44, .15), (.40, .10), (.36, .05)], (s * 2.02, 7.94, 2.90), Y, 18)
        with p.como("LuzFarol"):
            p.torno("luz", [(.41, .08), (.34, .13), (.20, .165), (0, .175)], (s * 2.02, 7.94, 2.90), Y, 16)
        with p.cor("#B4602A"):
            p.torno("porcelana", [(.19, 0), (.18, .07), (.10, .11), (0, .12)], (s * 2.02, 7.94, 2.18), Y, 11)
    para_choque(p, 3.34, 8.08, 1.12, .64, 1.0)
    q = lambda u, v: ((1 - 2 * u) * (2.98 + (2.72 - 2.98) * v), 6.94 + (5.28 - 6.94) * v + .22 * (1 - (2 * u - 1) ** 2) * (1 - .4 * v), 4.10 + (6.84 - 4.10) * v)
    G = np.array([[q(u, v) for v in (0, .5, 1)] for u in np.linspace(0, 1, 7)])
    frisa(p, [q(u, 0) for u in np.linspace(0, 1, 7)] + [q(1, .5)] + [q(u, 1) for u in np.linspace(1, 0, 7)] + [q(0, .5)], .08)
    p.malha("vidro_sujo", G)
    with p.cor(cor):
        for a, b in zip(np.linspace(0, 1, 7)[:-1], np.linspace(0, 1, 7)[1:]):
            m = lambda x: float(np.interp(abs(x) / (3.46 * .90), [0, .6, .88, .965, 1], [7.36, 7.30, 7.18, 7.03, 6.90]))
            vira(p, LATA, [q(a, 1), q(b, 1), (q(b, 1)[0] * 1.10, 5.26, m(q(b, 1)[0] * 1.10)), (q(a, 1)[0] * 1.10, 5.26, m(q(a, 1)[0] * 1.10))], Y)
    for x in (-1.3, .5):
        p.tubo(PRETO, [(x + .9, 7.14, 4.16), (x + .1, 7.12, 4.24), (x - .75, 6.66, 4.95)], .028, 4)
    # traseira: duas portas com vidro
    with p.em(rot(Z, 180)):
        xt = lambda z: 3.26 * fz(-8.0, z)
        with p.cor(cor):
            zz = [.95, 2.55, 4.45, 6.25, 6.90]
            for a, b in zip(zz[:-1], zz[1:]):
                vaos = [(-2.62, -.42), (.42, 2.62)] if a == 4.45 else []
                xs = [(-xt(a), -xt(b))] + [(v, v) for c in vaos for v in c] + [(xt(a), xt(b))]
                for k in range(0, len(xs), 2):
                    (a0, b0), (a1, b1) = xs[k], xs[k + 1]
                    vira(p, LATA, [(a0, 8.0, a), (a1, 8.0, a), (b1, 8.0, b), (b0, 8.0, b)], Y)
            vira(p, LATA, [(a * 3.26 * .90, 8.0, z) for a, z in S], Y)
        for s in (-1, 1):
            a, b = sorted((s * .42, s * 2.62))
            frisa(p, [(a, 8.0, 4.45), (a, 8.0, 6.25), (b, 8.0, 6.25), (b, 8.0, 4.45)], .06)
            vira(p, "vidro_sujo", [(a, 7.97, 4.45), (b, 7.97, 4.45), (b, 7.97, 6.25), (a, 7.97, 6.25)], Y)
            for z, tom in ((3.30, "#7A1712"), (2.78, "#B4602A"), (2.40, "#B9B0A0")):
                with p.cor(tom):
                    p.caixa("porcelana", *sorted((s * 2.72, s * 3.06)), 7.98, 8.10, z, z + (.48 if z > 3 else .34), .04, "y-")
            for z in (1.7, 4.0, 6.5):
                p.torno("ferro", [(0, -.16), (.07, -.14), (.07, .14), (0, .16)], (s * 3.02, 8.02, z), Z, 6)
        p.caixa(PRETO, -.02, .02, 7.99, 8.012, 1.2, 6.9, .002, "y-")
        p.caixa("cromado", .10, .24, 8.0, 8.12, 3.3, 4.2, .03, "y-")
        p.placa("plastico_bege", -2.2, -.9, 2.55, 3.0, 8.015)
        para_choque(p, 3.30, 8.12, 1.12, .60, .9)
    p.poly(PRETO, [(-2.9, 2.70, 1.2), (2.9, 2.70, 1.2), (2.9, 2.70, 6.9), (-2.9, 2.70, 6.9)][::-1])  # divisória atrás dos bancos
    p.poly(PRETO, [(-3.0, -7.6, 4.3), (3.0, -7.6, 4.3), (3.0, -7.6, 6.4), (-3.0, -7.6, 6.4)])
    with p.cor("#5A524C"):
        oco(p, "lona", -3.1, 3.1, 2.75, 6.8, 2.45, 4.1, "z+ y- z-")  # acima e entre as caixas das rodas
        oco(p, "lona", -2.18, 2.18, 2.75, 6.8, 1.5, 2.45, "z+ y-")
        for s in (-1, 1):
            p.chao("lona", *sorted((s * 2.18, s * 3.1)), 2.75, 6.8, 2.45)
    p.chao("lona", -2.9, 2.9, 2.75, 5.2, 6.84, baixo=True)
    p.macia(PRETO, -2.95, 2.95, 5.85, 6.95, 3.2, 4.14, .16, 0, 1)
    for s in (-1, 1):
        banco(p, s * 1.6, 3.85, 2.2, 1.9, "#5B3A34")
    direcao(p, -1.6, 5.25, 4.15, .62)


# ------------------------------------------------------------------------------------------------ guarita, portão, cancela, alavanca
@peca("guarita")
def guarita(p):
    """Cabine do vigia: base de chapa, janelas em três lados, balcão, banco, rádio, chaves e telhado com aba."""
    r, verde = p.r, "#6E7F6C"
    p.caixa("chapa_xadrez", -3.9, 3.9, -3.9, 3.9, 0, .18, .03, "z-")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa("ferro", *sorted((sx * 3.60, sx * 3.86)), *sorted((sy * 3.60, sy * 3.86)), .18, 8.4, .03, "z- z+")

    def parede(L, janela=True, furo=None):
        """Painel de comprimento 2L centrado na origem, frente externa em y = 0, espessura 0.18."""
        with p.cor(verde):
            for s in (0, 1):
                with p.em(mov(0, -.18 * s, 0), rot(Z, 180 * s)):
                    n = max(1, round(L * 2 / 2.4))
                    p.quadro(LATA, list(np.linspace(-L, L, n + 1)), [.18, 3.36], 0, .22, .24, [(0, 0), (.03, -.03), (.10, -.03), (.13, 0)])
                    p.placa(LATA, -L, L, 7.62, 8.4, 0)
        p.caixa("ferro", -L, L, -.28, .12, 3.36, 3.50, .03, "x- x+")
        p.caixa("ferro", -L, L, -.22, .04, 7.50, 7.64, .02, "x- x+")
        m = max(1, round(L * 2 / 2.4))
        for i in range(m + 1):
            x = -L + 2 * L * i / m
            p.caixa("ferro", x - .05, x + .05, -.17, -.01, 3.5, 7.5, .015, "z- z+")
        for s, y in ((1, -.07), (-1, -.11)):
            P = [(L, y, 3.5), (-L, y, 3.5), (-L, y, 7.5), (L, y, 7.5)]
            p.poly("vidro_sujo", P if s > 0 else P[::-1])
    with p.em(mov(3.82, 0, 0), rot(Z, -90)):
        parede(3.6)
    with p.em(mov(-3.82, 0, 0), rot(Z, 90)):
        parede(3.6)
    with p.em(mov(0, -3.82, 0), rot(Z, 180)):
        parede(3.6)
    for s in (-1, 1):
        with p.em(mov(s * 2.78, 3.82, 0)):
            parede(.82)
        p.caixa("ferro", *sorted((s * 1.80, s * 1.96)), 3.62, 3.88, .18, 8.4, .03, "z- z+")
    p.caixa("ferro", -1.96, 1.96, 3.62, 3.88, 8.02, 8.4, .03, "x- x+")
    # telhado: forro, aba e chapa com caimento
    with p.cor(verde):
        p.caixa(LATA, -4.0, 4.0, -4.0, 4.0, 8.40, 8.72, .04, "z+")
        q = [(-3.96, -3.96), (3.96, -3.96), (3.96, 3.96), (-3.96, 3.96)]
        for i in range(4):
            a, b = q[i], q[(i + 1) % 4]
            vira(p, LATA, [(*a, 8.70), (*b, 8.70), (b[0] * .25, b[1] * .25, 9.0), (a[0] * .25, a[1] * .25, 9.0)], Z)
        p.chao(LATA, -.99, .99, -.99, .99, 9.0)
    # balcão com painel, rádio, prancheta e garrafa térmica
    p.caixa("madeira_velha", -3.55, 3.55, -3.58, -1.95, 3.10, 3.26, .03, "y-", veio=X)
    for s in (-1, 1):
        p.caixa("madeira_velha", *sorted((s * 3.2, s * 3.45)), -3.5, -2.1, .18, 3.10, .03, "z- z+")
    p.placa("madeira_velha", -3.2, 3.2, 1.9, 3.1, -2.2, veio=X)
    with p.em(mov(-1.7, -2.75, 3.26), rot(Z, 12)):
        with p.cor("#4A4A46"):
            p.caixa("plastico_bege", -.75, .75, -.35, .35, 0, .72, .06)
        p.torno("ferro", [(.24, 0), (.24, .03), (0, .035)], (.38, .35, .38), Y, 14)
        p.placa("papel_velho", -.60, .02, .38, .60, .356)
        for x in (-.45, -.15):
            p.torno("cromado", [(.08, 0), (.07, .09), (0, .095)], (x, .35, .20), Y, 9)
        p.tubo("cromado", [(-.65, -.2, .70), (-1.0, -.35, 2.1)], .018, 4)
    with p.em(mov(.6, -2.6, 3.27), rot(Z, -9)):
        p.caixa("madeira_velha", -.45, .45, -.60, .60, 0, .04, .01)
        p.chao("papel_velho", -.40, .40, -.55, .46, .046)
        p.caixa("cromado", -.15, .15, .44, .58, .03, .10, .01)
    with p.cor("#6A2A24"):
        p.torno(LATA, [(.22, 3.26), (.24, 3.30), (.24, 4.05), (.18, 4.16)], (2.0, -2.9, 0), Z, 12)
    p.torno("cromado", [(.19, 4.14), (.20, 4.42), (.15, 4.46), (0, 4.47)], (2.0, -2.9, 0), Z, 12)
    # banco alto
    p.torno("couro", [(.62, 2.12), (.66, 2.18), (.64, 2.36), (.50, 2.44), (0, 2.46)], (.4, -.6, 0), Z, 16)
    for k in range(4):
        a = math.pi / 4 + math.pi / 2 * k
        p.tubo("ferro", [(.4 + .42 * math.cos(a), -.6 + .42 * math.sin(a), 2.14), (.4 + .70 * math.cos(a), -.6 + .70 * math.sin(a), .18)], .045, 5, False)
    p.tubo("ferro", [(.4 + .58 * math.cos(a), -.6 + .58 * math.sin(a), 1.05) for a in np.linspace(0, 2 * math.pi, 13)[:-1]], .035, 4, False, True)
    # quadro de chaves e calendário na parede de −x
    with p.em(mov(-3.60, 1.6, 2.1), rot(Z, -90)):
        p.caixa("madeira_velha", -.95, .95, 0, .08, -.55, .75, .02, "y-")
        for i in range(8):
            x, z = -.70 + .46 * (i % 4), .50 - .62 * (i // 4)
            p.torno("latao", [(.02, 0), (.02, .12), (.035, .13), (0, .14)], (x, .08, z), Y, 5)
            if r.random() < .7:
                with p.em(mov(x, .14, z)):
                    chave3d(p, "latao", .42, 4)


@peca("portao_garagem")
def portao_garagem(p):
    """Portão de enrolar: folha de réguas curvas, trilhos em U e a caixa do rolo."""
    n, alt = 20, .505
    sec = []
    for i in range(n):
        z = .30 + alt * i
        sec += [(z, .03), (z + .07, .13), (z + alt * .5, .17), (z + alt - .10, .13), (z + alt - .03, .03)]
    with p.como("Folha"):
        with p.cor("#8A8F8C"):
            p.perfil(LATA, [(9.72, 0, 0), (-9.72, 0, 0)], sec, Y)
            with p.em(rot(Z, 180)):
                p.perfil(LATA, [(9.72, 0, 0), (-9.72, 0, 0)], [(z, b * .55) for z, b in sec], Y)
        p.caixa("ferro", -9.72, 9.72, -.14, .20, .06, .34, .03, "x- x+")
        p.caixa(PRETO, -9.70, 9.70, -.08, .10, 0, .08, .02, "x- x+")
        for s in (-1, 1):  # alças e fechos
            p.tubo("cromado", [(s * 2.2 - .4, .18, .62), (s * 2.2 - .38, .40, .60), (s * 2.2 + .38, .40, .60), (s * 2.2 + .4, .18, .62)], .045, 6)
            p.caixa("ferro", *sorted((s * 8.6, s * 9.6)), .16, .26, 1.02, 1.22, .02, "y-")
        p.torno("ferro", [(.28, .16), (.28, .24), (.12, .26), (.12, .34), (0, .35)], (0, 0, 1.35), Y, 12)
        p.torno("cromado", [(.10, .34), (.09, .37), (0, .37)], (0, 0, 1.35), Y, 8)
    for s in (-1, 1):
        a, b = sorted((s * 9.62, s * 10.0))
        p.caixa("ferro", a, b, .26, .44, 0, 11, .02, "z- z+")
        p.caixa("ferro", a, b, -.40, -.18, 0, 11, .02, "z- z+")
        p.caixa("ferro", *sorted((s * 9.86, s * 10.0)), -.2, .28, 0, 11, .01, "z- z+ y- y+")
        for k in range(6):
            p.rebite("ferro", (s * 9.80, .44, .9 + 1.85 * k), .07, Y)
        with p.cor("#B08A2E"):
            p.caixa(LATA, *sorted((s * 9.60, s * 9.98)), .43, .47, .1, 1.5, .01, "y-")
    with p.cor("#8A8F8C"):
        p.caixa(LATA, -10, 10, -.46, .46, 10.28, 11.0, .06)
    p.caixa("ferro", 7.9, 9.5, -.5, .5, 10.15, 10.95, .05)


@peca("cancela", "cancela_b")
def cancela(p):
    """Cancela listrada ao longo de y, com o motor na ponta −y."""
    dano = p.chave.endswith("_b")
    with p.cor("#B08A2E"):
        p.caixa(LATA, -.62, .62, -5.95, -4.75, .12, 3.45, .07, "z-")
        p.aneis(LATA, -.46, .46, .5, 2.4, [(0, 0), (0, .02), (.03, .035), (.08, .035), (.10, .02)], Z, -4.75)
    p.caixa("ferro", -.70, .70, -6.0, -4.68, 0, .14, .02, "z-")
    p.macia("ferro", -.66, .66, -5.98, -4.72, 3.43, 3.66, .10, 0, 1, "z-")
    p.torno("ferro", [(.30, .60), (.30, .70), (.12, .72), (0, .73)], (0, -5.3, 3.0), X, 12)

    def braco(y0, y1, z=3.0):
        n = max(1, round((y1 - y0) / 1.05))
        for i in range(n):
            a, b = y0 + (y1 - y0) * i / n, y0 + (y1 - y0) * (i + 1) / n
            with p.cor("#8E2A22" if i % 2 else "#D8D2C2"):
                p.caixa("madeira_pintada", -.09, .09, a, b, z - .22, z + .22, .03, "y- y+", veio=Y)
        p.caixa("ferro", -.10, .10, y1 - .02, y1 + .05, z - .23, z + .23, .01)
    with p.em():
        p.caixa("ferro", -.16, .16, -5.7, -4.4, 2.72, 3.28, .03)
        if not dano:
            braco(-4.5, 5.92)
            p.tubo("ferro", [(0, 5.6, 2.8), (0, 5.6, .06)], .04, 5, False)
        else:
            braco(-4.5, .3)
            with p.em(mov(0, .35, 2.92), rot(X, -29), rot(Z, 5), mov(0, -.35, -2.92)):
                braco(.55, 5.4)
            for k in range(5):
                x = -.07 + .035 * k
                p.poly("madeira_velha", [(x, .28, 2.80 + .06 * k), (x + .02, .28, 2.86 + .06 * k), (x, .55 + .05 * (k % 3), 2.80 + .05 * k)])
                p.poly("madeira_velha", [(x, .28, 2.80 + .06 * k), (x + .02, .28, 2.86 + .06 * k), (x, .55 + .05 * (k % 3), 2.80 + .05 * k)][::-1])
    with p.cor("#7A1712"):
        p.torno("porcelana", [(.16, 3.64), (.16, 3.84), (.08, 3.94), (0, 3.96)], (0, -5.35, 0), Z, 10)


@peca("alavanca_portao")
def alavanca_portao(p):
    """Pedestal de comando do portão: haste com punho vermelho correndo num rasgo, luz de estado e placa."""
    p.caixa("ferro", -.95, .95, -.66, .66, 0, .14, .03, "z-")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.torno("cromado", [(.07, .14), (.07, .20), (0, .21)], (sx * .78, sy * .52, 0), Z, 6)
    with p.cor("#B08A2E"):
        for s in (-1, 1):
            p.caixa(LATA, *sorted((s * .16, s * .78)), -.52, .52, .14, 3.05, .06, "z-")
        p.caixa(LATA, -.17, .17, -.52, -.34, .14, 3.05, .02, "x- x+ z-")
        p.caixa(LATA, -.17, .17, .34, .52, .14, 1.75, .02, "x- x+ z-")
    oco(p, PRETO, -.15, .15, -.33, .50, 1.76, 3.05, "y+ z+")
    p.torno("ferro", [(.26, -.86), (.26, -.78), (.12, -.76), (.12, .76), (.26, .78), (.26, .86), (0, .87)], (0, 0, 2.6), X, 12)
    p.torno("ferro", [(0, -.87), (.26, -.86)], (0, 0, 2.6), X, 12)
    with p.como("LuzEstado"):
        p.torno("luz", [(.13, 0), (.12, .08), (.06, .13), (0, .14)], (-.47, .52, 2.62), Y, 11)
    p.torno("cromado", [(.18, 0), (.18, .05), (.13, .07)], (-.47, .52, 2.62), Y, 12)
    p.placa("plastico_bege", .24, .72, 2.30, 2.86, .528)
    for z in (2.33, 2.83):
        for x in (.27, .69):
            p.rebite("ferro", (x, .53, z), .02, Y, 5)
    cano(p, "ferro", [(0, -.45, .14), (0, -.60, .5), (0, -.60, 2.2), (0, -.45, 2.5)], .09, 7)
    with p.como("Haste"), p.em(mov(0, 0, 2.6), rot(X, -16)):
        p.tubo("cromado", [(0, 0, .10), (0, 0, 1.45)], .075, 8, False)
        p.torno("ferro", [(.12, .05), (.14, .2), (.09, .32)], (0, 0, 0), Z, 9)
        with p.cor("#9A2A20"):
            p.torno("plastico_bege", [(.08, 1.38), (.13, 1.44), (.12, 1.62), (.14, 1.78), (.12, 1.92), (.05, 1.99), (0, 2.0)], (0, 0, 0), Z, 11)
