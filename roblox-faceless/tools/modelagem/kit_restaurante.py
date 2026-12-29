"""kit_restaurante.py — restaurante do hotel: mesas postas, o banquete de treze lugares, piano e serviço. Story: FACELESS-KIT-2"""
import math

import numpy as np

from kit_base import *
from kit_paredes import ALMOFADA
from kit_portas import LISA, batente, cantos
from kit_util import *

PRETO = "#4E474C"  # laca escura sobre o mogno
CERA = "#E4D4AC"


def prato(p, x, y, z, R=.42, seg=14, mat="porcelana"):
    p.torno(mat, [(R * .55, 0), (R, .07), (R * .985, .085), (R * .66, .035), (0, .03)], (x, y, z), Z, seg)


def taca(p, x, y, z, h=.72, seg=8, tomba=None):
    k = h / .72
    M = [mov(x, y, z)] if tomba is None else [mov(x, y, z + .13 * k), rot(Z, tomba), rot(X, -84)]
    with p.em(*M):
        p.torno("vidro_sujo", [(.15 * k, 0), (.03 * k, .03 * k), (.025 * k, .30 * k), (.11 * k, .40 * k), (.145 * k, .55 * k), (.125 * k, .72 * k)], (0, 0, 0), Z, seg)


def talheres(p, x, y, z, giro):
    """Garfo e faca dos dois lados do prato; o comensal fica em +y do sistema girado."""
    with p.em(mov(x, y, z), rot(Z, giro)):
        for sx in (-1, 1):
            c = sx * .58
            p.caixa("cromado", c - .02, c + .02, -.02, .36, 0, .022, 0, "z-")
            p.caixa("cromado", c - (.05 if sx < 0 else .032), c + (.05 if sx < 0 else .032), -.34, -.02, 0, .016, 0, "z-")


def guardanapo(p, x, y, z, seg=9):
    p.torno("linho", [(.20, 0), (.15, .16), (.09, .34), (.015, .50)], (x, y, z), Z, seg, ondas=(3, -.25))


def cloche(p, x, y, z, R=.62, seg=16):
    with p.em(mov(x, y, z)):
        p.torno("cromado", [(R * 1.02, 0), (R * 1.12, .02), (R * 1.10, .05), (R, .07), (R * .985, .20), (R * .90, .42), (R * .70, .63), (R * .40, .77), (R * .10, .82), (R * .08, .90), (R * .15, .97), (R * .10, 1.04), (0, 1.06)], (0, 0, 0), Z, seg)


def curva3(P, n=5):
    """Bezier cúbica pelos 4 pontos de controle."""
    P = np.asarray(P, float)
    t = np.linspace(0, 1, n + 1)[:, None]
    return (1 - t) ** 3 * P[0] + 3 * (1 - t) ** 2 * t * P[1] + 3 * (1 - t) * t ** 2 * P[2] + t ** 3 * P[3]


def vela_gasta(p, q, c, r=.06, seg=5):
    with p.cor(CERA):
        p.torno("porcelana", [(r * 1.35, 0), (r, .08), (r * .98, c), (0, c - .03)], q, Z, seg)
    p.tubo("borracha", [vec(*q) + Z * (c - .02), vec(*q) + vec(.01, 0, c + .06)], .008, 3)


def candelabro(p, x, y, z, bracos=4, giro=0, seg=8):
    with p.em(mov(x, y, z), rot(Z, giro)):
        p.torno("latao", [(.44, 0), (.44, .05), (.32, .10), (.12, .17), (.07, .34), (.13, .46), (.06, .58), (.05, 1.02), (.12, 1.12), (.05, 1.24), (.05, 1.62)], (0, 0, 0), Z, seg)
        bocas = [vec(0, 0, 1.62)]
        for k in range(bracos):
            a = 2 * math.pi * k / bracos + .4
            d = vec(math.cos(a), math.sin(a), 0)
            p.tubo("latao", curva3([Z * 1.10, d * .30 + Z * .72, d * .80 + Z * .86, d * .78 + Z * 1.30], 5), .036, 4, False)
            bocas.append(d * .78 + Z * 1.30)
        for i, q in enumerate(bocas):
            p.torno("latao", [(.045, -.02), (.16, .05), (.07, .06), (.075, .13), (.05, .13)], q, Z, 6)
            vela_gasta(p, q + Z * .10, (.62, .30, .48, .18, .40)[i % 5])


def pano(p, G, semente=1):
    """Grade de pontos i = volta (anti-horária vista de cima), j = descendo: face para fora e verso afastado."""
    p.malha("linho", G, None, inverte=True, dupla=.025)


