"""kit_dutos.py — dutos onde se anda agachado, bocas com grade e as duas passagens secretas. Só as faces de dentro existem. Story: FACELESS-KIT-2"""
import math

import numpy as np

import kit_paredes as KP
from kit_base import *
from kit_quarto import guarda_roupa
from kit_util import *

R, Z0, Z1 = 2.25, .25, 4.75  # vão livre de 4,5 x 4,5; o piso de dentro fica em z = 0,25
ZINCO, TETO, PISO = "#A9ACA2", "#8A8D85", "#8B8475"  # chapa pintada e gasta: metal polido fica preto na luz do celular


def chapa(p, mat, P, k=.05):
    """Chapa dobrada em X (vinco de reforço): quatro triângulos com o centro saltado k para dentro do duto."""
    P = [vec(*q) for q in P]
    n = uni(normal_pol(np.array(P)))
    c, d = np.mean(P, 0) + n * k, p.acaso()
    for a, b in zip(P, P[1:] + P[:1]):
        p.poly(mat, [a, b, c], desl=d)


def lado(p, qual, a, b, eixo="y", pe=True):
    """Uma face de dentro entre as posições a < b do eixo: 'x-', 'x+', 'piso' ou 'teto' (eixo y), 'y-' ou 'y+' (eixo x)."""
    q = lambda u, v, z: (u, v, z) if eixo == "y" else (v, u, z)
    if qual in ("piso", "teto"):
        z, tom, mat = (Z0, PISO, "metal_pintado") if qual == "piso" else (Z1, TETO, "metal_pintado")
        P, alvo = [q(-R, a, z), q(R, a, z), q(R, b, z), q(-R, b, z)], Z if qual == "piso" else -Z
    else:
        s = -1 if qual[1] == "-" else 1
        P, tom, mat = [q(s * R, a, Z0), q(s * R, b, Z0), q(s * R, b, Z1), q(s * R, a, Z1)], ZINCO, "metal_pintado"
        alvo = (X if eixo == "y" else Y) * -s
    P = P if normal_pol(np.array(P, float)) @ alvo > 0 else P[::-1]
    with p.cor(tom):
        chapa(p, mat, P, .02 if qual == "piso" else .06)
    if qual not in ("piso", "teto") and pe:  # poeira grossa no canto do chão
        s = -1 if qual[1] == "-" else 1
        T = [q(s * R, a, Z0 + .34), q(s * R, b, Z0 + .30), q(s * (R - .62), b, Z0 + .03), q(s * (R - .50), a, Z0 + .03)]
        with p.cor("#4C463C"):
            p.poly("reboco_podre", T if normal_pol(np.array(T, float)) @ Z > 0 else T[::-1], desl=p.acaso())


def anel(p, pos, eixo="y", larg=.12, sobe=.11, mat="ferro", parafusos=True, sinal=1):
    """Flange da emenda por dentro do duto, em 'pos' do eixo; 'sinal' = para que lado a largura cresce."""
    a, b = sorted((pos, pos + sinal * larg))
    for (x0, x1, z0, z1, sem) in ((-R, -R + sobe, Z0, Z1, "x-"), (R - sobe, R, Z0, Z1, "x+"), (-R, R, Z1 - sobe, Z1, "z+"), (-R, R, Z0, Z0 + sobe * .45, "z-")):
        if eixo == "y":
            p.caixa(mat, x0, x1, a, b, z0, z1, 0, sem)
        else:
            p.caixa(mat, a, b, x0, x1, z0, z1, 0, sem.replace("x", "y"))
    if parafusos:
        m = (a + b) / 2
        for s in (-1, 1):
            for z in (1.2, 2.5, 3.8):
                c = (s * (R - sobe), m, z) if eixo == "y" else (m, s * (R - sobe), z)
                p.torno("cromado", [(.055, 0), (.04, .04), (0, .05)], c, (X if eixo == "y" else Y) * -s, 5)


