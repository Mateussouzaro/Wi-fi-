"""lb_fazenda.py — a fazenda do Vale do Sossego (parada do km 17, estrada da esquerda): casa de varanda, celeiro, poço, horta, curral e galinheiro.
Mesma convenção de lb_lugares: frente em y = 0, fundo até -100, 200 de largura; o ônibus para no ponto Onibus. Story: LASTBUS-ROCA"""
from lb_lugares import *
from lb_roca import *
from lb_rural import cerca, tufo, pedra

MAD, MAD2, MAD3 = "#D6B68C", "#8F6C4C", "#C4A078"
AZULF, CALF = "#3F6E9A", "#EFE8D8"


def tabuado(p, eixo, fixo, a, b, z0, z1, vaos=(), fora=1, tom=MAD3, esp=.36, passo=1.6, col=True, mat="tabua", parte=None):
    """Parede de tábuas em pé, com frestas e tamanhos desiguais. vaos [(a, b, z0, z1)]. Duas faces (vê-se de dentro)."""
    r = random.Random(int(abs(fixo) * 7 + abs(a) * 3))
    A = [mov(0, fixo, 0)] if eixo == "x" else [mov(fixo, 0, 0), rot(Z, 90)]
    with p.em(*A), p.cor(tom), p.como(parte or p.parte):
        n = max(1, int(round((b - a) / passo)))
        for k in range(n):
            u0, u1 = a + (b - a) * k / n + .03, a + (b - a) * (k + 1) / n - .03
            m = (u0 + u1) / 2
            faixas = [(z0 + r.uniform(0, .12), z1 + r.uniform(-.18, .08))]
            for v in vaos:
                if v[0] - .05 < m < v[1] + .05:
                    faixas = [q for f in faixas for q in ((f[0], min(f[1], v[2])), (max(f[0], v[3]), f[1])) if q[1] - q[0] > .25]
            d = r.uniform(-.05, .05)
            for q0, q1 in faixas:
                for y, s in ((esp / 2 + d, 1), (-esp / 2 + d, -1)):
                    vira(p, mat, [(u0, y, q0), (u1, y, q0), (u1, y, q1), (u0, y, q1)], (0, s, 0), uv=np.array([(q0 / 5, u0 / 5 + k * .37), (q0 / 5, u1 / 5 + k * .37), (q1 / 5, u1 / 5 + k * .37), (q1 / 5, u0 / 5 + k * .37)]))
        if col:
            xs = sorted({a, b, *[v[k] for v in vaos for k in (0, 1)]})
            for x0, x1 in zip(xs[:-1], xs[1:]):
                q = [v for v in vaos if v[0] < (x0 + x1) / 2 < v[1]]
                if not q:
                    p.solido(x0, x1, -.3, .3, z0 - .2, z1)
                else:
                    if q[0][2] > z0 + .1:
                        p.solido(x0, x1, -.3, .3, z0 - .2, q[0][2])
                    if q[0][3] < z1 - .5:
                        p.solido(x0, x1, -.3, .3, q[0][3], z1)


def folha(p, w, h, tom, mat="madeira_pintada", trava=True):
    """Folha de porta ou janela de tábua: de x 0 a w, z 0 a h, espessura em y 0 +- .1. Travessas em Z na frente (+y)."""
    with p.cor(tom):
        n = max(2, int(round(w / .75)))
        for k in range(n):
            bx(p, mat, w * k / n + .02, w * (k + 1) / n - .02, -.08, .08, 0, h)
        if trava:
            for z in (h * .12, h * .82):
                bx(p, mat, .06, w - .06, .08, .18, z, z + .34, "y-")
            if h > 4:
                a, b = (.2, h * .12 + .34), (w - .2, h * .82)
                d = .17
                vira(p, mat, [(a[0], .15, a[1]), (a[0] + 2 * d, .15, a[1]), (b[0], .15, b[1]), (b[0] - 2 * d, .15, b[1])], Y)


def janela_roca(p, eixo, fixo, a, b, z0, z1, fora=1, tom=AZULF, abre=(112, 100)):
    """Janela de duas folhas de madeira abertas para fora, com peitoril. O vão já está na parede2."""
    A = [mov(0, fixo, 0)] if eixo == "x" else [mov(fixo, 0, 0), rot(Z, 90)]
    s = fora if eixo == "x" else -fora
    with p.em(*A, *([] if s > 0 else [rot(Z, 180)])):
        if s < 0:
            a, b = -b, -a
        y, m = E / 2 + .04, (b - a) / 2
        with p.em(mov(a, y, z0), rot(Z, abre[0])):
            folha(p, m - .04, z1 - z0, tom)
        with p.em(mov(b, y, z0), rot(Z, -abre[1]), esc(-1, 1, 1)):
            folha(p, m - .04, z1 - z0, tom)
        with p.cor("#D8D0BE"):
            bx(p, "cimento", a - .35, b + .35, -E / 2 - .2, E / 2 + .35, z0 - .22, z0 + .02, "", .04)


def bulbo(p, x, y, z, teto):
    """Lâmpada pendurada no fio. O jogo põe a luz no ponto Lampada."""
    with p.cor("#33302C"):
        p.tubo("plastico_bege", [(x, y, teto), (x, y, z + .55)], .035, 3, False)
        p.torno("plastico_bege", [(.16, .25), (.18, .55), (.06, .62)], (x, y, z), Z, 8)
    with p.como("LuzTeto"), p.cor("#FFE2A8"):
        p.torno("luz", [(0, -.36), (.22, -.24), (.30, 0), (.20, .20), (.13, .28)], (x, y, z), Z, 9)
    p.ponto("Lampada", x, y, z - .7)


