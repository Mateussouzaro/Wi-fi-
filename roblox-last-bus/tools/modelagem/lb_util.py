"""lb_util.py — peças prontas de construção brasileira: placas do atlas, janelas, portas de aço, grades, telhados, toldos, faixas de rua.
Story: LASTBUS-CIDADE"""
from kit_base import *
from kit_util import *

PLACAS = json.load(open(os.path.join(RAIZ, "assets/materiais/placas.json")))
PRETO, INOX, VID = "borracha", "inox", "vidro"
ESCURO = "#15120F"


def folha(nome):
    """Material (folha do atlas) em que a placa está desenhada."""
    return PLACAS[nome][5] if len(PLACAS[nome]) > 5 else "placas"


def sinal(p, nome, a, b, c, d, corte=(0, 0, 1, 1)):
    """Placa do atlas no quadrilátero a, b, c, d (canto inferior esquerdo, inferior direito, superior direito, superior esquerdo de quem olha)."""
    u0, v0, u1, v1 = PLACAS[nome][:4]
    U, V = lambda t: u0 + (u1 - u0) * t, lambda t: v0 + (v1 - v0) * t
    x0, y0, x1, y1 = corte
    p.poly(folha(nome), [a, b, c, d], uv=np.array([(U(x0), V(y0)), (U(x1), V(y0)), (U(x1), V(y1)), (U(x0), V(y1))]))


def placa_f(p, nome, cx, y, cz, larg, alt=None, tras=None, borda="#5A5C5A", esp=.12):
    """Placa retangular de frente para +y com caixa atrás. alt = pela proporção do desenho quando ausente; tras = outro desenho no verso."""
    alt = alt or larg / PLACAS[nome][4]
    x0, x1, z0, z1 = cx - larg / 2, cx + larg / 2, cz - alt / 2, cz + alt / 2
    with p.cor(borda):
        p.caixa("metal_pintado", x0 - .05, x1 + .05, y - esp, y - .01, z0 - .05, z1 + .05, 0)
    sinal(p, nome, (x1, y, z0), (x0, y, z0), (x0, y, z1), (x1, y, z1))
    if tras:
        t = tras if isinstance(tras, str) else nome
        sinal(p, t, (x0, y - esp - .02, z0), (x1, y - esp - .02, z0), (x1, y - esp - .02, z1), (x0, y - esp - .02, z1))


def bx(p, mat, x0, x1, y0, y1, z0, z1, sem="", ch=0.0):
    p.caixa(mat, min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1), min(z0, z1), max(z0, z1), ch, sem)


def reveste(p, mat, x0, x1, z0, z1, y, prof):
    """Faces de dentro de um vão aberto em y, indo para trás."""
    for P, r in (([(x0, y, z0), (x0, y - prof, z0), (x0, y - prof, z1), (x0, y, z1)], X), ([(x1, y, z0), (x1, y - prof, z0), (x1, y - prof, z1), (x1, y, z1)], -X),
                 ([(x0, y, z1), (x1, y, z1), (x1, y - prof, z1), (x0, y - prof, z1)], -Z), ([(x0, y, z0), (x1, y, z0), (x1, y - prof, z0), (x0, y - prof, z0)], Z)):
        vira(p, mat, P, r)


def grade(p, x0, x1, z0, z1, y, passo=.62, tom="#3A3F3E", r=.05, enfeite=False):
    n = max(2, round((x1 - x0) / passo))
    with p.cor(tom):
        for z in (z0 + .12, (z0 + z1) / 2, z1 - .12):
            bx(p, "ferro", x0, x1, y - .03, y + .03, z - .05, z + .05)
        for x in np.linspace(x0 + .05, x1 - .05, n + 1):
            p.tubo("ferro", [(x, y, z0), (x, y, z1)], r, 4, False)
        if enfeite:
            for x in np.linspace(x0 + .05, x1 - .05, n + 1)[:-1]:
                c, m = (x + (x1 - x0) / n / 2), (z0 + z1) / 2
                p.tubo("ferro", [(c + .22 * math.cos(t), y, m + .36 + .22 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 7)[:-1]], .03, 3, False, True)


