"""lb_itens.py — o que se carrega (itens), o Devorador (funil em anéis), a base da supercélula e os destroços. Itens: origem no fundo, frente +y. Story: LASTBUS-CIDADE"""
from lb_props import carro_rua, CARROS
from lb_moveis import pneu3d
from lb_util import *

VERM, AMARELO, AZUL, BEGE = "#A8372B", "#E0A92C", "#2F5F86", "#E3DFD0"


def coracao(p, cx, y, cz, r, tom="#D8433A"):
    """Coração em relevo: o símbolo da enfermaria do jogo."""
    P = [(r * .062 * 16 * math.sin(t) ** 3, r * .062 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in np.linspace(0, 2 * math.pi, 19)[:-1]]
    with p.cor(tom):
        vira(p, "plastico_bege", [(cx + a, y, cz + b) for a, b in P], Y)


@peca("item_galao")
def galao(p):
    """Galão de diesel de 20 litros, amarelo, com alça tripla e bico."""
    with p.cor(AMARELO):
        p.macia("plastico_bege", -.95, .95, -.48, .48, 0, 2.35, .20, .03, 2, leve=True)
        for y in (-.26, 0, .26):
            cano(p, "plastico_bege", [(-.62, y, 2.3), (-.62, y, 2.72), (.40, y, 2.72), (.40, y, 2.3)], .075, 5, .16, 2)
        for s in (-1, 1):   # X prensado na lateral
            for a, b in (((-.62, .45), (.62, 1.9)), ((-.62, 1.9), (.62, .45))):
                p.tubo("plastico_bege", [(a[0], s * .47, a[1]), (b[0], s * .47, b[1])], .06, 4, False)
    with p.cor(VERM):
        p.torno("plastico_bege", [(.20, 0), (.20, .22), (.14, .28), (0, .28)], (.72, 0, 2.3), uni(vec(.35, 0, 1)), 9)
    p.ponto("Mao", -.1, 0, 2.72)
    p.ponto("Bico", .82, 0, 2.55)


@peca("item_agua")
def agua(p):
    with p.cor("#7FB6D6"):
        p.torno("plastico_bege", [(.46, 0), (.5, .08), (.5, .5), (.46, .56), (.5, .62), (.5, 1.2), (.46, 1.26), (.5, 1.32), (.42, 1.6), (.18, 1.82), (.16, 1.95), (0, 1.95)], (0, 0, 0), Z, 12)
    with p.cor(AZUL):
        p.torno("plastico_bege", [(.19, 1.92), (.19, 2.12), (0, 2.13)], (0, 0, 0), Z, 9)
    with p.cor("#E9EEF0"):
        p.torno("plastico_bege", [(.515, .66), (.515, 1.16)], (0, 0, 0), Z, 12)
    p.ponto("Mao", 0, 0, 1.5)


@peca("item_comida")
def comida(p):
    """Feijão enlatado e pacote de bolacha."""
    with p.cor("#7A2E22"):
        p.torno("plastico_bege", [(.42, .08), (.42, 1.02)], (-.35, 0, 0), Z, 12)
    p.torno("cromado", [(.4, 0), (.44, .04), (.44, .1), (.42, .1)], (-.35, 0, 0), Z, 12)
    p.torno("cromado", [(.42, 1.0), (.44, 1.0), (.44, 1.08), (.38, 1.08), (.38, 1.04), (0, 1.04)], (-.35, 0, 0), Z, 12)
    with p.cor("#E3B53A"):
        p.macia("plastico_bege", .16, .92, -.26, .26, 0, 1.3, .10, .06, 1, leve=True)
    with p.cor(BEGE):
        p.torno("plastico_bege", [(.425, .32), (.425, .78)], (-.35, 0, 0), Z, 12)
    p.ponto("Mao", 0, 0, .7)


@peca("item_coxinha")
def coxinha(p):
    """A coxinha: cura quase tudo."""
    with p.cor("#C98A3A"):
        p.torno("parede", [(0, 0), (.32, .02), (.52, .18), (.56, .42), (.44, .74), (.24, 1.02), (.09, 1.26), (0, 1.34)], (0, 0, .12), Z, 14)
    with p.cor("#EFEBDD"):
        p.torno("papel_velho", [(.30, 0), (.66, .22), (.70, .34)], (0, 0, 0), Z, 12, ondas=None)
        p.torno("papel_velho", [(.69, .34), (.29, .01)], (0, 0, 0), Z, 12)
    p.ponto("Mao", 0, 0, .5)


@peca("item_remedio")
def remedio(p):
    """Maleta de primeiros socorros com um coração."""
    with p.cor(BEGE):
        bx(p, "plastico_bege", -.95, .95, -.36, .36, 0, 1.36, "", .10)
        cano(p, "plastico_bege", [(-.36, 0, 1.34), (-.36, 0, 1.66), (.36, 0, 1.66), (.36, 0, 1.34)], .07, 5, .14, 2)
    coracao(p, 0, .37, .68, .52)
    with p.em(rot(Z, 180)):
        coracao(p, 0, .37, .68, .52)
    with p.cor("#8C9089"):
        for x in (-.6, .6):
            bx(p, "metal_pintado", x - .12, x + .12, .34, .42, .82, 1.06, "y-")
    p.ponto("Mao", 0, 0, 1.66)


@peca("item_atadura")
def atadura(p):
    with p.cor("#EFEBDD"):
        p.torno("linho", [(.12, -.3), (.46, -.3), (.48, 0), (.46, .3), (.12, .3)], (0, 0, .48), Y, 14)
        p.macia("linho", .30, 1.0, -.29, .29, 0, .07, .03, 0, 1, leve=True)
    p.ponto("Mao", 0, 0, .5)


@peca("item_bateria")
def bateria(p):
    with p.cor("#2B3032"):
        bx(p, "plastico_bege", -.9, .9, -.52, .52, 0, 1.12, "", .06)
    with p.cor(VERM):
        bx(p, "plastico_bege", -.94, .94, -.56, .56, 1.12, 1.36, "", .05)
        p.torno("plastico_bege", [(.15, 1.36), (.13, 1.56), (0, 1.56)], (-.6, .2, 0), Z, 8)
    p.torno("latao", [(.13, 1.36), (.11, 1.54), (0, 1.54)], (.6, .2, 0), Z, 8)
    with p.cor(AMARELO):
        vira(p, "plastico_bege", [(-.7, .525, .25), (.7, .525, .25), (.7, .525, .9), (-.7, .525, .9)], Y)
    cano(p, PRETO, [(-.8, -.2, 1.3), (-.6, -.2, 1.9), (.6, -.2, 1.9), (.8, -.2, 1.3)], .06, 5, .3, 3)
    p.ponto("Mao", 0, -.2, 1.9)


@peca("item_pneu")
def pneu(p):
    """Pneu de ônibus em pé."""
    pneu3d(p, (0, 0, 1.75), X, 1.75, 1.05)
    for a in range(14):
        t = math.radians(a * 360 / 14)
        with p.em(mov(0, 0, 1.75), rot(X, math.degrees(t))):
            for s in (-1, 1):
                bx(p, PRETO, *sorted((s * .06, s * .46)), -.14, .14, 1.66, 1.80, "z-")
    p.ponto("Mao", 0, 0, 1.75)


@peca("item_ferramenta")
def ferramenta(p):
    with p.cor(VERM):
        bx(p, "metal_pintado", -1.15, 1.15, -.5, .5, 0, .86, "", .06)
        bx(p, "metal_pintado", -1.0, 1.0, -.34, .34, .86, 1.12, "z-", .10)
    cano(p, "cromado", [(-.5, 0, 1.1), (-.5, 0, 1.46), (.5, 0, 1.46), (.5, 0, 1.1)], .06, 5, .12, 2)
    for x in (-.7, .7):
        bx(p, "cromado", x - .12, x + .12, .5, .57, .62, .95, "y-")
    p.tubo("cromado", [(-.9, .1, 1.1), (.1, .2, 1.34)], .06, 5)
    p.ponto("Mao", 0, 0, 1.46)


@peca("item_sucata")
def sucata(p):
    """Trouxa de ferro velho: engrenagem, cano e chapa."""
    A = []
    for k in range(20):
        r = .74 if k % 2 < 1 else .56
        for d in (-.10, .10):
            t = math.radians(18 * k) + d
            A.append((r * math.cos(t), r * math.sin(t)))
    with p.em(mov(-.1, .1, .62), rot(X, 68), rot(Z, 14)):
        prisma(p, "ferrugem", A, -.12, .12, baixo=True)
        p.torno("ferro", [(.3, .12), (.3, .3), (.14, .3), (.14, .12)], (0, 0, 0), Z, 10)
    p.tubo("ferro", [(-1.1, -.2, .2), (1.0, -.35, .5)], .17, 8)
    with p.em(mov(.45, .25, .1), rot(X, -10), rot(Y, 24)):
        bx(p, "zinco", -.6, .7, -.5, .5, 0, .06)
    p.torno("cromado", [(.0, 0), (.24, 0), (.24, .16), (.12, .2), (.12, .5), (0, .5)], (.75, -.05, .5), uni(vec(.4, .1, 1)), 6)
    p.ponto("Mao", 0, 0, .7)


@peca("item_correia")
def correia(p):
    """Correia do motor."""
    P = [(.75 * math.cos(a) * (1 + .18 * math.cos(2 * a)), .58 * math.sin(a), .12 + .05 * math.sin(3 * a)) for a in np.linspace(0, 2 * math.pi, 21)[:-1]]
    p.tubo(PRETO, P, .10, 5, False, True)
    p.tubo(PRETO, [(x * .74 + .1, y * .74 - .06, z + .16) for x, y, z in P], .10, 5, False, True)
    p.ponto("Mao", 0, .5, .2)


@peca("item_lanterna")
def lanterna(p):
    with p.cor("#33383A"):
        p.torno("plastico_bege", [(0, 0), (.18, 0), (.2, .1), (.18, 1.0), (.22, 1.1), (.36, 1.4), (.36, 1.62), (.30, 1.62)], (0, 0, 0), Z, 11)
    with p.cor(AMARELO):
        p.torno("plastico_bege", [(.21, .72), (.21, .92)], (0, 0, 0), Z, 11)
    with p.como("LuzLanterna"), p.cor("#FFF3D0"):
        p.torno("luz", [(.31, 1.58), (0, 1.58)], (0, 0, 0), Z, 11)
    p.ponto("Mao", 0, 0, .5)
    p.ponto("Foco", 0, 0, 1.7)


@peca("item_sinalizador")
def sinalizador(p):
    with p.cor(VERM):
        p.torno("plastico_bege", [(0, 0), (.17, 0), (.17, 1.5), (0, 1.5)], (0, 0, 0), Z, 10)
    with p.cor("#33383A"):
        p.torno("plastico_bege", [(.19, 1.2), (.19, 1.6), (0, 1.62)], (0, 0, 0), Z, 10)
    p.ponto("Mao", 0, 0, .6)
    p.ponto("Chama", 0, 0, 1.7)


@peca("item_radio")
def peca_radio(p):
    """Peça de rádio: placa com válvulas e bobina (são três)."""
    with p.cor("#2F6A4A"):
        bx(p, "plastico_bege", -.9, .9, -.6, .6, .1, .2, "", .02)
    for x, h in ((-.6, .8), (-.2, .66)):
        with p.como("LuzPeca"), p.cor("#FF9A3A"):
            p.torno("luz", [(.07, .3), (.09, .3 + h * .5), (0, .3 + h * .6)], (x, .2, 0), Z, 6)
        with p.como("Vidro"):
            p.torno(VID, [(.17, .28), (.19, .3 + h * .6), (.10, .3 + h * .9), (0, .3 + h)], (x, .2, 0), Z, 9)
        p.torno("cromado", [(.19, .2), (.19, .32), (0, .32)], (x, .2, 0), Z, 9)
    for k in range(6):
        p.tubo("latao", [(.45 + .24 * math.cos(a), -.05 + .10 * (k - 2.5), .46 + .24 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 9)[:-1]], .04, 4, False, True)
    with p.cor("#C9A02C"):
        for x in (-.7, -.4, -.1):
            p.torno("plastico_bege", [(.09, .2), (.09, .5), (0, .5)], (x, -.35, 0), Z, 7)
    p.ponto("Mao", 0, 0, .3)


# ------------------------------------------------------------------------------------------------ O Devorador
ALT = 700.0
RAIO_F = lambda t: 34 + 26 * t + 60 * t ** 2 + 250 * t ** 4.2       # raio do funil de 0 (chão) a 1 (nuvem)


@peca("tornado")
def tornado(p):
    """Funil em dez anéis encaixados + véu + saia de poeira. O jogo gira cada anel, balança a espinha e muda a escala com a distância."""
    n = 10
    T = [(k / n) ** 1.18 for k in range(n + 1)]
    seg = 28
    for camada, mat, ex, tw in (("Anel", "funil", 1.0, 0.0), ("Veu", "funil_nevoa", 1.24, .5)):
        for k in range(n):
            a, b = T[k], T[k + 1]
            d = (b - a) * .30
            a, b = max(0, a - d), min(1.04, b + d)
            with p.como(f"{camada}{k + 1:02d}"):
                linhas = []
                m = 5
                for i in range(m):
                    t = a + (b - a) * i / (m - 1)
                    # a boca de cima passa por fora do anel seguinte: visto do chão, um continua no outro sem degrau
                    r = (RAIO_F(min(t, 1.0)) + (10 if t > 1 else 0)) * ex * (.965 + .075 * i / (m - 1))
                    linhas.append([(r * (1 + .02 * math.sin(3 * q + 5 * t)) * math.cos(q), r * (1 + .02 * math.sin(2 * q + 7 * t)) * math.sin(q), t * ALT) for q in np.linspace(0, 2 * math.pi, seg + 1)])
                uv = [[(2 * j / seg + tw, i / (m - 1)) for j in range(seg + 1)] for i in range(m)]
                p.malha(mat, linhas, np.array(uv), inverte=True)
    for j, (r0, r1, h, w) in enumerate(((58, 128, 74, 3), (84, 205, 46, 4))):
        with p.como(f"Saia{j + 1}"):
            L = []
            for i in range(5):
                t = i / 4
                r = r0 + (r1 - r0) * t ** 1.7
                L.append([(r * math.cos(q) * (1 + .06 * math.sin(3 * q + j)), r * math.sin(q), -3 + h * t ** .8) for q in np.linspace(0, 2 * math.pi, 33)])
            p.malha("poeirao", L, np.array([[(w * k / 32, i / 4) for k in range(33)] for i in range(5)]), inverte=True)


@peca("nuvem_teto")
def nuvem_teto(p):
    """Base da supercélula: dois discos em cúpula vistos de baixo, com o centro descendo até o funil. Raio 1500, em quartos (peça do Roblox vai até 2048)."""
    ks = [0, .10, .22, .38, .56, .76, 1.0]
    for j, (R, z0, dz) in enumerate(((1500, 640, 210), (1050, 610, 120))):
        for q4 in range(4):
            with p.como(f"Teto{j + 1}{'ABCD'[q4]}"):
                qs = np.linspace(q4 * math.pi / 2 - .012, (q4 + 1) * math.pi / 2 + .012, 11)    # um quarto entra um dedo no outro: sem fresta
                G = [[(R * k * math.cos(q), R * k * math.sin(q), z0 + dz * k ** .8) for q in qs] for k in ks]
                uv = [[(.5 + .5 * k * math.cos(q), .5 + .5 * k * math.sin(q)) for q in qs] for k in ks]
                p.malha("nuvem_giro", G, np.array(uv), inverte=True)   # de frente para baixo: é de lá que se olha


@peca("destroco_telha", "destroco_tabua", "destroco_chapa")
def destroco(p):
    k = p.chave.split("_")[1]
    if k == "telha":
        p.malha("telha", [[(x, y, .3 * math.cos(x * 2)) for x in np.linspace(-2, 2, 5)] for y in (-3, 3)], dupla=.1)
    elif k == "tabua":
        with p.cor("#7A5B40"):
            bx(p, "madeira_velha", -.4, .4, -4, 4, -.12, .12)
            bx(p, "madeira_velha", -1.6, 1.6, 2.4, 3.0, .12, .3)
    else:
        p.malha("zinco", [[(x, y, .5 * math.sin(y * .5) + .12 * math.cos(x * 5)) for x in np.linspace(-3, 3, 9)] for y in np.linspace(-5, 5, 5)], dupla=.05)


@peca("vaca")
def vaca(p):
    """Mimosa. Ela sempre volta."""
    with p.cor("#EDE8DC"):
        p.macia("parede", -1.35, 1.35, -3.2, 2.7, 2.6, 5.4, .9, .1, 2)
        for x in (-.85, .85):
            for y in (-2.4, 1.9):
                p.tubo("parede", [(x, y, 3.2), (x, y, .5)], .38, 7)
        p.macia("parede", -.72, .72, 3.0, 5.0, 4.6, 6.1, .42, 0, 2)
        p.tubo("parede", [(0, 2.2, 4.6), (0, 3.6, 5.2)], .85, 8)
    with p.cor("#2B2826"):
        for x in (-.85, .85):
            for y in (-2.4, 1.9):
                p.torno("parede", [(.42, 0), (.38, .55), (0, .55)], (x, y, 0), Z, 7)
        for c, a in (((-1.42, -1.2, 4.3), 1.1), ((1.42, .8, 4.5), 1.0), ((1.42, -2.2, 3.8), .7), ((-1.42, 1.6, 3.9), .7)):
            p.poly("parede", [(c[0], c[1] + a * math.cos(t) * (1 + .25 * math.sin(3 * t)), c[2] + .8 * a * math.sin(t)) for t in (np.linspace(0, 2 * math.pi, 11)[:-1] * (1 if c[0] > 0 else -1))])
        for x in (-.46, .46):
            p.torno("parede", [(.13, 0), (.1, .06), (0, .08)], (x * 1.45, 4.3, 5.6), X * np.sign(x), 7)
        for s in (-1, 1):
            p.macia("parede", *sorted((s * .7, s * 1.5)), 3.1, 3.5, 5.4, 5.9, .16, 0, 1, leve=True)
        p.tubo("parede", [(0, -3.2, 5.0), (0, -3.7, 4.0), (0, -3.6, 2.6)], .10, 5, False)
        p.macia("parede", -.2, .2, -3.8, -3.4, 1.9, 2.7, .12, 0, 1, leve=True)
    with p.cor("#D9A08F"):
        p.macia("parede", -.62, .62, 4.7, 5.3, 4.55, 5.35, .24, 0, 1, leve=True)
        p.macia("parede", -.6, .6, -1.9, -.8, 2.2, 2.8, .3, 0, 1, leve=True)
    with p.cor("#C9B68C"):
        for s in (-1, 1):
            p.tubo("parede", [(s * .45, 3.3, 6.0), (s * .95, 3.3, 6.4), (s * .9, 3.4, 6.95)], .12, 5)