def toalha_redonda(p, R, z, cai, nt=64, semente=3, puxa=(0, 0), topo=True):
    f = ruga(semente, .02, 1.3)
    ts = (.10, .32, .56, .80, 1.0)
    T, Q = np.zeros((nt + 1, 4, 3)), np.zeros((nt + 1, len(ts) + 1, 3))
    for i in range(nt + 1):
        a = 2 * math.pi * (i % nt) / nt
        c, s = math.cos(a), math.sin(a)
        for j, k in enumerate((0, .45, .82, 1)):
            x, y = R * k * c, R * k * s
            T[i, j] = (x, y, z + (f(x, y) if k < 1 else 0))
        Q[i, 0] = T[i, 3]
        h = cai + .40 * math.sin(2 * a) ** 2 + puxa[0] * math.cos(a - puxa[1])
        for j, t in enumerate(ts):
            onda = .15 * math.cos(13 * a + .8 * math.sin(3 * a)) + .07 * math.cos(22 * a + 1.3)
            r = R + .05 + .07 * min(1, t * 6) + t ** .8 * (onda * .8 + .12 + .06 * math.sin(2 * a) ** 2)
            Q[i, j + 1] = (r * c, r * s, z - .04 * min(1, t * 10) - h * t + .03 * math.cos(13 * a) * t)
    if topo:
        p.malha("linho", T, np.stack([T[..., 0], T[..., 1]], -1) / 4, inverte=True)
    pano(p, Q)


@peca("mesa_jantar", "mesa_jantar_b")
def mesa_jantar(p):
    """Mesa redonda com toalha até quase o chão: dá para se esconder embaixo (vão livre de 2,8)."""
    dano, r, z = p.chave.endswith("_b"), p.r, 3.0
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p.torno("mogno", [(.09, 0), (.12, .10), (.08, .22), (.11, .9), (.16, 2.2), (.16, z - .1)], (1.75 * math.cos(a), 1.75 * math.sin(a), 0), Z, 7, veio=True)
    p.torno("madeira_velha", [(0, z - .12), (2.42, z - .12), (2.42, z - .01)], (0, 0, 0), Z, 20)
    if dano:
        with p.cor("#B7A88E"):
            toalha_redonda(p, 2.44, z, 1.75, semente=11, puxa=(.62, 2.2))
    else:
        toalha_redonda(p, 2.44, z, 2.22)
    z += .02
    for k in range(4):
        if dano and k == 1:
            continue
        g = 90 * k + (r.uniform(-14, 14) if dano else 0)
        with p.em(rot(Z, g), mov(0, 1.62, z)):
            if dano and k == 2:  # prato partido em dois
                for s, dx, gi in ((1, .10, 8), (-1, -.12, -17)):
                    with p.em(mov(dx, 0, 0), rot(Z, gi)):
                        p.torno("porcelana", [(.24, 0), (.44, .07), (.434, .085), (.29, .035), (0, .03)], (0, 0, 0), Z, 8, -90 if s > 0 else 90, 90 if s > 0 else 270)
            else:
                prato(p, 0, 0, 0, .46)
                if not dano:
                    prato(p, 0, 0, .06, .32, 12)
                    guardanapo(p, 0, 0, .10)
            talheres(p, 0, .02, 0, r.uniform(-6, 6) if not dano else r.uniform(-30, 30))
            taca(p, .62, -.56, 0, .74, 8, r.uniform(0, 360) if dano and k != 3 else None)
    p.torno("latao", [(.40, 0), (.42, .03), (.36, .06), (.10, .08), (.08, .16), (.12, .20), (.09, .22)], (0, 0, z), Z, 12)
    vela_gasta(p, (0, 0, z + .20), .34 if dano else .62, .075, 8)


