#!/usr/bin/env python3
"""Decalques PBR do Hotel Blackwood: desgaste que quebra a repetição das paredes e conta a história.

FACELESS_FONTES=<fontes CC0> python3 -I tools/materiais/decalques.py [chave ...]
Gera assets/materiais/tex/d_<chave>_{cor,normal,rugosidade}.png e assets/materiais/decalques.json.
Sem sangue: tudo é mofo, fuligem, água, papel e reboco.
"""
import json
import multiprocessing as mp
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from base import *

DEC = {}


def decalque(onde, larg, alt, lado=512):
    def deco(f):
        DEC[f.__name__] = dict(f=f, onde=onde, larg=larg, alt=alt, lado=lado)
        return f
    return deco


Y, X = (np.mgrid[0:N, 0:N] + 0.5) / N  # 0..1; Y cresce para baixo
ONES = np.ones((N, N, 1))


def borda(m=0.06, topo=True, base=True, lados=True):
    """Some nas beiradas para o quadrado do decalque nunca aparecer."""
    f = np.ones((N, N))
    if lados:
        f = f * nivel(X, 0, m) * nivel(X, 1, 1 - m)
    if topo:
        f = f * nivel(Y, 0, m)
    if base:
        f = f * nivel(Y, 1, 1 - m)
    return f


def chapa(c, var=0.25, seed=0):
    return ONES * hexa(c) * (1 - var / 2 + var * ruido(seed, 1.4, 4, 300))[..., None]


def colonias(seed, campo, n=5200, rmin=1.2, rmax=9, asp=1.0):
    """Mofo de verdade: milhares de pontos redondos que se juntam onde o campo é forte."""
    r = np.random.default_rng(seed)
    m = np.zeros((N, N))
    selos = {}
    for _ in range(n):
        x, y = r.integers(0, N, 2)
        if r.random() > campo[y, x] ** 1.6:
            continue
        q = int(np.clip(r.exponential(2.6) + rmin, rmin, rmax) * (0.5 + 0.8 * campo[y, x]) * 2) / 2
        q = max(q, 1.0)
        if q not in selos:
            rx, ry = q / asp ** 0.5, q * asp ** 0.5  # redondo na parede, não na textura
            w, h = int(rx * 2 + 6), int(ry * 2 + 6)
            u = np.linspace(0, 2 * np.pi, 24)
            t = Tela(w, h, 3)
            t.forma(np.stack([w / 2 + rx * np.cos(u), h / 2 + ry * np.sin(u)], -1))
            selos[q] = desfoca(t.mascara(), 0.8)
        carimba(m, selos[q] * r.uniform(0.35, 1), x, y)
    return m


def mofo(campo, seed, n=11000, asp=1.0):
    f = np.clip(campo, 0, 1)
    pts = colonias(seed, f, n, asp=asp)
    g = ruido(seed + 1, 1.7, 3, 220, ax=1 / asp ** 0.5, ay=asp ** 0.5)
    massa = nivel(g, 0.50, 0.95) * nivel(f, 0.15, 0.85)
    halo = nivel(f * (0.55 + 0.7 * ruido(seed + 2, 1.8, 2, 80)), 0.10, 0.85)
    a = np.clip(1 - (1 - 0.80 * pts) * (1 - 0.72 * massa) * (1 - 0.46 * halo), 0, 0.93)
    cor = mist(chapa("#463C25", 0.35, seed + 3), chapa("#1B1C14", 0.6, seed + 4), np.clip(pts * 0.9 + massa * 0.8, 0, 1))
    return dict(cor=cor, alfa=a * borda(0.05, topo=False), rug=0.95 * np.ones((N, N)))


@decalque("parede_alto", 5, 4)
def mofo_canto_1():
    d = np.hypot(X * 0.95, Y * 1.15)
    return mofo(nivel(d + 0.42 * (ruido(501, 2.1, 1, 60) - 0.5), 0.98, 0.10), 511, asp=1.25)


@decalque("parede_alto", 6, 3)
def mofo_canto_2():
    return mofo(nivel(Y * 1.25 + 0.55 * (ruido(502, 2.1, 1, 40) - 0.5) + 0.30 * np.abs(X - 0.5), 0.92, 0.05), 521, asp=2)


@decalque("parede_baixo", 6, 3)
def mofo_rodape():
    r = mofo(nivel((1 - Y) * 1.35 + 0.5 * (ruido(503, 2.0, 1, 50) - 0.5), 0.80, 0.02), 531, asp=2)
    r["alfa"] = r["alfa"] / np.maximum(borda(0.05, topo=False), 1e-3) * borda(0.05, base=False)
    return r


