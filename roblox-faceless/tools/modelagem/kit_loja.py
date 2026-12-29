"""kit_loja.py — o que se vende nos "Achados e perdidos" do hotel: radar, lanterna de busca, tênis, relógio de bolso, sais de cheiro, chave de
honra, megafone dourado e a bandeja do balcão. As mesmas peças viram os ícones dos produtos (loja_icones.py). Story: FACELESS-LOJA"""
import math

import numpy as np

from kit_base import *
from kit_itens import megafone
from kit_util import *


def curva(P, n, fechada=True):
    """Curva lisa (Catmull-Rom) pelos pontos P, com n trechos por ponto."""
    P = np.asarray(P, float)
    N = len(P)
    out = []
    for i in range(N if fechada else N - 1):
        a, b, c, d = (P[(i + k) % N] if fechada else P[min(max(i + k, 0), N - 1)] for k in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, n + 1)[:-1]:
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    if not fechada:
        out.append(P[-1])
    return np.array(out)


def botao_giro(p, x, y, z, r, giro=0, capa="latao"):
    """Botão de rádio virado para +y: saia, corpo recartilhado e tampinha com o risco do ponteiro."""
    p.torno("borracha", [(r * 1.18, 0), (r * 1.18, .018), (r, .030), (r * .92, .115), (r * .74, .128)], (x, y, z), Y, 14)
    p.torno(capa, [(r * .74, .126), (r * .66, .138), (0, .140)], (x, y, z), Y, 14)
    with p.em(mov(x, y, z), rot(Y, giro)):
        p.caixa("plastico_bege", -r * .09, r * .09, .120, .146, r * .22, r * .86, .004, "y-")


