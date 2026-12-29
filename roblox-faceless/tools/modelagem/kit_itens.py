"""kit_itens.py — itens de mão e detalhes de cena. Frente = +y (Roblox −Z). Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_quarto import mala
from kit_util import *


@peca("lanterna")
def lanterna(p):
    """Lanterna de metal dos anos 90: corpo recartilhado, cabeça cromada, refletor e botão. Lente em +y."""
    c = (0, 0, .275)
    p.torno("borracha", [(0, -1.0), (.13, -.995), (.165, -.96), (.165, -.84)], c, Y, 16)
    p.torno("cromado", [(.165, -.84), (.150, -.82), (.150, -.76)], c, Y, 16)
    anel = [(.150, -.76)]
    for i in range(9):
        y = -.74 + .105 * i
        anel += [(.166, y + .01), (.166, y + .065), (.152, y + .08)]
    p.torno("borracha", anel + [(.150, .24)], c, Y, 16)
    p.torno("cromado", [(.150, .24), (.172, .26), (.172, .34), (.158, .36), (.165, .46), (.232, .66), (.262, .74), (.272, .80), (.272, .95), (.255, .995), (.225, 1.0), (.215, .96)], c, Y, 18)
    p.torno("cromado", [(.215, .96), (.12, .80), (.05, .74), (0, .735)], c, Y, 16)
    for k in range(9):  # aletas da cabeça
        with p.em(mov(*c), rot(Y, 40 * k)):
            p.caixa("borracha", -.016, .016, .79, .93, .266, .278, .004, "z-")
    with p.como("LuzLente"):
        p.torno("luz", [(.214, .945), (.15, .965), (0, .975)], c, Y, 16)
    p.caixa("borracha", -.055, .055, -.02, .20, .415, .455, .015, "z-")
    p.caixa("cromado", -.038, .038, .06, .15, .45, .485, .012, "z-")
    p.tubo("ferro", [(-.05, -.98, .275), (-.06, -1.0, .33), (.06, -1.0, .33), (.05, -.98, .275)], .014, 4)


@peca("megafone")
def megafone(p):
    """Megafone de emergência do hotel, anos 90: corneta bege com a boca de borracha amassada, corneta de retorno por dentro, corpo vermelho
    gasto com o emblema, punho de pistola com gatilho, grade do microfone, botão de volume, chave da sirene e luz. Boca em +y."""
    zc, k = 1.15, math.exp(2.2) - 1
    c = (0, 0, zc)
    R = lambda y: .30 + .40 * (math.exp(2.2 * (y - .06) / 1.10) - 1) / k  # raio da corneta em cada altura
    ys = [.06 + 1.10 * (i / 7) ** .85 for i in range(8)]
    p.torno("plastico_bege", [(.335, -.06), (.30, -.01)] + [(R(y), y) for y in ys], c, Y, 32)
    p.torno("borracha", [(R(1.14), 1.14), (.735, 1.150), (.750, 1.185), (.742, 1.232), (.712, 1.250), (.668, 1.215)], c, Y, 32)
    with p.cor("#A99F88"):
        p.torno("plastico_bege", [(.668, 1.220)] + [(R(y) - .03, y) for y in ys[:0:-1]] + [(.24, .10)], c, Y, 32)
    with p.cor("#7C2820"):  # as duas faixas pintadas
        for a, b in ((.70, .80), (.835, .865)):
            p.torno("plastico_bege", [(R(a) + .005, a), (R(b) + .005, b), (R(b) - .004, b + .006)], c, Y, 32)
    # corneta de retorno: copo no meio da boca, preso por três aletas
    with p.cor("#5F5B52"):
        p.torno("plastico_bege", [(.20, .11), (.275, .24), (.330, .76), (.345, .785), (.325, .81), (.250, .44), (.150, .38)], c, Y, 18)
        for g in (30, 150, 270):
            with p.em(mov(*c), rot(Y, g)):
                p.caixa("plastico_bege", -.016, .016, .52, .72, .27, R(.52) - .012, .006, "z-")
    p.torno("ferro", [(.150, .38), (.145, .56), (.095, .69), (0, .735)], c, Y, 12)
    # corpo
    with p.cor("#7C2820"):
        p.torno("plastico_bege", [(.340, -1.01), (.360, -.97), (.360, -.80), (.344, -.785), (.344, -.755), (.360, -.740), (.360, -.17), (.344, -.155), (.344, -.125), (.360, -.110), (.330, -.045)], c, Y, 22)
    p.torno("borracha", [(0, -1.075), (.212, -1.075), (.236, -1.150), (.275, -1.168), (.325, -1.155), (.347, -1.125), (.347, -1.030), (.330, -1.010)], c, Y, 22)
    for i in range(7):  # grade do microfone
        z = -.165 + .055 * i
        w = math.sqrt(.215 ** 2 - z * z)
        p.caixa("cromado", -w, w, -1.138, -1.116, zc + z - .011, zc + z + .011, .004, "y+ x- x+")
    p.caixa("cromado", -.012, .012, -1.142, -1.120, zc - .21, zc + .21, .004, "y+ z- z+")
    for g in (45, 135, 225, 315):  # parafusos da tampa
        a = math.radians(g)
        p.rebite("ferro", (.30 * math.cos(a), -1.150, zc + .30 * math.sin(a)), .022, -Y, 5)
    # lado de fora e de dentro do corpo: placa de latão com o emblema
    for s in (-1, 1):
        with p.em(mov(s * .352, -.46, zc), rot(Z, -90 * s)):
            p.torno("latao", [(.172, 0), (.172, .016), (.160, .024), (0, .024)], (0, 0, 0), Y, 18)
            emblema3d(p, "ferro", .118, .024, 0, 3)
    # volume (lado direito), com a marca do ponteiro, e a escala gravada
    p.torno("borracha", [(.105, 0), (.105, .055), (.090, .075), (0, .075)], (.340, -.875, zc + .10), X, 14)
    with p.em(mov(.415, -.875, zc + .10), rot(X, -35)):
        p.caixa("plastico_bege", -.004, .008, -.012, .012, .02, .085, .003)
    # chave da sirene e a luz, em cima
    p.torno("cromado", [(.070, 0), (.070, .022), (.045, .030), (0, .030)], (0, -.50, zc + .350), Z, 12)
    with p.cor("#B4362A"), p.em(mov(0, -.50, zc + .372), rot(X, 24)):
        p.torno("plastico_bege", [(.026, 0), (.030, .06), (.034, .10), (.020, .125), (0, .130)], (0, 0, 0), Z, 9)
    p.torno("cromado", [(.052, 0), (.052, .016), (.036, .024)], (0, -.875, zc + .352), Z, 12)
    with p.como("LuzLed"):
        p.torno("luz", [(.036, .016), (.034, .040), (.020, .056), (0, .060)], (0, -.875, zc + .352), Z, 12)
    # caixa das pilhas e punho de pistola
    p.caixa("borracha", -.165, .165, -.93, -.13, zc - .425, zc - .30, .035, "z+")
    for y in (-.86, -.20):
        p.rebite("ferro", (0, y, zc - .425), .026, -Z, 6)
    with p.em(mov(0, -.50, zc - .40), rot(X, -13)):
        p.macia("borracha", -.115, .115, -.165, .165, -.735, .03, .075, .012, 1)
        for i in range(4):  # lugar dos dedos
            p.caixa("borracha", -.119, .119, .135, .182, -.665 + .135 * i, -.600 + .135 * i, .020, "y-")
        p.caixa("ferro", -.098, .098, -.145, .145, -.752, -.725, .010)
        with p.cor("#7C2820"):
            p.caixa("plastico_bege", -.052, .052, .130, .245, -.150, .020, .030)
        p.tubo("borracha", [(0, .150, -.205), (0, .270, -.215), (0, .335, -.130), (0, .325, .020)], .020, 6)
    # alça de couro: do pé do punho até a argola de trás
    p.tubo("cromado", [(0, -.985 + .055 * math.cos(a), zc - .395 + .055 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 11)[:-1]], .010, 4, False, True)
    alca = [(-.66, .10), (-.76, .035), (-.90, .06), (-1.02, .19), (-1.07, .40), (-1.045, .60), (-.99, .72)]
    p.malha("couro", [[(x, y, z) for x in (-.045, .045)] for y, z in alca], dupla=.014)

    def gasto(P):  # tombos: a boca amassou de um lado e o resto não é mais um círculo perfeito
        q = P.copy()
        x, z = P[:, 0], P[:, 2] - zc
        r, a = np.hypot(x, z), np.arctan2(z, x)
        m = np.clip((P[:, 1] - .55) / .65, 0, 1) ** 2 * (r > .30)
        f = 1 - m * (.085 * np.exp(-((a - 2.15) / .30) ** 2) + .012 * np.cos(2 * a + .6) + .012)
        q[:, 0], q[:, 2] = x * f, zc + z * f
        return q
    p.deforma("Fixo", gasto)


@peca("bateria")
def bateria(p):
    """Bateria de lanterna de 6 V com molas de contato."""
    with p.cor("#3B4A5C"):
        p.caixa("plastico_bege", -.29, .29, -.29, .29, 0, .66, .04, "z-")
    for a, b, tom in ((.16, .30, "#A03A2C"), (.33, .37, "#C9BE9C")):
        with p.cor(tom):
            volta(p, "plastico_bege", ret(-.299, .299, -.299, .299), 0, [(a, 0), (b, 0)], True)
    p.caixa("borracha", -.27, .27, -.27, .27, .64, .70, .02, "z-")
    for s in (-1, 1):
        t = np.linspace(0, 1, 26)
        p.tubo("latao", [(s * .13 + (.075 - .035 * k) * math.cos(k * 25), s * .10 + (.075 - .035 * k) * math.sin(k * 25), .70 + .19 * k) for k in t], .011, 4)
        p.torno("latao", [(.10, .70), (.10, .712), (0, .713)], (s * .13, s * .10, 0), Z, 9)


@peca("chave")
def chave(p):
    """Chave do hotel deitada: cabeça com o emblema, dentes e a plaqueta numerada (o número é do jogo)."""
    R = .24
    ang = np.linspace(0, 2 * math.pi, 21)[:-1]
    p.tubo("latao", [(R * math.cos(a), .02 + R * math.sin(a), .05) for a in ang], .034, 6, False, True)
    for a in (-.85, -.42, 0, .42, .85):  # copa seca dentro da argola
        L = .30 + .05 * math.cos(a * 3)
        q = [(0, -.20, .05), (L * .5 * math.sin(a) * .8, -.20 + L * .5, .05), (L * math.sin(a), -.20 + L * math.cos(a) * 1.05, .05)]
        p.tubo("latao", q, .014, 4, False, raios=[.020, .014, .008])
        for s in (-1, 1):
            b = vec(*q[1])
            p.tubo("latao", [b, b + vec(.07 * math.sin(a + s * .9), .09 * math.cos(a + s * .9), 0)], .008, 3, False)
    p.torno("latao", [(.05, -.30), (.062, -.27), (.045, -.24), (.045, -.22)], (0, 0, .05), Y, 8)
    p.tubo("latao", [(0, -.24, .05), (0, -.78, .05)], .036, 7)
    p.torno("latao", [(.036, -.36), (.052, -.345), (.036, -.33)], (0, 0, .05), Y, 8)
    for y0, y1, l in ((-.77, -.70, .20), (-.68, -.63, .14), (-.60, -.54, .20)):
        p.caixa("latao", .02, l, y0, y1, .035, .065, .006, "x-")
    p.caixa("latao", .02, .075, -.77, -.54, .038, .062, .004, "x-")
    # argola e plaqueta
    p.tubo("cromado", [(.09 * math.cos(a) + .03, .30 + .09 * math.sin(a), .05 + .035 * math.sin(a + .6)) for a in np.linspace(0, 2 * math.pi, 13)[:-1]], .011, 4, False, True)
    with p.em(mov(.04, .58, .02), rot(Z, -14)):
        n = 18
        for z0, z1, k, m in ((0, .055, 1, "mogno"), (.055, .062, .80, "latao")):
            pts = [(.21 * k * math.cos(a), .215 * k * math.sin(a)) for a in np.linspace(2 * math.pi, 0, n + 1)[:-1]]
            prisma(p, m, pts, z0, z1)


@peca("fusivel")
def fusivel(p):
    p.torno("porcelana", [(.19, .32), (.205, .36), (.205, 1.14), (.19, 1.18)], (0, 0, 0), Z, 16)
    p.torno("papel_velho", [(.214, .56), (.214, .92)], (0, 0, 0), Z, 16)
    for s in (0, 1):
        with p.em(mov(0, 0, .75), rot(X, 180 * s), mov(0, 0, -.75)):
            p.torno("latao", [(0, 1.38), (.21, 1.38)][::-1], (0, 0, 0), Z, 16)
            p.torno("latao", [(.215, 1.12), (.232, 1.14), (.232, 1.34), (.21, 1.38)], (0, 0, 0), Z, 16)
            p.caixa("latao", -.13, .13, -.025, .025, 1.37, 1.50, .012, "z-")
            p.torno("ferro", [(.045, 1.375), (.045, 1.40), (0, 1.405)], (0, .12, 0), Z, 6)


@peca("fita_video")
def fita_video(p):
    """Fita de vídeo com janelas dos carretéis, etiqueta e lombada."""
    b = "borracha"
    p.caixa(b, -.80, .80, -.50, .50, 0, .325, .025, "z+")
    v = [(-.50, -.14, -.16, .26), (.14, .50, -.16, .26)]
    ys = [-.5, -.16, .26, .5]
    for a, c in zip(ys[:-1], ys[1:]):
        xs = [-.8] + ([q for w in v for q in w[:2]] if a == -.16 else []) + [.8]
        for k in range(0, len(xs), 2):
            p.chao(b, xs[k], xs[k + 1], a, c, .325)
    for x0, x1, y0, y1 in v:
        oco(p, b, x0, x1, y0, y1, .16, .325, "z+")
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        p.torno("porcelana", [(.13, .17), (.13, .28), (.09, .285), (.07, .24), (0, .24)], (cx, cy, 0), Z, 12)
        for k in range(6):
            with p.em(mov(cx, cy, .24), rot(Z, 60 * k)):
                p.caixa("porcelana", .05, .10, -.012, .012, 0, .045, .004, "z-")
        p.torno(b, [(.17, .165), (.17, .23), (.13, .235)], (cx, cy, 0), Z, 14)
    p.chao("papel_velho", -.12, .12, -.40, .36, .329)
    p.placa("papel_velho", -.62, .62, .07, .25, .503)
    for i in range(3):
        p.chao(b, -.085, .085 - .05 * (i % 2), .22 - .11 * i, .235 - .11 * i, .331)
    p.caixa(b, -.78, .78, -.52, -.44, .02, .31, .02, "y+")


@peca("documento")
def documento(p):
    """Folha timbrada: emblema impresso, linhas ilegíveis e canto dobrado."""
    r = p.r
    nx, ny = 5, 7
    h = lambda x, y: .014 + .045 * max(0, (x * .9 + y * .75 - .72)) + .03 * max(0, -y - .62) ** 1.2 + .004 * math.sin(5 * x + 3 * y)
    G = np.array([[(-.65 + 1.3 * i / nx, -.85 + 1.7 * j / ny, h(-.65 + 1.3 * i / nx, -.85 + 1.7 * j / ny)) for j in range(ny + 1)] for i in range(nx + 1)])
    p.malha("papel_velho", G)
    p.malha("papel_velho", G - Z * .002, None, True)
    tinta = lambda P: p.poly("borracha", [(x, y, h(x, y) + .008) for x, y in P])
    # quem lê fica em −y olhando para +y: o topo da folha é +y
    with p.cor("#6A2028"):
        c, R = (0, .60), .115
        A = np.linspace(0, 2 * math.pi, 17)
        for a, b in zip(A[:-1], A[1:]):
            q = lambda t, k: (c[0] + R * k * math.cos(t), c[1] + R * k * math.sin(t))
            p.poly("lona", [(*q(a, .86), h(*q(a, .86)) + .009), (*q(a, 1), h(*q(a, 1)) + .009), (*q(b, 1), h(*q(b, 1)) + .009), (*q(b, .86), h(*q(b, .86)) + .009)])
        for t in (-.8, -.35, .1, .5, .9):
            d, n = vec(math.sin(t), math.cos(t)), vec(math.cos(t), -math.sin(t)) * .005
            b, e = vec(0, .54), vec(0, .54) + d * .10
            p.poly("lona", [(b[0] - n[0], b[1] - n[1], h(*b) + .009), (b[0] + n[0], b[1] + n[1], h(*b) + .009), (e[0], e[1], h(*e) + .009)])
        for x0, x1, y0, y1 in ((-.008, .008, .36, .55), (.008, .05, .37, .385), (.008, .04, .40, .412)):
            p.poly("lona", [(x0, y0, h(x0, y0) + .009), (x1, y0, h(x1, y0) + .009), (x1, y1, h(x1, y1) + .009), (x0, y1, h(x0, y1) + .009)])
    for i in range(9):
        y = .26 - .095 * i
        x1 = .50 if i % 4 != 3 else r.uniform(-.1, .2)
        for a, b in ((-.50, -.05), (-.02, x1)):
            tinta([(a, y - .008), (b, y - .008), (b, y + .008), (a, y + .008)]) if b > a else None
    with p.cor("#3A2A50"):
        p.tubo("lona", [(.10 + .06 * k, -.68 + .05 * math.sin(k * 2.4), .022) for k in range(7)], .006, 3, False)


@peca("extintor")
def extintor(p):
    """Extintor de parede: suporte, cilindro, válvula com gatilho, manômetro e mangueira."""
    c = (0, .53, 0)
    with p.cor("#9A2A22"):
        p.torno("metal_pintado", [(.30, -1.32), (.40, -1.28), (.42, -1.20), (.42, .42), (.38, .60), (.26, .74), (.14, .80), (.12, .88)], c, Z, 18)
    p.torno("borracha", [(0, -1.36), (.40, -1.36), (.43, -1.30), (.43, -1.18)], c, Z, 18)
    p.torno("papel_velho", [(.424, -.62), (.424, .10)], c, Z, 18, 20, 160)
    p.torno("latao", [(.13, .84), (.15, .88), (.15, 1.02), (.10, 1.06), (.10, 1.14), (0, 1.15)], c, Z, 10)
    p.caixa("borracha", -.05, .05, .36, .98, 1.10, 1.17, .02)
    with p.em(mov(0, .45, 1.17), rot(X, 17)):
        p.caixa("borracha", -.05, .05, 0, .62, 0, .07, .02)
    p.tubo("cromado", [(.05, .62, 1.0), (.20, .62, 1.0)], .03, 5)
    with p.em(mov(.0, .66, .95)):
        mostrador(p, 0, 0, 0, .095, 20, 10)
    cano(p, "borracha", [(-.12, .53, .96), (-.40, .53, 1.0), (-.52, .60, .6), (-.50, .72, -.5)], .055, 7, .2)
    p.torno("borracha", [(.055, .0), (.06, -.05), (.12, -.42), (.13, -.52), (.10, -.52), (.05, -.10)][::-1], (-.50, .72, -.46), Z, 10)
    p.caixa("ferro", -.24, .24, 0, .07, -.9, .7, .02, "y-")
    for z in (-.72, .30):
        p.torno("ferro", [(.432, -.05), (.44, -.04), (.44, .04), (.432, .05)], (0, .53, z), Z, 18)
        p.caixa("ferro", -.10, .10, .03, .16, z - .05, z + .05, .01)


@peca("carrinho_malas")
def carrinho_malas(p):
    """Carrinho de bagagem em gaiola de latão com forro vinho, malas e um cabide esquecido."""
    L, C = 1.62, 2.55
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 1.22, sy * 2.05
            p.torno("borracha", [(0, -.09), (.30, -.09), (.35, -.05), (.35, .05), (.30, .09), (0, .09)], (x, y, .35), X, 14)
            p.torno("latao", [(.16, .092), (.10, .12), (0, .125)], (x, y, .35), X, 9)
            p.torno("latao", [(.16, .092), (.10, .12), (0, .125)], (x, y, .35), -X, 9)
            for s in (-1, 1):
                p.caixa("latao", x + s * .13 - .02, x + s * .13 + .02, y - .07, y + .07, .30, .78, .01, "z+")
            p.torno("latao", [(.20, .76), (.20, .84)], (x, y, 0), Z, 10)
    c = 0.30
    cont = []
    for cx, cy, a0 in ((-L + c, C - c, 180), (L - c, C - c, 90), (L - c, -C + c, 0), (-L + c, -C + c, -90)):
        cont += [(cx + c * math.cos(math.radians(a0 - 22.5 * k)), cy + c * math.sin(math.radians(a0 - 22.5 * k))) for k in range(5)]
    volta(p, "mogno", cont, 0, [(.84, -.05), (.84, 0), (1.08, 0)], True)
    p.poly("mogno", [(x, y, .84) for x, y in cont])
    volta(p, "borracha", cont, 0, [(.90, 0), (.92, .06), (.98, .08), (1.04, .06), (1.06, 0)], True)
    volta(p, "latao", cont, 0, [(1.06, .02), (1.12, .02), (1.13, -.04), (1.10, -.08)], True)
    p.poly("carpete_vinho", [(x * .97, y * .98, 1.105) for x, y in cont[::-1]])
    # quatro hastes que se fecham em arco no alto, com argolas e pinha
    topo = 6.55
    for sx in (-1, 1):
        for sy in (-1, 1):
            t = np.linspace(0, 1, 9)
            arco = [(sx * 1.42 * math.cos(q * math.pi / 2) ** .8 if q < 1 else 0, sy * (2.32 - 2.32 * q ** 1.7), 4.9 + 1.55 * math.sin(q * math.pi / 2)) for q in t]
            p.tubo("latao", [(sx * 1.42, sy * 2.32, 1.10), (sx * 1.42, sy * 2.32, 3.0)] + arco, .085, 8, False)
            p.torno("latao", [(.16, 1.10), (.17, 1.18), (.12, 1.24), (.14, 1.32), (.085, 1.38)], (sx * 1.42, sy * 2.32, 0), Z, 10)
            for z in (2.6, 4.85):
                p.torno("latao", [(.085, z - .06), (.125, z), (.085, z + .06)], (sx * 1.42, sy * 2.32, 0), Z, 9)
    p.torno("latao", [(0, topo - .22), (.20, topo - .18), (.24, topo - .06), (.14, topo + .06), (.12, topo + .12), (.20, topo + .20), (.19, topo + .30), (.08, topo + .40), (0, topo + .45)], (0, 0, 0), Z, 12)
    for sy in (-1, 1):
        p.tubo("latao", [(-1.42, sy * 2.32, 4.85), (1.42, sy * 2.32, 4.85)], .055, 7, False)
        p.tubo("latao", [(-1.42, sy * 2.32, 2.6), (1.42, sy * 2.32, 2.6)], .05, 6, False)
    p.tubo("latao", [(0, -2.32, 4.85), (0, 2.32, 4.85)], .06, 7, False)
    mala(p, 2.6, 1.75, 1.15, 1.11, 88, "couro", x=-.45, y=-1.0)
    mala(p, 2.2, 1.45, .95, 1.11, 94, "lona", x=-.35, y=1.35)
    mala(p, 2.0, 1.35, .85, 2.27, 80, "lona", x=-.40, y=-.95)
    with p.cor("#5A4038"):
        p.torno("couro", [(.62, 1.11), (.66, 1.15), (.66, 1.80), (.68, 1.82), (.68, 1.95), (.62, 2.0), (0, 2.02)], (.86, .15, 0), Z, 18)  # chapeleira
    for y, g in ((.9, 8), (-.55, -12)):
        with p.em(mov(0, y, 4.85), rot(Z, g)):
            p.tubo("ferro", [(0, 0, -.34), (0, 0, -.12), (.07, 0, .02), (0, 0, .09), (-.08, 0, .04)], .018, 4)
            p.tubo("madeira_velha", [(-.72, 0, -.62), (-.40, 0, -.42), (0, 0, -.34), (.40, 0, -.42), (.72, 0, -.62)], .05, 5)
    with p.em(mov(0, .9, 4.52), rot(Z, 8)):  # paletó pendurado
        n = 16
        G = np.zeros((n + 1, 8, 3))
        for i in range(n + 1):
            a = 2 * math.pi * i / n
            for j in range(8):
                v = j / 7
                rx, ry = .74 - .10 * v + .06 * math.sin(3 * v), .13 + .14 * min(1, v * 3)
                k = 1 + .10 * math.sin(6 * a + 1.5 * v) * v
                G[i, j] = (rx * k * math.cos(a), ry * k * math.sin(a), -.02 - .28 * abs(math.cos(a)) * (1 - v) - 2.35 * v + .08 * math.sin(2 * a) * v)
        with p.cor("#5B4A50"):
            p.malha("lona", G, None, True, dupla=.02)


@peca("caixa_musica")
def caixa_musica(p):
    """Caixinha de música: madeira com filetes de latão, forro vinho, cilindro de pinos, bailarina e manivela. Tampa gira em X no fundo."""
    m = "mogno"
    x, y = .62, .46
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.torno("latao", [(.05, 0), (.07, .03), (.05, .07)], (sx * .52, sy * .36, 0), Z, 8)
    volta(p, m, ret(-x, x, -y, y), 0, [(.06, .02), (.12, .03), (.15, 0), (.58, 0)], True)
    p.chao(m, -x, x, -y, y, .06, baixo=True)
    oco(p, "couro", -x + .05, x - .05, -y + .05, y - .05, .16, .58, "z+")
    for a, b, c, d in ((-x, x, y - .05, y), (-x, x, -y, -y + .05), (-x, -x + .05, -y + .05, y - .05), (x - .05, x, -y + .05, y - .05)):
        p.chao(m, a, b, c, d, .58, veio=X)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa("latao", *sorted((sx * (x + .008), sx * (x - .10))), *sorted((sy * (y + .008), sy * (y - .10))), .16, .27, .02)
            p.caixa("latao", *sorted((sx * (x + .008), sx * (x - .07))), *sorted((sy * (y + .008), sy * (y - .07))), .50, .575, .015)
    with p.em(mov(0, y + .005, .36)):
        emblema3d(p, "latao", .15, 0, 0, 4)
    # mecanismo
    p.chao("latao", .02, x - .07, -y + .07, y - .07, .20)
    p.torno("latao", [(0, .06), (.10, .06), (.10, .50), (0, .50)], (0, 0, .33), X, 14)
    r = p.r
    for k in range(18):
        a, h = r.uniform(0, 6.28), r.uniform(.09, .47)
        d = vec(0, math.cos(a), math.sin(a))
        p.torno("ferro", [(.008, 0), (0, .03)], vec(h, 0, .33) + d * .098, d, 3)
    for k in range(9):
        p.caixa("cromado", .08 + .045 * k, .115 + .045 * k, .10, .30, .33, .345, .003)
    p.torno("latao", [(.13, 0), (.13, .02), (0, .025)], (-.30, 0, .20), Z, 14)
    p.torno("porcelana", [(.012, .22), (.02, .30), (.10, .33), (.11, .345), (.035, .38), (.028, .43), (.035, .46), (.012, .475), (.03, .50), (.03, .525), (.012, .545), (0, .55)], (-.30, 0, 0), Z, 10)
    for s in (-1, 1):
        p.tubo("porcelana", [(-.30 + s * .03, 0, .455), (-.30 + s * .09, .01, .49), (-.30 + s * .04, .02, .555)], .007, 3, False)
    # manivela em +x
    p.tubo("latao", [(x - .02, 0, .33), (x + .05, 0, .33)], .02, 6)
    p.tubo("latao", [(x + .05, 0, .33), (x + .055, .10, .46)], .015, 5)
    p.torno("porcelana", [(.012, 0), (.028, .01), (.03, .035), (0, .045)], (x + .035, .10, .46), X, 7)
    with p.como("Tampa"):
        volta(p, m, ret(-x, x, -y, y), 0, [(.585, .0), (.60, .02), (.66, .02), (.69, -.02), (.73, -.04)], True)
        p.chao(m, -x + .04, x - .04, -y + .04, y - .04, .73, veio=X)
        p.chao("cromado", -x + .06, x - .06, -y + .06, y - .06, .60, baixo=True)
        for a, b, c, d in ((-x, x, y - .06, y), (-x, x, -y, -y + .06), (-x, -x + .06, -y + .06, y - .06), (x - .06, x, -y + .06, y - .06)):
            p.chao(m, a, b, c, d, .59, baixo=True, veio=X)
        with p.em(mov(0, 0, .731), rot(X, -90)):
            emblema3d(p, "latao", .30, 0, 1, 4)
        p.caixa("latao", -.06, .06, y, y + .03, .56, .66, .01, "y-")


@peca("vela")
def vela(p):
    p.torno("latao", [(.18, 0), (.20, .02), (.28, .05), (.30, .09), (.27, .10), (.15, .06), (.12, .07), (.12, .20), (.14, .22), (.10, .22)], (0, 0, 0), Z, 16)
    p.tubo("latao", [(.26, 0, .07), (.28, 0, .16), (.24, .0, .20), (.14, 0, .16)], .016, 5)
    n, r = 14, p.r
    alt = [r.uniform(.82, .90) for _ in range(n)]
    esc_ = [r.random() < .4 for _ in range(n)]
    G = []
    for i in range(n + 1):
        a, k = 2 * math.pi * i / n, i % n
        R = .098 + (.018 if esc_[k] else 0)
        G.append([(R * math.cos(a), R * math.sin(a), .18), ((R + (.012 if esc_[k] else 0)) * math.cos(a), (R + (.012 if esc_[k] else 0)) * math.sin(a), .30 + .2 * (k % 3) * .5), (R * math.cos(a), R * math.sin(a), .62),
                  (.100 * math.cos(a), .100 * math.sin(a), alt[k]), (.080 * math.cos(a), .080 * math.sin(a), alt[k] + .01), (.05 * math.cos(a), .05 * math.sin(a), .80), (0, 0, .79)])
    with p.cor("#D9CDB0"):
        p.malha("porcelana", np.array(G))
        for k in range(4):  # cera no prato
            a = r.uniform(0, 6.28)
            p.torno("porcelana", [(.06, .085), (.05, .105), (0, .11)], (.19 * math.cos(a), .19 * math.sin(a), 0), Z, 7)
    p.tubo("borracha", [(0, 0, .78), (.006, 0, .86), (.016, .004, .91)], .010, 4)
    with p.como("LuzChama"):
        p.torno("luz", [(0, .84), (.030, .87), (.046, .92), (.040, .99), (.022, 1.08), (.008, 1.16), (0, 1.19)], (.010, .002, 0), Z, 8)


@peca("entulho")
def entulho(p):
    """Monte de reboco caído, ripas, tijolos e tiras de papel."""
    r = p.r
    f = ruga(23, .30, .8)
    n, m = 14, 12
    G = np.zeros((n + 1, m + 1, 3))
    for i in range(n + 1):
        for j in range(m + 1):
            u, v = 2 * i / n - 1, 2 * j / m - 1
            d = math.hypot(u * 1.02, v * 1.05)
            e = max(0, 1 - d ** 1.7)
            G[i, j] = (u * 2.75 * (1 + .06 * math.sin(5 * v)), v * 2.25 * (1 + .07 * math.sin(4 * u + 1)), max(-.02, .72 * e + f(u * 2.4, v * 2) * e * 1.2 - .02))
    p.malha("reboco", G)
    h = lambda x, y: max(0, .72 * max(0, 1 - math.hypot(x / 2.7, y / 2.15) ** 1.7))
    for k in range(26):  # placas de reboco
        a, d = r.uniform(0, 6.28), r.uniform(.2, 1.0) ** .7
        x, y, s = 2.45 * d * math.cos(a), 2.0 * d * math.sin(a), r.uniform(.18, .48) * (1.15 - .4 * d)
        with p.em(mov(x, y, h(x, y) + s * .22), rot(Z, r.uniform(0, 360)), rot(X, r.uniform(-38, 38)), rot(Y, r.uniform(-30, 30))):
            q = [(s * r.uniform(.7, 1.1) * math.cos(t), s * r.uniform(.6, 1.0) * math.sin(t)) for t in np.linspace(2 * math.pi, 0, r.randint(5, 7) + 1)[:-1]]
            prisma(p, "reboco", q, -.05, .06, True, True)
    for k in range(11):  # ripas
        a = r.uniform(0, 6.28)
        x, y, L = r.uniform(-1.5, 1.5), r.uniform(-1.2, 1.2), r.uniform(1.1, 2.4)
        with p.em(mov(x, y, h(x, y) + r.uniform(.12, .34)), rot(Z, math.degrees(a)), rot(Y, r.uniform(-20, 20))):
            p.caixa("madeira_velha", -L / 2, L / 2, -.085, .085, -.03, .03, .01, veio=X)
    for k in range(6):
        x, y = r.uniform(-1.9, 1.9), r.uniform(-1.6, 1.6)
        with p.em(mov(x, y, h(x, y) + .14), rot(Z, r.uniform(0, 180)), rot(X, r.uniform(-30, 30)), rot(Y, r.uniform(-25, 25))):
            p.caixa("tijolo", -.40, .40, -.19, .19, -.13, .13, .02)
    for k in range(5):
        x, y = r.uniform(-1.8, 1.8), r.uniform(-1.4, 1.4)
        with p.em(mov(x, y, h(x, y) + .22), rot(Z, r.uniform(0, 360))):
            G = [[(-.7 + .35 * i, (-.22 + .44 * j) * (1 - .1 * i), .12 * math.sin(i * 1.3 + k) + .05 * j) for j in range(2)] for i in range(5)]
            p.malha("papel_velho", G, None, dupla=.01)


@peca("jornais")
def jornais(p):
    r = p.r
    for k, (x, y, g) in enumerate(((-.55, .45, 12), (.62, .55, -34), (.05, -.45, 71), (-.75, -.70, -18), (.80, -.62, 48), (.0, .15, -7))):
        L, A = (1.25, .85) if k % 2 else (.80, 1.10)
        with p.em(mov(x, y, .006 + .022 * k), rot(Z, g)):  # a tinta de uma folha fica abaixo da folha de cima
            G = [[(-L / 2 + L * i / 4, -A / 2 + A * j / 3, .008 * math.sin(3 * i + k) ** 2 + (.045 * r.random() if (i, j) in ((0, 0), (4, 3), (0, 3), (4, 0)) else 0)) for j in range(4)] for i in range(5)]
            p.malha("papel_velho", G, None, desl=p.acaso())
            for c in range(2 if k % 2 else 1):  # colunas de texto e uma foto escura
                x0 = -L / 2 + .06 + c * L / 2
                w = (L / 2 - .10) if k % 2 else L - .14
                p.chao("borracha", x0, x0 + w * .55, A * .10, A * .36, .012)
                for i in range(6):
                    p.chao("borracha", x0, x0 + w * r.uniform(.8, 1), A * .02 - .055 * i, A * .02 - .055 * i + .014, .012)


@peca("poca")
def poca(p):
    """Lâmina d'água irregular, com a borda fina."""
    n = 30
    f = lambda a: 2.45 + .30 * math.sin(2 * a + .7) + .24 * math.sin(3 * a + 2) + .13 * math.sin(7 * a)
    A = np.linspace(0, 2 * math.pi, n + 1)
    G = np.array([[(f(a) * k * math.cos(a), f(a) * k * math.sin(a), z) for k, z in ((1.0, .002), (.975, .022), (.93, .03), (0, .03))] for a in A])
    with p.cor("#2B2A28"):
        p.malha("porcelana", G)
    for x, y, s in ((2.35, 1.9, .24), (-2.55, -1.7, .30), (2.2, -2.2, .18)):
        with p.cor("#2B2A28"):
            p.torno("porcelana", [(s, .002), (s * .92, .02), (0, .024)], (x, y, 0), Z, 11)