def agua(seed, raio=0.40, tom="#5A3E1E", esc=1.0):
    """Mancha de infiltração: vários anéis de maré, um dentro do outro."""
    a = np.zeros((N, N))
    base = np.hypot(X - 0.5, Y - 0.5) + 0.26 * (ruido(seed, 2.4, 1, 50) - 0.5)
    for k, (q, f) in enumerate(((1.0, 1.0), (0.80, 0.65), (0.60, 0.8), (0.36, 0.5))):
        d = base + 0.05 * (ruido(seed + 1 + k, 1.8, 3, 90) - 0.5) - raio * q
        a = np.maximum(a, f * (np.exp(-np.clip(-d, 0, None) / 0.030) * (d < 0) * nivel(d, 0.0, -0.004) * 0.80 + 0.22 * nivel(d, 0.0, -0.05)))
    return dict(cor=chapa(tom, 0.4, seed + 7) * (1 - 0.35 * a[..., None]), alfa=np.clip(a * esc, 0, 0.9) * borda(), rug=0.9 * np.ones((N, N)))


@decalque("teto", 6, 6)
def agua_teto_1():
    return agua(541)


@decalque("teto", 5, 7)
def agua_teto_2():
    r = agua(551, 0.38, "#4B331A")
    f = nivel(np.hypot(X - 0.5, Y - 0.5) + 0.3 * (ruido(552, 2.0, 1, 40) - 0.5), 0.26, 0.02)
    m = mofo(f, 553)
    r["cor"] = mist(r["cor"], m["cor"], m["alfa"])
    r["alfa"] = np.maximum(r["alfa"], m["alfa"] * borda())
    return r


@decalque("parede_meio", 5, 6)
def infiltracao():
    r = agua(561, 0.36, "#54401F")
    r["alfa"] = np.clip(r["alfa"] * 0.75, 0, 1)
    return r


def escorrido(fonte, seed, tom, k=1.0):
    o = carrega(fonte, "Opacity")
    o = np.clip(o * 1.25, 0, 1) * (0.55 + 0.6 * ruido(seed, 1.6, 2, 120))
    topo = np.exp(-Y / 0.05) * 0.55 * (0.6 + 0.6 * ruido(seed + 1, 1.5, 3, 90))
    a = np.clip(o * k + topo, 0, 0.92)
    return dict(cor=mist(chapa(tom, 0.5, seed + 2), chapa("#15110B", 0.4, seed + 3), nivel(o, 0.35, 0.95)), alfa=a * borda(0.05, topo=False), rug=0.55 + 0.35 * ruido(seed + 4))


@decalque("parede_alto", 6, 8, 1024)
def escorrido_1():
    return escorrido("Leaking001", 571, "#2E2415")


@decalque("parede_alto", 5, 7)
def escorrido_2():
    return escorrido("Leaking003", 581, "#33311D")


@decalque("parede_alto", 3, 6)
def escorrido_ferrugem():
    """Ferrugem que desce de cano, parafuso ou luminária."""
    a = np.zeros((N, N))
    r = np.random.default_rng(591)
    for _ in range(26):
        x0, c, l = 0.5 + r.normal(0, 0.11), r.uniform(0.25, 0.95), r.uniform(0.006, 0.030)
        w = l * (1 - 0.6 * Y / c) + 0.002
        cx = x0 + 0.012 * (ruido(int(r.integers(1e6)), 2.4, 1, 12)[:, :1] - 0.5)
        a = np.maximum(a, np.exp(-((X - cx) / np.maximum(w, 0.002)) ** 2) * nivel(Y, c, c * 0.4) * r.uniform(0.35, 0.95))
    a = np.clip(a + 0.8 * np.exp(-np.hypot((X - 0.5) / 0.17, Y / 0.05) ** 2), 0, 0.92)
    return dict(cor=mist(chapa("#7C3F16", 0.5, 592), chapa("#3A1C0B", 0.4, 593), nivel(a, 0.4, 0.9)), alfa=a * (0.95 + 0.4 * ruido(594, 1.2, 10, 400)) * borda(0.05, topo=False), rug=0.86 * np.ones((N, N)))


# ------------------------------------------------------------------------------------------------ rachaduras
def fissura(seed, ini, ang, comp, esp, prof=0, tela=None, caminhos=None):
    r = np.random.default_rng(seed)
    if tela is None:
        tela, caminhos = Tela(N, N, 2), []
    x, y = ini
    n = int(comp / 9)
    pts = [(x, y)]
    a = ang
    for i in range(n):
        a += r.normal(0, 0.26)
        a += 0.13 * (ang - a)
        if r.random() < 0.16:
            a += r.choice((-1, 1)) * r.uniform(0.5, 1.2)
        p = r.uniform(5, 13)
        x += p * np.cos(a)
        y += p * np.sin(a)
        pts.append((x, y))
        if prof < 3 and r.random() < (0.075, 0.05, 0.0)[prof]:
            fissura(int(r.integers(1e9)), (x, y), a + r.choice((-1, 1)) * r.uniform(0.5, 1.15), comp * r.uniform(0.18, 0.5), esp * r.uniform(0.35, 0.6), prof + 1, tela, caminhos)
    pts = np.array(pts)
    k = np.linspace(1, 0.12, len(pts)) * esp * r.uniform(0.6, 1.3, len(pts))
    for i in range(len(pts) - 1):
        tela.traco(pts[i:i + 2], k[i], k[i + 1])
    return tela