@peca("radar")
def radar(p):
    """Detector que o vigia montou em 1997: caixa de rádio de campanha, tubo verde redondo, antena de quadro que acha a direção e alça de couro."""
    zc = 1.02  # centro da tela
    with p.cor("#8C9A80"):
        p.macia("metal_pintado", -.62, .62, -.25, .25, .06, 1.72, .085, .008, 1)
    p.caixa("borracha", -.55, .55, -.20, .20, 0, .09, .03, "z+")
    # painel de latão com a janela do tubo
    p.torno("latao", [(.555, .245), (.555, .278), (.520, .300), (.470, .300), (.455, .285), (.452, .262)], (0, 0, zc), Y, 30)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        p.rebite("ferro", (.513 * math.cos(a), .298, zc + .513 * math.sin(a)), .018, Y, 5)
    with p.cor("#1B3B26"):
        p.torno("porcelana", [(.455, .262), (.30, .276), (0, .284)], (0, 0, zc), Y, 26)
    with p.como("LuzVisor"):  # o que está aceso: dois aros, a cruz, a varredura e ele
        for r in (.17, .33):
            y = .286 - .020 * (r / .455) ** 2 * 1.2
            p.torno("luz", [(r + .006, y), (r - .006, y + .001)], (0, 0, zc), Y, 26)
        for g in (0, 90):
            with p.em(mov(0, 0, zc), rot(Y, g)):
                p.placa("luz", -.0045, .0045, -.40, .40, .2875)
        for i in range(7):  # a varredura: leque de riscos que rareiam
            with p.em(mov(0, 0, zc), rot(Y, -34 - i * i * 1.15)):
                p.placa("luz", -.0075 + .0008 * i, .0075 - .0008 * i, .02, .405, .2885)
        p.torno("luz", [(.040, .285), (.030, .296), (0, .299)], (.165, 0, zc + .185), Y, 10)
    # comandos: dois botões, chave de liga e a grade do bipe
    botao_giro(p, -.36, .245, .30, .098, 38)
    botao_giro(p, .36, .245, .30, .098, -65)
    p.torno("cromado", [(.052, .245), (.052, .262), (.034, .270), (0, .270)], (0, 0, .195), Y, 10)
    with p.em(mov(0, .262, .195), rot(X, -28)):
        p.torno("cromado", [(.017, 0), (.021, .07), (.025, .10), (0, .118)], (0, 0, 0), Y, 7)
    for i in range(4):
        w = .15 - .012 * abs(i - 1.5)
        p.caixa("borracha", -w, w, .244, .254, .335 + .038 * i, .352 + .038 * i, .004, "y-")
    # quinas de latão e parafusos
    for sx in (-1, 1):
        for sz in (0, 1):
            z = .10 if sz == 0 else 1.68
            p.caixa("latao", sx * .625 - .045, sx * .625 + .045 - .035 * sx, -.262, .262, z - .075, z + .075, .02)
    # antena de quadro: pescoço, aro duplo e os fios trançados
    p.torno("latao", [(.150, 1.70), (.150, 1.745), (.090, 1.775), (.075, 1.86), (.092, 1.875), (.092, 1.90), (.055, 1.925)], (0, 0, 0), Z, 14)
    za, ra = 2.34, .43
    A = np.linspace(-math.pi / 2, 1.5 * math.pi, 31)[:-1]
    for y in (-.052, .052):
        p.tubo("latao", [(ra * math.cos(a), y, za + ra * math.sin(a)) for a in A], .024, 5, False, True)
    for r, y in ((ra - .012, -.018), (ra - .012, .018), (ra + .010, 0)):
        with p.cor("#B0613A"):
            p.tubo("cromado", [(r * math.cos(a), y, za + r * math.sin(a)) for a in A[::2]], .009, 3, False, True)
    for g in (0, 90, 180, 270):
        with p.em(mov(0, 0, za), rot(Y, g + 45)):
            p.caixa("borracha", -.042, .042, -.088, .088, ra - .045, ra + .045, .014)
    p.tubo("latao", [(0, 0, 1.92), (0, 0, za + ra)], .017, 5, False)
    p.rebite("latao", (0, 0, za + ra + .020), .036, Z, 8)
    # alça de couro na lateral
    q = [(-.63, 1.50), (-.70, 1.46), (-.735, 1.30), (-.740, .90), (-.735, .50), (-.70, .34), (-.63, .30)]
    p.malha("couro", [[(x, y, z) for y in (.105, -.105)] for x, z in q], dupla=.022)
    for z in (1.50, .30):
        p.caixa("latao", -.655, -.612, -.125, .125, z - .035, z + .035, .010, "x+")
    # plaqueta do hotel nas costas
    with p.em(rot(Z, 180)):
        p.caixa("latao", -.24, .24, .25, .268, .72, 1.20, .015, "y-")
        with p.em(mov(0, 0, .96)):
            emblema3d(p, "ferro", .19, .268, 0, 3)