@peca("duto_reto", "duto_fresta")
def duto_reto(p):
    """Trecho de 5 no eixo Z do Roblox; duto_fresta = chapa rasgada, o tijolo atrás com uma rachadura por onde vaza luz (LuzFresta) e um pedaço de forro pendurado."""
    b = p.chave == "duto_fresta"
    for a, c in ((-2.5, 0), (0, 2.5)):
        for q in ("x-", "x+", "piso", "teto"):
            if b and q == "x+" and a < 0:
                continue
            lado(p, q, a, c)
    anel(p, -2.5)
    anel(p, 2.5, sinal=-1, parafusos=False)
    anel(p, -.03, larg=.06, sobe=.06, mat="ferro", parafusos=False)
    if not b:
        return
    r = p.r
    fresta = [(-2.05, 2.05), (-1.62, 2.62), (-1.10, 2.44), (-.52, 2.95), (-.20, 2.60), (-.60, 2.18), (-1.05, 1.78), (-1.66, 1.92)]  # (y, z) do rasgo
    fora = [(-2.5, Z0), (0, Z0), (0, Z1), (-2.5, Z1)]
    with p.cor(ZINCO):
        V = [fora[0], fora[1], fora[2], fora[3], fora[0]] + [fresta[0]] + fresta[1:] + [fresta[0]]
        for i in KP.orelhas(V):
            P = [(R, *V[k]) for k in i]
            p.poly("metal_pintado", P if normal_pol(np.array(P, float)) @ -X > 0 else P[::-1])
        for (y0, z0), (y1, z1) in zip(fresta, fresta[1:] + fresta[:1]):  # beiços dobrados para dentro
            my, mz = (y0 + y1) / 2, (z0 + z1) / 2
            k = r.uniform(.10, .30)
            T = [(R, y0, z0), (R, y1, z1), (R - k, my + (my + 1.1) * .10, mz + (mz - 2.3) * .25)]
            p.poly("metal_pintado", T)
            p.poly("metal_pintado", T[::-1])
    with p.cor("#C9BFB0"):  # atrás do rasgo, a alvenaria do prédio: um nicho fechado, para quem olha de esguelha não ver o vão atrás da chapa
        a, b, y0, y1, z0, z1 = R, R + .24, -2.35, .1, 1.5, 3.2
        p.poly("tijolo", [(b, y0, z0), (b, y0, z1), (b, y1, z1), (b, y1, z0)])
        for y, n in ((y0, Y), (y1, -Y)):
            vira(p, "tijolo", [(a, y, z0), (b, y, z0), (b, y, z1), (a, y, z1)], n)
        for z, n in ((z0, Z), (z1, -Z)):
            vira(p, "tijolo", [(a, y0, z), (b, y0, z), (b, y1, z), (a, y1, z)], n)
    with p.como("LuzFresta"):  # e a luz da sala do outro lado, só pela rachadura do rejunte
        T = [(-1.92, 2.30, .010), (-1.60, 2.34, .028), (-1.52, 2.16, .034), (-1.16, 2.19, .050), (-1.06, 2.38, .044), (-.78, 2.40, .032), (-.70, 2.58, .022), (-.42, 2.60, .008)]
        for (y0, z0, a), (y1, z1, b) in zip(T, T[1:]):
            p.poly("luz", [(R + .225, y0, z0 - a), (R + .225, y0, z0 + a), (R + .225, y1, z1 + b), (R + .225, y1, z1 - b)])
    G = np.zeros((4, 7, 3))  # manta de forro caindo do teto
    for i in range(4):
        for j in range(7):
            u, v = i / 3, j / 6
            G[i, j] = (-1.75 + .95 * u + .08 * math.sin(6 * v), 1.1 + .35 * math.sin(3 * u + 2 * v) * v, Z1 - .02 - 2.1 * v * (.75 + .25 * math.sin(5 * u + 1)))
    with p.cor("#6A6252"):
        p.malha("lona", G, None, dupla=.02)


@peca("duto_curva")
def duto_curva(p):
    """Canto: aberto na frente (Roblox −Z) e no lado +X."""
    lado(p, "piso", -R, 2.5)
    lado(p, "teto", -R, 2.5)
    with p.cor(PISO):
        p.chao("metal_pintado", R, 2.5, -R, R, Z0)
    with p.cor(TETO):
        p.chao("metal_pintado", R, 2.5, -R, R, Z1, baixo=True)
    lado(p, "x-", -R + .9, 2.5)
    lado(p, "y-", -R + .9, 2.5, "x")
    with p.cor(ZINCO):  # canto cortado
        chapa(p, "metal_pintado", [(-R + .9, -R, Z0), (-R, -R + .9, Z0), (-R, -R + .9, Z1), (-R + .9, -R, Z1)], .03)
        vira(p, "metal_pintado", [(R, R, Z0), (R, 2.5, Z0), (R, 2.5, Z1), (R, R, Z1)], -X)
        vira(p, "metal_pintado", [(R, R, Z0), (2.5, R, Z0), (2.5, R, Z1), (R, R, Z1)], -Y)
    anel(p, 2.5, sinal=-1)
    anel(p, 2.5, "x", sinal=-1)


