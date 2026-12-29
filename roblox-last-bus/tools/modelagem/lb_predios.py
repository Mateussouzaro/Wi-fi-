"""lb_predios.py — os lotes da avenida de Bom Sossego: lojas, casas, sobrados, prédio, igreja, praça, terreno e as versões em ruínas.
Frente em y = 0 (olha para +y), fundo em y = -36, largura centrada em x, chão da calçada em z = 0.
Partes: Fixo (térreo), Cima (andar de cima, vai embora no estrago 3), Telha, Placa, Vidro. Story: LASTBUS-CIDADE"""
from lb_util import *

FUNDO = -36.0
OCRE, VERDE, ROSA, AZUL, CREME, TIJOLO = "#E3B04E", "#86B583", "#DD8A78", "#74AECB", "#EFE2C2", "#B0654A"


def paredes(p, x0, x1, z0, z1, vaos, tom, mat="parede", lat="parede", tom_l="#B9AC97", y0=FUNDO, y1=0.0, tras=True):
    with p.cor(tom):
        p.placa(mat, x0, x1, z0, z1, y1, vaos)
    with p.cor(tom_l) if tom_l else p.como(p.parte):
        vira(p, lat, [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], -X)
        vira(p, lat, [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], X)
        if tras:
            vira(p, lat, [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], -Y)


def laje(p, x0, x1, z, y0=FUNDO, y1=0.0, mat="cimento", tom="#A7A296"):
    with p.cor(tom):
        p.chao(mat, x0, x1, y0, y1, z)


def barrado(p, x0, x1, z, y, vaos, tom, mat="parede"):
    """Faixa de baixo pintada de outra cor, com filete."""
    xs = [x0] + [v for q in sorted(vaos) for v in (q[0], q[1]) if q[2] < .5] + [x1]
    for a, b in zip(xs[::2], xs[1::2]):
        if b - a > .3:
            with p.cor(tom):
                bx(p, mat, a, b, y, y + .10, 0, z, "y- z-")


def platibanda(p, x0, x1, z, alt, tom, y=0.0, prof=1.0, degrau=False):
    """Mureta do telhado com capa de cimento; degrau = miolo mais alto."""
    with p.cor(tom):
        bx(p, "parede", x0, x1, y - prof, y, z, z + alt, "z-")
        if degrau:
            m, w = (x0 + x1) / 2, (x1 - x0) * .28
            bx(p, "parede", m - w, m + w, y - prof, y, z + alt, z + alt + 1.6, "z-")
    with p.cor("#CFC7B4"):
        for a, b, h in ((x0 - .12, x1 + .12, z + alt),) + (((m - w - .15, m + w + .15, z + alt + 1.6),) if degrau else ()):
            bx(p, "cimento", a, b, y - prof - .15, y + .18, h, h + .22, "", .04)
        bx(p, "cimento", x0, x1, y, y + .20, z - .10, z + .16, "y-", .05)


def medidor(p, x, y=0.0, topo=15.0):
    """Padrão de luz: caixinha, cano e isoladores."""
    with p.cor("#B7B9B2"):
        bx(p, "metal_pintado", x - .55, x + .55, y, y + .42, 4.2, 6.1, "y-", .05)
        p.torno("metal_pintado", [(.32, 0), (.32, .04), (0, .05)], (x, y + .42, 5.35), Y, 10)
    p.tubo("ferro", [(x, y + .22, 6.1), (x, y + .22, topo), (x + .3, y + .4, topo + .35), (x + .55, y + .4, topo + .1)], .09, 6)


def luminaria_placa(p, xs, z, y=0.0):
    for x in xs:
        cano(p, "ferro", [(x, y, z), (x, y + .9, z + .5), (x, y + 1.3, z + .15)], .05, 5, .25, 2)
        with p.cor("#3C403E"):
            p.torno("metal_pintado", [(.30, 0), (.22, .22), (.06, .34)], (x, y + 1.32, z - .12), Z, 9)


def letreiro(p, nome, cx, cz, larg, y=0.0):
    with p.como("Placa"):
        placa_f(p, nome, cx, y + .55, cz, larg, esp=.4)


def caixa_col(p, W, H, y0=FUNDO, y1=0.0):
    p.solido(-W / 2, W / 2, y0, y1, 0, H)


# ------------------------------------------------------------------------------------------------ 20 studs
def loja20(p, letr, tom, bar, porta, aberta, extra):
    W, H = 19.7, 12.6
    h = W / 2
    P = (-h + 1.0, -h + 11.6, 0, 9.4)
    J = (h - 5.6, h - 1.3, 3.4, 8.2)
    paredes(p, -h, h, 0, H, [P, J], tom)
    barrado(p, -h, h, 2.6, 0, [P], bar)
    porta_aco(p, P[0], P[1], P[3], 0, porta, aberta)
    janela(p, *J, 0, "correr", grades=True)
    platibanda(p, -h, h, H, 2.8, tom, degrau=extra == "degrau")
    laje(p, -h, h, H + .1, y1=-1)
    letreiro(p, letr, P[0] / 2 + P[1] / 2 + (.8 if extra == "degrau" else 0), 11.2, 11.0)
    luminaria_placa(p, (P[0] + 2.5, P[1] - 2.0), 12.9)
    medidor(p, h - .8 if extra != "degrau" else h - .7, topo=16)
    if extra == "toldo":
        toldo(p, P[0] - .3, P[1] + .3, 9.9, 0.0, 3.6, 1.2)
    ar_cond(p, J[0] / 2 + J[1] / 2, .02, 8.9)
    caixa_dagua(p, -h + 3, -14, H + .1)
    with p.como("Placa"):
        placa_f(p, "cartaz_fechado", J[0] - 1.35, .08, 5.0, 1.7, esp=.05)
    caixa_col(p, W, H + 2.8)


for _k, _a in {"loja20_a": ("loja_padaria", OCRE, "#7E4A2E", "#A58B62", .0, "toldo"), "loja20_b": ("loja_chaveiro", AZUL, "#3A5B70", "#8E9698", .22, "degrau"),
               "loja20_c": ("loja_sorvete", ROSA, "#8E4B4B", "#7FA3A8", .0, "toldo")}.items():
    PECAS[_k] = (lambda a: lambda p: loja20(p, *a))(_a)


