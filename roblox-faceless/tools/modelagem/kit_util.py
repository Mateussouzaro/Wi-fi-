"""kit_util.py — marcenaria, ferragens, tecido e o emblema do hotel, reutilizados pelas peças. Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_paredes import ALMOFADA, quarto_curva

RASA = [(0, 0), (.04, -.035), (.07, -.045), (.10, -.045), (.22, -.01), (.24, 0)]  # almofada de móvel


def arco2(cx, cy, r, a0, a1, n):
    return [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in np.linspace(a0, a1, n + 1)]


def volta(p, mat, pts, z, sec, fechado=False, tampas=False):
    """Moldura horizontal pela planta pts [(x, y)], andando no sentido horário visto de cima. sec = [(altura, para fora)] de baixo para cima."""
    p.perfil(mat, [(x, y, z) for x, y in pts], [(o, h) for h, o in sec[::-1]], Z, fechado, tampas)


def prisma(p, mat, pts, z0, z1, cima=True, baixo=False, lado=True, veio=None, fechado=True):
    """Contorno convexo pts (horário visto de cima) extrudado de z0 a z1."""
    if lado:
        volta(p, mat, pts, 0, [(z0, 0), (z1, 0)], fechado)
    if cima:
        p.poly(mat, [(x, y, z1) for x, y in pts[::-1]], veio=veio, desl=p.acaso())
    if baixo:
        p.poly(mat, [(x, y, z0) for x, y in pts], veio=veio, desl=p.acaso())


def ret(x0, x1, y0, y1):
    """Retângulo em sentido horário visto de cima, começando no fundo à esquerda de −x."""
    return [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]


def oco(p, mat, x0, x1, y0, y1, z0, z1, aberto="y+", veio=None):
    """Faces de DENTRO de uma caixa (cavidade), sem a face aberta."""
    F = {"x-": [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], "x+": [(x1, y1, z0), (x1, y0, z0), (x1, y0, z1), (x1, y1, z1)],
         "y-": [(x1, y0, z0), (x0, y0, z0), (x0, y0, z1), (x1, y0, z1)], "y+": [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)],
         "z-": [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], "z+": [(x0, y1, z1), (x1, y1, z1), (x1, y0, z1), (x0, y0, z1)]}
    dentro = {"x-": X, "x+": -X, "y-": Y, "y+": -Y, "z-": Z, "z+": -Z}
    for k, P in F.items():
        if k not in aberto.split():
            P = np.array(P, float)
            p.poly(mat, P if normal_pol(P) @ dentro[k] > 0 else P[::-1], veio=veio, desl=p.acaso())


def puxador(p, x, y, z, tipo="gota", metal="latao", larg=.55):
    """Ferragem de gaveta, virada para +y."""
    if tipo == "botao":
        p.torno(metal, [(.10, 0), (.10, .02), (.04, .05), (.04, .10), (.10, .15), (.11, .19), (.07, .24), (0, .25)], (x, y, z), Y, 10)
        return
    p.caixa(metal, x - larg / 2 - .08, x + larg / 2 + .08, y, y + .025, z - .10, z + .13, .02, "y-")
    for s in (-1, 1):
        p.torno(metal, [(.045, 0), (.045, .07), (0, .08)], (x + s * larg / 2, y + .02, z + .05), Y, 6)
    t = np.linspace(0, math.pi, 7)
    p.tubo(metal, [(x + larg / 2 * math.cos(a), y + .07 + .02 * math.sin(a), z + .05 - .17 * math.sin(a) ** .7) for a in t], .028, 5)


def gaveta(p, parte, x0, x1, z0, z1, y, prof, mat="mogno", passos=RASA, pux="gota", metal="latao", npux=1, miolo="madeira_velha", esp=.09, mold=.12):
    """Gaveta fechada com a frente em y (olhando para +y) e a caixa para trás."""
    with p.como(parte):
        f = .03
        a, b, c, d = x0 + f, x1 - f, z0 + f, z1 - f
        p.aneis(mat, a, b, c, d, [(0, -esp), (0, -.02), (.02, 0), (mold, 0)] + [(mold + r, q) for r, q in passos], X, y)
        ca, cb, cc, cd = a + .06, b - .06, c + .05, d - .12
        ya, yb = y - prof, y - esp
        oco(p, miolo, ca + .05, cb - .05, ya + .05, yb, cc + .04, cd, "z+", veio=X)
        for P in ([(ca, yb, cc), (ca, ya, cc), (ca, ya, cd), (ca, yb, cd)], [(cb, ya, cc), (cb, yb, cc), (cb, yb, cd), (cb, ya, cd)]):
            P = np.array(P, float)
            fora = -X if P[0, 0] == ca else X
            p.poly(miolo, P if normal_pol(P) @ fora > 0 else P[::-1], veio=Y)
        for q0, q1, r0, r1 in ((ca, ca + .05, ya, yb), (cb - .05, cb, ya, yb), (ca, cb, ya, ya + .05)):
            p.chao(miolo, q0, q1, r0, r1, cd, veio=Y)
        p.poly(miolo, [(b, y - esp, c), (b, y - esp, d), (a, y - esp, d), (a, y - esp, c)][::-1] if normal_pol(np.array([(b, y - esp, c), (b, y - esp, d), (a, y - esp, d), (a, y - esp, c)], float))[1] > 0 else [(b, y - esp, c), (b, y - esp, d), (a, y - esp, d), (a, y - esp, c)], veio=X)
        for i in range(npux):
            puxador(p, x0 + (x1 - x0) * (i + .5) / npux if npux > 1 else (x0 + x1) / 2, y + (0 if mold + passos[-1][0] > .9 * (d - c) / 2 else passos[-1][1]), (z0 + z1) / 2, pux, metal)


def frente(p, mat, x0, x1, z0, z1, y, vaos, prof, fundo="madeira_velha"):
    """Frente de móvel com vãos de gaveta/porta e a cavidade atrás de cada um."""
    p.placa(mat, x0, x1, z0, z1, y, vaos, veio=X)
    for a, b, c, d in vaos:
        oco(p, fundo, a, b, y - prof, y, c, d, "y+", veio=X)


PE_TORNO = [(.10, 0), (.14, .03), (.15, .10), (.10, .16), (.09, .22), (.16, .34), (.19, .46), (.15, .58), (.11, .66), (.17, .74), (.17, .80)]


def pe(p, mat, x, y, z0, alt, r=1.0, seg=9):
    k = alt / .80
    p.torno(mat, [(a * r, b * k) for a, b in PE_TORNO], (x, y, z0), Z, seg, veio=True)


def tela(p, x0, x1, z0, z1, y, parte="Tela", bojo=0.0, nx=1, nz=1, uv=(0, 0, 1, 1), inclina=0.0):
    """Superfície de imagem com UV 0..1 (u cresce para a direita de quem olha)."""
    G = np.zeros((nx + 1, nz + 1, 3))
    T = np.zeros((nx + 1, nz + 1, 2))
    for i in range(nx + 1):
        for j in range(nz + 1):
            u, v = i / nx, j / nz
            G[i, j] = (x1 + (x0 - x1) * u, y + bojo * (1 - (2 * u - 1) ** 2) * (1 - (2 * v - 1) ** 2) + inclina * v, z0 + (z1 - z0) * v)
            T[i, j] = (uv[0] + (uv[2] - uv[0]) * u, uv[1] + (uv[3] - uv[1]) * v)
    with p.como(parte):
        p.malha("tela", G, T)


# ------------------------------------------------------------------------------------------------ emblema: árvore seca cujo tronco é uma chave
def galhos(r, base, ang, comp, nivel, esp, out):
    x, y = base
    pts, a = [(x, y)], ang
    for i in range(4):
        a += r.uniform(-.16, .16)
        x, y = x + comp / 4 * math.sin(a), y + comp / 4 * math.cos(a)
        pts.append((x, y))
    out.append((pts, esp, nivel))
    if nivel:
        for s in (-1, 1):
            k = r.randint(2, 4)
            galhos(r, pts[k], a + s * r.uniform(.35, .7), comp * r.uniform(.45, .62), nivel - 1, esp * .6, out)


def emblema3d(p, mat, R, y=0.0, niveis=1, seg=5, aro=True):
    """Relevo de raio R no plano xz, saindo de y: anel da chave com a copa dentro, haste e dentes embaixo."""
    import random
    r = random.Random(1997)
    e = .055 * R
    c, k = .34 * R, .60 * R  # centro e raio do anel (a cabeça da chave)
    if aro:
        p.tubo(mat, [(k * math.cos(a), y + e * .6, c + k * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 25)[:-1]], e, seg, False, True)
    B = []
    for a in (-.95, -.5, -.12, .28, .68, 1.05):
        galhos(r, (0, c - k * .62), a, k * r.uniform(.95, 1.25), niveis, e * .72, B)
    for pts, esp, _ in B:
        P = []
        for x, z in pts:
            d = math.hypot(x, z - c)
            f = min(1, .94 * k / d) if d > 0 else 1
            P.append((x * f, y + e * .6, c + (z - c) * f))
        p.tubo(mat, P, esp, 4, False, raios=[esp * (1 - .17 * i) for i in range(len(P))])
    p.tubo(mat, [(0, y + e * .7, -.95 * R), (.012 * R, y + e * .7, -.5 * R), (0, y + e * .7, c - k * .55)], e, seg, raios=[e * 1.1, e, e * 1.5])
    for z in (-.32 * R, -.42 * R):
        p.torno(mat, [(e * 1.1, -.03 * R), (e * 1.9, 0), (e * 1.1, .03 * R)], (0, y + e * .7, z), Z, 8)
    for z, l in ((-.90 * R, .30), (-.74 * R, .22), (-.62 * R, .30)):  # dentes
        p.caixa(mat, -l * R, 0, y, y + e * 1.3, z, z + .085 * R, .015 * R, "y-")
    p.caixa(mat, -.10 * R, 0, y, y + e * 1.2, -.90 * R, -.54 * R, .01, "y-")


def chave3d(p, mat, comp=.62, seg=5):
    """Chave antiga no plano xz, pendurada pela cabeça na origem, apontando para −z."""
    e = comp * .045
    p.tubo(mat, [(comp * .15 * math.cos(a), 0, -comp * .15 + comp * .17 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 9)[:-1]], e, 4, False, True)
    p.tubo(mat, [(0, 0, -comp * .30), (0, 0, -comp)], e, seg)
    p.caixa(mat, 0, comp * .17, -e * .6, e * .6, -comp * .98, -comp * .90, .005)
    p.caixa(mat, 0, comp * .13, -e * .6, e * .6, -comp * .84, -comp * .77, .005)


# ------------------------------------------------------------------------------------------------ tecido
def ruga(semente, amp=.06, escala=1.0):
    """Função de amassado suave e sem repetição visível: ondas em direções diferentes, dobradas umas pelas outras."""
    import random
    r = random.Random(semente)
    w = [(r.uniform(0, math.pi), r.uniform(.9, 2.6) / escala, r.uniform(0, 6.28), r.uniform(.5, 1)) for _ in range(6)]

    def f(x, y):
        d = .35 * math.sin(1.3 * x / escala + w[0][2]) + .30 * math.sin(1.1 * y / escala + w[1][2])
        s = 0
        for a, k, fa, q in w:
            t = (x * math.cos(a) + y * math.sin(a)) * k + fa + 2.2 * d
            s += q * (1 - abs(math.sin(t))) ** 2.2  # vincos: cristas estreitas
        return amp * (s / len(w) * 2 - .45)
    return f


def lencol(p, mat, x0, x1, y0, y1, z, queda, nx=16, ny=18, amp=.06, semente=1, lados=("x-", "x+", "y+"), barra=.18, folga=.05, vies=(0, 0), raio=.16):
    """Colcha sobre um colchão: topo amassado e abas caindo com pregas. queda = altura da aba; vies = desloca o pano (caído de lado)."""
    f, g = ruga(semente, amp), ruga(semente + 7, 1.0, .8)
    qx0, qx1, qy1 = ("x-" in lados) * queda, ("x+" in lados) * queda, ("y+" in lados) * queda
    U = np.r_[np.linspace(-qx0, 0, 5)[:-1] if qx0 else [], np.linspace(0, x1 - x0, nx + 1), (x1 - x0) + np.linspace(0, qx1, 5)[1:] if qx1 else []]
    V = np.r_[np.linspace(0, y1 - y0, ny + 1), (y1 - y0) + np.linspace(0, qy1, 5)[1:] if qy1 else []]
    L, C = x1 - x0, y1 - y0
    G = np.zeros((len(U), len(V), 3))
    for i, u in enumerate(U):
        for j, v in enumerate(V):
            su, sv = u + vies[0], v + vies[1]
            fx = max(0, -su, su - L)
            fy = max(0, sv - C)
            cu, cv = min(max(su, 0), L), min(max(sv, 0), C)
            sx, sy = (-1 if su < 0 else 1), 1
            cai = max(fx, fy) if fx * fy == 0 else math.hypot(fx, fy)
            onda = .09 * math.sin((v * 4.2 if fx > fy else u * 4.2) + 1.7 * math.sin(v * .9 + u)) * min(1, cai / .6)
            boca = min(cai, raio) * .55  # arredonda a borda do colchão
            x = x0 + cu + (sx * (boca + folga + onda + .05 * cai) if fx else 0)
            y = y0 + cv + (sy * (boca + folga + (onda if not fx else 0) + .05 * cai) if fy else 0)
            zz = z + f(u, v) * (1 if not cai else max(0, 1 - cai)) - max(0, cai - raio * .35)
            if cai > queda * .97:
                zz += barra * (g(u * 1.3, v * 1.3))
            G[i, j] = (x, y, zz)
    p.malha(mat, G, np.stack(np.meshgrid(U / STUDS[mat], V / STUDS[mat], indexing="ij"), -1), dupla=.03)


def travesseiro(p, mat, c, lx, ly, h, giro=0, inc=0, semente=3):
    """Travesseiro com cantos puxados e vincos."""
    f = ruga(semente, .05, .6)
    n = 9
    with p.em(mov(*c), rot(Z, giro), rot(X, inc)):
        for s in (1, -1):
            G = np.zeros((n + 1, n, 3))
            for i in range(n + 1):
                for j in range(n):
                    u, v = 2 * i / n - 1, 2 * j / (n - 1) - 1
                    e = (max(0, 1 - abs(u) ** 2.6) * max(0, 1 - abs(v) ** 2.6)) ** .42
                    k = 1 + .10 * (abs(u) * abs(v)) ** 2 - .05 * (1 - min(abs(u), abs(v)))
                    G[i, j] = (u * lx / 2 * k, v * ly / 2 * k, s * (h / 2 * e + (f(u * 1.6, v * 1.6) * e if s > 0 else 0)))
            p.malha(mat, G, None, inverte=s < 0)


# ------------------------------------------------------------------------------------------------ máquinas e encanamento
QUEIMADO = "8C7A70"


def queimado(f):
    """A ferrugem da biblioteca é viva demais para escapamento e chaminé: tinge de marrom escuro."""
    def g(p):
        f(p)
        for k in [k for k in p.g if k[1] == "ferrugem" and k[2] is None]:
            p.g.setdefault((k[0], k[1], QUEIMADO), []).extend(p.g.pop(k))
    return g


def dobra(p, faz, f):
    """Desenha com faz(q) numa peça solta, deforma os pontos com f(P) e cola em p, na transformação atual."""
    q = Peca(p.chave)
    q.parte, q.tom = p.parte, p.tom
    q.r.seed(p.r.random())
    faz(q)
    m = p._m[-1]
    troca = np.linalg.det(m[:3, :3]) < 0
    for k, L in q.g.items():
        for P, uv, _ in L:
            Q = f(np.array(P, float)) @ m[:3, :3].T + m[:3, 3]
            p.g.setdefault(k, []).append((Q[::-1], uv[::-1], None) if troca else (Q, uv, None))


def dois(p, mat, P, e, veio=None, dentro=None):
    """Chapa: a face P e o verso, afastado e para trás da normal."""
    P = np.asarray(P, float)
    n = uni(normal_pol(P)) * e
    p.poly(mat, P, veio=veio)
    p.poly(dentro or mat, (P - n)[::-1], veio=veio)


def vira(p, mat, P, ref, **k):
    """Polígono com a normal para o lado de ref."""
    P = np.asarray(P, float)
    if normal_pol(P) @ np.asarray(ref, float) < 0:
        P = P[::-1]
        if k.get("uv") is not None:
            k["uv"] = k["uv"][::-1]
    p.poly(mat, P, **k)


def flange(p, mat, c, eixo, r, esp=.10, n=6, seg=14, paraf="ferro"):
    w = uni(eixo)
    p.torno(mat, [(0, -esp / 2), (r, -esp / 2), (r, esp / 2), (0, esp / 2)], c, w, seg)
    u = uni(np.cross(w, X) if abs(w[0]) < .9 else np.cross(w, Y))
    v = np.cross(w, u)
    for k in range(n):
        a = 2 * math.pi * (k + .5) / n
        q = np.asarray(c, float) + (u * math.cos(a) + v * math.sin(a)) * r * .80
        for s in (-1, 1):
            p.torno(paraf, [(r * .10, 0), (r * .10, .04), (0, .045)], q + w * s * esp / 2, w * s, 5)


def cano(p, mat, pts, r, seg=9, curva=.3, n=4):
    """Cano com cotovelos arredondados nos pontos do meio."""
    C = [np.asarray(q, float) for q in pts]
    out = [C[0]]
    for a, b, c in zip(C[:-2], C[1:-1], C[2:]):
        k = min(curva, .45 * np.linalg.norm(b - a), .45 * np.linalg.norm(c - b))
        q0, q1 = b + uni(a - b) * k, b + uni(c - b) * k
        for t in np.linspace(0, 1, n + 1):
            out.append(q0 * (1 - t) ** 2 + b * 2 * t * (1 - t) + q1 * t ** 2)
    out.append(C[-1])
    p.tubo(mat, out, r, seg, False)


def trilho_ret(p, mat, x0, x1, y0, y1, z, r, seg=6, c=.10):
    """Cano fechado em retângulo horizontal com cantos chanfrados (canto vivo torce o cano)."""
    P = [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]
    p.tubo(mat, [(x, y, z) for x, y in P], r, seg, fechado=True)


def volante(p, mat, c, eixo, R, raios=4, seg=16):
    """Volante de registro: aro, raios curvos e cubo."""
    w = uni(eixo)
    u = uni(np.cross(w, X) if abs(w[0]) < .9 else np.cross(w, Y))
    v, c = np.cross(w, u), np.asarray(c, float)
    p.tubo(mat, [c + (u * math.cos(a) + v * math.sin(a)) * R for a in np.linspace(0, 2 * math.pi, seg + 1)[:-1]], R * .11, 5, False, True)
    for k in range(raios):
        a = 2 * math.pi * k / raios + .3
        d = u * math.cos(a) + v * math.sin(a)
        p.tubo(mat, [c - w * R * .10, c + d * R * .5 - w * R * .16, c + d * R * .97], R * .07, 4, False)
    p.torno(mat, [(R * .20, -R * .22), (R * .20, R * .02), (R * .12, R * .10), (0, R * .11)], c, w, 8)


def mostrador(p, x, y, z, R, ang=40, seg=14):
    """Relógio de pressão virado para +y; ang = ponteiro (positivo = para a direita de quem olha)."""
    p.torno("cromado", [(R, 0), (R, .10), (R * .90, .13), (R * .86, .09)], (x, y, z), Y, seg)
    p.torno("porcelana", [(R * .87, .085), (0, .085)], (x, y, z), Y, seg)
    with p.em(mov(x, y + .088, z)):
        for k in range(7):
            with p.em(rot(Y, -120 + 40 * k)):
                p.placa("borracha", -R * .035, R * .035, R * .62, R * .82, .002)
        with p.em(rot(Y, -ang)):
            p.placa("ferro", -R * .05, R * .05, -R * .22, R * .70, .006)
        p.torno("ferro", [(R * .10, 0), (R * .10, .014), (0, .016)], (0, 0, 0), Y, 6)


def papelao(p, x0, x1, y0, y1, z0, z1, aberta=False, tom="#AE9880"):
    """Caixa de papelão com fita; aberta mostra as abas e o fundo escuro."""
    r = p.r
    with p.cor(tom):
        p.caixa("papel_velho", x0, x1, y0, y1, z0, z1, .025, "z+" if aberta else "")
        if aberta:
            oco(p, "papel_velho", x0 + .02, x1 - .02, y0 + .02, y1 - .02, z0 + .05, z1, "z+")
            for a, b, eixo, s in (((x0, y0), (x1, y0), "y", -1), ((x1, y1), (x0, y1), "y", 1), ((x0, y1), (x0, y0), "x", -1), ((x1, y0), (x1, y1), "x", 1)):
                q = r.uniform(.25, .8)
                c = (y1 - y0 if eixo == "y" else x1 - x0) * .42
                d = vec(0, s, 0) if eixo == "y" else vec(s, 0, 0)
                A, B = vec(*a, z1), vec(*b, z1)
                D = d * c * math.cos(q) + Z * c * math.sin(q) * r.choice((-.5, 1))
                P = np.array([A, B, B + D * .98, A + D])
                p.poly("papel_velho", P)
                p.poly("papel_velho", P[::-1] - Z * .012)
    if not aberta:
        m = (x0 + x1) / 2
        with p.cor("#8C7A5E"):
            p.chao("plastico_bege", m - .10, m + .10, y0 - .004, y1 + .004, z1 + .006)
            p.placa("plastico_bege", m - .10, m + .10, z1 - (z1 - z0) * .3, z1 + .006, y1 + .006)


def caixote(p, x0, x1, y0, y1, z0, z1, ripas=4, tampa=True):
    """Caixote de ripas com cantoneiras de sarrafo."""
    m = "madeira_velha"
    e, r = .09, p.r
    p.caixa("borracha", x0 + e, x1 - e, y0 + e, y1 - e, z0 + .02, z1 - e, .01)
    alt = (z1 - z0) / ripas
    for i in range(ripas):
        a, b = z0 + alt * i + .02, z0 + alt * (i + 1) - .05 - r.uniform(0, .03)
        p.caixa(m, x0, x1, y1 - e, y1, a, b, .012, "y-", veio=X)
        p.caixa(m, x0, x1, y0, y0 + e, a, b, .012, "y+", veio=X)
        p.caixa(m, x0, x0 + e, y0 + e, y1 - e, a, b, .012, "x+ y- y+", veio=Y)
        p.caixa(m, x1 - e, x1, y0 + e, y1 - e, a, b, .012, "x- y- y+", veio=Y)
    for x in (x0 + .16, x1 - .16):
        for y, f in ((y1 + .05, "y-"), (y0 - .05, "y+")):
            p.caixa(m, x - .14, x + .14, y - .05, y + .05, z0, z1, .015, f, veio=Z)
    if tampa:
        n = max(2, round((y1 - y0) / .55))
        w = (y1 - y0) / n
        for i in range(n):
            p.caixa(m, x0, x1, y0 + w * i + .02, y0 + w * (i + 1) - .03, z1 - e, z1, .012, "z-", veio=X)
