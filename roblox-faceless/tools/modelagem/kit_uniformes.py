"""kit_uniformes.py — os cinco trajes da loja: mensageiro, governanta, zelador, gerente e hóspede de honra (Story: FACELESS-LOJA).

Cada traje tem duas metades: pinta_<nome>(at) desenha o atlas e veste_<nome>(p) monta as malhas; as ferramentas estão em uniformes.py.

  python3 tools/modelagem/kit_uniformes.py [nome ...]      pinta assets/materiais/tex/uni_<nome>_{cor,normal,rugosidade,metal}.png
"""
import json
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit_base as K
import uniformes as U
from uniformes import (Pano, Tubo, amostras, antebraco, botao, cabedal, canela, cor, coxa, dentro, folha, giro, lados, manga, meio, na_frente, pintar_calca, pintar_luva, pintar_mangas,
                       pintar_sapato, quadril, retangulo, segmento, suave, topo, vestir_calca, vestir_luva, vestir_mangas, vestir_sapato)

# ------------------------------------------------------------------------------------------------------------------ 1. mensageiro
VINHO, OURO, PRETO = "#5A1520", "#B98A3C", "#232128"


def casaco_curto():
    return [(-.80, 0, 0, .68, .38, .38, 2.4), (-.868, 0, 0, .765, .438, .438, 2.4), (-.875, 0, 0, .80, .462, .455, 2.4), (-.85, 0, 0, .815, .472, .462, 2.4), (-.72, 0, 0, .80, .462, .450, 2.4),
            (-.48, 0, 0, .79, .458, .435, 2.4), (-.15, 0, 0, .85, .492, .455, 2.5), (.16, 0, 0, .935, .510, .475, 2.6), (.38, 0, 0, 1.005, .478, .475, 2.7),
            (.54, 0, 0, 1.015, .415, .445, 2.6), (.65, 0, 0, .93, .365, .415, 2.4), (.735, 0, 0, .76, .335, .39, 2.3), (.79, 0, -.01, .58, .32, .37, 2.1), (.80, 0, -.02, .10, .08, .08, 2)]


def gola_em_pe(z0=.685, alto=.185, r=.44):
    return [(z0, 0, -.02, r + .045, r - .005, r + .01, 2), (z0 + alto * .5, 0, -.02, r + .015, r - .02, r - .01, 2), (z0 + alto, 0, -.02, r + .005, r - .03, r - .02, 2),
            (z0 + alto + .008, 0, -.02, r - .012, r - .045, r - .035, 2), (z0 + alto - .01, 0, -.02, r - .035, r - .065, r - .055, 2), (z0 + .06, 0, -.02, r - .04, r - .07, r - .06, 2)]


def paletozinho(at):
    t = Tubo(casaco_curto(), nt=30)
    q = Pano(at, "tronco", t)
    q.tecido(VINHO)
    frente = q.y > 0
    q.acaso_dobras(6, (-.75, -.35), 0, (.4, .9), (.03, .06), (.008, .018), (-.15, .15))
    q.acaso_dobras(7, (-.7, .3), 2.6, (.4, .9), (.04, .07), (.010, .020), (-.2, .2))
    q.dobras([(.30, 1.25, .5, .22, .05, .020, 0), (.18, 1.35, .5, .30, .05, .018, 0), (.30, -1.25, .5, -.22, .05, .020, 0), (.18, -1.35, .5, -.30, .05, .018, 0)])
    # peitilho: aba transpassada com vivo dourado, duas fileiras de botões ligadas por cordões
    larg = .335 + .10 * suave(q.z, -.5, .45)
    q.degrau((larg - np.abs(q.x)) * frente - (~frente) * 9, .016)
    q.galao((np.abs(q.x) - larg), .014, q.z, OURO, frente * (q.z < .76))
    for i in range(5):
        z = .40 - i * .235
        meia = .27 + .085 * suave(np.float32(z), -.5, .45)
        curva = z - .055 * (1 - (q.x / meia) ** 2)
        q.galao(q.z - curva, .017, q.x, OURO, frente * (np.abs(q.x) < meia + .02), .020)
        q.luz *= 1 - .3 * np.exp(-((np.hypot(np.abs(q.x) - meia, q.z - z) - .05) / .03) ** 2) * frente
    q.costura((np.abs(giro(q.th)) - math.pi / 2) * .8)
    q.costura(np.abs(q.x) - (.42 - .16 * suave(q.z, -.7, .5)), (~frente) * (q.z < .45) * .8)
    q.galao(q.z + .80, .022, q.th * .75, OURO)
    q.pesponto(q.z + .745, q.th * .75, "#2E0A10", .8)
    q.sombra(.80 - q.z, .09, .35)
    q.sombra(np.hypot(np.abs(q.x) - .93, (q.z - .12) * .8), .16, .45)  # debaixo do braço
    # martingale: a tira das costas, com dois botões
    tira = .075 - np.abs(q.z + .42)
    q.degrau(np.where(~frente & (np.abs(q.x) < .40), np.minimum(tira, .40 - np.abs(q.x)), -9), .016, .006)
    q.pesponto(tira - .02, q.x, "#2E0A10", (~frente) * (np.abs(q.x) < .38) * .8)
    q.gasto(.16)
    q.po(-.95, -.45, forca=.14)
    q.fecha()
    q = Pano(at, "manga", Tubo(manga(), nt=20))
    q.tecido(VINHO)
    q.acaso_dobras(7, (-.45, -.05), 0, (.6, 1.2))
    q.acaso_dobras(5, (-.4, .3), 2.6, (.5, 1.0))
    q.dobras([(.24, a, .30, .0, .045, .010, .02) for a in (-2.2, -.9, .9, 2.2)])
    q.costura(giro(q.th + math.pi / 2) * .34)
    q.gasto(.16)
    q.fecha()
    q = Pano(at, "antebraco", Tubo(antebraco(), nt=20))
    q.tecido(VINHO)
    q.acaso_dobras(8, (.0, .4), 0, (.6, 1.3))
    q.acaso_dobras(5, (-.25, .15), 2.4, (.5, 1.0))
    bico = -.335 + .13 * np.exp(-(giro(q.th - math.pi / 2) / .42) ** 2)  # punho de bico, do lado de fora
    q.degrau(bico - q.z, .014)
    q.galao(q.z - bico, .020, q.th * .3, OURO)
    q.galao(q.z - bico + .060, .010, q.th * .3, OURO)
    q.galao(q.z + .465, .014, q.th * .3, OURO)
    q.costura(giro(q.th + math.pi / 2) * .3, q.z > -.3)
    q.gasto(.16)
    q.fecha()
    q = Pano(at, "gola", Tubo(gola_em_pe(), nt=20), dens=.8)
    q.tecido(VINHO)
    q.galao(q.z - .845, .018, q.th * .43, OURO)
    q.costura(q.x, q.y > 0, .02)
    q.gasto(.14)
    q.fecha()


def chapeu_pillbox():
    return [(.0, 0, 0, .44, .44, .44, 2), (-.02, 0, 0, .475, .475, .475, 2), (0, 0, 0, .495, .495, .495, 2), (.10, 0, 0, .50, .50, .50, 2), (.26, 0, 0, .485, .485, .485, 2), (.31, 0, 0, .465, .465, .465, 2),
            (.33, 0, 0, .40, .40, .40, 2), (.336, 0, 0, .20, .20, .20, 2), (.336, 0, 0, .01, .01, .01, 2)]


def ouro(q):
    q.liso("#C39A4C", rug=.32, met=1.0, grao=.06, risco=.12)


def aco(q):
    q.liso("#8C8E93", rug=.38, met=1.0, grao=.07, risco=.2)


def borracha(q):
    q.liso("#141216", rug=.7)


def cadarco(q):
    q.tecido("#121014")


def franja(q):
    q.liso("#B98A3C", rug=.5, met=.6)
    q.alt += np.sin(q.x * 2 * math.pi / .035) * .008
    q.luz *= .75 + .25 * np.sin(q.x * 2 * math.pi / .035)


def pinta_mensageiro(at):
    paletozinho(at)
    pintar_calca(at, PRETO, VINHO)
    pintar_sapato(at, "#17151A")
    pintar_luva(at)
    q = Pano(at, "chapeu", Tubo(chapeu_pillbox(), nt=24), dens=.8)
    q.tecido(VINHO)
    q.galao(q.z - .045, .045, q.th * .5, OURO)
    q.galao(q.z - .285, .012, q.th * .5, OURO)
    q.gasto(.16)
    q.fecha()
    amostras(at, [("ouro", ouro), ("borracha", borracha), ("cadarco", cadarco), ("franja", franja)])