@peca("casa20")
def casa20(p):
    """Casinha de telha com murinho, portão de ferro e vaso na janela."""
    W, H, yf = 19.7, 10.4, -9.0
    h = W / 2
    P, J = (-6.6, -3.2, 0, 7.6), (.4, 6.6, 3.2, 7.4)
    paredes(p, -h + .6, h - .6, 0, H, [P, J], VERDE, y1=yf)
    with p.em(mov(0, yf, 0)):
        barrado(p, -h + .6, h - .6, 2.4, 0, [P], "#4F6E55")
        porta_casa(p, P[0], P[1], P[3], 0, "#7A4B2E")
        janela(p, *J, 0, "veneziana", "#EDE6D2")
        with p.cor("#8A5A3C"):  # jardineira
            bx(p, "madeira_velha", J[0] + .4, J[1] - .4, .05, .85, 2.2, 2.95, "", .04)
        for k in range(7):
            x = J[0] + .8 + .75 * k
            vira(p, "folhagem", [(x - .8, .5, 2.7), (x + .8, .4, 2.7), (x + .8, .7, 4.0), (x - .8, .6, 4.0)], Y, uv=np.array([(.02, .52), (.48, .52), (.48, .98), (.02, .98)]))
        with p.cor("#C9A24A"):
            p.torno("latao", [(.05, 0), (.20, .05), (.24, .35), (.12, .45), (0, .46)], (P[1] + 1.1, .5, 7.3), Z, 8)
        medidor(p, h - 1.6, topo=10)
    telhado(p, -h + .6, h - .6, FUNDO, yf, H, 6.2, beiral=1.6, tom_e=VERDE)
    with p.cor("#A89C88"):
        p.chao("lajota", -h, h, yf, 0, .04)
    # murinho e portão
    with p.cor(CREME):
        for a, b in ((-h, -8.0), (-1.8, h)):
            bx(p, "parede", a, b, -.5, 0, 0, 3.0)
        for x in (-8.0, -1.8):
            bx(p, "parede", x - .45, x + .45, -.75, .25, 0, 6.4)
    with p.cor("#CFC7B4"):
        bx(p, "cimento", -1.35, h, -.65, .15, 3.0, 3.2, "", .03)
        for x in (-8.0, -1.8):
            bx(p, "cimento", x - .6, x + .6, -.9, .4, 6.4, 6.65, "", .05)
    grade(p, -1.35, h - .05, 3.2, 5.6, -.25, .8, enfeite=True)
    grade(p, -7.5, -2.3, .2, 6.0, -.25, .62, "#2F4A3A", .06)
    for x, k in ((3.0, 1.0), (7.6, 1.3)):
        moita(p, x, -4.2, 0, 1.7 * k)
    p.solido(-h + .6, h - .6, FUNDO, yf, 0, H + 5)
    p.solido(-1.8, h, -.5, 0, 0, 5.6)
    p.solido(-h, -8, -.5, 0, 0, 5.6)


def moita(p, x, y, z, r, tipo=0, n=7, tom=None):
    """Arbusto de planos cruzados. tipo: 0 folha larga, 1 folha escura, 2 ipê amarelo, 3 capim."""
    U = [(.01, .51), (.51, .51), (.01, .01), (.51, .01)][tipo]
    uv = np.array([(U[0], U[1]), (U[0] + .48, U[1]), (U[0] + .48, U[1] + .48), (U[0], U[1] + .48)])
    with p.cor(tom) if tom else p.como(p.parte):
        for k in range(n):
            a = k * 2.399 + p.r.uniform(-.3, .3)
            c, s = math.cos(a), math.sin(a)
            ox, oy = x + r * .32 * math.cos(a * 1.7), y + r * .32 * math.sin(a * 1.7)
            t, q = r * p.r.uniform(.8, 1.1), p.r.uniform(-.25, .25) * r
            Q = [(ox - c * t, oy - s * t, z - .1), (ox + c * t, oy + s * t, z - .1), (ox + c * t - s * q, oy + s * t + c * q, z + 1.75 * t), (ox - c * t - s * q, oy - s * t + c * q, z + 1.75 * t)]
            n1 = [uni(vec(v[0] - x, v[1] - y, v[2] - z + .6 * r)) for v in Q]
            p.poly("folhagem", Q, n=np.array(n1), uv=uv)
            p.poly("folhagem", Q[::-1], n=np.array(n1[::-1]), uv=uv[::-1])


# ------------------------------------------------------------------------------------------------ 30 studs
@peca("casa30")
def casa30(p):
    """Casa com varanda de telha, garagem de portão ondulado e jardim."""
    W, H, yf = 29.7, 10.6, -13.0
    h = W / 2
    P, J, J2 = (-3.2, .2, 0, 7.6), (2.2, 8.0, 3.2, 7.4), (9.6, 13.0, 3.2, 7.4)
    paredes(p, -h + .4, h - .4, 0, H, [P, J, J2], CREME, y1=yf)
    with p.em(mov(0, yf, 0)):
        barrado(p, -h + .4, h - .4, 2.6, 0, [P], "#8C6E4E")
        porta_casa(p, P[0], P[1], P[3], 0, "#54707A", tipo="ferro")
        janela(p, *J, 0, "correr", cortina="#B9C7B0", grades=True)
        janela(p, *J2, 0, "veneziana", "#54707A")
    telhado(p, -h + .4, h - .4, FUNDO, yf, H, 6.8, beiral=.6, tom_e=CREME)
    # varanda: água única apoiada em três pilares
    with p.como("Telha"):
        Q = [(-4.6, yf + 8.4, 8.7), (h - .2, yf + 8.4, 8.7), (h - .2, yf - .4, 11.0), (-4.6, yf - .4, 11.0)]
        vira(p, "telha", Q, (0, .3, 1))
        with p.cor("#6F5540"):
            vira(p, "madeira_velha", [(a, b, c - .22) for a, b, c in Q], (0, -.3, -1))
            bx(p, "madeira_velha", -4.6, h - .2, yf + 8.1, yf + 8.4, 8.2, 8.75)
    with p.cor(CREME):
        for x in (-4.1, 5.2, h - .8):
            bx(p, "parede", x - .4, x + .4, yf + 7.5, yf + 8.3, 0, 8.4, "", .06)
    with p.cor("#9A5B45"):
        p.chao("ladrilho_banheiro", -4.6, h - .3, yf, yf + 8.4, .28)
        bx(p, "cimento", -4.6, h - .3, yf + 8.2, yf + 8.5, 0, .30)
    # rede de dormir
    M = [[(-3.7 + 8.5 * i / 10, yf + 6.6 + (.55 * math.sin(math.pi * i / 10)) * (j - 1), 6.0 - 3.1 * math.sin(math.pi * i / 10) + .22 * abs(j - 1)) for j in range(3)] for i in range(11)]
    with p.cor("#C46A3C"):
        p.malha("tecido_cortina", M, dupla=.03)
    # garagem ao lado
    with p.cor("#A89C88"):
        p.chao("cimento", -h, h, yf, 0, .04)
    with p.cor(CREME):
        for a, b in ((-h, -h + .7), (-4.5, -3.8), (h - .7, h)):
            bx(p, "parede", a, b, -.9, 0, 0, 7.4)
        bx(p, "parede", -3.8, h - .7, -.5, -.05, 0, 3.2)
    with p.cor("#5D7F78"):
        bx(p, "metal_pintado", -h + .7, -4.5, -.55, -.35, .3, 7.0)
        for x in np.linspace(-h + 1.1, -4.9, 13):
            bx(p, "metal_pintado", x - .14, x + .14, -.35, -.22, .3, 7.0, "y-")
        bx(p, "metal_pintado", -h + .7, -4.5, -.62, -.2, 6.8, 7.1)
    grade(p, -3.8, h - .7, 3.2, 6.6, -.27, .8, "#5D7F78", enfeite=True)
    with p.cor("#CFC7B4"):
        for a in (-h + .35, -4.15, h - .35):
            bx(p, "cimento", a - .5, a + .5, -1.05, .15, 7.4, 7.65, "", .05)
    for x, y, r in ((0.5, -2.6, 1.8), (6.4, -2.4, 2.1), (11.6, -2.6, 1.6)):
        moita(p, x, y, 0, r, 0 if x > 1 else 1)
    parabolica(p, 9, -30, H + 3.6, 1.8, 20)
    medidor(p, h - 1.0, topo=9.5) if False else None
    p.solido(-h + .4, h - .4, FUNDO, yf, 0, H + 5)
    p.solido(-h, h, -.9, 0, 0, 7)


