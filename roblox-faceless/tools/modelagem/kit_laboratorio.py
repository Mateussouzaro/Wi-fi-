"""kit_laboratorio.py — laboratório escondido: os moldes de rosto dos doze hóspedes, a mesa, o tanque com o uniforme e a máquina de retrato. Story: FACELESS-KIT-2"""
import math

import numpy as np

from kit_base import *
from kit_util import *

GROSSO = ([-1, -.72, -.40, -.13, 0, .13, .40, .72, 1], [-1, -.80, -.58, -.44, -.30, -.19, .04, .28, .55, .82, 1])
FINO = ([-1, -.86, -.70, -.54, -.38, -.24, -.13, -.06, 0, .06, .13, .24, .38, .54, .70, .86, 1],
        [-1, -.88, -.76, -.64, -.55, -.48, -.42, -.34, -.25, -.19, -.10, .02, .14, .26, .38, .54, .72, .88, 1])


def rosto_gesso(p, x, y, z, n, a=.55, b=.80, d=.50, grade=GROSSO):
    """Molde número n (0 = rosto inteiro … 11 = liso) virado para +y. O desenho do rosto vem do atlas 4 x 3 do material rosto_gesso; a malha só dá o volume."""
    g = lambda q, c, s: math.exp(-((q - c) / s) ** 2)
    k = max(0.0, 1 - n / 10.5) ** 1.6
    G, T = np.zeros((len(grade[0]), len(grade[1]), 3)), np.zeros((len(grade[0]), len(grade[1]), 2))
    for i, e in enumerate(grade[0]):
        for j, v in enumerate(grade[1]):
            larg = math.sqrt(max(0, 1 - v * v))
            u = e * larg
            f = .17 * g(u, 0, .13) * min(1, max(0, (.34 - v) / .5)) * (1 if v > -.24 else 0) + .05 * g(abs(u), .38, .22) * g(v, .29, .08)
            f += .05 * g(u, 0, .24) * g(v, -.45, .09) + .05 * g(u, 0, .2) * g(v, -.78, .1) - .06 * g(abs(u), .36, .18) * g(v, .13, .11)
            G[i, j] = (x - a * u, y + d * math.sqrt(max(0, 1 - min(1, u * u + v * v) ** 1.15)) + a * f * k, z + b * v)
            T[i, j] = ((n % 4 + .5 + .48 * u) / 4, 1 - (n // 4 + .5 - .48 * v) / 3)
    p.malha("rosto_gesso", G, T)


@peca("prateleira_rostos")
def prateleira_rostos(p):
    """Doze moldes, um por hóspede: o primeiro tem o rosto inteiro, o último já não tem nada. Embaixo, o suporte vazio do décimo terceiro."""
    m = "mogno"
    for s in (-1, 1):
        p.caixa(m, *sorted((s * 3.85, s * 4.0)), -.9, .82, 0, 9.0, .03, veio=Z)
    for z in (.35, 2.55, 4.72, 6.89, 8.86):
        p.caixa(m, -3.85, 3.85, -.86, .80, z, z + .13, .02, "x- x+", veio=X)
    p.placa("madeira_velha", -3.85, 3.85, .35, 8.9, -.80, veio=X)
    n = 0
    for lin, z in enumerate((7.02, 4.85, 2.68)):
        for c in range(4):
            x = 2.82 - 1.88 * c  # de quem olha: da esquerda para a direita
            rosto_gesso(p, x, -.42, z + .98, n)
            p.torno("ferro", [(.34, 0), (.34, .05), (.06, .08), (.05, .30)], (x, -.30, z), Z, 8)
            p.placa("latao", x - .34, x + .34, z - .125, z - .02, .81)
            n += 1
    p.torno("ferro", [(.40, 0), (.40, .06), (.07, .09), (.06, 1.10)], (0, -.2, .48), Z, 10)
    p.tubo("ferro", [(.50 * math.sin(a), -.2 + .02, 1.36 + .62 * math.cos(a)) for a in np.linspace(.5, 2 * math.pi - .5, 11)], .035, 5)
    p.placa("latao", -.5, .5, .36, .47, .81)
    for x, h, t in ((-3.2, .9, "#8E8A7C"), (-2.5, .7, "#A9A08A"), (2.4, 1.0, "#8E8A7C"), (3.1, .75, "#B7AE96")):  # potes de gesso
        with p.cor(t):
            p.torno("porcelana", [(.30, 0), (.32, h * .8), (.24, h * .86), (.24, h), (0, h)], (x, -.2, .48), Z, 10)


@peca("mascara_gesso")
def mascara_gesso(p):
    """Molde solto em pé num suportinho: pista de mão."""
    rosto_gesso(p, 0, -.18, .98, 0, .52, .74, .46, FINO)
    with p.cor("#D8D1C0"), p.em(rot(Z, 180)):
        p.placa("reboco", -.34, .34, .50, 1.46, .19)
    p.torno("mogno", [(.42, 0), (.42, .10), (.30, .16), (.10, .18), (.08, .42)], (0, 0, 0), Z, 14)


@peca("mesa_exame")
def mesa_exame(p):
    """Mesa de exame com vão livre embaixo (esconderijo, colisão cama): estofado verde rachado, cintas e o aro que segurava o rosto."""
    for x in (-1.75, 1.75):
        for y in (-3.7, 3.7):
            p.tubo("cromado", [(x, y, .42), (x, y, 2.7)], .11, 8, False)
            p.torno("borracha", [(0, -.09), (.22, -.09), (.22, .09), (0, .09)], (x, y, .22), X, 10)
            p.caixa("cromado", x - .12, x + .12, y - .10, y + .10, .30, .50, .02)
    p.caixa("inox", -2.05, 2.05, -4.05, 4.05, 2.62, 2.80, .04)
    with p.cor("#8A967A"):  # lona, não couro: couro tingido fica preto na tela do celular
        p.macia("lona", -1.95, 1.95, -2.5, 3.95, 2.80, 3.24, .16, .04, 2, "z-")
        p.macia("lona", -1.2, 1.2, -3.95, -2.62, 2.80, 3.40, .20, .05, 1, "z-")
    for y in (1.9, -.7):  # cintas
        p.caixa("couro", -2.12, 2.12, y - .17, y + .17, 3.22, 3.30, .02, "z-", veio=X)
        for s in (-1, 1):
            p.caixa("couro", *sorted((s * 2.06, s * 2.14)), y - .17, y + .17, 2.2, 3.28, .02)
        p.perfil("latao", [(.36, y - .22, 3.33), (.36, y + .22, 3.33), (-.06, y + .22, 3.33), (-.06, y - .22, 3.33)], [(-.03, 0), (0, .04), (.03, 0)], Z, fechado=True)
    p.tubo("cromado", [(-1.75, -4.0, 2.8), (-1.75, -4.0, 4.86), (1.75, -4.0, 4.86), (1.75, -4.0, 2.8)][:2], .07, 7, False)
    p.tubo("cromado", [(1.75, -4.0, 2.8), (1.75, -4.0, 4.86)], .07, 7, False)
    p.tubo("cromado", [(-1.75, -4.0, 4.86), (1.75, -4.0, 4.86)], .07, 7)
    aro = [(.72 * math.cos(a), -3.2, 4.20 + .90 * math.sin(a) * .62) for a in np.linspace(0, 2 * math.pi, 21)[:-1]]
    p.tubo("cromado", aro, .05, 6, False, True)
    for s in (-1, 1):
        cano(p, "cromado", [(s * .72, -3.2, 4.20), (s * 1.5, -3.2, 4.20), (s * 1.5, -4.0, 4.45)], .045, 6, .2)
        p.torno("latao", [(.13, -.08), (.13, .08)], (s * 1.02, -3.2, 4.20), X, 8)
    n, k = 9, 9  # lençol caído de um lado: tampa parte do vão
    G = np.zeros((n, k, 3))
    for i in range(n):
        for j in range(k):
            u, v = i / (n - 1), j / (k - 1)
            y = .2 + 3.3 * u + .10 * math.sin(5 * v)
            G[i, j] = ((1.0 + 1.12 * min(1, v * 2.2)) if v < .46 else 2.14 + .10 * math.sin(7 * u + 3 * v), y, 3.31 if v < .40 else 3.31 - 2.25 * ((v - .40) / .60) + .07 * math.sin(6 * u))
    with p.cor("#C2BAA8"):
        p.malha("linho", G, None, dupla=.03, inverte=True)


@peca("luz_cirurgica")
def luz_cirurgica(p):
    """Foco de teto com sete lentes, num braço articulado. LuzVidro = as lentes."""
    p.torno("cromado", [(.16, -.55), (.50, -.45), (.62, -.12), (.62, 0)], (1.6, 0, 0), Z, 14)
    p.tubo("cromado", [(1.6, 0, -.5), (1.6, 0, -1.7)], .14, 9, False)
    p.torno("cromado", [(0, -.26), (.26, -.26), (.26, .26), (0, .26)], (1.6, 0, -1.8), Y, 10)
    p.tubo("cromado", [(1.6, 0, -1.8), (.1, 0, -2.9)], .11, 8, False)
    p.torno("cromado", [(0, -.24), (.24, -.24), (.24, .24), (0, .24)], (.1, 0, -2.95), Y, 10)
    with p.em(mov(-.2, 0, -3.35), rot(Y, 9)):
        with p.cor("#D5D8CF"):
            p.torno("metal_pintado", [(2.45, -.62), (2.50, -.52), (2.42, -.30), (1.70, .06), (.70, .32), (0, .36)], (0, 0, 0), Z, 24)
            p.torno("metal_pintado", [(0, -.50), (2.30, -.50), (2.45, -.62)], (0, 0, 0), Z, 24)
        for k in range(7):
            a = math.pi * 2 * k / 6
            x, y = (0, 0) if k == 6 else (1.48 * math.cos(a), 1.48 * math.sin(a))
            p.torno("cromado", [(.44, -.62), (.60, -.66), (.64, -.50)], (x, y, 0), Z, 12)
            with p.como("LuzVidro"):
                p.torno("luz", [(0, -.72), (.26, -.69), (.46, -.60)], (x, y, 0), Z, 12)
        p.tubo("cromado", [(0, 0, -.7), (0, 0, -1.35)], .07, 7)
        for s in (-1, 1):
            cano(p, "cromado", [(s * 2.4, -.5, -.5), (s * 2.85, -.5, -.6), (s * 2.85, .5, -.6), (s * 2.4, .5, -.5)], .045, 6, .16, 2)


def frasco(p, x, y, z, r, h, tom, seg=9):
    with p.cor(tom):
        p.torno("vidro_sujo", [(r, 0), (r, h * .62), (r * .38, h * .74), (r * .38, h * .92), (r * .46, h * .94), (0, h * .94)], (x, y, z), Z, seg)
    p.torno("madeira_velha", [(r * .34, h * .90), (r * .40, h), (0, h)], (x, y, z), Z, 6)


@peca("bancada_lab")
def bancada_lab(p):
    """Bancada do hoteleiro que queria um hóspede perfeito: microscópio, frascos âmbar, bico de gás, balde de gesso e anotações."""
    m = "mogno"
    p.caixa(m, -4.4, 4.4, -1.5, 1.4, 0, .30, .02, "z- z+")
    vaos = [(-4.2, -1.55, .42, 2.95), (-1.35, 1.35, 1.95, 2.95), (-1.35, 1.35, .42, 1.78), (1.55, 4.2, .42, 2.95)]
    frente(p, m, -4.5, 4.5, .30, 3.1, 1.45, vaos, .5)
    for x, n in ((-4.5, -X), (4.5, X)):
        vira(p, m, [(x, -1.6, .30), (x, 1.45, .30), (x, 1.45, 3.1), (x, -1.6, 3.1)], n, veio=Z)
    for a, b in ((-4.17, -1.58), (1.58, 4.17)):
        p.quadro(m, [a, (a + b) / 2, b], [.45, 2.92], 1.44, .26, .30, RASA)
        for s in (-1, 1):
            p.torno("latao", [(.05, 0), (.10, .08), (.09, .14), (0, .17)], ((a + b) / 2 + s * .16, 1.47, 1.9), Y, 8)
    gaveta(p, "Gaveta", -1.32, 1.32, 1.98, 2.92, 1.45, 1.6, m, RASA, "gota")
    p.quadro(m, [-1.32, 1.32], [.45, 1.75], 1.44, .26, .24, RASA)
    with p.cor("#3B3F3C"):
        p.caixa("marmore", -4.65, 4.65, -1.65, 1.6, 3.1, 3.30, .04, "z-")
    for s in (-1, 1):  # estante dos frascos
        p.caixa(m, *sorted((s * 4.3, s * 4.45)), -1.6, -.75, 3.3, 6.1, .02, veio=Z)
    for z in (4.55, 5.95):
        p.caixa(m, -4.3, 4.3, -1.6, -.75, z, z + .10, .015, "x- x+", veio=X)
    p.placa("madeira_velha", -4.3, 4.3, 3.3, 6.05, -1.58, veio=X)
    r, tons = p.r, ("#8A5A24", "#6E7F5A", "#9A6A2C", "#55695E", "#A9A58E")
    x = -4.0
    while x < 4.0:
        w = r.uniform(.17, .27)
        frasco(p, x + w, -1.15 + r.uniform(-.1, .1), 4.65, w, r.uniform(.72, 1.15), tons[r.randrange(5)], 8)
        x += 2 * w + r.uniform(.12, .42)
    x0, y0 = 2.6, .15  # microscópio
    with p.em(mov(x0, y0, 3.30), rot(Z, 158)):
        p.caixa("ferro", -.42, .42, -.55, .55, 0, .14, .04, "z-")
        cano(p, "ferro", [(0, -.40, .10), (0, -.46, .9), (0, -.05, 1.45)], .11, 8, .4)
        p.caixa("ferro", -.36, .36, -.30, .42, .62, .70, .02)
        with p.em(mov(0, .06, 1.25), rot(X, 18)):
            p.torno("latao", [(.06, -.46), (.09, -.42), (.09, -.25), (.17, -.22), (.17, .55), (.12, .58), (.12, .92), (.16, .95), (.16, 1.05), (0, 1.06)], (0, 0, 0), Z, 11)
        p.torno("latao", [(0, -.34), (.13, -.34), (.13, .34), (0, .34)], (0, -.36, 1.0), X, 10)
    p.torno("latao", [(.30, 0), (.28, .08), (.08, .12), (.07, .72), (.10, .76), (0, .76)], (-.9, .2, 3.30), Z, 10)  # bico de gás
    p.tubo("borracha", [(-.95, .0, 3.36), (-1.4, -.35, 3.35), (-1.2, -.68, 3.35)], .045, 5)
    p.torno("porcelana", [(.42, 0), (.50, .05), (.80, .55), (.86, .60), (.78, .56), (.46, .10), (0, .09)], (-2.55, .25, 3.30), Z, 14)  # tigela de gesso
    p.torno("porcelana", [(.70, .42), (.35, .46), (0, .47)], (-2.55, .25, 3.30), Z, 12)
    p.tubo("ferro", [(-2.35, .35, 3.72), (-1.85, .75, 4.25)], .035, 5)
    with p.em(mov(.65, .45, 3.30), rot(Z, -12)):  # caderno aberto
        for s in (-1, 1):
            G = np.zeros((5, 2, 3))
            for i in range(5):
                u = i / 4
                G[i, 0], G[i, 1] = (s * .78 * u, -.52, .03 + .11 * math.sin(u * 2.7) + .02), (s * .78 * u, .52, .03 + .11 * math.sin(u * 2.7) + .02)
            p.malha("papel_velho", G, None, inverte=s < 0)
        p.caixa("couro", -.82, .82, -.56, .56, 0, .035, .01, "z-")
    for i in range(3):
        with p.em(mov(-.2 + .5 * i, 1.1, 3.308 + .008 * i), rot(Z, 20 * i - 25)):
            p.chao("papel_velho", -.32, .32, -.42, .42, 0)


def uniforme(p, z0):
    """Casaco de mensageiro boiando vazio: tronco, gola, duas mangas e os botões."""
    n, k = 16, 8
    G = np.zeros((n + 1, k, 3))
    for i in range(n + 1):
        a = 2 * math.pi * (i % n) / n
        for j in range(k):
            v = j / (k - 1)
            w = .58 + .24 * math.sin(min(1, v * 1.15) * math.pi * .62) - .50 * max(0, v - .86) / .14
            f = .34 + .06 * math.sin(v * 3) - .16 * max(0, v - .86) / .14
            G[i, j] = (w * math.cos(a) * (1 + .05 * math.sin(3 * a + 5 * v)), f * math.sin(a) + .06 * math.sin(2 * v), z0 + 2.7 * v + .07 * math.sin(3 * a) * (1 - v))
    with p.cor("#8A3A44"):
        p.malha("lona", G, None, dupla=.02)
        for s in (-1, 1):
            C = [(s * .66, 0, z0 + 2.36), (s * 1.05, .12, z0 + 1.75), (s * 1.12, .34, z0 + 1.0), (s * .90, .62, z0 + .45)]
            p.tubo("lona", C, .2, 8, True, raios=[.24, .22, .19, .20])
    for s in (-1, 1):
        for i in range(5):
            p.torno("latao", [(.055, 0), (.045, .03), (0, .04)], (s * .20, .37 + .05 * math.sin(i), z0 + .55 + .42 * i), Y, 6)
        p.caixa("latao", *sorted((s * .42, s * .92)), -.16, .16, z0 + 2.46, z0 + 2.53, .02)


@peca("tanque_vidro", "tanque_vidro_b")
def tanque_vidro(p):
    """Tanque de vidro com o uniforme do mensageiro boiando vazio; _b = quebrado por dentro, sem nada."""
    b = p.chave.endswith("_b")
    p.torno("ferro", [(2.4, 0), (2.4, .35), (2.2, .45), (2.2, 1.6), (2.4, 1.7), (2.4, 2.0), (2.05, 2.08), (1.9, 2.08)], (0, 0, 0), Z, 24)
    p.torno("ferro", [(1.9, 9.3), (2.05, 9.3), (2.4, 9.38), (2.4, 9.75), (2.1, 9.95), (1.0, 10.3), (.5, 10.36), (0, 10.36)], (0, 0, 0), Z, 24)
    p.torno("ferro", [(0, 9.24), (1.9, 9.24), (1.9, 9.32)], (0, 0, 0), Z, 24)  # tampa por dentro
    p.torno("ferro", [(1.9, 2.06), (0, 2.06)], (0, 0, 0), Z, 24)  # fundo
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p.tubo("ferro", [(2.2 * math.cos(a), 2.2 * math.sin(a), 1.9), (2.2 * math.cos(a), 2.2 * math.sin(a), 9.5)], .085, 7, False)
    mostrador(p, .85, 2.2, 1.05, .34, 60)
    volante(p, "ferro", vec(-.75, 2.45, 1.05), Y, .34, 4, 12)
    p.tubo("ferro", [(-.75, 2.1, 1.05), (-.75, 2.45, 1.05)], .07, 6, False)
    p.placa("latao", -.2, .42, .72, 1.02, 2.215)
    cano(p, "ferro", [(.9, -.6, 10.1), (.9, -.6, 11.0), (.9, -2.3, 11.0)], .16, 8, .35)
    cano(p, "ferro", [(-1.9, -1.0, .9), (-2.35, -1.6, .9), (-2.35, -2.2, .9)], .14, 8, .2)
    with p.cor("#7E9C86"):
        if not b:
            p.torno("vidro_sujo", [(1.88, 2.08), (1.88, 9.3)], (0, 0, 0), Z, 24)
            with p.como("LuzAgua"):
                p.torno("luz", [(0, 8.70), (1.80, 8.70), (1.80, 8.72), (0, 8.72)], (0, 0, 0), Z, 20)  # a flor da água, vista de cima e de baixo
        else:
            with p.como("LuzAgua"):  # a lâmpada de dentro ainda pisca
                p.torno("luz", [(0, 9.14), (.45, 9.16), (.55, 9.24)], (0, 0, 0), Z, 10)
            r = p.r
            alt = [2.6 + 2.2 * abs(math.sin(k * 1.7)) + r.uniform(0, 1.1) for k in range(24)]
            for k in range(24):
                a0, a1 = 2 * math.pi * k / 24, 2 * math.pi * (k + 1) / 24
                P = [(1.88 * math.cos(a0), 1.88 * math.sin(a0), 2.08), (1.88 * math.cos(a1), 1.88 * math.sin(a1), 2.08), (1.88 * math.cos(a1), 1.88 * math.sin(a1), alt[(k + 1) % 24]), (1.88 * math.cos(a0), 1.88 * math.sin(a0), alt[k])]
                p.poly("vidro_sujo", P)
                p.poly("vidro_sujo", [tuple(np.array(q) * (.985, .985, 1)) for q in P[::-1]])
                if k % 3 == 0:  # cacos ainda presos em cima
                    h = r.uniform(.5, 1.8)
                    p.poly("vidro_sujo", [P[1][:2] + (9.3,), P[0][:2] + (9.3,), tuple((np.array(P[0][:2]) + P[1][:2]) / 2) + (9.3 - h,)][::-1])
            for k in range(14):
                a, d = r.uniform(0, 6.28), r.uniform(1.9, 2.38)
                with p.em(mov(d * math.cos(a), d * math.sin(a), .02 + .01 * k), rot(Z, r.uniform(0, 360))):
                    p.poly("vidro_sujo", [(-.22, -.12, 0), (.26, -.05, .01), (-.02, .24, .01)])
    if not b:
        with p.em(mov(0, 0, 4.0), rot(Y, 5), rot(Z, 24)):
            uniforme(p, 0)
        with p.em(mov(.35, .2, 7.55), rot(X, 24), rot(Y, -14)), p.cor("#8A3A44"):  # quepe
            p.torno("lona", [(.46, 0), (.50, .05), (.44, .40), (0, .46)], (0, 0, 0), Z, 14)
            p.torno("lona", [(0, .02), (.46, 0)][::-1], (0, 0, 0), Z, 14)


@peca("camera_retrato")
def camera_retrato(p):
    """Máquina de retrato de fole num tripé, apontada para +y, com o pano preto jogado atrás."""
    c = vec(0, -.2, 5.05)
    for a in (90, 210, 330):
        x, y = math.cos(math.radians(a)), math.sin(math.radians(a))
        for s in (-1, 1):
            t = vec(-y, x, 0) * .10 * s
            p.tubo("mogno", [tuple(vec(.16 * x, -.2 + .16 * y, 4.3) + t), tuple(vec(1.05 * x, -.2 + 1.25 * y, 1.5) + t * .7)], .055, 5)
        p.tubo("mogno", [(.92 * x, -.2 + 1.1 * y, 1.95), (1.32 * x, -.2 + 1.62 * y, 0)], .06, 5)
        p.torno("latao", [(.09, -.07), (.09, .07)], (1.0 * x, -.2 + 1.2 * y, 1.7), Z, 7)
    p.torno("latao", [(.42, 4.24), (.42, 4.36), (.12, 4.40)], (0, -.2, 0), Z, 12)
    p.caixa("mogno", -.70, .70, -1.55, 1.15, 4.40, 4.55, .03, veio=Y)
    p.caixa("mogno", -.82, .82, -1.50, -1.15, 4.55, 6.15, .04, veio=Z)
    p.caixa("mogno", -.66, .66, .80, 1.02, 4.55, 5.95, .04, veio=Z)
    n = 13  # fole
    G = np.zeros((5, n, 3))
    for j in range(n):
        v = j / (n - 1)
        w, h = (.74 - .16 * v) * (1 if j % 2 else .84), (.74 - .14 * v) * (1 if j % 2 else .84)
        for i, (a, b) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))):
            G[i, j] = (a * w, -1.15 + 1.95 * v, 5.32 + b * h)
    with p.cor("#C08A80"):
        p.malha("couro", G, None, inverte=True)
    p.torno("latao", [(.36, 0), (.36, .10), (.30, .14), (.30, .55), (.40, .60), (.40, .80), (.33, .80), (.30, .60)], (0, 1.02, 5.3), Y, 14)
    with p.cor("#3E4A52"):
        p.torno("vidro_sujo", [(.31, .62), (0, .70)], (0, 1.02, 5.3), Y, 12)
    m, k = 9, 9
    G = np.zeros((m, k, 3))
    for i in range(m):
        u = i / (m - 1) * 2 - 1
        for j in range(k):
            v = j / (k - 1)
            y = -.95 - .95 * min(1, v * 2.2) - .10 * math.sin(5 * u) * v
            G[i, j] = (u * (.86 + .22 * v) + .06 * math.sin(6 * v), y, 6.22 - .25 * u * u * (1 - v) - 2.7 * max(0, v - .30) / .70 + .05 * math.sin(6 * u))
    with p.cor("#5E5862"):
        p.malha("lona", G, None, dupla=.03)


