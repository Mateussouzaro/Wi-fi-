"""lb_terminal.py — o terminal rodoviário das salas (o lobby): saguão com abóbada de ferro, marquise de concreto, oito plataformas com lugar marcado no chão, pátio e móveis.
Frente em y = 0 (borda da plataforma, olha para o pátio). Saguão de y = -72 a 0; ônibus de frente para o saguão, de y = 3 a 51. Story: LASTBUS-SALAS"""
from lb_lugares import lampada, parede2, piso
from lb_props import copa
from lb_rua import AMAR, BRAN, ZA, ZF
from lb_util import *

PL, W, YF, YB, VAO = 1.0, 98.0, -2.0, -72.0, 24.0    # piso, meia largura, pilares da frente, parede do fundo, largura de uma plataforma
VT, CR, CIM, FER = "#1F5F66", "#E9DFC4", "#D9D3C2", "#3F5A5C"
# a abóbada: arco entre (YB - 1, 19.4) e (YF, 19.6), crista em z = 31
ZC, YC = 31.0, (YF + YB - 1) / 2
RA = ((YF - YC) ** 2 + (ZC - 19.5) ** 2) / (2 * (ZC - 19.5))


def arco(y, d=0.0):
    """Altura da abóbada em y; d = para dentro."""
    r = RA - d
    return ZC - RA + math.sqrt(max(0, r * r - (y - YC) ** 2))


def risco(p, pts, larg, z, mat="pintura", fechado=False):
    """Traço chapado no chão, com meia-esquadria, visto de cima."""
    C = [np.array(q, float) for q in pts]
    n, L = len(C), []
    for i in range(n):
        a = C[i] - C[i - 1] if (i or fechado) else C[1] - C[0]
        b = C[(i + 1) % n] - C[i] if (i < n - 1 or fechado) else C[-1] - C[-2]
        a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
        q1, q2 = np.array([-a[1], a[0]]), np.array([-b[1], b[0]])
        q = (q1 + q2) / max(1 + q1 @ q2, .35)
        L.append((C[i] + q * larg / 2, C[i] - q * larg / 2))
    for i in range(n if fechado else n - 1):
        (a, b), (c, d) = L[i], L[(i + 1) % n]
        vira(p, mat, [(*a, z), (*b, z), (*d, z), (*c, z)], Z)


def algarismo(p, k, cx, cy, h, z, larg):
    """Algarismo de estêncil pintado no chão: quem lê está em -y."""
    w = h * .30                                             # meia largura
    A = lambda x, y, r, a0, a1, n=9: arco2(cx + x, cy + y, r, a0, a1, n)
    P = lambda *q: [(cx + x, cy + y) for x, y in q]
    b, t, m = -h / 2, h / 2, 0
    r = h * .265
    T = {1: [P((-w * .75, t - h * .2), (0, t), (0, b))],
         2: [A(0, t - r, r, 165, -25) + P((-w, b), (w * 1.02, b))],
         3: [A(0, t - r * .95, r * .95, 150, -90, 9), A(0, b + r * 1.02, r * 1.02, 90, -150, 10)],
         4: [P((w * .45, b), (w * .45, t), (-w * 1.05, m - h * .14), (w * 1.1, m - h * .14))],
         5: [P((w * .9, t), (-w * .8, t), (-w * .8, m + h * .06)) + A(0, b + r * 1.05, r * 1.05, 118, -150, 11)],
         6: [P((w * .55, t)) + A(0, b + r * 1.05, r * 1.05, 165, 180, 1), A(0, b + r * 1.05, r * 1.05, 0, 360, 16)[:-1]],
         7: [P((-w, t), (w, t), (-w * .25, b))],
         8: [A(0, t - r * .93, r * .93, 0, 360, 16)[:-1], A(0, b + r * 1.05, r * 1.05, 0, 360, 16)[:-1]]}[k]
    for q in T:
        fecha = len(q) == 16
        risco(p, q, larg, z, fechado=fecha)


def pendente(p, x, y, z, alto):
    """Luminária de prato esmaltado pendurada."""
    with p.cor("#2E5B4E"):
        p.torno("metal_pintado", [(1.55, 0), (1.35, .35), (.55, .95), (.42, 1.5), (0, 1.55)], (x, y, z), Z, 12)
        p.torno("metal_pintado", [(0, 1.45), (.5, .9), (1.3, .33), (1.5, .02)], (x, y, z - .03), Z, 12)
    p.tubo("ferro", [(x, y, z + 1.5), (x, y, alto)], .06, 4, False)
    with p.como("LuzTeto"), p.cor("#FFE9C4"):
        p.torno("luz", [(0, -.18), (.55, -.05), (.72, .22), (.4, .5)], (x, y, z), Z, 10)
    p.ponto("Lampada", x, y, z - .9)


