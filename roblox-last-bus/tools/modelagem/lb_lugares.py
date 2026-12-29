"""lb_lugares.py — os lugares onde se desce do ônibus: rodoviária, posto, mercado (com doca e saída lateral), oficina dos fundos e o abrigo do km 10.
Frente em y = 0 (olha para a rua, a 40 do eixo), +x = sentido da viagem quando o lote fica à direita. O piso interno fica em z = PI.
Paredes de fora levam 'solido' com o vão das portas aberto; o que o tornado leva fica em Telha, Cima, Placa e Vidro. Story: LASTBUS-CIDADE"""
from lb_rua import AMAR, BRAN, ZA, ZF
from lb_util import *

PI = .30     # piso interno
E = .55      # espessura das paredes


def parede2(p, eixo, fixo, a, b, z0, z1, vaos=(), fora=1, tom="#E9DFC4", dentro="azulejo_branco", tom_d=None, alt_az=6.0, mat="parede", esp=E, col=True):
    """Parede de duas faces. eixo 'x': corre em x no plano y = fixo; 'y': corre em y no plano x = fixo. fora = lado da face externa (+1/-1).
    vaos [(a, b, z0, z1)] atravessam a parede. A face interna leva azulejo até alt_az e tinta acima."""
    A = [mov(0, fixo, 0)] if eixo == "x" else [mov(fixo, 0, 0), rot(Z, 90)]
    with p.em(*A):
        s = fora if eixo == "x" else -fora
        for y, lado, mt, tm in ((s * esp / 2, s, mat, tom), (-s * esp / 2, -s, None, tom_d)):
            with p.em(mov(0, y, 0), *([] if lado > 0 else [rot(Z, 180)])):
                m = 1 if lado > 0 else -1
                f = lambda q: tuple(sorted((m * q[0], m * q[1]))) + (q[2], q[3])
                V = [f(v) for v in vaos]
                x0, x1 = sorted((m * a, m * b))
                if mt:                          # a face de fora vai até a quina de fora: sem isso o canto fica com uma fresta
                    x0, x1 = x0 - esp / 2, x1 + esp / 2
                if mt:
                    with p.cor(tm):
                        p.placa(mt, x0, x1, z0, z1, 0, V)
                else:
                    h = min(z1, z0 + alt_az)
                    if h > z0 and dentro:
                        p.placa(dentro, x0, x1, z0, h, 0, [(v[0], v[1], v[2], min(v[3], h)) for v in V if v[2] < h])
                    if z1 > h or not dentro:
                        with p.cor(tm or "#E3E0D4"):
                            p.placa("parede", x0, x1, h if dentro else z0, z1, 0, [(v[0], v[1], max(v[2], h if dentro else z0), v[3]) for v in V if v[3] > (h if dentro else z0)])
        with p.cor(tom):                        # pontas fechadas (um dedo para dentro, para não brigar com a parede vizinha)
            for x, r in ((a - esp / 2 + .02, -X), (b + esp / 2 - .02, X)):
                vira(p, mat, [(x, -esp / 2, z0), (x, esp / 2, z0), (x, esp / 2, z1), (x, -esp / 2, z1)], r)
        with p.cor("#CFC7B4"):
            for v in vaos:   # batente
                for x in (v[0], v[1]):
                    bx(p, "cimento", x - .06, x + .06, -esp / 2 - .03, esp / 2 + .03, v[2], v[3], "z-")
                bx(p, "cimento", v[0], v[1], -esp / 2 - .03, esp / 2 + .03, v[3] - .06, v[3] + .06)
                if v[2] > z0 + .1:
                    bx(p, "cimento", v[0], v[1], -esp / 2 - .12, esp / 2 + .12, v[2] - .08, v[2] + .10)
        if col:
            xs = sorted({a, b, *[v[k] for v in vaos for k in (0, 1)]})
            for x0, x1 in zip(xs[:-1], xs[1:]):
                m = (x0 + x1) / 2
                q = [v for v in vaos if v[0] < m < v[1]]
                if not q:
                    p.solido(x0, x1, -esp / 2, esp / 2, z0 - .3, z1)
                else:
                    if q[0][2] > z0 + .1:
                        p.solido(x0, x1, -esp / 2, esp / 2, z0 - .3, q[0][2])
                    if q[0][3] < z1 - .5:
                        p.solido(x0, x1, -esp / 2, esp / 2, q[0][3], z1)


def piso(p, mat, x0, x1, y0, y1, z=PI, tom=None, beira=True):
    with p.cor(tom) if tom else p.como(p.parte):
        p.chao(mat, x0, x1, y0, y1, z)
    if beira:
        with p.cor("#A7A296"):
            for P, n in (([(x0, y1, 0), (x1, y1, 0), (x1, y1, z), (x0, y1, z)], Y), ([(x0, y0, 0), (x1, y0, 0), (x1, y0, z), (x0, y0, z)], -Y),
                         ([(x0, y0, 0), (x0, y1, 0), (x0, y1, z), (x0, y0, z)], -X), ([(x1, y0, 0), (x1, y1, 0), (x1, y1, z), (x1, y0, z)], X)):
                vira(p, "cimento", P, n)
    p.solido(x0, x1, y0, y1, -1.5, z, tipo="chao")


def lampada(p, x, y, z, l=4.0, eixo="x", parte="LuzTeto", tom="#EAF2F0"):
    """Calha de lâmpada fluorescente no teto; o jogo põe a luz no ponto 'Lampada'."""
    a, b = (l / 2, .42) if eixo == "x" else (.42, l / 2)
    with p.cor("#D8D9D2"):
        bx(p, "metal_pintado", x - a, x + a, y - b, y + b, z - .22, z, "z+")
    with p.como(parte), p.cor(tom):
        bx(p, "luz", x - a * .94, x + a * .94, y - b * .6, y + b * .6, z - .30, z - .22, "z+")
    p.ponto("Lampada", x, y, z - .8)


def tesouras(p, x0, x1, y0, y1, z, n, tom="#6E7572", h=1.6):
    """Tesouras de ferro aparentes, atravessando de y0 a y1."""
    with p.cor(tom):
        for x in np.linspace(x0, x1, n):
            for zz in (z - h, z - .15):
                bx(p, "metal_pintado", x - .14, x + .14, y0, y1, zz - .14, zz + .14, "y- y+")
            m = max(4, round((y1 - y0) / 6))
            for k in range(m):
                a, b = y0 + (y1 - y0) * k / m, y0 + (y1 - y0) * (k + 1) / m
                p.tubo("metal_pintado", [(x, a, z - h if k % 2 else z - .15), (x, b, z - .15 if k % 2 else z - h)], .09, 4, False)


def vaga(p, x, y, comp=17, larg=9.5, n=1):
    with p.cor(BRAN):
        for k in range(n + 1):
            p.chao("pintura", x + larg * k - .18, x + larg * k + .18, y, y + comp, ZF)