@peca("cadeira_retrato")
def cadeira_retrato(p):
    """Cadeira de pose com o apoio de ferro que prendia a cabeça do hóspede durante o retrato."""
    m = "mogno"
    for s in (-1, 1):
        p.caixa(m, *sorted((s * 1.18, s * 1.40)), 1.05, 1.27, 0, 3.5, .03, veio=Z)
        p.caixa(m, *sorted((s * 1.18, s * 1.40)), -1.27, -1.05, 0, 5.0, .03, veio=Z)
        p.caixa(m, *sorted((s * 1.12, s * 1.48)), -1.2, 1.40, 3.40, 3.56, .05, veio=Y)
        p.caixa(m, *sorted((s * 1.24, s * 1.34)), -1.05, 1.05, .62, .78, .02, "y- y+", veio=Y)
        p.caixa("couro", *sorted((s * 1.08, s * 1.52)), .2, .5, 3.30, 3.64, .03)  # cinta do braço
    for y in (1.14, -1.16):
        p.caixa(m, -1.18, 1.18, y - .06, y + .06, 1.62, 1.92, .02, "x- x+", veio=X)
    with p.cor("#E0A898"):
        p.macia("couro", -1.2, 1.2, -1.1, 1.25, 1.86, 2.22, .14, .05, 2, "z-")
        with p.em(mov(0, -1.02, 2.3), rot(X, 5)):
            p.macia("couro", -1.12, 1.12, -.10, .16, 0, 2.55, .12, .05, 2, "y-")
    p.caixa(m, -1.40, 1.40, -1.30, -1.08, 4.80, 5.12, .04, veio=X)
    p.torno("ferro", [(.62, 0), (.62, .08), (.16, .16), (.09, .22), (.09, 5.9), (0, 5.95)], (0, -1.62, 0), Z, 10)
    p.torno("latao", [(.15, 5.25), (.15, 5.55)], (0, -1.62, 0), Z, 8)
    p.tubo("ferro", [(0, -1.62, 5.4), (0, -1.0, 5.4)], .06, 6, False)
    p.tubo("ferro", [(.52 * math.sin(a), -.62 - .42 * math.cos(a), 5.4 + .10 * math.cos(a)) for a in np.linspace(-1.9, 1.9, 11)], .045, 6)
    for s in (-1, 1):
        p.torno("borracha", [(0, 0), (.13, .02), (.13, .10), (0, .12)], (s * .52, -.46, 5.38), X * -s, 8)