# ------------------------------------------------------------------------------------------------ saguão
@peca("term_saguao")
def saguao(p):
    """Piso, paredes, bilheteria, lanchonete, guarda-volumes, mural da estrada e pilares da frente."""
    XB = [(-93, -88, PL, 9.0), (-81, -76, PL, 9.0)]
    BIL, LAN, GV = (-66, -34, 4.6, 10.6), (34, 66, 4.6, 11.6), (75, 94, PL, 10.0)
    # piso
    p.chao("granilite", -W, W, YB, -15.5, PL)
    with p.cor("#6E5A4E"):
        for x in np.arange(-84, 85, VAO):
            p.chao("granilite", x - .3, x + .3, YB, -24.4, PL + .02)
        for y in (-24.7, -48):
            p.chao("granilite", -W, W, y - .3, y + .3, PL + .022)
    p.solido(-W - 1, W + 1, YB - 14, 0, -1.5, PL, tipo="chao")
    # paredes
    parede2(p, "x", YB, -W, W, PL, 19.4, [*XB, BIL, LAN, GV], -1, "#C9BEA2", "azulejo_verde", "#EDE6D2", 5.2)
    for s in (-1, 1):
        V = [(-66, -50, 5.4, 12.6), (-45, -29, 5.4, 12.6), (-24, -8, 5.4, 12.6)]
        parede2(p, "y", s * W, YB, YF, PL, 15.0, V, s, "#D9CDAE", "azulejo_verde", "#EDE6D2", 5.2)
        x = s * W
        for a, b, c, d in V:                                 # caixilhos das janelas
            with p.cor(FER):
                for y in np.linspace(a, b, 5):
                    bx(p, "metal_pintado", x - .12, x + .12, y - .1, y + .1, c, d)
                bx(p, "metal_pintado", x - .12, x + .12, a, b, 9.6, 9.85)
            with p.como("Vidro"):
                for r in (-1, 1):
                    vira(p, VID, [(x + r * .03, a, c), (x + r * .03, b, c), (x + r * .03, b, d), (x + r * .03, a, d)], (r, 0, 0))
        # luneta de vidro acima da parede
        ys = np.linspace(YB, YF, 13)
        with p.como("Vidro"):
            for a, b in zip(ys[:-1], ys[1:]):
                for r in (-1, 1):
                    vira(p, VID, [(x + r * .03, a, 15), (x + r * .03, b, 15), (x + r * .03, b, arco(b, .5)), (x + r * .03, a, arco(a, .5))], (r, 0, 0))
        with p.cor(FER):
            for y in ys:
                bx(p, "metal_pintado", x - .16, x + .16, y - .12, y + .12, 15, arco(y, .5))
            bx(p, "metal_pintado", x - .25, x + .25, YB, YF, 14.8, 15.2)
            for z in (19.4, 24.2):
                m = math.sqrt(max(0, (RA - .5) ** 2 - (z - ZC + RA) ** 2))
                bx(p, "metal_pintado", x - .12, x + .12, max(YB, YC - m), min(YF, YC + m), z - .1, z + .1)
    # sanitários
    for a, b, c, d in XB:
        porta_casa(p, a, b, d, YB + .27, "#2B6E8C", PL, "madeira", "azulejo_verde")
    # bilheteria e lanchonete: salas rasas, com balcão e luz
    for (a, b, c, d), tom in ((BIL, "#E3E0D4"), (LAN, "#EFD9A8")):
        x0, x1, yb = a - 2, b + 2, YB - 12
        p.chao("ladrilho_banheiro", x0, x1, yb, YB, PL + .01)
        with p.cor(tom):
            vira(p, "parede", [(x0, yb, PL), (x1, yb, PL), (x1, yb, 13), (x0, yb, 13)], Y)
            vira(p, "parede", [(x0, yb, PL), (x0, YB, PL), (x0, YB, 13), (x0, yb, 13)], X)
            vira(p, "parede", [(x1, yb, PL), (x1, YB, PL), (x1, YB, 13), (x1, yb, 13)], -X)
        with p.cor("#D9D6CB"):
            p.chao("teto_gesso", x0, x1, yb, YB, 13, baixo=True)
        for x in np.linspace(a + 6, b - 6, 2):
            lampada(p, x, YB - 6, 13, 5)
        p.solido(a, b, YB - 1.4, YB + 1.6, 0, 4.9)
        p.solido(a, b, YB - .2, YB + .2, 4.9, d)
    a, b, c, d = BIL
    with p.cor("#6E4B32"):
        bx(p, "madeira_velha", a, b, YB - 1.4, YB + 1.5, 4.5, 4.85, "", .06)
    with p.cor(VT):
        bx(p, "madeira_pintada", a, b, YB + .3, YB + .55, PL, 4.5, "y- z-")
    with p.cor(CR):
        for x in np.linspace(a, b, 9)[1:-1]:
            bx(p, "madeira_pintada", x - .09, x + .09, YB + .55, YB + .62, PL + .3, 4.3, "y-")
    with p.cor("#B9BDBC"):
        for x in np.linspace(a, b, 5):
            bx(p, "metal_pintado", x - .16, x + .16, YB - .16, YB + .16, 4.85, d)
        bx(p, "metal_pintado", a, b, YB - .16, YB + .16, 9.0, 9.2)
    with p.como("Vidro"):
        for i in range(4):
            x = a + 8 * i
            for q in ((x, x + 3, 4.85, 9.1), (x + 5, x + 8, 4.85, 9.1), (x + 3, x + 5, 6.3, 9.1)):   # postigo no meio
                vira(p, VID, [(q[0], YB, q[2]), (q[1], YB, q[2]), (q[1], YB, q[3]), (q[0], YB, q[3])], Y)
    with p.como("Placa"):
        placa_f(p, "bilheteria2", -50, YB + .55, 12.9, 24, esp=.25)
        placa_f(p, "horarios", -62.5, YB - 11.6, 8.6, 6.4, esp=.1)
        placa_f(p, "tarifa", -50, YB - 11.6, 8.6, 6.4, esp=.1)
        placa_f(p, "cartaz_gato", -38, YB - 11.6, 8.4, 3.4, esp=.08)
        placa_f(p, "lanchonete2", 50, YB + .55, 13.9, 26, esp=.25)
        placa_f(p, "sanitarios", -84.5, YB + .5, 11.4, 9.4, esp=.2)
        placa_f(p, "guarda_volumes", 84.5, YB + .5, 11.9, 13, esp=.2)
    # balcão da lanchonete, prateleiras e vitrine de salgados
    a, b, c, d = LAN
    with p.cor("#8A3A2C"):
        bx(p, "madeira_pintada", a, b, YB + .3, YB + .55, PL, 4.5, "y- z-")
    with p.cor("#E3DAC2"):
        bx(p, "granilite", a - .2, b + .2, YB - 1.4, YB + 1.7, 4.5, 4.85, "", .06)
    for k in range(3):
        with p.cor("#6E4B32"):
            bx(p, "madeira_velha", a + 1, b - 1, YB - 11.9, YB - 10.4, 5.4 + 2.2 * k, 5.6 + 2.2 * k)
        for j in range(5):
            n = ("prat_garrafa", "prat_lata2", "prat_caixa2", "prat_saco", "prat_lata")[(j + k) % 5]
            if n in PLACAS:
                x0 = a + 1.4 + 5.9 * j
                h = 5.6 / PLACAS[n][4]
                sinal(p, n, (x0 + 5.6, YB - 10.5, 5.62 + 2.2 * k), (x0, YB - 10.5, 5.62 + 2.2 * k), (x0, YB - 10.5, 5.62 + 2.2 * k + min(1.8, h)), (x0 + 5.6, YB - 10.5, 5.62 + 2.2 * k + min(1.8, h)))
    with p.cor("#C9CDCB"):
        bx(p, "inox", 39, 49, YB - 1.1, YB + 1.0, 4.85, 5.1)
        bx(p, "inox", 39, 49, YB - 1.1, YB + .2, 6.7, 6.8)
    with p.como("LuzTeto"), p.cor("#FFD9A0"):
        bx(p, "luz", 39.4, 48.6, YB - .5, YB - .3, 6.6, 6.7, "z+")
    r = p.r
    for k in range(14):                                      # coxinhas e pães
        with p.cor(("#B8742E", "#C98A3E", "#D9A861")[k % 3]):
            p.torno("papelao", [(0, 0), (.34, .06), (.36, .3), (.14, .62), (0, .7)], (39.8 + .66 * k, YB - .2 + r.uniform(-.35, .35), 5.1), Z, 7)
    with p.como("Vidro"):
        vira(p, VID, [(39, YB + 1.0, 5.1), (49, YB + 1.0, 5.1), (49, YB + .2, 6.7), (39, YB + .2, 6.7)], (0, 1, .5))
    # guarda-volumes: 24 portinhas
    a, b, c, d = GV
    reveste(p, "azulejo_verde", a, b, PL, d, YB + .27, 4)
    with p.cor("#4B6A70"):
        bx(p, "metal_pintado", a, b, YB - 4, YB - .8, PL, d - .4, "z-")
    for i in range(8):
        for j in range(3):
            x, z = a + .15 + 2.36 * i, PL + .3 + 2.72 * j
            with p.cor(("#2B6E8C", "#C98A2E", "#8A3A2C", "#2B6E8C")[(i * 5 + j * 3) % 4]):
                bx(p, "metal_pintado", x, x + 2.1, YB - .82, YB - .7, z, z + 2.5, "y-", .04)
            with p.cor("#22282A"):
                bx(p, "metal_pintado", x + 1.6, x + 1.85, YB - .7, YB - .62, z + 1.0, z + 1.4, "y-")
                for q in (.35, .55, .75):
                    bx(p, "metal_pintado", x + .4, x + 1.2, YB - .7, YB - .685, z + 1.5 + q, z + 1.58 + q, "y-")
    p.solido(a, b, YB - 4, YB - .5, 0, d)
    # painel do mural, no meio
    with p.cor(VT):
        bx(p, "parede", -24, 24, YB + .27, YB + 1.1, PL, 17.6, "y- z-", .08)
    with p.como("Placa"):
        placa_f(p, "mural_rota", 0, YB + 1.4, 9.6, 42, esp=.25, borda="#6E4B32")
        for n, x in (("cartaz_amigos", -29.2), ("cartaz_vagas", 29.2), ("cartaz_radio", -71.5), ("cartaz_ninguem", 70.5)):
            placa_f(p, n, x, YB + .42, 8.0, 5.0 if n != "cartaz_radio" else 4.2, esp=.08, borda="#C9CDCB")
    # pilares da frente
    for x in np.arange(-96, 97, VAO):
        with p.cor(VT):
            bx(p, "parede", x - 1.25, x + 1.25, YF - 1.1, YF + 1.1, PL - 1, 4.2, "z-", .14)
        with p.cor(CIM):
            bx(p, "concreto", x - 1.0, x + 1.0, YF - .85, YF + .85, 4.2, 17.4, "z- z+", .14)
        with p.cor(AMAR):
            bx(p, "pintura", x - 1.02, x + 1.02, YF - .87, YF + .87, 4.25, 4.75, "z- z+", .14)
        p.solido(x - 1.1, x + 1.1, YF - 1, YF + 1, 0, 17.4)
    # móveis
    for i, x in enumerate((-66, -54, -30, -18, 18, 30, 54, 66)):
        for y, g in ((-34.6, 0), (-37.4, 180)):
            p.ponto("Banco", x, y, PL, g)
    for n, x, y, g in (("Maquina", -73.0, -70.2, 0), ("Maquina", 27.0 - 54, -70.2, 0), ("Bebedouro", -85, -70.6, 0), ("Vaso", -26.5, -69.6, 0), ("Vaso", 26.5, -69.6, 40), ("Vaso", -95, -5, 80), ("Vaso", 95, -5, 20), ("Vaso", 95.4, -69, 0),
                       ("Orelhao", -95.2, -30, -90), ("Orelhao", -95.2, -26.5, -90), ("Banca", 90, -47, 90), ("Lixeira", -42, -36, 0), ("Lixeira", 42, -36, 0), ("Extintor", 32.4, -71.4, 0), ("Quadro", -94.6, -47.5, -90),
                       ("Mesa", 40, -62, 10), ("Mesa", 52, -60.5, -15), ("Mesa", 63, -62.4, 30), ("Malas", -12, -35.9, 15), ("Malas", 60, -38, 200), ("MalaA", -61, -40.2, 30), ("MalaB", 24, -34, -20), ("MalaA", 71.8, -36.4, 70),
                       ("Cavalete", -46, -28, 180), ("Cavalete2", 46, -28, 180), ("Info", 0, -52, 0), ("Radio", 3.4, -52.3, 180), ("Carrinho", -36, -58, 20)):
        p.ponto(n, x, y, PL, g)
    p.ponto("Quadrado", 0, -30, 15.0, 180)                   # painel grande de partidas
    for n, x in (("Televisao", -60), ("Televisao", 60)):
        p.ponto(n, x, -26, 16.2, 180)
    p.ponto("Relogio", -36, -26, 17.4, 180)
    p.ponto("Relogio", 36, -26, 17.4, 180)
    for k in range(12):
        p.ponto(f"Chegada{k + 1}", -13.75 + 5.5 * (k % 6), (-44.0, -39.8)[k // 6], PL)  # na frente do balcão de informações, que vai até -45.6


# ------------------------------------------------------------------------------------------------ teto e marquise
@peca("term_teto")
def teto(p):
    """Abóbada de zinco sobre treliças de ferro, com claraboia na crista, e a marquise de concreto que cobre a frente dos ônibus."""
    Ys = np.linspace(YB - 1, YF, 15)
    x0, x1 = -W - 1.2, W + 1.2
    luz_seg = (6, 7)
    # folhas de telha: um lance entre treliças de cada vez, cada um com o seu pedaço da textura, para a ferrugem não se repetir em fileiras
    desce = np.concatenate([[0], np.cumsum(np.hypot(np.diff(Ys), np.diff([arco(y) for y in Ys])))])
    cortes = [x0, *np.arange(-96 + VAO, 96, VAO), x1]
    sorte = np.array([[[p.r.random() for _ in range(4)] for _ in range(2)] for _ in cortes])

    def folhas(mat, i, d, n, escala, lado):
        a, b = Ys[i], Ys[i + 1]
        for k, (xa, xb) in enumerate(zip(cortes[:-1], cortes[1:])):
            su, sv = sorte[k, int(i > 7), lado:lado + 2]
            P = [(xa, a, arco(a) - d), (xb, a, arco(a) - d), (xb, b, arco(b) - d), (xa, b, arco(b) - d)]
            uv = np.array([(x / escala + su, desce[i + (y == b)] / escala + sv) for x, y, _ in P])
            vira(p, mat, P, n, uv=uv)

    with p.como("Telha"):
        for i, (a, b) in enumerate(zip(Ys[:-1], Ys[1:])):
            za, zb = arco(a), arco(b)
            n = uni(vec(0, (a + b) / 2 - YC, (za + zb) / 2 - ZC + RA))
            if i in luz_seg:                                 # claraboia, com montantes a cada 6
                for r, d in ((1, 0), (-1, .1)):
                    vira(p, VID, [(x0, a, za - d), (x1, a, za - d), (x1, b, zb - d), (x0, b, zb - d)], n * r)
                continue
            with p.cor("#A9B2AE"):
                folhas("zinco", i, 0, n, 15, 0)
            with p.cor("#D3D6CC"):
                folhas("teto_ondulado", i, .2, -n, 14, 2)
        with p.cor(FER):
            a, m, b = Ys[6], Ys[7], Ys[8]
            for x in np.arange(-96, 97, 6):
                for u, v in ((a, m), (m, b)):
                    p.tubo("metal_pintado", [(x, u, arco(u) - .06), (x, v, arco(v) - .06)], .11, 4, False)
            for y in (a, m, b):
                bx(p, "metal_pintado", x0, x1, y - .14, y + .14, arco(y) - .28, arco(y) + .08)
            for y in Ys[[2, 4, 10, 12]]:                     # terças
                bx(p, "metal_pintado", x0, x1, y - .12, y + .12, arco(y) - .62, arco(y) - .24)
    # treliças em arco
    with p.como("Cima"), p.cor(FER):
        for x in np.arange(-96, 97, VAO):
            A = [(x, y, arco(y, .85)) for y in Ys]
            B = [(x, y, arco(y, 3.0)) for y in Ys]
            p.tubo("metal_pintado", A, .22, 5, False)
            p.tubo("metal_pintado", B, .20, 5, False)
            for i in range(14):
                q = [A[i], B[i + 1]] if i % 2 else [B[i], A[i + 1]]
                p.tubo("metal_pintado", q, .10, 4, False)
            p.tubo("metal_pintado", [A[0], B[0]], .16, 4, False)
            p.tubo("metal_pintado", [A[-1], B[-1]], .16, 4, False)
    for i, x in enumerate(np.arange(-84, 85, VAO)):
        for y in (-18, -46, -62):
            if (i + (y == -46)) % 2 == 0 or y == -18:
                pendente(p, x, y, 19.4 if y != -46 else 21, arco(y) - .3)
    # viga da frente
    with p.como("Cima"):
        with p.cor(VT):
            bx(p, "parede", x0, x1, -3.3, -.7, 17.4, 19.7, "", .10)
            bx(p, "parede", x0, x1, YB - .8, YB + .8, 19.3, 20.0, "", .08)
        # marquise: laje em balanço, mais fina na ponta
        F, za, zb, h0, h1 = 25.0, 17.7, 19.7, 1.1, .6
        with p.cor(CIM):
            vira(p, "concreto", [(x0, -.7, za + h0), (x1, -.7, za + h0), (x1, F, zb + h1), (x0, F, zb + h1)], Z)
        with p.cor("#E9E6DC"):
            vira(p, "parede", [(x0, -.7, za), (x1, -.7, za), (x1, F, zb), (x0, F, zb)], -Z)
            for x, s in ((x0, -1), (x1, 1)):
                vira(p, "parede", [(x, -.7, za), (x, F, zb), (x, F, zb + h1), (x, -.7, za + h0)], (s, 0, 0))
        with p.cor(CIM):                                     # mísulas
            for x in np.arange(-96, 97, VAO):
                for s in (-.6, .6):
                    vira(p, "concreto", [(x + s, -1.2, 13.6), (x + s, 22, zb - .75), (x + s, 22, zb - .2), (x + s, -1.2, za)], (s, 0, 0))
                vira(p, "concreto", [(x - .6, -1.2, 13.6), (x + .6, -1.2, 13.6), (x + .6, 22, zb - .75), (x - .6, 22, zb - .75)], (0, .2, -1))
                vira(p, "concreto", [(x - .6, 22, zb - .75), (x + .6, 22, zb - .75), (x + .6, 22, zb - .2), (x - .6, 22, zb - .2)], Y)
        with p.cor(VT):
            bx(p, "parede", x0 - .3, x1 + .3, F - .1, F + .8, zb - .5, zb + 2.3, "", .08)
        with p.cor(AMAR):
            bx(p, "pintura", x0 - .32, x1 + .32, F - .12, F + .82, zb - .1, zb + .2, "z- z+", .08)
        with p.como("Placa"):
            placa_f(p, "rodoviaria", 0, F + 1.3, zb + 3.6, 54, esp=.35)
            with p.em(mov(0, -3.35, 0), rot(Z, 180)):        # letreiro virado para o saguão
                placa_f(p, "embarque", 0, 0, 18.55, 18, esp=.05)
        with p.cor(FER):
            for x in np.arange(-24, 25, 12):
                p.tubo("metal_pintado", [(x, F - 2.5, zb + .5), (x, F + .9, zb + 4.6)], .14, 4)
    for x in np.arange(-84, 85, VAO):
        lampada(p, x, 9, 18.42, 7)
        lampada(p, x, 20, 19.28, 7)
    p.solido(x0, x1, -1, F, 17.6, 20.5, tipo="leve")


# ------------------------------------------------------------------------------------------------ uma plataforma (24 de largura)
@peca("term_baia")
def baia(p):
    """Uma plataforma: degrau de embarque, doze lugares marcados, corrimão de fila, painel da sala, vaga do ônibus e ilha."""
    m = VAO / 2
    with p.cor("#BDB6A6"):
        p.chao("cimento", -m, m, -15.5, 0, PL)
        vira(p, "cimento", [(-m, 0, 0), (m, 0, 0), (m, 0, PL), (-m, 0, PL)], Y)
    with p.cor(AMAR):
        p.chao("pintura", -m, m, -15.5, -14.9, PL + .02)
        p.chao("pintura", -m, m, -.7, -.15, PL + .02)
        vira(p, "pintura", [(-m, .03, .45), (m, .03, .45), (m, .03, PL - .05), (-m, .03, PL - .05)], Y)
    # degrau de embarque, listrado na frente
    x, y0, y1, h = 11.2, -8.7, -4.3, 1.4
    with p.cor("#8E9698"):
        p.chao("chapa_xadrez", -x, x, y0, y1, PL + h)
    with p.cor("#22211F"):
        for P, n in (([(-x, y0, PL), (x, y0, PL), (x, y0, PL + h), (-x, y0, PL + h)], -Y), ([(-x, y1, PL), (x, y1, PL), (x, y1, PL + h), (-x, y1, PL + h)], Y),
                     ([(-x, y0, PL), (-x, y1, PL), (-x, y1, PL + h), (-x, y0, PL + h)], -X), ([(x, y0, PL), (x, y1, PL), (x, y1, PL + h), (x, y0, PL + h)], X)):
            vira(p, "metal_pintado", P, n)
    with p.cor(AMAR):
        for k in range(14):
            a = -x + .1 + 1.6 * k
            vira(p, "pintura", [(a, y0 - .02, PL + .12), (a + .8, y0 - .02, PL + .12), (min(x, a + 1.5), y0 - .02, PL + h - .12), (min(x, a + .7), y0 - .02, PL + h - .12)], -Y)
        bx(p, "pintura", -x, x, y0 - .03, y0 + .22, PL + h - .02, PL + h + .03)
    p.solido(-x, x, y0, y1, PL, PL + h)
    # doze lugares: seis na frente, seis no degrau, do meio para as pontas
    i = 0
    for y, z in ((-11.7, PL), (-6.5, PL + h)):
        for a in (-1.9, 1.9, -5.7, 5.7, -9.5, 9.5):
            i += 1
            with p.cor(BRAN if z > PL else AMAR):
                risco(p, arco2(a, y, 1.36, 0, 360, 14)[:-1], .26, z + .035, fechado=True)
            p.ponto(f"Marca{i}", a, y, z, 180)
    # corrimão de fila na divisa da direita
    for y in (-14.4, -10.9, -7.4, -3.9):
        with p.cor("#C9CDCB"):
            p.torno("inox", [(.62, 0), (.6, .12), (.14, .2), (.13, 3.3), (.2, 3.34), (.2, 3.5), (0, 3.56)], (m, y, PL), Z, 10)
    with p.cor(VT):
        for z in (3.05, 1.9):
            bx(p, "lona", m - .03, m + .03, -14.4, -3.9, PL + z, PL + z + .3)
    p.solido(m - .2, m + .2, -14.6, -3.2, PL, PL + 3.6)
    # painel da sala: caixa preta pendurada na viga
    with p.cor("#23282A"):
        bx(p, "metal_pintado", -5.9, 9.7, -4.3, -3.5, 12.7, 16.5, "", .10)
    with p.cor("#0E1112"):
        vira(p, "plastico_bege", [(-5.6, -4.33, 13.0), (9.4, -4.33, 13.0), (9.4, -4.33, 16.2), (-5.6, -4.33, 16.2)], -Y)
    for q in (-8.6, -4.2, 8.0):
        p.tubo("ferro", [(q, -3.0, 17.5), (q, -3.9, 17.2), (q, -3.9, 16.4)], .09, 4, False)
    p.ponto("Painel", 1.9, -4.36, 14.6, 180)
    # vaga
    with p.cor("#B4B0A6"):
        p.chao("concreto", -8.8, 8.8, 0, 53, ZA + .03)
    with p.cor(AMAR):
        for s in (-1, 1):
            p.chao("pintura", s * 8.6 - .2, s * 8.6 + .2, 0, 53, ZF + .03)
        p.chao("pintura", -8.8, 8.8, 52.6, 53, ZF + .03)
        for s in (-1, 1):                                    # batente das rodas
            bx(p, "pintura", s * 2.5, s * 5.9, 1.3, 2.1, .0, .85, "z-", .12)
    with p.cor("#22211F"):
        for s in (-1, 1):
            for k in (0, 1):
                bx(p, "pintura", s * (3.2 + 1.5 * k), s * (3.8 + 1.5 * k), 1.27, 2.13, .0, .88, "z-", .12)
    # ilha entre os ônibus
    with p.cor("#A7A296"):
        prisma(p, "cimento", [(m - 1.9, 0), (m + 1.9, 0)] + arco2(m, 44, 1.9, 0, 180, 8), 0, .6)
    with p.cor(AMAR):
        for s in (-1, 1):
            vira(p, "pintura", [(m + s * 1.92, 0, .22), (m + s * 1.92, 44, .22), (m + s * 1.92, 44, .55), (m + s * 1.92, 0, .55)], (s, 0, 0))
        for y in (30, 43.6):
            p.torno("metal_pintado", [(.42, 0), (.4, 2.9), (.3, 3.15), (0, 3.2)], (m, y, .6), Z, 10)
    with p.cor("#22211F"):
        for y in (30, 43.6):
            for z in (1.2, 2.2):
                p.torno("metal_pintado", [(.44, 0), (.43, .4)], (m, y, .6 + z), Z, 10)
    p.solido(m - 1.9, m + 1.9, 0, 45.8, -1, .6, tipo="chao")
    p.solido(-6.3, 6.3, 3.2, 50.9, 0, 12)                    # o ônibus parado
    p.ponto("Onibus", 0, 27.2, 0, 180)
    p.ponto("Volta", 0, -21.5, PL, 0)
    p.ponto("Aviso", 0, -15.0, PL + 3.4, 180)


def _num(k):
    @peca(f"term_num{k}")
    def numero(p):
        """Número da plataforma: pintado no chão e na placa ao lado do painel."""
        with p.cor(AMAR):
            algarismo(p, k, 0, -20.0, 5.0, PL + .03, .72)
            risco(p, arco2(0, -20.0, 4.0, 0, 360, 28)[:-1], .3, PL + .03, fechado=True)
        with p.como("Placa"), p.em(rot(Z, 180)):
            placa_f(p, f"plat{k}", 8.0, 4.3, 14.6, 3.7, esp=.4, borda="#23282A")
    return numero


for _k in range(1, 9):
    _num(_k)


# ------------------------------------------------------------------------------------------------ pátio
@peca("term_patio")
def patio(p):
    """Asfalto de manobra, setas, muro com grade, guarita e os dois portões para a rua."""
    X0, X1, Y1 = -134.0, 134.0, 118.0
    p.chao("asfalto", X0, X1, 0, Y1, ZA)
    with p.cor("#9A968C"):
        for s in (-1, 1):
            p.chao("cimento", *sorted((s * 98, s * 134)), -86, 0, ZA)
    with p.cor(BRAN):
        for x, s in ((-87, 1), (97, 1), (-97, -1), (87, -1)):  # nos portões: quem sai fica à direita, quem entra também
            p.chao("pintura", x - .6, x + .6, *sorted((99 - 4 * s, 99 + 2 * s)), ZF)
            vira(p, "pintura", [(x - 2.4, 99 + 2 * s, ZF), (x + 2.4, 99 + 2 * s, ZF), (x, 99 + 6.6 * s, ZF)], Z)
        for x in np.arange(-117, 100, 9):                     # a rua do pátio, atrás dos ônibus parados
            p.chao("pintura", x - 2.2, x + 2.2, 74.8, 75.2, ZF)
        for k in range(12):                                  # faixa de pedestres até a calçada
            p.chao("pintura", 104.6, 113.4, 4 + 9 * k, 7.6 + 9 * k, ZF)
    # muros laterais e do fundo
    with p.cor("#D9CDAE"):
        for s in (-1, 1):
            bx(p, "parede", s * 134, s * 133, -86, Y1, 0, 5.6, "z-")
        for a, b in ((-134, -112), (-72, 72), (112, 134)):
            bx(p, "parede", a, b, Y1 - 1, Y1, 0, 3.6, "z-")
    with p.cor(VT):
        for s in (-1, 1):
            bx(p, "parede", s * 134.1, s * 132.9, -86, Y1, 5.6, 6.0)
            bx(p, "parede", s * 134.02, s * 132.98, -86, Y1, 0, 1.5, "z- z+")
        for a, b in ((-134, -112), (-72, 72), (112, 134)):
            bx(p, "parede", a, b, Y1 - 1.1, Y1 + .1, 3.6, 4.0)
    with p.em(mov(0, Y1 - .5, 0)):
        for a, b in ((-134, -112), (-72, 72), (112, 134)):
            grade(p, a, b, 4.0, 8.2, 0, 1.5, FER, .09)
    for a, b in ((-134, -112), (-72, 72), (112, 134)):
        p.solido(a, b, Y1 - 1.1, Y1 + .1, 0, 12)
    for s in (-1, 1):
        p.solido(*sorted((s * 134, s * 133)), -86, Y1, 0, 14)
        # portões: pilares, cancela levantada
        for x in (s * 72, s * 112):
            with p.cor(VT):
                bx(p, "parede", x - 1.4, x + 1.4, Y1 - 2, Y1 + 1, 0, 11, "z-", .12)
            with p.cor(CR):
                bx(p, "cimento", x - 1.7, x + 1.7, Y1 - 2.3, Y1 + 1.3, 11, 11.6, "", .08)
            p.solido(x - 1.4, x + 1.4, Y1 - 2, Y1 + 1, 0, 12)
        with p.em(mov(s * 74.6, Y1 - .5, 0)):
            with p.cor(AMAR):
                bx(p, "metal_pintado", -.9, .9, -.8, .8, 0, 4.0, "z-", .08)
            with p.em(mov(0, 0, 3.7), rot(Y, -s * 24)):
                for k in range(12):
                    with p.cor("#B3231B" if k % 2 else "#EDEAE0"):
                        bx(p, "metal_pintado", -.22, .22, -.2, .2, 2.6 * k, 2.6 * k + 2.6, "z-" if k else "")
        p.solido(*sorted((s * 73, s * 111)), Y1 - .8, Y1 - .2, 0, 14)                   # o portão não deixa sair a pé
    with p.como("Placa"):
        with p.em(mov(-92, Y1 - .5, 0), rot(Z, 180)):
            placa_f(p, "so_onibus", 26.5, .9, 7.6, 4.4, esp=.1)
    # guarita entre os portões
    with p.em(mov(38, Y1 - 8, 0)):
        with p.cor(CR):
            for P, n in (([(-4, 3.4, 0), (4, 3.4, 0), (4, 3.4, 4), (-4, 3.4, 4)], Y), ([(-4, -3.4, 0), (4, -3.4, 0), (4, -3.4, 4), (-4, -3.4, 4)], -Y),
                         ([(-4, -3.4, 0), (-4, 3.4, 0), (-4, 3.4, 4), (-4, -3.4, 4)], -X), ([(4, -3.4, 0), (4, 3.4, 0), (4, 3.4, 4), (4, -3.4, 4)], X)):
                vira(p, "parede", P, n)
        with p.cor(FER):
            for x in (-4, 4):
                for y in (-3.4, 3.4):
                    bx(p, "metal_pintado", x - .18, x + .18, y - .18, y + .18, 4, 9.2)
            bx(p, "metal_pintado", -4.1, 4.1, -3.5, 3.5, 3.9, 4.15)
        with p.como("Vidro"):
            for P, n in (([(-4, 3.4, 4), (4, 3.4, 4), (4, 3.4, 9.2), (-4, 3.4, 9.2)], Y), ([(-4, -3.4, 4), (4, -3.4, 4), (4, -3.4, 9.2), (-4, -3.4, 9.2)], -Y),
                         ([(-4, -3.4, 4), (-4, 3.4, 4), (-4, 3.4, 9.2), (-4, -3.4, 9.2)], -X), ([(4, -3.4, 4), (4, 3.4, 4), (4, 3.4, 9.2), (4, -3.4, 9.2)], X)):
                vira(p, VID, P, n)
        with p.cor(CIM):
            bx(p, "concreto", -5.4, 5.4, -4.8, 4.8, 9.2, 9.9, "", .10)
        lampada(p, 0, 0, 9.2, 3)
        p.solido(-4.2, 4.2, -3.6, 3.6, 0, 9.9)


@peca("term_poste")
def poste_patio(p):
    """Poste alto do pátio, com duas pétalas de luz."""
    with p.cor("#B9B4A8"):
        p.torno("concreto", [(.95, 0), (.95, .7), (.62, .8), (.36, 27), (0, 27)], (0, 0, 0), Z, 10)
    for s in (-1, 1):
        with p.cor("#7C8486"):
            p.tubo("metal_pintado", [(0, 0, 26), (s * 1.6, 0, 27.4), (s * 4.6, 0, 27.9)], .16, 6)
            bx(p, "metal_pintado", s * 4.2, s * 7.4, -.85, .85, 27.6, 28.2, "", .10)
        with p.como("LuzPoste"), p.cor("#FFDFA6"):
            bx(p, "luz", s * 4.6, s * 7.1, -.6, .6, 27.5, 27.6, "z+")
        p.ponto("Lampada", s * 5.8, 0, 26.6)
    p.solido(-.9, .9, -.9, .9, 0, 27)


# ------------------------------------------------------------------------------------------------ painel grande, televisão, relógio
@peca("term_painel")
def painel_grande(p):
    """Painel de partidas com as oito salas, pendurado no meio do saguão. O jogo escreve no ponto Tela."""
    with p.cor("#23282A"):
        bx(p, "metal_pintado", -20.6, 20.6, -.75, .5, 0, 8.6, "", .14)
    with p.cor("#0E1112"):
        vira(p, "plastico_bege", [(-20, .53, .5), (20, .53, .5), (20, .53, 8.1), (-20, .53, 8.1)], Y)
    with p.cor(AMAR):
        bx(p, "pintura", -20.62, 20.62, -.77, .52, 8.15, 8.35, "z- z+", .14)
        bx(p, "pintura", -20.62, 20.62, -.77, .52, .25, .45, "z- z+", .14)
    with p.cor(VT):
        bx(p, "metal_pintado", -19.6, 19.6, -.86, -.74, .9, 7.7, "y+", .05)
    with p.como("Placa"), p.em(rot(Z, 180)):                 # o verso, que se vê das plataformas
        placa_f(p, "rodoviaria", 0, .95, 4.3, 37, esp=.06)
    for x in (-18, -6, 6, 18):
        p.tubo("ferro", [(x, 0, 8.5), (x, 0, 15.4)], .10, 5, False)
    p.ponto("Tela", 0, .56, 4.3)


@peca("term_tv")
def televisao(p):
    """Televisão de tubo num suporte de teto, com o plantão do tempo."""
    with p.cor("#2B2A28"):
        bx(p, "plastico_bege", -2.7, 2.7, -1.0, .6, 0, 3.9, "", .14)
        p.caixa("plastico_bege", -1.7, 1.7, -2.4, -1.0, .5, 3.3, .3, "y+")
    with p.como("Tela"):
        placa_f(p, "tv_boletim", 0, .66, 1.98, 4.7, 3.0, esp=.04, borda="#15120F")
    p.tubo("ferro", [(0, -.8, 3.8), (0, -.8, 8.2)], .14, 6, False)
    with p.cor("#C9CDCB"):
        for k in range(2):
            bx(p, "plastico_bege", 2.2 - .5 * k, 2.4 - .5 * k, .6, .68, .15, .3)


@peca("term_relogio")
def relogio(p):
    """Relógio de duas faces, preso no teto. Parou quando o vento chegou."""
    with p.cor(VT):
        p.torno("metal_pintado", [(0, -.42), (1.75, -.42), (1.85, -.3), (1.85, .3), (1.75, .42), (0, .42)], (0, 0, 0), Y, 24)
    p.tubo("ferro", [(0, 0, 1.8), (0, 0, 8)], .12, 6, False)
    for g in (0, 180):
        with p.em(rot(Z, g)):
            u0, v0, u1, v1 = PLACAS["relogio"][:4]
            n = 24
            for k in range(n):
                a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
                q = [(0, 0), (math.cos(a), math.sin(a)), (math.cos(b), math.sin(b))]
                P = np.array([(-1.62 * x, .46, 1.62 * y) for x, y in q])
                uv = np.array([(u0 + (u1 - u0) * (.5 + .485 * x), v0 + (v1 - v0) * (.5 + .485 * y)) for x, y in q])
                vira(p, "placas2", P, Y, uv=uv)
            with p.cor("#1D1F20"):
                for a, l, w in ((-62, .78, .075), (134, 1.2, .05)):
                    with p.em(mov(0, .47, 0), rot(Y, a)):
                        bx(p, "plastico_bege", -w, w, 0, .04, -.2, l, "y-")


# ------------------------------------------------------------------------------------------------ malas, vaso, balcão, cavalete
def mala(p, l, e, h, tom, cinta=None, z=0.0):
    """Mala em pé: corpo arredondado, zíper, alça e rodinhas."""
    with p.cor(tom):
        p.macia("tecido_cortina", -l / 2, l / 2, -e / 2, e / 2, z + .18, z + h, r=.22, estufa=.05, meio=2)
    with p.cor("#22211F"):
        for s in (-1, 1):
            bx(p, "borracha", s * (l / 2 - .5), s * (l / 2 - .2), -e / 2 + .1, e / 2 - .1, z, z + .24)
        volta(p, "borracha", ret(-l / 2 - .02, l / 2 + .02, -.05, .05), z + h * .1, [(0, 0), (.08, .02), (.16, 0)], True)
        p.tubo("borracha", [(-.45, 0, z + h - .05), (-.4, 0, z + h + .28), (.4, 0, z + h + .28), (.45, 0, z + h - .05)], .08, 6)
    if cinta:
        with p.cor(cinta):
            for s in (-1, 1):
                bx(p, "lona", s * l * .26 - .13, s * l * .26 + .13, -e / 2 - .07, e / 2 + .07, z + .16, z + h + .04)


@peca("mala_a")
def mala_a(p):
    mala(p, 2.3, 1.05, 3.0, "#8A3A2C", "#C9A05A")
    p.solido(-1.15, 1.15, -.5, .5, 0, 3.0)


@peca("mala_b")
def mala_b(p):
    mala(p, 1.9, .9, 2.5, "#2B5A6E")
    with p.em(mov(1.9, .3, 0), rot(Z, 35)):
        mala(p, 1.5, .8, 1.7, "#B98A35", "#5A3A22")
    p.solido(-1, 1, -.45, .45, 0, 2.5)


@peca("carrinho_malas")
def carrinho_malas(p):
    """Carrinho de bagagem de duas rodas grandes, carregado e amarrado."""
    with p.cor("#B3392B"):
        for y in (-1.4, 1.4):
            p.tubo("metal_pintado", [(-3.4, y, 1.1), (3.2, y, 1.1), (3.6, y, 1.5), (3.6, y, 4.6), (4.1, y, 5.1)], .13, 6)
        for x in np.arange(-3.2, 3.3, 1.3):
            bx(p, "metal_pintado", x - .1, x + .1, -1.4, 1.4, 1.02, 1.18)
        for z in (2.6, 3.8):
            bx(p, "metal_pintado", 3.52, 3.68, -1.4, 1.4, z - .08, z + .08)
        p.tubo("metal_pintado", [(4.1, -1.4, 5.1), (4.1, 1.4, 5.1)], .13, 6)
    with p.cor("#22211F"):
        for x, r in ((1.6, .95), (-2.8, .55)):
            for y in (-1.75, 1.75):
                p.torno("borracha", [(r * .7, -.14), (r, -.14), (r, .14), (r * .7, .14)], (x, y, r), Y, 14)
    with p.cor("#9AA0A0"):
        for x, r in ((1.6, .95), (-2.8, .55)):
            for y in (-1.75, 1.75):
                p.torno("metal_pintado", [(0, -.1), (r * .7, -.1), (r * .7, .1), (0, .1)], (x, y, r), Y, 14)
    for x, y, g, l, e, h, t, c in ((-2.1, -.1, 90, 2.4, 1.3, 2.9, "#8A3A2C", "#C9A05A"), (-.5, .1, 88, 2.3, 1.2, 3.4, "#2B5A6E", None), (.9, 0, 92, 2.5, 1.1, 2.6, "#4E5B3A", "#B9B08A"), (2.3, .1, 90, 2.0, 1.1, 3.0, "#5A3A22", None)):
        with p.em(mov(x, y, 1.2), rot(Z, g)):
            mala(p, l, e, h, t, c)
    papelao(p, -1.7, .7, -1.0, .9, 4.65, 5.9)
    p.solido(-3.5, 3.9, -1.5, 1.5, 0, 4.6)


@peca("vaso_planta")
def vaso(p):
    """Vaso de cimento com uma palmeirinha de saguão."""
    with p.cor("#C9C2B0"):
        p.torno("cimento", [(1.0, 0), (1.05, .2), (1.35, 1.9), (1.5, 1.95), (1.5, 2.25), (1.3, 2.25), (1.25, 1.95), (0, 1.95)], (0, 0, 0), Z, 14)
    for k in range(9):
        a, h = math.radians(40 * k + p.r.uniform(-9, 9)), p.r.uniform(2.6, 4.2)
        d = vec(math.cos(a), math.sin(a), 0)
        q = vec(-math.sin(a), math.cos(a), 0)
        L = [d * (.15 + 1.9 * t * t + .5 * t) + vec(0, 0, 1.9 + h * (1.55 * t - .72 * t * t)) for t in np.linspace(0, 1, 6)]
        lar = [.05, .42, .62, .60, .40, .04]
        for i in range(5):
            Q = [L[i] - q * lar[i], L[i] + q * lar[i], L[i + 1] + q * lar[i + 1], L[i + 1] - q * lar[i + 1]]
            uv = np.array([(.02, .1 + .16 * i), (.48, .1 + .16 * i), (.48, .26 + .16 * i), (.02, .26 + .16 * i)])
            n = [uni(vec(*(v - vec(0, 0, 1.4)))) for v in Q]
            with p.cor(("#6E9A4E", "#7FA95A", "#5F8A46")[k % 3]):
                p.poly("palma", Q, n=np.array(n), uv=uv)
                p.poly("palma", Q[::-1], n=np.array(n[::-1]), uv=uv[::-1])
    p.solido(-1.3, 1.3, -1.3, 1.3, 0, 2.2)


@peca("balcao_info")
def balcao_info(p):
    """Balcão de informações redondo, com tampo de granilite."""
    P = arco2(0, 0, 6.2, 20, 160, 14)
    with p.cor(VT):
        G = [[(x, y, z) for z in (0, 3.6)] for x, y in P]
        p.malha("madeira_pintada", G)
        G = [[(x * .86, y * .86, z) for z in (0, 3.6)] for x, y in P]
        p.malha("madeira_pintada", G, inverte=True)
    with p.cor("#E3DAC2"):
        for (a, b), (c, d) in zip(P[:-1], P[1:]):
            for z, r in ((3.85, 1), (3.55, -1)):
                vira(p, "granilite", [(a * .82, b * .82, z), (a * 1.05, b * 1.05, z), (c * 1.05, d * 1.05, z), (c * .82, d * .82, z)], (0, 0, r))
            vira(p, "granilite", [(a * 1.05, b * 1.05, 3.55), (c * 1.05, d * 1.05, 3.55), (c * 1.05, d * 1.05, 3.85), (a * 1.05, b * 1.05, 3.85)], (a + c, b + d, 0))
            vira(p, "granilite", [(a * .82, b * .82, 3.55), (c * .82, d * .82, 3.55), (c * .82, d * .82, 3.85), (a * .82, b * .82, 3.85)], (-a - c, -b - d, 0))
    for (x, y), n in ((P[0], (.342, -.94, 0)), (P[-1], (-.342, -.94, 0))):  # as duas pontas do arco
        with p.cor(VT):
            vira(p, "madeira_pintada", [(x, y, 0), (x * .86, y * .86, 0), (x * .86, y * .86, 3.6), (x, y, 3.6)], n)
        with p.cor("#E3DAC2"):
            vira(p, "granilite", [(x * 1.05, y * 1.05, 3.55), (x * .82, y * .82, 3.55), (x * .82, y * .82, 3.85), (x * 1.05, y * 1.05, 3.85)], n)
    with p.como("Placa"):
        placa_f(p, "informacoes", 0, 6.36, 2.0, 5.4, esp=.1)
    p.solido(-5.9, 5.9, 2.0, 6.4, 0, 3.8)


def _cav(chave, frente, tras):
    @peca(chave)
    def cavalete_cartaz(p):
        """Cavalete de calçada com um cartaz de cada lado."""
        for g, n in ((0, frente), (180, tras)):
            with p.em(rot(Z, g), mov(0, .95, 0), rot(X, 12)):
                with p.cor("#6E4B32"):
                    bx(p, "madeira_velha", -1.75, 1.75, -.14, 0, .1, 5.0, "", .05)
                placa_f(p, n, 0, .05, 2.75, 3.2, esp=.03, borda="#6E4B32")
        p.solido(-1.8, 1.8, -.9, .9, 0, 4.9)
    return cavalete_cartaz


_cav("cavalete_a", "cartaz_amigos", "cartaz_ninguem")
_cav("cavalete_b", "cartaz_vagas", "cartaz_amigos")
