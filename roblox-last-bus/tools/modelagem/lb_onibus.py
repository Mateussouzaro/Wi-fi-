"""lb_onibus.py — o ônibus da linha 100 (Viação Já Vou): carroceria, portas, rodas, cabine e salão. Desenho próprio, sem marca.
Todas as peças fixas têm a origem no chão, no meio do ônibus (y = frente), então encaixam sem conta. Story: LASTBUS-ONIBUS"""
from kit_base import *
from kit_util import *
from lb_onibus_medidas import *

BUS, PRETO, INOX, VID = "bus_fora", "borracha", "inox", "vidro"
AMARELO, CREME, PETROLEO = "#D9982A", "#E9E1CC", "#1F5F64"
PAREDE, TETO_IN = "#C6CBBF", "#DEDCD0"
CORRIMAO = "#E3B02E"


def interval(ys, vaos):
    """Trechos [(a, b)] de ys fora dos vãos."""
    ys = sorted(set(ys))
    return [(a, b) for a, b in zip(ys[:-1], ys[1:]) if not any(v[0] - 1e-6 <= a and b <= v[1] + 1e-6 for v in vaos)]


def quadro_ret(p, mat, x, y0, y1, z0, z1, s, esp=.10, fora=.05, dentro=.16, incl=None):
    """Moldura de janela no plano da lateral (s = lado), seguindo a inclinação da carroceria."""
    f = incl or lx
    for (ya, za, yb, zb) in ((y0, z0, y1, z0), (y1, z0, y1, z1), (y1, z1, y0, z1), (y0, z1, y0, z0)):
        d = uni(vec(yb - ya, zb - za))
        n = vec(-d[1], d[0]) * esp
        q = lambda y, z, k: (s * (f(z) + k), y, z)
        a, b, c, e = (ya, za), (yb, zb), (yb + n[0] - d[0] * esp, zb + n[1] - d[1] * esp), (ya + n[0] + d[0] * esp, za + n[1] + d[1] * esp)
        vira(p, mat, [q(*a, fora), q(*b, fora), q(*c, fora), q(*e, fora)], (s, 0, 0))
        vira(p, mat, [q(*c, fora), q(*e, fora), q(*e, -dentro), q(*c, -dentro)], (0, n[0], n[1]))


