"""lb_props.py — mobiliário de rua, placas, carros, árvores, entulho e o morro do fundo. Origem no chão. Story: LASTBUS-CIDADE"""
from lb_predios import moita
from lb_util import *

CONC = "#B9B4A8"


# ------------------------------------------------------------------------------------------------ postes e sinalização
def _poste(p, braco=True, trafo=False):
    with p.cor(CONC):
        p.torno("concreto", [(.62, 0), (.36, 30), (0, 30)], (0, 0, 0), Z, 8)
    for z, l in ((28.6, 4.2), (25.2, 3.4)):
        with p.cor("#7A6048"):
            bx(p, "madeira_velha", -l, l, -.16, .16, z, z + .42)
        for x in ((-l + .4, -l + 2.2, l - 2.2, l - .4) if z > 28 else (-l + .4, l - .4)):
            with p.cor("#8C5A44"):
                p.torno("porcelana", [(.10, .42), (.22, .55), (.12, .68), (.20, .82), (.10, .95), (0, .97)], (x, 0, z), Z, 7)
    for s in (-1, 1):
        p.tubo("ferro", [(s * 2.4, .16, 28.6), (0, .36, 26.8)], .05, 4, False)
    if trafo:
        with p.cor("#8B9694"):
            p.torno("metal_pintado", [(0, 20), (1.05, 20), (1.1, 20.1), (1.1, 23.2), (1.15, 23.3), (.9, 23.6), (0, 23.7)], (0, 1.6, 0), Z, 14)
        for x in (-.5, .5):
            with p.cor("#8C5A44"):
                p.torno("porcelana", [(.12, 23.6), (.2, 23.8), (.1, 24.0), (.18, 24.2), (0, 24.5)], (x, 1.6, 0), Z, 7)
        for a in range(6):
            t = math.radians(a * 60)
            bx(p, "metal_pintado", 1.15 * math.cos(t) - .05, 1.15 * math.cos(t) + .05, 1.6 + 1.15 * math.sin(t) - .05, 1.6 + 1.15 * math.sin(t) + .05, 20.3, 23.0)
    if braco:  # luminária sobre a rua (+y)
        cano(p, "ferro", [(0, .3, 21.6), (0, 3.0, 24.0), (0, 7.4, 24.4)], .13, 7, 1.2, 5)
        with p.cor("#9AA09C"):
            p.macia("metal_pintado", -.45, .45, 6.6, 9.0, 24.15, 24.75, .22, 0, 1, leve=True)
        with p.como("LuzPoste"), p.cor("#FFD9A0"):
            bx(p, "luz", -.32, .32, 6.9, 8.7, 24.06, 24.16)
        p.ponto("Lampada", 0, 7.8, 23.6)
    p.ponto("Fio", 0, 0, 29.5)


@peca("poste")
def poste_a(p):
    _poste(p)
    p.solido(-.6, .6, -.6, .6, 0, 30)


@peca("poste_trafo")
def poste_b(p):
    _poste(p, trafo=True)
    with p.como("Placa"):
        placa_f(p, "cartaz_gato", 0, .72, 6.0, 1.3, esp=.05)
    p.solido(-.6, .6, -.6, .6, 0, 30)


@peca("poste_caido")
def poste_caido(p):
    """Poste quebrado no pé, deitado ao longo de +y, com fio solto e ferro aparecendo."""
    with p.cor(CONC):
        p.torno("concreto", [(.62, 0), (.60, 1.8), (.3, 2.2), (0, 2.0)], (0, 0, 0), Z, 8)
    for k in range(4):
        t = k * math.pi / 2
        p.tubo("ferrugem", [(.3 * math.cos(t), .3 * math.sin(t), 1.8), (.35 * math.cos(t), .3 * math.sin(t) + .5, 2.6), (.3 * math.cos(t), .3 * math.sin(t) + 1.4, 2.2)], .05, 4, False)
    with p.em(mov(0, 1.2, 1.1), rot(X, -88)):
        with p.em(rot(Z, 24)):
            _poste(p, braco=False)
    for s in (-1, 1):
        p.tubo(PRETO, [(s * 3, 29, 2.2), (s * 4.5, 25, .3), (s * 3.2, 19, .15), (s * 6, 13, .15), (s * 4, 6, .12)], .05, 4)
    p.solido(-1.1, 1.1, 0, 31, 0, 2.2)


@peca("fiacao50")
def fiacao(p):
    """Seis fios com barriga entre dois postes a 50 studs (de y = 0 a 50); o jogo estica em y quando a distância muda."""
    for x, z, b in ((-3.8, 29.5, 1.9), (-2.0, 29.5, 2.2), (2.0, 29.5, 1.7), (3.8, 29.5, 2.1), (-3.0, 26.1, 2.6), (3.0, 26.1, 2.9), (.45, 23.4, 3.4)):
        P = [(x, 50 * t, z - b * 4 * t * (1 - t)) for t in np.linspace(0, 1, 8)]
        p.tubo(PRETO, P, .05 if x != .45 else .10, 3, False)


@peca("semaforo")
def semaforo(p):
    with p.cor("#6E7572"):
        cano(p, "metal_pintado", [(0, 0, 0), (0, 0, 20), (0, 15, 21)], .30, 8, 1.6, 5)
        p.torno("metal_pintado", [(.62, 0), (.6, .3), (.34, .5)], (0, 0, 0), Z, 8)
    for y, z in ((13.6, 17.0), (0, 11.5)):
        with p.em(mov(.0, y, z), rot(Z, -90)):
            with p.cor("#2A2C2B"):
                bx(p, "metal_pintado", -.75, .75, -.45, .45, 0, 3.6, "", .08)
            for k, c in enumerate(("#3A1210", "#3A2A0E", "#0E2E1A")):
                with p.cor(c):
                    p.torno("liso", [(.45, 0), (.3, .12), (0, .16)], (0, .45, 3.0 - 1.15 * k), Y, 12)
                with p.cor("#2A2C2B"):
                    p.torno("metal_pintado", [(.56, 0), (.56, .55)], (0, .45, 3.0 - 1.15 * k), Y, 10, 0, 180)
    p.solido(-.5, .5, -.5, .5, 0, 20)