@peca("lanterna_especial")
def lanterna_especial(p):
    """Lanterna de busca do vigia: corpo de aço escuro recartilhado, anéis de latão, cabeça larga com aletas e coroa dentada. Lente em +y; o punho
    fica no mesmo lugar da lanterna comum (kit_itens.lanterna), então a mão e a luz não mudam."""
    c = (0, 0, .275)
    aco = "#6C727A"
    p.torno("borracha", [(0, -1.16), (.10, -1.155), (.150, -1.12), (.158, -1.02)], c, Y, 18)
    p.torno("latao", [(.158, -1.03), (.182, -1.015), (.182, -.955), (.160, -.94)], c, Y, 18)
    with p.cor("#8E2A22"):
        p.torno("plastico_bege", [(.160, -.945), (.170, -.935), (.170, -.885), (.158, -.875)], c, Y, 18)
    with p.cor(aco):
        g = [(.158, -.88)]
        for i in range(13):  # recartilha
            y = -.855 + .062 * i
            g += [(.170, y + .006), (.170, y + .040), (.157, y + .050)]
        p.torno("cromado", g + [(.157, -.02)], c, Y, 18)
        p.torno("cromado", [(.157, -.02), (.172, -.005), (.172, .235), (.160, .25)], c, Y, 18)
    p.torno("latao", [(.160, .245), (.186, .262), (.186, .318), (.165, .335)], c, Y, 18)
    with p.cor(aco):  # pescoço e cabeça
        p.torno("cromado", [(.165, .335), (.175, .40), (.215, .52), (.300, .64), (.330, .70), (.330, .735), (.300, .745), (.300, .775), (.335, .785), (.335, .815), (.300, .825), (.300, .855), (.338, .865), (.338, .895), (.305, .905), (.305, .94)], c, Y, 26)
    p.torno("latao", [(.305, .935), (.352, .950), (.360, .985), (.360, 1.075), (.345, 1.090), (.312, 1.090), (.300, 1.060)], c, Y, 26)
    for k in range(9):  # coroa dentada
        with p.em(mov(*c), rot(Y, 40 * k)):
            p.caixa("latao", -.052, .052, 1.082, 1.140, .300, .356, .010, "y-")
    p.torno("cromado", [(.300, 1.060), (.255, .95), (.160, .83), (.060, .775), (0, .77)], c, Y, 26)
    with p.como("LuzLente"):
        p.torno("luz", [(.296, 1.045), (.20, 1.062), (0, 1.072)], c, Y, 24)
    # botão numa gaveta de latão e a plaqueta com o emblema, do lado que se vê na mão
    p.caixa("latao", -.060, .060, .005, .225, .425, .462, .012, "z-")
    with p.cor("#B4362A"):
        p.torno("plastico_bege", [(.036, 0), (.036, .022), (.024, .034), (0, .036)], (0, .155, .460), Z, 12)
    p.caixa("borracha", -.034, .034, .030, .095, .458, .474, .006, "z-")
    for s in (-1, 1):
        with p.em(mov(s * .160, .115, .275), rot(Z, -90 * s)):
            p.torno("latao", [(.088, 0), (.088, .016), (.080, .022), (0, .022)], (0, 0, 0), Y, 16)
            emblema3d(p, "ferro", .060, .022, 0, 3)
    # argola e tira de couro
    p.tubo("cromado", [(.055 * math.cos(a), -1.185 + .055 * math.sin(a), .275) for a in np.linspace(0, 2 * math.pi, 13)[:-1]], .012, 5, False, True)
    t = curva([(0, -1.225, .275), (.03, -1.30, .20), (.05, -1.33, .06), (.02, -1.27, .022), (-.05, -1.15, .022), (-.08, -1.02, .022)], 3, False)
    p.malha("couro", [[(x + s * .030, y, z) for s in (-1, 1)] for x, y, z in t], dupla=.012)


SOLA = [(0, -.76), (.14, -.715), (.205, -.56), (.192, -.27), (.200, .04), (.262, .34), (.238, .59), (.115, .745), (-.03, .775), (-.155, .695), (-.232, .50), (-.245, .26), (-.192, -.02), (-.178, -.29), (-.196, -.56), (-.135, -.715)]
BOCA = [(0, -.655, .60), (.075, -.625, .575), (.122, -.52, .515), (.128, -.33, .470), (.112, -.12, .520), (.085, .05, .500), (.070, .19, .440), (.052, .31, .375), (0, .345, .350), (-.052, .31, .375), (-.070, .19, .440), (-.085, .05, .500), (-.112, -.12, .520), (-.128, -.33, .470), (-.122, -.52, .515), (-.075, -.625, .575)]


