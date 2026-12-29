"""lb_onibus_dentro.py — o ônibus por dentro: paredes, piso, bancos, cabine, catraca, painel e os cantos de trabalho (cozinha, bancada,
enfermaria, estoque). Mesma origem do casco; os pontos (assentos, postos, cargas, luzes) vão junto. Story: LASTBUS-ONIBUS"""
from kit_base import *
from kit_util import *
from lb_onibus import AMARELO, CORRIMAO, CREME, INOX, PAREDE, PETROLEO, PRETO, TETO_IN, VID, interval, plano_frente, quadro_ret
from lb_onibus_medidas import *

XI = 6.12                                    # parede por dentro
SEC_IN = [(PISO, XI), (6.32, XI), (6.45, 6.10), (10.55, 5.86), (10.72, 5.80), (11.10, 5.55), (11.42, 4.95), (11.62, 4.0), (11.78, 0)]
POCO1, POCO2 = PORTA1, PORTA2                # poços das portas
XP = 3.72
BANCOS_E = [9.7, 6.2, 2.7, -.8]              # fileiras duplas do lado esquerdo (centro do assento)
BANCOS_D = [8.6, 5.2, 1.8]                   # bancos simples do lado direito
DUPLA_X = (-5.02, -2.86)
PLAST = "plastico_bege"


def xin(z):
    return float(np.interp(z, [a for a, _ in SEC_IN], [b for _, b in SEC_IN]))


def tinta(p, tom):
    return p.cor(tom)