def cerca_tabua(p, x0, x1, y, passo=8.0, h=4.6, sem=(), tom=CALF, eixo="x", solto=0):
    """Cerca de curral: mourões e três tábuas pintadas de cal."""
    A = [mov(0, y, 0)] if eixo == "x" else [mov(y, 0, 0), rot(Z, 90)]
    with p.em(*A):
        n = max(1, int(round((x1 - x0) / passo)))
        X_ = [x0 + (x1 - x0) * k / n for k in range(n + 1)]
        aberto = lambda x: any(a < x < b for a, b in sem)
        with p.cor(MAD2):
            for x in X_:
                if not aberto(x):
                    bx(p, "tabua", x - .3, x + .3, -.3, .3, 0, h + p.r.uniform(.1, .5), "z-", .06)
        with p.cor(tom):
            for a, b in zip(X_[:-1], X_[1:]):
                if aberto((a + b) / 2):
                    continue
                for k in range(3):
                    z, d = 1.0 + 1.45 * k, p.r.uniform(-.10, .10)
                    cai = 1.0 if solto and p.r.random() < solto else 0
                    vira(p, "madeira_pintada", [(a, .36, z + d), (b, .36, z - d - cai), (b, .36, z - d - cai + .7), (a, .36, z + d + .7)], Y)
                    vira(p, "madeira_pintada", [(a, .22, z + d), (b, .22, z - d - cai), (b, .22, z - d - cai + .7), (a, .22, z + d + .7)], -Y)
                    vira(p, "madeira_pintada", [(a, .36, z + d + .7), (b, .36, z - d - cai + .7), (b, .22, z - d - cai + .7), (a, .22, z + d + .7)], Z)
                p.solido(a, b, -.3, .4, 0, h)


@peca("porteira")
def porteira(p):
    """Porteira de cinco tábuas, aberta, com mourões grossos. Vão de 14 em x (−7 a 7)."""
    with p.cor(MAD2):
        for s in (-1, 1):
            p.tubo("tabua", [(s * 7.4, 0, -.3), (s * 7.4, 0, 6.6)], .55, 9, raios=[.62, .52])
            p.solido(s * 7.4 - .55, s * 7.4 + .55, -.55, .55, 0, 6.6)
    with p.em(mov(-6.8, .2, .55), rot(Z, 78)):
        with p.cor(CALF):
            for k in range(5):
                bx(p, "madeira_pintada", 0, 12.6, -.10, .10, .95 * k, .95 * k + .52, "", .03)
            for x in (.1, 6.0, 12.0):
                bx(p, "madeira_pintada", x, x + .5, .10, .24, -.1, 4.6, "", .03)
            vira(p, "madeira_pintada", [(.5, .27, .1), (1.2, .27, .1), (12.2, .27, 4.2), (11.5, .27, 4.2)], Y)
        p.solido(0, 12.6, -.3, .3, 0, 5)


@peca("galinheiro")
def galinheiro(p):
    """Galinheiro de tela com telhadinho, poleiro e ninhos de palha. Frente em y = 0 (+y), 12 x 14. Ponto Ninho = onde se procura ovo."""
    W, F, H = 6.0, -14.0, 6.6
    with p.cor(MAD):
        for x in (-W, 0, W):
            for y in (0, F):
                bx(p, "tabua", x - .2, x + .2, y - .2, y + .2, 0, H + (.9 if y == 0 else 0), "z-", .04)
        for y, z in ((0, H + .9), (F, H)):
            bx(p, "tabua", -W - .2, W + .2, y - .2, y + .2, z - .35, z, "", .04)
        for s in (-1, 1):
            barra(p, (s * W, 0, H + .75), (s * W, F, H - .15), .18, "tabua", 4)
            bx(p, "tabua", *sorted((s * W - .12, s * W + .12)), F, 0, .1, .7)
        bx(p, "tabua", -W, W, F - .1, F + .1, .1, .7)
        for a, b in ((-W, -4.4), (-1.4, W)):
            bx(p, "tabua", a, b, -.1, .1, .1, .7)
    with p.cor("#8E9490"):                                  # tela
        def malha_tela(P0, P1, z0, z1, n):
            a, b = np.array(P0, float), np.array(P1, float)
            m = max(2, int(np.linalg.norm(b - a) / 1.1))
            for k in range(m + 1):
                x, y, _ = a + (b - a) * k / m
                p.tubo("ferro", [(x, y, z0), (x, y, z1)], .022, 3, False)
            for k in range(1, n):
                z = z0 + (z1 - z0) * k / n
                p.tubo("ferro", [(a[0], a[1], z), (b[0], b[1], z)], .022, 3, False)
        malha_tela((-1.4, 0, 0), (W, 0, 0), .7, H + .5, 6), malha_tela((-W, 0, 0), (-4.4, 0, 0), .7, H + .5, 6)
        for s in (-1, 1):
            malha_tela((s * W, 0, 0), (s * W, F + 5, 0), .7, H + .2, 6)
    with p.em(mov(-4.4, 0, .15), rot(Z, 62)):                # porta aberta
        with p.cor(MAD):
            for x in (0, 2.75):
                bx(p, "tabua", x, x + .25, -.08, .08, 0, 6.2)
            for z in (0, 3.0, 5.95):
                bx(p, "tabua", 0, 3, -.08, .08, z, z + .25)
        with p.cor("#8E9490"):
            for k in range(1, 3):
                p.tubo("ferro", [(k, 0, 0), (k, 0, 6)], .022, 3, False)
            for k in range(1, 6):
                p.tubo("ferro", [(0, 0, k), (3, 0, k)], .022, 3, False)
    tabuado(p, "x", F, -W, W, 0, H - .1, (), -1, MAD3, col=False), tabuado(p, "y", -W, F, F + 5, 0, H, (), -1, MAD3, col=False), tabuado(p, "y", W, F, F + 5, 0, H, (), 1, MAD3, col=False)
    with p.como("Telha"), p.cor("#B9B2A6"):
        Q = [(-W - .7, .9, H + 1.05), (W + .7, .9, H + 1.05), (W + .7, F - .7, H + .02), (-W - .7, F - .7, H + .02)]
        vira(p, "zinco", Q, Z), vira(p, "zinco", [(a, b, c - .1) for a, b, c in Q], -Z)
    with p.cor(MAD):                                         # ninhos e poleiro
        for k in range(4):
            x0 = -5.4 + 2.75 * k
            for x in (x0, x0 + 2.6):
                bx(p, "tabua", x - .07, x + .07, F + .3, F + 2.4, 2.0, 4.4)
            bx(p, "tabua", x0, x0 + 2.6, F + .3, F + 2.5, 1.9, 2.05), bx(p, "tabua", x0, x0 + 2.6, F + 2.35, F + 2.5, 2.0, 2.6), bx(p, "tabua", x0, x0 + 2.6, F + .3, F + 2.5, 4.4, 4.52)
        for z, y in ((2.4, F + 6.4), (3.6, F + 5.0)):
            p.tubo("tabua", [(-W + .2, y, z), (W - .2, y, z)], .13, 6)
    with p.cor(PALHA):
        for k in range(4):
            x = -5.4 + 2.75 * k + 1.3
            p.torno("palha", [(1.15, .0), (1.05, .42), (.62, .46), (.36, .20), (0, .16)], (x, F + 1.35, 2.05), Z, 10)
        p.chao("palha", -W + .3, W - .3, F + .3, -.3, .07)
    with p.cor("#F1E3CC"):
        for x, y in ((-4.2, .1), (-3.95, -.12), (1.5, .05)):
            p.torno("porcelana", [(0, -.17), (.12, -.10), (.15, 0), (.10, .14), (0, .20)], (x, F + 1.35 + y, 2.36), Z, 8)
    p.ponto("Ninho", 0, F + 3.4, 3.0)
    p.ponto("Ave", -2.2, -4.0, .07, 30)
    p.ponto("Ave", 2.6, -6.2, .07, 200)
    p.solido(-W, W, F - .3, F + 2.5, 0, H)
    for s in (-1, 1):
        p.solido(s * W - .3, s * W + .3, F, 0, 0, H)
    p.solido(-W, -4.4, -.3, .3, 0, H), p.solido(-1.4, W, -.3, .3, 0, H)


