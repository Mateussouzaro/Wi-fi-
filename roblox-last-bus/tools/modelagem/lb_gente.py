"""lb_gente.py — os sobreviventes: corpo articulado (15 partes), roupa, cabelo, rosto e o que cada um carrega. Story: LASTBUS-GENTE

De pé, de frente para +y, pés em z = 0. Cada parte do corpo é uma malha só, com a folha `gente` (tools/materiais/gente.py): barato no celular.
As juntas saem como pontos com nome (Ombro_D, Joelho_E...): o cliente (Gente.luau) dobra o corpo em volta deles.
Olhos e bocas são cartões rentes ao rosto (folha `rostos`), um por expressão; o cliente mostra um de cada vez.
"""
from kit_base import *
from kit_util import *

_L = lambda n: json.load(open(os.path.join(RAIZ, "assets/materiais", n), encoding="utf-8"))
GJ, RJ = _L("gente.json"), _L("rostos.json")
STUDS.setdefault("gente", 8), STUDS.setdefault("rostos", 8)
PELE = "pele_a"
sg = lambda a: -1.0 if a < 0 else 1.0


def sup(t, rx, ry, e):
    c, s = math.cos(t), math.sin(t)
    return rx * sg(c) * abs(c) ** (2 / e), ry * sg(s) * abs(s) ** (2 / e)


def quad(tile, u, v, J=GJ):
    u0, v0, u1, v1 = J[tile]
    return u0 + (u1 - u0) * min(1, max(0, u)), v0 + (v1 - v0) * min(1, max(0, v))


def dobra(A, z):
    """anel (cx, cy, rx, ry, e) na altura z, entre os anéis A = [(z, cx, cy, rx, ry, e)]"""
    if z <= A[0][0]:
        return A[0][1:]
    for a, b in zip(A[:-1], A[1:]):
        if z <= b[0]:
            k = (z - a[0]) / max(1e-9, b[0] - a[0])
            return tuple(p + (q - p) * k for p, q in zip(a[1:], b[1:]))
    return A[-1][1:]


def casca(p, tile, A, n=12, v=(0, 1), u=(0, 1), a0=-90, a1=270, uv=None, mat="gente", d=0.0):
    """Superfície pelos anéis A, de baixo para cima. u dá a volta a partir das costas (frente = 0,5). uv(x, y, z, t) troca o mapeamento."""
    ang = np.radians(np.linspace(a0, a1, n + 1))
    h = np.r_[0, np.cumsum([math.hypot(b[0] - a[0], max(abs(b[3] - a[3]), abs(b[4] - a[4]))) for a, b in zip(A[:-1], A[1:])])]
    h = h / max(1e-9, h[-1])
    G, T = [], []
    for k, (z, cx, cy, rx, ry, e) in enumerate(A):
        L, Q = [], []
        for i, t in enumerate(ang):
            x, y = sup(t, rx + d, ry + d, e)
            L.append((cx + x, cy + y, z))
            Q.append(uv(cx + x, cy + y, z, t) if uv else quad(tile, u[0] + (u[1] - u[0]) * i / n, v[0] + (v[1] - v[0]) * h[k]))
        G.append(L)
        T.append(Q)
    p.malha(mat, G, uv=T, inverte=True)


def fecho(z, cx, cy, rx, ry, e, alt, cima=True, k=3):
    """Anéis que arredondam a ponta de um membro (alt = quanto a cúpula sobe ou desce)."""
    r = []
    for i in range(1, k + 1):
        a = i / k * math.pi / 2
        c = max(.02, math.cos(a))
        r.append((z + (alt if cima else -alt) * math.sin(a), cx, cy, rx * c, ry * c, e))
    return r if cima else r[::-1]


def bola(p, tile, c, r, a=8, b=5, uv=(0, 1, 0, 1), giro=None):
    r = (r, r, r) if np.isscalar(r) else r
    G, T = [], []
    for i in range(b + 1):
        f = -math.pi / 2 + math.pi * i / b
        G.append([(r[0] * math.cos(f) * math.cos(t), r[1] * math.cos(f) * math.sin(t), r[2] * math.sin(f)) for t in np.linspace(-math.pi / 2, 1.5 * math.pi, a + 1)])
        T.append([quad(tile, uv[0] + (uv[1] - uv[0]) * j / a, uv[2] + (uv[3] - uv[2]) * i / b) for j in range(a + 1)])
    with p.em(mov(*c), *(giro or ())):
        p.malha("gente", G, uv=T, inverte=True)


def fio(p, tile, P, r, seg=6, raios=None, pontas=True):
    """Tubo pelo caminho P, com o quadro `tile` ao longo dele."""
    P = [vec(*q) for q in P]
    n = len(P)
    R = raios or [r] * n
    T = [uni(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]) for i in range(n)]
    e = np.cross(T[0], Z) if abs(T[0][2]) < .9 else np.cross(T[0], X)
    e = uni(e)
    G, Q = [], []
    ang = np.linspace(0, 2 * math.pi, seg + 1)

    def anel(c, e, f, r, v):
        G.append([c + (e * math.cos(a) + f * math.sin(a)) * r for a in ang])
        Q.append([quad(tile, j / seg, v) for j in range(seg + 1)])
    for i in range(n):
        e = uni(e - T[i] * np.dot(e, T[i]))
        f = np.cross(T[i], e)
        if pontas and i == 0:
            anel(P[0] - T[0] * R[0] * .5, e, f, R[0] * .004, 0)
        anel(P[i], e, f, R[i], i / max(1, n - 1))
        if pontas and i == n - 1:
            anel(P[i] + T[i] * R[i] * .5, e, f, R[i] * .004, 1)
    p.malha("gente", G, uv=Q, inverte=True)


def mecha(p, tile, P, w, esp=.05, fora=None, perfil=None):
    """Mecha de cabelo: fita grossa pelo caminho P, com a barriga virada para fora de `fora` (o centro da cabeça)."""
    P = [vec(*q) for q in P]
    n = len(P)
    fora = vec(*(fora or (0, 0, 4.9)))
    G, Q = [], []
    for i in range(n):
        t = uni(P[min(i + 1, n - 1)] - P[max(i - 1, 0)])
        N = P[i] - fora
        N = uni(N - t * np.dot(N, t))
        B = np.cross(t, N)
        s = i / (n - 1)
        k = perfil(s) if perfil else max(.04, math.sin(min(1, .30 + s * .95) * math.pi) ** .8 if s > .74 else 1.0)
        a, b = w / 2 * k, esp * (.35 + .65 * k)
        anel = [P[i] + B * x * a + N * y * b for x, y in ((1, 0), (.62, .85), (0, 1.15), (-.62, .85), (-1, 0), (0, -.35), (1, 0))]
        q = [quad(tile, .08 + .8 * j / 6, 1 - s) for j in range(7)]
        ponta = lambda k: [P[i] + (v - P[i]) * .04 + t * k for v in anel]
        G += ([ponta(-.02)] if i == 0 else []) + [anel] + ([ponta(.02)] if i == n - 1 else [])
        Q += [q] * (2 if i in (0, n - 1) else 1)
    p.malha("gente", G, uv=Q)


def cartao(p, tile, x0, x1, z0, z1, y, nx=8, nz=2, d=.010):
    """Cartão rente à superfície y(x, z): olhos e boca. Quem olha vê x crescente para a esquerda."""
    G, T = [], []
    for i in range(nz + 1):
        z = z0 + (z1 - z0) * i / nz
        G.append([(x1 + (x0 - x1) * j / nx, y(x1 + (x0 - x1) * j / nx, z) + d, z) for j in range(nx + 1)])
        T.append([quad(tile, j / nx, i / nz, RJ) for j in range(nx + 1)])
    p.malha("rostos", G, uv=T, inverte=True)


# ------------------------------------------------------------------------------------------ corpo
CABECA = [(4.335, 0, .07, .16, .19, 2.3), (4.37, 0, .06, .31, .34, 2.4), (4.46, 0, .04, .44, .455, 2.5), (4.62, 0, .015, .525, .53, 2.6), (4.84, 0, 0, .565, .56, 2.7), (5.08, 0, -.005, .575, .565, 2.7),
          (5.27, 0, -.01, .545, .54, 2.6), (5.41, 0, -.01, .43, .43, 2.4), (5.48, 0, -.01, .25, .25, 2.2), (5.50, 0, -.01, .02, .02, 2)]


def rosto_y(x, z, A=CABECA):
    cx, cy, rx, ry, e = dobra(A, z)
    return cy + ry * max(0, 1 - abs((x - cx) / rx) ** e) ** (1 / e)


