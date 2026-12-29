"""lb_rua.py — a avenida: pista de 56, calçadas de 12, meio-fio, sarjeta, faixas gastas, remendos e bueiros.
Peça de rua: começa em (0, 0) andando para +y; o piso de colisão é a laje da região (z = 0), aqui só entram as calçadas (z = 0,5).
Medidas também usadas por tools/mapa/regiao1.py. Story: LASTBUS-CIDADE"""
from lb_util import *

MEIA, CALC, HC = 28.0, 12.0, .5        # meia pista, calçada, altura da calçada
RAIO, ANG = 220.0, 30.0                # curva padrão
ZA, ZF = .06, .10                      # asfalto e pintura acima da laje
AMAR, BRAN = "#D8A029", "#E4E1D6"


def eixo_reto(L):
    return lambda s: (0.0, s, 0.0)


def eixo_arco(R, lado=1, y0=0.0):
    """Arco para a direita (lado 1) ou esquerda (-1). s = comprimento andado; devolve x, y e o rumo (rad, + para a direita)."""
    def f(s):
        t = s / R
        return lado * R * (1 - math.cos(t)), y0 + R * math.sin(t), lado * t
    return f


def pt(f, s, u, z):
    x, y, h = f(s)
    return (x + u * math.cos(h), y - u * math.sin(h), z)


def faixa(p, mat, f, ss, us, zs, corte=None, uvw=None, ref=Z):
    """Tira ao longo do eixo f entre as distâncias ss, com perfil lateral us/zs. UV em metros de pista (u = lateral, v = andado)."""
    st = STUDS.get(mat, 10)
    for s0, s1 in zip(ss[:-1], ss[1:]):
        for (u0, z0), (u1, z1) in zip(zip(us[:-1], zs[:-1]), zip(us[1:], zs[1:])):
            P = [pt(f, s0, u0, z0), pt(f, s0, u1, z1), pt(f, s1, u1, z1), pt(f, s1, u0, z0)]
            if corte:
                P = corta(P, *corte)
                if len(P) < 3:
                    continue
                vira(p, mat, P, ref if abs(z1 - z0) < 1e-6 else (u1 - u0, 0, 1))
                continue
            if abs(z1 - z0) < 1e-6:
                U = np.array([(u0 / st, s0 / st), (u1 / st, s0 / st), (u1 / st, s1 / st), (u0 / st, s1 / st)])
                vira(p, mat, P, ref, uv=U)
            else:
                k = abs(z1 - z0) / st
                n = np.cross(vec(*P[1]) - vec(*P[0]), vec(*P[3]) - vec(*P[0]))
                p.poly(mat, P if uvw is None else P[::-1], uv=np.array([(s0 / st, 0), (s0 / st, k), (s1 / st, k), (s1 / st, 0)]) if uvw is None else np.array([(s1 / st, 0), (s1 / st, k), (s0 / st, k), (s0 / st, 0)]))


