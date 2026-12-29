"""lb_rural.py — a roça do Vale do Sossego (km 10 a 25): beira de estrada com cerca, plantações, pasto, árvores, máquinas, animais e casinhas.
Lotes de 50 de frente: y = 0 é a cerca (lateral 40 da estrada) e o terreno vai para -y, como os prédios da cidade. Story: LASTBUS-ROCA"""
from lb_props import *
from lb_predios import moita, paredes, laje, barrado, platibanda, medidor, letreiro, caixa_col

CEL = {"cana": (.01, .51), "milho": (.51, .51), "colon": (.01, .01), "girassol": (.51, .01)}
CERCA = 11.5                            # a cerca fica a esta distância da beira da pista (28 + 11,5 = 39,5)


def pe(p, cel, x, y, z, larg, alt, ang=0.0, cai=0.0, tom=None, meio=False):
    """Um quadro da folha de plantações, em pé, com as duas faces e a mesma normal para cima (a planta recebe luz como volume). meio = só a metade do quadro."""
    u0, v0 = CEL[cel]
    c, s = math.cos(ang), math.sin(ang)
    a, b = (u0, u0 + .48) if p.r.random() < .5 else (u0 + .48, u0)
    if meio:
        a, b = a * .75 + b * .25, a * .25 + b * .75
    h = larg / 2
    Q = [(x - c * h, y - s * h, z), (x + c * h, y + s * h, z), (x + c * h - s * cai, y + s * h + c * cai, z + alt), (x - c * h - s * cai, y - s * h + c * cai, z + alt)]
    uv = np.array([(a, v0), (b, v0), (b, v0 + .48), (a, v0 + .48)])
    with p.cor(tom) if tom else p.como(p.parte):
        for f in (-1, 1):
            n = np.array([uni((-s * .35 * f, c * .35 * f, .9))] * 4)
            p.poly("lavoura", Q[::f], n=n, uv=uv[::f])


def tufo(p, x, y, r, alt, n=2, tom=None):
    """Moita de capim alto: n quadros cruzados."""
    a0 = p.r.uniform(0, math.pi)
    for k in range(n):
        pe(p, "colon", x, y, -.15, 2 * r, alt * p.r.uniform(.85, 1.1), a0 + math.pi * k / n, p.r.uniform(-.5, .5), tom)


def mourao(p, x, y, alt=5.0, r=.32, inc=0.0):
    a = p.r.uniform(0, 6)
    with p.cor(p.r.choice(["#8B7A66", "#7C6B58", "#96866F"])):
        p.tubo("madeira_velha", [(x, y, -.3), (x + inc * math.cos(a), y + inc * math.sin(a), alt)], r, 6)


def cerca(p, x0, x1, y, passo=8.33, fios=4, sem=()):
    """Cerca de arame farpado entre x0 e x1. sem = [(a, b)] vãos abertos."""
    n = max(1, int(round((x1 - x0) / passo)))
    X_ = [x0 + (x1 - x0) * k / n for k in range(n + 1)]
    fora = lambda x: any(a < x < b for a, b in sem)
    for k, x in enumerate(X_[:-1]):
        if not fora(x):
            mourao(p, x + .4, y, p.r.uniform(4.6, 5.3), p.r.uniform(.26, .36), p.r.uniform(0, .3))
    with p.cor("#6E6A63"):
        for a, b in zip(X_[:-1], X_[1:]):
            if fora((a + b) / 2):
                continue
            for z in np.linspace(1.1, 4.3, fios):
                p.tubo("ferro", [(a, y + .28, z), ((a + b) / 2, y + .28, z - .10), (b, y + .28, z)], .045, 3, False)
            p.solido(a, b, y - .3, y + .3, 0, 4.6)


def cupim(p, x, y, r, h):
    """Cupinzeiro de terra vermelha."""
    with p.cor("#B0674A"):
        perfil = [(r, -.2), (r * .93, h * .22), (r * .72, h * .52), (r * .48, h * .80), (r * .20, h * .97), (0, h)]
        p.torno("terra", perfil, (x, y, 0), Z, 9)
        p.torno("terra", [(q * .55, z * .6) for q, z in perfil], (x + r * .75, y + r * .35, 0), Z, 7)