def janela(p, x0, x1, z0, z1, y, tipo="correr", tom="#B9BDBC", grades=False, cortina=None, parede="parede"):
    """Janela com vão de meio stud, moldura, peitoril e escuro atrás. O chamador já recortou o vão na parede."""
    reveste(p, parede, x0, x1, z0, z1, y, .55)
    yb = y - .55
    if tipo == "veneziana":
        with p.cor(tom):
            m = (x0 + x1) / 2
            for a, b in ((x0, m), (m, x1)):
                bx(p, "madeira_pintada", a + .02, b - .02, y - .30, y - .18, z0, z0 + .28)
                bx(p, "madeira_pintada", a + .02, b - .02, y - .30, y - .18, z1 - .28, z1)
                for q in (a + .02, b - .26):
                    bx(p, "madeira_pintada", q, q + .24, y - .30, y - .16, z0, z1)
                n = max(4, int((z1 - z0) / .46))
                for k in range(n):
                    z = z0 + .28 + (z1 - z0 - .56) * (k + .5) / n
                    h = (z1 - z0 - .56) / n * .62
                    vira(p, "madeira_pintada", [(a + .25, y - .19, z - h), (b - .25, y - .19, z - h), (b - .25, y - .30, z + h), (a + .25, y - .30, z + h)], (0, 1, .5))
            vira(p, "liso", [(x0, y - .34, z0), (x1, y - .34, z0), (x1, y - .34, z1), (x0, y - .34, z1)], Y) if False else None
        with p.cor(ESCURO):
            vira(p, "liso", [(x0, yb, z0), (x1, yb, z0), (x1, yb, z1), (x0, yb, z1)], Y)
    else:
        with p.cor(tom):
            for a, b, c, d in ((x0, x1, z0, z0 + .16), (x0, x1, z1 - .16, z1), (x0, x0 + .16, z0, z1), (x1 - .16, x1, z0, z1)):
                bx(p, INOX, a, b, y - .36, y - .16, c, d, "y-")
            m = (x0 + x1) / 2
            bx(p, INOX, m - .10, m + .10, y - .34, y - .18, z0, z1, "y-")
            if z1 - z0 > 3.4:
                bx(p, INOX, x0, x1, y - .33, y - .20, z0 + (z1 - z0) * .68, z0 + (z1 - z0) * .68 + .12, "y-")
        with p.como("Vidro"):
            vira(p, VID, [(x0, y - .27, z0), (x1, y - .27, z0), (x1, y - .27, z1), (x0, y - .27, z1)], Y)
        with p.cor(ESCURO):
            vira(p, "liso", [(x0, yb - .3, z0 - .1), (x1, yb - .3, z0 - .1), (x1, yb - .3, z1 + .1), (x0, yb - .3, z1 + .1)], Y)
        if cortina:
            with p.cor(cortina):
                for a, b in ((x0, x0 + (x1 - x0) * .30), (x1 - (x1 - x0) * .24, x1)):
                    n = 5
                    M = [[(a + (b - a) * i / n, y - .46 + (.07 if i % 2 else -.03), z) for z in (z0, z1)] for i in range(n + 1)]
                    p.malha("tecido_cortina", M, inverte=True)
    with p.cor("#C9C2B2"):  # peitoril
        bx(p, "cimento", x0 - .22, x1 + .22, y - .2, y + .26, z0 - .24, z0, "y-", .04)
    if grades:
        grade(p, x0 + .05, x1 - .05, z0 + .02, z1 - .02, y + .06)