def rachadura(seed, ramos, lasca=0.35):
    t = None
    for i, (ini, ang, comp, esp) in enumerate(ramos):
        t = fissura(seed + i, (ini[0] * N, ini[1] * N), ang, comp * N, esp, 0, t, []) if t is not None else fissura(seed + i, (ini[0] * N, ini[1] * N), ang, comp * N, esp)
    m = np.clip(t.mascara() * 1.15, 0, 1)
    perto = desfoca(m, 9)
    las = nivel(ruido(seed + 40, 1.1, 14, 200), 0.62, 0.78) * nivel(perto, 0.05, 0.22) * lasca
    halo = np.clip(desfoca(m, 14) * 2.6, 0, 1)
    a = np.clip(m + 0.85 * las + 0.30 * halo, 0, 0.97)
    cor = mist(chapa("#2E261C", 0.4, seed + 41), chapa("#A79878", 0.4, seed + 42), np.clip(las * 1.4, 0, 1) * (1 - m))
    cor = mist(cor, chapa("#070605", 0.2, seed + 43), m)
    h = -6 * desfoca(m, 1.0) - 2.4 * desfoca(las, 1.2)
    return dict(cor=cor, alfa=a * borda(0.04), normal=normal_altura(h, 0.7), rug=0.94 * np.ones((N, N)))


@decalque("parede_meio", 7, 7, 1024)
def rachadura_1():
    return rachadura(601, [((0.06, 0.10), 0.72, 1.10, 8), ((0.45, 0.42), 1.9, 0.5, 5)])


@decalque("parede_alto", 5, 6)
def rachadura_2():
    return rachadura(611, [((0.52, 0.03), 1.50, 0.88, 8), ((0.50, 0.30), 0.35, 0.40, 4.5), ((0.51, 0.45), 2.65, 0.40, 4.5)])


@decalque("teto", 8, 8, 1024)
def rachadura_teto():
    return rachadura(621, [((0.5, 0.5), k * 1.257 + 0.3, 0.44, 8) for k in range(5)], 0.6)


# ------------------------------------------------------------------------------------------------ papel rasgado e reboco caído
def rasgo(seed, x0, x1, topo, fundo, aba=0.10):
    """Tira de papel arrancada: reboco exposto, borda de fibra clara e a aba enrolada pendurada embaixo."""
    e = lambda s, a: a * (ruido(s, 1.5, 2, 90) - 0.5) + 0.35 * a * (ruido(s + 50, 0.9, 20, 300) - 0.5)
    af = nivel(Y, fundo, topo)
    larg = (x1 - x0) / 2
    cx = (x0 + x1) / 2 + 0.05 * (ruido(seed + 3, 2.4, 1, 5)[:, :1] - 0.5)
    meia = larg * (0.52 + 0.48 * af) * nivel(Y, fundo + 0.005, fundo - 0.16) ** 0.6
    d = np.abs(X - cx) - meia + e(seed, 0.050)
    d = np.maximum(d, (topo - Y) + e(seed + 1, 0.05))
    dentro = nivel(d, 0.002, -0.002)
    d2 = d + 0.016 + 0.030 * ruido(seed + 2, 1.3, 4, 120)
    nu = nivel(d2, 0.003, -0.003)  # dentro da fibra: reboco
    fibra = dentro * (1 - nu)
    k = carrega("PaintedPlaster015")
    reb = tinge(k, hexa("#8A7A60"), 1.2) * (0.62 + 0.6 * ruido(seed + 4, 1.7, 2, 200))[..., None]
    cola = nivel(ruido(seed + 5, 1.3, 3, 200, ax=5.0), 0.45, 0.9)
    reb = mist(reb, chapa("#5B4427", 0.3, seed + 6), cola * 0.45)
    resto = nivel(ruido(seed + 7, 1.6, 6, 160), 0.80, 0.84) * nu
    reb = mist(reb, chapa("#C6B793", 0.2, seed + 8), resto * 0.8)
    som = desfoca((d > 0).astype(float), 13)  # sombra do papel solto em volta
    reb = reb * (1 - 0.62 * nivel(som, 0.05, 0.85))[..., None]
    cor = mist(reb, chapa("#CDBF9D", 0.35, seed + 9), fibra)
    a = dentro.copy()
    h = 5.0 * (1 - desfoca(nu, 1.6)) - 2.5 * (1 - desfoca(dentro, 1.2)) * 0
    # aba enrolada
    yb, hh = fundo - 0.10, aba
    mw = larg * 0.62
    ab_x = np.abs(X - cx) - mw * (1 - 0.35 * np.clip((Y - yb) / hh, 0, 1)) + 0.4 * e(seed + 11, 0.03)
    v = (Y - yb - 0.05 * (X - cx) / max(mw, 1e-3) * 0.6) / hh
    aba_m = nivel(ab_x, 0.003, -0.003) * nivel(v, -0.01, 0.03) * nivel(v + 0.3 * e(seed + 12, 0.12), 1.0, 0.97)
    curva_ = np.sin(np.clip(v, 0, 1) * np.pi)
    tom = chapa("#B9A680", 0.3, seed + 13) * (0.34 + 0.80 * curva_ ** 0.8)[..., None]
    sombra = np.clip(np.roll(desfoca(aba_m, 13), (20, 9), (0, 1)) * 1.1, 0, 1) * (1 - aba_m)
    cor = mist(cor, cor * 0.18, sombra * dentro)
    cor = mist(cor, ONES * 0.02, sombra * (1 - dentro))
    a = np.maximum(a, sombra * 0.62)
    cor = mist(cor, tom, aba_m)
    a = np.maximum(a, aba_m)
    n = normal_altura(desfoca(h, 0.8), 0.7)
    n = mist(n, soma_normal(n, vetor(carrega("PaintedPlaster015", "NormalGL"))), nu * (1 - aba_m))
    ny = np.cos(np.clip(v, 0, 1) * np.pi) * 0.75
    n = mist(n, np.dstack([0 * ny, ny, np.sqrt(1 - ny ** 2)]), aba_m)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return dict(cor=cor, alfa=np.clip(a, 0, 1) * borda(0.015), normal=n, rug=0.93 * np.ones((N, N)))