@peca("onibus_dentro")
def dentro(p):
    """Forro, paredes, piso, degraus, corrimãos, luminárias e dutos."""
    for s, jan, por in ((1, JAN_D, [PORTA1, PORTA2]), (-1, JAN_E, [])):
        P3 = lambda y, z: (s * xin(z), y, z)
        F = lambda L, mat="pintura", ref=None: vira(p, mat, [P3(*q) for q in L], ref or (-s, 0, 0))
        ys = [-22.0, 21.9] + [v for q in por for v in q]
        with p.cor(PAREDE):
            for a, b in interval(ys, por):
                for u, v in zip(np.linspace(a, b, max(2, int((b - a) / 6) + 1))[:-1], np.linspace(a, b, max(2, int((b - a) / 6) + 1))[1:]):
                    F([(u, PISO), (v, PISO), (v, 6.32), (u, 6.32)])
            for a, b in interval(ys + [v for q in jan for v in q], jan + por):
                F([(a, 6.45), (b, 6.45), (b, 10.55), (a, 10.55)])
        with p.cor("#B4B6B0"):
            for a, b in interval(ys, por):  # peitoril de alumínio
                p.perfil(INOX, [(s * XI, b if s < 0 else a, 6.32), (s * XI, a if s < 0 else b, 6.32)], [(0, 0), (.02, .10), (.10, .12), (.14, .0)], (-s, 0, 0))
        with p.cor(TETO_IN):
            for a, b in zip([-22, -11, 0, 11], [-11, 0, 11, 21.9]):
                for (z0, x0), (z1, x1) in zip(SEC_IN[4:-1], SEC_IN[5:]):
                    vira(p, "pintura", [(s * x0, a, z0), (s * x0, b, z0), (s * x1, b, z1), (s * x1, a, z1)], (-s, 0, -.8))
                vira(p, "pintura", [P3(a, 10.55), P3(b, 10.55), P3(b, 10.72), P3(a, 10.72)], (-s, 0, 0))
        # vão das janelas por dentro
        for a, b in jan:
            for (ya, za, yb, zb, n) in ((a, 6.45, b, 6.45, (0, 0, 1)), (a, 10.55, b, 10.55, (0, 0, -1)), (a, 6.45, a, 10.55, (0, 1, 0)), (b, 6.45, b, 10.55, (0, -1, 0))):
                with p.cor("#8B8E89"):
                    vira(p, INOX, [(s * xin(za), ya, za), (s * xin(zb), yb, zb), (s * (lx(zb) - .16), yb, zb), (s * (lx(za) - .16), ya, za)], n)
        # luminárias: régua fluorescente de cada lado do forro
        for k, y in enumerate((15.6, 8.4, 1.2, -6.0, -13.2, -19.4)):
            with p.cor("#C9CAC2"):
                p.caixa("pintura", *sorted((s * 3.15, s * 4.0)), y - 1.75, y + 1.75, 11.40, 11.66, .04, "z+")
            with p.como("LuzTeto"), p.cor("#FFF1D6"):
                p.caixa("luz", *sorted((s * 3.27, s * 3.88)), y - 1.6, y + 1.6, 11.33, 11.41, .03, "z+")
            if s > 0:
                p.ponto(f"Luz{k + 1}", 0, y, 10.9)
    # frente por dentro: painel sob o para-brisa, colunas e testeira (a chapa de fora só aparece por fora)
    PL = [(x * .965, y - .16) for x, y in plano_frente()]
    rec = lambda z: -.10 * max(0, z - 6.0)
    with p.cor(PAREDE):
        for q0, q1 in zip(PL[:-1], PL[1:]):
            xm = abs(q0[0] + q1[0]) / 2
            for z0, z1 in ((PISO, 5.9), (5.9, 10.9), (10.9, 11.3)):
                if z0 == 5.9 and xm < 5.75:
                    continue
                k = lambda q, z: (q[0] * lx(z) / 6.5, q[1] + rec(z), z)
                vira(p, "pintura", [k(q0, z0), k(q1, z0), k(q1, z1), k(q0, z1)], (-(q0[0] + q1[0]), -6, 0))
        for s in (-1, 1):
            vira(p, "pintura", [(s * 6.12, 21.8, PISO), (s * 6.28, 22.12, PISO), (s * 6.0, 22.0, 11.2), (s * 5.80, 21.8, 11.2)], (-s, 0, 0))
    with p.cor("#B9B7AE"):
        p.chao(PRETO, -6.3, 6.3, 21.9, 22.9, PISO)
    # fundos do forro: frente e traseira
    with p.cor(PAREDE):
        vira(p, "pintura", [(-6.1, -21.95, PISO), (6.1, -21.95, PISO), (6.1, -21.95, 7.0), (-6.1, -21.95, 7.0)], Y)
        for s in (-1, 1):
            vira(p, "pintura", [(s * 4.5, -21.95, 7.0), (s * 6.1, -21.95, 7.0), (s * 5.8, -21.95, 10.6), (s * 4.5, -21.95, 10.6)], Y)
        vira(p, "pintura", [(-5.86, -21.95, 10.4), (5.86, -21.95, 10.4), (5.0, -21.95, 11.45), (0, -21.95, 11.78), (-5.0, -21.95, 11.45)], Y)
    with p.cor("#54585A"):
        vira(p, "pintura", [(-5.7, 21.95, 10.7), (5.7, 21.95, 10.7), (4.9, 21.9, 11.45), (0, 21.9, 11.78), (-4.9, 21.9, 11.45)], -Y)
    # piso: corredor de chapa xadrez, laterais de borracha, poços das portas com degraus
    with p.cor("#9EA29E"):
        for x0, x1, y0, y1 in ((-1.72, XP, -19.2, 21.0), (XP, XI, -.6, 3.0)):
            p.chao("chapa_xadrez", x0, x1, y0, y1, PISO)
    with p.cor("#B9B7AE"):
        for x0, x1, y0, y1 in ((-XI, -1.72, -19.2, 21.0), (XP, XI, 3.0, 16.2), (XP, XI, 20.6, 21.9), (-XI, XP, 21.0, 21.9), (XP, XI, -19.2, -6.4)):
            p.chao(PRETO, x0, x1, y0, y1, PISO)
    for y0, y1 in (POCO1, POCO2):
        with p.cor("#8F938F"):
            p.caixa("chapa_xadrez", XP + 1.35, 6.42, y0, y1, 1.35, 2.25, .03, "y- y+ z-")
            p.caixa("chapa_xadrez", XP, XP + 1.40, y0, y1, 1.35, 3.10, .03, "y- y+ z-")
            for y in (y0, y1):
                vira(p, "pintura", [(XP, y, 1.3), (6.42, y, 1.3), (6.42, y, PISO + (2.4 if y == y1 and y0 < 0 else 2.4)), (XP, y, PISO)] if False else [(XP, y, 1.3), (6.42, y, 1.3), (6.42, y, PISO), (XP, y, PISO)], (0, 1 if y == y0 else -1, 0))
        with p.cor(CORRIMAO):  # beirada amarela dos degraus
            for x, z in ((XP + 1.38, 3.10), (6.40, 2.25), (XP, PISO)):
                p.caixa("pintura", x - .10, x + .03, y0 + .02, y1 - .02, z - .10, z + .025, .015)
    # caixas de roda sob os bancos
    with p.cor("#7C807C"):
        for c in (EIXO_F, EIXO_T):
            for s in (-1, 1):
                p.caixa("chapa_xadrez", *sorted((s * 3.98, s * XI)), c - 2.32, c + 2.32, PISO, 4.22, .05, "z-")
    # praticável do fundo (motor) com degrau
    with p.cor("#9EA29E"):
        p.caixa("chapa_xadrez", -XI, XI, -21.95, -19.2, PISO, 4.95, .04, "z- y-")
    # alçapão do motor no piso
    with p.cor("#6F736F"):
        p.caixa("chapa_xadrez", -1.55, 1.65, -18.7, -16.4, PISO, PISO + .07, .03, "z-")
        for x in (-1.2, 1.3):
            p.tubo(INOX, [(x, -17.8, PISO + .06), (x, -17.7, PISO + .16), (x, -17.3, PISO + .16), (x, -17.2, PISO + .06)], .04, 5)
    p.ponto("MotorDentro", 0, -15.6, PISO, 180)
    # corrimãos do teto com alças, e balaústres
    with p.cor(CORRIMAO):
        for x, y0, y1 in ((-1.78, 12.0, -18.4), (3.70, 12.0, -18.4)):
            p.tubo("pintura", [(x, y0, 10.62), (x, y1, 10.62)], .085, 8)
            for y in np.arange(y0, y1, -3.8):
                p.tubo("pintura", [(x, y, 10.62), (x, y, 11.62)], .055, 6, False)
        for x, y in ((-1.78, 11.5), (-1.78, 4.5), (-1.78, -2.6), (3.70, 10.4), (3.70, 3.6), (3.70, -.35), (3.70, -6.65), (3.70, 16.0), (-1.78, -9.1), (3.70, -14.6)):
            p.tubo("pintura", [(x, y, PISO), (x, y, 10.62)], .085, 8, False)
            p.torno("pintura", [(.20, 0), (.20, .05), (.10, .09)], (x, y, PISO), Z, 9)
        for y0, y1 in ((-.55, -.55), (-6.45, -6.45), (16.15, 16.15)):  # corrimão de embarque
            cano(p, "pintura", [(XP, y0, 7.1), (6.0, y0, 7.1), (6.0, y0, 5.0)], .075, 7, .5)
    for x in (-1.78, 3.70):
        for y in np.arange(10.6, -18, -1.9):
            p.tubo(PRETO, [(x, y, 10.70), (x, y, 10.05)], .04, 4, False)
            with p.cor("#8F6A22"):  # pega em triângulo, como nos ônibus de linha
                p.tubo("pintura", [(x + a, y, 10.06 + b) for a, b in ((0, 0), (-.24, -.40), (.24, -.40))], .042, 5, False, True)
    # cordão da campainha e cortina atrás do motorista
    for s in (-1, 1):
        with p.cor("#B03A2A"):
            p.tubo(PRETO, [(s * 5.72, y, 10.42 - .06 * (k % 2)) for k, y in enumerate(np.arange(12, -18.5, -1.9))], .025, 4, False)
    # divisória atrás do motorista
    with p.cor(PAREDE):
        p.caixa("pintura", -XI, -1.80, 15.92, 16.10, PISO, 6.9, .04)
    with p.como("Vidro"):
        vira(p, VID, [(-5.95, 16.0, 6.95), (-1.9, 16.0, 6.95), (-1.9, 16.0, 10.3), (-5.75, 16.0, 10.3)], Y)
    with p.cor(CORRIMAO):
        p.tubo("pintura", [(-1.80, 16.0, PISO), (-1.80, 16.0, 11.7)], .085, 8, False)
        p.tubo("pintura", [(-1.80, 16.0, 6.95), (-6.0, 16.0, 6.95)], .06, 6, False)
        p.tubo("pintura", [(-1.80, 16.0, 10.35), (-5.8, 16.0, 10.35)], .06, 6, False)
    # placa de LED da catraca, pendurada (o texto é do jogo)
    p.caixa(PRETO, -2.1, 2.9, 13.12, 13.48, 9.55, 10.65, .06)
    for x in (-1.6, 2.4):
        p.tubo(INOX, [(x, 13.3, 10.6), (x, 13.3, 11.75)], .05, 5, False)
    p.ponto("PainelCatracaF", .4, 13.51, 10.1)
    p.ponto("PainelCatracaT", .4, 13.09, 10.1, 180)