def veste_mensageiro(p):
    def punhos():
        for z in (-.40, -.32):
            botao(p, "ouro", (.248, -.075, z), (1, -.3, 0), .028, 6)

    def cabeca():
        with p.em(K.mov(.03, .02, .50), K.rot(K.Y, 6), K.rot(K.X, -3)):
            p.tubo_de("chapeu", Tubo(chapeu_pillbox(), nt=20))
            p.torno("ouro", [(.05, 0), (.045, .03), (0, .045)], (0, 0, .33), seg=8)
    meio(p, "UpperTorso", lambda: corpo_mensageiro(p))
    vestir_mangas(p, punho=punhos)
    vestir_luva(p)
    vestir_calca(p)
    vestir_sapato(p)
    meio(p, "Head", cabeca)


def corpo_mensageiro(p):
    t = Tubo(casaco_curto(), nt=26)
    p.tubo_de("tronco", t)
    p.tubo_de("gola", Tubo(gola_em_pe(), nt=16))
    for i in range(5):  # botões de latão nas pontas dos cordões
        z = .40 - i * .235
        meia = .27 + .085 * float(suave(np.float32(z), -.5, .45))
        for sx in (-1, 1):
            c, n = na_frente(t, sx * meia, z)
            botao(p, "ouro", c, n)
    for sx in (-1, 1):
        c, n = na_frente(t, sx * .30, -.42, .006, True)
        botao(p, "ouro", c, n)
    for sx in (-1, 1):  # dragona: tira do ombro e meia-lua com franja por cima da cabeça da manga
        with p.em(K.esc(sx, 1, 1)):
            alt = lambda x: float(np.interp(x, (.50, .62, .76, .90, 1.02, 1.14), (.800, .775, .742, .700, .655, .610)))
            G = []
            for x, l in ((.47, .02), (.485, .070), (.62, .092), (.75, .105), (.86, .125), (.94, .185), (1.03, .215), (1.11, .195), (1.16, .12), (1.175, .03)):
                z, f = alt(x) + .028, .4 if x in (.47, 1.175) else 1
                G.append([(x, -l - .014, z - .10), (x, -l, z - .012 * f - .06 * (1 - f)), (x, -l * .5, z + .010 * f - .06 * (1 - f)), (x, 0, z + .018 * f - .06 * (1 - f)), (x, l * .5, z + .010 * f - .06 * (1 - f)),
                          (x, l, z - .012 * f - .06 * (1 - f)), (x, l + .014, z - .10)])
            p.malha("ouro", G)
            for k in range(13):  # a franja acompanha a meia-lua e cai por cima da manga
                a = math.radians(-100 + 200 / 12 * k)
                x, y = 1.0 + .165 * math.cos(a), .218 * math.sin(a)
                z = alt(x) - .004
                p.tubo("franja", [(x, y, z), (x + .060 * math.cos(a), y + .035 * math.sin(a), z - .045), (x + .105 * math.cos(a), y + .062 * math.sin(a), z - .150)], .024, 5, raios=[.018, .026, .022])
            botao(p, "ouro", (.60, 0, alt(.60) + .045), (.12, 0, 1), .036)


# ------------------------------------------------------------------------------------------------------------------ enfeites que se repetem
def molho_de_chaves(p, c, n=3, mat="ouro", r=.075):
    """argola com chaves penduradas, de frente para y+"""
    c = K.vec(*c)
    p.tubo(mat, [c + r * K.vec(math.cos(a), 0, math.sin(a)) for a in np.linspace(0, 2 * math.pi, 11)[:-1]], .010, 5, fechado=True)
    for k in range(n):
        o = k - (n - 1) / 2
        a = math.radians(-90 + o * 30)
        b, d = c + K.vec(r * math.cos(a), .014 * o, r * math.sin(a)), K.uni(K.vec(math.cos(a) * .55, .0, math.sin(a)))
        e = K.vec(-d[2], 0, d[0])
        m = b + d * .030
        p.tubo(mat, [m + .026 * (math.cos(q) * d + math.sin(q) * e) for q in np.linspace(0, 2 * math.pi, 8)[:-1]], .009, 4, fechado=True)
        p.tubo(mat, [b + d * .056, b + d * (.215 - .02 * k)], .010, 5)
        for t in (.165, .195):
            p.tubo(mat, [b + d * (t - .02 * k), b + d * (t - .02 * k) + e * .034], .009, 4)


def babado(p, mat, caminho, fora, larg, ondas, alto=.03, n=22):
    """tira franzida: costurada no caminho, aberta para fora(t)"""
    C = np.asarray(caminho, float)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    t = np.linspace(0, 1, n)
    P = np.stack([np.interp(t * s[-1], s, C[:, i]) for i in range(3)], 1)
    T = np.gradient(P, axis=0)
    G = []
    for i in range(n):
        d = K.uni(np.asarray(fora(t[i]), float))
        w = K.uni(np.cross(T[i], d))
        o = math.sin(2 * math.pi * ondas * t[i])
        a = larg * (.45 + .55 * math.sin(math.pi * min(1, max(0, .06 + .88 * t[i]))) ** .5)
        G.append([P[i], P[i] + d * a * .5 + w * alto * .55 * o, P[i] + d * a + w * alto * o])
    folha(p, mat, G)


def laco(p, mat, c, e=1.0, pontas=.0):
    """laço de fita, de frente para y+"""
    with p.em(K.mov(*c), K.esc(e, e, e)):
        for sx in (-1, 1):
            with p.em(K.esc(sx, 1, 1)):
                p.macia(mat, .02, .31, -.055, .055, -.115, .115, r=.05, estufa=.012, meio=2,
                        f=lambda q: K.vec(q[0], q[1] * (.45 + .55 * q[0] / .31), q[2] * (.34 + .66 * min(1, q[0] / .23)) + .012 * math.cos(q[0] * 9)))
                if pontas:
                    folha(p, mat, [[(.02 + k * .034 + w * .10, .012 * math.sin(k * 1.7 + w * 2), -.03 - k / 4 * pontas - .03 * w) for w in (0, .5, 1)] for k in range(5)], .012)
        p.macia(mat, -.050, .050, -.066, .066, -.058, .058, r=.045, meio=1)


def dobrar_tronco(q, forca=1.0):
    q.acaso_dobras(6, (-.75, -.35), 0, (.4, .9), (.03, .06), (.008 * forca, .018 * forca), (-.15, .15))
    q.acaso_dobras(7, (-.7, .3), 2.6, (.4, .9), (.04, .07), (.010 * forca, .020 * forca), (-.2, .2))
    q.dobras([(.30, 1.25, .5, .22, .05, .020, 0), (.18, 1.35, .5, .30, .05, .018, 0), (.30, -1.25, .5, -.22, .05, .020, 0), (.18, -1.35, .5, -.30, .05, .018, 0)])


def fechar_tronco(q, po=.14):
    q.sombra(.80 - q.z, .09, .35)
    q.sombra(np.hypot(np.abs(q.x) - .93, (q.z - .12) * .8), .16, .45)  # debaixo do braço
    q.gasto(.16)
    q.po(-.95, -.45, forca=po)
    q.fecha()


def renda(d, ao_longo, passo=.075, alto=.014):
    """borda recortada em ondinhas: empurra a distância"""
    return d - alto * (1 - np.abs(np.sin(ao_longo * math.pi / passo)))


# ------------------------------------------------------------------------------------------------------------------ 2. governanta
VESTIDO, MARFIM = "#3C4742", "#D3CCBC"


def corpete():
    return [(-.80, 0, 0, .58, .32, .34, 2.3), (-.86, 0, 0, .69, .395, .40, 2.4), (-.87, 0, 0, .708, .408, .412, 2.4), (-.80, 0, 0, .712, .412, .412, 2.4), (-.55, 0, 0, .715, .420, .410, 2.4), (-.25, 0, 0, .79, .462, .435, 2.4),
            (.10, 0, 0, .90, .505, .465, 2.5), (.36, 0, 0, .985, .482, .470, 2.6), (.54, 0, 0, 1.00, .415, .44, 2.5), (.65, 0, 0, .915, .365, .41, 2.4), (.735, 0, 0, .75, .335, .385, 2.3), (.79, 0, -.01, .58, .32, .37, 2.1),
            (.80, 0, -.02, .10, .08, .08, 2)]


