"""kit_portas.py — portas, janela, cortina, colunas, escadas e balaustradas. Dobradiça em x = +2.35; abre para −y (Roblox +Z).
Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_paredes import ALMOFADA, pontos_arco, quarto_curva

CASA = [(0, 0), (0, .11), (.05, .13), (.10, .09), (.17, .055), (.22, .10), (.28, .055), (.34, .10), (.40, .09), (.45, .16), (.53, .17), (.57, .12), (.57, 0)]
LISA = [(0, 0), (0, .08), (.05, .12), (.45, .12), (.52, .16), (.57, .12), (.57, 0)]


def girado(p):
    return p.em(rot(Z, 180))


def fechadura(p, x, z, y, punho="bola", metal="latao", h=.55):
    """Espelho com pontas redondas, maçaneta e buraco da chave."""
    p.caixa(metal, x - .16, x + .16, y, y + .04, z - h, z + h, .03, "y-", veio=Z)
    for s in (-1, 1):
        p.torno(metal, [(.20, 0), (.20, .03), (.17, .045), (0, .045)], (x, y, z + s * h), Y, 12)
    zp = z + .22
    if punho == "bola":
        p.torno(metal, [(.11, .03), (.11, .06), (.055, .09), (.055, .20), (.13, .25), (.18, .33), (.165, .42), (.09, .47), (0, .48)], (x, y, zp), Y, 11)
    elif punho == "louca":
        p.torno(metal, [(.11, .03), (.11, .06), (.05, .09), (.05, .20)], (x, y, zp), Y, 10)
        p.torno("porcelana", [(.05, .20), (.14, .25), (.18, .33), (.15, .42), (0, .47)], (x, y, zp), Y, 14)
    else:  # alavanca, aponta para a dobradiça
        p.torno(metal, [(.10, .03), (.10, .07), (.05, .09), (.05, .24)], (x, y, zp), Y, 10)
        s = 1 if y > 0 else 1
        p.tubo(metal, [(x, y + .24, zp), (x + .10, y + .27, zp), (x + .62, y + .27, zp - .02), (x + .72, y + .23, zp - .03)], .05, 7)
    p.torno("borracha", [(.045, .046), (0, .046)], (x, y, z - .18), Y, 8)
    p.poly("borracha", [(x + .018, y + .046, z - .19), (x - .018, y + .046, z - .19), (x - .035, y + .046, z - .33), (x + .035, y + .046, z - .33)])


def batente(p, mat, casa=CASA, roseta=True, alt=8.5, metal="latao", aco=False):
    with p.como("Batente"):
        for s in (-1, 1):
            a, b = sorted((s * 2.37, s * 2.52))
            p.caixa(mat, a, b, -.52, .52, 0, alt, .02, "z- z+ " + ("x+" if s > 0 else "x-"), veio=Z)
            a, b = sorted((s * 2.24, s * 2.37))
            p.caixa(mat, a, b, .17, .34, 0, alt - .13, .02, "z- z+ " + ("x+" if s > 0 else "x-"), veio=Z)
        p.caixa(mat, -2.52, 2.52, -.52, .52, alt - .13, alt + .02, .02, "z+ x- x+", veio=X)
        p.caixa(mat, -2.37, 2.37, .17, .34, alt - .26, alt - .13, .02, "z+ x- x+", veio=X)
        p.chao("mogno" if not aco else "ferro", -2.37, 2.37, -.52, .52, .03, veio=X)  # soleira
        for lado in (0, 1):
            with p.em(rot(Z, 180 * lado)):
                z0 = 1.05 if roseta else 0
                x, t = 2.43, alt - (0 if roseta else 0)
                if roseta:
                    p.perfil(mat, [(x, .5, z0), (x, .5, alt - .07)], casa, Y)
                    p.perfil(mat, [(-x, .5, alt - .07), (-x, .5, z0)], casa, Y)
                    p.perfil(mat, [(x, .5, alt - .07), (-x, .5, alt - .07)], casa, Y)
                    for s in (-1, 1):
                        a, b = sorted((s * (x - .02), s * 3.0))
                        p.caixa(mat, a, b, .5, .70, 0, z0, .04, "y- z-", veio=Z)
                        p.caixa(mat, a, b, .5, .69, alt - .09, alt + .5, .04, "y-", veio=Z)
                        p.torno(mat, [(.23, 0), (.23, .03), (.18, .05), (.13, .01), (.09, .01), (.06, .05), (0, .07)], (s * 2.71, .685, alt + .205), Y, 14)
                else:
                    p.perfil(mat, [(x, .5, 0), (x, .5, alt - .07), (-x, .5, alt - .07), (-x, .5, 0)], casa, Y)
        for z in (1.2, 4.3, 7.4):  # dobradiças
            p.torno(metal, [(0, 0), (.045, .02), (.06, .05), (.06, .57), (.045, .60), (0, .62)], (2.36, -.21, z - .3), Z, 8)
            p.caixa(metal, 2.15, 2.365, -.175, -.155, z - .27, z + .27, .008, "y+ x+")


def folha(p, mat, xs, zs, passos=ALMOFADA, trav=.62, mont=.62, bordas=(1, 1, 1.15, .85), esp=.15, tom2=None):
    with p.como("Folha"):
        for lado in (0, 1):
            with p.em(rot(Z, 180 * lado)):
                p.quadro(mat, xs, zs, esp, mont, trav, passos, bordas)
        cantos(p, mat, xs[0], xs[-1], zs[0], zs[-1], esp)


def cantos(p, mat, x0, x1, z0, z1, e):
    for s, x in ((-1, x0), (1, x1)):
        P = [(x, -e * s, z0), (x, e * s, z0), (x, e * s, z1), (x, -e * s, z1)]
        p.poly(mat, P, veio=Z, desl=p.acaso())
    p.poly(mat, [(x0, -e, z1), (x1, -e, z1), (x1, e, z1), (x0, e, z1)], veio=X)
    p.poly(mat, [(x0, e, z0), (x1, e, z0), (x1, -e, z0), (x0, -e, z0)], veio=X)


@peca("porta_quarto", "porta_quarto_b")
def porta_quarto(p):
    batente(p, "mogno")
    folha(p, "mogno", [-2.35, 0, 2.35], [.05, 3.05, 6.2, 8.35])
    with p.como("Folha"):
        for lado in (0, 1):
            with p.em(rot(Z, 180 * lado)):
                fechadura(p, 2.03 if lado else -2.03, 3.95, .15)
        with p.em(mov(0, .15, 6.2), esc(1, 1, .66)):  # chapa oval do número (lisa)
            p.torno("latao", [(.52, 0), (.52, .035), (.47, .07), (.43, .05), (0, .05)], (0, 0, 0), Y, 24)
        for s in (-1, 1):
            p.rebite("latao", (s * .36, .195, 6.2), .035)
    if p.chave.endswith("_b"):  # almofada estourada e folha empenada
        with p.como("Folha"):
            lascado(p, .50, 1.92, 3.55, 5.45)
        p.deforma("Folha", lambda P: P + np.stack([0 * P[:, 0], -.10 * ((P[:, 2] - 4) / 4) ** 2 * (2.35 - P[:, 0]) / 4.7, 0 * P[:, 0]], -1))


def lascado(p, x0, x1, z0, z1, n=8, e=.125):
    """Rombo em madeira: tiras verticais de alturas diferentes, miolo claro na espessura e lascas presas nas pontas."""
    from kit_paredes import fecho, fura
    r = p.r
    xs = [x0 + (x1 - x0) * (i + (r.uniform(-.25, .25) if 0 < i < n else 0)) / n for i in range(n + 1)]
    meio, alt = (z0 + z1) / 2, (z1 - z0) / 2
    T, B = [], []
    for i in range(n):
        k = math.sqrt(max(.08, 1 - ((i + .5) / n * 2 - 1) ** 2))
        for L, s in ((T, 1), (B, -1)):
            h = meio + s * alt * k * r.uniform(.55, 1.1)
            L.append((h - s * r.uniform(0, .30), h + s * r.uniform(-.1, .12)) if r.random() < .5 else (h, h - s * r.uniform(.05, .35)))
    for i in range(n):
        fura(p, fecho([(xs[i], B[i][0]), (xs[i + 1], B[i][1]), (xs[i + 1], T[i][1]), (xs[i], T[i][0])]), -1, ("Folha",))
    c = vec((x0 + x1) / 2, 0, meio)
    seg = [((x0, B[0][0]), (x0, T[0][0])), ((x1, B[-1][1]), (x1, T[-1][1]))]
    for L in (T, B):
        for i in range(n):
            seg.append(((xs[i], L[i][0]), (xs[i + 1], L[i][1])))
            if i < n - 1:
                seg.append(((xs[i + 1], L[i][1]), (xs[i + 1], L[i + 1][0])))
    for (ax, az), (bx, bz) in seg:
        if math.hypot(bx - ax, bz - az) > .02:
            P = np.array([(ax, e, az), (bx, e, bz), (bx, -e, bz), (ax, -e, az)])
            alvo = c - P.mean(0)
            alvo = alvo if abs(bx - ax) > 1e-6 else vec(1 if any(xs[i] < ax + .01 < xs[i + 1] and B[i][0] < (az + bz) / 2 < T[i][0] for i in range(n)) else -1, 0, 0)
            p.poly("madeira_velha", P if normal_pol(P) @ alvo > 0 else P[::-1], veio=Z)
    for i in range(n):  # lascas
        for L, s in ((T, -1), (B, 1)):
            if r.random() < .62:
                x, z, h, w = (xs[i] + xs[i + 1]) / 2, (L[i][0] + L[i][1]) / 2, r.uniform(.22, .75), (xs[i + 1] - xs[i]) * .40
                y, inc, tor = r.uniform(-.05, .06), r.uniform(-.10, .16), r.uniform(-.05, .05)
                b0 = [vec(x - w, y - .03, z - s * .1), vec(x + w, y - .03, z - s * .1), vec(x + w, y + .03, z - s * .1), vec(x - w, y + .03, z - s * .1)]
                pt = vec(x + tor, y + inc, z + s * h)
                for k in range(4):
                    t = np.array([b0[k], b0[(k + 1) % 4], pt])
                    p.poly("madeira_velha", t if normal_pol(t) @ (t.mean(0) - vec(x, y, z)) > 0 else t[::-1], veio=Z)


@peca("porta_banheiro")
def porta_banheiro(p):
    batente(p, "madeira_pintada", LISA, False, metal="ferro")
    folha(p, "madeira_pintada", [-2.35, 2.35], [.05, 2.6, 4.7, 8.35], trav=.55, mont=.62)
    with p.como("Folha"):
        for lado in (0, 1):
            with p.em(rot(Z, 180 * lado)):
                fechadura(p, 2.03 if lado else -2.03, 3.9, .15, "louca", "latao", .42)


@peca("porta_servico", "porta_servico_b")
def porta_servico(p):
    batente(p, "mogno", LISA, False, metal="ferro")
    with p.como("Folha"):
        p.caixa("mogno", -2.35, 2.35, -.15, .15, .05, 8.35, .03, veio=Z)
        for lado in (0, 1):
            with p.em(rot(Z, 180 * lado)):
                p.caixa("cromado", -2.2, 2.2, .15, .175, .15, 1.65, .015, "y-")
                for i in range(6):
                    for z in (.27, 1.53):
                        p.rebite("cromado", (-2.05 + i * .82, .175, z), .04)
                s = 1 if lado else -1
                fechadura(p, s * 2.0, 3.9, .15, "alavanca", "ferro", .45) if lado == 0 else None
                if lado:
                    with p.em(esc(-1, 1, 1)):
                        fechadura(p, -2.0, 3.9, .15, "alavanca", "ferro", .45)
        p.caixa("ferro", 1.0, 2.2, -.34, -.18, 7.9, 8.15, .03)  # mola aérea
        p.tubo("ferro", [(1.2, -.28, 8.0), (.4, -.42, 8.02), (1.9, -.50, 8.05)], .035, 6)
    if p.chave.endswith("_b"):
        p.deforma("Folha", lambda P: P + np.stack([0 * P[:, 0], -.16 * np.exp(-((P[:, 0] + .4) / 1.1) ** 2 - ((P[:, 2] - 3.2) / 1.6) ** 2), 0 * P[:, 0]], -1))


def folha_aco(p, tom, janela=None):
    """Folha de aço dobrado com aba, nervura e rebites; janela = (x0, x1, z0, z1) do visor."""
    with p.como("Folha"), p.cor(tom):
        for lado in (0, 1):
            with p.em(rot(Z, 180 * lado)):
                v = [] if not janela else [janela if lado == 0 else (-janela[1], -janela[0], janela[2], janela[3])]
                xs = sorted({-2.35, 2.35, -1.95, 1.95})
                p.placa("metal_pintado", -2.35, 2.35, .05, 8.35, .15, v)
                for (a, b, c, d) in ((-2.35, 2.35, .05, .35), (-2.35, 2.35, 8.05, 8.35), (-2.35, -2.05, .35, 8.05), (2.05, 2.35, .35, 8.05)):
                    p.caixa("metal_pintado", a, b, .15, .185, c, d, .015, "y-")
                for i in range(9):
                    for x in (-2.2, 2.2):
                        p.rebite("metal_pintado", (x, .185, .5 + i * .925), .045)
        cantos(p, "metal_pintado", -2.35, 2.35, .05, 8.35, .15)
    if janela:
        x0, x1, z0, z1 = janela
        with p.como("Folha"):
            for lado in (0, 1):
                with p.em(rot(Z, 180 * lado)):
                    a, b = (x0, x1) if lado == 0 else (-x1, -x0)
                    p.perfil("ferro", [(b, .15, z0), (b, .15, z1), (a, .15, z1), (a, .15, z0)], [(-.02, -.12), (-.02, .05), (.03, .07), (.13, .07), (.16, 0)], Y, fechado=True)
                    p.placa("vidro_sujo", a, b, z0, z1, .035)
            for i in range(1, 4):  # arame do vidro
                x = x0 + (x1 - x0) * i / 4
                p.tubo("ferro", [(x, 0, z0), (x, 0, z1)], .012, 4, False)
            for i in range(1, 9):
                z = z0 + (z1 - z0) * i / 9
                p.tubo("ferro", [(x0, 0, z), (x1, 0, z)], .012, 4, False)


@peca("porta_seguranca")
def porta_seguranca(p):
    with p.cor("#6E7468"):
        batente(p, "metal_pintado", LISA, False, metal="ferro", aco=True)
    folha_aco(p, "#7E857A", (-1.75, -1.15, 5.0, 7.3))
    with p.como("Folha"):
        for lado in (0, 1):
            with p.em(rot(Z, 180 * lado), esc(-1 if lado else 1, 1, 1)):
                fechadura(p, -1.9, 3.8, .185, "alavanca", "cromado", .4)
                p.caixa("ferro", -1.45, -.85, .185, .30, 3.55, 4.45, .03, "y-")
        for x, z, r in ((1.6, 7.6, .0),):
            pass
    with p.como("LuzTranca"):
        p.torno("luz", [(.10, 0), (.10, .03), (.06, .06), (0, .07)], (-1.15, .30, 4.22), Y, 10)


@peca("porta_corta_fogo", "porta_corta_fogo_c")
def porta_corta_fogo(p):
    with p.cor("#5B2220"):
        batente(p, "metal_pintado", LISA, False, metal="ferro", aco=True)
    folha_aco(p, "#8E2E29")
    with p.como("Folha"):
        for x in (-1.85, 1.85):
            p.caixa("ferro", x - .16, x + .16, .185, .46, 3.35, 3.95, .04, "y-")
        p.caixa("cromado", -1.75, 1.75, .30, .44, 3.48, 3.80, .05)
        with girado(p), p.em(esc(-1, 1, 1)):
            fechadura(p, -1.95, 3.8, .185, "alavanca", "ferro", .38)
    if p.chave.endswith("_c"):
        def amassa(P):
            x, z = P[:, 0], P[:, 2]
            d = -.55 * np.exp(-((x + .9) / .9) ** 2 - ((z - 4.6) / 1.3) ** 2) - .30 * np.exp(-((x - .6) / .7) ** 2 - ((z - 2.2) / .8) ** 2)
            return P + np.stack([.05 * np.sin(z * 1.7), d - .35 * np.clip((z - 5.5) / 2.8, 0, 1) ** 2 * np.clip((1.5 - x) / 3.8, 0, 1), 0 * x], -1)
        for k in [k for k in p.g if k[0] == "Folha"]:  # malha densa onde o aço dobra
            novo = []
            for P, uv, n in p.g[k]:
                novo += divide(P, uv, .7)
            p.g[k] = novo
        p.deforma("Folha", amassa)


def divide(P, uv, lim):
    """Quebra um quadrilátero grande em grade de células <= lim (para deformar sem facetar)."""
    if len(P) != 4 or normal_pol(P) @ normal_pol(P) < .05:
        return [(P, uv, None)]
    a, b = np.linalg.norm(P[1] - P[0]), np.linalg.norm(P[3] - P[0])
    na, nb = max(1, math.ceil(a / lim)), max(1, math.ceil(b / lim))
    bi = lambda A, u, v: (A[0] * (1 - u) + A[1] * u) * (1 - v) + (A[3] * (1 - u) + A[2] * u) * v
    out = []
    for i in range(na):
        for j in range(nb):
            q = [(i / na, j / nb), ((i + 1) / na, j / nb), ((i + 1) / na, (j + 1) / nb), (i / na, (j + 1) / nb)]
            out.append((np.array([bi(P, *t) for t in q]), np.array([bi(uv, *t) for t in q]), None))
    return out


def elos(p, mat, caminho, passo=.26, r=.035, w=.10):
    """Corrente ao longo de uma polilinha densa."""
    C = np.asarray(caminho, float)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    n = int(L[-1] / passo)
    for i in range(n):
        s = (i + .5) * L[-1] / n
        c = np.array([np.interp(s, L, C[:, k]) for k in range(3)])
        d = uni(np.array([np.interp(min(s + .05, L[-1]), L, C[:, k]) - np.interp(max(s - .05, 0), L, C[:, k]) for k in range(3)]))
        lado = uni(np.cross(d, Y) + 1e-4 * X)
        if i % 2:
            lado = np.cross(d, lado)
        e = passo * .68
        pts = [c + d * (e * math.cos(a)) + lado * (w * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 9)[:-1]]
        p.tubo(mat, pts, r, 5, False, True)


@peca("porta_principal")
def porta_principal(p):
    """Duas folhas em arco com vidro fosco; corrente e cadeado do lado de dentro (frente)."""
    arc = [(x * .985, z - .06) for x, z in pontos_arco(n=16)]
    for nome, s in (("FolhaE", 1), ("FolhaD", -1)):
        meio = [(x, z) for x, z in arc if x * s >= -1e-6]
        if s < 0:
            meio = meio[::-1]
        with p.como(nome):
            fora = [(.03, .06)] + [(3.94, .06)] + [(abs(x), z) for x, z in meio]  # meia folha em x positivo, anti-horário por fora
            fora[-1] = (.03, fora[-1][1])
            rec = lambda d: contorno(fora, d)
            for lado in (0, 1):
                m = [rot(Z, 180 * lado)] + ([esc(-1, 1, 1)] if (s < 0) != (lado == 1) else [])
                with p.em(*m):
                    a, b = fora, rec(.62)
                    zc = 3.4
                    for i in range(len(a)):
                        j = (i + 1) % len(a)
                        P = [(a[j][0], .15, a[j][1]), (a[i][0], .15, a[i][1]), (b[i][0], .15, b[i][1]), (b[j][0], .15, b[j][1])]
                        d = vec(a[j][0] - a[i][0], 0, a[j][1] - a[i][1])
                        p.poly("mogno", P, veio=d, desl=p.acaso())
                    bx0, bx1 = min(q[0] for q in b), max(q[0] for q in b)
                    p.placa("mogno", bx0, bx1, zc - .3, zc + .3, .15, veio=X, desl=p.acaso())
                    p.aneis("mogno", bx0, bx1, min(q[1] for q in b), zc - .3, ALMOFADA, Z, .15)
                    cima = [(bx0, zc + .3), (bx1, zc + .3)] + [q for q in b if q[1] > zc + .31]
                    p.perfil("mogno", [(x, .15, z) for x, z in cima[::-1]], [(-.10, -.13), (-.07, -.05), (-.02, .0), (.02, .05), (.10, .05), (.13, 0)], Y, fechado=True)
                    c = np.mean(cima, 0)
                    for i in range(len(cima)):
                        j = (i + 1) % len(cima)
                        p.poly("vidro_sujo", [(c[0], .03, c[1]), (cima[j][0], .03, cima[j][1]), (cima[i][0], .03, cima[i][1])])
                    for x in (bx0 + (bx1 - bx0) / 3, bx0 + (bx1 - bx0) * 2 / 3):
                        zt = float(np.interp(x, [q[0] for q in cima[2:]][::-1], [q[1] for q in cima[2:]][::-1]))
                        p.caixa("mogno", x - .05, x + .05, .03, .11, zc + .3, zt, .02, "y- z- z+", veio=Z)
                    p.caixa("mogno", bx0, bx1, .03, .11, 6.05, 6.15, .02, "y- x- x+", veio=X)
                    with p.em(esc(-1, 1, 1)):
                        fechadura(p, -.36, 4.2, .15, "alavanca", "latao", .62)
            for i in range(len(fora)):  # bordas
                j = (i + 1) % len(fora)
                P = [(s * fora[i][0], -.15, fora[i][1]), (s * fora[j][0], -.15, fora[j][1]), (s * fora[j][0], .15, fora[j][1]), (s * fora[i][0], .15, fora[i][1])]
                p.poly("mogno", P if s > 0 else P[::-1], veio=vec(fora[j][0] - fora[i][0], 0, fora[j][1] - fora[i][1]))
    with p.como("FolhaE"):
        t = np.linspace(0, 1, 30)
        elos(p, "ferro", [(.42 - .84 * k, .47 + .10 * math.sin(k * math.pi), 4.36 - .62 * math.sin(k * math.pi)) for k in t])
        elos(p, "ferro", [(.42 - .84 * k, .44 + .06 * math.sin(k * math.pi), 4.40 - .25 * math.sin(k * math.pi)) for k in t])
        p.caixa("latao", -.17, .17, .50, .64, 3.18, 3.52, .04)
        p.tubo("cromado", [(-.10, .57, 3.50), (-.10, .57, 3.66), (-.05, .57, 3.75), (.05, .57, 3.75), (.10, .57, 3.66), (.10, .57, 3.50)], .03, 6)


def contorno(P, d):
    """Desloca um polígono convexo anti-horário para dentro em d."""
    n, out = len(P), []
    for i in range(n):
        a, b, c = np.array(P[i - 1], float), np.array(P[i], float), np.array(P[(i + 1) % n], float)
        u, v = (b - a) / max(np.linalg.norm(b - a), 1e-9), (c - b) / max(np.linalg.norm(c - b), 1e-9)
        n1, n2 = np.array([-u[1], u[0]]), np.array([-v[1], v[0]])
        m = (n1 + n2) / max(1 + n1 @ n2, .3)
        out.append(tuple(b + m * d))
    return out


@peca("janela", "janela_b")
def janela(p):
    """Guilhotina antiga de 2 x 4 vidros; LuzVidro é o plano do luar."""
    m, dano = "madeira_pintada", p.chave.endswith("_b")
    p.perfil(m, [(2.5, -.05, 0), (2.5, -.05, 7), (-2.5, -.05, 7), (-2.5, -.05, 0)], [(-.30, -.25), (-.30, .22), (-.24, .28), (0, .28)], Y, fechado=True)
    for z0, z1, y in ((.30, 3.62, .06), (3.38, 6.70, -.10)):
        p.perfil(m, [(2.2, y, z0), (2.2, y, z1), (-2.2, y, z1), (-2.2, y, z0)], [(-.24, -.08), (-.24, .04), (-.20, .09), (0, .09)], Y, fechado=True)
        p.caixa(m, -.05, .05, y - .06, y + .07, z0 + .2, z1 - .2, .02, "z- z+ y-", veio=Z)
        p.caixa(m, -2.0, 2.0, y - .06, y + .07, (z0 + z1) / 2 - .05, (z0 + z1) / 2 + .05, .02, "x- x+ y-", veio=X)
        p.torno("latao", [(.09, 0), (.09, .04), (.04, .06), (0, .07)], (-.9, y + .09, z0 + .10), Y, 8)
        p.torno("latao", [(.09, 0), (.09, .04), (.04, .06), (0, .07)], (.9, y + .09, z0 + .10), Y, 8)
        with p.como("LuzVidro"):
            r = p.r
            for i, (a, b) in enumerate(((-2.0, -.03), (.03, 2.0))):
                for j, (c, d) in enumerate(((z0 + .2, (z0 + z1) / 2 - .03), ((z0 + z1) / 2 + .03, z1 - .2))):
                    if dano and r.random() < .45:  # caco preso no caixilho
                        q = [(b, c), (a, c), (a, c + (d - c) * r.uniform(.2, .8)), (a + (b - a) * r.uniform(.3, .5), c + (d - c) * r.uniform(.1, .4)), (b, c + (d - c) * r.uniform(.3, .9))]
                        for t in ((1, 2, 3), (1, 3, 0), (0, 3, 4)):
                            p.poly("luz", [(q[k][0], y, q[k][1]) for k in t])
                    else:
                        p.placa("luz", a, b, c, d, y)
    if dano:
        for x, z, g, L in ((-.2, 2.1, 9, 5.2), (.15, 4.5, -12, 5.3), (.1, 5.9, 4, 5.0)):
            with p.em(mov(x, .29, z), rot(Y, g)):
                p.caixa("madeira_velha", -L / 2, L / 2, 0, .12, -.36, .36, .03, veio=X)
                for q in (-1, 1):
                    for k in (-.15, .15):
                        p.rebite("ferro", (q * (L / 2 - .3), .12, k), .05)


@peca("cortina", "cortina_b")
def cortina(p):
    dano, r = p.chave.endswith("_b"), p.r
    zt = 4.45
    p.tubo("latao", [(-3.55, .42, zt), (3.55, .42, zt)], .075, 8, False)
    for s in (-1, 1):
        p.torno("latao", [(.075, 0), (.11, .03), (.07, .07), (.17, .16), (.18, .24), (.11, .32), (0, .36)], (s * 3.40, .42, zt), X * s, 10)
        p.tubo("latao", [(s * 3.2, 0, zt - .15), (s * 3.2, .25, zt - .12), (s * 3.2, .42, zt)], .05, 6)
        p.torno("latao", [(.18, 0), (.18, .04), (.10, .07), (0, .07)], (s * 3.2, 0, zt - .15), Y, 10)
    for nome, s in (("PanoE", 1), ("PanoD", -1)):
        with p.como(nome):
            nu, nv = 36, 7
            G = np.zeros((nu, nv, 3))
            solto = dano and s < 0
            for i in range(nu):
                u = i / (nu - 1)
                for j in range(nv):
                    v = j / (nv - 1)  # 0 = alto
                    larg = 2.55 - .55 * math.sin(min(v * 1.5, 1) * math.pi) * (1 if not solto else .3)
                    fase = 6 * 2 * math.pi * u + .5 * math.sin(3 * v)
                    amp = .10 + .13 * v
                    x = 3.45 - larg * u - (.18 * math.sin(v * 5 + u * 3) if solto else 0)
                    z = zt - .08 - v * 9.0
                    if solto:
                        z -= 1.5 * max(0, u - .45) ** 1.2 * (1 - .35 * v)  # metade descosturada, caída
                    if dano and j == nv - 1:
                        z += r.uniform(0, 1.0)
                    G[i, j] = (s * x, .42 + amp * math.sin(fase) * (1 if v > .02 else .8), max(z, -4.72))
            st = STUDS["tecido_cortina"]
            us, vs = np.linspace(0, 5.2, nu) / st, np.linspace(9, 0, nv) / st
            p.malha("tecido_cortina", G, np.stack(np.meshgrid(us, vs, indexing="ij"), -1), inverte=s < 0, dupla=.02)
            for k in range(7):
                if not (solto and k > 3):
                    x = s * (3.35 - 2.4 * k / 6)
                    p.tubo("latao", [(x, .42 + .13 * math.sin(a), zt - .02 + .13 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 9)[:-1]], .02, 4, False, True)


# ------------------------------------------------------------------------------------------------ colunas, escadas e balaustradas
def quadrado(p, mat, lado, z0, z1, ch=.05, c=(0, 0), sem="", veio=Z):
    p.caixa(mat, c[0] - lado / 2, c[0] + lado / 2, c[1] - lado / 2, c[1] + lado / 2, z0, z1, ch, sem, veio)


def moldura_volta(p, mat, meia, z, sec, c=(0, 0)):
    """Moldura quadrada ao redor de um fuste (seção: a = para cima, b = para fora)."""
    x, y = c
    v = [(meia, meia), (-meia, meia), (-meia, -meia), (meia, -meia)]
    for i in range(4):
        with p.em(mov(x, y, z), rot(Z, 90 * i)):
            pts = np.array([[(meia + b, meia + b, a), (-meia - b, meia + b, a)] for a, b in sec])
            for k in range(len(sec) - 1):
                p.poly(mat, [pts[k, 0], pts[k, 1], pts[k + 1, 1], pts[k + 1, 0]], veio=X, desl=(.13 * i, .07 * k))


@peca("coluna_saguao")
def coluna_saguao(p):
    quadrado(p, "mogno", 2.9, 0, .8, .06, sem="z-")
    moldura_volta(p, "mogno", 1.12, .8, [(0, .30), (.08, .30), (.14, .24)] + quarto_curva(.14, .24, .42, .06, 3, "b") + [(.50, .06), (.55, 0)])
    for i in range(4):
        with p.em(rot(Z, 90 * i)):
            p.quadro("mogno", [-1.12, 1.12], [1.2, 5.0], 1.12, .30, .36, ALMOFADA, (1, 1, 1, 1))
    moldura_volta(p, "mogno", 1.12, 5.0, [(0, 0), (.05, .10), (.14, .16), (.24, .16), (.30, .06), (.34, 0)])
    p.chao("mogno", -1.13, 1.13, -1.13, 1.13, 5.33)  # tampa do pedestal
    n = 16
    fuste = [(1.02, 5.34), (1.04, 5.45), (1.00, 5.60)] + [(1.0 - .10 * ((z - 5.6) / 17) ** 1.6, z) for z in np.linspace(5.6, 22.6, 6)]
    p.torno("marmore", fuste, (0, 0, 0), Z, n)
    p.torno("latao", [(.90, 22.55), (1.02, 22.62), (1.06, 22.74), (1.0, 22.86), (.90, 22.92)], (0, 0, 0), Z, n)
    p.torno("mogno", [(.90, 22.9), (.92, 23.3), (1.05, 23.7), (1.30, 24.1), (1.42, 24.3)], (0, 0, 0), Z, n, veio=True)
    for k in range(8):  # folhas do capitel
        with p.em(rot(Z, 45 * k)):
            G = [[(w * (.30 - .16 * t), .93 + .12 * t + .30 * max(0, t - .6) ** 1.2 + .03 * (1 - abs(w)), 23.0 + 1.05 * t - .35 * max(0, t - .8)) for w in (1, 0, -1)] for t in np.linspace(0, 1, 6)]
            p.malha("latao", G, dupla=.012)
    quadrado(p, "mogno", 2.9, 24.3, 24.7, .06)
    moldura_volta(p, "mogno", 1.35, 24.7, [(0, 0), (.0, .05)] + quarto_curva(0, .05, .9, .14, 4, "a") + [(1.3, .14)])


@peca("coluna_concreto", "coluna_concreto_b")
def coluna_concreto(p):
    for a, b, m, t in ((0, 1.0, "metal_pintado", "#2B2A28"), (1.0, 4.0, "metal_pintado", "#B08A2C"), (4.0, 12, "concreto", None)):
        q = p.cor(t) if t else p.como("Fixo")
        with q:
            quadrado(p, m, 2.44, a, b, .14, sem="z- z+", veio=None)
    if p.chave.endswith("_b"):
        from kit_paredes import fura
        for x, z, lx, lz in ((.30, 5.2, .76, 1.7), (-.40, 2.2, .66, .9)):
            p.placa("concreto", x - lx, x + lx, z - lz, z + lz, 1.02)
            fura(p, [(x - lx * .7, z - lz * .8), (x + lx * .5, z - lz), (x + lx * .6, z + lz * .5), (x - lx * .2, z + lz * .9), (x - lx * .75, z + lz * .3)], 1.1)
            for k in range(3):
                p.tubo("ferrugem", [(x - .35 + .35 * k, 1.10, z - lz * .75), (x - .33 + .35 * k, 1.13, z + lz * .6)], .045, 5, False)


def painel_triangular(p, mat, s, tri, sec):
    """Almofada triangular numa face lateral x = s*5: moldura sec [(recuo, para fora)] e o campo no fim dela. tri = (alto, bico, canto) em (y, z)."""
    C = [vec(s * 5, *q) for q in (tri if s > 0 else (tri[2], tri[1], tri[0]))]
    p.perfil(mat, C, sec, X * s, True)
    r, b = sec[-1]
    d = [uni(C[(i + 1) % 3] - C[i]) for i in range(3)]
    q = [np.cross(X * s, t) for t in d]
    p.poly(mat, [C[i] + (q[i - 1] + q[i]) / max(1 + q[i - 1] @ q[i], .15) * r + X * s * b for i in range(3)], veio=Y, desl=p.acaso())


@peca("escada_nobre")
def escada_nobre(p):
    """14 degraus de 0,5 x 0,714; sobe para +y (Roblox −Z). Fechada dos lados e atrás: ela se vê do saguão inteiro, até de debaixo do mezanino."""
    n, e, h = 14, 10 / 14, .5
    for s in (-1, 1):  # banzo com almofada triangular, e o dente de cada degrau acima dele
        painel_triangular(p, "mogno", s, ((10, 7.10), (-.229, -.06), (10, -.06)),
                          [(0, 0), (0, .10), (.62, .10), (.66, .13), (.73, .13), (.79, .05), (.86, 0), (1.15, 0), (1.50, .06)])
        for i in range(n):
            T = [(s * 5, i * e, i * h + .10), (s * 5, (i + 1) * e - .143, (i + 1) * h), (s * 5, i * e, (i + 1) * h)]
            p.poly("mogno", T if s > 0 else T[::-1], veio=Y)
            T = [(s * 5, (i + 1) * e - .143, (i + 1) * h), (s * 5, (i + 1) * e, (i + 1) * h), (s * 5, (i + 1) * e, (i + 1) * h + .10)]
            p.poly("mogno", T[::-1] if s > 0 else T, veio=Y)  # o fio do banzo que passa do degrau, visto de quem sobe
    p.quadro("mogno", [-5, 0, 5], [-.06, 7.0], 10, .50, .60, ALMOFADA)
    for i in range(n):
        y, z = i * e, i * h
        p.poly("mogno", [(-5, y, z), (5, y, z), (5, y, z + h - .1), (-5, y, z + h - .1)], veio=X, desl=p.acaso())  # espelho olha para −y
        p.perfil("mogno", [(-5, y, z + h - .10), (5, y, z + h - .10)], [(0, 0), (0, .06), (.03, .09), (.07, .09), (.10, .06)], -Y)
        for s in (-1, 1):  # topo do bocel
            p.tampa("mogno", [(s * 5, y - b, z + h - .10 + a) for a, b in ((0, 0), (0, .06), (.03, .09), (.07, .09), (.10, .06), (.10, 0))], X * s)
        p.chao("mogno", -5, 5, y - .06, y + e, z + h, veio=X, desl=p.acaso())
        s = 2.55  # passadeira acompanha o degrau
        st = STUDS["passadeira"]
        perf = [(y - .115, z), (y - .115, z + h + .012), (y - .095, z + h + .03), (y + e - .115, z + h + .03)]
        L = i * (e + h)
        for (y0, z0), (y1, z1) in zip(perf[:-1], perf[1:]):
            d = math.hypot(y1 - y0, z1 - z0)
            p.poly("passadeira", [(-s, y0, z0), (s, y0, z0), (s, y1, z1), (-s, y1, z1)], None, [(.0, L / st), (1, L / st), (1, (L + d) / st), (0, (L + d) / st)])
            L += d
        for q in (-1, 1):
            p.poly("passadeira", [(q * s, y - .115, z), (q * s, y, z), (q * s, y, z + h), (q * s, y - .115, z + h)][::q], None, [(0, 0), (.02, 0), (.02, .1), (0, .1)])
        if i:
            p.tubo("latao", [(-2.75, y - .13, z + .045), (2.75, y - .13, z + .045)], .035, 6)
            for q in (-1, 1):
                p.torno("latao", [(0, -.05), (.07, -.02), (.07, .02), (0, .05)], (q * 2.75, y - .13, z + .045), X, 8)


@peca("escada_concreto")
def escada_concreto(p):
    n, e, h = 14, 10 / 14, .5
    for i in range(n):
        y, z = i * e, i * h
        p.poly("concreto", [(-5, y, z), (5, y, z), (5, y, z + h), (-5, y, z + h)])
        p.chao("cimento", -5, 5, y, y + e, z + h)
        p.caixa("ferro", -4.9, 4.9, y - .03, y + .16, z + h - .10, z + h + .025, .02, "y+ z- x- x+")
    p.poly("concreto", [(-5, 10, 7 - .5), (5, 10, 7 - .5), (5, .7, -.5 + .5 - .5), (-5, .7, -.5)])  # laje por baixo


BAL = [(.15, 0), (.15, .14), (.085, .22), (.14, .48), (.175, .74), (.135, 1.02), (.075, 1.40), (.13, 1.58), (.08, 1.72), (.08, 1.98), (.13, 2.10), (.13, 2.24)]


def balaustre(p, x, y, z0, alt, seg=7):
    k = alt / 2.24
    p.torno("mogno", [(r, z * k) for r, z in BAL], (x, y, z0), Z, seg, veio=True)


CORRIMAO = [(0, -.16), (.05, -.22), (.16, -.24), (.22, -.30), (.34, -.30), (.42, -.22), (.46, 0), (.42, .22), (.34, .30), (.22, .30), (.16, .24), (.05, .22), (0, .16), (0, -.16)]


def trilho(p, mat, a, b, sec):
    """Barra de a até b com seção [(altura, lado)]."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = uni(b - a)
    lado = uni(np.cross(t, Z))
    cima = np.cross(lado, t)
    S = [cima * h + lado * w for h, w in sec]
    st, L = STUDS[mat], np.linalg.norm(b - a)
    ac = np.r_[0, np.cumsum([np.linalg.norm(S[i + 1] - S[i]) for i in range(len(S) - 1)])]
    d = p.acaso()
    for i in range(len(S) - 1):
        P = np.array([a + S[i], b + S[i], b + S[i + 1], a + S[i + 1]])
        uv = np.array([(0, ac[i] / st), (L / st, ac[i] / st), (L / st, ac[i + 1] / st), (0, ac[i + 1] / st)]) + d
        if normal_pol(P) @ (S[i] + S[i + 1] - 2 * np.mean(S, 0)) < 0:
            P, uv = P[::-1], uv[::-1]
        p.poly(mat, P, None, uv)
    p.tampa(mat, [a + q for q in S], -t)
    p.tampa(mat, [b + q for q in S], t)


