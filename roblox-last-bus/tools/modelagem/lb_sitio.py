"""lb_sitio.py — casinhas, venda, banca, outdoors e móveis de casa de roça do Vale do Sossego. Lotes com a frente em y = 0. Story: LASTBUS-ROCA"""
from lb_roca import *
from lb_predios import *
from lb_moveis import garrafas, caixinhas, fita

MAD, MAD2 = "#D6B68C", "#8F6C4C"


# ------------------------------------------------------------------------------------------------ casas e comércio de beira de estrada
@peca("casa_sitio30")
def casa_sitio(p):
    """Casa de sítio: varanda de fora a fora, telha velha, tijolo aparecendo no reboco e varal do lado. Lote de 30."""
    W, yf, yt, H = 12.4, -16.0, -38.0, 10.0
    V = [(-1.9, 1.9, .5, 7.9), (-9.4, -5.4, 3.4, 7.6), (5.4, 9.4, 3.4, 7.6)]
    paredes(p, -W, W, 0, H, V, "#E9D9B0", mat="reboco_podre", lat="reboco_podre", tom_l="#E3D4AE", y0=yt, y1=yf)
    with p.em(mov(0, yf, 0)):
        barrado(p, -W, W, 2.6, 0, [(-1.9, 1.9, 0, 8)], "#4E7F86")
        porta_casa(p, -1.9, 1.9, 7.9, 0, "#4E7F86", .5)
        for v in V[1:]:
            janela(p, *v, 0, "veneziana", "#4E7F86")
    telhado(p, -W, W, yt, yf, H, 6.0, beiral=.5, tom_e="#E3D4AE")
    with p.como("Telha"):                                   # varanda
        Q = [(-W - .4, yf + 8.6, 8.0), (W + .4, yf + 8.6, 8.0), (W + .4, yf - .4, 10.3), (-W - .4, yf - .4, 10.3)]
        vira(p, "telha", Q, (0, .3, 1))
        with p.cor("#8F6C4C"):
            vira(p, "tabua", [(a, b, c - .2) for a, b, c in Q], (0, -.3, -1))
            bx(p, "tabua", -W - .3, W + .3, yf + 8.2, yf + 8.5, 7.5, 8.05)
    with p.cor(MAD2):
        for x in (-W + .3, -5.6, 5.6, W - .3):
            bx(p, "tabua", x - .3, x + .3, yf + 7.9, yf + 8.5, .5, 7.6, "", .05)
        for a, b in ((-W + .5, -5.8), (5.8, W - .5)):
            for z in (2.6, 3.6):
                bx(p, "tabua", a, b, yf + 8.1, yf + 8.3, z, z + .28)
            for x in np.linspace(a + .6, b - .6, 6):
                bx(p, "tabua", x - .11, x + .11, yf + 8.1, yf + 8.3, .5, 2.7)
    with p.cor("#B4684C"):
        p.chao("lajota", -W, W, yf, yf + 8.8, .5)
        bx(p, "cimento", -W, W, yf + 8.6, yf + 8.9, 0, .5, "z-"), bx(p, "cimento", -2.6, 2.6, yf + 8.9, yf + 10.2, 0, .25, "z-")
    with p.em(mov(-8.6, yf + 4, .5), rot(Z, 4)):            # cadeira de fio, bicicleta encostada
        with p.cor("#5D7F78"):
            for s in (-.7, .7):
                p.tubo("metal_pintado", [(s, .8, 0), (s, .7, 1.5), (s, -.7, 1.4), (s, -1.0, 3.6)], .07, 5), p.tubo("metal_pintado", [(s, -.7, 1.4), (s, -.9, 0)], .07, 5)
            p.malha("plastico_bege", [[(-.7, .7, 1.52), (.7, .7, 1.52)], [(-.7, -.7, 1.42), (.7, -.7, 1.42)], [(-.7, -1.0, 3.5), (.7, -1.0, 3.5)]], dupla=.04)
    with p.em(mov(9.0, yf + 1.0, .5)):                       # vasos de lata
        for x, t_ in ((-1.4, "#B4382A"), (0, "#3F6E9A"), (1.5, "#D9A62E")):
            with p.cor(t_):
                p.torno("metal_pintado", [(.42, 0), (.50, .9), (.44, .9), (.40, .7), (0, .7)], (x, 0, 0), Z, 10)
            moita(p, x, 0, .8, .62, 0, 4)
    with p.cor("#8F6C4C"):                                   # varal
        for y in (-34, -14):
            p.tubo("tabua", [(-14.2, y, 0), (-14.2, y, 6.4)], .18, 5)
    p.tubo("linho", [(-14.2, -34, 6.2), (-14.2, -24, 5.5), (-14.2, -14, 6.2)], .04, 3, False)
    for k, (t_, w, h) in enumerate((("#E9E4D6", 2.6, 3.0), ("#B5483A", 1.8, 2.4), ("#E9E4D6", 2.4, 3.2), ("#4F6484", 1.5, 2.8), ("#D9A62E", 2.0, 2.2))):
        y = -31 + 3.5 * k
        with p.cor(t_), p.como("Placa"):
            G = [[(-14.2 + .35 * u * math.sin(2.2 * v + k), y - w / 2 + w * v, 5.6 - .2 * math.sin(math.pi * (y + 34) / 20) - h * u) for v in np.linspace(0, 1, 5)] for u in np.linspace(0, 1, 5)]
            p.malha("tecido_cortina", G, dupla=.03)
    parabolica(p, 8.0, yt + 6, H + 2.6, 1.8, 30)
    for x, y, r in ((-12.8, -5, 2.0), (12.4, -5.4, 1.7)):
        moita(p, x, y, 0, r, 0 if x < 0 else 2, 7)
    with p.cor("#A89C88"):
        p.chao("terra", -2.4, 2.4, yf + 10, 0, .05)
    p.solido(-W, W, yt, yf, 0, H + 4)
    for x in (-W + .3, -5.6, 5.6, W - .3):
        p.solido(x - .3, x + .3, yf + 7.9, yf + 8.5, 0, 7.6)
    p.solido(-W, W, yf, yf + 8.8, -.5, .5, tipo="chao")