@peca("cadeira_jantar", "cadeira_jantar_b")
def cadeira_jantar(p):
    """Cadeira de restaurante com assento e medalhão estofados em vinho."""
    dano, m = p.chave.endswith("_b"), "mogno"
    for s in (-1, 1):
        ini = 1.05 if dano and s > 0 else 0
        p.torno(m, [q for q in [(.05, 0), (.08, .05), (.055, .12), (.10, .75), (.13, 1.30), (.09, 1.38), (.14, 1.48), (.14, 1.86)] if q[1] >= ini] if not ini else [(0, 1.02), (.12, 1.12), (.13, 1.30), (.09, 1.38), (.14, 1.48), (.14, 1.86)], (s * .86, .84, 0), Z, 8, veio=True)
        p.tubo(m, curva3([(s * .80, -1.02, 0), (s * .80, -.78, 1.0), (s * .80, -.78, 1.5), (s * .74, -.84, 2.5)], 6), .10, 7, raios=[.07, .085, .10, .115, .11, .10, .09])
    ex = [(-.86, -.86), (-.98, .94), (.98, .94), (.86, -.86)]
    volta(p, m, ex, 1.60, [(0, -.03), (.03, 0), (.24, 0), (.28, -.05)], True)
    p.chao("lona", -.86, .86, -.86, .92, 1.62, baixo=True)
    p.poly(m, [(*q, 1.85) for q in ex[::-1]], veio=X)  # tábua do assento
    with p.cor("#8A4A4C"):
        p.macia("tecido_cortina", -.88, .88, -.82, .90, 1.84, 2.16, .14, .09, 3, "z-")
        # medalhão: elipse estofada, inclinada para trás
        n, cz, a, b = 20, 3.42, .74, .92
        inc = lambda z: -.80 - .16 * (z - 2.4)
        for s_, bo in ((1, .16), (-1, .07)):
            G = np.zeros((n + 1, 4, 3))
            for i in range(n + 1):
                t = 2 * math.pi * i / n
                for j, k in enumerate((0, .5, .85, 1)):
                    x, z = a * k * math.cos(t), cz + b * k * math.sin(t)
                    G[i, j] = (x, inc(z) + s_ * (.03 + bo * (1 - k * k) ** .8), z)
            p.malha("tecido_cortina", G, inverte=s_ < 0)
    aro = [(a * 1.06 * math.cos(t), inc(cz + b * 1.06 * math.sin(t)), cz + b * 1.06 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 23)[:-1]]
    p.tubo(m, aro, .085, 7, False, True)
    p.torno(m, [(.05, 0), (.16, .05), (.10, .14), (0, .20)], (0, inc(4.48), 4.42), Z, 8)
    for s in (-1, 1):  # montantes que seguram o medalhão
        p.tubo(m, [(s * .74, -.84, 2.5), (s * .70, inc(2.86), 2.86)], .085, 7, False)
    p.tubo(m, [(-.70, -.83, 2.44), (0, -.87, 2.36), (.70, -.83, 2.44)], .06, 6, False)
    if dano:  # estofado aberto com a crina aparecendo
        with p.cor("#6E5A40"):
            p.torno("lona", [(.30, 0), (.22, .05), (.10, .09), (0, .10)], (.25, .20, 2.20), Z, 9, ondas=(5, .3))


def contorno(lx, ly, r, n):
    """Retângulo arredondado, anti-horário visto de cima, com n pontos igualmente espaçados (o último repete o primeiro)."""
    P = []
    for cx, cy, a0 in ((lx - r, ly - r, 0), (-lx + r, ly - r, 90), (-lx + r, -ly + r, 180), (lx - r, -ly + r, 270)):
        P += [(cx + r * math.cos(math.radians(a0 + t)), cy + r * math.sin(math.radians(a0 + t))) for t in np.linspace(0, 90, 7)]
    P = np.array(P + P[:1])
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
    q = np.linspace(0, d[-1], n + 1)
    return np.stack([np.interp(q, d, P[:, 0]), np.interp(q, d, P[:, 1])], -1), d[-1]


@peca("mesa_banquete")
def mesa_banquete(p):
    """Mesa posta para treze: seis de cada lado e um na cabeceira (+x), com a tampa de prata que se levanta (Tampa)."""
    r, z, LX, LY = p.r, 3.05, 7.55, 2.15
    for x in (-6.4, -2.1, 2.1, 6.4):
        for y in (-1.5, 1.5):
            p.torno("mogno", [(.10, 0), (.14, .12), (.09, .24), (.14, 1.1), (.18, 2.4), (.18, z - .1)], (x, y, 0), Z, 6, veio=True)
    p.poly("madeira_velha", [(-LX, -LY, z - .1), (-LX, LY, z - .1), (LX, LY, z - .1), (LX, -LY, z - .1)], veio=X)
    n = 76
    C, per = contorno(LX, LY, .32, n)
    f = ruga(5, .022, 1.5)
    xs, ys = np.linspace(-LX + .32, LX - .32, 17), np.linspace(-LY + .32, LY - .32, 5)
    G = np.array([[(x, y, z + (f(x, y) if 0 < j < 4 and 0 < i < 16 else 0)) for j, y in enumerate(ys)] for i, x in enumerate(xs)])
    p.malha("linho", G, G[..., :2] / 4)
    borda, _ = contorno(LX - .66, LY - .66, .001, n)  # a aba entra por baixo do tampo: rente ao canto vivo sobrava uma fresta triangular
    Q = np.zeros((n + 1, 6, 3))
    ts = (.10, .42, .74, 1.0)
    for i in range(n + 1):
        k = i % n
        x, y = C[k]
        u = 2 * math.pi * k / n
        fora = uni(vec(*(C[(k + 1) % n] - C[k - 1]), 0))
        fora = vec(fora[1], -fora[0], 0)
        canto = max(0, 1 - np.hypot(abs(x) - LX, abs(y) - LY) / 1.1)
        Q[i, 0], Q[i, 1] = (*borda[k], z - .03), (x, y, z)
        for j, t in enumerate(ts):
            onda = .11 * math.cos(17 * u + math.sin(5 * u)) + .04 * math.cos(25 * u + 2)
            q = vec(x, y, 0) + fora * (.04 + .05 * min(1, 6 * t) + t ** .8 * (onda * .8 + .08 + .18 * canto))
            Q[i, j + 2] = (q[0], q[1], z - .04 - (2.0 + .28 * canto + .05 * math.cos(9 * u)) * t)
    p.malha("linho", Q[:, :2], Q[:, :2, :2] / 4, inverte=True)
    pano(p, Q[:, 1:])
    zt = z + .02
    lugares = [(-6.15 + 2.32 * k, s * 1.42, 0 if s > 0 else 180) for s in (1, -1) for k in range(6)] + [(6.75, 0, -90)]
    for i, (x, y, g) in enumerate(lugares):
        with p.em(mov(x, y, zt), rot(Z, g)):
            prato(p, 0, 0, 0, .44, 10)
            talheres(p, 0, .02, 0, r.uniform(-4, 4))
            taca(p, .60, -.42, 0, .70, 6)
            p.poly("papel_velho", [(-.17, -.50, 0), (.17, -.50, 0), (.17, -.56, .20), (-.17, -.56, .20)][::-1])  # cartão com o nome
            p.poly("papel_velho", [(-.17, -.62, 0), (.17, -.62, 0), (.17, -.56, .20), (-.17, -.56, .20)])
            if i < 12:
                guardanapo(p, 0, 0, .04, 6)
    with p.como("Tampa"):
        cloche(p, 6.75, 0, zt + .05, .50, 18)
    for x, g in ((-4.3, 10), (0, 55), (4.3, 30)):
        candelabro(p, x, 0, zt, 4, g)