def placa_poste(p, nome, larg, z, losango=False, tras=None, alt=None):
    with p.cor("#8D9490"):
        p.torno("metal_pintado", [(.13, 0), (.13, z + (alt or larg / PLACAS[nome][4]) / 2 + .1), (0, z + (alt or larg / PLACAS[nome][4]) / 2 + .1)], (0, -.18, 0), Z, 7)
    if losango:   # recorta o losango/octógono/círculo do desenho quadrado
        n = {"pare": 8, "limite60": 16}.get(nome, 4)
        a0 = {8: 22.5, 16: 0, 4: 0}[n]
        A = [(math.cos(math.radians(a0 + 360 * k / n)), math.sin(math.radians(a0 + 360 * k / n))) for k in range(n)]
        u0, v0, u1, v1 = PLACAS[nome][:4]
        r = larg / 2
        P = [(r * a, 0, z + r * b) for a, b in A]
        uv = np.array([(u0 + (u1 - u0) * (.5 - .485 * a), v0 + (v1 - v0) * (.5 + .485 * b)) for a, b in A])
        vira(p, folha(nome), P, Y, uv=uv)
        with p.cor("#8C9089"):
            vira(p, "metal_pintado", [(a, -.06, c) for a, _, c in P], -Y)
    else:
        placa_f(p, nome, 0, 0, z, larg, alt, tras)
    p.solido(-.3, .3, -.5, .1, 0, 5)


for _n in ("perigo_vento", "perigo_curva", "perigo_tornado", "perigo_animal", "perigo_boi", "perigo_poeira", "perigo_trator", "perigo_ponte", "pare", "limite60"):
    PECAS["placa_" + _n] = (lambda n: lambda p: placa_poste(p, n, 3.4, 9.0, True))(_n)
PECAS["placa_ponto"] = lambda p: placa_poste(p, "ponto", 2.4, 9.0, tras=True)
PECAS["placa_rua"] = lambda p: placa_poste(p, "rua", 5.2, 10.2, tras=True)
for _k in range(0, 26):          # aumenta junto com as regiões (o desenho vai até o km 100)
    PECAS[f"placa_km{_k}"] = (lambda k: lambda p: placa_poste(p, f"km{k}", 2.6, 6.4, tras=True))(_k)


@peca("placa_verde_abrigo", "placa_verde_posto", "placa_verde_mercado", "placa_verde_provisorio", "placa_verde_fazenda", "placa_verde_cooperativa", "placa_verde_abrigo_90", "placa_verde_abrigo_80",
      "placa_verde_refugio", "placa_verde_passagem")
def placa_verde(p):
    """Placa verde de estrada em dois postes, com treliça atrás."""
    n = "via_" + p.chave.split("_", 2)[-1]
    with p.cor("#8D9490"):
        for x in (-1.2, 1.2):                  # 11,2 de largura, postes no meio: cabe na calçada e passa por cima dos toldos
            p.torno("metal_pintado", [(.24, 0), (.24, 16.4), (0, 16.4)], (x, -.45, 0), Z, 8)
        for z in (11.8, 13.5, 15.2):
            bx(p, "metal_pintado", -5.3, 5.3, -.25, -.08, z - .12, z + .12)
    with p.como("Placa"):
        placa_f(p, n, 0, .05, 13.5, 11.2, esp=.08)
    for x in (-1.2, 1.2):
        p.solido(x - .4, x + .4, -.9, 0, 0, 12)


@peca("portico")
def portico(p):
    """Pórtico da bifurcação: posto para a esquerda, mercado e oficina para a direita. Vão livre de 60, altura livre de 20."""
    X0 = 33.0
    with p.cor("#8D9490"):
        for s in (-1, 1):
            for dy in (-.9, .9):
                p.torno("metal_pintado", [(.36, 0), (.36, 28), (0, 28)], (s * X0, dy, 0), Z, 8)
            for k in range(9):
                p.tubo("metal_pintado", [(s * X0, -.9, 1 + 3 * k), (s * X0, .9, 4 + 3 * k)], .11, 4, False)
        for dy in (-.9, .9):
            for z in (24.2, 27.4):
                p.tubo("metal_pintado", [(-X0, dy, z), (X0, dy, z)], .24, 6, False)
            n = 14
            for k in range(n):
                a, b = -X0 + 2 * X0 * k / n, -X0 + 2 * X0 * (k + 1) / n
                p.tubo("metal_pintado", [(a, dy, 24.2 if k % 2 else 27.4), (b, dy, 27.4 if k % 2 else 24.2)], .10, 4, False)
    with p.como("Placa"):
        placa_f(p, "via_posto", 14.5, 1.35, 25.0, 23, esp=.12)
        placa_f(p, "via_mercado", -14.5, 1.35, 25.0, 23, esp=.12)
    for s in (-1, 1):
        p.solido(s * X0 - .8, s * X0 + .8, -1.4, 1.4, 0, 28)


