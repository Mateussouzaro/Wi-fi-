"""kit_cozinha.py — cozinha do restaurante: fogão, coifa, bancadas de inox, geladeira que esconde, louça e monta-carga. Story: FACELESS-KIT-2"""
import math

import numpy as np

from kit_base import *
from kit_restaurante import cloche, prato
from kit_util import *

FULIGEM = "#6E6A66"
ESMALTE = "#C9CBBB"  # esmalte creme das geladeiras antigas


def pezinho(p, x, y, alt, r=.12):
    p.torno("inox", [(r * 1.3, 0), (r * 1.3, .05), (r * .7, .12), (r, .17), (r, alt)], (x, y, 0), Z, 8)


def chapa_furada(p, mat, x0, x1, y0, y1, z, furos, veio=None):
    """Tampo horizontal com vãos retangulares [(x0, x1, y0, y1)]."""
    with p.em(rot(X, 90)):
        p.placa(mat, x0, x1, -y1, -y0, z, [(a, b, -d, -c) for a, b, c, d in furos], veio=veio)


def panela(p, x, y, z, R, h, tampa=True, cabo=2, mat="inox", seg=14, giro=0):
    with p.em(mov(x, y, z), rot(Z, giro)):
        P = [(R * .92, 0), (R, .05), (R, h - .04), (R * 1.05, h)]
        P += [(R * 1.02, h + .03), (R * .88, h + .07), (R * .40, h + .16), (R * .10, h + .18), (R * .08, h + .26), (R * .15, h + .33), (0, h + .35)] if tampa else [(R * .97, h), (R * .93, .09), (0, .07)]
        p.torno(mat, P, (0, 0, 0), Z, seg)
        if cabo == 2:
            for s in (-1, 1):
                p.tubo(mat, [(s * R, -.15, h * .76), (s * (R + .15), -.15, h * .80), (s * (R + .15), .15, h * .80), (s * R, .15, h * .76)], .034, 5, False)
        elif cabo == 1:
            p.caixa("ferro", R * .98, R + 1.15, -.055, .055, h * .74, h * .74 + .07, .02)


def boca(p, x, y, z, r=.30):
    """Queimador com a grelha de quatro dedos."""
    p.torno("ferro", [(r, 0), (r, .07), (r * .75, .10), (r * .72, .06), (0, .06)], (x, y, z), Z, 10)
    for k in range(4):
        with p.em(mov(x, y, z), rot(Z, 45 + 90 * k)):
            p.caixa("ferro", r * .55, 1.02, -.035, .035, .06, .17, .015, "z- x-")