@decalque("parede_meio", 3.5, 7, 1024)
def papel_rasgado_1():
    return rasgo(631, 0.20, 0.82, 0.05, 0.80, 0.15)


@decalque("parede_alto", 4, 5)
def papel_rasgado_2():
    return rasgo(641, 0.16, 0.86, -0.10, 0.70, 0.20)


@decalque("parede_baixo", 4, 4)
def papel_rasgado_3():
    return rasgo(651, 0.22, 0.80, 0.10, 0.78, 0.17)


def caido(seed, raio, cy=0.5, ey=1.0):
    k = carrega("PaintedPlaster016")
    nk = vetor(carrega("PaintedPlaster016", "NormalGL"))
    tj = carrega("Bricks097") * np.array([0.52, 0.43, 0.39])
    ntj = vetor(carrega("Bricks097", "NormalGL"))
    d = np.hypot(X - 0.5, (Y - cy) / ey) - raio + 0.30 * (ruido(seed, 2.0, 1, 40) - 0.5) + 0.035 * (ruido(seed + 1, 1.0, 12, 200) - 0.5)
    emb = nivel(d, 0.004, -0.004)
    d2 = d + 0.055 + 0.05 * ruido(seed + 2, 1.6, 3, 90)
    nu = nivel(d2, 0.004, -0.004)
    massa = chapa("#8F8167", 0.5, seed + 3) * (0.75 + 0.4 * ruido(seed + 4, 0.9, 30, 500))[..., None]
    som = desfoca((d2 > 0).astype(float), 11)
    cor = mist(massa, tj * (1 - 0.65 * nivel(som, 0.04, 0.85))[..., None], nu)
    som1 = desfoca((d > 0).astype(float), 6)
    cor = cor * (1 - 0.45 * nivel(som1, 0.1, 0.8) * (1 - nu))[..., None]
    h = -7 * desfoca(emb, 1.3) - 9 * desfoca(nu, 1.6) + 1.5 * ruido(seed + 5, 0.9, 30, 500) * emb
    n = normal_altura(h, 0.6)
    n = mist(n, soma_normal(n, ntj), nu)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    halo = 0.40 * np.clip(desfoca(emb, 16) * 1.3, 0, 1) * (1 - emb)
    cor = mist(ONES * hexa("#1C160E"), cor, np.clip(emb * 1.3, 0, 1))
    return dict(cor=cor, alfa=np.clip(emb + halo, 0, 1) * borda(0.03), normal=n, rug=0.95 * np.ones((N, N)))


@decalque("parede_meio", 5, 5, 1024)
def reboco_caido_1():
    return caido(661, 0.30)


@decalque("parede_baixo", 6, 4)
def reboco_caido_2():
    r = caido(671, 0.40, 0.98, 0.95)
    r["alfa"] = np.where(Y > 0.9, r["alfa"] / np.maximum(borda(0.03), 1e-3) * borda(0.03, base=False), r["alfa"])
    return r


# ------------------------------------------------------------------------------------------------ rastros DELE
def fuligem(m, seed, densa=1.35):
    g = 0.45 + 0.75 * ruido(seed, 0.8, 30, 500)
    a = np.clip(m * g * densa * (0.75 + 0.5 * ruido(seed + 1, 1.8, 2, 60)), 0, 0.93)
    return dict(cor=chapa("#15110E", 0.5, seed + 2), alfa=a * borda(0.03), rug=0.97 * np.ones((N, N)))