class Corpo:
    """Medidas de uma pessoa. gordo: 0 magro .. 1 barrigudo; ombro, quadril: largura; mulher: cintura marcada."""
    def __init__(s, p, pele, gordo=.25, ombro=1., quadril=1., mulher=False, esc=1., cab=1.):
        s.p, s.pele, s.g, s.o, s.q, s.m, s.esc, s.cab = p, pele, gordo, ombro, quadril, mulher, esc, cab
        o, g = ombro, gordo
        c = -.05 if mulher else 0
        s.TR = [(2.50, 0, .03 * g, .80 + .10 * g + c * .5, .42 + .16 * g, 3), (2.72, 0, .05 + .10 * g, .82 + .13 * g + c * 1.4, .43 + .20 * g, 2.9), (3.02, 0, .05 + .13 * g, .84 + .13 * g + c * 1.6, .44 + .22 * g, 2.8),
                (3.36, 0, .04 + .07 * g, .90 * o + .06 * g + c * .6, .47 + .11 * g + (.035 if mulher else 0), 2.8), (3.70, 0, .02, .96 * o, .47 + .04 * g + (.02 if mulher else 0), 2.8), (3.93, 0, 0, .97 * o, .44, 2.8),
                (4.07, 0, -.01, .86 * o, .39, 2.6), (4.17, 0, -.02, .60 * o, .33, 2.4), (4.25, 0, -.02, .37, .29, 2.2)]
        s.xo, s.zo = .955 * o + .245 + .02 * g, 3.835        # ombro
        s.xc, s.zc = s.xo + .035, 3.17                      # cotovelo
        s.xm, s.zm = s.xo + .05, 2.45                       # pulso
        s.xq, s.zq = .43 * quadril, 2.22                    # quadril
        s.zj, s.zt = 1.235, .30                             # joelho, tornozelo

    def pontos(s):
        p = s.p
        for l, n in ((-1, "E"), (1, "D")):
            p.ponto("Ombro_" + n, l * s.xo, 0, s.zo), p.ponto("Cotovelo_" + n, l * s.xc, 0, s.zc), p.ponto("Pulso_" + n, l * s.xm, .02, s.zm)
            p.ponto("Quadril_" + n, l * s.xq, 0, s.zq), p.ponto("Joelho_" + n, l * s.xq, 0, s.zj), p.ponto("Tornozelo_" + n, l * s.xq, -.02, s.zt)
        p.ponto("Bacia", 0, 0, 2.30), p.ponto("Cintura", 0, 0, 2.58), p.ponto("Pescoco", 0, 0, 4.27), p.ponto("Olhar", 0, .6, 4.95)

    def lados(s):
        for l, n in ((-1, "E"), (1, "D")):
            yield l, n

    # ---------------------------------------------------------------- partes
    def tronco(s, tile, v=(.0, 1.), d=0.0, z0=None, z1=None, n=16, a0=-90, a1=270, u=(0, 1)):
        if a1 > 270 and a0 > -90:
            m = max(2, round(n * (270 - a0) / (a1 - a0)))
            s.tronco(tile, v, d, z0, z1, m, a0, 270, u)
            return s.tronco(tile, v, d, z0, z1, max(2, n - m), -90, a1 - 360, u)
        A = [(z, *dobra(s.TR, z)) for z in sorted({q[0] for q in s.TR if (z0 is None or q[0] > z0) and (z1 is None or q[0] < z1)} | ({z0} if z0 else set()) | ({z1} if z1 else set()))]
        zz0, zz1 = s.TR[0][0], s.TR[-1][0]
        casca(s.p, tile, A, n, a0=a0, a1=a1, d=d, uv=lambda x, y, z, t: quad(tile, u[0] + (u[1] - u[0]) * (math.degrees(t) + 90) / 360, v[0] + (v[1] - v[0]) * (z - zz0) / (zz1 - zz0)))

    def na_roupa(s, z, t, d=.03):
        """ponto na superfície do tronco, na altura z e no ângulo t (graus; 90 = frente)"""
        cx, cy, rx, ry, e = dobra(s.TR, z)
        x, y = sup(math.radians(t), rx + d, ry + d, e)
        return cx + x, cy + y, z

    def tira(s, tile, Q, larg, d=.035, esp=.03, v=(0, 1)):
        """alça ou suspensório: fita que acompanha o tronco pelos pontos Q = [(z, ângulo)]"""
        F = []
        for (z0, t0), (z1, t1) in zip(Q[:-1], Q[1:]):       # um ponto a cada 9 graus: não corta caminho por dentro do corpo
            m = max(1, int(abs(t1 - t0) / 9))
            F += [(z0 + (z1 - z0) * i / m, t0 + (t1 - t0) * i / m) for i in range(m)]
        P = [vec(*s.na_roupa(z, t, d)) for z, t in F + [Q[-1]]]
        n = len(P)
        G, T = [], []
        for i in range(n):
            t = uni(P[min(i + 1, n - 1)] - P[max(i - 1, 0)])
            N = uni(vec(P[i][0], P[i][1], 0) + Z * (.6 if P[i][2] > 4 else 0))
            B = uni(np.cross(t, N))
            G.append([P[i] + B * larg / 2, P[i] + B * larg / 2 * .9 + N * esp, P[i] - B * larg / 2 * .9 + N * esp, P[i] - B * larg / 2])
            T.append([quad(tile, .2 + .6 * j / 3, v[0] + (v[1] - v[0]) * i / (n - 1)) for j in range(4)])
        s.p.malha("gente", G, uv=T)

    def barra(s, tile, z0, d=.075, v=(0, .12), a0=-90, a1=270, n=18, sobe=.24):
        """Barra solta da roupa, por cima do cinto."""
        if a1 > 270 and a0 > -90:
            m = max(2, round(n * (270 - a0) / (a1 - a0)))
            s.barra(tile, z0, d, v, a0, 270, m, sobe)
            return s.barra(tile, z0, d, v, -90, a1 - 360, max(2, n - m), sobe)
        b = max(z0 + sobe, 2.66)
        A = [(z0, *_mais(dobra(s.TR, 2.5), d - .06)), (z0, *_mais(dobra(s.TR, 2.5), d + .012)), (2.58, *_mais(dobra(s.TR, 2.58), d)), (b, *_mais(dobra(s.TR, b), d * .8)), (b + .10, *_mais(dobra(s.TR, b + .10), .02))]
        casca(s.p, tile, A, n, v, ((a0 + 90) / 360, (a1 + 90) / 360), a0, a1)

    def bacia(s, tile, v=(.90, 1.), cinto=None, fivela=None):
        g = s.g
        cx, cy, rx, ry, e = s.TR[0][1:]
        A = [(2.02, 0, 0, .42, .28, 2.4), (2.05, 0, 0, .70 * s.q, .36, 2.6), (2.14, 0, 0, .82 * s.q, .42 + .05 * g, 2.8), (2.36, 0, .01 * g, max(rx, .84 * s.q), .44 + .13 * g, 2.9), (2.62, 0, cy, rx - .01, ry - .01, 3)]
        casca(s.p, tile, A, 14, v)
        if cinto:
            casca(s.p, cinto, [(2.50, 0, cy, rx + .005, ry + .005, 3), (2.505, 0, cy, rx + .045, ry + .045, 3), (2.625, 0, cy, rx + .045, ry + .045, 3), (2.63, 0, cy, rx + .005, ry + .005, 3)], 14)
            if fivela:
                bola(s.p, fivela, (0, cy + ry + .045, 2.565), (.10, .03, .065), 8, 4)

    def braco(s, manga, ante=None, dobrada=False, luva=None, folga=0.0, uv=(.54, .96)):
        """manga = quadro do braço; ante = quadro do antebraço (None = pele, e a manga acaba no meio do braço); dobrada = barra arregaçada.
        uv = pedaço do quadro que dá a volta no braço (o quadro do tronco é largo demais para um braço só); a emenda fica do lado de dentro."""
        g, f = .02 * s.g, folga
        for l, n in s.lados():
            u, a0 = (uv, 180) if l > 0 else (uv[::-1], 0)
            volta_ = dict(a0=a0, a1=a0 + 360)
            xo, xc, xm, zc = l * s.xo, l * s.xc, l * s.xm, s.zc
            ombro_ = lambda r: [(3.44, l * (s.xo + .012), 0, r + g + f, r + .015 + g + f, 2.5), (3.70, xo, 0, r + .012 + g + f, r + .030 + g + f, 2.5), (3.84, l * (s.xo - .012), 0, r - .004 + g + f, r + .014 + g + f, 2.4)] + fecho(3.84, l * (s.xo - .03), 0, r - .004 + g + f, r + .014 + g + f, 2.3, .19)
            with s.p.como("Braco" + n):
                if ante:
                    casca(s.p, manga, fecho(zc, xc, 0, .245 + g + f, .26 + g + f, 2.4, .18, False) + [(zc, xc, 0, .25 + g + f, .265 + g + f, 2.4)] + ombro_(.268), 12, (.5, .95), u, **volta_)
                else:
                    casca(s.p, s.pele, fecho(zc, xc, 0, .222 + g, .235 + g, 2.4, .17, False) + [(zc, xc, 0, .226 + g, .24 + g, 2.4), (3.50, l * (s.xo + .01), 0, .235 + g, .25 + g, 2.4)], 12, (.4, .9))
                    z = 3.30 if not dobrada else 3.38
                    boca_ = [(z, l * (s.xo + .02), 0, .23 + g, .245 + g, 2.4), (z - .01, l * (s.xo + .02), 0, .278 + g + f, .295 + g + f, 2.4)]
                    casca(s.p, manga, boca_ + ombro_(.276), 12, (.55, .95), u, **volta_)
                    if dobrada:
                        casca(s.p, manga, [(z - .06, l * (s.xo + .02), 0, .24 + g, .255 + g, 2.4), (z - .065, l * (s.xo + .02), 0, .308 + g + f, .325 + g + f, 2.4), (z + .085, l * (s.xo + .02), 0, .312 + g + f, .33 + g + f, 2.4), (z + .095, l * (s.xo + .02), 0, .27 + g + f, .285 + g + f, 2.4)], 12, (.2, .3), u, **volta_)
            with s.p.como("Ante" + n):
                q, k = ante or s.pele, .028 if ante else 0
                A = fecho(2.45, xm, .01, .175 + k, .19 + k, 2.4, .05, False, 2) + [(2.45, xm, .01, .186 + k, .20 + k, 2.4), (2.72, l * (s.xm - .003), .01, .212 + k + f * .5 + g, .226 + k + f * .5 + g, 2.4), (2.98, l * (s.xc + .005), 0, .232 + k + f * .5 + g, .246 + k + f * .5 + g, 2.4),
                                                                                (zc, xc, 0, .224 + k * .6 + g, .238 + k * .6 + g, 2.4)] + fecho(zc, xc, 0, .224 + k * .6 + g, .238 + k * .6 + g, 2.4, .17)
                casca(s.p, q, A, 11, (.05, .5), u if ante else (0, 1), **(volta_ if ante else {}))
            with s.p.como("Mao" + n):
                s.mao(l, luva or s.pele)

    def mao(s, l, tile):
        p, x, z = s.p, l * s.xm, s.zm
        casca(p, tile, [(z - .30, x, .02, .08, .13, 2.6), (z - .24, x, .02, .108, .175, 2.8), (z - .08, x, .02, .118, .185, 2.8), (z + .02, x, .01, .125, .155, 2.5), (z + .08, x, .01, .10, .12, 2.4)], 10, (.2, .5))
        for i in range(4):                                  # dedos meio fechados
            y, c = .165 - i * .098, .30 - abs(i - 1.3) * .035
            fio(p, tile, [(x, .02 + y, z - .24), (x - l * .02, .02 + y * 1.02, z - .24 - c * .45), (x - l * .075, .02 + y * 1.0, z - .24 - c * .78), (x - l * .13, .02 + y * .97, z - .24 - c * .92)], .052, 5, [.055, .053, .050, .040])
        fio(p, tile, [(x - l * .02, .15, z - .08), (x - l * .05, .25, z - .17), (x - l * .075, .275, z - .28)], .055, 5, [.062, .057, .045])

    def perna(s, tile, bota=None, saia=None, curta=False, sapato="tenis", cano=0.0):
        """tile = calça; curta = bermuda (canela de pele); saia = quadro da saia ou capa que cai por cima da coxa; bota = quadro que sobe a canela até `cano`."""
        g = .03 * s.g
        for l, n in s.lados():
            x = l * s.xq
            with s.p.como("Coxa" + n):
                A = fecho(1.235, x, 0, .315, .335, 2.5, .22, False) + [(1.235, x, 0, .32, .34, 2.5), (1.55, x, 0, .355 + g, .375 + g, 2.6), (1.95, x, .005, .395 + g, .41 + g, 2.7), (2.20, x, 0, .385 + g, .41 + g, 2.6)] + fecho(2.20, x, 0, .385 + g, .41 + g, 2.5, .22)
                casca(s.p, s.pele if saia and not curta and tile == s.pele else tile, A, 12, (.46, 1))
                if curta:
                    casca(s.p, tile, [(1.12, x, .01, .37, .39, 2.6), (1.12, x, .01, .40, .42, 2.6), (1.5, x, 0, .405 + g, .425 + g, 2.6), (1.9, x, 0, .41 + g, .43 + g, 2.7)], 12, (.0, .5))
                if saia:
                    q, z0, abre = saia
                    xs = l * (s.xq - .05)                   # as duas metades se cruzam no meio: andando não abre buraco
                    casca(s.p, q, [(z0 + .13, xs, 0, .002, .002, 2), (z0 + .12, xs, 0, .30, .30, 2.4), (z0 + .03, xs + l * .05 * abre, 0, .40 + .10 * abre, .40 + .10 * abre, 2.5)], 14, (.02, .14))      # forro: sentada, a boca da saia não mostra o vazio
                    casca(s.p, q, [(z0 + .03, xs + l * .05 * abre, 0, .40 + .10 * abre, .40 + .10 * abre, 2.5), (z0, xs + l * .05 * abre, 0, .47 + .12 * abre, .46 + .12 * abre, 2.5), ((z0 + 2.2) / 2, xs + l * .02, 0, .475 + .05 * abre, .465 + .05 * abre, 2.6),
                                       (2.20, xs, 0, .465, .455, 2.7), (2.42, xs - l * .03, 0, .42, .42, 2.6)], 14, (0, .55), (.02, .62) if l > 0 else (.62, .02), a0=180 if l > 0 else 0, a1=540 if l > 0 else 360)
            with s.p.como("Perna" + n):
                q = s.pele if (curta or (saia and tile == s.pele)) else tile
                fino = curta or q == s.pele
                r1 = .225 if fino else .30
                A = [(.26, x, -.02, r1 - .03, r1 - .02, 2.5), (.27, x, -.02, r1, r1 + .015, 2.5), (.62, x, -.015, .27 if fino else .305, .295 if fino else .32, 2.5), (1.0, x, 0, .285 if fino else .315, .31 if fino else .335, 2.5), (1.235, x, 0, .29 if fino else .315, .31 if fino else .335, 2.5)] + fecho(1.235, x, 0, .29 if fino else .315, .31 if fino else .335, 2.5, .21)
                casca(s.p, q, A, 12, (0, .54))
                if cano:
                    casca(s.p, sapato, [(.20, x, -.03, .275, .29, 2.4), (.34, x, -.03, .325, .34, 2.4), (.60, x, -.02, .335, .352, 2.5), (cano - .05, x, -.01, .345, .365, 2.5), (cano - .04, x, -.01, .362, .382, 2.5), (cano, x, -.01, .362, .382, 2.5), (cano, x, -.01, .29, .30, 2.5)], 12, (.42, 1))
            with s.p.como("Pe" + n):
                s.pe(x, sapato, bool(cano))

    def pe(s, x, tile, alto):
        z = [(.0, x, .13, .002, .002, 2), (.0, x, .13, .24, .43, 2.5), (.012, x, .13, .285, .475, 2.6), (.12, x, .13, .295, .485, 2.6), (.13, x, .13, .275, .465, 2.6), (.21, x, .12, .275, .455, 2.5), (.30, x, .06, .255, .38, 2.4), (.38, x, -.01, .235, .29, 2.3), (.47 if alto else .45, x, -.03, .235, .265, 2.3)]
        zt = z[-1][0]
        casca(s.p, tile, z + fecho(zt, x, -.03, .225, .255, 2.3, .06, True, 2), 14, uv=lambda a, b, c, t: quad(tile, (math.degrees(t) + 90) / 360, c / .5))

    # ---------------------------------------------------------------- cabeça
    def cabeca(s, quem, pele, boca="a", nariz=1., pescoco=True, orelha=True):
        p = s.p
        with p.como("Cabeca"):
            if pescoco:
                casca(p, pele, [(4.02, 0, -.03, .30, .28, 2.3), (4.20, 0, -.02, .275, .265, 2.3), (4.50, 0, 0, .27, .27, 2.3)], 10, (.3, .6))
            f = 58
            casca(p, "rosto_" + quem, CABECA, 12, a0=90 - f, a1=90 + f, uv=lambda x, y, z, t: quad("rosto_" + quem, .5 - x / 1.12, (z - 4.36) / 1.10))
            casca(p, pele, CABECA, 14, a0=90 + f, a1=450 - f, u=(.05, .95))
            k = nariz
            casca(p, pele, [(4.735, 0, .55, .03, .03, 2), (4.75, 0, .575, .085 * k, .075 * k, 2.2), (4.80, 0, .60, .098 * k, .092 * k, 2.2), (4.87, 0, .575, .062 * k, .075 * k, 2.2), (4.99, 0, .54, .036 * k, .04 * k, 2.2)], 8, (.3, .6), (.2, .8), a0=-20, a1=200)
            if orelha:
                for l in (-1, 1):
                    bola(p, pele, (l * .572, -.01, 4.87), (.055, .105, .145), 8, 5, (.2, .6, .3, .7), (rot(Z, l * 14),))
        L = (("Olho", "olho_" + quem, .43, 4.785, 5.125), ("Susto", "susto_" + quem, .43, 4.785, 5.125), ("Fecha", "fecha_" + pele, .43, 4.785, 5.125),
             ("BocaCalma", "boca_calma_" + boca, .17, 4.485, 4.735), ("BocaSorriso", "boca_sorriso_" + boca, .17, 4.485, 4.735), ("BocaFala", "boca_fala_" + boca, .17, 4.485, 4.735), ("BocaSusto", "boca_susto_" + boca, .17, 4.485, 4.735))
        for parte, q, w, z0, z1 in L:
            with p.como(parte):
                cartao(p, q, -w, w, z0, z1, rosto_y, 10 if w > .3 else 5, 2)

    def calota(s, tile, linha, d=.045, n=22, k=6, topo=.0, v=(0, 1), a0=-90, a1=270, alto=None):
        """Cabelo rente: da linha do cabelo z = linha(t em graus) até o alto da cabeça (ou só até `alto`, para quem usa boné)."""
        ang = np.linspace(a0, a1, n + 1)
        G, T = [], []
        for i in range(k + 1):
            f = i / k
            L, Q = [], []
            for j, t in enumerate(ang):
                z0 = linha(((t + 90) % 360) - 90)
                z = z0 + ((alto or 5.495) - z0) * math.sin(f * math.pi / 2)
                cx, cy, rx, ry, e = dobra(CABECA, z)
                e_ = d * (.25 if i == 0 else 1) + topo * f
                q = .03 if i == k and not alto else 1
                x, y = sup(math.radians(t), (rx + e_) * q, (ry + e_) * q, e)
                L.append((cx + x, cy + y, z if alto else z + (e_ if f > .5 else e_ * f)))
                Q.append(quad(tile, j / n, v[0] + (v[1] - v[0]) * f))
            G.append(L)
            T.append(Q)
        s.p.malha("gente", G, uv=T, inverte=True)