def fita_plana(p, mat, pts, z, cima):
    """Contorno côncavo fechado por fitas entre os dois lados (pts[0] numa ponta, o meio da lista na outra)."""
    n = len(pts)
    q = lambda i: (pts[i % n][0], pts[i % n][1], z)
    for i in range(n // 2):
        P = [q(i), q(i + 1), q(n - i - 1), q(n - i)]
        P = [a for k, a in enumerate(P) if a != P[k - 1]]
        if len(P) > 2:
            vira(p, mat, P, Z if cima else -Z)


def um_tenis(p, dir_=1):
    """Tênis de corrida dos anos 90, sem marca: cabedal de tecido, biqueira e calcanhar de couro, sola em três camadas, língua e cadarço."""
    A = curva([(x * dir_, y) for x, y in SOLA], 2)  # contorno da sola (32 pontos)
    B = curva([(x * dir_, y, z) for x, y, z in BOCA], 2)
    if dir_ < 0:
        A, B = np.roll(A[::-1], 1, 0), np.roll(B[::-1], 1, 0)
    n = len(A)

    def sup(i, t, fora=0.0):
        """Ponto do cabedal: sobe reto da sola e fecha para dentro até a boca."""
        a, b = A[i % n], B[i % n]
        k = t ** 1.9
        xy = a * (1 - k) * .985 + b[:2] * k
        z = .165 + (b[2] - .165) * (1 - (1 - t) ** 1.55)
        d = uni(np.r_[a - np.array([0, a[1] * .55]), .30 + 1.2 * t])
        return np.r_[xy, z] + d * fora
    T = np.array([0, .16, .36, .62, 1])
    with p.cor("#8C2E38"):
        p.malha("linho", [[sup(i, t) for t in T] for i in range(n + 1)])

    def capa(mat, i0, i1, borda, tom, fora=.010):
        """Reforço costurado por cima do cabedal, de i0 a i1, até a altura borda(i) (0 a 1)."""
        with p.cor(tom):
            G = [[sup(i, borda(i) * k, fora if k < .999 else fora * .3) for k in (0, .34, .67, 1)] for i in range(i0, i1 + 1)]
            p.malha("plastico_bege", G)
    toe = 16  # índice do bico
    capa("couro", toe - 6, toe + 6, lambda i: .46 - .012 * (i - toe) ** 2 * .9 + .12 * math.exp(-((i - toe) / 2.2) ** 2), "#E6DCC4")
    capa("couro", -5, 5, lambda i: .74 - .020 * i * i, "#E6DCC4")
    for s in (1, -1):  # faixa em S do lado, até os ilhoses
        m = [(s * j) % n for j in (6, 7, 8, 9, 10)]
        G = [[sup(i, t, .012) for t in (0, .30, .62, .97)] for i in (m if s > 0 else m[::-1])]
        with p.cor("#F0DDB4"):
            p.malha("plastico_bege", [G[1], G[2], G[3]])
    # vira, entressola e solado
    pts = [tuple(q) for q in (A[::-1] if (lambda a: sum(a[i][0] * a[(i + 1) % n][1] - a[(i + 1) % n][0] * a[i][1] for i in range(n)))(A) > 0 else A)]
    volta(p, "plastico_bege", pts, 0, [(.030, .010), (.060, .026), (.120, .024), (.165, .012), (.178, -.006)], True)
    with p.cor("#8E2A32"):
        volta(p, "linho", pts, 0, [(.084, .0262), (.104, .0258)], True)
    volta(p, "borracha", pts, 0, [(0, .012), (.034, .020), (.036, .006)], True)
    fita_plana(p, "borracha", A, 0, False)
    # forro, palmilha e gola acolchoada
    with p.cor("#5C5148"):
        p.malha("linho", [[B[i % n], np.r_[B[i % n][:2] * .93 + np.array([0, -.02]), B[i % n][2] - .10], np.r_[B[i % n][:2] * .95 + np.array([0, -.02]), .24]] for i in range(n + 1)], inverte=True)
        fita_plana(p, "linho", [(x * .95, y * .95 - .02) for x, y, _ in B], .24, True)
    with p.cor("#5E1F28"):
        p.tubo("linho", [B[i % n] + np.array([0, 0, .004]) for i in range(n)], .020, 4, False, True)
    # língua
    L = [(.335, .335, .050), (.20, .435, .064), (.05, .510, .076), (-.08, .590, .084), (-.17, .690, .078), (-.195, .735, .055)]
    with p.cor("#8C2E38"):
        p.malha("linho", [[(w * k, y, z - .018 * k * k) for k in (-1, -.5, 0, .5, 1)] for y, z, w in L], dupla=.030)
    with p.cor("#D8C48E"):
        p.malha("couro", [[(k * .040, y, z + .006) for k in (-1, 1)] for y, z in ((-.105, .610), (-.165, .690))], dupla=.004)
    # ilhoses e cadarço
    F = [(.275, .400, .060), (.185, .455, .074), (.085, .505, .084), (-.020, .545, .098), (-.105, .565, .112)]
    for y, z, x in F:
        for s in (-1, 1):
            with p.em(mov(s * (x + .016), y, z - .012), rot(Y, s * 38), rot(X, -24)):
                p.torno("latao", [(.019, 0), (.019, .008), (.009, .008)], (0, 0, 0), Z, 6)
    corda = lambda P: p.tubo("linho", P, .0135, 3, False)
    for (y0, z0, x0), (y1, z1, x1) in zip(F[:-1], F[1:]):
        for s in (-1, 1):
            corda([(s * (x0 + .014), y0, z0), (s * x0 * .5, (y0 * .72 + y1 * .28), (z0 * .72 + z1 * .28) + .034), (-s * x1 * .3, (y0 * .35 + y1 * .65), (z0 * .35 + z1 * .65) + .038 + .008 * s), (-s * (x1 + .014), y1, z1)])
    y, z, x = F[-1]
    corda([(-x - .014, y, z), (-.05, y - .012, z + .040), (.05, y - .012, z + .040), (x + .014, y, z)])
    for s in (-1, 1):  # laço
        corda(curva([(0, y - .015, z + .050), (s * .085, y + .005, z + .085), (s * .175, y + .035, z + .050), (s * .165, y + .075, z + .020), (s * .070, y + .045, z + .045), (0, y - .010, z + .052)], 2, False))
        corda(curva([(0, y - .012, z + .050), (s * .055, y + .075, z + .045), (s * .125, y + .165, z - .020), (s * .165, y + .215, z - .095)], 2, False))
        p.tubo("plastico_bege", [(s * .165, y + .215, z - .095), (s * .178, y + .234, z - .124)], .015, 5)
    p.torno("linho", [(0, -.030), (.026, -.016), (.028, .012), (0, .030)], (0, y - .012, z + .050), Y, 7)


@peca("tenis")
def tenis(p):
    """O par: um de pé e o outro encostado nele, de lado."""
    with p.em(mov(-.33, .02, 0), rot(Z, 9)):
        um_tenis(p, -1)
    with p.em(mov(.36, -.05, 0), rot(Z, -13)):
        um_tenis(p, 1)


ROMANOS = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]