@peca("sobrado30")
def sobrado30(p):
    """Loja embaixo, moradia em cima com sacada de ferro e ar-condicionado."""
    W, H1, H2 = 29.7, 12.4, 23.0
    h = W / 2
    A, B, C = (-h + 1.2, -h + 12.0, 0, 9.4), (-h + 13.6, -h + 23.4, 0, 9.4), (h - 5.0, h - 1.6, 0, 8.0)
    paredes(p, -h, h, 0, H1, [A, B, C], ROSA)
    barrado(p, -h, h, 2.8, 0, [A, B, C], "#7C4038", "azulejo_verde")
    porta_aco(p, A[0], A[1], 9.4, 0, "#8FA0A6")
    porta_aco(p, B[0], B[1], 9.4, 0, "#8FA0A6", .55)
    porta_casa(p, C[0], C[1], 8.0, 0, "#3E4A4C", tipo="ferro")
    letreiro(p, "loja_bazar", -h + 12.3, 11.0, 14.5)
    luminaria_placa(p, (-h + 7, -h + 17.5), 12.6)
    # laje da sacada
    with p.cor("#C9C0AE"):
        bx(p, "cimento", -h, h, -1, 3.2, H1, H1 + .55, "", .06)
    with p.como("Cima"):
        P2, J1, J2 = (-h + 3.2, -h + 9.2, H1 + .55, 20.4), (-h + 12.6, -h + 18.4, 15.8, 20.4), (h - 8.4, h - 2.6, 15.8, 20.4)
        paredes(p, -h, h, H1, H2, [P2, J1, J2], ROSA)
        janela(p, *P2, 0, "correr", cortina="#D7C9A8")
        janela(p, *J1, 0, "correr", cortina="#D7C9A8")
        janela(p, *J2, 0, "veneziana", "#EDE6D2")
        ar_cond(p, -h + 22, .02, 16.4) if False else None
        platibanda(p, -h, h, H2, 2.2, ROSA)
        laje(p, -h, h, H2 + .1, y1=-1)
        caixa_dagua(p, h - 5, -16, H2 + .1)
        parabolica(p, -h + 6, -12, H2 + .1, 1.7, -30)
        medidor(p, h - .8, topo=24.2) if False else None
        # sacada
        grade(p, -h + .1, h - .1, H1 + .55, H1 + 4.2, 3.05, .8, "#2C3130", enfeite=True)
        for s in (-1, 1):
            with p.em(mov(s * (h - .1), 1.5, 0), rot(Z, 90)):
                grade(p, -1.5, 1.5, H1 + .55, H1 + 4.2, 0, .8, "#2C3130")
        with p.cor("#2C3130"):
            bx(p, "ferro", -h, h, 2.95, 3.15, H1 + 4.2, H1 + 4.4)
        # roupa no varal
        p.tubo("borracha", [(-h + 1, 2.4, H1 + 7.6), (h - 1, 2.4, H1 + 7.6)], .025, 3, False)
        for x, c, w, a in ((-2.5, "#E6E0D0", 2.0, 2.6), (.4, "#3F6FA0", 1.7, 2.2), (2.9, "#C24A35", 1.5, 1.7), (9.5, "#E0B73E", 1.9, 2.4)):
            with p.cor(c):
                M = [[(x + w * i / 4, 2.4 + .12 * math.sin(i * 1.7 + j), H1 + 7.6 - a * j / 2) for j in range(3)] for i in range(5)]
                p.malha("tecido_cortina", M, dupla=.03)
    ar_cond(p, h - 6.8, .02, 9.4, 2.4) if False else None
    medidor(p, h - .8, topo=11.4)
    caixa_col(p, W, H2 + 2)


@peca("puxadinho30")
def puxadinho30(p):
    """Térreo pintado e o andar de cima no tijolo, com vergalhão esperando a próxima laje."""
    W, H1, H2 = 29.7, 11.6, 21.4
    h = W / 2
    A, B, J = (-h + 1.2, -h + 12.4, 0, 9.0), (3.0, 6.4, 0, 7.8), (8.2, 13.2, 3.2, 7.4)
    paredes(p, -h, h, 0, H1, [A, B, J], AZUL)
    barrado(p, -h, h, 2.6, 0, [A, B], "#35566B")
    porta_aco(p, A[0], A[1], 9.0, 0, "#A9804E")
    porta_casa(p, B[0], B[1], 7.8, 0, "#6B4A34")
    janela(p, *J, 0, "correr", grades=True, cortina="#C9A79A")
    letreiro(p, "loja_lanches", -h + 6.8, 10.5, 11.5)
    toldo(p, A[0] - .2, A[1] + .2, 9.5, 0, 3.8, 1.2, ("#2F6A4A", "#EDE4D0")) if False else None
    with p.cor("#B4AD9E"):
        bx(p, "concreto", -h - .05, h + .05, FUNDO, .9, H1, H1 + .7)
    with p.como("Cima"):
        J1, J2 = (-10.4, -4.6, 15.2, 19.4), (3.2, 9.2, 15.2, 19.4)
        paredes(p, -h, h, H1 + .7, H2, [J1, J2], None if False else "#C98F74", "tijolo", "tijolo", "#C98F74", y1=-.4)
        with p.em(mov(0, -.4, 0)):
            janela(p, *J1, 0, "correr", parede="cimento", cortina="#8FA8B5")
            janela(p, *J2, 0, "correr", parede="cimento")
        with p.cor("#A8A294"):
            for x in (-h + .5, -1.0, h - .5):
                bx(p, "concreto", x - .5, x + .5, -1.3, -.3, H1 + .7, H2 + .1)
            bx(p, "concreto", -h, h, -1.3, -.25, H2 - .9, H2 + .1)
            for x in (-h + .5, -1.0, h - .5):
                for a, b in ((-.3, -1.05), (.3, -1.05), (-.3, -.55), (.3, -.55)):
                    k = p.r.uniform(-.35, .35)
                    p.tubo("ferrugem", [(x + a, b, H2), (x + a, b, H2 + 2.0), (x + a + k, b + k * .5, H2 + 3.4)], .055, 4, False)
        laje(p, -h, h, H2 + .1, y1=-.3, mat="concreto")
        caixa_dagua(p, 6, -14, H2 + .1)
        with p.cor("#A8A294"):
            bx(p, "bloco_pintado", 4.2, 7.8, -15.8, -12.2, H2 + .1, H2 + .11) if False else None
        parabolica(p, -8, -10, H2 + .1, 2.0, 15)
        papelao(p, -3, -.6, -8, -6, H2 + .1, H2 + 1.6) if False else None
    medidor(p, 1.6, topo=13.6)
    caixa_col(p, W, H2)


@peca("loja30_a")
def loja30_a(p):
    _loja_dupla(p, 29.7, "loja_farmacia", "#E8E6DC", "#2F7F5C", "#D9DEDC", ("#2F7F5C", "#EDEDE4"))


@peca("loja30_b")
def loja30_b(p):
    _loja_dupla(p, 29.7, "loja_eletronica", OCRE, "#23484F", "#7E8A8C", ("#23484F", "#E7B93A"))