def mao(t, cx, cy, esc, giro, seed, arrasta=0.0, esq=False):
    """Mão com dedos longos demais: quatro falanges por dedo, polpa mais marcada."""
    r = np.random.default_rng(seed)
    s = -1 if esq else 1
    ca, sa = np.cos(giro), np.sin(giro)
    P = lambda x, y: (cx + esc * (s * x * ca - y * sa), cy + esc * (s * x * sa + y * ca))
    palma = [(-0.115, 0.03), (-0.10, -0.10), (-0.04, -0.135), (0.05, -0.13), (0.105, -0.085), (0.11, 0.03), (0.06, 0.13), (-0.02, 0.15), (-0.09, 0.11)]
    a = np.array(palma + palma[:1])
    k = np.linspace(0, len(palma), 90)
    from scipy.interpolate import CubicSpline
    cs = CubicSpline(np.arange(len(a)), a, bc_type="periodic")
    t.forma([P(*q) for q in cs(k)], cor=165)
    for x, an, comp, e in ((-0.085, -0.24, 0.50, 0.040), (-0.030, -0.07, 0.62, 0.043), (0.030, 0.07, 0.59, 0.042), (0.082, 0.23, 0.46, 0.036)):
        x0, y0, ang = x, -0.135, an + r.normal(0, 0.04)
        for j, f in enumerate((0.34, 0.27, 0.22, 0.17)):
            ang += r.normal(0, 0.07) + 0.03 * np.sign(an)
            x1, y1 = x0 + comp * f * np.sin(ang), y0 - comp * f * np.cos(ang)
            g = 0.012
            t.traco([P(x0 + (x1 - x0) * g / (comp * f), y0 + (y1 - y0) * g / (comp * f)), P(x1 - (x1 - x0) * g / (comp * f), y1 - (y1 - y0) * g / (comp * f))], esc * e * (1.02 - 0.13 * j), esc * e * (0.92 - 0.13 * j), cor=205 if j < 3 else 255)
            if j == 3 and arrasta:
                t.traco([P(x1, y1), P(x1 + arrasta * 0.10, y1 + arrasta)], esc * e * 0.50, esc * e * 0.18, cor=120)
            x0, y0 = x1, y1
    x0, y0, ang = 0.10, 0.02, 1.0
    for j, f in enumerate((0.42, 0.32, 0.26)):
        x1, y1 = x0 + 0.30 * f * np.sin(ang), y0 - 0.30 * f * np.cos(ang)
        t.traco([P(x0, y0), P(x1, y1)], esc * 0.050 * (1 - 0.14 * j), esc * 0.042 * (1 - 0.14 * j), cor=200)
        x0, y0, ang = x1, y1, ang - 0.28


@decalque("parede_meio", 2.4, 2.4)
def mao_1():
    t = Tela(N, N, 2)
    mao(t, 0.52 * N, 0.74 * N, N * 0.88, -0.10, 701)
    return fuligem(desfoca(t.mascara(), 2.2), 702)


@decalque("parede_meio", 4, 5, 1024)
def maos_arrastadas():
    """Duas mãos que escorregaram parede abaixo."""
    t = Tela(N, N, 2)
    mao(t, 0.30 * N, 0.50 * N, N * 0.50, -0.16, 711, 0.62)
    mao(t, 0.70 * N, 0.40 * N, N * 0.50, 0.12, 712, 0.80, True)
    m = t.mascara()
    ar = np.maximum.reduce([np.roll(m, k, 0) * (1 - k / 330) for k in range(0, 320, 8)])
    ar[:40] = 0
    return fuligem(np.maximum(desfoca(m, 1.8), 0.42 * desfoca(ar, 2.0) * (0.4 + 0.9 * ruido(713, 0.9, 6, 400, ay=9))), 714)


@decalque("piso", 6, 9, 1024)
def pegadas():
    """Sapato fino e comprido demais, com passada torta: dá para seguir."""
    t = Tela(N, N, 2)
    r = np.random.default_rng(721)
    for i in range(4):
        s = -1 if i % 2 else 1
        cx, cy, g = 0.5 + s * 0.13 + r.normal(0, 0.015), 0.88 - i * 0.25, s * 0.10 + r.normal(0, 0.06)
        ca, sa = np.cos(g), np.sin(g)
        P = lambda x, y: ((cx + x * ca - y * sa * 0.67) * N, (cy + (x * sa + y * ca) * 0.67) * N)
        u = np.linspace(0, 2 * np.pi, 60)
        t.forma([P(0.052 * np.cos(q) * (1 + 0.18 * np.sin(q)), -0.075 + 0.105 * np.sin(q)) for q in u], cor=215)
        t.forma([P(0.036 * np.cos(q), 0.105 + 0.042 * np.sin(q)) for q in u], cor=235)
        for k in range(6):
            t.traco([P(-0.05, -0.15 + k * 0.026), P(0.05, -0.145 + k * 0.026)], 5, 5, cor=70)
    return fuligem(desfoca(t.mascara(), 2.4), 722, 1.2)


