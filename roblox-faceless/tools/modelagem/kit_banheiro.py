"""kit_banheiro.py — louças antigas. Encostam na parede do fundo (−y); frente = +y. Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_util import *

L = "porcelana"


def torneira(p, x, y, z, comp=.55, metal="cromado"):
    p.torno(metal, [(.09, 0), (.09, .05), (.05, .08), (.05, .22)], (x, y, z), Z, 8)
    p.tubo(metal, [(x, y, z + .18), (x, y + .08, z + .32), (x, y + comp * .7, z + .33), (x, y + comp, z + .22), (x, y + comp, z + .12)], .045, 7)


def registro(p, x, y, z, metal="cromado"):
    p.torno(metal, [(.08, 0), (.08, .04), (.04, .07), (.04, .16)], (x, y, z), Z, 8)
    for a in (20, 110):
        with p.em(mov(x, y, z + .18), rot(Z, a)):
            p.torno(L, [(0, -.17), (.04, -.15), (.022, -.04), (.022, .04), (.04, .15), (0, .17)], (0, 0, 0), X, 6)
    p.torno(metal, [(.05, .15), (.05, .20), (0, .22)], (x, y, z), Z, 7)


@peca("pia", "pia_b")
def pia(p):
    """Lavatório de coluna, com espelho de louça e sifão aparente."""
    dano = p.chave.endswith("_b")
    p.torno(L, [(.62, 0), (.62, .10), (.50, .18), (.42, .35), (.36, .9), (.34, 1.6), (.40, 2.0), (.55, 2.25)], (0, -.25, 0), Z, 14)
    n = 22  # cuba: contorno em D
    ang = np.linspace(0, 2 * math.pi, n + 1)
    def anel(rx, ry, z, c=(0, 0)):
        out = []
        for a in ang:
            e = .62  # superelipse
            q = lambda t: math.copysign(abs(t) ** e, t)
            out.append((c[0] + rx * q(math.cos(a)), c[1] + ry * q(math.sin(a)), z))
        return out
    A = [anel(.42, .38, 2.10, (0, -.20)), anel(1.0, .70, 2.38, (0, -.08)), anel(1.36, .98, 2.72, (0, -.06)), anel(1.46, 1.06, 2.92, (0, -.04)), anel(1.48, 1.08, 3.02, (0, -.04)), anel(1.42, 1.02, 3.08, (0, -.04)),
         anel(1.10, .70, 3.06, (0, .10)), anel(1.02, .62, 3.00, (0, .10)), anel(.88, .52, 2.72, (0, .08)), anel(.50, .32, 2.56, (0, .04)), anel(.12, .10, 2.53, (0, .02))]
    p.malha(L, np.array(A).transpose(1, 0, 2), None)
    p.torno("cromado", [(.12, 2.535), (.09, 2.55), (0, 2.545)], (0, .02, 0), Z, 10)
    p.caixa(L, -1.44, 1.44, -1.10, -.92, 2.95, 3.55 if not dano else 3.35, .07, "y-")
    torneira(p, 0, -.72, 3.05)
    for s in (-1, 1):
        if not (dano and s > 0):
            registro(p, s * .55, -.74, 3.05)
    p.tubo("ferrugem", [(.62, -1.08, 0), (.62, -1.05, 1.2), (.58, -.95, 2.4)], .045, 6)
    p.tubo("ferrugem", [(-.62, -1.08, 0), (-.62, -1.05, 1.2), (-.58, -.95, 2.4)], .045, 6)
    if dano:
        for x, y, g, r in ((.95, .75, 20, .35), (-.8, .9, 70, .28), (.3, 1.05, -30, .22)):
            with p.em(mov(x, y, .02), rot(Z, g)):
                p.poly(L, [(-r, -r * .5, .0), (r, -r * .6, .06), (r * .7, r * .5, .10), (-r * .6, r * .7, .04)])


@peca("vaso_sanitario")
def vaso_sanitario(p):
    """Bacia antiga com caixa acoplada e tampa de madeira aberta."""
    n = 20
    def anel(rx, ry0, ry1, z, cy):
        return [(rx * math.cos(a), cy + (ry1 if math.sin(a) > 0 else ry0) * math.sin(a), z) for a in np.linspace(0, 2 * math.pi, n + 1)]
    A = [anel(.52, .72, .62, 0, .05), anel(.52, .72, .62, .10, .05), anel(.40, .62, .46, .30, .02), anel(.38, .55, .46, .75, .05), anel(.58, .55, .80, 1.15, .25), anel(.76, .60, .98, 1.42, .35), anel(.80, .62, 1.02, 1.52, .36),
         anel(.76, .58, .98, 1.56, .36), anel(.54, .40, .76, 1.55, .38), anel(.48, .34, .68, 1.40, .38), anel(.30, .22, .42, 1.0, .34), anel(.16, .12, .2, .82, .30), anel(.01, .01, .01, .80, .30)]
    p.malha(L, np.array(A).transpose(1, 0, 2), None)
    with p.cor("#6B3A22"):  # assento
        B = [anel(.82, .62, 1.04, 1.57, .36), anel(.84, .64, 1.06, 1.62, .36), anel(.78, .58, 1.0, 1.66, .36), anel(.54, .38, .74, 1.65, .38), anel(.52, .36, .72, 1.58, .38)]
        p.malha("mogno", np.array(B).transpose(1, 0, 2), None)
        with p.em(mov(0, -.36, 1.66), rot(X, 78)):  # tampa levantada
            T = [(.80 * math.cos(a), .84 + .90 * math.sin(a) if math.sin(a) > 0 else .84 + .80 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]]
            p.poly("mogno", [(x, y, .06) for x, y in T], veio=Y)
            p.poly("mogno", [(x, y, 0) for x, y in T[::-1]], veio=Y)
            for i in range(n):
                (a, b), (c, d) = T[i], T[(i + 1) % n]
                p.poly("mogno", [(a, b, 0), (c, d, 0), (c, d, .06), (a, b, .06)])
    p.macia(L, -.92, .92, -1.48, -.78, 1.60, 3.30, .10, .01, 2)
    p.macia(L, -.98, .98, -1.50, -.70, 3.28, 3.48, .07, .01, 1)
    p.caixa(L, -.40, .40, -1.2, -.55, .9, 1.60, .08, "z-")
    p.torno("cromado", [(.06, 0), (.06, .05), (.03, .08)], (.62, -.78, 3.0), Y, 8)
    p.tubo("cromado", [(.62, -.71, 3.0), (.40, -.68, 2.95), (.30, -.68, 2.93)], .035, 6)
    p.tubo("ferrugem", [(-.75, -1.42, .0), (-.75, -1.42, .9), (-.60, -1.2, 1.62)], .04, 6)


@peca("banheira", "banheira_b")
def banheira(p):
    """Banheira de ferro esmaltado com pés de garra, borda enrolada, torneira de telefone."""
    dano = p.chave.endswith("_b")
    n = 32
    def anel(rx, y0, y1, z, inc=0.0):
        """Elipse alongada; o alto sobe um pouco na cabeceira (−y)."""
        out = []
        cy, ry = (y0 + y1) / 2, (y1 - y0) / 2
        for a in np.linspace(0, 2 * math.pi, n + 1):
            c, s = math.cos(a), math.sin(a)
            q = lambda t: math.copysign(abs(t) ** .62, t)
            y = cy + ry * q(s)
            out.append((rx * q(c), y, z + inc * max(0, -(y - cy) / ry) ** 2))
        return out
    A = [anel(.02, -.5, .5, .56), anel(1.05, -2.2, 2.35, .56), anel(1.38, -2.75, 2.85, .74), anel(1.62, -3.25, 3.2, 1.2), anel(1.74, -3.5, 3.38, 1.75, .10), anel(1.78, -3.58, 3.44, 2.02, .22), anel(1.93, -3.72, 3.58, 2.08, .30),
         anel(1.98, -3.75, 3.62, 2.16, .32), anel(1.93, -3.72, 3.58, 2.24, .32), anel(1.80, -3.60, 3.46, 2.23, .30), anel(1.70, -3.48, 3.36, 2.08, .25), anel(1.64, -3.36, 3.28, 1.75, .10), anel(1.50, -3.05, 3.05, 1.2), anel(1.22, -2.55, 2.7, .84), anel(.9, -2.0, 2.2, .74), anel(.02, -.2, .2, .74)]
    p.malha(L, np.array(A).transpose(1, 0, 2), None)
    for sx in (-1, 1):
        for sy in (-1, 1):  # pé de garra
            with p.em(mov(sx * 1.18, sy * 2.35, 0), rot(Z, math.degrees(math.atan2(sy, sx)) - 90)):
                p.tubo("latao", [(0, -.05, .85), (0, .20, .66), (0, .26, .42), (0, .16, .22), (0, .22, .12)], .12, 8, raios=[.10, .16, .12, .10, .14])
                p.torno("latao", [(0, 0), (.17, .02), (.20, .11), (.15, .20), (0, .24)], (0, .24, 0), Z, 9)
                for k in (-1, 0, 1):
                    p.tubo("latao", [(k * .09, .30, .18), (k * .13, .46, .10), (k * .13, .50, 0)], .045, 5)
    for s in (-1, 1):
        p.tubo("cromado", [(s * .32, 3.72, 0), (s * .32, 3.72, 2.2), (s * .32, 3.62, 2.42)], .06, 7)
        registro(p, s * .32, 3.60, 2.42)
    p.tubo("cromado", [(-.32, 3.60, 2.42), (.32, 3.60, 2.42)], .06, 7)
    p.tubo("cromado", [(0, 3.60, 2.42), (0, 3.45, 2.52), (0, 3.20, 2.46), (0, 3.12, 2.30)], .055, 7)
    p.torno("cromado", [(.14, .745), (.10, .76), (0, .755)], (0, 2.0, 0), Z, 10)
    if dano:  # água escura parada
        q = anel(1.60, -3.30, 3.22, 1.62)[:-1]
        with p.cor("#2A2420"):
            p.poly("porcelana", q, Z)
    else:
        q = anel(1.02, -2.2, 2.35, .80)[:-1]
        with p.cor("#5A4A38"):
            p.poly("porcelana", q, Z)


@peca("cortina_box")
def cortina_box(p):
    """Cortina de lona manchada num varão reto ao longo de y."""
    p.tubo("cromado", [(0, -3.75, 7.35), (0, 3.75, 7.35)], .05, 7)
    nu, nv, g = 44, 9, ruga(31, 1.0, .7)
    G = np.zeros((nu, nv, 3))
    for i in range(nu):
        u = i / (nu - 1)
        for j in range(nv):
            v = j / (nv - 1)
            y = 3.55 - 6.0 * u + .10 * math.sin(4 * v + 9 * u)
            G[i, j] = (.02 + (.06 + .07 * v) * math.sin(2 * math.pi * 9 * u + .7 * math.sin(3 * v)), y, 7.22 - v * (6.95 + .10 * g(u * 5, 1)))
    p.malha("lona", G, None, dupla=.015)
    for k in range(10):
        y = 3.55 - 6.0 * k / 9
        p.tubo("cromado", [(.07 * math.cos(a), y, 7.30 + .10 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 9)[:-1]], .014, 3, False, True)