def _loja_dupla(p, W, letr, tom, bar, porta, tol):
    """Vitrine de vidro com grade recolhida e porta de enrolar ao lado."""
    H = 13.4
    h = W / 2
    V, P = (-h + 1.0, 2.6, 1.6, 9.2), (4.0, h - 1.2, 0, 9.2)
    paredes(p, -h, h, 0, H, [V, P], tom)
    barrado(p, -h, h, 1.6, 0, [P], bar)
    porta_aco(p, P[0], P[1], P[3], 0, porta)
    # vitrine
    reveste(p, "parede", *V, 0, 2.4)
    with p.cor("#8E9494"):
        for x in np.linspace(V[0], V[1], 4):
            bx(p, INOX, x - .10, x + .10, -.5, -.3, V[2], V[3])
        for z in (V[2], V[3] - .2):
            bx(p, INOX, V[0], V[1], -.5, -.3, z, z + .2)
    with p.como("Vidro"):
        vira(p, VID, [(V[0], -.4, V[2]), (V[1], -.4, V[2]), (V[1], -.4, V[3]), (V[0], -.4, V[3])], Y)
    with p.cor("#4A443B"):
        vira(p, "madeira_pintada", [(V[0], -2.4, V[2]), (V[1], -2.4, V[2]), (V[1], -2.4, V[3]), (V[0], -2.4, V[3])], Y)
        bx(p, "madeira_pintada", V[0], V[1], -2.4, -1.0, V[2] + 2.3, V[2] + 2.42)
    sinal(p, "prat_caixa2", (V[1] - .2, -1.9, V[2] + 2.42), (V[0] + .2, -1.9, V[2] + 2.42), (V[0] + .2, -1.9, V[2] + 4.6), (V[1] - .2, -1.9, V[2] + 4.6))
    sinal(p, "prat_garrafa", (V[1] - .2, -1.9, V[2] + .1), (V[0] + .2, -1.9, V[2] + .1), (V[0] + .2, -1.9, V[2] + 2.2), (V[1] - .2, -1.9, V[2] + 2.2))
    platibanda(p, -h, h, H, 3.4, tom, degrau=True)
    laje(p, -h, h, H + .1, y1=-1)
    letreiro(p, letr, 0, 15.6, 17.5)
    toldo(p, -h + .6, h - .6, 10.4, 0, 4.4, 1.3, tol, 1.35)
    medidor(p, h - .6, topo=17.4) if False else None
    with p.como("Placa"):
        placa_f(p, "cartaz_festa", V[0] + 1.5, -.28, 5.6, 2.2, esp=.02)
        placa_f(p, "cartaz_gato", V[1] - 1.5, -.28, 5.6, 2.2, esp=.02)
    ar_cond(p, h - 3, -3, H + 1.0) if False else None
    caixa_dagua(p, -h + 5, -18, H + .1)
    caixa_col(p, W, H + 3.4)


# ------------------------------------------------------------------------------------------------ 40 studs
@peca("predio40")
def predio40(p):
    """Predinho de quatro andares: portaria e lojas embaixo, janelas com ar-condicionado e grades em cima."""
    W, H1, PA, N = 39.7, 13.0, 9.6, 3
    h = W / 2
    A, B, C, D = (-h + 1.2, -h + 11.6, 0, 9.8), (-h + 13.0, -h + 23.4, 0, 9.8), (-h + 25.4, -h + 30.2, 0, 8.6), (h - 8.2, h - 1.6, 3.2, 8.4)
    paredes(p, -h, h, 0, H1, [A, B, C, D], "#D9CFB4")
    barrado(p, -h, h, 3.0, 0, [A, B, C], "#5E4A3E", "azulejo_verde")
    porta_aco(p, A[0], A[1], 9.8, 0, "#7E8A8C")
    porta_aco(p, B[0], B[1], 9.8, 0, "#B0563C")
    porta_casa(p, C[0], C[1], 8.6, 0, "#3E4A4C", tipo="ferro")
    janela(p, *D, 0, "correr", grades=True)
    letreiro(p, "loja_lan", -h + 6.4, 11.4, 10.4)
    letreiro(p, "loja_salao", -h + 18.2, 11.4, 10.4)
    with p.cor("#D9D3C4"):
        bx(p, "cimento", C[0] - .8, C[1] + .8, -.2, 3.0, 9.6, 10.1, "", .05)
        bx(p, "cimento", -h, h, -.2, .5, H1, H1 + .6, "", .06)
    with p.como("Cima"):
        T = H1 + PA * N + .6
        VJ = []
        for k in range(N):
            z = H1 + .6 + PA * k
            for x0, x1 in ((-h + 2.4, -h + 8.4), (-h + 11.2, -h + 14.2), (-h + 17.4, -h + 23.4), (-h + 26.0, -h + 29.0), (h - 8.0, h - 2.0)):
                VJ.append((x0, x1, z + 3.0, z + 7.2, k))
        paredes(p, -h, h, H1, T, [v[:4] for v in VJ], "#E6D3A6", tom_l="#D9C79C")
        r = p.r
        for i, (x0, x1, z0, z1, k) in enumerate(VJ):
            janela(p, x0, x1, z0, z1, 0, "correr", grades=False, cortina=r.choice([None, "#C9B79A", "#8FA8B5", "#B98A7A"]) if x1 - x0 > 4 else None)
            if i % 5 in (1, 3) and (i * 7 + k) % 3 != 1:
                ar_cond(p, (x0 + x1) / 2, .02, z0 - 2.3, 2.4)
        with p.cor("#B4593A"):  # colunas pintadas
            for x in (-h + 15.8, h - 9.5 + .2):
                bx(p, "parede", x - .55, x + .55, 0, .35, H1 + .6, T, "y- z-")
        for k in range(1, N):
            with p.cor("#C4BAA4"):
                bx(p, "parede", -h, h, 0, .22, H1 + .6 + PA * k - .3, H1 + .6 + PA * k + .3, "y-")
        platibanda(p, -h, h, T, 2.4, "#D8CFBA")
        laje(p, -h, h, T + .1, y1=-1)
        with p.cor("#CFC6B2"):  # casa da caixa d'água
            bx(p, "parede", -6, 6, -26, -14, T, T + 7, "z-")
        p.tubo("ferro", [(2, -14.5, T + 7), (2, -14.5, T + 15)], .10, 5)
        for k in range(4):
            p.tubo("ferro", [(.6, -14.5, T + 11 + k), (3.4, -14.5, T + 11 + k)], .035, 3, False)
        parabolica(p, 13, -9, T + .1, 1.8, 10)
        parabolica(p, -14, -12, T + .1, 1.6, 35)
    medidor(p, h - .7, topo=12.5)
    caixa_col(p, W, H1 + PA * N + 3)