def lateral(p, s, janelas, portas):
    uv = uv_d if s > 0 else uv_e
    P3 = lambda y, z: (s * lx(z), y, z)

    def face(L, ref=None, mat=BUS):
        vira(p, mat, [P3(*q) for q in L], ref or (s, 0, .15), uv=np.array([uv(*q) for q in L]))
    Y0, Y1 = -22.2, 22.2
    arcos = [EIXO_F, EIXO_T]
    pts = [Y0, Y1] + [v for q in portas for v in q]
    for c in arcos:
        pts += [c + ARCO * math.cos(a) for a in np.linspace(0, math.pi, 15)]
    pts += [y for y in np.arange(-20, 21, 4.0) if all(abs(y - c) > ARCO for c in arcos) and all(not (q[0] < y < q[1]) for q in portas)]

    def pe(y):
        for c in arcos:
            if abs(y - c) < ARCO - 1e-6:
                return ZR + math.sqrt(ARCO ** 2 - (y - c) ** 2)
        return ZB
    for a, b in interval(pts, portas):
        m = (a + b) / 2
        arco = any(abs(m - c) < ARCO for c in arcos)
        za, zb = (pe(a) if arco else ZB), (pe(b) if arco else ZB)
        if arco:  # nas pontas do arco o painel começa na altura do centro da roda
            za, zb = max(za, ZR), max(zb, ZR)
            for c in arcos:
                if abs(abs(a - c) - ARCO) < 1e-6:
                    za = ZR
                if abs(abs(b - c) - ARCO) < 1e-6:
                    zb = ZR
            face([(a, za), (b, zb), (b, 4.1), (a, 4.1)])
        else:
            face([(a, ZB), (b, ZB), (b, 1.5), (a, 1.5)])
            face([(a, 1.5), (b, 1.5), (b, 4.1), (a, 4.1)])
        face([(a, 4.1), (b, 4.1), (b, ZJ0), (a, ZJ0)])
    ys = [Y0, Y1] + [v for q in janelas + portas for v in q]
    for a, b in interval(ys, janelas + portas):
        face([(a, ZJ0), (b, ZJ0), (b, ZJ1), (a, ZJ1)])
    for a, b in zip([Y0, -11, 0, 11], [-11, 0, 11, Y1]):
        face([(a, ZJ1), (b, ZJ1), (b, ZCAL), (a, ZCAL)])
        face([(a, ZCAL), (b, ZCAL), (b, 11.85), (a, 11.85)], (s, 0, .6))
        for z0, z1 in ((11.85, 12.2), (12.2, 12.38)):
            Q = [(s * lx(z0), a, z0), (s * lx(z0), b, z0), (s * lx(z1), b, z1), (s * lx(z1), a, z1)]
            vira(p, BUS, Q, (s * .4, 0, 1), uv=np.array([uv_teto(q[0], q[1]) for q in Q]))
        Q = [(s * 4.1, a, 12.38), (s * 4.1, b, 12.38), (0, b, ZT), (0, a, ZT)]
        vira(p, BUS, Q, Z, uv=np.array([uv_teto(q[0], q[1]) for q in Q]))
    # calha, friso e para-lama
    with p.cor("#8D8F8C"):
        p.tubo(INOX, [(s * (lx(ZCAL) + .02), Y0, ZCAL), (s * (lx(ZCAL) + .02), Y1, ZCAL)], .06, 5)
    for y0, y1 in interval([-22.1, 22.1, EIXO_F - ARCO - .1, EIXO_F + ARCO + .1, EIXO_T - ARCO - .1, EIXO_T + ARCO + .1] + [v for q in portas for v in q],
                           portas + [(c - ARCO - .1, c + ARCO + .1) for c in arcos]):
        p.perfil(PRETO, [(s * 6.5, y1 if s > 0 else y0, 3.55), (s * 6.5, y0 if s > 0 else y1, 3.55)], [(0, -.02), (.03, .07), (.25, .07), (.28, -.02)], (s, 0, 0), tampas=True)
    for c in arcos:
        A = [(s * (lx(ZR + ARCO * math.sin(t)) + .03), c + ARCO * math.cos(t), ZR + ARCO * math.sin(t)) for t in np.linspace(-.18, math.pi + .18, 17)]
        p.tubo(PRETO, A, .11, 5)
        A = [(c + ARCO * math.cos(t), ZR + ARCO * math.sin(t)) for t in np.linspace(0, math.pi, 13)]
        for (ya, za), (yb, zb) in zip(A[:-1], A[1:]):
            vira(p, PRETO, [(s * lx(za), ya, za), (s * 4.0, ya, za), (s * 4.0, yb, zb), (s * lx(zb), yb, zb)], (0, c - (ya + yb) / 2, ZR - (za + zb) / 2))
        vira(p, PRETO, [(s * 4.0, y, z) for y, z in [(c - ARCO, 1.3)] + A[::-1] + [(c + ARCO, 1.3)]], (s, 0, 0))
        for d in (-1, 1):
            vira(p, PRETO, [(s * 4.0, c + d * ARCO, 1.25), (s * 6.4, c + d * ARCO, 1.25), (s * 6.45, c + d * ARCO, ZR), (s * 4.0, c + d * ARCO, ZR)], (0, -d, 0))
        for d in (-1, 1):  # barro-lameira
            with p.cor("#6A6A6A"):
                p.caixa(PRETO, *sorted((s * 5.0, s * 6.35)), c + d * (ARCO + .02) - .04, c + d * (ARCO + .02) + .04, .55, 1.6, .02) if d < 0 else None
    # janelas
    for y0, y1 in janelas:
        quadro_ret(p, PRETO, 0, y0, y1, ZJ0 + .05, ZJ1 - .05, s, .16)
        zi, zm, zs = ZJ0 + .21, 9.05, ZJ1 - .21
        a, b = y0 + .16, y1 - .16
        g = lambda y, z, k=-.10: (s * (lx(z) + k), y, z)
        with p.como("Vidro"):
            vira(p, VID, [g(a, zi), g(b, zi), g(b, zm), g(a, zm)], (s, 0, 0))
            m = (a + b) / 2
            vira(p, VID, [g(a, zm), g(m + .06, zm), g(m + .06, zs), g(a, zs)], (s, 0, 0))
            vira(p, VID, [g(m - .06, zm, -.17), g(b, zm, -.17), g(b, zs, -.17), g(m - .06, zs, -.17)], (s, 0, 0))
        for (u0, v0, u1, v1) in ((a, zm, b, zm), (m, zm, m, zs)):
            p.tubo(INOX, [g(u0, v0, -.09), g(u1, v1, -.09)], .055, 4, False)


