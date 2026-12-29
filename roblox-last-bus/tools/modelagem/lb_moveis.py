"""lb_moveis.py — móveis e máquinas dos lugares de parada: rodoviária, posto, mercado e oficina. Frente em +y, origem no chão. Story: LASTBUS-CIDADE"""
from lb_props import carro_rua, CARROS
from lb_util import *

CINZA, AZULM, VERM, AMARELO = "#8D9490", "#2F5F86", "#A8372B", "#D8A62E"


def fita(p, nome, x0, x1, y, z, alt):
    """Desenho do atlas de x0 a x1, virado para +y."""
    sinal(p, nome, (x1, y, z), (x0, y, z), (x0, y, z + alt), (x1, y, z + alt))


def garrafas(p, x0, x1, y, z, n, tom, r=.16, h=.8):
    with p.cor(tom):
        for x in np.linspace(x0, x1, n):
            p.torno("plastico_bege", [(r, 0), (r, h * .6), (r * .4, h * .82), (r * .4, h), (0, h)], (x, y, z), Z, 6)


def caixinhas(p, x0, x1, y, z, r, toms=("#B98D52", "#C24A35", "#3F6FA0")):
    x = x0
    while x < x1 - .5:
        w, h = r.uniform(.5, 1.1), r.uniform(.5, 1.1)
        with p.cor(r.choice(toms)):
            bx(p, "papelao", x, min(x1, x + w), y - .35, y + .35, z, z + h, "z-")
        x += w + r.uniform(.05, .9)


# ------------------------------------------------------------------------------------------------ rodoviária
@peca("banco_rodov")
def banco_rodov(p):
    """Longarina de quatro cadeiras de plástico."""
    with p.cor(CINZA):
        p.tubo("metal_pintado", [(-4, 0, 1.55), (4, 0, 1.55)], .16, 6)
        for x in (-3, 3):
            p.tubo("metal_pintado", [(x, 0, 1.55), (x, 0, .12)], .14, 6, False)
            p.tubo("metal_pintado", [(x, -1.2, .12), (x, 1.2, .12)], .12, 6)
    with p.cor("#2B6E8C"):
        for x in (-3, -1, 1, 3):
            sec = [(.95, 1.72), (.85, 1.95), (.2, 1.82), (-.65, 1.9), (-.92, 2.3), (-1.15, 3.7), (-1.22, 3.85)]
            G = [[(x + k * .88, y, z + .10 * abs(k) ** 2) for y, z in sec] for k in (-1, -.5, 0, .5, 1)]
            p.malha("plastico_bege", G, dupla=.05)
    p.solido(-4, 4, -1.1, .95, 0, 2.0)
    p.solido(-4, 4, -1.3, -.9, 2.0, 3.8)