def linha_curta(frente=5.27, lado=4.92, tras=4.56, costeleta=4.80):
    """Linha do cabelo: alta na testa, desce nas têmporas, costeleta na frente da orelha, nuca."""
    def f(t):
        a = abs(((t - 90 + 180) % 360) - 180)               # 0 = frente, 180 = nuca
        P = [(0, frente), (34, frente - .02), (50, frente - .14), (60, costeleta), (72, costeleta), (80, lado + .06), (98, lado + .04), (112, tras + .10), (180, tras)]
        for (a0, z0), (a1, z1) in zip(P[:-1], P[1:]):
            if a <= a1:
                return z0 + (z1 - z0) * (a - a0) / (a1 - a0)
        return tras
    return f


# ------------------------------------------------------------------------------------------ roupas e coisas
def bloco(p, tile, c, r, e=7, giro=(), n=16, q=.10, plano=False):
    """Caixa de cantos macios. plano: o quadro inteiro na frente e nas costas (senão dá a volta)."""
    rx, ry, rz = r
    A = [(-rz, 0, 0, rx * .02, ry * .02, 2), (-rz, 0, 0, rx - q * .7, ry - q * .7, e), (-rz + q * .35, 0, 0, rx - q * .15, ry - q * .15, e), (-rz + q, 0, 0, rx, ry, e),
         (rz - q, 0, 0, rx, ry, e), (rz - q * .35, 0, 0, rx - q * .15, ry - q * .15, e), (rz, 0, 0, rx - q * .7, ry - q * .7, e), (rz, 0, 0, rx * .02, ry * .02, 2)]
    with p.em(mov(*c), *giro):
        casca(p, tile, A, n, uv=(lambda x, y, z, t: quad(tile, .5 - x / (2 * rx) * (1 if y >= 0 else -1), .5 + z / (2 * rz))) if plano else None)


