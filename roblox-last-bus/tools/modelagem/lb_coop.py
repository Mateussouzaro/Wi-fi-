"""lb_coop.py — a cooperativa de grãos do Vale do Sossego (parada do km 17, estrada da direita): loja, armazém de sacas e milho, silos, balança e caixa-d'água.
Mesma convenção de lb_lugares: frente em y = 0, fundo até -100, 200 de largura; o ônibus para no ponto Onibus, em cima da balança. Story: LASTBUS-ROCA"""
from lb_fazenda import *

VERD, VERD2, ZINC = "#2F6B4A", "#8FB08C", "#C9CFCC"


def chapa2(p, eixo, fixo, a, b, z0, z1, vaos=(), fora=1, tom=ZINC, dentro="#A9B0AE", col=True):
    """Parede de telha de zinco em pé, com as duas faces e os montantes de ferro por dentro."""
    A = [mov(0, fixo, 0)] if eixo == "x" else [mov(fixo, 0, 0), rot(Z, 90)]
    s = fora if eixo == "x" else -fora
    with p.em(*A):
        for y, lado, tm in ((s * .10, s, tom), (-s * .10, -s, dentro)):
            with p.em(mov(0, y, 0), *([] if lado > 0 else [rot(Z, 180)])), p.cor(tm):
                m = 1 if lado > 0 else -1
                V = [tuple(sorted((m * v[0], m * v[1]))) + (v[2], v[3]) for v in vaos]
                x0, x1 = sorted((m * a, m * b))
                p.placa("zinco", x0, x1, z0, z1, 0, V)
        with p.cor("#6E7572"):
            n = max(2, int(round((b - a) / 8)))
            for k in range(n + 1):
                x = a + (b - a) * k / n
                if not any(v[0] - .2 < x < v[1] + .2 for v in vaos):
                    bx(p, "metal_pintado", x - .16, x + .16, *sorted((-s * .12, -s * .52)), z0, z1)
            for v in vaos:
                for x in (v[0], v[1]):
                    bx(p, "metal_pintado", x - .18, x + .18, -.3, .3, v[2], v[3])
                bx(p, "metal_pintado", v[0], v[1], -.3, .3, v[3] - .1, v[3] + .3)
        if col:
            xs = sorted({a, b, *[v[k] for v in vaos for k in (0, 1)]})
            for x0, x1 in zip(xs[:-1], xs[1:]):
                q = [v for v in vaos if v[0] < (x0 + x1) / 2 < v[1]]
                if not q:
                    p.solido(x0, x1, -.35, .35, z0 - .2, z1)
                else:
                    if q[0][2] > z0 + .1:
                        p.solido(x0, x1, -.35, .35, z0 - .2, q[0][2])
                    if q[0][3] < z1 - .5:
                        p.solido(x0, x1, -.35, .35, q[0][3], z1)


@peca("guarita_balanca")
def guarita_balanca(p):
    """Casinha da balança com vidro nos três lados e o painel de LED virado para a pista (+y). Ponto Painel = centro do mostrador."""
    with p.cor("#E9E4D6"):
        parede2(p, "x", 2.6, -3.2, 3.2, 0, 8.4, [(-2.4, 2.4, 3.4, 7.2)], 1, CALF, "", "#D9D6CB", esp=.4)
        parede2(p, "x", -2.6, -3.2, 3.2, 0, 8.4, [(-1.2, 1.8, 0, 7.4)], -1, CALF, "", "#D9D6CB", esp=.4)
        for s in (-1, 1):
            parede2(p, "y", s * 3.2, -2.6, 2.6, 0, 8.4, [(-1.6, 1.6, 3.4, 7.2)], s, CALF, "", "#D9D6CB", esp=.4)
    with p.como("Vidro"):
        vira(p, VID, [(-2.4, 2.6, 3.4), (2.4, 2.6, 3.4), (2.4, 2.6, 7.2), (-2.4, 2.6, 7.2)], Y)
        for s in (-1, 1):
            vira(p, VID, [(s * 3.2, -1.6, 3.4), (s * 3.2, 1.6, 3.4), (s * 3.2, 1.6, 7.2), (s * 3.2, -1.6, 7.2)], X * s)
    with p.cor(VERD):
        bx(p, "parede", -3.5, 3.5, 2.78, 2.90, 0, 2.4, "y- z-")
        for s in (-1, 1):
            bx(p, "parede", *sorted((s * 3.38, s * 3.50)), -2.8, 2.8, 0, 2.4, "z-")
    with p.como("Cima"):
        with p.cor("#D8D3C6"):
            bx(p, "cimento", -4.2, 4.2, -3.6, 4.2, 8.4, 8.9, "", .08)
        with p.cor("#23282A"):
            bx(p, "metal_pintado", -4.0, 4.0, 3.2, 3.9, 8.9, 11.7, "z-", .08)
        with p.cor("#5E6468"):
            for x in (-3, 3):
                barra(p, (x, 3.3, 8.8), (x, 0, 8.8), .1, "metal_pintado"), barra(p, (x, 3.3, 11), (x, -1.5, 8.8), .1, "metal_pintado")
    with p.como("Placa"):
        placa_f(p, "balanca", 0, 3.95, 12.9, 6.4, esp=.2)
    with p.cor("#8B9396"):
        bx(p, "metal_pintado", -2.8, 2.8, .9, 2.3, 2.9, 3.1, "", .04)
    p.ponto("Painel", 0, 3.95, 10.3)
    p.chao("cimento", -3.2, 3.2, -2.6, 2.6, .12)