# ------------------------------------------------------------------------------------------------ bancos
def banco_bus(p, x, y, z=PISO, giro=0, larg=2.02):
    """Banco de fibra com almofada azul e pega amarela no encosto (~330 triângulos: são quinze no salão)."""
    with p.em(mov(x, y, z), rot(Z, giro)):
        for s in (-1, 1):
            p.tubo(INOX, [(s * .78, .62, 0), (s * .78, .50, .95), (s * .78, -.75, .95), (s * .78, -.95, 0)], .065, 4, False)
        with p.cor("#5C7A86"):
            p.caixa(PLAST, -larg / 2, larg / 2, -.98, .98, .94, 1.20, .09)
            with p.em(mov(0, -.92, 1.1), rot(X, 9)):
                p.caixa(PLAST, -larg / 2, larg / 2, -.16, .08, 0, 3.35, .10, "z-")
        p.macia("estofado", -larg / 2 + .12, larg / 2 - .12, -.72, .90, 1.16, 1.50, .13, .05, 1, "z-", leve=True)
        with p.em(mov(0, -.80, 1.42), rot(X, 9)):
            p.macia("estofado", -larg / 2 + .14, larg / 2 - .14, -.02, .20, .05, 2.75, .10, .04, 1, "y-", leve=True)
        with p.cor(CORRIMAO):
            with p.em(mov(0, -1.0, 1.1), rot(X, 9)):
                p.tubo("pintura", [(-.72, 0, 3.2), (-.66, 0, 3.62), (.66, 0, 3.62), (.72, 0, 3.2)], .065, 5, False)


@peca("onibus_bancos")
def bancos(p):
    """Doze lugares de jogador (com o motorista) e o banco do fundo para sobreviventes."""
    n = 0
    for y in BANCOS_E:
        for x in DUPLA_X:
            n += 1
            banco_bus(p, x, y)
            p.ponto(f"Assento{n}", x, y, PISO + 1.5)
    for y in BANCOS_D:
        n += 1
        banco_bus(p, 4.98, y)
        p.ponto(f"Assento{n}", 4.98, y, PISO + 1.5)
    for k, x in enumerate((-4.9, -2.45, 0, 2.45, 4.9)):
        with p.em(mov(x, -20.3, 4.95 - .55)):
            with p.cor("#5C7A86"):
                p.caixa(PLAST, -1.16, 1.16, -1.05, .95, .56, 1.22, .08, "z-")
            p.macia("estofado", -1.06, 1.06, -.75, .88, 1.18, 1.52, .13, .05, 1, "z-", leve=True)
            with p.em(mov(0, -.86, 1.42), rot(X, 8)):
                p.macia("estofado", -1.06, 1.06, -.14, .20, .05, 2.70, .11, .04, 1, "z-", leve=True)
        p.ponto(f"Fundo{k + 1}", x, -20.2, 5.92)