@peca("casarao40")
def casarao40(p):
    """Casarão antigo: janelas em arco com molduras brancas, eira de telha e azulejo na barra."""
    W, H = 39.7, 17.0
    h = W / 2
    xs = [-14.6, -7.3, 0, 7.3, 14.6]
    V = [(x - 1.9, x + 1.9, 0 if i == 2 else 3.6, 10.6) for i, x in enumerate(xs)]
    paredes(p, -h, h, 0, H, V, "#D8A24C", tom_l="#C9A468")
    barrado(p, -h, h, 3.0, 0, [V[2]], None if False else "#7FA0B4", "azulejo_branco")
    for i, x in enumerate(xs):
        z0 = V[i][2]
        reveste(p, "parede", *V[i], 0, .8)
        with p.cor("#2F5A4C"):
            if i == 2:
                porta_casa(p, x - 1.9, x + 1.9, 8.6, 0, "#2F5A4C")
            else:
                janela(p, x - 1.9, x + 1.9, z0, 8.6, 0, "veneziana", "#2F5A4C")
        # bandeira em arco
        A = [(x + 1.9 * math.cos(t), 8.75 + 1.75 * math.sin(t)) for t in np.linspace(0, math.pi, 9)]
        with p.como("Vidro"):
            vira(p, VID, [(a, -.35, b) for a, b in A], Y)
        with p.cor(ESCURO):
            vira(p, "liso", [(x - 1.9, -.78, 8.6), (x + 1.9, -.78, 8.6), (x + 1.9, -.78, 10.6), (x - 1.9, -.78, 10.6)], Y)
        with p.cor("#D8A24C"):  # cantos do vão que o arco não ocupa
            for s in (1, -1):
                Q = [(x + s * 1.9, 10.6)] + [(x + s * 1.9 * math.cos(t), 8.75 + 1.85 * math.sin(t)) for t in np.linspace(0, math.pi / 2, 5)]
                vira(p, "parede", [(a, -.02, b) for a, b in Q], Y)
        with p.cor("#EFE8D6"):
            m = [(x + 2.15, z0)] + [(x + 2.15 * math.cos(t), 8.75 + 2.05 * math.sin(t)) for t in np.linspace(0, math.pi, 9)] + [(x - 2.15, z0)]
            for (a, b), (c, d) in zip(m[:-1], m[1:]):
                n = uni(vec(d - b, 0, -(c - a)))
                e = .28
                vira(p, "parede", [(a + n[0] * e, .16, b + n[2] * e), (c + n[0] * e, .16, d + n[2] * e), (c - n[0] * e, .16, d - n[2] * e), (a - n[0] * e, .16, b - n[2] * e)], Y)
                for s in (1, -1):
                    vira(p, "parede", [(a + s * n[0] * e, .16, b + s * n[2] * e), (c + s * n[0] * e, .16, d + s * n[2] * e), (c + s * n[0] * e, 0, d + s * n[2] * e), (a + s * n[0] * e, 0, b + s * n[2] * e)], (s * n[0], 0, s * n[2]))
            p.torno("parede", [(.34, 0), (.30, .16), (0, .18)], (x, .16, 11.0), Y, 8)
            if i != 2:
                bx(p, "parede", x - 2.6, x + 2.6, 0, .42, z0 - .42, z0, "y-", .05)
    with p.cor("#EFE8D6"):
        for x in (-h + .6, h - .6):
            bx(p, "parede", x - .6, x + .6, 0, .30, 0, H - 1.2, "y- z-")
        p.perfil("parede", [(-h, 0, H - 1.6), (h, 0, H - 1.6)], [(0, 0), (0, .25), (.3, .30), (.55, .65), (.8, .75), (1.0, 1.05), (1.2, 1.05), (1.2, 0)], Y, tampas=True) if False else bx(p, "parede", -h, h, 0, .7, H - 1.2, H - .6, "y-", .08)
        bx(p, "parede", -h, h, 0, 1.1, H - .6, H, "y-", .08)
    telhado(p, -h, h, FUNDO, 0, H, 7.2, beiral=1.8, tom_e="#C9A468")
    luminaria_placa(p, (-3.6, 3.6), 9.0)
    letreiro(p, "loja_moveis", 0, 13.6, 14)
    caixa_col(p, W, H + 5)


@peca("loja40")
def loja40(p):
    """Galpãozinho de comércio com três portas e marquise de concreto."""
    W, H = 39.7, 13.6
    h = W / 2
    Vs = [(-h + 1.4, -h + 12.4, 0, 9.6), (-h + 14.2, -h + 25.4, 0, 9.6), (-h + 27.2, h - 1.4, 0, 9.6)]
    paredes(p, -h, h, 0, H, Vs, "#C9D0C2")
    barrado(p, -h, h, 2.6, 0, Vs, "#9E3B2E")
    for v, c, a in zip(Vs, ("#8E9698", "#C9A13B", "#8E9698"), (0, .0, .35)):
        porta_aco(p, v[0], v[1], v[3], 0, c, a)
    with p.cor("#BDB6A6"):
        bx(p, "concreto", -h, h, -.3, 5.0, 10.6, 11.2, "y-", .05)
    for x, n in ((-h + 6.9, "loja_acougue"), (-h + 19.8, "loja_papelaria"), (h - 7, "loja_pet")):
        with p.como("Placa"):
            placa_f(p, n, x, 5.25, 12.3, 11.0, esp=.25)
    platibanda(p, -h, h, H, 2.6, "#C9D0C2")
    laje(p, -h, h, H + .1, y1=-1)
    caixa_dagua(p, 8, -14, H + .1)
    caixa_dagua(p, 12.4, -14, H + .1, 1.7, "#8C9294")
    parabolica(p, -12, -12, H + .1)
    medidor(p, -h + 13.3, topo=10.4)
    medidor(p, -h + 26.3, topo=10.4)
    caixa_col(p, W, H + 2.6)