def plano_frente():
    """Contorno da frente visto de cima, da direita para a esquerda de x."""
    c = [(5.7 + .8 * math.cos(a), 22.2 + .8 * math.sin(a)) for a in np.linspace(0, math.pi / 2, 5)]
    m = [(x, 23 + .26 * (1 - (x / 5.7) ** 2)) for x in (3.8, 1.9, 0)]
    d = c + m
    return d + [(-x, y) for x, y in d[-2::-1]]


def ponta(p, frente=True):
    """Frente ou traseira: painéis pintados e a abertura do vidro."""
    sg = 1 if frente else -1
    uvf = uv_f if frente else uv_t
    PL = plano_frente()
    rec = (lambda z: -.10 * max(0, z - 6.0)) if frente else (lambda z: -.05 * max(0, z - 7.0))
    zv0, zv1 = (5.95, 10.85) if frente else (7.1, 10.35)
    xv = 5.98 if frente else 4.5
    pt = lambda q, z: (q[0] * lx(z) / 6.5, sg * (q[1] + rec(z)), z)
    zs = [ZB, 1.5, 3.9, zv0, zv1, ZCAL, 11.85, 12.2]
    for q0, q1 in zip(PL[:-1], PL[1:]):
        xm = abs(q0[0] + q1[0]) / 2
        for z0, z1 in zip(zs[:-1], zs[1:]):
            if z0 == zv0 and xm < xv - .05:
                continue
            Q = [pt(q0, z0), pt(q1, z0), pt(q1, z1), pt(q0, z1)]
            vira(p, BUS, Q, (0, sg, .1 if z0 < 11 else .5) if xm < 5.7 else (q0[0] + q1[0], sg * 3, .1), uv=np.array([uvf(q[0], q[2]) for q in Q]))
        # do letreiro ao teto
        a, b = pt(q0, 12.2), pt(q1, 12.2)
        yt = sg * 21.2
        zt = lambda x: float(np.interp(abs(x), [0, 4.1, 5.05], [ZT, 12.38, 12.2]))
        Q = [a, b, (b[0], yt, zt(b[0])), (a[0], yt, zt(a[0]))]
        vira(p, BUS, Q, (0, sg * .3, 1), uv=np.array([uv_teto(q[0], q[1]) for q in Q]))
    return PL, pt, zv0, zv1, xv