@peca("duto_t")
def duto_t(p):
    """Encontro de três dutos: reto no eixo Z do Roblox com ramal para +X; caixa de emenda e uma lanterna velha largada."""
    lado(p, "piso", -2.5, 2.5)
    lado(p, "teto", -2.5, 2.5)
    for a, c in ((-2.5, 0), (0, 2.5)):
        lado(p, "x-", a, c)
    with p.cor(PISO):
        p.chao("metal_pintado", R, 2.5, -R, R, Z0)
    with p.cor(TETO):
        p.chao("metal_pintado", R, 2.5, -R, R, Z1, baixo=True)
    with p.cor(ZINCO):
        for s in (-1, 1):
            vira(p, "metal_pintado", [(R, s * R, Z0), (R, s * 2.5, Z0), (R, s * 2.5, Z1), (R, s * R, Z1)], -X)
            vira(p, "metal_pintado", [(R, s * R, Z0), (2.5, s * R, Z0), (2.5, s * R, Z1), (R, s * R, Z1)], Y * -s)
    anel(p, -2.5)
    anel(p, 2.5, sinal=-1)
    anel(p, 2.5, "x", sinal=-1)
    p.caixa("ferro", -R, -R + .34, -.62, .62, 2.3, 3.5, .04, "x-")
    for y in (-.42, .42):
        for z in (2.46, 3.34):
            p.torno("cromado", [(.06, 0), (0, .05)], (-R + .34, y, z), X, 5)
    p.tubo("borracha", [(-R + .10, .0, 3.5), (-R + .12, .06, 4.2), (-R + .10, .3, Z1)], .06, 5, False)


@peca("duto_rampa")
def duto_rampa(p):
    """Trecho inclinado de 29 graus: 5 de comprido, cai 2,8 de trás (Roblox +Z, piso em y 2,8) para a frente (−Z, piso em y 0). Tem travessas no chão."""
    for a, c in ((-2.5, 0), (0, 2.5)):
        for q in ("x-", "x+", "piso", "teto"):
            lado(p, q, a, c)
    anel(p, -2.5)
    anel(p, 2.5, sinal=-1, parafusos=False)
    for y in (-1.6, -.5, .6, 1.7):
        p.caixa("ferro", -1.5, 1.5, y - .07, y + .07, Z0, Z0 + .09, 0, "z-")
    p.deforma("Fixo", lambda P: np.c_[P[:, 0], P[:, 1], P[:, 2] + 2.8 * (.5 - P[:, 1] / 5)])


