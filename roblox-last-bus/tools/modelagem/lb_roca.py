"""lb_roca.py — máquinas, postes, bichos e coisas de fazenda do Vale do Sossego (km 10 a 25). Origem no chão, frente em +y.
Partes que se mexem no jogo: Gira (catavento), Balde e Manivela (poço), Agua (balde cheio). Story: LASTBUS-ROCA"""
from lb_moveis import pneu3d
from lb_predios import *
from lb_props import *
from lb_rural import eucalipto, tufo, mourao, cerca, pedra, boi, aneis_corpo, pe

FERRO, VERM, CAL, ANIL = "#6E7572", "#B4382A", "#EFE9DB", "#3F6E9A"
PALHA = "#F6E9CC"


def barra(p, a, b, r=.12, mat="ferro", seg=4):
    p.tubo(mat, [a, b], r, seg, False)


def torre(p, b, t, z0, z1, n, r=.14, mat="ferro", cruz=True):
    """Treliça de quatro pés: meia base b embaixo e t em cima, com n andares."""
    q = lambda k: (b + (t - b) * k / n, z0 + (z1 - z0) * k / n)
    C = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    for x, y in C:
        barra(p, (x * b, y * b, z0), (x * t, y * t, z1), r, mat)
    for k in range(n):
        (a, za), (c, zc) = q(k), q(k + 1)
        for i in range(4):
            (x0, y0), (x1, y1) = C[i], C[(i + 1) % 4]
            barra(p, (x0 * c, y0 * c, zc), (x1 * c, y1 * c, zc), r * .7, mat)
            barra(p, (x0 * a, y0 * a, za), (x1 * c, y1 * c, zc), r * .55, mat)
            if cruz:
                barra(p, (x1 * a, y1 * a, za), (x0 * c, y0 * c, zc), r * .55, mat)


# ------------------------------------------------------------------------------------------------ luz e fio
@peca("poste_rural")
def poste_rural(p):
    """Poste de eucalipto torto, uma cruzeta e a mão-francesa."""
    with p.cor("#B7A48C"):
        p.tubo("tabua", [(0, 0, -.4), (.10, .06, 9), (-.06, .02, 18), (0, 0, 27)], .46, 8, raios=[.50, .44, .38, .30])
    with p.cor("#A08D77"):
        bx(p, "tabua", -3.6, 3.6, -.17, .17, 24.8, 25.3, "", .04)
        for s in (-1, 1):
            barra(p, (s * 2.3, .2, 24.8), (0, .34, 22.9), .07)
    for x in (-3.2, 0, 3.2):
        with p.cor("#7A4B3A"):
            p.torno("porcelana", [(.10, 0), (.24, .14), (.13, .30), (.21, .46), (.10, .60), (0, .62)], (x, 0, 25.3 if x else 27.0), Z, 7)
    with p.cor("#B7B9B2"):
        bx(p, "metal_pintado", -.36, .36, .36, .80, 5.0, 6.4, "", .05)
    p.ponto("Fio", 0, 0, 25.9)
    p.solido(-.6, .6, -.6, .6, 0, 27)


@peca("fio_rural100", "fio_rural96", "fio_rural132", "fio_rural40")
def fio_rural(p):
    """Três fios bem barrigudos entre dois postes a 100 studs (de y = 0 a 100), com uns passarinhos teimosos. 96 e 132 = as cordas das curvas; 40 = o vão curto do trevo."""
    L = float(p.chave[9:])
    f = lambda x, z, b, t: (x, L * t, z - b * min(1, (L / 100) ** 2) * 4 * t * (1 - t))
    for x, z, b in ((-3.2, 25.9, 3.6), (0, 27.6, 3.0), (3.2, 25.9, 4.1)):
        p.tubo(PRETO, [f(x, z, b, t) for t in np.linspace(0, 1, 11)], .055, 3, False)
    with p.cor("#26221F"):
        for t in (.30, .325, .36, .62, .645):
            x, y, z = f(3.2, 25.9, 4.1, t)
            p.macia("couro", x - .16, x + .16, y - .20, y + .20, z + .02, z + .52, .14, 0, 1, leve=True)
            p.tubo("couro", [(x - .1, y, z + .2), (x - .55, y, z - .15)], .06, 3)


@peca("torre_alta")
def torre_alta(p):
    """Torre de alta-tensão, 92 de altura: corta o vale de lado a lado."""
    with p.cor("#8D9694"):
        torre(p, 7.5, 2.6, 0, 52, 5, .34, "metal_pintado")
        with p.em(mov(0, 0, 52)):
            torre(p, 2.6, 1.5, 0, 34, 4, .26, "metal_pintado")
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            barra(p, (x * 1.5, y * 1.5, 86), (0, 0, 92), .22, "metal_pintado")
        for z, l in ((56, 15), (67, 12), (78, 9)):
            for s in (-1, 1):
                for y in (-1.6, 1.6):
                    barra(p, (s * 2.0, y, z), (s * l, 0, z + .4), .16, "metal_pintado")
                    barra(p, (s * 1.8, y, z + 4), (s * l, 0, z + .4), .14, "metal_pintado")
                for t in (.35, .68):
                    barra(p, (s * (2 + (l - 2) * t), 0, z + .1), (s * (2 + (l - 2) * t), 0, z + 4 * (1 - t)), .10, "metal_pintado")
    for z, l in ((56, 15), (67, 12), (78, 9)):
        for s in (-1, 1):
            with p.cor("#7A4B3A"):
                for k in range(4):
                    p.torno("porcelana", [(.12, 0), (.55, .20), (.55, .34), (.12, .50)], (s * l, 0, z - 2.4 + .6 * k), Z, 8)
    with p.cor("#B9B4A8"):
        for x in (-7.5, 7.5):
            for y in (-7.5, 7.5):
                p.torno("concreto", [(1.3, 0), (1.2, 1.4), (0, 1.5)], (x, y, 0), Z, 8)
                p.solido(x - 1.2, x + 1.2, y - 1.2, y + 1.2, 0, 12)


@peca("cabo_alta")
def cabo_alta(p):
    """Seis cabos entre duas torres a 240 studs (de y = 0 a 240)."""
    for z, l in ((53.5, 15), (64.5, 12), (75.5, 9)):
        for s in (-1, 1):
            p.tubo(PRETO, [(s * l, 240 * t, z - 9 * 4 * t * (1 - t)) for t in np.linspace(0, 1, 13)], .13, 3, False)


# ------------------------------------------------------------------------------------------------ árvores em fila, feno, espantalho
@peca("eucalipto_fila")
def eucalipto_fila(p):
    """Quebra-vento: cinco eucaliptos em linha na divisa."""
    for k in range(5):
        x = -20 + 10 * k + p.r.uniform(-1, 1)
        eucalipto(p, x, p.r.uniform(-1, 1), p.r.uniform(36, 48), .92, k % 2 == 0)
        p.solido(x - .8, x + .8, -1.4, 1.4, 0, 16)
    for k in range(6):
        tufo(p, -22 + 8.8 * k, p.r.uniform(-1.6, 1.6), 2.2, p.r.uniform(2.4, 4), 2)