def disco(p, tile, c, r, eixo=Y, esp=.03, seg=14):
    with p.em(mov(*c), (rot(X, -90) if eixo is Y else rot(Y, 90) if eixo is X else np.eye(4))):
        casca(p, tile, [(-esp, 0, 0, r * .02, r * .02, 2), (-esp, 0, 0, r, r, 2), (esp, 0, 0, r, r, 2), (esp, 0, 0, r * .02, r * .02, 2)], seg)


def aro(p, tile, c, rx, rz, r=.018, seg=16, y=None):
    """Argola em pé de frente para +y. y(x, z): acompanha uma superfície."""
    P = [(c[0] + rx * math.cos(a), (y(c[0] + rx * math.cos(a), c[2] + rz * math.sin(a)) if y else c[1]), c[2] + rz * math.sin(a)) for a in np.linspace(0, 2 * math.pi, seg + 1)]
    fio(p, tile, P, r, 5, pontas=False)


def oculos(p, tile="dourado", r=.018, rx=.158, rz=.148):
    f = lambda x, z: rosto_y(0, z) + .055 - .10 * abs(x) ** 2.2
    for l in (-1, 1):
        aro(p, tile, (l * .211, 0, 4.955), rx, rz, r, 16, f)
        x = l * (.211 + rx)
        fio(p, tile, [(x, f(x, 4.97), 4.97), (l * .50, .40, 4.985), (l * .592, .20, 4.985), (l * .592, .02, 4.98), (l * .588, -.09, 4.90)], r * .9, 5)
    fio(p, tile, [(-.06, f(0, 4.97), 4.965), (0, f(0, 4.99) + .02, 4.985), (.06, f(0, 4.97), 4.965)], r, 5, pontas=False)


def bigode(p, tile, w=.26, alt=.115, cai=.07, esp=.055, z=4.715):
    for l in (-1, 1):
        P = [(l * .012, rosto_y(0, z) + .035, z), (l * w * .42, rosto_y(w * .42, z) + .035, z - cai * .15), (l * w * .80, rosto_y(w * .8, z) + .025, z - cai * .6), (l * w * 1.12, rosto_y(w, z) + .0, z - cai * 1.35)]
        mecha(p, tile, P, alt, esp, perfil=lambda s: .72 + .45 * math.sin(s * 2.4) if s < .7 else max(.08, 1.15 - (s - .7) * 3.6))


def bone(p, tile, aba=None, tras=False, z0=5.10, d=.055, logo=None):
    """Boné: copa, botão, aba curva e a tira de trás."""
    g = rot(Z, 180) if tras else np.eye(4)
    with p.em(g):
        A = [(z0 - .005, 0, -.005, .56 + d * .3, .55 + d * .3, 2.6)]
        for k in (0, .10, .34, .55, .72, .85, .94, .985, 1):
            q = max(.03, (1 - k ** 2.7) ** .5)
            A.append((z0 + .53 * k, 0, -.005 - .02 * k, (.575 + d) * q, (.565 + d) * q, 2.6 - .5 * k))
        casca(p, tile, A, 20, v=(.25, .75))
        for k in range(3):                                  # costuras da copa
            a = math.radians(30 + 60 * k)
            fio(p, tile, [(math.cos(a) * (.575 + d) * s, -.005 + math.sin(a) * (.565 + d) * s * .99, z0 + .53 * (1 - abs(s) ** 2.0) ** .37 + .006) for s in (-.97, -.8, -.55, -.25, 0, .25, .55, .8, .97)], .012, 4, pontas=False)
        bola(p, aba or tile, (0, -.02, z0 + .535), (.045, .045, .028), 8, 4)
        G, T = [], []
        for i in range(5):                                  # aba: do pano da testa para a frente, caindo nos lados
            s = i / 4
            L, Q = [], []
            for j in range(11):
                a = math.radians(26 + 128 * j / 10)
                cx, cy, rx, ry, e = dobra(CABECA, z0)
                x, y = sup(a, rx + d - .01, ry + d - .01, e)
                k = max(0, math.sin((a - math.radians(26)) / math.radians(128) * math.pi)) ** .55
                L.append((x * (1 - .05 * s), y + .46 * s * k, z0 + .055 - .10 * s * k * (.35 + s * .5) - .13 * (abs(x) / .6) ** 2.2 * s))
                Q.append(quad(aba or tile, j / 10, .15 + .5 * s))
            G.append(L)
            T.append(Q)
        p.malha("gente", G, uv=T, dupla=.028)
        borda = [(q[0], q[1], q[2] - .014) for q in G[-1]]
        fio(p, aba or tile, borda, .017, 5)
    if logo:
        disco(p, logo, (0, rosto_y(0, 5.2) + .085, z0 + .235), .115, esp=.012)


def chapeu(p, tile="palha_g", fita="vermelho_g", z=5.16, aba=1.08, copa=.62):
    """Chapéu de aba larga: aba ondulada, copa com vinco e fita."""
    G, T = [], []
    n = 26
    for s in (0, .35, .7, 1.0):
        L, Q = [], []
        for j in range(n + 1):
            a = 2 * math.pi * j / n - math.pi / 2
            r = .575 + (aba - .575) * s
            L.append((r * math.cos(a), r * .97 * math.sin(a), z + .10 * s * s * abs(math.cos(a)) ** 1.5 * 1.2 - .05 * s * abs(math.sin(a)) + .018 * math.sin(a * 5) * s))
            Q.append(quad(tile, j / n, .05 + .4 * (1 - s)))
        G.append(L)
        T.append(Q)
    p.malha("gente", G, uv=T, dupla=.026)
    fio(p, tile, [tuple(q) for q in G[-1]], .022, 5, pontas=False)
    H = [(0, .612, .600), (.10, .604, .592), (.28, .575, .56), (.42, .53, .51), (.50, .43, .39), (.47, .26, .22), (.43, .02, .02)]
    casca(p, tile, [(z - .02 + h * copa / .5, 0, 0, rx, ry, 2.2) for h, rx, ry in H], 20, v=(.45, 1))
    casca(p, fita, [(z + .005, 0, 0, .612, .60, 2.2), (z + .01, 0, 0, .634, .622, 2.2), (z + .13, 0, 0, .624, .612, 2.2), (z + .135, 0, 0, .60, .588, 2.2)], 20)


def estetoscopio(c):
    p = c.p
    P = [c.na_roupa(z, t, d) for z, t, d in ((3.30, 72, .05), (3.62, 66, .05), (3.92, 58, .05), (4.13, 40, .06))]
    Q = [c.na_roupa(z, t, d) for z, t, d in ((4.13, 140, .06), (3.92, 122, .05), (3.62, 114, .05), (3.42, 106, .05))]
    volta_ = [(.36, -.10, 4.33), (.24, -.33, 4.38), (0, -.40, 4.40), (-.24, -.33, 4.38), (-.36, -.10, 4.33)]
    fio(p, "plast_preto", P + volta_ + Q, .030, 6)
    x, y, z = c.na_roupa(3.24, 72, .05)
    disco(p, "metal_g", (x, y + .02, z), .085, esp=.028)
    disco(p, "plast_preto", (x, y + .035, z), .060, esp=.022)
    for l, q in ((1, Q[-1]), (-1, Q[-1])):
        fio(p, "metal_g", [q, (q[0] + l * .05, q[1] + .01, q[2] - .13), (q[0] + l * .085, q[1] + .01, q[2] - .26)], .016, 5)


def fones(p, tile="plast_preto"):
    """Fones de rádio pendurados no pescoço."""
    P = [(.40, .06, 4.40), (.42, -.12, 4.42), (.30, -.34, 4.45), (0, -.43, 4.47), (-.30, -.34, 4.45), (-.42, -.12, 4.42), (-.40, .06, 4.40)]
    fio(p, "metal_g", P, .026, 6)
    for l in (-1, 1):
        with p.em(mov(l * .40, .16, 4.32), rot(X, 28), rot(Z, l * -18)):
            disco(p, tile, (0, 0, 0), .165, X, .055, 14)
            disco(p, "couro_marrom", (-l * .06, 0, 0), .145, X, .035, 14)


# ------------------------------------------------------------------------------------------ as pessoas
def pessoa(nome, esc_=1.0):
    def deco(f):
        def g(p):
            with p.em(esc(esc_)):
                c = f(p)
                c.pontos()
        PECAS["gente_" + nome] = g
        return f
    return deco


