"""lb_estrada.py — a estrada fora da cidade: asfalto comido nas beiradas, acostamento de terra, trevo e entradas. Mesma largura útil da avenida (56).
Peça de rua: começa em (0, 0) andando para +y; o piso de colisão é a laje da região (z = 0). Story: LASTBUS-ROCA"""
from lb_rua import *

ZT, ZR, ZP = .04, .08, .115            # terra, asfalto e pintura acima da laje

# meia = meio asfalto; acost = o que vem até a beira; borda = o quanto a beirada do asfalto é comida
ESTILO = {
    "rur": dict(meia=18.6, borda=1.0, acost="terra", tom_ac=None, tom_trilho="#D8B7A4", asf="#C9C2BC", linha=16.9),
}


def tira(p, mat, f, ss, us, z, corte=None):
    """Faixa deitada entre as distâncias ss; us(s) devolve as posições laterais (mesma quantidade sempre). UV = metros de pista."""
    st = STUDS.get(mat, 10)
    U = [us(s) for s in ss]
    for (s0, a), (s1, b) in zip(zip(ss[:-1], U[:-1]), zip(ss[1:], U[1:])):
        for k in range(len(a) - 1):
            P = [pt(f, s0, a[k], z), pt(f, s0, a[k + 1], z), pt(f, s1, b[k + 1], z), pt(f, s1, b[k], z)]
            if corte:
                P = corta(P, *corte)
                if len(P) >= 3:
                    vira(p, mat, P, Z)
            else:
                vira(p, mat, P, Z, uv=np.array([(a[k] / st, s0 / st), (a[k + 1] / st, s0 / st), (b[k + 1] / st, s1 / st), (b[k] / st, s1 / st)]))


def comida(r, passo=5.0, quanto=1.0, fase=0.0):
    """Beirada irregular do asfalto que emenda entre peças: nas pontas (múltiplos de 100) o desvio é sempre zero."""
    A = [(r.uniform(.5, 1), r.uniform(0, 6.28), k) for k in (3, 5, 8, 13)]
    return lambda s, L: quanto * min(1, s / 6, (L - s) / 6) * sum(a * math.sin(w + 2 * math.pi * k * s / 100 + fase) for a, w, k in A) / 2


