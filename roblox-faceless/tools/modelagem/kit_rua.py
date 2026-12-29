"""kit_rua.py — o lado de fora da rampa de saída: poste, árvores mortas, muro com grade e o letreiro do hotel.
Frente = +y (Roblox −Z). Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *
from kit_util import *

CASCA = "#7A6E66"


def ramo(p, base, d, comp, r0, nivel, fim=3, quebrado=False):
    """Galho torto e afinando; os filhos saem mais para a ponta. Quebrado = toco com a ponta aberta."""
    r, n = p.r, (7, 6, 5, 4)[nivel]
    d, C, D = uni(d), [np.asarray(base, float)], []
    for i in range(n):
        puxa = np.array([0, 0, .16 if nivel else .05])
        d = uni(d + np.array([r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, .7)]) * (.12, .20, .25, .28)[nivel] + puxa * (r.random() - .15))
        D.append(d)
        C.append(C[-1] + d * comp / n * (1.15 - .3 * r.random()))
    ponta = .62 if quebrado else (.20, .30, .24, .30)[nivel]
    raios = [r0 * (1 - (1 - ponta) * (i / n) ** .8) * (1 + .10 * r.gauss(0, 1) * (nivel < 2)) for i in range(n + 1)]
    if nivel == 0:
        raios[0], raios[1] = r0 * 1.55, r0 * 1.12
    p.tubo("madeira_velha", C, r0, (9, 6, 5, 3)[nivel], quebrado or nivel == 0, raios=raios)
    if quebrado:  # lascas na ponta
        for k in range(3):
            a = 2 * math.pi * k / 3 + r.random()
            q = C[-1] + np.array([math.cos(a), math.sin(a), 0]) * raios[-1] * .55
            p.tubo("madeira_velha", [q - D[-1] * .1, q + D[-1] * (.25 + .4 * r.random())], raios[-1] * .35, 3, False, raios=[raios[-1] * .35, .01])
        return
    if nivel == fim:
        return
    filhos = (8, 5, 3)[nivel]
    giro = r.random() * 6.28
    for k in range(filhos):
        t = (.40 if nivel == 0 else .28) + (.98 - (.40 if nivel == 0 else .28)) * (k + .5 * r.random()) / filhos
        i = min(n - 1, int(t * n))
        q = C[i] + (C[i + 1] - C[i]) * (t * n - i)
        giro += 2.4 + r.gauss(0, .35)
        e = D[i]
        u = uni(np.cross(e, Z if abs(e[2]) < .9 else X))
        v = np.cross(e, u)
        ab = math.radians(r.uniform(38, 66) if nivel < 2 else r.uniform(25, 60))
        f = e * math.cos(ab) + (u * math.cos(giro) + v * math.sin(giro)) * math.sin(ab)
        c = comp * (.62, .52, .50)[nivel] * (1.15 - .55 * t) * r.uniform(.8, 1.15) * (.5 if nivel == 0 and k in (1, 4) else 1)
        ramo(p, q, f, c, raios[i] * (.50, .52, .55)[nivel], nivel + 1, fim, nivel == 0 and k in (1, 4))


@peca("arvore_morta", "arvore_morta_b")
def arvore_morta(p):
    """Árvore seca de verdade: raízes saltadas, tronco torcido, galhos quebrados e pontas finas."""
    b = p.chave.endswith("_b")
    with p.cor(CASCA):
        ramo(p, (0, 0, -.1), (.10 if b else -.06, .05, 1), 11.5 if b else 13.5, .62 if b else .74, 0)
        for k in range(6):
            a = 2 * math.pi * k / 6 + p.r.uniform(-.3, .3)
            c = p.r.uniform(1.6, 2.7)
            pts = [(math.cos(a + .15 * j * (-1) ** k) * x * c, math.sin(a + .15 * j * (-1) ** k) * x * c, z) for j, (x, z) in enumerate(((.12, 1.15), (.34, .50), (.62, .16), (.85, .02), (1.0, -.10)))]
            p.tubo("madeira_velha", pts, .4, 6, False, raios=[.36, .34, .25, .16, .07])


@peca("poste_rua")
def poste_rua(p):
    """Poste de ferro fundido: base em sino, fuste canelado, braço em voluta e lanterna de sino com vidro sujo."""
    F = "ferro"
    p.torno(F, [(.95, 0), (.95, .22), (.80, .32), (.74, .75), (.52, 1.15), (.44, 1.75), (.50, 1.88), (.50, 2.02), (.36, 2.15)], (0, 0, 0), Z, 16, ondas=None)
    p.torno(F, [(.34, 2.1), (.31, 6.0), (.27, 10.4), (.23, 14.2)], (0, 0, 0), Z, 12)
    for k in range(8):  # caneluras em relevo
        a = 2 * math.pi * k / 8
        p.tubo(F, [(math.cos(a) * .335, math.sin(a) * .335, 2.2), (math.cos(a) * .27, math.sin(a) * .27, 10.2)], .035, 4, False)
    for z, r in ((6.1, .42), (10.5, .38), (14.2, .34)):
        p.torno(F, [(r * .72, z - .16), (r, z - .06), (r, z + .06), (r * .72, z + .16)], (0, 0, 0), Z, 12)
    p.torno(F, [(.20, 14.3), (.24, 14.55), (.12, 14.8), (.17, 14.95), (.05, 15.5), (0, 15.6)], (0, 0, 0), Z, 10)
    a = np.linspace(math.pi, .12, 13)
    braco = [(0, 0, 12.4)] + [(1.62 + 1.62 * math.cos(t), 0, 13.5 + 1.15 * math.sin(t)) for t in a]
    p.tubo(F, braco, .12, 8)
    v = np.linspace(0, 3.6 * math.pi, 26)  # voluta que segura o braço
    p.tubo(F, [(.92 + (.62 - .15 * t / math.pi) * math.cos(t + 2.6), 0, 13.25 + (.62 - .15 * t / math.pi) * math.sin(t + 2.6)) for t in v], .055, 5)
    x, z = 3.24, 13.62
    p.torno(F, [(.07, z + .02), (.14, z - .12), (.20, z - .3), (.34, z - .42), (.78, z - .82), (1.02, z - 1.25), (1.06, z - 1.36), (.98, z - 1.36), (.74, z - .92), (.30, z - .55), (0, z - .5)], (x, 0, 0), Z, 16)
    with p.como("LuzVidro"):
        p.torno("luz", [(0, z - 1.92), (.30, z - 1.84), (.48, z - 1.62), (.52, z - 1.36), (.40, z - 1.0), (.2, z - .72)], (x, 0, 0), Z, 12)
    for k in range(4):  # gaiola do globo
        b = math.pi / 4 + k * math.pi / 2
        p.tubo(F, [(x + math.cos(b) * q, math.sin(b) * q, h) for q, h in ((.62, z - 1.34), (.60, z - 1.66), (.40, z - 1.94), (0, z - 2.04))], .025, 4, False)
    with p.cor("#8E8A80"):  # aviso colado, meio rasgado
        p.placa("papel_velho", -.30, .30, 4.3, 5.3, .345)


@peca("muro_rua_10")
def muro_rua(p):
    """Muro baixo de tijolo com pilar, capa de pedra e grade de ferro com lanças (uma torta, uma faltando)."""
    p.caixa("tijolo", -5, 5, -.42, .42, 0, 2.5, .03, "z-")
    p.caixa("concreto", -5, 5, -.60, .60, 2.5, 2.78, .07)
    p.caixa("concreto", -5, 5, -.52, .52, 0, .42, .06, "z-")
    p.caixa("tijolo", -5, -3.7, -.68, .68, 0, 6.5, .04, "z-")
    p.caixa("concreto", -5, -3.62, -.80, .80, 6.5, 6.85, .10)
    p.torno("concreto", [(.52, 6.85), (.30, 7.0), (.22, 7.12), (.42, 7.3), (.50, 7.55), (.42, 7.8), (.2, 7.96), (0, 8.0)], (-4.35, 0, 0), Z, 12)
    for z in (3.25, 5.7):
        p.caixa("ferro", -3.7, 5, -.07, .07, z, z + .16, .02)
    for i in range(12):
        if i == 7:
            continue
        x = -3.3 + i * .72
        torto = .55 if i == 6 else p.r.gauss(0, .015)
        topo = 6.9 + p.r.gauss(0, .03)
        pts = [(x, 0, 2.76), (x, 0, 4.4), (x + torto * .5, 0, 5.7), (x + torto, abs(torto) * .3, topo)]
        p.tubo("ferro", pts, .065, 6, False)
        p.torno("ferro", [(.065, 0), (.15, .10), (.12, .22), (0, .62)], (x + torto, abs(torto) * .3, topo - .02), Z, 6)
        p.torno("ferro", [(.065, -.10), (.12, 0), (.065, .10)], (x, 0, 4.5), Z, 6)
    for k in range(26):  # folhas presas no pé
        x, y = p.r.uniform(-3.5, 4.9), p.r.uniform(.55, 1.25)
        t = p.r.uniform(.16, .30)
        with p.em(mov(x, y, .05 + .12 * p.r.random()), rot(Z, p.r.uniform(0, 360)), rot(X, p.r.uniform(-35, 35))):
            p.poly("folha_seca", [(-t, -t * .6, 0), (t, -t * .6, .02), (t, t * .6, 0), (-t, t * .6, .03)], None, [(0, 0), (1, 0), (1, 1), (0, 1)])


def traco(c):
    """Letra de néon: lista de caminhos (x, z) numa altura 1; devolve (largura, caminhos)."""
    def arc(cx, cz, rx, rz, a0, a1, n=9):
        return [(cx + rx * math.cos(a), cz + rz * math.sin(a)) for a in np.radians(np.linspace(a0, a1, n))]
    if c == "B":
        return .56, [[(0, 0), (0, 1), (.28, 1)] + arc(.28, .77, .23, .23, 90, -90) + [(.02, .54)], [(.28, .54)] + arc(.29, .27, .27, .27, 90, -90) + [(.02, 0)]]
    if c == "L":
        return .48, [[(0, 1), (0, 0), (.48, 0)]]
    if c == "A":
        return .66, [[(0, 0), (.33, 1), (.66, 0)], [(.13, .34), (.53, .34)]]
    if c == "C":
        return .62, [arc(.36, .5, .36, .5, 48, 312, 16)]
    if c == "K":
        return .58, [[(0, 1), (0, 0)], [(.56, 1), (.03, .42)], [(.20, .60), (.58, 0)]]
    if c == "W":
        return .92, [[(0, 1), (.22, 0), (.46, .74), (.70, 0), (.92, 1)]]
    if c == "O":
        return .74, [arc(.37, .5, .37, .5, 100, 440, 20)]
    if c == "D":
        return .62, [[(0, 0), (0, 1), (.20, 1)] + arc(.20, .5, .42, .5, 90, -90, 12) + [(.02, 0)]]
    if c == "H":
        return .58, [[(0, 0), (0, 1)], [(.58, 0), (.58, 1)], [(0, .5), (.58, .5)]]
    if c == "T":
        return .56, [[(0, 1), (.56, 1)], [(.28, 1), (.28, 0)]]
    if c == "E":
        return .48, [[(.48, 1), (0, 1), (0, 0), (.48, 0)], [(0, .52), (.40, .52)]]


def neon(p, texto, cx, z, larg, alt, y, r, apagadas=()):
    esp = .20
    L = sum(traco(c)[0] + esp for c in texto) - esp
    x = cx + L * larg / 2  # quem lê está em +y olhando para −y: o texto corre de +x para −x
    for i, c in enumerate(texto):
        w, cs = traco(c)
        for pts in cs:
            q = [(x - a * larg, y, z + b * alt) for a, b in pts]
            with p.como("Fixo" if i in apagadas else "LuzNeon"):
                p.tubo("vidro_sujo" if i in apagadas else "luz", q, r, 6)
            for e in (q[0], q[-1]):
                p.torno("porcelana", [(r * 1.5, -.16), (r * 1.5, .02), (0, .03)], e, Y, 6)
        x -= (w + esp) * larg


@peca("letreiro_rua")
def letreiro_rua(p):
    """Letreiro de beira de estrada: dois postes, caixa de chapa esmaltada vinho, HOTEL em relevo, BLACKWOOD em néon (o W queimou),
    seta com lâmpadas e a caixinha de vagas (o texto é do jogo: SurfaceGui na face Tela)."""
    for x in (-4.6, 4.6):
        p.torno("ferro", [(.55, 0), (.55, .18), (.30, .26), (.24, .5), (.24, 13.4), (.30, 13.5), (0, 13.75)], (x, 0, 0), Z, 12)
        p.tubo("ferro", [(x, -.1, 3.2), (x * .55, -.1, .1)], .09, 6)
    for z in (4.75, 6.35, 12.35):
        p.tubo("ferro", [(-4.6, -.25, z), (4.6, -.25, z)], .10, 6)
    pts = [(math.copysign(5.4 + 1.1 * math.cos(a) * (1 if s else 0), 1) * k, 9.35 + 2.75 * math.sin(a)) for s, k, faixa in ((1, 1, np.linspace(-math.pi / 2, math.pi / 2, 11)), (1, -1, np.linspace(math.pi / 2, -math.pi / 2, 11))) for a in faixa]
    with p.cor("#6A2430"):
        prisma_xz(p, "metal_pintado", pts, -.30, .34)
    with p.cor("#C9A25A"):  # friso
        p.tubo("metal_pintado", [(x, .36, z) for x, z in pts], .10, 6, fechado=True)
    with p.cor("#D8C9A0"):
        esp, alt, x = .42, 1.15, 0
        L = sum(traco(c)[0] for c in "HOTEL") * alt + 4 * esp
        x = L / 2
        for c in "HOTEL":
            w, cs = traco(c)
            for q in cs:
                p.tubo("metal_pintado", [(x - a * alt, .36, 10.45 + b * alt) for a, b in q], .115, 6)
            x -= w * alt + esp
    neon(p, "BLACKWOOD", 0, 7.62, 1.42, 2.1, .62, .085, apagadas=(5,))
    for k in range(9):  # lâmpadas da borda de baixo
        x = -4.4 + k * 1.1
        p.torno("ferro", [(.13, 0), (.13, .10), (.09, .12)], (x, .34, 7.0), Y, 8)
        if k in (2, 7):
            continue
        with p.como("LuzNeon"):
            p.torno("luz", [(.09, .10), (.12, .22), (.08, .33), (0, .36)], (x, .34, 7.0), Y, 8)
    p.caixa("ferro", -2.5, 2.5, -.28, .30, 4.65, 6.25, .06)
    with p.como("LuzVagas"):
        p.placa("luz", -2.3, 2.3, 4.82, 6.08, .315)
    with p.cor("#C9A25A"):
        for z in (4.76, 6.14):
            p.caixa("metal_pintado", -2.42, 2.42, .28, .40, z - .05, z + .05, .02)


def prisma_xz(p, mat, pts, y0, y1):
    """Chapa grossa de contorno (x, z): frente, costas e borda."""
    P = np.array(pts, float)
    if np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]) < 0:
        P = P[::-1]
    F = [(x, y1, z) for x, z in P]
    p.tampa(mat, F, Y)
    p.tampa(mat, [(x, y0, z) for x, z in P], -Y)
    n = len(P)
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]
        t = b - a
        p.poly(mat, [(a[0], y1, a[1]), (b[0], y1, b[1]), (b[0], y0, b[1]), (a[0], y0, a[1])], (t[1], 0, -t[0]))