@peca("monte_milho")
def monte_milho(p):
    """Monte de milho solto dentro do armazém, com pá fincada. 18 x 14, 6 de altura; dá para subir."""
    r = random.Random(5)
    with p.cor("#F0C04A"):
        n, m = 20, 8
        M = []
        for i in range(m + 1):
            k = i / m
            M.append([(9 * k * math.cos(t) * (1 + .06 * math.sin(3 * t + 1)), 7 * k * math.sin(t) * (1 + .06 * math.sin(2 * t)), max(.02, 6.0 * (1 - k ** 1.15) + (r.uniform(-.12, .12) if 0 < i < m else 0))) for t in np.linspace(0, 2 * math.pi, n + 1)])
            M[-1][-1] = M[-1][0]
        p.malha("papelao", M, inverte=True)
        for k in range(26):
            a, d = r.uniform(0, 6.28), r.uniform(7.4, 10.4)
            x, y = d * math.cos(a), d * .8 * math.sin(a)
            p.torno("liso", [(0, 0), (.12, .06), (0, .14)], (x, y, 0), Z, 5)
    with p.em(mov(4.4, 3.2, 1.6), rot(X, 14), rot(Y, 12)):
        with p.cor(MAD):
            p.tubo("tabua", [(0, 0, 0), (0, 0, 5.4)], .12, 6), p.tubo("tabua", [(-.45, 0, 5.5), (.45, 0, 5.5)], .11, 6)
        with p.cor("#8E9490"):
            bx(p, "ferro", -.6, .6, -.05, .05, -1.4, .2)
    for a, b, z in ((7.2, 5.6, 1.0), (5.4, 4.2, 2.2), (3.6, 2.8, 3.4), (1.8, 1.4, 4.6)):
        p.solido(-a, a, -b, b, -.2, z, tipo="chao")


@peca("prateleira_agro")
def prateleira_agro(p):
    """Prateleira da loja: rações, sementes em saquinho, chapéus, botas e corda. Encosta na parede (y = 0), 8 de largura."""
    with p.cor(MAD):
        for x in (-4, -.1, 3.8):
            bx(p, "tabua", x, x + .2, 0, 1.9, 0, 8.4)
        for z in (.4, 2.4, 4.4, 6.4, 8.2):
            bx(p, "tabua", -4, 4, 0, 1.95, z, z + .18)
    r = random.Random(9)
    for k in range(4):                                       # ração embaixo
        saca(p, -2.9 + 1.95 * k, 1.0, .58, 90, ("saca_racao", "saca_adubo")[k % 2])
    for k in range(14):                                      # sementes
        x = -3.7 + .53 * k
        with p.cor(("#4F8A3E", "#D9A62E", "#C2402E", "#3F6E9A")[k % 4]):
            bx(p, "papelao", x, x + .40, .5, .62, 2.6, 3.3 + r.uniform(-.05, .05), "", .03)
        with p.cor("#F2EEE4"):
            vira(p, "papelao", [(x + .06, .63, 2.75), (x + .34, .63, 2.75), (x + .34, .63, 3.0), (x + .06, .63, 3.0)], Y)
    with p.cor(PALHA):                                       # chapéus
        for x in (-3.0, -1.5, 1.2, 2.7):
            p.torno("palha", [(.72, 0), (.34, .05), (.30, .40), (.18, .46), (0, .42)], (x, 1.0, 4.58), Z, 12)
    with p.cor("#5A3A28"):                                   # botas
        for k in range(6):
            x = -3.6 + .62 * k
            p.macia("couro", x - .18, x + .18, .7, 1.05, 6.58, 7.7, .08, 0, 1, leve=True), p.macia("couro", x - .18, x + .18, .7, 1.6, 6.58, 6.95, .08, 0, 1, leve=True)
    with p.cor("#C9AE7C"):
        for x in (1.2, 2.6):
            for k in range(3):
                p.torno("linho", [(.45, -.09), (.56, 0), (.45, .09), (.34, 0), (.45, -.09)], (x, 1.0, 6.7 + .18 * k), Z, 12)
    p.solido(-4, 4, 0, 2, 0, 8.4)