def pedra(p, x, y, r, tom="#9A9284"):
    with p.cor(tom):
        p.macia("concreto", x - r, x + r, y - r * .8, y + r * .8, -.2, r * .85, r * .42, .1, 1, leve=True)


# ------------------------------------------------------------------------------------------------ beira da estrada (50 de comprimento, encosta na pista em y = 0)
@peca("beira_a", "beira_b", "beira_c")
def beira(p):
    """Capim alto, cerca de arame e o que se acha na beira de uma estrada de roça."""
    q = "abc".index(p.chave[-1])
    cerca(p, -25, 25, -CERCA)
    for k in range(11):
        x = -23 + 46 * ((k * .618 + .13 * q) % 1)
        d = p.r.choice([p.r.uniform(-CERCA + .4, -CERCA + 3.4), p.r.uniform(-CERCA - 1.6, -CERCA - .6), p.r.uniform(-7.5, -3.2)])
        tufo(p, x, d, p.r.uniform(2.2, 3.6) * (.62 if d > -7.5 else 1), p.r.uniform(3.2, 6.2) * (.55 if d > -7.5 else 1))
    if q == 0:
        cupim(p, 9, -7.0, 1.5, 4.0)
        moita(p, -14, -8.6, 0, 2.0, 0, 6)
    elif q == 1:
        for x, y, r in ((-6, -5.6, 1.1), (-4.0, -6.6, .7), (15, -7.4, .9)):
            pedra(p, x, y, r)
        moita(p, 4, -8.8, 0, 2.3, 1, 7)
    else:
        moita(p, -19, -8.4, 0, 1.8, 0, 6)
        moita(p, 17, -8.8, 0, 2.2, 1, 6)
        with p.cor("#8B7A66"):
            p.tubo("madeira_velha", [(-3, -6.4, .5), (4.5, -7.4, .7)], .55, 8)


@peca("beira_porteira")
def beira_porteira(p):
    """Porteira de tábua fechada, com a plaquinha do sítio e o mata-burro de trilho."""
    n = "sitio_1"
    cerca(p, -25, 25, -CERCA, sem=((-9, 9),))
    with p.cor("#8A6A48"):
        for x in (-8.2, 8.2):
            p.tubo("madeira_velha", [(x, -CERCA, -.3), (x, -CERCA, 8.6)], .55, 8)
            p.torno("madeira_velha", [(.62, 0), (.40, .5), (0, .7)], (x, -CERCA, 8.6), Z, 8)
    with p.cor("#A5845C"):
        for z in (1.0, 2.2, 3.4, 4.6, 5.8):
            bx(p, "madeira_pintada", -7.5, 7.5, -CERCA - .15, -CERCA + .15, z - .32, z + .32, "", .04)
        for x in (-7.2, 0, 7.2):
            bx(p, "madeira_pintada", x - .3, x + .3, -CERCA + .15, -CERCA + .38, .5, 6.3, "y-", .04)
        p.tubo("madeira_pintada", [(-7.0, -CERCA + .30, .9), (6.8, -CERCA + .30, 5.9)], .22, 4)
    with p.cor("#8A6A48"):
        p.tubo("madeira_velha", [(-9.6, -CERCA, 8.0), (9.6, -CERCA, 8.0)], .34, 7)
    with p.como("Placa"):
        placa_f(p, n, 0, -CERCA + .42, 9.6, 8.4, tras=True, borda="#5A3E26")
    p.solido(-8.8, 8.8, -CERCA - .4, -CERCA + .4, 0, 6.4)
    p.chao("terra", -8, 8, -CERCA - 8, 0, .045)
    with p.cor("#6A625A"):
        for k in range(6):
            bx(p, "ferrugem", -7.4, 7.4, -8.6 + 1.1 * k, -8.1 + 1.1 * k, .05, .32, "z-")
    for x in (-13, -17.5, 13.5, 19, 23):
        tufo(p, x, -CERCA + p.r.uniform(.4, 3), p.r.uniform(2.2, 3.2), p.r.uniform(3.4, 5.6))