@peca("onibus_casco")
def casco(p):
    """Carroceria por fora: laterais, frente com para-brisa em duas folhas, traseira com a tampa do motor, teto, espelhos e luzes."""
    lateral(p, 1, JAN_D, [PORTA1, PORTA2])
    lateral(p, -1, JAN_E, [])
    # batentes das portas e testeira
    for y0, y1 in (PORTA1, PORTA2):
        for y, d in ((y0, 1), (y1, -1)):
            p.caixa(PRETO, 6.0, 6.50, y - .07 if d > 0 else y - .10, y + .10 if d > 0 else y + .07, 1.3, ZJ1, .02)
        p.caixa(PRETO, 5.9, 6.28, y0, y1, ZJ1 - .28, ZJ1, .02)
    # -------------------------------------------------- frente
    PL, pt, z0, z1, xv = ponta(p, True)
    G = [q for q in PL if abs(q[0]) < xv]
    borda = [vec(*pt(q, z0)) for q in G] + [vec(*pt(q, z1)) for q in G[::-1]]
    c = sum(borda) / len(borda)
    p.tubo(PRETO, [q + vec(0, .03, 0) for q in borda], .10, 5, False, True)
    with p.como("ParaBrisa"):
        for lado in (1, -1):
            H = [q for q in G if q[0] * lado >= -1e-9]
            M = np.array([[pt((q[0], q[1] - .07), z) for z in (z0 + .04, (z0 + z1) / 2, z1 - .04)] for q in H])
            T = np.zeros((*M.shape[:2], 2))
            T[..., 0], T[..., 1] = (M[..., 0] + 6) / 12, (M[..., 2] - z0) / (z1 - z0)
            p.malha(VID, M, T, inverte=False)
    p.tubo(PRETO, [pt((0, 23.26 - .02), z0), pt((0, 23.26 - .02), z1)], .08, 5, False)
    # letreiro: caixa preta com a tela âmbar (o texto é do jogo)
    y = lambda z: 23.0 - .10 * (z - 6)
    p.caixa(PRETO, -4.6, 4.6, 22.2, 22.86, 10.98, 12.04, .05, "y-")
    p.ponto("Letreiro", 0, 22.90, 11.51)
    # grade, faróis e para-choque
    with p.cor("#4A4C4B"):
        for k in range(5):
            p.caixa(PRETO, -2.5, 2.5, 23.15, 23.30, 2.62 + .24 * k, 2.76 + .24 * k, .03, "y-")
    for s in (-1, 1):
        x0, x1 = sorted((s * 3.05, s * 5.55))
        yb = lambda x: 23 + .26 * (1 - (x / 5.7) ** 2)
        p.caixa(PRETO, x0, x1, 22.7, 23.18, 2.42, 3.86, .10, "y-")
        for k, xf in enumerate((s * 3.72, s * 4.86)):
            p.torno("cromado", [(.56, 0), (.60, .06), (.52, .09), (.50, .02)], (xf, 23.14, 3.14), Y, 18)
            p.torno("cromado", [(0, -.02), (.30, .0), (.50, .05)], (xf, 23.145, 3.14), Y, 14)
            with p.como("Farol"), p.cor("#FFF2D0"):
                p.torno("luz", [(.44, 0), (.36, .07), (.2, .11), (0, .12)], (xf, 23.17, 3.14), Y, 14)
        with p.como("SetaF"), p.cor("#E08A1E"):
            p.caixa("luz", *sorted((s * 5.62, s * 6.08)), 22.72, 22.93, 2.62, 3.66, .05, "y-")
        p.ponto("FarolE" if s < 0 else "FarolD", s * 4.3, 23.5, 3.14)
        # farol de milha
        p.torno(PRETO, [(.25, 0), (.25, .19)], (s * 3.0, 23.48, 1.66), Y, 12)  # na frente do friso preto, senão ele corta o farol ao meio
        p.torno("cromado", [(.26, 0), (.29, .05), (.24, .08)], (s * 3.0, 23.66, 1.66), Y, 12)
        with p.como("Farol"), p.cor("#FFF2D0"):
            p.torno("luz", [(.23, 0), (.1, .06), (0, .07)], (s * 3.0, 23.67, 1.66), Y, 10)
    C = [(-6.42, 21.4), (-6.42, 22.35), (-6.15, 23.05), (-5.5, 23.42), (0, 23.62), (5.5, 23.42), (6.15, 23.05), (6.42, 22.35), (6.42, 21.4)]
    with p.cor("#8F9490"):
        volta(p, "pintura", C, 0, [(1.05, -.2), (1.10, .0), (1.25, .06), (2.05, .06), (2.18, 0), (2.22, -.3)])
    volta(p, PRETO, C, 0, [(1.52, .05), (1.54, .13), (1.78, .13), (1.80, .05)])
    p.placa("liso", -.85, .85, 1.30, 1.92, 0) if False else None
    with p.cor("#D9D9D2"):
        p.caixa("liso", -.95, .95, 23.74, 23.80, 1.36, 1.96, .01, "y-")
    p.ponto("PlacaF", 0, 23.82, 1.66)
    # espelhos "orelha", pendurados do teto
    for s in (-1, 1):
        cano(p, PRETO, [(s * 5.4, 22.3, 11.75), (s * 6.0, 23.5, 11.7), (s * 7.05, 24.05, 11.2), (s * 7.10, 24.05, 10.3)], .10, 6, .4)
        p.macia(PRETO, *sorted((s * 6.62, s * 7.62)), 23.82, 24.22, 8.35, 10.35, .16, 0, 1)
        vira(p, "cromado", [(s * 6.72, 23.80, 8.47), (s * 7.52, 23.80, 8.47), (s * 7.52, 23.80, 10.23), (s * 6.72, 23.80, 10.23)], (0, -1, 0))
        p.ponto("EspelhoE" if s < 0 else "EspelhoD", s * 7.12, 23.78, 9.35, 180)
    # -------------------------------------------------- traseira
    PL, pt, z0, z1, xv = ponta(p, False)
    G = [q for q in PL if abs(q[0]) < xv]
    borda = [vec(*pt(q, z0)) for q in G] + [vec(*pt(q, z1)) for q in G[::-1]]
    p.tubo(PRETO, [q - vec(0, .03, 0) for q in borda], .10, 5, False, True)
    with p.como("Vidro"):
        M = np.array([[pt((q[0], q[1] - .07), z) for z in (z0 + .04, z1 - .04)] for q in G])
        p.malha(VID, M, inverte=True)
    ta = lambda x: -(23 + .26 * (1 - (x / 5.7) ** 2))
    p.caixa(PRETO, -3.7, 3.7, -23.36, -23.0, 2.35, 5.75, .06, "y+")
    with p.cor("#5A5C5A"):
        for k in range(12):
            with p.em(mov(0, -23.40, 2.62 + .25 * k), rot(X, -28)):
                p.caixa("pintura", -3.5, 3.5, -.02, .16, -.02, .02, .01, "x- x+")
    p.tubo(INOX, [(-.5, -23.42, 5.90), (-.4, -23.52, 5.90), (.4, -23.52, 5.90), (.5, -23.42, 5.90)], .045, 5, False)
    p.ponto("Motor", 0, -24.4, 3.6, 180)
    for s in (-1, 1):
        p.caixa(PRETO, *sorted((s * 4.95, s * 5.75)), -23.22, -22.8, 2.5, 6.0, .08, "y+")
        for parte, z, tom in (("Lanterna", 5.45, "#A81414"), ("Freio", 4.65, "#C01A12"), ("SetaT", 3.85, "#E08A1E"), ("Re", 3.10, "#E9E5D8")):
            with p.como(parte), p.cor(tom):
                p.torno("luz", [(.29, 0), (.22, .06), (.1, .09), (0, .095)], (s * 5.35, -23.21, z), -Y, 14)
        p.ponto("LanternaE" if s < 0 else "LanternaD", s * 5.35, -23.6, 5.0, 180)
    C = [(6.42, -21.4), (6.42, -22.35), (6.15, -23.05), (5.5, -23.34), (0, -23.52), (-5.5, -23.34), (-6.15, -23.05), (-6.42, -22.35), (-6.42, -21.4)]
    with p.cor("#8F9490"):
        volta(p, "pintura", C, 0, [(1.05, -.2), (1.10, .0), (1.25, .06), (2.0, .06), (2.12, 0), (2.16, -.3)])
    volta(p, PRETO, C, 0, [(1.48, .05), (1.50, .13), (1.72, .13), (1.74, .05)])
    with p.cor("#D9D9D2"):
        p.caixa("liso", -.95, .95, -23.72, -23.64, 1.32, 1.92, .01, "y+")
    p.ponto("PlacaT", 0, -23.74, 1.62, 180)
    with p.cor("#6B5A50"):
        cano(p, "ferrugem", [(-3.4, -21.0, 1.35), (-3.4, -23.2, 1.35), (-3.4, -23.9, 1.15)], .20, 10, .3)
    p.ponto("Escape", -3.4, -24.1, 1.1, 180)
    # escadinha do teto
    for s in (0, 1):
        p.tubo(INOX, [(3.05 + s * 1.1, -23.36, 6.1), (3.05 + s * 1.1, -23.55, 6.3), (3.05 + s * 1.1, -23.25, 12.1), (3.05 + s * 1.1, -22.3, 12.65)], .055, 5)
    for k in range(6):
        p.tubo(INOX, [(3.05, -23.53 + .045 * k, 6.7 + .95 * k), (4.15, -23.53 + .045 * k, 6.7 + .95 * k)], .05, 5)
    # -------------------------------------------------- lado direito: tampa do diesel e bagageiro
    y, z = TAMPA_DIESEL
    with p.cor("#9A3A2A"):
        p.torno("pintura", [(0, .0), (.50, .0), (.52, .05), (.46, .10), (.2, .12), (0, .12)], (6.50, y, z), X, 18)
    p.torno(INOX, [(.10, .0), (.10, .10), (0, .12)], (6.61, y, z), X, 8)
    p.ponto("Diesel", 7.6, y, z, -90)
    y0, y1 = BAGAGEIRO
    for yy in (y0 + 1.2, y1 - 1.2):
        p.caixa(INOX, 6.48, 6.62, yy - .28, yy + .28, 3.18, 3.32, .03, "x-")
        p.caixa(INOX, 6.44, 6.58, yy - .10, yy + .10, 1.45, 1.75, .02, "x-")
    p.ponto("Bagageiro", 7.6, (y0 + y1) / 2, 2.4, -90)
    # -------------------------------------------------- teto: duas claraboias, antena e corneta
    for yy in (9.5, -8.5):
        with p.cor("#B9B7AC"):
            p.caixa("pintura", -1.7, 1.7, yy - 1.6, yy + 1.6, 12.40, 12.86, .16, "z-")
    p.tubo(PRETO, [(-2.6, 18.6, 12.4), (-2.6, 18.0, 15.4)], .045, 4)
    p.torno(PRETO, [(.18, 0), (.14, .16), (.05, .26)], (-2.6, 18.6, 12.38), Z, 8)
    for s in (-1, 1):
        with p.cor("#B6B2A6"):
            p.torno("pintura", [(.12, 0), (.16, .5), (.30, .85), (.48, 1.0)], (s * .55, 19.6, 12.72), Y, 12)
            p.torno("pintura", [(.46, .98), (.14, .5), (0, .45)], (s * .55, 19.6, 12.72), Y, 12)
        p.caixa(PRETO, s * .55 - .08, s * .55 + .08, 19.7, 20.1, 12.36, 12.66, .02)
    p.ponto("Buzina", 0, 20.6, 12.7)
    p.ponto("RadarTeto", 0, 2.0, 12.5)
    # -------------------------------------------------- por baixo
    ys = [-22.2, EIXO_T - ARCO, EIXO_T + ARCO, EIXO_F - ARCO, EIXO_F + ARCO, 22.2]
    for i, (a, b) in enumerate(zip(ys[:-1], ys[1:])):
        w = 4.0 if i in (1, 3) else 6.3
        p.chao(PRETO, -w, w, a, b, 1.25, baixo=True)
    for yy in (EIXO_F, EIXO_T):
        p.tubo("ferro", [(-5.0, yy, ZR), (5.0, yy, ZR)], .28, 8, False)
        p.torno("ferro", [(.0, -.6), (.6, -.4), (.72, 0), (.6, .4), (0, .6)], (0, yy, ZR), X, 12)