@pessoa("zefa", .93)
def zefa(p):
    """Dona Zefa, 71, cozinheira da escola: vestido florido, casaquinho de crochê, avental, óculos e coque."""
    c = Corpo(p, "pele_c", gordo=.62, ombro=.93, quadril=1.05, mulher=True)
    with p.como("Quadril"):
        c.bacia("vestido", (.2, .6))
    with p.como("Tronco"):
        c.tronco("vestido", (.05, .95))
        c.tronco("croche", (.05, .95), d=.035, z0=2.66, a0=118, a1=422, u=(0, 1), n=16)          # casaquinho aberto na frente
        for t in (62, 118):
            c.tira("croche", [(z, t) for z in np.linspace(2.66, 4.12, 9)], .085, .035, .045, (.05, .95))
        G, T = [], []                                       # peitilho do avental
        for z in np.linspace(2.56, 3.74, 7):
            w = 34 if z < 3.0 else 34 - (z - 3.0) * 12
            t = np.linspace(90 - w, 90 + w, 9)
            G.append([c.na_roupa(z, a, .055) for a in t])
            T.append([quad("avental", 1 - j / 8, .62 + .36 * (z - 2.56) / 1.18) for j in range(9)])
        p.malha("gente", G, uv=T, inverte=True, dupla=.02)
        for l in (-1, 1):
            c.tira("avental", [(3.72, 90 - l * 22), (3.95, 90 - l * 27), (4.12, 90 - l * 40), (4.20, 90 - l * 80)], .075, .058, .02, (.7, .95))
        casca(p, "avental", [(2.56, *_mais(dobra(c.TR, 2.56), .05)), (2.57, *_mais(dobra(c.TR, 2.6), .072)), (2.67, *_mais(dobra(c.TR, 2.66), .072)), (2.68, *_mais(dobra(c.TR, 2.68), .05))], 18, (.90, .97))
        x, y, z = c.na_roupa(2.62, 270, .08)                # laço nas costas
        for l in (-1, 1):
            mecha(p, "avental", [(0, y, z), (l * .16, y - .07, z + .12), (l * .33, y - .06, z + .10), (l * .34, y - .05, z - .06), (l * .16, y - .06, z - .07), (0, y - .02, z)], .12, .022, (0, 0, z), perfil=lambda s: 1)
            mecha(p, "avental", [(0, y - .02, z), (l * .10, y - .06, z - .18), (l * .17, y - .075, z - .48)], .13, .02, (0, 0, z), perfil=lambda s: .7 + .4 * s)
        bola(p, "avental", (0, y - .05, z), (.065, .05, .07), 8, 5)
        x, y, z = c.na_roupa(2.90, 72, .07)                 # colher de pau no bolso
        fio(p, "madeira_g", [(x, y + .03, 2.62), (x + .02, y + .035, 2.98)], .026, 6)
        bola(p, "madeira_g", (x + .024, y + .035, 3.08), (.062, .03, .10), 8, 5)
        fio(p, "dourado", [(.0 + .27 * math.cos(a), .02 + .335 * math.sin(a), 4.19 - .10 * max(0, math.sin(a))) for a in np.linspace(0, 2 * math.pi, 17)], .016, 5, pontas=False)
        bola(p, "dourado", (0, .375, 4.06), .035, 6, 4)
    c.braco("croche", "croche", folga=.02)
    for l, n in c.lados():
        with p.como("Coxa" + n):                            # saia do avental, na frente da coxa
            G, T = [], []
            for z in np.linspace(1.16, 2.46, 6):
                k = (2.46 - z) / 1.3
                G.append([(l * (x * (.60 + .16 * k)), .46 + .13 * k - .16 * x * x + (.05 if k > .1 else .07), z) for x in np.linspace(-.02, 1, 5)])
                T.append([quad("avental", .5 - l * j / 8, .02 + .62 * (1 - k)) for j in range(5)])
            p.malha("gente", G, uv=T, inverte=l < 0, dupla=.02)
    c.perna("pele_c", saia=("vestido", 1.02, .80), sapato="chinelo")
    c.cabeca("zefa", "pele_c", "b", 1.05)
    with p.como("Cabeca"):
        c.calota("cab_branco", linha_curta(5.22, 4.98, 4.62, 5.02), .075, topo=.03)
        for l in (-1, 1):                                   # ondas puxadas para o coque
            for k in range(4):
                z = 5.28 - k * .10
                mecha(p, "cab_branco", [(l * (.18 + .11 * k), rosto_y(.18 + .11 * k, 5.2) + .02 - .02 * k, z), (l * (.42 + .06 * k), .22 - .04 * k, z + .11 - .02 * k), (l * (.50 + .03 * k), -.18, z + .06), (l * .22, -.55, 5.13 - k * .03)], .20, .05)
        bola(p, "cab_branco", (0, -.62, 5.12), (.27, .22, .25), 14, 8)
        for k in range(3):
            a = k * 2.1
            mecha(p, "cab_branco", [(.22 * math.cos(a + t), -.72 - .10 * math.sin(t * 1.2), 5.12 + .21 * math.sin(a + t)) for t in np.linspace(0, 2.6, 7)], .12, .045, (0, -.55, 5.12))
        fio(p, "dourado", [(-.24, -.66, 5.02), (.26, -.70, 5.22)], .020, 5)
        bola(p, "dourado", (.27, -.70, 5.225), .038, 6, 4)
        oculos(p, "dourado")
        for l in (-1, 1):
            bola(p, "dourado", (l * .60, .02, 4.70), .034, 6, 4)
    return c


def _mais(a, d):
    return a[0], a[1], a[2] + d, a[3] + d, a[4]


@pessoa("bento", .70)
def bento(p):
    """Bento, 9, neto da Dona Zefa: boné virado para trás, camiseta listrada, bermuda e mochila de escola."""
    c = Corpo(p, "pele_c", gordo=.10, ombro=.92, quadril=.98)
    with p.como("Quadril"):
        c.bacia("sarja", (.8, 1))
    with p.como("Tronco"):
        c.tronco("listra", (.02, 1))
        casca(p, "listra", [(2.44, 0, .01, .82, .45, 3), (2.44, 0, .01, .865, .485, 3), (2.70, 0, .02, .855, .475, 3), (2.74, 0, .02, .80, .43, 3)], 16, (.02, .18))        # barra solta por cima da bermuda
        for l in (-1, 1):
            c.tira("mochila", [(2.95, 90 - l * 118), (2.98, 90 - l * 78), (3.25, 90 - l * 52), (3.65, 90 - l * 42), (3.98, 90 - l * 44), (4.14, 90 - l * 78), (4.10, 90 - l * 120)], .15, .03, .04, (.70, .88))
    with p.como("TralhaTronco"):
        bloco(p, "mochila", (0, -.74, 3.38), (.58, .30, .66), 5, plano=True)
        bloco(p, "mochila", (0, -1.03, 3.16), (.42, .12, .34), 5, plano=True)
        fio(p, "mochila", [(-.12, -.66, 4.02), (-.08, -.68, 4.14), (.08, -.68, 4.14), (.12, -.66, 4.02)], .03, 6)
        bola(p, "dourado", (.60, -.72, 3.18), (.05, .07, .10), 8, 5)                             # chaveiro
    c.braco("listra", None, dobrada=False)
    c.perna("sarja", curta=True, sapato="tenis")
    for l, n in c.lados():
        with p.como("Perna" + n):
            casca(p, "branco_g", [(.40, l * c.xq, -.02, .235, .25, 2.4), (.41, l * c.xq, -.02, .262, .275, 2.4), (.62, l * c.xq, -.015, .285, .305, 2.4), (.63, l * c.xq, -.015, .26, .28, 2.4)], 12)
    c.cabeca("bento", "pele_c", "b", .82)
    with p.como("Cabeca"):
        c.calota("cab_preto", linha_curta(5.14, 4.96, 4.62, 4.86), .05, alto=5.24)
        for k, x in enumerate((-.30, -.16, -.02, .12, .27)):                                      # franja saindo pelo boné
            mecha(p, "cab_preto", [(x * .8, .50, 5.33), (x, rosto_y(x, 5.25) + .07, 5.24), (x + .05 + .03 * k, rosto_y(x, 5.13) + .06, 5.13 - .02 * (k % 2))], .17, .05)
        bone(p, "vermelho_g", "branco_g", True, 5.14, .07)
    return c


@pessoa("socorro", 1.0)
def socorro(p):
    """Socorro, 38, enfermeira do posto: uniforme verde-água, coque black, estetoscópio e bolsa de primeiros socorros."""
    c = Corpo(p, "pele_d", gordo=.18, ombro=.93, quadril=1.02, mulher=True)
    with p.como("Quadril"):
        c.bacia("calca_saude", (.8, 1))
    with p.como("Tronco"):
        c.tronco("jaleco", (.0, 1), z0=2.62)
        casca(p, "jaleco", [(2.34, 0, .01, .80, .44, 3), (2.34, 0, .01, .875, .505, 3), (2.60, 0, .02, .86, .49, 3), (2.72, *_mais(dobra(c.TR, 2.72), .005))], 16, (.0, .10))
        c.tira("branco_g", [(2.62, 178), (3.0, 158), (3.4, 128), (3.75, 96), (4.0, 62), (4.12, 40), (4.12, -30)], .13, .035, .03)
        c.tira("branco_g", [(4.12, 330), (3.9, 300), (3.4, 252), (3.0, 215), (2.62, 184)], .13, .035, .03)
        estetoscopio(c)
        bloco(p, "branco_g", (-1.10, .02, 2.34), (.20, .42, .34), 5)
        bloco(p, "branco_g", (-1.12, .02, 2.60), (.205, .43, .10), 5)
        with p.em(mov(-1.31, .02, 2.32), rot(Z, 90)):       # coração na bolsa
            for x in (-.062, .062):
                disco(p, "vermelho_g", (x, 0, .04), .080, Y, .018, 12)
            with p.em(rot(Y, 45)):
                bloco(p, "vermelho_g", (.0, 0, -.0), (.083, .018, .083), 12, q=.01)
    c.braco("calca_saude", None, uv=(.02, .98))
    for l, n in c.lados():
        if l > 0:
            with p.como("AnteD"):
                casca(p, "couro_preto", [(2.60, c.xm, .01, .245, .26, 2.4), (2.61, c.xm, .01, .262, .277, 2.4), (2.69, c.xm, .01, .268, .283, 2.4), (2.70, c.xm, .01, .25, .265, 2.4)], 11)
                disco(p, "metal_g", (c.xm + .275, .01, 2.65), .075, X, .02)
    c.perna("calca_saude", sapato="sapato_branco")
    c.cabeca("socorro", "pele_d", "c", 1.0)
    with p.como("Cabeca"):
        c.calota("cab_cacho", linha_curta(5.24, 5.0, 4.66, 4.98), .075, topo=.03, n=24, k=7)
        bola(p, "cab_cacho", (0, -.16, 5.86), (.47, .45, .40), 16, 10, (0, 1, 0, 1))
        r = random.Random(4)
        for k in range(16):
            a, e = k * 2.4, r.uniform(-.1, 1.0)
            bola(p, "cab_cacho", (.41 * math.cos(a) * math.cos(e), -.16 + .39 * math.sin(a) * math.cos(e), 5.86 + .35 * math.sin(e)), r.uniform(.12, .17), 7, 5, (.1, .6, .2, .8))
        casca(p, "vestido", [(5.50, 0, -.13, .30, .29, 2), (5.51, 0, -.13, .345, .335, 2), (5.62, 0, -.14, .335, .325, 2), (5.63, 0, -.14, .28, .28, 2)], 14, (.3, .5))       # elástico florido
        for l in (-1, 1):
            fio(p, "dourado", [(l * .605, .03 + .085 * math.cos(a), 4.64 + .085 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 13)], .017, 5, pontas=False)
    return c


