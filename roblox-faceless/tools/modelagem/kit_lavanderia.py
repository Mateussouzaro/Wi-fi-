"""kit_lavanderia.py — lavanderia do subsolo: máquinas de porta redonda, calandra, varais de lençol, tanque e a calha da roupa suja. Story: FACELESS-KIT-2"""
import math

import numpy as np

from kit_base import *
from kit_util import *

ESM = "#AEB8AE"  # esmalte cinza-esverdeado das máquinas


def escotilha(p, x, z, y, R, porta="Porta", aberta=0.0, fundo=2.4, seg=20):
    """Porta redonda de máquina virada para +y, com o tambor atrás. aberta = graus (dobradiça à esquerda de quem olha: x + R)."""
    with p.cor("#6F736F"):
        p.torno("inox", [(R * .80, -fundo), (R * .80, .02)][::-1], (x, y, z), Y, seg)
        p.torno("inox", [(0, -fundo + .02), (R * .80, -fundo + .02)][::-1], (x, y, z), Y, seg)
        for k in range(3):  # pás do tambor
            with p.em(mov(x, y, z), rot(Y, 120 * k + 20)):
                p.caixa("inox", -.10, .10, -fundo, -.25, R * .52, R * .80, .03, "z+ y-")
    p.torno("cromado", [(R * 1.12, 0), (R * 1.12, .06), (R * 1.02, .11), (R * .84, .11), (R * .80, .02)], (x, y, z), Y, seg)
    with p.como(porta), p.em(mov(x + R * 1.08, y + .16, z), rot(Z, -aberta), mov(-R * 1.08, 0, 0)):
        p.torno("cromado", [(R, -.04), (R * 1.03, .06), (R * .98, .20), (R * .80, .24), (R * .70, .16), (R * .68, .02)], (0, 0, 0), Y, seg)
        p.torno("cromado", [(R, -.04), (R * .68, -.06), (R * .68, .02)][::-1], (0, 0, 0), Y, seg)
        with p.cor("#9FB0A8"):
            p.torno("vidro_sujo", [(R * .70, .10), (R * .46, .05), (0, -.06)], (0, 0, 0), Y, seg)
        p.caixa("cromado", -R * 1.12, -R * .86, .10, .24, -.13, .13, .03)
        p.tubo("cromado", [(-R * 1.0, .22, -.02), (-R * 1.0, .36, .06), (-R * .98, .38, .34)], .05, 6)
        for dz in (-.30, .30):
            p.caixa("cromado", R * .90, R * 1.14, .02, .18, dz - .10, dz + .10, .02)


def corpo(p, x0, x1, y0, y1, z0, z1, tom=ESM, bocas=(), seg=20):
    """Caixa esmaltada. bocas = [(x, z, R)] de baixo para cima: a chapa da frente é recortada em volta de cada escotilha, senão ela tapa o tambor."""
    with p.cor(tom):
        p.caixa("metal_pintado", x0, x1, y0, y1, z0, z1, .09, "y+" if bocas else "")
        if not bocas:
            return
        cortes = [z0] + [(a[1] + b[1]) / 2 for a, b in zip(bocas[:-1], bocas[1:])] + [z1]
        for (cx, cz, R), a, b in zip(bocas, cortes[:-1], cortes[1:]):
            def beira(q):  # de onde o raio q sai do retângulo
                d = (math.cos(q), math.sin(q))
                t = min((x1 - cx if d[0] > 0 else x0 - cx) / d[0] if abs(d[0]) > 1e-9 else 1e9, (b - cz if d[1] > 0 else a - cz) / d[1] if abs(d[1]) > 1e-9 else 1e9)
                return (cx + d[0] * t, y1, cz + d[1] * t)
            for i in range(seg):
                q0, q1 = 2 * math.pi * i / seg, 2 * math.pi * (i + 1) / seg
                c0, c1 = [(cx + R * .9 * math.cos(q), y1, cz + R * .9 * math.sin(q)) for q in (q0, q1)]
                e0, e1 = beira(q0), beira(q1)
                canto = [] if abs(e0[0] - e1[0]) < 1e-6 or abs(e0[2] - e1[2]) < 1e-6 else [(x1 if math.cos((q0 + q1) / 2) > 0 else x0, y1, b if math.sin((q0 + q1) / 2) > 0 else a)]
                p.poly("metal_pintado", [c0, c1, e1, *canto, e0], desl=(0, 0))