# ------------------------------------------------------------------------------------------------ plantações e pasto (lotes de 50 x 62)
def rocado(p, cel, alt, passo, tom_t="#B08468", y0=-5.0, y1=-61.0, larg=10.6, falha=.04):
    """Carreiras paralelas à estrada; a terra do pé fica escura entre elas."""
    with p.cor(tom_t):
        p.chao("terra", -25, 25, y1 - 1, y0 + 2.2, .035)
    y, k = y0, 0
    while y > y1:
        for j in range(5):
            if p.r.random() > falha:
                pe(p, cel, -20 + 10 * j + p.r.uniform(-.8, .8), y + p.r.uniform(-.7, .7), -.2, larg, alt * p.r.uniform(.88, 1.10), p.r.uniform(-.10, .10), p.r.uniform(-.6, .9))
        y -= passo * (1 if k < 3 else 1.35)          # as da frente mais juntas: tampam o fundo
        k += 1
    for j in range(4):                                # quadros atravessados: não se vê o vão olhando de lado
        for m in range(4):
            pe(p, cel, -24 + 16 * j + p.r.uniform(-1, 1), y0 - 7 - 14.5 * m, -.2, larg * 1.3, alt * p.r.uniform(.86, 1.05), math.pi / 2 + p.r.uniform(-.1, .1))


@peca("campo_cana")
def campo_cana(p):
    rocado(p, "cana", 13.4, 4.4)


@peca("campo_milho")
def campo_milho(p):
    rocado(p, "milho", 10.4, 4.0)


@peca("campo_girassol")
def campo_girassol(p):
    rocado(p, "girassol", 9.4, 4.2, larg=10.2, falha=.0)


@peca("campo_deitado")
def campo_deitado(p):
    """Plantação depois que o vento passou: tudo no chão, penteado para o mesmo lado."""
    with p.cor("#A07860"):
        p.chao("terra", -25, 25, -62, -2.8, .05)
    for k in range(26):
        x, y = p.r.uniform(-20, 20), p.r.uniform(-58, -7)
        u0, v0 = CEL[p.r.choice(["cana", "milho"])]
        c, s = math.cos(.5 + p.r.uniform(-.25, .25)), math.sin(.5)
        z = p.r.uniform(.2, .9)
        Q = [(x - s * 5, y + c * 5, .12), (x + s * 5, y - c * 5, .12), (x + s * 5 + c * 9, y - c * 5 + s * 9, z), (x - s * 5 + c * 9, y + c * 5 + s * 9, z)]
        with p.cor("#B9A67E"):
            p.poly("lavoura", Q, n=np.array([Z] * 4), uv=np.array([(u0, v0), (u0 + .48, v0), (u0 + .48, v0 + .48), (u0, v0 + .48)]))


def aneis_corpo(p, mat, R, seg=14):
    """Corpo de bicho em anéis: R = [(y, z, meia largura, para cima, para baixo, inclinação em graus)] do rabo ao focinho."""
    G, U, v = [], [], 0.0
    for i, (y, z, rx, ru, rd, inc) in enumerate(R):
        if i:
            v += math.hypot(y - R[i - 1][0], z - R[i - 1][1])
        c, s = math.cos(math.radians(inc)), math.sin(math.radians(inc))
        l, u = [], []
        for k in range(seg + 1):
            a = -math.pi / 2 - 2 * math.pi * k / seg
            w = (ru if math.sin(a) > 0 else rd) * math.sin(a)
            l.append((rx * math.cos(a), y - w * s, z + w * c))
            u.append((k / seg * .9, v / 8))
        G.append(l), U.append(u)
    p.malha(mat, G, np.array(U))