def saia_cima():
    """o quadril e o miolo da saia, que desce entre as pernas até a mesma barra"""
    return [(-.93, 0, 0, .05, .05, .05, 2), (-.93, 0, 0, .28, .30, .32, 2.3), (-.985, 0, 0, .375, .425, .435, 2.4), (-.975, 0, 0, .385, .440, .450, 2.4), (-.70, 0, 0, .390, .438, .448, 2.4), (-.42, 0, 0, .43, .440, .452, 2.4),
            (-.27, 0, 0, .66, .448, .465, 2.4), (-.12, 0, 0, .860, .464, .485, 2.5), (.02, 0, 0, .835, .468, .485, 2.5), (.12, 0, 0, .775, .452, .462, 2.5),
            (.16, 0, 0, .770, .456, .466, 2.5), (.27, 0, 0, .758, .450, .456, 2.4), (.30, 0, 0, .735, .43, .435, 2.4), (.31, 0, 0, .60, .34, .34, 2.3), (.30, 0, 0, .10, .06, .06, 2)]


def saia_perna():
    """meia saia: cada coxa leva a sua metade (saia-calça); em pé as duas se encostam e parecem uma saia só"""
    return [(-.30, 0, 0, .04, .04, .04, 2), (-.30, 0, 0, .30, .31, .31, 2), (-.352, 0, 0, .43, .445, .45, 2.1), (-.372, 0, 0, .462, .480, .485, 2.2), (-.355, 0, 0, .474, .492, .495, 2.2), (-.15, 0, 0, .466, .478, .482, 2.2),
            (.10, 0, 0, .452, .462, .465, 2.2), (.32, 0, 0, .438, .452, .452, 2.2), (.45, 0, 0, .42, .425, .435, 2.1), (.56, 0, 0, .365, .370, .39, 2.1), (.67, 0, 0, .27, .28, .30, 2), (.75, 0, 0, .15, .16, .17, 2), (.79, 0, 0, .04, .04, .04, 2)]


def meia():
    return [(-.655, 0, 0, .04, .04, .04, 2), (-.62, 0, 0, .165, .175, .175, 2), (-.50, 0, 0, .176, .186, .186, 2), (-.28, 0, -.005, .222, .222, .248, 2), (-.02, 0, -.012, .262, .258, .296, 2), (.16, 0, 0, .262, .262, .286, 2),
            (.32, 0, 0, .264, .280, .272, 2), (.40, 0, 0, .262, .282, .268, 2), (.50, 0, 0, .232, .245, .24, 2), (.60, 0, 0, .15, .16, .16, 2), (.65, 0, 0, .04, .04, .04, 2)]


def sapato_baixo():
    f = lambda y, rx, h, n=2.2: (y, 0, .055, rx, h, .02, n)
    return [f(-.41, .05, .04), f(-.395, .13, .15), f(-.34, .172, .225), f(-.24, .172, .33), f(-.09, .170, .345), f(.05, .182, .245), f(.19, .212, .165), f(.38, .235, .138), f(.54, .222, .118), f(.65, .165, .09), f(.70, .10, .06),
            f(.715, .02, .02)]


def pregas(q, passo=.13, alto=.011, onde=1.0):
    """pregas em pé, da cintura à barra"""
    c = (q.th * .45 / passo) % 1
    q.alt += (suave(c, .0, .10) * (1 - c)) * alto * onde
    q.luz *= 1 - .30 * np.exp(-(np.minimum(c, 1 - c) / .07) ** 2) * onde


def avental(q, d, borda=.05):
    """pano branco por cima; d = distância à beira, positiva dentro"""
    m = dentro(d)
    q.luz = q.luz * (1 - m) + m
    q.tecido(MARFIM, m, grao=.05, sujo=.30)
    q.degrau(d, .012, .007)
    q.pesponto(d - borda, q.x + q.z, "#8F887A", d > 0, .034, .005)
    q.alt -= m * np.exp(-((d - borda * .55) / .008) ** 2) * (.5 + .5 * np.cos((q.x + q.z) * 2 * math.pi / .036)) * .010  # furinhos da renda


def pinta_governanta(at):
    pano = lambda q: q.tecido(VESTIDO)
    q = Pano(at, "tronco", Tubo(corpete(), nt=30))
    pano(q)
    dobrar_tronco(q, .8)
    frente, ax = q.y > 0, np.abs(q.x)
    q.costura((np.abs(q.th) - math.pi / 2) * .75)
    for t in (.22, .36):
        q.costura(ax - (t + .12 * suave(q.z, -.7, .4)), (~frente) * (q.z < .30) * .7)
    q.costura(q.x, (~frente) * 1.0)
    # alças: sobem do peitilho aos ombros e se cruzam nas costas
    a = np.where(frente, segmento(ax, q.z, (.345, .28), (.565, .74)), np.minimum(segmento(q.x, q.z, (.565, .76), (-.26, -.86)), segmento(q.x, q.z, (-.565, .76), (.26, -.86))))
    avental(q, .072 - a, .018)
    peito = renda(retangulo(q.x, q.z, -.40, .40, -1.2, .33, .05), np.where(q.z > .28, q.x, q.z)) - .05 * suave(q.z, .1, -.8)
    avental(q, np.where(frente, peito, -9))
    # gola redonda de renda, duas folhas na frente e uma volta atrás
    folha = np.where(frente, .215 - np.hypot(ax - .20, (q.z - .625) * 1.05), q.z - .60)
    avental(q, renda(folha, np.where(frente, np.arctan2(q.z - .62, ax - .2) * .2, q.th * .8)), .040)
    q.costura(q.x, frente * (q.z > .33))
    fechar_tronco(q, .06)

    def punho(q):
        avental(q, renda(-.27 - q.z, q.th * .27), .045)
        q.degrau(-.455 - q.z, .008, .006)
    pintar_mangas(at, pano, None, punho, bojo=1.08)

    def cos(q):  # o cós do avental
        frente, ax = q.y > 0, np.abs(q.x)
        return frente, ax
    q = Pano(at, "quadril", Tubo(saia_cima(), nt=26), dens=.9)
    pano(q)
    frente, ax = cos(q)
    pregas(q, onde=suave(q.z, .12, .0))
    q.sombra(np.where(q.z < -.30, .44 - ax, 9), .10, .35)
    avental(q, np.where(frente, np.minimum(.60 + .05 * suave(q.z, .1, -.3) - ax, renda(q.z + .845, q.x)), -9))
    avental(q, .068 - np.abs(q.z - .205), .014)
    q.dobras([(.02, a, .10, 0, .10, .010, 0) for a in (-.6, -.35, -.1, .15, .4, .62)])
    q.pesponto(q.z + .94, q.th * .4, "#20261F", .7)
    q.gasto()
    q.fecha()
    q = Pano(at, "coxa", Tubo(saia_perna(), nt=20))
    pano(q)
    pregas(q)
    d = np.minimum(.165 - q.x + .03 * suave(q.z, .3, -.3), q.z + .225)
    canto = .10
    d = np.where((q.x > .165 - canto) & (q.z < -.225 + canto), canto - np.hypot(q.x - .165 + canto, q.z + .225 - canto), d)
    m = np.where((q.y > -.10) & ((q.x < .2)) & ((q.y > .0) | (q.x < 0)), renda(d, np.where(q.z < -.13, q.x, q.z)), -9)
    avental(q, m)
    q.dobras([(-.05, a, .10, 0, .30, .012, 0) for a in (-1.0, -.62, -.2, .2)])
    bolso = np.where(q.y > 0, retangulo(q.x, q.z, -.30, .03, .02, .30, .05), -9)
    q.degrau(bolso, .010, .006)
    q.pesponto(bolso - .02, q.x + q.z, "#8F887A", bolso > 0, .034, .005)
    q.pesponto(q.z + .33, q.th * .47, "#20261F", .7)
    q.gasto(.14)
    q.fecha()
    q = Pano(at, "canela", Tubo(meia(), nt=18), dens=.9)
    q.tecido("#2B2826", grao=.05)
    q.alt += np.sin(q.th * 34) * .0022
    q.costura(giro(q.th - math.pi) * .25, 1.0, .006)
    q.gasto(.08)
    q.fecha()

    def tira(q):  # a boca do sapato: em cima é a meia; por cima do peito do pé passa a tira com fivela
        boca = np.interp(q.y, (-.42, -.34, -.10, .12, .20, .30), (.235, .205, .125, .120, .19, .60))
        m = dentro(q.z - boca) * (1 - dentro(.030 - np.abs(q.y - .005)))
        q.tecido("#2B2826", m, grao=.05)
        q.degrau(np.maximum(boca - q.z, .030 - np.abs(q.y - .005)), .012, .006)
    pintar_sapato(at, "#19161A", costuras=False, forma=sapato_baixo(), extra=tira)
    pintar_luva(at, "#D3CCBC")
    amostras(at, [("ouro", ouro), ("borracha", borracha), ("branco", lambda q: (q.tecido(MARFIM, sujo=.2), q.pesponto(np.abs(q.z) - .2, q.x, "#8F887A", 1, .034, .005))), ("perola", lambda q: q.liso("#D9D2C2", rug=.25))])