@peca("lavadora_industrial", "lavadora_industrial_b")
def lavadora_industrial(p):
    """Lavadora de hotel aparafusada no piso (Porta: dobradiça em x +1,75, z −2,06); _b = esmalte amarelado e um lençol preso na porta."""
    b = p.chave.endswith("_b")
    p.caixa("concreto", -2.7, 2.7, -2.3, 2.2, 0, .42, .05, "z-")
    corpo(p, -2.5, 2.5, -2.1, 1.9, .42, 7.0, "#A8A48C" if b else ESM, [(0, 3.25, 1.62)])
    p.caixa("inox", -2.44, 2.44, 1.88, 1.97, 5.72, 6.86, .03, "y-", veio=X)
    escotilha(p, 0, 3.25, 1.9, 1.62)
    mostrador(p, 1.62, 1.97, 6.3, .36, -50 if b else 35)
    for x in (-1.9, -1.2, -.5):
        p.torno("cromado", [(.22, 0), (.22, .03), (.17, .04)], (x, 1.97, 6.3), Y, 12)
        p.torno("borracha", [(.17, .03), (.15, .20), (0, .22)], (x, 1.97, 6.3), Y, 9)
    with p.como("LuzPainel"):
        for x in (.22, .62):
            p.torno("luz", [(.09, 0), (.08, .05), (0, .07)], (x, 1.97, 6.3), Y, 8)
    p.caixa("inox", -2.1, -.7, -.9, .7, 7.0, 7.30, .04, "z-")  # gaveta do sabão
    p.torno("ferro", [(.30, 0), (.30, .08), (.12, .10), (.12, .22)], (-1.4, -.1, 7.28), Z, 10)
    cano(p, "ferro", [(1.6, -1.2, 7.0), (1.6, -1.2, 7.6), (1.6, -2.1, 7.6)], .13, 8, .3)
    cano(p, "latao", [(.9, -1.3, 7.0), (.9, -1.3, 7.42), (.9, -2.1, 7.42)], .08, 7, .2)
    volante(p, "ferro", vec(1.6, -1.2, 7.72), Z, .28, 4, 10)
    for x in (-2.45, 2.45):
        for y in (-2.0, 1.95):
            p.torno("ferro", [(.16, 0), (.16, .07), (.08, .08), (.08, .18), (0, .19)], (x, y, .42), Z, 6)
    for x in (-2.2, 2.2):
        for z in (.75, 5.4):
            p.rebite("cromado", (x, 1.9, z), .06)
    if b:  # ponta de lençol presa na porta, escorrendo até o chão
        G = np.zeros((8, 11, 3))
        for i in range(8):
            u = i / 7 * 2 - 1
            for j in range(11):
                v = j / 10
                G[i, j] = (.20 + u * (.50 + .42 * v) + .09 * math.sin(6 * v), 2.10 + .13 * math.sin(4.2 * u + 3 * v) * v + .12 * v, 1.86 + .10 * (1 - u * u) - (1.80 + .10 * math.sin(5 * u)) * v)
        with p.cor("#A9A294"):
            p.malha("linho", G, None, dupla=.03, inverte=True)


@peca("secadora")
def secadora(p):
    """Torre de duas secadoras: um tambor em cima do outro, cano de exaustão no teto."""
    p.caixa("ferro", -2.35, 2.35, -1.9, 1.75, 0, .34, .04, "z-")
    corpo(p, -2.4, 2.4, -2.0, 1.8, .34, 9.0, bocas=[(0, 2.35, 1.45), (0, 6.62, 1.45)])
    p.caixa("inox", -2.34, 2.34, 1.79, 1.86, 4.42, 4.98, .02, "y-", veio=X)
    p.caixa("inox", -2.34, 2.34, 1.79, 1.86, 8.30, 8.86, .02, "y-", veio=X)
    for i, z in enumerate((2.35, 6.62)):
        escotilha(p, 0, z, 1.8, 1.45, "PortaA" if i == 0 else "PortaB")
        for x in (-1.9, -1.35):
            p.torno("borracha", [(.16, 0), (.14, .16), (0, .18)], (x, 1.86, z + 2.33), Y, 9)
        with p.como("LuzPainel"):
            p.torno("luz", [(.09, 0), (.08, .05), (0, .07)], (1.9, 1.86, z + 2.33), Y, 8)
        p.placa("latao", -.6, .9, z + 2.18, z + 2.48, 1.87)
    p.torno("cromado", [(.62, 0), (.62, .10), (.52, .12), (.52, 2.9)], (-.9, -.8, 9.0), Z, 14)
    for z in (9.8, 10.7):
        p.torno("cromado", [(.52, 0), (.58, .05), (.52, .10)], (-.9, -.8, z), Z, 14)
    flange(p, "ferro", vec(-.9, -.8, 11.92), Z, .85, .12, 6, 14)