def romano(p, txt, r, alt=.075, y=.0):
    """Algarismo romano em pé no raio r (barras finas), virado para +y; u cresce para a direita de quem olha (−x)."""
    larg = {"I": .020, "V": .050, "X": .050}
    tot = sum(larg[c] for c in txt) + .010 * (len(txt) - 1)
    u, e = -tot / 2, .0065
    def risco(u0, z0, u1, z1, g=e):
        d = uni(np.array([u1 - u0, z1 - z0]))
        o = np.array([-d[1], d[0]]) * g
        P = [(-(u0 + o[0]), y, r + z0 + o[1]), (-(u0 - o[0]), y, r + z0 - o[1]), (-(u1 - o[0]), y, r + z1 - o[1]), (-(u1 + o[0]), y, r + z1 + o[1])]
        vira(p, "ferro", P, Y)
    for c in txt:
        w, h = larg[c], alt / 2
        if c == "I":
            risco(u + w / 2, -h, u + w / 2, h)
        elif c == "V":
            risco(u, h, u + w / 2, -h, e * 1.2)
            risco(u + w, h, u + w / 2, -h, e * .7)
        else:
            risco(u, h, u + w, -h, e * 1.2)
            risco(u + w, h, u, -h, e * .7)
        u += w + .010


def relogio(p, R=.46):
    """Relógio de bolso virado para +y, centrado na origem: caixa, mostrador, doze algarismos, ponteiros azulados às 3h07, coroa e argola."""
    p.torno("latao", [(0, -.135), (R * .55, -.130), (R * .88, -.095), (R, -.030), (R * 1.03, .005), (R, .040), (R * .955, .062), (R * .90, .066), (R * .885, .040)], (0, 0, 0), Y, 34)
    with p.cor("#F1E8D2"):
        p.torno("porcelana", [(R * .89, .034), (0, .036)], (0, 0, 0), Y, 34)
    with p.em(mov(0, .0385, 0)):
        for i, t in enumerate(ROMANOS):
            with p.em(rot(Y, -30 * i)):
                romano(p, t, R * .70, R * .165)
        for i in range(60):
            with p.em(rot(Y, -6 * i)):
                g = .0045 if i % 5 else .0085
                p.placa("ferro", -g, g, R * (.835 if i % 5 else .82), R * .865, 0)
    def ponteiro(ang, comp, w, y, tom):
        with p.cor(tom), p.em(rot(Y, -ang)):
            P = [(0, -.20 * comp), (-w * .5, -.16 * comp), (-w * .45, .30 * comp), (-w * 1.5, .60 * comp), (-w * .35, .74 * comp), (0, comp), (w * .35, .74 * comp), (w * 1.5, .60 * comp), (w * .45, .30 * comp), (w * .5, -.16 * comp)]
            for a, b in zip(P, P[1:] + P[:1]):
                vira(p, "cromado", [(0, y, .25 * comp), (a[0], y, a[1]), (b[0], y, b[1])], Y)
    ponteiro(93.5, R * .50, .019, .050, "#2E3F78")
    ponteiro(42, R * .74, .015, .058, "#2E3F78")
    p.torno("latao", [(.026, .046), (.026, .064), (0, .068)], (0, 0, 0), Y, 10)
    # segundos, embaixo
    with p.em(mov(0, .0390, -R * .36)):
        p.torno("ferro", [(R * .165, 0), (R * .150, .0008)], (0, 0, 0), Y, 18)
        with p.cor("#8E2A22"), p.em(rot(Y, -205)):
            p.placa("cromado", -.004, .004, -.02, R * .135, .006)
    # coroa e argola
    p.torno("latao", [(.060, R * 1.00), (.052, R * 1.09), (.078, R * 1.12), (.086, R * 1.16), (.086, R * 1.27), (.070, R * 1.31), (0, R * 1.33)], (0, -.018, 0), Z, 14)
    p.tubo("latao", [(.135 * math.cos(a), -.018, R * 1.31 + .125 * math.sin(a)) for a in np.linspace(-.55, math.pi + .55, 14)], .020, 6)