def veste_governanta(p):
    t = Tubo(corpete(), nt=26)

    def tronco():
        p.tubo_de("tronco", t)
        for i in range(3):
            c, n = na_frente(t, 0, .395 + i * .085)
            botao(p, "perola", c, n, .026, 7)
        c, n = na_frente(t, 0, .665, .008)
        p.torno("ouro", [(.062, 0), (.066, .012), (.050, .026), (.034, .028), (0, .040)], c, K.uni(n + K.vec(0, 0, .25)), 10)
        for sx in (-1, 1):  # babado das alças, em pé nos ombros
            cam = []
            for z in (.30, .42, .54, .66):
                x = .345 + .22 * (z - .28) / .46 + .06
                cam.append(na_frente(t, sx * x, z, .012)[0])
            cam.append(np.array([sx * .64, 0, topo(t, .64) + .012]))
            for z in (.62, .45, .25, .05):
                x = .565 - .825 * (.76 - z) / 1.62 + .07
                cam.append(na_frente(t, sx * x, z, .012, True)[0])
            babado(p, "branco", cam, lambda q: (sx * 1, .25 * math.cos(math.pi * q), .55), .165, 6.5, .026, 24)
    meio(p, "UpperTorso", tronco)

    def botoes():
        for z in (-.40, -.33):
            botao(p, "perola", (.258, -.06, z), (1, -.2, 0), .022, 6)
    vestir_mangas(p, bojo=1.08, punho=botoes)
    vestir_luva(p)

    def cintura():
        q = Tubo(saia_cima(), nt=20)
        p.tubo_de("quadril", q)
        with p.em(K.mov(0, -.475, .20), K.rot(K.Z, 180)):
            laco(p, "branco", (0, .03, 0), 1.15, .42)
        c, _ = na_frente(q, .60, .16)
        p.torno("ouro", [(.03, 0), (.034, .02), (0, .03)], c, K.uni(K.vec(.5, 1, 0)), 8)
        with p.em(K.mov(*(c + K.vec(.03, .05, -.085))), K.rot(K.Z, -32)):
            molho_de_chaves(p, (0, 0, 0))
    meio(p, "LowerTorso", cintura)
    lados(p, "UpperLeg", lambda: p.tubo_de("coxa", Tubo(saia_perna(), nt=18)))
    lados(p, "LowerLeg", lambda: p.tubo_de("canela", Tubo(meia(), nt=14)))

    def fivela():
        with p.em(K.mov(0, 0, -.15)):
            p.macia("ouro", .176, .200, -.022, .034, .165, .222, r=.010, meio=1)
    vestir_sapato(p, sapato_baixo(), cadarco=None, larg=.90, extra=fivela)

    def touca():
        arco = [(.63 * math.sin(a), .10, .60 * math.cos(a) - .02) for a in np.linspace(-1.12, 1.12, 17)]
        p.tubo("branco", arco, .035, 6)
        babado(p, "branco", arco, lambda q: (math.sin((q - .5) * 2.24), .10, math.cos((q - .5) * 2.24)), .17, 8.5, .030, 34)
    meio(p, "Head", touca)


# ------------------------------------------------------------------------------------------------------------------ 3. zelador
AZUL, COURO = "#37495F", "#6A4729"


def macacao():
    return [(-.90, 0, 0, .60, .33, .33, 2.2), (-.87, 0, 0, .69, .39, .39, 2.2), (-.80, 0, 0, .725, .415, .415, 2.2), (-.70, 0, 0, .775, .455, .445, 2.3), (-.55, 0, 0, .820, .484, .466, 2.4), (-.35, 0, 0, .830, .484, .462, 2.4),
            (-.08, 0, 0, .875, .502, .475, 2.5), (.18, 0, 0, .95, .518, .488, 2.6), (.38, 0, 0, 1.010, .488, .485, 2.7), (.54, 0, 0, 1.018, .425, .455, 2.6), (.65, 0, 0, .935, .372, .42, 2.4), (.735, 0, 0, .765, .34, .395, 2.3),
            (.79, 0, -.01, .585, .325, .37, 2.1), (.80, 0, -.02, .10, .08, .08, 2)]


def cinto(r=1.0):
    return [(.135, 0, 0, .72, .40, .40, 2.5), (.140, 0, 0, .815 * r, .468 * r, .478 * r, 2.5), (.150, 0, 0, .838 * r, .490 * r, .500 * r, 2.5), (.265, 0, 0, .826 * r, .484 * r, .490 * r, 2.5), (.275, 0, 0, .805 * r, .465 * r, .470 * r, 2.5),
            (.27, 0, 0, .70, .39, .39, 2.5)]


def bota():
    return cabedal(.39, .20, 1.05)


def bone():
    return [(.02, 0, 0, .50, .52, .52, 2), (-.025, 0, 0, .575, .590, .590, 2), (-.01, 0, 0, .598, .612, .612, 2), (.07, 0, 0, .600, .614, .614, 2), (.09, 0, 0, .606, .620, .620, 2), (.20, 0, 0, .580, .59, .605, 2.1), (.30, 0, 0, .48, .48, .515, 2.1),
            (.355, 0, 0, .30, .30, .33, 2), (.372, 0, 0, .14, .14, .15, 2), (.375, 0, 0, .01, .01, .01, 2)]


