"""kit_subsolo.py — geradores, porão e lavanderia. Frente = +y (Roblox −Z). Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_util import *

OLIVA, CINZA, VERMELHO = "#5C6A50", "#8C8F88", "#8E2A22"
VIGA_I = [(0, .20), (.07, .20), (.07, .04), (.43, .04), (.43, .20), (.50, .20), (.50, -.20), (.43, -.20), (.43, -.04), (.07, -.04), (.07, -.20), (0, -.20)]


@peca("gerador")
@queimado
def gerador(p):
    """Grupo gerador a diesel sobre longarinas: radiador e ventoinha em −x, motor no meio, alternador e painel em +x."""
    mp, fe = "metal_pintado", "ferro"
    for s in (-1, 1):
        p.perfil(fe, [(4.95, s * 1.95, 0), (-4.95, s * 1.95, 0)], VIGA_I, Y)
    for x in (-4.6, -2.0, .8, 4.6):
        p.caixa(fe, x - .16, x + .16, -1.95, 1.95, .06, .42, .03, "y- y+")
    with p.cor(OLIVA):
        p.caixa(mp, -3.5, 4.5, -1.62, 1.62, .46, 1.22, .10)  # tanque de base
        # motor: cárter, bloco com nervuras, tampas laterais, cabeçote e tampa de válvulas
        p.caixa(mp, -2.95, .75, -1.05, 1.05, 1.30, 2.00, .14)
        p.caixa(mp, -2.95, .75, -.80, .80, 1.96, 3.42, .08, "z-")
        for i in range(7):
            x = -2.85 + .585 * i
            for s in (-1, 1):
                p.caixa(mp, x - .05, x + .05, *sorted((s * .78, s * .96)), 2.02, 3.36, .02, "y-" if s > 0 else "y+")
        for i in range(3):
            x = -2.27 + 1.17 * i
            p.aneis(mp, x - .42, x + .42, 2.12, 2.72, [(0, 0), (0, .07), (.04, .09), (.10, .09), (.13, .06)], X, .80)
            p.macia(mp, x - .52, x + .52, -.52, .52, 3.88, 4.34, .14, .02, 1, "z-")
    p.caixa(fe, -2.98, .78, -.86, .86, 3.42, 3.90, .05, "z-")
    p.torno(fe, [(.22, 1.10), (.22, 1.22), (.16, 1.30)], (-1.1, 0, 0), Z, 8)
    for i in range(3):
        x = -2.27 + 1.17 * i
        for a, b in ((-.34, -.34), (.34, .34)):
            p.torno("cromado", [(.07, 4.34), (.07, 4.40), (0, 4.42)], (x + a, b * .8, 0), Z, 6)
    # coletor de escape, silencioso e saída
    for i in range(6):
        x = -2.56 + .585 * i
        p.tubo("ferrugem", [(x, .84, 3.66), (x, 1.06, 3.70), (x, 1.14, 3.86)], .12, 6, False)
        p.tubo("latao", [(x, -.86, 3.72), (x, -1.12, 3.80), (x * .55 - .6, -1.20, 3.1), (x * .3 - .95, -1.14, 2.66)], .022, 4, False)
    p.tubo("ferrugem", [(-2.75, 1.14, 3.92), (.45, 1.14, 3.92)], .19, 9)
    cano(p, "ferrugem", [(-.9, 1.14, 3.92), (-.9, 1.14, 4.75), (-.9, .30, 5.30), (-1.35, .30, 5.55)], .17, 9)
    p.torno("ferrugem", [(0, -1.45), (.20, -1.45), (.48, -1.32), (.50, -1.24), (.50, 1.24), (.48, 1.32), (.20, 1.45), (0, 1.45)], (.2, .30, 5.55), X, 14)
    for x in (-.7, 1.1):
        p.torno(fe, [(.53, -.05), (.54, .05)], (x, .30, 5.55), X, 14)
        p.caixa(fe, x - .05, x + .05, .22, .38, 4.30, 5.05, .01, "z- z+")
    cano(p, "ferrugem", [(1.55, .30, 5.55), (2.15, .30, 5.55), (2.15, .30, 6.36)], .15, 9)
    p.torno("ferrugem", [(.16, -.02), (.13, .0)], (2.15, .30, 6.36), Z, 9)
    # bomba injetora, filtros e correia
    p.caixa(fe, -1.75, -.15, -1.32, -.95, 2.30, 2.72, .05)
    p.torno("borracha", [(.21, 0), (.22, .04), (.22, .62), (.16, .70), (0, .71)], (.35, -1.12, 1.72), Z, 11)
    with p.cor("#B0872F"):
        p.torno(mp, [(.20, 0), (.22, .05), (.22, .55), (.12, .62)], (-2.55, 1.18, 2.05), Z, 11)
    p.torno("borracha", [(.42, -.55), (.46, -.50), (.46, .50), (.42, .55), (0, .56)], (-1.9, -.72, 4.95), X, 14)
    p.torno("cromado", [(0, -.56), (.42, -.55)], (-1.9, -.72, 4.95), X, 14)
    p.tubo("borracha", [(-1.9, -.72, 4.52), (-1.75, -.50, 4.15), (-1.70, -.30, 3.95)], .16, 8, False)
    for y, z, R in ((0, 1.75, .46), (.62, 3.05, .30), (0, 3.0, .34)):
        p.torno(fe, [(0, -.12), (R * .9, -.12), (R, -.10), (R * .86, 0), (R, .10), (R * .9, .12), (0, .12)], (-3.18, y, z), X, 14)
    L = []
    for a in np.linspace(-200, 20, 9):
        L.append((-3.18, .45 * math.cos(math.radians(a)), 1.75 + .45 * math.sin(math.radians(a))))
    for a in np.linspace(10, 95, 4):
        L.append((-3.18, .62 + .29 * math.cos(math.radians(a)), 3.05 + .29 * math.sin(math.radians(a))))
    for a in np.linspace(95, 185, 4):
        L.append((-3.18, .33 * math.cos(math.radians(a)), 3.0 + .33 * math.sin(math.radians(a))))
    p.tubo("borracha", L, .05, 4, False, True)
    # radiador com carenagem redonda, tela de proteção e ventoinha
    with p.cor(OLIVA):
        for s in (-1, 1):
            p.caixa(mp, -4.25, -3.62, *sorted((s * 1.72, s * 2.05)), .5, 5.0, .05)
        p.macia(mp, -4.32, -3.56, -2.08, 2.08, 4.78, 5.36, .16, 0, 1)
        p.caixa(mp, -4.25, -3.62, -2.05, 2.05, .5, .95, .05)
        n = 24  # chapa quadrada com furo redondo e o anel
        ang = np.linspace(0, 2 * math.pi, n + 1)
        quad = lambda a: 1.74 / max(abs(math.cos(a)), abs(math.sin(a)))
        for a, b in zip(ang[:-1], ang[1:]):
            q = lambda t, R: (-4.22, R * math.cos(t), 2.87 + R * math.sin(t))
            P = [q(a, 1.62), q(b, 1.62), (-4.22, max(-1.74, min(1.74, quad(b) * math.cos(b))), 2.87 + 1.93 * max(-1, min(1, quad(b) * math.sin(b) / 1.74))),
                 (-4.22, max(-1.74, min(1.74, quad(a) * math.cos(a))), 2.87 + 1.93 * max(-1, min(1, quad(a) * math.sin(a) / 1.74)))]
            P = np.array(P)
            p.poly(mp, P if normal_pol(P)[0] < 0 else P[::-1])
        p.torno(mp, [(1.62, 0), (1.72, .02), (1.72, .70), (1.68, .74), (1.60, .70), (1.60, 0)], (-4.22, 0, 2.95), -X, n)
    p.poly("borracha", [(-4.05, -1.74, .95), (-4.05, 1.74, .95), (-4.05, 1.74, 4.80), (-4.05, -1.74, 4.80)][::-1])
    p.poly("borracha", [(-3.70, -1.74, .95), (-3.70, 1.74, .95), (-3.70, 1.74, 4.80), (-3.70, -1.74, 4.80)])
    p.torno("latao", [(.26, 5.34), (.26, 5.46), (.18, 5.52), (0, 5.53)], (-3.94, .9, 0), Z, 10)
    cano(p, "borracha", [(-3.7, -.6, 4.55), (-3.1, -.6, 4.55), (-2.95, -.45, 4.0)], .17, 8)
    cano(p, "borracha", [(-3.7, -.9, 1.25), (-3.1, -.9, 1.25), (-2.9, -.85, 1.7)], .17, 8)
    for R in (.35, .72, 1.09, 1.46, 1.70):
        p.tubo(fe, [(-4.95, R * math.cos(a), 3.0 + R * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 21)[:-1]], .020, 3, False, True)
    for k in range(4):
        with p.em(mov(-4.955, 0, 3.0), rot(X, 45 * k)):
            p.tubo(fe, [(0, 0, -1.72), (0, 0, 1.72)], .024, 4, False)
    with p.como("Ventoinha"), p.em(mov(-4.6, 0, 3.0)):
        p.torno(fe, [(0, -.16), (.20, -.15), (.24, -.08), (.24, .12), (0, .13)], (0, 0, 0), -X, 12)
        for k in range(6):
            with p.em(rot(X, 60 * k)):
                G = [[(cw * .20 * (1 - .25 * t), cw * (.17 + .16 * t), .18 + 1.36 * t) for cw in (-1, -.3, .4, 1)] for t in np.linspace(0, 1, 4)]
                p.malha(fe, G, None, dupla=.03)
    # alternador
    with p.cor(CINZA):
        p.torno(mp, [(0, .74), (1.12, .74), (1.18, .80), (1.18, 1.05), (1.10, 1.10), (1.10, 2.90), (1.18, 2.95), (1.18, 3.20), (1.02, 3.42), (.45, 3.52), (.40, 3.70), (0, 3.72)], (0, 0, 2.55), X, 20)
        p.caixa(mp, 1.30, 2.75, -.62, .62, 3.50, 4.22, .06, "z-")
        for s in (-1, 1):
            p.caixa(mp, 1.2, 2.9, *sorted((s * .75, s * 1.10)), 1.20, 1.80, .05, "z-")
    for k in range(14):  # aletas de ventilação
        with p.em(mov(2.0, 0, 2.55), rot(X, 360 / 14 * k)):
            p.caixa("borracha", -.62, .62, -.05, .05, 1.09, 1.125, .01, "z-")
    for k, y in enumerate((-.35, 0, .35)):
        cano(p, "borracha", [(1.9 + .1 * k, y, 4.22), (1.9 + .1 * k, y, 4.62), (2.95 + .1 * k, y - .9, 4.62), (2.95 + .1 * k, y - 1.45, 3.4), (3.15 + .1 * k, y - 1.45, .1)], .085, 6)
    # painel
    with p.cor(CINZA):
        p.caixa(mp, 2.30, 4.50, 1.42, 2.36, 2.30, 5.05, .06)
        p.aneis(mp, 2.36, 4.44, 2.36, 4.99, [(0, 0), (0, .02), (.06, .05), (.12, .05), (.15, .02)], X, 2.35)
        for x in (2.6, 4.2):
            p.caixa(fe, x - .10, x + .10, 1.70, 1.90, 1.2, 2.3, .02, "z- z+")
    for x, a in ((4.02, -70), (3.40, -118), (2.78, 25)):
        mostrador(p, x, 2.37, 4.52, .25, a)
    with p.como("LuzPainel"):
        for i in range(4):
            p.torno("luz", [(.055, 0), (.05, .05), (0, .065)], (4.02 - .413 * i, 2.37, 4.05), Y, 7)
    for i in range(4):
        p.torno("cromado", [(.075, 0), (.075, .03), (.06, .035)], (4.02 - .413 * i, 2.365, 4.05), Y, 8)
    p.caixa("porcelana", 2.98, 3.82, 2.36, 2.44, 2.72, 3.86, .03, "y-")
    for x in (3.20, 3.60):
        p.caixa("latao", x - .06, x + .06, 2.43, 2.56, 3.30, 3.50, .01, "y-")
        for dx in (-.045, .045):
            p.caixa("latao", x + dx - .015, x + dx + .015, 2.43, 2.62, 2.80, 3.02, .004, "y-")
    with p.como("Alavanca"), p.em(mov(3.4, 2.5, 3.4)):
        p.tubo("ferro", [(-.27, 0, 0), (.27, 0, 0)], .035, 6)
        for x in (-.20, .20):
            p.poly("latao", [(x + .015, 0, -.05), (x + .015, 0, .05), (x + .015, .42, .56), (x + .015, .48, .48)][::-1])
            p.poly("latao", [(x - .015, 0, -.05), (x - .015, 0, .05), (x - .015, .42, .56), (x - .015, .48, .48)])
            p.poly("latao", [(x - .015, 0, .05), (x + .015, 0, .05), (x + .015, .42, .56), (x - .015, .42, .56)][::-1])
            p.poly("latao", [(x - .015, 0, -.05), (x + .015, 0, -.05), (x + .015, .48, .48), (x - .015, .48, .48)])
        p.tubo("borracha", [(-.30, .45, .52), (.30, .45, .52)], .05, 7)
        p.torno("mogno", [(.05, 0), (.07, .08), (.06, .30), (.075, .42), (0, .46)], (0, .45, .54), uni((0, .6, .8)), 8)


@peca("tanque", "tanque_b")
@queimado
def tanque(p):
    """Tanque de óleo deitado ao longo de y, em dois berços."""
    dano = p.chave.endswith("_b")
    mat = "ferrugem" if dano else "metal_pintado"
    c = (0, 0, 2.95)

    def faz(q):
        q.torno(mat, [(0, -3.92), (.9, -3.86), (1.7, -3.62), (2.18, -3.28), (2.30, -3.0), (2.30, -1.0), (2.30, 1.0), (2.30, 3.0), (2.18, 3.28), (1.7, 3.62), (.9, 3.86), (0, 3.92)], c, Y, 24)
        for y in (-3.0, 0, 3.0):
            q.torno(mat, [(2.30, -.07), (2.35, -.04), (2.35, .04), (2.30, .07)], (0, y, 2.95), Y, 24)
    with p.cor("#7E8A78") if not dano else p.em():
        if dano:
            dobra(p, faz, lambda P: P - np.outer(np.exp(-((P[:, 1] - 1.6) / 1.0) ** 2 - ((P[:, 2] - 4.2) / 1.0) ** 2) * (P[:, 0] > 0), (.55, 0, .25)))
        else:
            faz(p)
    for y in (-2.2, 2.2):  # berços
        t = np.radians(np.linspace(215, 325, 9))
        S = [(2.33 * math.cos(a), 2.95 + 2.33 * math.sin(a)) for a in t]
        for s in (-1, 1):
            P = [(x, y + s * .16, z) for x, z in S] + [(1.75, y + s * .16, .12), (-1.75, y + s * .16, .12)]
            for i in range(len(S) - 1):
                b = lambda x: (max(-1.75, min(1.75, x * .92)), y + s * .16, .12)
                q = np.array([b(S[i][0]), b(S[i + 1][0]), (S[i + 1][0], y + s * .16, S[i + 1][1]), (S[i][0], y + s * .16, S[i][1])])
                p.poly("ferro", q if normal_pol(q)[1] * s > 0 else q[::-1])
        for s in (-1, 1):
            a, b = (s * 1.75, .12), (s * S[0][0] * (-1 if S[0][0] < 0 else 1), S[0][1])
            q = np.array([(a[0], y - .16, a[1]), (a[0], y + .16, a[1]), (b[0], y + .16, b[1]), (b[0], y - .16, b[1])])
            p.poly("ferro", q if normal_pol(q)[0] * s > 0 else q[::-1])
        p.caixa("ferro", -2.1, 2.1, y - .32, y + .32, 0, .14, .02, "z-")
    # boca de visita, respiro, visor de nível e registro
    if not dano:
        p.torno("ferro", [(.62, 5.1), (.62, 5.28), (.56, 5.33), (0, 5.34)], (0, -1.4, 0), Z, 16)
        for k in range(8):
            a = 2 * math.pi * k / 8
            p.torno("ferro", [(.06, 5.32), (.06, 5.38), (0, 5.39)], (.50 * math.cos(a), -1.4 + .50 * math.sin(a), 0), Z, 5)
    else:
        p.torno("ferro", [(.62, 5.1), (.62, 5.26), (.50, 5.26), (.50, 4.9)], (0, -1.4, 0), Z, 16)
        p.torno("borracha", [(.51, 5.0), (0, 5.0)], (0, -1.4, 0), Z, 16)
    cano(p, "ferro", [(.0, 1.6, 5.15), (0, 1.6, 5.36), (.35, 1.6, 5.36), (.35, 1.6, 5.2)], .07, 7, .1)
    p.tubo("cromado", [(-.9, 3.80, 1.7), (-.9, 3.95, 1.7), (-.9, 3.98, 4.0), (-.9, 3.80, 4.0)], .06, 6, False)
    p.tubo("ferro", [(.6, 3.70, 1.45), (.6, 3.98, 1.45)], .13, 8)
    volante(p, "ferro", (.6, 3.98, 1.78), Z, .26)
    p.tubo("ferro", [(.6, 3.86, 1.45), (.6, 3.98, 1.76)], .05, 5, False)
    mostrador(p, .3, 3.86, 3.3, .24, -55 if dano else 30)
    if dano:
        with p.cor("#2A2016"):
            p.poly("porcelana", [(.6 + (.95 + .2 * math.sin(3 * a)) * math.cos(a), 3.1 + (.75 + .14 * math.cos(2 * a)) * math.sin(a), .012) for a in np.linspace(0, 2 * math.pi, 19)[:-1]], Z)


@peca("tubos_10", "tubos_10_b")
@queimado
def tubos_10(p):
    """Três canos ao longo de x, presos ao teto (z = 0): isolado, de água e de cobre."""
    dano, r = p.chave.endswith("_b"), p.r
    with p.cor("#B9B2A0"):
        cortes = [(5.0, -5.0)] if not dano else [(5.0, .9), (-1.1, -5.0)]
        for a, b in cortes:
            n = max(2, round(abs(a - b) / 1.25))
            xs = np.linspace(a, b, n + 1)
            p.tubo("lona", [(x, -.42, -.62) for x in xs], .34, 11, True, raios=[.34 + .012 * (i % 2) for i in range(n + 1)])
    for x in (-3.75, -1.25, 1.25, 3.75):
        if not (dano and abs(x) < 2):
            p.torno("cromado", [(.362, -.05), (.37, 0), (.362, .05)], (x, -.42, -.62), X, 11)
    if dano:
        p.tubo("ferrugem", [(1.1, -.42, -.62), (-.10, -.42, -.70)], .20, 9)
        p.tubo("ferrugem", [(-1.2, -.42, -.62), (-.55, -.42, -.62)], .20, 9)
        for k in range(5):  # manta pendurada
            y, l = -.62 + .10 * k, r.uniform(.25, .75)
            G = [[(.95 + .03 * k + .25 * w - .15 * t, y + .10 * math.sin(3 * t + k), -.80 - l * t) for w in (0, .6)] for t in np.linspace(0, 1, 4)]
            p.malha("lona", G, None, dupla=.02)
    with p.cor(VERMELHO):
        p.tubo("metal_pintado", [(5, .18, -.50), (-5, .18, -.50)], .20, 9)
    for x in (0.0,):
        for s in (-.07, .07):
            flange(p, "ferro", (x + s, .18, -.50), X, .33, .09, 6, 12)
    y = .58
    p.tubo("latao", [(5, y, -.42), (2, y, -.42), (1.0, y, -.42), (-1, y, -.42), (-5, y, -.42)] if not dano else [(5, y, -.42), (2.6, y, -.44), (1.4, y + .05, -.78), (.4, y + .08, -1.35)], .085, 7, dano)
    if dano:
        p.tubo("latao", [(-.7, y, -.60), (-1.6, y, -.45), (-5, y, -.42)], .085, 7)
    for x in (-2.5, 2.5):  # trapézio
        for yy in (-.74, .74):
            p.tubo("ferro", [(x, yy, .48), (x, yy, -1.02)], .035, 5, False)  # entre as vigas o forro fica 0,5 acima
            p.torno("ferro", [(.08, -1.06), (.08, -.98), (0, -.97)], (x, yy, 0), Z, 6)
            p.torno("ferro", [(.12, -.05), (.12, 0)], (x, yy, 0), Z, 8)
        p.caixa("ferro", x - .09, x + .09, -.79, .79, -1.03, -.97, .01)
        p.caixa("ferro", x - .09, x - .05, -.79, .79, -.97, -.85, .01)


@peca("tubos_curva_d", "tubos_curva_e")
@queimado
def tubos_curva(p):
    """Ponta de uma linha de tubos_10: os três canos dobram e somem no forro. A _d continua a ponta +x, a _e a ponta −x."""
    def fim(mat, y, z, r, seg, x, curva):
        with p.em(esc(-1, 1, 1)) if p.chave.endswith("_e") else p.em():
            cano(p, mat, [(-.01, y, z), (x, y, z), (x, y, .46)], r, seg, curva, 4)
            p.torno("cromado" if mat == "lona" else "ferro" if mat != "latao" else mat, [(r + .02, .06), (r + .05, .08), (r + .05, .18), (r + .02, .20)], (0, y, z), X, seg)
    with p.cor("#B9B2A0"):
        fim("lona", -.42, -.62, .345, 11, .95, .46)
    with p.cor(VERMELHO):
        fim("metal_pintado", .18, -.50, .20, 9, .62, .34)
    fim("latao", .58, -.42, .085, 7, .40, .24)


@peca("tubo_vertical")
def tubo_vertical(p):
    with p.cor(VERMELHO):
        p.tubo("metal_pintado", [(0, -.05, 0), (0, -.05, 3.6)], .36, 12, False)
        p.tubo("metal_pintado", [(0, -.05, 5.4), (0, -.05, 12)], .36, 12, False)
        # corpo da válvula
        p.torno("metal_pintado", [(.36, 3.6), (.42, 3.8), (.58, 4.2), (.62, 4.5), (.58, 4.8), (.42, 5.2), (.36, 5.4)], (0, -.05, 0), Z, 14)
        p.torno("metal_pintado", [(.34, .40), (.30, .62), (.24, .66)], (0, -.05, 4.5), Y, 11)
    for z in (0.06, 3.62, 5.38, 9.4):
        flange(p, "ferro", (0, -.05, z), Z, .60, .12, 8, 14)
    p.torno("ferro", [(.30, .52), (.30, .58), (.09, .60), (.07, .66)], (0, -.05, 4.5), Y, 10)
    volante(p, "ferro", (0, .63, 4.5), Y, .52)
    for z in (7.4, 11.4):
        p.torno("ferro", [(.39, z - .10), (.39, z + .10)], (0, -.05, 0), Z, 12)
        p.caixa("ferro", -.10, .10, -.70, -.40, z - .10, z + .10, .01, "y-")
    p.tubo("latao", [(.30, .10, 8.2), (.48, .28, 8.2), (.48, .28, 8.32)], .04, 5)
    with p.em(mov(.40, .15, 8.55)):
        mostrador(p, 0, 0, 0, .24, 60)


@peca("quadro_eletrico")
def quadro_eletrico(p):
    """Armário de força: porta dupla com medidores, chaves e eletrodutos."""
    mp = "metal_pintado"
    with p.cor(CINZA):
        p.caixa(mp, -2.0, 2.0, 0, .66, -3.0, 2.5, .05, "y-")
        for s in (-1, 1):
            a, b = sorted((s * .03, s * 1.92))
            p.aneis(mp, a, b, -2.92, 2.42, [(0, 0), (0, .07), (.03, .09), (.14, .09), (.17, .07), (.21, .07)], Z, .665)
    for i, (x, a) in enumerate(((1.42, -60), (.52, 10), (-.52, -105), (-1.42, 40))):
        mostrador(p, x, .735, 1.62, .34, a, 16)
    with p.como("LuzPainel"):
        for i in range(6):
            p.torno("luz", [(.075, 0), (.07, .06), (0, .08)], (1.55 - .62 * i, .735, .85), Y, 8)
    for i in range(6):
        x = 1.55 - .62 * i
        p.torno("cromado", [(.10, 0), (.10, .035), (.08, .04)], (x, .735, .85), Y, 9)
        p.caixa("borracha", x - .20, x + .20, .735, .80, -.25, .45, .02, "y-")
        with p.em(mov(x, .80, .10), rot(X, 24 if i % 3 else -24)):
            p.caixa("cromado", -.05, .05, 0, .26, -.05, .05, .015, "y-")
    for s in (-1, 1):  # chaves faca com cabo e protetor
        x = s * .97
        p.caixa("borracha", x - .55, x + .55, .735, .82, -2.35, -.75, .03, "y-")
        for dx in (-.30, 0, .30):
            p.caixa("latao", x + dx - .04, x + dx + .04, .82, .90, -1.95 if s > 0 else -1.75, -.95, .01, "y-")
            for z in (-1.95, -1.05):
                p.caixa("latao", x + dx - .09, x + dx + .09, .81, .95, z - .08, z + .08, .01, "y-")
        p.tubo("mogno", [(x - .42, .97, -1.05), (x + .42, .97, -1.05)], .055, 7)
    for s in (-1, 1):
        p.caixa("cromado", s * .22 - .05, s * .22 + .05, .75, .84, -.62, -.42, .015, "y-")
        for z in (-2.4, 0, 2.0):
            p.torno("ferro", [(0, -.2), (.05, -.18), (.05, .18), (0, .2)], (s * 1.96, .70, z), Z, 6)
    for x, R in ((1.2, .20), (.35, .14), (-.45, .20), (-1.3, .14)):
        p.tubo("ferro", [(x, .33, 2.48), (x, .33, 3.0)], R, 9, False)
        p.torno("ferro", [(R * 1.4, 2.5), (R * 1.4, 2.6), (R, 2.62)], (x, .33, 0), Z, 9)


@peca("prateleira_metal", "prateleira_metal_b")
def prateleira_metal(p):
    dano, r = p.chave.endswith("_b"), p.r
    fe = "metal_pintado"
    zs = [.45, 2.75, 5.05, 7.35]
    with p.cor("#77807A"):
        for sx in (-1, 1):
            for sy in (-1, 1):  # cantoneira furada
                x, y = sx * 3.98, sy * 1.18
                p.caixa(fe, *sorted((x, x - sx * .26)), *sorted((y, y - sy * .04)), 0, 8.0, .005)
                p.caixa(fe, *sorted((x, x - sx * .04)), *sorted((y, y - sy * .26)), 0, 8.0, .005)
                for k in range(13):
                    z = .35 + .6 * k
                    s = 1 if sy > 0 else -1
                    P = [(x - sx * .19, y + s * .009, z), (x - sx * .10, y + s * .009, z), (x - sx * .10, y + s * .009, z + .16), (x - sx * .19, y + s * .009, z + .16)]
                    P = np.array(P)
                    p.poly("borracha", P if normal_pol(P)[1] * s > 0 else P[::-1])
        for i, z in enumerate(zs):
            cai = dano and i == 2
            with (p.em(mov(-3.9, 0, z), rot(Y, 13), mov(3.9, 0, -z)) if cai else p.em()):
                p.caixa(fe, -3.93, 3.93, -1.14, 1.14, z - .20, z, .02)
        for s in (-1, 1):  # travamento em X nas costas
            p.tubo("ferro", [(s * 3.8, -1.19, .6), (-s * 3.8, -1.19, 7.2)], .03, 4, False)

    def lata(x, y, z, R, h, tom):
        with p.cor(tom):
            p.torno("metal_pintado", [(R, 0), (R, h - .06), (R * 1.06, h - .05), (R * 1.06, h), (R * .95, h), (R * .94, h - .04), (0, h - .04)], (x, y, z), Z, 11)

    def lencois(x, z, n, w=1.5):
        for k in range(n):
            d = r.uniform(-.04, .04)
            p.caixa("tecido_cama" if k % 3 else "lona", x - w / 2 + d, x + w / 2 + d, -.72 - .012 * (k % 2), .80 + d, z + .24 * k, z + .24 * (k + 1) + .01, .08, "z-" if k else "z- z+")
    papelao(p, 1.55, 3.55, -.95, .85, .45, 1.95)
    papelao(p, -.75, 1.05, -.90, .95, .45, 1.70, True, "#9C8A74")
    caixote(p, -3.45, -1.45, -.9, .9, .45, 1.85, 3)
    lencois(2.7, 2.75, 6)
    lencois(.75, 2.75, 4)
    lencois(-1.1, 2.75, 7)
    for k, (x, y) in enumerate(((-2.6, .3), (-3.2, -.2), (-2.75, -.5))):
        lata(x, y, 2.75, .28, .62, ("#5A6E7E", "#8A7A48", "#7E3A30")[k])
    if dano:
        for x, y, g, k in ((-3.0, .5, 80, 0), (-2.2, .2, 95, 1), (-1.4, .6, 70, 2)):  # tudo escorregou para o lado baixo
            with p.em(mov(x, y, 5.30), rot(Z, g), rot(X, 90)):
                with p.cor(("#5A6E7E", "#7E3A30", "#8A7A48")[k]):
                    p.torno("metal_pintado", [(0, 0), (.24, 0), (.25, .03), (.25, .52), (.24, .55), (0, .55)], (0, 0, -.27), Z, 11)
        papelao(p, -2.6, -.7, -.9, .7, 7.35, 7.98, False, "#9C8A74")
    else:
        papelao(p, 1.8, 3.6, -.9, .9, 5.05, 6.45)
        papelao(p, 1.95, 3.35, -.75, .75, 6.45, 7.10, False, "#A08C72")
        papelao(p, -.4, 1.45, -.85, .85, 5.05, 6.25, False, "#B8A288")
        for k in range(7):
            x, y = -1.0 - .56 * (k % 4) - .1 * (k // 4), .45 - .75 * (k // 4)
            if k % 3 == 2:
                with p.cor("#6E8A74"):  # garrafão
                    p.torno("porcelana", [(.20, 0), (.24, .04), (.24, .55), (.10, .78), (.08, .95), (.10, .98), (.10, 1.04), (0, 1.05)], (x, y, 5.05), Z, 10)
            else:
                lata(x, y, 5.05, .24, .58 + .12 * (k % 2), ("#8A7A48", "#5A6E7E", "#7A7A72", "#7E3A30")[k % 4])
        papelao(p, .6, 2.6, -.9, .7, 7.35, 7.98, False, "#9C8A74")


@peca("caixas", "caixas_b")
def caixas(p):
    dano = p.chave.endswith("_b")
    if not dano:
        with p.em(mov(.85, .55, 0), rot(Z, 7)):
            papelao(p, -1.0, 1.0, -1.05, 1.05, 0, 1.75)
        with p.em(mov(-1.05, -.55, 0), rot(Z, -4)):
            caixote(p, -.90, .90, -1.15, 1.15, 0, 1.85, 4)
        with p.em(mov(.95, .45, 1.75), rot(Z, -14)):
            papelao(p, -.85, .85, -.80, .80, 0, 1.30, False, "#B8A288")
        with p.em(mov(-1.0, -.45, 1.85), rot(Z, 11)):
            papelao(p, -.75, .75, -.85, .85, 0, 1.15, True, "#A08C72")
            p.macia("lona", -.62, .55, -.65, .70, .55, 1.18, .22, .05, 2, "z-")
        with p.em(mov(.90, .55, 3.05), rot(Z, 22)):
            papelao(p, -.62, .62, -.55, .55, 0, .92, False, "#9C8A74")
        return
    # molhadas e desabadas
    def mole(q):
        papelao(q, -1.05, 1.05, -1.05, 1.05, 0, 1.7, False, "#7A6C5A")
    from kit_portas import divide

    def partido(q):
        mole(q)
        for k in list(q.g):
            q.g[k] = [w for P, uv, _ in q.g[k] for w in divide(P, uv, .55)]
    with p.em(mov(.85, .50, 0), rot(Z, 9)):
        dobra(p, partido, lambda P: np.stack([P[:, 0] * (1 + .10 * np.sin(P[:, 2] * 1.9)) + .16 * P[:, 2] * .5, P[:, 1] * (1 + .08 * np.sin(P[:, 2] * 1.7)), P[:, 2] * (1 - .30 * np.exp(-(P[:, 0] - .7) ** 2 - (P[:, 1] - .4) ** 2))], -1))
    with p.em(mov(-1.0, -.55, 0), rot(Z, -6)):
        caixote(p, -.90, .90, -1.15, 1.15, 0, 1.85, 4, False)
        p.macia("lona", -.75, .75, -1.0, 1.0, 1.2, 1.95, .25, .06, 2, "z-")
    with p.em(mov(1.05, .55, 1.32), rot(Y, 13), rot(Z, -21)):
        papelao(p, -.85, .85, -.8, .8, 0, 1.2, True, "#A08C72")
    with p.em(mov(-1.0, 1.35, 0), rot(Z, 24)):
        papelao(p, -.55, .55, -.45, .45, 0, .75, True, "#AE9880")
    with p.em(mov(-1.0, -.55, 1.96), rot(Z, 31), rot(X, 4)):
        papelao(p, -.62, .62, -.55, .55, 0, .95, False, "#9C8A74")


@peca("caldeira")
@queimado
def caldeira(p):
    """Caldeira de carvão: cilindro rebitado deitado sobre base de tijolo, boca acesa e chaminé."""
    fe, c = "ferro", 5.0
    R = 2.75
    # base de tijolo com arco cego
    p.placa("tijolo", -3.15, 3.15, 0, 2.9, 3.0, [(-1.25, 1.25, .30, 1.55)])
    oco(p, "tijolo", -1.25, 1.25, 1.6, 3.0, .30, 1.55)
    for s in (-1, 1):
        with p.em(rot(Z, 90 if s < 0 else -90)):
            p.placa("tijolo", -3.0, 3.2, 0, 2.9, 3.15) if s < 0 else p.placa("tijolo", -3.2, 3.0, 0, 2.9, 3.15)
    with p.em(rot(Z, 180)):
        p.placa("tijolo", -3.15, 3.15, 0, 2.9, 3.2)
    p.chao("cimento", -3.15, 3.15, -3.2, 3.0, 2.9)
    volta(p, "cimento", ret(-3.15, 3.15, -3.2, 3.0), 2.72, [(0, 0), (0, .10), (.20, .10), (.22, .06), (.22, 0)], True)
    # corpo com cintas e rebites
    p.torno(fe, [(R, -3.1), (R, 2.7)], (0, 0, c), Y, 28)
    for y in (-2.9, -1.1, .8, 2.5):
        p.torno(fe, [(R, -.14), (R + .06, -.12), (R + .06, .12), (R, .14)], (0, y, c), Y, 28)
        for k in range(18):
            a = math.radians(-30 + 240 / 17 * k)
            d = vec(math.cos(a), 0, math.sin(a))
            p.rebite(fe, vec(0, y, c) + d * (R + .05), .065, d)
    # espelho dianteiro abaulado
    p.torno(fe, [(R + .02, 2.68), (R + .12, 2.72), (R + .12, 2.92), (R - .10, 3.02), (R - .30, 3.02), (R - .42, 2.94), (1.2, 3.02), (0, 3.04)], (0, 0, c), Y, 28)
    for k in range(24):
        a = 2 * math.pi * k / 24
        p.rebite(fe, (R - .20) * vec(math.cos(a), 0, math.sin(a)) + vec(0, 3.02, c), .07, Y)
    # porta da fornalha em arco, com a grelha acesa atrás
    arco = [(1.05, 3.05)] + [(1.05 * math.cos(t), 4.15 + .75 * math.sin(t)) for t in np.linspace(0, math.pi, 11)] + [(-1.05, 3.05)]
    p.perfil(fe, [(x, 3.02, z) for x, z in arco] , [(-.02, 0), (-.02, .30), (.16, .34), (.24, .26), (.26, 0)], Y, True)
    with p.como("LuzBoca"):
        p.poly("luz", [(x, 3.12, z) for x, z in arco] if normal_pol(np.array([(x, 0, z) for x, z in arco], float))[1] > 0 else [(x, 3.12, z) for x, z in arco][::-1])
    for i in range(7):
        x = -.90 + .30 * i
        t = 4.15 + .75 * math.sqrt(max(0, 1 - (x / 1.05) ** 2))
        p.caixa(fe, x - .07, x + .07, 3.16, 3.30, 3.05, t, .02, "z- z+")
    for z in (3.35, 4.25):
        p.caixa(fe, -1.05, 1.05, 3.26, 3.38, z - .09, z + .09, .02, "x- x+")
        p.caixa(fe, 1.05, 1.55, 3.05, 3.38, z - .10, z + .10, .03, "y-")
    p.torno("cromado", [(.07, 0), (.05, .10), (.10, .18), (.11, .26), (0, .30)], (-.78, 3.36, 3.80), Y, 9)
    # duas tampas de limpeza em cima
    for s in (-1, 1):
        p.torno(fe, [(.52, 0), (.52, .10), (.44, .14), (.12, .14), (.10, .24), (0, .25)], (s * .92, 3.0, 6.25), Y, 16)
        for k in range(6):
            a = 2 * math.pi * k / 6
            p.rebite("cromado", (s * .92 + .40 * math.cos(a), 3.13, 6.25 + .40 * math.sin(a)), .05, Y)
    mostrador(p, 0, 3.02, 7.10, .42, 70, 18)
    p.tubo("latao", [(0, 2.95, 7.3), (0, 2.9, 7.75)], .06, 6, False)
    # visor de nível
    for x in (-2.0,):
        p.tubo("vidro_sujo", [(x, 3.24, 4.6), (x, 3.24, 5.9)], .06, 7, False)
        for z in (4.6, 5.9):
            p.torno("latao", [(.10, -.10), (.10, .10), (0, .11)], (x, 3.24, z), Z, 8)
            p.tubo("latao", [(x, 2.9, z), (x, 3.24, z)], .05, 6, False)
    # domo de vapor, válvula de segurança, chaminé e canos
    p.torno(fe, [(.95, 7.4), (.95, 8.15), (.86, 8.40), (.55, 8.58), (0, 8.62)], (0, .9, 0), Z, 18)
    p.torno("latao", [(.16, 8.55), (.16, 8.9), (.24, 8.94), (.24, 9.06), (.10, 9.12), (.10, 9.5), (.18, 9.56), (0, 9.66)], (0, .9, 0), Z, 10)
    p.tubo("latao", [(0, .9, 9.40), (.75, .9, 9.32)], .04, 5)
    p.torno("ferro", [(0, -.14), (.14, -.12), (.14, .12), (0, .14)], (.75, .9, 9.32), Z, 9)
    p.torno("ferrugem", [(.95, 7.3), (.95, 8.0), (.80, 8.3), (.80, 10.0)], (0, -1.9, 0), Z, 18)
    for z in (8.35, 9.6):
        p.torno(fe, [(.80, z - .10), (.88, z - .06), (.88, z + .06), (.80, z + .10)], (0, -1.9, 0), Z, 18)
    cano(p, fe, [(2.2, .2, 6.6), (3.05, .2, 7.0), (3.05, .2, 10.0)], .24, 10, .5)
    flange(p, fe, (3.05, .2, 8.4), Z, .40, .12, 6, 12)
    cano(p, "latao", [(-2.4, .8, 6.3), (-3.1, .8, 6.6), (-3.1, .8, 9.2), (-3.1, -1.0, 9.2), (-3.1, -1.0, 10.0)], .14, 8, .3)
    volante(p, "ferro", (-3.1, 1.14, 7.6), Y, .30)
    p.tubo(fe, [(-3.1, .8, 7.6), (-3.1, 1.12, 7.6)], .06, 5, False)
    # pá de carvão e carvão na boca do cinzeiro
    r = p.r
    for k in range(16):
        x, y, s = r.uniform(-1.0, 1.0), r.uniform(2.3, 3.4), r.uniform(.10, .22)
        with p.em(mov(x, y, (.30 if y < 3 else 0) + s * .4), rot(uni((r.random(), r.random(), r.random())), r.uniform(0, 180))):
            p.caixa("borracha", -s, s, -s * .8, s * .8, -s * .7, s * .7, s * .35)
    with p.em(mov(2.75, 3.12, 0), rot(X, 12)):
        p.tubo("madeira_velha", [(0, 0, 1.1), (0, .02, 3.6)], .055, 6)
        p.tubo("madeira_velha", [(-.22, .02, 3.62), (.22, .02, 3.62)], .05, 6)
        G = [[(.34 * u * (1 - .10 * t), .10 * (1 - u * u) - .02, 1.15 - 1.05 * t) for u in (-1, -.5, 0, .5, 1)] for t in (0, .5, 1)]
        p.malha("ferro", G, None, dupla=.03)


@peca("carrinho_lavanderia")
def carrinho_lavanderia(p):
    """Cesto de lona num quadro de tubo, com lençóis sujos transbordando."""
    r = p.r
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 2.1, sy * 1.35
            p.torno("borracha", [(0, -.07), (.24, -.07), (.28, -.04), (.28, .04), (.24, .07), (0, .07)], (x, y, .28), Y, 12)
            p.caixa("ferro", x - .05, x + .05, y - .13, y - .09, .26, .62, .01)
            p.caixa("ferro", x - .05, x + .05, y + .09, y + .13, .26, .62, .01)
            p.tubo("cromado", [(x, y, .60), (x, y, 3.45)], .06, 7)
    for z, R in ((.66, .07), (3.42, .08)):
        c = [(2.1, -1.15, z), (2.1, 1.15, z), (1.9, 1.35, z), (-1.9, 1.35, z), (-2.1, 1.15, z), (-2.1, -1.15, z), (-1.9, -1.35, z), (1.9, -1.35, z)]
        p.tubo("cromado", c, R, 7, False, True)
    p.tubo("cromado", [(2.12, -1.0, 3.42), (2.45, -.98, 3.62), (2.45, .98, 3.62), (2.12, 1.0, 3.42)], .07, 7)
    n, m = 40, 8

    def anel(z, k, dobras):
        out = []
        for i in range(n + 1):
            a = 2 * math.pi * i / n
            q = lambda t: math.copysign(abs(t) ** .36, t)
            f = 1 + dobras * math.sin(9 * a + 2 * z) + dobras * .6 * math.sin(17 * a)
            out.append((2.06 * k * f * q(math.cos(a)), 1.31 * k * f * q(math.sin(a)), z))
        return out
    G = np.array([anel(.80 + 2.66 * j / m, .80 + .19 * (j / m) ** .6 + .05 * math.sin(3.1 * j / m), .014 * (1 - j / m * .8)) for j in range(m + 1)]).transpose(1, 0, 2)
    p.malha("lona", G, None, dupla=.02)
    p.poly("lona", anel(.80, .80, .014)[:-1][::-1])
    B = np.array([anel(3.30, 1.03, 0), anel(3.52, 1.05, 0), anel(3.54, .97, 0)]).transpose(1, 0, 2)
    p.malha("lona", B)  # bainha dobrada sobre o tubo
    f = ruga(17, .42, .9)
    H = np.zeros((19, 13, 3))
    for i in range(19):
        for j in range(13):
            u, v = 2 * i / 18 - 1, 2 * j / 12 - 1
            e = (1 - abs(u) ** 4) * (1 - abs(v) ** 4)
            H[i, j] = (u * 2.0, v * 1.24, min(4.38, 3.25 + .62 * e + f(u * 2.1, v * 1.3) * e))
    p.malha("tecido_cama", H, None)
    with p.em(mov(-.6, 1.30, 3.62)):  # lençol caindo para fora
        G = [[(x, .16 + .10 * min(1, t * 3) + .06 * math.sin(7 * x + 2 * t), .10 * math.cos(min(1, t * 3) * 1.57) - 1.75 * max(0, t - .12) * (1 + .18 * math.sin(2 * x + 1))) for x in np.linspace(.75, -.75, 10)] for t in np.linspace(0, 1, 8)]
        p.malha("tecido_cama", np.array(G)[::-1], None, dupla=.02)


@peca("barril")
def barril(p):
    with p.cor("#6A7A86"):
        p.torno("metal_pintado", [(1.08, 0), (1.14, .03), (1.14, .09), (1.09, .13), (1.09, 1.08), (1.16, 1.13), (1.16, 1.19), (1.09, 1.24), (1.09, 2.18), (1.16, 2.23), (1.16, 2.29), (1.09, 2.34), (1.09, 3.28), (1.14, 3.32), (1.14, 3.39), (1.06, 3.40), (1.05, 3.30), (0, 3.30)], (0, 0, 0), Z, 22)
    p.torno("ferro", [(.16, 3.30), (.16, 3.37), (.10, 3.38), (0, 3.36)], (.62, .35, 0), Z, 9)
    p.torno("ferro", [(.09, 3.30), (.09, 3.36), (0, 3.365)], (-.65, -.40, 0), Z, 8)


@peca("cone")
def cone(p):
    with p.cor("#C4552A"):
        p.macia("borracha", -.70, .70, -.70, .70, 0, .13, .06, 0, 1)
        p.torno("plastico_bege", [(.52, .12), (.49, .18), (.37, .78)], (0, 0, 0), Z, 16)
        p.torno("plastico_bege", [(.255, 1.30), (.135, 1.92), (.10, 1.99), (.07, 1.96)], (0, 0, 0), Z, 16)
    p.torno("plastico_bege", [(.374, .78), (.259, 1.30)], (0, 0, 0), Z, 16)
