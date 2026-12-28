"""kit_escritorio.py — gerência e sala de segurança. Frente = +y (Roblox −Z). Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_paredes import ALMOFADA, quarto_curva
from kit_quarto import CIMALHA
from kit_util import *

VERDE, CINZA = "#7C8A78", "#8C8F88"


@peca("mesa_escritorio")
def mesa_escritorio(p):
    """Mesa de dois pedestais: lambri para a visita (+y), gavetas para quem senta (−y), tampo com couro."""
    m = "mogno"
    volta(p, m, ret(-3.32, 3.32, -1.62, 1.62), 0, [(0, .06), (.22, .06), (.30, 0)], True)
    p.quadro(m, [-3.30, -1.1, 1.1, 3.30], [.30, 2.92], 1.60, .30, .30, ALMOFADA)
    for s in (-1, 1):
        with p.em(mov(s * 3.30, 0, 0), rot(Z, 90 if s < 0 else -90)):
            p.quadro(m, [-1.60, 1.60], [.30, 2.92], 0, .32, .30, ALMOFADA)
    with p.em(rot(Z, 180)):
        for s in (-1, 1):
            a, b = sorted((s * 1.25, s * 3.30))
            v = [(a + .14, b - .14, 2.14, 2.80), (a + .14, b - .14, 1.30, 2.04), (a + .14, b - .14, .38, 1.20)]
            frente(p, m, a, b, .30, 2.92, 1.60, v, 1.4)
            for q in v:
                gaveta(p, "Fixo", *q, 1.60, 1.3)
            P = [(s * 1.25, -1.4, .0), (s * 1.25, 1.60, .0), (s * 1.25, 1.60, 2.92), (s * 1.25, -1.4, 2.92)]
            p.poly(m, P if s < 0 else P[::-1], veio=Z)
        p.placa("madeira_velha", -1.25, 1.25, 0, 2.92, -1.4, veio=X)
        frente(p, m, -1.25, 1.25, 2.22, 2.92, 1.60, [(-1.12, 1.12, 2.32, 2.80)], 1.4)
        gaveta(p, "Gaveta", -1.12, 1.12, 2.32, 2.80, 1.60, 1.35, npux=1, mold=.08)
        p.chao(m, -1.25, 1.25, -1.4, 1.60, 2.22, baixo=True, veio=X)
    volta(p, m, ret(-3.36, 3.36, -1.66, 1.66), 2.90, [(0, 0), (.03, .05), (.08, .08), (.16, .12), (.24, .12), (.28, .08)], True)
    for a, b, c, d in ((-3.44, 3.44, 1.36, 1.74), (-3.44, 3.44, -1.74, -1.36), (-3.44, -3.02, -1.36, 1.36), (3.02, 3.44, -1.36, 1.36)):
        p.chao(m, a, b, c, d, 3.18, veio=X if b - a > 1 else Y)
    p.chao("couro", -3.02, 3.02, -1.36, 1.36, 3.175)
    for a, b, c, d in ((-3.0, 3.0, 1.28, 1.31), (-3.0, 3.0, -1.31, -1.28), (-3.0, -2.97, -1.28, 1.28), (2.97, 3.0, -1.28, 1.28)):
        p.chao("latao", a, b, c, d, 3.179)


@peca("cadeira_escritorio")
def cadeira_escritorio(p):
    m = "mogno"
    for k in range(5):
        with p.em(rot(Z, 72 * k + 18)):
            t = np.linspace(0, 1, 6)
            p.tubo(m, [(.10 + 1.0 * q, 0, .62 - .36 * q ** 1.4) for q in t], .09, 6, raios=[.12, .12, .11, .10, .09, .08])
            p.tubo("ferro", [(1.08, 0, .28), (1.08, 0, .16)], .035, 5, False)
            p.torno("borracha", [(0, -.05), (.10, -.05), (.10, .05), (0, .05)], (1.10, 0, .10), Y, 9)
    p.torno(m, [(.16, .45), (.20, .55), (.16, .80), (.10, .85)], (0, 0, 0), Z, 10)
    p.torno("ferro", [(.07, .8), (.07, 1.62), (.30, 1.66), (.30, 1.72)], (0, 0, 0), Z, 9)
    p.macia("couro", -1.02, 1.02, -.92, 1.05, 1.74, 2.12, .15, .07, 4, "")
    for s in (-1, 1):
        p.tubo(m, [(s * .98, .55, 1.9), (s * 1.10, .52, 2.35), (s * 1.12, .40, 2.78)], .06, 6)
        p.tubo(m, [(s * 1.12, .62, 2.80), (s * 1.12, 0, 2.86), (s * 1.06, -.70, 2.86), (s * .90, -1.02, 2.92)], .085, 7)
        p.tubo(m, [(s * .82, -.84, 1.9), (s * .88, -1.02, 2.9), (s * .84, -1.18, 4.0)], .075, 7)
    n = 10
    for z0, z1, e in ((3.72, 4.18, .16), (2.86, 3.02, 0)):
        for i in range(n):
            a, b = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
            f = lambda u: -1.06 - (z0 - 2.8) * .13 - .16 * (1 - u * u)
            g = lambda u: z1 + e * (1 - u * u)
            for s, d in ((1, .055), (-1, -.055)):
                P = [(b * .88, f(b) + d, z0), (a * .88, f(a) + d, z0), (a * .88, f(a) + d, g(a)), (b * .88, f(b) + d, g(b))]
                p.poly(m, P if s > 0 else P[::-1], veio=X)
            p.poly(m, [(a * .88, f(a) - .055, g(a)), (b * .88, f(b) - .055, g(b)), (b * .88, f(b) + .055, g(b)), (a * .88, f(a) + .055, g(a))], veio=X)
            p.poly(m, [(a * .88, f(a) + .055, z0), (b * .88, f(b) + .055, z0), (b * .88, f(b) - .055, z0), (a * .88, f(a) - .055, z0)], veio=X)
    for i in range(6):
        u = -.72 + .288 * i
        p.tubo(m, [(u * .80, -1.10 - .13 * (1 - u * u), 2.98), (u * .84, -1.20 - .16 * (1 - u * u), 3.76)], .035, 5, False)


def livros(p, x0, x1, y, z, prof, alt, cheio=1.0, tomba=.12):
    """Fileira de livros com lombada para +y; alguns inclinados, alguns deitados."""
    r, x = p.r, x1
    tipos = [("couro", None), ("couro", "#7A2A22"), ("lona", "#5A6650"), ("lona", "#33404E"), ("papel_velho", None)]
    fim = x1 - (x1 - x0) * cheio
    while x > fim + .1:
        w, h, d = r.uniform(.12, .30), alt * r.uniform(.62, .93), prof * r.uniform(.72, .95)
        mat, tom = r.choices(tipos, (4, 3, 3, 2, 1))[0]
        if x - w < fim:
            break
        inc = r.uniform(6, 13) if r.random() < tomba else 0
        with (p.cor(tom) if tom else p.em()), p.em(mov(x - w * .5, y - (prof - d) * r.uniform(.0, .6), z), rot(Y, inc)):
            a, e = w / 2 - .004, .03
            p.poly(mat, [(a, -.0 - e, 0), (a * .5, 0, 0), (a * .5, 0, h), (a, -e, h)], veio=Z)
            p.poly(mat, [(a * .5, 0, 0), (-a * .5, 0, 0), (-a * .5, 0, h), (a * .5, 0, h)], veio=Z)
            p.poly(mat, [(-a * .5, 0, 0), (-a, -e, 0), (-a, -e, h), (-a * .5, 0, h)], veio=Z)
            for s in (-1, 1):
                P = [(s * a, -d, 0), (s * a, -e, 0), (s * a, -e, h), (s * a, -d, h)]
                p.poly(mat, P if s > 0 else P[::-1], veio=Z)
            p.poly(mat, [(-a, -d, h), (a, -d, h), (a, -e, h), (-a, -e, h)])
        x -= w + (h * math.sin(math.radians(inc)) if inc else 0) + r.uniform(0, .012)


@peca("estante", "estante_b")
def estante(p):
    dano, m, r = p.chave.endswith("_b"), "mogno", p.r
    pl = [(-2.86, -.88), (-2.86, .74), (2.86, .74), (2.86, -.88)]
    volta(p, m, pl, 0, [(0, .10), (.42, .10), (.50, .02), (.52, 0)])
    p.placa(m, -2.86, 2.86, .5, 8.3, .74, [(-2.62, -.12, .72, 2.55), (.12, 2.62, .72, 2.55), (-2.62, 2.62, 2.86, 8.02)], veio=Z)
    oco(p, "madeira_velha", -2.62, 2.62, -.80, .74, 2.86, 8.02, veio=Z)
    for s in (-1, 1):
        with p.em(mov(s * 2.86, -.07, 0), rot(Z, 90 if s < 0 else -90)):
            p.quadro(m, [-.81, .81], [.5, 2.7, 8.3], 0, .24, .34, RASA)
        a, b = sorted((s * .11, s * 2.63))  # um fio atrás da moldura, para não sobrar fresta em volta
        p.quadro(m, [a, b], [.71, 2.56], .72, .35, .33, ALMOFADA)
        puxador(p, s * .30, .72, 1.7, "botao")
    with p.em(rot(Z, 180)):
        p.placa("madeira_velha", -2.86, 2.86, 0, 8.3, .88, veio=Z)
    volta(p, m, pl, 2.62, [(0, 0), (.03, .05), (.10, .07), (.17, .05), (.20, 0)])
    volta(p, m, pl, 8.28, CIMALHA)
    p.chao(m, -3.15, 3.15, -.88, 1.03, 8.84, veio=X)
    zs = [2.86, 4.12, 5.38, 6.64]
    for i, z in enumerate(zs):
        if i:
            if dano and i == 2:
                with p.em(mov(-2.62, 0, z), rot(Y, 9), mov(2.62, 0, -z)):
                    p.caixa(m, -2.62, 2.45, -.78, .62, z - .10, z, .02, "x-", veio=X)
                continue
            p.caixa(m, -2.62, 2.62, -.78, .64, z - .10, z, .02, "x- x+", veio=X)
    p.caixa(m, -.06, .06, -.78, .62, 2.86, 8.02, .02, "z- z+", veio=Z) if not dano else None
    for i, z in enumerate(zs):
        if dano and i in (1, 2):
            if i == 1:
                livros(p, -2.55, 2.0, .50, z, 1.05, 1.0, .55, .5)
            continue
        for a, b in ((-2.58, -.10), (.10, 2.58)):
            livros(p, a, b, .52, z, 1.05, 1.08, r.uniform(.72, 1.0) if not dano else r.uniform(.3, .8), .10 if not dano else .35)
    if dano:
        for k in range(5):
            with p.em(mov(r.uniform(-2.0, 2.0), .1, 4.16 + .16 * (k % 2)), rot(Z, r.uniform(-60, 60))):
                p.caixa(("couro", "lona")[k % 2], -.45, .45, -.32, .32, 0, .16, .02)


@peca("arquivo", "arquivo_b")
def arquivo(p):
    dano, m = p.chave.endswith("_b"), "metal_pintado"
    with p.cor(VERDE):
        p.placa(m, -1.0, 1.0, 0, 5.4, 1.12, [(-.90, .90, .22 + 1.28 * i, 1.42 + 1.28 * i) for i in range(4)])
        for i in range(4):
            oco(p, m, -.90, .90, -1.2, 1.12, .22 + 1.28 * i, 1.42 + 1.28 * i)
        p.caixa(m, -1.0, 1.0, -1.28, 1.12, 0, 5.4, .03, "y+ z-")
        for i in range(4):
            z0, z1 = .22 + 1.28 * i, 1.42 + 1.28 * i
            sai = [mov(0, .55, -.02), rot(X, -4)] if dano and i == 2 else [mov(0, 0, 0), rot(Y, 1.5)] if dano and i == 1 else []
            with p.como("Gaveta" if i == 3 else "Fixo"), p.em(*sai):
                p.aneis(m, -.87, .87, z0 + .03, z1 - .03, [(0, -.06), (0, .02), (.03, .05), (.10, .05), (.12, .035)], Z, 1.13)
                oco(p, m, -.82, .82, -1.0, 1.08, z0 + .08, z1 - .28, "z+")
                for s in (-1, 1):
                    P = [(s * .84, -1.0, z0 + .06), (s * .84, 1.1, z0 + .06), (s * .84, 1.1, z1 - .28), (s * .84, -1.0, z1 - .28)]
                    p.poly(m, P if s > 0 else P[::-1])
    r = p.r
    for i in range(4):
        z0 = .22 + 1.28 * i
        sai = [mov(0, .55, -.02), rot(X, -4)] if dano and i == 2 else [mov(0, 0, 0), rot(Y, 1.5)] if dano and i == 1 else []
        with p.como("Gaveta" if i == 3 else "Fixo"), p.em(*sai):
            p.caixa("cromado", -.30, .30, 1.16, 1.20, z0 + .80, z0 + 1.02, .01, "y-")
            p.placa("papel_velho", -.26, .26, z0 + .83, z0 + .99, 1.205)
            p.tubo("cromado", [(-.30, 1.16, z0 + .52), (-.26, 1.32, z0 + .50), (.26, 1.32, z0 + .50), (.30, 1.16, z0 + .52)], .04, 6)
            for k in range(9 if i == 3 or (dano and i == 2) else 0):  # pastas
                y = -.8 + .2 * k
                with p.em(mov(0, y, z0 + .10), rot(X, r.uniform(-9, 9))):
                    for s in (1, -1):
                        P = [(.76, s * .008, 0), (-.76, s * .008, 0), (-.76, s * .008, .86 + .05 * (k % 3)), (.76, s * .008, .86 + .05 * (k % 3))]
                        p.poly("papel_velho", P if s > 0 else P[::-1])


@peca("cofre")
def cofre(p):
    """Cofre de aço com porta grossa, volante e disco de segredo. Dobradiça em x = +1.15, y = 1.1."""
    with p.cor("#4C5450"):
        m = "metal_pintado"
        p.placa(m, -1.3, 1.3, .12, 3.0, 1.10, [(-1.02, 1.02, .40, 2.72)])
        oco(p, "ferro", -1.02, 1.02, -.95, 1.10, .40, 2.72)
        p.caixa(m, -1.3, 1.3, -1.28, 1.10, .12, 3.0, .10, "y+")
        with p.como("Porta"):
            p.aneis(m, -1.12, 1.12, .30, 2.82, [(0, 0), (0, .16), (.05, .20), (.16, .20), (.20, .16), (.26, .16)], Z, 1.11)
            p.caixa(m, -.99, .99, .82, 1.10, .43, 2.69, .05, "y+")
    p.chao("lona", -1.0, 1.0, -.9, .7, 1.56)
    p.caixa("ferro", -1.02, 1.02, -.95, .72, 1.48, 1.55, .01, "x- x+ y-")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.torno("ferro", [(.16, 0), (.16, .12)], (sx * 1.0, sy * .9, 0), Z, 10)
    with p.como("Porta"):
        y = 1.27
        p.torno("cromado", [(.30, 0), (.30, .05), (.24, .08), (.22, .16), (.16, .20), (0, .20)], (-.1, y, 1.98), Y, 20)
        for k in range(20):
            a = 2 * math.pi * k / 20
            p.caixa("borracha", -.1 + .27 * math.cos(a) - .008, -.1 + .27 * math.cos(a) + .008, y + .05, y + .056, 1.98 + .27 * math.sin(a) - .018, 1.98 + .27 * math.sin(a) + .018, .002, "y-") if k % 2 == 0 else None
        p.torno("latao", [(.10, 0), (.10, .14), (.07, .22), (0, .23)], (-.1, y, 1.18), Y, 10)
        for k in range(3):
            with p.em(mov(-.1, y + .15, 1.18), rot(Y, 120 * k + 15)):
                p.tubo("latao", [(0, 0, 0), (0, .03, .42)], .04, 6)
                p.torno("latao", [(0, .38), (.065, .42), (0, .52)], (0, .03, 0), Z, 7)
        for z in (.75, 2.4):
            p.torno("cromado", [(0, -.22), (.07, -.20), (.07, .20), (0, .22)], (1.18, 1.18, z), Z, 9)


@peca("relogio_carrilhao")
def relogio_carrilhao(p):
    """Carrilhão parado às 3h07. O pêndulo é parte separada."""
    m = "mogno"
    base = [(-1.15, -.82), (-1.15, .74), (1.15, .74), (1.15, -.82)]
    volta(p, m, base, 0, [(0, .08), (.30, .08), (.38, 0), (1.70, 0), (1.74, .06), (1.84, .08), (1.92, .02)])
    p.quadro(m, [-1.13, 1.13], [.40, 1.70], .76, .26, .24, ALMOFADA)
    tr = [(-.86, -.82), (-.86, .56), (.86, .56), (.86, -.82)]
    p.chao(m, -1.2, 1.2, -.82, .80, 1.92, veio=X)
    volta(p, m, tr, 1.92, [(0, .10), (.12, .04), (.18, 0), (4.35, 0)])
    # porta do tronco com vidro: rasga a frente
    from kit_paredes import fura
    fura(p, [(-.56, 2.35), (.56, 2.35), (.56, 6.0), (-.56, 6.0)], .5)
    oco(p, "madeira_velha", -.56, .56, -.72, .56, 2.35, 6.0, "y+", veio=Z)
    p.perfil(m, [(.56, .56, 2.35), (.56, .56, 6.0), (-.56, .56, 6.0), (-.56, .56, 2.35)], [(-.03, -.06), (-.03, .05), (.02, .09), (.10, .06), (.16, 0)], Y, True)
    p.placa("vidro_sujo", -.55, .55, 2.36, 5.99, .53)
    for s in (-1, 1):  # colunetas
        p.torno("latao", [(.07, 2.1), (.10, 2.16), (.06, 2.22), (.06, 6.02), (.10, 6.08), (.07, 6.14)], (s * .80, .60, 0), Z, 8)
        p.torno("latao", [(0, 3.4), (.15, 3.44), (.16, 4.3), (.05, 4.36), (.01, 4.4), (.01, 6.0)], (s * .32, -.10, 0), Z, 9)  # pesos
    cap = [(-1.15, -.82), (-1.15, .74), (1.15, .74), (1.15, -.82)]
    volta(p, m, tr, 6.22, [(0, 0)] + quarto_curva(0, 0, .28, .22, 4, "a") + [(.34, .24)])
    p.chao(m, -1.15, 1.15, -.82, .74, 6.52, baixo=True, veio=X)
    volta(p, m, cap, 6.50, [(0, .06), (.10, .06), (.14, 0), (1.92, 0), (1.95, .06), (2.05, .10), (2.10, .10)])
    fura(p, [(-.86, 6.72), (.86, 6.72), (.86, 8.34), (-.86, 8.34)], .6)
    oco(p, m, -.86, .86, .50, .74, 6.72, 8.34, "y+ y-", veio=X)
    p.placa("latao", -.86, .86, 6.72, 8.34, .52)
    p.torno("porcelana", [(.76, 0), (.76, .03), (0, .03)], (0, .52, 7.53), Y, 28)
    p.torno("latao", [(.80, .0), (.80, .05), (.75, .06)], (0, .52, 7.53), Y, 28)
    for k in range(12):
        with p.em(mov(0, .555, 7.53), rot(Y, 30 * k)):
            p.caixa("borracha", -.035 if k % 3 == 0 else -.016, .035 if k % 3 == 0 else .016, 0, .006, .52, .70, .002, "y-")
    for ang, c, w in ((-93.5, .40, .035), (-42, .62, .024)):  # 3h07: +x fica à esquerda de quem olha
        with p.em(mov(0, .575, 7.53), rot(Y, ang)):
            p.caixa("ferro", -w, w, 0, .012, -.08, c, .004)
            p.torno("ferro", [(.06, 0), (.06, .02), (0, .025)], (0, 0, 0), Y, 8)
    for s in (-1, 1):  # frontão partido em voluta
        t = np.linspace(0, 1, 7)
        pts = [(s * (1.12 - .86 * q), .66, 8.60 + .34 * math.sin(q * 1.6) - .10 * q ** 4) for q in t]
        p.tubo(m, pts, .085, 7, raios=[.07, .08, .085, .085, .08, .07, .10])
        P = [(s * 1.12, .62, 8.58)] + [(x, .62, z) for x, _, z in pts[::1]] + [(s * .26, .62, 8.58)]
        p.poly(m, P if normal_pol(np.array(P))[1] > 0 else P[::-1], veio=X)
    p.torno("latao", [(.10, 8.58), (.12, 8.66), (.06, 8.72), (.13, 8.80), (.10, 8.90), (.03, 8.97), (0, 9.0)], (0, .5, 0), Z, 10)
    p.chao(m, -1.25, 1.25, -.82, .84, 8.60, veio=X)
    with p.como("Pendulo"):
        p.tubo("latao", [(0, .40, 6.35), (0, .40, 3.3)], .022, 5)
        p.torno("latao", [(0, -.05), (.20, -.045), (.36, -.01), (.36, .01), (.20, .045), (0, .05)], (0, .40, 3.10), Y, 20)


@peca("mesa_seguranca")
def mesa_seguranca(p):
    """Mesa de aço com console inclinado; quem senta fica em +y."""
    r, m = p.r, "metal_pintado"
    with p.cor(CINZA):
        for s in (-1, 1):
            p.caixa(m, *sorted((s * 3.0, s * 4.85)), -1.70, 1.35, .10, 2.62, .04, "z+")
            p.caixa("ferro", *sorted((s * 3.12, s * 4.73)), -1.60, 1.22, 0, .10, .01, "z+")  # base recuada: sem ela a mesa flutua
            for i, (a, b) in enumerate(((.25, .98), (1.06, 1.78), (1.86, 2.52))):
                q = sorted((s * 3.10, s * 4.75))
                p.aneis(m, *q, a, b, [(0, 0), (0, .05), (.03, .07), (.08, .07), (.10, .06)], X, 1.35)
                p.tubo("cromado", [(s * 3.925 - .3, 1.40, (a + b) / 2), (s * 3.925 - .28, 1.55, (a + b) / 2), (s * 3.925 + .28, 1.55, (a + b) / 2), (s * 3.925 + .3, 1.40, (a + b) / 2)], .03, 5)
        with p.em(rot(Z, 180)):
            p.placa(m, -4.85, 4.85, .10, 2.62, 1.70)
        p.placa(m, -3.0, 3.0, .10, 2.62, -1.64)  # o mesmo painel visto de quem senta
        p.poly(m, [(-3.0, -1.70, .10), (3.0, -1.70, .10), (3.0, -1.64, .10), (-3.0, -1.64, .10)][::-1])
        # console: caixa inclinada ao longo do fundo
        a, b = (-.55, 2.86), (-1.45, 3.52)
        p.poly(m, [(4.6, a[0], a[1]), (-4.6, a[0], a[1]), (-4.6, b[0], b[1]), (4.6, b[0], b[1])])
        p.poly(m, [(4.6, b[0], b[1]), (-4.6, b[0], b[1]), (-4.6, -1.72, 3.52), (4.6, -1.72, 3.52)])
        p.poly(m, [(-4.6, -1.72, 2.8), (4.6, -1.72, 2.8), (4.6, -1.72, 3.52), (-4.6, -1.72, 3.52)])
        p.poly(m, [(4.6, -.50, 2.8), (-4.6, -.50, 2.8), (-4.6, a[0], a[1]), (4.6, a[0], a[1])])
        for s in (-1, 1):
            P = [(s * 4.6, -1.72, 2.8), (s * 4.6, -.50, 2.8), (s * 4.6, a[0], a[1]), (s * 4.6, b[0], b[1]), (s * 4.6, -1.72, 3.52)]
            p.poly(m, P if s > 0 else P[::-1])
    p.macia("mogno", -5.0, 5.0, -1.78, 1.72, 2.62, 2.82, .06, 0, 1)
    d = uni(vec(0, b[0] - a[0], b[1] - a[1]))
    M = np.eye(4)
    M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = X, np.cross(d, X), d, vec(0, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    with p.em(M):  # y = para fora do painel, z = subindo o painel
        p.placa("borracha", -4.45, 4.45, -.50, .50, .01)
        for g in range(3):
            cx = 3.2 - 3.2 * g
            p.caixa("ferro", cx - 1.35, cx + 1.35, .01, .035, -.44, .44, .01, "y-")
            for i in range(8):
                for j in range(3 if g != 1 else 2):
                    x, z = cx + 1.12 - .32 * i, .28 - .26 * j
                    if g == 1:  # potenciômetros
                        p.torno("borracha", [(.10, .035), (.085, .14), (0, .15)], (x, 0, z), Y, 9)
                        p.caixa("porcelana", x - .008, x + .008, .15, .155, z, z + .08, .002, "y-")
                    else:
                        p.caixa("plastico_bege", x - .11, x + .11, .035, .10, z - .08, z + .08, .02, "y-")
            for i in range(8):
                x = cx + 1.12 - .32 * i
                if g == 1:
                    p.caixa("borracha", x - .015, x + .015, .036, .04, -.36, -.12, .002, "y-")
                    zz = r.uniform(-.34, -.16)
                    p.caixa("cromado", x - .07, x + .07, .04, .11, zz - .03, zz + .03, .01, "y-")
        with p.como("LuzPainel"):
            for g in (0, 2):
                for i in range(8):
                    p.torno("luz", [(.035, .035), (.03, .065), (0, .075)], (3.2 - 3.2 * g + 1.12 - .32 * i, 0, .41), Y, 6)
    # objetos: caneca e prancheta (nada de cigarro nem bebida: o Roblox proíbe tabaco)
    # as pontas (|x| > 1,3) ficam livres para telefone, gravador e fita que o jogo põe
    p.torno("porcelana", [(.16, 2.82), (.17, 3.18), (.15, 3.18), (.14, 2.88), (0, 2.88)], (.75, 1.05, 0), Z, 12)
    p.tubo("porcelana", [(.92, 1.05, 3.10), (1.03, 1.05, 3.06), (1.03, 1.05, 2.94), (.92, 1.05, 2.90)], .025, 5)
    with p.em(mov(-.45, .75, 2.83), rot(Z, 16)):
        p.caixa("madeira_velha", -.48, .48, -.62, .62, 0, .04, .01)
        p.chao("papel_velho", -.42, .42, -.55, .50, .046)
        p.caixa("cromado", -.16, .16, .48, .62, .03, .10, .01)


@peca("monitores")
def monitores(p):
    """Seis monitores de tubo num rack de cantoneira presa na parede."""
    r = p.r
    for x in (-4.95, -1.66, 1.66, 4.95):
        p.caixa("ferro", x - .06, x + .06, 0, .12, -2.5, 2.5, .015, "y-")
        p.caixa("ferro", x - .06, x + .06, 1.35, 1.47, -2.5, 2.5, .015)
    for z in (-2.48, .02, 2.42):
        for y in (0, 1.35):
            p.caixa("ferro", -4.95, 4.95, y, y + .12, z - .05, z + .05, .015, "x- x+")
        for x in (-4.95, -1.66, 1.66, 4.95):
            p.caixa("ferro", x - .05, x + .05, .1, 1.4, z - .05, z + .05, .01, "y- y+")
    for i in range(6):
        cx, cz = 3.30 - 3.30 * (i % 3), 1.22 if i < 3 else -1.23
        with p.em(mov(cx, 0, cz), rot(Z, r.uniform(-2.5, 2.5)), rot(X, r.uniform(-1, 4))):
            h, k = 1.42, 1.08
            p.caixa("plastico_bege", -h, h, 1.0, 1.95, -k, k, .09, "y- y+")
            for q in ([(-h, 1.0), (-.7, .25)], [(h, 1.0), (.7, .25)]):
                s = 1 if q[0][0] > 0 else -1
                P = [(q[0][0], 1.0, -k), (q[0][0], 1.0, k), (q[1][0], .25, .62), (q[1][0], .25, -.62)]
                p.poly("plastico_bege", P if s < 0 else P[::-1])
            p.poly("plastico_bege", [(-h, 1.0, k), (h, 1.0, k), (.7, .25, .62), (-.7, .25, .62)][::-1])
            p.poly("plastico_bege", [(-h, 1.0, -k), (h, 1.0, -k), (.7, .25, -.62), (-.7, .25, -.62)])
            p.placa("plastico_bege", -h, h, -k, k, 1.95, [(-1.22, 1.22, -.72, .94)])
            p.perfil("borracha", [(1.22, 1.95, -.72), (1.22, 1.95, .94), (-1.22, 1.95, .94), (-1.22, 1.95, -.72)], [(-.10, -.10), (-.03, .01), (.02, .03), (.04, .0)], Y, True)
            tela(p, -1.14, 1.14, -.64, .86, 1.86, f"Tela{i + 1}", .11, 8, 6)
            for j in range(4):
                p.torno("borracha", [(.05, 0), (.045, .05), (0, .055)], (-.35 - .22 * j, 1.95, -.90), Y, 7)
            p.caixa("cromado", .55, 1.1, 1.945, 1.965, -.95, -.86, .005, "y-")
    for x in (-2.2, 1.1):
        p.tubo("borracha", [(x, .3, -1.6), (x + .3, .08, -2.1), (x + .1, .06, -2.5)], .035, 5)


@peca("gravador_fita")
def gravador_fita(p):
    p.caixa("metal_pintado", -1.2, 1.2, -.85, .78, .06, .84, .05)
    p.caixa("borracha", -1.17, 1.17, .76, .86, .08, .82, .03, "y-")
    p.placa("ferro", -.10, 1.02, .50, .72, .865)
    p.caixa("borracha", -.06, .98, .865, .885, .53, .69, .01, "y-")
    with p.como("LuzPainel"):
        p.placa("luz", -1.02, -.32, .50, .70, .868)
    for i in range(6):
        p.caixa("cromado", 1.00 - .26 * i - .21, 1.00 - .26 * i, .86, .91, .20, .32, .01, "y-")
    for x in (-.62, -.95):
        p.torno("cromado", [(.07, 0), (.065, .07), (0, .075)], (x, .86, .27), Y, 9)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.torno("borracha", [(.09, 0), (.09, .07)], (sx * 1.0, sy * .65, 0), Z, 7)
    for i in range(8):
        p.caixa("borracha", -.9 + .22 * i, -.80 + .22 * i, -.6, .3, .838, .85, .004, "z-")


@peca("armario_metal", "armario_metal_b")
def armario_metal(p):
    """Vestiário de aço, oco: esconderijo. Porta única com venezianas e fresta de 0,25 do lado oposto à dobradiça."""
    dano, m = p.chave.endswith("_b"), "metal_pintado"
    with p.cor(VERDE):
        with p.como("Corpo"):
            p.placa(m, -1.8, 1.8, .30, 8.4, 1.22, [(-1.66, 1.70, .44, 8.24)])
            oco(p, m, -1.66, 1.70, -1.30, 1.22, .44, 8.24)
            p.caixa(m, -1.8, 1.8, -1.36, 1.22, .30, 8.4, .03, "y+")
            p.caixa(m, -1.66, 1.66, -1.29, .6, 7.30, 7.36, .01, "x- x+ y-")
        with p.como("Porta"):
            x0, x1, y = -1.45, 1.68, 1.24
            vz = [2.0 + .16 * i for i in range(6)] + [6.3 + .16 * i for i in range(6)]
            f = [(-.85, 1.10, z, z + .055) for z in vz]
            p.placa(m, x0, x1, .48, 8.20, y + .06, f)
            with p.em(rot(Z, 180)):
                p.placa(m, -x1, -x0, .48, 8.20, -y, [(-b, -a, c, d) for a, b, c, d in f])
            for z in vz:  # lâminas da veneziana
                P = np.array([(1.10, y + .14, z - .01), (-.85, y + .14, z - .01), (-.85, y + .05, z + .10), (1.10, y + .05, z + .10)], float)
                p.poly(m, P)
                p.poly(m, P[::-1] - Y * .012)
            for (xa, sa) in ((x0, -1), (x1, 1)):
                P = [(xa, y, .48), (xa, y + .06, .48), (xa, y + .06, 8.20), (xa, y, 8.20)]
                p.poly(m, P if sa > 0 else P[::-1])
            p.caixa(m, x0 + .06, x0 + .14, y + .06, y + .11, .55, 8.12, .02, "y-")
            p.caixa(m, x1 - .14, x1 - .06, y + .06, y + .11, .55, 8.12, .02, "y-")
    for sx in (-1, 1):
        for sy in (-1, 1):
            with p.como("Corpo"):
                p.caixa("ferro", *sorted((sx * 1.55, sx * 1.78)), *sorted((sy * 1.05, sy * 1.28)), 0, .30, .02, "z+")
    with p.como("Corpo"):
        p.tubo("ferro", [(-1.66, -.1, 7.0), (1.70, -.1, 7.0)], .05, 6, False)
        for x in (1.2, 1.38):
            with p.em(mov(x, -.1, 7.0), rot(Z, 90 + 40 * (x - 1.2))):
                p.tubo("ferro", [(-.6, 0, -.55), (0, 0, -.32), (.6, 0, -.55), (-.6, 0, -.55)], .02, 4)
    with p.como("Porta"):
        p.caixa("cromado", -1.28, -1.02, 1.30, 1.36, 3.95, 4.85, .02, "y-")
        p.tubo("cromado", [(-1.15, 1.34, 4.6), (-1.15, 1.48, 4.55), (-1.15, 1.48, 4.2), (-1.15, 1.34, 4.12)], .035, 6)
        p.caixa("cromado", -.25, .55, 1.30, 1.33, 5.4, 5.75, .01, "y-")
        p.placa("papel_velho", -.20, .50, 5.45, 5.70, 1.342)
        for z in (1.2, 4.3, 7.4):
            p.torno("ferro", [(0, 0), (.05, .02), (.05, .42), (0, .44)], (1.72, 1.29, z), Z, 7)
    if dano:
        def amassa(P):
            x, z = P[:, 0], P[:, 2]
            return P + np.stack([0 * x, -.24 * np.exp(-((x + .1) / .8) ** 2 - ((z - 4.4) / 1.1) ** 2) - .10 * np.exp(-((x - .7) / .5) ** 2 - ((z - 2.4) / .6) ** 2), 0 * x], -1)
        from kit_portas import divide
        for k in [k for k in p.g if k[0] == "Porta" and k[1] == m]:
            p.g[k] = [w for P, uv, _ in p.g[k] for w in divide(P, uv, .8)]
        p.deforma("Porta", amassa)


@peca("caixa_fusiveis")
def caixa_fusiveis(p):
    """Quadro com três soquetes vazios; a tampa abre para o lado +x."""
    with p.cor(CINZA):
        m = "metal_pintado"
        p.placa(m, -1.5, 1.5, -2.0, 2.0, .80, [(-1.36, 1.36, -1.86, 1.86)])
        p.caixa(m, -1.5, 1.5, 0, .80, -2.0, 2.0, .04, "y+ y-")
        oco(p, m, -1.36, 1.36, .06, .80, -1.86, 1.86)
        with p.como("Tampa"):
            p.aneis(m, -1.45, 1.45, -1.95, 1.95, [(0, 0), (0, .035), (.04, .05), (.22, .05), (.26, .035), (.32, .035)], Z, .82)
            with p.em(rot(Z, 180)):
                p.placa(m, -1.45, 1.45, -1.95, 1.95, -.82)
    p.placa("borracha", -1.25, 1.25, -1.1, .95, .12)
    for x in (-.8, 0, .8):  # soquetes: garras em cima e embaixo de z = 0, y = 0.5
        p.caixa("porcelana", x - .30, x + .30, .12, .30, -.95, .80, .04, "y-")
        for z in (-.62, .62):
            for s in (-1, 1):
                p.caixa("latao", *sorted((x + s * .17, x + s * .23)), .28, .66, z - .13, z + .13, .01, "y-")
            p.caixa("latao", x - .23, x + .23, .28, .33, z - .15, z + .15, .01, "y-")
    for i in range(6):  # disjuntores
        x = -1.0 + .4 * i
        p.caixa("borracha", x - .15, x + .15, .10, .34, 1.18, 1.70, .02, "y-")
        p.caixa("plastico_bege", x - .05, x + .05, .33, .50, 1.40 + (.10 if i % 3 else -.06), 1.52 + (.10 if i % 3 else -.06), .015, "y-")
    for k, x in enumerate((-.8, 0, .8)):
        p.tubo("borracha", [(x, .16, -.95), (x * .8, .20, -1.25), (x * .4, .14, -1.55), (x * .3, .10, -1.86)], .045, 5, False)
        p.tubo("borracha", [(x, .16, .80), (x + .1, .20, 1.0), (x + .05, .16, 1.2)], .045, 5, False)
    with p.como("LuzEstado"):
        p.torno("luz", [(.10, .12), (.09, .20), (0, .24)], (1.08, 0, -1.45), Y, 10)
    p.torno("cromado", [(.13, .10), (.13, .15), (.10, .16)], (1.08, 0, -1.45), Y, 10)
    with p.como("Tampa"):
        p.caixa("cromado", -1.30, -1.08, .86, .90, -.35, .35, .015, "y-")
        p.tubo("cromado", [(-1.19, .88, .2), (-1.19, 1.0, .15), (-1.19, 1.0, -.15), (-1.19, .88, -.2)], .03, 5)
        for z in (-1.4, 1.4):
            p.torno("ferro", [(0, -.18), (.045, -.16), (.045, .16), (0, .18)], (1.47, .84, z), Z, 7)
    for x in (-.9, .5):
        p.tubo("ferro", [(x, .4, 1.96), (x, .4, 2.0)], .16, 8)