@peca("calandra")
def calandra(p):
    """Calandra de passar lençol: dois rolos entre as colunas, mesa de entrada e um lençol parado no meio do caminho."""
    for s in (-1, 1):
        with p.cor(ESM):
            p.caixa("metal_pintado", *sorted((s * 3.7, s * 4.9)), -1.7, 1.5, 0, 5.0, .12, "z-")
        p.caixa("inox", *sorted((s * 3.82, s * 4.78)), 1.49, 1.55, 3.3, 4.7, .02, "y-")
        for y in (-1.3, 1.1):
            p.torno("ferro", [(.14, 0), (.14, .06), (0, .08)], (s * 4.3, y, 5.0), Z, 6)
    p.tubo("inox", [(-3.7, 0, 3.0), (3.7, 0, 3.0)], .85, 18, False)
    with p.cor("#C8BEA6"):
        p.tubo("linho", [(-3.6, .15, 4.35), (3.6, .15, 4.35)], .50, 14)
    p.tubo("ferro", [(-3.7, .15, 4.35), (3.7, .15, 4.35)], .12, 8, False)
    p.caixa("mogno", -3.6, 3.6, .95, 2.0, 2.95, 3.07, .03, veio=X)  # mesa de entrada
    for x in (-3.2, 0, 3.2):
        p.tubo("ferro", [(x, 1.8, 2.96), (x, 1.2, 1.9)], .06, 6, False)
    with p.cor("#B0442E"):  # barra de emergência
        cano(p, "metal_pintado", [(-3.7, 1.35, 4.0), (-3.5, 2.05, 3.85), (3.5, 2.05, 3.85), (3.7, 1.35, 4.0)], .075, 7, .2, 2)
    p.caixa("inox", -3.7, 3.7, -1.55, -1.45, .7, 3.4, .02, veio=X)
    n, m = 9, 18  # o lençol: sai da mesa, passa entre os rolos e cai atrás
    G = np.zeros((n, m, 3))
    C = [(2.05, 2.35), (2.02, 2.75), (1.95, 3.10), (1.4, 3.10), (1.0, 3.12), (.72, 3.45), (.50, 3.72), (.18, 3.87), (-.20, 3.87), (-.55, 3.70), (-.82, 3.40), (-.92, 3.0), (-.96, 2.4), (-.98, 1.8), (-1.02, 1.2), (-1.0, .75), (-.72, .5), (-.35, .42)]
    for i in range(n):
        u = i / (n - 1) * 2 - 1
        for j, (y, z) in enumerate(C):
            livre = 1 if j < 3 or j > 11 else 0
            G[i, j] = (-.5 + 2.1 * u + .10 * math.sin(3 * j) * livre, y + .09 * math.sin(6 * u + j) * livre, z + (.05 * math.sin(5 * u) * livre))
    p.malha("linho", G, None, dupla=.03, inverte=True)
    volante(p, "ferro", vec(5.0, -.2, 3.0), X, .62, 5, 16)
    with p.como("LuzPainel"):
        p.torno("luz", [(.10, 0), (.09, .05), (0, .07)], (4.3, 1.55, 4.3), Y, 8)
    for i, z in enumerate((3.55, 3.85)):
        p.torno("borracha", [(.13, 0), (.12, .10), (0, .12)], (4.05 + .5 * i, 1.55, 3.7), Y, 8)