def pinta_zelador(at):
    def pano(q):
        q.tecido(AZUL, grao=.09, sujo=.22)
        q.pinta(np.clip(q.ruido(.10) - .38, 0, 1) * 1.6, "#1B1F26", .5)  # graxa
    q = Pano(at, "tronco", Tubo(macacao(), nt=30))
    pano(q)
    dobrar_tronco(q, 1.2)
    frente, ax = q.y > 0, np.abs(q.x)
    q.costura((np.abs(q.th) - math.pi / 2) * .8)
    q.costura(q.z - .40, (~frente) * (ax < .9))
    vista = np.where(frente, .062 - ax, -9)  # vista do zíper
    q.degrau(vista, .012, .006)
    q.pesponto(vista - .016, q.z, "#A9B4C2", .75)
    dente = frente * (ax < .013)
    q.pinta(dente * 1.0, "#8D8F94")
    q.met, q.rug = np.where(dente, .9, q.met), np.where(dente, .4, q.rug)
    q.alt += dente * (.004 + .004 * np.sign(np.sin(q.z * 2 * math.pi / .022)))
    for bolso in (np.where(frente, retangulo(ax, q.z, .17, .60, -.10, .30, .03), -9),):  # bolsos do peito com aba
        q.degrau(bolso, .014, .006)
        q.pesponto(bolso - .018, q.x + q.z, "#A9B4C2", (bolso > 0) * .75)
        aba = np.where(frente, retangulo(ax, q.z, .155, .615, .215, .335, .02) + .05 * (1 - np.abs(ax - .385) / .23) * (q.z < .28), -9)
        q.degrau(aba, .014, .006)
        q.pesponto(aba - .018, q.x + q.z, "#A9B4C2", (aba > 0) * .75)
    # etiqueta com o cargo, no peito esquerdo de quem veste
    e = np.where(frente, 1 - np.hypot((q.x + .385) / .205, (q.z - .435) / .072), -9)
    q.pinta(dentro(e * .1), "#C9BFA6")
    q.degrau(e * .1, .008, .005)
    q.pinta(np.exp(-((e - .12) / .05) ** 2) * (e > 0), "#7A2A22", .9)
    q.escreve("ZELADOR", -.385, .435, .050, "#5A1A18")
    q.escreve("HOTEL", 0, .205, .085, "#C9BFA6", True, gasta=.5)
    q.escreve("BLACKWOOD", 0, .045, .135, "#C9BFA6", True, gasta=.5)
    for z in (.205,):
        q.pinta((~frente) * (ax > .27) * (ax < .55) * suave(np.abs(q.z - z), .012, .006), "#C9BFA6", .7)
    fechar_tronco(q, .30)

    def losango(q):  # distintivo do hotel no braço
        d = .115 - (np.abs(giro(q.th - math.pi / 2)) * .33 + np.abs(q.z - .02))
        q.pinta(dentro(d), "#C9BFA6")
        q.pinta(dentro(d - .018), "#5A1520")
        q.pinta(dentro(d - .062), "#C39A4C")
        q.degrau(d, .008, .005)

    def punho(q):
        q.degrau(-.31 - q.z, .016, .008)
        q.pesponto(-.335 - q.z, q.th * .28, "#A9B4C2", .75)
        q.pesponto(-.475 - q.z, q.th * .28, "#A9B4C2", .75)
    pintar_mangas(at, pano, losango, punho, r=1.05)

    def joelho(q):
        z0, z1 = (.02, .60) if q.nome == "canela" else (-.90, -.17)
        d = np.where(q.y > 0, retangulo(q.x, q.z, -.20, .20, z0, z1, .05), -9)
        q.pinta(dentro(d), cor("#2C3A4C") * 1, .85)
        q.degrau(d, .012, .006)
        q.pesponto(d - .018, q.x + q.z, "#A9B4C2", (d > 0) * .75)
        q.pinta(dentro(d) * np.clip(q.ruido(.05) + .3, 0, 1), "#7D7668", .45)

    def bolso_de_lado(q):
        d = np.where(q.y > 0, retangulo(np.abs(q.x), q.z, .42, .80, -.9, .10, .03), -9)
        q.degrau(d, .010, .006)
        q.pesponto(d - .018, q.x + q.z, "#A9B4C2", (d > 0) * .75)
    pintar_calca(at, pano, vinco=False, fio="#A9B4C2", sobre={"coxa": joelho, "canela": joelho, "quadril": bolso_de_lado}, r=(1.03, 1.04, 1.05))
    q = Pano(at, "cinto", Tubo(cinto(), nt=26), dens=.8)
    q.liso(COURO, rug=.55, grao=.14, risco=.12)
    for z in (.168, .250):
        q.pesponto(q.z - z, q.th * .7, "#C9A97A", 1, .045)
    q.gasto(.3)
    q.fecha()

    def biqueira(q):
        d = q.y - .44 + q.x ** 2 * .8
        q.degrau(d, .014, .006)
        q.pesponto(d - .02, q.x, "#B99A6A", 1, .04)
        q.pesponto(d - .04, q.x, "#B99A6A", 1, .04)
    pintar_sapato(at, "#3A281B", costuras=False, rug=.6, forma=bota(), extra=biqueira)

    def tira(q):
        d = .035 - np.abs(q.z - .075)
        q.degrau(d, .012, .006)
        q.pesponto(d - .010, q.th * .2, "#D9C39A", (d > 0) * 1.0, .034, .005)
        q.pinta(np.clip(q.ruido(.05) - .1, 0, 1), "#3A2A1C", .7)
    pintar_luva(at, "#8F7048", .72, True, riscas=False, extra=tira)
    q = Pano(at, "chapeu", Tubo(bone(), nt=24), dens=.8)
    pano(q)
    q.costura(q.z - .085, 1.0, .010)
    for k in range(6):
        q.costura(giro(q.th - k * math.pi / 3 - math.pi / 6) * .5, q.z > .09, .008)
    q.gasto()
    q.fecha()
    amostras(at, [("ouro", ouro), ("borracha", borracha), ("cadarco", lambda q: q.tecido("#B99A6A")), ("aco", aco), ("couro", lambda q: q.liso(COURO, rug=.55, grao=.14, risco=.12)),
                  ("vermelho", lambda q: q.liso("#8E1F1B", rug=.35)), ("amarelo", lambda q: q.liso("#B98A1E", rug=.4)), ("azul", lambda q: (q.tecido("#2F3E51"), q.pesponto(np.abs(q.z) - .2, q.x, "#A9B4C2")))])


def veste_zelador(p):
    t = Tubo(macacao(), nt=26)

    def tronco():
        p.tubo_de("tronco", t)
        G = []  # gola virada, inteira: da ponta direita, por trás do pescoço, à esquerda
        for a in np.radians([9, 22, 42, 68, 100, 135, 180, 225, 260, 292, 318, 338, 351]):
            sn, cs = math.sin(a), math.cos(a)
            r = K.vec(sn * .435, cs * (.375 if cs > 0 else .405) - .02, .870 + .012 * cs)
            ponta = math.exp(-((min(a, 2 * math.pi - a) - .34) / .30) ** 2)
            b = r + K.vec(sn * (.15 + .02 * ponta), cs * .115, -.095 - .115 * ponta - .02 * max(0, cs))
            G.append([r, (r + b) / 2 + K.vec(sn * .03, cs * .03, .030), b])
        folha(p, "azul", G, .020, True)
        c, n = na_frente(t, 0, .50, .010)
        p.torno("aco", [(.020, 0), (.022, .012), (0, .02)], c, n, 6)
        p.tubo("aco", [c + n * .015, c + n * .022 + K.vec(0, 0, -.085)], .013, 5)
        for i, (x, m) in enumerate(((.30, "vermelho"), (.36, "aco"))):  # canetas no bolso
            c, n = na_frente(t, x, .33, .018)
            p.tubo(m, [c + K.vec(0, 0, -.06), c + K.vec(0, 0, .055 - i * .012)], .014, 6)
        for sx in (-1, 1):
            c, n = na_frente(t, sx * .385, .225, .012)
            botao(p, "aco", c, n, .024, 7)
    meio(p, "UpperTorso", tronco)
    vestir_mangas(p, r=1.05)
    vestir_luva(p, 1.05)

    def cintura():
        p.tubo_de("cinto", Tubo(cinto(), nt=22))
        c = K.vec(0, .492, .208)
        p.tubo("aco", [c + K.vec(x, .012, z) for x, z in ((-.085, -.075), (.085, -.075), (.085, .075), (-.085, .075))], .014, 5, fechado=True)
        p.tubo("aco", [c + K.vec(-.085, .014, 0), c + K.vec(.05, .02, 0)], .010, 5)
        with p.em(K.mov(.66, .34, .05), K.rot(K.Z, -52)):  # bolsa das ferramentas, na direita
            p.macia("couro", -.17, .17, -.01, .13, -.25, .13, r=.04, estufa=.012, meio=1)
            p.macia("couro", -.18, .18, .095, .150, -.14, .10, r=.03, estufa=.008, meio=1)
            for x, m, h in ((-.105, "vermelho", .30), (-.02, "amarelo", .27)):  # chaves de fenda
                p.tubo("aco", [(x, .05, .06), (x, .05, h - .13)], .012, 5)
                p.tubo(m, [(x, .05, h - .14), (x, .05, h - .12), (x, .05, h - .03), (x, .05, h)], .03, 7, raios=[.018, .032, .030, .018])
            for d in (-1, 1):  # cabos do alicate
                p.tubo("vermelho", [(.095, .055, .10), (.095 + d * .045, .055, .17), (.095 + d * .040, .055, .27)], .019, 6, raios=[.014, .021, .017])
        with p.em(K.mov(-.62, .40, .10), K.rot(K.Z, 44)):  # trena
            p.torno("amarelo", [(0, -.045), (.088, -.045), (.098, -.030), (.098, .030), (.088, .045), (0, .045)], (0, .06, 0), K.Y, 14)
            p.torno("aco", [(.05, 0), (.045, .012), (0, .014)], (0, .105, 0), K.Y, 10)
        with p.em(K.mov(-.80, .02, .10), K.rot(K.Z, 90)):
            p.tubo("aco", [(0, .02, .05), (0, .05, .02), (0, .05, -.02)], .012, 5)
            molho_de_chaves(p, (0, .055, -.095), 4, "aco", .08)
        G = [[(-.55 + .12 * w + .02 * math.sin(k * 1.4), -.49 - .035 * math.sin(k * .9 + w * 2.2), .16 - k * .085 - .03 * w * (k > 3)) for w in (0, .5, 1, 1.5)] for k in range(6)]  # estopa no bolso de trás
        folha(p, "vermelho", G, .014, True)
    vestir_calca(p, (1.03, 1.04, 1.05), cintura)
    vestir_sapato(p, bota(), alto=.085, larg=1.10)

    def cabeca():
        with p.em(K.mov(0, .01, .40), K.rot(K.X, -4)):
            p.tubo_de("chapeu", Tubo(bone(), nt=20))
            G = []
            for k in range(11):  # a aba
                a = math.radians(-62 + 12.4 * k)
                b, f = K.vec(.575 * math.sin(a), .588 * math.cos(a), .012), max(0, math.cos(a * 1.42)) ** .55
                G.append([b, b + K.vec(math.sin(a) * .16 * f, .18 * f, .004), b + K.vec(math.sin(a) * .22 * f, .345 * f, -.045 - .045 * (1 - f))])
            folha(p, "azul", G, .026, True)
            p.torno("ouro", [(.085, 0), (.088, .014), (.066, .026), (.048, .028), (0, .040)], (0, .606, .15), K.uni(K.vec(0, 1, .12)), 12)
            p.torno("azul", [(.030, 0), (.026, .016), (0, .022)], (0, 0, .372), K.Z, 7)
    meio(p, "Head", cabeca)