def pista(p, f, L, estilo="rur", semente=0, corte=None, abre=(False, False), marcas=True, tracejada=False, ss=None, remendos=4):
    """abre = (esquerda, direita): a terra vai até a cerca (40) em vez de parar em 28,5 (entrada de fazenda, pátio)."""
    E = ESTILO[estilo]
    r = random.Random(semente)
    ss = ss or list(np.linspace(0, L, max(2, int(round(L / 5)) + 1)))
    be, bd = comida(r, quanto=E["borda"]), comida(r, quanto=E["borda"])
    te, td = comida(r, quanto=1.5), comida(r, quanto=1.5)
    with p.cor(E["tom_ac"]) if E["tom_ac"] else p.como(p.parte):
        for lado, t, ab in ((-1, te, abre[0]), (1, td, abre[1])):
            fora = lambda s, t=t, ab=ab: 40.4 if ab else 28.8 + .7 * t(s, L)
            tira(p, E["acost"], f, ss[::2] if len(ss) > 6 else ss, (lambda s: [15.0, fora(s)]) if lado > 0 else (lambda s: [-fora(s), -15.0]), ZT, corte)
    with p.cor(E["tom_trilho"]):                       # trilho de pneu no acostamento
        for lado in (-1, 1):
            for u in (21.4, 25.4):
                g = comida(r, quanto=.7)
                tira(p, E["acost"], f, ss[::2] if len(ss) > 6 else ss, lambda s: [lado * u + g(s, L) - .55, lado * u + g(s, L) + .55], ZT + .015, corte)
    m = E["meia"]
    with p.cor(E["asf"]):
        tira(p, "asfalto", f, ss, lambda s: [-m + be(s, L), -m / 2, 0, m / 2, m + bd(s, L)], ZR, corte)
    if not corte:
        for _ in range(remendos):                      # remendo de piche e buraco raso
            s, u, a, b = r.uniform(5, L - 14), r.uniform(-15, 10), r.uniform(2.5, 6), r.uniform(3, 9)
            with p.cor(r.choice(["#8E8882", "#A79F97", "#7C7671"])):
                tira(p, "asfalto", f, [s, min(L - .5, s + b)], lambda s: [u, u + a], ZR + .014)
        for _ in range(3):                             # terra que o vento jogou na pista
            s, u, w = r.uniform(8, L - 22), r.choice([-1, 1]) * r.uniform(12, 17), r.uniform(2, 4.5)
            n = 7
            Q = [s + 13 * k / n for k in range(n + 1)]
            larg = lambda q, s=s, w=w: w * math.sin(math.pi * min(1, max(0, (q - s) / 13))) ** .7
            tira(p, "terra", f, Q, lambda q: [u - larg(q) * .5, u + larg(q) * .5], ZR + .02)
    if not marcas:
        return
    with p.cor(AMAR):
        s = 0.0
        if tracejada:
            while s < L - 2:
                tira(p, "pintura", f, [s + 1.5, min(L, s + 5.5), min(L, s + 8.5)] if s + 8.5 <= L else [s + 1.5, L], lambda q: [-.25, .25], ZP, corte)
                s += 14.2857
        else:
            while s < L - .1:
                t = min(L, s + r.uniform(8, 21))
                sq = [q for q in ss if s < q < t]
                for u in (-.72, .32):
                    if r.random() > .10:
                        tira(p, "pintura", f, [s, *sq, t], lambda q: [u, u + .40], ZP, corte)
                s = t + (r.uniform(.2, .9) if r.random() < .6 else 0)
    with p.cor(BRAN):
        for lado in (-1, 1):
            if abre[0 if lado < 0 else 1]:
                continue
            s = 0.0
            while s < L - .1:
                t = min(L, s + r.uniform(7, 19))
                sq = [q for q in ss if s < q < t]
                if r.random() > .14:
                    u = lado * E["linha"]
                    tira(p, "pintura", f, [s, *sq, t], lambda q: [u - .2, u + .2], ZP, corte)
                s = t + r.uniform(0, 1.2)


def _curva(estilo):
    L = RAIO * math.radians(ANG)
    return lambda p: pista(p, eixo_arco(RAIO), L, estilo, 5, ss=list(np.linspace(0, L, 13)), remendos=3)


def _trevo(estilo):
    """Bifurcação ou junção: as duas curvas de 30 graus e 40 studs de reta cortadas no meio, com zebrado e setas."""
    def faz(p):
        L = RAIO * math.radians(ANG)
        E = ESTILO[estilo]
        for lado in (-1, 1):
            g = eixo_arco(RAIO, lado)
            def f(s, g=g, lado=lado):
                if s <= L:
                    return g(s)
                x, y, h = g(L)
                return x + (s - L) * math.sin(h), y + (s - L) * math.cos(h), h
            ss = list(np.linspace(0, L, 13)) + [L + 13, L + 27, L + 40]
            c = (lado, 0, 0)
            pista(p, f, L + 40, estilo, 7 + lado, corte=c, marcas=False, ss=ss)
            with p.cor(BRAN):
                u = lado * E["linha"]
                tira(p, "pintura", f, ss, lambda s: [u - .2, u + .2], ZP, c)
                for k in range(3):                     # setas (na junção apontam para a rua única)
                    s0, w = 34 + 32 * k, lado * 8.4
                    a, b, q = (s0, s0 + 7, s0 + 11) if p.chave.endswith("fork") else (s0 + 4, s0 + 11, s0)
                    tira(p, "pintura", f, [a, b], lambda s: [w - .45, w + .45], ZP, c)
                    e = b if q > b else a
                    vira(p, "pintura", [pt(f, e, w - 1.6, ZP), pt(f, e, w + 1.6, ZP), pt(f, q, w, ZP)], Z)
            with p.cor(AMAR):
                tira(p, "pintura", f, list(np.linspace(0, L + 40, 16)), lambda s: [-.35, .10], ZP, (lado, 0, .4))
        with p.cor(AMAR):
            for k in range(7):
                y = 56 + 7.0 * k
                w = max(0, RAIO * (1 - math.cos(math.asin(min(1, y / RAIO))))) * .72
                if w > .8:
                    for s in (-1, 1):
                        vira(p, "pintura", [(0, y + w * .9, ZP), (s * w, y, ZP), (s * w, y + 1.4, ZP), (0, y + w * .9 + 1.5, ZP)], Z)
    return faz