def boi(p, tom="#EDE6D8", tom2="#5C5650", pasta=True, junto=None):
    """Zebu (frente para +y): cupim nas costas, barbela, orelha caída. pasta = de cabeça baixa, comendo. junto = pernas em malhas separadas."""
    corpo = [(-3.62, 4.75, .10, .10, .12, 0), (-3.50, 4.60, .62, .62, .70, 0), (-3.05, 4.40, 1.02, 1.00, 1.05, 0), (-2.2, 4.25, 1.26, 1.18, 1.25, 0), (-.9, 4.15, 1.36, 1.18, 1.50, 0),
             (.5, 4.15, 1.33, 1.25, 1.48, 0), (1.25, 4.20, 1.22, 1.62, 1.42, 0), (1.80, 4.25, 1.08, 2.20, 1.42, 0), (2.25, 4.28, .96, 2.02, 1.45, -6), (2.75, 4.34, .82, 1.28, 1.42, -10)]
    if pasta:
        corpo += [(3.35, 4.05, .66, .86, 1.16, -32), (3.92, 3.40, .54, .62, .92, -48), (4.36, 2.72, .46, .48, .66, -58), (4.60, 2.30, .42, .42, .50, -62)]
        cab = mov(0, 4.52, 2.42) @ rot(X, -64)
    else:
        corpo += [(3.30, 4.72, .66, .92, 1.36, 28), (3.80, 5.30, .54, .66, 1.12, 38), (4.18, 5.80, .46, .48, .76, 44), (4.36, 6.02, .40, .38, .52, 46)]
        cab = mov(0, 4.10, 6.05) @ rot(X, -16)
    with p.cor(tom):
        aneis_corpo(p, "parede", corpo)
        with p.em(cab):
            aneis_corpo(p, "parede", [(-.42, .0, .10, .10, .12, 0), (-.30, .02, .40, .36, .42, 0), (.15, .02, .50, .42, .52, 0), (.62, -.02, .48, .38, .52, 0), (1.15, -.08, .38, .33, .44, 0), (1.70, -.14, .33, .28, .36, 0), (1.98, -.17, .34, .27, .33, 0)], 12)
            for s in (-1, 1):                                                                       # orelha comprida e caída
                p.malha("parede", [[(s * (.42 + a), .02 + b - .16 * w, -.02 - c + .05 * w) for w in (-1, 0, 1)] for a, b, c in ((0, 0, 0), (.34, .02, .16), (.62, .06, .52), (.74, .10, .96))], np.array([[(j / 6, i / 8) for j in range(3)] for i in range(4)]), dupla=.03)
        p.tubo("parede", [(0, -3.45, 5.15), (0, -3.80, 4.5), (0, -3.84, 3.2), (0, -3.80, 2.2)], .10, 5, False, raios=[.15, .11, .08, .07])
    for i, (x, y) in enumerate(((-.74, 2.05), (.74, 2.05), (-.80, -2.65), (.80, -2.65))):
        with p.como(f"Perna{i + 1}") if junto else p.como(p.parte):
            t = -1 if i > 1 else 1
            with p.cor(tom):
                p.tubo("parede", [(x, y, 4.1), (x, y + .05 * t, 3.0), (x, y + (.16 if i > 1 else -.02), 1.95), (x, y - (.12 if i > 1 else 0), 1.1), (x, y, .42)], .3, 8, raios=[.62, .50, .30, .21, .25])
            with p.cor("#2B2826"):
                p.torno("parede", [(.31, 0), (.27, .46), (0, .46)], (x, y + .03, 0), Z, 8)
    with p.cor(tom2):
        with p.em(cab):
            aneis_corpo(p, "parede", [(1.90, -.17, .36, .285, .345, 0), (2.14, -.19, .35, .26, .31, 0), (2.30, -.21, .22, .16, .19, 0), (2.36, -.21, .02, .02, .02, 0)], 10)
            for s in (-1, 1):
                p.torno("parede", [(.10, 0), (.08, .05), (0, .07)], (s * .47, .52, .16), uni(vec(s, .1, .2)), 7)
        p.macia("parede", -.17, .17, -3.98, -3.64, 1.35, 2.3, .13, 0, 1, leve=True)
    with p.cor("#B9A77E"):
        with p.em(cab):
            for s in (-1, 1):
                p.tubo("parede", [(s * .24, -.10, .26), (s * .52, -.22, .62), (s * .66, -.34, 1.10), (s * .58, -.40, 1.58)], .13, 6, raios=[.15, .13, .09, .03])