TURMA_X, TURMA_Y = 4.45, (-15.85, -13.35, -10.85, -8.35)   # bancos laterais do ônibus do terminal (entre os balaústres e a porta do meio)


@peca("onibus_bancos_sala")
def bancos_sala(p):
    """Só no terminal, onde o fundo ainda está vazio: bancos de frente para o corredor, em volta do banco de trás. É onde a turma da sala se junta."""
    for y in TURMA_Y:
        for s in (-1, 1):
            banco_bus(p, s * TURMA_X, y, giro=90 * s, larg=2.3)


# ------------------------------------------------------------------------------------------------ cabine
@peca("onibus_cabine")
def cabine(p):
    """Painel, poltrona do motorista, câmbio, coluna de direção, mesa do cobrador (navegador), catraca e console do tempo."""
    PF = [(21.95, 3.95), (21.35, 4.0), (21.10, 5.55), (20.62, 6.30), (20.72, 6.72), (21.35, 6.92), (22.7, 6.50)]
    xa, xb = -6.05, 3.30
    with p.cor("#6D726B"):
        for (y0, z0), (y1, z1) in zip(PF[:-1], PF[1:]):
            vira(p, PLAST, [(xa, y0, z0), (xb, y0, z0), (xb, y1, z1), (xa, y1, z1)], (0, -(z1 - z0), (y1 - y0)) if abs(z1 - z0) < .5 and y1 > y0 else (0, -1, .1))
        p.poly(PLAST, [(xb, y, z) for y, z in PF][::-1]) if False else vira(p, PLAST, [(xb, y, z) for y, z in PF], X)
    # nicho dos relógios
    with p.em(mov(-3.7, 20.78, 6.62), rot(X, -24)):
        with p.cor("#50544F"):
            p.macia(PLAST, -1.75, 1.75, -.10, 1.0, -.05, 1.28, .14, 0, 1, "z- y-")
        p.caixa(PRETO, -1.58, 1.58, -.12, .02, .10, 1.14, .03, "y+")
    c = rot(X, -24)[:3, :3] @ vec(0, -.14, .62) + vec(-3.7, 20.78, 6.62)
    p.ponto("Painel", *c, 180)
    # botões, rádio, chave e freio de mão
    r = p.r
    for k in range(9):
        x = -1.55 + .30 * k
        with p.cor(["#C8C4B8", "#B53A2B", "#C8C4B8", "#D99A2B", "#3E7C54"][k % 5]):
            p.caixa(PLAST, x - .09, x + .09, 20.56, 20.66, 6.40, 6.60, .02)
    p.caixa(PRETO, -1.0, .75, 20.60, 21.0, 5.72, 6.22, .04)
    with p.como("LuzRadio"), p.cor("#7FE0A0"):
        p.caixa("luz", -.80, .10, 20.585, 20.62, 5.86, 6.08, .01, "y+")
    for x in (.32, .58):
        p.torno("cromado", [(.09, 0), (.08, .09), (0, .10)], (x, 20.62, 5.97), -Y, 9)
    p.tubo(PRETO, [(1.2, 20.7, 6.0), (1.25, 20.35, 5.6), (1.1, 20.3, 5.1), (1.3, 20.5, 4.75), (1.55, 20.55, 5.3)], .03, 4, False)  # fio do microfone do rádio
    p.macia(PRETO, 1.38, 1.72, 20.40, 20.62, 5.25, 5.75, .06, 0, 1)
    p.ponto("Radio", -.1, 20.0, 6.0, 0)
    p.torno("cromado", [(.10, 0), (.10, .06), (0, .07)], (-2.0, 20.66, 6.45), -Y, 9)
    p.ponto("Chave", -2.0, 20.5, 6.45, 0)
    with p.cor("#E0B21E"):
        p.torno(PLAST, [(.05, 0), (.05, .28), (.16, .32), (.16, .42), (0, .45)], (-5.55, 20.6, 6.45), -Y, 10)
    # ventilador e enfeite
    with p.em(mov(1.9, 21.3, 6.9)):
        p.torno(PRETO, [(.35, 0), (.32, .08), (.06, .16), (.05, .75)], (0, 0, 0), Z, 10)
        p.tubo(INOX, [(.48 * math.cos(t), 0, 1.15 + .48 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 15)[:-1]], .03, 4, False, True)
        with p.cor("#4E7F8C"):
            for k in range(3):
                t = k * 2 * math.pi / 3
                p.poly(PLAST, [(0, .02, 1.15), (.42 * math.cos(t - .45), .06, 1.15 + .42 * math.sin(t - .45)), (.42 * math.cos(t + .45), -.02, 1.15 + .42 * math.sin(t + .45))])
                p.poly(PLAST, [(0, .02, 1.15), (.42 * math.cos(t + .45), -.02, 1.15 + .42 * math.sin(t + .45)), (.42 * math.cos(t - .45), .06, 1.15 + .42 * math.sin(t - .45))])
    # coluna e câmbio
    p.tubo(PRETO, [(-3.7, 20.9, 4.0), (-3.7, 19.98, 6.55)], .17, 8, False)
    p.ponto("Volante", -3.7, 19.86, 6.86)
    p.tubo(INOX, [(-1.95, 18.95, PISO), (-1.95, 18.7, 5.4), (-2.05, 18.45, 6.35)], .055, 6, False)
    with p.cor("#2E2C2A"):
        p.torno(PRETO, [(.30, 0), (.24, .20), (.09, .62)], (-1.95, 18.95, PISO), Z, 10)
    p.torno("mogno", [(0, -.14), (.13, -.08), (.16, .02), (.11, .13), (0, .17)], (-2.06, 18.43, 6.42), Z, 10)
    for k, x in enumerate((-4.35, -3.75, -3.1)):  # pedais
        with p.em(mov(x, 20.85, 4.05), rot(X, 52)):
            p.caixa(PRETO, -.17, .17, 0, .06, 0, .62, .02)
    # poltrona
    with p.em(mov(-3.7, 17.75, PISO)):
        p.caixa("ferro", -.72, .72, -.65, .65, 0, .16, .03)
        for k in range(4):
            p.torno(PRETO, [(.52, .16 + .2 * k), (.66, .26 + .2 * k), (.52, .36 + .2 * k)], (0, 0, 0), Z, 12)
        with p.cor("#6B4A34"):
            p.macia("couro", -1.10, 1.10, -.95, .98, .92, 1.50, .20, .06, 1, "z-")
            with p.em(mov(0, -.80, 1.40), rot(X, 8)):
                p.macia("couro", -1.05, 1.05, -.26, .22, 0, 3.10, .20, .05, 1)
                p.macia("couro", -.62, .62, -.22, .18, 3.18, 3.95, .16, .03, 1)
        for s in (-1, 1):
            with p.cor("#4A4643"):
                p.macia(PRETO, *sorted((s * 1.12, s * 1.38)), -.75, .55, 1.95, 2.15, .07, 0, 1)
    p.ponto("Motorista", -3.7, 17.75, PISO + 1.5)
    # extintor
    with p.cor("#B02A1E"):
        p.torno("pintura", [(0, 0), (.24, .02), (.26, .10), (.26, 1.15), (.12, 1.38), (.07, 1.45), (0, 1.45)], (3.0, 21.0, PISO), Z, 12)
    p.torno(PRETO, [(.09, 1.45), (.10, 1.60), (.05, 1.66), (0, 1.66)], (3.0, 21.0, PISO), Z, 8)
    # -------------------------------------------------- mesa do cobrador = posto do navegador
    with p.cor("#7E8A86"):
        p.caixa("pintura", -3.05, -1.95, 11.75, 14.75, PISO, 6.72, .05, "z-")
    with p.cor("#B08A5A"):
        p.caixa("mogno", -3.95, -1.80, 11.60, 14.90, 6.72, 6.86, .04)
    with p.cor("#D8CDB2"):
        p.chao("papel_velho", -3.75, -2.0, 11.9, 14.4, 6.875)
    p.ponto("Mapa", -2.9, 13.2, 6.9, -90)
    with p.cor("#B4742A"):  # lápis e caneca
        p.tubo("pintura", [(-2.35, 14.05, 6.93), (-2.95, 14.35, 6.93)], .035, 5)
    with p.cor("#C9C3B2"):
        p.torno("porcelana", [(.0, 0), (.17, .0), (.19, .36), (.16, .36), (.15, .05), (0, .05)], (-2.2, 14.55, 6.86), Z, 12)
    with p.em(mov(-4.75, 13.25, PISO), rot(Z, -90)):
        p.torno("ferro", [(.75, 0), (.72, .06), (.16, .16), (.14, 1.55)], (0, 0, 0), Z, 12)
        with p.cor("#6B4A34"):
            p.macia("couro", -.95, .95, -.85, .85, 1.50, 2.0, .18, .06, 1)
            with p.em(mov(0, -.80, 1.95), rot(X, 6)):
                p.macia("couro", -.90, .90, -.18, .18, .15, 2.35, .16, .04, 1)
    p.ponto("Navegador", -4.75, 13.25, PISO + 2.0, -90)
    # catraca: coluna, grade e o eixo do rotor
    with p.cor("#8D9490"):
        p.torno("pintura", [(.60, 0), (.60, .10), (.42, .18), (.40, 2.35), (.52, 2.45), (.52, 2.85), (.44, 2.95), (0, 3.0)], (-1.42, 13.3, PISO), Z, 14)
    p.ponto("Catraca", -1.42, 13.3, PISO + 3.25)
    with p.cor(CORRIMAO):
        p.tubo("pintura", [(1.75, 13.3, PISO), (1.75, 13.3, 7.0), (6.0, 13.3, 7.0)], .09, 8)
        for z in (4.7, 5.5, 6.3):
            p.tubo("pintura", [(1.75, 13.3, z), (6.0, 13.3, z)], .05, 6, False)
    # -------------------------------------------------- console do tempo (meteorologista)
    with p.cor("#59655F"):
        p.caixa("pintura", 3.75, 6.05, 12.35, 13.15, PISO, 6.55, .05, "z-")
        with p.em(mov(4.9, 12.75, 6.55), rot(X, -18)):
            p.macia("pintura", -1.12, 1.12, -.35, .30, -.05, 1.75, .10, 0, 1, "z-")
            p.caixa(PRETO, -.98, .98, -.39, -.33, .22, 1.62, .03, "y+")
            for k in range(5):
                with p.cor(["#C8C4B8", "#B53A2B", "#D99A2B", "#C8C4B8", "#3E7C54"][k]):
                    p.torno(PLAST, [(.07, 0), (.06, .07), (0, .08)], (-.7 + .35 * k, -.36, .09), -Y, 8)
    q = rot(X, -18)[:3, :3] @ vec(0, -.41, .92) + vec(4.9, 12.75, 6.55)
    p.ponto("Radar", *q, 180)
    p.tubo(PRETO, [(5.7, 12.9, 8.1), (5.8, 13.0, 10.2)], .03, 4, False)
    banco_bus(p, 4.9, 10.95 + .02)
    p.ponto("Meteorologista", 4.9, 10.97, PISO + 1.5)