@peca("duto_grade")
def duto_grade(p):
    """Boca do duto no vão 5 x 5 da parede (pivô vao): flange na parede, 2,5 de duto para trás e a Grade de venezianas (dobradiça x +2,2, z −0,58)."""
    for q in ("x-", "x+", "piso", "teto"):
        lado(p, q, -2.5, .42)  # até a flange
    anel(p, -2.5)
    m = "ferro"  # flange em volta do vão
    for x0, x1, z0, z1, sem in ((-2.98, -R, 0, 5.40, "y- z-"), (R, 2.98, 0, 5.40, "y- z-"), (-R, R, Z1, 5.40, "y- x- x+"), (-R, R, 0, Z0, "y- x- x+ z-")):
        p.caixa(m, x0, x1, .42, .60, z0, z1, .03, sem)
    for x, z in [(s * 2.72, z) for s in (-1, 1) for z in (.35, 1.7, 3.1, 4.6)] + [(x, 5.12) for x in (-1.5, 0, 1.5)]:
        p.torno("cromado", [(.08, 0), (.06, .05), (0, .07)], (x, .60, z), Y, 6)
    with p.como("Grade"):
        a, b, y0, y1 = -2.18, 2.18, .50, .68
        with p.cor("#9AA19A"):
            for x0, x1, z0, z1, sem in ((a, a + .30, .32, 4.68, ""), (b - .30, b, .32, 4.68, ""), (a + .30, b - .30, 4.38, 4.68, "x- x+"), (a + .30, b - .30, .32, .62, "x- x+")):
                p.caixa("metal_pintado", x0, x1, y0, y1, z0, z1, .02, sem)
            n = 11
            for i in range(n):  # venezianas viradas para baixo, com fresta entre elas
                z = .72 + (4.30 - .72) * i / (n - 1)
                with p.em(mov(0, .59, z), rot(X, 38 if i != 6 else 12)):
                    F = [(b - .30, .0, -.13), (a + .30, .0, -.13), (a + .30, .0, .13), (b - .30, .0, .13)]
                    p.poly("metal_pintado", F, veio=X)
                    p.poly("metal_pintado", [(x, y - .035, z_) for x, y, z_ in F[::-1]], veio=X)
                    p.poly("metal_pintado", [(b - .30, -.035, -.13), (a + .30, -.035, -.13), (a + .30, 0, -.13), (b - .30, 0, -.13)], veio=X)
                    p.poly("metal_pintado", [(b - .30, 0, .13), (a + .30, 0, .13), (a + .30, -.035, .13), (b - .30, -.035, .13)], veio=X)
        for z in (1.0, 4.0):
            p.torno(m, [(0, -.26), (.07, -.26), (.07, .26), (0, .26)], (2.20, .64, z), Z, 8)
        cano(p, m, [(-2.03, .68, 2.1), (-2.03, .90, 2.1), (-2.03, .90, 2.9), (-2.03, .68, 2.9)], .055, 6, .10, 2)


# ------------------------------------------------------------------------------------------------ passagem do 106 para o 107
VAO_S = [(-2.2, 0), (2.2, 0), (2.2, 7.5), (-2.2, 7.5)]


def so_dentro(p, laco, parte):
    """Guarda da parte só o que está dentro do laço convexo (o contrário de kit_paredes.fura)."""
    L = [vec(x, 0, z) for x, z in laco]
    c = np.mean(L, 0)
    for k in [k for k in p.g if k[0] == parte]:
        novo = []
        for q in p.g[k]:
            for a, b in zip(L, L[1:] + L[:1]):
                n = uni(np.cross(b - a, Y))
                n = n if np.dot(c - a, n) > 0 else -n
                q = q and KP.recorta(q, n, -np.dot(n, a), None)
            if q and np.linalg.norm(normal_pol(q[0])) > 1e-6:
                novo.append(q)
        p.g[k] = novo


def mural(p, L, A, z, y):
    """Mural estreito de cortiça preso no painel que corre; o recorte do meio está gasto de tanto puxar."""
    r, h, a = p.r, L / 2, A / 2
    with p.em(mov(0, y, z)):
        p.perfil("madeira_velha", [(h, 0, -a), (h, 0, a), (-h, 0, a), (-h, 0, -a)], [(0, 0), (0, .09), (.05, .12), (.17, .12), (.21, .09), (.21, 0)], Y, True)
        p.placa("lona", -h, h, -a, a, .04)
        pinos = []
        for i, (x, zz) in enumerate(((-1.25, 1.15), (.0, 1.25), (1.2, 1.05), (-1.1, -.15), (.15, .05), (1.3, -.25), (-1.3, -1.3), (.05, -1.25), (1.2, -1.4))):
            l, c = r.uniform(.8, 1.15), r.uniform(.85, 1.15)
            with p.em(mov(x + r.uniform(-.1, .1), .05 + .006 * (i % 4), zz), rot(Y, r.uniform(-11, 11))):
                G = [[(l / 2 - l * q / 3, .004 + .06 * abs(q / 1.5 - 1) ** 3 * (1 if j == 0 else .3), -c / 2 + c * j / 2) for j in range(3)] for q in range(4)]
                p.malha("papel_velho", G, None, True, desl=p.acaso())
                if i in (1, 4, 6):
                    p.placa("borracha", -l * .30, l * .30, -c * .05, c * .36, .016)
                p.torno("mogno", [(.04, 0), (.05, .05), (0, .08)], (0, .01, c * .40), Y, 6)
                pinos.append((x, .10, zz + c * .40))
        for i in (0, 2, 3, 5, 6):  # todos os fios vão dar no recorte do meio
            u, v = vec(*pinos[i]), vec(*pinos[4])
            with p.cor("#8A1A1A"):
                p.tubo("lona", [u, (u + v) / 2 - Z * .08, v], .014, 3, False)