@peca("aparador")
def aparador(p):
    """Aparador com tampo de mármore, gavetas de talher e as bandejas de prata do serviço."""
    m = "mogno"
    for x in (-3.55, 3.55):
        p.torno(m, [(.12, 0), (.24, .08), (.26, .20), (.16, .32), (.20, .42)], (x, .72, 0), Z, 8, veio=True)
        p.caixa(m, x - .16, x + .16, -1.08, -.76, 0, .42, .02)
    pl = [(-3.88, -1.18), (-3.88, 1.0), (3.88, 1.0), (3.88, -1.18)]
    volta(p, m, pl, .40, [(0, 0), (.10, .03), (.16, .03), (.24, -.02), (.28, -.04)])
    p.poly(m, [(x, y, .40) for x, y in pl], veio=X)
    for s in (-1, 1):
        with p.em(mov(s * 3.84, -.09, 0), rot(Z, 90 if s < 0 else -90)):
            p.quadro(m, [-1.09, 1.09], [.66, 3.26], 0, .30, .30, ALMOFADA)
    vaos = [(-3.70 + 2.50 * k, -1.30 + 2.50 * k, 2.50, 3.10) for k in range(3)]
    p.placa(m, -3.84, 3.84, .66, 3.26, 1.0, [(-3.70, 3.70, .74, 2.40)] + vaos, veio=X)
    for a, b, c, d in vaos:
        gaveta(p, p.parte, a, b, c, d, 1.03, .5, m, npux=1)
    for k in range(4):
        a = -3.70 + 1.85 * k
        p.quadro(m, [a, a + 1.85], [.74, 2.40], .985, .26, .26, ALMOFADA)
        p.torno("latao", [(.05, 0), (.04, .08), (.09, .13), (.10, .18), (.05, .22), (0, .23)], (a + (1.62 if k % 2 == 0 else .23), .985, 1.62), Y, 6)
    with p.em(rot(Z, 180)):
        p.placa("madeira_velha", -3.84, 3.84, .4, 3.26, 1.18, veio=X)
    volta(p, m, [(-3.84, -1.18), (-3.84, 1.0), (3.84, 1.0), (3.84, -1.18)], 3.20, [(0, 0), (.05, .06), (.10, .10)])
    p.caixa("marmore", -4.0, 4.0, -1.2, 1.2, 3.30, 3.46, .045)
    P = [(-3.8, 3.46), (-3.8, 3.86)] + [(3.8 * u, 3.86 + .30 * math.cos(u * math.pi / 2) ** 2) for u in np.linspace(-.9, .9, 11)] + [(3.8, 3.86), (3.8, 3.46)]
    for y, s in ((-1.06, 1), (-1.18, -1)):
        c = vec(0, y, 3.5)
        for a, b in zip(P[:-1], P[1:]):
            vira(p, m, [c, vec(a[0], y, a[1]), vec(b[0], y, b[1])], Y * s, veio=X)
    for a, b in zip(P[:-1], P[1:]):
        vira(p, m, [(a[0], -1.18, a[1]), (b[0], -1.18, b[1]), (b[0], -1.06, b[1]), (a[0], -1.06, a[1])], Z if abs(b[0] - a[0]) > .01 else X * np.sign(a[0]), veio=X)
    for x, y, R in ((-2.55, .05, .74), (-.75, -.12, .62)):
        prato(p, x, y, 3.46, R * 1.35, 14, "cromado")
        cloche(p, x, y, 3.50, R, 12)
    for i in range(7):  # pilha de pratos
        prato(p, 1.05 + p.r.uniform(-.03, .03), .05 + p.r.uniform(-.03, .03), 3.46 + .07 * i, .48, 10)
    p.torno("porcelana", [(.30, 0), (.34, .05), (.30, .10), (.58, .30), (.66, .52), (.64, .60), (.60, .58), (.50, .34), (0, .24)], (2.35, -.05, 3.46), Z, 12)
    for i, q in enumerate(((3.25, .30), (3.42, -.05), (3.10, -.32))):
        with p.em(mov(*q, 3.46), rot(Z, 20 * i - 14)):
            p.macia("linho", -.32, .32, -.20, .20, 0, .10 + .03 * i, .04, .01, 1, "z-")