BASE = [(0, -.26), (.20, -.26), (.28, -.18), (.28, .18), (.20, .26), (0, .26), (0, -.26)]  # fechada por baixo: do saguão se olha para o mezanino


@peca("balaustrada_10", "balaustrada_10_b")
def balaustrada(p):
    dano = p.chave.endswith("_b")
    trilho(p, "mogno", (5, 0, .05), (-5, 0, .05), BASE)
    if dano:
        trilho(p, "mogno", (5, 0, 3.12), (1.0, 0, 3.12), CORRIMAO)
        trilho(p, "mogno", (.3, .1, 2.2), (-5, 0, 3.12), CORRIMAO)
    else:
        trilho(p, "mogno", (5, 0, 3.12), (-5, 0, 3.12), CORRIMAO)
    for i in range(16):
        x = -4.69 + i * .625
        if dano and i in (7, 8, 10):
            if i == 8:
                with p.em(mov(x, 0, .33), rot(Y, 24), rot(X, 9)):
                    balaustre(p, 0, 0, 0, 1.6)
            continue
        balaustre(p, x, 0, .33, 2.79 if not (dano and x > -4 and x < .4) else 2.79 - (x + 5) * .16)


@peca("balaustrada_lance")
def balaustrada_lance(p):
    f = lambda y: y * .7
    a = np.array([(0, y, f(y)) for y in (0, 10)])
    trilho(p, "mogno", a[0] + Z * .10, a[1] + Z * .10, BASE)
    trilho(p, "mogno", a[0] + Z * 3.12, a[1] + Z * 3.12, CORRIMAO)
    for i in range(15):
        y = .36 + i * .714
        balaustre(p, 0, y, f(y) + .36, 2.80, 6)