def corrente(p, mat, P, elo=.075, fio=.011):
    """Corrente de elos alternados pelo caminho P."""
    P = np.asarray(P, float)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    n = max(2, int(L[-1] / (elo * .72)))
    for i in range(n):
        s = (i + .5) / n * L[-1]
        k = min(int(np.searchsorted(L, s)) or 1, len(P) - 1)
        q = P[k - 1] + (P[k] - P[k - 1]) * (s - L[k - 1]) / max(L[k] - L[k - 1], 1e-6)
        t = uni(P[k] - P[k - 1])
        a = uni(np.cross(t, Y) if abs(t[1]) < .9 else np.cross(t, X))
        b = np.cross(t, a) if i % 2 else a
        p.tubo(mat, [q + t * elo / 2 * math.cos(w) + b * elo * .30 * math.sin(w) for w in np.linspace(0, 2 * math.pi, 9)[:-1]], fio, 3, False, True)


@peca("relogio_bolso")
def relogio_bolso(p):
    """Relógio de bolso pendurado no suporte de mesa: base de mogno, arco de latão e a corrente caída."""
    prisma(p, "mogno", [(.50 * math.cos(a), .30 * math.sin(a)) for a in np.linspace(2 * math.pi, 0, 25)[:-1]], 0, .055, False)
    volta(p, "mogno", [(.50 * math.cos(a), .30 * math.sin(a)) for a in np.linspace(2 * math.pi, 0, 25)[:-1]], 0, [(.055, 0), (.075, -.012), (.085, -.045), (.115, -.060)], True)
    p.poly("mogno", [(.44 * math.cos(a), .24 * math.sin(a), .115) for a in np.linspace(0, 2 * math.pi, 25)[:-1]], veio=X)
    arco = curva([(0, -.17, .11), (0, -.20, .50), (0, -.215, 1.05), (0, -.19, 1.42), (0, -.10, 1.585), (0, .015, 1.565), (0, .055, 1.47), (0, .03, 1.405)], 3, False)
    p.tubo("latao", arco, .030, 7)
    p.torno("latao", [(.075, .105), (.075, .130), (.045, .160), (.032, .20)], (0, -.17, 0), Z, 12)
    p.rebite("latao", (0, .030, 1.400), .034, -Z, 8)
    with p.em(mov(0, .035, .735)):
        relogio(p, .46)
    corrente(p, "latao", curva([(.10, .02, 1.40), (.30, .06, 1.18), (.47, .10, .80), (.50, .15, .40), (.42, .19, .17), (.20, .215, .132), (-.10, .205, .132), (-.30, .16, .135)], 4, False))
    p.torno("latao", [(.030, -.004), (.030, .018), (0, .022)], (-.345, .145, .118), Z, 9)