def porta_aco(p, x0, x1, z1, y, tom="#9BA3A5", aberta=0.0, z0=0.0, parte="Fixo", parede="parede", fundo=True):
    """Porta de enrolar: trilhos, esteira canelada, soleira com puxador e a caixa do rolo. fundo = tapa escuro atrás (só fachada falsa)."""
    reveste(p, parede, x0, x1, z0, z1, y, .7)
    zb = z0 + (z1 - z0) * aberta
    with p.cor(tom):
        with p.como(parte):
            vira(p, "porta_aco", [(x0 + .1, y - .42, zb), (x1 - .1, y - .42, zb), (x1 - .1, y - .42, z1), (x0 + .1, y - .42, z1)], Y)
            if not fundo and zb < z1 - .1:    # entra-se por ela: também tem o lado de dentro
                vira(p, "porta_aco", [(x0 + .1, y - .44, zb), (x1 - .1, y - .44, zb), (x1 - .1, y - .44, z1), (x0 + .1, y - .44, z1)], -Y)
            bx(p, "metal_pintado", x0 + .12, x1 - .12, y - .50, y - .30, zb, zb + .34, "y-" if fundo else "", .03)
            m = (x0 + x1) / 2
            p.tubo(INOX, [(m - .5, y - .30, zb + .55), (m - .5, y - .14, zb + .55), (m + .5, y - .14, zb + .55), (m + .5, y - .30, zb + .55)], .05, 5)
        for a, b in ((x0, x0 + .22), (x1 - .22, x1)):
            bx(p, "metal_pintado", a, b, y - .56, y - .22, z0, z1)
        bx(p, "metal_pintado", x0, x1, y - .6, y - .12, z1 - .55, z1, "y-" if fundo else "", .05)
    if aberta > .02 and fundo:
        with p.cor(ESCURO):
            vira(p, "liso", [(x0, y - 1.6, z0), (x1, y - 1.6, z0), (x1, y - 1.6, z1), (x0, y - 1.6, z1)], Y)


def porta_casa(p, x0, x1, z1, y, tom="#6B4A34", z0=0.0, tipo="madeira", parede="parede"):
    reveste(p, parede, x0, x1, z0, z1, y, .5)
    with p.cor(tom):
        mat = "madeira_pintada" if tipo == "madeira" else "metal_pintado"
        bx(p, mat, x0, x1, y - .44, y - .30, z0, z1, "y-")
        w = x1 - x0
        if tipo == "madeira":
            for a, b in ((.10, .47), (.53, .90)):
                for c, d in ((.06, .40), (.46, .92)):
                    p.aneis(mat, x0 + w * a, x0 + w * b, z0 + (z1 - z0) * c, z0 + (z1 - z0) * d, [(0, 0), (.05, .06), (.12, .06), (.20, .02)], y0=y - .30)
        else:
            for k in range(1, 7):
                bx(p, mat, x0 + .12, x1 - .12, y - .32, y - .24, z0 + (z1 - z0) * k / 7 - .05, z0 + (z1 - z0) * k / 7 + .05)
            with p.como("Vidro"):
                vira(p, VID, [(x0 + w * .3, y - .285, z0 + (z1 - z0) * .60), (x1 - w * .3, y - .285, z0 + (z1 - z0) * .60), (x1 - w * .3, y - .285, z1 - .5), (x0 + w * .3, y - .285, z1 - .5)], Y)
    p.torno("cromado", [(.05, 0), (.05, .14), (.12, .18), (.12, .26), (0, .30)], (x1 - .35, y - .30, z0 + (z1 - z0) * .46), Y, 8)


def toldo(p, x0, x1, z, y, prof=4.2, cai=1.5, cores=("#B3392B", "#EDE4D0"), faixa=1.0):
    """Toldo listrado com sanefa recortada e dois braços."""
    n = max(3, round((x1 - x0) / faixa))
    with p.como("Placa"):
        for k in range(n):
            a, b = x0 + (x1 - x0) * k / n, x0 + (x1 - x0) * (k + 1) / n
            with p.cor(cores[k % 2]):
                Q = [(a, y + .05, z), (b, y + .05, z), (b, y + prof, z - cai), (a, y + prof, z - cai)]
                vira(p, "lona", Q, (0, .4, 1))
                vira(p, "lona", [(u, v, w - .04) for u, v, w in Q], (0, -.4, -1))
                m = (a + b) / 2
                S = [(a, y + prof, z - cai), (b, y + prof, z - cai), (b, y + prof, z - cai - .55), (m, y + prof, z - cai - .85), (a, y + prof, z - cai - .55)]
                vira(p, "lona", S, Y)
                vira(p, "lona", [(u, v - .03, w) for u, v, w in S], -Y)
        for x in (x0 + .1, x1 - .1):
            p.tubo("ferro", [(x, y, z - cai - .4), (x, y + prof - .1, z - cai - .02)], .05, 5, False)