@peca("pilar_balaustrada")
def pilar_balaustrada(p):
    quadrado(p, "mogno", 1.16, 0, .55, .05)
    quadrado(p, "mogno", .92, .55, 3.45, .04, sem="z- z+")
    for i in range(4):
        with p.em(rot(Z, 90 * i)):
            p.aneis("mogno", -.32, .32, .85, 3.1, [(0, 0), (.0, .03), (.05, .05), (.09, .0), (.12, .0)], Z, .46)
    moldura_volta(p, "mogno", .46, .55, [(0, .10), (.05, .08), (.12, .02), (.14, 0)])
    moldura_volta(p, "mogno", .46, 3.3, [(0, 0), (.04, .06), (.14, .12), (.22, .12), (.26, .0)])
    quadrado(p, "mogno", 1.1, 3.5, 3.72, .05)
    p.torno("mogno", [(.30, 3.70), (.32, 3.80), (.16, 3.92), (.14, 4.0), (.34, 4.16), (.42, 4.38), (.36, 4.62), (.18, 4.80), (.10, 4.86), (.10, 4.93), (0, 4.99)], (0, 0, 0), Z, 16, veio=True)


@peca("painel_patamar")
def painel_patamar(p):
    """Frente almofadada do patamar da escadaria (10 x 6,95), com rodapé e cornija."""
    W = 5.0
    p.quadro("mogno", [-W, -W / 3, W / 3, W], [.60, 2.35, 6.40], .12, .46, .42, ALMOFADA)
    p.perfil("mogno", [(W, 0, 0), (-W, 0, 0)], [(0, .30), (.52, .30), (.58, .26), (.66, .17), (.74, .15), (.76, .12)], Y, tampas=True)
    p.perfil("mogno", [(W, 0, 6.34), (-W, 0, 6.34)], [(0, .12), (.05, .18), (.12, .20), (.20, .30), (.34, .38), (.44, .40), (.61, .40), (.61, 0)], Y, tampas=True)