@peca("fogao_industrial")
def fogao_industrial(p):
    """Fogão de ferro e inox com dois fornos, seis bocas, chapa e espaldar com prateleira."""
    m = "inox"
    for x in (-3.7, 3.7):
        for y in (-1.45, 1.45):
            pezinho(p, x, y, .6, .13)
    fornos = [(-3.74, -.14), (.14, 3.74)]
    p.placa(m, -4, 4, .55, 3.3, 1.70, [(a, b, .80, 2.55) for a, b in fornos], veio=X)
    with p.em(rot(Z, 180)):
        p.placa(m, -4, 4, .55, 3.3, 1.78, veio=X)
    for x, n in ((-4, -X), (4, X)):
        vira(p, m, [(x, -1.78, .55), (x, 1.70, .55), (x, 1.70, 3.3), (x, -1.78, 3.3)], n)
    vira(p, "ferro", [(-4, -1.78, .55), (4, -1.78, .55), (4, 1.70, .55), (-4, 1.70, .55)], -Z)
    for a, b in fornos:
        p.caixa(m, a + .03, b - .03, 1.55, 1.82, .83, 2.52, .05, "y-", veio=X)
        p.perfil("ferro", [(b - .75, 1.82, 1.12), (b - .75, 1.82, 1.98), (a + .75, 1.82, 1.98), (a + .75, 1.82, 1.12)], [(-.02, 0), (-.02, .05), (.10, .05), (.13, 0)], Y, fechado=True)
        with p.cor(FULIGEM):
            p.placa("vidro_sujo", a + .74, b - .74, 1.11, 1.99, 1.83)
        cano(p, "cromado", [(a + .30, 1.80, 2.28), (a + .30, 2.02, 2.28), (b - .30, 2.02, 2.28), (b - .30, 1.80, 2.28)], .055, 7, .12, 2)
    p.caixa("ferro", -3.94, 3.94, 1.70, 1.80, 2.64, 3.24, .03, "y-")
    for i in range(8):
        c = (-3.45 + .985 * i, 1.80, 2.94)
        p.torno("cromado", [(.21, 0), (.21, .03), (.15, .04)], c, Y, 12)
        p.torno("borracha", [(.15, .03), (.14, .19), (.11, .22), (0, .22)], c, Y, 10)
        with p.em(mov(*c), rot(Y, (i * 47) % 90 - 40)):
            p.caixa("porcelana", -.015, .015, .22, .232, .02, .13, 0, "y-")
    cano(p, "latao", [(-3.9, 1.74, 3.36), (-3.9, 1.96, 3.36), (3.9, 1.96, 3.36), (3.9, 1.74, 3.36)], .05, 7, .12, 2)
    p.caixa("ferro", -4.05, 4.05, -1.80, 1.80, 3.30, 3.42, .03)
    for x in (-3.05, -1.15, .75):
        for y in (-.70, .92):
            boca(p, x, y, 3.42)
    p.caixa("ferro", 1.95, 3.92, -1.50, 1.62, 3.42, 3.50, .04, "z-")
    p.caixa(m, -4.05, 4.05, -1.80, -1.66, 3.42, 5.0, .03, "z-", veio=X)
    p.caixa(m, -4.05, 4.05, -1.66, -.82, 4.86, 4.94, .02, "y-", veio=X)
    for x in (-3.6, 0, 3.6):
        vira(p, m, [(x, -1.66, 4.30), (x, -.95, 4.86), (x, -1.66, 4.86)], X)
        vira(p, m, [(x - .02, -1.66, 4.30), (x - .02, -.95, 4.86), (x - .02, -1.66, 4.86)], -X)
    panela(p, -3.05, .92, 3.59, .80, 1.05, True, 2, giro=20)
    panela(p, .75, -.70, 3.59, .62, .55, False, 1, "ferro", giro=60)
    panela(p, -1.15, -.70, 3.59, .55, .75, True, 2, "cromado", 12, giro=-35)


@peca("coifa")
def coifa(p):
    """Coifa de chapa presa no teto, encardida por dentro, com as grades dos filtros e a calha da gordura."""
    m, A, B = "inox", (4.5, 2.3), (2.2, 1.0)
    zb, zm, zt = -3.4, -2.85, -1.05
    def anel(a, b, z0, z1, mat, dentro):
        C = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for k in range(4):
            u, v = C[k], C[(k + 1) % 4]
            q = [(u[0] * a[0], u[1] * a[1], z0), (v[0] * a[0], v[1] * a[1], z0), (v[0] * b[0], v[1] * b[1], z1), (u[0] * b[0], u[1] * b[1], z1)]
            n = vec((u[0] + v[0]) / 2, (u[1] + v[1]) / 2, 0)
            vira(p, mat, q, -n if dentro else n, veio=X if k % 2 == 0 else Y)
    anel(A, A, zb, zm, m, False)
    anel(A, B, zm, zt, m, False)
    anel(B, B, zt, 0, m, False)
    f = .05
    with p.cor(FULIGEM):
        anel((A[0] - f, A[1] - f), (A[0] - f, A[1] - f), zb, zm, m, True)
        anel((A[0] - f, A[1] - f), (B[0], B[1]), zm, zt, m, True)
        p.chao("ferro", -B[0], B[0], -B[1], B[1], zt + .02, baixo=True)
    trilho_ret(p, "cromado", -A[0], A[0], -A[1], A[1], zb, .06, 6, .14)
    for k in range(4):  # filtros inclinados
        with p.em(mov(-3.24 + 2.16 * k, 0, zm + .12), rot(X, 14)):
            with p.cor(FULIGEM):
                p.caixa("inox", -1.02, 1.02, -1.75, 1.75, 0, .10, .02, "z+")
            for i in range(7):
                y = -1.5 + .5 * i
                vira(p, "ferro", [(-.92, y, -.012), (.92, y, -.012), (.92, y + .30, -.012), (-.92, y + .30, -.012)], -Z)
    for x in np.arange(-4, 4.1, 1.0):
        for y, s in ((A[1], 1), (-A[1], -1)):
            p.rebite("cromado", (x, y, zm - .10), .05, Y * s, 5)
    for x in (-4.3, 4.3):  # tirantes do teto
        for y in (-2.0, 2.0):
            p.tubo("ferro", [(x, y, zm), (x, y, 0)], .035, 5, False)