def rua(p, f, ss, cortes=(None, None), semente=0, abre=(None, None), marcas=True, calc=("calcada", "calcada"), marca_corte=None):
    """abre = (vãos à esquerda, vãos à direita): trechos [(s0, s1)] sem calçada (rua lateral ou entrada)."""
    r = random.Random(semente)
    L = ss[-1]
    corte = marca_corte
    faixa(p, "asfalto", f, ss, [-MEIA, -MEIA / 2, 0, MEIA / 2, MEIA], [ZA] * 5, corte)
    for lado, ab, mat in ((-1, abre[0], calc[0]), (1, abre[1], calc[1])):
        if ab == "tudo":
            continue
        sv = [s for s in ss] + [v for q in (ab or []) for v in q]
        sv = sorted(set(round(v, 4) for v in sv))
        for a, b in zip(sv[:-1], sv[1:]):
            m = (a + b) / 2
            if any(q[0] < m < q[1] for q in (ab or [])):
                with p.cor("#8F8B82"):
                    faixa(p, "cimento", f, [a, b], [lado * (MEIA - .2), lado * (MEIA + CALC)], [ZA + .02, ZA + .02], corte)
                continue
            w0, w1 = lado * (MEIA + .55), lado * (MEIA + CALC)
            u = [w0, w1] if lado > 0 else [w1, w0]
            faixa(p, mat, f, [a, b], u, [HC, HC], corte)
            with p.cor("#C4BFB2"):
                e = [lado * MEIA, lado * (MEIA + .55)]
                faixa(p, "cimento", f, [a, b], e if lado > 0 else e[::-1], [HC + .02] * 2, corte)
                P = [pt(f, a, lado * MEIA, 0), pt(f, b, lado * MEIA, 0), pt(f, b, lado * MEIA, HC + .02), pt(f, a, lado * MEIA, HC + .02)]
                P = corta(P, *corte) if corte else P
                if len(P) >= 3:
                    h = f(m)[2]
                    vira(p, "cimento", P, (-lado * math.cos(h), lado * math.sin(h), 0))
            with p.cor("#9A968C"):  # sarjeta
                e = [lado * (MEIA - 1.5), lado * MEIA]
                faixa(p, "cimento", f, [a, b], e if lado > 0 else e[::-1], [ZA + .025] * 2, corte)
            # colisão
            x, y, h = f(m)
            c = pt(f, m, lado * (MEIA + CALC / 2), 0)
            if not corte or corte[0] * c[0] + corte[1] * c[1] >= corte[2]:
                with p.em(mov(*c), rot(Z, -math.degrees(h))):
                    hl = (b - a) / 2 * (1 + lado * -1 * 0) + .4
                    p.solido(-CALC / 2, CALC / 2, -hl, hl, -1.5, HC, tipo="chao")
    if not marcas:
        return
    # faixa dupla amarela no meio e tracejado branco da borda, com falhas de desgaste
    s = 0.0
    while s < L - .1:
        t = min(L, s + r.uniform(5, 17))
        n = max(1, int((t - s) / 8) + (1 if f(L)[2] else 0) * 2)
        sq = list(np.linspace(s, t, n + 1))
        with p.cor(AMAR):
            for u in (-.75, .35):
                if r.random() > .12:
                    faixa(p, "pintura", f, sq, [u, u + .40], [ZF, ZF], corte)
        s = t + (r.uniform(.1, .7) if r.random() < .6 else 0)
    with p.cor(BRAN):
        for lado in (-1, 1):
            if abre[0 if lado < 0 else 1] == "tudo":
                continue
            s = 2.0
            while s < L - 5:
                if r.random() > .10:
                    u = lado * (MEIA - 8.0)
                    faixa(p, "pintura", f, [s, min(L, s + 5)], [u - .2, u + .2], [ZF, ZF], corte)
                s += 11
    # remendos, bueiro e bocas de lobo
    for _ in range(3):
        s, u, a, b = r.uniform(6, L - 10), r.uniform(-22, 16), r.uniform(3, 7), r.uniform(3, 9)
        with p.cor(r.choice(["#6E6E72", "#5C5B5E", "#8A8886"])):
            if not corte:
                faixa(p, "asfalto", f, [s, min(L - .5, s + b)], [u, u + a], [ZA + .02] * 2)
    if not corte:
        s, u = r.uniform(12, L - 12), r.choice([-12, 11])
        x, y, h = f(s)
        with p.em(mov(*pt(f, s, u, ZA)), rot(Z, -math.degrees(h))):
            p.torno("ferro", [(1.5, .0), (1.5, .06), (1.25, .07), (1.22, .03), (0, .03)], (0, 0, 0), Z, 16)
            for a in range(-3, 4):
                w = math.sqrt(max(0, 1.1 ** 2 - (a * .32) ** 2))
                bx(p, "ferro", -w, w, a * .32 - .06, a * .32 + .06, .03, .07, "z-")
        for lado in (-1, 1):
            if abre[0 if lado < 0 else 1]:
                continue
            s = r.uniform(18, L - 18)
            x, y, h = f(s)
            with p.em(mov(*pt(f, s, lado * MEIA, 0)), rot(Z, -math.degrees(h) + (90 if lado > 0 else -90))):
                with p.cor("#1A1917"):
                    vira(p, "liso", [(-2, .03, .08), (2, .03, .08), (2, .03, .42), (-2, .03, .42)], Y)
                with p.cor("#6A6A66"):
                    bx(p, "ferro", -2.2, 2.2, .1, 1.3, .06, .12, "z-")


@peca("rua_reta_a")
def reta_a(p):
    rua(p, eixo_reto(100), [0, 25, 50, 75, 100], semente=1)


@peca("rua_reta_b")
def reta_b(p):
    """Trecho com faixa de pedestres."""
    rua(p, eixo_reto(100), [0, 25, 50, 75, 100], semente=2, calc=("pedra_portuguesa", "calcada"))
    with p.cor(BRAN):
        for k in range(14):
            u = -26 + 4 * k
            if k not in (4, 9):
                p.caixa("pintura", u, u + 2.1, 44, 53, ZA, ZF, 0, "z-")


@peca("rua_reta_c")
def reta_c(p):
    rua(p, eixo_reto(100), [0, 25, 50, 75, 100], semente=9, calc=("calcada", "pedra_portuguesa"))


@peca("rua_entrada_d")
def entrada_d(p):
    """Trecho com a guia rebaixada à direita inteira (posto, mercado, rodoviária)."""
    rua(p, eixo_reto(100), [0, 25, 50, 75, 100], semente=4, abre=(None, [(8, 92)]))