def pano_varal(p, x0, x1, comp, semente, vies=0.0, rasgo=False, nx=10, nz=8, mat="linho"):
    """Lençol dobrado sobre a corda em z = −.62, caindo na frente (+y); borda ondulada."""
    f = ruga(semente, .16, .55)
    G = np.zeros((nx + 1, nz + 1, 3))
    for i in range(nx + 1):
        u = i / nx
        fim = comp * (1 + .03 * math.sin(9 * u + semente)) - (abs(math.sin(5.3 * u * math.pi + semente)) ** 3 * 1.7 if rasgo else 0)
        for j in range(nz + 1):
            v = j / nz
            x = x0 + (x1 - x0) * u + vies * v
            y = .06 + .30 * math.sin(5.2 * u * math.pi + semente) * min(1, .25 + v) + f(x, v * comp) * v
            G[i, j] = (x, y, -.62 - fim * v)
    p.malha(mat, G, None, dupla=.03)
    g = [(x0 + (x1 - x0) * i / nx, -.10 - .10 * math.sin(5.2 * i / nx * math.pi + semente)) for i in range(nx + 1)]  # aba de trás
    B = np.zeros((nx + 1, 3, 3))
    for i, (x, y) in enumerate(g):
        B[i] = [(x, G[i, 0, 1], -.62), (x, y, -.75), (x, y - .05, -2.1 - .10 * math.sin(3 * i))]
    p.malha(mat, B, None, dupla=.03, inverte=True)


@peca("varal_lencois", "varal_lencois_b")
def varal_lencois(p):
    """Varal de teto com três lençóis compridos (partes Pano1..3, penduradas em y −0,62): dá para passar por entre eles e não ver quem vem."""
    b = p.chave.endswith("_b")
    p.tubo("ferro", [(-5, 0, -.60), (-2.5, 0, -.66), (0, 0, -.62), (2.5, 0, -.66), (5, 0, -.60)], .04, 5, False)
    for x in (-4.6, 0, 4.6):
        p.tubo("ferro", [(x, 0, -.62), (x, 0, 0)], .03, 5, False)
        p.torno("ferro", [(.16, -.05), (.16, 0)][::-1], (x, 0, 0), Z, 8)
    lista = ((-4.8, -1.75, 8.6, 1, 0, False), (-1.55, 1.50, 8.9, 2, 0, False), (1.75, 4.8, 8.4, 3, 0, False)) if not b else \
        ((-4.8, -1.9, 8.3, 4, .5, True), (-1.4, 1.3, 6.2, 5, 0, True), (1.7, 4.8, 8.8, 6, -.3, False))
    for i, (x0, x1, c, s, v, r) in enumerate(lista):
        with p.como("Pano%d" % (i + 1)), p.cor(("#D6D0C2", "#C7C2B4", "#CFC7B4")[i] if not b else ("#A79E8A", "#B5AC98", "#9C937F")[i]):
            pano_varal(p, x0, x1, c, s, v, r)
    for x in (-4.6, -3.3, -1.95, -1.35, 0, 1.3, 1.95, 3.3, 4.6):  # prendedores
        with p.em(mov(x, .02, -.62), rot(Z, 8 * math.sin(x * 9))):
            p.caixa("madeira_velha", -.05, .05, -.10, .10, -.26, .14, .015)