@peca("bancada_inox")
def bancada_inox(p):
    """Bancada de preparo com prateleira embaixo, tábua gasta, bacia, rolo e panos."""
    m = "inox"
    for x in (-3.7, 3.7):
        for y in (-1.2, 1.2):
            pezinho(p, x, y, 3.14, .11)
    p.caixa(m, -4, 4, -1.5, 1.5, 3.14, 3.34, .05, veio=X)
    p.caixa(m, -4, 4, -1.5, -1.42, 3.34, 3.90, .03, "z-", veio=X)
    p.caixa(m, -3.8, 3.8, -1.3, 1.3, .86, .94, .02, veio=X)
    for y in (-1.2, 1.2):
        p.tubo(m, [(-3.7, y, 2.7), (3.7, y, 2.7)], .05, 6, False)
    with p.em(mov(-2.1, .10, 3.34), rot(Z, 7)):
        p.caixa("madeira_velha", -1.05, 1.05, -.72, .72, 0, .14, .04, "z-", veio=X)
        p.tubo("mogno", [(-.70, .18, .32), (.70, .30, .32)], .17, 9)
        for s in (-1, 1):
            p.tubo("mogno", [(s * .70, .24 + s * .06, .32), (s * 1.02, .24 + s * .09, .32)], .07, 6)
    p.torno("inox", [(.40, 0), (.46, .02), (.72, .30), (.86, .62), (.90, .64), (.84, .60), (.66, .28), (.38, .06), (0, .05)], (.55, -.15, 3.34), Z, 18)
    for i, (dx, g) in enumerate(((0, 6), (.04, -4), (-.05, 11))):
        with p.em(mov(2.75 + dx, .15, 3.34 + .13 * i), rot(Z, g)):
            p.macia("linho", -.62, .62, -.42, .42, 0, .14, .05, .01, 1, "z-")
    panela(p, -2.7, -.1, .94, .85, .95, True, 2, "inox", 14, 15)
    panela(p, -.7, .1, .94, .70, .70, False, 2, "cromado", 14, 70)
    panela(p, -.7, .1, 1.28, .58, .62, False, 2, "inox", 12, 20)
    caixote(p, .75, 3.35, -.95, .95, .94, 2.2, 3, False)