def folha_porta(p, i):
    """Folha dobrável com vidro. Origem no eixo do batente, embaixo; a folha vai de y = 0 a y = −largura (fechada), fora em +x."""
    w = (2.16, 2.86)[i]
    z0, z1, zv0, zv1 = 1.42, ZJ1 - .30, 3.1, ZJ1 - .62
    A = lambda y: -y / w
    L = [(0, z0, w, zv0), (0, zv1, w, z1), (0, zv0, .26, zv1), (w - .26, zv0, w, zv1)]
    for a, b, c, d in L:
        for k, sx in ((.10, 1), (0, -1)):
            Q = [(k, -a, b), (k, -c, b), (k, -c, d), (k, -a, d)]
            vira(p, BUS, Q, (sx, 0, 0), uv=np.array([uv_porta(i, A(q[1]), q[2]) for q in Q]))
    for (y0, y1) in ((0, -.05), (-w + .05, -w)):
        p.caixa(PRETO, -.05, .15, min(y0, y1), max(y0, y1), z0, z1, .02)
    p.caixa(PRETO, -.03, .13, -w, 0, z0 - .12, z0 + .02, .02)
    with p.como("Vidro"):
        for sx in (1,):
            vira(p, VID, [(.05, -.26, zv0), (.05, -w + .26, zv0), (.05, -w + .26, zv1), (.05, -.26, zv1)], (sx, 0, 0))
    p.tubo(PRETO, [(.11, -.26, zv0), (.11, -w + .26, zv0), (.11, -w + .26, zv1), (.11, -.26, zv1)], .05, 4, False, True)
    with p.cor(CORRIMAO):
        cano(p, "pintura", [(0, -w * .5, 3.6), (-.28, -w * .5, 3.8), (-.28, -w * .5, 7.0), (0, -w * .5, 7.2)], .07, 6, .2)