# ------------------------------------------------------------------------------------------------ 50 studs
@peca("igreja50")
def igreja50(p):
    """Matriz de Bom Sossego: torre com sino, porta em arco, vitral redondo e escadaria."""
    W, H, yf = 49.7, 17.0, -8.0
    A = 13.0
    with p.cor("#D9CDB4"):
        p.chao("pedra_portuguesa", -W / 2, W / 2, FUNDO, 0, .05)
    # nave
    P = (-3.0, 3.0, .9, 9.6)
    paredes(p, -A, A, 0, H, [P], "#EFE6CF", tom_l="#E3D8BE", y1=yf)
    vira(p, "parede", [(-A, yf, H), (A, yf, H), (0, yf, H + 9.5)], Y) if False else None
    with p.cor("#EFE6CF"):
        F = [(-A, H), (A, H), (A, H + 1.2), (8.5, H + 2.2), (6.5, H + 5.6), (3.0, H + 7.2), (0, H + 9.8), (-3.0, H + 7.2), (-6.5, H + 5.6), (-8.5, H + 2.2), (-A, H + 1.2)]
        vira(p, "parede", [(a, yf, b) for a, b in F], Y)
        vira(p, "parede", [(a, yf - .8, b) for a, b in F], -Y)
    with p.cor("#4F7FA6"):
        for (a, b), (c, d) in zip(F[2:], F[3:]):
            n = uni(vec(-(d - b), 0, (c - a)))
            n = -n if n[2] < 0 else n
            for s0, s1 in (((0, 0), (0, 0)),):
                vira(p, "parede", [(a, yf + .35, b), (c, yf + .35, d), (c, yf - .95, d), (a, yf - .95, b)], tuple(n))
                vira(p, "parede", [(a, yf + .35, b), (c, yf + .35, d), (c - n[0] * .6, yf + .35, d - n[2] * .6), (a - n[0] * .6, yf + .35, b - n[2] * .6)], Y)
        for x in (-A + .7, A - .7):
            bx(p, "parede", x - .7, x + .7, yf, yf + .35, 0, H + 1.2, "y- z-")
        bx(p, "parede", -A, A, yf, yf + .45, H - .4, H + .4, "y-", .06)
    telhado(p, -A + .3, A - .3, FUNDO, yf - .8, H - .9, 6.4, eixo="y", beiral=.9, empena=None)
    reveste(p, "parede", *P, yf, .9)
    porta_a = [(3.0 * math.cos(t), 9.6 + 2.6 * math.sin(t)) for t in np.linspace(0, math.pi, 11)]
    with p.em(mov(0, yf, 0)):
        porta_casa(p, -3.0, 0, 9.6, -.3, "#6B3F24", .9)
        porta_casa(p, 0, 3.0, 9.6, -.3, "#6B3F24", .9)
        with p.cor("#8A5A3A"):
            vira(p, "madeira_pintada", [(a, .06, b) for a, b in porta_a], Y)
        with p.cor("#4F7FA6"):
            m = [(3.4, .9)] + [(3.4 * math.cos(t), 9.6 + 3.0 * math.sin(t)) for t in np.linspace(0, math.pi, 11)] + [(-3.4, .9)]
            p.tubo("parede", [(a, .15, b) for a, b in m], .32, 6, False)
        # vitral
        p.torno("parede", [(2.3, 0), (2.3, .3), (1.8, .32)], (0, 0, 17.6), Y, 18)
        for k in range(8):
            with p.cor(["#C8482F", "#E0B53A", "#3F7FA6", "#4E9A62"][k % 4]):
                t0, t1 = k * math.pi / 4, (k + 1) * math.pi / 4
                vira(p, "liso", [(0, .14, 17.6), (1.8 * math.cos(t0), .14, 17.6 + 1.8 * math.sin(t0)), (1.8 * math.cos((t0 + t1) / 2), .14, 17.6 + 1.8 * math.sin((t0 + t1) / 2)), (1.8 * math.cos(t1), .14, 17.6 + 1.8 * math.sin(t1))], Y)
        for x in (-8.2, 8.2):
            with p.como("Vidro"):
                bx(p, VID, x - 1.1, x + 1.1, .02, .06, 6, 12, "y-")
            with p.cor("#4F7FA6"):
                for a, b, c, d in ((x - 1.4, x - 1.1, 5.7, 12.3), (x + 1.1, x + 1.4, 5.7, 12.3), (x - 1.4, x + 1.4, 5.4, 5.8), (x - 1.4, x + 1.4, 12.2, 12.6)):
                    bx(p, "parede", a, b, 0, .3, c, d, "y-")
    # degraus
    with p.cor("#B9B2A2"):
        for k in range(3):
            bx(p, "cimento", -6 - k, 6 + k, yf - .1, yf + 3.6 - 1.2 * (2 - k) + .0, 0, .9 - .3 * k, "z-", .04)
    # torre
    with p.como("Cima"):
        xt = 18.0
        t = 4.6
        for z0, z1, w in ((0, 21, t), (21.8, 30, t - .5)):
            with p.cor("#EFE6CF"):
                vo = [(xt - 1.5, xt + 1.5, 23.2, 28.4)] if z0 > 5 else []
                p.placa("parede", xt - w, xt + w, z0, z1, yf - 1 + w - t, vo)
                vira(p, "parede", [(xt - w, yf - 1 - w - t, z0), (xt - w, yf - 1 + w - t, z0), (xt - w, yf - 1 + w - t, z1), (xt - w, yf - 1 - w - t, z1)], -X)
                vira(p, "parede", [(xt + w, yf - 1 - w - t, z0), (xt + w, yf - 1 + w - t, z0), (xt + w, yf - 1 + w - t, z1), (xt + w, yf - 1 - w - t, z1)], X)
                vira(p, "parede", [(xt - w, yf - 1 - w - t, z0), (xt + w, yf - 1 - w - t, z0), (xt + w, yf - 1 - w - t, z1), (xt - w, yf - 1 - w - t, z1)], -Y)
        with p.cor("#4F7FA6"):
            bx(p, "parede", xt - t - .3, xt + t + .3, yf - 1 - 2 * t - .3, yf - .7, 21, 21.8, "", .08)
            bx(p, "parede", xt - t + .1, xt + t - .1, yf - .7 - 2 * t, yf - 1.1, 30, 30.6, "", .08)
        yc = yf - 1 - t
        with p.cor(ESCURO):
            vira(p, "liso", [(xt - 1.5, yf - 3.2, 23.2), (xt + 1.5, yf - 3.2, 23.2), (xt + 1.5, yf - 3.2, 28.4), (xt - 1.5, yf - 3.2, 28.4)], Y)
        p.torno("latao", [(1.05, 0), (.82, .5), (.55, 1.3), (.3, 1.7), (0, 1.75)], (xt, yf - 2.0, 24.4), Z, 12)
        with p.cor("#B4593A") if False else p.como("Cima"):
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                e = (-b, a)
                w = t - .1
                Q = [(xt + a * w + e[0] * w, yc + b * w + e[1] * w, 30.6), (xt + a * w - e[0] * w, yc + b * w - e[1] * w, 30.6), (xt, yc, 40)]
                vira(p, "telha", Q, (a, b, .4))
        p.tubo("ferro", [(xt, yc, 39.8), (xt, yc, 43.4)], .10, 5)
        p.tubo("ferro", [(xt - .8, yc, 42.3), (xt + .8, yc, 42.3)], .09, 5)
    with p.cor("#7A4B2E"):
        for x in (-20, -15.5):  # bancos do adro
            for y in (-5.6, -5.0, -4.4):
                bx(p, "madeira_velha", x - 1.7, x + 1.7, y - .24, y + .24, 1.7, 1.86)
            for s in (-1.3, 1.3):
                bx(p, "cimento", x + s - .2, x + s + .2, -5.8, -4.2, 0, 1.7)
    p.solido(-A, A, FUNDO, yf, 0, H + 6)
    p.solido(13.4, 22.6, -18.4, -9, 0, 30)
    p.solido(-7, 7, yf, yf + 3.6, 0, .5, tipo="chao")
    p.ponto("Arvore", -18, -20, 0)