@pessoa("tiao", 1.0)
def tiao(p):
    """Seu Tião, 63, mecânico aposentado: macacão sujo de graxa, careca, bigodão, pano e chave de boca."""
    c = Corpo(p, "pele_b", gordo=.85, ombro=1.03, quadril=1.03)
    with p.como("Quadril"):
        c.bacia("macacao", (.75, 1), "couro_marrom", "metal_g")
    with p.como("Tronco"):
        c.tronco("macacao_f", (0, 1))
        for l in (-1, 1):                                   # gola
            c.tira("macacao", [(3.98, 90 - l * 10), (4.10, 90 - l * 24), (4.20, 90 - l * 60), (4.23, 90 - l * 110), (4.23, 90 - l * 180)], .17, .03, .04, (.5, .7))
        x, y, z = c.na_roupa(3.62, 62, .05)                 # chave de boca no bolso
        with p.em(mov(x, y + .01, 3.74), rot(Y, -8)):
            fio(p, "metal_g", [(0, 0, -.30), (0, 0, .12)], .026, 6)
            fio(p, "metal_g", [(.075 * math.cos(a), 0, .19 + .075 * math.sin(a)) for a in np.linspace(math.radians(130), math.radians(410), 10)], .024, 6)
    with p.como("Quadril"):                                 # pano vermelho pendurado no bolso
        G, T = [], []
        for i, z in enumerate(np.linspace(2.50, 1.86, 6)):
            G.append([(-.80 - .03 * i + .028 * math.sin(j * 1.9 + i), -.30 + .30 * j / 6 + .02 * math.sin(i * 1.3 + j), z) for j in range(7)])
            T.append([quad("vermelho_g", j / 6, 1 - i / 5) for j in range(7)])
        p.malha("gente", G, uv=T, inverte=False, dupla=.03)
    c.braco("macacao", None, dobrada=True)
    c.perna("macacao", sapato="bota", cano=.0)
    c.cabeca("tiao", "pele_b", "b", 1.28)
    with p.como("Cabeca"):
        r = random.Random(3)
        for k in range(15):                                 # só sobrou cabelo dos lados e atrás: mechas curtas penteadas para trás e para baixo
            t = 170 + k * 200 / 14
            a = abs(((t - 90 + 180) % 360) - 180)
            alto, baixo = 5.13 + r.uniform(-.03, .03) + .04 * (a > 120), (4.98 if 76 < a < 100 else 4.62) + r.uniform(-.03, .03)
            P = []
            for s in np.linspace(0, 1, 6):
                z = alto + (baixo - alto) * s
                cx, cy, rx, ry, e = dobra(CABECA, z)
                q = .012 + .055 * math.sin(min(1, s * 1.5 + .12) * math.pi * .62)
                x, y = sup(math.radians(t + (10 if t < 270 else -10) * s), rx + q, ry + q, e)
                P.append((cx + x, cy + y, z))
            mecha(p, "cab_grisalho", P, .25, .045, perfil=lambda s: .55 + .5 * math.sin(s * 2.7) if s < .8 else max(.15, 1.0 - (s - .8) * 3.5))
        bigode(p, "cab_grisalho", .30, .15, .10, .075, 4.725)
        for l in (-1, 1):
            mecha(p, "cab_grisalho", [(l * .57, .06, 5.02), (l * .605, .10, 4.88), (l * .575, .13, 4.74)], .13, .035)
        fio(p, "plast_verm", [(.606, .22, 4.98), (.612, -.12, 5.03)], .024, 6)                       # lápis na orelha
        fio(p, "madeira_g", [(.606, .22, 4.98), (.605, .29, 4.972)], .024, 6, [.024, .006])
    return c


@pessoa("abdias", 1.02)
def abdias(p):
    """Abdias, 55, radioamador: colete de bolsos, camisa xadrez, óculos grossos, fones no pescoço e o rádio a tiracolo."""
    c = Corpo(p, "pele_b", gordo=.35, ombro=1.0)
    with p.como("Quadril"):
        c.bacia("linho_bege", (.8, 1), "couro_marrom", "dourado")
    with p.como("Tronco"):
        c.tronco("xadrez_verde", (0, 1), a0=52, a1=128, u=(0, 1), n=8)
        c.tronco("colete", (0, 1), d=.045, a0=114, a1=426, n=18)
        c.barra("colete", 2.36, .085, a0=114, a1=426)
        for t in (66, 114):
            c.tira("colete", [(z, t) for z in np.linspace(2.70, 4.10, 8)], .05, .028, .03, (0, .9))
        for l in (-1, 1):                                   # gola da camisa
            c.tira("xadrez_verde", [(4.02, 90 - l * 8), (4.13, 90 - l * 26), (4.21, 90 - l * 70), (4.24, 90 - l * 120), (4.24, 90 - l * 180)], .15, .03, .035, (.6, .9))
        c.tira("couro_marrom", [(3.02, 20), (3.35, 48), (3.70, 82), (3.98, 116), (4.14, 146), (4.14, 210)], .10, .06, .022)
        c.tira("couro_marrom", [(4.14, 208), (3.95, 236), (3.5, 285), (3.1, 325), (2.95, 350)], .10, .06, .022)
        with p.em(mov(1.02, .30, 2.72), rot(Z, -62)):       # rádio portátil
            bloco(p, "radio_painel", (0, .0, 0), (.30, .13, .36), 9, plano=True, q=.05)
            fio(p, "metal_g", [(.22, -.02, .34), (.26, -.04, .80), (.30, -.05, 1.24)], .014, 5, [.018, .013, .008])
            bola(p, "metal_g", (.30, -.05, 1.25), .024, 6, 4)
            fio(p, "couro_marrom", [(-.24, 0, .34), (-.20, 0, .45), (.10, 0, .45), (.14, 0, .34)], .028, 5)
        fones(p)
    c.braco("xadrez_verde", None, dobrada=True)
    c.perna("linho_bege", sapato="bota")
    c.cabeca("abdias", "pele_b", "b", 1.12)
    with p.como("Cabeca"):
        c.calota("cab_grisalho", linha_curta(5.36, 5.0, 4.58, 4.76), .06, topo=.02)
        r = random.Random(9)
        for k in range(9):                                  # cabelo despenteado de quem dormiu no rádio
            a = math.radians(-20 + 25 * k)
            x, y = .40 * math.cos(a), .38 * math.sin(a)
            mecha(p, "cab_grisalho", [(x * .5, y * .5, 5.52), (x, y, 5.50 + r.uniform(0, .05)), (x * 1.32, y * 1.32, 5.44 + r.uniform(.02, .16))], .20, .05)
        oculos(p, "plast_preto", .030, .172, .150)
    return c


@pessoa("valdo", 1.02)
def valdo(p):
    """Valdo, 41, vendedor de estrada: camisa florida aberta, corrente, chapéu de palha, bigodinho e a maleta de adesivos."""
    c = Corpo(p, "pele_b", gordo=.10, ombro=.98)
    with p.como("Quadril"):
        c.bacia("linho_bege", (.8, 1), "couro_marrom", "dourado")
    with p.como("Tronco"):
        c.tronco("branco_g", (.2, .8), a0=60, a1=120, n=6)
        c.tronco("tropical", (0, 1), d=.03, a0=106, a1=434, n=18, u=(.02, .98))
        for t in (74, 106):
            c.tira("tropical", [(z, t) for z in np.linspace(2.52, 4.08, 9)], .06, .02, .035, (0, .9))
        c.barra("tropical", 2.30, .085, a0=106, a1=434)
        for l in (-1, 1):                                   # gola aberta
            G = [[c.na_roupa(z, 90 - l * t, d) for t, d in q] for z, q in ((4.16, ((44, .03), (62, .06), (84, .05))), (4.02, ((24, .05), (40, .09), (62, .07))), (3.82, ((15, .05), (26, .09), (40, .07))), (3.72, ((14, .05), (17, .06), (20, .05))))]
            p.malha("gente", G, uv=[[quad("tropical", .2 + .3 * j, .5 + .1 * i) for j in range(3)] for i in range(4)], inverte=l < 0, dupla=.02)
        fio(p, "dourado", [(.30 * math.sin(a), .02 + .33 * math.cos(a) + (.10 if abs(a) < 1 else 0), 4.20 - .34 * max(0, math.cos(a)) ** 1.4) for a in np.linspace(-math.pi, math.pi, 21)], .020, 5, pontas=False)
        disco(p, "dourado", (0, .505, 3.85), .055, esp=.014)
    c.braco("tropical", None, dobrada=False)
    with p.como("AnteE"):
        for z in (2.56, 2.64, 2.72):
            casca(p, "dourado" if z != 2.64 else "vermelho_g", [(z - .025, -c.xm, .01, .235, .25, 2.4), (z - .015, -c.xm, .01, .262, .277, 2.4), (z + .015, -c.xm, .01, .264, .279, 2.4), (z + .025, -c.xm, .01, .24, .255, 2.4)], 11)
    with p.como("TralhaMaoE"):
        with p.em(mov(-c.xm - .02, .04, 1.62)):
            with p.em(rot(Z, 90)):
                bloco(p, "maleta", (0, 0, 0), (.74, .20, .46), 9, plano=True, q=.05, n=20)
                for x in (-.50, .50):
                    casca(p, "couro_preto", [(-.475, x, 0, .05, .212, 9), (-.47, x, 0, .06, .215, 9), (.47, x, 0, .06, .215, 9), (.475, x, 0, .05, .212, 9)], 12)
                    disco(p, "dourado", (x, .222, .20), .045, esp=.015, seg=10)
                fio(p, "couro_preto", [(-.17, 0, .45), (-.15, 0, .56), (.15, 0, .56), (.17, 0, .45)], .034, 6)
    c.perna("linho_bege", sapato="couro_marrom")
    c.cabeca("valdo", "pele_b", "a", 1.05)
    with p.como("Cabeca"):
        c.calota("cab_preto", linha_curta(5.14, 5.0, 4.52, 4.70), .045, alto=5.20)
        bigode(p, "cab_preto", .23, .055, .035, .035, 4.735)
        chapeu(p)
        bola(p, "dourado", (.588, .03, 4.76), .028, 6, 4)
    return c


