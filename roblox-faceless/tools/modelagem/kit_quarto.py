"""kit_quarto.py — móveis de quarto. Frente = +y (Roblox −Z). Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_paredes import ALMOFADA, quarto_curva
from kit_util import *

CIMALHA = [(0, 0), (.0, .05), (.05, .08), (.10, .08)] + quarto_curva(.10, .08, .40, .30, 4, "a") + [(.46, .32), (.54, .32), (.58, .26), (.58, .0)]


def painel_curvo(p, mat, x0, x1, z0, z1, y, flecha, esp, n=14, seco=None):
    """Tábua em pé com o alto em arco (cabeceira). Frente em y, costas em y − esp."""
    topo = [(x1 + (x0 - x1) * i / n, z1 + flecha * math.sin(math.pi * i / n) ** .8 if 0 < i < n else z1) for i in range(n + 1)]
    for s, yy in ((1, y), (-1, y - esp)):
        for (a, za), (b, zb) in zip(topo[:-1], topo[1:]):
            P = [(a, yy, z0), (b, yy, z0), (b, yy, zb), (a, yy, za)]
            p.poly(mat, P if s > 0 else P[::-1], veio=X)
    for (a, za), (b, zb) in zip(topo[:-1], topo[1:]):
        p.poly(mat, [(a, y, za), (b, y, zb), (b, y - esp, zb), (a, y - esp, za)], veio=X)
    for x, s in ((x0, -1), (x1, 1)):
        P = [(x, y - esp, z0), (x, y, z0), (x, y, z1), (x, y - esp, z1)]
        p.poly(mat, P if s > 0 else P[::-1], veio=Z)
    return topo


def cama(p, L, C, zc, dano, semente):
    """Cama de madeira com 2,3 studs livres embaixo. L = largura, C = comprimento; cabeceira em −y."""
    h, y0, y1 = L / 2, -C / 2, C / 2
    m = "mogno"
    for s in (-1, 1):  # pés da cabeceira e da peseira
        for y, alt in ((y0 + .22, zc - .75), (y1 - .22, 3.65)):
            quad = [(s * (h - .22) + a, y + b) for a, b in ((-.17, -.17), (-.17, .17), (.17, .17), (.17, -.17))]
            p.torno(m, [(.13, 0), (.17, .06), (.17, .22), (.11, .32), (.10, .5), (.17, 1.0), (.19, 1.5), (.14, 1.95), (.19, 2.1), (.19, 2.2)], (s * (h - .22), y, 0), Z, 9, veio=True)
            prisma(p, m, quad, 2.2, alt, veio=X)
            p.torno(m, [(.10, alt), (.18, alt + .06), (.10, alt + .14), (.17, alt + .30), (.15, alt + .42), (.06, alt + .52), (0, alt + .55)], (s * (h - .22), y, 0), Z, 9, veio=True)
        a, b = sorted((s * (h - .32), s * (h - .14)))
        p.caixa(m, a, b, y0 + .3, y1 - .3, 2.32, 2.92, .03, "y- y+", veio=Y)
    # cabeceira
    painel_curvo(p, m, -h + .36, h - .36, 2.35, zc - .95, y0 + .30, .55, .16)
    topo = [(h - .36 - (L - .72) * i / 14, y0 + .22, zc - .95 + (.55 * math.sin(math.pi * i / 14) ** .8 if 0 < i < 14 else 0)) for i in range(15)]
    p.perfil(m, topo, [(-.05, -.12), (-.05, .12), (.0, .16), (.10, .16), (.15, .08), (.15, -.08), (.10, -.16), (0, -.16), (-.05, -.12)], Y)
    n = 3 if L > 6 else 2
    w = (L - 1.2) / n
    for i in range(n):
        x = -h + .6 + w * i
        p.aneis(m, x + .08, x + w - .08, 3.6, zc - 1.05, [(0, 0), (.0, .035), (.05, .06), (.10, .02), (.32, .05), (.34, .05)], Z, y0 + .30)
    # peseira baixa: quadro com almofadas, vão livre embaixo
    for s in (0, 1):
        with p.em(mov(0, y1 - .22, 0), rot(Z, 180 * s)):
            p.quadro(m, list(np.linspace(-h + .36, h - .36, n + 1)), [2.32, 3.42], .07, .26, .22, RASA)
    p.perfil(m, [(h - .36, y1 - .22, 3.40), (-h + .36, y1 - .22, 3.40)], [(0, -.12), (.0, .12), (.06, .15), (.13, .10), (.13, -.10), (.06, -.15), (0, -.12)], Y)
    p.chao(m, -h + .36, h - .36, y1 - .29, y1 - .15, 2.32, baixo=True, veio=X)
    # estrado e molas vistos de baixo
    for i in range(9):
        y = y0 + .7 + i * (C - 1.3) / 8
        p.caixa("madeira_velha", -h + .3, h - .3, y - .20, y + .20, 2.44, 2.54, .015, "x- x+", veio=X)
    p.caixa("madeira_velha", -.12, .12, y0 + .4, y1 - .4, 2.30, 2.44, .02, "y- y+", veio=Y)
    # colchão
    f = ruga(semente, .03)
    giro = [mov(.25, .15, 0), rot(Z, 2.6)] if dano else []
    with p.em(*giro):
        p.macia("tecido_cama", -h + .16, h - .16, y0 + .46, y1 - .46, 2.86, 3.72, .20, .03, 3, "z-")
        p.chao("lona", -h + .30, h - .30, y0 + .4, y1 - .4, 2.56, baixo=True)
        for z in (2.98, 3.62):  # vivo da costura
            c = [(h - .15, y0 + .64), (h - .36, y0 + .45), (-h + .36, y0 + .45), (-h + .15, y0 + .64), (-h + .15, y1 - .64), (-h + .36, y1 - .45), (h - .36, y1 - .45), (h - .15, y1 - .64)]
            p.tubo("lona", [(x, y, z) for x, y in c], .028, 4, False, True)
    return h, y0, y1


@peca("cama_casal", "cama_casal_b")
def cama_casal(p):
    dano = p.chave.endswith("_b")
    h, y0, y1 = cama(p, 7, 9, 5.35, dano, 5)
    if dano:  # colcha arrancada para um lado, travesseiros fora do lugar
        lencol(p, "tecido_cama", -h + .20, h - .20, -1.6, y1 - .72, 3.79, 1.45, 14, 11, .17, 21, ("x+", "y+"), .30, vies=(1.3, 0), folga=.02)
        travesseiro(p, "lona", (-1.6, -2.9, 4.02), 2.3, 1.5, .62, 24, -4, 4)
        travesseiro(p, "lona", (1.2, .3, 4.24), 2.3, 1.5, .60, -38, 6, 9)
    else:
        lencol(p, "tecido_cama", -h + .16, h - .16, -2.1, y1 - .72, 3.78, 1.30, 13, 12, .085, 11, folga=.0)
        f = ruga(3, .05)
        G = np.array([[(x, y, 3.80 + .10 * math.exp(-((y + 2.05) / .22) ** 2) + f(x, y * 2)) for y in np.linspace(-2.75, -1.75, 6)] for x in np.linspace(-h + .10, h - .10, 12)])
        p.malha("lona", G, None, dupla=.03)  # dobra do lençol
        for x, g in ((-1.55, 4), (1.55, -7)):
            travesseiro(p, "lona", (x, -3.35, 4.08), 2.5, 1.5, .72, g, -14, 4 if x < 0 else 8)


@peca("cama_solteiro", "cama_solteiro_b")
def cama_solteiro(p):
    dano = p.chave.endswith("_b")
    h, y0, y1 = cama(p, 4.4, 8.5, 4.9, dano, 6)
    if dano:
        lencol(p, "tecido_cama", -h + .20, h - .20, -.8, y1 - .72, 3.79, 1.5, 9, 10, .17, 25, ("x-", "y+"), .3, vies=(-.8, 0), folga=.02)
        travesseiro(p, "lona", (.3, -2.6, 4.02), 2.1, 1.4, .60, 31, 0, 5)
    else:
        lencol(p, "tecido_cama", -h + .16, h - .16, -2.0, y1 - .72, 3.78, 1.30, 9, 12, .08, 12, folga=.0)
        travesseiro(p, "lona", (0, -3.1, 4.08), 2.4, 1.45, .72, 5, -13, 6)


@peca("guarda_roupa", "guarda_roupa_b")
def guarda_roupa(p):
    """Oco por dentro (esconderijo): 4,4 x 8 x 2,4 livres e fresta de 0,25 entre as portas."""
    dano, r, m = p.chave.endswith("_b"), p.r, "mogno"
    with p.como("Corpo"):
        for sx in (-1, 1):
            for sy in (-1, 1):
                p.torno(m, [(.12, 0), (.22, .07), (.24, .17), (.16, .27), (.18, .32)], (sx * 2.2, sy * 1.15 - .1, 0), Z, 9, veio=True)
        pl = [(-2.5, -1.5), (-2.5, 1.28), (2.5, 1.28), (2.5, -1.5)]
        volta(p, m, pl, .28, [(0, -.06), (0, .0), (.30, .0), (.36, -.05), (.40, -.06)])
        p.poly(m, [(x, y, .28) for x, y in pl], veio=X)
        ex = [(-2.44, -1.5), (-2.44, 1.22), (2.44, 1.22), (2.44, -1.5)]
        for s in (-1, 1):  # ilhargas com almofada
            with p.em(mov(s * 2.44, -.14, 0), rot(Z, 90 if s < 0 else -90)):
                p.quadro(m, [-1.36, 1.36], [.66, 4.4, 8.25], 0, .34, .40, ALMOFADA)
        p.placa(m, -2.44, 2.44, .66, 8.25, 1.22, [(-2.22, 2.22, .70, 8.02)], veio=Z)
        with p.em(rot(Z, 180)):
            p.placa("madeira_velha", -2.44, 2.44, .28, 8.25, 1.5, veio=Z)
        oco(p, "madeira_velha", -2.22, 2.22, -1.40, 1.22, .70, 8.02, "y+", veio=Z)
        volta(p, m, [(-2.44, -1.5), (-2.44, 1.22), (2.44, 1.22), (2.44, -1.5)], 8.22, CIMALHA)
        p.chao(m, -2.7, 2.7, -1.5, 1.48, 8.78, veio=X)
        # varão, cabides e um casaco esquecido
        p.tubo("latao", [(-2.22, -.2, 7.1), (2.22, -.2, 7.1)], .06, 7, False)
        for x, g in ((1.55, 12), (1.72, -9), (1.95, 4), (-1.8, 8)):
            with p.em(mov(x, -.2, 7.1), rot(Z, 90 + g)):
                p.tubo("ferro", [(0, 0, -.34), (0, 0, -.12), (.07, 0, .02), (0, 0, .09), (-.08, 0, .04)], .018, 4)
                p.tubo("madeira_velha", [(-.72, 0, -.62), (-.40, 0, -.42), (0, 0, -.34), (.40, 0, -.42), (.72, 0, -.62)], .05, 5)
        # casaco pendurado no canto
        n = 14
        G = np.zeros((n + 1, 9, 3))
        for i in range(n + 1):
            a = 2 * math.pi * i / n
            for j in range(9):
                v = j / 8
                rx, ry = .16 + .16 * min(1, v * 4), .70 + .10 * v - .25 * max(0, .12 - v) * 8
                k = 1 + .16 * math.sin(5 * a + 1.3 * v) * v
                G[i, j] = (1.72 + rx * k * math.cos(a), -.2 + ry * k * math.sin(a), 6.72 - .28 * abs(math.sin(a)) * (1 - v) - 4.0 * v + .10 * math.sin(3 * a) * v)
        p.malha("lona", G, None, dupla=.02)
        p.chao("lona", 1.45, 2.0, -.6, .2, 6.72)
    for nome, s in (("PortaE", 1), ("PortaD", -1)):
        xs = sorted((s * .125, s * 2.36))
        with p.como(nome):
            y0, y1 = 1.24, 1.46
            zt = 8.18
            p.quadro(m, xs, [.72, 2.7, zt], y1, .40, .42, ALMOFADA)
            with p.em(rot(Z, 180)):
                p.placa("madeira_velha", -xs[1], -xs[0], .72, zt, -y0, veio=Z)
            for x, sx in ((xs[0], -1), (xs[1], 1)):
                P = [(x, y0, .72), (x, y1, .72), (x, y1, zt), (x, y0, zt)]
                p.poly(m, P if sx > 0 else P[::-1], veio=Z)
            for z, sz in ((.72, -1), (zt, 1)):
                P = [(xs[0], y0, z), (xs[1], y0, z), (xs[1], y1, z), (xs[0], y1, z)]
                p.poly(m, P if sz > 0 else P[::-1], veio=X)
            x = s * .36
            p.caixa("latao", x - .09, x + .09, y1, y1 + .02, 4.15, 4.85, .015, "y-")
            p.torno("latao", [(.05, .02), (.04, .10), (.10, .15), (.11, .20), (.06, .25), (0, .26)], (x, y1, 4.62), Y, 10)
            if s < 0:
                p.torno("latao", [(.03, .02), (.03, .10)], (x, y1, 4.32), Y, 6)
                p.caixa("latao", x - .10, x + .10, y1 + .10, y1 + .13, 4.24, 4.40, .02)
            for z in (1.6, 4.5, 7.4):
                p.torno("latao", [(0, 0), (.05, .02), (.05, .42), (0, .44)], (s * 2.33, y1 - .01, z), Z, 7)
    if dano:
        def empena(P):
            t = np.clip((P[:, 2] - .7) / 7.5, 0, 1)
            return P + np.stack([0 * t, .10 * (1 - t) * (2.3 - np.abs(P[:, 0])) / 2.2, -.12 * (2.3 - np.abs(P[:, 0])) / 2.2], -1)
        p.deforma("PortaD", empena)


@peca("criado_mudo")
def criado_mudo(p):
    m = "mogno"
    for sx in (-1, 1):
        for sy in (-1, 1):
            pe(p, m, sx * 1.0, sy * .78, 0, .72, .72)
    frente(p, m, -1.12, 1.12, .70, 2.42, .90, [(-.98, .98, 1.72, 2.30), (-.98, .98, .82, 1.60)], 1.6)
    gaveta(p, "Gaveta", -.98, .98, 1.72, 2.30, .90, 1.4)
    p.quadro(m, [-.96, .96], [.84, 1.58], .92, .22, .18, RASA)
    puxador(p, -.70, .92, 1.24, "botao")
    for s in (-1, 1):
        with p.em(mov(s * 1.12, 0, 0), rot(Z, 90 if s < 0 else -90)):
            p.quadro(m, [-.90, .90], [.70, 2.42], 0, .22, .24, RASA)
    with p.em(rot(Z, 180)):
        p.placa("madeira_velha", -1.12, 1.12, .70, 2.42, .90, veio=X)
    p.chao(m, -1.12, 1.12, -.90, .90, .70, baixo=True, veio=X)
    volta(p, m, ret(-1.12, 1.12, -.90, .90), 2.40, [(0, 0), (.03, .05), (.08, .07), (.14, .08), (.18, .05), (.20, .02)], True)
    p.chao(m, -1.14, 1.14, -.92, .92, 2.60, veio=X)


@peca("comoda", "comoda_b")
def comoda(p):
    dano, m = p.chave.endswith("_b"), "mogno"
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.torno(m, [(.14, 0), (.24, .08), (.26, .20), (.17, .30), (.20, .36)], (sx * 2.2, sy * .82, 0), Z, 9, veio=True)
    vaos = [(-2.25, -.05, 2.98, 3.62), (.05, 2.25, 2.98, 3.62), (-2.25, 2.25, 2.06, 2.88), (-2.25, 2.25, 1.14, 1.96), (-2.25, 2.25, .46, 1.04)]
    frente(p, m, -2.42, 2.42, .34, 3.74, 1.0, vaos, 1.7)
    for i, v in enumerate(vaos):
        with (p.em(mov(0, .55, -.03), rot(X, -3)) if dano and i == 3 else p.em()):
            gaveta(p, "Gaveta" if i == 2 else "Fixo", *v, 1.0, 1.5, npux=1 if i < 2 else 2)
    for s in (-1, 1):
        with p.em(mov(s * 2.42, 0, 0), rot(Z, 90 if s < 0 else -90)):
            p.quadro(m, [-1.0, 1.0], [.34, 3.74], 0, .28, .34, ALMOFADA)
    with p.em(rot(Z, 180)):
        p.placa("madeira_velha", -2.42, 2.42, .34, 3.74, 1.0, veio=X)
    p.chao(m, -2.42, 2.42, -1.0, 1.0, .34, baixo=True, veio=X)
    volta(p, m, ret(-2.42, 2.42, -1.0, 1.0), 3.72, [(0, 0), (.04, .05), (.10, .06), (.16, .08), (.24, .08), (.28, .04)], True)
    p.chao("marmore" if not dano else m, -2.46, 2.46, -1.04, 1.04, 4.0, veio=X)


@peca("abajur")
def abajur(p):
    p.torno("latao", [(.44, 0), (.46, .05), (.40, .10), (.30, .14), (.12, .20), (.09, .30)], (0, 0, 0), Z, 18)
    p.torno("porcelana", [(.09, .28), (.20, .36), (.33, .56), (.36, .76), (.28, .98), (.14, 1.14), (.10, 1.22)], (0, 0, 0), Z, 16)
    p.torno("latao", [(.12, 1.20), (.14, 1.26), (.05, 1.32), (.04, 1.55), (.07, 1.58), (.07, 1.68), (0, 1.70)], (0, 0, 0), Z, 10)
    for k in range(3):
        a = 2 * math.pi * k / 3
        p.tubo("latao", [(.04 * math.cos(a), .04 * math.sin(a), 2.18), (.40 * math.cos(a), .40 * math.sin(a), 2.22)], .012, 3, False)
    p.torno("latao", [(.02, 1.66), (.02, 2.26), (.06, 2.30), (.05, 2.38), (0, 2.42)], (0, 0, 0), Z, 6)
    with p.como("LuzCupula"):
        perfil = [(.70, 1.32), (.66, 1.42), (.56, 1.75), (.44, 2.20)]
        p.torno("luz", perfil, (0, 0, 0), Z, 20, ondas=None)
        p.torno("luz", [(r - .02, z) for r, z in perfil[::-1]], (0, 0, 0), Z, 20)
    for r, z in ((.705, 1.325), (.445, 2.20)):
        p.tubo("latao", [(r * math.cos(a), r * math.sin(a), z) for a in np.linspace(0, 2 * math.pi, 21)[:-1]], .02, 4, False, True)


@peca("tv_antiga")
def tv_antiga(p):
    """Televisor de tubo com caixa de madeira, dial, alto-falante e antena."""
    p.caixa("madeira_velha", -1.55, 1.55, -.75, 1.05, .18, 2.02, .08, "y+", veio=X)
    p.poly("plastico_bege", [(1.05, -.75, .4), (-1.05, -.75, .4), (-.6, -1.25, .65), (.6, -1.25, .65)][::-1])
    for (a, b) in (((-1.05, .4), (-.6, .65)), ((1.05, .4), (.6, .65))):
        s = 1 if a[0] > 0 else -1
        P = [(a[0], -.75, .4), (a[0], -.75, 1.8), (b[0], -1.25, 1.5), (b[0], -1.25, .65)]
        p.poly("plastico_bege", P if s < 0 else P[::-1])
    p.poly("plastico_bege", [(-1.05, -.75, 1.8), (1.05, -.75, 1.8), (.6, -1.25, 1.5), (-.6, -1.25, 1.5)][::-1])
    p.poly("plastico_bege", [(-.6, -1.25, .65), (.6, -1.25, .65), (.6, -1.25, 1.5), (-.6, -1.25, 1.5)])
    p.placa("plastico_bege", -1.47, 1.47, .26, 1.94, 1.08, [(-.62, 1.38, .36, 1.84)])
    p.perfil("madeira_velha", [(1.55, 1.05, .18), (1.55, 1.05, 2.02), (-1.55, 1.05, 2.02), (-1.55, 1.05, .18)], [(-.08, .02), (-.07, .05), (-.02, .05), (0, 0)], Y, True)
    p.perfil("borracha", [(1.38, 1.08, .36), (1.38, 1.08, 1.84), (-.62, 1.08, 1.84), (-.62, 1.08, .36)], [(-.12, -.12), (-.05, .02), (.0, .05), (.05, .02), (.06, 0)], Y, True)
    tela(p, -.52, 1.28, .46, 1.74, .98, "Tela", .13, 8, 6)
    for z, k in ((1.62, .15), (1.24, .15)):
        p.torno("cromado", [(k + .03, 0), (k + .03, .02), (k, .03)], (-1.05, 1.08, z), Y, 14)
        p.torno("borracha", [(k - .02, .02), (k - .03, .14), (0, .15)], (-1.05, 1.08, z), Y, 12)
        p.caixa("cromado", -1.065, -1.035, 1.21, 1.24, z, z + k - .02, .004)
    for i in range(7):
        p.caixa("borracha", -1.34, -.76, 1.075, 1.09, .40 + i * .085, .44 + i * .085, .006, "y-")
    for s in (-1, 1):
        for y in (-.5, .8):
            p.torno("mogno", [(.07, 0), (.10, .20)], (s * 1.3, y, 0), Z, 7)
    p.torno("borracha", [(.26, 2.02), (.24, 2.10), (.10, 2.16), (0, 2.17)], (0, -.1, 0), Z, 12)
    for s, inc in ((-1, 1.2), (1, .95)):
        p.tubo("cromado", [(0, -.1, 2.12), (s * inc * .75, -.25, 2.76)], .016, 4)
        p.torno("cromado", [(0, -.03), (.035, 0), (0, .03)], (s * inc * .75, -.25, 2.76), Z, 5)


@peca("telefone")
def telefone(p):
    c = [(-.60, -.45), (-.52, .52), (-.38, .62), (.38, .62), (.52, .52), (.60, -.45), (.42, -.56), (-.42, -.56)]
    t = [(-.36, -.40), (-.34, .10), (-.26, .18), (.26, .18), (.34, .10), (.36, -.40), (.26, -.46), (-.26, -.46)]
    prisma(p, "borracha", c, 0, .10, cima=False)
    for i in range(8):
        j = (i + 1) % 8
        p.poly("borracha", [(c[j][0], c[j][1], .10), (c[i][0], c[i][1], .10), (t[i][0], t[i][1], .52), (t[j][0], t[j][1], .52)])
    p.poly("borracha", [(x, y, .52) for x, y in t[::-1]])
    n = uni(vec(0, .42, .44))
    with p.em(mov(0, .37, .32), rot(X, -46)):
        p.torno("cromado", [(.30, 0), (.30, .04), (.27, .055), (0, .055)], (0, 0, 0), Z, 20)
        for k in range(10):
            a = math.radians(30 + 30 * k)
            p.torno("borracha", [(.042, .058), (.035, .06), (0, .06)], (.20 * math.cos(a), .20 * math.sin(a), 0), Z, 7)
        p.torno("papel_velho", [(.10, .055), (.10, .065), (0, .066)], (0, 0, 0), Z, 12)
    for s in (-1, 1):
        for y in (-.30, .02):
            p.caixa("borracha", s * .30 - .06, s * .30 + .06, y - .04, y + .04, .50, .70, .02, "z-")
    with p.como("Fone"):
        p.tubo("borracha", [(-.42, -.14, .74), (-.26, -.14, .80), (0, -.14, .82), (.26, -.14, .80), (.42, -.14, .74)], .07, 8)
        for s in (-1, 1):
            p.torno("borracha", [(.14, 0), (.17, .04), (.17, .10), (.10, .17), (0, .19)], (s * .48, -.14, .60), Z, 12)
            p.torno("borracha", [(0, 0), (.14, 0)], (s * .48, -.14, .60), Z, 12)
    t = np.linspace(0, 1, 60)
    p.tubo("borracha", [(.50 + .07 * math.cos(k * 50) + .06 * math.sin(k * 3), -.14 + .40 * k + .0, .10 + .48 * (1 - k) ** 2 + .05 * math.sin(k * 50)) for k in t], .018, 3, False)


@peca("poltrona", "poltrona_b")
def poltrona(p):
    """Bergère de couro capitonê, com moldura e pés de madeira."""
    dano, r = p.chave.endswith("_b"), p.r
    m, c = "mogno", "couro"
    for sx in (-1, 1):
        pe(p, m, sx * 1.35, 1.30, 0, .72, .85)
        p.tubo(m, [(sx * 1.25, -1.35, .75), (sx * 1.32, -1.55, 0)], .12, 7)
    p.caixa(m, -1.55, 1.55, -1.45, 1.50, .66, .92, .05, veio=X)
    p.macia(c, -1.22, 1.22, -.85, 1.55, .90, 1.70 if not dano else 1.55, .22, .10, 4, "z-", f=(lambda P: P - Z * .22 * math.exp(-(P[0] ** 2 + (P[1] - .4) ** 2) / .7) * (P[2] > 1.2)) if dano else None)
    # encosto capitonê: grade com afundados nos botões
    nx, nz = 17, 17
    botoes = [(x, z) for j, z in enumerate((2.1, 2.55, 3.0, 3.4)) for x in (np.arange(-.84, .85, .56) if j % 2 == 0 else np.arange(-1.12, 1.13, .56))]
    G = np.zeros((nx, nz, 3))
    for i in range(nx):
        for j in range(nz):
            u, v = 2 * i / (nx - 1) - 1, j / (nz - 1)
            x, z = u * 1.18, 1.55 + 2.15 * v + .10 * (1 - u * u) * v
            y = -.70 - .32 * v + .22 * (1 - abs(u) ** 4) * (1 - abs(2 * v - 1) ** 4)
            y -= sum(.13 * math.exp(-((x - bx) ** 2 + (z - bz) ** 2) / .018) for bx, bz in botoes)
            G[i, j] = (x, y, z)
    p.malha(c, G, None, True)
    for bx, bz in botoes:
        if not (dano and r.random() < .3):
            v = (bz - 1.55) / 2.15
            p.rebite(c, (bx, -.70 - .32 * v + .11 * (1 - abs(bx / 1.18) ** 4) * (1 - abs(2 * v - 1) ** 4) + .02, bz), .055)
    p.macia(c, -1.30, 1.30, -1.45, -.90, .90, 3.72, .20, .02, 2, "z-")
    p.perfil(m, [(1.32, -1.15, 1.6), (1.32, -1.20, 3.5), (1.05, -1.22, 3.78), (0, -1.22, 3.86), (-1.05, -1.22, 3.78), (-1.32, -1.20, 3.5), (-1.32, -1.15, 1.6)][::1], [(0, -.10), (.02, .12), (.09, .16), (.14, .08), (.14, -.08), (0, -.10)], Y)
    for s in (-1, 1):  # braços enrolados
        a, b = sorted((s * 1.15, s * 1.70))
        p.macia(c, a, b, -1.0, 1.35, .90, 2.05, .16, .03, 2, "z-")
        p.torno(c, [(0, -1.05), (.26, -1.02), (.31, -.9), (.31, 1.20), (.27, 1.34)], (s * 1.46, 0, 2.05), Y, 12)
        p.torno(m, [(.27, 1.34), (.30, 1.40), (.24, 1.45), (.10, 1.43), (0, 1.46)], (s * 1.46, 0, 2.05), Y, 12)
    if dano:
        p.macia("lona", -.55, .45, .1, .9, 1.42, 1.72, .14, .06, 2, "z-")


@peca("cadeira", "cadeira_b")
def cadeira(p):
    dano, m, r = p.chave.endswith("_b"), "mogno", p.r
    for s in (-1, 1):
        if not (dano and s > 0):
            p.torno(m, [(.06, 0), (.08, .06), (.06, .12), (.09, .5), (.11, 1.2), (.08, 1.34), (.12, 1.44), (.12, 1.75)], (s * .80, .78, 0), Z, 8, veio=True)
        else:
            p.torno(m, [(0, .95), (.07, 1.02), (.11, 1.2), (.08, 1.34), (.12, 1.44), (.12, 1.75)], (s * .80, .78, 0), Z, 8, veio=True)
        p.tubo(m, [(s * .76, -.92, 0), (s * .74, -.80, .9), (s * .74, -.76, 1.7), (s * .72, -.82, 2.7), (s * .70, -.94, 3.85)], .085, 7, raios=[.075, .09, .10, .085, .07])
        p.tubo(m, [(s * .78, .70, .62), (s * .75, -.80, .62)], .045, 6, False)
    p.tubo(m, [(-.77, -.05, .62), (.77, -.05, .62)], .045, 6, False)
    volta(p, m, [(-.82, -.86), (-.90, .88), (.90, .88), (.82, -.86)], 1.56, [(0, 0), (.24, 0)], True)
    p.poly(m, [(-.82, -.86, 1.80), (.82, -.86, 1.80), (.90, .88, 1.80), (-.90, .88, 1.80)], veio=X)  # tábua do assento: em volta da almofada se via o chão
    p.macia("couro", -.84, .84, -.80, .84, 1.78, 2.06, .12, .06, 3, "z-")
    p.chao("lona", -.84, .84, -.84, .86, 1.62, baixo=True)
    for z, h, e in ((3.55, .42, .26), (2.72, .20, .10)):  # travessas curvas do encosto
        n = 8
        for i in range(n):
            u0, u1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
            y = lambda u: -.84 - .10 * (z - 2.4) / 1.4 - .10 * (1 - u * u)
            alt = lambda u: z + h / 2 + e * .5 * (1 - u * u)
            for s_, d in ((1, .05), (-1, -.05)):
                P = [(u1 * .72, y(u1) + d, z - h / 2), (u0 * .72, y(u0) + d, z - h / 2), (u0 * .72, y(u0) + d, alt(u0)), (u1 * .72, y(u1) + d, alt(u1))]
                p.poly(m, P if s_ > 0 else P[::-1], veio=X)
            p.poly(m, [(u0 * .72, y(u0) - .05, alt(u0)), (u1 * .72, y(u1) - .05, alt(u1)), (u1 * .72, y(u1) + .05, alt(u1)), (u0 * .72, y(u0) + .05, alt(u0))], veio=X)
            p.poly(m, [(u0 * .72, y(u0) + .05, z - h / 2), (u1 * .72, y(u1) + .05, z - h / 2), (u1 * .72, y(u1) - .05, z - h / 2), (u0 * .72, y(u0) - .05, z - h / 2)], veio=X)
    for x in ((-.36, 0, .36) if not dano else (-.36, .36)):
        p.tubo(m, [(x, -.92, 2.80), (x, -1.0, 3.38)], .045, 6, False)
        p.tubo(m, [(x, -.86, 1.78), (x, -.92, 2.64)], .045, 6, False)


@peca("mesa_redonda")
def mesa_redonda(p):
    m = "mogno"
    p.torno(m, [(1.62, 2.78), (1.76, 2.80), (1.80, 2.86), (1.78, 2.93), (1.70, 2.97), (0, 2.97)], (0, 0, 0), Z, 28)
    p.chao(m, -1.1, 1.1, -1.1, 1.1, 2.79, baixo=True)
    p.torno(m, [(1.40, 2.50), (1.42, 2.78)], (0, 0, 0), Z, 28)
    p.torno(m, [(0, .62), (.24, .64), (.30, .76), (.20, .92), (.16, 1.1), (.26, 1.4), (.31, 1.7), (.22, 2.0), (.15, 2.2), (.22, 2.36), (.42, 2.52), (.50, 2.60)], (0, 0, 0), Z, 14, veio=True)
    for k in range(4):
        with p.em(rot(Z, 45 + 90 * k)):
            t = np.linspace(0, 1, 8)
            p.tubo(m, [(.15 + 1.32 * q, 0, .82 + .16 * math.sin(q * 3.1) - .72 * q ** 1.5) for q in t], .1, 7, raios=[.15, .15, .14, .12, .10, .09, .09, .11])
            p.torno(m, [(0, .0), (.14, .02), (.15, .10), (.08, .18)], (1.48, 0, 0), Z, 8)


def mala(p, L, P, A, z, giro, mat, ferr="latao", x=0, y=0):
    """Mala antiga deitada: L x P x A, cintas, cantoneiras e alça na frente (+y)."""
    with p.em(mov(x, y, z), rot(Z, giro)):
        p.macia(mat, -L / 2, L / 2, -P / 2, P / 2, 0, A, .13, .02, 3)
        for cx in (-L * .28, L * .28):  # cintas
            p.perfil("couro" if mat != "couro" else "borracha", [(cx, P / 2 + .015, 0), (cx, P / 2 + .015, A)], [(-.09, 0), (-.08, .02), (.08, .02), (.09, 0)], Y)
            p.caixa(ferr, cx - .11, cx + .11, P / 2 + .02, P / 2 + .06, A * .52, A * .72, .015, "y-")
        for sx in (-1, 1):  # cantoneiras de metal
            for sz in (0, 1):
                for sy in (-1, 1):
                    a, b, c = sorted((sx * (L / 2 + .02), sx * (L / 2 - .22))), sorted((sy * (P / 2 + .02), sy * (P / 2 - .22))), sorted(((A + .02) if sz else -.0, (A - .22) if sz else .22))
                    p.caixa(ferr, *a, *b, *c, .07)
        p.tubo("couro" if mat != "couro" else "borracha", [(-.34, P / 2, A * .55), (-.32, P / 2 + .16, A * .58), (.32, P / 2 + .16, A * .58), (.34, P / 2, A * .55)], .045, 6)
        for cx in (-L * .21, L * .21):
            p.caixa(ferr, cx - .10, cx + .10, P / 2, P / 2 + .05, A * .48, A * .64, .02, "y-")


@peca("malas")
def malas(p):
    mala(p, 2.9, 1.85, 1.30, 0, 3, "couro")
    mala(p, 2.35, 1.55, 1.05, 1.31, -13, "lona")


# ------------------------------------------------------------------------------------------------ parede: quadros, espelhos, mural
DOURADA = [(0, 0), (0, .10), (.05, .16), (.10, .13), (.14, .19), (.20, .24), (.27, .22), (.32, .14), (.36, .12), (.40, .06), (.42, .0)]


def moldura(p, mat, L, A, sec, cantos=True):
    h, k, w = L / 2, A / 2, sec[-1][0]
    p.perfil(mat, [(h - w, 0, -k + w), (h - w, 0, k - w), (-h + w, 0, k - w), (-h + w, 0, -k + w)], [(w - a, b) for a, b in sec[::-1]], Y, True)
    if cantos:
        for sx in (-1, 1):
            for sz in (-1, 1):
                with p.em(mov(sx * (h - w * .55), .16, sz * (k - w * .55))):
                    p.torno(mat, [(.24, -.02), (.22, .03), (.13, .08), (.06, .05), (0, .09)], (0, 0, 0), Y, 10)


@peca("quadro_a")
def quadro_a(p):
    moldura(p, "latao", 3, 4, DOURADA)
    tela(p, -1.09, 1.09, -1.59, 1.59, .05)


@peca("quadro_b")
def quadro_b(p):
    moldura(p, "mogno", 4.5, 3, DOURADA)
    tela(p, -1.84, 1.84, -1.09, 1.09, .05)


@peca("espelho", "espelho_b")
def espelho(p):
    dano, r = p.chave.endswith("_b"), p.r
    h, k, n = 1.5, 2.3, 28
    ov = [(1.12 * math.cos(a), 1.80 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]]
    p.perfil("latao", [(x, 0, z) for x, z in ov], [(-.06, 0), (-.06, .10), (.0, .16), (.07, .12), (.12, .18), (.20, .22), (.28, .16), (.32, .0)], Y, True)
    for z, s in ((1.98, 1), (-1.98, -1)):  # folhagem no alto e embaixo
        for a in (-62, -34, 0, 34, 62):
            with p.em(mov(0, .16, z), rot(Y, a + (180 if s < 0 else 0))):
                G = [[(w * .10 * math.sin(math.pi * min(1, t * 1.15 + .08)), .04 + .05 * math.sin(math.pi * t), .05 + .30 * t) for w in (1, 0, -1)] for t in np.linspace(0, 1, 5)]
                p.malha("latao", G, dupla=.012)
    with p.como("Tela"):
        uv = lambda x, z: (.5 - x / 2.3, .5 + z / 3.7)
        if dano:  # estilhaços: setores levemente fora do plano
            c, sect = (.25, .35), 13
            for i in range(sect):
                if i in (4, 9):
                    continue
                a, b = 2 * math.pi * i / sect, 2 * math.pi * (i + 1) / sect
                Q = [(1.14 * math.cos(q), 1.82 * math.sin(q)) for q in np.linspace(a, b, 4)]
                P = [(c[0], c[1])] + Q
                tx, tz = r.uniform(-.014, .014), r.uniform(-.014, .014)
                p.poly("tela", [(x, .05 + tx * (x - c[0]) + tz * (z - c[1]), z) for x, z in P[::-1]][::-1] if normal_pol(np.array([(x, 0, z) for x, z in P], float))[1] > 0 else [(x, .05 + tx * (x - c[0]) + tz * (z - c[1]), z) for x, z in P[::-1]],
                       None, [uv(x, z) for x, z in (P if normal_pol(np.array([(x, 0, z) for x, z in P], float))[1] > 0 else P[::-1])])
        else:
            P = [(1.10 * math.cos(a), 1.78 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]][::-1]
            p.poly("tela", [(x, .05, z) for x, z in P], None, [uv(x, z) for x, z in P])
    if dano:
        p.poly("madeira_velha", [(1.1 * math.cos(a), -.005, 1.78 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 21)[:-1]][::-1])


@peca("lencol_espelho")
def lencol_espelho(p):
    """Espelho coberto: o lençol cai em pregas e deixa ver só o pé da moldura."""
    moldura(p, "latao", 2.9, 4.4, DOURADA, False)
    p.placa("madeira_velha", -1.1, 1.1, -1.85, 1.85, .03)
    nu, nv, f = 26, 16, ruga(8, .03)
    G = np.zeros((nu, nv, 3))
    for i in range(nu):
        u = 2 * i / (nu - 1) - 1
        for j in range(nv):
            v = j / (nv - 1)
            x = u * (1.62 + .06 * math.sin(3 * v))
            z = 2.42 - .10 * u * u * (1 - v) + .05 * math.sin(6 * u) * (1 - v) ** 3 - v * (4.35 + .38 * math.sin(2.1 * u + .6))
            pre = .045 + .06 * v
            y = .30 - .10 * max(0, abs(u) - .85) / .15 + pre * math.sin(15 * u + 1.2 * math.sin(4 * v)) * min(1, v * 3) + f(x, z)
            y -= .26 * max(0, 1 - v * 12)
            G[i, j] = (x, min(max(y, .02), .50), z)
    p.malha("tecido_cama", G, None, True, dupla=.02)


@peca("mural_jornais")
def mural_jornais(p):
    """Mural de cortiça com recortes, fotos e barbante vermelho; tudo ilegível."""
    r = p.r
    p.perfil("madeira_velha", [(3.75, 0, -2.25), (3.75, 0, 2.25), (-3.75, 0, 2.25), (-3.75, 0, -2.25)], [(0, .0), (.0, .10), (.05, .14), (.20, .14), (.25, .10), (.25, 0)], Y, True)
    p.placa("lona", -3.76, 3.76, -2.26, 2.26, .05)
    pinos, ocup = [], []
    for k in range(60):
        L, A = r.uniform(.7, 1.6), r.uniform(.8, 1.5)
        x, z = r.uniform(-3.2, 3.2), r.uniform(-1.6, 1.6)
        if any(abs(x - a) < (L + b) * .36 and abs(z - c) < (A + d) * .36 for a, b, c, d in ocup) or len(ocup) > 16:
            continue
        ocup.append((x, L, z, A))
        y = .06 + .008 * (len(ocup) % 5)
        with p.em(mov(x, y, z), rot(Y, r.uniform(-13, 13))):
            cv = r.uniform(.03, .11)
            G = [[(L / 2 - L * i / 3, .004 + cv * (abs(i / 1.5 - 1) ** 3) * (1 if j == 0 else .3), -A / 2 + A * j / 2) for j in range(3)] for i in range(4)]
            p.malha("papel_velho", G, None, True, desl=p.acaso())
            if r.random() < .45:  # foto escura colada
                p.placa("borracha", -L * .30, L * .30, -A * .05, A * .36, .016)
            pinos.append((x, y + .03, z + A * .40))
            p.torno("mogno", [(.04, 0), (.05, .05), (0, .08)], (0, .01, A * .40), Y, 6)
    r.shuffle(pinos)
    for a, b in zip(pinos[:8], pinos[1:9]):
        a, b = vec(*a) + Y * .05, vec(*b) + Y * .05
        m = (a + b) / 2 - Z * .10
        with p.cor("#8A1A1A"):
            p.tubo("lona", [a, m, b], .014, 3, False)


@peca("brinquedos")
def brinquedos(p):
    """Cavalinho de balanço, blocos e uma boneca de pano caída."""
    r, m = p.r, "madeira_velha"
    with p.em(mov(-.45, .35, 0), rot(Z, 24)):
        for s in (-1, 1):
            t = np.linspace(-1, 1, 9)
            p.tubo(m, [(q * .85, s * .24, .05 + .16 * q * q) for q in t], .05, 5)
            for x in (-.34, .36):
                p.tubo("madeira_pintada", [(x, s * .20, .10), (x * .8, s * .12, .52)], .055, 6)
        p.torno("madeira_pintada", [(0, -.46), (.15, -.42), (.20, -.2), (.18, .1), (.20, .32), (.12, .44), (0, .47)], (0, 0, .62), X, 10)
        p.tubo("madeira_pintada", [(.34, 0, .66), (.46, 0, .88), (.50, 0, 1.02)], .11, 8, raios=[.14, .11, .09])
        p.tubo("madeira_pintada", [(.46, 0, 1.04), (.72, 0, .92)], .09, 8, raios=[.11, .06])
        for s in (-1, 1):
            p.tubo("madeira_pintada", [(.44, s * .05, 1.10), (.42, s * .06, 1.20)], .03, 4)
        p.tubo("lona", [(.36, 0, 1.06), (.28, 0, .92), (.24, 0, .78)], .05, 5)
        p.tubo("lona", [(-.44, 0, .66), (-.62, 0, .60), (-.66, 0, .36)], .05, 5)
        p.macia("couro", -.16, .18, -.17, .17, .76, .86, .04, .01, 1)
    for x, y, z, g, c in ((.75, -.75, 0, 12, "#8E3B33"), (1.10, -.62, 0, -20, "#4E6B7A"), (.92, -.70, .32, 38, "#B08A3C"), (.25, -1.05, 0, 55, "#5E7A5A")):
        with p.em(mov(x, y, z), rot(Z, g)), p.cor(c):
            p.caixa("madeira_pintada", -.16, .16, -.16, .16, 0, .32, .025)
    with p.em(mov(.70, .55, .12), rot(Z, -35), rot(X, 78)):  # boneca
        p.torno("lona", [(0, 0), (.17, .04), (.20, .20), (.12, .46), (.05, .52)], (0, 0, 0), Z, 8)
        p.torno("lona", [(.04, .50), (.15, .58), (.18, .72), (.13, .88), (0, .94)], (0, 0, 0), Z, 10)
        for s in (-1, 1):
            p.tubo("lona", [(s * .11, 0, .42), (s * .28, .03, .30), (s * .34, .08, .12)], .045, 5)
            p.tubo("lona", [(s * .08, 0, .04), (s * .12, .05, -.22), (s * .14, .02, -.42)], .055, 5)
            p.torno("borracha", [(.035, 0), (.02, .02), (0, .022)], (s * .06, .165, .74), Y, 6)


@peca("maquina_escrever")
def maquina_escrever(p):
    f = "ferro"
    c = [(-.82, -.62), (-.82, .20), (-.74, .72), (.74, .72), (.82, .20), (.82, -.62)]
    prisma(p, f, c, .03, .20)
    p.macia(f, -.78, .78, -.66, .06, .18, .62, .10, .01, 2, "z-")
    p.poly(f, [(.70, .66, .21), (.70, .06, .50), (-.70, .06, .50), (-.70, .66, .21)])
    for j in range(4):
        for i in range(10):
            x, y, z = -.62 + i * .135 + .03 * (j % 2), .60 - j * .135, .25 + j * .065
            p.torno("borracha", [(.048, 0), (.05, .03), (0, .035)], (x, y, z + .05), Z, 6)
            p.tubo(f, [(x, y, z - .05), (x, y, z + .05)], .012, 3, False)
    p.torno("borracha", [(0, -.80), (.10, -.80), (.10, .80), (0, .80)], (0, -.34, .74), X, 12)
    for s in (-1, 1):
        p.torno("cromado", [(.05, 0), (.05, .06), (.11, .07), (.11, .14), (0, .15)], (s * .80, -.34, .74), X * s, 10)
    p.tubo("cromado", [(.80, -.30, .76), (.88, -.10, .84), (.86, .08, .86)], .02, 4)
    G = [[(.52 - 1.04 * i, -.46 + .10 * math.cos(a) - (.25 * max(0, k - 5) / 6) * .5, .74 + (.12 * math.sin(a) if k < 5 else .12 + .045 * (k - 4))) for k, a in enumerate(np.linspace(-1.5, 1.8, 11))] for i in range(2)]
    p.malha("papel_velho", G, None, True, dupla=.008)


@peca("planta_morta")
def planta_morta(p):
    """Palmeira seca em vaso de barro: hastes arqueadas e folhas caídas."""
    r = p.r
    with p.cor("#8A5A44"):
        p.torno("reboco", [(.55, 0), (.62, .05), (.80, .80), (.86, 1.15), (.96, 1.18), (.98, 1.38), (.90, 1.42), (.84, 1.38), (.82, 1.24)], (0, 0, 0), Z, 16)
    p.torno("concreto", [(.83, 1.24), (.4, 1.30), (0, 1.32)], (0, 0, 0), Z, 12)
    for k in range(9):
        a, L, q = 2 * math.pi * k / 9 + r.uniform(-.25, .25), r.uniform(1.0, 1.25), r.uniform(2.2, 3.5)
        c, s = math.cos(a), math.sin(a)
        t = np.linspace(0, 1, 8)
        H = [vec(L * u ** 1.5 * c, L * u ** 1.5 * s, 1.28 + q * math.sin(min(u * 1.9, 2.55)) * .95 / math.sin(1.571)) for u in t]
        p.tubo("madeira_velha", H, .035, 4, False, raios=[.05 - .035 * u for u in t])
        lado = vec(-s, c, 0)
        for i in range(2, 8):  # folíolos secos
            for z in (-1, 1):
                b, comp = H[i], r.uniform(.35, .62) * (1 - .06 * i)
                d = uni(lado * z * .75 + vec(c, s, 0) * .25 - Z * r.uniform(.5, 1.3))
                n = uni(np.cross(d, vec(c, s, .2)))
                w = np.cross(n, d) * .06
                P = [b, b + d * comp * .5 + w, b + d * comp, b + d * comp * .5 - w]
                for q_ in (P, P[::-1]):
                    p.poly("madeira_velha", q_, None, [(0, 0), (.1, .1), (0, .2), (-.1, .1)][::1 if q_ is P else -1])
    for k in range(6):
        a, d = r.uniform(0, 6.28), r.uniform(.3, .75)
        with p.em(mov(d * math.cos(a), d * math.sin(a), 1.33), rot(Z, math.degrees(a)), rot(Y, r.uniform(-10, 10))):
            p.poly("madeira_velha", [(-.2, 0, 0), (0, -.05, .02), (.22, 0, .01), (0, .05, .02)])
