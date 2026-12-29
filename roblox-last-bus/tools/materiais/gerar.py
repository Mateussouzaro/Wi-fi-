#!/usr/bin/env python3
"""Gera a biblioteca de materiais do LAST BUS (1024 px, ladrilhável, cor + normal OpenGL + rugosidade [+ metal]).

python3 -I tools/materiais/gerar.py [nomes...]      Fontes CC0: tools/materiais/baixar_fontes.py. Story: LASTBUS-MATERIAIS
Materiais do FACELESS usados aqui (mesma conta) entram por herda(): só os ids e as medidas, sem reenviar nada.
Cor clara e neutra onde a peça é tingida (SurfaceAppearance.Color multiplica a foto).
"""
import json
import multiprocessing as mp
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import N, SAIDA, FONTES, Tela, carrega, desfoca, forca_normal, grava, hexa, lum, mist, nivel, normal_altura, ruido, soma_normal, tinge, u8, vetor  # noqa: E402,F401

MATERIAIS = {}
HERDADOS = """metal_pintado ferrugem ferro cromado inox borracha couro plastico_bege lona linho concreto cimento reboco reboco_podre bloco_pintado
tijolo azulejo_branco azulejo_verde ladrilho_banheiro lajota chapa_xadrez teto_gesso teto_ondulado madeira_velha madeira_pintada mogno papel_velho vidro_sujo
folha_seca porcelana tecido_cortina latao""".split()


def material(base, studs, padrao="Regular", lado=1024, sombra=True, unico=False):
    """unico: folha com desenhos (atlas), usada só como SurfaceAppearance da malha, nunca repetida como material.
    sombra=False: as malhas não projetam sombra (plantação: as carreiras se apagavam umas às outras, e no celular pesa menos)."""
    def deco(f):
        MATERIAIS[f.__name__] = dict(f=f, base=base, studs=studs, padrao=padrao, lado=lado, sombra=sombra, unico=unico)
        return f
    return deco


def res(cor, normal, rug, metal=None, alfa=None):
    return dict(cor=np.clip(cor, 0, 1), normal=normal, rug=np.clip(rug, 0.04, 1) * np.ones(cor.shape[:2]), metal=metal, alfa=alfa)


G = lambda *a, **k: ruido(*a, **k)


@material("Asphalt", 20)
def asfalto():
    """Asfalto gasto de cidade: remendo mais escuro, trinca e areia no canto. As poças são peças soltas (material poca)."""
    c, d = carrega("asphalt_02"), carrega("Asphalt031")
    l = lum(c) / lum(c).mean()
    g = lum(d) / lum(d).mean()
    cor = hexa("#56565A")[None, None] * (l ** 1.15 * g ** 0.6)[..., None]
    rem = nivel(G(11, 2.4, 1, 5), 0.60, 0.63)
    cor = mist(cor, cor * 0.86, rem)
    cor = mist(cor, hexa("#7A7266"), 0.22 * nivel(G(12, 1.8, 2, 60), 0.55, 0.95))
    umido = nivel(G(13, 2.4, 1, 14), 0.52, 0.95)
    cor = mist(cor, cor * 0.88, umido)
    n = soma_normal(vetor(carrega("asphalt_02", "NormalGL")), forca_normal(vetor(carrega("Asphalt031", "NormalGL")), 0.8), 1.0)
    return res(cor, n, 0.74 + 0.10 * g - 0.10 * rem - 0.16 * umido)


@material("Concrete", 10)
def calcada():
    """Placas de concreto da calçada, com junta encardida, chiclete e mato na fresta."""
    c = carrega("concrete_pavement_02")
    cor = tinge(c, hexa("#A29C92"), 1.15, 0.25)
    suj = nivel(G(21, 2.0, 1, 60), 0.45, 0.95)
    cor = cor * (1 - 0.34 * suj)[..., None]
    pt = nivel(G(22, 0.4, 30, 90), 0.985, 0.995)
    cor = mist(cor, hexa("#4A4743"), 0.6 * pt)
    junta = 1 - nivel(lum(desfoca(c, 1)), 0.20, 0.36)
    cor = mist(cor, hexa("#5C6638"), 0.65 * junta * nivel(G(23, 1.6, 2, 40), 0.55, 0.8))
    return res(cor, forca_normal(vetor(carrega("concrete_pavement_02", "NormalGL")), 1.1), 0.82 - 0.18 * suj)