@peca("praca50")
def praca50(p):
    """Praça com coreto, canteiros, bancos e orelhão: dá para atravessar a pé."""
    W = 49.7
    h = W / 2
    with p.cor("#D9CDB4"):
        p.chao("pedra_portuguesa", -h, h, FUNDO, 0, .05)
    with p.cor("#A9A497"):
        bx(p, "parede", -h, h, FUNDO - .3, FUNDO, 0, 7)
    # coreto octogonal
    cx, cy, R = 0, -20, 8.0
    O = lambda r, z: [(cx + r * math.cos(math.radians(22.5 - 45 * k)), cy + r * math.sin(math.radians(22.5 - 45 * k)), z) for k in range(8)]
    with p.cor("#C9BFA8"):
        prisma(p, "parede", [q[:2] for q in O(R, 0)], 0, 1.6)
        prisma(p, "cimento", [q[:2] for q in O(R + .3, 0)], 1.6, 1.85)
    with p.cor("#B9B2A2"):
        for k in range(4):
            bx(p, "cimento", -2.4, 2.4, cy + R * .92 - .1, cy + R * .92 + 2.8 - .7 * k, 0, .46 * (k + 1), "z-")
    with p.cor("#E9E3D2"):
        for x, y, z in O(R - .7, 0):
            p.torno("metal_pintado", [(.32, 1.85), (.32, 2.2), (.16, 2.5), (.13, 9.6), (.26, 10.0), (.26, 10.4)], (x, y, 0), Z, 8)
    T = O(R + .9, 10.4)
    with p.como("Telha"), p.cor("#9C4A34"):
        for a, b in zip(T, T[1:] + T[:1]):
            vira(p, "telha", [a, b, (cx + (b[0] - cx) * .28, cy + (b[1] - cy) * .28, 13.4), (cx + (a[0] - cx) * .28, cy + (a[1] - cy) * .28, 13.4)], ((a[0] + b[0]) / 2 - cx, (a[1] + b[1]) / 2 - cy, 6))
            vira(p, "telha", [(cx + (a[0] - cx) * .28, cy + (a[1] - cy) * .28, 13.4), (cx + (b[0] - cx) * .28, cy + (b[1] - cy) * .28, 13.4), (cx, cy, 16.4)], ((a[0] + b[0]) / 2 - cx, (a[1] + b[1]) / 2 - cy, 3))
            vira(p, "madeira_velha", [a, b, (cx, cy, 11.4)], (0, 0, -1))
    with p.cor("#E9E3D2"):
        pts = O(R - .7, 0)
        for k in range(8):
            a, b = pts[k], pts[(k + 1) % 8]
            if (a[1] + b[1]) / 2 > cy + R * .8:
                continue
            for z in (2.4, 4.6):
                p.tubo("metal_pintado", [(a[0], a[1], z), (b[0], b[1], z)], .07, 4, False)
            for t in np.linspace(.12, .88, 6):
                p.tubo("metal_pintado", [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 2.4), (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 4.6)], .04, 3, False)
    # canteiros
    for x0, x1, y0, y1 in ((-22, -12, -33, -9), (12, 22, -33, -9)):
        with p.cor("#BDB6A6"):
            for a, b, c, d in ((x0, x1, y0, y0 + .5), (x0, x1, y1 - .5, y1), (x0, x0 + .5, y0, y1), (x1 - .5, x1, y0, y1)):
                bx(p, "cimento", a, b, c, d, 0, .9)
        p.chao("capim", x0 + .5, x1 - .5, y0 + .5, y1 - .5, .7)
        for k in range(6):
            moita(p, p.r.uniform(x0 + 2, x1 - 2), p.r.uniform(y0 + 2, y1 - 2), .7, p.r.uniform(1.2, 1.9), p.r.choice([0, 1, 3]), 5)
        p.ponto("Arvore", (x0 + x1) / 2, (y0 + y1) / 2, .7)
    for x in (-8.5, 8.5):
        with p.cor("#7A4B2E"):
            for y in (-5.2, -4.6, -4.0):
                bx(p, "madeira_velha", x - 2.2, x + 2.2, y - .24, y + .24, 1.7, 1.86)
            bx(p, "madeira_velha", x - 2.2, x + 2.2, -5.7, -5.5, 2.3, 3.3)
        for s in (-1.7, 1.7):
            bx(p, "ferro", x + s - .12, x + s + .12, -5.6, -3.9, 0, 1.7)
            bx(p, "ferro", x + s - .12, x + s + .12, -5.65, -5.45, 1.7, 3.3)
    p.ponto("Orelhao", 21, -3.5, 0)
    p.solido(-h, h, FUNDO - .3, FUNDO, 0, 7)
    p.solido(-22, -12, -33, -9, 0, .8, tipo="chao")
    p.solido(12, 22, -33, -9, 0, .8, tipo="chao")
    p.solido(-7, 7, -27, -13, 0, 1.85, tipo="chao")
    p.solido(-3, 3, -13, -10, 0, 1.0, tipo="chao")


@peca("terreno50")
def terreno50(p):
    """Terreno baldio: muro de bloco quebrado, mato e outdoor."""
    W = 49.7
    h = W / 2
    p.chao("capim", -h, h, FUNDO, -1, .05)
    T = [(-h, 7), (-19, 7), (-18.4, 5.6), (-16.8, 5.6), (-16.4, 3.4), (-14.8, 3.2), (-14.2, 1.2), (-9, .9), (-8.6, 3), (-7.2, 3.2), (-6.8, 6), (-4, 6.2), (-3.6, 7), (h, 7)]
    with p.cor("#C9C2B0"):
        for (a, za), (b, zb) in zip(T[:-1], T[1:]):
            for y, s in ((-.4, 1), (-1.0, -1)):
                vira(p, "bloco_pintado", [(a, y, 0), (b, y, 0), (b, y, zb), (a, y, za)], (0, s, 0))
            vira(p, "cimento", [(a, -.4, za), (b, -.4, zb), (b, -1.0, zb), (a, -1.0, za)], (za - zb, 0, abs(b - a)))
    with p.cor("#B9B09C"):
        for x in (-h + .3, h - .3):
            bx(p, "bloco_pintado", x - .3, x + .3, FUNDO, -.4, 0, 7)
        bx(p, "bloco_pintado", -h, h, FUNDO, FUNDO + .6, 0, 7)
    entulho(p, -15, -8, -4, .4, 1.5, 12, (("bloco_pintado", "#C9C2B0"), ("cimento", None)), 5)
    with p.como("Placa"):
        for x in (3, 19):
            p.tubo("ferrugem", [(x, -9, 0), (x, -9, 21)], .38, 8, False)
            p.tubo("ferrugem", [(x, -9, 12.0), (x, -13, 0)], .22, 6, False)
        placa_f(p, "outdoor1", 11, -8.2, 17.0, 25.6, tras="outdoor2", borda="#54483B", esp=.8)
        for x in (4, 11, 18):
            cano(p, "ferro", [(x, -8.4, 11.6), (x, -6.4, 11.2), (x, -5.6, 11.8)], .07, 5, .3, 2)
            with p.cor("#3C403E"):
                p.torno("metal_pintado", [(.4, 0), (.3, .3), (.1, .4)], (x, -5.6, 11.7), uni(vec(0, .4, -1)), 8)
    r = p.r
    for k in range(20):
        moita(p, r.uniform(-h + 2, h - 2), r.uniform(FUNDO + 2, -3), 0, r.uniform(1.0, 2.2), r.choice([3, 3, 1, 0]), 4)
    p.ponto("Arvore", -14, -24, 0)
    p.solido(-h, -16.6, -1, -.4, 0, 7)
    p.solido(-7, h, -1, -.4, 0, 7)
    p.solido(-h, h, FUNDO, FUNDO + .6, 0, 7)