# ------------------------------------------------------------------------------------------------ rodoviária
@peca("rodoviaria")
def rodoviaria(p):
    """Rodoviária de Bom Sossego: baia do ônibus, plataforma coberta, saguão com guichê, sala do rádio e garagem. 200 de frente."""
    Y0 = -92.0
    PL = 1.0
    # pátio até a pista
    for x0, x1, y0, y1, m in ((-100, 100, -26, 12, "asfalto"),):
        p.chao(m, x0, x1, y0, y1, ZA)
    with p.cor("#8F8B82"):
        p.chao("concreto", -58, 22, -26, -4, ZA + .03)
    with p.cor(AMAR):
        for a, b, c, d in ((-58, 22, -4.2, -3.8), (-58, -57.6, -26, -4), (21.6, 22, -26, -4)):
            p.chao("pintura", a, b, c, d, ZF + .03)
        for k in range(5):   # setas de saída
            vira(p, "pintura", [(30 + 14 * k, -12 + 2.6 * k, ZF), (35 + 14 * k, -11 + 2.6 * k, ZF), (30 + 14 * k, -8.6 + 2.6 * k, ZF)], Z)
    # plataforma
    with p.cor("#BDB6A6"):
        p.chao("cimento", -72, 34, -30, -26, PL)
        vira(p, "cimento", [(-72, -26, 0), (34, -26, 0), (34, -26, PL), (-72, -26, PL)], Y)
        vira(p, "cimento", [(34, -92, 0), (34, -26, 0), (34, -26, PL), (34, -92, PL)], X)
        vira(p, "cimento", [(-72, -92, 0), (-72, -26, 0), (-72, -26, PL), (-72, -92, PL)], -X)
        for k in range(2):
            bx(p, "cimento", 34, 35.4 + 1.4 * (1 - k), -60, -40, 0, .33 + .34 * k, "z-")
    with p.cor(AMAR):
        p.chao("pintura", -72, 34, -28.4, -27.2, PL + .03)
        vira(p, "pintura", [(-72, -25.97, .55), (34, -25.97, .55), (34, -25.97, PL - .05), (-72, -25.97, PL - .05)], Y)
    p.chao("ladrilho_banheiro", -72, 34, -58, -30, PL)
    p.solido(-72, 34, -92, -26, -1.5, PL, tipo="chao")
    # cobertura de concreto em asa, com pilares em Y
    with p.como("Cima"):
        C = [(-3, 20.6), (-36, 17.4), (-62, 19.2)]
        e = .9
        with p.cor("#D9D3C2"):
            for (ya, za), (yb, zb) in zip(C[:-1], C[1:]):
                vira(p, "concreto", [(-74, ya, za + e), (36, ya, za + e), (36, yb, zb + e), (-74, yb, zb + e)], Z)
                vira(p, "parede", [(-74, ya, za), (36, ya, za), (36, yb, zb), (-74, yb, zb)], -Z)
                for x, s in ((-74, -1), (36, 1)):
                    vira(p, "parede", [(x, ya, za), (x, yb, zb), (x, yb, zb + e), (x, ya, za + e)], (s, 0, 0))
        with p.cor("#1F5F66"):
            bx(p, "parede", -74, 36, -3, -2.4, 19.9, 22.6, "", .06)
            for x in (-62, -40, -18, 4, 26):
                bx(p, "parede", x - .9, x + .9, -37.2, -34.8, PL, 12.0, "z-", .10)
                for y, z in ((-14, 19.4), (-54, 18.5)):
                    a, b = vec(x, -36, 11.4), vec(x, y, z)
                    w = 1.0
                    for s in (-.7, .7):
                        vira(p, "parede", [a + [s, 0, -w], b + [s, 0, -w * .4], b + [s, 0, w * .4], a + [s, 0, w]], (s, 0, 0))
                    vira(p, "parede", [a + [-.7, 0, -w], a + [.7, 0, -w], b + [.7, 0, -w * .4], b + [-.7, 0, -w * .4]], -Z)
                    vira(p, "parede", [a + [-.7, 0, w], a + [.7, 0, w], b + [.7, 0, w * .4], b + [-.7, 0, w * .4]], Z)
                    vira(p, "parede", [b + [-.7, 0, -w * .4], b + [.7, 0, -w * .4], b + [.7, 0, w * .4], b + [-.7, 0, w * .4]], Y if y > -36 else -Y)
        with p.como("Placa"):
            placa_f(p, "rodoviaria", -19, -2.0, 21.4, 50, esp=.3)
        for x in (-51, -29, -7, 15):
            lampada(p, x, -22, 18.3, 5)
            lampada(p, x, -48, 17.9, 5)
    for x in (-62, -40, -18, 4, 26):
        p.solido(x - .9, x + .9, -37.2, -34.8, 0, 17)
    p.solido(-74, 36, -62, -3, 18.5, 20, tipo="leve")
    # prédio: saguão, guichê, sala do rádio, lanchonete
    H = 15.0
    F = [(-68, -54, 4.2, 8.6), (-46, -20, PL, 12.0), (-14, -3, 4.4, 9.0), (-2, 2.6, PL, 9.0), (8, 28, 4.6, 10.0)]
    parede2(p, "x", -58, -72, 34, PL, H, F, 1, "#E9DFC4")
    parede2(p, "x", -91.5, -72, 34, PL, H, [], -1, "#C9BEA2")
    for x, s in ((-72, -1), (34, 1)):
        parede2(p, "y", x, -91.5, -58, PL, H, [], s, "#D9CDAE")
    for x in (-50, -17, 5):
        parede2(p, "y", x, -91.5, -58.3, PL, H, [(-72, -67, PL, 9.0)] if x == -17 else [], 1, "#E3E0D4", "azulejo_branco")
    with p.cor("#1F5F66"):
        for a, b in ((-72, -46.1), (-19.9, -2.1), (2.7, 34)):
            bx(p, "parede", a, b, -57.72, -57.6, PL, 4.0, "y- z-")
    p.chao("granilite", -71.7, 33.7, -91.2, -58.2, PL + .02)
    with p.cor("#D9D6CB"):
        p.chao("teto_gesso", -72, 34, -91.5, -58, H - 1.6, baixo=True)
    with p.como("Telha"), p.cor("#A9B2AE"):
        vira(p, "zinco", [(-73, -56.8, H + .2), (35, -56.8, H + .2), (35, -92.6, H + 3.2), (-73, -92.6, H + 3.2)], Z)
    with p.cor("#D9CDAE"):
        bx(p, "parede", -72, 34, -58.4, -57.6, H, H + 1.4, "z-")
    for x in (-60, -40, -26, -8, 18):
        lampada(p, x, -74, H - 1.6, 4)
    # guichê: balcão e vidro com furo
    with p.cor("#7A5B40"):
        bx(p, "madeira_velha", -68, -54, -59.4, -56.6, 4.0, 4.25, "", .05)
    with p.como("Vidro"):
        vira(p, VID, [(-68, -58, 5.2), (-54, -58, 5.2), (-54, -58, 8.6), (-68, -58, 8.6)], Y)
    with p.como("Placa"):
        placa_f(p, "loja_guiche", -61, -57.5, 10.4, 13, esp=.2)
        placa_f(p, "loja_lanches", 18, -57.5, 12.2, 17, esp=.2)
        placa_f(p, "cartaz_radio", -16.0, -57.6, 7.0, 2.2, esp=.05)
        placa_f(p, "cartaz_gato", 4.6, -57.6, 7.0, 2.0, esp=.05)
        placa_f(p, "mapa_rota", -33, -91.1, 8.4, 13, esp=.15)
    # janela do rádio e balcão da lanchonete
    with p.como("Vidro"):
        vira(p, VID, [(-14, -58, 4.4), (-3, -58, 4.4), (-3, -58, 9.0), (-14, -58, 9.0)], Y)
    with p.cor("#B9BDBC"):
        for x in (-14, -8.5, -3):
            bx(p, "metal_pintado", x - .12, x + .12, -58.15, -57.85, 4.4, 9.0)
    with p.cor("#8A3A2C"):
        bx(p, "madeira_pintada", 8, 28, -59.6, -56.2, 4.4, 4.7, "", .05)
        bx(p, "madeira_pintada", 8, 28, -57.72, -57.6, PL, 4.4, "y- z-")
    p.solido(8, 28, -59.6, -56.4, 0, 4.7)
    p.solido(-68, -54, -59.4, -56.6, 0, 4.25)
    # garagem ao lado
    GX0, GX1 = 40, 96
    parede2(p, "x", -46, GX0, GX1, 0, 19, [(45, 91, 0, 15.5)], 1, "#C9D0C2", None, "#B9B5A6")
    parede2(p, "x", -91.5, GX0, GX1, 0, 19, [], -1, "#B9B5A6", None, "#B9B5A6")
    for x, s in ((GX0, -1), (GX1, 1)):
        parede2(p, "y", x, -91.5, -46, 0, 19, [(-80, -74.5, 0, 9)] if s < 0 else [], s, "#C9D0C2", None, "#B9B5A6")
    with p.cor("#9A968C"):
        p.chao("cimento", GX0, GX1, -91.5, -26, ZA + .02)
        p.chao("cimento", 34, 40, -92, -26, ZA + .01)
    porta_aco(p, 45, 91, 15.5, -45.7, "#8E9698", .93, fundo=False)
    with p.como("Telha"):
        tesouras(p, 48, 88, -91.2, -46.3, 18.8, 4)
        with p.cor("#A9B2AE"):
            for z, r in ((19.6, 1), (19.4, -1)):
                m = -68.75
                for ya, yb in ((-45, m), (m, -92.5)):
                    za, zb = (z, z + 5) if ya == -45 else (z + 5, z)
                    vira(p, "zinco", [(GX0 - .8, ya, za), (GX1 + .8, ya, za), (GX1 + .8, yb, zb), (GX0 - .8, yb, zb)], (0, 0, r))
        with p.cor("#C9D0C2"):
            for y, s in ((-45.8, 1), (-91.7, -1)):
                vira(p, "parede", [(GX0, y, 19), (GX1, y, 19), (GX1, y, 19.6), (GX0, y, 19.6)], (0, s, 0))
            for x, s in ((GX0 - .2, -1), (GX1 + .2, 1)):
                vira(p, "parede", [(x, -91.5, 19), (x, -46, 19), (x, -46, 19.5), (x, -68.75, 24.4), (x, -91.5, 19.5)], (s, 0, 0))
    with p.como("Placa"):
        placa_f(p, "oficina", 68, -45.2, 17.4, 21, esp=.2)
    for x in (56, 80):
        lampada(p, x, -68, 17.0, 5)
    # muro do lado esquerdo e do fundo
    with p.cor("#D9CDAE"):
        bx(p, "parede", -100, -72, -92, -91.4, 0, 9)
        bx(p, "parede", -100, -99.4, -92, 0, 0, 9)
    p.chao("capim", -99.4, -72, -91.4, -26, .05)
    p.solido(-100, -72, -92, -91.4, 0, 9)
    p.solido(-100, -99.4, -92, 0, 0, 9)
    p.solido(96, 100, -92, -46, 0, 9)
    with p.cor("#D9CDAE"):
        bx(p, "parede", 96, 100, -46.6, -46, 0, 9)
    # pontos de uso
    p.ponto("Onibus", -19, -13.6, 0, -90)
    for k in range(12):
        p.ponto(f"Chegada{k + 1}", -44 + 7.2 * (k % 6), -36.5 - 6.5 * (k // 6) - 3, PL)
    for n, x, y, z, g in (("Banco", -51, -40, PL, 0), ("Banco", -29, -40, PL, 0), ("Banco", 15, -40, PL, 0), ("Banco", -51, -45, PL, 180), ("Radio", -8.5, -63.5, PL, 180), ("Profissoes", -17.6, -84, PL, 90),
                          ("Partidas", -33, -55.6, 9.4, 0), ("Maquina", -47.6, -85, PL, -90), ("Bebedouro", -47.9, -62, PL, -90), ("BancoDentro", -40, -80, PL, 0), ("BancoDentro", -26, -80, PL, 0),
                          ("Mesa", 28, -46, PL, 0), ("Bancada", 52, -88.6, 0, 0), ("Pneus", 88, -86, 0, 0), ("Tambor", 80, -88.5, 0, 0), ("Tambor2", 77.4, -88.8, 0, 0), ("Armario", 93.6, -70, 0, 90),
                          ("Lixeira", -68, -33, PL, 0), ("Extintor", 6.6, -57.6, PL, 0), ("Arvore", -86, -60, 0, 0), ("Arvore", -84, -38, 0, 0), ("Gerador", 64, -88, 0, 0), ("CarroGaragem", 84, -62, 0, 10)):
        p.ponto(n, x, y, z, g)


# ------------------------------------------------------------------------------------------------ posto
@peca("posto")
def posto(p):
    """Posto de beira de estrada: cobertura, duas ilhas de bombas, loja com saída nos fundos, casa do gerador e tambor manual. 200 de frente."""
    # pátio
    with p.cor("#D9D6CC"):
        p.chao("concreto", -100, 100, -58, 0, ZA)
        for a, b in ((-92, -8), (8, 92)):
            p.chao("concreto", a, b, 0, 12, ZA + .04)
        p.chao("concreto", -100, 100, -100, -58, ZA)
    with p.cor(AMAR):
        for y in (-20.6, -6):
            for k in range(8):
                p.chao("pintura", -40 + 10 * k, -34 + 10 * k, y, y + .35, ZF + .01)
        for x in (-60, 52):
            vira(p, "pintura", [(x, -16, ZF + .01), (x + 7, -13.4, ZF + .01), (x, -10.8, ZF + .01)], Z)
    # ilhas
    for y in (-26, -46):
        with p.cor("#D9D3C2"):
            P = arco2(-24, y, 2.2, 90, 270, 6) + arco2(24, y, 2.2, -90, 90, 6)
            prisma(p, "cimento", P, 0, .55)
        with p.cor(AMAR):
            for s in (-1, 1):
                vira(p, "pintura", [(-24, y + s * 2.22, .12), (24, y + s * 2.22, .12), (24, y + s * 2.22, .45), (-24, y + s * 2.22, .45)], (0, s, 0))
        p.solido(-26, 26, y - 2.2, y + 2.2, -1, .55, tipo="chao")
        for x in (-21, 21):
            with p.cor("#E9E6DC"):
                p.torno("metal_pintado", [(.75, .55), (.75, .9), (.58, 1.2), (.58, 17.4), (0, 17.4)], (x, y, 0), Z, 12)
            with p.cor("#C23A2A"):
                p.torno("metal_pintado", [(.62, 2.0), (.62, 4.2)], (x, y, 0), Z, 12)
            p.solido(x - .6, x + .6, y - .6, y + .6, 0, 17.4)
    # cobertura
    with p.como("Cima"):
        with p.cor("#E9E6DC"):
            bx(p, "metal_pintado", -36, 36, -58, -8, 17.4, 17.7, "z+ x- x+ y- y+")
        for a, b, c, d in ((-36.4, 36.4, -8.2, -7.6), (-36.4, 36.4, -58.4, -57.8), (-36.4, -35.8, -58, -8), (35.8, 36.4, -58, -8)):
            with p.cor("#E9B23A"):
                bx(p, "pintura", a, b, c, d, 17.0, 20.2, "", .06)
            with p.cor("#C23A2A"):
                bx(p, "pintura", a - .04, b + .04, c - .04, d + .04, 17.5, 18.1, "z- z+")
        with p.cor("#A9B2AE"):
            p.chao("zinco", -36, 36, -58, -8, 19.6)
        with p.como("Placa"):
            placa_f(p, "posto", 0, -7.3, 18.9, 30, esp=.25)
        for x in (-22, 0, 22):
            for y in (-17, -36):
                lampada(p, x, y, 17.4, 5)
    p.solido(-36.4, 36.4, -58.4, -7.6, 17, 20, tipo="leve")
    # loja
    X0, X1, YF, YT, H = -44, 12, -64, -94, 12.6
    piso(p, "granilite", X0 - 1, X1 + 1, YT - .3, YF + 3.4, PI)
    Vf = [(-41, -25, 2.6, 9.4), (-22, -14, PI, 9.6), (-11, 9, 2.6, 9.4)]
    parede2(p, "x", YF, X0, X1, PI, H, Vf, 1, "#E9DFC4")
    parede2(p, "x", YT, X0, X1, PI, H, [(-6, -1, PI, 9.0)], -1, "#C9BEA2")
    parede2(p, "y", X0, YT, YF, PI, H, [], -1, "#D9CDAE")
    parede2(p, "y", X1, YT, YF, PI, H, [], 1, "#D9CDAE")
    parede2(p, "y", -30, YT, -80, PI, H, [(-90, -85.6, PI, 8.6)], 1, "#E3E0D4")      # depósito
    parede2(p, "x", -80, X0, -30, PI, H, [], 1, "#E3E0D4")
    with p.cor("#C23A2A"):
        for a, b in ((X0, -22.1), (-13.9, X1)):
            bx(p, "parede", a, b, YF + E / 2, YF + E / 2 + .10, 0, 2.4, "y- z-")
    for v in (Vf[0], Vf[2]):
        with p.cor("#B9BDBC"):
            for x in np.linspace(v[0], v[1], 5):
                bx(p, "metal_pintado", x - .10, x + .10, YF - .12, YF + .12, v[2], v[3])
        with p.como("Vidro"):
            vira(p, VID, [(v[0], YF, v[2]), (v[1], YF, v[2]), (v[1], YF, v[3]), (v[0], YF, v[3])], Y)
    with p.cor("#D9D6CB"):
        p.chao("teto_gesso", X0, X1, YT, YF, H - 1.6, baixo=True)
    with p.como("Telha"):
        with p.cor("#A9B2AE"):
            vira(p, "zinco", [(X0 - .6, YF + 1, H + .3), (X1 + .6, YF + 1, H + .3), (X1 + .6, YT - 1, H + 2.2), (X0 - .6, YT - 1, H + 2.2)], Z)
        with p.cor("#E9DFC4"):
            bx(p, "parede", X0, X1, YF - .3, YF + .4, H, H + 3.0, "z-")
            for x in (X0, X1):
                vira(p, "parede", [(x, YF, H), (x, YT, H), (x, YT, H + 2.2), (x, YF, H + .3)], (x - (X0 + X1) / 2, 0, 0))
            vira(p, "parede", [(X0, YT - .3, H), (X1, YT - .3, H), (X1, YT - .3, H + 2.2), (X0, YT - .3, H + 2.2)], -Y)
    toldo(p, X0 + 1, X1 - 1, 10.6, YF + .3, 4.6, 1.3, ("#C23A2A", "#EDE4D0"), 1.6)
    with p.como("Placa"):
        placa_f(p, "loja_lanches", -16, YF + .8, 14.0, 17, esp=.3)
        placa_f(p, "saida", -3.5, YT + .5, 10.0, 3.6, esp=.12)
        placa_f(p, "cartaz_feijao", -24, YF + .35, 5.6, 1.7, esp=.05)
        placa_f(p, "cartaz_agua", -12.4, YF + .35, 5.6, 1.7, esp=.05)
    for x in (-34, -18, 0):
        lampada(p, x, -72, H - 1.6, 4)
    lampada(p, -10, -87, H - 1.6, 4)
    # balcão com registradora
    with p.cor("#7A5B40"):
        bx(p, "madeira_velha", -1, 9.6, -84.6, -82.0, PI, 3.6, "z-", .05)
        bx(p, "madeira_velha", -1.3, 9.9, -84.9, -81.7, 3.6, 3.9, "", .05)
    with p.cor("#33383A"):
        bx(p, "plastico_bege", 3.4, 5.4, -84, -82.6, 3.9, 4.7, "z-", .06)
        bx(p, "plastico_bege", 6.4, 7.6, -84, -83, 3.9, 5.6, "z-", .06)
    p.solido(-1.3, 9.9, -84.9, -81.7, 0, 3.9)
    # casa do gerador
    parede2(p, "x", -70, 26, 46, 0, 10.6, [(30, 42, 0, 8.6)], 1, "#C98F74", "tijolo", "#C98F74", 12, "tijolo")
    parede2(p, "x", -90, 26, 46, 0, 10.6, [], -1, "#C98F74", "tijolo", "#C98F74", 12, "tijolo")
    parede2(p, "y", 26, -90, -70, 0, 10.6, [], -1, "#C98F74", "tijolo", "#C98F74", 12, "tijolo")
    parede2(p, "y", 46, -90, -70, 0, 10.6, [], 1, "#C98F74", "tijolo", "#C98F74", 12, "tijolo")
    with p.como("Telha"), p.cor("#A9B2AE"):
        for z, s in ((10.9, 1), (10.8, -1)):
            vira(p, "zinco", [(25, -68, z), (47, -68, z), (47, -91.4, z + 1.8), (25, -91.4, z + 1.8)], (0, 0, s))
        vira(p, "zinco", [(26, -70, 10.6), (26, -90, 10.6), (26, -90, 12.6), (26, -70, 11)], -X)
        vira(p, "zinco", [(46, -70, 10.6), (46, -90, 10.6), (46, -90, 12.6), (46, -70, 11)], X)
        vira(p, "zinco", [(26, -90.2, 10.6), (46, -90.2, 10.6), (46, -90.2, 12.6), (26, -90.2, 12.6)], -Y)
    with p.como("Placa"):
        placa_f(p, "gerador", 36, -69.6, 9.6, 5.4, esp=.1)
    # muro do fundo com portão, cerca lateral
    with p.cor("#C9C2B0"):
        for a, b in ((-100, -52), (-40, 100)):
            bx(p, "bloco_pintado", a, b, -100.4, -99.8, 0, 8)
            p.solido(a, b, -100.4, -99.8, 0, 8)
        for x in (-100, 99.4):
            bx(p, "bloco_pintado", x, x + .6, -100, -58, 0, 8)
            p.solido(x, x + .6, -100, -58, 0, 8)
    # ilha do totem na calçada
    with p.cor("#C4BFB2"):
        bx(p, "cimento", -8, 8, 0, 12, 0, .5, "z-")
        for s in (-1, 1):
            bx(p, "cimento", *sorted((s * 92, s * 100)), 0, 12, 0, .5, "z-")
    p.chao("capim", -7, 7, 1, 11, .52)
    p.solido(-8, 8, 0, 12, -1, .5, tipo="chao")
    for n, x, y, z, g in (("Diesel", -10, -26, .55, 0), ("Diesel", 10, -26, .55, 0), ("Gasolina", -10, -46, .55, 0), ("Gasolina", 10, -46, .55, 0), ("Gerador", 36, -81, 0, 0), ("TamborManual", 58, -66, 0, 0),
                          ("PlacaManual", 58, -69.4, 0, 0), ("Totem", 0, 6, .5, 90), ("Calibrador", 62, -30, 0, -90), ("Pneus", 74, -92, 0, 0), ("TamborA", 50, -88, 0, 0), ("TamborB", 52.8, -90, 0, 0),
                          ("GondolaC", -34, -72, PI, 0), ("GondolaC", -16, -76, PI, 90), ("Geladeira", -40.6, -76, PI, -90), ("Freezer", 7, -68, PI, 180), ("Maquina", 9.8, -74, PI, 90), ("Extintor", 11.6, -79, PI, 90),
                          ("Mesa", 30, -60, 0, 0), ("Mesa", -56, -66, 0, 20), ("Lixeira", 20, -62, 0, 0), ("Banca", 80, -40, 0, 180), ("CarroA", -74, -78, 0, 15), ("CarroB", 78, -72, 0, -160),
                          ("Estante", -36, -91.6, PI, 0), ("Onibus", -8, -13.4, 0, -90), ("Arvore", -90, -92, 0, 0), ("Arvore", 92, -92, 0, 0), ("Entulho", -60, -92, 0, 0),
                          ("Gente", -17, -35, 0, -38), ("Gente", 5, -57, 0, 23), ("Gente", 33, -33, 0, 60)):    # onde os sobreviventes esperam
        p.ponto(n, x, y, z, g)


# ------------------------------------------------------------------------------------------------ mercado
@peca("mercado")
def mercado(p):
    """Mercado com estacionamento, salão, câmara fria, estoque, doca nos fundos e saída lateral para o beco. 200 de frente, 212 de fundo."""
    X0, X1, YF, YT, YE, H = -62, 46, -62, -138, -116, 22.0
    # estacionamento, beco e pátio dos fundos
    p.chao("asfalto", -100, 100, -62, 0, ZA)
    for a, b in ((-92, -8), (8, 92)):
        p.chao("asfalto", a, b, 0, 12, ZA + .04)
    with p.cor("#9A968C"):
        p.chao("cimento", X1, 78, -212, -62, ZA)
        p.chao("cimento", -100, X1, -212, YT, ZA)
        p.chao("cimento", -100, X0, YT, -62, ZA)
    p.chao("capim", 78, 100, -212, -62, .05)
    vaga(p, -94, -60, 17, 9.4, 5)
    vaga(p, 52, -60, 17, 9.4, 4)
    vaga(p, -94, -19, 17, 9.4, 4)
    with p.cor(BRAN):     # faixa de pedestre até a porta
        for k in range(9):
            p.chao("pintura", -7, 7, -58 + 6 * k, -55 + 6 * k, ZF)
    with p.cor("#C4BFB2"):
        for a, b in ((-8, 8), (-100, -92), (92, 100)):
            bx(p, "cimento", a, b, 0, 12, 0, .5, "z-")
        bx(p, "cimento", X0, X1, -62, -57.6, 0, PI, "z-")
    p.solido(-8, 8, 0, 12, -1, .5, tipo="chao")
    piso(p, "granilite", X0, X1, YT, YF, PI)
    p.solido(X0, X1, -62, -57.6, -1, PI, tipo="chao")
    # fachada
    Vf = [(-52, -20, 2.4, 9.6), (-13, 13, PI, 11.0), (20, 40, 2.4, 9.6)]
    parede2(p, "x", YF, X0, X1, PI, H - 1, Vf, 1, "#E9DFC4", None, "#DDD8C8")
    with p.cor("#E9B23A"):
        bx(p, "pintura", X0 - .6, X1 + .6, YF - .4, YF + 1.2, 12.4, 23.0, "", .08)
    with p.cor("#B5362A"):
        bx(p, "pintura", X0 - .7, X1 + .7, YF - .5, YF + 1.35, 12.8, 14.0, "z- z+")
        bx(p, "parede", X0, -13.1, YF + .28, YF + .38, 0, 2.2, "y- z-")
        bx(p, "parede", 13.1, X1, YF + .28, YF + .38, 0, 2.2, "y- z-")
    p.solido(X0 - .6, X1 + .6, YF - .4, YF + 1.2, 13, 23)
    with p.como("Placa"):
        placa_f(p, "mercado", -8, YF + 1.6, 18.6, 50, esp=.3)
        for x, n in ((-56, "cartaz_feijao"), (43, "cartaz_agua"), (-16.6, "cartaz_fechado")):
            placa_f(p, n, x, YF + .42, 5.8, 3.0, esp=.06)
    for x in (-28, 12):
        cano(p, "ferro", [(x, YF + 1.2, 22.6), (x, YF + 4, 23.6), (x, YF + 5, 22.8)], .07, 5, .4, 2)
        with p.cor("#3C403E"):
            p.torno("metal_pintado", [(.42, 0), (.3, .3), (.1, .42)], (x, YF + 5, 22.4), uni(vec(0, .5, 1)), 8)
    for v in (Vf[0], Vf[2]):
        with p.cor("#B9BDBC"):
            for x in np.linspace(v[0], v[1], round((v[1] - v[0]) / 5.3) + 1):
                bx(p, "metal_pintado", x - .12, x + .12, YF - .15, YF + .15, v[2], v[3])
        with p.como("Vidro"):
            vira(p, VID, [(v[0], YF, v[2]), (v[1], YF, v[2]), (v[1], YF, v[3]), (v[0], YF, v[3])], Y)
    # portas de correr emperradas, abertas pela metade
    with p.cor("#B9BDBC"):
        for a, b in ((-13, -7.5), (7.5, 13)):
            for x in (a, b - .25):
                bx(p, "metal_pintado", x, x + .25, YF + .1, YF + .35, PI, 10.8)
            for z in (PI, 5.4, 10.5):
                bx(p, "metal_pintado", a, b, YF + .1, YF + .35, z, z + .3)
            p.solido(a, b, YF, YF + .4, 0, 11)
    with p.como("Vidro"):
        for a, b in ((-13, -7.5), (7.5, 13)):
            vira(p, VID, [(a, YF + .22, PI), (b, YF + .22, PI), (b, YF + .22, 10.6), (a, YF + .22, 10.6)], Y)
    # laterais, fundo e divisórias
    parede2(p, "y", X0, YT, YF, PI, H - 1, [], -1, "#D9CDAE", None, "#DDD8C8")
    parede2(p, "y", X1, YT, YF, PI, H - 1, [(-106.5, -100.5, PI, 9.4)], 1, "#D9CDAE", None, "#DDD8C8")
    parede2(p, "x", YT, X0, X1, PI, H - 1, [(18, 34, PI, 12.0)], -1, "#C9BEA2", None, "#DDD8C8")
    parede2(p, "x", YE, X0, X1, PI, H - 1, [(-40, -33, PI, 9.6), (4, 11, PI, 9.6)], 1, "#DDD8C8", "azulejo_branco", None, 6)
    parede2(p, "y", 21, -92, YF, PI, 13, [(-82, -76.2, PI, 9.2)], -1, "#DDD8C8", None, "#DDE3E4")
    parede2(p, "x", -92, 21, X1, PI, 13, [], -1, "#DDD8C8", None, "#DDE3E4")
    with p.cor("#DDE3E4"):   # câmara fria: chapas por dentro e teto baixo
        p.chao("inox", 21, X1, -92, YF, 13, baixo=True)
        p.chao("inox", 21, X1, -92, YF, 13.05)
        for a, b, y, s in ((21.3, X1 - .3, -91.7, 1),):
            p.placa("inox", a, b, PI, 13, y)
    p.chao("chapa_xadrez", 21.3, X1 - .3, -91.7, YF - .3, PI + .03)
    # telhado: sai inteiro no estrago 3
    with p.como("Telha"):
        with p.cor("#DDD8C8"):
            for ya, yb, za, zb in ((YF, -100, 21, 25), (-100, YT, 25, 21)):
                vira(p, "parede", [(X0, ya, za - .1), (X1, ya, za - .1), (X1, yb, zb - .1), (X0, yb, zb - .1)], -Z)
        with p.cor("#A9B2AE"):
            for ya, yb, za, zb in ((YF - .5, -100, 21, 25), (-100, YT - 1, 25, 20.9)):
                vira(p, "zinco", [(X0 - .6, ya, za + .2), (X1 + .6, ya, za + .2), (X1 + .6, yb, zb + .2), (X0 - .6, yb, zb + .2)], Z)
        with p.cor("#D9CDAE"):
            for x, s in ((X0, -1), (X1, 1)):
                vira(p, "parede", [(x + s * .27, YT, 21), (x + s * .27, YF, 21), (x + s * .27, -100, 25)], (s, 0, 0))
                vira(p, "parede", [(x - s * .27, YT, 21), (x - s * .27, YF, 21), (x - s * .27, -100, 25)], (-s, 0, 0))
        tesouras(p, X0 + 9, X1 - 9, YT + .3, YF - .5, 21.2, 6, h=1.8)
    p.solido(X0, X1, YT, YF, 21, 24, tipo="leve")
    for x, y in ((-50, -76), (-50, -100), (-26, -76), (-26, -100), (0, -76), (0, -100), (33, -106), (-40, -127), (0, -127), (32, -127)):
        lampada(p, x, y, 19.2, 6, "y")
    for x, y, s in ((33, -92.4, -1), (-36.5, YE + .4, 1), (7.5, YE + .4, 1), (0, YF - .4, -1)):   # luz de emergência
        with p.cor("#D8D9D2"):
            bx(p, "metal_pintado", x - .8, x + .8, y - .25, y + .25, 11.4, 12.2, "", .04)
        with p.como("LuzEmerg"), p.cor("#FFF3D6"):
            for k in (-.5, .5):
                p.torno("luz", [(.28, 0), (.2, .1), (0, .12)], (x + k, y + s * .25, 11.7), Y * s, 8)
    with p.como("Placa"):
        with p.em(mov(20.6, -79.1, 10.6), rot(Z, 90)):
            placa_f(p, "camara_fria", 0, 0, 0, 5.4, esp=.1)
        placa_f(p, "estoque", 7.5, YE + .42, 10.8, 5.4, esp=.1)
        placa_f(p, "estoque", -36.5, YE + .42, 10.8, 5.4, esp=.1)
        with p.em(mov(X1 - .4, -103.5, 10.6), rot(Z, 90)):
            placa_f(p, "saida", 0, 0, 0, 5.0, esp=.1)
        with p.em(mov(X1 + .4, -103.5, 10.6), rot(Z, -90)):
            placa_f(p, "saida", 0, 0, 0, 4.2, esp=.1)
        with p.em(rot(Z, 180)):
            placa_f(p, "doca", -26, -YT + .4, 13.6, 7.0, esp=.1)
        placa_f(p, "saida", 26, YT + .42, 13.4, 5.0, esp=.1)
    # doca
    with p.cor("#BDB6A6"):
        bx(p, "cimento", 14, 38, YT - 6, YT, 0, PI, "z- y+")
    with p.cor(AMAR):
        vira(p, "pintura", [(14, YT - 6.02, .02), (38, YT - 6.02, .02), (38, YT - 6.02, PI), (14, YT - 6.02, PI)], -Y)
    p.solido(14, 38, YT - 6, YT, -1, PI, tipo="chao")
    # muro do terreno
    with p.cor("#C9C2B0"):
        for a, b, c, d in ((-100, 100, -212.6, -212), (-100.6, -100, -212, 0), (100, 100.6, -212, 0)):
            bx(p, "bloco_pintado", a, b, c, d, 0, 9)
            p.solido(a, b, c, d, 0, 9)
    P = [("Gondola", x, y, PI, 90) for x in (-50, -38, -26, -14) for y in (-84, -105)]
    P += [("GondolaTombada", 0, -96, PI, 20), ("Caixa", -40, -70, PI, 180), ("Caixa", -30, -70, PI, 180), ("Caixa", -20, -70, PI, 180), ("Fruta", 9, -72, PI, 0), ("Fruta", 13, -112.6, PI, 0),
          ("Geladeira", -60.2, -80, PI, -90), ("Geladeira", -60.2, -87, PI, -90), ("Geladeira", -60.2, -94, PI, -90), ("Freezer", 17.6, -98, PI, 90), ("Freezer", -52, -113.6, PI, 0), ("Maquina", 17.8, -66, PI, 90),
          ("Extintor", -30, YE + .3, PI, 0), ("PortaCamara", 21, -76.2, PI, -90), ("PalletFrio", 40, -70, PI, 0), ("PalletFrio", 40, -84, PI, 0), ("EstanteFria", 33, -89.6, PI, 0), ("EstanteFria", 33, -64.6, PI, 180),
          ("Estante", -50, -135.6, PI, 0), ("Estante", -34, -135.6, PI, 0), ("Estante", -18, -135.6, PI, 0), ("Estante", -2, -135.6, PI, 0), ("Estante", -16, -118.6, PI, 180), ("Estante", 20, -118.6, PI, 180),
          ("Pallet", 38, -121, PI, 0), ("Pallet", 41, -128, PI, 0), ("Pallet", -56, -122, PI, 0), ("PortaLateral", X1, -100.5, PI, -90), ("PortaDoca", 26, YT, PI, 180), ("Quadro", 45.5, -95.5, PI, 90),
          ("Carrinho", -17, -52, 0, 30), ("Carrinho", -20, -50, 0, 70), ("Carrinho", 22, -50, 0, -20), ("Carrinho", 28, -38, 0, 120), ("Carrinho", -4, -90, PI, 40), ("Poste", -52, -30, 0, 0), ("PosteCai", 17, -30, 0, 0),
          ("CarroA", -89, -51, 0, 180), ("CarroB", -70, -51, 0, 0), ("CarroC", 57, -51, 0, 0), ("CarroD", 76, -52, 0, 180), ("Oficina", -8, -170, 0, 0), ("Lixeira", 52, -124, 0, 0), ("Lixeira", 54, -132, 0, 90),
          ("Pallet", 44, -146, 0, 20), ("Tambor", 70, -140, 0, 0), ("Entulho", -80, -150, 0, 0), ("Arvore", 90, -90, 0, 0), ("Arvore", 90, -140, 0, 0), ("Arvore", 92, -190, 0, 0), ("Arvore", -90, -200, 0, 0),
          ("Onibus", -8, -14, 0, -90), ("Entrada", 0, -58, PI, 0), ("Beco", 60, -70, 0, 0), ("Gente", -13, -41, 0, -8), ("Gente", 38, -47, 0, 46), ("Gente", -34, -44, 0, -44)]
    for n, x, y, z, g in P:
        p.ponto(n, x, y, z, g)


@peca("mercado_porta_lateral")
def porta_lateral(p):
    """Porta de emergência: dobradiça na origem, folha para +x, barra antipânico para -y (dentro)."""
    with p.cor("#B5362A"):
        bx(p, "metal_pintado", 0, 6.0, -.16, .16, .05, 9.3, "", .04)
    with p.cor("#33383A"):
        bx(p, "metal_pintado", .5, 5.5, -.5, -.16, 4.1, 4.5, "y+", .04)
        bx(p, "metal_pintado", 5.2, 5.6, .16, .5, 4.0, 4.8, "y-", .04)
    p.solido(0, 6, -.2, .2, 0, 9.3)


@peca("mercado_porta_doca")
def porta_doca(p):
    """Porta de enrolar da doca, 16 x 11,7, centrada: o jogo a levanta girando a manivela."""
    with p.cor("#8E9698"):
        for s in (-1, 1):
            vira(p, "porta_aco", [(-8, s * .12, 0), (8, s * .12, 0), (8, s * .12, 11.7), (-8, s * .12, 11.7)], (0, s, 0))
        bx(p, "metal_pintado", -8, 8, -.22, .22, 0, .4)
    p.solido(-8, 8, -.25, .25, 0, 11.7)


# ------------------------------------------------------------------------------------------------ oficina
@peca("oficina")
def oficina(p):
    """Oficina dos fundos do mercado: portão largo, fossa coberta, escritório e janela lateral para fugir. 64 x 42."""
    X0, X1, YT, H = -32, 32, -42, 17.0
    parede2(p, "x", 0, X0, X1, 0, H, [(-25, 13, 0, 13.4), (18, 23, 0, 8.6)], 1, "#4F7480", None, "#B9B5A6")
    parede2(p, "x", YT, X0, X1, 0, H, [], -1, "#B9B5A6", None, "#B9B5A6")
    parede2(p, "y", X0, YT, 0, 0, H, [(-30, -18, 5.0, 10.0)], -1, "#4F7480", None, "#B9B5A6")
    parede2(p, "y", X1, YT, 0, 0, H, [(-26, -21, 0, 8.6)], 1, "#4F7480", None, "#B9B5A6")
    with p.cor("#8F8B82"):
        p.chao("cimento", X0, X1, YT, 1.5, ZA + .03)
    with p.cor("#5C5B5E"):    # manchas de óleo
        for x, y, a, b in ((-12, -14, 5, 3), (4, -30, 4, 5), (-22, -30, 3, 4)):
            prisma(p, "asfalto", [(x + a * math.cos(t) * (1 + .2 * math.sin(3 * t)), y + b * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 13)[:-1]], ZA + .03, ZA + .05, lado=False)
    with p.cor(AMAR):
        for x in (-24, 12):
            p.chao("pintura", x - .25, x + .25, -38, -2, ZF + .02)
    porta_aco(p, -25, 13, 13.4, .3, "#A8372B", .90, fundo=False)
    with p.cor("#E0A82E"):
        bx(p, "parede", X0, X1, .28, .42, 13.9, 15.0, "y- z-")
    with p.como("Placa"):
        placa_f(p, "oficina", -6, .55, 15.6, 26, esp=.25)
        placa_f(p, "cartaz_gato", 27, .4, 6, 2.2, esp=.05)
    with p.como("Telha"):
        tesouras(p, X0 + 8, X1 - 8, YT + .3, -.3, 16.8, 4)
        with p.cor("#A9B2AE"):
            for z, s in ((17.4, 1), (17.25, -1)):
                for ya, yb, za, zb in ((1.4, -21, z, z + 4.4), (-21, YT - 1.2, z + 4.4, z)):
                    vira(p, "zinco", [(X0 - 1, ya, za), (X1 + 1, ya, za), (X1 + 1, yb, zb), (X0 - 1, yb, zb)], (0, 0, s))
        with p.cor("#4F7480"):
            for x, s in ((X0 - .28, -1), (X1 + .28, 1)):
                vira(p, "parede", [(x, YT, 17), (x, 0, 17), (x, 0, 17.3), (x, -21, 21.6), (x, YT, 17.3)], (s, 0, 0))
    p.solido(X0, X1, YT, 0, 17, 20, tipo="leve")
    # tapa-fossa e escritório
    with p.cor("#6E7572"):
        p.chao("chapa_xadrez", -21, -9, -36, -6, ZA + .05)
    parede2(p, "y", 16, YT, -28, 0, 9.4, [(-34, -29.4, 0, 8.4)], -1, "#C9BEA2", None, "#D9D6CB")
    parede2(p, "x", -28, 16, X1, 0, 9.4, [(20, 29, 3.4, 7.8)], 1, "#C9BEA2", None, "#D9D6CB")
    with p.cor("#8A6A48"):
        p.chao("madeira_velha", 16, X1, YT, -28, 9.5)
        p.chao("madeira_velha", 16, X1, YT, -28, 9.3, baixo=True)
    with p.como("Vidro"):
        vira(p, VID, [(20, -28, 3.4), (29, -28, 3.4), (29, -28, 7.8), (20, -28, 7.8)], Y)
        vira(p, VID, [(X0, -30, 5), (X0, -24.2, 5), (X0, -24.2, 10), (X0, -30, 10)], -X)
    for x, y in ((-15, -14), (-15, -31), (8, -20)):
        lampada(p, x, y, 15.0, 5)
    lampada(p, 24, -35, 9.3, 3)
    for n, x, y, z, g in (("Elevador", -4, -22, ZA, 0), ("Bancada", 6, -39.6, ZA, 0), ("EstantePecas", -28, -39.8, ZA, 0), ("EstantePecas", -18, -39.8, ZA, 0), ("Pneus", 27, -8, ZA, 90), ("Compressor", 26, -17, ZA, 0),
                          ("TamborA", -29.6, -4, ZA, 0), ("TamborB", -27, -5.2, ZA, 0), ("Extintor", 14.6, -.3, ZA, 180), ("Radio", 24, -39, ZA, 0), ("Lixeira", -29, -12, ZA, 0), ("Uso", 0, 8, 0, 0), ("Gente", 9, -7, ZA, 20)):
        p.ponto(n, x, y, z, g)


# ------------------------------------------------------------------------------------------------ abrigo
def tunel(p, nome="abrigo", saida=False):
    """Túnel no morro com portão de aço. Peça de rua: entra em y = 0 e corre para +y; o portão fica em y = 60. nome = placa do portal;
    saida = o fundo é outro portal, aberto para a estrada seguinte (y = 236); sem ela, o fundo é a segunda comporta em obras."""
    YP, YF, W, HT = 60.0, 236.0, 27.0, 24.0
    p.chao("asfalto", -28, 28, 0, YP, ZA)
    for s in (-1, 1):
        a, b = sorted((s * 28, s * 40))
        with p.cor("#BDB6A6"):
            bx(p, "cimento", a, b, 0, YP, 0, .5, "z-")
        p.solido(a, b, 0, YP, -1.5, .5, tipo="chao")
    with p.cor(AMAR):
        for u in (-.75, .35):
            p.chao("pintura", u, u + .4, 0, YP, ZF)
        for k in range(9):
            for s in (-1, 1):
                vira(p, "pintura", [(s * 26, 40 + 2 * k, ZF), (s * 26, 41 + 2 * k, ZF), (0, 36.5 + 2 * k, ZF), (0, 35.5 + 2 * k, ZF)], Z) if k % 2 == 0 else None
    # morro
    r = random.Random(5)
    f = lambda x, y: 58 * math.exp(-((x) / 92) ** 4) * min(1, max(0, (y - YP + 4) / 34)) ** .8 * (1 + .10 * math.sin(x * .07) + .07 * math.sin(y * .05 + x * .03)) + 1.5 * math.sin(x * .13 + y * .09)
    xs = [-190, -160, -130, -105, -85, -66, -50, -38, -28, -14, 0, 14, 28, 38, 50, 66, 85, 105, 130, 160, 190]
    ys = [YP - 12, YP - 2, YP + 3, YP + 12, YP + 24, YP + 44, YP + 80, YP + 130, YF + 20]
    if saida:
        f0 = f
        f = lambda x, y: (f0(x, y) - 1.5 * math.sin(x * .13 + y * .09)) * min(1, max(0, (YF + 4 - y) / 34)) ** .8 + 1.5 * math.sin(x * .13 + y * .09)
        ys = ys[:7] + [YF - 60, YF - 34, YF - 14, YF - 3, YF + 2, YF + 12]
    G = []
    for y in ys:
        l = []
        for x in xs:
            z = max(-.3, f(x, y))
            if abs(x) <= 50 and y <= YP + 3:
                z = -.3 if abs(x) < 28.1 or y < YP else HT + 12
            if saida and abs(x) <= 50 and y >= YF - 3:
                z = -.3 if abs(x) < 28.1 or y > YF else HT + 12
            if abs(x) <= 38 and y > YP and not (saida and y > YF - 3.5):
                z = max(z, HT + 11)
            l.append((x, y, z))
        G.append(l)
    G = np.array(G)
    for m, sel in (("capim", lambda j: True),):
        ax, bx_ = 0, len(xs)
        for i in range(len(ys) - 1):
            for j in range(len(xs) - 1):
                if (ys[i] < YP + 3 or saida and ys[i + 1] > YF - 3) and abs(xs[j] + xs[j + 1]) / 2 < 50:
                    continue
                Q = [G[i, j], G[i, j + 1], G[i + 1, j + 1], G[i + 1, j]]
                st = 16.0
                p.poly(m, Q, uv=np.array([(q[0] / st, (q[1] + q[2]) / st) for q in Q]))
    # portal de concreto
    with p.cor("#E2DED2"):
        p.placa("concreto", -54, 54, 0, 40, YP, [(-W, W, 0, HT)])
        p.solido(-54, -W, YP, YP + 3, 0, 40)
        p.solido(W, 54, YP, YP + 3, 0, 40)
        p.solido(-W, W, YP, YP + 3, HT, 40)
    with p.cor("#E2DED2"):   # face do portal virada para quem chega (-y)
        with p.em(mov(0, YP, 0), rot(Z, 180)):
            p.placa("concreto", -54, 54, 0, 40, .4, [(-W, W, 0, HT)])
            for a, b, c, d in ((-W - 2.4, -W, 0, HT + 2.4), (W, W + 2.4, 0, HT + 2.4), (-W, W, HT, HT + 2.4)):
                bx(p, "concreto", a, b, .4, 2.2, c, d, "y-" if c else "y- z-", .12)    # a verga se vê por baixo ao passar
            for s in (-1, 1):                                                          # espessura da parede no vão
                vira(p, "concreto", [(s * W, 0, 0), (s * W, .4, 0), (s * W, .4, HT), (s * W, 0, HT)], (-s, 0, 0))
            vira(p, "concreto", [(-W, 0, HT), (W, 0, HT), (W, .4, HT), (-W, .4, HT)], -Z)
            bx(p, "concreto", -55, 55, -.4, 2.4, 40, 41.4, "", .12)
            for x in (-52, -42, 42, 52):
                vira(p, "concreto", [(x - 1.2, .4, 0), (x + 1.2, .4, 0), (x + 1.2, .4, 39), (x - 1.2, .4, 39)], Y)
                bx(p, "concreto", x - 1.2, x + 1.2, .4, 1.8, 0, 39, "y- z-", .10)
    with p.em(mov(0, YP, 0), rot(Z, 180)):
        with p.como("Placa"):
            placa_f(p, nome, 0, 1.2, 32.4, 48, esp=.5)
            for s in (-1, 1):
                a, b = sorted((s * (W + .2), s * (W + 2.2)))
                for k in range(3):
                    with p.em(mov((a + b) / 2, 2.24, 4 + 8 * k), rot(Y, 90)):
                        fita2(p, 8.0, 2.0)
        for x in (-34, 34):
            with p.cor("#33383A"):
                bx(p, "metal_pintado", x - 1, x + 1, .4, 1.4, 25.4, 27.4, "y-", .08)
            with p.como("LuzAlerta"), p.cor("#FF8A2A"):
                p.torno("luz", [(.7, 0), (.66, .5), (.3, .85), (0, .9)], (x, 1.4, 26.4), Y, 12)
            p.ponto("Alerta", x, 3.4, 26.4)
    # túnel
    n = 6
    L0, L1 = YP + 3, YF
    with p.cor("#8F8B82"):
        p.chao("cimento", -W, W, YP, YF, ZA + .02)
    with p.cor(AMAR):
        for x in (-W + 6, W - 6):
            p.chao("pintura", x - .2, x + .2, YP + 4, YF - 8, ZF + .01)
        for k in range(5):
            y = 84 + 26 * k
            vira(p, "pintura", [(-2.2, y, ZF + .01), (2.2, y, ZF + .01), (0, y + 8, ZF + .01)], Z)
    for s in (-1, 1):
        with p.cor("#C9C5B8"):
            vira(p, "parede", [(s * W, YP, 5), (s * W, YF, 5), (s * W, YF, 17), (s * W, YP, 17)], (-s, 0, 0))
            vira(p, "concreto", [(s * W, YP, 17), (s * W, YF, 17), (s * (W - 8), YF, HT), (s * (W - 8), YP, HT)], (-s, 0, -1))
        with p.cor("#1F5F66"):
            vira(p, "parede", [(s * W, YP, 0), (s * W, YF, 0), (s * W, YF, 5), (s * W, YP, 5)], (-s, 0, 0))
        p.solido(*sorted((s * W, s * (W + 1.5))), YP, YF, 0, HT)
        for k in range(n + 1):
            y = L0 + 3 + (L1 - L0 - 6) * k / n
            with p.cor("#CFCABD"):
                bx(p, "concreto", *sorted((s * (W - 1.0), s * W)), y - .9, y + .9, 0, 17, "z-")
        with p.cor("#33383A"):
            for z in (14.4, 15.2):
                p.tubo("metal_pintado", [(s * (W - .5), YP + 3, z), (s * (W - .5), YF, z)], .22, 5, False)
    with p.cor("#D9D5C8"):
        vira(p, "concreto", [(-W + 8, YP, HT), (W - 8, YP, HT), (W - 8, YF, HT), (-W + 8, YF, HT)], -Z)
        for k in range(n + 1):
            y = L0 + 3 + (L1 - L0 - 6) * k / n
            bx(p, "concreto", -W + 7, W - 7, y - .9, y + .9, HT - 1.0, HT, "z+")
    p.solido(-W, W, YP, YF, HT, HT + 2)
    if not saida:
        p.solido(-W, W, YF, YF + 2, 0, HT)
    for k in range(n):
        y = L0 + 3 + (L1 - L0 - 6) * (k + .5) / n
        for s in (-1, 1):
            lampada(p, s * 12, y, HT, 7, "y", tom="#FFE2B0")
    if saida:
        boca_de_saida(p, YF, W, HT, nome)
    else:
        fundo_de_tunel(p, YF, W, HT)
    for n_, x, y, z, g in (("Portao", 0, YP + 2, 0, 0), ("Parada", 0, 150, 0, 0), ("Gente", -20, 128, 0, 90), ("Gente", -21, 152, 0, 90), ("Gente", 20, 140, 0, -90), ("Gente", 21, 172, 0, -90), ("Chegada", 14, 160, 0, 0),
                           ("Maca", 21, 184, 0, 90), ("Caixas", -21, 184, 0, 90), ("Caixas", -21, 192, 0, 90), ("Mesa", 19, 200, 0, 0), ("Gerador", -20, 206, 0, 90), ("Banco", -23.4, 140, 0, -90), ("Banco", 23.4, 156, 0, 90),
                           ("Medicao", 0, YP + 24, 0, 0)):
        p.ponto(n_, x, y, z, g)


def boca_de_saida(p, YF, W, HT, nome):
    """Portal do outro lado do túnel: a mesma testa de concreto virada para +y, com a rua de terra já começando."""
    with p.cor("#E2DED2"):
        with p.em(mov(0, YF, 0), rot(Z, 180)):
            p.placa("concreto", -54, 54, 0, 40, 0, [(-W, W, 0, HT)])
        with p.em(mov(0, YF, 0)):
            p.placa("concreto", -54, 54, 0, 40, .4, [(-W, W, 0, HT)])
            for a, b, c, d in ((-W - 2.4, -W, 0, HT + 2.4), (W, W + 2.4, 0, HT + 2.4), (-W, W, HT, HT + 2.4)):
                bx(p, "concreto", a, b, .4, 2.2, c, d, "y-" if c else "y- z-", .12)
            for s in (-1, 1):
                vira(p, "concreto", [(s * W, 0, 0), (s * W, .4, 0), (s * W, .4, HT), (s * W, 0, HT)], (-s, 0, 0))
            vira(p, "concreto", [(-W, 0, HT), (W, 0, HT), (W, .4, HT), (-W, .4, HT)], -Z)
            bx(p, "concreto", -55, 55, -.4, 2.4, 40, 41.4, "", .12)
            for x in (-52, -42, 42, 52):
                bx(p, "concreto", x - 1.2, x + 1.2, .4, 1.8, 0, 39, "y- z-", .10)
            p.solido(-54, -W, -3, 0, 0, 40)
            p.solido(W, 54, -3, 0, 0, 40)
            p.solido(-W, W, -3, 0, HT, 40)
    with p.em(mov(0, YF, 0)):
        with p.como("Placa"):
            placa_f(p, nome, 0, 1.2, 32.4, 48, esp=.5)
        for x in (-34, 34):
            with p.cor("#33383A"):
                bx(p, "metal_pintado", x - 1, x + 1, .4, 1.4, 25.4, 27.4, "y-", .08)
            with p.como("LuzAlerta"), p.cor("#FF8A2A"):
                p.torno("luz", [(.7, 0), (.66, .5), (.3, .85), (0, .9)], (x, 1.4, 26.4), Y, 12)
            p.ponto("Alerta", x, 3.4, 26.4)


def fundo_de_tunel(p, YF, W, HT):
    """Segunda comporta em obras: o túnel acaba aqui."""
    with p.em(mov(0, YF, 0), rot(Z, 180)):
        with p.cor("#CFCABD"):
            p.placa("concreto", -W, W, 0, HT, 0)
        with p.cor("#7E8A8C"):
            for s in (-1, 1):
                a, b = sorted((s * .15, s * 15))
                bx(p, "metal_pintado", a, b, 0, .8, .2, 18, "y-", .08)
                for z in (1.2, 6.4, 11.6, 16.6):
                    bx(p, "metal_pintado", a + .4, b - .4, .8, 1.3, z, z + .8, "y-", .05)
        with p.como("Placa"):
            placa_f(p, "via_abrigo", 0, 1.5, 12.0, 17, esp=.2)
            for x in (-8, 8):
                fita(p, "faixa_zebra", x - 6, x + 6, 1.35, 3.4, 1.5)


@peca("abrigo")
def abrigo(p):
    """Abrigo provisório do km 10: fim da viagem curta."""
    tunel(p)


@peca("tunel10")
def tunel10(p):
    """O mesmo túnel na viagem longa: passagem com portão, bancada e lugar para descansar. Não termina: a estrada segue no vale."""
    tunel(p, "passagem", saida=True)
    p.ponto("Bancada", 24.2, 118, 0, 90)
    p.ponto("Pneus", -23.5, 112, 0, -90)


@peca("refugio")
def refugio(p):
    """Refúgio provisório: fim da viagem longa enquanto as regiões seguintes não existem."""
    tunel(p, "refugio")


def fita(p, nome, x0, x1, y, z, alt):
    sinal(p, nome, (x1, y, z), (x0, y, z), (x0, y, z + alt), (x1, y, z + alt))


def fita2(p, w, h):
    sinal(p, "faixa_zebra", (w / 2, 0, -h / 2), (-w / 2, 0, -h / 2), (-w / 2, 0, h / 2), (w / 2, 0, h / 2))


@peca("abrigo_porta")
def abrigo_porta(p):
    """Folha do portão do abrigo, 27,4 x 24: corre para +x. Vale para os dois lados (girada 180)."""
    for s in (-1, 1):
        with p.em(rot(Z, 0 if s > 0 else 180), mov(0 if s > 0 else -27.4, 0, 0)):
            with p.cor("#7E8A8C"):
                p.placa("metal_pintado", 0, 27.4, 0, 24, .8)
                for z in (1, 8, 15.4, 22):
                    bx(p, "metal_pintado", .5, 26.9, .8, 1.4, z, z + 1.0, "y-", .06)
                for x in (.5, 9, 18, 25.9):
                    bx(p, "metal_pintado", x, x + 1, .8, 1.3, 1, 23, "y- z- z+")
            fita(p, "faixa_zebra", .6, 14, 1.45, 4.4, 1.7)
            fita(p, "faixa_zebra", 13.6, 26.8, 1.45, 4.4, 1.7)
    with p.cor("#33383A"):
        bx(p, "metal_pintado", -.4, 0, -1, 1, 0, 24, "z-")
        for x in (4, 23):
            p.torno("ferro", [(0, -.3), (.8, -.3), (.8, .3), (0, .3)], (x, 0, .4), Y, 12)
    p.solido(-.4, 27.4, -1, 1, 0, 24)


@peca("alavanca_portao")
def alavanca_portao(p):
    """Comando do portão do abrigo: pedestal amarelo zebrado, alavanca com punho vermelho (parte Alavanca, eixo no ponto Eixo) e luz de aviso no poste."""
    with p.cor("#8F918C"):
        bx(p, "concreto", -2.0, 2.0, -1.4, 1.4, 0, .7, "z-", .08)
    with p.cor("#E0A92C"):
        bx(p, "metal_pintado", -1.25, 1.25, -.85, .85, .7, 4.1, "", .1)
        bx(p, "metal_pintado", -1.4, 1.4, -.95, .95, 4.1, 5.2, "", .12)
    for z in (.95, 3.05):
        fita(p, "faixa_zebra", -1.2, 1.2, .87, z, .62)
    with p.cor("#2B3032"):  # rasgo onde a alavanca corre, com dentes
        bx(p, "ferro", -.32, .32, .93, 1.05, 4.2, 5.12, "", .02)
        for x in (-.95, .95):
            p.torno("ferro", [(.13, 0), (.13, .1), (0, .12)], (x, .95, 4.4), Y, 6)
            p.torno("ferro", [(.13, 0), (.13, .1), (0, .12)], (x, .95, 4.95), Y, 6)
    # botão e lâmpadas do comando
    with p.cor("#3FBF63"):
        p.torno("luz", [(.16, 0), (.15, .1), (0, .14)], (.78, .97, 4.68), Y, 10)
    with p.cor("#D8433A"):
        p.torno("plastico_bege", [(.17, 0), (.16, .12), (0, .15)], (-.72, .97, 4.68), Y, 10)
    # poste com giroflex
    with p.cor("#E0A92C"):
        p.torno("metal_pintado", [(.2, 5.2), (.2, 10.2), (.42, 10.3), (.42, 10.6), (0, 10.6)], (0, -.5, 0), Z, 10)
    placa_f(p, "faixa_zebra", 0, -.2, 8.2, 3.4, .43, borda="#2B3032")
    cano(p, PRETO, [(0, -.85, 1.4), (0, -1.6, 1.2), (.4, -1.9, .3), (1.2, -2.4, .15)], .12, 6, .4, 3)
    with p.como("Giro"):
        with p.cor("#F29A2E"):
            p.torno("luz", [(.36, 10.6), (.38, 11.2), (.26, 11.5), (0, 11.56)], (0, -.5, 0), Z, 10)
    with p.como("Alavanca"):
        with p.cor("#5A5F62"):
            p.tubo("ferro", [(0, 1.0, 4.35), (0, 2.1, 6.1)], .13, 7)
            p.torno("ferro", [(.26, -.3), (.3, 0), (.26, .3), (0, .32)], (0, 1.0, 4.35), X, 9)
        with p.cor("#C8372B"):
            p.torno("plastico_bege", [(.0, -.7), (.2, -.66), (.24, 0), (.2, .66), (0, .7)], (0, 2.1, 6.1), X, 9)
    p.ponto("Eixo", 0, 1.0, 4.35)
    p.ponto("Luz", 0, -.5, 11.1)
    p.ponto("Uso", 0, 2.6, 0)
    p.solido(-2, 2, -1.4, 1.4, 0, 5.4)