@peca("sais")
def sais(p):
    """Vidro de sais de cheiro da enfermaria: vidro verde facetado, rolha de latão presa por corrente e rótulo com o emblema."""
    s8 = 8
    with p.cor("#7FB08E"):
        p.torno("vidro_sujo", [(0, 0), (.235, 0), (.262, .025), (.262, .52), (.235, .585), (.130, .66), (.098, .69), (.098, .765), (.120, .775), (.120, .800), (.098, .808)], (0, 0, 0), Z, s8, 22.5, 382.5)
    with p.cor("#DCE8D2"):  # os cristais lá dentro
        p.torno("porcelana", [(0, .02), (.215, .022), (.232, .045), (.232, .085), (.12, .105), (0, .095)], (0, 0, 0), Z, s8, 22.5, 382.5)
    p.torno("latao", [(.112, .806), (.128, .815), (.128, .845), (.105, .860), (.070, .872), (.060, .905), (.092, .935), (.104, .975), (.085, 1.015), (.040, 1.036), (0, 1.040)], (0, 0, 0), Z, 16)
    p.torno("latao", [(.104, .690), (.116, .698), (.116, .722), (.104, .730)], (0, 0, 0), Z, 16)
    corrente(p, "latao", curva([(.10, .03, .955), (.185, .06, .90), (.200, .07, .80), (.115, .035, .712)], 4, False), .052, .0075)
    r = .2435  # rótulo na face da frente e nas vizinhas
    P = [(.2435 * math.cos(math.radians(a)) / math.cos(math.radians(((a - 90 + 22.5) % 45) - 22.5)), .2435 * math.sin(math.radians(a)) / math.cos(math.radians(((a - 90 + 22.5) % 45) - 22.5))) for a in (28, 67.5, 112.5, 152)]
    P = [(x * 1.012, y * 1.012) for x, y in P]
    p.malha("papel_velho", [[(x, y, z) for z in (.10, .46)] for x, y in P])
    with p.cor("#6A2028"):
        for z0, z1 in ((.115, .128), (.432, .445)):
            p.malha("lona", [[(x * 1.004, y * 1.004, z) for z in (z0, z1)] for x, y in P])
        with p.em(mov(0, 0, .315)):
            emblema3d(p, "lona", .082, r * 1.020, 0, 3)
    for i, w in enumerate((.070, .085, .050)):
        p.placa("borracha", -w, w, .200 - .030 * i, .208 - .030 * i, r * 1.022)