def ombreira(p, y0, y1):
    """Batente cru do vão escondido: caibros e verga por dentro da parede."""
    m = "madeira_velha"
    for s in (-1, 1):
        a, b = sorted((s * 2.2, s * 2.42))
        p.caixa(m, a, b, y0, y1, 0, 7.7, .02, "z- z+ " + ("x+" if s > 0 else "x-"), veio=Z)
    p.caixa(m, -2.42, 2.42, y0, y1, 7.5, 7.7, .02, "z+ x- x+", veio=X)
    p.chao(m, -2.2, 2.2, y0, y1, .03, veio=X)


@peca("parede_quarto_passagem")
def parede_quarto_passagem(p):
    """Parede de quarto com porta disfarçada: o Painel (papel, rodapé e mural) recua 0,35 e corre 4,5 para o lado, por dentro da parede."""
    KP.ACAB["quarto"](p, 10, None)
    KP.fura(p, VAO_S, -1)
    ombreira(p, 0, .06)
    p.chao("madeira_velha", -2.2, 2.2, .06, KP.P0, 7.5, baixo=True)  # por cima do Painel, até a face do quarto
    with p.como("Painel"):
        KP.ACAB["quarto"](p, 10, None)
        so_dentro(p, VAO_S, "Painel")
        P0 = KP.P0
        for s in (-1, 1):
            a, b = sorted((s * 2.2, s * 2.2 - s * .10))
            p.caixa("madeira_velha", a, b, P0 - .16, P0 - .004, 0, 7.5, 0, "y+ z-", veio=Z)
        p.caixa("madeira_velha", -2.1, 2.1, P0 - .16, P0 - .004, 7.4, 7.5, 0, "y+ x- x+", veio=X)
        with p.em(rot(Z, 180)):
            p.placa("madeira_velha", -2.2, 2.2, 0, 7.5, -(P0 - .14), veio=Z)
        for z in (1.6, 5.9):  # travessas de trás e roldanas
            p.caixa("madeira_velha", -2.0, 2.0, P0 - .20, P0 - .14, z, z + .34, .01, "y+", veio=X)
        mural(p, 3.8, 3.7, 4.65, P0)


@peca("parede_quarto_rasgada")
def parede_quarto_rasgada(p):
    """O outro lado da passagem: papel rasgado de cima a baixo, reboco e ripas quebradas em volta do vão."""
    r, P0 = p.r, KP.P0
    KP.ACAB["quarto"](p, 10, None)
    KP.fura(p, VAO_S, -1)
    pontas = [(2.2, r.uniform(.6, 7.2), 1) for _ in range(7)] + [(-2.2, r.uniform(.6, 7.2), -1) for _ in range(7)] + [(r.uniform(-1.9, 1.9), 7.5, 0) for _ in range(5)]
    for x, z, s in pontas:  # rasgos em volta do vão
        k, w = r.uniform(.35, 1.05), r.uniform(.35, .85)
        T = [(x, z - w), (x, z + w), (x + s * k, z + r.uniform(-.3, .5))] if s else [(x - w, z), (x + w, z), (x + r.uniform(-.3, .3), z + k)]
        T = [(min(4.9, max(-4.9, a)), max(1.21, b)) for a, b in T]
        KP.fura(p, KP.fecho(T), .4)
    p.placa("reboco_podre", -3.5, 3.5, 0, 8.72, P0 - .05, [(-2.2, 2.2, 0, 7.5)])
    ombreira(p, 0, P0 - .10)
    z = .5
    while z < 7.4:  # ripas partidas nos dois lados
        for s in (-1, 1):
            if r.random() < .8:
                L = r.uniform(.10, .75)
                a, b = sorted((s * 2.45, s * (2.2 - L)))
                with p.em(mov(s * 2.4, 0, z), rot(Y, r.uniform(-5, 5)), rot(Z, r.uniform(-4, 4)), mov(-s * 2.4, 0, -z)):
                    p.caixa("madeira_velha", a, b, P0 - .16, P0 - .09, z, z + .17, 0, "", veio=X)
        z += .43
    for x0, z0, l, c, s in ((-2.9, 7.7, .9, 2.6, 1), (3.0, 6.3, .8, 2.0, -1), (.9, 8.1, 1.0, 1.5, 1)):  # papel pendurado
        G = np.zeros((4, 7, 3))
        for i in range(4):
            for j in range(7):
                u, v = i / 3 - .5, j / 6
                G[i, j] = (x0 + l * u * (1 - .45 * v) + s * .12 * v, P0 + .02 + .42 * math.sin(v * 2.4) * (.6 + .4 * u) + .05 * math.sin(5 * u), z0 - c * v + .16 * math.sin(7 * u) * v)
        p.malha("papel_velho", G, None, dupla=.015)