def garras(seed, n, ang, comp, afast, tom="#B7A684"):
    """Sulcos paralelos: papel/verniz levantado na beira, fundo claro e fundo do corte escuro."""
    r = np.random.default_rng(seed)
    f, l = Tela(N, N, 2), Tela(N, N, 2)
    for i in range(n):
        u = (i - (n - 1) / 2) * afast
        x0, y0 = 0.5 - np.sin(ang) * comp / 2 + u * np.cos(ang), 0.5 - np.cos(ang) * comp / 2 - u * np.sin(ang) * 0.4 + r.normal(0, 0.03) + 0.05 * abs(u) / afast
        c = comp * r.uniform(0.75, 1.05)
        p1, p2 = (x0 + np.sin(ang) * c / 3 + r.normal(0, 0.014), y0 + np.cos(ang) * c / 3), (x0 + np.sin(ang + 0.05) * c * 2 / 3 + r.normal(0, 0.014), y0 + np.cos(ang) * c * 2 / 3)
        p = curva((x0, y0), p1, p2, (x0 + np.sin(ang + 0.1) * c, y0 + np.cos(ang) * c), 60) * N
        f.traco(p[:30], 5, 19); f.traco(p[29:], 19, 2)
        l.traco(p[:30], 2, 7); l.traco(p[29:], 7, 1)
    e = 7 * (ruido(seed + 1, 1.0, 20, 300) - 0.5)
    from scipy import ndimage
    d = ndimage.distance_transform_edt(f.mascara() > 0.5) - ndimage.distance_transform_edt(f.mascara() <= 0.5) + e
    larga = nivel(d, -1.5, 1.5)
    fundo = np.clip(l.mascara() * 1.2, 0, 1)
    cor = mist(chapa(tom, 0.5, seed + 2), chapa("#0C0906", 0.3, seed + 3), fundo)
    halo = np.clip(desfoca(larga, 7) * 1.2, 0, 1) * (1 - larga)
    cor = mist(ONES * hexa("#140E09"), cor, np.clip(larga * 1.2, 0, 1))
    return dict(cor=cor, alfa=np.clip(larga * 0.95 + 0.4 * halo, 0, 1) * borda(0.02), normal=normal_altura(-6 * desfoca(larga, 1.5) - 5 * desfoca(fundo, 1.2), 0.7), rug=0.93 * np.ones((N, N)))


@decalque("parede_meio", 3, 5, 1024)
def arranhoes_1():
    return garras(731, 4, 0.16, 0.80, 0.105)


@decalque("parede_meio", 4, 3)
def arranhoes_2():
    return garras(741, 5, 0.95, 0.70, 0.115)


# ------------------------------------------------------------------------------------------------ piso
@decalque("piso", 6, 6)
def poeira():
    f = nivel(np.hypot(X - 0.5, Y - 0.5) + 0.40 * (ruido(751, 2.0, 1, 60) - 0.5), 0.46, 0.10)
    a = f * (0.45 + 0.60 * nivel(ruido(752, 1.1, 6, 400), 0.35, 0.95))
    return dict(cor=chapa("#85755C", 0.5, 753), alfa=np.clip(a, 0, 0.75) * borda(), rug=0.98 * np.ones((N, N)))


@decalque("piso", 5, 5)
def entulho():
    """Farelo de reboco no pé da parede (uso junto de reboco_caido e teto rachado)."""
    r = np.random.default_rng(761)
    t, s = Tela(N, N, 2), Tela(N, N, 2)
    for _ in range(900):
        a, q = r.uniform(0, 2 * np.pi), abs(r.normal(0, 0.20))
        x, y = (0.5 + q * np.cos(a)) * N, (0.5 + q * np.sin(a)) * N
        e = min(r.exponential(4.5) + 1.2, 26)
        k = r.integers(4, 8)
        g = np.sort(r.uniform(0, 2 * np.pi, k))
        p = [(x + e * r.uniform(0.6, 1.1) * np.cos(q2), y + e * r.uniform(0.6, 1.1) * np.sin(q2)) for q2 in g]
        s.forma([(u + e * 0.45, v + e * 0.45) for u, v in p])
        t.forma(p, cor=int(r.uniform(110, 255)))
    m, so = t.mascara(), desfoca(s.mascara(), 2.5)
    ped = nivel(m, 0.10, 0.35)
    po = poeira()["alfa"] * 0.8
    cor = mist(chapa("#83765F", 0.4, 762), ONES * hexa("#0A0806"), so * (1 - ped))
    cor = mist(cor, hexa("#B8AA8B")[None, None] * (0.45 + 0.6 * m)[..., None], ped)
    return dict(cor=cor, alfa=np.clip(np.maximum.reduce([ped, so * 0.7, po]), 0, 1) * borda(0.03), normal=normal_altura(6 * desfoca(m, 1.4), 0.6), rug=0.96 * np.ones((N, N)))