for _i, _n in enumerate(("onibus_porta_1", "onibus_porta_2")):
    PECAS[_n] = (lambda i: lambda p: folha_porta(p, i))(_i)


@peca("onibus_radiador")
def radiador(p):
    """Bocal do radiador na traseira, entre a grade do motor e as lanternas do lado esquerdo: tampa vermelha, chapa e o selo da gota d'água."""
    x, y, z = -4.33, -23.13, 4.50
    with p.cor("#8F9490"):
        p.caixa("pintura", x - .54, x + .54, y - .05, y + .16, 3.86, 6.06, .05, "y+")
    p.torno(INOX, [(.50, .04), (.50, .13), (.43, .17), (.36, .17)], (x, y, z), -Y, 22)
    with p.cor("#C0281C"):
        p.torno("pintura", [(.40, .12), (.41, .30), (.35, .37), (0, .37)], (x, y, z), -Y, 18)
        for g in (45, 135):
            with p.em(mov(x, y - .37, z), rot(Y, g)):
                p.caixa("pintura", -.33, .33, -.09, .02, -.065, .065, .03, "y+")
    p.tubo(INOX, [(x + .40, y - .28, z - .06), (x + .50, y - .22, z - .42), (x + .30, y - .10, z - .56)], .022, 5)
    with p.cor("#2B78B4"):
        p.torno("pintura", [(.40, .05), (.40, .075), (0, .075)], (x, y, 5.52), -Y, 22)
    gota = [(0, .27)] + [(.16 * math.sin(a), -.07 - .16 * math.cos(a)) for a in np.linspace(math.radians(120), math.radians(-120), 9)]
    with p.cor("#F2F0E6"):
        vira(p, "liso", [(x + dx, y - .085, 5.52 + dz) for dx, dz in gota], (0, -1, 0))