@peca("mesa_escritorio")
def mesa_escritorio(p):
    """Mesa de escritório com telefone, papéis, ventilador e cadeira giratória. Frente (+y) é onde a pessoa fica."""
    with p.cor("#C49A6C"):
        bx(p, "mogno", -3, 3, -1.4, 1.4, 2.7, 2.9, "", .05)
        for a, b in ((-2.9, -1.5), (1.5, 2.9)):
            bx(p, "mogno", a, b, -1.3, 1.2, .2, 2.7, "z+", .04)
            for k in range(3):
                p.aneis("mogno", a + .08, b - .08, .35 + .78 * k, 1.05 + .78 * k, [(0, 0), (.05, .06), (.5, .06)], y0=1.2)
    with p.cor("#22272A"):
        p.macia("plastico_bege", -2.6, -1.4, -.6, .5, 2.9, 3.25, .08, 0, 1, leve=True), p.macia("plastico_bege", -2.7, -1.3, -.35, 0, 3.3, 3.55, .10, 0, 1, leve=True)
    with p.cor("#EDEBE2"):
        for x, y, g in ((.1, .3, 8), (.4, .1, -14), (1.9, .4, 5)):
            with p.em(mov(x, y, 2.92 + .01 * abs(g)), rot(Z, g)):
                p.chao("papelao", -.4, .4, -.55, .55, 0)
    with p.cor("#3F6E9A"):
        p.torno("metal_pintado", [(.5, 0), (.5, .1), (.08, .16), (.08, 1.0)], (2.2, -.6, 2.9), Z, 12)
        p.torno("metal_pintado", [(.75, -.12), (.82, 0), (.75, .12), (.70, 0), (.75, -.12)], (2.2, -.4, 4.4), Y, 16)
    with p.cor("#C9CDCB"):
        for k in range(3):
            a = 2 * math.pi * k / 3
            dois(p, "metal_pintado", [(2.2, -.4, 4.4), (2.2 + .62 * math.cos(a), -.45, 4.4 + .62 * math.sin(a)), (2.2 + .62 * math.cos(a + .9), -.33, 4.4 + .62 * math.sin(a + .9))], .02)
        for k in range(8):
            a = 2 * math.pi * k / 8
            p.tubo("ferro", [(2.2, -.2, 4.4), (2.2 + .76 * math.cos(a), -.26, 4.4 + .76 * math.sin(a))], .02, 3, False)
    with p.em(mov(0, 2.6, 0), rot(Z, 200)):                   # cadeira
        with p.cor("#33383A"):
            for k in range(5):
                a = 2 * math.pi * k / 5
                barra(p, (0, 0, .5), (.95 * math.cos(a), .95 * math.sin(a), .22), .08, "metal_pintado", 4), p.torno("borracha", [(0, -.12), (.18, -.12), (.18, .12), (0, .12)], (.95 * math.cos(a), .95 * math.sin(a), .18), Y, 8)
            p.tubo("metal_pintado", [(0, 0, .4), (0, 0, 1.7)], .11, 7), barra(p, (0, -.8, 1.8), (0, -1.05, 3.2), .09, "metal_pintado", 4)
        with p.cor(VERD):
            p.macia("couro", -.95, .95, -.9, .9, 1.7, 2.1, .16, .03, 2, leve=True), p.macia("couro", -.9, .9, -1.25, -.95, 2.6, 4.4, .14, .03, 2, leve=True)
    p.solido(-3, 3, -1.4, 1.4, 0, 2.9)


@peca("arquivo_aco")
def arquivo_aco(p):
    """Arquivo de aço de quatro gavetas, a de cima aberta com pastas. Encosta na parede (y = 0)."""
    with p.cor("#8FA09A"):
        bx(p, "metal_pintado", -1.1, 1.1, 0, 2.2, 0, 6.2, "z-", .04)
        for k in range(4):
            z, d = .15 + 1.5 * k, 1.5 if k == 3 else 0
            bx(p, "metal_pintado", -1.0, 1.0, 2.2 + d - .1, 2.28 + d, z, z + 1.36, "", .03)
            if d:
                for x in (-.98, .90):
                    bx(p, "metal_pintado", x, x + .08, 2.2, 2.2 + d, z, z + .9)
                p.chao("metal_pintado", -.95, .95, 2.2, 2.2 + d, z + .05)
    with p.cor("#33383A"):
        for k in range(4):
            d = 1.5 if k == 3 else 0
            p.tubo("cromado", [(-.4, 2.3 + d, 1.0 + 1.5 * k), (-.4, 2.45 + d, 1.0 + 1.5 * k), (.4, 2.45 + d, 1.0 + 1.5 * k), (.4, 2.3 + d, 1.0 + 1.5 * k)], .05, 4)
    for k in range(7):
        with p.cor(("#D9B25A", "#C9A24A", "#EDEBE2")[k % 3]):
            y = 2.36 + .19 * k
            dois(p, "papelao", [(-.86, y, 4.8), (.86, y, 4.8), (.86, y + .05, 5.95 + .1 * (k % 2)), (-.86, y + .05, 5.95 + .1 * (k % 2))], .02)
    p.solido(-1.1, 1.1, 0, 2.3, 0, 6.2)