@peca("chave_honra")
def chave_honra(p):
    """Chave de honra do hotel (VIP): dourada, com o emblema na cabeça, deitada numa almofada de veludo com cordão e borlas."""
    with p.cor("#8E3A48"):
        p.macia("tecido_cortina", -.80, .80, -.56, .56, .015, .36, .16, .075, 4, f=lambda q: q + np.array([0, 0, -.055 * math.exp(-((q[0] - .02) ** 2 / .32 + q[1] ** 2 / .05)) * (q[2] > .2)]))
    borda = [(-.765, -.525), (-.765, .525), (.765, .525), (.765, -.525)]
    fio = curva([(x + dx, y + dy, .185) for (x, y), (dx, dy) in zip(borda, ((0, 0),) * 4) for dx, dy in ((0, 0),)], 1)
    C = []
    for (a, b) in zip(borda, borda[1:] + borda[:1]):
        for t in np.linspace(0, 1, 7)[:-1]:
            C.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, .185 + .012 * math.sin(t * 18)))
    with p.cor("#E6C87A"):
        p.tubo("linho", C, .026, 5, False, True)
        for x, y in borda:  # borlas nos cantos
            with p.em(mov(x * 1.045, y * 1.06, .185), rot(Z, math.degrees(math.atan2(y, x))), rot(Y, 118)):
                p.torno("linho", [(0, -.01), (.040, .01), (.046, .045), (.026, .070), (.034, .085), (.056, .150), (.062, .220), (0, .215)], (0, 0, 0), Z, 9)
    # a chave: no plano xy, em cima da almofada
    with p.em(mov(-.03, .0, .435), rot(Z, 90 + 11), rot(X, 90), esc(1.32)):
        M, e = "latao", .034
        R = .215
        zc = .50
        p.tubo(M, [(R * math.cos(a), 0, zc + R * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 27)[:-1]], e, 7, False, True)
        for g in range(0, 360, 60):  # coroa de gotas em volta da cabeça
            a = math.radians(g + 30)
            if g != 240:
                p.torno(M, [(0, 0), (.030, .020), (.034, .045), (.018, .075), (0, .095)], (math.cos(a) * (R + .024), 0, zc + math.sin(a) * (R + .024)), vec(math.cos(a), 0, math.sin(a)), 8)
        with p.em(mov(0, -.020, zc)):
            emblema3d(p, M, .205, 0, 1, 4, False)
        p.torno(M, [(.036, .265), (.070, .245), (.078, .215), (.052, .190), (.060, .165), (.044, .145), (.036, .12)][::-1], (0, 0, 0), Z, 12)
        p.torno(M, [(.036, .12), (.036, -.42), (.052, -.43), (.052, -.46), (.036, -.47), (.036, -.60), (.046, -.61), (.040, -.645), (0, -.655)][::-1], (0, 0, 0), Z, 12)
        for a, b, w in ((-.58, -.535, .235), (-.525, -.49, .17), (-.49, -.445, .235)):
            p.caixa(M, .02, w, -.022, .022, a, b, .008, "x-")
        p.caixa(M, .02, .085, -.018, .018, -.58, -.445, .006, "x-")
        for z in (-.557, -.467):
            p.caixa(M, .165, .205, -.0225, .0225, z - .050, z + .050, .005)
    # fita da chave
    with p.cor("#8A2A34"):
        t = curva([(.52, .10, .405), (.66, .20, .375), (.80, .30, .27), (.88, .35, .12), (.95, .33, .03)], 3, False)
        p.malha("tecido_cortina", [[(x + s * .045 * .5, y - s * .045, z) for s in (-1, 1)] for x, y, z in t], dupla=.012)


@peca("bandeja_achados")
def bandeja_achados(p):
    """Bandeja do balcão "Achados e perdidos": tabuleiro de mogno forrado de feltro, com cantoneiras de latão."""
    x, y = 1.62, .62
    with p.cor("#5E7A62"):
        p.chao("linho", -x + .06, x - .06, -y + .06, y - .06, .065)
    volta(p, "mogno", ret(-x, x, -y, y), 0, [(0, 0), (.13, 0), (.160, -.018), (.165, -.045), (.150, -.066), (.065, -.070)], True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa("latao", sx * (x - .055) - .068, sx * (x - .055) + .068, sy * (y - .055) - .068, sy * (y - .055) + .068, .012, .178, .012)
            p.rebite("ferro", (sx * (x - .055), sy * (y - .055), .176), .020, Z, 6)


@peca("megafone_vip")
def megafone_vip(p):
    """O megafone de honra: a mesma peça de emergência com a corneta em latão polido e o corpo em laca vinho."""
    megafone(p)
    troca = {("plastico_bege", None): ("latao", None), ("plastico_bege", "A99F88"): ("latao", "C9A878"), ("plastico_bege", "5F5B52"): ("latao", "8A6A42"), ("plastico_bege", "7C2820"): ("plastico_bege", "4E1420"),
             ("borracha", None): ("borracha", None), ("cromado", None): ("latao", "F0D8A0")}
    g = {}
    for (parte, mat, tom), f in p.g.items():
        m, c = troca.get((mat, tom), (mat, tom))
        g.setdefault((parte, m, c), []).extend(f)
    p.g = g