# ------------------------------------------------------------------------------------------------------------------ 4. gerente
CAMISA, COLETE, GRAVATA, RISCA = "#CBC3B2", "#1F3B30", "#6A1724", "#2A2A31"


def colete():
    return [(-.82, 0, 0, .64, .35, .36, 2.4), (-.895, 0, 0, .755, .432, .432, 2.4), (-.905, 0, 0, .785, .455, .450, 2.4), (-.87, 0, 0, .800, .466, .458, 2.4), (-.70, 0, 0, .790, .462, .448, 2.4), (-.45, 0, 0, .785, .458, .436, 2.4),
            (-.12, 0, 0, .850, .492, .456, 2.5), (.18, 0, 0, .935, .508, .475, 2.6), (.38, 0, 0, .998, .478, .475, 2.7), (.54, 0, 0, 1.005, .415, .445, 2.6), (.65, 0, 0, .925, .365, .412, 2.4), (.735, 0, 0, .755, .335, .388, 2.3),
            (.79, 0, -.01, .575, .32, .365, 2.1), (.80, 0, -.02, .10, .08, .08, 2)]


def bicos(th, z):
    """os dois bicos da frente do colete"""
    x = np.sin(th) * .8
    return -(.115 * np.clip(1 - np.abs(np.abs(x) - .13) / .24, 0, 1)) * (np.cos(th) > 0) * suave(z, -.55, -.86)


def pinta_gerente(at):
    camisa = lambda q: q.tecido(CAMISA, grao=.04, sujo=.10)
    q = Pano(at, "tronco", Tubo(colete(), nt=34, desce=bicos))
    camisa(q)
    frente, ax = q.y > 0, np.abs(q.x)
    v = .335 * np.clip((q.z + .03) / .78, 0, 1) ** .9
    pregas_ = (ax / .045) % 1
    q.alt += frente * (ax > .05) * (ax < v) * pregas_ * .006
    q.luz *= 1 - .22 * frente * (ax > .05) * (ax < v) * (pregas_ < .16)
    q.pesponto(np.abs(ax - .040), q.z, "#8E8776", frente * .7)
    cava = .905 - .27 * suave(q.z, .10, .66)
    d = np.where(frente, np.minimum(ax - v, cava - ax), np.minimum(cava - .01 - ax, .775 - q.z))
    m = dentro(d)
    q.luz = q.luz * (1 - m) + m
    q.tecido(COLETE, m * frente, grao=.06, rug=.62)
    q.tecido("#1B2620", m * (~frente), grao=.03, rug=.50, fio=.0005, sujo=0)
    # adamascado: folhas miúdas que só aparecem no brilho
    a, b = (q.x / .115) % 1 - .5, ((q.z + np.floor(q.x / .115) * .08) / .16) % 1 - .5
    folha = suave(np.hypot(a * 1.5, b) + .10 * np.cos(np.arctan2(b, a) * 5), .36, .28) * m * frente
    q.pinta(folha, "#2F5445", .55)
    q.rug -= folha * .22
    q.alt += folha * .0022
    dobrar_tronco(q, .7)
    q.degrau(d, .016, .006)
    q.pesponto(d - .020, q.x + q.z, "#0E1C16", (d > 0) * .9)
    q.degrau(np.where(frente & (q.z < -.03), .028 - q.x, -9), .012, .005)
    q.costura((np.abs(q.th) - math.pi / 2) * .78, d > 0)
    for x0, x1, z in ((.27, .60, -.40), (.36, .60, .00)):
        b = np.where(frente, retangulo(ax, q.z - (ax - x0) * .10, x0, x1, z, z + .055, .006), -9)
        q.degrau(b, .012, .005)
        q.luz *= 1 - .45 * np.exp(-((q.z - (ax - x0) * .10 - z - .058) / .012) ** 2) * frente * (ax > x0) * (ax < x1)
    tira = np.where(~frente, np.minimum(.042 - np.abs(q.z + .42), .56 - ax), -9)
    q.degrau(tira, .012, .005)
    fechar_tronco(q, .04)

    def liga(q):  # liga da manga
        d = .042 - np.abs(q.z - .03)
        q.pinta(dentro(d), "#1A171B")
        q.degrau(d, .012, .006)
        q.alt += dentro(d) * np.sin(q.th * 40) * .003

    def punho(q):
        d = -.285 - q.z
        q.degrau(d, .014, .006)
        q.pesponto(d - .022, q.th * .26, "#8E8776", .7)
        q.pesponto(-.478 - q.z, q.th * .26, "#8E8776", .7)
    pintar_mangas(at, camisa, liga, punho, r=1.02, bojo=1.03)

    def risca(q):
        q.tecido(RISCA)
        e = ((q.x * .0 + q.th * (.37 if q.nome != "quadril" else .72)) / .078) % 1
        q.pinta(suave(np.abs(e - .5), .085, .045), "#8C8A86", .42)
    pintar_calca(at, risca)

    def biqueira(q):
        d = q.y - .40 + q.x ** 2 * .6
        q.degrau(d, .012, .005)
        q.pesponto(d - .014, q.x, "#9A6A4E", 1, .030, .005)
        q.alt -= np.exp(-((d - .034) / .007) ** 2) * (.5 + .5 * np.cos(q.x * 2 * math.pi / .034)) * .012
        e = .17 - np.abs(q.x) - (q.y - .05) * .35
        q.degrau(np.where((q.y > -.08) & (q.y < .30), -e, -9), .008, .005)
    pintar_sapato(at, "#421C17", costuras=False, rug=.22, extra=biqueira)
    pintar_luva(at)
    q = Pano(at, "gola", Tubo(gola_em_pe(.70, .165, .43), nt=20), dens=.8)
    camisa(q)
    q.pesponto(q.z - .842, q.th * .43, "#8E8776", .7)
    q.gasto(.1)
    q.fecha()
    amostras(at, [("ouro", ouro), ("borracha", borracha), ("cadarco", cadarco), ("branco", lambda q: (camisa(q), q.pesponto(np.abs(q.z) - .2, q.x, "#8E8776"))),
                  ("seda", lambda q: (q.liso(GRAVATA, rug=.34, grao=.05), q.pinta(suave(np.hypot((q.x / .07) % 1 - .5, (q.z / .07) % 1 - .5), .20, .12), "#B98A3C", .8))), ("osso", lambda q: q.liso("#2A1C14", rug=.3, grao=.2))])