# ------------------------------------------------------------------------------------------------ mobiliário
@peca("orelhao")
def orelhao(p):
    """Telefone público em forma de ovo."""
    with p.cor("#8D9490"):
        p.torno("metal_pintado", [(.45, 0), (.45, .1), (.18, .3), (.18, 7.6), (0, 7.6)], (0, -1.0, 0), Z, 9)
    A = np.linspace(-.42 * math.pi, 1.42 * math.pi, 15)
    for tom, k, inv in (("#2A66A8", 1.0, False), ("#D8D6CC", .93, True)):
        with p.cor(tom):
            G = []
            for y, r in ((1.25, 1.0), (.6, 1.16), (-.3, 1.12), (-1.0, .84), (-1.35, .42), (-1.42, .02)):
                G.append([(1.62 * r * k * math.cos(t), y * k, 6.4 + 1.9 * r * k * math.sin(t)) for t in A])
            p.malha("plastico_bege", G, inverte=not inv)
    with p.cor("#39424A"):
        bx(p, "metal_pintado", -.62, .62, -.95, -.45, 5.4, 7.2, "", .06)
    p.caixa("cromado", -.35, .35, -.45, -.40, 5.65, 6.35, .02)
    for k in range(9):
        with p.cor("#D9D6CB"):
            bx(p, "liso", -.24 + .18 * (k % 3), -.12 + .18 * (k % 3), -.41, -.37, 5.72 + .19 * (k // 3), 5.85 + .19 * (k // 3))
    cano(p, PRETO, [(.62, -.6, 5.8), (1.0, -.3, 4.4), (.7, -.2, 5.2), (.86, -.45, 6.4)], .05, 5, .3)
    p.macia(PRETO, .66, .92, -.62, -.36, 5.9, 7.1, .10, 0, 1, leve=True)
    p.solido(-1.3, 1.3, -1.4, .6, 0, 8.4)


@peca("ponto_onibus")
def ponto_onibus(p):
    """Abrigo de concreto com banco e cartaz da rádio."""
    with p.cor("#D9D3C2"):
        bx(p, "parede", -7, 7, -3.4, -3.0, 0, 9.4)
        for x in (-6.8, 6.8):
            bx(p, "parede", x - .2, x + .2, -3.0, -.4, 0, 9.4)
    with p.cor("#2B6E8C"):
        bx(p, "parede", -6.6, 6.6, -3.0, -2.94, 0, 3.2, "y-")
    with p.cor("#B4AE9F"):
        bx(p, "concreto", -7.8, 7.8, -4.2, 1.8, 9.4, 10.0, "", .08)
        bx(p, "cimento", -5.6, 5.6, -2.9, -1.2, 1.6, 1.95, "", .05)
        for x in (-4.4, 0, 4.4):
            bx(p, "cimento", x - .3, x + .3, -2.8, -1.4, 0, 1.6)
    with p.como("Placa"):
        placa_f(p, "cartaz_radio", -4.3, -2.88, 6.4, 2.6, esp=.03)
        placa_f(p, "mapa_rota", 1.6, -2.88, 6.4, 5.2, esp=.03)
        placa_f(p, "ponto", 6.3, 1.95, 8.6 + 2.4, 1.8, esp=.1)
    p.solido(-7, 7, -3.4, -3, 0, 9.4)
    p.solido(-7, -6.6, -3, -.4, 0, 9.4)
    p.solido(6.6, 7, -3, -.4, 0, 9.4)
    p.solido(-7.8, 7.8, -4.2, 1.8, 9.4, 10)


@peca("banca")
def banca(p):
    """Banca de jornal de lata, com porta meio aberta e revistas."""
    with p.cor("#C7A63A"):
        bx(p, "metal_pintado", -5, 5, -6, 0, .3, 9, "y+", .08)
        for a, b in ((-5, -4.4), (4.4, 5)):
            bx(p, "metal_pintado", a, b, -.4, 0, .3, 9)
        bx(p, "metal_pintado", -5, 5, -.4, 0, .3, 2.6)
    with p.cor("#3E4A4C"):
        bx(p, "metal_pintado", -5.6, 5.6, -6.6, 1.8, 9, 9.7, "", .12)
        bx(p, "cimento", -5.2, 5.2, -6.2, .2, 0, .3)
        vira(p, "porta_aco", [(-4.4, -.3, 7.0), (4.4, -.3, 7.0), (4.4, -.3, 9), (-4.4, -.3, 9)], Y)
    with p.cor(ESCURO):
        vira(p, "liso", [(-4.4, -2.0, 2.6), (4.4, -2.0, 2.6), (4.4, -2.0, 9), (-4.4, -2.0, 9)], Y)
    for z in (2.7, 4.8):
        sinal(p, "prat_caixa", (4.3, -1.7 + .3 * (z < 3), z), (-4.3, -1.7 + .3 * (z < 3), z), (-4.3, -1.95 + .3 * (z < 3), z + 1.9), (4.3, -1.95 + .3 * (z < 3), z + 1.9))
    with p.como("Placa"):
        for x, c in ((-6.0, "cartaz_radio"), (6.0, "cartaz_festa")):
            pass
    p.solido(-5, 5, -6, 0, 0, 9.7)


@peca("lixeira")
def lixeira(p):
    with p.cor("#2F6A4A"):
        p.torno("plastico_bege", [(1.0, 0), (1.25, 4.0), (1.35, 4.05), (1.35, 4.3), (1.2, 4.3), (1.0, .3), (0, .3)], (0, 0, 0), Z, 12)
    r = p.r
    for x, y, k in ((1.9, .3, 1.0), (2.9, -.6, .8), (-1.7, -.6, .9)):
        with p.cor("#2B2C2E"):
            p.macia("lona", x - k, x + k, y - k * .8, y + k * .8, 0, 1.7 * k, .5 * k, .05, 1, "z-", f=lambda q: q + .08 * np.sin(q[[1, 2, 0]] * 5))
    p.solido(-1.2, 1.2, -1.2, 1.2, 0, 4.2)


@peca("cone")
def cone(p):
    with p.cor("#E0551E"):
        bx(p, "plastico_bege", -.85, .85, -.85, .85, 0, .16, "z-", .04)
        p.torno("plastico_bege", [(.62, .16), (.36, 1.5)], (0, 0, 0), Z, 12)
        p.torno("plastico_bege", [(.27, 2.0), (.12, 2.8), (0, 2.8)], (0, 0, 0), Z, 12)
    with p.cor("#EDEBE4"):
        p.torno("plastico_bege", [(.36, 1.5), (.27, 2.0)], (0, 0, 0), Z, 12)


@peca("cavalete")
def cavalete(p):
    """Barreira zebrada de obra."""
    for x in (-3, 3):
        for s in (-1, 1):
            with p.cor("#D8D5CB"):
                p.tubo("madeira_velha", [(x, s * 1.3, 0), (x, 0, 4.4)], .16, 4)
    for z in (2.6, 3.9):
        for y, s in ((.36, 1), (.12, -1)):
            a, b = (3.8, -3.8) if s > 0 else (-3.8, 3.8)
            sinal(p, "faixa_zebra", (a, y, z - .45), (b, y, z - .45), (b, y, z + .45), (a, y, z + .45))
        with p.cor("#D8D5CB"):
            bx(p, "madeira_velha", -3.8, 3.8, .13, .35, z - .45, z + .45, "y- y+")
    p.solido(-3.8, 3.8, -1, 1, 0, 4.4)


@peca("carrinho")
def carrinho(p):
    """Carrinho de supermercado."""
    m = "cromado"
    sec = lambda z, k: [(-1.0 * k, -1.7 * k, z), (1.0 * k, -1.7 * k, z), (.82 * k, 1.9 * k, z), (-.82 * k, 1.9 * k, z)]
    for z, k in ((2.0, .86), (3.9, 1.0)):
        p.tubo(m, sec(z, k), .055, 5, False, True)
    a, b = sec(2.0, .86), sec(3.9, 1.0)
    for i in range(4):
        n = 5 if i % 2 == 0 else 8
        for t in np.linspace(0, 1, n + 1)[:-1]:
            q = lambda s: tuple(np.array(s[i]) + (np.array(s[(i + 1) % 4]) - np.array(s[i])) * t)
            p.tubo(m, [q(a), q(b)], .026, 3, False)
    for t in np.linspace(.1, .9, 6):
        q = lambda s, i, j: tuple(np.array(s[i]) + (np.array(s[j]) - np.array(s[i])) * t)
        p.tubo(m, [q(a, 0, 3), q(a, 1, 2)], .026, 3, False)
    for s in (-1, 1):
        p.tubo(m, [(s * .95, -1.9, 4.2), (s * .9, -1.75, 2.0), (s * .8, -1.6, .6), (s * .8, 1.6, .6)], .06, 5, False)
        for y in (-1.5, 1.5):
            p.torno(PRETO, [(.0, -.09), (.28, -.09), (.3, 0), (.28, .09), (0, .09)], (s * .8, y, .3), X, 10)
    with p.cor("#B3231B"):
        p.tubo("plastico_bege", [(-1.0, -1.95, 4.2), (1.0, -1.95, 4.2)], .11, 7)


@peca("entulho_a", "entulho_b", "entulho_c")
def entulho_peca(p):
    k = "abc".index(p.chave[-1])
    W, D, H, n = ((7, 5, 3.6, 26), (12, 8, 5.4, 44), (4, 3, 1.8, 12))[k]
    entulho(p, -W, W, -D, D, H, n, semente=31 + k)
    r = p.r
    for _ in range(4 + 2 * k):
        with p.em(mov(r.uniform(-W, W) * .6, r.uniform(-D, D) * .6, r.uniform(.6, H * .6)), rot(Z, r.uniform(0, 180)), rot(X, r.uniform(-25, 25))):
            with p.cor("#6F5540"):
                bx(p, "madeira_velha", -.2, .2, -r.uniform(2, 4), r.uniform(2, 4), -.2, .2)
    for _ in range(4):
        x, y = r.uniform(-W, W) * .6, r.uniform(-D, D) * .6
        p.tubo("ferrugem", [(x, y, .3), (x + r.uniform(-1, 1), y, 2.6), (x + r.uniform(-2, 2), y + 1, 3.8)], .06, 4, False)
    p.solido(-W * .8, W * .8, -D * .8, D * .8, 0, H * .55)


# ------------------------------------------------------------------------------------------------ árvores
UVF = [(.01, .51), (.51, .51), (.01, .01), (.51, .01)]


def ramo(p, c, r, tipo, dirs, tom=None):
    """Placa de folhas virada para fora (dirs), com normal de esfera: a copa recebe luz como um volume."""
    U = UVF[tipo]
    uv = np.array([(U[0], U[1]), (U[0] + .48, U[1]), (U[0] + .48, U[1] + .48), (U[0], U[1] + .48)])
    n = uni(dirs)
    t = uni(np.cross(n, Z if abs(n[2]) < .9 else X))
    b = np.cross(n, t)
    a = p.r.uniform(-.5, .5)
    t, b = t * math.cos(a) + b * math.sin(a), b * math.cos(a) - t * math.sin(a)
    P = np.array([c - t * r - b * r, c + t * r - b * r, c + t * r + b * r, c - t * r + b * r])
    if normal_pol(P) @ n < 0:
        P = P[::-1]
    N = np.array([uni(n + .5 * (q - c) / r) for q in P])
    with p.cor(tom) if tom else p.como(p.parte):
        p.poly("folhagem", P, n=N, uv=uv)
        p.poly("folhagem", P[::-1], n=N[::-1], uv=uv[::-1])


def copa(p, c, R, n, tipo, tam, achata=.75, tom=None):
    """n placas espalhadas pela casca de um elipsoide."""
    for k in range(n):
        z = 1 - 2 * (k + .5) / n * .86
        a = k * 2.39996
        s = math.sqrt(1 - z * z)
        d = vec(s * math.cos(a), s * math.sin(a), z)
        j = p.r.uniform(.72, 1.0)
        ramo(p, vec(*c) + d * vec(R, R, R * achata) * j, tam * p.r.uniform(.85, 1.2), tipo, d * vec(1, 1, 1.2) + vec(0, 0, .25), tom)


def tronco(p, pts, raios, mat="casca", seg=8):
    p.tubo(mat, pts, raios[0], seg, False, raios=raios)


@peca("arvore_a")
def arvore_a(p):
    """Mangueira: copa larga e escura."""
    with p.cor("#8A7A66"):
        tronco(p, [(0, 0, -.3), (.2, .1, 3), (0, .4, 7), (.3, .2, 10)], [1.25, .9, .75, .6])
        for a, l in ((20, 7), (140, 6.5), (260, 7.2)):
            t = math.radians(a)
            tronco(p, [(0, .3, 7), (l * .5 * math.cos(t), l * .5 * math.sin(t), 11), (l * math.cos(t), l * math.sin(t), 14)], [.5, .38, .2], seg=6)
        for a in range(5):
            t = a * 1.256
            tronco(p, [(.4 * math.cos(t), .4 * math.sin(t), 1.2), (1.8 * math.cos(t), 1.8 * math.sin(t), -.2)], [.45, .12], seg=5)
    with p.como("Folhas"):
        for x, y, z, r, n, t in ((6.4, 2.6, 14.6, 4.6, 12, 1), (-5.2, 4.4, 15.6, 4.8, 12, 1), (-1.4, -6.8, 14.4, 4.6, 12, 1), (5.0, -4.6, 17.2, 4.0, 9, 0), (-.6, .8, 19.6, 5.4, 15, 1), (-5.6, -2.6, 18.2, 3.6, 8, 0)):
            copa(p, (x, y, z), r, n, t, r * .72, .72)
    p.solido(-1, 1, -1, 1, 0, 14)


@peca("arvore_b")
def arvore_b(p):
    """Árvore de calçada, mais alta e clara."""
    with p.cor("#9A8B78"):
        tronco(p, [(0, 0, -.3), (.1, 0, 4), (-.2, .2, 9), (.2, 0, 14)], [.8, .6, .5, .3])
        for a, l, z in ((60, 4.5, 8), (200, 5, 9.5), (320, 4.2, 11)):
            t = math.radians(a)
            tronco(p, [(0, .1, z), (l * math.cos(t), l * math.sin(t), z + 4.6)], [.3, .12], seg=5)
    with p.como("Folhas"):
        for x, y, z, r, n, t in ((2.6, 3.8, 13.6, 3.6, 10, 0), (-4.4, -1.8, 14.8, 3.6, 10, 0), (3.2, -2.8, 16.4, 3.6, 10, 1), (-.6, 1.0, 19.6, 4.2, 13, 0), (.6, .2, 24.0, 2.8, 8, 0)):
            copa(p, (x, y, z), r, n, t, r * .74, .84)
    p.solido(-.8, .8, -.8, .8, 0, 14)


@peca("ipe")
def ipe(p):
    """Ipê-amarelo florido."""
    with p.cor("#8F8272"):
        tronco(p, [(0, 0, -.3), (.2, 0, 5), (0, .3, 10)], [.85, .6, .45])
        for a, l in ((0, 6), (75, 5), (150, 6.2), (225, 5.4), (300, 6)):
            t = math.radians(a)
            tronco(p, [(0, .2, 8.4), (l * .45 * math.cos(t), l * .45 * math.sin(t), 13), (l * math.cos(t), l * math.sin(t), 17)], [.34, .24, .10], seg=5)
    with p.como("Folhas"):
        for x, y, z, r, n in ((5.4, .2, 16.4, 3.4, 10), (1.6, 5.0, 16.0, 3.3, 10), (-5.0, 3.2, 16.6, 3.4, 10), (-3.8, -4.0, 15.8, 3.3, 10), (3.2, -4.8, 16.8, 3.2, 9), (-.2, .2, 19.4, 4.2, 13)):
            copa(p, (x, y, z), r, n, 2, r * .74, .74)
    p.solido(-.8, .8, -.8, .8, 0, 14)


@peca("palmeira")
def palmeira(p):
    """Coqueiro de praça."""
    P = [(0, 0, -.2), (.5, .1, 6), (1.3, .2, 13), (1.7, .3, 20), (1.8, .3, 25)]
    with p.cor("#A89A84"):
        tronco(p, P, [.95, .62, .52, .46, .42], seg=8)
    with p.como("Folhas"):
        for k in range(13):
            t = k * 2.39996
            up = .55 if k % 3 else 1.0
            c, s = math.cos(t), math.sin(t)
            L = 9.5 * p.r.uniform(.9, 1.05)
            C = [(1.8 + c * L * u, .3 + s * L * u, 25 + up * 5.0 * u - 9.0 * u * u * (1.1 - .3 * up)) for u in (0, .25, .5, .75, 1)]
            w = [1.2, 1.9, 1.9, 1.5, .5]
            G = [[(x + s * w[i] * q, y - c * w[i] * q, z - .45 * abs(q) * w[i]) for q in (-1, 0, 1)] for i, (x, y, z) in enumerate(C)]
            uv = [[(.5 + .46 * q, .02 + .96 * i / 4) for q in (-1, 0, 1)] for i in range(5)]
            p.malha("palma", G, np.array(uv), dupla=.02)
    with p.cor("#7E8C3A"):
        for k in range(5):
            t = k * 1.256
            p.torno("plastico_bege", [(0, -.6), (.42, -.3), (.5, .1), (.3, .5), (0, .6)], (1.8 + .7 * math.cos(t), .3 + .7 * math.sin(t), 24.3), Z, 7)
    p.solido(-.8, .8, -.8, .8, 0, 18)


@peca("arvore_caida")
def arvore_caida(p):
    """Árvore arrancada atravessada: raiz para -x, copa para +x."""
    with p.cor("#8A7A66"):
        tronco(p, [(-13, 0, 2.4), (-5, .4, 1.8), (3, -.2, 1.6), (9, .5, 2.4)], [1.1, .95, .8, .5])
        for a in range(9):
            t = a * .698
            tronco(p, [(-12.6, 0, 2.4), (-13.8, 2.2 * math.cos(t), 2.4 + 2.0 * math.sin(t)), (-14.4 - .4 * (a % 3), 3.6 * math.cos(t + .2), 2.4 + 3.2 * math.sin(t + .2))], [.45, .28, .08], seg=5)
        for a, l in ((40, 6), (-35, 6.5), (80, 4.5), (-80, 4.8)):
            t = math.radians(a)
            tronco(p, [(5, 0, 1.8), (5 + l * math.cos(t), l * math.sin(t), 3.2)], [.4, .12], seg=5)
    with p.cor("#7B5A40"):
        p.macia("terra", -14.2, -12.4, -2.6, 2.6, .2, 4.8, .8, .2, 2, f=lambda q: q + .25 * np.sin(q[[1, 2, 0]] * 2.3))
    with p.como("Folhas"):
        copa(p, (11, 0, 4.0), 6.4, 26, 1, 3.4, .55)
    p.solido(-14, 7, -1.2, 1.2, 0, 3)
    p.solido(6, 15, -4, 4, 0, 3)


@peca("moita_a", "moita_b", "capim_alto")
def moita_solta(p):
    t = {"moita_a": 0, "moita_b": 1, "capim_alto": 3}[p.chave]
    moita(p, 0, 0, 0, 2.0 if t < 3 else 1.5, t, 8)


@peca("galhos")
def galhos(p):
    """Galhos e folhas que o vento deixou na pista (passa por cima)."""
    r = p.r
    with p.cor("#7E6E5A"):
        for _ in range(6):
            x, y, a = r.uniform(-3, 3), r.uniform(-3, 3), r.uniform(0, 6.28)
            l = r.uniform(1.5, 3.4)
            tronco(p, [(x, y, .18), (x + l * math.cos(a), y + l * math.sin(a), .35), (x + 1.7 * l * math.cos(a + .3), y + 1.7 * l * math.sin(a + .3), .2)], [.14, .10, .04], seg=4)
    with p.como("Folhas"):
        for _ in range(8):
            ramo(p, vec(r.uniform(-4, 4), r.uniform(-4, 4), .35), r.uniform(.9, 1.5), r.choice([0, 1]), vec(r.uniform(-.4, .4), r.uniform(-.4, .4), 1))


@peca("poca_a", "poca_b", "poca_c", "poca_d")
def poca_solta(p):
    k = "abcd".index(p.chave[-1])
    U = [(0, .5), (.5, .5), (0, 0), (.5, 0)][k]
    a, b = ((7, 5), (5, 7.5), (9, 6), (4, 4))[k]
    p.poly("poca", [(-a, -b, 0), (a, -b, 0), (a, b, 0), (-a, b, 0)], uv=np.array([U, (U[0] + .5, U[1]), (U[0] + .5, U[1] + .5), (U[0], U[1] + .5)]))


# ------------------------------------------------------------------------------------------------ carros
def carro_rua(p, L, W, belt, capo, teto, cab, arcos, cor, R=1.45, tipo="sedan"):
    """Carro sem marca. cab = (y base do para-brisa, y topo, y topo atrás, y base atrás); teto = z do teto; belt = linha da cintura; capo = z do capô."""
    h = L / 2
    sol = 1.15
    w = lambda y: W * float(np.interp(abs(y), [0, h * .72, h * .93, h], [1, 1, .95, .80]))
    fz = lambda z: float(np.interp(z, [sol, sol + 1.2, belt], [.95, 1.0, .955]))
    y0, y1, y2, y3 = cab
    zt = lambda y: float(np.interp(y, [-h, y3, y0, h], [capo[1], belt, belt, capo[0]]))
    s_ = lambda y, z: w(y) * fz(z)
    ys = sorted(set([-h, -h * .93, -h * .72, y3, (y3 + y0) / 2, y0, h * .72, h * .93, h] + [c + (R + .28) * math.cos(a) for c in arcos for a in np.linspace(0, math.pi, 9)]))
    Rr = R + .28
    OMB = .20   # ombro chanfrado entre a lateral e o capô

    def base(y):
        for c in arcos:
            if abs(y - c) < Rr - 1e-6:
                return R + math.sqrt(Rr ** 2 - (y - c) ** 2)
        return sol
    topo = lambda y: s_(y, zt(y)) - OMB
    with p.cor(cor):
        for s in (-1, 1):
            for a, b in zip(ys[:-1], ys[1:]):
                za, zb = base(a), base(b)
                for f0, f1 in ((0, .45), (.45, 1)):
                    q = lambda y, z0, f: (s * s_(y, z0 + (zt(y) - OMB - z0) * f), y, z0 + (zt(y) - OMB - z0) * f)
                    Q = [q(a, za, f0), q(b, zb, f0), q(b, zb, f1), q(a, za, f1)]
                    vira(p, "pintura", Q, (s, .25 * np.sign(a) if abs(a) > h * .7 else 0, .15))
                vira(p, "pintura", [(s * s_(a, zt(a) - OMB), a, zt(a) - OMB), (s * s_(b, zt(b) - OMB), b, zt(b) - OMB), (s * topo(b), b, zt(b)), (s * topo(a), a, zt(a))], (s, 0, 1))
        # capô, tampa e bicos
        for A in ([y0, h * .72, h * .93, h], [-h, -h * .93, -h * .72, y3]):
            for a, b in zip(A[:-1], A[1:]):
                for u0, u1, e0, e1 in ((-1, -.6, 0, .06), (-.6, .6, .06, .06), (.6, 1, .06, 0)):
                    vira(p, "pintura", [(u0 * topo(a), a, zt(a) + e0), (u1 * topo(a), a, zt(a) + e1), (u1 * topo(b), b, zt(b) + e1), (u0 * topo(b), b, zt(b) + e0)], Z)
        for y, r_ in ((h, 1), (-h, -1)):
            vira(p, "pintura", [(-s_(y, sol), y, sol), (s_(y, sol), y, sol), (s_(y, zt(y) - OMB), y, zt(y) - OMB), (topo(y), y, zt(y) + .06), (-topo(y), y, zt(y) + .06), (-s_(y, zt(y) - OMB), y, zt(y) - OMB)], (0, r_, 0))
        # cabine
        xb, xt = W * .945 - OMB, W * .80
        tk = .22
        for s in (-1, 1):
            B, T_ = lambda y: (s * xb, y, belt), lambda y: (s * xt, y, teto - tk)
            vira(p, "pintura", [B(y0), B(y3), T_(y2), T_(y1)], (s, 0, .2))
            vira(p, "pintura", [T_(y1), T_(y2), (s * (xt - .3), y2 + .3, teto), (s * (xt - .3), y1 - .3, teto)], (s, 0, 1))
        vira(p, "pintura", [(-xt + .3, y1 - .3, teto), (xt - .3, y1 - .3, teto), (xt - .3, y2 + .3, teto), (-xt + .3, y2 + .3, teto)], Z)
        for yb_, yt_, yr, r_ in ((y0, y1, y1 - .3, 1), (y3, y2, y2 + .3, -1)):
            vira(p, "pintura", [(-xb, yb_, belt), (xb, yb_, belt), (xt, yt_, teto - tk), (-xt, yt_, teto - tk)], (0, r_, .5))
            vira(p, "pintura", [(-xt, yt_, teto - tk), (xt, yt_, teto - tk), (xt - .3, yr, teto), (-xt + .3, yr, teto)], (0, r_ * .5, 1))
    teto -= tk
    # frestas das portas, friso e soleira
    cs = {"van": [.02, .34, .70], "picape": [.03, .97], "caminhao": [.05, .95]}.get(tipo, [.0, .47, .93])
    with p.como("Vidro"), p.cor("#1D2527"):
        for s in (-1, 1):
            G_ = [(sol + .12, .0), (belt - OMB - .02, .0)]
            for t in cs:
                y = y0 - .25 + (y3 - y0 + .4) * t
                y = next((c + np.sign(y - c) * (Rr + .12) for c in arcos if abs(y - c) < Rr + .12), y)
                for za, zb in ((sol + .1, sol + 1.2), (sol + 1.2, belt - OMB)):
                    vira(p, "liso", [(s * (s_(y, za) + .014), y - .035, za), (s * (s_(y, za) + .014), y + .035, za), (s * (s_(y, zb) + .014), y + .035, zb), (s * (s_(y, zb) + .014), y - .035, zb)], (s, 0, 0))
            ym = [q for q in ys if min(arcos) + Rr + .1 < q < max(arcos) - Rr - .1] if len(arcos) > 1 else []
            if len(ym) > 1:
                za = sol + 1.15
                bx(p, "liso", *sorted((s * (s_(ym[0], za) - .02), s * (s_(ym[0], za) + .07))), min(arcos) + Rr + .1, max(arcos) - Rr - .1, za, za + .22)
        for x in (-W * .30, W * .12):  # limpadores
            p.tubo("liso", [(x + .9, y0 + .12, belt + .06), (x - .4, y0 - (y0 - y1) * .32, belt + (teto - belt) * .34)], .03, 3, False)
    # vidros escuros por cima da lataria
    with p.como("Vidro"), p.cor("#1D2527"):
        def painel(A, B, C, D, ref, m=.16):
            A, B, C, D = map(lambda q: vec(*q), (A, B, C, D))
            c = (A + B + C + D) / 4
            k = lambda q: q + uni(c - q) * m * 1.3
            n = uni(normal_pol(np.array([A, B, C, D])))
            n = n if n @ vec(*ref) > 0 else -n
            vira(p, "liso", [k(q) + n * .03 for q in (A, B, C, D)], ref)
        painel((-xb, y0, belt), (xb, y0, belt), (xt, y1, teto), (-xt, y1, teto), (0, 1, .5), .2)
        painel((-xb, y3, belt), (xb, y3, belt), (xt, y2, teto), (-xt, y2, teto), (0, -1, .5), .2)
        for s in (-1, 1):
            cs = {"van": [.0, .30, .62, .97], "picape": [0, .97], "caminhao": [0, .97]}.get(tipo, [0, .52, .98])
            for a, b in zip(cs[:-1], cs[1:]):
                yb = lambda t: y0 + (y3 - y0) * t
                yt = lambda t: y1 + (y2 - y1) * t
                painel((s * xb, yb(a), belt), (s * xb, yb(b), belt), (s * xt, yt(b), teto), (s * xt, yt(a), teto), (s, 0, .2), .15)
    # rodas, caixas e soleira
    for c in arcos:
        for s in (-1, 1):
            A = [(c + Rr * math.cos(a), R + Rr * math.sin(a)) for a in np.linspace(0, math.pi, 9)]
            for (ya, za), (yb, zb) in zip(A[:-1], A[1:]):
                vira(p, PRETO, [(s * s_(ya, za), ya, za), (s * W * .6, ya, za), (s * W * .6, yb, zb), (s * s_(yb, zb), yb, zb)], (0, c - (ya + yb) / 2, R - (za + zb) / 2))
            vira(p, PRETO, [(s * W * .6, y, z) for y, z in A], (s, 0, 0))
            p.torno(PRETO, [(0, -.40), (R * .9, -.42), (R, -.30), (R, .30), (R * .92, .44), (R * .62, .42)], (s * W * .84, c, R), X * s, 14)
            with p.cor("#C6C8C4"):
                p.torno("metal_pintado", [(R * .64, .38), (R * .55, .28), (R * .3, .34), (R * .18, .42), (0, .43)], (s * W * .84, c, R), X * s, 10)
    p.chao(PRETO, -W * .93, W * .93, -h * .97, h * .97, sol, baixo=True)
    # para-choques, faróis, lanternas, placa, retrovisores, maçanetas
    for s, y in ((1, h), (-1, -h)):
        with p.cor("#6F6F6C"):
            p.macia(PRETO, -W * .92, W * .92, min(y - s * .5, y + s * .34), max(y - s * .5, y + s * .34), sol - .05, sol + .85, .16, 0, 1, leve=True)
        with p.cor("#C6C8C4"):
            vira(p, "metal_pintado", [(-.7, y + s * .36, sol + .18), (.7, y + s * .36, sol + .18), (.7, y + s * .36, sol + .64), (-.7, y + s * .36, sol + .64)], (0, s, 0))
    zf = zt(h)
    with p.cor("#222423"):
        bx(p, PRETO, -W * .42, W * .42, h, h + .05, sol + 1.0, zf - .22)
    for s in (-1, 1):
        with p.cor("#C6C8C4"):
            bx(p, "metal_pintado", s * W * .47, s * W * .76, h - .1, h + .07, sol + 1.0, zf - .2)
        with p.cor("#9E1814"):
            bx(p, "liso", s * W * .50, s * W * .77, -h - .06, -h + .1, sol + 1.0, zt(-h) - .25)
        with p.cor(cor):
            p.macia("pintura", *sorted((s * (W * .95), s * (W * .95 + .75))), y0 - 1.0, y0 - .7, belt + .05, belt + .6, .10, 0, 1, leve=True)
        for t in ((.35, .85) if tipo != "picape" else (.6,)):
            yy = y0 + (y3 - y0) * t
            bx(p, "cromado", s * (s_(yy, belt - .4) - .02), s * (s_(yy, belt - .4) + .07), yy - .3, yy + .3, belt - .55, belt - .42)
    p.solido(-W, W, -h, h, 0, teto)


CARROS = {"carro_hatch": (13.6, 3.05, 3.55, (3.15, 3.5), 5.55, (3.0, 1.1, -4.4, -6.3), (4.4, -4.1), "#B5443A", 1.35, "sedan"),
          "carro_sedan": (16.4, 3.15, 3.55, (3.2, 3.45), 5.45, (3.4, 1.4, -2.7, -4.6), (5.1, -4.9), "#C9C6BC", 1.40, "sedan"),
          "carro_perua": (16.8, 3.35, 4.35, (3.9, 4.2), 7.6, (7.4, 6.0, -7.4, -8.0), (5.2, -5.0), "#D9D2BE", 1.45, "van"),
          "carro_picape": (17.6, 3.35, 3.95, (3.5, 3.9), 6.2, (3.6, 2.0, -.8, -1.4), (5.6, -5.4), "#39566B", 1.60, "picape")}
for _n, _a in CARROS.items():
    PECAS[_n] = (lambda a: lambda p: carro_rua(p, *a))(_a)


@peca("carro_picape")
def picape(p):
    carro_rua(p, *CARROS["carro_picape"])
    with p.cor("#1E1F20"):  # caçamba
        oco(p, PRETO, -2.8, 2.8, -8.2, -1.8, 2.2, 3.96, "z+")
    with p.cor("#6F5540"):
        bx(p, "madeira_velha", -1.8, 1.2, -6.4, -3.4, 2.2, 4.5, "z-")


@peca("caminhao")
def caminhao(p):
    """Caminhão-baú abandonado: bom para bloquear meia pista."""
    with p.em(mov(0, 10.5, 0)):
        carro_rua(p, 9.4, 4.6, 5.6, (5.2, 5.6), 9.2, (4.2, 3.2, -4.2, -4.5), (.6,), "#B8892E", 1.9, "caminhao")
    p.cols.clear()
    with p.cor("#D5D2C6"):
        bx(p, "zinco", -5.0, 5.0, -15, 5.0, 3.6, 14.0, "z-")
    with p.cor("#7A7D7C"):
        for x in (-5.0, 5.0):
            for z in (3.6, 13.8):
                bx(p, "metal_pintado", x - .12, x + .12, -15.1, 5.1, z - .15, z + .15)
        for x in (-5, 0, 5):
            bx(p, "metal_pintado", x - .12, x + .12, -15.15, -14.95, 3.6, 14)
        bx(p, "ferro", -1.6, 1.6, -14.5, 10, 2.6, 3.6)
    for y in (-11.4,):
        for s in (-1, 1):
            for dx in (0, 1.15):
                p.torno(PRETO, [(0, -.44), (1.7, -.46), (1.9, -.32), (1.9, .32), (1.75, .48), (1.2, .46)], (s * (4.2 - dx), y, 1.9), X * s, 14)
            with p.cor("#A9ABA8"):
                p.torno("metal_pintado", [(1.2, .4), (.9, .2), (.5, .3), (0, .4)], (s * 4.2, y, 1.9), X * s, 10)
    with p.como("Placa"):
        for s in (-1, 1):
            a, b = (-13.5, 3.5) if s > 0 else (3.5, -13.5)
            sinal(p, "loja_moveis", (s * 5.03, a, 7.3), (s * 5.03, b, 7.3), (s * 5.03, b, 10.4), (s * 5.03, a, 10.4))
    p.solido(-5, 5, -15, 15.2, 0, 14)


# ------------------------------------------------------------------------------------------------ morro do fundo
@peca("morro_a", "morro_b")
def morro(p):
    """Morro com casario e caixa-d'água no alto, para fechar o horizonte. 340 de frente, olha para +y."""
    s = 3 if p.chave[-1] == "a" else 11
    r = random.Random(s)
    f = lambda x, y: max(0, 62 * math.exp(-((x + 30 * math.sin(s)) / 105) ** 2) * (1 + .22 * math.sin(x * .045 + s) + .12 * math.sin(x * .11)) + 24 * math.exp(-((x - 95) / 55) ** 2)) * max(0, min(1, (80 - y) / 105)) ** 1.15
    xs, ys = np.linspace(-170, 170, 22), np.linspace(80, -40, 9)
    p.malha("capim", [[(x, y, f(x, y) - .5) for x in xs] for y in ys], np.array([[(x / 40, y / 40) for x in xs] for y in ys]))
    toms = ["#E3B04E", "#DD8A78", "#74AECB", "#EFE2C2", "#86B583", "#B0654A"]
    for _ in range(105):
        x, y = r.uniform(-140, 150), r.uniform(-20, 66)
        z = f(x, y)
        if z < 4:
            continue
        w, d, h = r.uniform(4.5, 8), r.uniform(4, 6), r.uniform(5, 10)
        t = r.choice(toms)
        with p.em(mov(x, y, z - 3), rot(Z, r.uniform(-14, 14))):
            tij = t == "#B0654A"
            with p.cor("#C98F74" if tij else t):
                bx(p, "tijolo" if tij else "parede", -w, w, -d, d, 0, h + 3, "z- z+ y-")
            with p.cor("#8E8578"):
                p.chao("zinco", -w - .4, w + .4, -d - .4, d + .4, h + 3.05)
            with p.cor("#20262A"):
                for k in range(r.choice((1, 2, 2))):
                    xx = -w * .5 + k * w
                    for zz in ([4.6] if h < 7.5 else [4.6, 8.6]):
                        vira(p, "liso", [(xx - 1, d + .04, zz), (xx + 1, d + .04, zz), (xx + 1, d + .04, zz + 2.2), (xx - 1, d + .04, zz + 2.2)], Y)
            if r.random() < .3:
                with p.cor("#2F6DA3"):
                    p.torno("plastico_bege", [(1.2, h + 3), (1.4, h + 5), (0, h + 5.4)], (w * .4, 0, 0), Z, 8)
    for _ in range(16):
        x, y = r.uniform(-160, 160), r.uniform(-10, 72)
        with p.como("Folhas"):
            copa(p, (x, y, f(x, y) + 5), 6, 7, 1, 5.5, .8)


@peca("serra")
def serra(p):
    """Linha de serra azulada bem ao fundo (600 de frente)."""
    f = lambda x, a: 40 + 34 * math.sin(x * .011 + a) + 16 * math.sin(x * .031 + 2 * a) + 7 * math.sin(x * .083 + a)
    with p.cor("#5E6E78"):
        for a, y, k in ((1.0, 0, 1.0), (2.6, 40, .66)):
            xs = np.linspace(-300, 300, 31)
            p.malha("capim", [[(x, y, -4) for x in xs], [(x, y - 30, max(2, f(x, a)) * k) for x in xs]], np.array([[(x / 60, 0) for x in xs], [(x / 60, 1.4) for x in xs]]))