@peca("rua_aberta_d")
def aberta_d(p):
    """Trecho sem calçada à direita: o pátio da rodoviária encosta na pista."""
    rua(p, eixo_reto(100), [0, 25, 50, 75, 100], semente=8, abre=(None, "tudo"))


@peca("rua_cruz")
def cruz(p):
    """Cruzamento: rua transversal de 36 que sai dos dois lados e some na curva do quarteirão."""
    rua(p, eixo_reto(100), [0, 25, 50, 75, 100], semente=6, abre=([(32, 68)], [(32, 68)]))
    for s in (-1, 1):
        x0, x1 = sorted((s * MEIA, s * 118))
        p.chao("asfalto", x0, x1, 36, 64, ZA + .03)
        for y0, y1 in ((32, 36), (64, 68)):
            p.chao("calcada", *sorted((s * 40, s * 118)), y0, y1, HC)
            with p.cor("#C4BFB2"):
                ye = 36 if y1 == 36 else 64
                vira(p, "cimento", [(s * 40, ye, 0), (s * 118, ye, 0), (s * 118, ye, HC), (s * 40, ye, HC)], (0, 1 if y1 == 36 else -1, 0))
                vira(p, "cimento", [(s * 40, y0, 0), (s * 40, y1, 0), (s * 40, y1, HC), (s * 40, y0, HC)], (-s, 0, 0))
            p.solido(*sorted((s * 40, s * 118)), y0, y1, -1.5, HC, tipo="chao")
        with p.cor(AMAR):
            for k in range(9):
                if k != 4:
                    p.chao("pintura", *sorted((s * (44 + 8 * k), s * (49 + 8 * k))), 49.8, 50.2, ZF + .02)


@peca("rua_curva")
def curva(p):
    """Curva de 30 graus para a direita (girada 180° vira a da esquerda)."""
    L = RAIO * math.radians(ANG)
    rua(p, eixo_arco(RAIO), list(np.linspace(0, L, 9)), semente=5)


@peca("rua_fork", "rua_juncao")
def fork(p):
    """Bifurcação: as duas curvas de 30 graus e 40 studs de reta, cortadas no meio, com o canteiro da ponta."""
    L = RAIO * math.radians(ANG)
    for lado in (-1, 1):
        g = eixo_arco(RAIO, lado)
        def f(s, g=g, lado=lado):
            if s <= L:
                return g(s)
            x, y, h = g(L)
            return x + (s - L) * math.sin(h), y + (s - L) * math.cos(h), h
        ss = list(np.linspace(0, L, 9)) + [L + 20, L + 40]
        rua(p, f, ss, semente=7 + lado, marca_corte=(lado, 0, 0), marcas=False)
        # contorno amarelo da faixa que segue para cada lado
        with p.cor(BRAN):
            for s0 in np.arange(4, L + 36, 11):
                faixa(p, "pintura", f, [s0, s0 + 5], [lado * (MEIA - 8) - .2, lado * (MEIA - 8) + .2], [ZF, ZF], (lado, 0, 0))
        with p.cor(AMAR):
            sq = list(np.linspace(26, L + 40, 14))
            faixa(p, "pintura", f, sq, [-.35, .15], [ZF, ZF], (lado, 0, .4))
        for k in range(3):  # setas no asfalto (na junção apontam para a rua única)
            s0 = 30 + 34 * k
            with p.cor(BRAN):
                u = lado * 13
                a, b, c = (s0, s0 + 7, s0 + 11) if p.chave == "rua_fork" else (s0 + 4, s0 + 11, s0)
                faixa(p, "pintura", f, [a, b], [u - .5, u + .5], [ZF, ZF], (lado, 0, 0))
                e = b if c > b else a
                vira(p, "pintura", [pt(f, e, u - 1.7, ZF), pt(f, e, u + 1.7, ZF), pt(f, c, u, ZF)], Z)
    with p.cor(AMAR):  # zebrado antes da ponta
        for k in range(7):
            y = 56 + 7.0 * k
            w = max(0, RAIO * (1 - math.cos(math.asin(min(1, y / RAIO))))) * .72
            if w > .8:
                for s in (-1, 1):
                    vira(p, "pintura", [(0, y + w * .9, ZF), (s * w, y, ZF), (s * w, y + 1.4, ZF), (0, y + w * .9 + 1.5, ZF)], Z)


@peca("chao_quadra")
def chao_quadra(p):
    """Miolo do quarteirão: terra batida com capim nas beiradas (100 x 100, no nível da laje)."""
    p.chao("terra", -50, 50, -50, 50, .02)