@peca("pia_industrial")
def pia_industrial(p):
    """Pia de duas cubas fundas com torneira de mola, escorredor e sifões aparentes."""
    m = "inox"
    for x in (-3.7, 3.7):
        for y in (-1.2, 1.2):
            pezinho(p, x, y, 3.2, .11)
    cubas = [(-3.55, -1.35, -1.0, 1.05), (-1.05, 1.15, -1.0, 1.05)]
    chapa_furada(p, m, -4, 4, -1.5, 1.5, 3.36, cubas, X)
    for y, s in ((1.5, 1), (-1.5, -1)):
        vira(p, m, [(-4, y, 2.95), (4, y, 2.95), (4, y, 3.36), (-4, y, 3.36)], Y * s, veio=X)
    for x, s in ((-4, -1), (4, 1)):
        vira(p, m, [(x, -1.5, 2.95), (x, 1.5, 2.95), (x, 1.5, 3.36), (x, -1.5, 3.36)], X * s)
    p.tubo("cromado", [(-4, 1.5, 3.33), (4, 1.5, 3.33)], .06, 6)
    p.caixa(m, -4, 4, -1.5, -1.38, 3.36, 4.7, .03, "z-", veio=X)
    for a, b, c, d in cubas:
        with p.cor("#A9A49A"):
            oco(p, m, a, b, c, d, 1.95, 3.36, "z+")
        e = .03
        for q, n in (([(a - e, d + e), (b + e, d + e)], Y), ([(b + e, c - e), (a - e, c - e)], -Y), ([(b + e, d + e), (b + e, c - e)], X), ([(a - e, c - e), (a - e, d + e)], -X)):
            vira(p, m, [(*q[0], 1.92), (*q[1], 1.92), (*q[1], 3.3), (*q[0], 3.3)], n)
        vira(p, m, [(a, c, 1.92), (b, c, 1.92), (b, d, 1.92), (a, d, 1.92)], -Z)
        x = (a + b) / 2
        p.torno("ferro", [(.20, 0), (.17, .03), (0, .015)], (x, 0, 1.95), Z, 10)
        cano(p, "plastico_bege", [(x, 0, 1.92), (x, 0, 1.15), (x, -1.0, .95), (x, -1.38, .95)], .10, 8)
    for i in range(9):  # sulcos do escorredor
        x = 1.55 + .26 * i
        p.caixa(m, x, x + .10, -.95, 1.15, 3.36, 3.39, .012, "z-")
    for x in (-3.0, -2.0):
        p.torno("cromado", [(.13, 0), (.13, .05), (.07, .09), (.07, .22)], (x, -1.38, 3.95), Y, 9)
        volante(p, "cromado", vec(x, -1.12, 3.95), Y, .15, 4, 8)
    base = vec(-1.2, -1.15, 3.36)
    p.torno("cromado", [(.18, 0), (.18, .05), (.09, .10), (.09, .5)], base, Z, 10)
    p.tubo("cromado", [base + Z * .45, base + Z * 2.0, base + vec(.12, .25, 2.42), base + vec(.28, .75, 2.36), base + vec(.34, .98, 1.85), base + vec(.34, 1.0, 1.35)], .075, 8)
    for k in range(9):  # mola
        z = .75 + .14 * k
        p.torno("cromado", [(.085, -.02), (.125, 0), (.085, .02)], base + Z * z, Z, 8)
    p.torno("borracha", [(.10, 0), (.16, -.10), (.16, -.26), (0, -.28)][::-1], base + vec(.34, 1.0, 1.35), Z, 9)
    for i in range(5):  # pratos no escorredor
        with p.em(mov(1.75 + .30 * i, -.55, 3.98), rot(Y, 82), rot(Z, 8 * i)):
            prato(p, 0, 0, 0, .56, 12)