CAUDA = [(2.90, -2.55), (2.84, -3.05), (2.62, -3.48), (2.22, -3.78), (1.72, -3.86), (1.22, -3.70), (.82, -3.30), (.50, -2.72), (.14, -2.05), (-.42, -1.44),
         (-1.14, -1.00), (-1.86, -.66), (-2.42, -.26), (-2.76, .26), (-2.90, .90)]


@peca("piano")
def piano(p):
    """Piano de cauda aberto. O pianista senta em +y; graves em +x (lado reto, onde fica a dobradiça)."""
    r = p.r
    ex = [(-2.90, 2.55), (2.90, 2.55)] + CAUDA
    c0 = vec(1.0, -.4, 0)

    def leque(mat, P, z, cima, **k):
        for a, b in zip(P, P[1:] + P[:1]):
            vira(p, mat, [c0 + Z * z, vec(*a, z), vec(*b, z)], Z if cima else -Z, **k)
    dentro = [tuple(np.asarray(q) + (np.array([c0[0], c0[1]]) - q) * .045) for q in ex]
    with p.cor(PRETO):
        volta(p, "mogno", ex, 0, [(1.95, -.05), (2.0, 0), (2.94, 0), (3.02, .03), (3.08, 0)], True)
        leque("mogno", ex, 1.97, False)
        for (a, b), (c, d) in zip(zip(ex, ex[1:] + ex[:1]), zip(dentro, dentro[1:] + dentro[:1])):
            vira(p, "mogno", [(*a, 3.08), (*b, 3.08), (*d, 3.08), (*c, 3.08)], Z)
            vira(p, "mogno", [(*c, 3.08), (*d, 3.08), (*d, 2.55), (*c, 2.55)], c0 - vec(*(np.array(c) + d) / 2, 0))
    with p.cor("#D8B070"):
        leque("madeira_pintada", dentro, 2.56, True, veio=Y)
    # chapa de ferro dourada, barras e cordas
    with p.cor("#C9A25A"):
        p.caixa("latao", -2.72, 2.72, 1.30, 1.95, 2.62, 2.74, .03, "z-")
        for x, y1 in ((2.35, -3.0), (1.20, -3.2), (.10, -1.75), (-1.15, -.75)):
            p.caixa("latao", x - .06, x + .06, y1, 1.35, 2.66, 2.80, .02, "z-")
    with p.cor("#9A8A6A"):
        for k in range(30):
            x = -2.55 + 5.1 * k / 29
            borda = [q for q in dentro[2:]]
            y1 = min((abs(q[0] - x), q[1]) for q in borda)[1] + .25
            p.poly("cromado", [(x + .011, y1, 2.72), (x + .011, 1.40, 2.77), (x - .011, 1.40, 2.77), (x - .011, y1, 2.72)])
    # teclado
    with p.cor(PRETO):
        p.caixa("mogno", -2.90, 2.90, 2.50, 3.42, 1.95, 2.20, .04)
        for s in (-1, 1):
            p.caixa("mogno", s * 2.68 - .22, s * 2.68 + .22, 2.40, 3.40, 2.18, 2.72, .06, "z-")
        p.caixa("mogno", -2.46, 2.46, 3.30, 3.42, 2.18, 2.27, .02, "z-")
        with p.em(mov(0, 2.52, 2.42), rot(X, 12)):
            p.caixa("mogno", -2.46, 2.46, -.07, 0, 0, .66, .03)
    n = 36
    w = 4.92 / n
    for k in range(n):
        a, dz = -2.46 + w * k, (-.05 if k in (9, 22) else 0) + r.uniform(-.006, .006)
        if k == 27:
            continue  # tecla que falta
        t = "#F2E6CC" if k % 5 else "#D9C49A"
        with p.cor(t):
            p.poly("porcelana", [(a + .008, 2.56, 2.38 + dz), (a + w - .008, 2.56, 2.38 + dz), (a + w - .008, 3.27, 2.38 + dz), (a + .008, 3.27, 2.38 + dz)])
            p.poly("porcelana", [(a + w - .008, 3.27, 2.20), (a + .008, 3.27, 2.20), (a + .008, 3.27, 2.38 + dz), (a + w - .008, 3.27, 2.38 + dz)])
        if k % 7 not in (2, 6) and k < n - 1:
            p.caixa("borracha", a + w - .04, a + w + .04, 2.54, 2.98, 2.36, 2.47, 0, "z- y-")
    p.chao("borracha", -2.46, 2.46, 2.5, 3.3, 2.21)
    # estante de partitura
    with p.em(mov(0, 1.72, 3.05), rot(X, 14)):
        with p.cor(PRETO):
            p.caixa("mogno", -1.5, 1.5, -.05, .05, 0, 1.12, .04)
            p.caixa("mogno", -1.5, 1.5, .05, .22, 0, .06, .02)
        for x, g in ((-.42, 2), (.36, -5)):
            with p.em(mov(x, .07, .08), rot(Y, g)):
                p.placa("papel_velho", -.36, .36, 0, .96, 0)
    # tampa aberta, presa no lado reto
    tampa = [(-2.95, 1.45), (2.95, 1.45)] + [(x * 1.018, y * 1.012) for x, y in CAUDA]
    with p.cor(PRETO), p.em(mov(2.95, 0, 3.12), rot(Y, 33), mov(-2.95, 0, 0)):
        leque("mogno", tampa, 0, False, veio=Y)
        leque("mogno", tampa, .08, True, veio=Y)
        volta(p, "mogno", tampa, 0, [(0, 0), (.08, 0)], True)
        with p.em(mov(0, 0, .09)):
            p.caixa("mogno", -2.9, 2.9, .10, 1.40, 0, .07, .02, "z-")  # aba da frente dobrada por cima
    p.tubo("mogno", [(-2.35, .55, 3.05), (-1.50, .55, 6.0)], .05, 6)
    # pernas com rodízio e lira dos pedais
    for x, y in ((2.35, 2.05), (-2.35, 2.05), (1.75, -3.0)):
        with p.cor(PRETO):
            p.torno("mogno", [(.09, .22), (.17, .34), (.11, .46), (.16, .9), (.28, 1.45), (.30, 1.62), (.20, 1.72), (.34, 1.80), (.34, 1.97)], (x, y, 0), Z, 10, veio=True)
        p.torno("latao", [(0, -.07), (.13, -.07), (.13, .07), (0, .07)], (x, y, .13), X, 10)
        p.torno("latao", [(.07, .12), (.12, .22), (.10, .28)], (x, y, 0), Z, 8)
    with p.cor(PRETO):
        for x in (-.34, .34):
            p.tubo("mogno", curva3([(x, 1.7, 1.97), (x * 1.9, 1.7, 1.3), (x * .5, 1.7, 1.0), (x * 1.2, 1.7, .42)], 7), .055, 6, False)
        p.caixa("mogno", -.62, .62, 1.5, 1.9, .22, .46, .04)
    for x in (-.36, 0, .36):
        p.macia("latao", x - .09, x + .09, 1.84, 2.42, .24, .30, .03, 0, 1)