def fardo(p, x, y, z, R=2.7, L=4.8, giro=0):
    """Rolo de feno deitado (eixo em x antes do giro)."""
    with p.em(mov(x, y, z + R), rot(Z, giro)):
        h = L / 2
        with p.cor(PALHA):
            p.torno("palha", [(R * .97, -h), (R, -h * .6), (R * 1.01, 0), (R, h * .6), (R * .97, h)], (0, 0, 0), X, 18)
        for s in (-1, 1):                                      # a espiral do rolo
            for k in range(4):
                r0, r1 = R * .97 * (1 - k / 4), R * .97 * (1 - (k + 1) / 4)
                with p.cor(("#E9D6AE", "#D2B98A", "#F0DFBB", "#BFA574")[k]):
                    p.torno("palha", [(r0, 0), (max(r1, 0), .10 * (1 if k % 2 else -.3))][::1 if s > 0 else 1], (s * h, 0, 0), X * s, 16)
        with p.cor("#A88F62"):
            for a in (-h * .5, h * .5):
                p.torno("palha", [(R * 1.02, a - .06), (R * 1.03, a), (R * 1.02, a + .06)], (0, 0, 0), X, 18)


@peca("fardo_feno")
def fardo_feno(p):
    fardo(p, 0, 0, -.1, giro=14)
    with p.cor(PALHA):
        p.poly("palha", [(3.6 * math.cos(t) * (1 + .15 * math.sin(3 * t)), 4 * math.sin(t), .05) for t in np.linspace(0, 2 * math.pi, 11)[:-1]])
    p.solido(-2.5, 2.5, -2.5, 2.5, 0, 5.2, 14)


@peca("fardo_pilha")
def fardo_pilha(p):
    for x, z in ((-5.5, 0), (0, 0), (5.5, 0), (-2.75, 4.65), (2.75, 4.65)):
        fardo(p, x, p.r.uniform(-.3, .3), z, giro=90 + p.r.uniform(-3, 3))
    p.solido(-8.2, 8.2, -2.4, 2.4, 0, 5.2)
    p.solido(-5.4, 5.4, -2.4, 2.4, 5.2, 10)


@peca("espantalho")
def espantalho(p):
    """Espantalho de camisa xadrez, chapéu de palha e cara de saco. Braços abertos; o vento balança (parte Balanca)."""
    with p.cor("#B9A68E"):
        p.tubo("tabua", [(0, 0, -.3), (0, 0, 9.2)], .22, 6)
    with p.como("Balanca"):
        with p.cor("#B9A68E"):
            p.tubo("tabua", [(-3.9, 0, 6.7), (3.9, 0, 6.9)], .16, 5)
        with p.cor("#B5483A"):
            p.macia("tecido_cortina", -1.15, 1.15, -.62, .62, 3.9, 7.2, .42, .04, 2, leve=True)
            for s in (-1, 1):
                p.tubo("tecido_cortina", [(s * .8, 0, 6.75), (s * 2.1, .05, 6.70), (s * 3.2, 0, 6.55)], .5, 8, raios=[.52, .48, .56])
        with p.cor("#E9C86A"):
            for k in range(5):
                z = 4.2 + .62 * k
                bx(p, "tecido_cortina", -1.10, 1.10, .60, .635, z, z + .09, "y-")
            for x in (-.75, -.25, .25, .75):
                bx(p, "tecido_cortina", x - .045, x + .045, .605, .64, 4.0, 7.05, "y-")
        with p.cor("#4F6484"):
            p.macia("linho", -1.0, 1.0, -.5, .5, 1.6, 4.2, .34, .02, 2, leve=True)
        with p.cor("#CDB489"):
            p.macia("linho", -.82, .82, -.74, .74, 7.25, 8.95, .55, .03, 2, leve=True)
        with p.cor("#2B2420"):
            for s in (-1, 1):
                for d in (-1, 1):
                    p.tubo("couro", [(s * .32 - .13, .74, 8.25 - .13 * d), (s * .32 + .13, .74, 8.25 + .13 * d)], .035, 4)
            p.tubo("couro", [(-.42, .73, 7.80), (-.15, .76, 7.66), (.15, .76, 7.68), (.44, .73, 7.84)], .035, 4)
            for x in (-.28, 0, .28):
                p.tubo("couro", [(x, .75, 7.60), (x, .75, 7.80)], .025, 3)
        with p.cor(PALHA):
            p.torno("palha", [(1.95, 8.62), (1.5, 8.70), (.92, 8.82), (.86, 9.5), (.55, 9.95), (0, 10.0)], (0, 0, 0), Z, 14)
            for s in (-1, 1):
                for k in range(5):
                    a = -.6 + .3 * k
                    p.tubo("palha", [(s * 3.3, .1 * k - .2, 6.5), (s * 4.2, .3 * a, 6.4 + .5 * a)], .05, 3)
            for k in range(8):
                a = k * .785
                p.tubo("palha", [(.6 * math.cos(a), .3 * math.sin(a), 1.8), (.9 * math.cos(a), .5 * math.sin(a), .9)], .06, 3)
        with p.cor("#B4382A"):
            p.torno("tecido_cortina", [(.95, 8.84), (.93, 9.10)], (0, 0, 0), Z, 14)
    p.ponto("Eixo", 0, 0, 1.6)


# ------------------------------------------------------------------------------------------------ máquinas
def roda_trator(p, x, y, R, w, s, aro="#E9C24A"):
    """Pneu com garras e aro pintado. s = lado de fora."""
    pneu3d(p, (x, y, R), X, R * .955, w)
    n = 14 if R > 2 else 10
    for k in range(n):
        for m in (-1, 1):
            a = 2 * math.pi * (k + (.5 if m > 0 else 0)) / n
            with p.em(mov(x, y, R), rot(X, math.degrees(a)), mov(m * w * .25, 0, R * .955), rot(Z, m * 32)):
                bx(p, PRETO, -w * .30, w * .30, -.13, .13, -.12, .15, "z-", .03)
    with p.cor(aro):
        p.torno("metal_pintado", [(0, .30), (R * .16, .30), (R * .20, .12), (R * .46, -.06), (R * .56, .16), (R * .60, w * .36)], (x + s * .1, y, R), X * s, 16)
        p.torno("metal_pintado", [(R * .60, w * .30), (R * .3, .0), (0, .0)], (x - s * .1, y, R), X * -s, 12)
    for k in range(6):
        a = k * math.pi / 3
        p.torno("cromado", [(.09, 0), (.07, .08), (0, .09)], (x + s * .42, y + R * .13 * math.cos(a), R + R * .13 * math.sin(a)), X * s, 6)