@peca("panelas_teto")
def panelas_teto(p):
    """Varal de panelas sobre a bancada: balança quando alguém passa. Preso no teto."""
    z = -1.25
    trilho_ret(p, "ferro", -3.8, 3.8, -.9, .9, z, .06, 7, .16)
    p.tubo("ferro", [(-3.8, 0, z), (3.8, 0, z)], .05, 6, False)
    for x in (-3.4, 3.4):
        for y in (-.9, .9):
            p.tubo("ferro", [(x, y, z), (x * .97, y * .6, 0), (x * .97, y * .6, .48)], .028, 5, False)  # entre as vigas o forro fica 0,5 acima
            p.torno("ferro", [(.14, -.04), (.14, 0)][::-1], (x * .97, y * .6, 0), Z, 8)
    itens = ((-3.2, -.9, .62, "ferro", 12), (-2.2, .9, .50, "inox", -20), (-1.3, -.9, .72, "cromado", 30), (-.35, .9, .56, "ferro", 8), (.55, -.9, .48, "inox", -35),
             (1.5, .9, .68, "cromado", 15), (2.4, -.9, .54, "ferro", -10), (3.2, .9, .46, "inox", 25))
    for x, y, R, mat, g in itens:
        with p.em(mov(x, y, z), rot(Z, g), rot(X, 6 * math.sin(x * 5))):
            p.tubo("ferro", [(0, 0, .10), (.05, 0, .06), (.05, 0, -.10), (0, 0, -.16), (-.05, 0, -.12)], .018, 4, False)  # gancho
            p.caixa(mat, -.055, .055, -.02, .02, -1.02, -.12, .01)
            with p.em(mov(0, 0, -1.0 - R), rot(X, -90)):
                p.torno(mat, [(0, 0), (R * .86, 0), (R * .90, .03), (R, .30), (R * .97, .30), (R * .85, .05), (0, .04)], (0, -.0, -.06), Z, 14)
    for x, g in ((-2.75, 10), (0, -15), (2.0, 5)):  # conchas e escumadeira
        with p.em(mov(x, 0, z), rot(Y, g * .5)):
            p.tubo("cromado", [(0, 0, .07), (0, .05, .02), (0, 0, -.05), (0, 0, -1.5)], .025, 5, False)
            p.torno("cromado", [(.22, 0), (.17, -.12), (0, -.17)][::-1], (0, .14, -1.5), Z, 10)
            p.torno("cromado", [(0, -.15), (.15, -.11), (.20, 0)], (0, .14, -1.5), Z, 10)


@peca("geladeira_industrial")
def geladeira_industrial(p):
    """Geladeira de hotel desligada, oca: esconderijo. Porta única (dobradiça em x +2,3) com fresta de 0,25 do lado do trinco."""
    m = "metal_pintado"
    with p.como("Corpo"), p.cor(ESMALTE):
        p.placa(m, -2.5, 2.5, .40, 8.6, 1.40, [(-2.22, 2.22, .62, 7.55)])
        p.caixa(m, -2.5, 2.5, -1.70, 1.40, .40, 8.6, .10, "y+")
        p.placa(m, -2.3, 2.3, 7.72, 8.45, 1.44)
    with p.como("Corpo"):
        with p.cor("#8E958C"):
            oco(p, "metal_pintado", -2.22, 2.22, -1.52, 1.40, .62, 7.55)
        for z in (2.2, 5.9):  # trilhos das grades retiradas
            for s in (-1, 1):
                p.caixa("cromado", *sorted((s * 2.22, s * 2.14)), -1.3, 1.1, z, z + .06, .01)
        for i in range(3):  # grades tortas largadas no fundo
            with p.em(mov(-.2, -1.36 + .10 * i, .66), rot(Y, 2 * i - 2)):
                p.tubo("cromado", [(-1.7, 0, .1), (1.7, 0, .1), (1.7, 0, 2.2), (-1.7, 0, 2.2)], .03, 5, fechado=True)
                for k in range(6):
                    p.tubo("cromado", [(-1.42 + .57 * k, 0, .1), (-1.42 + .57 * k, 0, 2.2)], .018, 4, False)
        for sx in (-1, 1):
            for sy in (-1, 1):
                p.torno("cromado", [(.22, 0), (.22, .05), (.13, .10), (.13, .42)], (sx * 2.15, sy * 1.25 - .1, 0), Z, 8)
        p.placa("ferro", -1.0, 1.0, 7.86, 8.30, 1.455)  # grade do motor
        for i in range(5):
            p.caixa("cromado", -.95, .95, 1.455, 1.48, 7.90 + .08 * i, 7.93 + .08 * i, .008, "y-")
    with p.como("Porta"):
        x0, x1 = -1.97, 2.28
        with p.cor(ESMALTE):
            p.caixa(m, x0, x1, 1.44, 1.72, .60, 7.58, .10, veio=Z)
        with p.cor("#8E958C"):
            with p.em(rot(Z, 180)):
                p.quadro(m, [-x1 + .15, -x0 - .15], [.78, 7.40], -1.435, .20, .20, [(0, 0), (.05, .04), (.12, .05), (.20, 0)])
        p.tubo("borracha", [(x0 + .10, 1.42, .72), (x1 - .10, 1.42, .72), (x1 - .10, 1.42, 7.46), (x0 + .10, 1.42, 7.46)], .045, 5, fechado=True)
        p.caixa("cromado", x0 + .12, x0 + .42, 1.72, 1.80, 3.7, 5.0, .03, "y-")
        p.tubo("cromado", [(x0 + .27, 1.78, 4.80), (x0 + .27, 2.0, 4.72), (x0 + .30, 2.02, 3.95), (x0 + .27, 1.78, 3.85)], .07, 7)
        p.placa("latao", .1, 1.5, 6.55, 6.95, 1.735)  # chapa do fabricante, lisa
        for z in (1.3, 4.1, 6.9):
            p.torno("cromado", [(0, -.36), (.10, -.36), (.10, .36), (0, .36)], (2.36, 1.60, z), Z, 9)
            p.caixa("cromado", 1.55, 2.32, 1.72, 1.76, z - .16, z + .16, .015, "y-")