@material("Cobblestone", 10)
def pedra_portuguesa():
    """Calçada de pedra portuguesa: pedrinhas irregulares claras com ondas escuras (desenho próprio)."""
    r = np.random.default_rng(31)
    q = 46
    gx, gy = np.meshgrid(np.arange(q), np.arange(q))
    px, py = (gx + 0.5 + r.uniform(-0.28, 0.28, (q, q))) * N / q, (gy + 0.5 + r.uniform(-0.28, 0.28, (q, q))) * N / q
    P = np.stack([px.ravel(), py.ravel()], -1)
    P9 = np.concatenate([P + np.array([i * N, j * N]) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    from scipy.spatial import cKDTree
    y, x = np.mgrid[0:N, 0:N] + 0.5
    d, i = cKDTree(P9).query(np.stack([x.ravel(), y.ravel()], -1), k=2)
    borda = (d[:, 1] - d[:, 0]).reshape(N, N)
    idx = (i[:, 0] % (q * q)).reshape(N, N)
    cx, cy = P[:, 0], P[:, 1]
    onda = np.sin((cy / N * 4 + 0.16 * np.sin(cx / N * 2 * np.pi * 2)) * 2 * np.pi)
    escura = onda > 0.25
    tom = np.where(escura[:, None], hexa("#3B3937"), hexa("#C9C2B3")) * r.uniform(0.80, 1.10, (q * q, 1))
    cor = tom[idx] * (0.90 + 0.16 * G(32, 1.2, 6, 300))[..., None]
    pedra = nivel(borda, 1.2, 4.6)
    cor = mist(hexa("#6A6256") * (0.8 + 0.3 * G(33, 1.4, 4, 200))[..., None], cor, pedra)
    alt = r.uniform(0.75, 1.0, q * q)[idx] * pedra
    cor = cor * (1 - 0.30 * nivel(G(34, 2.0, 1, 40), 0.5, 0.95))[..., None]
    return res(cor, normal_altura(desfoca(alt, 1.2) * 7 + 0.7 * G(35, 1.4, 8, 200), 0.55), 0.62 + 0.28 * (1 - pedra))


@material("ClayRoofTiles", 9)
def telha():
    """Telha de barro, com limo e tom desigual."""
    c = carrega("clay_roof_tiles_02")
    cor = tinge(c, hexa("#8E5A45"), 1.05, 0.06)
    limo = nivel(G(41, 1.9, 1, 50), 0.60, 0.95)
    cor = mist(cor, hexa("#4C4636") * (0.7 + 0.5 * lum(c))[..., None], 0.55 * limo)
    return res(cor * 0.94, forca_normal(vetor(carrega("clay_roof_tiles_02", "NormalGL")), 1.25), 0.80 + 0.12 * limo)


@material("Metal", 8)
def porta_aco():
    """Porta de aço de enrolar: lâminas horizontais, tinta clara (a peça tinge), ferrugem escorrida no pé."""
    y, x = np.mgrid[0:N, 0:N] / N
    q = 26
    f = (y * q) % 1.0
    perfil = np.where(f < 0.82, np.sin(np.clip(f / 0.82, 0, 1) * np.pi) ** 0.55, -0.5 * np.sin(np.clip((f - 0.82) / 0.18, 0, 1) * np.pi))
    cor = np.ones((N, N, 1)) * hexa("#CFCBC2") * (0.92 + 0.10 * G(51, 1.8, 2, 200))[..., None]
    cor = cor * (0.70 + 0.30 * nivel(f, 0.0, 0.16) * nivel(1 - f, 0.12, 0.30))[..., None]
    ris = nivel(G(52, 0.6, 3, 400, ay=14), 0.80, 1.0) * nivel(G(53, 1.8, 1, 20), 0.45, 0.8)
    cor = mist(cor, hexa("#7B4A2C"), 0.60 * ris)
    pto = nivel(G(54, 1.2, 10, 120), 0.90, 0.95)
    cor = mist(cor, hexa("#5E3823"), 0.75 * pto)
    cor = cor * (1 - 0.22 * nivel(G(55, 2.0, 1, 40), 0.5, 0.95))[..., None]
    return res(cor, normal_altura(perfil * 7.5 + 0.6 * G(56, 1.4, 4, 200) - 0.8 * pto, 0.62), 0.46 + 0.30 * np.maximum(ris, pto), 0.55 * (1 - np.maximum(ris, pto)))


@material("CorrodedMetal", 9)
def zinco():
    """Telha de zinco ondulada, clara, com ferrugem em volta dos pregos e nas pontas."""
    y, x = np.mgrid[0:N, 0:N] / N
    onda = np.cos(x * 2 * np.pi * 18)
    cor = np.ones((N, N, 1)) * hexa("#A7A9A8") * (0.82 + 0.16 * (onda * 0.5 + 0.5))[..., None] * (0.90 + 0.18 * G(61, 1.8, 2, 160, ay=0.4))[..., None]
    fer = nivel(G(62, 1.7, 2, 120, ay=3) + 0.16 * np.exp(-((y - 0.5) / 0.03) ** 2) + 0.20 * np.exp(-(np.minimum(y, 1 - y) / 0.05) ** 2), 0.66, 0.92)
    r2 = carrega("rusty_metal_05")
    cor = mist(cor, tinge(r2, hexa("#7C4325"), 0.9, 0.5), 0.92 * fer)
    prego = np.zeros((N, N))
    for j in (0.03, 0.50):
        for k in range(0, 18, 3):
            prego += np.exp(-(((x - (k / 18)) * N) ** 2 + ((y - j) * N) ** 2) / 26.0)
    cor = mist(cor, hexa("#3A2C22"), np.clip(prego, 0, 1) * 0.8)
    return res(cor, normal_altura(onda * 9.5 + 3 * np.clip(prego, 0, 1) + 0.8 * fer * G(63, 1.0, 20, 400), 0.60), 0.40 + 0.42 * fer, 0.75 * (1 - fer))


@material("Ground", 30, "Organic")
def terra():
    """Terra vermelha do interior, com pedrisco e capim ralo."""
    c = carrega("red_dirt_mud_01")
    cor = tinge(c, hexa("#7E5B47"), 1.1, 0.06)
    g = carrega("brown_mud_leaves_01")
    m = nivel(G(71, 2.0, 1, 40), 0.42, 0.88) * 0.8
    cor = mist(cor, tinge(g, hexa("#6A6040"), 1.0, 0.30), m)
    n = mist(vetor(carrega("red_dirt_mud_01", "NormalGL")), vetor(carrega("brown_mud_leaves_01", "NormalGL")), m)
    return res(cor, n / np.linalg.norm(n, axis=-1, keepdims=True), 0.92 - 0.25 * nivel(G(72, 2.4, 1, 16), 0.62, 0.8))


@material("Grass", 16, "Organic")
def capim():
    """Capim queimado de sol, verde nas moitas."""
    a, b = carrega("Grass004"), carrega("withered_grass")
    cor = mist(tinge(a, hexa("#687045"), 1.05, 0.22), tinge(b, hexa("#A08A5C"), 1.2, 0.4) * (0.65 + 0.5 * lum(a) / lum(a).mean())[..., None], nivel(G(81, 2.0, 1, 40), 0.42, 0.85))
    return res(cor, forca_normal(vetor(carrega("Grass004", "NormalGL")), 1.2), 0.90 + 0.08 * G(144, 1.4, 4, 200))


@material("Wood", 7)
def casca():
    """Casca de árvore."""
    c = carrega("bark_brown_02")
    return res(tinge(c, hexa("#6C5B49"), 1.1, 0.55), forca_normal(vetor(carrega("bark_brown_02", "NormalGL")), 1.2), 0.90 + 0.08 * G(145, 1.4, 4, 200))


@material("Metal", 9, "Organic")
def pintura():
    """Tinta automotiva clara e neutra (a peça tinge): poeira, risco fino, lasca com ferrugem nas falhas."""
    p = carrega("PaintedMetal012")
    lasca = 1 - nivel(lum(p), 0.55, 0.72)
    lasca = lasca * nivel(G(91, 1.9, 1, 14), 0.52, 0.72)
    cor = np.ones((N, N, 1)) * hexa("#E9E6DF") * (0.955 + 0.06 * G(92, 1.8, 2, 260))[..., None]
    risco = nivel(G(93, 0.3, 20, 512, ax=10), 0.975, 1.0) * nivel(G(94, 1.8, 2, 20), 0.5, 0.8)
    po = nivel(G(95, 2.0, 1, 50), 0.45, 0.98)
    cor = cor * (1 - 0.14 * po[..., None] * np.array([0.7, 0.9, 1.25]))
    cor = mist(cor, hexa("#A9A49A"), 0.5 * risco)
    fer = tinge(carrega("rusty_metal_05"), hexa("#6E3F26"), 0.9, 0.5)
    cor = mist(cor, fer, 0.95 * lasca)
    n = soma_normal(normal_altura(-3.0 * desfoca(lasca, 0.8) + 14 * G(96, 2.8, 1, 8), 0.4), forca_normal(vetor(carrega("PaintedMetal012", "NormalGL")), 0.4), 0.6)
    return res(cor, n, 0.30 + 0.26 * po + 0.45 * lasca, 0.10 * (1 - lasca))


@material("Plaster", 14)
def parede():
    """Reboco de fora quase branco, feito para receber cor: grão, escorrido de chuva, trinca fina e manchas de umidade."""
    grao = G(501, .9, 90, 1000)
    onda = G(502, 2.2, 2, 40)
    cor = np.ones((N, N, 1)) * hexa("#ECE9E1") * (.955 + .055 * grao + .045 * (onda - .5))[..., None]
    chuva = nivel(G(503, 1.1, 8, 420, ay=14), .56, .95) * nivel(G(504, 1.9, 1, 12), .36, .80)
    cor = mist(cor, cor * hexa("#B9AE9C"), .42 * chuva)
    umid = nivel(G(505, 2.1, 1, 30), .66, .97)
    cor = mist(cor, cor * hexa("#9C9680"), .40 * umid)
    q = np.abs(G(506, 1.9, 2, 90) - .5)
    trinca = (1 - nivel(q, .0, .010)) * nivel(G(507, 2.0, 1, 9), .58, .74)
    cor = mist(cor, hexa("#6E655A"), .62 * trinca)
    lasca = nivel(G(508, 1.5, 6, 220), .845, .885) * nivel(G(509, 2.1, 1, 8), .55, .75)
    cor = mist(cor, hexa("#A59C8C") * (.8 + .4 * grao)[..., None], .85 * lasca)
    n = normal_altura(5.5 * G(510, 1.2, 60, 1000) + 9 * onda - 2.2 * desfoca(trinca, .7) - 2.6 * desfoca(lasca, 1), .55)
    return res(cor, n, .84 + .06 * grao - .10 * umid)


@material("SmoothPlastic", 16, lado=512)
def poca():
    """Quatro poças de água barrenta (atlas 2 x 2, alfa macio): quase espelho, com a beirada molhada."""
    H = N // 2
    a = np.zeros((N, N))
    yy, xx = np.mgrid[-1:1:H * 1j, -1:1:H * 1j]
    for k in range(4):
        r = ruido(521 + k, 2.6, 1, 7, n=H)
        q = 1.02 - np.hypot(xx * (1.15, .95, 1.3, 1.05)[k], yy * (1.05, 1.25, 1.0, 1.1)[k]) + 1.15 * (r - .55)
        a[(k // 2) * H:(k // 2 + 1) * H, (k % 2) * H:(k % 2 + 1) * H] = nivel(q, .20, .42) * nivel(1 - np.maximum(abs(xx), abs(yy)), 0, .10)
    fundo = nivel(a, .55, 1.0)
    cor = mist(np.ones((N, N, 1)) * hexa("#3E3A35"), hexa("#2B2A29"), fundo) * (.94 + .1 * G(527, 2, 2, 60))[..., None]
    n = normal_altura(5 * G(528, 2.4, 6, 60), .35)
    return res(cor, n, mist(np.full((N, N), .30), .045, fundo), None, a * .93)


def espiral(seed, voltas=1, lo=2, hi=300, beta=1.4, borra=110):
    """Riscos compridos e macios que sobem girando e fecham no ladrilho: ruído borrado na horizontal e torcido."""
    r = ruido(seed, beta, lo, hi, ay=.55)
    r = nd.gaussian_filter1d(r, borra, axis=1, mode="wrap") * .75 + nd.gaussian_filter1d(ruido(seed + 50, beta - .2, lo * 2, hi * 1.5), borra * .3, axis=1, mode="wrap") * .25
    a, b = np.percentile(r, (.5, 99.5))
    y, x = np.arange(N)[:, None], np.arange(N)[None, :]
    return np.clip((r - a) / (b - a), 0, 1)[y, (x + y * voltas) % N]


# No motor do Roblox um pixel meio transparente de SurfaceAppearance também tapa o que está atrás dele: bordas esfumadas que se sobrepõem mostram
# o céu na emenda. Por isso o tornado e as nuvens têm borda rasgada (ou aparece ou não aparece), nunca esfumada.
def rasga(quanto, risco, corte=.055):
    """Máscara 0/1 com beirada estreita: quanto = 0 (sumiu) a 1 (inteiro); risco = desenho 0..1 que decide por onde rasga."""
    return nivel(quanto + risco - 1, 0, corte)


@material("SmoothPlastic", 60)
def funil():
    """Corpo do Devorador: riscos de poeira subindo em espiral; maciço, com as duas beiradas rasgadas em riscos."""
    a, b = espiral(601, 1), espiral(602, 1, 8, 480, 1.0, 60)
    g = G(603, 2.2, 1, 12)
    claro = np.clip(.62 * a + .34 * b + .22 * (g - .4), 0, 1)
    cor = mist(hexa("#3A3632")[None, None], hexa("#8A8076"), nivel(claro, .36, .80))
    cor = mist(cor, hexa("#5E4636"), .35 * nivel(G(604, 2.0, 1, 14), .5, .9))
    cor = mist(cor, hexa("#A89B8A"), .55 * nivel(b, .62, .92) * nivel(g, .35, .75))   # poeira clara agarrada nos riscos
    v = np.linspace(0, 1, N)[:, None]
    risco = np.clip(.75 * a + .35 * b - .05, 0, 1)
    al = rasga(nivel(v, .0, .25), risco) * rasga(nivel(1 - v, .0, .25), risco)
    return res(cor, normal_altura(14 * claro, .5), np.full((N, N), .97), None, al)


@material("SmoothPlastic", 60)
def funil_nevoa():
    """Véu de fora do funil: fiapos largos de poeira, com a beirada desfiada (fino demais vira arame visto de longe)."""
    a, b = espiral(611, 1, 2, 34, 2.0, 190), espiral(612, 1, 10, 300, 1.2, 80)
    claro = np.clip(.80 * a + .20 * b, 0, 1)
    cor = mist(hexa("#3F3A35")[None, None], hexa("#7E756B"), nivel(.5 * a + .5 * b, .35, .8))
    v = np.linspace(0, 1, N)[:, None]
    al = nivel(claro - .32 * (1 - nivel(v, .0, .34) * nivel(1 - v, .0, .34)), .60, .65)
    return res(cor, normal_altura(6 * claro, .4), np.full((N, N), .98), None, al)


@material("SmoothPlastic", 60)
def poeirao():
    """Saia de poeira e terra do pé do funil: densa embaixo, rasgada em cima."""
    g, f = desfoca(G(621, 2.2, 1, 22, ay=.28), 4), espiral(622, 1, 3, 120, 1.7, 150)
    v = np.linspace(1, 0, N)[:, None]        # 0 embaixo
    al = nivel(.42 * g + .80 * f - .66 * v ** 1.3 - .30 * nivel(v, .72, 1.0), .20, .25)
    cor = mist(hexa("#4B3D32")[None, None], hexa("#9B8670"), nivel(.5 * g + .5 * f, .3, .8))
    return res(cor, normal_altura(10 * g, .5), np.full((N, N), .97), None, al)


@material("SmoothPlastic", 60, lado=2048)
def nuvem_giro():
    """Base da supercélula vista de baixo: braços de nuvem em espiral, olho escuro no meio e beirada que se desfaz."""
    yy, xx = np.mgrid[-1:1:N * 1j, -1:1:N * 1j]
    rr = np.hypot(xx, yy)
    an = np.arctan2(yy, xx)
    tor = an + 3.4 * np.log(rr + .10)
    base = ruido(631, 1.9, 1, 240)
    H = N
    lx = ((tor / (2 * np.pi)) % 1 * H).astype(int) % H
    ly = np.clip(np.log(rr + .06) / np.log(1.5) * .22 % 1 * H, 0, H - 1).astype(int)
    e1 = ruido(632, 1.7, 2, 260, ax=5.0)[ly, lx]
    e2 = ruido(633, 1.5, 4, 400, ax=3.0)[ly, (lx * 2) % H]
    brac = .5 + .5 * np.cos(3 * tor)
    c = np.clip(.42 * desfoca(e1, 1.2) + .22 * desfoca(e2, 1) + .24 * brac + .22 * base, 0, 1)
    cor = mist(hexa("#2E3033")[None, None], hexa("#8B8883"), nivel(c, .32, .86))
    cor = mist(cor, hexa("#B07A52"), .30 * nivel(c, .6, .95) * nivel(rr, .35, .9))
    cor = cor * (0.55 + .45 * nivel(rr, .0, .30))[..., None]
    al = nivel(1.0 - rr - .34 * (c - .45) - .10 * (base - .5), .05, .085)
    return res(cor, normal_altura(26 * desfoca(c, 2), .6), np.full((N, N), .98), None, al)


@material("Fabric", 4)
def estofado():
    """Tecido de banco de ônibus: azul com riscos coloridos espalhados (desenho próprio)."""
    t = Tela(N, N, 2)
    r = np.random.default_rng(101)
    base = np.ones((N, N, 1)) * hexa("#24406E")
    cores = ["#E2A93B", "#C9503C", "#5FA6B8", "#D9D3C2"]
    masc = [Tela(N, N, 2) for _ in cores]
    for k in range(120):
        x, y, a, L = r.uniform(0, N), r.uniform(0, N), r.uniform(0, np.pi), r.uniform(34, 90)
        s = np.linspace(-0.5, 0.5, 14)
        cur = r.uniform(-0.8, 0.8)
        px, py = x + L * s * np.cos(a) - L * cur * (s * s - 0.08) * np.sin(a), y + L * s * np.sin(a) + L * cur * (s * s - 0.08) * np.cos(a)
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -100 < x + ox < N + 100 and -100 < y + oy < N + 100:
                    masc[k % 4].traco(np.stack([px + ox, py + oy], -1), 11, 3)
    for c, m in zip(cores, masc):
        base = mist(base, hexa(c), 0.92 * m.mascara())
    y, x = np.mgrid[0:N, 0:N]
    trama = 0.5 + 0.25 * np.sin(x * 2 * np.pi / 8) + 0.25 * np.sin(y * 2 * np.pi / 8)
    suj = nivel(G(102, 2.0, 1, 30), 0.5, 0.95)
    cor = base * (0.78 + 0.28 * trama)[..., None] * (1 - 0.28 * suj)[..., None]
    return res(cor, normal_altura(trama * 1.2 + 6 * G(103, 2.6, 2, 20), 0.5), 0.90 + 0.08 * suj)


@material("Marble", 9)
def granilite():
    """Piso de granilite: cimento claro com pedrinhas, junta de latão e trilha encardida."""
    r = np.random.default_rng(111)
    im = Image.new("RGB", (N * 2, N * 2), "#C6BEAE")
    d = ImageDraw.Draw(im)
    for _ in range(9000):
        x, y, s = r.uniform(0, 2 * N), r.uniform(0, 2 * N), abs(r.normal(0, 7)) + 3
        c = ["#8E7F6C", "#E4DDCD", "#5D564C", "#A9694B", "#D3C3A0"][r.integers(5)]
        pts = [(x + s * np.cos(a) * r.uniform(0.6, 1.2), y + s * np.sin(a) * r.uniform(0.6, 1.2)) for a in np.linspace(0, 2 * np.pi, 7)[:-1]]
        for ox in (-2 * N, 0, 2 * N):
            for oy in (-2 * N, 0, 2 * N):
                if -20 < x + ox < 2 * N + 20 and -20 < y + oy < 2 * N + 20:
                    d.polygon([(a + ox, b + oy) for a, b in pts], fill=c)
    cor = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    y, x = np.mgrid[0:N, 0:N] + 0.5
    j = np.minimum(np.abs((x % 512) - 256), np.abs((y % 512) - 256))
    junta = 1 - nivel(j, 1.6, 3.2)
    cor = mist(cor, hexa("#7C6A45"), 0.9 * junta)
    suj = nivel(G(112, 2.0, 1, 40), 0.45, 0.95)
    cor = cor * (1 - 0.30 * suj[..., None] * np.array([0.8, 1.0, 1.2]))
    return res(cor, normal_altura(-1.6 * junta + 5 * G(113, 2.8, 1, 9), 0.4), 0.26 + 0.34 * suj)


@material("Cardboard", 5)
def papelao():
    """Papelão com fibra e vinco."""
    y, x = np.mgrid[0:N, 0:N] / N
    cor = np.ones((N, N, 1)) * hexa("#AC8559") * (0.88 + 0.20 * G(121, 1.4, 3, 300, ax=5))[..., None]
    cor = cor * (1 - 0.05 * np.cos(x * 2 * np.pi * 64))[..., None] * (1 - 0.25 * nivel(G(122, 2.0, 1, 24), 0.55, 0.95))[..., None]
    return res(cor, normal_altura(0.5 * np.cos(x * 2 * np.pi * 64) + 4 * G(123, 2.2, 2, 40), 0.4), 0.90 + 0.08 * G(146, 1.4, 4, 200))


def recorta(nome, alvo, sat, gama=1.0):
    """Folhas de uma folha de fotos (CC0): [(rgba)] recortadas, com a cor puxada para alvo."""
    c, o = carrega(nome), carrega(nome, "Opacity")
    lab, n = nd.label(o > 0.5)
    out = []
    for i, s in enumerate(nd.find_objects(lab)):
        if (s[0].stop - s[0].start) * (s[1].stop - s[1].start) < 6000:
            continue
        m = (lab[s] == i + 1) * o[s]
        cc = tinge(c[s], alvo, gama, sat)
        out.append(Image.fromarray(np.dstack([u8(cc), u8(m)])))
    return out


def cola(tela, f, x, y, ang, esc, luz=1.0):
    """Cola uma folha (o cabo embaixo da foto) girada, com a base em x, y."""
    w, h = f.size
    f = f.resize((max(2, int(w * esc)), max(2, int(h * esc))), Image.LANCZOS)
    a = np.asarray(f).astype(float)
    a[..., :3] = np.clip(a[..., :3] * luz, 0, 255)
    f = Image.fromarray(a.astype(np.uint8))
    d = int(np.hypot(*f.size)) + 4
    q = Image.new("RGBA", (2 * d, 2 * d))
    q.paste(f, (d - f.size[0] // 2, d - f.size[1]))
    q = q.rotate(-ang, resample=Image.BICUBIC, center=(d, d))
    tela.alpha_composite(q, (int(x) - d, int(y) - d)) if x >= d and y >= d else tela.alpha_composite(q.crop((max(0, d - int(x)), max(0, d - int(y)), 2 * d, 2 * d)), (max(0, int(x) - d), max(0, int(y) - d)))


@material("Grass", 4, "Regular", 1024)
def folhagem():
    """Atlas 2x2 (alfa): galho de folha larga, galho escuro, galho de ipê-amarelo, moita de capim."""
    r = np.random.default_rng(131)
    H = N // 2
    tela = Image.new("RGBA", (N, N))
    f1, f2 = recorta("LeafSet024", hexa("#5E7542"), 0.22), recorta("LeafSet022", hexa("#4C633B"), 0.22)
    cap = recorta("Foliage001", hexa("#8E8A55"), 0.25)

    def galho(folhas, luz0, n, esc):
        q = Image.new("RGBA", (H, H))
        d = ImageDraw.Draw(q)
        ramos = []
        for k in range(7):
            a = np.radians(-90 + (k - 3) * 25 + r.uniform(-6, 6))
            L = r.uniform(150, 215)
            d.line([(H / 2, H - 20), (H / 2 + L * np.cos(a) * 1.05, H - 40 + L * np.sin(a) * 1.75)], fill=(84, 66, 48, 255), width=5)
            ramos.append((a, L))
        for i in range(n):
            a, L = ramos[r.integers(7)]
            t = r.uniform(0.18, 1.0) if i > n * 0.25 else r.uniform(0.7, 1.0)
            x, y = H / 2 + L * t * np.cos(a) * 1.05, H - 40 + L * t * np.sin(a) * 1.75
            cola(q, folhas[r.integers(len(folhas))], np.clip(x, 40, H - 40), np.clip(y, 60, H - 10), np.degrees(a) + 90 + r.uniform(-75, 75), esc * r.uniform(0.7, 1.15), luz0 * r.uniform(0.62, 1.25) * (0.75 + 0.35 * i / n))
        return q
    tela.paste(galho(f1, 1.0, 150, 0.30), (0, 0))
    tela.paste(galho(f2, 1.18, 150, 0.30), (H, 0))
    ip = galho(f1, 0.9, 34, 0.24)
    d = ImageDraw.Draw(ip)
    for _ in range(260):  # cachos amarelos
        a, t = np.radians(r.uniform(-168, -12)), r.uniform(0.25, 1.0)
        x, y, s = H / 2 + 218 * t * np.cos(a), H - 40 + 380 * t * np.sin(a), r.uniform(9, 17)
        k = r.uniform(0.72, 1.08)
        for j in range(5):
            b = j * 2 * np.pi / 5 + r.uniform(0, 1)
            d.ellipse((x + s * 0.7 * np.cos(b) - s * 0.62, y + s * 0.7 * np.sin(b) - s * 0.62, x + s * 0.7 * np.cos(b) + s * 0.62, y + s * 0.7 * np.sin(b) + s * 0.62),
                      fill=(int(min(255, 252 * k)), int(min(255, 208 * k)), int(52 * k), 255))
        d.ellipse((x - s * 0.3, y - s * 0.3, x + s * 0.3, y + s * 0.3), fill=(196, 120, 22, 255))
    tela.paste(ip, (0, H))
    q = Image.new("RGBA", (H, H))
    for i in range(95):
        cola(q, cap[r.integers(len(cap))], H / 2 + r.normal(0, 62), H - 4, r.normal(0, 26), r.uniform(0.38, 0.62), r.uniform(0.6, 1.25))
    tela.paste(q, (H, H))
    a = np.asarray(tela, float) / 255
    o = a[..., 3]
    w = nd.gaussian_filter(o, 10)[..., None]
    fundo = np.stack([nd.gaussian_filter(a[..., i] * o, 10) for i in range(3)], -1) / np.maximum(w, 1e-3)
    cor = mist(np.where(w > 0.002, fundo, hexa("#5A6A36")), a[..., :3], nivel(o, 0.3, 0.9))
    return res(cor, normal_altura(9 * desfoca(lum(cor) * o, 1.0), 0.5), 0.78 + 0.10 * G(143, 1.4, 4, 200), None, nivel(o, 0.35, 0.65))


@material("Grass", 4, "Regular", 512)
def palma():
    """Folha de coqueiro (alfa), do cabo (embaixo) à ponta."""
    r = np.random.default_rng(141)
    im = Image.new("RGBA", (N, N))
    d = ImageDraw.Draw(im)
    for i in range(150):
        t = i / 150
        y = N - 20 - t * (N - 60)
        L = 460 * np.sin(np.pi * min(1, t * 0.86 + 0.14)) ** 0.7
        for s in (-1, 1):
            a = np.radians(28 + 30 * t + r.uniform(-7, 7))
            x1, y1 = N / 2 + s * L * np.cos(a), y - L * np.sin(a) * 0.55 + r.uniform(0, 26)
            k = r.uniform(0.7, 1.15)
            c = (int(96 * k), int(118 * k), int(52 * k), 255) if r.random() > 0.12 else (int(150 * k), int(126 * k), int(70 * k), 255)
            m = np.array([N / 2 + s * 0.5 * L * np.cos(a), y - 0.5 * L * np.sin(a) * 0.55 - 16])
            d.polygon([(N / 2, y + 6), tuple(m + [0, -7]), (x1, y1), tuple(m + [0, 9]), (N / 2, y - 6)], fill=c)
    d.line([(N / 2, N), (N / 2, 40)], fill=(126, 118, 66, 255), width=13)
    a = np.asarray(im, float) / 255
    o = a[..., 3]
    w = nd.gaussian_filter(o, 8)[..., None]
    cor = mist(np.stack([nd.gaussian_filter(a[..., i] * o, 8) for i in range(3)], -1) / np.maximum(w, 1e-2), a[..., :3], nivel(o, 0.3, 0.9))
    return res(cor, normal_altura(8 * desfoca(lum(cor) * o, 1.2), 0.5), 0.70 + 0.10 * G(142, 1.4, 4, 200), None, nivel(o, 0.35, 0.65))


@material("SmoothPlastic", 36, "Organic")
def agua():
    """Água barrenta de enchente: ondinha do vento, veios mais claros e espuma em fio."""
    a, b, c = G(221, 2.0, 3, 60), G(222, 1.6, 12, 160, ay=2.6), G(223, 1.5, 6, 90, ax=1.8)
    cor = mist(np.ones((N, N, 3)) * hexa("#5E4935"), hexa("#86694A"), nivel(a, .28, .80))
    fio = nivel(np.abs(b - .5), .030, .004) * nivel(c, .50, .80)
    cor = mist(cor, hexa("#B9A98C"), .55 * fio)
    n = soma_normal(normal_altura(16 * b, .55), normal_altura(30 * a, .5))
    return res(cor, n, .10 + .16 * fio + .05 * c)


@material("Grass", 10, "Regular", 1024, sombra=False)
def lavoura():
    """Atlas 2x2 (alfa) do que cresce na roça: cana, milho, capim colonião e girassol. Cada quadro é uma moita de lado, do chão (embaixo) à ponta."""
    r = np.random.default_rng(211)
    H = N // 2
    E = 2                                              # desenha no dobro e reduz
    tela = Image.new("RGBA", (N, N))

    def tom(c, k):
        return tuple(int(min(255, max(0, v * k))) for v in c) + (255,)

    def folha(d, x, y, ang, L, larg, cai, c, k, n=16):
        """Folha comprida que sobe no ângulo ang e arqueia (cai): claro de um lado da nervura, escuro do outro."""
        P, a = [], np.radians(ang)
        for i in range(n + 1):
            P.append((x, y))
            t = i / n
            a += np.radians(cai) / n * (0.4 + 1.6 * t) * (1 if np.cos(np.radians(ang)) >= 0 else -1)
            x, y = x + L / n * np.cos(a), y - L / n * np.sin(a)
        P = np.array(P) * E
        T = np.gradient(P, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
        W = np.stack([-T[:, 1], T[:, 0]], 1)
        t = np.linspace(0, 1, n + 1)
        w = (larg * E / 2 * np.minimum(1, 6 * t + .35) * (1 - t ** 2.2) ** .8)[:, None]
        for s, kk in ((1, .82), (-1, 1.10)):
            d.polygon([tuple(q) for q in np.vstack([P, (P + s * W * w)[::-1]])], fill=tom(c, k * kk))
        d.line([tuple(q) for q in P], fill=tom(c, k * 1.28), width=max(1, int(larg * E * .09)))

    def quadro(planta, ox, oy, piso):
        q = Image.new("RGBA", (H * E, H * E))
        planta(q, ImageDraw.Draw(q))
        q = q.resize((H, H), Image.LANCZOS)
        a = np.asarray(q).astype(float)
        yy = np.linspace(0, 1, H)[:, None, None]
        a[..., :3] *= np.clip(1.10 - piso * np.clip((yy - .45) / .55, 0, 1) ** 1.4, .2, 1.2)   # escurece perto do chão
        tela.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), (ox, oy))

    def cana(q, d):
        for i in range(17):
            k = .50 + .60 * i / 16
            x = H * (.04 + .92 * ((i * .381966) % 1)) + r.uniform(-8, 8)
            top = r.uniform(.44, .60) * H
            inc = r.uniform(-14, 14)
            nos = int((H - top) / 24)
            for j in range(nos):
                y0, y1 = H - 24 * j, H - 24 * (j + 1)
                xa, xb = x + inc * j / nos, x + inc * (j + 1) / nos
                c = ((150, 140, 74), (128, 120, 66), (138, 104, 78))[(i + j) % 3 if i % 4 == 0 else i % 2]
                d.polygon([((xa - 5) * E, y0 * E), ((xa + 5) * E, y0 * E), ((xb + 4.6) * E, y1 * E), ((xb - 4.6) * E, y1 * E)], fill=tom(c, k))
                d.polygon([((xa - 5) * E, y0 * E), ((xa - 2.4) * E, y0 * E), ((xb - 2.2) * E, y1 * E), ((xb - 4.6) * E, y1 * E)], fill=tom(c, k * 1.24))
                d.rectangle(((xb - 6) * E, (y1 - 1.6) * E, (xb + 6) * E, (y1 + 1.6) * E), fill=tom((104, 92, 60), k))
            for j in range(3):                     # palha seca pendurada
                folha(d, x + inc * .5, H - (H - top) * r.uniform(.3, .8), r.choice([-60, 240]) + r.uniform(-14, 14), r.uniform(60, 120), 9, 22, (158, 132, 84), k * .92)
            for j in range(11):
                a = 90 + (j - 5) * 13 + r.uniform(-7, 7)
                folha(d, x + inc, top + r.uniform(0, 74), a, r.uniform(150, 240), r.uniform(12, 18), -r.uniform(55, 120), (94, 126, 58) if j % 4 else (134, 142, 70), k * r.uniform(.84, 1.14))

    def milho(q, d):
        for i in range(11):
            k = .52 + .58 * i / 10
            x = H * (.05 + .90 * ((i * .381966 + .2) % 1))
            top = r.uniform(.16, .27) * H
            d.polygon([((x - 5.4) * E, H * E), ((x + 5.4) * E, H * E), ((x + 2.6) * E, top * E), ((x - 2.6) * E, top * E)], fill=tom((132, 142, 76), k))
            for j in range(10):
                y = H - (H - top) * (.08 + .084 * j)
                s = 1 if (j + i) % 2 else -1
                folha(d, x, y, 90 - s * r.uniform(28, 46), r.uniform(130, 205) * (1 - .035 * j), r.uniform(17, 25), -r.uniform(80, 130), (112, 132, 62) if j > 1 else (166, 142, 84), k * r.uniform(.86, 1.12))
            for j in range(9):                     # pendão
                folha(d, x, top + 10, 90 + (j - 4) * 14, r.uniform(38, 64), 5, -18, (202, 172, 102), k)
            for s in ((1,) if i % 2 else (1, -1)):  # espiga na palha, com o cabelo
                y = H - (H - top) * r.uniform(.36, .52)
                e = Image.new("RGBA", (60 * E, 120 * E))
                g = ImageDraw.Draw(e)
                g.ellipse((18 * E, 18 * E, 42 * E, 100 * E), fill=tom((168, 174, 98), k))
                g.ellipse((20 * E, 20 * E, 31 * E, 98 * E), fill=tom((190, 194, 118), k))
                g.ellipse((26 * E, 22 * E, 39 * E, 62 * E), fill=tom((232, 184, 62), k))
                for m in range(7):
                    g.line([(30 * E, 24 * E), ((20 + 3.4 * m) * E, (4 + abs(m - 3) * 2) * E)], fill=tom((142, 78, 44), k), width=2 * E)
                e = e.rotate(-s * 24, resample=Image.BICUBIC, center=(30 * E, 100 * E))
                q.alpha_composite(e, (max(0, int((x - 30 + s * 6) * E)), int((y - 100) * E)))

    def colon(q, d):
        for i in range(210):
            k = .50 + .62 * i / 209
            x = H * .5 + r.normal(0, .19) * H
            c = ((158, 148, 84), (118, 132, 66), (186, 164, 104))[r.integers(3)]
            folha(d, np.clip(x, 14, H - 14), H + 4, 90 + (x - H / 2) / H * -46 + r.uniform(-15, 15), r.uniform(.34, .74) * H, r.uniform(6, 10), -r.uniform(20, 80), c, k * r.uniform(.84, 1.14))
        for i in range(22):                        # pendões de semente
            x = H * .5 + r.normal(0, .15) * H
            a = np.radians(90 + (H / 2 - x) / H * 50 + r.uniform(-7, 7))
            L = r.uniform(.70, .90) * H
            x1, y1 = x + L * np.cos(a), H - L * np.sin(a)
            d.line([(x * E, H * E), (x1 * E, y1 * E)], fill=tom((176, 156, 98), 1), width=2 * E)
            for j in range(26):
                t = r.uniform(.72, 1.0)
                px, py = x + L * t * np.cos(a), H - L * t * np.sin(a)
                b = a + r.choice([-1, 1]) * r.uniform(.3, .9)
                l = 34 * (1.15 - t) + 8
                d.line([(px * E, py * E), ((px + l * np.cos(b)) * E, (py - l * np.sin(b)) * E)], fill=tom((206, 172, 122), r.uniform(.8, 1.15)), width=3 * E)

    def girassol(q, d):
        flores = []
        for i in range(9):
            k = .55 + .52 * i / 8
            x = H * (.09 + .82 * ((i * .381966 + .1) % 1))
            top = H * (.16 + .20 * ((i * .618) % 1)) + 36
            d.line([(x * E, H * E), ((x + 4) * E, top * E)], fill=tom((106, 124, 60), k), width=9 * E)
            for j in range(7):
                y = H - (H - top) * (.10 + .125 * j)
                s = 1 if (j + i) % 2 else -1
                L, a = r.uniform(62, 96), np.radians(90 - s * r.uniform(62, 88))
                bx_, by = x + L * np.cos(a), y - L * np.sin(a) * .8 + 22
                m = np.array([(x + bx_) / 2, (y + by) / 2 - 10])
                t = np.array([bx_ - x, by - y]) / L
                nn = np.array([-t[1], t[0]]) * r.uniform(24, 34)
                for lado, kk in ((1, .82), (-1, 1.12)):
                    d.polygon([(x * E, y * E), tuple((m - t * 14 + lado * nn) * E), tuple((m + t * 16 + lado * nn * .8) * E), (bx_ * E, by * E)], fill=tom((88, 118, 52), k * kk * r.uniform(.9, 1.1)))
                d.line([(x * E, y * E), (bx_ * E, by * E)], fill=tom((132, 152, 78), k), width=2 * E)
            flores.append((x + 4, top, k))
        for x, y, k in flores:
            R = r.uniform(40, 52)
            gira = r.uniform(-.3, .3)
            for volta, (L, c) in enumerate(((1.0, (222, 150, 24)), (.90, (246, 190, 38)))):
                for j in range(20):
                    a = 2 * np.pi * (j + .5 * volta) / 20 + gira
                    u = np.array([np.cos(a), np.sin(a) * .94])
                    v = np.array([-u[1], u[0]]) * R * .15
                    o = np.array([x, y])
                    d.polygon([tuple((o + u * R * .3 - v * .6) * E), tuple((o + u * R * .72 * L - v) * E), tuple((o + u * R * L * 1.06) * E), tuple((o + u * R * .72 * L + v) * E), tuple((o + u * R * .3 + v * .6) * E)], fill=tom(c, k * r.uniform(.86, 1.10)))
            for f, c in ((.50, (84, 52, 24)), (.40, (112, 70, 30)), (.22, (66, 44, 22))):
                d.ellipse(((x - R * f) * E, (y - R * f * .94) * E, (x + R * f) * E, (y + R * f * .94) * E), fill=tom(c, k))
            for j in range(70):
                a, f = j * 2.39996, .46 * np.sqrt(j / 70)
                px, py = x + R * f * np.cos(a), y + R * f * np.sin(a) * .94
                d.ellipse(((px - 1.5) * E, (py - 1.5) * E, (px + 1.5) * E, (py + 1.5) * E), fill=tom((158, 108, 48), k * r.uniform(.6, 1.2)))
    quadro(cana, 0, 0, .55), quadro(milho, H, 0, .50), quadro(colon, 0, H, .45), quadro(girassol, H, H, .50)
    a = np.asarray(tela, float) / 255
    o = a[..., 3]
    w = nd.gaussian_filter(o, 10)[..., None]
    fundo = np.stack([nd.gaussian_filter(a[..., i] * o, 10) for i in range(3)], -1) / np.maximum(w, 1e-3)
    cor = mist(np.where(w > 0.002, fundo, hexa("#6A7040")), a[..., :3], nivel(o, 0.3, 0.9))
    cor = np.clip(cor * (.90 + .20 * G(212, 1.4, 6, 300))[..., None], 0, 1)
    return res(cor, normal_altura(8 * desfoca(lum(cor) * o, 1.0), 0.5), 0.80 + 0.10 * G(213, 1.4, 4, 200), None, nivel(o, 0.35, 0.65))


@material("Fabric", 5)
def palha():
    """Palha e capim seco prensados: milhares de talos dourados cruzados, quase todos no sentido do rolo."""
    r = np.random.default_rng(231)
    E = 2
    im, al = Image.new("RGB", (N * E, N * E), "#5E4622"), Image.new("L", (N * E, N * E), 0)
    d, da = ImageDraw.Draw(im), ImageDraw.Draw(al)
    tons = ["#B98F45", "#D9B565", "#E8CB82", "#C9A050", "#A67F3A", "#F0DA9C", "#8E6D33"]
    for k in range(5200):
        z = k / 5200                                                      # os de cima mais claros
        x, y, L, a = r.uniform(0, N), r.uniform(0, N), r.uniform(60, 260), r.normal(0, .34 if r.random() < .82 else 1.2)
        w = r.uniform(2.4, 5.2)
        c = np.asarray(hexa(tons[r.integers(len(tons))])).reshape(3) * (.55 + .5 * z) * r.uniform(.88, 1.1)
        c = tuple(int(255 * min(1, v)) for v in c)
        cur = r.uniform(-.05, .05)
        pts = [(x + L * s * np.cos(a) - L * cur * (4 * s * s - 1) * np.sin(a), y + L * s * np.sin(a) + L * cur * (4 * s * s - 1) * np.cos(a)) for s in (-.5, -.25, 0, .25, .5)]
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -L < x + ox < N + L and -L < y + oy < N + L:
                    q = [((u + ox) * E, (v + oy) * E) for u, v in pts]
                    s = [(u, v + w * .9) for u, v in q]
                    d.line(s, fill=tuple(int(v * .42) for v in c), width=int(w * E))
                    d.line(q, fill=c, width=int(w * E * .86))
                    d.line([(u, v - w * .35) for u, v in q], fill=tuple(min(255, int(v * 1.22)) for v in c), width=max(1, int(w * E * .22)))
                    da.line(q, fill=int(70 + 185 * z), width=int(w * E * .86))
    f = lambda i: np.asarray(i.resize((N, N), Image.LANCZOS), float) / 255
    cor, h = f(im), f(al)
    cor = cor * (.86 + .28 * G(232, 1.8, 1, 24))[..., None]
    return res(cor, normal_altura(5.0 * desfoca(h, .8), .6), .86)


@material("WoodPlanks", 5)
def tabua():
    """Tábua clara queimada de sol (cercas, celeiro, mesa de roça): a madeira velha do FACELESS clareada, para poder ser tingida."""
    f = lambda s: np.asarray(Image.open(os.path.join(SAIDA, f"madeira_velha_{s}.png")).convert("RGB" if s != "rugosidade" else "L").resize((N, N), Image.LANCZOS), float) / 255
    c = f("cor")
    l = lum(c)
    a, b = np.percentile(l, (1, 99))
    v = np.clip((l - a) / (b - a), 0, 1) ** .62                          # estica o claro e o escuro, clareia o meio
    cz = hexa("#5F4A36") * (1 - v[..., None]) + hexa("#EBD6B4") * v[..., None]
    cor = mist(cz, np.clip(c / max(1e-3, float(l.mean())) * .52, 0, 1), .30)
    cor = cor * (.90 + .20 * G(241, 1.6, 2, 40))[..., None]
    n = f("normal") * 2 - 1
    return res(cor, n, np.clip(f("rugosidade") * .9 + .1, 0, 1))


@material("Fabric", 8, lado=2048, unico=True)
def gente():
    """Folha dos sobreviventes: pele, rosto, cabelo e roupa (tools/materiais/gente.py)."""
    import gente as g
    return res(*g.atlas())


@material("SmoothPlastic", 8, unico=True)
def rostos():
    """Olhos e bocas dos sobreviventes, com transparência."""
    import gente as g
    c, n, r, a = g.rostos()
    return res(c, n, r, None, a)


def faz(ch):
    m = MATERIAIS[ch]
    r = m["f"]()
    lado = m["lado"]
    p = lambda s: os.path.join(SAIDA, f"{ch}_{s}.png")
    alfa = r["alfa"]
    grava(p("cor"), r["cor"] if alfa is None else np.dstack([r["cor"], alfa]), lado)
    grava(p("normal"), r["normal"] * 0.5 + 0.5, lado)
    grava(p("rugosidade"), r["rug"], min(lado, 512))
    if r["metal"] is not None:
        grava(p("metal"), np.clip(r["metal"], 0, 1), min(lado, 512))
    c = u8(r["cor"].mean((0, 1)))
    extra = dict(**({} if m["sombra"] else dict(sombra=False)), **(dict(unico=True) if m["unico"] else {}))
    return ch, dict(**extra, nome="LB_" + "".join(x.capitalize() for x in ch.split("_")), base=m["base"], studs=m["studs"], padrao=m["padrao"],
                    metal=r["metal"] is not None, alfa=alfa is not None, tom=[int(x) for x in c], rug=round(float(np.mean(r["rug"])), 2))


def herda():
    """Receitas dos materiais do FACELESS usados aqui (as fotos continuam lá; os ids vêm de materiais.json de lá)."""
    base = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../roblox-faceless/assets/materiais"))
    rec = json.load(open(os.path.join(base, "receitas.json")))
    out = {}
    for k in HERDADOS:
        out[k] = {**rec[k], "de": "faceless"}
        for s in ("cor", "normal", "rugosidade", "metal"):  # cópia local só para as fotos (fora do git)
            f, d = os.path.join(base, "tex", f"{k}_{s}.png"), os.path.join(SAIDA, f"{k}_{s}.png")
            if os.path.exists(f) and not os.path.exists(d):
                os.makedirs(SAIDA, exist_ok=True)
                os.symlink(f, d)
    return out


if __name__ == "__main__":
    alvo = sys.argv[1:] or list(MATERIAIS)
    rec = os.path.join(os.path.dirname(SAIDA), "receitas.json")
    os.makedirs(SAIDA, exist_ok=True)
    with mp.Pool(4) as pool:
        feito = dict(pool.imap_unordered(faz, alvo))
    velho = json.load(open(rec)) if os.path.exists(rec) else {}
    velho.update(feito)
    velho.update(herda())
    json.dump(dict(sorted(velho.items())), open(rec, "w"), indent=1, ensure_ascii=False)
    print(len(feito), "materiais ->", SAIDA)