# ------------------------------------------------------------------------------------------------ cantos de trabalho no fundo
@peca("onibus_cozinha")
def cozinha(p):
    """Copa do lado esquerdo: pia, fogareiro com panela, botijão atrás da cortina e galão de água."""
    y0, y1, x0, x1 = -8.9, -3.4, -6.08, -3.95
    with p.cor("#8C9A92"):
        for y in (y0, -6.1, y1 - .08):
            p.caixa("madeira_pintada", x0, x1, y, y + .08, PISO, 6.70, .02)
        p.caixa("madeira_pintada", x0, x1, y0, y1, PISO, PISO + .12, .02)
    p.caixa("inox", x0, x1 + .10, y0 - .05, y1 + .05, 6.70, 6.86, .03)
    with p.cor("#B4593A"):  # cortininha
        n = 26
        M = [[(x1 + .02 + .07 * math.sin(k * 1.9), y0 + .1 + (y1 - y0 - .2) * k / n, z) for z in (4.1, 5.4, 6.62)] for k in range(n + 1)]
        p.malha("tecido_cortina", M, dupla=.01)
    # pia
    oco(p, "inox", -5.75, -4.35, -8.4, -6.9, 6.3, 6.875, "z+")
    for a, b, c, d in ((-5.85, -5.75, -8.5, -6.8), (-4.35, -4.25, -8.5, -6.8), (-5.75, -4.35, -8.5, -8.4), (-5.75, -4.35, -6.9, -6.8)):
        p.caixa("cromado", a, b, c, d, 6.86, 6.90, .01)
    cano(p, "cromado", [(-5.92, -7.65, 6.86), (-5.92, -7.65, 7.75), (-5.2, -7.65, 7.75), (-5.2, -7.65, 7.45)], .06, 7, .25)
    # fogareiro e panela
    p.caixa("ferro", -5.75, -4.2, -5.9, -4.0, 6.86, 7.06, .04)
    for y in (-5.45, -4.45):
        p.torno("ferro", [(.40, 0), (.42, .05), (.30, .08), (.12, .10), (0, .10)], (-5.0, y, 7.05), Z, 14)
        for k in range(4):
            t = k * math.pi / 2 + .78
            p.tubo("ferro", [(-5.0 + .15 * math.cos(t), y + .15 * math.sin(t), 7.17), (-5.0 + .46 * math.cos(t), y + .46 * math.sin(t), 7.17)], .025, 4)
    with p.cor("#9A9C9A"):
        p.torno("inox", [(0, 0), (.42, 0), (.47, .06), (.47, .62), (.50, .64), (.45, .62), (.44, .10), (0, .08)], (-5.0, -4.45, 7.20), Z, 18)
    p.ponto("Panela", -5.0, -4.45, 7.9)
    with p.cor("#A5522E"):
        p.torno("porcelana", [(0, 0), (.38, 0)], (-5.0, -4.45, 7.66), Z, 14)
    p.tubo(PRETO, [(-4.55, -4.45, 7.62), (-3.75, -4.45, 7.70)], .05, 6)
    # botijão azul
    with p.cor("#3A5F86"):
        p.torno("pintura", [(.55, 0), (.55, .12), (.62, .22), (.66, .45), (.66, 1.15), (.58, 1.42), (.30, 1.58), (0, 1.62)], (-5.2, -5.0, PISO + .1), Z, 16)
    # prateleira com canecas e mantimentos
    with p.cor("#B08A5A"):
        p.caixa("mogno", -5.92, -5.05, -8.8, -3.5, 8.95, 9.06, .03)
    for k, (y, c) in enumerate(((-8.3, "#B53A2B"), (-7.75, "#E3D9C2"), (-7.2, "#2F6F78"), (-6.65, "#D99A2B"))):
        with p.cor(c):
            p.torno("porcelana", [(0, 0), (.16, 0), (.19, .36), (.16, .36), (.14, .05), (0, .05)], (-5.45, y, 9.06), Z, 11)
    for y, c, h in ((-5.9, "#C8B27A", .75), (-5.35, "#8F3A2A", .62), (-4.8, "#5B7A46", .75), (-4.25, "#C8B27A", .55)):
        with p.cor(c):
            p.torno("pintura", [(0, 0), (.22, 0), (.23, .03), (.23, h - .03), (.22, h), (0, h)], (-5.45, y, 9.06), Z, 12)
    # galão de água de 20 litros com torneirinha
    with p.cor("#C9C4B6"):
        p.caixa("pintura", -5.85, -4.5, -3.35, -2.25, PISO, 6.3, .06, "z-")
    with p.como("Agua"), p.cor("#4C93B8"):
        p.torno("vidro", [(.0, 0), (.24, .0), (.26, .22), (.56, .42), (.60, .55), (.60, 1.75), (.52, 1.92), (0, 1.95)], (-5.18, -2.8, 6.28), Z, 16)
    p.tubo("cromado", [(-4.5, -2.8, 5.6), (-4.2, -2.8, 5.6), (-4.2, -2.8, 5.45)], .05, 5)
    p.ponto("Cozinha", -3.0, -5.6, PISO, 90)
    p.ponto("AguaBus", -3.2, -2.8, PISO, 90)