for _n, _a in {"boi_a": ("#EDE6D8", "#5C5650", True), "boi_b": ("#A8653E", "#3A2418", False), "boi_c": ("#D8D2C6", "#4A4541", False)}.items():
    PECAS[_n] = (lambda a: lambda p: (boi(p, *a), p.solido(-1.4, 1.4, -3.6, 3.2, 0, 6)))(_a)
PECAS["boi_solto"] = lambda p: boi(p, "#E6DED0", "#4A4541", False, junto=True)       # o da boiada: pernas em malhas separadas para animar


@peca("pasto_a", "pasto_b")
def pasto(p):
    """Pasto: capim ralo, cupinzeiros, gado e uma sombra."""
    b = p.chave[-1] == "b"
    for k in range(9):
        tufo(p, -23 + 46 * ((k * .618) % 1), -6 - 52 * ((k * .381966 + .1) % 1), p.r.uniform(1.8, 3.0), p.r.uniform(2.2, 3.8))
    for x, y, r, h in (((-14, -18, 1.8, 4.6), (12, -44, 1.5, 3.6)) if b else ((17, -14, 1.6, 4.2), (-6, -50, 2.0, 5.0), (20, -40, 1.3, 3.0))):
        cupim(p, x, y, r, h)
        p.solido(x - r * .7, x + r * .7, y - r * .7, y + r * .7, 0, h * .8)
    for x, y, g, a in (((8, -18, 70, ("#EDE6D8", "#5C5650", True)), (15, -25, 20, ("#D8D2C6", "#4A4541", False))) if b else ((-12, -26, -60, ("#EDE6D8", "#5C5650", True)), (2, -36, 150, ("#A8653E", "#3A2418", True)))):
        with p.em(mov(x, y, 0), rot(Z, g)):
            boi(p, *a)
        p.solido(x - 2.6, x + 2.6, y - 2.6, y + 2.6, 0, 6)
    if b:                                                # cocho de sal coberto
        with p.em(mov(-4, -38, 0)):
            with p.cor("#8B7A66"):
                for x in (-5, 5):
                    p.tubo("madeira_velha", [(x, 0, -.2), (x, 0, 7.2)], .3, 6)
                bx(p, "madeira_velha", -5.2, 5.2, -1, 1, 2.0, 3.2, "z+")
                p.chao("madeira_velha", -5, 5, -.8, .8, 2.4)
            with p.como("Telha"):
                telhado(p, -5.6, 5.6, -2.2, 2.2, 7.0, 1.6, "zinco", "#B9B2A6", 1.0, empena="")
        p.solido(-9.4, 1.4, -39.2, -36.8, 0, 3.2)


@peca("acude50")
def acude(p):
    """Açude com taboa na beira e a árvore seca no meio."""
    n = 18
    B = [(23 * math.cos(2 * math.pi * k / n) * (1 + .10 * math.sin(3 * k)), -33 + 21 * math.sin(2 * math.pi * k / n) * (1 + .08 * math.cos(2 * k + 1))) for k in range(n)]
    with p.cor("#7E6A52"):
        p.poly("terra", [(x * 1.07, -33 + (y + 33) * 1.07, .05) for x, y in B])
    p.poly("agua", [(x, y, .11) for x, y in B], uv=np.array([(x / 36, y / 36) for x, y in B]))
    for k in range(n):
        if k % 5 != 2:
            x, y = B[k]
            tufo(p, x * 1.02, y, p.r.uniform(1.8, 2.8), p.r.uniform(4, 6.4), 2, "#B9C48E")
    with p.cor("#A39A8C"):
        tronco(p, [(-4, -38, -.3), (-3.4, -38, 5), (-4.4, -37, 11), (-3, -36.4, 15)], [.8, .55, .36, .1])
        for z, a, l in ((6, .4, 5), (8.6, 2.6, 4.4), (10.5, 4.6, 4)):
            tronco(p, [(-4, -37.6, z), (-4 + l * .5 * math.cos(a), -37.6 + l * .5 * math.sin(a), z + 2.4), (-4 + l * math.cos(a), -37.6 + l * math.sin(a), z + 3.4)], [.3, .2, .06], seg=5)
    p.solido(-5, -3, -39, -37, 0, 12)