@peca("guarda_roupa_fundo")
def guarda_roupa_fundo(p):
    """O guarda-roupa do porão com Fundo falso: a folha de tábuas abre para o laboratório (dobradiça x −2,2, z +1,45). Casaco e cabides continuam na frente."""
    guarda_roupa(p)
    for k in [k for k in p.g if k[0] == "Corpo" and k[1] == "madeira_velha"]:
        p.g[k] = [q for q in p.g[k] if q[0][:, 1].max() > -1.38]
    m, vao = "madeira_velha", [(-2.2, 2.2, .72, 8.0)]
    with p.como("Corpo"):
        with p.em(rot(Z, 180)):
            p.placa(m, -2.44, 2.44, .28, 8.25, 1.5, vao, veio=Z)
        p.placa(m, -2.22, 2.22, .70, 8.02, -1.40, vao, veio=Z)
        for s in (-1, 1):
            vira(p, m, [(s * 2.2, -1.5, .72), (s * 2.2, -1.4, .72), (s * 2.2, -1.4, 8.0), (s * 2.2, -1.5, 8.0)], X * -s, veio=Z)
        vira(p, m, [(-2.2, -1.5, 8.0), (2.2, -1.5, 8.0), (2.2, -1.4, 8.0), (-2.2, -1.4, 8.0)], -Z)
        vira(p, m, [(-2.2, -1.5, .72), (2.2, -1.5, .72), (2.2, -1.4, .72), (-2.2, -1.4, .72)], Z)
    with p.como("Fundo"):
        r, n = p.r, 6
        for i in range(n):  # tábuas em pé, uma fresta entre elas
            a = -2.17 + 4.34 * i / n
            y = r.uniform(-.012, .012)
            p.caixa(m, a + .012, a + 4.34 / n - .012, -1.50 + y, -1.405 + y, .75, 7.97, 0, "", veio=Z)
        p.caixa("borracha", -2.16, 2.16, -1.47, -1.44, .76, 7.96, 0)  # atrás das frestas: fechado, não se vê o outro lado
        for z in (1.5, 4.1, 6.9):
            p.caixa(m, -2.05, 2.05, -1.60, -1.50, z, z + .42, .015, "y+", veio=X)
        for z in (1.71, 7.11):
            p.caixa("ferro", -2.20, -1.0, -1.64, -1.60, z - .09, z + .09, .01, "y+")
            p.torno("ferro", [(0, -.18), (.06, -.18), (.06, .18), (0, .18)], (-2.20, -1.58, z), Z, 7)
        cano(p, "ferro", [(1.75, -1.60, 3.9), (1.75, -1.84, 3.9), (1.75, -1.84, 4.7), (1.75, -1.60, 4.7)], .055, 6, .10, 2)