@pessoa("nunes", 1.04)
def nunes(p):
    """Cabo Nunes, 24: farda camuflada, boné de campanha, plaqueta, mochila de lona e o coturno limpo demais."""
    c = Corpo(p, "pele_c", gordo=.12, ombro=1.08)
    with p.como("Quadril"):
        c.bacia("camuflado", (.8, 1), "couro_preto", "metal_g")
        bloco(p, "couro_preto", (.80, .18, 2.40), (.12, .17, .20), 6)                             # porta-cantil
        bloco(p, "meia_escura", (-.82, .10, 2.38), (.13, .20, .22), 4)
    with p.como("Tronco"):
        c.tronco("farda", (0, 1))
        for l in (-1, 1):
            c.tira("camuflado", [(3.98, 90 - l * 8), (4.12, 90 - l * 26), (4.21, 90 - l * 70), (4.24, 90 - l * 120), (4.24, 90 - l * 180)], .16, .03, .04, (.3, .6))
            c.tira("couro_preto", [(2.70, 90 - l * 100), (3.0, 90 - l * 66), (3.4, 90 - l * 47), (3.8, 90 - l * 40), (4.05, 90 - l * 46), (4.16, 90 - l * 80), (4.12, 90 - l * 118)], .13, .035, .03)
        fio(p, "metal_g", [c.na_roupa(4.05, 108, .03), c.na_roupa(3.80, 97, .045), c.na_roupa(3.66, 91, .05), c.na_roupa(3.80, 84, .045), c.na_roupa(4.05, 72, .03)], .010, 4)
        x, y, z = c.na_roupa(3.60, 91, .06)
        bloco(p, "metal_g", (x, y, z), (.055, .012, .085), 4, q=.01)
    with p.como("TralhaTronco"):
        bloco(p, "camuflado", (0, -.80, 3.36), (.62, .34, .64), 4, plano=True)
        bloco(p, "camuflado", (0, -.84, 4.02), (.60, .22, .17), 3, plano=True)
        for l in (-1, 1):
            bloco(p, "camuflado", (l * .72, -.80, 3.12), (.15, .22, .32), 4, plano=True)
            fio(p, "couro_preto", [(l * .30, -.62, 4.22), (l * .30, -1.02, 4.20), (l * .30, -1.17, 3.9), (l * .30, -1.16, 3.0)], .030, 5)
    c.braco("camuflado", "camuflado")
    c.perna("camuflado", sapato="coturno", cano=.86)
    c.cabeca("nunes", "pele_c", "b", 1.0)
    with p.como("Cabeca"):
        c.calota("cab_preto", linha_curta(5.13, 5.0, 4.72, 4.92), .028, alto=5.20)
        bone(p, "camuflado", "camuflado", False, 5.13, .062)
    return c


@pessoa("iris", .96)
def iris(p):
    """Íris, 22, estudante de meteorologia: capa de chuva amarela, galocha, franja, caderno e um medidor de vento."""
    c = Corpo(p, "pele_a", gordo=.12, ombro=.92, quadril=1.0, mulher=True)
    with p.como("Quadril"):
        c.bacia("capa", (.2, .5))
    with p.como("Tronco"):
        c.tronco("blusa_moca", (0, 1), a0=62, a1=118, n=6, u=(0, 1), z0=3.3)
        c.tronco("capa", (.05, 1), d=.055, n=18, z1=3.78)
        c.tronco("capa", (.05, 1), d=.055, a0=106, a1=434, n=18, z0=3.76, u=(.04, .96))
        for l in (-1, 1):                                   # capuz caído nas costas
            c.tira("capa", [(3.78, 90 - l * 16), (3.95, 90 - l * 26), (4.12, 90 - l * 44), (4.24, 90 - l * 78), (4.28, 90 - l * 120)], .20, .06, .05, (.4, .7))
        G, T = [], []
        for i, k in enumerate(np.linspace(0, 1, 7)):
            a = np.linspace(math.radians(188), math.radians(352), 13)
            r, y0, z = .44 + .20 * math.sin(k * math.pi * .8), -.05 - .30 * math.sin(k * math.pi * .55), 4.36 - .72 * k + .10 * math.sin(k * math.pi)
            G.append([(r * (1 - .35 * k) * math.cos(t), y0 + r * .72 * math.sin(t), z - .06 * abs(math.sin(t))) for t in a])
            T.append([quad("capa", j / 12, .95 - .45 * k) for j in range(13)])
        p.malha("gente", G, uv=T, inverte=False, dupla=.035)
        c.tira("couro_marrom", [(4.13, 40), (3.95, 62), (3.55, 100), (3.1, 140), (2.75, 172)], .08, .075, .02)       # alça do estojo
        c.tira("couro_marrom", [(4.13, 322), (3.8, 290), (3.3, 240), (2.75, 190)], .08, .075, .02)
        with p.em(mov(-1.06, .12, 2.52)):                   # estojo com o medidor de vento
            bloco(p, "couro_marrom", (0, 0, 0), (.16, .30, .30), 5)
            fio(p, "metal_g", [(0, .10, .28), (0, .10, .70)], .020, 6)
            for k in range(3):
                a = k * 2 * math.pi / 3 + .4
                fio(p, "metal_g", [(0, .10, .70), (.20 * math.cos(a), .10 + .20 * math.sin(a), .70)], .012, 5)
                bola(p, "plast_verm", (.22 * math.cos(a), .10 + .22 * math.sin(a), .70), .062, 8, 5)
            bola(p, "metal_g", (0, .10, .71), .035, 6, 4)
    c.braco("capa", "capa", folga=.03)
    c.perna("meia_escura", saia=("capa", 1.12, .55), sapato="galocha", cano=.98)
    c.cabeca("iris", "pele_a", "c", .80)
    with p.como("Cabeca"):
        c.calota("cab_castanho", linha_curta(5.24, 4.98, 4.50, 4.80), .08, topo=.03)
        for x0, x1, z1, w in ((-.10, -.30, 5.06, .25), (.02, -.10, 5.10, .22), (.14, .12, 5.10, .22), (.24, .33, 5.05, .24), (-.22, -.45, 4.98, .20), (.34, .47, 4.97, .20)):   # franja
            mecha(p, "cab_castanho", [(x0 * .6, .16, 5.53), (x0, .44, 5.47), ((x0 + x1) / 2, rosto_y((x0 + x1) / 2, 5.27) + .085, 5.29), (x1, rosto_y(x1, z1) + .055, z1)], w, .055)
        for l in (-1, 1):                                   # mechas até o ombro
            for k, (a, z1, w) in enumerate(((22, 4.30, .24), (4, 4.16, .27), (-18, 4.08, .28), (-42, 4.05, .30), (-66, 4.06, .32)) + (((-90, 4.02, .34),) if l > 0 else ())):
                t = math.radians(a)
                P = []
                for s in np.linspace(0, 1, 6):
                    z = 5.40 + (z1 - 5.40) * s
                    cx, cy, rx, ry, e = dobra(CABECA, max(z, 4.72))
                    q = .10 + .05 * math.sin(s * 3)
                    x, y = sup(t, rx + q, ry + q, e)
                    if z < 4.45:
                        x, y = x * 1.03, y - .02
                    P.append((l * x, y, z))
                mecha(p, "cab_castanho", P, w, .055)
        with p.em(mov(.40, .34, 5.42), rot(Z, -40), rot(Y, 24)):                                    # presilha de raio
            bloco(p, "dourado", (0, 0, 0), (.12, .03, .035), 4, q=.01)
    return c