def veste_gerente(p):
    t = Tubo(colete(), nt=30, desce=bicos)

    def tronco():
        p.tubo_de("tronco", t)
        p.tubo_de("gola", Tubo(gola_em_pe(.70, .165, .43), nt=16))
        for sx in (-1, 1):  # pontas da gola
            G = [[(sx * .028, .432, .852), (sx * .075, .470, .775), (sx * .125, .492, .672)], [(sx * .20, .392, .858), (sx * .235, .440, .775), (sx * .255, .468, .690)], [(sx * .36, .270, .864), (sx * .41, .305, .800), (sx * .44, .325, .745)]]
            folha(p, "branco", G, .016, True)
        laco(p, "seda", (0, .505, .715), .92)
        for i in range(5):
            c, n = na_frente(t, .0, -.10 - i * .155)
            botao(p, "osso", c, n, .032, 8)
        # corrente do relógio, do botão do meio ao bolso
        a, b = na_frente(t, .02, -.41, .035)[0], na_frente(t, -.46, -.345, .030)[0]
        cam = []
        for k in range(12):
            f = k / 11
            q = a + (b - a) * f
            c = na_frente(t, q[0], q[2] - .115 * math.sin(math.pi * f), .026)[0]
            cam.append(c)
        p.tubo("ouro", cam, .012, 5, raios=[.010 if k % 2 else .015 for k in range(12)])
        c = na_frente(t, .05, -.50, .03)[0]
        p.tubo("ouro", [a, c + K.vec(0, 0, .04)], .009, 5)
        p.torno("ouro", [(.032, -.008), (.036, 0), (.032, .008), (0, .012)], c, K.uni(K.vec(0, 1, .1)), 10)
        c, n = na_frente(t, -.47, .33, .012)  # plaqueta de gerente
        with p.em(K.mov(*c), K.rot(K.Z, 14)):
            p.macia("ouro", -.105, .105, -.004, .014, -.030, .030, r=.007, meio=1)
    meio(p, "UpperTorso", tronco)

    def presilha():
        botao(p, "ouro", (.352, .05, .03), (1, .15, 0), .026, 6)

    def abotoadura():
        botao(p, "ouro", (.262, -.06, -.40), (1, -.2, 0), .030, 8)
    vestir_mangas(p, r=1.02, bojo=1.03, punho=abotoadura, cima=presilha)
    vestir_luva(p)
    vestir_calca(p)
    vestir_sapato(p)


# ------------------------------------------------------------------------------------------------------------------ 5. hóspede de honra
VELUDO, CETIM = "#123A2D", "#96723A"


def roupao():
    return [(-.90, 0, 0, .60, .34, .34, 2.2), (-.87, 0, 0, .69, .395, .395, 2.2), (-.78, 0, 0, .730, .420, .420, 2.2), (-.64, 0, 0, .775, .452, .440, 2.3), (-.40, 0, 0, .812, .476, .455, 2.4), (-.05, 0, 0, .880, .502, .470, 2.5),
            (.18, 0, 0, .950, .512, .486, 2.6), (.38, 0, 0, 1.015, .484, .484, 2.7), (.54, 0, 0, 1.022, .425, .455, 2.6), (.65, 0, 0, .940, .372, .42, 2.4), (.735, 0, 0, .765, .34, .395, 2.3), (.79, 0, -.01, .585, .325, .37, 2.1),
            (.80, 0, -.02, .10, .08, .08, 2)]


def aba():
    """a barra do roupão, presa ao quadril"""
    return [(-.18, 0, 0, .05, .05, .05, 2), (-.18, 0, 0, .60, .33, .35, 2.3), (-.27, 0, 0, .885, .500, .505, 2.5), (-.295, 0, 0, .925, .532, .535, 2.5), (-.275, 0, 0, .938, .545, .548, 2.5), (-.10, 0, 0, .905, .520, .525, 2.5),
            (.06, 0, 0, .850, .490, .492, 2.5), (.20, 0, 0, .805, .465, .468, 2.5), (.34, 0, 0, .78, .45, .45, 2.4), (.40, 0, 0, .60, .34, .34, 2.3), (.42, 0, 0, .10, .06, .06, 2)]


def faixa():
    return [(.115, 0, 0, .74, .42, .42, 2.5), (.120, 0, 0, .830, .485, .485, 2.5), (.140, 0, 0, .858, .512, .512, 2.5), (.225, 0, 0, .846, .506, .504, 2.5), (.315, 0, 0, .842, .500, .500, 2.5), (.335, 0, 0, .815, .472, .472, 2.5),
            (.33, 0, 0, .72, .41, .41, 2.5)]


def veludo(q, c=VELUDO):
    q.tecido(c, grao=.05, rug=.80, fio=.0010, sujo=.0)
    n = q.ruido(.07, (1, 2.2)) + .6 * q.ruido(.20)
    q.pinta(np.clip(n, 0, 1), cor(c) * 2.1 + .02, .40)  # o pelo penteado para os dois lados
    q.pinta(np.clip(-n, 0, 1), cor(c) * .45, .45)


def cetim(q, m=1.0, c=CETIM, passo=.125):
    """cetim matelassê: losangos fofos costurados"""
    q.liso(c, m, rug=.36, grao=.05)
    s = q.th * (.80 if q.nome == "tronco" else .27)
    a, b = (s + q.z) / passo, (s - q.z) / passo
    a, b = np.abs(a % 1 - .5) * 2, np.abs(b % 1 - .5) * 2
    q.alt += m * .020 * (1 - a ** 3) * (1 - b ** 3)
    q.luz *= 1 - .40 * m * np.maximum(suave(a, .80, 1), suave(b, .80, 1))


def pinta_honra(at):
    q = Pano(at, "tronco", Tubo(roupao(), nt=32))
    veludo(q)
    dobrar_tronco(q, .9)
    frente, ax = q.y > 0, np.abs(q.x)
    q.costura((np.abs(q.th) - math.pi / 2) * .8)
    q.costura(q.x, (~frente) * (q.z < .62))
    f = np.clip((q.z + .56) / 1.32, 0, 1)
    dentro_ = .27 * f ** 1.1  # beira de dentro da lapela: o decote do lenço
    fora = dentro_ + .30 * np.sin(np.pi * np.clip(f * .86 + .02, 0, 1)) ** .75
    lapela = np.where(frente, np.minimum(ax - dentro_, fora - ax), q.z - .655)
    lapela = np.where(frente & (q.z < -.56), -9, lapela)
    transpasse = np.where(frente & (q.z < -.50), .02 - q.x + (q.z + .50) * .25, -9)
    q.degrau(transpasse, .014, .006)
    q.galao(np.where(frente & (q.z < -.50), transpasse, 9), .013, q.z, OURO)
    m = dentro(lapela)
    q.luz = q.luz * (1 - m) + m
    cetim(q, m)
    q.degrau(lapela, .020, .007)
    q.galao(np.where(frente, lapela, q.z - .655), .014, q.z + q.x, OURO, 1.0 * (q.z > -.56))
    bolso = np.where(frente, retangulo(q.x, q.z - (q.x - .6) * .12, .47, .74, .125, .185, .008), -9)
    q.degrau(bolso, .014, .006)
    lenco = np.where(frente, dentro_ - ax, -9)
    m = dentro(lenco - .006)
    q.luz = q.luz * (1 - m * .8) + m * .8
    q.liso("#CFC6B2", m, rug=.42, grao=.03)
    q.alt += m * .008 * np.sin((q.z * .35 + ax * 1.5) * 2 * math.pi / .15 + .8 * q.ruido(.12))
    q.pinta(m * suave(np.hypot((q.x / .075) % 1 - .5, (q.z / .075) % 1 - .5), .17, .11), "#6A1724", .75)
    q.sombra(np.where(m > .5, lenco, 9), .05, .45)
    fechar_tronco(q, .0)

    def punho(q):
        d = -.255 - q.z
        m = dentro(d)
        q.luz = q.luz * (1 - m) + m
        cetim(q, m)
        q.degrau(d, .020, .008)
        q.galao(d, .014, q.th * .27, OURO)
        q.galao(q.z + .482, .012, q.th * .27, OURO)
    pintar_mangas(at, veludo, None, punho, r=1.05, bojo=1.04)
    q = Pano(at, "quadril", Tubo(aba(), nt=28), dens=.9)
    veludo(q)
    frente = q.y > 0
    q.dobras([(-.05, a, .09, 0, .22, .012, 0) for a in (-2.6, -2.1, -1.6, -1.1, -.6, .5, 1.0, 1.5, 2.0, 2.5, 3.0)])
    beira = np.where(frente, .10 - q.x + (q.z - .2) * .30, -9)
    q.degrau(np.where(q.z < .25, beira, -9), .014, .006)
    q.galao(np.where(frente & (q.z < .25), beira, 9), .013, q.z, OURO)
    q.galao(q.z + .262, .016, q.th * .85, OURO)
    q.sombra(q.z * -1 + .16, .10, .40)
    q.gasto(.10)
    q.fecha()
    q = Pano(at, "faixa", Tubo(faixa(), nt=26), dens=.85)
    q.liso(GRAVATA, rug=.40, grao=.05)
    q.alt += .012 * np.sin(q.z * 2 * math.pi / .062 + 1.6 * np.sin(q.th * 2.0) + q.ruido(.3))
    q.gasto(.10)
    q.fecha()
    for nome, forma in (("coxa", coxa()), ("canela", canela())):
        q = Pano(at, nome, Tubo(forma, nt=18))
        q.tecido("#C4BAA4", grao=.04, sujo=.12)
        for n, z, t in (((7, (.05, .5), 0), (4, (-.35, 0), math.pi)) if nome == "coxa" else ((8, (-.58, -.25), 0), (5, (.0, .45), math.pi), (4, (-.5, -.2), 2.2))):
            q.acaso_dobras(n, z, t)
        for t in (0, math.pi):
            q.alt += np.exp(-(giro(q.th - t) / .06) ** 2) * .016
        q.costura(giro(q.th + math.pi / 2) * .35)
        q.galao(giro(q.th - math.pi / 2) * .36, .016, q.z, OURO)
        if nome == "canela":
            q.pesponto(q.z + .50, q.th * .35, "#7F7664", .6)
            q.po(-.6, .0, forca=.18)
        q.gasto(.12)
        q.fecha()

    def bordado(q):  # chinelo de veludo com a coroa bordada
        boca = np.interp(q.y, (-.42, -.34, -.10, .10, .20, .30), (.20, .175, .150, .185, .24, .60))
        q.tecido("#C4BAA4", dentro(q.z - boca), grao=.04)
        q.degrau(boca - q.z, .014, .006)
        q.galao(np.where(q.y < .28, boca - q.z - .012, 9), .012, q.y, OURO)
        x, y = q.x / .11, (q.y - .43) / .10
        coroa = np.minimum(np.minimum(1 - np.abs(x), y + .75), .15 + .55 * np.abs(np.cos(x * math.pi * 1.5)) - y) * .1
        coroa = np.where(q.z > .06, coroa, -9)
        q.pinta(dentro(coroa), OURO)
        q.met, q.rug = np.where(coroa > 0, .7, q.met), np.where(coroa > 0, .45, q.rug)
        q.degrau(coroa, .008, .004)
    pintar_sapato(at, None, costuras=False, forma=sapato_baixo(), extra=bordado, base=lambda q: veludo(q, "#4C1019"))
    pintar_luva(at, "#CDC5B3", .60)
    amostras(at, [("ouro", ouro), ("borracha", borracha), ("franja", franja), ("seda", lambda q: (q.liso(GRAVATA, rug=.40, grao=.05), q.dobras([]))),
                  ("lenco", lambda q: (q.liso("#CFC6B2", rug=.42, grao=.03), q.pinta(suave(np.hypot((q.x / .075) % 1 - .5, (q.z / .075) % 1 - .5), .17, .11), "#6A1724", .75)))])


