"""kit_saguao.py — recepção e elevadores. Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_paredes import ALMOFADA, CAPA, RODAPE, pontos_arco, quarto_curva
from kit_util import *


@peca("balcao_recepcao")
def balcao_recepcao(p):
    """Balcão com cantos redondos, lambri almofadado, tampo de mármore e, por dentro, mesa baixa com gavetas."""
    xe, ye, r = 9.62, 1.28, 1.15
    esq, dir_ = arco2(-xe + r, ye - r, r, 180, 90, 6), arco2(xe - r, ye - r, r, 90, 0, 6)
    pl = [(-xe, -1.55)] + esq + dir_ + [(xe, -1.55)]
    volta(p, "mogno", pl, 0, [(0, .16), (.50, .16), (.54, .13)] + quarto_curva(.54, .13, .70, .04, 3, "b") + [(.74, .03), (.78, 0)], False, True)
    for a, b in ((pl[0], esq), (pl[-1], dir_[::-1])):  # laterais curvas com caneluras
        q = [a] + b if a[0] < 0 else (b[::-1] + [a])
        volta(p, "mogno", q, 0, [(.78, 0), (3.62, 0)])
        for x, y in b[::1]:
            n = uni(vec(x - math.copysign(xe - r, x), y - (ye - r), 0))
            with p.em(mov(x, y, 0), rot(Z, math.degrees(math.atan2(-n[0], n[1])))):
                p.torno("mogno", [(.075, .95), (.075, 3.42)], (0, 0, 0), Z, 6, 0, 180, True)
                for z in (.95, 3.42):
                    p.torno("mogno", [(0, z - .05), (.075, z)] if z < 1 else [(.075, z), (0, z + .05)], (0, 0, 0), Z, 6, 0, 180)
    p.quadro("mogno", list(np.linspace(-xe + r, xe - r, 8)), [.78, 3.62], ye, .40, .32, ALMOFADA, (.9, .9, .9, .9))
    volta(p, "mogno", pl, 3.50, [(0, 0), (.03, .05), (.08, .07)] + quarto_curva(.08, .07, .34, .27, 4, "a") + [(.38, .29), (.44, .29)], False, True)
    # tampo alto do hóspede
    fora = [(-xe - .34, -1.55)] + arco2(-xe + r, ye - r, r + .34, 180, 90, 6) + arco2(xe - r, ye - r, r + .34, 90, 0, 6) + [(xe + .34, -1.55)]
    volta(p, "marmore", fora, 0, [(3.94, -.05), (3.96, 0), (4.05, .03), (4.14, 0), (4.18, -.05)], False, True)
    p.poly("marmore", [(x, y, 3.94) for x, y in [(-9.9, .30)] + fora[1:-1] + [(9.9, .30)]])
    dentro = [(-xe - .29, -1.55)] + arco2(-xe + r, ye - r, r + .29, 180, 90, 6) + arco2(xe - r, ye - r, r + .29, 90, 0, 6) + [(xe + .29, -1.55)]
    # tampo em U: frente e duas laterais
    f = [q for q in dentro if q[1] >= .30]
    p.poly("marmore", [(x, y, 4.18) for x, y in ([(-9.90, .30)] + f + [(9.90, .30)])[::-1]])
    for s in (-1, 1):
        a, b = sorted((s * 8.9, s * 9.915))
        p.chao("marmore", a, b, -1.55, .30, 4.18)
        p.caixa("marmore", a, b, -1.60, -1.55, 3.94, 4.18, .02, "y+")
        for T in (((0, 0), (.16, 0), (0, .78)), ((0, 3.50), (.29, 3.94), (0, 3.94))):  # topo do rodapé e da cornija, visto de quem atende
            T = [(s * (xe + o), -1.55, h) for o, h in T]
            p.poly("mogno", T if s > 0 else T[::-1], veio=Z)
        P = [(s * 8.9, -1.55, 3.0), (s * 8.9, .30, 3.0), (s * 8.9, .30, 4.18), (s * 8.9, -1.55, 4.18)]
        p.poly("mogno", P if s < 0 else P[::-1], veio=Y)
        P = [(s * 8.9, -1.55, 0), (s * 8.9, -1.30, 0), (s * 8.9, -1.30, 3.0), (s * 8.9, -1.55, 3.0)]
        p.poly("mogno", P if s < 0 else P[::-1], veio=Z)
        with p.em(rot(Z, 180)):
            a2, b2 = sorted((-s * 8.9, -s * 9.62))
            p.placa("mogno", a2, b2, 0, 3.94, 1.55, veio=Z)
    # lado do funcionário (−y): tampo baixo e gavetas
    p.chao("mogno", -8.9, 8.9, -1.55, .30, 3.0, veio=X)
    with p.em(rot(Z, 180)):
        p.placa("mogno", -8.9, 8.9, 3.0, 4.18, -.30, [(-8.6 + i * 2.2, -6.6 + i * 2.2, 3.12, 4.0) for i in range(8)], veio=X)
        for i in range(8):  # escaninhos sob o tampo
            x = -8.6 + i * 2.2
            oco(p, "madeira_velha", x, x + 2.0, -1.0, -.30, 3.12, 4.0, veio=X)
            if i in (1, 3, 6):
                for k in range(3):
                    with p.em(mov(x + .9, -.7, 3.14 + .05 * k), rot(Z, p.r.uniform(-14, 14))):
                        p.caixa("papel_velho", -.55, .55, -.34, .38, 0, .045, .005)
        y, vaos = 1.42, []
        for cx in (-7.6, -5.0, 5.0, 7.6):
            vaos += [(cx - 1.15, cx + 1.15, 2.16, 2.84), (cx - 1.15, cx + 1.15, 1.22, 2.04), (cx - 1.15, cx + 1.15, .25, 1.10)]
        frente(p, "mogno", -8.9, -3.7, 0, 2.94, y, [v for v in vaos if v[0] < 0], 1.3)
        frente(p, "mogno", 3.7, 8.9, 0, 2.94, y, [v for v in vaos if v[0] > 0], 1.3)
        p.caixa("mogno", -8.95, 8.95, y - .05, 1.62, 2.86, 3.02, .03, "y-", veio=X)
        for v in vaos:
            gaveta(p, "Gaveta" if v[0] == -6.15 and v[2] == 2.16 else "Fixo", *v, y, 1.15)
        for s in (-1, 1):  # vão das pernas
            P = [(s * 3.7, -.9, 0), (s * 3.7, y, 0), (s * 3.7, y, 2.94), (s * 3.7, -.9, 2.94)]
            p.poly("mogno", P if s < 0 else P[::-1], veio=Z)
        p.placa("madeira_velha", -3.7, 3.7, 0, 2.94, -.9, veio=X)
    with p.em(mov(0, ye - .01, 2.2)):  # medalhão
        p.torno("mogno", [(1.18, 0), (1.18, .06), (1.10, .12), (1.0, .10), (0, .10)], (0, 0, 0), Y, 28)
        p.torno("latao", [(1.02, .10), (1.02, .14), (.96, .16), (.92, .12)], (0, 0, 0), Y, 28)
        with p.em(mov(0, 0, .0)):
            emblema3d(p, "latao", .86, .11)


@peca("painel_chaves")
def painel_chaves(p):
    """Escaninhos numerados: 6 x 4, com gancho, chave e correspondência velha."""
    r, nx, nz, x0, z0, dx, dz = p.r, 6, 4, -3.6, -2.55, 1.2, 1.15
    p.placa("madeira_velha", -3.7, 3.7, -2.6, 2.2, .06, veio=X)
    for i in range(nx + 1):
        x = x0 + i * dx
        e = .10 if i in (0, nx) else .05
        p.caixa("mogno", x - e, x + e, 0, .58, z0 - .05, 2.1, .02, "y- z- z+", veio=Z)
    for j in range(nz + 1):
        z = z0 + j * dz
        p.caixa("mogno", -3.62, 3.62, 0, .56, z - .05, z + .05, .02, "y- x- x+", veio=X)
    p.caixa("mogno", -3.95, 3.95, 0, .66, -3.0, -2.55, .05, "y-", veio=X)
    corn = [(0, 0), (.0, .06), (.05, .10), (.12, .10)] + quarto_curva(.12, .10, .46, .30, 4, "a") + [(.52, .32), (.62, .32), (.66, .26)]
    volta(p, "mogno", [(-3.70, 0), (-3.70, .48), (3.70, .48), (3.70, 0)], 2.05, corn)
    p.placa("mogno", -3.70, 3.70, 2.05, 2.2, .48, veio=X)
    p.chao("mogno", -3.95, 3.95, 0, .74, 2.71, veio=X)
    for j in range(nz):
        for i in range(nx):
            cx, cz = x0 + (i + .5) * dx, z0 + j * dz
            p.caixa("latao", cx - .20, cx + .20, .56, .585, cz - .038, cz + .038, .008, "y-")  # chapa do número (lisa)
            t = r.random()
            topo = cz + dz - .16
            p.tubo("latao", [(cx, .06, topo), (cx, .22, topo - .02), (cx, .27, topo + .06)], .018, 4)
            if t < .55:
                with p.em(mov(cx, .23, topo + .01), rot(Z, r.uniform(-60, 60)), rot(X, r.uniform(-6, 6))):
                    chave3d(p, "latao", .52)
                    with p.em(mov(0, .05, -.30), rot(Y, r.uniform(-10, 10)), esc(1, 1, 1.45)):
                        p.torno("latao", [(.13, 0), (.13, .03), (0, .035)], (0, 0, -.10), Y, 9)
            elif t < .82:
                for k in range(r.randint(1, 3)):
                    with p.em(mov(cx + r.uniform(-.15, .15), .12 + .09 * k, cz + .06), rot(X, r.uniform(-16, -5)), rot(Y, r.uniform(-9, 9))):
                        p.caixa("papel_velho", -.38, .38, 0, .02, 0, r.uniform(.5, .72), .004)


@peca("sino_recepcao")
def sino_recepcao(p):
    p.torno("mogno", [(.40, 0), (.40, .05), (.35, .10), (.30, .11), (0, .11)], (0, 0, 0), Z, 20)
    p.torno("latao", [(.31, .15), (.33, .17), (.32, .22), (.27, .33), (.18, .42), (.07, .455), (.05, .47), (.05, .52), (.075, .54), (.06, .575), (0, .59)], (0, 0, 0), Z, 20)
    p.torno("latao", [(.05, .11), (.05, .2)], (0, 0, 0), Z, 6)


@peca("placa_latao")
def placa_latao(p):
    p.aneis("latao", -3, 3, -.7, .7, [(0, 0), (0, .10), (.05, .16), (.12, .17), (.16, .12), (.20, .11), (.24, .13), (.28, .10)], X)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.rebite("latao", (sx * 2.62, .10, sz * .32), .06)


@peca("elevador_moldura")
def elevador_moldura(p):
    """Portal art déco de mármore e latão, com mostrador de andares em meia-lua na frente."""
    for lado in (0, 1):
        with p.em(rot(Z, 180 * lado)):
            for s in (-1, 1):
                for x0, x1, y1, z1 in ((3.0, 3.45, .54, 9.02), (3.45, 3.95, .64, 9.36), (3.95, 4.80, .74, 10.0)):  # três ressaltos
                    a, b = sorted((s * x0, s * x1))
                    p.caixa("marmore", a, b, .0, y1, .9, z1, .035, "y- z-")
                p.caixa("marmore", *sorted((s * 3.90, s * 4.90)), .5, .80, 10.0, 10.22, .04, "y-")
                a, b = sorted((s * 2.96, s * 5.0))  # um fio para dentro do latão do batente
                p.caixa("marmore", a, b, 0, .80, 0, 1.02, .06, "y- z-")
                for x in (3.45, 3.95):
                    p.torno("latao", [(.045, .9), (.045, 9.02 if x < 3.5 else 9.36)], (s * x, .56 if x < 3.5 else .66, 0), Z, 6)
            p.caixa("marmore", -5.0, 5.0, 0, .56, 9.0, 12.0, .04, "y- z+")
            p.caixa("marmore", -4.8, 4.8, .5, .64, 9.34, 12.0, .035, "y- z+")
            for s in (-1, 1):  # raios do coroamento
                for k in range(4):
                    x = 1.95 + .42 * k
                    p.caixa("latao", *sorted((s * (x - .05), s * (x + .05))), .6, .69, 9.55, 11.7 - .38 * k, .02, "y- z-", veio=Z)
            p.perfil("latao", [(3.0, .56, 0), (3.0, .56, 9.0), (-3.0, .56, 9.0), (-3.0, .56, 0)], [(-.02, -.55), (-.02, .03), (.03, .06), (.10, .06), (.14, 0)], Y)
            p.caixa("latao", -4.8, 4.8, .64, .72, 9.30, 9.40, .02, "y-")
    # mostrador: meia-lua com marcas
    c = 10.3
    with p.em(mov(0, .64, c)):
        R = 1.52
        meia = [(R * math.cos(a), R * math.sin(a)) for a in np.linspace(0, math.pi, 19)]
        p.perfil("latao", [(R, 0, -.34)] + [(x, 0, z) for x, z in meia] + [(-R, 0, -.34)],
                 [(-.10, 0), (-.10, .10), (-.04, .15), (.05, .15), (.12, .10), (.14, 0)], Y)
        p.caixa("latao", -R - .12, R + .12, 0, .13, -.46, -.32, .03, "y-", veio=X)
        for i in range(18):
            a, b = meia[i], meia[i + 1]
            p.poly("papel_velho", [(0, .035, -.0), (b[0], .035, b[1]), (a[0], .035, a[1])], Y)
        p.placa("papel_velho", -R, R, -.33, 0, .035)
        for i in range(9):
            a = math.radians(18 + 18 * i)
            with p.em(rot(Y, 90 - math.degrees(a))):
                g = i % 2 == 0
                p.caixa("ferro", -.028 if g else -.014, .028 if g else .014, .03, .05, 1.02 if g else 1.14, 1.32, .004, "y-")
        with p.como("Ponteiro"):
            p.torno("latao", [(.15, .05), (.15, .12), (.09, .18), (0, .19)], (0, 0, 0), Y, 12)
            for P in ([(.075, .10, -.22), (-.075, .10, -.22), (-.05, .10, .75), (.05, .10, .75)], [(.12, .10, .72), (-.12, .10, .72), (0, .10, 1.06)]):
                n = len(P)
                p.poly("latao", P)
                p.poly("latao", [(x, .07, z) for x, _, z in P[::-1]])
                for i in range(n):
                    a, b = P[i], P[(i + 1) % n]
                    p.poly("latao", [(b[0], .07, b[2]), (b[0], .10, b[2]), (a[0], .10, a[2]), (a[0], .07, a[2])][::-1])
    # botoeira
    with p.em(mov(-3.70, .655, 4.4)):
        p.caixa("latao", -.17, .17, 0, .05, -.42, .42, .02, "y-")
        for z in (-.18, .18):
            p.torno("latao", [(.12, .05), (.12, .08), (.09, .09)], (0, 0, z), Y, 12)
            p.torno("porcelana", [(.085, .07), (.08, .11), (0, .125)], (0, 0, z), Y, 10)


def grade_sanfonada(p, larg, alt, n=9, torta=False):
    """Pantográfica fechada: montantes finos e X em três faixas."""
    r = p.r
    xs = np.linspace(larg / 2 - .06, -larg / 2 + .06, n)
    for i, x in enumerate(xs):
        g = i in (0, n - 1)
        p.caixa("latao" if g else "ferro", x - (.09 if g else .035), x + (.09 if g else .035), -.07 if g else -.035, .07 if g else .035, .06, alt - .04, .012, "z- z+")
    passo = xs[0] - xs[1]
    for z in (1.0, 3.6, 6.2):
        for i in range(n - 1):
            for s in (-1, 1):
                a, b = vec(xs[i], .045 * s, z + (0 if s > 0 else 2.0)), vec(xs[i + 1], .045 * s, z + (2.0 if s > 0 else 0))
                d = uni(b - a)
                w = np.cross(d, Y) * .034
                for y in ((.012, 1), (-.012, -1)):
                    P = np.array([a - w, b - w, b + w, a + w]) + Y * y[0]
                    p.poly("ferro", P if normal_pol(P)[1] * y[1] > 0 else P[::-1])
        for i in range(n):
            for q in (0, 1, 2):
                if (i + q) % 2 == 0 or q != 1:
                    p.torno("latao", [(.045, .05), (.03, .075), (0, .08)], (xs[i], 0, z + q), Y, 5)
    p.tubo("latao", [(-larg / 2 + .16, .07, 3.6), (-larg / 2 + .16, .24, 3.7), (-larg / 2 + .16, .24, 4.6), (-larg / 2 + .16, .07, 4.7)], .04, 6)


@peca("elevador_cabine", "elevador_cabine_b")
def elevador_cabine(p):
    """Cabine de 1920: lambri baixo, gradil de ferro em cima, teto com cúpula leitosa, grades sanfonadas na frente e atrás."""
    dano, r = p.chave.endswith("_b"), p.r
    p.chao("ladrilho_saguao", -3.9, 3.9, -3.9, 3.9, 0)
    for s in (-1, 1):
        p.caixa("latao", -3.95, 3.95, *sorted((s * 3.78, s * 3.98)), -.25, .02, .015, "z-", veio=X)
        P = [(-3.95, s * 3.98, -.3), (3.95, s * 3.98, -.3), (3.95, s * 3.98, 0), (-3.95, s * 3.98, 0)]
        p.poly("ferro", P if s < 0 else P[::-1])
    for s in (-1, 1):  # paredes laterais, dos dois lados
        for d in (0, 1):
            with p.em(mov(s * 3.86, 0, 0), rot(Z, (90 if s > 0 else -90) + 180 * d)):
                y = .10
                p.quadro("mogno", [-3.9, -1.3, 1.3, 3.9], [0, 3.5], y, .34, .34, ALMOFADA, (1, 1, 1.4, 1))
                if d == 0:
                    p.perfil("mogno", [(3.9, y, 3.44), (-3.9, y, 3.44)], [(0, 0), (.02, .06), (.08, .10), (.16, .10), (.20, .04), (.20, -.10)], Y)
                    p.perfil("mogno", [(3.9, y, 0), (-3.9, y, 0)], [(0, .07), (.30, .07), (.36, 0)], Y)
                else:
                    p.perfil("mogno", [(3.9, y, 3.44), (-3.9, y, 3.44)], [(0, 0), (.20, 0), (.20, -.10)], Y)
        x = s * 3.86
        falta = {3, 4, 9} if dano and s > 0 else set()
        for i in range(13):  # gradil
            if i in falta:
                continue
            y = -3.6 + i * .6
            torto = (r.uniform(-.4, .4) if dano and s > 0 and i in (2, 5, 8, 10) else 0)
            p.tubo("ferro", [(x, y, 3.6), (x + torto * .5, y + torto, 6.2), (x, y, 9.0)] if torto else [(x, y, 3.6), (x, y, 9.0)], .045, 5, False)
            if not torto:
                p.torno("latao", [(.05, -.12), (.10, 0), (.05, .12)], (x, y, 6.3), Z, 6)
        for z in (3.7, 7.9, 8.9):
            p.caixa("ferro", x - .06, x + .06, -3.9, 3.9, z - .06, z + .06, .015, "y- y+")
        for i in range(12):  # friso de argolas
            y = -3.3 + i * .6
            p.tubo("latao", [(x, y + .26 * math.cos(a), 8.4 + .40 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 9)[:-1]], .028, 4, False, True)
        for sy in (-1, 1):  # cantoneiras
            a, b = sorted((s * 3.55, s * 4.0))
            c, d = sorted((sy * 3.55, sy * 4.0))
            p.caixa("mogno", a, b, c, d, 0, 9.3, .05, "z- z+", veio=Z)
        p.tubo("latao", [(s * 3.72, -2.9, 3.9), (s * 3.45, -2.8, 4.0), (s * 3.45, 2.8, 4.0), (s * 3.72, 2.9, 3.9)], .065, 8)
    # verga e teto com moldura e cúpula
    for s in (0, 1):
        with p.em(rot(Z, 180 * s)):
            p.caixa("mogno", -3.6, 3.6, 3.62, 3.98, 9.0, 9.5, .04, "x- x+", veio=X)
    volta(p, "mogno", [(-4, -4), (-4, 4), (4, 4), (4, -4)], 9.3, [(0, 0), (.0, -.02), (1.1, -.02)], True)
    dentro = [(3.5, -3.5), (3.5, 3.5), (-3.5, 3.5), (-3.5, -3.5)]  # anti-horário: moldura olha para dentro
    volta(p, "mogno", dentro, 9.2, [(0, -.35), (.0, .0), (.10, .05), (.30, .12), (.42, .30), (.46, .38)], True)
    p.chao("mogno", -3.5, 3.5, -3.5, 3.5, 9.66, baixo=True, veio=X)
    p.chao("ferro", -4, 4, -4, 4, 10.4)
    p.tubo("ferro", [(-1.4, 0, 10.4), (-1.1, 0, 10.46), (1.1, 0, 10.46), (1.4, 0, 10.4)], .05, 6)
    with p.em(*([mov(.5, .3, -.75), rot(Y, 14), rot(X, 9)] if dano else [])):
        p.torno("latao", [(1.02, 9.50), (1.16, 9.52), (1.22, 9.58), (1.22, 9.66)], (0, 0, 0), Z, 20)
        p.torno("latao", [(.0, 9.12), (.07, 9.14), (.10, 9.22), (.05, 9.27)], (0, 0, 0), Z, 8)
        with p.como("LuzTeto"):
            p.torno("luz", [(0, 9.24), (.35, 9.26), (.72, 9.36), (1.02, 9.54)], (0, 0, 0), Z, 18)
    if dano:
        p.tubo("borracha", [(.3, 0, 9.66), (.7, .1, 9.2), (.5, .3, 8.95)], .03, 5)
    # painel de comando
    with p.como("Painel"), p.em(mov(-3.74, 2.2, 4.75), rot(Z, -90), *([mov(0, .06, 0), rot(Y, 11), rot(X, -7)] if dano else [])):
        p.caixa("latao", -.58, .58, -.02, .05, -1.05, 1.05, .03, "y-")
        p.aneis("latao", -.50, .50, -.97, .97, [(0, .05), (.02, .075), (.06, .075), (.08, .055)], Z)
        for i, z in enumerate((-.62, -.28, .06, .40)):
            for x in (-.20, .20):
                p.torno("latao", [(.13, .05), (.13, .08), (.10, .095)], (x, 0, z), Y, 12)
                p.torno("porcelana" if i < 3 else "borracha", [(.095, .07), (.085, .12), (0, .135)], (x, 0, z), Y, 10)
        p.caixa("ferro", -.30, .30, .05, .07, .62, .86, .01, "y-")
    for nome, s in (("GradeFrente", 1), ("GradeTras", -1)):
        with p.como(nome), p.em(mov(0, s * 3.80, 0), rot(Z, 0 if s > 0 else 180), *([esc(-1, 1, 1)] if s < 0 else [])):
            grade_sanfonada(p, 7.0, 9.0)
        if dano and s > 0:
            p.deforma(nome, lambda P: P + np.stack([-.5 * np.exp(-((P[:, 2] - 3) / 1.8) ** 2) * (3.5 - P[:, 0]) / 7, -.55 * np.exp(-((P[:, 0] + .8) / 1.6) ** 2 - ((P[:, 2] - 3.2) / 2.0) ** 2), 0 * P[:, 0]], -1))
        p.caixa("ferro", -3.6, 3.6, *sorted((s * 3.70, s * 3.90)), 8.96, 9.10, .02, "x- x+")


@peca("elevador_teclado")
def elevador_teclado(p):
    p.aneis("latao", -.7, .7, -1.1, 1.1, [(0, 0), (0, .12), (.04, .16), (.08, .16), (.10, .14)], Z)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.rebite("latao", (sx * .60, .14, sz * 1.0), .035)
    p.caixa("ferro", -.50, .50, .13, .19, .52, .94, .02, "y-")
    with p.como("LuzVisor"):
        p.placa("luz", -.44, .44, .57, .89, .195)
    for j in range(4):
        for i in range(3):
            x, z = .36 - .36 * i, .26 - .36 * j
            p.torno("latao", [(.155, .14), (.155, .17), (.135, .18)], (x, 0, z), Y, 12)
            p.torno("porcelana", [(.13, .16), (.125, .23), (.10, .25), (0, .25)], (x, 0, z), Y, 12)