for _e in ESTILO:
    PECAS[_e + "_reta_a"] = (lambda e: lambda p: pista(p, eixo_reto(100), 100, e, 1))(_e)
    PECAS[_e + "_reta_b"] = (lambda e: lambda p: pista(p, eixo_reto(100), 100, e, 2, tracejada=True))(_e)
    PECAS[_e + "_reta_c"] = (lambda e: lambda p: pista(p, eixo_reto(100), 100, e, 9, tracejada=True, remendos=7))(_e)
    PECAS[_e + "_entrada_d"] = (lambda e: lambda p: pista(p, eixo_reto(100), 100, e, 4, abre=(False, True), tracejada=True))(_e)
    PECAS[_e + "_curva"] = _curva(_e)
    PECAS[_e + "_fork"] = PECAS[_e + "_juncao"] = _trevo(_e)


@peca("rur_ponte")
def rur_ponte(p):
    """Pontilhão de concreto sobre o Córrego do Sapo, cheio até a boca. Muretas dos dois lados; a água passa rente (só desenho, o piso é a laje)."""
    f = eixo_reto(100)
    pista(p, f, 100, "rur", 12, tracejada=True, remendos=2)
    with p.cor("#B9B4A8"):
        p.chao("concreto", -28.6, 28.6, 26, 74, ZT + .03)
    with p.cor("#C9C2BC"):
        p.chao("asfalto", -18.6, 18.6, 26, 74, ZR + .03)
    with p.cor(AMAR):
        for k in range(4):
            p.chao("pintura", -.25, .25, 29 + 12 * k, 36 + 12 * k, ZP + .03)
    for s in (-1, 1):
        with p.cor("#C6C1B5"):
            a, b = sorted((s * 27.4, s * 29.0))
            bx(p, "concreto", a, b, 24, 76, 0, 1.1, "z-", .08)
            for k in range(9):
                y = 26 + 6 * k
                bx(p, "concreto", *sorted((s * 27.7, s * 28.7)), y - .6, y + .6, 1.1, 3.4, "z-", .06)
            bx(p, "concreto", a, b, 24, 76, 3.4, 4.2, "", .08)
            for y in (24, 76):
                bx(p, "concreto", *sorted((s * 27.0, s * 29.4)), y - 1.1, y + 1.1, 0, 5.0, "z-", .10)
        with p.cor("#F2B705"):
            for y, n in ((22.88, -Y), (77.12, Y)):
                vira(p, "metal_pintado", [(s * 28.2 - .8, y, 1.4), (s * 28.2 + .8, y, 1.4), (s * 28.2 + .8, y, 4.4), (s * 28.2 - .8, y, 4.4)], n)
        p.solido(*sorted((s * 27.2, s * 29.2)), 23, 77, 0, 5)
    r = random.Random(3)
    for s in (-1, 1):                                  # o córrego: água barrenta entre barrancos baixos
        xs = [29.2, 40, 60, 84, 110, 140]
        meio = [50 + 5 * math.sin(k * 1.1 + s) * (k > 0) for k in range(6)]
        larg = [19, 17, 15, 17, 15, 16]
        for k in range(5):
            x0, x1 = s * xs[k], s * xs[k + 1]
            A = [(x0, meio[k] - larg[k]), (x1, meio[k + 1] - larg[k + 1]), (x1, meio[k + 1] + larg[k + 1]), (x0, meio[k] + larg[k])]
            vira(p, "agua", [(x, y, .10) for x, y in A], Z)
            for t in (-1, 1):
                B = [(x0, meio[k] + t * larg[k]), (x1, meio[k + 1] + t * larg[k + 1])]
                vira(p, "terra", [(B[0][0], B[0][1] - t * 1.2, .06), (B[1][0], B[1][1] - t * 1.2, .06), (B[1][0], B[1][1] + t * 1.6, .55), (B[0][0], B[0][1] + t * 1.6, .55)], (0, -t, 1))
                vira(p, "capim", [(B[0][0], B[0][1] + t * 1.6, .55), (B[1][0], B[1][1] + t * 1.6, .55), (B[1][0], B[1][1] + t * 5.4, .0), (B[0][0], B[0][1] + t * 5.4, .0)], (0, t, 2))