@peca("tanque_lavar")
def tanque_lavar(p):
    """Tanque duplo de cimento com esfregador, duas torneiras e um balde embaixo."""
    m = "cimento"
    cubas = [(-3.15, -.25, -1.15, 1.25), (.25, 3.15, -1.15, 1.25)]
    for x in (-3.0, 3.0):
        p.caixa(m, x - .35, x + .35, -1.3, 1.3, 0, 1.55, .05, "z- z+")
    p.caixa(m, -.35, .35, -1.3, 1.3, 0, 1.55, .05, "z- z+")
    with p.em(rot(X, 90)):
        p.placa(m, -3.5, 3.5, -1.6, 1.5, 3.7, [(a, b, -d, -c) for a, b, c, d in cubas])
    for y, s in ((1.6, 1), (-1.5, -1)):
        vira(p, m, [(-3.5, y, 1.55), (3.5, y, 1.55), (3.5, y, 3.7), (-3.5, y, 3.7)], Y * s)
    for x, s in ((-3.5, -1), (3.5, 1)):
        vira(p, m, [(x, -1.5, 1.55), (x, 1.6, 1.55), (x, 1.6, 3.7), (x, -1.5, 3.7)], X * s)
    vira(p, m, [(-3.5, -1.5, 1.55), (3.5, -1.5, 1.55), (3.5, 1.6, 1.55), (-3.5, 1.6, 1.55)], -Z)
    p.caixa(m, -3.5, 3.5, -1.5, -1.28, 3.7, 5.0, .05, "z-")
    for k, (a, b, c, d) in enumerate(cubas):
        oco(p, m, a, b, c, d, 1.9, 3.7, "z+")
        with p.cor("#5E6A60"):  # água parada
            p.chao("vidro_sujo", a, b, c, d, 2.35)
        x = (a + b) / 2
        cano(p, "latao", [(x, -1.28, 4.55), (x, -.55, 4.55), (x, -.55, 4.15)], .09, 8, .18)
        p.torno("latao", [(.13, 0), (.13, .06), (.08, .10)], (x, -1.28, 4.55), Y, 10)
        volante(p, "latao", vec(x, -.80, 4.76), Z, .20, 4, 8)
        p.tubo("latao", [(x, -.80, 4.55), (x, -.80, 4.76)], .04, 6, False)
    with p.em(mov(1.7, 1.12, 2.0), rot(X, 24)):  # esfregador
        p.caixa("madeira_velha", -.85, .85, -.06, .06, 0, 2.5, .02, veio=Z)
        G = np.zeros((2, 25, 3))
        for j in range(25):
            G[0, j], G[1, j] = (-.72, -.08 - .045 * (j % 2), .25 + 1.75 * j / 24), (.72, -.08 - .045 * (j % 2), .25 + 1.75 * j / 24)
        p.malha("inox", G, None, inverte=True)
    p.macia("porcelana", -2.9, -2.35, 1.22, 1.52, 3.70, 3.86, .06, .01, 1, "z-")  # sabão
    p.torno("inox", [(.55, 0), (.72, 1.15), (.76, 1.17), (.70, 1.15), (.54, .06), (0, .05)], (1.65, .1, 0), Z, 14)  # balde
    p.tubo("ferro", [(1.65 + .74 * math.cos(a), .1 + .30 * math.sin(a), 1.12 - .62 * abs(math.sin(a))) for a in np.linspace(0, math.pi, 9)], .025, 4, False)


@peca("pilha_lencois")
def pilha_lencois(p):
    """Estrado com lençóis dobrados que ninguém buscou; um caiu aberto."""
    m, r = "madeira_velha", p.r
    for y in (-1.1, 0, 1.1):
        p.caixa(m, -1.9, 1.9, y - .12, y + .12, 0, .26, .02, "z-", veio=X)
    for i in range(6):
        x = -1.68 + .67 * i
        p.caixa(m, x - .26, x + .26, -1.4, 1.4, .26, .36, .015, "z-", veio=Y)
    tons = ("#D2CCBE", "#BDB6A6", "#C9BFA9", "#A8A08E")
    for x0, n in ((-1.72, 6), (.10, 4)):
        for i in range(n):
            with p.em(mov(x0 + .80 + r.uniform(-.07, .07), r.uniform(-.07, .07), .36 + .44 * i), rot(Z, r.uniform(-6, 6))), p.cor(tons[r.randrange(4)]):
                p.macia("linho", -.78, .78, -1.12, 1.12, 0, .46, .14, .03, 1, "z-" if i else "")
    f = ruga(9, .12, .8)
    G = np.zeros((8, 10, 3))
    for i in range(8):
        for j in range(10):
            u, v = i / 7, j / 9
            y = .2 + 1.6 * v
            z = 2.20 if v < .55 else 2.20 - 1.9 * ((v - .55) / .45) ** 1.2
            G[i, j] = (.15 + 1.62 * u + .12 * math.sin(6 * v), min(y, 1.42) + f(u * 2, v * 2), z + .06 * math.sin(7 * u) + f(v * 3, u * 2) * .5)
    with p.cor("#D2CCBE"):
        p.malha("linho", G, None, dupla=.03)