def pilha(p, x, y, z, R, n, seg=10, passo=.12, mat="porcelana"):
    """Pilha de pratos numa casca só."""
    P = []
    for i in range(n):
        P += [(R * .72, passo * i), (R, passo * i + passo * .8)]
    P += [(R * .985, passo * n), (R * .66, passo * n - passo * .55), (0, passo * n - passo * .6)]
    p.torno(mat, P, (x, y, z), Z, seg)


@peca("prateleira_louca")
def prateleira_louca(p):
    """Estante de aço com a louça do hotel: pilhas de pratos, xícaras emborcadas, sopeiras e copos."""
    r = p.r
    for x in (-2.85, 2.85):
        for y in (-.75, .75):
            p.caixa("inox", x - .06, x + .06, y - .06, y + .06, 0, 7.4, .015, "z-", veio=Z)
    niveis = (.55, 2.2, 3.85, 5.5, 7.1)
    for z in niveis:
        p.caixa("inox", -2.95, 2.95, -.85, .85, z, z + .07, .015, veio=X)
        p.tubo("inox", [(-2.85, -.75, z + .55), (2.85, -.75, z + .55)], .025, 4, False)
    z = niveis[0] + .07
    for x in (-2.1, -.3):
        p.torno("porcelana", [(.42, 0), (.46, .06), (.40, .12), (.70, .40), (.76, .72), (.80, .74), (.62, .92), (.20, 1.02), (.07, 1.06), (.13, 1.18), (0, 1.22)], (x, 0, z), Z, 9)
    pilha(p, 1.7, 0, z, .72, 5, 12, .15)
    z = niveis[1] + .07
    for x, n in ((-2.2, 6), (-1.0, 8), (.2, 4), (1.4, 7)):
        pilha(p, x, r.uniform(-.08, .08), z, .55, n)
    z = niveis[2] + .07
    for i in range(6):
        for y in (-.35, .28):
            if (i, y) != (3, .28):
                p.torno("porcelana", [(.24, 0), (.22, .10), (.13, .30), (.10, .32), (0, .32)], (-2.4 + .62 * i, y, z), Z, 7)
    pilha(p, 1.75, 0, z, .62, 4, 12, .16)
    z = niveis[3] + .07
    for i in range(8):
        for y in (-.38, .20):
            p.torno("vidro_sujo", [(.17, 0), (.20, .55), (.17, .55), (0, .04)], (-2.5 + .50 * i, y, z), Z, 6)
    with p.em(mov(2.0, 0, z), rot(Z, 30)):
        cloche(p, 0, 0, 0, .58, 12)