@peca("galpao50")
def galpao50(p):
    """Galpão de zinco com portão de correr, janelões quebrados e tambor na porta."""
    W, H = 49.7, 18.0
    h = W / 2
    P = (-9.0, 9.0, 0, 13.0)
    Js = [(-22, -12, 9.5, 14), (12, 22, 9.5, 14)]
    paredes(p, -h, h, 0, 6.0, [P], "#B9B09C", "bloco_pintado", "bloco_pintado", "#B9B09C")
    with p.cor("#9FB0AE"):
        p.placa("zinco", -h, h, 6.0, H, 0, [P] + Js)
        for s in (-1, 1):
            vira(p, "zinco", [(s * h, FUNDO, 6), (s * h, 0, 6), (s * h, 0, H), (s * h, FUNDO, H)], (s, 0, 0))
        vira(p, "zinco", [(-h, FUNDO, 6), (h, FUNDO, 6), (h, FUNDO, H), (-h, FUNDO, H)], -Y)
    reveste(p, "zinco", *P, 0, .6)
    for a, b, tom in ((-9.4, -.1, "#7C5A3E"), (.1, 9.4, "#7C5A3E")):
        with p.cor(tom):
            vira(p, "zinco", [(a, .25, .3), (b, .25, .3), (b, .25, 12.8), (a, .25, 12.8)], Y)
            for z in (.3, 6.4, 12.5):
                bx(p, "metal_pintado", a, b, .25, .42, z, z + .35, "y-")
            for x in (a, b - .35):
                bx(p, "metal_pintado", x, x + .35, .25, .42, .3, 12.8, "y-")
    with p.cor("#4A4D4B"):
        bx(p, "ferro", -19, 19, .1, .6, 13.2, 13.7)
    for x0, x1, z0, z1 in Js:
        with p.cor("#5C6664"):
            for x in np.linspace(x0, x1, 6):
                bx(p, "ferro", x - .07, x + .07, -.1, .08, z0, z1)
            for z in np.linspace(z0, z1, 4):
                bx(p, "ferro", x0, x1, -.1, .08, z - .07, z + .07)
        with p.como("Vidro"):
            vira(p, VID, [(x0, -.02, z0), (x1, -.02, z0), (x1, -.02, z1), (x0, -.02, z1)], Y)
        with p.cor(ESCURO):
            vira(p, "liso", [(x0, -1.4, z0), (x1, -1.4, z0), (x1, -1.4, z1), (x0, -1.4, z1)], Y)
    telhado(p, -h, h, FUNDO, 0, H, 6.0, "zinco", "#A9B2AE", 1.4, "x", "Telha", "zinco", "#9FB0AE")
    for x, c in ((13, "#3A5F86"), (15.6, "#A5522E")):
        with p.cor(c):
            p.torno("pintura", [(1.15, 0), (1.15, 1.2), (1.22, 1.26), (1.15, 1.32), (1.15, 2.4), (1.22, 2.46), (1.15, 2.52), (1.15, 3.7), (1.2, 3.75), (1.08, 3.75), (1.08, 3.6), (0, 3.6)], (x, 2.2, 0), Z, 16)
    caixa_col(p, W, H + 4)


# ------------------------------------------------------------------------------------------------ enchimento
def muro(p, W, tom, portao):
    h = W / 2 - .15
    G = (-4.6, 4.6) if portao else None
    with p.cor(tom):
        for a, b in ([(-h, h)] if not G else [(-h, G[0]), (G[1], h)]):
            bx(p, "parede", a, b, -.7, 0, 0, 8.2)
    with p.cor("#CFC7B4"):
        for a, b in ([(-h, h)] if not G else [(-h, G[0]), (G[1], h)]):
            bx(p, "cimento", a, b, -.85, .15, 8.2, 8.5, "", .04)
    p.chao("capim", -h, h, FUNDO, -.7, .05)
    if G:
        with p.cor("#6B7F86"):
            for a, b in ((G[0], 0), (0, G[1])):
                bx(p, "metal_pintado", a + .1, b - .05, -.5, -.3, .3, 8.0)
                for x in np.linspace(a + .6, b - .6, 6):
                    bx(p, "metal_pintado", x - .12, x + .12, -.3, -.18, .3, 8.0, "y-")
    for k in range(int(W / 5)):
        moita(p, p.r.uniform(-h + 1.5, h - 1.5), -2.6, 5.0, p.r.uniform(2.0, 3.0), p.r.choice([0, 1]), 5)
    p.ponto("Arvore", 0, -16, 0)
    p.solido(-h, h, -.85, .1, 0, 8.4)


PECAS["muro20"] = lambda p: muro(p, 20, CREME, False)
PECAS["muro30"] = lambda p: muro(p, 30, "#B5C0B4", True)


def ruina(p, W, sem):
    """O que sobra depois do tornado: cacos de parede, laje caída, ferro torcido e madeira."""
    r = random.Random(sem)
    h = W / 2 - .3
    for lado in ("f", "e", "d", "t"):
        n = 9
        for k in range(n):
            t0, t1 = k / n, (k + 1) / n
            z0, z1 = [max(.4, 5.5 * abs(math.sin(sem + 2.1 * t + {"f": 0, "e": 1.7, "d": 3.0, "t": 4.4}[lado])) + r.uniform(-1.4, 1.4)) for t in (t0, t1)]
            if lado in "ft":
                y = -.6 if lado == "f" else FUNDO + .6
                a, b = (-h + 2 * h * t0, y), (-h + 2 * h * t1, y)
                q = (0, .35)
            else:
                x = -h + .35 if lado == "e" else h - .35
                a, b = (x, FUNDO + 35 * t0), (x, FUNDO + 35 * t1)
                q = (.35, 0)
            for s in (1, -1):
                with p.cor("#B9A88E") if s > 0 else p.cor("#C0866C"):
                    vira(p, "parede" if s > 0 else "tijolo", [(a[0] + s * q[0], a[1] + s * q[1], 0), (b[0] + s * q[0], b[1] + s * q[1], 0), (b[0] + s * q[0], b[1] + s * q[1], z1), (a[0] + s * q[0], a[1] + s * q[1], z0)], (s * q[0], s * q[1], 0))
            with p.cor("#C0866C"):
                vira(p, "tijolo", [(a[0] + q[0], a[1] + q[1], z0), (b[0] + q[0], b[1] + q[1], z1), (b[0] - q[0], b[1] - q[1], z1), (a[0] - q[0], a[1] - q[1], z0)], Z)
    entulho(p, -h, h, FUNDO + 2, -3, 6.0, int(W * 1.1), semente=sem + 1)
    with p.cor("#A8A294"):
        with p.em(mov(-h * .2, -18, 2.6), rot(Z, 20 + sem * 17), rot(X, 17)):
            bx(p, "concreto", -h * .5, h * .5, -7, 7, -.4, .4)
    for k in range(5):
        with p.em(mov(r.uniform(-h * .7, h * .7), r.uniform(-28, -6), r.uniform(1.4, 3.4)), rot(Z, r.uniform(0, 180)), rot(X, r.uniform(-24, 24))):
            with p.cor("#6F5540"):
                bx(p, "madeira_velha", -.28, .28, -r.uniform(4, 8), r.uniform(4, 8), -.28, .28)
    for k in range(6):
        x, y = r.uniform(-h * .8, h * .8), r.uniform(-30, -5)
        p.tubo("ferrugem", [(x, y, .5), (x + r.uniform(-1, 1), y, 4), (x + r.uniform(-3, 3), y + r.uniform(-2, 2), 6.5)], .07, 4, False)
    p.solido(-h, h, FUNDO, 0, 0, 3.2)


for _w in (20, 30, 40, 50):
    PECAS[f"ruina{_w}"] = (lambda w: lambda p: ruina(p, w, w // 10))(_w)