# ---------------------------------------------------------------------------------------- por onde ele rasteja
def sapato(p, x, y, giro, tom, e=1.0, pe=1, deitado=0):
    """Sapato social gasto (.9 de comprido): sola, salto e cabedal com a boca escura. pe = -1 esquerdo, 1 direito."""
    n = 7
    # comprimento, meia largura, altura do peito, desvio da curva do pé
    E_ = [(-.40, .115, .30, 0), (-.30, .135, .33, 0), (-.12, .125, .30, .01), (.05, .135, .235, .025), (.20, .160, .175, .035), (.35, .140, .135, .025), (.455, .060, .085, .01)]
    G = np.zeros((len(E_), n, 3))
    for i, (l, w, h, d) in enumerate(E_):
        for j in range(n):
            a = math.pi * j / (n - 1)
            G[i, j] = (pe * d + w * math.cos(a) * (1.0 if j in (0, n - 1) else 1.06), l, .07 + (h - .07) * math.sin(a) ** .72)
    with p.em(mov(x, y, 0), rot(Z, giro), rot(Y, deitado), mov(0, 0, .13 if deitado else 0), np.diag([e, e, e, 1.0])):
        with p.cor(tom):
            p.malha("couro", G)
            p.poly("couro", G[0][::-1])
            p.poly("couro", G[-1])
        borda = [(pe * d + s * w * 1.10, l) for s, ordem in ((1, E_), (-1, E_[::-1])) for l, w, _, d in ordem]
        m = len(E_)
        for i in range(m - 1):  # tampo da sola, estação por estação (o contorno é côncavo)
            p.poly("borracha", [(*borda[i], .072), (*borda[i + 1], .072), (*borda[2 * m - 2 - i], .072), (*borda[2 * m - 1 - i], .072)])
        for (a, b), (c, d) in zip(borda, borda[1:] + borda[:1]):
            z = 0 if b < -.12 and d < -.05 else .03
            p.poly("borracha", [(a, b, z), (c, d, z), (c, d, .072), (a, b, .072)])
        with p.cor("#15110F"):  # a boca, por dentro
            p.poly("couro", [(.075, -.10, .318), (.075, -.33, .345), (-.075, -.33, .345), (-.075, -.10, .318)])