@peca("onibus_roda")
def roda(p):
    """Pneu largo gasto com roda de ferro e porcas. Eixo em x, lado de fora em +x, centro na origem."""
    R = RODA
    per = [(1.02, -.48), (1.45, -.50), (1.64, -.44), (R, -.30), (R, .30), (1.64, .44), (1.45, .50), (1.02, .48)]
    p.torno(PRETO, per, (0, 0, 0), X, 26)
    for x in (-.17, .0, .17):  # sulcos
        with p.cor("#5E5E5E"):
            p.torno(PRETO, [(R + .008, x - .03), (R + .008, x + .03)], (0, 0, 0), X, 26)
    with p.cor("#B9B4A6"):
        p.torno("pintura", [(1.02, .46), (.98, .40), (.94, .10), (.70, .02), (.50, .10), (.42, .22), (.40, .42), (.30, .50), (0, .52)], (0, 0, 0), X, 22)
        p.torno("pintura", [(0, -.35), (.95, -.35), (1.02, -.46)], (0, 0, 0), X, 16)
    for k in range(8):
        a = k * math.pi / 4
        p.torno("ferro", [(.075, 0), (.075, .13), (0, .15)], (.07, .60 * math.cos(a), .60 * math.sin(a)), X, 6)
        p.torno(PRETO, [(.10, .0), (.10, .012), (0, .014)], (.085, .82 * math.cos(a + .39), .82 * math.sin(a + .39)), X, 8)