@peca("monta_carga")
def monta_carga(p):
    """Elevador de pratos: caixa de alvenaria encostada na parede, porta-guilhotina meio aberta e a bandeja parada no escuro."""
    m = "metal_pintado"
    with p.cor("#8C9A92"):
        p.placa("reboco", -2.3, 2.3, 0, 8.4, 1.45, [(-1.65, 1.65, 2.7, 6.3)])
        for x, n in ((-2.3, -X), (2.3, X)):
            vira(p, "reboco", [(x, -1.6, 0), (x, 1.45, 0), (x, 1.45, 8.4), (x, -1.6, 8.4)], n)
        vira(p, "reboco", [(-2.3, -1.6, 8.4), (2.3, -1.6, 8.4), (2.3, 1.45, 8.4), (-2.3, 1.45, 8.4)], Z)
    with p.cor("#5B5A56"):
        oco(p, "bloco_pintado", -1.65, 1.65, -1.55, 1.45, 1.4, 7.6)
    p.perfil("inox", [(1.65, 1.45, 2.7), (1.65, 1.45, 6.3), (-1.65, 1.45, 6.3), (-1.65, 1.45, 2.7)], [(-.02, -.30), (-.02, .06), (.05, .10), (.30, .10), (.34, 0)], Y, fechado=True)
    p.caixa("inox", -1.95, 1.95, 1.45, 1.95, 2.52, 2.66, .03, "y-")
    with p.como("Folha"):  # sobe 3,4 (hoje parada a 1,5 do peitoril)
        with p.cor("#7F8C86"):
            p.caixa(m, -1.63, 1.63, 1.18, 1.30, 4.20, 6.45, .03, veio=X)
            for i in range(3):
                p.caixa(m, -1.45, 1.45, 1.30, 1.34, 4.52 + .62 * i, 4.98 + .62 * i, .03, "y-")
        p.tubo("cromado", [(-.45, 1.30, 4.34), (-.45, 1.50, 4.34), (.45, 1.50, 4.34), (.45, 1.30, 4.34)], .04, 6, False)
    p.caixa("inox", -1.55, 1.55, -1.45, 1.05, 2.72, 2.82, .02)  # plataforma
    for x in (-1.5, 1.5):
        for y in (-1.4, 1.0):
            p.tubo("ferro", [(x, y, 2.8), (x, y, 7.55)], .04, 5, False)
    for x in (-.12, .12):
        p.tubo("ferro", [(x, -.2, 5.2), (x, -.2, 7.55)], .025, 4, False)
    p.caixa("inox", -1.55, 1.55, -1.45, 1.05, 5.12, 5.2, .02)
    prato(p, -.35, .05, 2.82, .92, 16, "cromado")
    cloche(p, -.35, .05, 2.86, .66, 14)
    p.caixa("ferro", 1.98, 2.22, 1.45, 1.53, 3.9, 5.1, .02, "y-")  # botoeira
    for i, z in enumerate((4.25, 4.75)):
        p.torno("cromado", [(.10, 0), (.10, .03), (.07, .04)], (2.10, 1.53, z), Y, 10)
        p.torno("borracha", [(.065, .03), (.06, .08), (0, .09)], (2.10, 1.53, z), Y, 8)
    with p.como("LuzEstado"):
        p.torno("luz", [(.05, 0), (.045, .04), (0, .06)], (2.10, 1.53, 5.0), Y, 8)
    p.placa("latao", -.9, .9, 6.85, 7.25, 1.47)  # chapa lisa: o texto é do código