@peca("trator")
def trator(p):
    """Trator velho de guerra: vermelho queimado de sol, aro amarelo, escapamento em pé e banco de mola."""
    RT, RD = 2.9, 1.75
    for s in (-1, 1):
        roda_trator(p, s * 2.75, -3.2, RT, 1.5, s)
        roda_trator(p, s * 2.35, 4.6, RD, .95, s)
        with p.cor(VERM):                                      # para-lama
            G = [[(s * u, -3.2 + (RT + .38) * math.cos(a), RT + (RT + .38) * math.sin(a)) for u in (1.75, 3.6)] for a in np.radians(np.linspace(18, 158, 9))]
            p.malha("metal_pintado", G, dupla=.10)
            G = [[(s * 1.75, -3.2 + q * math.cos(a), RT + q * math.sin(a)) for q in (1.4, RT + .38)] for a in np.radians(np.linspace(18, 158, 9))]
            p.malha("metal_pintado", G, dupla=.08)
    # quadro e motor
    with p.cor("#3B4144"):
        bx(p, "ferro", -.85, .85, -4.4, .4, 2.2, 3.7, "", .10)
        bx(p, "ferro", -.95, .95, .4, 4.9, 1.75, 3.6, "", .08)
        p.tubo("ferro", [(-3.0, -3.2, RT), (3.0, -3.2, RT)], .42, 8)
        p.tubo("ferro", [(-2.4, 4.6, RD), (2.4, 4.6, RD)], .24, 7)
        for k in range(5):
            bx(p, "ferro", -1.05, 1.05, .9 + .7 * k, 1.05 + .7 * k, 2.3, 3.5)
        bx(p, "ferro", -.5, .5, -6.0, -4.4, 1.9, 2.3, "", .04)
        p.torno("ferro", [(.28, 0), (.28, .5), (.18, .7), (0, .72)], (0, -5.6, 2.3), Z, 8)
    with p.cor(VERM):
        p.macia("metal_pintado", -1.15, 1.15, .1, 5.3, 3.55, 5.35, .42, .02, 3, leve=True)
        bx(p, "metal_pintado", -1.05, 1.05, 5.0, 5.5, 2.4, 5.0, "y-", .10)
    with p.cor("#26292A"):
        for k in range(7):
            bx(p, "metal_pintado", -.80, .80, 5.48, 5.58, 2.7 + .30 * k, 2.86 + .30 * k, "y-")
    with p.cor("#E9E6DC"):
        bx(p, "metal_pintado", -1.17, 1.17, .5, 4.6, 4.35, 4.55, "", .02)
    for s in (-1, 1):
        with p.cor("#26292A"):
            p.torno("metal_pintado", [(.12, -.4), (.42, -.2), (.46, .12), (.40, .16)], (s * 1.45, 4.9, 4.6), Y, 12)
            barra(p, (s * 1.0, 4.7, 4.5), (s * 1.45, 4.7, 4.6), .08)
        with p.cor("#F4EDD2"):
            p.torno("liso", [(.40, .13), (.25, .21), (0, .24)], (s * 1.45, 4.9, 4.6), Y, 12)
    # escapamento, filtro
    p.torno("ferrugem", [(.20, 0), (.20, .5), (.36, .7), (.36, 2.2), (.18, 2.4), (.16, 3.9), (.22, 3.9), (.12, 3.9)], (-.55, 3.4, 5.2), Z, 9)
    with p.em(mov(-.55, 3.25, 9.15), rot(X, 38)):
        p.torno("ferrugem", [(.24, 0), (.24, .05), (0, .06)], (0, .18, 0), Z, 8)
    with p.cor("#3B4144"):
        p.torno("metal_pintado", [(.14, 0), (.14, 1.1), (.42, 1.2), (.42, 1.9), (0, 2.0)], (.55, 2.0, 5.2), Z, 9)
    # posto do motorista
    with p.cor("#3B4144"):
        bx(p, "chapa_xadrez", -1.7, 1.7, -2.4, .3, 2.0, 2.2)
        p.tubo("ferro", [(0, .2, 4.4), (0, -.75, 5.75)], .10, 6)
        with p.em(mov(0, -.80, 5.80), rot(X, 34)):
            volante(p, "borracha", (0, 0, 0), Z, .85, 3, 16)
        p.tubo("ferro", [(0, -2.2, 3.6), (0, -2.9, 4.6)], .16, 6)
        for x in (-.55, .6):
            p.tubo("ferro", [(x, .1, 3.6), (x * 1.3, -.5, 4.9)], .06, 5)
            p.torno(PRETO, [(.0, -.14), (.13, 0), (0, .16)], (x * 1.3, -.5, 4.95), Z, 7)
    with p.cor("#E9C24A"):
        p.malha("metal_pintado", [[(.95 * u, -2.95 + v, 4.70 + .26 * u * u + 1.6 * max(0, -v - .35) ** 1.3) for u in np.linspace(-1, 1, 7)] for v in np.linspace(.75, -1.0, 7)], dupla=.06)
    p.ponto("Escape", -.55, 3.4, 9.3)
    p.solido(-3.5, 3.5, -6.2, 5.6, 0, 5.4)
    p.solido(-3.5, 3.5, -6.2, -.2, 5.4, 6.4)