@peca("calha_saida")
def calha_saida(p):
    """Fim da calha da roupa suja: desce do teto encostada na parede (−y do molde) e despeja um monte de lençóis."""
    with p.cor("#8D9490"):
        p.caixa("metal_pintado", -1.4, 1.4, -1.9, .7, 6.4, 12, .04, "z+ z-")
        for s in (-1, 1):  # boca inclinada
            vira(p, "metal_pintado", [(s * 1.4, -1.9, 4.2), (s * 1.4, -1.9, 6.4), (s * 1.4, .7, 6.4), (s * 1.4, 1.75, 5.2), (s * 1.4, 1.75, 4.2)][: 5], X * s)
        vira(p, "metal_pintado", [(-1.4, .7, 6.4), (1.4, .7, 6.4), (1.4, 1.75, 5.2), (-1.4, 1.75, 5.2)], vec(0, 1, 1))
        vira(p, "metal_pintado", [(-1.4, -1.9, 4.2), (1.4, -1.9, 4.2), (1.4, 1.75, 4.2), (-1.4, 1.75, 4.2)], -Z)
    with p.cor("#3A3B39"):
        oco(p, "metal_pintado", -1.32, 1.32, -1.8, 1.75, 4.28, 5.15, "y+")
    p.perfil("ferro", [(1.4, 1.75, 4.2), (1.4, 1.75, 5.2), (-1.4, 1.75, 5.2), (-1.4, 1.75, 4.2)], [(-.10, -.05), (-.10, .06), (.08, .06), (.08, -.05)], Y, fechado=True)
    for z in (6.4, 9.2, 11.8):
        p.perfil("ferro", [(-1.4, .7, z), (1.4, .7, z)], [(-.10, 0), (-.10, .08), (.10, .08), (.10, 0)][::-1], Y)
        for x in (-1.2, -.4, .4, 1.2):
            p.rebite("cromado", (x, .78, z), .05)
    f, n = ruga(5, .34, .8), 24  # monte de lençóis, mais alto debaixo da boca
    G = np.zeros((n + 1, 9, 3))
    for i in range(n + 1):
        a = 2 * math.pi * (i % n) / n
        borda = 1 + .10 * math.sin(3 * a + .6) + .07 * math.sin(7 * a)
        for j in range(9):
            d = max(.02, j / 8)
            x, y = math.cos(a) * d, math.sin(a) * d
            G[i, j] = (1.66 * x * borda, .10 + 1.80 * y * borda + .55 * (1 - d) ** 2, max(0, 2.05 * (1 - d ** 2.6) + (.22 * math.sin(4 * a + 5 * d) + f(x * 3, y * 3)) * (1 - d ** 4) * min(1, 3 * d)))
    with p.cor("#B3AB9A"):
        p.malha("linho", G, None, inverte=True)
    G2 = np.zeros((7, 11, 3))  # um lençol ainda saindo da boca até o monte
    for i in range(7):
        for j in range(11):
            u, v = i / 6 * 2 - 1, j / 10
            q = max(0, v - .36) / .64
            G2[i, j] = (.18 + (.60 + .42 * q) * u + .10 * math.sin(6 * v), .55 + 1.22 * min(1, v * 2.6) + (.10 * math.sin(5 * u + 3 * v) + .10 * math.cos(9 * u)) * min(1, 3 * q) - .30 * q ** 3, 4.40 + .05 * math.cos(4 * u) - 3.15 * q)
    with p.cor("#CBC3B1"):
        p.malha("linho", G2, None, dupla=.03, inverte=True)


@peca("calha_porta")
def calha_porta(p):
    """Portinhola da calha nos corredores: moldura de latão e tampa basculante (dobradiça embaixo). A chapa é lisa: o texto é do código."""
    p.perfil("latao", [(1.15, 0, -1.25), (1.15, 0, 1.25), (-1.15, 0, 1.25), (-1.15, 0, -1.25)], [(-.06, 0), (-.06, .10), (.02, .16), (.20, .16), (.26, .10), (.28, 0)], Y, fechado=True)
    with p.cor("#20201F"):
        p.placa("metal_pintado", -1.15, 1.15, -1.25, 1.25, .02)
    with p.como("Folha"):
        with p.cor("#7C2A2A"):
            p.caixa("metal_pintado", -1.08, 1.08, .06, .20, -1.18, 1.18, .04)
        p.placa("latao", -.72, .72, .30, .74, .205)
        cano(p, "latao", [(-.42, .20, -.10), (-.42, .42, -.10), (.42, .42, -.10), (.42, .20, -.10)], .05, 6, .10, 2)
        for x in (-.7, .7):
            p.torno("latao", [(0, -.16), (.06, -.16), (.06, .16), (0, .16)], (x, .20, -1.16), X, 7)
        for x in (-.95, .95):
            for z in (-1.02, 1.02):
                p.rebite("latao", (x, .20, z), .05)