@peca("onibus_bancada")
def bancada(p):
    """Bancada do mecânico: tampo grosso, morsa, painel de ferramentas, gaveteiro, quadro de fusíveis e gerador."""
    y0, y1, x0, x1 = -14.7, -9.4, -6.08, -3.95
    with p.cor("#4F6A6C"):
        for y in (y0 + .1, y1 - .35):
            for x in (x0 + .1, x1 - .30):
                p.caixa("pintura", x, x + .22, y, y + .22, PISO, 6.55, .02)
        p.caixa("pintura", x0 + .1, x1 - .06, y0 + .1, y0 + 2.0, PISO + .2, 6.55, .04)
    for k in range(4):
        z = PISO + .32 + .55 * k
        with p.cor("#B8472E"):
            p.caixa("pintura", x1 - .08, x1 + .0, y0 + .2, y0 + 1.9, z, z + .48, .03, "x-")
        p.tubo("cromado", [(x1 + .02, y0 + .7, z + .30), (x1 + .10, y0 + .7, z + .30), (x1 + .10, y0 + 1.4, z + .30), (x1 + .02, y0 + 1.4, z + .30)], .03, 5)
    with p.cor("#A98458"):
        p.caixa("madeira_velha", x0, x1 + .12, y0 - .05, y1 + .05, 6.55, 6.86, .05)
    # morsa
    with p.cor("#5F7F86"):
        p.caixa("pintura", -4.75, -4.15, -13.9, -13.2, 6.86, 7.30, .06)
        p.caixa("pintura", -4.70, -4.45, -13.95, -13.15, 7.28, 7.72, .05)
        p.caixa("pintura", -4.25, -4.0, -13.95, -13.15, 7.28, 7.72, .05)
    p.tubo("cromado", [(-4.0, -13.55, 7.42), (-3.45, -13.55, 7.42)], .06, 6)
    p.tubo("cromado", [(-3.5, -13.95, 7.42), (-3.5, -13.15, 7.42)], .035, 5)
    # painel de ferramentas na parede
    with p.cor("#C3B08A"):
        p.caixa("madeira_pintada", -5.98, -5.90, y0 + .1, y1 - .1, 7.15, 10.0, .02, "x-")
    X0 = -5.88
    for y, h in ((-14.2, 1.5), (-13.75, 1.3), (-13.35, 1.1), (-13.0, .95)):  # chaves
        p.caixa("cromado", X0, X0 + .05, y - .06, y + .06, 9.6 - h, 9.6, .02)
        p.torno("cromado", [(.13, 0), (.13, .05), (0, .055)], (X0, y, 9.62), X, 8)
        p.torno("cromado", [(.12, 0), (.12, .05), (0, .055)], (X0, y, 9.6 - h), X, 8)
    with p.cor("#A5703A"):  # martelo e serrote
        p.caixa("mogno", X0, X0 + .08, -12.45, -12.33, 8.0, 9.4, .03)
        p.caixa("mogno", X0, X0 + .08, -11.7, -11.0, 9.2, 9.65, .04)
    p.caixa("ferro", X0 - .02, X0 + .14, -12.72, -12.05, 9.30, 9.58, .04)
    vira(p, "inox", [(X0 + .04, -11.62, 9.2), (X0 + .04, -11.08, 9.2), (X0 + .04, -11.25, 7.6), (X0 + .04, -11.55, 7.6)], X)
    with p.cor("#B53A2B"):  # alicate
        for s in (-1, 1):
            p.tubo(PLAST, [(X0 + .06, -10.45 + s * .05, 8.75), (X0 + .06, -10.45 + s * .20, 8.3), (X0 + .06, -10.45 + s * .14, 7.75)], .045, 5)
    p.caixa("ferro", X0, X0 + .10, -10.56, -10.34, 8.75, 9.2, .04)
    # caixa de sucata e óleo
    with p.cor("#8A7355"):
        caixote(p, -5.9, -4.6, -11.9, -10.5, 6.86, 7.55, 2, False) if False else p.caixa("madeira_velha", -5.8, -4.7, -11.9, -10.7, 6.86, 7.36, .03)
    for k in range(5):
        p.torno("ferrugem", [(.12, 0), (.16, .08), (.10, .20), (0, .22)], (-5.55 + .2 * k, -11.65 + .19 * (k % 3), 7.33), (p.r.uniform(-.4, .4), p.r.uniform(-.4, .4), 1), 7)
    with p.cor("#C9A227"):
        p.torno("pintura", [(0, 0), (.24, 0), (.24, .62), (.08, .80), (.05, 1.02), (0, 1.02)], (-5.5, -9.95, 6.86), Z, 11)
    # quadro de fusíveis
    with p.cor("#7F8783"):
        p.caixa("pintura", -5.95, -5.55, -9.15, -8.05 - .95, 7.2, 9.0, .04) if False else p.caixa("pintura", -5.98, -5.60, -10.0 + .15, -9.45, 8.9, 10.2, .03)
    p.ponto("Bancada", -3.0, -12.0, PISO, 90)
    # quadro elétrico ao lado da catraca, na parede esquerda
    with p.cor("#707874"):
        p.caixa("pintura", -6.02, -5.66, -16.55, -15.05, 6.9, 9.4, .04)
    with p.como("LuzQuadro"), p.cor("#6FE08A"):
        for k in range(4):
            p.caixa("luz", -5.67, -5.62, -16.3 + .33 * k, -16.15 + .33 * k, 9.0, 9.12, .01, "x-")
    for k in range(6):
        p.caixa(PRETO, -5.68, -5.60, -16.35 + .19 * k, -16.22 + .19 * k, 8.1, 8.6, .015, "x-")
    for y in (-16.1, -15.5):
        cano(p, PRETO, [(-5.85, y, 6.9), (-5.85, y, 5.6), (-5.85, y - .6, PISO)], .06, 5, .3)
    p.ponto("Eletrica", -3.6, -15.8, PISO, 90)
    # bateria reserva
    p.caixa(PRETO, -5.9, -4.7, -16.6, -15.4, PISO, 4.95, .05)
    for y, c in ((-16.3, "#B53A2B"), (-15.7, "#3A5F86")):
        with p.cor(c):
            p.torno("pintura", [(.12, 0), (.10, .14), (0, .15)], (-5.3, y, 4.95), Z, 8)