@decalque("piso", 6, 5)
def poca():
    """Poça: quase transparente, lisa como espelho; é ela que devolve a lanterna."""
    d = np.hypot((X - 0.5) * 1.0, (Y - 0.5) * 1.15) + 0.34 * (ruido(771, 2.5, 1, 30) - 0.5) - 0.32
    d = np.minimum(d, np.hypot(X - 0.80, Y - 0.24) + 0.10 * (ruido(772, 2.2, 1, 40) - 0.5) - 0.085)
    m = nivel(d, 0.0, -0.012)
    molhado = nivel(d, 0.075, -0.01) * 0.42
    fundo = nivel(d, 0.0, -0.16)
    cor = mist(ONES * hexa("#17130E"), ONES * hexa("#0B0D0D"), fundo)
    n = normal_altura(3.2 * desfoca(m, 5) + 0.25 * ruido(773, 2.4, 2, 20), 0.5)
    return dict(cor=cor, alfa=np.clip(np.maximum(molhado, m * (0.52 + 0.24 * fundo)), 0, 0.85) * borda(0.03), normal=n, rug=mist(0.55 * np.ones((N, N)), 0.045 * np.ones((N, N)), m))


@decalque("piso", 5, 5)
def oleo():
    d = np.hypot(X - 0.5, Y - 0.5) + 0.36 * (ruido(781, 2.3, 1, 50) - 0.5) - 0.27
    r = np.random.default_rng(782)
    for _ in range(26):
        a, q, s = r.uniform(0, 2 * np.pi), r.uniform(0.25, 0.46), r.uniform(0.004, 0.018)
        d = np.minimum(d, np.hypot(X - 0.5 - q * np.cos(a), Y - 0.5 - q * np.sin(a)) - s)
    m = nivel(d, 0.004, -0.004)
    return dict(cor=ONES * hexa("#0D0A07"), alfa=np.clip(0.93 * m + 0.35 * nivel(d, 0.05, 0), 0, 0.95) * borda(0.03), normal=normal_altura(3 * desfoca(m, 4), 0.5), rug=mist(0.8 * np.ones((N, N)), 0.10 * np.ones((N, N)), m))


@decalque("piso", 5, 5, 1024)
def folhas():
    """Folhas secas sopradas para dentro."""
    c, o = carrega("LeafSet030"), carrega("LeafSet030", "Opacity")
    c = tinge(c, hexa("#5E3C22"), 1.0, 0.40)
    r = np.random.default_rng(791)
    cor, a, so = np.zeros((N, N, 3)), np.zeros((N, N)), np.zeros((N, N))
    q = N // 4
    for _ in range(34):
        i, j = r.integers(0, 4, 2)
        esc, g = r.uniform(0.32, 0.62), r.uniform(0, 360)
        rec = np.dstack([c, nivel(o, 0.35, 0.65)])[j * q:(j + 1) * q, i * q:(i + 1) * q]
        im = Image.fromarray(u8(rec), "RGBA").resize((int(q * esc),) * 2, Image.LANCZOS).rotate(g, expand=True, resample=Image.BICUBIC)
        p = np.asarray(im, float) / 255
        h, w = p.shape[:2]
        ang, d = r.uniform(0, 2 * np.pi), min(abs(r.normal(0, 0.24)), 0.40)
        x, y = int((0.5 + d * np.cos(ang)) * N - w / 2), int((0.5 + d * np.sin(ang)) * N - h / 2)
        if x < 0 or y < 0 or x + w > N or y + h > N:
            continue
        s = np.zeros((N, N))
        s[y:y + h, x:x + w] = p[..., 3]
        sb = np.roll(desfoca(s, 5), (9, 7), (0, 1))
        cor = cor * (1 - 0.6 * sb)[..., None]
        so = np.maximum(so, sb)
        z = p[..., 3:]
        cor[y:y + h, x:x + w] = cor[y:y + h, x:x + w] * (1 - z) + p[..., :3] * z * r.uniform(0.55, 1.1)
        a[y:y + h, x:x + w] = np.maximum(a[y:y + h, x:x + w], z[..., 0])
    return dict(cor=mist(ONES * 0.012, cor, np.clip(a, 0, 1)), alfa=np.maximum(a, so * 0.55) * borda(0.01), normal=normal_altura(3 * desfoca(a, 2), 0.6), rug=0.85 * np.ones((N, N)))