@peca("fazenda")
def fazenda(p):
    """Fazenda Sossego: casa-sede com varanda, sala, dois quartos, cozinha de fogão a lenha e despensa; celeiro com jirau; poço no terreiro; horta, galinheiro e curral."""
    r = random.Random(17)
    # ---------------------------------------------------------------- terreiro de terra batida, com a beirada comida pelo capim
    B = [(-97, 0.4), (97, 0.4), (98, -20), (94, -44), (97, -70), (90, -97), (60, -99), (30, -96), (4, -99), (-24, -95), (-52, -98), (-84, -93), (-98, -80), (-95, -52), (-99, -26)]
    P = []
    for (a, b), (c, d) in zip(B, B[1:] + B[:1]):
        for k in range(4):
            t = k / 4
            j = 0 if b > 0 and d > 0 else 1.4
            P.append((a + (c - a) * t + r.uniform(-j, j), b + (d - b) * t + r.uniform(-j, j)))
    with p.cor("#D9C2A8"):
        for k in range(len(P)):
            a, b = P[k], P[(k + 1) % len(P)]
            vira(p, "terra", [(0, -48, ZA), (*a, ZA), (*b, ZA)], Z)
    with p.cor("#B99F86"):                                   # trilho das rodas por onde o ônibus passa
        L = [(-78, 0), (-56, -4), (-36, -11), (-16, -13.4), (4, -13.0), (22, -7), (40, 0)]
        for d in (-4.4, 4.4):
            for (a, b), (c, e) in zip(L[:-1], L[1:]):
                n = uni((-(e - b), c - a, 0))
                Q = [(a + n[0] * (d - .9), b + n[1] * (d - .9), ZF), (c + n[0] * (d - .9), e + n[1] * (d - .9), ZF), (c + n[0] * (d + .9), e + n[1] * (d + .9), ZF), (a + n[0] * (d + .9), b + n[1] * (d + .9), ZF)]
                if max(q[1] for q in Q) < 2:
                    vira(p, "terra", Q, Z)
    # ---------------------------------------------------------------- pórtico: dois pilares de pedra, treliça de tora e a placa
    for x in (-84, -24):
        with p.cor("#D9A98C"):
            bx(p, "tijolo", x - 1.9, x + 1.9, -1.9, 1.9, 0, 5.2, "z-", .12)
        with p.cor(CALF):
            bx(p, "parede", x - 2.2, x + 2.2, -2.2, 2.2, 5.2, 5.8, "", .08)
        with p.cor(MAD2):
            p.tubo("tabua", [(x, 0, 5.6), (x, 0, 19.6)], .85, 10, raios=[.9, .76])
        p.solido(x - 2, x + 2, -2, 2, 0, 5.8), p.solido(x - .9, x + .9, -.9, .9, 5.8, 19)
    with p.como("Cima"), p.cor(MAD2):
        for z in (15.2, 18.6):
            p.tubo("tabua", [(-87, 0, z), (-54, 0, z + .5), (-21, 0, z)], .55, 9)
        n = 10
        for k in range(n):
            a, b = -84 + 60 * k / n, -84 + 60 * (k + 1) / n
            if not -71 < (a + b) / 2 < -37:
                barra(p, (a, 0, 15.3 if k % 2 else 18.7), (b, 0, 18.7 if k % 2 else 15.3), .26, "tabua", 6)
    p.solido(-87, -21, -.6, .6, 14.6, 19.4, tipo="leve")
    with p.como("Placa"):
        placa_f(p, "fazenda", -54, .85, 17.2, 32, esp=.35), placa_f(p, "cuidado_cao", -24, 2.3, 3.9, 2.7, esp=.1)
    with p.como("Placa"), p.em(mov(-54, -.35, 0), rot(Z, 180)):
        with p.cor(MAD):
            bx(p, "tabua", -16, 16, 0, .3, 14.6, 19.9)
    # ---------------------------------------------------------------- cercas da frente e do fundo
    cerca_tabua(p, -100, -86, 0, 7), cerca_tabua(p, -22, 2, 0, 8), cerca_tabua(p, 56, 100, 0, 8.8)
    cerca_tabua(p, -100, 100, -99.6, 8.34, sem=[(3, 18)], solto=.12)
    for x in (-99.7, 99.7):
        cerca_tabua(p, -99.6, 0, x, 8.3, eixo="y", solto=.10)
    # ---------------------------------------------------------------- casa-sede
    X0, X1, YF, YT, PZ, H = -80.0, -32.0, -46.0, -84.0, .9, 12.0
    XM, YM = -50.0, -65.0
    piso(p, "lajota", X0 - .3, X1 + .3, YT - .3, YF + 9.0, PZ, "#C98C70")
    with p.cor("#E3D9C4"):
        p.chao("tabuado" if "tabuado" in STUDS else "madeira_pintada", XM + .3, X1 - .3, YM + .3, YF - .3, PZ + .02)
    JF = [(-77, -72, PZ + 3.0, PZ + 7.4), (-55.6, -51.6, PZ + 3.0, PZ + 7.4), (-43.5, -38.5, PZ + 3.0, PZ + 7.4)]
    PF = (-66.4, -61.8, PZ, PZ + 7.9)
    parede2(p, "x", YF, X0, X1, 0, H, [PF, *JF], 1, CALF, "", "#E9DDBF", mat="reboco")
    JT = [(-46, -41, PZ + 3.0, PZ + 7.4)]
    parede2(p, "x", YT, X0, X1, 0, H, JT, -1, CALF, "", "#E9DDBF", mat="reboco")
    PC, JC = (-79.5, -74.9, PZ, PZ + 7.7), (-59.5, -54.5, PZ + 3.0, PZ + 7.4)
    parede2(p, "y", X0, YT, YF, 0, H, [PC, JC], -1, CALF, "", "#E9DDBF", mat="reboco")
    JD = [(-58.5, -53.5, PZ + 3.0, PZ + 7.4), (-77, -72.5, PZ + 3.4, PZ + 6.6)]
    parede2(p, "y", X1, YT, YF, 0, H, JD, 1, CALF, "", "#E9DDBF", mat="reboco")
    parede2(p, "x", YM, X0, X1, PZ, H, [(-74, -67.5, PZ, PZ + 8.2), (-42.5, -38.2, PZ, PZ + 7.7)], 1, "#E9DDBF", "azulejo_branco", "#E9DDBF", 5.0)
    parede2(p, "y", XM, YM, YF, PZ, H, [(-60.5, -56.2, PZ, PZ + 7.7)], 1, "#CFDCD3", "", "#E9DDBF")
    parede2(p, "y", -56, YT, YM, PZ, H, [(-74.6, -70.3, PZ, PZ + 7.7)], 1, "#E3D3AE", "azulejo_branco", "#E9DDBF", 5.0)
    for a, b, c, d in (*JF,):
        janela_roca(p, "x", YF, a, b, c, d, 1)
    for a, b, c, d in JT:
        janela_roca(p, "x", YT, a, b, c, d, -1)
    janela_roca(p, "y", X0, *JC, -1)
    for q in JD:
        janela_roca(p, "y", X1, *q, 1)
    with p.cor(AZULF):                                       # barrado azul e portas de tábua abertas
        for a, b in ((X0 - .3, PF[0]), (PF[1], X1 + .3)):
            bx(p, "parede", a, b, YF + E / 2, YF + E / 2 + .08, PZ, PZ + 2.5, "y- z-")
        for x, s, vs in ((X0, -1, [(YT, PC[0]), (PC[1], YF)]), (X1, 1, [(YT, YF)])):
            for a, b in vs:
                bx(p, "parede", *sorted((x + s * E / 2, x + s * (E / 2 + .08))), a, b, 0, PZ + 2.5, "z-")
        bx(p, "parede", X0, X1, YT - E / 2 - .08, YT - E / 2, 0, PZ + 2.5, "y+ z-")
    for x, y, g, w, h in ((PF[0], YF - .30, -96, 4.5, 7.8), (X0 + .30, PC[1], -172, 4.5, 7.6), (XM + .28, -56.3, -12, 4.2, 7.6), (-55.7, -70.4, -10, 4.2, 7.6), (-42.4, YM - .3, -100, 4.2, 7.6)):
        with p.em(mov(x, y, PZ), rot(Z, g)):
            folha(p, w, h, AZULF if h > 7.7 or x < -70 else "#D9C9A6")
    # forro de tábua, telhado e varanda
    with p.como("Cima"), p.cor("#FFF0D6"):
        for a, b, c, d in ((X0, X1, YT, YF),):
            m = 16
            for k in range(m):
                y0, y1 = c + (d - c) * k / m, c + (d - c) * (k + 1) / m
                p.chao("tabua", a, b, y0 + .02, y1 - .02, H - .2 - .04 * (k % 2), baixo=True)
    telhado(p, X0, X1, YT, YF, H, 9.0, "telha", None, .9, "x", "Telha", "reboco", CALF)
    with p.como("Telha"):
        Q = [(X0 - .7, YF + 9.6, 9.0), (X1 + .7, YF + 9.6, 9.0), (X1 + .7, YF - .3, 11.9), (X0 - .7, YF - .3, 11.9)]
        vira(p, "telha", Q, (0, .3, 1))
        with p.cor("#A98563"):
            vira(p, "tabua", [(a, b, c - .24) for a, b, c in Q], (0, -.3, -1)), vira(p, "tabua", [Q[0], Q[1], (Q[1][0], Q[1][1], 8.76), (Q[0][0], Q[0][1], 8.76)], Y)
            for x in np.linspace(X0, X1, 9):
                barra(p, (x, YF + 9.3, 8.7), (x, YF, 11.4), .14, "tabua", 4)
    COL = [X0 + .4, X0 + 12, PF[0] - .9, PF[1] + 2.0, X1 - 12, X1 - .4]
    with p.cor(AZULF):
        for x in COL:
            bx(p, "madeira_pintada", x - .32, x + .32, YF + 8.1, YF + 8.75, PZ, 9.0, "z- z+", .06)
            p.solido(x - .35, x + .35, YF + 8.0, YF + 8.8, 0, 9)
        bx(p, "madeira_pintada", X0, X1, YF + 8.1, YF + 8.7, 8.4, 8.9)
        for a, b in ((COL[0], COL[1]), (COL[1], COL[2]), (COL[3], COL[4]), (COL[4], COL[5])):
            for z in (PZ + .9, PZ + 2.7):
                bx(p, "madeira_pintada", a + .3, b - .3, YF + 8.3, YF + 8.55, z, z + .25)
            m = max(3, int((b - a) / .95))
            for k in range(1, m):
                x = a + (b - a) * k / m
                bx(p, "madeira_pintada", x - .09, x + .09, YF + 8.35, YF + 8.50, PZ + 1.1, PZ + 2.75)
            p.solido(a, b, YF + 8.2, YF + 8.7, PZ, PZ + 3.0)
    with p.cor("#CFC6B2"):                                   # degraus
        for k, (d, z) in enumerate(((2.4, .3), (1.2, .6))):
            a, b = COL[2] + .3, COL[3] - .3
            bx(p, "cimento", a, b, YF + 9.0, YF + 9.0 + d, 0, z, "z- y-", .04)
            p.solido(a, b, YF + 9.0, YF + 9.0 + d, -1, z, tipo="chao")
            bx(p, "cimento", X0 - .3 - d, X0 - .3, PC[0], PC[1], 0, z, "z- x+", .04)
            p.solido(X0 - .3 - d, X0 - .3, PC[0], PC[1], -1, z, tipo="chao")
    for x, y in ((-65, -55), (-41, -55), (-68, -74.5), (-44, -74.5)):
        bulbo(p, x, y, 9.4, H - .2)
    bulbo(p, -64, YF + 4.6, 8.2, 10.4), bulbo(p, -40, YF + 4.6, 8.2, 10.4)
    with p.cor("#7A4B34"):                                   # quadro e chapéu na sala
        bx(p, "tabua", -60.6, -56.4, YM + E / 2, YM + E / 2 + .14, PZ + 4.6, PZ + 7.4, "y-", .05)
    with p.cor("#BFD0D6"):
        vira(p, "linho", [(-60.3, YM + E / 2 + .16, PZ + 4.9), (-56.7, YM + E / 2 + .16, PZ + 4.9), (-56.7, YM + E / 2 + .16, PZ + 7.1), (-60.3, YM + E / 2 + .16, PZ + 7.1)], Y)
    with p.cor("#6E8E5A"):
        vira(p, "linho", [(-60.3, YM + E / 2 + .17, PZ + 4.9), (-56.7, YM + E / 2 + .17, PZ + 4.9), (-56.7, YM + E / 2 + .17, PZ + 5.7), (-58.2, YM + E / 2 + .17, PZ + 6.3), (-60.3, YM + E / 2 + .17, PZ + 5.6)], Y)
    with p.cor(CALF):
        bx(p, "parede", -59.2, -58.3, YM + E / 2 + .17, YM + E / 2 + .19, PZ + 5.6, PZ + 6.1, "y-")
    with p.cor("#E3C06A"):
        with p.em(mov(-53.4, YM + E / 2 + .15, PZ + 6.6), rot(X, -78)):
            p.torno("palha", [(1.05, 0), (.52, .06), (.48, .48), (.30, .58), (0, .56)], (0, 0, 0), Z, 14)
    p.tubo("ferro", [(-53.4, YM + E / 2, PZ + 7.0), (-53.4, YM + E / 2 + .4, PZ + 7.1)], .05, 4)
    with p.cor("#8A3B30"):                                   # tapete
        p.chao("tecido_cortina", -73, -61, -60.5, -52.5, PZ + .03)
    with p.cor("#D9B25A"):
        for a, b, c, d in ((-73, -61, -60.5, -60.0), (-73, -61, -53.0, -52.5)):
            p.chao("tecido_cortina", a, b, c, d, PZ + .04)
    with p.cor(MAD):                                         # prateleiras da despensa
        for z in (2.4, 4.6, 6.8):
            bx(p, "tabua", -55.4, -34, YT + E / 2, YT + 2.2, PZ + z, PZ + z + .16) if z < 3 else bx(p, "tabua", -55.4, -47.2, YT + E / 2, YT + 2.0, PZ + z, PZ + z + .16)
        for x in (-55.2, -51.3, -47.4):
            bx(p, "tabua", x - .12, x + .12, YT + E / 2, YT + 2.0, PZ, PZ + 7.6)
        for x in (-40.6, -34.2):
            bx(p, "tabua", x - .12, x + .12, YT + E / 2, YT + 2.2, PZ, PZ + 2.4)
    p.solido(-55.4, -34, YT, YT + 2.2, 0, PZ + 2.6)
    for k in range(13):                                      # vidros de conserva
        x, z = -54.4 + .92 * (k % 7) + r.uniform(-.1, .1), PZ + (4.76 if k < 7 else 6.96)
        with p.cor(("#B5483A", "#D9A62E", "#7FA63C", "#C58A45")[k % 4]):
            p.torno("liso", [(.27, 0), (.30, .1), (.30, .7), (.22, .82)], (x, YT + 1.1, z), Z, 8)
        with p.cor("#D8D9D2"):
            p.torno("metal_pintado", [(.24, .80), (.24, .96), (0, .98)], (x, YT + 1.1, z), Z, 8)
    # chaminé do fogão
    with p.como("Cima"), p.cor("#B9674A"):
        bx(p, "tijolo", -72.0, -70.6, YT + .3, YT + 1.7, H, 21.0, "z-")
        bx(p, "cimento", -72.3, -70.3, YT, YT + 2.0, 21.0, 21.5, "", .05)
    # ---------------------------------------------------------------- celeiro
    C0, C1, CF, CT, HC2 = 26.0, 76.0, -42.0, -88.0, 13.0
    XC = (C0 + C1) / 2
    piso(p, "cimento", C0 - .4, C1 + .4, CT - .4, CF + 1.0, .25, "#BDB3A2")
    G = (XC - 8, XC + 8, 0, 12.0)
    with p.cor(CALF):                                        # mureta de alvenaria e tábuas em cima
        for a, b in ((C0, G[0]), (G[1], C1)):
            bx(p, "reboco", a, b, CF - .35, CF + .35, 0, 3.0, "z-", .05)
        for a, b in ((C0, 44), (49, C1)):
            bx(p, "reboco", a, b, CT - .35, CT + .35, 0, 3.0, "z-", .05)
        bx(p, "reboco", C1 - .35, C1 + .35, CT, CF, 0, 3.0, "z-", .05)
        for a, b in ((CT, -64), (-58, CF)):
            bx(p, "reboco", C0 - .35, C0 + .35, a, b, 0, 3.0, "z-", .05)
    tabuado(p, "x", CF, C0, C1, 3.0, HC2, [(G[0], G[1], 0, 12.0)], 1, MAD3)
    tabuado(p, "x", CT, C0, C1, 3.0, HC2, [(44, 49, 0, 9.0)], -1, MAD3)
    tabuado(p, "y", C0, CT, CF, 3.0, HC2, [(-64, -58, 0, 9.4)], -1, MAD3)
    tabuado(p, "y", C1, CT, CF, 3.0, HC2, [(-80, -74, 5.0, 9.0), (-56, -50, 5.0, 9.0)], 1, MAD3)
    for a, b, c, d, e in ((C0, G[0], CF, 0, 3), (G[1], C1, CF, 0, 3), (C0, 44, CT, 0, 3), (49, C1, CT, 0, 3)):
        p.solido(a, b, c - .35, c + .35, 0, 3.1)
    p.solido(C1 - .35, C1 + .35, CT, CF, 0, 3.1)
    for a, b in ((CT, -64), (-58, CF)):
        p.solido(C0 - .35, C0 + .35, a, b, 0, 3.1)
    g2 = 11.0                                                # altura da empena
    for y, s in ((CF, 1), (CT, -1)):                         # empenas de tábua, com porta do feno na frente
        with p.como("Cima"), p.cor(MAD3):
            n = 30
            for k in range(n):
                a, b = C0 + (C1 - C0) * k / n + .03, C0 + (C1 - C0) * (k + 1) / n - .03
                f = lambda x: HC2 + g2 * (1 - abs(x - XC) / (C1 - XC))
                m = (a + b) / 2
                z0 = HC2 + .05
                if s > 0 and abs(m - XC) < 3.4:
                    z0 = HC2 + 7.2
                d = r.uniform(-.04, .04)
                for yy, ss in ((y + .18 + d, 1), (y - .18 + d, -1)):
                    vira(p, "tabua", [(a, yy, z0), (b, yy, z0), (b, yy, f(b)), (a, yy, f(a))], (0, ss, 0), uv=np.array([(z0 / 5, a / 5 + k * .37), (z0 / 5, b / 5 + k * .37), (f(b) / 5, b / 5 + k * .37), (f(a) / 5, a / 5 + k * .37)]))
    with p.como("Cima"), p.cor(CALF):                        # moldura da porta do feno, viga da roldana
        for a, b, c, d in ((XC - 3.7, XC + 3.7, HC2 + .1, HC2 + .5), (XC - 3.7, XC + 3.7, HC2 + 6.9, HC2 + 7.4), (XC - 3.8, XC - 3.3, HC2 + .1, HC2 + 7.4), (XC + 3.3, XC + 3.8, HC2 + .1, HC2 + 7.4)):
            bx(p, "madeira_pintada", a, b, CF + .15, CF + .42, c, d, "", .03)
        bx(p, "madeira_pintada", C0 - .3, C1 + .3, CF + .15, CF + .40, HC2 - .3, HC2 + .2, "", .03)
    with p.como("Cima"), p.cor(MAD2):
        bx(p, "tabua", XC - .3, XC + .3, CF - 6, CF + 4.4, HC2 + 9.6, HC2 + 10.2, "", .05)
        p.torno("ferro", [(.5, -.12), (.36, 0), (.5, .12)], (XC, CF + 3.8, HC2 + 9.0), X, 12)
        p.tubo("linho", [(XC, CF + 4.25, HC2 + 9.0), (XC, CF + 4.25, 8.4)], .06, 4, False)
        p.tubo("ferro", [(XC, CF + 4.25, 8.4), (XC, CF + 4.25, 7.8), (XC + .35, CF + 4.25, 7.5), (XC + .35, CF + 4.25, 7.9)], .07, 5)
    telhado(p, C0, C1, CT, CF, HC2, g2, "zinco", "#C2BAB0", 1.6, "y", "Telha", "")
    with p.cor(MAD2):                                        # estrutura aparente
        for y in np.linspace(CT + 1, CF - 1, 6):
            with p.como("Cima"):
                bx(p, "tabua", C0, C1, y - .28, y + .28, HC2 - .5, HC2 + .1)
                for s in (-1, 1):
                    barra(p, (XC + s * 24.6, y, HC2), (XC, y, HC2 + g2 - .3), .24, "tabua", 5), barra(p, (XC + s * 11, y, HC2), (XC + s * 12.4, y, HC2 + g2 * .5), .16, "tabua", 4)
                p.tubo("tabua", [(XC, y, HC2), (XC, y, HC2 + g2 - .3)], .22, 6)
        for x in (C0 + 14, C1 - 14):
            for y in (CT + 10, CT + 23, CT + 36):
                bx(p, "tabua", x - .35, x + .35, y - .35, y + .35, .25, HC2 - .4, "", .06)
                p.solido(x - .4, x + .4, y - .4, y + .4, 0, HC2)
    for s in (-1, 1):                                        # portas de correr abertas, no trilho
        x0, x1 = sorted((XC + s * 8.6, XC + s * 17.0))
        with p.cor(AZULF):
            for a, b, c, d in ((x0, x1, .4, 1.1), (x0, x1, 11.3, 12.0), (x0, x1, 5.8, 6.5), (x0, x0 + .7, .4, 12), (x1 - .7, x1, .4, 12)):
                bx(p, "madeira_pintada", a, b, CF + .72, CF + .90, c, d, "", .03)
            for a, b, c, d in ((x0 + .6, x1 - .6, 1.1, 5.8), (x0 + .6, x1 - .6, 6.5, 11.3)):
                for (u, v), (w, z) in (((a, c), (b, d)), ((a, d), (b, c))):
                    vira(p, "madeira_pintada", [(u, CF + .84, v), (u + .5, CF + .84, v), (w, CF + .84, z), (w - .5, CF + .84, z)], Y)
        tabuado(p, "x", CF + .58, x0, x1, .4, 12.0, (), 1, "#6F93B4", .24, col=False, mat="madeira_pintada")
        p.solido(x0, x1, CF + .4, CF + .9, 0, 12)
    with p.cor("#4B5052"):
        bx(p, "ferro", XC - 17.6, XC + 17.6, CF + .46, CF + .62, 12.1, 12.4)
    # jirau com escada: feno em cima
    JZ, J1, J0 = 9.0, C0 + 14.4, CT + .4
    with p.cor(MAD):
        for k in range(18):
            y0 = J0 + 34.0 * k / 18
            p.chao("tabua", C0 + .3, J1, y0 + .03, y0 + 34.0 / 18 - .03, JZ), p.chao("tabua", C0 + .3, J1, y0 + .03, y0 + 34.0 / 18 - .03, JZ - .25, baixo=True)
        bx(p, "tabua", J1 - .2, J1 + .2, J0, J0 + 34, JZ - .8, JZ), bx(p, "tabua", C0 + .3, J1, J0 + 33.8, J0 + 34.2, JZ - .8, JZ)
        for y in np.linspace(J0 + 8, J0 + 33.8, 5):
            bx(p, "tabua", J1 - .16, J1 + .16, y - .16, y + .16, JZ, JZ + 3.4)
        for z in (1.5, 3.1):
            bx(p, "tabua", J1 - .1, J1 + .1, J0 + 8, J0 + 34, JZ + z, JZ + z + .24)
        nd = 12                                              # escada ao longo da parede do fundo
        for k in range(nd):
            x, z = J1 + 13.0 - 13.0 * (k + 1) / nd, JZ * (k + 1) / nd
            bx(p, "tabua", x, x + 13.0 / nd + .15, J0 + .4, J0 + 4.4, z - .16, z)
            p.solido(x, x + 13.0 / nd + .1, J0 + .3, J0 + 4.5, max(-.2, z - 1.2), z, tipo="chao")
        for y in (J0 + .4, J0 + 4.4):
            barra(p, (J1 + 13.0, y, .3), (J1 - .1, y, JZ - .1), .22, "tabua", 4)
            barra(p, (J1 + 13.0, y, 3.4), (J1 - .1, y, JZ + 3.1), .12, "tabua", 4) if y > J0 + 1 else None
    p.solido(C0, J1, J0, J0 + 34, JZ - .8, JZ, tipo="chao")
    p.solido(J1 - .2, J1 + .2, J0 + 8, J0 + 34, JZ, JZ + 3.4)
    for x, y, g in ((C0 + 4, J0 + 11, 88), (C0 + 4.4, J0 + 17, 92), (C0 + 9.6, J0 + 27.4, 0)):
        fardo(p, x, y, JZ + .02, 2.3, 4.2, g)
        p.solido(x - 2.4, x + 2.4, y - 2.4, y + 2.4, JZ, JZ + 4.4)
    with p.cor(PALHA):                                       # palha espalhada
        for x, y, rr in ((XC + 14, CT + 9, 4.0), (XC - 2, CF - 9, 2.6), (C0 + 7, J0 + 22, 3.0), (XC + 5, CF + 6, 2.2)):
            z = JZ + .03 if x < J1 and y < J0 + 34 else (.28 if y < CF + 1 else ZF + .02)
            Q = [(x + rr * r.uniform(.6, 1.1) * math.cos(t), y + rr * r.uniform(.6, 1.1) * math.sin(t), z) for t in np.linspace(0, 2 * math.pi, 12)[:-1]]
            vira(p, "palha", Q, Z)
    for x, y in ((XC, CF - 10), (XC, CF - 24), (XC, CF - 38), (C0 + 7, CF - 6)):
        bulbo(p, x, y, 10.6, HC2 - .4)
    for x in (-12.4, 12.4):                                  # lampião de fora
        with p.cor("#33383A"):
            cano(p, "ferro", [(XC + x * 1.62, CF + .3, 9.6), (XC + x * 1.62, CF + 1.6, 9.6), (XC + x * 1.62, CF + 1.6, 9.0)], .07, 5, .4, 3)
        with p.como("LuzPoste"), p.cor("#FFE2A8"):
            p.torno("luz", [(0, -.4), (.26, -.2), (.26, .2), (.1, .4)], (XC + x * 1.62, CF + 1.6, 8.6), Z, 9)
    # ---------------------------------------------------------------- horta com espantalho (frente, à esquerda)
    with p.cor("#8C6A50"):
        for k in range(5):
            x0 = -98 + 2.7 * k
            M = [[(x0 + 2.1 * u, y, ZA + .55 * math.sin(math.pi * u) ** .7) for u in np.linspace(0, 1, 5)] for y in np.linspace(-38, -9, 7)]
            p.malha("terra", M)
    for k in range(5):
        x0 = -98 + 2.7 * k + 1.05
        for i in range(10):
            y = -36.6 + 2.9 * i
            tom, h = (("#6E9A4A", 1.0), ("#4F8A3E", 1.3), ("#8FB257", .8), ("#5C8F4B", 1.5), ("#7FA63C", 1.1))[k]
            with p.cor(tom):
                for m in range(5):
                    a = 2 * math.pi * m / 5 + r.uniform(-.3, .3)
                    c, s = math.cos(a), math.sin(a)
                    vira2 = [(x0 - .22 * s, y + .22 * c, .6), (x0 + .22 * s, y - .22 * c, .6), (x0 + .7 * c * h + .2 * s, y + .7 * s * h - .2 * c, .6 + h), (x0 + .7 * c * h - .2 * s, y + .7 * s * h + .2 * c, .6 + h)]
                    dois(p, "liso", vira2, .02)
    with p.cor(MAD):
        for y in (-40, -7.4):
            bx(p, "tabua", -99.2, -84.4, y - .1, y + .1, .7, 1.1), bx(p, "tabua", -99.2, -84.4, y - .1, y + .1, 1.7, 2.1)
            for x in np.linspace(-99, -84.6, 6):
                bx(p, "tabua", x - .16, x + .16, y - .16, y + .16, 0, 2.7)
        bx(p, "tabua", -84.6, -84.4, -40, -7.4, .7, 1.1), bx(p, "tabua", -84.6, -84.4, -40, -7.4, 1.7, 2.1)
        for y in np.linspace(-40, -7.4, 9):
            bx(p, "tabua", -84.7, -84.3, y - .16, y + .16, 0, 2.7)
    p.solido(-99.4, -84.2, -40.2, -7.2, 0, 2.8)
    # ---------------------------------------------------------------- curral (frente, à direita)
    cerca_tabua(p, 62, 97, -8, 8.75, tom="#D9C9AE"), cerca_tabua(p, 62, 97, -36, 8.75, sem=[(79, 88)], tom="#D9C9AE", solto=.2)
    cerca_tabua(p, -36, -8, 62, 7, eixo="y", tom="#D9C9AE"), cerca_tabua(p, -36, -8, 97, 7, eixo="y", tom="#D9C9AE")
    # canteiro de flor na beira da varanda e do muro
    for x in (-79, -74.6, -70.4, -56, -51, -46, -41, -36):
        moita(p, x, YF + 10.4, 0, r.uniform(.9, 1.3), 2 if int(x) % 2 else 0, 5, ("#D86A8C", "#E9C24A", "#D9583C")[int(-x) % 3] if int(x) % 2 else None)
    for x, y, s in ((-97, -46, 1.4), (-88, -44, 1.2), (20, -94, 1.8), (-26, -92, 1.5), (90, -92, 1.7), (99, -44, 1.3), (-20, -2.4, 1.3), (0, -3, 1.0), (58, -4, 1.2)):
        tufo(p, x, y, s, 2.0 * s)
    for n, x, y, z, g in (
            ("Onibus", -8, -13.4, 0, -90), ("Gente", 9, -40, 0, 29), ("Gente", 36, -36, 0, 65), ("Gente", -19, -36, 0, -24), ("Poco", 0, -46, 0, 0), ("Catavento", -18, -80, 0, 30), ("Tambor", 23.4, -45, 0, 0), ("Tambor", 23.2, -49, 0, 40), ("Diesel", 88, -52, 0, 90),
            ("Galinheiro", -91, -62, 0, 0), ("Espantalho", -91, -23, .3, 10), ("Bebedouro", 78, -14, 0, 0), ("Boi", 72, -24, 0, 60), ("Boi", 88, -21, 0, 200), ("Feno", 92, -31, 0, 40), ("Carroca", -30, -34, 0, 24),
            ("Trator", XC + 1, -70, .25, 180), ("Carreta", 88, -76, 0, 95), ("Sacaria", C1 - 7, -50, .25, 90), ("Sacaria2", C1 - 6, -58, .25, 90), ("Ferramentas", C1 - 12, CT + .4, .25, 0), ("Bancada", C1 - 3.4, -69, .25, 90),
            ("EstantePecas", XC + 6, CT + 2.2, .25, 0), ("Feno", C0 + 7, -72, .25, 90), ("Feno", C0 + 7, -65, .25, 85), ("Pilha", 10, -88, 0, 90), ("Latoes", 18.6, -58, 0, 90),
            ("Arvore", -14, -62, 0, 0), ("Arvore", 90, -94, 0, 50), ("Arvore2", -92, -91, 0, 0), ("Entulho", 60, -94.5, 0, 0), ("Porteira", 10.5, -99.6, 0, 0),
            ("Sofa", -77.2, -56.4, PZ, -90), ("Mesa", -67, -72.6, PZ, 90), ("Fogao", -71.3, YT + .4, PZ, 0), ("Filtro", -58.0, YM - 1.4, PZ, 180), ("Geladeira", -58.6, YT + .4, PZ, 0), ("Armario", X0 + .4, -69.6, PZ, -90), ("Comoda", -54.4, YF - .4, PZ, 180), ("Cadeira", -74.4, -49.4, PZ, -140),
            ("Cama", -36, -52.4, PZ, 0), ("GuardaRoupa", -46.6, YM + .4, PZ, 0), ("Cama", -47.6, -52.0, PZ, 0), ("Rede", -45.5, YF + 4.4, PZ, 0), ("Caixas", -37, -69.0, PZ, 0), ("Sacaria", -52.6, -79.6 + 11, PZ, 90),
            ("Vaga", -62, -49, PZ, 0), ("Vaga", -45.6, -80, PZ, 0), ("Vaga", XC - 6, -58, .25, 0), ("Vaga", C0 + 9, J0 + 22, JZ, 0), ("Vaga", -4, -56, 0, 0)):
        p.ponto(n, x, y, z, g)