@peca("onibus_enfermaria")
def enfermaria(p):
    """Maca com colchonete, travesseiro, manta, soro pendurado e armário de primeiros socorros (coração verde)."""
    y0, y1, x0, x1 = -14.2, -7.2, 3.95, 6.05
    for y in (y0 + .4, y1 - .4):
        for x in (x0 + .15, x1 - .15):
            p.tubo(INOX, [(x, y, PISO + (.32 if abs(y - EIXO_T) < 2.3 else 0)), (x, y, 5.55)], .06, 6, False)
    trilho_ret(p, INOX, x0, x1, y0, y1, 5.55, .075, 6, .2)
    p.macia("lona", x0 + .06, x1 - .06, y0 + .08, y1 - .08, 5.55, 6.02, .16, .05, 2) if False else None
    with p.cor("#5E8A78"):
        p.macia("couro", x0 + .06, x1 - .06, y0 + .08, y1 - .08, 5.55, 6.02, .16, .05, 2)
    travesseiro(p, "linho", (5.0, y1 - 1.0, 6.22), 1.5, 1.0, .42)
    with p.cor("#B4593A"):
        p.macia("tecido_cortina", x0 - .02, x1 + .0, y0 + .4, y0 + 2.2, 6.0, 6.30, .12, .04, 2)
    p.tubo(INOX, [(5.75, -8.0, 10.6), (5.55, -8.0, 9.7)], .04, 5, False)
    with p.cor("#D9E3E0"):
        p.macia("vidro", 5.35, 5.72, -8.25, -7.75, 8.7, 9.6, .08, .02, 1)
    p.tubo("cromado", [(5.53, -8.0, 8.7), (5.4, -8.1, 7.4), (5.1, -8.4, 6.3)], .018, 4, False)
    with p.cor("#E4E1D6"):
        p.caixa("pintura", 5.45, 5.98, -13.9, -12.1, 7.2, 9.4, .05)
    p.tubo(PRETO, [(5.44, -13.0, 7.25), (5.44, -13.0, 9.35)], .015, 4, False)
    with p.cor("#2F8A57"):  # coração
        t = np.linspace(0, 2 * math.pi, 25)[:-1]
        hx, hz = 16 * np.sin(t) ** 3, 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)
        vira(p, "liso", [(5.435, -13.0 + a * .030, 8.35 + b * .030) for a, b in zip(hx, hz)], -X)
    p.ponto("Enfermaria", 3.0, -10.6, PISO, -90)
    p.ponto("Maca", 5.0, -10.7, 6.1, 180)