@peca("banco_piano")
def banco_piano(p):
    with p.cor(PRETO):
        for sx in (-1, 1):
            for sy in (-1, 1):
                p.torno("mogno", [(.07, 0), (.10, .10), (.07, .20), (.12, 1.1), (.16, 1.45), (.16, 1.6)], (sx * 1.35, sy * .55, 0), Z, 8, veio=True)
        volta(p, "mogno", ret(-1.62, 1.62, -.72, .72), 1.45, [(0, 0), (.22, 0), (.26, -.04)], True)
        p.chao("mogno", -1.62, 1.62, -.72, .72, 1.46, baixo=True)
    with p.cor("#7A3A34"):
        p.macia("couro", -1.58, 1.58, -.68, .68, 1.68, 1.98, .13, .05, 3, "z-")
    for x in np.linspace(-1.05, 1.05, 4):
        for y in (-.3, .3):
            p.torno("couro", [(.05, .02), (.03, .045), (0, .05)], (x, y, 1.985), Z, 6)


@peca("carrinho_servico")
def carrinho_servico(p):
    """Carrinho de chá: dois tampos entre tubos de latão, bandeja coberta e um bule."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 1.32, sy * .78
            p.torno("borracha", [(0, -.05), (.18, -.05), (.20, -.02), (.20, .02), (.18, .05), (0, .05)], (x, y, .20), Y, 11)
            p.tubo("latao", [(x, y, .34), (x, y, 2.86)], .05, 7, False)
            p.torno("latao", [(.09, .28), (.07, .40)], (x, y, 0), Z, 7)
    for z in (.92, 2.62):
        p.caixa("mogno", -1.40, 1.40, -.86, .86, z, z + .10, .03)
        trilho_ret(p, "latao", -1.32, 1.32, -.78, .78, z + .32, .035, 6, .10)
    for sy in (-1, 1):
        p.tubo("latao", curva3([(1.32, sy * .78, 2.82), (1.32, sy * .78, 3.30), (1.66, sy * .78, 3.36), (1.68, sy * .76, 3.36)], 5), .05, 7, False)
    p.tubo("latao", [(1.68, -.80, 3.36), (1.68, .80, 3.36)], .07, 8)
    z = 2.72
    prato(p, -.52, 0, z, .74, 18, "cromado")
    cloche(p, -.52, 0, z + .04, .56)
    with p.em(mov(.78, -.28, z)):  # bule
        p.torno("porcelana", [(.18, 0), (.30, .08), (.35, .24), (.27, .42), (.17, .48), (.18, .52), (.10, .58), (.03, .60), (.05, .66), (0, .69)], (0, 0, 0), Z, 13)
        p.tubo("porcelana", curva3([(-.30, 0, .16), (-.55, 0, .20), (-.50, 0, .42), (-.62, 0, .50)], 5), .05, 6, True, raios=[.07, .06, .05, .045, .04, .035])
        p.tubo("porcelana", curva3([(.26, 0, .42), (.60, 0, .48), (.56, 0, .10), (.31, 0, .14)], 6), .03, 5, False)
    for x, y in ((.60, .42), (1.06, .34)):
        prato(p, x, y, z, .22, 10)
        p.torno("porcelana", [(.07, 0), (.13, .10), (.15, .20), (.135, .20), (.11, .08), (0, .05)], (x, y, z + .05), Z, 10)
    for i, x in enumerate((-.8, .1, .85)):
        p.macia("linho", x - .36, x + .36, -.5, .5, 1.02, 1.30 + .10 * i, .06, .02, 1, "z-")


@peca("porta_cozinha")
def porta_cozinha(p):
    """Porta de vaivém da cozinha: sem fechadura, vigia redonda, chapa de empurrar e chapa de chutar gasta."""
    batente(p, "mogno", LISA, False, metal="cromado")
    with p.como("Folha"):
        with p.cor("#93A69B"):  # esmalte verde lavado de cozinha antiga
            for s in (0, 1):
                with p.em(rot(Z, 180 * s)):
                    p.placa("madeira_pintada", -2.35, 2.35, .05, 8.35, .15, [(-.5, .5, 5.7, 6.7)], veio=Z)
            cantos(p, "madeira_pintada", -2.35, 2.35, .05, 8.35, .15)
        for s in (0, 1):
            with p.em(rot(Z, 180 * s)):
                p.torno("cromado", [(.80, 0), (.80, .05), (.74, .10), (.58, .10), (.50, .04), (.50, -.14)], (0, .15, 6.2), Y, 22)
                for k in range(6):
                    a = math.radians(30 + 60 * k)
                    p.rebite("cromado", (.66 * math.cos(a), .25, 6.2 + .66 * math.sin(a)), .045)
                p.placa("vidro_sujo", -.52, .52, 5.68, 6.72, .02)
                p.caixa("inox", -2.24, 2.24, .15, .175, .12, 1.95, .015, "y-")
                for i in range(6):
                    for z in (.24, 1.83):
                        p.rebite("cromado", (-2.08 + i * .832, .175, z), .04)
                a, b = (-2.05, -1.40) if s == 0 else (1.40, 2.05)
                p.caixa("inox", a, b, .15, .175, 3.55, 5.15, .015, "y-")
                for x in (a + .12, b - .12):
                    for z in (3.68, 5.02):
                        p.rebite("cromado", (x, .175, z), .035)
        for z in (.75, 4.2, 7.65):  # dobradiças de mola: dois tambores
            for y in (-.17, .17):
                p.torno("ferro", [(0, -.42), (.075, -.42), (.075, .42), (0, .42)], (2.37, y, z), Z, 8)


@peca("passa_prato")
def passa_prato(p):
    """Janela de servir entre a cozinha e o salão, no vão da janela (origem no peitoril): balcão, persiana de aço meio
    descida, campainha e o espeto das comandas."""
    m = "mogno"
    for s in (0, 1):
        with p.em(rot(Z, 180 * s)):
            p.placa(m, -2.5, 2.5, 0, .98, .42, veio=X)
            p.quadro(m, [-2.5, 0, 2.5], [0, .98], .42, .22, .20, ALMOFADA)
            p.perfil(m, [(2.47, .42, 0), (2.47, .42, 6.97), (-2.47, .42, 6.97), (-2.47, .42, 0)], LISA, Y)
            p.placa("metal_pintado", -2.32, 2.32, 4.75, 6.85, .34)  # caixa da persiana
            for a, b, z0, z1 in ((-2.5, -2.32, .98, 6.99), (2.32, 2.5, .98, 6.99), (-2.32, 2.32, 6.84, 6.99)):  # vista: fecha entre a ombreira e a guarnição
                p.placa(m, a, b, z0, z1, .42, veio=Z if z1 - z0 > 1 else X)
    for x, n in ((-2.32, X), (2.32, -X)):
        vira(p, m, [(x, -.42, .98), (x, .42, .98), (x, .42, 6.9), (x, -.42, 6.9)], n, veio=Z)
        for y in (-.09, .09):  # trilho
            p.caixa("ferro", x - .10 if x > 0 else x, x if x > 0 else x + .10, y - .025, y + .025, 1.14, 4.75, 0)
    vira(p, "metal_pintado", [(-2.32, -.34, 4.75), (2.32, -.34, 4.75), (2.32, .34, 4.75), (-2.32, .34, 4.75)], -Z)
    p.caixa("inox", -2.7, 2.7, -.95, .95, .98, 1.12, .04)
    for y in (-.95, .95):  # nariz do balcão
        p.tubo("cromado", [(-2.7, y, 1.05), (2.7, y, 1.05)], .075, 8)
    n, z0 = 11, 2.45
    G = np.zeros((2, 4 * n + 1, 3))
    for j in range(4 * n + 1):  # lâminas arqueadas da persiana
        t, z = (j % 4) / 4, z0 + (4.75 - z0) * j / (4 * n)
        y = .055 * math.sin(math.pi * t)
        G[0, j], G[1, j] = (-2.24, y, z), (2.24, y, z)
    with p.cor("#A7ADA6"):
        p.malha("metal_pintado", G)
        p.malha("metal_pintado", G - vec(0, .02, 0), None, inverte=True)
    p.caixa("ferro", -2.24, 2.24, -.07, .07, z0 - .12, z0 + .02, .02)
    p.tubo("ferro", [(-.35, .07, z0 - .05), (-.35, .20, z0 - .05), (.35, .20, z0 - .05), (.35, .07, z0 - .05)], .03, 6)
    p.torno("mogno", [(.22, 0), (.22, .05), (.18, .08)], (1.55, .45, 1.12), Z, 14)  # campainha
    p.torno("latao", [(.17, .08), (.17, .12), (.15, .21), (.09, .28), (.03, .30), (.03, .36), (0, .37)], (1.55, .45, 1.12), Z, 14)
    p.torno("ferro", [(.20, 0), (.20, .03), (.03, .05), (.012, .85), (0, .88)], (-1.60, .40, 1.12), Z, 10)  # espeto de comandas
    for i in range(7):
        with p.em(mov(-1.60, .40, 1.22 + .07 * i), rot(Z, 37 * i), rot(X, 4 * math.sin(i))):
            dois(p, "papel_velho", [(-.22, -.30, 0), (.22, -.30, 0), (.22, .30, .02), (-.22, .30, .02)], .006)


@peca("lustre_jantar")
def lustre_jantar(p):
    """Lustre baixo do salão: aro de latão com oito tulipas de vidro leitoso, rente ao teto de 12."""
    m, R = "latao", 3.1
    p.torno(m, [(0, -.52), (.12, -.50), (.34, -.38), (.80, -.17), (.88, 0)], (0, 0, 0), Z, 16)
    p.torno(m, [(0, -3.10), (.09, -3.04), (.20, -2.82), (.12, -2.62), (.34, -2.34), (.54, -2.02), (.36, -1.66), (.15, -1.42), (.10, -.48)], (0, 0, 0), Z, 12)
    anel = [(R * math.cos(a), R * math.sin(a), -2.05) for a in np.linspace(0, 2 * math.pi, 33)[:-1]]
    p.tubo(m, anel, .075, 6, False, True)
    p.tubo(m, [(x * .965, y * .965, z + .20) for x, y, z in anel], .035, 4, False, True)
    for k in range(8):
        a = 2 * math.pi * k / 8
        c, s = math.cos(a), math.sin(a)
        p.tubo(m, [((.42 + 2.66 * q) * c, (.42 + 2.66 * q) * s, -2.0 - .38 * math.sin(q * math.pi) + .02 * q) for q in np.linspace(0, 1, 7)], .07, 6, False)
        p.tubo(m, [((.10 + 2.95 * q) * c, (.10 + 2.95 * q) * s, -.70 - 1.25 * q ** 1.5) for q in np.linspace(0, 1, 5)], .025, 4, False)
        p.torno(m, [(0, -2.42), (.20, -2.40), (.24, -2.30), (.12, -2.16), (.07, -2.0)], (R * c, R * s, 0), Z, 9)
        with p.como("LuzVelas"):
            p.torno("luz", [(0, -2.95), (.20, -2.95), (.52, -3.22), (.47, -2.98), (.40, -2.66), (.24, -2.42), (.12, -2.36)], (R * c, R * s, 0), Z, 10)
    for k in range(16):
        a = 2 * math.pi * (k + .5) / 16
        p.torno("cromado", [(0, -2.55), (.08, -2.40), (.045, -2.22), (0, -2.12)], (R * math.cos(a), R * math.sin(a), 0), Z, 5)