@pessoa("genival", 1.05)
def genival(p):
    """Genival, 58, caminhoneiro: xadrez aberto na barriga, jeans, boné de rede, bigode e toalha no ombro."""
    c = Corpo(p, "pele_a", gordo=1.0, ombro=1.06, quadril=1.02)
    with p.como("Quadril"):
        c.bacia("jeans", (.75, 1), "couro_marrom", "dourado")
        bola(p, "dourado", (0, c.TR[0][2] + c.TR[0][4] + .055, 2.565), (.15, .035, .09), 12, 5)
    with p.como("Tronco"):
        c.tronco("xadrez_azul", (0, 1), n=18)
        for l in (-1, 1):
            c.tira("xadrez_azul", [(3.98, 90 - l * 8), (4.12, 90 - l * 26), (4.21, 90 - l * 70), (4.24, 90 - l * 120), (4.24, 90 - l * 180)], .16, .03, .04, (.5, .8))
        G, T = [], []                                       # toalha de rosto no ombro esquerdo
        P = [(-.60, *_t(c, 3.35, -.60)), (-.60, *_t(c, 3.70, -.60)), (-.61, *_t(c, 3.98, -.61)), (-.60, .05, 4.24), (-.60, -.22, 4.20), (-.60, -.42, 3.95), (-.58, -.50, 3.6), (-.57, -.51, 3.25)]
        for i, q in enumerate(P):
            G.append([(q[0] + (j - 3) * .068, q[1] + .055 * (1 if q[1] > .1 else -1 if q[1] < -.1 else 0) + .014 * math.sin(j * 1.7 + i), q[2] + (.05 if abs(q[1]) <= .1 else .0) + (.02 if i in (3, 4) else 0) - .03 * abs(j - 3) * (i in (3, 4))) for j in range(7)])
            T.append([quad("branco_g", j / 6, i / 7) for j in range(7)])
        p.malha("gente", G, uv=T, inverte=False, dupla=.04)
        bloco(p, "papel_g", (.40, *(lambda a: (a[1] + .02, 3.50))(c.na_roupa(3.5, 62, .02))), (.085, .02, .11), 6, q=.01)     # caderneta no bolso
        fio(p, "plast_verm", [(.50, c.na_roupa(3.5, 58, .03)[1] + .01, 3.42), (.50, c.na_roupa(3.5, 58, .03)[1] + .01, 3.68)], .018, 5)
    c.braco("xadrez_azul", None, dobrada=True)
    c.perna("jeans", sapato="bota")
    c.cabeca("genival", "pele_a", "a", 1.25)
    with p.como("Cabeca"):
        c.calota("cab_castanho", linha_curta(5.13, 5.0, 4.52, 4.66), .050, alto=5.20)
        bigode(p, "cab_castanho", .29, .135, .14, .07, 4.72)
        bone(p, "sarja", "vermelho_g", False, 5.13, .065, "branco_g")
    return c


def _t(c, z, x):
    """y e z da frente do tronco na altura z e na distância x do meio"""
    cx, cy, rx, ry, e = dobra(c.TR, z)
    return cy + ry * max(0, 1 - abs(x / rx) ** e) ** (1 / e), z


# ------------------------------------------------------------------------------------------ Caramelo
@peca("gente_caramelo")
def caramelo(p):
    """Caramelo: vira-lata de orelha caída, focinho claro, lenço vermelho e rabo enrolado. De pé, focinho para +y."""
    def tora(tile, S, n=14, v=(0, 1), claro=None):
        """corpo ao longo de y: S = [(y, z, rx, rz)]"""
        G, T = [], []
        S = [(S[0][0], S[0][1], .001, .001)] + S[1:-1] + [(S[-1][0], S[-1][1], .001, .001)]      # pontas fechadas
        for i, (y, z, rx, rz) in enumerate(S):
            G.append([(rx * math.cos(a), y, z + rz * math.sin(a)) for a in np.linspace(-math.pi / 2, 1.5 * math.pi, n + 1)])
            T.append([quad(tile, .5 + .5 * math.cos(a) * .98, v[0] + (v[1] - v[0]) * i / (len(S) - 1)) for a in np.linspace(-math.pi / 2, 1.5 * math.pi, n + 1)])
        p.malha("gente", G, uv=T, inverte=False)
    with p.como("Tronco"):
        tora("pelo", [(-1.13, 1.62, .03, .03), (-1.10, 1.62, .22, .24), (-.98, 1.60, .36, .39), (-.70, 1.58, .41, .43), (-.30, 1.55, .385, .40), (.10, 1.52, .42, .46), (.45, 1.55, .435, .50), (.72, 1.64, .36, .46), (.86, 1.74, .22, .30), (.90, 1.76, .03, .04)])
        tora("pelo_claro", [(.10, 1.36, .02, .02), (.16, 1.34, .24, .30), (.45, 1.36, .30, .34), (.74, 1.52, .26, .40), (.89, 1.70, .13, .22), (.93, 1.74, .02, .03)], 12)      # peito claro
        fio(p, "pelo", [(0, .55, 1.82), (0, .80, 2.08), (0, .98, 2.32)], .3, 12, [.36, .30, .27])                                                                                   # pescoço
        with p.em(mov(0, .84, 2.10), rot(X, -42)):          # lenço no pescoço
            casca(p, "vermelho_g", [(-.10, 0, 0, .29, .30, 2), (-.09, 0, 0, .335, .345, 2), (.07, 0, 0, .325, .335, 2), (.09, 0, 0, .28, .29, 2)], 14)
        G = [[(x * (1 - k) * .30, 1.02 + .10 * k + .04 * (1 - abs(x)) * (1 - k), 2.02 - .50 * k) for x in np.linspace(-1, 1, 5)] for k in np.linspace(0, .97, 5)]
        p.malha("gente", G, uv=[[quad("vermelho_g", j / 4, 1 - i / 4) for j in range(5)] for i in range(5)], inverte=False, dupla=.03)
        disco(p, "dourado", (0, 1.10, 1.98), .06, esp=.014, seg=10)
    with p.como("Cabeca"):
        with p.em(mov(0, 1.10, 2.52)):
            tora("pelo", [(-.36, .02, .03, .03), (-.33, .02, .22, .22), (-.20, .03, .33, .32), (.02, .03, .365, .345), (.20, .0, .33, .31), (.33, -.05, .24, .24), (.38, -.07, .16, .17)], 14)
            tora("pelo_claro", [(.26, -.10, .20, .18), (.40, -.115, .175, .15), (.60, -.13, .15, .125), (.72, -.135, .12, .105), (.77, -.14, .02, .02)], 12)
            bola(p, "couro_preto", (0, .765, -.075), (.062, .045, .048), 8, 5)
            fio(p, "couro_preto", [(0, .79, -.12), (0, .775, -.185), (.055, .735, -.215), (.11, .64, -.205)], .010, 4)
            fio(p, "couro_preto", [(0, .775, -.185), (-.055, .735, -.215), (-.11, .64, -.205)], .010, 4)
            for l in (-1, 1):
                bola(p, "pelo_claro", (l * .155, .285, .15), (.075, .045, .035), 8, 4)                                                                                                 # sobrancelha clara
                bola(p, "branco_g", (l * .150, .300, .058), (.082, .050, .082), 10, 6)
                bola(p, "lente", (l * .148, .328, .054), (.060, .034, .064), 10, 6)
                bola(p, "branco_g", (l * .148 + .018, .358, .078), (.016, .010, .018), 6, 4)
            # orelhas: uma caída, a outra meio em pé
            for l, pts, w in ((-1, [(-.20, -.06, .30), (-.36, -.05, .37), (-.47, .02, .24), (-.49, .07, .02)], .30), (1, [(.20, -.06, .30), (.31, -.07, .47), (.40, .02, .56), (.47, .12, .47)], .28)):
                mecha(p, "pelo", pts, w, .045, (0, -.05, .05), perfil=lambda s: .75 + .35 * math.sin(s * 2.6) if s < .75 else max(.10, 1.05 - (s - .75) * 3.6))
    with p.como("Boca"):                                    # língua de fora (aparece quando late ou está contente)
        with p.em(mov(0, 1.10, 2.52)):
            mecha(p, "vermelho_g", [(0, .56, -.22), (0, .68, -.26), (0, .75, -.36)], .13, .022, (0, .5, .2), perfil=lambda s: 1 if s < .7 else max(.3, 1 - (s - .7) * 2.0))
    PES = {"Perna1": (-.26, .52), "Perna2": (.26, .52), "Perna3": (-.27, -.76), "Perna4": (.27, -.76)}
    for n, (x, y) in PES.items():
        with p.como(n):
            k = 1 if x > 0 else -1
            if y > 0:
                A = [(.10, 0, .01, .085, .095, 2), (.40, 0, .0, .092, .102, 2), (.62, 0, .0, .108, .118, 2), (.90, 0, -.02, .118, .150, 2.1), (1.18, k * .01, -.02, .140, .215, 2.2), (1.42, k * .02, .0, .160, .270, 2.2)]
            else:                                           # coxa cheia, jarrete para trás
                A = [(.10, 0, -.09, .085, .095, 2), (.34, 0, -.15, .085, .098, 2), (.52, 0, -.185, .092, .112, 2), (.70, 0, -.12, .112, .150, 2.1), (.94, k * .01, -.02, .145, .235, 2.2), (1.22, k * .02, .03, .175, .325, 2.2), (1.46, k * .02, .03, .180, .345, 2.2)]
            A = [(z, x + a, y + b, rx, ry, e) for z, a, b, rx, ry, e in A]
            casca(p, "pelo", A + fecho(*A[-1], .24), 11)
            pe = y + (.05 if y > 0 else -.04)
            bola(p, "pelo_claro", (x, pe, .085), (.112, .160, .088), 9, 5)
            for q in (-.045, .045):
                fio(p, "couro_marrom", [(x + q, pe + .150, .055), (x + q, pe + .148, .11)], .008, 4)
        p.ponto(n, x, y, 1.45)
    with p.como("Rabo"):
        P = [(0, -1.06 - .34 * math.sin(t), 1.72 + .42 * (1 - math.cos(t))) for t in np.linspace(0, 3.6, 10)]
        fio(p, "pelo", P, .1, 8, [.10, .105, .115, .12, .125, .125, .12, .10, .075, .035])
        bola(p, "pelo_claro", P[-1], (.05, .06, .06), 6, 4)
    p.ponto("Rabo", 0, -1.06, 1.72)
    p.ponto("Pescoco", 0, .80, 2.12)
    p.ponto("Focinho", 0, 1.88, 2.38)