def ar_cond(p, x, y, z, L=2.6):
    with p.cor("#D5D3C6"):
        bx(p, "metal_pintado", x - L / 2, x + L / 2, y, y + 1.1, z, z + 1.8, "y-", .06)
    with p.cor("#3B3E3D"):
        p.torno("metal_pintado", [(.70, 0), (.66, .05), (.0, .02)], (x - .35, y + 1.1, z + .9), Y, 14)
    for a in np.linspace(0, 2 * math.pi, 9)[:-1]:
        p.tubo("ferro", [(x - .35 + .16 * math.cos(a), y + 1.16, z + .9 + .16 * math.sin(a)), (x - .35 + .68 * math.cos(a), y + 1.16, z + .9 + .68 * math.sin(a))], .022, 3, False)
    for s in (-.9, .9):
        bx(p, "ferro", x + s - .06, x + s + .06, y, y + 1.2, z - .14, z)


def caixa_dagua(p, x, y, z, r=1.7, tom="#2F6DA3"):
    with p.cor(tom):
        p.torno("plastico_bege", [(r * .82, 0), (r * .9, .5), (r, 1.9), (r * 1.04, 1.95), (r * 1.04, 2.08), (r * .55, 2.45), (.25, 2.52), (0, 2.52)], (x, y, z), Z, 16)
    p.tubo("plastico_bege", [(x + r * .8, y, z + .3), (x + r + .5, y, z + .3), (x + r + .5, y, z - 1.2)], .08, 5)


def parabolica(p, x, y, z, R=1.9, giro=0):
    with p.em(mov(x, y, z), rot(Z, giro)):
        p.tubo("ferro", [(0, 0, 0), (0, 0, 1.6)], .10, 6)
        with p.em(mov(0, .1, 2.0), rot(X, -38)):
            with p.cor("#A9ADA8"):
                p.torno("metal_pintado", [(0, -.05), (R * .45, .10), (R * .8, .34), (R, .56)], (0, 0, 0), Y, 14)
                p.torno("metal_pintado", [(R, .54), (R * .8, .32), (R * .45, .08), (0, -.07)][::-1], (0, 0, 0), Y, 14) if False else None
                G = [[(r_ * math.cos(t), h - .04, r_ * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 15)] for r_, h in ((.05, -.05), (R * .45, .10), (R * .8, .34), (R, .56))]
                p.malha("metal_pintado", G, inverte=False)
                p.malha("metal_pintado", [[(a, b - .03, c) for a, b, c in q] for q in G], inverte=True)
            for t in (90, 210, 330):
                p.tubo("ferro", [(R * .9 * math.cos(math.radians(t)), .5, R * .9 * math.sin(math.radians(t))), (0, 1.5, 0)], .03, 3, False)
            p.torno("borracha", [(.14, 0), (.14, .3), (0, .3)], (0, 1.4, 0), Y, 8)


