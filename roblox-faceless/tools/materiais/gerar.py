#!/usr/bin/env python3
"""Biblioteca de materiais PBR do Hotel Blackwood.

FACELESS_FONTES=<pasta das fontes CC0> python3 -I tools/materiais/gerar.py [chave ...]
Gera assets/materiais/tex/<chave>_{cor,normal,rugosidade[,metal]}.png e assets/materiais/receitas.json.
Cada função devolve um dict: cor, normal (vetores), rug, metal?, studs, base, padrao, lado (px finais).
"""
import json
import multiprocessing as mp
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import padroes as pd
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from base import *

MATERIAIS = {}


def material(base, studs, padrao="Regular", lado=1024):
    def deco(f):
        MATERIAIS[f.__name__] = dict(f=f, base=base, studs=studs, padrao=padrao, lado=lado)
        return f
    return deco


def res(cor, normal, rug, metal=None):
    return dict(cor=np.clip(cor, 0, 1), normal=normal, rug=np.clip(rug, 0.04, 1), metal=metal)


# ------------------------------------------------------------------------------------------------ papéis de parede
def papel(fundo, tinta, desenho, seed, mofo=0.45, gasto=0.55, brilho=0.42, relevo=1.0, emenda=True, tons=()):
    """Papel de parede velho: fibra real, desenho impresso em relevo e gasto, emendas a cada meia largura, mofo discreto."""
    fibra = carrega("Wallpaper001C")
    velho = lum(carrega("decrepit_wallpaper"))
    velho = velho / velho.mean()
    mancha = ruido(seed, 1.8, 3, 60)
    cor = np.asarray(hexa(fundo))[None, None] * np.ones((N, N, 1))
    cor = cor * (0.90 + 0.20 * ruido(seed + 1, 1.6, 2, 200)[..., None]) * (0.55 + 0.45 * np.clip(velho, 0.4, 1.6))[..., None]
    for m, h in tons:
        cor = mist(cor, cor * 0.35 + hexa(h) * 0.65 * np.clip(velho, 0.5, 1.4)[..., None], m)
    risco = 1 - nivel(lum(fibra), 0.78, 0.90)  # riscos claros da fibra = papel raspado
    vida = np.clip(1 - gasto * nivel(ruido(seed + 2, 1.9, 2, 256), 0.35, 0.85) - 0.55 * risco, 0.12, 1)
    ouro = hexa(tinta)[None, None] * (0.80 + 0.35 * ruido(seed + 3, 1.2, 6, 400))[..., None]
    cor = mist(cor, ouro, desenho * vida)
    cor = mist(cor, cor * 0.35 + np.array([0.52, 0.45, 0.36]) * 0.65, risco * 0.55)
    # umidade: escurece e amarela; mofo da foto com cor esverdeada
    um = nivel(mancha, 0.58, 0.95)
    cor = cor * (1 - 0.34 * um[..., None] * np.array([0.75, 1.0, 1.25]))
    mf = (1 - nivel(lum(carrega("Wallpaper002C")), 0.55, 0.86)) * nivel(ruido(seed + 4, 1.8, 3, 30), 0.52, 0.95) * mofo
    cor = mist(cor, np.array([0.115, 0.115, 0.085]), mf)
    h = desfoca(desenho * vida, 1.1) * 2.6 * relevo + ruido(seed + 5, 1.0, 20, 512) * 0.5 + 1.8 * desfoca(risco, 1.2) * -1
    rug = 0.82 - 0.05 * um - (0.82 - brilho) * desenho * vida + 0.12 * mf + 0.06 * (ruido(seed + 6, 1.5, 4, 300) - 0.5)
    if emenda:
        x = np.arange(N)
        for x0 in (0, N // 2):
            d = np.abs((x - x0 + N / 2) % N - N / 2)[None] + 1.2 * (ruido(seed + 7 + x0, 2.2, 2, 40) - 0.5)
            s = 1 - nivel(d, 0.6, 2.4)
            aba = np.clip(1 - ((x - x0) % N)[None] / 9.0, 0, 1)
            cor = cor * (1 - 0.45 * s)[..., None]
            h = h - 2.2 * s + 1.1 * aba
    n = soma_normal(normal_altura(h, 0.55), vetor(carrega("Wallpaper001C", "NormalGL")), 0.9)
    return res(cor, n, rug)


@material("Plaster", 5)
def papel_vinho():
    return papel("#551C25", "#A5834A", pd.papel_vinho(), 11, mofo=0.40, gasto=0.62)


@material("Plaster", 5)
def papel_saguao():
    return papel("#7C6846", "#4A3624", pd.damasco(), 21, mofo=0.38, gasto=0.50, brilho=0.60)


@material("Plaster", 5)
def papel_quarto():
    f, c, s = pd.raminhos()
    return papel("#CBBBA2", "#A46A62", f, 31, mofo=0.42, gasto=0.55, brilho=0.70, relevo=0.5, tons=((c, "#6F7558"), (s * 0.7, "#9A8567")))


@material("Plaster", 5)
def papel_escritorio():
    a, f, c = pd.listras()
    return papel("#4A5540", "#A08A55", np.maximum(f * 0.9, c * 0.8), 41, mofo=0.40, gasto=0.55, tons=((a, "#33402F"),))


# ------------------------------------------------------------------------------------------------ rebocos e alvenaria
@material("Plaster", 5, "Organic")
def reboco():
    c = carrega("PaintedPlaster017")
    k = carrega("PaintedPlaster015")
    cor = tinge(c, hexa("#B5A588"), 1.6)
    furo = nivel(lum(k), 0.52, 0.36) * nivel(ruido(51, 2.0, 2, 30), 0.45, 0.7)
    cor = mist(cor, tinge(k, hexa("#7D6B52"), 1.1), furo)
    um = nivel(ruido(52, 1.9, 3, 60, ay=1.7), 0.55, 0.95)
    cor = cor * (1 - 0.32 * um[..., None] * np.array([0.7, 0.95, 1.3])) * (0.86 + 0.28 * ruido(53, 1.4, 3, 300))[..., None]
    n = soma_normal(vetor(carrega("PaintedPlaster017", "NormalGL")), vetor(carrega("PaintedPlaster015", "NormalGL")), 0.8)
    return res(cor, n, 0.86 + 0.08 * (ruido(54) - 0.5))


@material("Plaster", 5, "Organic")
def reboco_podre():
    k = carrega("PaintedPlaster016")
    s = carrega("cracked_concrete_wall")
    caiado = nivel(np.abs(k[..., 0] - k[..., 2]), 0.16, 0.07) * nivel(lum(k), 0.42, 0.58)
    inteiro = nivel(ruido(63, 1.5, 2, 9) + 0.16 * (ruido(64, 1.6, 12, 90) - 0.5), 0.46, 0.50)  # onde o reboco resiste: poucas falhas grandes, sem virar camuflagem
    caiado = np.maximum(caiado, inteiro)
    tij = mist(k, lum(k)[..., None] * np.ones(3), 0.30) * np.array([1.00, 0.84, 0.74]) + 0.045
    cor = mist(tij, tinge(s, hexa("#9C8E74"), 0.9), caiado)
    beira = np.clip(desfoca(caiado, 5) - caiado, 0, 1)  # sombra do degrau sobre o tijolo
    cor = cor * (1 - 0.55 * beira - 0.34 * nivel(ruido(61, 1.8, 3, 60), 0.5, 1.0))[..., None]
    nt, nr = forca_normal(vetor(carrega("PaintedPlaster016", "NormalGL")), 1.15), vetor(carrega("cracked_concrete_wall", "NormalGL"))
    n = mist(soma_normal(nt, nr, 0.35), nr, inteiro)
    n = soma_normal(n / np.linalg.norm(n, axis=-1, keepdims=True), normal_altura(1.6 * desfoca(caiado, 1.5), 0.6), 0.8)
    return res(cor, n, 0.90 + 0.08 * (ruido(62) - 0.5))


def azulejo(alvo, seed, quebra):
    a, d = carrega("Tiles133A"), carrega("Tiles133D")
    rej = 1 - nivel(carrega("Tiles133A", "Displacement"), 0.25, 0.6)
    faltando = nivel(lum(d), 0.62, 0.42) * nivel(ruido(seed, 2.4, 1, 10), quebra, quebra + 0.06)
    faltando = np.maximum(faltando, 0)
    por_peca = np.kron(np.random.default_rng(seed).uniform(0.86, 1.10, (12, 12)), np.ones((86, 86)))[:N, :N]
    cor = np.asarray(hexa(alvo))[None, None] * (0.72 + 0.28 * lum(a) / lum(a).mean())[..., None] * por_peca[..., None]
    encardido = nivel(ruido(seed + 1, 2.0, 1, 90, ay=1.8), 0.42, 0.95)
    borda = desfoca(rej, 5)
    cor = cor * (1 - np.clip(0.62 * encardido * (0.35 + 1.6 * borda), 0, 0.8)[..., None] * np.array([0.72, 0.92, 1.12]))
    cor = mist(cor, np.array([0.20, 0.175, 0.14]) * (0.7 + 0.6 * ruido(seed + 2, 1.2, 8, 400))[..., None], np.clip(rej * 1.1, 0, 1))
    cor = mist(cor, d * np.array([0.72, 0.66, 0.58]), faltando)
    craq = np.abs(ruido(seed + 3, 1.3, 6, 90) - 0.5)
    fio = (1 - nivel(craq, 0.002, 0.012)) * nivel(ruido(seed + 4, 2.2, 1, 14), 0.60, 0.8) * (1 - rej)
    cor = cor * (1 - 0.55 * fio)[..., None]
    n = soma_normal(vetor(carrega("Tiles133A", "NormalGL")), normal_altura(-1.4 * fio + 0.5 * ruido(seed + 5, 2.0, 2, 30), 0.5))
    nd_ = vetor(carrega("Tiles133D", "NormalGL"))
    n = mist(n, nd_, faltando)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rug = 0.17 + 0.34 * encardido + 0.20 * borda + 0.10 * ruido(seed + 6, 1.4, 5, 300)
    rug = mist(mist(rug, 0.88, rej), 0.90, faltando)
    return res(cor, n, rug)


@material("CeramicTiles", 5)
def azulejo_branco():
    return azulejo("#CFC8B4", 71, 0.80)


@material("CeramicTiles", 5)
def azulejo_verde():
    return azulejo("#5F7E6E", 81, 0.78)


@material("Concrete", 5)
def bloco_pintado():
    """Bloco de concreto 1,25 x 0,625 stud, tinta cinza-esverdeada descascando."""
    bw, bh = N / 4, N / 8
    y, x = np.mgrid[0:N, 0:N] + 0.5
    lin = np.floor(y / bh).astype(int)
    xx = (x + (lin % 2) * bw / 2) % N
    dx = np.minimum(xx % bw, bw - xx % bw)
    dy = np.minimum(y % bh, bh - y % bh)
    r = 7
    d = np.where((dx < r) & (dy < r), r - np.hypot(r - dx, r - dy), np.minimum(dx, dy))
    d = d + 2.2 * (ruido(91, 1.4, 8, 200) - 0.5)
    face = nivel(d, 2.5, 7.0)
    bid = (np.floor(xx / bw).astype(int) + 4 * lin)
    v = np.random.default_rng(92).uniform(0.88, 1.08, 40)[bid]
    c = carrega("dirty_concrete")
    cru = tinge(c, hexa("#8C867A"), 1.1) * (0.6 + 0.4 * face)[..., None]
    tinta = np.asarray(hexa("#8E9484"))[None, None] * v[..., None] * (0.9 + 0.2 * ruido(93, 1.3, 4, 300))[..., None]
    casca = nivel(lum(carrega("PaintedPlaster015")), 0.50, 0.34)
    casca = np.maximum(casca * nivel(ruido(94, 2.2, 1, 20), 0.35, 0.6), nivel(ruido(95, 1.6, 4, 160), 0.80, 0.86) * 0.9)
    cor = mist(tinta, cru, casca)
    cor = cor * (0.52 + 0.48 * face)[..., None]
    suj = nivel(ruido(96, 1.8, 3, 80, ay=2.2), 0.45, 0.95)
    cor = cor * (1 - 0.42 * suj[..., None] * np.array([0.8, 0.95, 1.15]))
    h = 7.5 * nivel(d, 0.5, 6.5) - 1.6 * casca + 1.6 * ruido(97, 0.9, 30, 512) + 0.7 * ruido(98, 0.6, 90, 512)
    n = soma_normal(normal_altura(h, 0.55), forca_normal(vetor(carrega("dirty_concrete", "NormalGL")), 0.5))
    return res(cor, n, mist(0.62 + 0.12 * suj, 0.92, casca) + 0.06 * (1 - face))


@material("Brick", 5)
def tijolo():
    c = carrega("Bricks097")
    cor = c * np.array([0.60, 0.50, 0.46]) + 0.02
    ful = nivel(ruido(101, 1.8, 3, 60), 0.42, 1.0)
    cor = cor * (1 - 0.58 * ful)[..., None]
    sal = nivel(ruido(102, 1.8, 2, 120), 0.72, 0.95) * 0.35
    cor = mist(cor, np.array([0.55, 0.53, 0.48]), sal)
    return res(cor, vetor(carrega("Bricks097", "NormalGL")), 0.72 + 0.22 * carrega("Bricks097", "Roughness"))


@material("Concrete", 10, "Organic")
def concreto():
    c = carrega("dirty_concrete")
    cor = tinge(c, hexa("#7B7770"), 0.85) * (0.82 + 0.36 * ruido(111, 2.0, 1, 200))[..., None]
    esc = nivel(ruido(112, 2.0, 2, 90, ay=5.0), 0.55, 0.98)
    cor = cor * (1 - 0.35 * esc[..., None] * np.array([0.85, 1.0, 1.1]))
    return res(cor, vetor(carrega("dirty_concrete", "NormalGL")), np.clip(carrega("dirty_concrete", "Roughness") * 0.35 + 0.58, 0, 1))


# ------------------------------------------------------------------------------------------------ pisos
def felpa(cor, seed, h_desenho=0, gasto=0.4):
    f = carrega("Carpet012")
    l = lum(f)
    l = np.clip(l / l.mean(), 0.3, 2.0)
    cor = cor * (0.42 + 0.58 * l)[..., None]
    g = nivel(ruido(seed, 1.7, 3, 60), 0.45, 1.0) * gasto
    cor = mist(cor, np.array([0.20, 0.165, 0.125]) * (0.5 + 0.5 * l)[..., None], g)
    n = soma_normal(forca_normal(vetor(carrega("Carpet012", "NormalGL")), 1.1), normal_altura(h_desenho * 1.0 + 2.0 * ruido(seed + 1, 2.6, 1, 16) if np.ndim(h_desenho) else 2.0 * ruido(seed + 1, 2.6, 1, 16), 0.5))
    return cor, n, 0.94 - 0.05 * g


@material("Carpet", 5)
def carpete_vinho():
    F, K, D = pd.carpete()
    F, K, D = (desfoca(pd.tecido_pontos(np.pad(m, ((0, 0), (0, 0))), 4), 0.7) for m in (F, K, D))
    F, K, D = (np.pad(m, ((0, N - m.shape[0]), (0, N - m.shape[1])), mode="wrap") for m in (F, K, D))
    c = np.ones((N, N, 1)) * hexa("#5A1C24")
    c = mist(c, hexa("#3E4A33"), F * 0.92)
    c = mist(c, hexa("#A08244"), np.clip(K + D, 0, 1) * 0.92)
    cor, n, r = felpa(c, 121, desfoca(np.clip(F + K, 0, 1), 1.5) * 1.6, 0.50)
    return res(cor, n, r)


@material("Carpet", 5, "Organic")
def carpete_quarto():
    c = np.ones((N, N, 1)) * hexa("#5B6350") * (0.8 + 0.4 * ruido(131, 1.8, 1, 90))[..., None]
    cor, n, r = felpa(c, 132, gasto=0.65)
    return res(cor, n, r)


@material("Carpet", 5)
def passadeira():
    """Passadeira de 5 studs de largura: U cruza a peça inteira, V repete a cada 5 studs."""
    x = (np.arange(N) + 0.5)[None].repeat(N, 0)
    b = np.minimum(x, N - x)
    d, u = malha_ogiva(2, 2)
    m = np.maximum(linha(d, 4.0), 0.6 * linha(np.abs(d) - 14, 1.6))
    e = emblema(236)
    for i in range(3):
        for j in range(2):
            carimba(m, e, 512 * i, 512 * j)
            carimba(m, e, 256 + 512 * (i % 2), 256 + 512 * j)
    campo = nivel(b, 118, 121)
    c = np.ones((N, N, 1)) * hexa("#651D27")
    c = mist(c, hexa("#A98746"), m * campo * 0.92)
    faixa = (1 - campo) * nivel(b, 20, 22)
    c = mist(c, hexa("#2A1D18"), faixa)
    y = (np.arange(N) + 0.5)[:, None].repeat(N, 1)
    f = np.zeros((N, N))
    for k in range(8):
        for lado in (0, 1):
            carimba(f, pd.selo_folha(84, 31, ang=np.radians(58 if (k + lado) % 2 else 122)), 70 if lado == 0 else N - 70, (k + 0.5) * 128)
    c = mist(c, hexa("#8E7440"), f * faixa * 0.95)
    for q in (22, 112, 120):
        c = mist(c, hexa("#A98746"), (1 - nivel(np.abs(b - q), 2.0, 3.4)) * 0.95)
    c = mist(c, hexa("#4E1620"), 1 - nivel(b, 18, 21))
    trilha = np.exp(-((x - N / 2) / 210) ** 2)  # gasta no meio, onde se pisa
    cor, n, r = felpa(c, 141, desfoca(np.clip(m * campo + f * faixa, 0, 1), 1.5) * 1.6, 0.40)
    cor = mist(cor, np.array([0.21, 0.165, 0.13]) * (0.5 + 0.5 * lum(cor) / lum(cor).mean())[..., None], trilha * 0.38 * (0.5 + 0.8 * ruido(143, 1.8, 2, 80)))
    return res(cor, n, r)


@material("WoodPlanks", 5)
def taco():
    c = carrega("WoodFloor014")
    cor = tinge(c, hexa("#5E3C26"), 1.25, 0.25)
    gasto = nivel(ruido(151, 2.0, 1, 80), 0.45, 0.95)
    cor = mist(cor, tinge(c, hexa("#6B5A48"), 1.0), gasto * 0.75)
    risco = nivel(ruido(152, 0.9, 10, 500, ax=0.10), 0.80, 0.95) * 0.5 + nivel(ruido(153, 0.9, 10, 500, ay=0.10), 0.84, 0.96) * 0.4
    cor = cor * (1 - 0.35 * risco[..., None]) * (0.78 + 0.32 * ruido(154, 1.7, 2, 200))[..., None]
    n = soma_normal(forca_normal(vetor(carrega("WoodFloor014", "NormalGL")), 1.4), normal_altura(-risco, 0.5))
    rug = 0.30 + 0.42 * gasto + 0.16 * risco + 0.16 * ruido(155, 1.5, 3, 260)
    return res(cor, n, rug)


@material("Marble", 5)
def ladrilho_saguao():
    """Xadrez em losango de mármore preto e marfim (peça de 0,88 stud), pedras variadas, juntas e lascas."""
    P = N / 4  # período do losango
    y, x = np.mgrid[0:N, 0:N] + 0.5
    a, b = (x + y) / P, (x - y) / P
    ia, ib = np.floor(a).astype(int), np.floor(b).astype(int)
    fa, fb = a - ia, b - ib
    d = np.minimum(np.minimum(fa, 1 - fa), np.minimum(fb, 1 - fb)) * P / np.sqrt(2)
    preto = (ia + ib) % 2 == 0
    r = np.random.default_rng(161)
    # id estável com volta: (ia, ib) ~ (ia+4, ib+4) ~ (ia+4, ib-4)
    ident = ((ia % 8) * 8 + (ib % 8))
    canon = {}
    mapa = np.zeros(64, int)
    for i in range(8):
        for j in range(8):
            k = min((((i + 4 * p) % 8) * 8 + ((j + 4 * q) % 8)) for p in (0, 1) for q in (0, 1) if (p + q) % 2 == 0)
            mapa[i * 8 + j] = canon.setdefault(k, len(canon))
    t = mapa[ident]
    M = {}
    for nome in ("Marble016", "Marble014"):
        M[nome] = carrega(nome)
    oy, ox = r.integers(0, N, 80)[t], r.integers(0, N, 80)[t]
    iy, ix = (y.astype(int) + oy) % N, (x.astype(int) + ox) % N
    cp = M["Marble016"][iy, ix] * 0.62 + 0.012
    cm = tinge(M["Marble014"], hexa("#BBB2A0"), 1.2, 0.4)[iy, ix]
    cor = np.where(preto[..., None], cp, cm) * r.uniform(0.86, 1.08, 80)[t][..., None]
    junta = 1 - nivel(d + 1.6 * (ruido(162, 1.0, 20, 300) - 0.5), 1.6, 3.4)
    lasca = nivel(ruido(163, 1.5, 6, 140), 0.72, 0.80) * (1 - nivel(d, 5, 17))
    craq = (1 - nivel(np.abs(ruido(164, 1.35, 3, 80) - 0.5), 0.0015, 0.008)) * nivel(ruido(165, 2.3, 1, 9), 0.62, 0.78)
    suj = nivel(ruido(166, 1.9, 1, 120), 0.35, 0.95)
    cor = cor * (1 - 0.5 * suj[..., None] * np.array([0.80, 0.88, 0.98]))
    cor = mist(cor, np.array([0.085, 0.07, 0.055]), np.clip(junta + 0.75 * craq, 0, 1))
    cor = mist(cor, np.array([0.34, 0.30, 0.25]), lasca * 0.8)
    inc = r.normal(0, 0.012, (80, 2))[t]  # cada pedra assentada um pouco torta: o reflexo quebra
    h = -3.2 * junta - 2.4 * lasca - 1.6 * craq + 0.35 * ruido(167, 1.6, 3, 200)
    n = normal_altura(desfoca(h, 0.7), 0.6)
    n[..., :2] += inc
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rug = 0.16 + 0.40 * suj + 0.12 * ruido(168, 1.4, 4, 300)
    rug = np.maximum(rug, 0.88 * np.clip(junta + lasca + craq, 0, 1))
    return res(cor, n, rug)


@material("CeramicTiles", 5)
def ladrilho_banheiro():
    """Octógonos brancos com ponto preto (piso de banheiro antigo)."""
    P = N / 16
    y, x = np.mgrid[0:N, 0:N] + 0.5
    u, v = np.abs((x + P / 2) % P - P / 2), np.abs((y + P / 2) % P - P / 2)  # distância ao centro do ponto
    ponto = (u + v) / np.sqrt(2)
    dp = P * 0.215 - ponto
    borda = np.minimum(np.minimum(u, v), 99)
    doct = np.minimum(borda, ponto - P * 0.215)
    ident = (np.floor(x / P).astype(int) % 16) * 16 + np.floor(y / P).astype(int) % 16
    r = np.random.default_rng(171)
    tom = r.uniform(0.80, 1.06, 256)[ident]
    falta_o = (r.random(256) < 0.018)[ident]
    cor = hexa("#C6BEA8")[None, None] * tom[..., None]
    preto = nivel(dp, -0.6, 0.6)
    cor = mist(cor, np.array([0.05, 0.05, 0.05]), preto)
    junta = np.where(dp > 0, 1 - nivel(dp, 1.0, 2.6), 1 - nivel(doct, 1.0, 2.6))
    falta = falta_o * (1 - preto)
    suj = nivel(ruido(172, 2.0, 1, 90), 0.35, 0.95)
    cor = cor * (1 - 0.55 * suj[..., None] * np.array([0.65, 0.88, 1.15]))
    cor = mist(cor, np.array([0.13, 0.11, 0.085]) * (0.6 + 0.8 * ruido(173, 1.0, 20, 500))[..., None], np.maximum(junta, falta))
    h = 3.0 * np.minimum(1 - junta, 1 - falta) + 0.3 * ruido(174, 1.6, 4, 200)
    n = normal_altura(desfoca(h, 1.1), 0.55)
    rug = mist(0.24 + 0.38 * suj + 0.08 * ruido(175), 0.9, np.maximum(junta, falta))
    return res(cor, n, rug)


@material("CeramicTiles", 5)
def lajota():
    c = carrega("worn_tile_floor")
    cor = tinge(c, hexa("#83795F"), 0.72, 0.35)
    cor = cor * (0.78 + 0.40 * ruido(181, 1.8, 1, 150))[..., None]
    return res(cor, vetor(carrega("worn_tile_floor", "NormalGL")), np.clip(carrega("worn_tile_floor", "Roughness") * 0.75 + 0.08, 0.2, 0.95))


@material("Concrete", 10, "Organic")
def cimento():
    c = carrega("concrete_floor_worn_001")
    cor = tinge(c, hexa("#77736A"), 1.5) * (0.78 + 0.44 * ruido(191, 1.9, 1, 260))[..., None]
    oleo = 0.45 * nivel(ruido(192, 1.7, 4, 60), 0.62, 1.0)
    cor = cor * (1 - 0.62 * oleo)[..., None]
    craq = (1 - nivel(np.abs(ruido(193, 1.5, 2, 70) - 0.5), 0.0012, 0.006)) * nivel(ruido(194, 2.2, 1, 7), 0.5, 0.7)
    cor = cor * (1 - 0.7 * craq)[..., None]
    n = soma_normal(vetor(carrega("concrete_floor_worn_001", "NormalGL")), normal_altura(-2.0 * craq + 0.8 * ruido(195, 0.9, 40, 512), 0.5))
    return res(cor, n, 0.80 - 0.42 * oleo + 0.10 * (ruido(196) - 0.5))


@material("DiamondPlate", 5)
def chapa_xadrez():
    c = carrega("metal_plate")
    cor = tinge(c, hexa("#4E4B45"), 0.85, 0.30)
    fer = nivel(ruido(201, 1.5, 5, 200), 0.62, 0.95)
    cor = mist(cor, tinge(carrega("Rust009"), hexa("#5C3219"), 0.9), fer * 0.8)
    met = 0.92 * (1 - 0.8 * fer)
    return res(cor, vetor(carrega("metal_plate", "NormalGL")), 0.36 + 0.42 * fer + 0.14 * ruido(202, 1.5, 4, 300), met)


# ------------------------------------------------------------------------------------------------ tetos
@material("Plaster", 5, "Organic")
def teto_gesso():
    c = carrega("ceiling_interior")
    cor = tinge(c, hexa("#9C907A"), 2.2) * (0.84 + 0.30 * ruido(211, 1.8, 1, 200))[..., None]
    m = ruido(212, 2.4, 2, 26)
    anel = np.exp(-((m - 0.74) / 0.022) ** 2) + 0.35 * nivel(m, 0.72, 0.80)
    cor = cor * (1 - 0.48 * np.clip(anel, 0, 1)[..., None] * np.array([0.55, 0.82, 1.15]))
    return res(cor, forca_normal(vetor(carrega("ceiling_interior", "NormalGL")), 1.2), 0.93 + 0 * m)


@material("Wood", 10)
def teto_madeira():
    c = carrega("dark_paneled_wood")
    cor = tinge(c, hexa("#47352A"), 0.85, 0.15) * (0.75 + 0.45 * ruido(221, 1.8, 1, 200))[..., None]
    ao = carrega("dark_paneled_wood", "AmbientOcclusion")
    return res(cor * (0.35 + 0.65 * ao)[..., None], vetor(carrega("dark_paneled_wood", "NormalGL")), np.clip(carrega("dark_paneled_wood", "Roughness") * 0.8 + 0.18, 0.25, 0.95))


@material("Metal", 5)
def teto_ondulado():
    c = carrega("worn_corrugated_iron")
    fer = nivel(ruido(231, 2.0, 1, 120, ay=2.5), 0.45, 0.85)
    cor = mist(tinge(c, hexa("#6B6C6A"), 1.1, 0.3), tinge(carrega("Rust009"), hexa("#54301B"), 0.9), fer * 0.8)
    return res(cor, vetor(carrega("worn_corrugated_iron", "NormalGL")), 0.42 + 0.42 * fer, 0.85 * (1 - 0.85 * fer))


# ------------------------------------------------------------------------------------------------ peças
def polir(cor, seed, forca=0.3):
    return cor * (1 - forca * nivel(ruido(seed, 1.5, 4, 160), 0.4, 1.0))[..., None]


@material("Wood", 4)
def mogno():
    c = carrega("wood_table_worn")
    f = carrega("Wood067")
    cor = tinge(c, hexa("#48352A"), 1.05, 0.06) * (0.62 + 0.38 * np.clip(lum(f) / lum(f).mean(), 0.3, 2.0))[..., None]
    fosco = nivel(ruido(241, 1.6, 4, 200), 0.45, 1.0)
    cor = mist(cor, cor * 0.60 + np.array([0.165, 0.130, 0.105]) * 0.40, fosco * 0.35)
    rug = np.clip(carrega("wood_table_worn", "Roughness") * 0.55 + 0.12 + 0.28 * fosco, 0.2, 0.9)
    n = soma_normal(vetor(carrega("wood_table_worn", "NormalGL")), vetor(carrega("Wood067", "NormalGL")), 0.8)
    return res(cor, n, rug)


@material("WoodPlanks", 5)
def madeira_velha():
    c = carrega("old_planks_02")
    cor = polir(tinge(c, hexa("#5C4C3C"), 1.25, 0.2), 251, 0.4)
    return res(cor, vetor(carrega("old_planks_02", "NormalGL")), 0.88 + 0.08 * (ruido(252) - 0.5))


@material("Wood", 4)
def madeira_pintada():
    """Tinta creme descascando sobre madeira (portas de banheiro, janelas, rodapés claros)."""
    c = carrega("wood_peeling_paint_weathered")
    nua = nivel(c[..., 0] - c[..., 2], 0.02, 0.14)
    nua = nua * (0.25 + 0.75 * nivel(ruido(261, 2.0, 1, 40), 0.40, 0.70))
    tinta = hexa("#BFB396")[None, None] * (0.86 + 0.24 * ruido(262, 1.6, 2, 300))[..., None]
    cor = mist(tinta, tinge(c, hexa("#6A4F38"), 0.8), nua)
    cor = polir(cor, 263, 0.35)
    n = forca_normal(vetor(carrega("wood_peeling_paint_weathered", "NormalGL")), 0.8)
    r90 = lambda a, k=False: gira90(a, k)
    return res(r90(cor), r90(n, True), r90(mist(0.52 + 0.1 * ruido(264), 0.88, nua)))


@material("Metal", 4, "Organic")
def latao():
    c = carrega("Metal007")
    cor = tinge(c, hexa("#B08E5C"), 0.8, 0.2)
    az = nivel(ruido(271, 1.5, 4, 220), 0.48, 1.0)
    cor = mist(cor, np.array([0.21, 0.165, 0.095]), az * 0.78)
    verde = nivel(ruido(272, 1.6, 4, 200), 0.84, 0.95)
    cor = mist(cor, np.array([0.20, 0.30, 0.24]), verde * 0.6)
    rug = 0.26 + 0.36 * az + 0.25 * verde + 0.10 * ruido(273, 1.3, 6, 300)
    return res(cor, forca_normal(vetor(carrega("Metal007", "NormalGL")), 1.0), rug, 1 - 0.35 * az - 0.6 * verde)


@material("Metal", 4, "Organic", 512)
def ferro():
    c = carrega("Metal046B")
    fer = nivel(ruido(281, 1.4, 6, 240), 0.76, 0.98)
    cor = mist(tinge(c, hexa("#3B3937"), 1.0), tinge(carrega("Rust009"), hexa("#5A331C"), 0.9), fer * 0.75)
    return res(cor, vetor(carrega("Metal046B", "NormalGL")), 0.42 + 0.35 * fer + 0.12 * ruido(282), 0.9 * (1 - 0.85 * fer))


@material("Metal", 5, "Organic")
def metal_pintado():
    """Neutro claro para tingir por SurfaceAppearance.Color (gerador, armário de aço, carro, quadro elétrico)."""
    c = carrega("PaintedMetal012")
    m = carrega("PaintedMetal012", "Metalness") if any(x.startswith("Metalness") for x in os.listdir(os.path.join(FONTES, "PaintedMetal012"))) else None
    falha = nivel(lum(c), 0.80, 0.62)
    tinta = np.ones((N, N, 3)) * hexa("#B9BBB4") * (0.84 + 0.24 * ruido(291, 1.7, 1, 220))[..., None]
    cor = mist(tinta, c * np.array([0.50, 0.42, 0.38]), falha)
    esc = nivel(ruido(292, 1.9, 2, 160, ay=4.5), 0.60, 0.97)
    cor = cor * (1 - 0.42 * esc[..., None] * np.array([0.55, 0.95, 1.25]))
    return res(cor, vetor(carrega("PaintedMetal012", "NormalGL")), mist(0.40 + 0.18 * esc + 0.08 * ruido(293), 0.82, falha), (m if m is not None else falha) * falha * 0.6)


@material("CorrodedMetal", 5, "Organic")
def ferrugem():
    c = carrega("Rust009")
    k = carrega("rusty_metal_04")
    cor = mist(tinge(c, hexa("#613317"), 1.0, 0.25), k * np.array([0.5, 0.45, 0.43]), nivel(ruido(301, 2.1, 1, 60), 0.5, 0.75) * 0.7)
    return res(cor, soma_normal(vetor(carrega("Rust009", "NormalGL")), vetor(carrega("rusty_metal_04", "NormalGL")), 0.6), 0.84 + 0.10 * (ruido(302) - 0.5), 0.10 + 0 * lum(c))


@material("Metal", 4, "Organic", 512)
def cromado():
    c = carrega("Metal038")
    az = nivel(ruido(311, 1.4, 5, 240), 0.62, 1.0)
    cor = mist(tinge(c, hexa("#A9ABAA"), 0.6), np.array([0.23, 0.20, 0.165]), az * 0.7)
    return res(cor, vetor(carrega("Metal038", "NormalGL")), 0.17 + 0.42 * az + 0.08 * ruido(312), 1 - 0.55 * az)


@material("Fabric", 4)
def tecido_cortina():
    """Jacquard ocre desbotado em faixas verticais; dobras vêm da malha."""
    r = carrega("quatrefoil_jacquard_fabric", "Roughness")
    h = carrega("quatrefoil_jacquard_fabric", "Displacement")
    a, b = np.percentile(h, (5, 95))
    fig = nivel(h, a, b)
    cor = mist(np.ones((N, N, 1)) * hexa("#8A6C3C"), np.ones((N, N, 1)) * hexa("#A98B55"), fig)
    sol = nivel(ruido(321, 2.0, 1, 40, ay=7.0), 0.35, 0.95)
    cor = mist(cor, cor * 0.45 + hexa("#A79B80") * 0.55, sol * 0.6)
    cor = cor * (0.70 + 0.42 * ruido(322, 1.7, 1, 200))[..., None]
    mf = 0.7 * nivel(ruido(323, 1.7, 3, 80), 0.74, 1.0)
    cor = cor * (1 - 0.5 * mf)[..., None]
    return res(cor, forca_normal(vetor(carrega("quatrefoil_jacquard_fabric", "NormalGL")), 1.3), np.clip(0.55 + 0.4 * r, 0.5, 0.95))


@material("Fabric", 4)
def tecido_cama():
    """Colcha de hotel em matelassê (losangos costurados) com flores desbotadas."""
    f, c, _ = pd.raminhos()
    t = lum(carrega("Fabric030"))
    y, x = np.mgrid[0:N, 0:N] + 0.5
    P = N / 6
    a, b = ((x + y) / P) % 1, ((x - y) / P) % 1
    d = np.minimum(np.minimum(a, 1 - a), np.minimum(b, 1 - b))  # 0 na costura, 0.5 no meio
    fofo = np.sqrt(np.clip(d * 2, 0, 1))
    ponto = (1 - nivel(d * P, 1.2, 3.0)) * (np.sin((x + 0.3 * y) * 2 * np.pi / 14.0) > -0.2)
    base = hexa("#A89A80")[None, None] * (0.55 + 0.45 * t / t.mean())[..., None]
    v = np.clip(1 - 0.60 * nivel(ruido(331, 1.8, 3, 160), 0.35, 0.95), 0.1, 1)
    cor = mist(base, base * 0.30 + hexa("#7E443F") * 0.70, f * v)
    cor = mist(cor, cor * 0.35 + hexa("#4B553C") * 0.65, c * v)
    cor = cor * (0.62 + 0.38 * nivel(d, 0.0, 0.16))[..., None]
    cor = mist(cor, np.array([0.62, 0.56, 0.45]), ponto * 0.55)
    mancha = ruido(332, 2.0, 3, 50)
    anel = np.exp(-((mancha - 0.78) / 0.02) ** 2) * 0.45 + nivel(mancha, 0.76, 0.95) * 0.40
    cor = cor * (1 - 0.55 * np.clip(anel, 0, 1)[..., None] * np.array([0.6, 0.85, 1.1])) * (0.82 + 0.30 * ruido(333, 1.6, 2, 160))[..., None]
    n = soma_normal(normal_altura(15 * fofo - 1.2 * ponto + 5 * ruido(334, 2.2, 5, 60), 0.5), vetor(carrega("Fabric030", "NormalGL")), 0.8)
    return res(cor, n, 0.92 + 0 * v)


@material("Leather", 4, "Organic")
def couro():
    c = carrega("Leather033A")
    cor = tinge(c, hexa("#43281C"), 0.75, 0.05)
    g = nivel(ruido(341, 1.9, 1, 160), 0.55, 0.95)
    craq = (1 - nivel(np.abs(ruido(342, 1.0, 14, 120) - 0.5), 0.004, 0.03)) * g
    cor = mist(cor, hexa("#7B5B41"), np.clip(0.35 * g + 0.5 * craq, 0, 1))
    n = soma_normal(vetor(carrega("Leather033A", "NormalGL")), normal_altura(-1.8 * craq, 0.6))
    return res(cor, n, 0.38 + 0.34 * g + 0.1 * ruido(343))


@material("Marble", 5, "Organic")
def marmore():
    c = carrega("Marble014")
    cor = polir(tinge(c, hexa("#B6AB96"), 1.3, 0.35), 351, 0.20)
    return res(cor, normal_altura(0.25 * ruido(352, 1.5, 4, 200), 0.6), 0.22 + 0.32 * nivel(ruido(353, 1.8, 1, 120), 0.4, 0.95))


@material("Marble", 4, "Organic", 512)
def porcelana():
    cor = hexa("#D3CDBD")[None, None] * (0.93 + 0.10 * ruido(361, 1.8, 1, 60))[..., None]
    craq = 1 - nivel(np.abs(ruido(362, 1.1, 8, 60) - 0.5), 0.002, 0.014)
    enc = 0.8 * nivel(ruido(363, 1.7, 4, 160, ay=4.0), 0.66, 1.0)
    cor = cor * (1 - 0.55 * enc[..., None] * np.array([0.35, 0.8, 1.25])) * (1 - 0.30 * craq * nivel(ruido(364, 2.0, 1, 10), 0.4, 0.8))[..., None]
    return res(cor, normal_altura(0.4 * ruido(365, 2.2, 2, 30) - 0.5 * craq, 0.5), 0.14 + 0.44 * enc)


def relevo_rosto(r, u, v, k):
    """Relevo (em meias larguras do rosto) de um molde de olhos fechados. r = sorteio da pessoa; k = 1 inteiro, 0 = apagado."""
    g = lambda x, s: np.exp(-(x / s) ** 2)
    U, idade = np.abs(u), r.uniform(0, 1)
    olho, larg, cheio, fino = r.uniform(.34, .39), r.uniform(.9, 1.3), r.uniform(.75, 1.25), r.uniform(-.02, .04)
    h = .050 * g(v - (.29 + .06 * np.cos((U - .40) * 4.2) + fino), .065) * nivel(U, .02, .22) * nivel(U, .76, .42)  # sobrancelha
    h -= .070 * g(U - olho, .20) * g(v - .13, .12)
    e = ((U - olho) / .175) ** 2 + ((v - .10) / .10) ** 2
    h += .050 * np.clip(1 - e, 0, 1) ** .75
    x = np.clip((U - olho) / .175, -1.1, 1.1)
    corte = g(v - (.045 + .045 * x * x), .008) * nivel(np.abs(x), 1.05, .85)
    dobra = g(v - (.170 - .050 * x * x), .011) * nivel(np.abs(x), 1.05, .7)
    h -= .014 * corte + .010 * dobra + .010 * idade * g(v - (-.035 + .06 * x * x), .016) * nivel(np.abs(x), 1.0, .6)
    t = np.clip((.30 - v) / .46, 0, 1)  # nariz
    h += (.022 + .125 * t ** 1.2) * np.exp(-np.abs(u / ((.080 + .030 * t) * larg)) ** 2.4) * nivel(v, .36, .20) * nivel(v, -.255, -.185)
    h += .060 * np.exp(-((u / (.085 * larg)) ** 2 + ((v + .165) / .070) ** 2))
    h += .055 * g(U - .115 * larg, .042) * g(v + .175, .050)
    nar = g(U - .062 * larg, .030) * g(v + .232, .017)
    h -= .060 * nar + .012 * g(u, .032) * nivel(v, -.36, -.33) * nivel(v, -.24, -.28)
    ml = v - (-.440 + .010 * np.cos(u * 26) * g(u, .13) - .22 * u * u)
    lab = lambda m: np.clip(1 - (u / m) ** 2, 0, 1) ** .8
    h += .036 * cheio * g(ml - .040, .030) * lab(.27) + .046 * cheio * g(ml + .052, .038) * lab(.23)
    fenda = g(ml, .010) * nivel(U, .29, .20)
    h -= .026 * fenda + .018 * g(U - .27, .04) * g(ml, .04)
    h += -.020 * g(v + .605, .045) * g(u, .22) + .050 * g(u, .20) * g(v + .77, .10)
    h += .040 * g(U - .54, .18) * g(v + .02, .15) - .040 * idade * g(U - .50, .15) * g(v + .38, .17)
    q = np.clip(((U - .17) * .17 + (-.19 - v) * .27) / (.17 ** 2 + .27 ** 2), 0, 1)
    h -= .014 * (.25 + idade) * g(np.hypot(U - .17 - .17 * q, v + .19 + .27 * q), .040)
    for j in range(4):
        h -= .006 * idade * g(v - (.47 + .085 * j + .02 * np.cos(3 * u + j)), .013) * nivel(U, .62, .25)
    px = u.shape[1] / 2
    h = nd.gaussian_filter(h, .006 * px)
    if k < 1:  # apagado com a mão: some, borra e fica o rastro dos dedos no gesso molhado
        h = nd.gaussian_filter(h, (1 - k) * .085 * px) * k ** .7
        a, f, c = r.uniform(.22, .40), r.uniform(0, 6), r.choice((-1, 1))
        for i in range(4):
            d = v - (.40 - .165 * i) - a * c * u - .09 * np.sin(2.0 * u + f)
            fim = nivel(c * u, .62 - .10 * abs(i - 1.3), .40 - .10 * abs(i - 1.3)) * nivel(c * u, -.86, -.62)
            h -= (.017 * g(d, .034) - .008 * g(np.abs(d) - .062, .022)) * fim * nivel(k, 0, .35) * nivel(k, 1, .75)
    return h, (.8 * corte + .25 * dobra + nar + .9 * fenda) * k ** 2.2


def trinca_gesso(n):
    """Máscara N x N com uma trinca descendo de alguns moldes do atlas."""
    r, im = np.random.default_rng(940 + n), Image.new("L", (N, N))
    d = ImageDraw.Draw(im)
    for c, l in ((0, 0), (3, 0), (2, 1), (1, 2)):
        for ramo in range(3):
            x, y = (c + r.uniform(.3, .7)) * N / 4, (l + r.uniform(.02, .10) + .16 * ramo) * N / 3
            dx = r.uniform(-1, 1)
            for i in range(int(16 - 4 * ramo)):
                dx = .6 * dx + r.uniform(-.7, .7)
                nx, ny = min(max(x + dx * N / 90, (c + .06) * N / 4), (c + .94) * N / 4), y + r.uniform(.4, 1) * N / 80
                if ny < (l + .92) * N / 3:
                    d.line([x, y, nx, ny], fill=255, width=2)
                x, y = nx, ny
    return desfoca(np.asarray(im, float) / 255, .8)


@material("Plaster", 1, "Organic")
def rosto_gesso():
    """Atlas 4 x 3 dos moldes dos hóspedes: o primeiro tem o rosto inteiro, o último é liso. Sombra dos traços pintada na cor (o celular não mostra relevo)."""
    cor, alt, rug = np.zeros((N, N, 3)), np.zeros((N, N)), np.zeros((N, N))
    lx, ly = [N * i // 4 for i in range(5)], [N * i // 3 for i in range(4)]
    manchas, poros, trinca = ruido(901, 1.9, 2, 60), ruido(902, 1.0, 60, 700), trinca_gesso(0)
    escorre = nivel(ruido(904, 1.8, 6, 200, ay=5.0), .60, .95)
    for n in range(12):
        c, l = n % 4, n // 4
        fatia = np.s_[ly[l]:ly[l + 1], lx[c]:lx[c + 1]]
        a, w = ly[l + 1] - ly[l], lx[c + 1] - lx[c]
        v, u = np.mgrid[0:a, 0:w].astype(float)
        u, v = ((u + .5) / w * 2 - 1) / .96, (1 - (v + .5) / a * 2) / .96
        k = max(0.0, 1 - n / 10.5) ** 1.1
        h, risco = relevo_rosto(np.random.default_rng(910 + n), u, v, k)
        px = w / 2 * .96
        H = h * px
        gy, gx = np.gradient(H)
        nz = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1)
        luz = np.clip((gy * .50 + .86 + gx * -.12) * nz / .86, .42, 1.22)  # luz de cima
        cava = sum(np.clip(1 + f * (H - nd.gaussian_filter(H, s)) / s, .5, 1.12) for s, f in ((5, .9), (16, 1.0), (40, .9))) / 3
        forma = .50 + .50 * np.sqrt(np.clip(1 - (u * u + v * v) ** 1.4, 0, 1))  # volume da cabeça
        gesso = hexa("#D8D1C0") * k + hexa("#E6E3DA") * (1 - k)
        som = luz * cava ** 1.5 * forma * (1 - .74 * np.clip(risco, 0, 1))
        suja = (.20 + .80 * k) * (.40 * nivel(manchas[fatia], .55, .95) + .34 * escorre[fatia]) + .9 * k * np.clip(1 - cava, 0, .4)
        x = gesso[None, None] * som[..., None]
        x = x * (1 - np.clip(suja, 0, .8)[..., None] * np.array([.42, .46, .62]))
        x = x * (1 - .52 * trinca[fatia])[..., None]
        cor[fatia] = x * (.97 + .06 * poros[fatia])[..., None]
        alt[fatia] = H * .75 + .8 * (poros[fatia] - .5) * k - 1.8 * trinca[fatia]
        rug[fatia] = .30 + .34 * k + .15 * np.clip(suja, 0, 1)
    return res(cor, normal_altura(alt, 1.0), rug)


@material("Cardboard", 4, "Organic", 512)
def papel_velho():
    c = carrega("Paper005")
    cor = tinge(c, hexa("#C6B287"), 1.4) * (0.80 + 0.32 * ruido(371, 1.7, 1, 200))[..., None]
    fox = nivel(ruido(372, 1.4, 12, 160), 0.82, 0.95)
    cor = cor * (1 - 0.4 * fox[..., None] * np.array([0.5, 0.9, 1.2]))
    e = (np.arange(N) + 0.5)[None].repeat(N, 0) + 3 * (ruido(373, 1.6, 2, 60) - 0.5)
    vinco = np.maximum.reduce([1 - nivel(np.abs(q - k), 0.6, 3.5) for q, k in ((e, 512), (e.T, 341), (e.T, 682))]) * (0.35 + 0.65 * ruido(375, 1.2, 4, 200))
    cor = mist(cor, cor * 0.4 + np.array([0.80, 0.74, 0.60]) * 0.6, vinco * 0.55)
    return res(cor, normal_altura(1.4 * ruido(374, 2.2, 2, 40) - 1.6 * vinco, 0.8), 0.92 + 0 * fox)


@material("Rubber", 4, "Organic", 512)
def borracha():
    cor = hexa("#262524")[None, None] * (0.8 + 0.5 * ruido(381, 1.2, 2, 300))[..., None]
    po = nivel(ruido(382, 1.5, 4, 160), 0.5, 1.0)
    return res(mist(cor, np.array([0.30, 0.27, 0.23]), po * 0.45), normal_altura(0.7 * ruido(383, 0.8, 30, 512), 0.5), 0.78 + 0.14 * po)


@material("SmoothPlastic", 4, "Organic", 512)
def plastico_bege():
    """Plástico amarelado dos anos 90 (TV, telefone, monitores, teclado); neutro o bastante para tingir."""
    cor = hexa("#B7A888")[None, None] * (0.90 + 0.18 * ruido(391, 1.8, 1, 120))[..., None]
    suj = nivel(ruido(392, 1.4, 5, 240), 0.60, 1.0)
    risco = carrega("SurfaceImperfections003", "Opacity")
    cor = cor * (1 - 0.20 * suj[..., None] * np.array([0.7, 0.95, 1.2]))
    return res(cor, normal_altura(0.45 * ruido(393, 0.6, 100, 512), 0.6), 0.44 + 0.25 * suj + 0.2 * risco)


@material("Fabric", 4, "Regular", 512)
def lona():
    c = carrega("Fabric066")
    cor = polir(tinge(c, hexa("#8D826B"), 1.3), 401, 0.35)
    return res(cor, forca_normal(vetor(carrega("Fabric066", "NormalGL")), 1.2), 0.94 + 0 * lum(c))


@material("Fabric", 4)
def linho():
    """Linho adamascado do hotel (toalhas, lençóis, guardanapos): branco velho, desenho tom sobre tom, vinco de ferro e mancha de umidade."""
    trama = lum(carrega("Fabric066"))
    trama = trama / trama.mean()
    fig = desfoca(pd.damasco(), 1.0)
    cor = hexa("#D3C8AF")[None, None] * (0.72 + 0.28 * trama)[..., None]
    gasto = nivel(ruido(701, 1.9, 2, 120), 0.25, 0.95)
    cor = mist(cor, cor * np.array([1.10, 1.10, 1.09]), fig * (1 - 0.6 * gasto))
    u = ruido(702, 2.0, 1, 34)  # lavado muitas vezes: amarelo em nuvem, auréola na borda da mancha
    cor = cor * (1 - 0.15 * nivel(u, 0.45, 0.98)[..., None] * np.array([0.55, 0.85, 1.30]))
    m = ruido(703, 2.1, 3, 46)
    anel = 0.60 * np.exp(-((m - 0.84) / 0.012) ** 2) + 0.30 * nivel(m, 0.83, 0.98)
    cor = cor * (1 - 0.26 * np.clip(anel, 0, 1)[..., None] * np.array([0.65, 0.90, 1.20]))
    y, x = np.mgrid[0:N, 0:N] + 0.5
    h = 0
    for d, k in ((np.abs((x + 9 * (ruido(704, 2.2, 1, 12) - 0.5)) % N - N / 2), 1.0), (np.abs((y + 9 * (ruido(705, 2.2, 1, 12) - 0.5)) % N - N / 2), 0.8)):
        v = np.exp(-(d / 5.0) ** 2) * k
        h = h + 9 * v
        cor = cor * (1 - 0.10 * np.exp(-((d - 7) / 4.0) ** 2) * k)[..., None]
    n = soma_normal(normal_altura(h + 26 * ruido(706, 2.6, 2, 22) + 0.9 * fig, 0.42), forca_normal(vetor(carrega("Fabric066", "NormalGL")), 0.7), 1.0)
    return res(cor * (0.90 + 0.14 * ruido(707, 1.6, 2, 160))[..., None], n, 0.93 - 0.20 * fig * (1 - 0.5 * gasto))


@material("Metal", 5, "Organic")
def inox():
    """Aço inox de cozinha: escovado na horizontal, riscado de uso, com escorridos secos e filme de gordura."""
    fio = 0.6 * ruido(711, 0.2, 4, 512, ax=60) + 0.4 * ruido(712, 0.6, 2, 400, ax=22)
    risco = nivel(ruido(713, 0.3, 30, 512, ax=9, ay=1), 0.965, 1.0) * nivel(ruido(714, 1.8, 2, 30), 0.35, 0.8)
    cor = hexa("#A6A8A5")[None, None] * (0.86 + 0.24 * fio)[..., None]
    gord = nivel(ruido(715, 1.9, 1, 90), 0.42, 0.98)
    esc = nivel(ruido(716, 1.2, 3, 400, ay=9), 0.62, 1.0) * nivel(ruido(717, 2.0, 1, 14), 0.40, 0.85)  # escorrido vertical
    g = np.clip(0.50 * gord + 0.85 * esc, 0, 1)
    cor = mist(cor, hexa("#5B4C36")[None, None] * (0.75 + 0.5 * fio)[..., None], 0.50 * g)
    p = ruido(718, 1.0, 26, 90)
    pinta = nivel(p, 0.90, 0.95) * (1 - 0.8 * nivel(p, 0.955, 0.985)) * nivel(ruido(719, 1.8, 1, 16), 0.45, 0.8)  # gota seca: só a borda
    cor = mist(cor, hexa("#C9C3B4"), 0.45 * pinta)
    cor = mist(cor, hexa("#D5D6D2"), 0.55 * risco)
    h = 1.1 * fio - 1.8 * risco + 34 * ruido(720, 2.8, 1, 9)
    rug = 0.27 + 0.13 * fio + 0.34 * g + 0.18 * pinta - 0.05 * risco
    return res(cor, normal_altura(h, 0.34), rug, 1 - 0.55 * g - 0.3 * pinta)


@material("Carpet", 14)
def tapete_saguao():
    """Tapete único do saguão (não repete): emblema central, moldura de folhas e chaves. Vale para a peça inteira."""
    y, x = np.mgrid[0:N, 0:N] + 0.5
    b = np.minimum(np.minimum(x, N - x), np.minimum(y, N - y))
    c = np.ones((N, N, 1)) * hexa("#5A1822")
    d, u = malha_ogiva(6, 6)
    c = mist(c, hexa("#6E2A30"), linha(d, 2.2) * 0.8)
    r = np.hypot(x - N / 2, y - N / 2)
    med = 1 - nivel(r, 262, 265)
    c = mist(c, hexa("#2B1C17"), med)
    for q, e in ((264, 5), (250, 2), (196, 3)):
        c = mist(c, hexa("#AD8A48"), 1 - nivel(np.abs(r - q), e, e + 1.5))
    m = np.zeros((N, N))
    carimba(m, emblema(372), N / 2, N / 2)
    for k in range(24):
        a = k * np.pi / 12
        carimba(m, pd.selo_folha(56, 22, ang=a + np.pi / 2 + 0.5), N / 2 + 223 * np.cos(a), N / 2 + 223 * np.sin(a))
    faixa = nivel(b, 30, 33) * (1 - nivel(b, 118, 121))
    c = mist(c, hexa("#26302A"), faixa)
    for k in range(11):
        t = 76 + (k + 0.0) * (N - 152) / 10
        for (cx, cy, an) in ((t, 76, 0), (t, N - 76, 0), (76, t, 90), (N - 76, t, 90)):
            carimba(m, pd.selo_folha(74, 28, ang=np.radians(an + (32 if k % 2 else -32))), cx, cy)
    for sx in (-1, 1):
        for sy in (-1, 1):
            carimba(m, emblema(150)[::(1 if sy > 0 else -1)], N / 2 + sx * 322, N / 2 + sy * 322)
    c = mist(c, hexa("#AD8A48"), m * 0.94)
    for q, e in ((30, 2.5), (120, 2.5), (128, 1.2), (14, 1.5)):
        c = mist(c, hexa("#AD8A48"), 1 - nivel(np.abs(b - q), e, e + 1.4))
    cor, n, rg = felpa(c, 151, desfoca(m, 1.5) * 1.6, 0.42)
    suj = nivel(ruido(156, 2.2, 1, 80), 0.55, 0.98)
    cor = cor * (1 - 0.45 * suj)[..., None]
    fr = nivel(b + 9 * (ruido(157, 0.8, 30, 500) - 0.5), 1.0, 6.0)  # beirada puída
    return res(cor * fr[..., None], n, rg)


@material("Glass", 4, "Organic", 512)
def vidro_sujo():
    """Vidro com poeira e escorrido; alfa = quanto a sujeira cobre."""
    p = 0.35 * nivel(ruido(411, 1.6, 2, 200), 0.3, 1.0) + 0.75 * nivel(ruido(412, 1.5, 4, 200, ay=6.0), 0.62, 1.0)
    p = np.clip(p + 0.10 + 0.25 * carrega("SurfaceImperfections003", "Opacity"), 0, 0.85)
    r = res(hexa("#8E8672")[None, None] * (0.7 + 0.5 * ruido(413))[..., None], normal_altura(0.8 * ruido(414, 2.2, 2, 30), 0.6), 0.12 + 0.7 * p)
    r["alfa"] = p
    return r


@material("Grass", 4, "Regular", 1024)
def folha_seca():
    """Atlas 4x4 de folhas secas (recorte)."""
    c = carrega("LeafSet030")
    o = carrega("LeafSet030", "Opacity")
    cor = tinge(c, hexa("#6B4526"), 1.0, 0.45)
    w = desfoca(o, 14)[..., None]
    cor = mist(desfoca(cor * o[..., None], 14) / np.maximum(w, 1e-3), cor, nivel(o, 0.3, 0.9))  # sangra a cor para fora do recorte
    r = res(cor, vetor(carrega("LeafSet030", "NormalGL")), 0.80 + 0 * o)
    r["alfa"] = nivel(o, 0.35, 0.65)
    return r


# ------------------------------------------------------------------------------------------------ execução
def faz(ch):
    m = MATERIAIS[ch]
    r = m["f"]()
    lado = m["lado"]
    p = lambda s: os.path.join(SAIDA, f"{ch}_{s}.png")
    alfa = r.get("alfa")
    grava(p("cor"), r["cor"] if alfa is None else np.dstack([r["cor"], alfa]), lado)
    v = r["normal"]
    grava(p("normal"), v * 0.5 + 0.5, lado)
    grava(p("rugosidade"), r["rug"], min(lado, 512))
    if r["metal"] is not None:
        grava(p("metal"), np.clip(r["metal"], 0, 1), min(lado, 512))
    c = u8(r["cor"].mean((0, 1)))
    return ch, dict(nome="FL_" + "".join(x.capitalize() for x in ch.split("_")), base=m["base"], studs=m["studs"], padrao=m["padrao"],
                    metal=r["metal"] is not None, alfa=alfa is not None, tom=[int(x) for x in c], rug=round(float(r["rug"].mean()), 2))


if __name__ == "__main__":
    alvo = sys.argv[1:] or list(MATERIAIS)
    rec = os.path.join(os.path.dirname(SAIDA), "receitas.json")
    os.makedirs(SAIDA, exist_ok=True)
    with mp.Pool(2) as pool:
        feito = dict(pool.imap_unordered(faz, alvo))
    velho = json.load(open(rec)) if os.path.exists(rec) else {}
    velho.update(feito)
    fica = {k: velho[k] for k in MATERIAIS if k in velho}
    fica.update({k: v for k, v in velho.items() if k.startswith("uni_")})  # os uniformes são pintados por tools/modelagem/kit_uniformes.py
    json.dump(fica, open(rec, "w"), indent=1, ensure_ascii=False)
    print(len(feito), "materiais ->", SAIDA)