@peca("maquina_lanche")
def maquina_lanche(p):
    """Máquina de salgadinhos com o vidro aceso."""
    with p.cor(VERM):
        bx(p, "metal_pintado", -1.9, 1.9, -1.5, 1.2, .2, 7.4, "z-", .10)
    with p.como("LuzMaquina"), p.cor("#EAF2F0"):
        bx(p, "luz", -1.6, .8, 1.2, 1.24, 2.2, 6.9, "y-")
    for k in range(4):
        fita(p, ("prat_saco", "prat_lata2", "prat_caixa2", "prat_garrafa")[k], -1.55, .75, 1.27, 2.35 + 1.15 * k, 1.0)
    with p.cor("#23292B"):
        bx(p, "plastico_bege", 1.0, 1.7, 1.2, 1.3, 3.4, 5.6, "y-", .03)
        bx(p, "plastico_bege", -1.5, .7, 1.18, 1.26, .8, 1.7, "y-", .03)
    for x in range(9):
        with p.cor("#D9D6CB"):
            bx(p, "plastico_bege", 1.1 + .18 * (x % 3), 1.22 + .18 * (x % 3), 1.3, 1.34, 4.6 + .2 * (x // 3), 4.74 + .2 * (x // 3), "y-")
    p.solido(-1.9, 1.9, -1.5, 1.25, 0, 7.4)


@peca("bebedouro")
def bebedouro(p):
    p.caixa(INOX, -.9, .9, -.8, .8, 0, 3.2, .06, "z-")
    p.torno("inox", [(.7, 3.2), (.55, 3.05), (0, 3.0)], (0, .05, .02), Z, 12)
    cano(p, "cromado", [(0, -.5, 3.2), (0, -.5, 3.7), (0, -.1, 3.75), (0, -.1, 3.5)], .05, 5, .12, 2)
    p.ponto("Agua", 0, 1.6, 2)
    p.solido(-.9, .9, -.8, .8, 0, 3.2)


@peca("radio_emergencia")
def radio_emergencia(p):
    """Rádio amador de mesa, microfone, mapa e luminária: por onde chega a Defesa Civil."""
    with p.cor("#7A5B40"):
        bx(p, "madeira_velha", -3.2, 3.2, -1.5, 1.4, 3.0, 3.25, "", .04)
        for x in (-2.9, 2.9):
            for y in (-1.2, 1.1):
                bx(p, "madeira_velha", x - .16, x + .16, y - .16, y + .16, 0, 3.0, "z- z+")
    with p.cor("#3B4648"):
        bx(p, "metal_pintado", -2.4, .6, -1.2, .4, 3.25, 5.2, "z-", .08)
        bx(p, "metal_pintado", .9, 2.6, -1.1, .1, 3.25, 4.6, "z-", .08)
    with p.como("LuzRadio"), p.cor("#FFB45A"):
        bx(p, "luz", -2.1, -.6, .4, .44, 4.45, 4.95, "y-")
        for x in (1.2, 1.6, 2.0):
            p.torno("luz", [(.07, 0), (0, .04)], (x, .1, 4.2), Y, 6)
    with p.cor("#C9C4B4"):
        for x, z, r in ((-1.9, 3.8, .24), (-1.2, 3.8, .24), (-.4, 3.8, .16), (.1, 3.8, .16), (.15, 4.6, .2)):
            p.torno("plastico_bege", [(r, 0), (r * .85, .16), (0, .17)], (x, .4, z), Y, 9)
    with p.cor("#1D1F20"):
        for k in range(5):
            bx(p, "plastico_bege", 1.1, 2.4, .1, .13, 3.45 + .1 * k, 3.5 + .1 * k, "y-")
        p.tubo("plastico_bege", [(1.4, .9, 3.25), (1.4, .9, 3.9), (1.3, .7, 4.35)], .06, 5)
        p.macia("plastico_bege", 1.05, 1.55, .5, .9, 4.2, 4.65, .12, 0, 1, leve=True)
        cano(p, PRETO, [(1.4, 1.0, 3.3), (.7, 1.1, 3.28), (.2, .6, 3.3)], .04, 4, .2, 2)
    p.tubo("cromado", [(-2.1, -.9, 5.2), (-2.6, -1.0, 9.0)], .035, 4)
    p.ponto("Radio", 0, 2.4, 3)
    p.solido(-3.2, 3.2, -1.5, 1.4, 0, 3.3)


@peca("quadro_profissoes")
def quadro_profissoes(p):
    """Painel de ganchos com um capacete ou boné por profissão; a frente recebe os nomes pela tela do jogo."""
    with p.cor("#7A5B40"):
        bx(p, "madeira_velha", -7.2, 7.2, -.35, 0, 2.6, 9.6, "y-", .06)
        for x in (-6.8, 6.8):
            bx(p, "madeira_velha", x - .2, x + .2, -.5, -.1, 0, 2.6)
    with p.cor("#2E4A3E"):
        bx(p, "madeira_pintada", -6.8, 6.8, 0, .06, 7.6, 9.2, "y-")
    for k, tom in enumerate(("#C24A35", "#E0A030", "#E9E6DC", "#3F6FA0", "#F0EEE6", "#D8C22E", "#5E7A4A", "#7E5A8C")):
        x, z = -5.4 + 3.6 * (k % 4), 5.9 - 2.3 * (k // 4)
        p.tubo("ferro", [(x, 0, z + .9), (x, .5, z + .9), (x, .5, z + 1.1)], .05, 4)
        with p.cor(tom):
            p.torno("plastico_bege", [(.95, 0), (.92, .25), (.7, .68), (.35, .92), (0, .98)], (x, .62, z), uni(vec(0, .35, 1)), 12)
            with p.em(mov(x, .62, z), rot(X, -20)):
                p.torno("plastico_bege", [(1.25, .02), (1.2, .08), (.9, .1)], (0, .1, 0), Z, 12, 10, 170)
    p.ponto("Tela", 0, .10, 8.4)
    p.solido(-7.2, 7.2, -.5, .4, 0, 9.6)


@peca("painel_partidas")
def painel_partidas(p):
    """Painel de partidas pendurado, com relógio parado."""
    with p.cor("#2B3032"):
        bx(p, "metal_pintado", -6.6, 6.6, -.4, .4, 0, 5.3, "", .10)
    with p.como("Placa"):
        fita(p, "partidas", -6.3, 6.3, .43, .2, 4.9)
    for x in (-5.5, 5.5):
        p.tubo("ferro", [(x, 0, 5.3), (x, 0, 8.5)], .07, 4, False)
    with p.cor("#E9E6DC"):
        p.torno("plastico_bege", [(0, 0), (1.3, 0), (1.3, .25), (1.15, .3), (0, .3)], (8.6, 0, 2.8), Y, 18)
    with p.cor("#1D1F20"):
        with p.em(mov(8.6, .33, 2.8)):
            for a, l, w in ((-150, .55, .07), (120, .9, .05)):
                with p.em(rot(Y, a)):
                    bx(p, "plastico_bege", -w, w, 0, .03, 0, l, "y-")
            for k in range(12):
                with p.em(rot(Y, 30 * k)):
                    bx(p, "plastico_bege", -.03, .03, 0, .02, .95, 1.1, "y-")


# ------------------------------------------------------------------------------------------------ posto
def bomba(p, img, tom):
    """Bomba antiga de combustível, com mostrador dos dois lados, mangueira e bico."""
    with p.cor(tom):
        bx(p, "metal_pintado", -1.25, 1.25, -.95, .95, .5, 7.0, "", .12)
        bx(p, "metal_pintado", -1.05, 1.05, -.6, .6, 7.0, 8.6, "z-", .10)
    with p.cor("#3B4143"):
        bx(p, "metal_pintado", -1.4, 1.4, -1.1, 1.1, 0, .5, "z-", .05)
    for s in (1, -1):
        with p.em(rot(Z, 0 if s > 0 else 180)):
            fita(p, img, -1.08, 1.08, .97, 2.9, 3.8)
            with p.como("LuzBomba"), p.cor("#FFF0CF"):
                bx(p, "luz", -.85, .85, .6, .63, 7.2, 8.4, "y-")
    cano(p, PRETO, [(1.25, 0, 6.2), (2.0, 0, 6.0), (2.2, 0, 2.0), (1.75, .1, 1.3), (1.5, .1, 3.6)], .11, 6, .6, 4)
    with p.cor("#1D1F20"):
        p.tubo("plastico_bege", [(1.42, .1, 3.5), (1.42, .1, 4.4), (1.42, .75, 4.8)], .13, 6)
        bx(p, "plastico_bege", 1.25, 1.6, -.2, .35, 3.2, 4.6)
    p.ponto("Bico", 1.5, .4, 4.2)
    p.ponto("Uso", 0, 2.6, 3)
    p.solido(-1.4, 1.9, -1.1, 1.1, 0, 7.4)


PECAS["bomba_diesel"] = lambda p: bomba(p, "bomba_diesel", AMARELO)
PECAS["bomba_gas"] = lambda p: bomba(p, "bomba_gas", VERM)


@peca("gerador")
def gerador(p):
    """Gerador a diesel em carrinho, com cordão de partida e quadro."""
    with p.cor("#33383A"):
        for y in (-1.3, 1.3):
            p.tubo("metal_pintado", [(-2.8, y, .9), (-2.8, y, 3.9), (2.8, y, 3.9), (2.8, y, .9)], .13, 6, False, True)
        for x in (-2.8, 2.8):
            for z in (.9, 3.9):
                p.tubo("metal_pintado", [(x, -1.3, z), (x, 1.3, z)], .12, 6, False)
    with p.cor(AMARELO):
        p.macia("metal_pintado", -2.4, 1.0, -1.05, 1.05, 3.0, 4.35, .28, .02, 1, leve=True)
        bx(p, "metal_pintado", 1.0, 2.5, -1.0, 1.0, 1.2, 3.2, "", .10)
    bx(p, "ferro", -2.2, .7, -.8, .8, 1.0, 3.0, "", .08)
    for k in range(7):
        bx(p, "ferro", -2.0 + .36 * k, -1.88 + .36 * k, -.95, .95, 1.7, 2.9)
    p.torno("ferro", [(.75, 0), (.75, .3), (.5, .42), (0, .44)], (-2.3, 0, 2.0), -X, 14)
    p.torno("cromado", [(.22, 0), (.22, .2), (0, .22)], (-.7, 0, 4.35), Z, 9)
    cano(p, "ferrugem", [(.6, -.9, 2.4), (.6, -1.5, 2.6), (.6, -1.5, 5.4)], .16, 7, .3, 2)
    with p.cor("#1D1F20"):
        p.tubo("plastico_bege", [(-2.75, .5, 2.4), (-2.75, 1.0, 2.4)], .10, 5)
        bx(p, "plastico_bege", 1.2, 2.3, 1.0, 1.04, 1.5, 2.9, "y-")
    with p.como("LuzGerador"), p.cor("#FF4A30"):
        p.torno("luz", [(.12, 0), (0, .07)], (1.45, 1.04, 2.6), Y, 8)
    for x in (-1.8, 1.8):
        for s in (-1, 1):
            p.torno(PRETO, [(0, -.14), (.55, -.14), (.6, 0), (.55, .14), (0, .14)], (x, s * 1.35, .6), Y, 12)
    p.ponto("Uso", 0, 3.0, 2.5)
    p.solido(-3, 3, -1.5, 1.5, 0, 4.4)


@peca("tambor_manual")
def tambor_manual(p):
    """Tambor deitado num cavalete com bomba de manivela e galão embaixo: a opção lenta, sem energia."""
    with p.cor("#6F5540"):
        for x in (-1.6, 1.6):
            for s in (-1, 1):
                p.tubo("madeira_velha", [(x, s * 1.7, 0), (x, -s * .5, 3.4)], .2, 4, False)
    with p.cor("#2F6A4A"):
        p.torno("pintura", [(0, -2.1), (1.5, -2.1), (1.58, -2.0), (1.5, -1.9), (1.5, -.7), (1.58, -.62), (1.5, -.54), (1.5, .54), (1.58, .62), (1.5, .7), (1.5, 1.9), (1.58, 2.0), (1.5, 2.1), (0, 2.1)], (0, 0, 4.4), X, 16)
    p.tubo("ferro", [(-1.0, 0, 5.8), (-1.0, 0, 7.2)], .13, 6)
    p.torno("ferro", [(.55, -.25), (.62, 0), (.55, .25), (0, .27)], (-1.0, 0, 7.4), Y, 12)
    p.torno("ferro", [(0, -.27), (.55, -.25)], (-1.0, 0, 7.4), Y, 12)
    cano(p, PRETO, [(-1.5, 0, 7.4), (-2.6, 0, 7.2), (-2.8, .3, 3.0), (-2.7, .6, 2.2)], .10, 6, .5, 3)
    with p.como("Manivela"):
        p.tubo("ferro", [(-1.0, .3, 7.4), (-1.0, .55, 7.4), (-1.0, .55, 8.5), (-1.0, 1.3, 8.5)], .08, 6)
        with p.cor(VERM):
            p.torno("plastico_bege", [(.15, 0), (.18, .3), (.15, .6), (0, .6)], (-1.0, 1.0, 8.5), Y, 8)
    p.ponto("Uso", -1, 3.0, 3)
    p.ponto("Galao", -2.7, .7, 0)
    p.ponto("Eixo", -1.0, .55, 7.4)
    p.solido(-2, 2, -1.7, 1.7, 0, 6)


@peca("totem_preco")
def totem_preco(p):
    """Totem de preços na beira da rua."""
    with p.cor("#E9E6DC"):
        bx(p, "metal_pintado", -4.6, 4.6, -.9, .9, 0, 1.0, "z-", .1)
        for x in (-3.6, 3.6):
            p.torno("metal_pintado", [(.5, 1.0), (.42, 24), (0, 24)], (x, 0, 0), Z, 9)
    with p.cor("#E9B23A"):
        bx(p, "pintura", -5.2, 5.2, -.7, .7, 21.6, 25.6, "", .16)
    with p.como("Placa"):
        placa_f(p, "precos", 0, .55, 14.0, 6.8, tras="precos", borda="#2B3032", esp=1.1)
        placa_f(p, "posto", 0, .80, 23.6, 9.8, tras=None, borda="#2B3032", esp=.08)
        with p.em(rot(Z, 180)):
            placa_f(p, "posto", 0, .80, 23.6, 9.8, borda="#2B3032", esp=.08)
    p.solido(-4.6, 4.6, -.9, .9, 0, 20)


@peca("calibrador")
def calibrador(p):
    with p.cor(AZULM):
        bx(p, "metal_pintado", -.5, .5, -.4, .4, 0, 4.4, "z-", .08)
        p.torno("metal_pintado", [(.62, 0), (.62, .3), (.5, .36), (0, .36)], (0, .2, 5.0), Y, 12)
        bx(p, "metal_pintado", -.62, .62, -.35, .22, 4.4, 5.6, "", .05)
    with p.cor("#E9E6DC"):
        p.torno("plastico_bege", [(.46, 0), (0, .01)], (0, .57, 5.0), Y, 12)
    M = [(.5, .1, 3.2), (.9, .3, 1.2), (.4, .8, .2), (-.8, .9, .15), (-.6, .4, .2), (.6, .3, .3), (.6, .1, 3.0)]
    cano(p, PRETO, M, .07, 5, .3, 2)
    p.solido(-.6, .6, -.5, .6, 0, 5.4)


# ------------------------------------------------------------------------------------------------ mercado
PRAT = ["prat_lata", "prat_caixa", "prat_saco", "prat_garrafa", "prat_caixa2", "prat_lata2"]


def gondola(p, L, cheio, sem):
    """Gôndola de duas faces com quatro andares; cheio = parte dos andares com produto."""
    r = random.Random(sem)
    h = L / 2
    with p.cor("#D8D9D2"):
        bx(p, "plastico_bege", -h, h, -1.9, 1.9, .1, .55, "z-", .04)
        bx(p, "plastico_bege", -h, h, -.10, .10, .55, 7.6, "z-")
        for x in (-h, 0, h):
            bx(p, "plastico_bege", x - .10, x + .10, -.2, .2, 0, 7.7)
        for k in range(1, 4):
            for s in (-1, 1):
                a, b = sorted((s * .1, s * 1.6))
                bx(p, "plastico_bege", -h, h, a, b, .55 + 1.8 * k - .12, .55 + 1.8 * k)
    with p.cor(VERM):
        for k in range(4):
            for s in (-1, 1):
                y = s * (1.9 if k == 0 else 1.6)
                bx(p, "plastico_bege", -h, h, min(y, y + s * .05), max(y, y + s * .05), .30 + 1.8 * k, .55 + 1.8 * k)
    for s in (0, 180):
        with p.em(rot(Z, s)):
            for k in range(4):
                z = .56 + 1.8 * k
                y = 1.45 if k == 0 else 1.15
                n = max(1, round(L / 9.6))
                for i in range(n):
                    a, b = -h + L * i / n + .15, -h + L * (i + 1) / n - .15
                    if r.random() < cheio:
                        fita(p, r.choice(PRAT), a, b, y, z, 1.5)
                    else:
                        fita(p, "prat_vazia", a, b, y - .5, z, 1.5)
                        if r.random() < .6:
                            caixinhas(p, a + r.uniform(0, 3), b - r.uniform(0, 3), y - .1, z, r)
    for s in (-1, 1):  # ponta com cartaz
        with p.em(rot(Z, 90 * s)):
            with p.como("Placa"):
                placa_f(p, r.choice(["cartaz_feijao", "cartaz_agua"]), 0, h + .16, 5.0, 2.6, esp=.05)
    p.solido(-h, h, -1.9, 1.9, 0, 7.6)


PECAS["gondola_a"] = lambda p: gondola(p, 19, .8, 3)
PECAS["gondola_b"] = lambda p: gondola(p, 19, .5, 8)
PECAS["gondola_c"] = lambda p: gondola(p, 12, .6, 5)


@peca("gondola_tombada")
def gondola_tombada(p):
    """Gôndola caída com produtos espalhados: dá para pular por cima."""
    r = p.r
    p.cols.clear()
    with p.em(mov(0, 2.0, .2), rot(X, -82), mov(0, 0, 0)):
        gondola(p, 14, .3, 12)
    p.cols.clear()
    for _ in range(26):
        x, y = r.uniform(-8, 8), r.uniform(-4, 11)
        with p.em(mov(x, y, 0), rot(Z, r.uniform(0, 180))):
            if r.random() < .5:
                with p.cor(r.choice(["#B98D52", "#C24A35", "#3F6FA0"])):
                    bx(p, "papelao", -.35, .35, -.25, .25, 0, .6, "z-")
            else:
                with p.cor("#A9ABA8"):
                    p.torno("metal_pintado", [(.28, 0), (.28, .75), (0, .75)], (0, 0, 0) if r.random() < .5 else (0, 0, .28), Z if r.random() < .5 else X, 8)
    p.solido(-7, 7, 1, 9, 0, 2.4)


@peca("caixa_mercado")
def caixa_mercado(p):
    """Caixa do mercado: esteira, registradora, banquinho e placa com número."""
    with p.cor("#D8D9D2"):
        bx(p, "plastico_bege", -1.5, 1.5, -5.4, 3.6, 0, 3.3, "z-", .06)
    with p.cor("#1D1F20"):
        bx(p, "borracha", -1.2, 1.2, -5.0, 1.0, 3.3, 3.42, "z-")
    with p.cor(VERM):
        bx(p, "plastico_bege", -1.56, 1.56, -5.46, 3.66, 2.3, 2.7, "z- z+")
    with p.cor("#33383A"):
        bx(p, "plastico_bege", -1.0, .6, 1.5, 2.9, 3.3, 3.9, "z-", .05)
        with p.em(mov(-.2, 2.6, 3.9), rot(X, 14)):
            bx(p, "plastico_bege", -.75, .75, -.12, .12, .1, 1.3, "", .05)
        bx(p, "plastico_bege", -.25, -.15, 2.55, 2.65, 3.8, 4.1)
    with p.cor("#E9E6DC"):
        for k in range(12):
            bx(p, "plastico_bege", -.8 + .3 * (k % 4), -.6 + .3 * (k % 4), 1.62 + .28 * (k // 4), 1.8 + .28 * (k // 4), 3.9, 3.97, "z-")
        p.tubo("plastico_bege", [(1.35, 3.0, 3.3), (1.35, 3.0, 8.4)], .07, 5, False)
        bx(p, "plastico_bege", .85, 1.85, 2.6, 3.4, 8.2, 9.5, "", .05)
    p.tubo("cromado", [(2.6, 1.8, 0), (2.6, 1.8, 2.4)], .09, 6, False)
    with p.cor("#33383A"):
        p.torno("lona", [(.75, 2.4), (.8, 2.55), (.7, 2.7), (0, 2.72)], (2.6, 1.8, 0), Z, 12)
    p.solido(-1.5, 1.5, -5.4, 3.6, 0, 3.8)


@peca("banca_fruta")
def banca_fruta(p):
    """Banca de hortifrúti em degraus, com frutas já meio espalhadas."""
    r = p.r
    with p.cor("#8A6A48"):
        for k in range(3):
            bx(p, "madeira_velha", -5, 5, -1.4 + 1.3 * k - 1.2, -1.4 + 1.3 * k + .1, 0, 3.8 - .9 * k, "z-", .04)
            bx(p, "madeira_velha", -5, 5, -1.4 + 1.3 * k + .0, -1.4 + 1.3 * k + .14, 3.8 - .9 * k, 4.2 - .9 * k, "z-")
    for tom, x0, k in (("#D8742A", -4.8, 0), ("#6E8C34", -1.4, 0), ("#C23A2A", 1.9, 0), ("#C9A02C", -4.8, 1), ("#D8742A", -1.4, 1), ("#6E8C34", 1.9, 1), ("#C23A2A", -4.8, 2), ("#C9A02C", 1.9, 2)):
        with p.cor(tom):
            for i in range(8):
                x, y = x0 + .25 + .72 * (i % 4) + r.uniform(-.1, .1), -2.1 + 1.3 * k + .5 * (i // 4) + r.uniform(-.1, .1)
                p.torno("plastico_bege", [(.16, -.24), (.33, 0), (.2, .24), (0, .28)], (x, y, 4.05 - .9 * k + r.uniform(0, .12)), Z, 6)
    with p.como("Placa"):
        placa_f(p, "hortifruti", 0, -2.4, 7.4, 9.6, esp=.1)
    with p.cor("#8A6A48"):
        for x in (-4.6, 4.6):
            bx(p, "madeira_velha", x - .14, x + .14, -2.72, -2.44, 0, 8.1)
    p.solido(-5, 5, -2.7, 1.3, 0, 3.4)


@peca("geladeira")
def geladeira(p):
    """Expositor refrigerado de duas portas de vidro."""
    with p.cor("#DADCD8"):
        bx(p, "plastico_bege", -3, 3, -1.6, 1.0, 0, 8.4, "y+ z-", .06)
        for a, b, c, d in ((-3, 3, 7.4, 8.4), (-3, 3, 0, .9), (-3, -2.75, .9, 7.4), (2.75, 3, .9, 7.4), (-.14, .14, .9, 7.4)):
            bx(p, "plastico_bege", a, b, .8, 1.02, c, d, "y-")
        for z in (2.5, 4.1, 5.7):
            bx(p, "plastico_bege", -2.8, 2.8, -1.3, .6, z - .08, z)
    with p.cor("#20262A"):
        vira(p, "plastico_bege", [(-2.8, -1.35, .9), (2.8, -1.35, .9), (2.8, -1.35, 7.4), (-2.8, -1.35, 7.4)], Y)
    for z, n in ((.95, "prat_garrafa"), (2.5, "prat_garrafa"), (4.1, "prat_lata2"), (5.7, "prat_vazia")):
        fita(p, n, -2.7, 2.7, .1, z, 1.35)
    with p.como("Vidro"):
        vira(p, VID, [(-2.75, .9, .9), (2.75, .9, .9), (2.75, .9, 7.4), (-2.75, .9, 7.4)], Y)
    for x in (-.4, .4):
        p.tubo("cromado", [(x, 1.02, 3.4), (x, 1.2, 3.5), (x, 1.2, 5.0), (x, 1.02, 5.1)], .05, 5, False)
    p.solido(-3, 3, -1.6, 1.05, 0, 8.4)


@peca("freezer")
def freezer(p):
    """Freezer deitado de sorvete, tampa de correr."""
    with p.cor("#DADCD8"):
        p.macia("plastico_bege", -3.4, 3.4, -1.7, 1.7, .3, 4.0, .22, 0, 1, leve=True)
    with p.cor(AZULM):
        bx(p, "metal_pintado", -3.42, 3.42, 1.68, 1.74, 1.4, 2.6, "y-")
    with p.como("Vidro"):
        bx(p, VID, -3.1, 3.1, -1.4, 1.4, 4.0, 4.1, "z-")
    with p.cor("#33383A"):
        for a in (-3.2, -.1, 3.0):
            bx(p, "plastico_bege", a, a + .2, -1.45, 1.45, 4.0, 4.16)
    p.solido(-3.4, 3.4, -1.7, 1.7, 0, 4.1)


@peca("estante_estoque")
def estante_estoque(p):
    """Porta-paletes com caixas."""
    r = p.r
    with p.cor(AZULM):
        for x in (-6, 6):
            for y in (-1.6, 1.6):
                bx(p, "metal_pintado", x - .16, x + .16, y - .16, y + .16, 0, 12)
            for k in range(4):
                p.tubo("metal_pintado", [(x, -1.6, 1 + 3 * k), (x, 1.6, 2.6 + 3 * k)], .07, 4, False)
    with p.cor("#C8702A"):
        for z in (4, 8, 11.6):
            for y in (-1.6, 1.6):
                bx(p, "metal_pintado", -6, 6, y - .12, y + .12, z - .3, z)
    for z in (0, 4, 8):
        if z:
            with p.cor("#8A6A48"):
                bx(p, "madeira_velha", -5.9, 5.9, -1.7, 1.7, z, z + .14)
        x = -5.6
        while x < 5:
            w = r.uniform(1.6, 2.6)
            if x + w > 5.7:
                break
            if r.random() < .78:
                hh = r.uniform(1.4, 2.8)
                papelao(p, x, x + w, -1.4 + r.uniform(0, .3), 1.3 - r.uniform(0, .3), z + .15, z + hh, r.random() < .25)
            x += w + r.uniform(.1, .6)
    p.solido(-6.2, 6.2, -1.8, 1.8, 0, 12)


@peca("pallet_caixas")
def pallet_caixas(p):
    r = p.r
    with p.cor("#8A6A48"):
        for y in (-2, -1.2, -.4, .4, 1.2, 2):
            bx(p, "madeira_velha", -2.4, 2.4, y - .3, y + .3, .5, .62)
        for x in (-2.2, 0, 2.2):
            bx(p, "madeira_velha", x - .2, x + .2, -2.3, 2.3, 0, .5)
    for z in (.62, 2.3):
        for x in (-2.2, .1):
            for y in (-2.1, .1):
                if z < 1 or r.random() < .7:
                    papelao(p, x, x + 2.05, y, y + 1.95, z, z + 1.62)
    p.solido(-2.4, 2.4, -2.3, 2.3, 0, 3.4)


@peca("camara_porta")
def camara_porta(p):
    """Porta isolada da câmara fria; dobradiça na origem, folha para +x."""
    bx(p, INOX, 0, 5.6, -.35, .25, .1, 9.0, "", .08)
    with p.cor("#2B3032"):
        for z in (1.4, 7.4):
            bx(p, "plastico_bege", 0, 1.4, .25, .42, z, z + .5, "y-")
        bx(p, "plastico_bege", 4.6, 5.0, .25, .75, 4.0, 5.6, "", .05)
    p.solido(0, 5.6, -.35, .3, 0, 9)


# ------------------------------------------------------------------------------------------------ oficina
@peca("elevador_carro")
def elevador_carro(p):
    """Elevador de duas colunas com um carro em cima."""
    with p.cor(AZULM):
        for x in (-5.4, 5.4):
            bx(p, "metal_pintado", x - .5, x + .5, -.7, .7, 0, 15.0, "z-", .06)
            bx(p, "metal_pintado", x - 1.1, x + 1.1, -1.5, 1.5, 0, .25, "z-")
        bx(p, "metal_pintado", -5.4, 5.4, -.4, .4, 14.4, 15.0)
    with p.cor(AMARELO):
        for s in (-1, 1):
            bx(p, "metal_pintado", *sorted((s * 4.95, s * 4.4)), -.9, .9, 6.0, 8.2, "", .05)
            for y in (-3.4, 3.4):
                p.tubo("metal_pintado", [(s * 4.6, 0, 6.6), (s * 2.0, y, 6.6)], .24, 5)
                p.torno(PRETO, [(.4, 6.6), (.4, 6.95), (0, 6.95)], (s * 2.0, y, 0), Z, 9)
    with p.em(mov(0, 0, 5.9)):
        carro_rua(p, *CARROS["carro_sedan"][:7], "#5E7F8C", *CARROS["carro_sedan"][8:])
    p.cols.clear()
    for x in (-5.4, 5.4):
        p.solido(x - .7, x + .7, -.8, .8, 0, 15)
    p.solido(-3.2, 3.2, -8.2, 8.2, 6.8, 11.4)


@peca("bancada_oficina")
def bancada_oficina(p):
    """Bancada com morsa, painel de ferramentas penduradas e gaveteiro."""
    r = p.r
    with p.cor("#7A5B40"):
        bx(p, "madeira_velha", -6, 6, -1.6, 1.4, 3.1, 3.5, "", .05)
    with p.cor("#33383A"):
        for x in (-5.6, 5.4):
            for y in (-1.3, 1.1):
                bx(p, "metal_pintado", x - .14, x + .14, y - .14, y + .14, 0, 3.1)
        bx(p, "metal_pintado", -5.6, 5.4, -1.4, 1.2, .8, .95)
    with p.cor(VERM):
        bx(p, "metal_pintado", 1.8, 4.8, -1.3, 1.2, .95, 3.0, "z-", .05)
    for z in (1.3, 1.9, 2.5):
        p.tubo("cromado", [(2.6, 1.25, z + .2), (4.0, 1.25, z + .2)], .05, 4)
    with p.cor("#C9A46A"):
        bx(p, "madeira_velha", -6, 6, -1.75, -1.6, 4.2, 9.2, "", .03)
    r2 = [("chave", x) for x in (-5.2, -4.4, -3.6, -2.8, -2.0)] + [("martelo", -.8), ("martelo", .3), ("serrote", 2.4), ("alicate", 4.2), ("alicate", 5.0)]
    for t, x in r2:
        with p.em(mov(x, -1.5, 7.6), rot(Y, r.uniform(-5, 5))):
            if t == "chave":
                k = .8 + .12 * (x + 5.2)
                bx(p, "cromado", -.09, .09, 0, .08, -1.6 * k, 0, "y-")
                for z in (0, -1.6 * k):
                    p.torno("cromado", [(.12, 0), (.24, 0), (.24, .09), (.12, .09)], (0, 0, z), Y, 8)
            elif t == "martelo":
                with p.cor("#8A6A48"):
                    bx(p, "madeira_velha", -.09, .09, 0, .16, -2.2, .1)
                bx(p, "ferro", -.5, .42, -.04, .22, .1, .42)
            elif t == "serrote":
                vira(p, "cromado", [(-1.3, .05, -.2), (.9, .05, -.4), (.9, .05, .25), (-1.3, .05, .05)], Y)
                with p.cor("#8A6A48"):
                    bx(p, "madeira_velha", .8, 1.5, 0, .14, -.5, .4)
            else:
                for s in (-1, 1):
                    with p.cor(VERM):
                        p.tubo("plastico_bege", [(0, .08, -.3), (s * .26, .08, -1.4)], .07, 4)
                    p.tubo("cromado", [(0, .08, -.3), (s * .08, .08, .25)], .08, 4)
    # morsa
    with p.cor(AZULM):
        bx(p, "metal_pintado", -5.0, -3.6, -.2, .9, 3.5, 3.9, "z-", .04)
        bx(p, "metal_pintado", -4.9, -4.4, -.2, .9, 3.9, 4.6, "z-", .04)
        bx(p, "metal_pintado", -4.1, -3.6, -.2, .9, 3.9, 4.6, "z-", .04)
    p.tubo("cromado", [(-3.6, .35, 4.1), (-2.9, .35, 4.1)], .08, 5)
    p.tubo("cromado", [(-2.9, .35, 3.7), (-2.9, .35, 4.5)], .05, 4)
    garrafas(p, -1.6, -.4, -.8, 3.5, 3, "#33383A", .2, 1.0)
    p.ponto("Uso", 0, 3.4, 3)
    p.solido(-6, 6, -1.75, 1.4, 0, 3.6)
    p.solido(-6, 6, -1.75, -1.5, 3.6, 9.2)


@peca("estante_pecas")
def estante_pecas(p):
    """Estante de peças usadas: correias, filtros, faróis e caixas."""
    r = p.r
    with p.cor(CINZA):
        for x in (-4, 4):
            for y in (-1.1, 1.1):
                bx(p, "metal_pintado", x - .1, x + .1, y - .1, y + .1, 0, 9)
        for z in (.4, 2.6, 4.8, 7.0):
            bx(p, "metal_pintado", -4, 4, -1.1, 1.1, z, z + .12)
    p.tubo("cromado", [(-4, 0, 9.05), (4, 0, 9.05)], .06, 5)  # vara de pendurar
    for x, m, h in ((-3.35, .3, .92), (-2.45, .24, .62), (-1.7, .34, .8), (-.75, .2, .5)):  # correias, uma de cada tamanho
        p.tubo(PRETO, [(x + m * math.cos(a) * (1 + .25 * math.sin(a)), 0, 9.13 - h + h * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 15)[:-1]], .06, 4, False, True)
    for x in np.linspace(.4, 3.4, 5):
        with p.cor("#C8702A"):
            p.torno("metal_pintado", [(.28, 0), (.28, .9), (.2, 1.0), (0, 1.0)], (x, 0, 7.12), Z, 9)
    for z in (.52, 2.72, 4.92):
        x = -3.8
        while x < 3.2:
            w = r.uniform(.8, 1.8)
            if r.random() < .55:
                papelao(p, x, min(3.9, x + w), -.8, .8, z, z + r.uniform(.8, 1.7))
            elif r.random() < .6:
                p.torno("ferro", [(.0, 0), (.45, 0), (.5, .1), (.3, .2), (.3, .6), (0, .6)], (x + .5, 0, z), Z, 10)
            x += w + .15
    p.solido(-4.1, 4.1, -1.2, 1.2, 0, 9)


def pneu3d(p, c, eixo=Z, R=1.45, w=.95, aro=True):
    q = w / 2
    p.torno(PRETO, [(R * .58, -q * .8), (R * .84, -q), (R * .97, -q * .72), (R, 0), (R * .97, q * .72), (R * .84, q), (R * .58, q * .8), (R * .56, 0), (R * .58, -q * .8)], c, eixo, 14)


@peca("pilha_pneus")
def pilha_pneus(p):
    r = p.r
    for x, n in ((-1.7, 5), (1.7, 3)):
        for k in range(n):
            pneu3d(p, (x + r.uniform(-.12, .12), r.uniform(-.12, .12), .48 + .96 * k))
    with p.em(mov(4.3, .4, 1.4), rot(Y, 74)):
        pneu3d(p, (0, 0, 0))
    p.solido(-3.2, -.2, -1.5, 1.5, 0, 4.8)
    p.solido(.2, 3.2, -1.5, 1.5, 0, 2.9)


@peca("compressor")
def compressor(p):
    with p.cor(VERM):
        p.torno("pintura", [(0, -2.0), (.7, -1.9), (.95, -1.5), (.95, 1.5), (.7, 1.9), (0, 2.0)], (0, 0, 1.6), X, 14)
    bx(p, "ferro", -1.2, .2, -.5, .5, 2.5, 3.6, "", .08)
    p.torno("ferro", [(0, -.1), (.75, -.1), (.8, 0), (.75, .1), (.2, .12), (0, .12)], (-1.4, 0, 3.1), -X, 14)
    p.torno("ferro", [(.4, 0), (.4, 1.1), (0, 1.1)], (.5, 0, 3.0), X, 10)
    for x in (-1.3, 1.3):
        for s in (-1, 1):
            p.torno(PRETO, [(0, -.1), (.4, -.1), (.42, .1), (0, .1)], (x, s * .85, .42), Y, 10)
    cano(p, VERM and PRETO, [(1.6, 0, 2.6), (2.4, .6, 1.6), (2.8, 1.6, .15), (1.0, 2.2, .12), (-1.0, 1.8, .12)], .07, 5, .5, 2)
    p.solido(-2, 2, -1, 1, 0, 3.7)


@peca("tambor_a", "tambor_b")
def tambor(p):
    with p.cor(AZULM if p.chave[-1] == "a" else "#A5522E"):
        p.torno("pintura", [(1.15, 0), (1.15, 1.2), (1.22, 1.26), (1.15, 1.32), (1.15, 2.4), (1.22, 2.46), (1.15, 2.52), (1.15, 3.7), (1.2, 3.75), (1.08, 3.75), (1.08, 3.6), (0, 3.6)], (0, 0, 0), Z, 16)
    p.torno("ferro", [(.16, 0), (.14, .12), (0, .12)], (.6, 0, 3.6), Z, 7)
    p.solido(-1.1, 1.1, -1.1, 1.1, 0, 3.7)


@peca("extintor")
def extintor(p):
    with p.cor(VERM):
        p.torno("pintura", [(.36, 0), (.38, .1), (.38, 1.5), (.2, 1.8), (.1, 1.85), (0, 1.85)], (0, .45, 3.0), Z, 11)
    p.tubo("ferro", [(-.1, .45, 4.85), (.1, .45, 5.1), (.42, .45, 5.0)], .06, 4)
    cano(p, PRETO, [(.05, .5, 4.95), (.55, .6, 4.6), (.5, .6, 3.4)], .06, 5, .2, 2)
    with p.como("Placa"):
        placa_f(p, "extintor", 0, .06, 6.6, 1.5, esp=.05)


@peca("mesa_bar")
def mesa_bar(p):
    """Mesa e quatro cadeiras de plástico de boteco, uma virada."""
    with p.cor("#E3DFD0"):
        p.torno("plastico_bege", [(0, 2.9), (1.9, 2.9), (1.95, 3.0), (1.9, 3.1), (0, 3.1)], (0, 0, 0), Z, 14)
        for a in range(4):
            t = math.radians(45 + 90 * a)
            p.tubo("plastico_bege", [(1.0 * math.cos(t), 1.0 * math.sin(t), 2.9), (1.5 * math.cos(t), 1.5 * math.sin(t), 0)], .11, 5, False)

        def cad():
            for x in (-.7, .7):
                for y in (-.7, .7):
                    p.tubo("plastico_bege", [(x * .9, y * .9, 1.7), (x * 1.15, y * 1.15, 0)], .09, 4, False)
            bx(p, "plastico_bege", -.85, .85, -.8, .85, 1.65, 1.8, "", .04)
            for k in range(4):
                bx(p, "plastico_bege", -.65 + .38 * k, -.45 + .38 * k, -.95, -.82, 1.8, 3.3)
            bx(p, "plastico_bege", -.85, .85, -1.0, -.8, 3.2, 3.6, "", .04)
        for a, d in ((10, 2.9), (125, 3.2)):
            with p.em(rot(Z, a), mov(0, -d, 0)):
                cad()
        with p.em(mov(3.4, 2.2, .9), rot(Z, 40), rot(X, 90)):
            cad()
    p.solido(-1.8, 1.8, -1.8, 1.8, 0, 3)


# ------------------------------------------------------------------------------------------------ gente e sinal de resgate
@peca("sinal_resgate")
def sinal_resgate(p):
    """Ponto de resgate: mastro com bandeira laranja, sinalizador aceso e caixote para sentar."""
    p.tubo("metal_pintado", [(0, 0, 0), (0, 0, 13)], .12, 6)
    with p.cor("#E0551E"):
        M = [[(.1 + 3.6 * i / 6, .35 * math.sin(i * 1.1 + .4 * j), 12.7 - 2.6 * j / 3 - .14 * i) for j in range(4)] for i in range(7)]
        p.malha("tecido_cortina", M, dupla=.03)
    caixote(p, -3.6, -1.4, -1, 1, 0, 1.8)
    with p.cor("#33383A"):
        p.torno("metal_pintado", [(.3, 0), (.24, .9), (0, .9)], (2.2, .6, 0), Z, 8)
    with p.como("LuzSinal"), p.cor("#FF5A2A"):
        p.torno("luz", [(.16, .9), (.2, 1.2), (0, 1.7)], (2.2, .6, 0), Z, 7)
    p.ponto("Chama", 2.2, .6, 1.8)
    p.ponto("Espera", 0, 3, 0)