@peca("carreta_rural")
def carreta_rural(p):
    """Carretinha de madeira com caixotes, abóboras e sacas. Engate em +y."""
    with p.cor("#DDBB94"):
        for k in range(7):
            bx(p, "tabua", -3.6 + 1.03 * k, -2.62 + 1.03 * k, -7, 7, 3.0, 3.25)
        for s in (-1, 1):
            for z in (3.6, 4.7):
                bx(p, "tabua", *sorted((s * 3.55, s * 3.75)), -7, 7, z, z + .85)
            for y in (-6.6, -2.2, 2.2, 6.6):
                bx(p, "tabua", *sorted((s * 3.75, s * 4.0)), y - .2, y + .2, 2.8, 5.8)
        for z in (3.6, 4.7):
            bx(p, "tabua", -3.6, 3.6, 6.8, 7.0, z, z + .85)
    with p.cor("#3B4144"):
        for x in (-1.6, 1.6):
            bx(p, "ferro", x - .16, x + .16, -6.8, 6.8, 2.5, 3.0)
            barra(p, (x, 6.6, 2.7), (0, 11.4, 2.3), .20, "ferro", 5)
        p.tubo("ferro", [(-3.9, -.8, 1.75), (3.9, -.8, 1.75)], .2, 7)
        p.torno("ferro", [(.34, -.12), (.42, 0), (.34, .12), (.18, .12), (.18, -.12), (.34, -.12)], (0, 11.7, 2.25), Z, 10)
        p.tubo("ferro", [(0, 9.6, 2.4), (0, 9.6, .1)], .12, 5)
    for s in (-1, 1):
        for y in (-3.0, 1.4):
            roda_trator(p, s * 4.0, y, 1.7, .9, s, "#B4382A")
    for x, y, g in ((-1.9, 4.6, 4), (1.5, 4.4, -6), (-1.8, 1.0, -3)):
        with p.em(mov(x, y, 3.25), rot(Z, g)):
            caixote(p, -1.45, 1.45, -1.3, 1.3, 0, 1.9, 3, False)
            for k in range(9):
                with p.cor(("#D9862E", "#C96A24", "#8FA63C")[k % 3]):
                    q = (-.9 + .9 * (k % 3), -.8 + .8 * (k // 3), 1.75 + .12 * (k % 2))
                    p.torno("liso", [(0, -.42), (.30, -.34), (.44, 0), (.30, .34), (.06, .42), (0, .42)], q, Z, 8)
    for x, y, r in ((1.6, .6, 1.25), (2.2, -1.9, 1.0), (-.2, -1.4, 1.1), (.8, -4.2, 1.3), (-2.0, -4.6, 1.15), (-2.4, -2.2, .9)):    # abóboras
        with p.cor(p.r.choice(["#D67A28", "#C9651F", "#DB8E3A"])):
            for k in range(8):
                a = k * math.pi / 4
                p.macia("liso", x + .42 * r * math.cos(a) - .55 * r, x + .42 * r * math.cos(a) + .55 * r, y + .42 * r * math.sin(a) - .55 * r, y + .42 * r * math.sin(a) + .55 * r, 3.25, 3.25 + 1.35 * r, .5 * r, 0, 1, leve=True) if k % 2 == 0 else None
            p.torno("liso", [(0, .02), (r * .8, .12), (r, .6 * r), (r * .82, 1.18 * r), (r * .3, 1.36 * r), (0, 1.28 * r)], (x, y, 3.25), Z, 12)
        with p.cor("#6B7A3A"):
            p.tubo("tabua", [(x, y, 3.25 + 1.25 * r), (x + .16, y + .1, 3.25 + 1.7 * r)], .13, 5)
    p.solido(-4.4, 4.4, -7, 7, 0, 5.8)
    p.solido(-.6, .6, 7, 11.8, 1.6, 2.8)


@peca("carroca")
def carroca(p):
    """Carroça de duas rodas de madeira, com os varais no chão."""
    with p.em(rot(X, -8)):
        with p.cor("#C9A57E"):
            for k in range(6):
                bx(p, "tabua", -2.7 + .9 * k, -1.85 + .9 * k, -4.4, 4.4, 3.2, 3.42)
            for s in (-1, 1):
                bx(p, "tabua", *sorted((s * 2.6, s * 2.8)), -4.4, 4.4, 3.5, 5.0)
                for y in (-4.0, 0, 4.0):
                    bx(p, "tabua", *sorted((s * 2.8, s * 3.02)), y - .16, y + .16, 3.0, 5.2)
                p.tubo("tabua", [(s * 2.2, 4.2, 3.1), (s * 2.0, 8, 2.9), (s * 1.7, 13, 2.6)], .20, 6)
            bx(p, "tabua", -2.7, 2.7, -4.5, -4.3, 3.5, 5.0)
            bx(p, "tabua", -2.4, 2.4, 3.0, 3.9, 4.9, 5.12)
    for s in (-1, 1):
        with p.em(mov(s * 3.5, -.6, 2.7)):
            with p.cor("#94704F"):
                p.torno("tabua", [(2.35, -.2), (2.65, -.2), (2.65, .2), (2.35, .2), (2.35, -.2)], (0, 0, 0), X, 20)
                p.torno("tabua", [(0, -.5), (.42, -.45), (.50, 0), (.42, .45), (0, .5)], (0, 0, 0), X, 10)
                for k in range(10):
                    a = k * math.pi / 5
                    barra(p, (0, .4 * math.cos(a), .4 * math.sin(a)), (0, 2.4 * math.cos(a), 2.4 * math.sin(a)), .13, "tabua", 5)
            p.torno("ferrugem", [(2.64, -.22), (2.72, -.22), (2.72, .22), (2.64, .22)], (0, 0, 0), X, 20)
    p.tubo("ferro", [(-3.6, -.6, 2.7), (3.6, -.6, 2.7)], .16, 6)
    for x, y, g in ((-1.2, -2.2, 8), (1.2, -1.8, -14), (0, .6, 80)):
        saca(p, x, y, 3.65, g, "saca_milho")
    p.solido(-3.8, 3.8, -4.6, 4.4, 0, 5.2)


def saca(p, x, y, z, g=0, nome="saca_milho", tom="#CDBB97"):
    """Saca de 60 kg deitada, com o rótulo em cima."""
    with p.em(mov(x, y, z), rot(Z, g)):
        with p.cor(tom):
            p.macia("linho", -1.15, 1.15, -1.75, 1.75, 0, .95, .42, .06, 2, leve=True)
            for s in (-1, 1):
                for t in (-1, 1):
                    p.torno("linho", [(0, 0), (.16, .05), (.10, .30), (0, .34)], (s * .95, t * 1.62, .5), uni(vec(s, t, .1)), 6)
        sinal(p, nome, (.80, -1.05, .985), (-.80, -1.05, .985), (-.80, 1.05, .985), (.80, 1.05, .985))


@peca("sacaria_a", "sacaria_b")
def sacaria(p):
    """Pilha de sacas em palete. a = milho e ração; b = adubo e café, mais alta."""
    b = p.chave[-1] == "b"
    with p.cor("#E3C49A"):
        for k in range(5):
            bx(p, "tabua", -2.7, 2.7, -2.2 + 1.0 * k, -1.65 + 1.0 * k, .42, .56)
        for x in (-2.4, 0, 2.4):
            bx(p, "tabua", x - .2, x + .2, -2.2, 2.35, 0, .42)
    n = 5 if b else 3
    for k in range(n):
        z = .56 + .90 * k
        nm = ("saca_adubo", "saca_cafe")[k // 3] if b else ("saca_milho", "saca_racao")[k // 2]
        if k % 2:
            for y in (-1.15, 1.15):
                saca(p, p.r.uniform(-.1, .1), y, z, 90 + p.r.uniform(-4, 4), nm)
        else:
            for x in (-1.2, 1.2):
                if not (k == n - 1 and x > 0):
                    saca(p, x, p.r.uniform(-.1, .1), z, p.r.uniform(-4, 4), nm)
    p.solido(-2.7, 2.7, -2.3, 2.4, 0, .56 + .9 * n)


@peca("empilhadeira")
def empilhadeira(p):
    """Empilhadeira amarela com um palete de sacas no garfo."""
    AM = "#E0A92C"
    for s in (-1, 1):
        for y, R in ((3.0, 1.15), (-3.0, .95)):
            pneu3d(p, (s * 2.0, y, R), X, R, .85)
            with p.cor("#D9D6CB"):
                p.torno("metal_pintado", [(0, .16), (R * .3, .16), (R * .58, .30)], (s * 2.1, y, R), X * s, 12)
    with p.cor(AM):
        p.macia("metal_pintado", -2.1, 2.1, -4.7, 2.4, 1.1, 2.7, .30, 0, 2, leve=True)
        p.macia("metal_pintado", -2.0, 2.0, -4.9, -1.3, 2.5, 4.4, .40, .02, 2, leve=True)
    with p.cor("#2B3032"):
        bx(p, "couro", -1.0, 1.0, -1.7, .3, 3.3, 3.75, "", .14)
        bx(p, "couro", -1.0, 1.0, -2.0, -1.6, 3.6, 5.6, "", .14)
        for x in (-1.85, 1.85):
            p.tubo("metal_pintado", [(x, -3.9, 4.3), (x, -3.6, 8.8), (x, 1.2, 8.8), (x, 2.3, 2.6)], .16, 6)
        for y in np.linspace(-3.5, 1.1, 6):
            barra(p, (-1.85, y, 8.85), (1.85, y, 8.85), .10, "metal_pintado")
        p.tubo("ferro", [(0, 2.2, 2.6), (0, 1.2, 4.6)], .10, 6)
        with p.em(mov(0, 1.15, 4.65), rot(X, 30)):
            volante(p, "borracha", (0, 0, 0), Z, .65, 3, 14)
        for x in (-1.25, 1.25):
            bx(p, "ferro", x - .22, x + .22, 3.7, 4.2, .3, 11.0)
        for z in (.8, 6.0, 10.8):
            bx(p, "ferro", -1.4, 1.4, 3.75, 4.15, z, z + .4)
        bx(p, "ferro", -1.7, 1.7, 4.2, 4.45, .9, 3.3)
        for x in (-1.0, 1.0):
            bx(p, "ferro", x - .25, x + .25, 4.3, 8.4, .5, .68)
    with p.cor("#F29A2E"):
        p.torno("luz", [(.26, 0), (.24, .4), (0, .5)], (0, -3.5, 8.9), Z, 9)
    with p.em(mov(0, 6.6, .70)):
        with p.cor("#E3C49A"):
            for k in range(4):
                bx(p, "tabua", -2.3, 2.3, -1.9 + 1.05 * k, -1.3 + 1.05 * k, .34, .48)
            for x in (-2, 0, 2):
                bx(p, "tabua", x - .18, x + .18, -1.9, 1.95, 0, .34)
        for k in range(2):
            for x in (-1.15, 1.15):
                saca(p, x, p.r.uniform(-.1, .1), .48 + .9 * k, p.r.uniform(-4, 4), "saca_adubo")
    p.solido(-2.4, 2.4, -5, 4.4, 0, 8.8)
    p.solido(-2.4, 2.4, 4.4, 8.8, 0, 3.2)


# ------------------------------------------------------------------------------------------------ água e leite
@peca("catavento")
def catavento(p):
    """Cata-vento de puxar água, 34 de altura. A roda (parte Gira) roda em volta do ponto Eixo (eixo +y)."""
    with p.cor("#9A9F9B"):
        torre(p, 4.2, .8, 0, 32, 5, .20, "metal_pintado", False)
        bx(p, "metal_pintado", -.55, .55, -1.6, 1.3, 32.0, 33.4, "", .12)
        barra(p, (0, -1.4, 32.7), (0, -7.6, 33.0), .16, "metal_pintado", 5)
        p.tubo("ferro", [(0, 0, 32), (0, 0, 1.2)], .09, 5, False)
        for k in range(16):
            barra(p, (4.2 - 3.4 * k * 2 / 32 - .25, 4.2 - 3.4 * k * 2 / 32, 2 * k), (4.2 - 3.4 * k * 2 / 32 - 1.6, 4.2 - 3.4 * k * 2 / 32, 2 * k), .06, "metal_pintado") if k else None
    with p.cor(VERM):
        G = [(0, -6.0, 31.5), (0, -10.2, 30.6), (0, -10.8, 33.0), (0, -10.2, 35.4), (0, -6.0, 34.5)]
        vira(p, "metal_pintado", G, X), vira(p, "metal_pintado", [(a - .06, b, c) for a, b, c in G], -X)
    with p.cor(CAL):
        for s in (-1, 1):
            vira(p, "metal_pintado", [(s * .08 - (.06 if s < 0 else 0), -7.4, 32.2), (s * .08 - (.06 if s < 0 else 0), -9.8, 32.0), (s * .08 - (.06 if s < 0 else 0), -9.8, 34.0), (s * .08 - (.06 if s < 0 else 0), -7.4, 33.8)], X * s)
    with p.como("Gira"):
        C = vec(0, 1.9, 32.8)
        with p.cor("#B9BFBB"):
            p.torno("metal_pintado", [(0, -.5), (.6, -.45), (.66, .3), (.3, .6), (0, .62)], C, Y, 10)
            for q in (2.0, 5.0):
                p.torno("metal_pintado", [(q - .07, -.08), (q + .07, -.08), (q + .07, .08), (q - .07, .08), (q - .07, -.08)], C, Y, 18)
        for k in range(18):
            a = 2 * math.pi * k / 18
            e1, e2 = vec(math.cos(a), 0, math.sin(a)), vec(-math.sin(a), 0, math.cos(a))
            Q = [C + e1 * 2.0 - e2 * .22 + Y * -.18, C + e1 * 2.0 + e2 * .22 + Y * .18, C + e1 * 5.4 + e2 * .74 + Y * .42, C + e1 * 5.4 - e2 * .74 + Y * -.42]
            with p.cor("#C6CBC7" if k % 6 else VERM):
                vira(p, "metal_pintado", Q, Y), vira(p, "metal_pintado", [q - Y * .05 for q in Q], -Y)
            if k % 3 == 0:
                with p.cor("#8D9694"):
                    barra(p, C, C + e1 * 5.0, .07, "metal_pintado")
    # bomba e cano no pé
    with p.cor("#3F6E9A"):
        p.torno("metal_pintado", [(.5, 0), (.5, .3), (.28, .4), (.28, 2.2), (.42, 2.3), (.42, 2.7), (0, 2.8)], (0, 0, 0), Z, 10)
        cano(p, "metal_pintado", [(0, .2, 1.8), (0, 2.6, 1.8), (0, 2.6, .4)], .16, 7, .4, 3)
    p.ponto("Eixo", 0, 1.9, 32.8)
    for x in (-4.2, 4.2):
        for y in (-4.2, 4.2):
            with p.cor("#B9B4A8"):
                bx(p, "concreto", x - .7, x + .7, y - .7, y + .7, 0, .5, "z-", .06)
            p.solido(x - .5, x + .5, y - .5, y + .5, 0, 9)
    p.solido(-.6, .6, -.6, .6, 0, 3)


@peca("latoes")
def latoes(p):
    """Plataforma do leite: latões esperando o caminhão que não vem."""
    with p.cor("#DDBB94"):
        for k in range(6):
            bx(p, "tabua", -4 + 1.34 * k, -2.74 + 1.34 * k, -2, 2, 2.3, 2.55)
        for x in (-3.6, 0, 3.6):
            for y in (-1.6, 1.6):
                bx(p, "tabua", x - .22, x + .22, y - .22, y + .22, 0, 2.3)
    for x, y, t in ((-3, .5, 0), (-1.2, -.6, 0), (.5, .6, 0), (2.4, -.2, 0), (3.2, 3.4, 1)):
        M = (mov(x, y, 2.55),) if not t else (mov(x, y, .72), rot(Y, 90), rot(Z, 30))
        with p.em(*M):
            with p.cor("#C9CDCB"):
                p.torno("inox", [(0, 0), (.72, 0), (.74, .12), (.72, 1.9), (.70, 2.0), (.44, 2.5), (.42, 2.9), (.50, 2.95), (.50, 3.05), (.56, 3.05), (.56, 3.3), (.2, 3.42), (0, 3.42)], (0, 0, 0), Z, 14)
                for s in (-1, 1):
                    p.tubo("inox", [(s * .45, 0, 2.55), (s * .82, 0, 2.45), (s * .82, 0, 1.95), (s * .72, 0, 1.85)], .06, 5)
    with p.como("Placa"):
        placa_f(p, "fazenda_leite", 0, 2.12, 1.45, 3.4, esp=.1)
    p.solido(-4.1, 4.1, -2.1, 2.1, 0, 2.55)


@peca("bebedouro_gado")
def bebedouro_gado(p):
    """Cocho de cimento com água e boia."""
    with p.cor("#BDB6A6"):
        for a, b, c, d in ((-6, 6, 1.2, 1.6), (-6, 6, -1.6, -1.2), (-6, -5.6, -1.2, 1.2), (5.6, 6, -1.2, 1.2)):
            bx(p, "cimento", a, b, c, d, 0, 2.4, "z-", .05)
        p.chao("cimento", -5.6, 5.6, -1.2, 1.2, .9)
    p.chao("agua", -5.6, 5.6, -1.2, 1.2, 2.0)
    cano(p, "ferrugem", [(5.0, -2.2, 0), (5.0, -2.2, 3.2), (5.0, -.6, 3.2), (5.0, -.6, 2.6)], .12, 6, .3, 3)
    with p.cor("#C2402E"):
        p.torno("plastico_bege", [(0, -.28), (.22, -.18), (.28, 0), (.22, .18), (0, .28)], (4.0, -.3, 2.05), Z, 9)
    for x in (-7, -3.4, 3.8, 7.2):
        tufo(p, x, p.r.choice([-2.2, 2.2]), 1.6, 2.4)
    with p.cor("#6E5A44"):
        p.poly("terra", [(8.4 * math.cos(t), 4.4 * math.sin(t), .05) for t in np.linspace(0, 2 * math.pi, 13)[:-1]])
    p.solido(-6, 6, -1.6, 1.6, 0, 2.4)


@peca("poco")
def poco(p):
    """Poço de tijolo com telhadinho. Partes: Manivela (gira no ponto Eixo, eixo x) e Balde (desce no ponto Balde)."""
    n = 14
    with p.cor("#B9674A"):
        p.torno("tijolo", [(2.5, 0), (2.5, 2.9), (2.0, 2.9), (2.0, -1.2)], (0, 0, 0), Z, n)
    with p.cor("#CFC7B4"):
        p.torno("cimento", [(1.9, 2.9), (2.68, 2.9), (2.68, 3.2), (1.9, 3.2), (1.9, 2.8)], (0, 0, 0), Z, n)
    with p.cor("#22302F"):
        p.poly("agua", [(2.0 * math.cos(t), 2.0 * math.sin(t), .5) for t in np.linspace(0, 2 * math.pi, n + 1)[:-1]])
    with p.cor("#B98F68"):
        for s in (-1, 1):
            bx(p, "tabua", s * 2.6 - .22, s * 2.6 + .22, -.3, .3, 0, 7.6, "", .05)
        p.tubo("tabua", [(-2.6, 0, 6.0), (2.6, 0, 6.0)], .30, 8)
    telhado(p, -3.4, 3.4, -2.5, 2.5, 7.4, 2.0, beiral=.5, empena="")
    with p.como("Placa"):
        placa_f(p, "poco", 0, 2.75, 7.0, 3.0, esp=.1)
    with p.cor("#B79B6E"):
        p.torno("linho", [(.30, -.9), (.42, -.8), (.42, .8), (.30, .9)], (0, 0, 6.0), X, 10)
    with p.como("Manivela"):
        with p.cor("#3B4144"):
            p.tubo("ferro", [(2.6, 0, 6.0), (3.3, 0, 6.0), (3.3, 0, 4.9), (4.1, 0, 4.9)], .12, 6)
        with p.cor("#DDBB94"):
            p.torno("tabua", [(.16, 0), (.2, .4), (.16, .8), (0, .82)], (3.5, 0, 4.9), X, 8)
    with p.como("Balde"):
        with p.cor("#B79B6E"):
            p.tubo("linho", [(0, .3, 6.0), (0, .3, 5.05)], .07, 4, False)
        with p.em(mov(0, .3, 3.4)):
            balde_forma(p)
    p.ponto("Eixo", 0, 0, 6.0)
    p.ponto("Balde", 0, .3, 3.4)
    p.ponto("Uso", 0, 4.4, 0)
    with p.cor("#A89C88"):
        p.torno("pedra_portuguesa", [(4.6, .06), (2.4, .10)], (0, 0, 0), Z, 18)
    p.solido(-2.6, 2.6, -2.6, 2.6, 0, 3.2)
    for s in (-1, 1):
        p.solido(s * 2.6 - .3, s * 2.6 + .3, -.4, .4, 3.2, 7.6)


def balde_forma(p, agua=False):
    with p.cor("#A9B0AE"):
        p.torno("inox", [(0, 0), (.52, 0), (.56, .08), (.80, 1.42), (.86, 1.46), (.86, 1.54), (.78, 1.54), (.52, .12), (0, .10)], (0, 0, 0), Z, 14)
        for z, r in ((.45, .635), (1.0, .735)):
            p.torno("inox", [(r - .02, -.04), (r + .03, 0), (r - .02, .04)], (0, 0, z), Z, 14)
    with p.cor("#3B4144"):
        p.tubo("ferro", [(-.82, 0, 1.35), (-.72, 0, 1.95), (-.3, 0, 2.32), (.3, 0, 2.32), (.72, 0, 1.95), (.82, 0, 1.35)], .045, 5)
    if agua:
        with p.como("Agua"):
            p.poly("agua", [(.74 * math.cos(t), .74 * math.sin(t), 1.25) for t in np.linspace(0, 2 * math.pi, 13)[:-1]])


@peca("item_balde")
def item_balde(p):
    """Balde de zinco. Parte Agua aparece quando está cheio."""
    balde_forma(p, True)
    p.ponto("Pega", 0, 0, 2.32)


@peca("tanque_diesel")
def tanque_diesel(p):
    """Tanque de diesel da fazenda sobre cavalete, com bacia, mangueira e bico."""
    with p.cor("#BDB6A6"):
        bx(p, "cimento", -5.6, 5.6, -3.2, 3.2, 0, .5, "z-", .06)
    with p.cor("#5A5F62"):
        for x in (-3.4, 3.4):
            for y in (-1.6, 1.6):
                bx(p, "metal_pintado", x - .2, x + .2, y - .2, y + .2, .5, 6.0)
            barra(p, (x, -1.6, 1.0), (x, 1.6, 5.4), .12, "metal_pintado")
            bx(p, "metal_pintado", x - .3, x + .3, -1.9, 1.9, 5.7, 6.1)
        for y in (-1.6, 1.6):
            barra(p, (-3.4, y, 1.0), (3.4, y, 5.4), .10, "metal_pintado")
    with p.cor("#E3DFD0"):
        p.torno("metal_pintado", [(0, -4.9), (1.2, -4.8), (1.9, -4.4), (2.05, -4.0), (2.05, 4.0), (1.9, 4.4), (1.2, 4.8), (0, 4.9)], (0, 0, 7.9), X, 18)
    with p.cor(VERM):
        for x in (-3.4, 3.4):
            p.torno("metal_pintado", [(2.07, -.25), (2.10, 0), (2.07, .25)], (x, 0, 7.9), X, 18)
        p.torno("metal_pintado", [(.45, 0), (.45, .3), (.25, .4), (0, .42)], (1.0, 0, 9.9), Z, 9)
    with p.como("Placa"):
        placa_f(p, "diesel_tanque", 0, 2.32, 7.9, 4.6, esp=.12)
        placa_f(p, "faixa_zebra", 0, 3.26, .25, 10.8, .42, esp=.04)
    with p.cor("#3B4144"):
        cano(p, "ferro", [(4.3, 0, 6.2), (4.3, 0, 4.4), (4.3, 2.0, 4.4)], .16, 7, .3, 3)
    cano(p, PRETO, [(4.3, 2.0, 4.4), (4.4, 2.9, 3.6), (4.0, 3.5, 1.2), (2.2, 3.9, .3), (.4, 3.7, .3), (-.6, 3.6, 1.6), (-.6, 3.0, 3.4)], .13, 6, .6, 3)
    with p.cor("#C2402E"):
        p.tubo("metal_pintado", [(-.6, 3.0, 3.4), (-.6, 2.7, 3.9), (-.6, 2.0, 4.0)], .15, 6)
        bx(p, "metal_pintado", -.75, -.45, 2.6, 3.2, 3.2, 3.7, "", .05)
    p.ponto("Uso", 0, 4.6, 0)
    p.ponto("Bico", -.6, 3.0, 3.5)
    p.solido(-5.6, 5.6, -3.2, 3.2, 0, 10)


# ------------------------------------------------------------------------------------------------ silo, caixa-d'água, capela
def silo_forma(p, x, y, R=9.5, H=32, placa=None):
    """Silo de chapa ondulada com anéis, escada marinheiro e chapéu de cone (parte Telha)."""
    with p.em(mov(x, y, 0)):
        with p.cor("#B9B4A8"):
            p.torno("concreto", [(R + 1.0, 0), (R + 1.0, .8), (0, .8)], (0, 0, 0), Z, 22)
        with p.cor("#C3CAC8"):
            p.torno("zinco", [(R, .8), (R, H)], (0, 0, 0), Z, 24)
        with p.cor("#9BA5A3"):
            for k in range(1, 8):
                z = .8 + (H - .8) * k / 8
                p.torno("metal_pintado", [(R + .02, z - .12), (R + .14, z), (R + .02, z + .12)], (0, 0, 0), Z, 24)
            for k in range(12):
                a = 2 * math.pi * k / 12
                with p.em(rot(Z, math.degrees(a))):
                    bx(p, "metal_pintado", R, R + .22, -.18, .18, .8, H, "x- z- z+")
        with p.como("Telha"):
            with p.cor("#B4BCBA"):
                p.torno("zinco", [(R + .5, H - .3), (1.6, H + 6.0), (1.5, H + 6.0)], (0, 0, 0), Z, 24)
                p.torno("metal_pintado", [(1.6, H + 5.9), (1.6, H + 7.0), (1.9, H + 7.1), (0, H + 7.9)], (0, 0, 0), Z, 12)
            with p.cor("#6E7572"):
                p.torno("zinco", [(R + .5, H - .34), (R - .2, H - .2)], (0, 0, 0), Z, 24)
        with p.em(rot(Z, 62)):
            with p.cor("#D9A62E"):
                for s in (-.45, .45):
                    barra(p, (s, R + .55, 1), (s, R + .55, H + .5), .07, "metal_pintado")
                for k in range(int(H / 1.1)):
                    barra(p, (-.45, R + .55, 1.4 + 1.1 * k), (.45, R + .55, 1.4 + 1.1 * k), .05, "metal_pintado", 3)
        if placa:
            with p.como("Placa"):
                placa_f(p, placa, 0, R + .9, H * .62, 14, esp=.5)
        for g in (0, 45):
            p.solido(-R * .92, R * .92, -R * .40, R * .40, 0, H, g)
            p.solido(-R * .92, R * .92, -R * .40, R * .40, 0, H, g + 90)


@peca("silo")
def silo(p):
    silo_forma(p, 0, 0, placa="coop_silo")


@peca("torre_agua")
def torre_agua(p):
    """Caixa-d'água de taça, 42 de altura, com registro e mangueira no pé."""
    with p.cor("#B9B4A8"):
        p.torno("concreto", [(5.0, 0), (5.0, .7), (0, .7)], (0, 0, 0), Z, 18)
    with p.cor("#D7E2E6"):
        p.torno("pintura", [(2.3, .7), (2.0, 1.6), (2.0, 22), (2.6, 24), (6.2, 28.5), (6.5, 29.4), (6.5, 39.5), (6.2, 40.2), (1.2, 42.2), (0, 42.3)], (0, 0, 0), Z, 22)
    with p.cor(ANIL):
        for z in (30.2, 38.2):
            p.torno("metal_pintado", [(6.52, z - .5), (6.60, z), (6.52, z + .5)], (0, 0, 0), Z, 22)
        p.torno("metal_pintado", [(2.02, 1.6), (2.06, 1.7), (2.06, 5.4), (2.0, 5.5)], (0, 0, 0), Z, 18)
    with p.como("Placa"):
        placa_f(p, "caixa_dagua", 0, 6.95, 34.2, 8.6, esp=.4)
    with p.cor("#6E7572"):
        for s in (-.4, .4):
            barra(p, (-2.35, s, 1), (-2.35, s, 24), .06, "metal_pintado"), barra(p, (-6.85, s, 28.5), (-6.85, s, 40.4), .06, "metal_pintado"), barra(p, (-2.35, s, 24), (-6.85, s, 28.5), .06, "metal_pintado")
        for k in range(20):
            barra(p, (-2.35, -.4, 1.6 + 1.1 * k), (-2.35, .4, 1.6 + 1.1 * k), .05, "metal_pintado", 3)
    # registro
    with p.cor(ANIL):
        cano(p, "metal_pintado", [(1.8, 1.2, 3.2), (1.8, 4.6, 3.2), (1.8, 4.6, 1.0)], .34, 9, .6, 4)
        p.torno("metal_pintado", [(.5, -.5), (.62, 0), (.5, .5)], (1.8, 3.2, 3.2), Y, 10)
    with p.como("Registro"), p.cor("#C2402E"):
        with p.em(mov(1.8, 3.2, 4.35)):
            volante(p, "metal_pintado", (0, 0, 0), Z, .8, 4, 16)
            p.tubo("ferro", [(0, 0, -.8), (0, 0, .05)], .09, 6)
    with p.cor("#2F4A3A"):
        for k in range(4):
            p.torno(PRETO, [(1.25 - .02 * k, .15), (1.4, 0), (1.25, -.15), (1.1, 0), (1.25, .15)], (4.6, 4.2, .85 + .28 * k), Z, 16)
    with p.como("Placa"):
        placa_f(p, "registro", 1.8, 4.0, 6.3, 2.7, esp=.1)
    p.ponto("Registro", 1.8, 3.2, 4.35)
    p.ponto("Uso", 1.8, 6.6, 0)
    p.solido(-2.3, 2.3, -2.3, 2.3, 0, 26)
    p.solido(1.2, 2.4, 1.2, 5.1, 0, 4.2)
    p.solido(-6, 6, -6, 6, 29, 42, tipo="leve")


@peca("capela50")
def capela(p):
    """Capelinha de beira de estrada: branca de barrado azul, sino no arco, dois bancos e o cruzeiro. Lote de 50."""
    W, yf, yt, H = 8.6, -20.0, -46.0, 13.0
    P = (-2.2, 2.2, 0, 8.4)
    paredes(p, -W, W, 0, H, [P, (-6.6, -4.4, 4, 8.6), (4.4, 6.6, 4, 8.6)], CAL, tom_l=CAL, y0=yt, y1=yf)
    with p.em(mov(0, yf, 0)):
        barrado(p, -W, W, 2.6, 0, [P], ANIL)
        porta_casa(p, *P[:2], P[3], 0, ANIL)
        for a, b in ((-6.6, -4.4), (4.4, 6.6)):
            janela(p, a, b, 4, 8.6, 0, "veneziana", ANIL)
        with p.cor(CAL):                                     # frontão em degrau curvo
            Q = [(-W, H)] + [(-W * .8 + 0, H + 2.2)] + [(-4.6, H + 4.4), (-3.4, H + 7.6), (3.4, H + 7.6), (4.6, H + 4.4), (W * .8, H + 2.2), (W, H)]
            for (a, b), (c, d) in zip(Q[:3], Q[1:4]):            # em faixas: o contorno é côncavo no ombro
                for y, s in ((0, Y), (-.9, -Y)):
                    vira(p, "parede", [(a, y, b), (-a, y, b), (-c, y, d), (c, y, d)], s)
            for (a, b), (c, d) in zip(Q[:-1], Q[1:]):
                vira(p, "parede", [(a, 0, b), (c, 0, d), (c, -.9, d), (a, -.9, b)], (0, 0, 1) if a < c else X)
            for s in (-1, 1):                                # arco do sino
                bx(p, "parede", *sorted((s * 1.5, s * 3.0)), -.9, 0, H + 7.6, H + 11.6, "z-", .05)
            bx(p, "parede", -3.2, 3.2, -1.0, .1, H + 11.6, H + 12.5, "", .08)
        with p.cor(ANIL):
            for (a, b), (c, d) in zip(Q[:-1], Q[1:]):
                p.tubo("parede", [(a, .05, b + .05), (c, .05, d + .05)], .18, 5)
            for x in (-W + .5, W - .5):
                bx(p, "parede", x - .5, x + .5, 0, .16, 0, H, "y- z-")
            p.torno("parede", [(.95, 0), (1.35, 0), (1.35, .14), (.95, .14)], (0, 0, 11.6), Y, 16)
        with p.como("Vidro"), p.cor("#9CC4D8"):
            p.torno("liso", [(.95, .05), (0, .05)], (0, 0, 11.6), Y, 16)
        with p.como("Gira"):
            p.torno("latao", [(0, 1.7), (.35, 1.65), (.55, 1.2), (.7, .4), (1.0, 0), (.9, 0), (.5, .5), (0, .6)], (0, -.45, H + 8.9), Z, 14)
            p.tubo("ferro", [(-1.6, -.45, H + 10.7), (1.6, -.45, H + 10.7)], .10, 5)
        p.ponto("Eixo", 0, -.45, H + 10.7)
        with p.cor("#94704F"):
            bx(p, "tabua", -.14, .14, -.55, -.27, H + 12.5, H + 16.4), bx(p, "tabua", -1.1, 1.1, -.55, -.27, H + 14.6, H + 14.9)
    telhado(p, -W, W, yt, yf - .9, H, 5.0, eixo="y", beiral=1.0, tom_e=CAL)
    with p.cor("#A89C88"):
        p.chao("pedra_portuguesa", -5, 5, yf, -2, .06)
        bx(p, "cimento", -3.4, 3.4, yf, yf + 1.6, 0, .4, "z-", .05)
    with p.cor(CAL):
        for a, b in ((-24, -5.5), (5.5, 24)):
            bx(p, "parede", a, b, -2.8, -2.0, 0, 2.6, "z-", .06)
            p.solido(a, b, -2.8, -2.0, 0, 2.6)
        for x in (-5.5, 5.5):
            bx(p, "parede", x - .6, x + .6, -3.0, -1.8, 0, 4.6, "z-", .08)
    for s in (-1, 1):                                        # bancos e canteiros
        with p.cor("#DDBB94"):
            bx(p, "tabua", *sorted((s * 7.6, s * 12.6)), -14.6, -13.0, 1.5, 1.75), bx(p, "tabua", *sorted((s * 7.6, s * 12.6)), -14.8, -14.6, 2.0, 3.4)
            for x in (8.0, 12.2):
                bx(p, "tabua", *sorted((s * (x - .15), s * (x + .15))), -14.7, -13.1, 0, 1.5)
        for k in range(4):
            moita(p, s * (7 + 4.4 * k), -5.2, 0, 1.3, 2 if k % 2 else 0, 6)
    with p.cor("#94704F"):                                   # cruzeiro
        with p.em(mov(17.5, -20, 0)):
            bx(p, "tabua", -.35, .35, -.3, .3, 0, 13, "", .05), bx(p, "tabua", -3.0, 3.0, -.28, .28, 9.2, 9.9, "", .05)
    with p.cor("#BDB6A6"):
        bx(p, "cimento", 15.2, 19.8, -22.2, -17.8, 0, 1.2, "z-", .08)
    with p.como("Placa"):
        placa_f(p, "capela", -14, -1.86, 3.9, 6.6, esp=.12)
    with p.cor("#B98F68"):
        for x in (-16.6, -11.4):
            bx(p, "tabua", x - .15, x + .15, -2.1, -1.98, 0, 4.6)
    p.solido(-W, W, yt, yf, 0, H + 4)
    p.solido(15.2, 19.8, -22.2, -17.8, 0, 9)


# ------------------------------------------------------------------------------------------------ bichos de terreiro
def galinha(p, x, y, g, tom, tom2, bica=False, galo=False):
    e = 1.18 if galo else 1.0
    with p.em(mov(x, y, 0), rot(Z, g), esc(e)):
        with p.cor(tom):
            aneis_corpo(p, "parede", [(-1.05, 1.42, .04, .08, .08, 0), (-.92, 1.36, .22, .26, .20, 0), (-.55, 1.15, .42, .34, .36, 0), (-.05, 1.06, .50, .38, .46, 0), (.40, 1.10, .42, .42, .42, 0), (.66, 1.30, .26, .40, .34, 0)], 10)
            cab = (.86, .98, -50) if bica else (.80, 1.92, 0)
            p.tubo("parede", [(0, .52, 1.32), (0, .70, 1.55 if not bica else 1.28), (0, cab[0], cab[1])], .26, 8, raios=[.32, .23, .19])
            with p.em(mov(0, cab[0], cab[1]), rot(X, cab[2])):
                p.macia("parede", -.19, .19, -.17, .25, -.16, .24, .15, 0, 1, leve=True)
        with p.em(mov(0, cab[0], cab[1]), rot(X, cab[2])):
            with p.cor("#D8432E"):
                for k in range(3):
                    p.macia("liso", -.05, .05, -.16 + .13 * k, .02 + .13 * k, .16, .40 + (.10 if k == 1 else 0), .04, 0, 1, leve=True)
                p.macia("liso", -.07, .07, .20, .32, -.34, -.10, .05, 0, 1, leve=True)
            with p.cor("#E2A23A"):
                p.torno("liso", [(.10, 0), (.06, .12), (0, .24)], (0, .22, .03), Y, 6)
            with p.cor("#171412"):
                for s in (-1, 1):
                    p.torno("liso", [(.05, 0), (0, .04)], (s * .18, .10, .10), X * s, 6)
        with p.cor(tom2):
            for s in (-1, 1):
                p.malha("parede", [[(s * (.44 + .08 * math.sin(math.pi * v)), .35 - 1.15 * u, 1.38 - .42 * v - .10 * u) for v in np.linspace(0, 1, 4)] for u in np.linspace(0, 1, 5)], dupla=.03)
            for k in range(6 if galo else 4):
                a = (k - (2.5 if galo else 1.5)) * .11
                h = 1.0 if galo else .5
                p.malha("parede", [[(a - .07, -.85, 1.38), (a + .07, -.85, 1.38)], [(a * 1.5 - .11, -1.20, 1.55 + h * .8), (a * 1.5 + .11, -1.20, 1.55 + h * .8)], [(a * 2.2 - .05, -1.35 - h * .5, 1.45 + h * .55), (a * 2.2 + .05, -1.35 - h * .5, 1.45 + h * .55)]], dupla=.02)
        with p.cor("#D9A23C"):
            for s in (-1, 1):
                p.tubo("liso", [(s * .18, .0, .72), (s * .20, .05, .06)], .045, 4)
                for a in (-.5, 0, .5):
                    p.tubo("liso", [(s * .20, .05, .05), (s * .20 + .22 * math.sin(a), .05 + .26 * math.cos(a), .03)], .03, 3)


@peca("galinhas")
def galinhas(p):
    """Um galo e três galinhas no terreiro."""
    galinha(p, 0, 0, 20, "#8A3E22", "#22312C", galo=True)
    galinha(p, 2.6, 1.6, 130, "#E8E1D2", "#D8CFBC", bica=True)
    galinha(p, -2.4, 2.1, -80, "#B5713E", "#7E4526", bica=True)
    galinha(p, 1.2, -2.4, 200, "#2E2A28", "#1D1B1A")


PECAS["galinha_a"] = lambda p: galinha(p, 0, 0, 0, "#E8E1D2", "#D8CFBC")
PECAS["galinha_b"] = lambda p: galinha(p, 0, 0, 0, "#B5713E", "#7E4526")