@peca("onibus_estoque")
def estoque(p):
    """Estante de aço do estoque comum, com ripas, rede e lugar para galões, pneu, caixas e baterias."""
    y0, y1, x0, x1 = -18.9, -14.9, 3.95, 6.05
    with p.cor("#5E6E70"):
        for y in (y0, y1 - .16):
            for x in (x0, x1 - .16):
                p.caixa("pintura", x, x + .16, y, y + .16, PISO, 10.2, .02)
        for z in (PISO + .10, 6.35, 8.35):
            p.caixa("pintura", x0, x1, y0, y1, z, z + .10, .02)
    for z in (4.9, 7.2, 9.2):
        p.tubo(INOX, [(x0 + .05, y0 + .1, z), (x0 + .05, y1 - .1, z)], .035, 5, False)
    # carga fixa de cena: caixas de papelão e cobertor
    papelao(p, 4.2, 5.9, -18.7, -17.2, 8.46, 9.55, tom="#D9C2A0")
    papelao(p, 4.4, 5.8, -16.9, -15.6, 8.46, 9.25, tom="#C9B08C")
    k = 0
    for y in (-18.25, -16.9, -15.55):
        k += 1
        p.ponto(f"Carga{k}", 5.0, y, PISO + .20, -90)
    for y in (-18.25, -16.9, -15.55):
        k += 1
        p.ponto(f"Carga{k}", 5.0, y, 6.46, -90)
    p.ponto("Estoque", 2.9, -16.9, PISO, -90)