@peca("armario_boca")
def armario_boca(p):
    """Armário de serviço atrás de uma porta de MANUTENÇÃO: tijolo arrombado por dentro, o túnel e os sapatos dos hóspedes em fila."""
    r, W, F, B, T, D = p.r, 3.35, 4.8, .2, -4.6, 9.0  # meia largura, frente, parede do fundo, fim do túnel, altura
    HX, HZ = 2.1, 5.2
    p.chao("cimento", -W, W, B, F + .12, 0, p.acaso())  # entra debaixo da soleira da porta
    with p.cor("#8C887E"):
        p.chao("concreto", -W, W, B, F, D, p.acaso(), True)
    for s in (-1, 1):  # paredes do lado: tijolo embaixo, reboco podre que caiu em cima
        q = lambda y, z, k=0.0: (s * (W - k), y, z)
        face = lambda mat, P: p.poly(mat, P if normal_pol(np.array(P, float)) @ (X * -s) > 0 else P[::-1], desl=p.acaso())
        with p.cor("#B59E92"):
            face("tijolo", [q(B, 0), q(F, 0), q(F, D), q(B, D)])
        ys = np.linspace(B, F, 8)
        zs = [r.uniform(2.6, 5.2) for _ in ys]
        d = p.acaso()
        for a, b, za, zb in zip(ys, ys[1:], zs, zs[1:]):
            P = [q(a, za, .05), q(b, zb, .05), q(b, D, .05), q(a, D, .05)]
            p.poly("reboco_podre", P if normal_pol(np.array(P, float)) @ (X * -s) > 0 else P[::-1], desl=d)
            L = [q(a, za, .05), q(b, zb, .05), q(b, zb, 0), q(a, za, 0)]
            p.poly("reboco_podre", L if normal_pol(np.array(L, float)) @ -Z > 0 else L[::-1], desl=d)
    with p.cor("#B59E92"):
        p.placa("tijolo", -W, W, 0, D, B, [(-HX, HX, 0, HZ)], p.acaso())
    # beira do rombo: tijolo por tijolo, uns para dentro, outros soltos
    with p.cor("#A98F82"):
        def tijolo(x, y, z, gz=0, gy=0, gx=0):
            with p.em(mov(x, y, z), rot(Z, gz), rot(Y, gy), rot(X, gx)):
                p.caixa("tijolo", -.40, .40, -.20, .20, -.14, .14, 0)
        for s in (-1, 1):
            z, k = .16, 0
            while z < HZ + .1:
                tijolo(s * (HX + r.uniform(-.30, .22) + (.12 if k % 2 else -.10)), B - r.uniform(.02, .20), z, r.uniform(-9, 9), r.uniform(-4, 4))
                z, k = z + .315, k + 1
        x = -HX + .2
        while x < HX:
            tijolo(x, B - r.uniform(.0, .2), HZ + r.uniform(-.34, .10), r.uniform(-8, 8), r.uniform(-16, 16))
            x += .72
        for x, y, z, gz, gy, gx in ((-2.5, .95, .15, 24, 0, 0), (-1.75, 1.25, .15, -38, 0, 0), (-2.2, .80, .42, 70, 9, 0), (2.45, .90, .15, -20, 0, 0), (1.85, 1.50, .22, 55, 0, 90), (2.6, 1.75, .15, 8, 0, 0), (2.35, 1.05, .44, -62, -8, 0),
                                    (-1.35, 2.15, .15, 12, 0, 0), (1.2, .75, .15, 80, 0, 0), (2.75, 2.6, .15, 41, 0, 0)):
            tijolo(x, y, z, gz, gy, gx)
    # monte de entulho dos dois lados da boca
    for s in (-1, 1):
        cx, n = s * 2.55, 9
        C, Q = (cx, B + .30, .46), []
        for j in range(n):
            a = math.pi * j / (n - 1)
            Q.append((cx + .95 * math.cos(a) * r.uniform(.8, 1.1), B + .02 + 1.25 * math.sin(a) * r.uniform(.8, 1.1), .012))
        for a, b in zip(Q, Q[1:]):
            P = [a, b, C]
            p.poly("reboco_podre", P if normal_pol(np.array(P, float)) @ Z > 0 else P[::-1], desl=p.acaso())
    # túnel: cavado à mão, apertando até o escuro
    nv, nu = 7, 9
    G = np.zeros((nv, nu, 3))
    BORDA = [(-1, 0), (-1, .4), (-1, .75), (-1, 1), (0, 1), (1, 1), (1, .75), (1, .4), (1, 0)]  # começa no retângulo do rombo: canto redondo deixaria fresta
    for i in range(nv):
        v = i / (nv - 1)
        hx, hz = (HX + .1) * (1 - .26 * v), (HZ + .1) * (1 - .24 * v)
        for j in range(nu):
            u = j / (nu - 1)
            if u < .34:
                x, z = -hx, hz * u / .34 * .86
            elif u > .66:
                x, z = hx, hz * (1 - u) / .34 * .86
            else:
                a = math.pi * (1 - (u - .34) / .32)
                x, z = hx * math.cos(a), hz * (.86 + .14 * math.sin(a))
            if i == 0:
                x, z = hx * BORDA[j][0], hz * BORDA[j][1]
            k = 0 if i == 0 else 1
            G[i, j] = (x + k * r.uniform(-.17, .17), B + .02 + (T - B) * v, max(0, z + (k * r.uniform(-.17, .17) if 0 < j < nu - 1 else 0)))
    with p.cor("#7C6A5E"):
        p.malha("tijolo", G)
    with p.cor("#5B5046"):
        for i in range(nv - 1):
            a, b = G[i], G[i + 1]
            p.poly("reboco_podre", [(b[0][0], b[0][1], 0), (b[-1][0], b[-1][1], 0), (a[-1][0], a[-1][1], 0), (a[0][0], a[0][1], 0)], desl=(.3 * i, .7))
    with p.cor("#050505"):
        p.placa("borracha", -HX, HX, 0, HZ, T + .02)
    # canos na parede da esquerda
    cano(p, "ferro", [(-W + .28, 4.1, 0), (-W + .28, 4.1, 6.4), (-W + .28, B + .3, 6.4), (-W + .28, B + .3, D)], .11, 7)
    cano(p, "ferrugem", [(-W + .24, 3.6, 0), (-W + .24, 3.6, D)], .08, 6)
    # os sapatos: seis pares virados para o buraco; o último é de criança; um pé caiu na boca do túnel
    y = 4.15
    for tom, e, g in (("#5A4A40", 1.0, 3), ("#3A2A26", .98, -4), ("#7A5A44", .94, 2), ("#2E2C2E", 1.02, -2), ("#8A4038", .90, 5)):
        for pe, dx in ((-1, -.17), (1, .17)):
            sapato(p, -2.35 + .02 * g, y + dx * 1.0, 90 + g + r.uniform(-3, 3), tom, e, pe)
        y -= .74
    for pe, dx in ((-1, -.12), (1, .12)):
        sapato(p, -1.55, 3.75 + dx, 90 + r.uniform(-4, 4), "#A8483C", .60, pe)
    sapato(p, -.75, -.55, 28, "#4A3A34", .98, 1, 78)