def telhado(p, x0, x1, y0, y1, z, alt, mat="telha", tom=None, beiral=1.2, eixo="x", parte="Telha", empena="parede", tom_e=None):
    """Duas águas com beiral, cumeeira e tábua de borda. eixo 'x': a cumeeira corre em x (as águas caem para a frente e para trás)."""
    if eixo == "x":
        ym = (y0 + y1) / 2
        g = (alt) / (ym - y0)
        ya, yb, zb = y0 - beiral, y1 + beiral, z - beiral * g
        xa, xb = x0 - .35, x1 + .35
        ab = [([(xa, yb, zb), (xb, yb, zb), (xb, ym, z + alt), (xa, ym, z + alt)], (0, 1, 1)), ([(xa, ya, zb), (xb, ya, zb), (xb, ym, z + alt), (xa, ym, z + alt)], (0, -1, 1))]
        cum = [(xa, ym, z + alt + .06), (xb, ym, z + alt + .06)]
        emp = [([(x, y0, z), (x, y1, z), (x, ym, z + alt)], (s, 0, 0)) for x, s in ((x0, -1), (x1, 1))]
    else:
        xm = (x0 + x1) / 2
        g = alt / (xm - x0)
        xa, xb, zb = x0 - beiral, x1 + beiral, z - beiral * g
        ya, yb = y0 - .35, y1 + .6
        ab = [([(xb, ya, zb), (xb, yb, zb), (xm, yb, z + alt), (xm, ya, z + alt)], (1, 0, 1)), ([(xa, ya, zb), (xa, yb, zb), (xm, yb, z + alt), (xm, ya, z + alt)], (-1, 0, 1))]
        cum = [(xm, ya, z + alt + .06), (xm, yb, z + alt + .06)]
        emp = [([(x0, y, z), (x1, y, z), (xm, y, z + alt)], (0, s, 0)) for y, s in ((y0, -1), (y1, 1))]
    with p.como(parte):
        for P, r in ab:
            with p.cor(tom) if tom else p.como(parte):
                vira(p, mat, P, r)
                vira(p, mat, [(a, b, c - .22) for a, b, c in P], tuple(-v for v in r)) if mat != "telha" else None
                Q = P[:2] + [(a, b, c - .24) for a, b, c in P[:2][::-1]]
                vira(p, mat, Q, (r[0], r[1], 0))
            if mat == "telha":
                with p.cor("#6F5540"):
                    vira(p, "madeira_velha", [(a, b, c - .24) for a, b, c in P], tuple(-v for v in r))
        with p.cor(tom) if tom else p.como(parte):
            if mat == "telha":
                p.tubo(mat, cum, .34, 7)
            else:
                p.tubo(mat, cum, .22, 6)
    if empena:
        with p.cor(tom_e) if tom_e else p.como("Fixo"):
            for P, r in emp:
                vira(p, empena, P, r)


def corta(P, a, b, c):
    """Recorta o polígono (x, y, z) pelo semiplano a*x + b*y >= c."""
    r = []
    for i in range(len(P)):
        A, B = np.asarray(P[i], float), np.asarray(P[(i + 1) % len(P)], float)
        da, db = a * A[0] + b * A[1] - c, a * B[0] + b * B[1] - c
        if da >= 0:
            r.append(A)
        if da * db < 0:
            r.append(A + (B - A) * da / (da - db))
    return r


def poste(p, x=0, y=0, alt=26, r=.55):
    with p.cor("#B9B4A8"):
        p.torno("concreto", [(r, 0), (r * .62, alt), (0, alt)], (x, y, 0), Z, 8)


def entulho(p, x0, x1, y0, y1, h, n, mats=(("tijolo", None), ("parede", "#C9B79A"), ("concreto", "#A9A59A")), semente=0):
    """Monte de pedaços de parede: blocos tortos maiores no meio."""
    r = random.Random(semente)
    for _ in range(n):
        u, v = r.gauss(.5, .22), r.gauss(.5, .22)
        x, y = x0 + (x1 - x0) * min(max(u, 0), 1), y0 + (y1 - y0) * min(max(v, 0), 1)
        k = max(.15, 1 - 1.7 * math.hypot(u - .5, v - .5))
        t = r.uniform(.5, 1.7) * (.6 + .6 * k)
        m, c = r.choice(mats)
        with p.em(mov(x, y, h * k * r.uniform(.25, .75)), rot(Z, r.uniform(0, 360)), rot(X, r.uniform(-38, 38)), rot(Y, r.uniform(-30, 30))):
            with p.cor(c) if c else p.como(p.parte):
                bx(p, m, -t, t, -t * r.uniform(.4, .8), t * r.uniform(.4, .8), -t * .35, t * .35)