@peca("cooperativa")
def cooperativa(p):
    """Cooperativa Grão a Grão: loja e escritório, armazém de zinco, três silos com elevador, balança de caminhão, bomba de diesel e caixa-d'água."""
    r = random.Random(23)
    # ---------------------------------------------------------------- pátio de concreto, terra no fundo
    with p.cor("#D3CDBF"):
        p.chao("concreto", -100, 100, -47, 0, ZA)
        for a, b in ((-88, -14), (10, 92)):
            p.chao("concreto", a, b, 0, 12, ZA + .04)
    with p.cor("#D9C2A8"):
        p.chao("terra", -100, 100, -100, -47, ZA)
    with p.cor(AMAR):
        for x in (-66, 46):
            vira(p, "pintura", [(x, -17, ZF + .01), (x + 7, -14.2, ZF + .01), (x, -11.4, ZF + .01)], Z)
        for a, b, c, d in ((-33.4, 17.4, -20.8, -20.3), (-33.4, 17.4, -6.5, -6.0), (-33.4, -32.9, -20.8, -6.0), (16.9, 17.4, -20.8, -6.0)):
            p.chao("pintura", a, b, c, d, ZF + .02)
    with p.cor("#A9A294"):                                   # plataforma da balança
        for k in range(5):
            p.chao("chapa_xadrez", -32.6 + 9.85 * k, -23.0 + 9.85 * k, -20.0, -6.8, ZF + .03)
    with p.cor("#6E7572"):
        for y in (-20.2, -6.6):
            p.chao("metal_pintado", -33, 17, y - .16, y + .16, ZF + .05)
    # mureta da frente com a placa
    with p.cor(CALF):
        for a, b in ((-100, -89), (-13, 9), (93, 100)):
            bx(p, "parede", a, b, 1.4, 2.4, 0, 3.4, "z-", .06)
            p.solido(a, b, 1.3, 2.5, 0, 3.6)
        for x in (-12, 8):
            bx(p, "parede", x - .9, x + .9, 1.0, 2.8, 0, 9.8, "z-", .08)
            p.solido(x - .9, x + .9, 1.0, 2.8, 0, 10)
    with p.cor(VERD):
        for a, b in ((-100, -89), (-13, 9), (93, 100)):
            bx(p, "parede", a - .05, b + .05, 1.3, 2.5, 3.4, 3.8, "", .05)
        for x in (-12, 8):
            bx(p, "parede", x - 1.0, x + 1.0, .9, 2.9, 9.8, 10.3, "", .06)
    with p.como("Placa"):
        for s in (1, -1):
            with p.em(mov(-2, 1.9, 0), *([] if s > 0 else [rot(Z, 180)])):
                placa_f(p, "cooperativa", 0, .30, 7.2, 18.6, esp=.3)
    for x in (-9, -5, -1, 3.4, -94, 96):
        moita(p, x, 4.4, 0, r.uniform(1.0, 1.4), 1, 5)
    # cerca de tela do fundo e dos lados
    cerca(p, -100, -4, -99.4, 8, 6), cerca(p, 12, 100, -99.4, 8, 6)
    for x in (-99.5, 99.5):
        with p.em(mov(x, 0, 0), rot(Z, 90)):
            cerca(p, -99.4, -2, 0, 8.1, 6)
    # ---------------------------------------------------------------- loja e escritório
    X0, X1, YF, YT, PZ, H = -92.0, -42.0, -50.0, -88.0, .3, 12.4
    XM = -64.0
    piso(p, "granilite", X0 - .8, X1 + .8, YT - .3, YF + 3.6, PZ)
    V = [(-89, -79, 2.8, 9.2), (-76, -68, PZ, 9.4), (-60.5, -56, PZ, 8.6), (-53, -45, 3.0, 8.6)]
    parede2(p, "x", YF, X0, X1, PZ, H, V, 1, CALF, "", "#DCE2D2")
    parede2(p, "x", YT, X0, X1, PZ, H, [(-83, -78.4, PZ, 8.4)], -1, "#DDD6C4", "", "#DCE2D2")
    parede2(p, "y", X0, YT, YF, PZ, H, [(-72, -64, 5.0, 9.0)], -1, "#E3DCCB", "", "#DCE2D2")
    parede2(p, "y", X1, YT, YF, PZ, H, [(-66, -61.4, PZ, 8.4)], 1, "#E3DCCB", "", "#E9DFC4")
    parede2(p, "y", XM, YT, YF, PZ, H, [(-58, -53.4, PZ, 8.4), (-84, -79.4, PZ, 8.4)], 1, "#E9DFC4", "", "#DCE2D2")
    parede2(p, "x", -70, XM, X1, PZ, H, [(-50, -45.4, PZ, 8.4)], 1, "#E9DFC4", "azulejo_branco", "#E3E0D4")
    with p.cor(VERD):
        for a, b in ((X0 - .3, V[1][0]), (V[1][1], V[2][0]), (V[2][1], X1 + .3)):
            bx(p, "parede", a, b, YF + E / 2, YF + E / 2 + .1, 0, 2.6, "y- z-")
        for x, s in ((X0, -1), (X1, 1)):
            for a, b in (((YT, YF),) if s < 0 else ((YT, -66), (-61.4, YF))):
                bx(p, "parede", *sorted((x + s * E / 2, x + s * (E / 2 + .1))), a, b, 0, 2.6, "z-")
    for v in (V[0], V[3]):
        with p.cor("#6E7A74"):
            for x in np.linspace(v[0], v[1], 4):
                bx(p, "metal_pintado", x - .10, x + .10, YF - .14, YF + .14, v[2], v[3])
            bx(p, "metal_pintado", v[0], v[1], YF - .12, YF + .12, (v[2] + v[3]) / 2 + 1.2, (v[2] + v[3]) / 2 + 1.4)
        with p.como("Vidro"):
            vira(p, VID, [(v[0], YF, v[2]), (v[1], YF, v[2]), (v[1], YF, v[3]), (v[0], YF, v[3])], Y)
    with p.como("Vidro"):
        vira(p, VID, [(X0, -72, 5), (X0, -64, 5), (X0, -64, 9), (X0, -72, 9)], -X)
    for x, y, g, w in ((-60.6, YF - .3, -104, 4.4), (-83.1, YT + .3, 100, 4.5), (XM - .3, -53.5, -162, 4.4)):
        with p.em(mov(x, y, PZ), rot(Z, g)):
            folha(p, w, 8.0, VERD2)
    with p.como("Cima"), p.cor("#E3E0D4"):
        p.chao("teto_gesso", X0, X1, YT, YF, H - 1.2, baixo=True)
    with p.como("Telha"):
        with p.cor("#B9C0BD"):
            for z, s in ((H + 1.4, 1), (H + 1.25, -1)):
                vira(p, "zinco", [(X0 - .6, YF - .2, z + 2.4), (X1 + .6, YF - .2, z + 2.4), (X1 + .6, YT - 1.2, z - .8), (X0 - .6, YT - 1.2, z - .8)], (0, 0, s))
        with p.cor(CALF):
            bx(p, "parede", X0 - .3, X1 + .3, YF - .35, YF + .35, H, H + 5.4, "z-")
            for x, s in ((X0 - .2, -1), (X1 + .2, 1)):
                vira(p, "parede", [(x, YF, H), (x, YT, H), (x, YT, H + .7), (x, YF, H + 3.8)], (s, 0, 0))
        with p.cor(VERD):
            bx(p, "parede", X0 - .45, X1 + .45, YF - .5, YF + .5, H + 5.4, H + 5.9, "", .06)
    with p.como("Placa"):
        placa_f(p, "cooperativa", -67, YF + .75, H + 2.7, 30, esp=.3)
        placa_f(p, "escritorio", -58.2, YF + .5, 9.8, 4.6, esp=.1)
    toldo(p, -91, -67, 10.4, YF + .3, 5.0, 1.4, (VERD, "#EDE4D0"), 1.6)
    for x, y in ((-85, -60), (-71, -60), (-78, -78), (-53, -60), (-53, -79)):
        lampada(p, x, y, H - 1.2, 4)
    with p.cor("#C49A6C"):                                   # balcão da loja
        bx(p, "mogno", -71.4, -69.0, -83.6, -68, PZ, 3.7, "z-", .05), bx(p, "mogno", -71.8, -68.6, -84, -67.6, 3.7, 4.0, "", .06)
    with p.cor("#33383A"):
        bx(p, "plastico_bege", -71.2, -69.4, -72.4, -70.6, 4.0, 4.9, "z-", .06), bx(p, "plastico_bege", -71.0, -70.4, -72.2, -70.8, 4.9, 5.9, "z-", .05)
    with p.cor("#C9CDCB"):                                   # balança de prato
        p.torno("inox", [(.9, 0), (.9, .12), (.2, .2), (.2, .5), (.8, .62), (.9, .72), (.75, .68), (0, .64)], (-70.2, -78, 4.0), Z, 16)
    p.solido(-71.8, -68.6, -84, -67.6, 0, 4.0)
    # ---------------------------------------------------------------- armazém de zinco
    A0, A1, AF, AT, AH = -34.0, 34.0, -52.0, -96.0, 16.0
    with p.cor("#A9A294"):
        p.chao("cimento", A0, A1, AT, AF + 6, ZA + .05)
    P1, P2, PL, PF2 = (-26, -8, 0, 13.0), (8, 26, 0, 13.0), (-74, -69, 0, 9.0), (-3, 2, 0, 9.0)
    with p.cor("#D8D3C6"):
        for a, b in ((A0, P1[0]), (P1[1], P2[0]), (P2[1], A1)):
            bx(p, "bloco_pintado", a, b, AF - .4, AF + .4, 0, 3.4, "z-", .05), p.solido(a, b, AF - .4, AF + .4, 0, 3.4)
        for a, b in ((A0, PF2[0]), (PF2[1], A1)):
            bx(p, "bloco_pintado", a, b, AT - .4, AT + .4, 0, 3.4, "z-", .05), p.solido(a, b, AT - .4, AT + .4, 0, 3.4)
        for x in (A0, A1):
            for a, b in ((AT, PL[0]), (PL[1], AF)):
                bx(p, "bloco_pintado", x - .4, x + .4, a, b, 0, 3.4, "z-", .05), p.solido(x - .4, x + .4, a, b, 0, 3.4)
    chapa2(p, "x", AF, A0, A1, 3.4, AH, [(*P1[:2], 0, 13), (*P2[:2], 0, 13)], 1)
    chapa2(p, "x", AT, A0, A1, 3.4, AH, [(*PF2[:2], 0, 9)], -1)
    for x, s in ((A0, -1), (A1, 1)):
        chapa2(p, "y", x, AT, AF, 3.4, AH, [(*PL[:2], 0, 9), (-64, -56, 9.6, 13)], s)
    porta_aco(p, P1[0], P1[1], 13, AF + .5, VERD, .96, fundo=False, parede="cimento"), porta_aco(p, P2[0], P2[1], 13, AF + .5, VERD, .30, fundo=False, parede="cimento")
    p.solido(P2[0], P2[1], AF - .4, AF + .4, 13 * .30, 13)
    ym = (AF + AT) / 2
    with p.como("Telha"):
        for z, s, tm in ((AH + .4, 1, ZINC), (AH + .25, -1, "#A9B0AE")):
            with p.cor(tm):
                for ya, yb, za, zb in ((AF + 2.6, ym, z - .4, z + 5.6), (ym, AT - 2.6, z + 5.6, z - .4)):
                    vira(p, "zinco", [(A0 - 1.6, ya, za), (A1 + 1.6, ya, za), (A1 + 1.6, yb, zb), (A0 - 1.6, yb, zb)], (0, 0, s))
        with p.cor(VERD):
            p.tubo("metal_pintado", [(A0 - 1.7, ym, AH + 6.1), (A1 + 1.7, ym, AH + 6.1)], .35, 6)
            bx(p, "metal_pintado", A0 - 1.8, A1 + 1.8, AF + 2.5, AF + 2.9, AH - .7, AH + .2)
        with p.cor(ZINC):
            for x, s in ((A0, -1), (A1, 1)):
                for ss, tm in ((s, ZINC), (-s, "#A9B0AE")):
                    with p.cor(tm):
                        vira(p, "zinco", [(x + ss * .1, AF, AH), (x + ss * .1, AT, AH), (x + ss * .1, ym, AH + 5.6)], (ss, 0, 0))
    p.solido(A0 - 1.6, A1 + 1.6, AT - 2.6, AF + 2.6, AH, AH + 5, tipo="leve")
    with p.cor("#6E7572"):                                   # tesouras de ferro acompanhando o telhado
        for x in np.linspace(A0 + 8.5, A1 - 8.5, 5):
            with p.como("Cima"):
                bx(p, "metal_pintado", x - .16, x + .16, AT, AF, AH - .9, AH - .5)
                for s, y in ((1, AF), (-1, AT)):
                    barra(p, (x, y, AH + .1), (x, ym, AH + 5.4), .16, "metal_pintado", 4)
                for k in range(1, 6):
                    y0, y1 = AT + (AF - AT) * k / 6, AT + (AF - AT) * (k + (1 if k < 3 else -1)) / 6
                    f = lambda y: AH + 5.3 * (1 - abs(y - ym) / (AF - ym))
                    barra(p, (x, y0, AH - .7), (x, y0, f(y0)), .10, "metal_pintado", 4), barra(p, (x, y0, f(y0)), (x, y1, AH - .7), .10, "metal_pintado", 4)
    with p.como("Placa"):
        placa_f(p, "cooperativa", 0, AF + .7, 14.7, 13.0, esp=.2)
    for x in (-20, 0, 20):
        for y in (-62, -84):
            lampada(p, x, y, AH - 1.0, 5)
    # divisória do milho
    with p.cor(MAD):
        for k in range(4):
            bx(p, "tabua", 9.6, 10.0, AT + .5, -77, .3 + 1.5 * k, 1.7 + 1.5 * k, "", .04)
        for y in (AT + 4, -85, -77.2):
            bx(p, "tabua", 9.3, 10.3, y - .3, y + .3, 0, 7.0, "", .05)
    p.solido(9.4, 10.2, AT, -77, 0, 6.6)
    # passarela com escada na parede do fundo
    CZ = 8.6
    with p.cor("#8E8A80"):
        p.chao("chapa_xadrez", A0 + .5, -8, AT + .5, AT + 5.5, CZ), p.chao("chapa_xadrez", A0 + .5, -8, AT + .5, AT + 5.5, CZ - .2, baixo=True)
    with p.cor("#E0A92C"):
        for x in np.linspace(A0 + 5.4, -8.2, 6):
            bx(p, "metal_pintado", x - .10, x + .10, AT + 5.2, AT + 5.4, CZ - .2, CZ + 3.4)
        for z in (1.7, 3.3):
            bx(p, "metal_pintado", A0 + 5.4, -8, AT + 5.22, AT + 5.38, CZ + z, CZ + z + .14)
        bx(p, "metal_pintado", A0 + .5, -8, AT + 5.3, AT + 5.6, CZ - .5, CZ)
        for x in (A0 + 5.5, -8.2, -21):
            bx(p, "metal_pintado", x - .2, x + .2, AT + 5.0, AT + 5.4, 0, CZ)
        nd = 12
        for k in range(nd):
            y, z = AT + 5.5 + 13 * (nd - 1 - k) / nd, CZ * (k + 1) / nd
            bx(p, "chapa_xadrez", A0 + .6, A0 + 4.6, y, y + 13 / nd + .1, z - .14, z)
            p.solido(A0 + .5, A0 + 4.7, y, y + 13 / nd + .08, max(-.2, z - 1.2), z, tipo="chao")
        barra(p, (A0 + 4.7, AT + 18.5, .3), (A0 + 4.7, AT + 5.5, CZ), .2, "metal_pintado", 4), barra(p, (A0 + 4.7, AT + 18.5, 3.5), (A0 + 4.7, AT + 5.5, CZ + 3.3), .10, "metal_pintado", 4)
    p.solido(A0, -8, AT, AT + 5.5, CZ - .5, CZ, tipo="chao")
    p.solido(A0 + 5.2, -8, AT + 5.2, AT + 5.5, CZ, CZ + 3.4), p.solido(-8.2, -7.9, AT, AT + 5.5, CZ, CZ + 3.4)
    # esteira que sobe para o elevador
    with p.cor("#C7B07A"):
        for s in (-1, 1):
            barra(p, (22, -88 + s * 1.1, 1.4), (50, -88 + s * 1.1, 13.4), .22, "metal_pintado", 4)
        for x in (28, 40):
            z = 1.4 + 12 * (x - 22) / 28
            for s in (-1, 1):
                barra(p, (x, -88 + s * 1.1, z), (x, -88 + s * 1.8, 0), .16, "metal_pintado", 4)
    with p.cor("#3A3D3E"):
        vira(p, "borracha", [(22, -89.0, 1.6), (50, -89.0, 13.6), (50, -87.0, 13.6), (22, -87.0, 1.6)], (-.4, 0, 1)), vira(p, "borracha", [(22, -89.0, 1.4), (50, -89.0, 13.4), (50, -87.0, 13.4), (22, -87.0, 1.4)], (.4, 0, -1))
    p.solido(21, 33.6, -89.4, -86.6, 0, 6)
    # ---------------------------------------------------------------- silos e elevador de grãos
    silo_forma(p, 48.5, -70, 8.6, 34, "coop_silo"), silo_forma(p, 69, -70, 8.6, 34), silo_forma(p, 89.5, -70, 8.6, 34)
    with p.em(mov(56, -88, 0)):
        with p.cor("#C7B07A"):
            torre(p, 5.0, 3.6, 0, 52, 8, .2, "metal_pintado")
            bx(p, "metal_pintado", -1.0, 1.0, -.8, .8, .5, 54, "z-"), bx(p, "metal_pintado", -2.4, 2.4, -2.2, 2.2, 52, 57, "", .3)
        p.solido(-2.6, 2.6, -2.6, 2.6, 0, 50)
    with p.cor("#C3CAC8"), p.como("Cima"):
        for x in (48.5, 69, 89.5):
            p.tubo("metal_pintado", [(56, -87, 53), (x, -71, 42.4)], .5, 8)
    # ---------------------------------------------------------------- ilha da bomba de diesel
    with p.cor("#D9D3C2"):
        prisma(p, "cimento", arco2(3, -26.5, 1.9, 90, 270, 6) + arco2(15, -26.5, 1.9, -90, 90, 6), 0, .5)
    p.solido(1.1, 16.9, -28.4, -24.6, -1, .5, tipo="chao")
    with p.cor(AMAR):
        for x in (2.2, 15.8):
            p.torno("metal_pintado", [(.32, .5), (.32, 3.6), (0, 3.8)], (x, -26.5, 0), Z, 9)
            p.solido(x - .3, x + .3, -26.8, -26.2, 0, 3.8)
    # postes de luz do pátio
    for x, y in ((-96, -44), (38, -46), (96, -44)):
        with p.cor("#8B9396"):
            cano(p, "metal_pintado", [(x, y, 0), (x, y, 19), (x, y + 5, 19.6)], .3, 7, 1.6, 4)
        with p.como("LuzPoste"), p.cor("#EAF2F0"):
            bx(p, "luz", x - .5, x + .5, y + 4.2, y + 6.4, 19.1, 19.3, "z+")
        p.ponto("Refletor", x, y + 5.2, 18.6)
        p.solido(x - .4, x + .4, y - .4, y + .4, 0, 19)
    for x, y, s in ((-97, -62, 1.7), (-96, -90, 1.5), (38, -97, 1.6), (99, -84, 1.6), (-38, -97, 1.4), (24, 4.0, 1.0)):
        tufo(p, x, y, s, 2.0 * s)
    for n, x, y, z, g in (
            ("Onibus", -8, -13.4, 0, -90), ("Gente", 37, -33, 0, 65), ("Gente", -35, -42, 0, -44), ("Gente", -4, -43, 0, 10), ("Torre", -52, -32, 0, 0), ("Diesel", 9, -26.5, .5, 0), ("Balanca", 24, -29, 0, 0), ("Caminhao", 74, -38, 0, 90), ("Carreta", -84, -34, 0, 90),
            ("Empilhadeira", -12, -64, ZA, 25), ("Sacaria", -22, -76, ZA, 0), ("Sacaria", -15, -76, ZA, 4), ("Sacaria2", -8, -76, ZA, -3), ("Sacaria2", -22, -84, ZA, 90), ("Sacaria", 3, -60, ZA, 90), ("Milho", 22.0, -86.6, ZA, 0),
            ("Pallet", 30, -60, ZA, 90), ("Pallet", 30, -66, ZA, 80), ("Compressor", -30.4, -58, ZA, 90), ("Extintor", -33.4, -67, ZA, -90), ("Tambor", 40, -52, 0, 0), ("Tambor2", 43, -53, 0, 30),
            ("Prateleira", -87.4, YT + .3, PZ, 0), ("Prateleira", X0 + .3, -80, PZ, -90), ("Prateleira", X0 + .3, -57, PZ, -90), ("GondolaC", -80.6, -66, PZ, 90), ("SacariaLoja", -73.6, -86, PZ, 90), ("Geladeira", XM - 1.9, -74, PZ, 90),
            ("MesaEsc", -48, -57.5, PZ, 90), ("Arquivo", -57.4, -69.6, PZ, 0), ("Arquivo", -60.0, -69.6, PZ, 0), ("Radio", -45, -52.2, PZ, 180), ("Maca", -46, -80, PZ, 90), ("Estante", -56, YT + 1.9, PZ, 0), ("Filtro", -62.4, -76, PZ, -90),
            ("Pneus", -38, -92, 0, 0), ("Entulho", 92, -94, 0, 0), ("Arvore", -95, -96, 0, 0), ("Cadeira", -53, -53, PZ, 150),
            ("Vaga", -78, -56, PZ, 0), ("Vaga", -66, -86, PZ, 0), ("Vaga", -51, -64, PZ, 0), ("Vaga", -20, AT + 3, CZ, 0), ("Vaga", 4, -90, ZA, 0), ("Vaga", 60, -56, 0, 0)):
        p.ponto(n, x, y, z, g)
