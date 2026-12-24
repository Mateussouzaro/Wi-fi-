"""kit_luzes.py — arandela, lustre, luminárias e placas. Tudo que acende é parte Luz*. Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *


@peca("arandela", "arandela_b")
def arandela(p):
    dano = p.chave.endswith("_b")
    with p.em(rot(Y, 9) if dano else mov(0, 0, 0)):
        with p.em(mov(0, 0, -.25), esc(.62, 1, 1)):  # espelho oval
            p.torno("latao", [(.72, 0), (.72, .05), (.62, .11), (.52, .09), (.46, .13), (.30, .16), (0, .17)], (0, 0, 0), Y, 20)
        for z in (.33, -.83):
            p.rebite("latao", (0, .10, z), .06)
        p.torno("latao", [(.05, .47), (.11, .52), (.15, .62), (.08, .70), (.12, .78), (0, .86)], (0, .10, 0), Z, 10)  # pinha do alto
        t = np.linspace(0, 1, 14)
        arm = [(0, .15 + .72 * k + .06 * math.sin(k * math.pi), -.42 - .42 * math.sin(k * math.pi * 1.02) + .30 * k ** 2) for k in t]
        p.tubo("latao", arm, .06, 8, raios=[.08 - .025 * k for k in t])
        v = [(0, .15 + .34 * (1 - math.cos(a)) * .5 + .12, -.72 + .16 * math.sin(a)) for a in np.linspace(-1.2, 4.4, 12)]
        p.tubo("latao", v, .03, 6, raios=list(np.linspace(.04, .015, 12)))  # voluta
        c = (0, .87, -.14)
        p.torno("latao", [(0, -.24), (.05, -.20), (.09, -.13), (.05, -.06), (.17, .0), (.24, .07), (.25, .12), (.21, .12)], c, Z, 14)
        if dano:  # cúpula quebrada: só a metade de trás
            with p.como("LuzCupula"):
                p.torno("luz", [(.18, .10), (.30, .18), (.40, .38), (.44, .62), (.46, .74)], c, Z, 9, -20, 190)
                p.torno("luz", [(.44, .74), (.42, .62), (.38, .38), (.28, .18), (.16, .10)], c, Z, 9, -20, 190)
        else:
            with p.como("LuzCupula"):
                p.torno("luz", [(.18, .10), (.30, .17), (.40, .36), (.44, .62), (.43, .84), (.50, 1.02), (.56, 1.10), (.53, 1.10), (.40, .84), (.41, .62), (.37, .37), (.27, .19), (0, .16)], c, Z, 20, ondas=(10, .05))
    if dano:
        p.tubo("borracha", [(.1, .1, .5), (.2, .25, .62), (.24, .4, .5), (.22, .5, .25)], .02, 4)


@peca("lustre")
def lustre(p):
    """Aro de latão com 12 velas, corrente e pingentes: cabe em 12 x 9 x 12, preso no alto."""
    from kit_portas import elos
    m = "latao"
    p.torno(m, [(0, -.62), (.14, -.60), (.20, -.45), (.45, -.30), (.70, -.14), (.72, 0)], (0, 0, 0), Z, 16)
    elos(p, m, [(0, 0, -.6), (0, 0, -3.4)], .30, .045, .12)
    p.torno(m, [(0, -8.85), (.10, -8.80), (.20, -8.62), (.12, -8.46), (.30, -8.30), (.62, -7.95), (.70, -7.55), (.45, -7.20), (.22, -7.0), (.16, -6.6), (.32, -6.3), (.40, -5.9), (.26, -5.5), (.14, -5.2), (.12, -4.6), (.26, -4.35), (.30, -4.1), (.16, -3.85), (.08, -3.6), (0, -3.4)], (0, 0, 0), Z, 14)
    R = 5.0
    anel = [(R * math.cos(a), R * math.sin(a), -6.9) for a in np.linspace(0, 2 * math.pi, 37)[:-1]]
    p.tubo(m, anel, .10, 6, False, True)
    p.tubo(m, [(x, y, z - .32) for x, y, z in anel[::1]], .06, 5, False, True)
    for k in range(12):
        a = 2 * math.pi * k / 12
        c, s = math.cos(a), math.sin(a)
        if k % 2 == 0:  # braços em S
            t = np.linspace(0, 1, 11)
            p.tubo(m, [((.5 + 4.5 * q) * c, (.5 + 4.5 * q) * s, -7.6 - .55 * math.sin(q * math.pi) + .70 * q ** 2 + .0) for q in t], .09, 6, False, raios=[.13 - .06 * q for q in t])
            p.tubo(m, [((.16 + 4.84 * q) * c, (.16 + 4.84 * q) * s, -4.4 - 2.5 * q ** 1.4) for q in np.linspace(0, 1, 7)], .035, 4, False)
        x, y = R * c, R * s
        p.torno(m, [(0, -7.42), (.07, -7.36), (.10, -7.22), (.06, -7.05), (.12, -6.92), (.30, -6.74), (.36, -6.60), (.33, -6.58), (.12, -6.64)], (x, y, 0), Z, 10)
        p.torno("porcelana", [(.12, -6.64), (.13, -5.80), (.10, -5.74), (0, -5.74)], (x, y, 0), Z, 8)
        with p.como("LuzVelas"):
            p.torno("luz", [(.05, -5.74), (.11, -5.60), (.10, -5.42), (.04, -5.22), (0, -5.12)], (x, y, 0), Z, 7)
    for k in range(24):  # pingentes de vidro
        a = 2 * math.pi * (k + .5) / 24
        p.torno("cromado", [(0, -7.72), (.09, -7.56), (.05, -7.36), (0, -7.28)], (R * math.cos(a), R * math.sin(a), 0), Z, 5)


@peca("luminaria_teto", "luminaria_teto_b")
def luminaria_teto(p):
    dano = p.chave.endswith("_b")
    p.torno("latao", [(.62, -.30), (.74, -.26), (.78, -.18), (.95, -.12), (1.05, -.05), (1.05, 0)], (0, 0, 0), Z, 20)
    for k in range(3):
        a = 2 * math.pi * k / 3
        p.torno("latao", [(0, 0), (.05, .02), (.05, .10), (0, .13)], (.70 * math.cos(a), .70 * math.sin(a), -.24), vec(math.cos(a), math.sin(a), 0), 6)
    with p.como("LuzVidro"):
        g = [(0, -1.56), (.30, -1.52), (.66, -1.34), (.95, -1.02), (1.04, -.70), (.92, -.44), (.66, -.30)]
        p.torno("luz", g, (0, 0, 0), Z, 12 if dano else 18, 0, 235 if dano else 360)
        if dano:
            p.torno("luz", [(r * .96, z) for r, z in g[::-1]], (0, 0, 0), Z, 12, 0, 235)
    if dano:
        p.torno("porcelana", [(0, -.85), (.16, -.80), (.20, -.62), (.12, -.42), (.12, -.26)], (0, 0, 0), Z, 10)


@peca("lampada_tubular", "lampada_tubular_b")
def lampada_tubular(p):
    dano = p.chave.endswith("_b")
    with (p.em(mov(-2.3, 0, 0), rot(Y, 9), mov(2.3, 0, 0)) if dano else p.em()):
        with p.cor("#C9C6B8"):
            p.caixa("metal_pintado", -2.45, 2.45, -.20, .20, -.22, 0, .03, "z+")
            for s in (-1, 1):
                P = [(-2.45, s * .20, -.10), (2.45, s * .20, -.10), (2.45, s * .48, -.24), (-2.45, s * .48, -.24)]
                p.poly("metal_pintado", P if s < 0 else P[::-1])
                p.poly("metal_pintado", P[::-1] if s < 0 else P)
        for s in (-1, 1):
            p.caixa("plastico_bege", s * 2.36 - .06, s * 2.36 + .06, -.32, .32, -.50, -.20, .02)
        for y in ((-.17, .17) if not dano else (-.17,)):
            with p.como("LuzTubo"):
                p.torno("luz", [(0, -2.30), (.10, -2.30), (.10, 2.30), (0, 2.30)], (0, y, -.38), X, 8)
    for x in (-1.9, 1.9):  # hastes: nos tetos de viga a laje fica meio stud acima; sem elas a calha flutua
        z = .15 if dano and x > 0 else 0
        p.tubo("ferro", [(x, 0, -.06 - z), (x, 0, .64)], .035, 6)
        p.torno("metal_pintado", [(.12, -.02 - z), (.12, .03 - z), (.04, .07 - z)], (x, 0, 0), Z, 8)
    if dano:
        p.tubo("borracha", [(2.2, 0, 0), (2.3, .05, -.3), (2.1, .0, -.55)], .025, 4)


@peca("luz_emergencia")
def luz_emergencia(p):
    p.caixa("plastico_bege", -.68, .68, 0, .34, -.44, .14, .05, "y-")
    p.caixa("plastico_bege", -.55, .55, .34, .36, -.36, -.08, .01, "y-")
    for s in (-1, 1):
        with p.em(mov(s * .36, .26, .24), rot(X, 14), rot(Z, s * -12)):
            p.torno("plastico_bege", [(0, -.18), (.10, -.18), (.19, -.05), (.20, .12), (.17, .14)], (0, 0, 0), Y, 12)
            with p.como("LuzVidro"):
                p.torno("luz", [(.17, .13), (.12, .17), (0, .19)], (0, 0, 0), Y, 12)
        p.caixa("ferro", s * .36 - .05, s * .36 + .05, .10, .22, .10, .16, .01)


@peca("placa_saida")
def placa_saida(p):
    p.perfil("metal_pintado", [(1.5, 0, -.6), (1.5, 0, .6), (-1.5, 0, .6), (-1.5, 0, -.6)], [(-.10, .22), (-.08, .28), (-.02, .28), (0, .24), (0, 0)], Y, fechado=True)
    with p.como("LuzVidro"):
        p.placa("luz", -1.41, 1.41, -.51, .51, .22)