@peca("onibus_volante")
def volante_bus(p):
    """Volante grande de ônibus. Origem no cubo; plano do aro = xy (o jogo inclina)."""
    R = 1.02
    p.tubo(PRETO, [(R * math.cos(a), R * math.sin(a), 0) for a in np.linspace(0, 2 * math.pi, 25)[:-1]], .085, 7, False, True)
    for a in (90, 210, 330):
        t = math.radians(a)
        p.tubo(PRETO, [(.12 * math.cos(t), .12 * math.sin(t), -.10), (.6 * math.cos(t), .6 * math.sin(t), -.10), (R * math.cos(t), R * math.sin(t), 0)], .07, 5, False)
    p.torno(PRETO, [(.30, -.16), (.30, -.05), (.24, .02), (0, .04)], (0, 0, 0), Z, 16)
    with p.cor(AMARELO):
        p.torno("pintura", [(.15, .03), (.12, .055), (0, .06)], (0, 0, 0), Z, 12)


@peca("onibus_limpador")
def limpador(p):
    """Braço do limpador de para-brisa: pivô na origem, sobe em +z."""
    p.torno(PRETO, [(.11, -.05), (.11, .10), (0, .13)], (0, 0, 0), Y, 8)
    p.tubo(PRETO, [(0, .08, 0), (0, .16, 1.9)], .045, 5)
    p.caixa(PRETO, -.035, .035, .03, .14, .75, 3.55, .01)


@peca("onibus_catraca")
def catraca(p):
    """Rotor de três braços da catraca. Origem no eixo; gira em torno de z."""
    p.torno(INOX, [(.24, -.30), (.24, .22), (.16, .32), (0, .34)], (0, 0, 0), Z, 14)
    for k in range(3):
        a = math.radians(k * 120)
        p.tubo(INOX, [(.2 * math.cos(a), .2 * math.sin(a), -.05), (1.75 * math.cos(a), 1.75 * math.sin(a), -.05)], .075, 7)
        p.torno(PRETO, [(.09, 0), (.09, .22), (0, .25)], (1.62 * math.cos(a), 1.62 * math.sin(a), -.05), (math.cos(a), math.sin(a), 0), 7)