@peca("venda30")
def venda(p):
    """Venda do Seu Tonho: secos e molhados, banco comprido e bandeirinha de festa. Lote de 30, fechada com tábua."""
    W, yf, yt, H = 13.4, -10.0, -36.0, 11.0
    V = [(-10.6, -3.2, 0, 8.6), (1.2, 8.6, 0, 8.6)]
    paredes(p, -W, W, 0, H, V, "#D9863E", tom_l="#C87A3A", y0=yt, y1=yf)
    with p.em(mov(0, yf, 0)):
        barrado(p, -W, W, 2.8, 0, V, "#7A3B26")
        for a, b, _, z in V:
            porta_aco(p, a, b, z, 0, "#8E9698" if a < 0 else "#7A9A6E", 0)
        for a, b, g in ((-11.2, -2.6, 9), (-11.2, -2.6, -7)):
            with p.em(mov((a + b) / 2, .16, 4.4 + g * .06), rot(Y, g)), p.cor(MAD):
                bx(p, "tabua", -4.6, 4.6, 0, .22, -.42, .42)
        platibanda(p, -W, W, H, 2.6, "#D9863E", degrau=True)
        with p.como("Placa"):
            placa_f(p, "venda", 0, .55, 12.7, 17.6, esp=.4)
            placa_f(p, "lousa_preco", 11.2, .35, 4.8, 3.2, esp=.12)
            placa_f(p, "caldo_cana", -1.0, .35, 6.6, 3.6, esp=.10)
    with p.como("Telha"):
        Q = [(-W, yf + 7.4, 8.4), (W, yf + 7.4, 8.4), (W, yf + .1, 10.4), (-W, yf + .1, 10.4)]
        with p.cor("#B9B2A6"):
            vira(p, "zinco", Q, (0, .3, 1)), vira(p, "zinco", [(a, b, c - .1) for a, b, c in Q], (0, -.3, -1))
    with p.cor(MAD2):
        for x in (-W + .4, 0, W - .4):
            p.tubo("tabua", [(x, yf + 7, 0), (x, yf + 7, 8.4)], .24, 6)
    with p.cor("#A89C88"):
        p.chao("cimento", -W, W, yf, yf + 8, .22), bx(p, "cimento", -W, W, yf + 7.8, yf + 8.1, 0, .22, "z-")
    with p.cor(MAD):
        bx(p, "tabua", -3.0, 6.0, yf + 1.0, yf + 2.3, 1.55, 1.8)
        for x in (-2.4, 1.5, 5.4):
            bx(p, "tabua", x - .2, x + .2, yf + 1.1, yf + 2.2, .2, 1.55)
    for x, y, g in ((-11.4, yf + 2, 0), (-9.2, yf + 1.6, 40)):
        with p.em(mov(x, y, .22), rot(Z, g)):
            caixote(p, -.9, .9, -.7, .7, 0, 1.3, 3, False)
    with p.como("Placa"):                                   # bandeirinhas
        T_ = ["#C2402E", "#E9C24A", "#3F8E6A", "#3F6E9A", "#E9E4D6"]
        for a, b in (((-W, yf + 7, 8.2), (0, yf + 7, 8.2)), ((0, yf + 7, 8.2), (W, yf + 7, 8.2)), ((-W, yf + 7, 8.2), (-W, -.4, 7.4)), ((W, yf + 7, 8.2), (W, -.4, 7.4)), ((-W, -.4, 7.4), (0, -.4, 7.2)), ((0, -.4, 7.2), (W, -.4, 7.4))):
            f = lambda t_: tuple(a[i] + (b[i] - a[i]) * t_ - (1.0 * 4 * t_ * (1 - t_) if i == 2 else 0) for i in range(3))
            p.tubo("linho", [f(t_) for t_ in np.linspace(0, 1, 6)], .03, 3, False)
            n = max(3, int(math.dist(a, b) / 1.5))
            for k in range(n):
                c, d = f((k + .22) / n), f((k + .78) / n)
                m = tuple((c[i] + d[i]) / 2 - (.42 if i == 2 else 0) for i in range(3))
                P = [c, d, (d[0], d[1], d[2] - .95), m, (c[0], c[1], c[2] - .95)]
                with p.cor(T_[k % 5]):
                    dois(p, "tecido_cortina", P, .02)
    with p.cor(MAD2):
        for x in (-W, 0, W):
            p.tubo("tabua", [(x, -.4, 0), (x, -.4, 7.6)], .14, 5)
    caixa_dagua(p, 9.4, yt + 5, H + .2, 1.8)
    laje(p, -W, W, H, yt, yf)
    p.solido(-W, W, yt, yf, 0, H + 2.6)
    p.solido(-W, W, yf, yf + 8, -.5, .22, tipo="chao")
    for x in (-W + .4, 0, W - .4):
        p.solido(x - .25, x + .25, yf + 6.7, yf + 7.3, 0, 8.4)