@decalque("piso", 5, 5, 1024)
def papeis():
    """Folhas de registro espalhadas (fichas do hotel; linhas ilegíveis de propósito)."""
    r = np.random.default_rng(801)
    base = tinge(carrega("Paper005"), hexa("#BBA97F"), 1.4)
    cor, a, so = np.zeros((N, N, 3)), np.zeros((N, N)), np.zeros((N, N))
    for k in range(9):
        w, h = 210, 285
        f = base[k * 60:k * 60 + h, k * 70:k * 70 + w] * (0.80 + 0.25 * r.random())
        t = Tela(w, h, 3)
        t.traco([(20, 26), (w - 60 - r.integers(0, 60), 26)], 5)
        for l in range(14):
            if r.random() < 0.85:
                x = 20
                while x < w - 30:
                    c_ = r.uniform(9, 36)
                    t.traco([(x, 52 + l * 15), (min(x + c_, w - 22), 52 + l * 15 + r.normal(0, 0.6))], 1.9, cor=int(r.uniform(120, 230)))
                    x += c_ + r.uniform(5, 9)
        f = mist(f, ONES[:h, :w] * hexa("#1E1A22"), t.mascara() * 0.8)
        yy, xx = np.mgrid[0:h, 0:w]
        f = f * (1 - 0.35 * np.exp(-np.minimum.reduce([xx, w - xx, yy, h - yy]) / 9.0))[..., None]
        im = Image.fromarray(u8(np.dstack([f, np.ones((h, w))])), "RGBA").rotate(r.uniform(0, 360), expand=True, resample=Image.BICUBIC)
        p = np.asarray(im, float) / 255
        H, W = p.shape[:2]
        ang, d = r.uniform(0, 2 * np.pi), r.uniform(0.05, 0.31)
        x, y = int(np.clip((0.5 + d * np.cos(ang)) * N - W / 2, 6, N - W - 6)), int(np.clip((0.5 + d * np.sin(ang)) * N - H / 2, 6, N - H - 6))
        s = np.zeros((N, N))
        s[y:y + H, x:x + W] = p[..., 3]
        sb = np.roll(desfoca(s, 6), (8, 6), (0, 1))
        cor = cor * (1 - 0.55 * sb)[..., None]
        so = np.maximum(so, sb)
        z = p[..., 3:]
        cor[y:y + H, x:x + W] = cor[y:y + H, x:x + W] * (1 - z) + p[..., :3] * z
        a[y:y + H, x:x + W] = np.maximum(a[y:y + H, x:x + W], z[..., 0])
    return dict(cor=mist(ONES * 0.012, cor, a), alfa=np.maximum(a, so * 0.5) * borda(0.008), rug=0.93 * np.ones((N, N)))


# ------------------------------------------------------------------------------------------------ sombras de contato
@decalque("sombra", 5, 2.5, 256)
def sombra_canto():
    """Faixa para encontro de planos: escura em cima (na quina), some para baixo. Estica no comprimento sem emendar."""
    a = 0.62 * np.exp(-Y / 0.16) + 0.26 * np.exp(-Y / 0.48)
    return dict(cor=ONES * hexa("#050403"), alfa=a * nivel(Y, 1.0, 0.55), so_cor=True)


@decalque("sombra", 5, 5, 256)
def sombra_quina():
    """Véu largo para a quina de paredes e o alto delas (a sombra que a luz por blocos dos celulares não faz): escuro em cima, some sem borda.
    O topo da imagem fica escondido dentro da cornija ou da parede vizinha."""
    grao = (np.random.default_rng(3).random(Y.shape) - 0.5) / 255  # desfaz as faixas do degradê
    return dict(cor=ONES * hexa("#050403"), alfa=0.80 * (1 - Y) ** 1.8 + grao, so_cor=True)


@decalque("sombra", 4, 4, 256)
def sombra_movel():
    """Embaixo de móvel: quadrado macio."""
    d = np.maximum(np.abs(X - 0.5), np.abs(Y - 0.5)) * 0.6 + np.hypot(X - 0.5, Y - 0.5) * 0.4
    return dict(cor=ONES * hexa("#050403"), alfa=0.80 * nivel(d, 0.49, 0.26), so_cor=True)


def faz(ch):
    m = DEC[ch]
    r = m["f"]()
    p = lambda s: os.path.join(SAIDA, f"d_{ch}_{s}.png")
    asp = lambda im: im
    grava(p("cor"), np.dstack([np.clip(r["cor"], 0, 1), np.clip(r["alfa"], 0, 1)]), m["lado"])
    tem = dict(normal=False, rugosidade=False)
    if "normal" in r:
        tem["normal"] = True
        grava(p("normal"), r["normal"] * 0.5 + 0.5, m["lado"])
    if not r.get("so_cor"):
        if np.ptp(r["rug"]) > 0.1:
            tem["rugosidade"] = True
            grava(p("rugosidade"), np.clip(r["rug"], 0.04, 1), min(m["lado"], 512))
    return ch, dict(onde=m["onde"], largura=m["larg"], altura=m["alt"], **tem)


if __name__ == "__main__":
    alvo = sys.argv[1:] or list(DEC)
    arq = os.path.join(os.path.dirname(SAIDA), "decalques.json")
    os.makedirs(SAIDA, exist_ok=True)
    with mp.Pool(3) as pool:
        feito = dict(pool.imap_unordered(faz, alvo))
    velho = json.load(open(arq)) if os.path.exists(arq) else {}
    velho.update(feito)
    json.dump({k: velho[k] for k in DEC if k in velho}, open(arq, "w"), indent=1, ensure_ascii=False)
    print(len(feito), "decalques")