# ------------------------------------------------------------------------------------------------ árvores
def eucalipto(p, x, y, alt, esc=1.0, galhada=True):
    """Tronco liso e pálido, copa rala bem no alto."""
    dx, dy = p.r.uniform(-1.2, 1.2), p.r.uniform(-1.2, 1.2)
    P = [(x, y, -.3), (x + dx * .2, y + dy * .2, alt * .35), (x + dx * .7, y + dy * .7, alt * .7), (x + dx, y + dy, alt * .97)]
    with p.cor(p.r.choice(["#CFC3AE", "#C4B49C", "#D8CDBB"])):
        tronco(p, P, [.80 * esc, .56 * esc, .36 * esc, .10], "reboco", 7)
        for k in range(4 if galhada else 2):
            z, a = alt * (.56 + .09 * k), k * 2.4 + dx
            l = 4.6 * esc * (1 - .1 * k)
            tronco(p, [(x + dx * .6, y + dy * .6, z), (x + dx * .6 + l * math.cos(a), y + dy * .6 + l * math.sin(a), z + 3.6)], [.20 * esc, .06], "reboco", 4)
    with p.como("Folhas"):
        for k in range(5 if galhada else 3):
            t = k / (4 if galhada else 2)
            a = k * 2.4 + dx
            q = (1 - .55 * t) * 3.4 * esc
            copa(p, (x + dx * (.6 + .4 * t) + q * math.cos(a), y + dy * (.6 + .4 * t) + q * math.sin(a), alt * (.66 + .33 * t)), 2.7 * esc, 6 if galhada else 5, 0, 2.7 * esc, 1.45, "#E3EBCB")


@peca("eucalipto")
def eucalipto_so(p):
    eucalipto(p, 0, 0, 46, 1.15)
    p.solido(-.9, .9, -.9, .9, 0, 20)


@peca("eucaliptal50")
def eucaliptal(p):
    """Mata plantada em fileira."""
    with p.cor("#A5907A"):
        p.chao("folha_seca", -25, 25, -62, -2, .035)
    for i in range(4):
        for j in range(4):
            x, y = -19 + 12.6 * i + p.r.uniform(-.8, .8), -8 - 15 * j + p.r.uniform(-.8, .8)
            eucalipto(p, x, y, p.r.uniform(38, 48), .95, j == 0)
            p.solido(x - .8, x + .8, y - .8, y + .8, 0, 16)


@peca("arvore_seca")
def arvore_seca(p):
    """Árvore morta no meio do pasto, com dois urubus."""
    with p.cor("#9A8E7E"):
        tronco(p, [(0, 0, -.3), (.4, .1, 6), (-.2, .3, 12), (.6, 0, 18), (.2, .4, 23)], [1.1, .8, .6, .34, .1])
        for z, a, l, s in ((8, .3, 8, 5), (10.5, 2.4, 9, 6), (13, 4.3, 7, 5), (15.6, 1.2, 6, 4), (17.6, 3.4, 5, 3.6)):
            c, d = math.cos(a), math.sin(a)
            tronco(p, [(0, .2, z), (l * .5 * c, l * .5 * d, z + s * .7), (l * c, l * d, z + s)], [.40, .26, .08], seg=5)
            tronco(p, [(l * .55 * c, l * .55 * d, z + s * .74), (l * .8 * math.cos(a + .5), l * .8 * math.sin(a + .5), z + s * 1.4)], [.2, .05], seg=4)
    with p.como("Folhas"), p.cor("#1E1C1B"):
        for x, y, z in ((-6.2, 5.4, 16.5), (2.1, 5.3, 19.6)):
            p.macia("couro", x - .45, x + .45, y - .8, y + .7, z, z + 1.7, .4, 0, 2, leve=True)
            p.macia("couro", x - .2, x + .2, y + .3, y + .95, z + 1.5, z + 2.1, .16, 0, 1, leve=True)
    p.solido(-.9, .9, -.9, .9, 0, 14)