@peca("banca_beira")
def banca_beira(p):
    """Barraca de fruta na beira da pista: bambu, lona listrada, melancia e caldo de cana."""
    with p.cor("#C9B07A"):
        for x in (-6.4, 6.4):
            for y, z in ((-2.6, 7.4), (2.6, 8.8)):
                p.tubo("madeira_pintada", [(x, y, 0), (x, y, z)], .17, 6)
                for k in range(1, 5):
                    p.torno("madeira_pintada", [(.18, -.05), (.21, 0), (.18, .05)], (x, y, z * k / 5), Z, 6)
            p.tubo("madeira_pintada", [(x, -3.4, 7.2), (x, 3.6, 9.1)], .13, 5)
        for y, z in ((-2.6, 7.45), (2.6, 8.85)):
            p.tubo("madeira_pintada", [(-6.9, y, z), (6.9, y, z)], .13, 5)
    with p.como("Placa"):
        for k in range(9):
            a, b = -7 + 14 * k / 9, -7 + 14 * (k + 1) / 9
            with p.cor(("#3F8E6A", "#EDE4D0")[k % 2]):
                G = [[(u, y, 7.5 + (y + 3.6) * .27 - .35 * math.sin(math.pi * (y + 3.6) / 7.6)) for u in (a, b)] for y in np.linspace(-3.6, 4.0, 5)]
                p.malha("lona", G, dupla=.05)
                p.malha("lona", [[(a, 4.0, 9.55), (b, 4.0, 9.55)], [(a, 4.05, 8.7), (b, 4.05, 8.7)]], dupla=.03)
        placa_f(p, "caldo_cana", 0, 4.25, 6.7, 7.2, esp=.12)
        placa_f(p, "lousa_preco", 5.0, 3.3, 2.0, 2.7, esp=.10)
    with p.cor("#C9B07A"):
        for x in (-2.6, 2.6):
            p.tubo("linho", [(x, 4.18, 8.1), (x, 3.0, 8.9)], .04, 3, False)
    with p.cor(MAD):
        for x0, x1 in ((-6, -.4), (.4, 6)):
            for k in range(3):
                bx(p, "tabua", x0, x1, .2 + 1.0 * k, 1.1 + 1.0 * k, 2.6 - .28 * k, 2.78 - .28 * k)
            bx(p, "tabua", x0, x1, 3.1, 3.25, 1.7, 2.5)
            for x in (x0 + .3, x1 - .3):
                bx(p, "tabua", x - .16, x + .16, .3, 3.0, 0, 2.2)
    z = lambda y: 2.80 - .28 * (y - .6)
    for k in range(6):                                       # melancias
        x, y = -5.2 + 1.55 * (k % 3), .75 + 1.35 * (k // 3)
        with p.cor(("#3E7A3A", "#2F6434")[k % 2]):
            p.torno("liso", [(0, -.80), (.42, -.62), (.60, 0), (.42, .62), (0, .80)], (x, y, z(y) + .5), X, 12)
        with p.cor("#A9C77A"):
            for a in range(4):
                t_ = a * math.pi / 2 + .4
                p.tubo("liso", [(x - .5, y + .50 * math.cos(t_), z(y) + .5 + .50 * math.sin(t_)), (x, y + .60 * math.cos(t_), z(y) + .5 + .60 * math.sin(t_)), (x + .5, y + .50 * math.cos(t_), z(y) + .5 + .50 * math.sin(t_))], .05, 3)
    for k in range(18):                                      # laranja, manga, limão
        x, y = 1.0 + .58 * (k % 9), .7 + .9 * (k // 9)
        with p.cor(("#E08A2A", "#E9B23A", "#7FA63C")[(k % 9) // 3]):
            p.torno("liso", [(0, -.27), (.20, -.19), (.28, 0), (.20, .19), (0, .27)], (x, y, z(y) + .27), Z, 8)
    for k in range(3):                                       # cana encostada, abacaxi
        with p.cor("#8FA05A"):
            p.tubo("madeira_pintada", [(-6.2 + .3 * k, -2.4, 0), (-6.0 + .35 * k, -2.9, 8.8)], .12, 5)
    for k in range(4):
        x, y = 1.3 + 1.2 * k, 2.55
        with p.cor("#C9913A"):
            p.torno("papelao", [(0, 0), (.30, .06), (.36, .4), (.26, .85), (0, .9)], (x, y, z(y)), Z, 9)
        for m in range(4):
            a = m * math.pi / 2
            with p.cor("#5E8A44"):
                dois(p, "liso", [(x - .12 * math.sin(a), y + .12 * math.cos(a), z(y) + .85), (x + .12 * math.sin(a), y - .12 * math.cos(a), z(y) + .85), (x + .34 * math.cos(a), y + .34 * math.sin(a), z(y) + 1.6)], .02)
    with p.em(mov(-3.4, -1.2, 0)):
        caixote(p, -1, 1, -.7, .7, 0, 1.4, 3)
    with p.em(mov(3.2, -1.4, 0), rot(Z, 12)):
        with p.cor("#3F6E9A"):
            p.macia("plastico_bege", -1.3, 1.3, -.8, .8, 0, 1.7, .14, 0, 1, leve=True)
        with p.cor(CAL):
            p.macia("plastico_bege", -1.4, 1.4, -.9, .9, 1.7, 2.05, .12, 0, 1, leve=True)
    p.solido(-6.2, 6.2, .2, 3.3, 0, 3.2)
    for x in (-6.4, 6.4):
        for y in (-2.6, 2.6):
            p.solido(x - .25, x + .25, y - .25, y + .25, 0, 8)


def outdoor(p, nome):
    """Outdoor de estrada: três pés de eucalipto, passarela e duas luminárias."""
    with p.cor("#B7A48C"):
        for x in (-10.5, 0, 10.5):
            p.tubo("tabua", [(x, -.6, -.4), (x, -.6, 19.6)], .5, 7, raios=[.55, .42])
            barra(p, (x, -.8, 12), (x, -7.0, 0), .28, "tabua", 6)
        for z in (7.4, 12.4, 17.6):
            bx(p, "tabua", -13.6, 13.6, -.25, .05, z, z + .5)
    with p.como("Placa"):
        placa_f(p, nome, 0, .45, 12.8, 27.6, esp=.35, borda="#D9D3C2")
    with p.cor("#6E7572"):
        for x in (-7, 7):
            cano(p, "metal_pintado", [(x, -.35, 17.0), (x, -.35, 20.4), (x, 3.4, 20.2)], .13, 6, .5, 3)
            bx(p, "metal_pintado", x - .9, x + .9, 3.0, 3.8, 19.7, 20.1, "", .06)
    for x in (-10.5, 0, 10.5):
        p.solido(x - .5, x + .5, -1.1, -.1, 0, 7)
    for x in (-12, 4, 11):
        tufo(p, x, p.r.uniform(-1.5, 1.5), 2.2, 3.6)


PECAS["outdoor3"] = lambda p: outdoor(p, "outdoor3")
PECAS["outdoor4"] = lambda p: outdoor(p, "outdoor4")


# ------------------------------------------------------------------------------------------------ móveis de casa de roça
@peca("fogao_lenha")
def fogao_lenha(p):
    """Fogão a lenha de cimento vermelho com chaminé, panelas de ferro e lenha embaixo. Encosta a parte de trás na parede (y = 0)."""
    with p.cor("#A8452F"):
        for x0, x1 in ((-3.4, -2.9), (1.3, 1.8), (2.9, 3.4)):
            bx(p, "cimento", x0, x1, 0, 2.6, 0, 2.4, "z-")
        bx(p, "cimento", -3.5, 3.5, 0, 2.8, 2.4, 3.3, "", .08)
        bx(p, "cimento", 1.6, 3.3, .1, 1.7, 3.3, 5.6, "z-", .08)
    with p.cor("#E9E4D6"):
        bx(p, "parede", 1.9, 3.0, .2, 1.3, 5.6, 11.4, "z-", .04)
    with p.cor("#2B2A29"):
        bx(p, "ferro", -3.0, 1.2, .5, 2.3, 3.28, 3.42, "z-", .03)
        for x in (-2.0, -.1):
            p.torno("ferro", [(.62, .0), (.62, .06), (.40, .06), (.38, .02)], (x, 1.4, 3.42), Z, 14)
        bx(p, "liso", -2.6, .9, 2.78, 2.82, 2.55, 3.1, "y-")
    with p.como("Brasa"), p.cor("#FF7A2A"):
        for k in range(6):
            p.macia("luz", -2.3 + .52 * k, -1.95 + .52 * k, 2.74, 2.88, 2.58, 2.80 + .06 * (k % 2), .08, 0, 1, leve=True)
    with p.cor("#33383A"):                                   # panelas
        p.torno("ferro", [(0, 0), (.62, .0), (.78, .3), (.80, 1.0), (.88, 1.05), (.88, 1.12), (0, 1.12)], (-2.0, 1.4, 3.48), Z, 14)
        p.torno("ferro", [(.0, .0), (.16, .02), (.10, .16), (0, .2)], (-2.0, 1.4, 4.6), Z, 8)
        for s in (-1, 1):
            p.tubo("ferro", [(-2.0 + s * .80, 1.2, 4.2), (-2.0 + s * 1.05, 1.2, 4.3), (-2.0 + s * 1.05, 1.6, 4.3), (-2.0 + s * .80, 1.6, 4.2)], .05, 4)
    with p.cor("#C9CDCB"):                                   # chaleira
        p.torno("inox", [(0, 0), (.62, 0), (.70, .25), (.55, .9), (.25, 1.05), (.10, 1.2), (0, 1.22)], (-.1, 1.4, 3.48), Z, 14)
        p.tubo("inox", [(.45, 1.4, 3.8), (.85, 1.4, 4.1), (.95, 1.4, 4.5)], .10, 6)
        p.tubo("inox", [(-.6, 1.4, 4.3), (-.45, 1.4, 5.0), (.25, 1.4, 5.0), (.4, 1.4, 4.3)], .05, 5)
    with p.cor("#B79468"):                                   # lenha
        for k in range(9):
            x, z = -2.4 + .72 * (k % 5) + (.36 if k > 4 else 0), .3 + .52 * (k // 5)
            p.tubo("casca", [(x, .2, z), (x + p.r.uniform(-.1, .1), 2.4, z)], .27, 7)
    p.ponto("Uso", -.6, 4.6, 0)
    p.ponto("Fogo", -.6, 2.9, 2.9)
    p.solido(-3.5, 3.5, 0, 2.8, 0, 3.6)


@peca("cama_simples")
def cama_simples(p):
    """Cama de solteiro de madeira com colcha de retalho."""
    with p.cor(MAD):
        for y, h in ((-3.6, 3.6), (3.6, 2.4)):
            for x in (-1.75, 1.75):
                bx(p, "tabua", x - .2, x + .2, y - .2, y + .2, 0, h + .3, "", .05)
            for z in np.linspace(1.2, h - .3, 3 if y < 0 else 2):
                bx(p, "tabua", -1.6, 1.6, y - .1, y + .1, z, z + .5, "", .04)
        for s in (-1, 1):
            bx(p, "tabua", *sorted((s * 1.6, s * 1.8)), -3.5, 3.5, 1.0, 1.6, "", .03)
    with p.cor("#E3DCC8"):
        p.macia("linho", -1.6, 1.6, -3.4, 3.4, 1.4, 2.2, .2, .02, 2, leve=True)
    travesseiro(p, "linho", (0, -2.6, 2.2), 2.4, 1.2, .5)
    T_ = ["#B5483A", "#D9A62E", "#4F6484", "#6E8E5A", "#E9E4D6", "#8A5A7A"]
    for i in range(4):
        for j in range(5):
            with p.cor(T_[(i * 2 + j * 3) % 6]):
                a, b, c, d = -1.72 + .86 * i, -.86 + .86 * i, -1.6 + 1.0 * j, -.6 + 1.0 * j
                p.chao("tecido_cortina", a, b, c, d, 2.27)
    for s in (-1, 1):
        for j in range(5):
            with p.cor(T_[(j * 2 + (s > 0)) % 6]):
                vira(p, "tecido_cortina", [(s * 1.73, -1.6 + j, 2.27), (s * 1.73, -.6 + j, 2.27), (s * 1.78, -.6 + j, 1.1), (s * 1.78, -1.6 + j, 1.1)], X * s)
    p.solido(-1.9, 1.9, -3.8, 3.8, 0, 2.3)


@peca("filtro_barro")
def filtro_barro(p):
    """Filtro de barro em cima da mesinha, com o copo. Fonte de água fresca. Ponto Uso."""
    with p.cor(MAD):
        bx(p, "tabua", -1.3, 1.3, -.9, .9, 2.3, 2.5, "", .04)
        for x in (-1.1, 1.1):
            for y in (-.7, .7):
                bx(p, "tabua", x - .12, x + .12, y - .12, y + .12, 0, 2.3)
        bx(p, "tabua", -1.1, 1.1, -.7, .7, .7, .82)
    with p.cor("#B5623F"):
        p.torno("porcelana", [(0, 0), (.62, 0), (.70, .1), (.72, 1.25), (.78, 1.32), (.78, 1.42), (.68, 1.46), (.70, 2.6), (.76, 2.66), (.74, 2.78), (.30, 2.95), (.16, 3.0), (.16, 3.12), (0, 3.16)], (0, 0, 2.5), Z, 16)
    with p.cor("#2F3A44"):
        p.torno("plastico_bege", [(.10, 0), (.10, .22), (0, .24)], (0, .70, 2.85), Y, 7)
        bx(p, "plastico_bege", -.05, .05, .82, .92, 2.62, 3.05)
    p.torno("vidro", [(0, .02), (.17, .02), (.22, .55)], (.85, .35, 2.5), Z, 10)
    with p.cor("#E9E4D6"):
        p.torno("linho", [(.80, 2.68), (.86, 2.55), (.80, 2.40)], (0, 0, 2.5), Z, 16)
    p.ponto("Uso", 0, 3.0, 0)
    p.solido(-1.3, 1.3, -.9, .9, 0, 5.4)


@peca("rede_varanda")
def rede_varanda(p):
    """Rede de dormir de 9 de vão entre dois ganchos (x = -4,5 a 4,5) a 6 de altura."""
    M = [[(-4.2 + 8.4 * i / 12, (.95 * math.sin(math.pi * i / 12) ** .6) * (j - 2) / 2, 5.9 - 3.3 * math.sin(math.pi * i / 12) + .55 * math.sin(math.pi * i / 12) * abs((j - 2) / 2) ** 1.6) for j in range(5)] for i in range(13)]
    for k in range(3):
        with p.cor(("#C46A3C", "#E9DDBB", "#C46A3C")[k]):
            f = [[r_[j] if k else r_[j] for j in range(5)] for r_ in M]
            p.malha("tecido_cortina", f, dupla=.03) if k == 0 else None
    with p.cor("#E9DDBB"):
        for s in (0, 4):                                     # varanda de franja
            G = [[M[i][s] for i in range(1, 12)], [(M[i][s][0], M[i][s][1] * 1.06, M[i][s][2] - .75 - .12 * (i % 2)) for i in range(1, 12)]]
            p.malha("tecido_cortina", G, dupla=.02)
    with p.cor("#E3DCC8"):
        for s in (-1, 1):
            for j in range(5):
                a = M[0 if s < 0 else 12][j]
                p.tubo("linho", [a, (s * 4.9, 0, 6.6)], .03, 3, False)


@peca("mesa_roca")
def mesa_roca(p):
    """Mesa de tábua com dois bancos, café coado, bolo e o rádio de pilha."""
    with p.cor(MAD):
        for k in range(4):
            bx(p, "tabua", -3.4, 3.4, -1.5 + .76 * k, -.78 + .76 * k, 2.7, 2.9)
        for x in (-2.7, 2.7):
            for y in (-1.1, 1.1):
                bx(p, "tabua", x - .16, x + .16, y - .16, y + .16, 0, 2.7)
            bx(p, "tabua", x - .1, x + .1, -1.1, 1.1, .8, 1.1)
        for s in (-1, 1):
            bx(p, "tabua", -3.2, 3.2, *sorted((s * 2.3, s * 3.1)), 1.5, 1.68)
            for x in (-2.6, 2.6):
                bx(p, "tabua", x - .13, x + .13, *sorted((s * 2.4, s * 3.0)), 0, 1.5)
    with p.cor("#E9E4D6"):
        p.chao("tecido_cortina", -1.9, 1.9, -1.2, 1.2, 2.92)
    with p.cor("#3F6E9A"):                                   # bule
        p.torno("porcelana", [(0, 0), (.42, 0), (.50, .15), (.40, .8), (.26, 1.0), (.10, 1.12), (0, 1.14)], (-1.2, .2, 2.92), Z, 12)
        p.tubo("porcelana", [(-.80, .2, 3.3), (-.45, .2, 3.6), (-.35, .2, 3.9)], .07, 5)
        p.tubo("porcelana", [(-1.6, .2, 3.6), (-1.95, .2, 3.5), (-1.95, .2, 3.15), (-1.65, .2, 3.05)], .05, 5)
    for x, y in ((-.2, -.7), (.3, .8), (1.4, -.6)):
        with p.cor("#E9E4D6"):
            p.torno("porcelana", [(0, 0), (.14, 0), (.18, .32), (.15, .32), (.11, .06), (0, .05)], (x, y, 2.92), Z, 9)
    with p.cor("#C58A45"):
        p.torno("papelao", [(.62, 0), (.66, .40), (.55, .52), (.24, .52), (.20, .40), (.20, 0)], (1.0, .3, 2.96), Z, 14)
    with p.cor("#7A3B26"):                                   # rádio de pilha
        p.macia("plastico_bege", -3.0, -1.9, -1.2, -.7, 2.92, 3.75, .08, 0, 1, leve=True)
    with p.cor("#2B3032"):
        p.torno("plastico_bege", [(.26, 0), (.26, .04), (0, .05)], (-2.70, -.7, 3.32), Y, 10), bx(p, "plastico_bege", -2.35, -2.0, -.7, -.67, 3.25, 3.5)
    p.tubo("cromado", [(-2.0, -1.0, 3.7), (-1.5, -1.0, 5.0)], .02, 3)
    p.solido(-3.4, 3.4, -1.5, 1.5, 0, 2.9)


@peca("sofa_velho")
def sofa_velho(p):
    """Sofá de napa com manta de crochê por cima do rasgo."""
    with p.cor("#8A4B32"):
        p.macia("couro", -3.4, 3.4, -1.3, 1.5, .5, 1.6, .22, .02, 2, leve=True)
        p.macia("couro", -3.4, 3.4, -1.6, -.7, 1.0, 3.8, .3, .03, 2, leve=True)
        for s in (-1, 1):
            p.macia("couro", *sorted((s * 3.0, s * 3.8)), -1.6, 1.6, .4, 2.5, .25, .02, 2, leve=True)
            p.macia("couro", *sorted((s * .05, s * 2.95)), -.75, 1.45, 1.5, 2.05, .18, .04, 2, leve=True)
    for k in range(4):
        with p.cor(("#E9E4D6", "#D9A62E", "#4F6484", "#B5483A")[k]):
            a, b = .5 + .55 * k, 1.05 + .55 * k
            p.malha("tecido_cortina", [[(a, -.60, 2.12), (b, -.60, 2.12)], [(a, -.68, 3.80), (b, -.68, 3.80)], [(a, -1.15, 3.92), (b, -1.15, 3.92)], [(a, -1.66, 3.70), (b, -1.66, 3.70)], [(a, -1.70, 2.4), (b, -1.70, 2.4)]], dupla=.03)
    p.solido(-3.8, 3.8, -1.7, 1.6, 0, 2.1)
    p.solido(-3.8, 3.8, -1.7, -.7, 2.1, 3.8)


@peca("guarda_roupa")
def guarda_roupa(p):
    """Guarda-roupa de duas portas, uma entreaberta, com mala em cima."""
    with p.cor("#E0B48A"):
        for x in (-2.5, 2.3):
            bx(p, "mogno", x, x + .2, 0, 2.0, 0, 7.4)
        bx(p, "mogno", -2.5, 2.5, 0, .1, 0, 7.4), bx(p, "mogno", -2.6, 2.6, -.05, 2.15, 7.4, 7.65, "", .05), bx(p, "mogno", -2.3, 2.3, .1, 2.0, .3, .5)
        p.aneis("mogno", -2.45, -.02, .5, 7.35, [(0, 0), (.08, .08), (.3, .08), (.42, .02)], y0=2.02)
        with p.em(mov(2.45, 2.02, 0), rot(Z, 38)):
            bx(p, "mogno", -2.42, 0, -.08, .08, .5, 7.35, "", .03)
    with p.cor("#6E5A44"):
        p.tubo("tabua", [(-2.3, 1.0, 6.6), (2.3, 1.0, 6.6)], .06, 5)
    for k, t_ in enumerate(("#4F6484", "#B5483A", "#E9E4D6", "#6E8E5A")):
        with p.cor(t_):
            x = .5 + .42 * k
            p.macia("tecido_cortina", x - .16, x + .16, .4, 1.6, 2.6 + .5 * (k % 2), 6.3, .1, .02, 1, leve=True)
    with p.cor("#7A4B34"):
        p.macia("couro", -1.8, 1.0, .3, 1.8, 7.65, 8.75, .16, .02, 1, leve=True)
    p.tubo("latao", [(-.7, 1.82, 8.2), (-.7, 1.95, 8.35), (-.1, 1.95, 8.35), (-.1, 1.82, 8.2)], .04, 4)
    p.solido(-2.6, 2.6, 0, 2.2, 0, 7.7)


@peca("tulha_ferramentas")
def tulha_ferramentas(p):
    """Painel de ferramentas do galpão: enxada, forcado, foice, corda e lampião pendurados. Encosta na parede (y = 0)."""
    with p.cor(MAD):
        for z in (2.6, 6.2):
            bx(p, "tabua", -4, 4, 0, .25, z, z + .5)
        for x in (-3.6, 0, 3.6):
            bx(p, "tabua", x - .2, x + .2, 0, .15, 1.6, 7.6)
    for x, k in ((-3.0, "enxada"), (-1.6, "forcado"), (-.2, "pa"), (1.2, "foice")):
        with p.cor("#D9B98A"):
            p.tubo("tabua", [(x, .5, .6), (x, .42, 6.9)], .10, 6)
        with p.cor("#7E8784"):
            if k == "enxada":
                bx(p, "ferro", x - .5, x + .5, .4, 1.1, 6.8, 6.95), bx(p, "ferro", x - .5, x + .5, 1.05, 1.15, 6.1, 6.95)
            elif k == "forcado":
                for d in (-.42, 0, .42):
                    p.tubo("ferro", [(x, .42, 6.8), (x + d, .42, 7.1), (x + d, .46, 8.4)], .05, 4)
            elif k == "pa":
                p.malha("ferro", [[(x - .46, .45, 6.9), (x, .32, 6.9), (x + .46, .45, 6.9)], [(x - .48, .45, 7.8), (x, .30, 7.8), (x + .48, .45, 7.8)], [(x - .2, .45, 8.4), (x, .36, 8.5), (x + .2, .45, 8.4)]], dupla=.04)
            else:
                p.tubo("ferro", [(x, .42, 6.8), (x + .7, .44, 7.4), (x + 1.4, .44, 7.2), (x + 1.9, .44, 6.5)], .09, 5, raios=[.10, .12, .10, .03])
    with p.cor("#C9AE7C"):
        for k in range(4):
            p.torno("linho", [(.75, -.08), (.86, 0), (.75, .08), (.64, 0), (.75, -.08)], (2.9, .40 + .14 * k, 5.4), Y, 14)
    with p.cor("#33383A"):                                   # lampião
        p.torno("ferro", [(.34, 0), (.36, .3), (.22, .4)], (3.0, .7, 1.3), Z, 9), p.torno("ferro", [(.26, 1.2), (.3, 1.3), (.1, 1.6), (0, 1.62)], (3.0, .7, 1.3), Z, 9)
    p.torno("vidro", [(.20, .4), (.30, .8), (.20, 1.2)], (3.0, .7, 1.3), Z, 10)
    p.solido(-4, 4, 0, .9, 0, 7.4)


@peca("geladeira_casa")
def geladeira_casa(p):
    """Geladeira antiga azul-clara de cantos redondos, com ímã, bilhete e pinguim em cima. Encosta na parede (y = 0)."""
    with p.cor("#A9CFD3"):
        p.macia("metal_pintado", -1.55, 1.55, .1, 2.6, .35, 7.0, .42, 0, 2, leve=True)
        p.macia("metal_pintado", -1.5, 1.5, 2.55, 2.95, .8, 5.1, .30, 0, 2, leve=True), p.macia("metal_pintado", -1.5, 1.5, 2.55, 2.95, 5.2, 6.85, .30, 0, 2, leve=True)
    with p.cor("#33383A"):
        bx(p, "plastico_bege", -1.3, 1.3, .3, 2.4, 0, .4)
    with p.cor("#D8DAD6"):
        for a, b in ((2.9, 4.6), (5.4, 6.3)):
            p.tubo("cromado", [(1.12, 2.92, a), (1.12, 3.18, a + .1), (1.12, 3.18, b - .1), (1.12, 2.92, b)], .07, 6)
        bx(p, "cromado", -.9, -.1, 2.93, 2.98, 6.3, 6.5)
    for x, z, w, h, t_ in ((-.7, 3.9, .7, .8, "#F2E7A0"), (.15, 4.3, .55, .45, "#EDEBE2"), (-.35, 5.8, .5, .4, "#EDEBE2")):
        with p.cor(t_):
            vira(p, "papelao", [(x, 2.99, z), (x + w, 2.99, z + .04), (x + w - .03, 3.0, z + h), (x - .03, 2.99, z + h - .03)], Y)
        with p.cor("#C2402E"):
            p.torno("liso", [(.09, 0), (.09, .06), (0, .08)], (x + w / 2, 2.99, z + h - .05), Y, 7)
    with p.cor("#22272A"):                                   # pinguim de geladeira
        p.torno("porcelana", [(.30, 0), (.36, .4), (.24, .9), (.24, 1.15), (0, 1.42)], (.2, 1.4, 7.0), Z, 10)
    with p.cor("#F2EEE4"):
        p.macia("porcelana", -.02, .42, 1.55, 1.80, 7.08, 7.85, .10, 0, 1, leve=True)
    with p.cor("#E39A2E"):
        p.torno("porcelana", [(.08, 0), (0, .2)], (.2, 1.62, 8.05), Y, 6)
    p.solido(-1.55, 1.55, 0, 2.95, 0, 7.0)


@peca("guarda_louca")
def guarda_louca(p):
    """Guarda-louça de duas partes: pratos em pé, xícaras penduradas e gavetas. Encosta na parede (y = 0)."""
    with p.cor("#CFE0D2"):
        for x in (-2.8, 2.6):
            bx(p, "madeira_pintada", x, x + .2, 0, 1.9, 0, 3.2), bx(p, "madeira_pintada", x, x + .2, 0, 1.2, 3.4, 8.2)
        bx(p, "madeira_pintada", -2.9, 2.9, 0, 2.1, 3.2, 3.45, "", .04), bx(p, "madeira_pintada", -3.0, 3.0, 0, 1.4, 8.2, 8.5, "", .06)
        bx(p, "madeira_pintada", -2.8, 2.8, 0, .08, 0, 8.2), bx(p, "madeira_pintada", -2.6, 2.6, .1, 1.8, .2, .35)
        for z in (5.0, 6.6):
            bx(p, "madeira_pintada", -2.6, 2.6, .1, 1.15, z, z + .14)
        for a, b in ((-2.55, -.05), (.05, 2.55)):
            p.aneis("madeira_pintada", a, b, .4, 2.2, [(0, 0), (.06, .08), (.26, .08), (.36, .02)], y0=1.86)
            bx(p, "madeira_pintada", a, b, 1.8, 1.98, 2.3, 3.1, "", .04)
    with p.cor("#8E6E3E"):
        for x in (-1.3, 1.3):
            p.torno("latao", [(.10, 0), (.13, .1), (0, .18)], (x, 1.98, 2.7), Y, 8)
        for x in (-.3, .3):
            p.torno("latao", [(.09, 0), (.11, .1), (0, .16)], (x, 1.94, 1.4), Y, 8)
    for k in range(5):
        with p.cor(("#EDE9DD", "#BFD4DA")[k % 2]):
            with p.em(mov(-2.0 + 1.0 * k, .42, 5.74), rot(X, -12)):
                p.torno("porcelana", [(0, .04), (.34, .03), (.56, .12), (.56, .16), (.32, .09), (0, .09)], (0, 0, 0), Y, 14)
    for k in range(6):
        with p.cor(("#C2402E", "#3F6E9A", "#D9A62E")[k % 3]):
            x = -2.1 + .84 * k
            p.torno("porcelana", [(0, 0), (.18, 0), (.26, .42), (.22, .42), (.15, .06), (0, .06)], (x, .7, 6.76), Z, 9)
    for k in range(4):
        with p.cor(("#C9CDCB", "#C9913A")[k % 2]):
            p.torno("inox", [(.36, 0), (.36, .9 - .1 * k), (.30, 1.0 - .1 * k), (0, 1.02 - .1 * k)], (-1.9 + 1.0 * k, .75, 3.45), Z, 11)
    with p.cor("#E9E4D6"):                                   # barrado de papel recortado
        for z in (5.0, 6.6):
            P = [(-2.6, 1.17, z + .12)]
            for k in range(13):
                P += [(-2.6 + .4 * k + .2, 1.17, z - .28)] if k < 13 else []
                P += [(-2.6 + .4 * k + .4, 1.17, z - .06)]
            for a, b in zip(P[1:-1], P[2:]):
                vira(p, "linho", [(a[0], 1.17, z + .12), (b[0], 1.17, z + .12), b, a], Y)
    p.solido(-2.9, 2.9, 0, 2.1, 0, 3.5), p.solido(-2.8, 2.8, 0, 1.3, 3.5, 8.5)


@peca("comoda_radio")
def comoda_radio(p):
    """Cômoda com toalhinha de crochê, rádio de madeira ligado, porta-retratos e vaso. Encosta na parede (y = 0). Ponto Radio."""
    with p.cor("#D9A878"):
        bx(p, "mogno", -2.4, 2.4, 0, 1.9, .5, 3.3, "", .06), bx(p, "mogno", -2.55, 2.55, -.02, 2.05, 3.3, 3.5, "", .05)
        for x in (-2.2, 2.2):
            for y in (.25, 1.7):
                p.torno("mogno", [(.10, 0), (.17, .5)], (x, y, 0), Z, 7)
        for k in range(3):
            for a, b in ((-2.3, -.05), (.05, 2.3)):
                p.aneis("mogno", a, b, .62 + .9 * k, 1.44 + .9 * k, [(0, 0), (.06, .10), (.7, .10)], y0=1.88)
    with p.cor("#B5893E"):
        for k in range(3):
            for x in (-1.17, 1.17):
                p.torno("latao", [(.10, 0), (.13, .10), (0, .16)], (x, 1.98, 1.03 + .9 * k), Y, 8)
    with p.cor("#F1ECDF"):
        P = [(1.9 * math.cos(t) * (1 + .05 * math.cos(12 * t)), 1.0 + .85 * math.sin(t) * (1 + .05 * math.cos(12 * t)), 3.52) for t in np.linspace(0, 2 * math.pi, 37)[:-1]]
        vira(p, "linho", P, Z)
    with p.cor("#B77B4E"):                                   # rádio capelinha
        A = [(-1.0, 3.52), (1.0, 3.52), (1.0, 4.5)] + [(1.0 * math.cos(t), 4.5 + .75 * math.sin(t)) for t in np.linspace(0, math.pi, 11)[1:-1]] + [(-1.0, 4.5)]
        vira(p, "mogno", [(x, 1.55, z) for x, z in A], Y), vira(p, "mogno", [(x, .45, z) for x, z in A], -Y)
        for (a, b), (c, d) in zip(A, A[1:] + A[:1]):
            vira(p, "mogno", [(a, .45, b), (c, .45, d), (c, 1.55, d), (a, 1.55, b)], ((a + c) / 2, 0, (b + d) / 2 - 4.2))
    with p.cor("#8C7A58"):
        vira(p, "linho", [(x * .74, 1.57, 4.42 + (z - 4.5) * .72 + .1) for x, z in A if z >= 4.5], Y)
    with p.como("LuzTeto"), p.cor("#FFD48A"):
        vira(p, "luz", [(-.5, 1.58, 3.95), (.5, 1.58, 3.95), (.5, 1.58, 4.22), (-.5, 1.58, 4.22)], Y)
    with p.cor("#2F2620"):
        for x in (-.62, 0, .62):
            p.torno("plastico_bege", [(.13, 0), (.13, .12), (0, .14)], (x, 1.55, 3.72), Y, 8)
    for x, w, h, t_ in ((-1.75, .7, .9, "#E9DCC0"), (1.55, .6, .75, "#C9D6C6")):
        with p.em(mov(x, 1.15, 3.55), rot(X, -10)):
            with p.cor("#8E6E3E"):
                bx(p, "latao", -w / 2, w / 2, 0, .08, 0, h, "", .03)
            with p.cor(t_):
                vira(p, "linho", [(-w / 2 + .08, .09, .08), (w / 2 - .08, .09, .08), (w / 2 - .08, .09, h - .08), (-w / 2 + .08, .09, h - .08)], Y)
            with p.cor("#6B4A3A"):
                p.torno("liso", [(.13, 0), (0, .01)], (0, .095, h * .60), Y, 9), vira(p, "liso", [(-.2, .1, .1), (.2, .1, .1), (.13, .1, h * .45), (-.13, .1, h * .45)], Y)
    p.ponto("Radio", 0, 4.2, 3.2)
    p.solido(-2.5, 2.5, 0, 2.0, 0, 3.5)


@peca("cadeira_balanco")
def cadeira_balanco(p):
    """Cadeira de balanço de madeira com almofada."""
    with p.cor("#D9A878"):
        for s in (-1, 1):
            p.tubo("mogno", [(s * 1.0, 2.1 * math.sin(t), 2.55 - 2.45 * math.cos(t)) for t in np.linspace(-.95, .95, 11)], .11, 6)
            p.tubo("mogno", [(s * 1.0, 1.0, .35), (s * 1.0, 1.0, 2.7)], .10, 6), p.tubo("mogno", [(s * 1.0, -.9, .32), (s * 1.0, -1.0, 1.9), (s * .95, -1.55, 5.0)], .11, 6)
            p.tubo("mogno", [(s * 1.0, -1.1, 2.7), (s * 1.08, 0, 2.82), (s * 1.0, 1.15, 2.7)], .12, 6)
        for k in range(5):
            x = -.72 + .36 * k
            p.tubo("mogno", [(x, -1.03, 2.0), (x, -1.52, 4.8)], .06, 5)
        for z, y in ((4.95, -1.55), (2.1, -1.05)):
            bx(p, "mogno", -1.0, 1.0, y - .1, y + .1, z - .2, z + .2, "", .05)
        bx(p, "mogno", -1.05, 1.05, -1.05, 1.1, 1.75, 1.92, "", .05)
    with p.cor("#B5483A"):
        p.macia("tecido_cortina", -.92, .92, -.95, 1.0, 1.92, 2.22, .14, .05, 2, leve=True)
    p.solido(-1.1, 1.1, -1.4, 1.3, 0, 2.2)