@peca("pilar_patamar")
def pilar_patamar(p):
    """Pilar que sobe do piso ao mezanino na quina do patamar."""
    m = "mogno"
    quadrado(p, m, 1.44, 0, .80, .05, sem="z-")
    moldura_volta(p, m, .52, .80, [(0, .20), (.06, .18), (.14, .08), (.20, .06), (.22, 0)])
    quadrado(p, m, 1.04, .80, 11.10, .05, sem="z- z+")
    for i in range(4):
        with p.em(rot(Z, 90 * i)):
            for a, b in ((1.30, 6.30), (7.20, 10.70)):
                p.aneis(m, -.36, .36, a, b, [(0, 0), (.0, .03), (.05, .05), (.09, .0), (.12, .0)], Z, .52)
            p.torno("latao", [(.20, 0), (.20, .04), (.15, .07), (.10, .04), (0, .06)], (0, .52, 6.75), Y, 12)
    moldura_volta(p, m, .52, 6.42, [(0, 0), (.03, .05), (.08, .05), (.11, 0)])
    moldura_volta(p, m, .52, 6.97, [(0, 0), (.03, .05), (.08, .05), (.11, 0)])
    moldura_volta(p, m, .52, 11.02, [(0, 0), (.06, .08), (.16, .12), (.30, .26), (.44, .30), (.56, .32)])
    quadrado(p, m, 1.68, 11.58, 12.0, .04)