# ------------------------------------------------------------------------------------------------ beira das curvas e do trevo (mesma posição da peça de rua)
def beira_eixo(p, f, L, lado, sem=None, denso=1.0):
    """Cerca de arame a 39,5 do eixo, capim alto e moitas entre ela e a pista, seguindo um eixo curvo."""
    import lb_rural as RU
    r = p.r
    pos = lambda s, u: pt(f, s, u, 0)
    a, b = pos(0, lado * 39.5), pos(L, lado * 39.5)
    comp = sum(math.dist(pos(L * k / 20, lado * 39.5), pos(L * (k + 1) / 20, lado * 39.5)) for k in range(20))
    n = max(2, int(round(comp / 8.4)))
    P = [pos(L * k / n, lado * 39.5) for k in range(n + 1)]
    for k, (x, y, _) in enumerate(P[:-1]):
        RU.mourao(p, x, y, r.uniform(4.6, 5.3), r.uniform(.26, .36), r.uniform(0, .3))
    with p.cor("#6E6A63"):
        for (x0, y0, _), (x1, y1, _) in zip(P[:-1], P[1:]):
            for z in np.linspace(1.1, 4.3, 4):
                p.tubo("ferro", [(x0, y0, z), ((x0 + x1) / 2, (y0 + y1) / 2, z - .10), (x1, y1, z)], .045, 3, False)
            c = math.hypot(x1 - x0, y1 - y0)
            p.solido((x0 + x1) / 2 - c / 2, (x0 + x1) / 2 + c / 2, (y0 + y1) / 2 - .3, (y0 + y1) / 2 + .3, 0, 4.6, math.degrees(math.atan2(y1 - y0, x1 - x0)))
    m = int(comp / 4.6 * denso)
    for k in range(m):
        s = L * ((k * .618 + .11) % 1)
        perto = r.random() < .30
        x, y, _ = pos(s, lado * (r.uniform(30.2, 33.0) if perto else r.uniform(35.2, 41.0)))
        RU.tufo(p, x, y, r.uniform(2.2, 3.6) * (.62 if perto else 1), r.uniform(3.2, 6.2) * (.55 if perto else 1))
    for k in range(max(1, int(comp / 45))):
        x, y, _ = pos(L * r.uniform(.1, .9), lado * 37.0)
        RU.moita(p, x, y, 0, r.uniform(1.8, 2.4), k % 2, 6)


@peca("rur_curva_beira")
def rur_curva_beira(p):
    """Cerca e capim dos dois lados da curva rural."""
    L = RAIO * math.radians(ANG)
    f = eixo_arco(RAIO)
    beira_eixo(p, f, L, -1), beira_eixo(p, f, L, 1)


@peca("rur_trevo_beira")
def rur_trevo_beira(p):
    """Cerca e capim por fora dos dois braços do trevo (155 de comprimento), e o canteiro que nasce entre eles."""
    import lb_rural as RU
    L = RAIO * math.radians(ANG)
    for lado in (-1, 1):
        g = eixo_arco(RAIO, lado)
        def f(s, g=g):
            if s <= L:
                return g(s)
            x, y, h = g(L)
            return x + (s - L) * math.sin(h), y + (s - L) * math.cos(h), h
        beira_eixo(p, f, L + 40, lado)
    for k in range(9):
        y = 133 + 5.2 * k
        RU.tufo(p, p.r.uniform(-1, 1) * (y - 126) * .30, y, p.r.uniform(2.0, 3.2), p.r.uniform(2.6, 4.8))
    RU.moita(p, 0, 150, 0, 2.6, 0, 8), RU.moita(p, -4, 163, 0, 2.2, 1, 7), RU.moita(p, 6, 168, 0, 2.4, 0, 7)