def veste_honra(p):
    t = Tubo(roupao(), nt=28)

    def tronco():
        p.tubo_de("tronco", t)
        # lenço de seda estufado no pescoço
        p.tubo("lenco", [(.40 * math.sin(a), .355 * math.cos(a) - .01, .815 + .02 * math.cos(a)) for a in np.linspace(-2.2, 2.2, 13)], .075, 7, raios=[.055] + [.075] * 11 + [.055])
        with p.em(K.mov(0, .400, .735), K.rot(K.X, 12)):
            p.macia("lenco", -.155, .155, -.045, .085, -.185, .075, r=.07, estufa=.03, meio=2,
                    f=lambda q: K.vec(q[0] * (1.0 - .45 * (.075 - q[2]) / .26), q[1] + .016 * math.cos(q[0] * 48), q[2]))
        # medalha: a chave dourada do hotel numa fita
        c, n = na_frente(t, -.60, .34, .010)
        with p.em(K.mov(*c), K.rot(K.Z, 22), K.rot(K.X, -10)):
            folha(p, "seda", [[(-.050, .004, .06), (0, .010, .06), (.050, .004, .06)], [(-.046, .010, -.02), (0, .016, -.02), (.046, .010, -.02)], [(-.016, .012, -.085), (0, .018, -.085), (.016, .012, -.085)]], .008)
            p.macia("ouro", -.062, .062, .0, .022, .045, .070, r=.008, meio=1)
            p.tubo("ouro", [(.045 * math.cos(a), .016, -.130 + .045 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 10)[:-1]], .012, 5, fechado=True)
            p.tubo("ouro", [(0, .016, -.172), (0, .016, -.320)], .012, 6)
            for z in (-.270, -.305):
                p.tubo("ouro", [(0, .016, z), (.048, .016, z)], .010, 4)
        with p.em(K.mov(*na_frente(t, .60, .20, .004)[0]), K.rot(K.Z, -24)):  # lenço de bolso
            folha(p, "lenco", [[(-.110, .0, -.03), (.0, .014, -.03), (.110, .0, -.03)], [(-.080, .014, .045), (-.005, .026, .055), (.070, .012, .035)], [(-.045, .004, .120), (-.030, .010, .128), (.040, .004, .085)]], .008)
    meio(p, "UpperTorso", tronco)
    vestir_mangas(p, r=1.05, bojo=1.04)
    vestir_luva(p, 1.03)

    def cintura():
        p.tubo_de("quadril", Tubo(aba(), nt=24))
        p.tubo_de("faixa", Tubo(faixa(), nt=22))
        with p.em(K.mov(-.16, .515, .225), K.rot(K.Z, 6)):  # nó e as duas pontas com borla
            p.macia("seda", -.075, .075, -.03, .07, -.085, .085, r=.045, estufa=.012, meio=1)
            for x, h in ((-.055, .34), (.050, .42)):
                folha(p, "seda", [[(x - .040 + .3 * x * k / 4, .045 + .012 * k + .008 * math.sin(k * 2), -.05 - h * k / 4), (x + .3 * x * k / 4, .058 + .012 * k + .008 * math.sin(k * 2), -.05 - h * k / 4),
                                  (x + .040 + .3 * x * k / 4, .045 + .012 * k + .008 * math.sin(k * 2), -.05 - h * k / 4)] for k in range(5)], .012)
                p.torno("ouro", [(0, .02), (.024, .012), (.030, -.012), (.022, -.030), (.030, -.040)], (x * 1.3, .100, -.055 - h), K.Z, 8)
                p.torno("franja", [(.028, 0), (.040, -.045), (.038, -.120), (0, -.122)], (x * 1.3, .100, -.095 - h), K.Z, 9)
    meio(p, "LowerTorso", cintura)
    lados(p, "UpperLeg", lambda: p.tubo_de("coxa", Tubo(coxa(), nt=14)))
    lados(p, "LowerLeg", lambda: p.tubo_de("canela", Tubo(canela(), nt=14)))
    vestir_sapato(p, sapato_baixo(), cadarco=None, larg=.90)


# ------------------------------------------------------------------------------------------------------------------
for _n in ("mensageiro", "governanta", "zelador", "gerente", "honra"):
    U.UNIFORMES[_n] = (globals()["pinta_" + _n], globals()["veste_" + _n])


@K.peca(*("uni_" + n for n in U.UNIFORMES))
def _registra(p):
    p.g = U.constroi(p.chave[4:]).g


def pinta(nome):
    a = U.atlas(nome)
    a.abre()
    U.UNIFORMES[nome][0](a)
    a.grava(os.path.join(K.RAIZ, "assets/materiais/tex"))
    o = U.constroi(nome).final()
    usado = sum((w + 8) * (h + 8) for _, _, w, h in a.rets.values()) / U.PX ** 2
    cheio = a.cor.reshape(-1, 3)
    cheio = cheio[cheio.sum(1) > .02]
    receita = dict(nome="FL_Uni" + nome.capitalize(), base="Fabric", studs=4, padrao="Regular", metal=True, alfa=False, tom=[int(v * 255) for v in cheio.mean(0)], rug=round(float(a.rug.mean()), 2))
    return nome, receita, f"{nome}: atlas {usado:.0%} usado, {a.dens} px por stud, {sum(len(d[3]) for d in o.values())} triângulos em {len(o)} malhas"


if __name__ == "__main__":
    arq = os.path.join(K.RAIZ, "assets/materiais/receitas.json")
    with ProcessPoolExecutor(4) as ex:
        for nome, receita, linha in ex.map(pinta, sys.argv[1:] or list(U.UNIFORMES)):
            print(linha, flush=True)
            rec = json.load(open(arq))
            rec["uni_" + nome] = receita
            json.dump(rec, open(arq, "w"), indent=1, ensure_ascii=False)