@peca("pendente")
def pendente(p):
    """Canto do mezanino: o cubo que recebe os dois frisos e a pinha virada para baixo."""
    m = "mogno"
    p.torno(m, [(0, 0), (.09, .03), (.13, .12), (.09, .20), (.16, .28), (.34, .46), (.42, .70), (.34, .92), (.20, 1.04), (.30, 1.14), (.34, 1.22)], (0, 0, 0), Z, 14, veio=True)
    quadrado(p, m, .92, 1.20, 1.36, .04)
    quadrado(p, m, 1.16, 1.34, 3.25, .05)
    for i in range(4):
        with p.em(rot(Z, 90 * i)):
            p.aneis(m, -.40, .40, 1.62, 2.98, [(0, 0), (.0, .03), (.05, .05), (.09, .0), (.12, .0)], Z, .58)


@peca("corrimao_lance")
def corrimao_lance(p):
    f = lambda y: y * .7
    for h, r in ((3.0, .10), (1.6, .07)):
        p.tubo("ferro", [(0, 0, f(0) + h), (0, 10, f(10) + h)], r, 8)
    for y in (.4, 5.0, 9.6):
        p.tubo("ferro", [(0, y, f(y)), (0, y, f(y) + 3.0)], .08, 7, False)
        p.torno("ferro", [(.18, 0), (.18, .05), (.10, .09)], (0, y, f(y)), Z, 8)
