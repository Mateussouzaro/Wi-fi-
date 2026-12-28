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


def material(base, studs, padrao="Regular", lado=1024):
    def deco(f):
        MATERIAIS[f.__name__] = dict(f=f, base=base, studs=studs, padrao=padrao, lado=lado)
        return f
    return deco


def res(cor, normal, rug, metal=None, alfa=None):
    return dict(cor=np.clip(cor, 0, 1), normal=normal, rug=np.clip(rug, 0.04, 1) * np.ones((N, N)), metal=metal, alfa=alfa)


G = lambda *a, **k: ruido(*a, **k)


@material("Asphalt", 20)
def asfalto():
    """Asfalto gasto de cidade: remendo mais escuro, trinca, areia no canto e poças rasas do começo da chuva."""
    c, d = carrega("asphalt_02"), carrega("Asphalt031")
    l = lum(c) / lum(c).mean()
    g = lum(d) / lum(d).mean()
    cor = hexa("#56565A")[None, None] * (l ** 1.15 * g ** 0.6)[..., None]
    rem = nivel(G(11, 2.4, 1, 5), 0.60, 0.63)
    cor = mist(cor, cor * 0.86, rem)
    cor = mist(cor, hexa("#7A7266"), 0.22 * nivel(G(12, 1.8, 2, 60), 0.55, 0.95))
    poca = nivel(G(13, 2.8, 1, 9), 0.66, 0.74)
    cor = mist(cor, cor * 0.66, poca)
    n = soma_normal(vetor(carrega("asphalt_02", "NormalGL")), forca_normal(vetor(carrega("Asphalt031", "NormalGL")), 0.8), 1.0)
    n = mist(n, np.array([0, 0, 1.0]), 0.88 * poca)
    n = n / np.linalg.norm(n, axis=-1, keepdims=True)
    return res(cor, n, mist(0.80 + 0.10 * g, 0.13, poca) - 0.10 * rem * (1 - poca))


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
    cor = tinge(c, hexa("#A8634A"), 1.05, 0.10)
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


@material("Ground", 16, "Organic")
def terra():
    """Terra vermelha do interior, com pedrisco e capim ralo."""
    c = carrega("red_dirt_mud_01")
    cor = tinge(c, hexa("#84583F"), 1.1, 0.12)
    g = carrega("brown_mud_leaves_01")
    m = nivel(G(71, 2.2, 1, 24), 0.55, 0.80)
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
    tela.paste(galho(f2, 1.0, 150, 0.30), (H, 0))
    ip = galho(f1, 0.9, 34, 0.24)
    d = ImageDraw.Draw(ip)
    for _ in range(260):  # cachos amarelos
        a, t = np.radians(r.uniform(-168, -12)), r.uniform(0.25, 1.0)
        x, y, s = H / 2 + 218 * t * np.cos(a), H - 40 + 380 * t * np.sin(a), r.uniform(9, 17)
        k = r.uniform(0.72, 1.08)
        for j in range(5):
            b = j * 2 * np.pi / 5 + r.uniform(0, 1)
            d.ellipse((x + s * 0.7 * np.cos(b) - s * 0.62, y + s * 0.7 * np.sin(b) - s * 0.62, x + s * 0.7 * np.cos(b) + s * 0.62, y + s * 0.7 * np.sin(b) + s * 0.62),
                      fill=(int(min(255, 240 * k)), int(188 * k), int(46 * k), 255))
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
    return ch, dict(nome="LB_" + "".join(x.capitalize() for x in ch.split("_")), base=m["base"], studs=m["studs"], padrao=m["padrao"],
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
