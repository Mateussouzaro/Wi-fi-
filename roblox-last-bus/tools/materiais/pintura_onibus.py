#!/usr/bin/env python3
"""Pintura do ônibus (atlas único 2048): laterais, frente, traseira, folhas de porta e teto, com letreiros, emendas, rebites,
poeira e ferrugem. Medidas em tools/modelagem/lb_onibus_medidas.py. Fontes OFL (FONTES_TTF=pasta com node_modules/@fontsource).

python3 -I tools/materiais/pintura_onibus.py      Story: LASTBUS-ONIBUS
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../modelagem")]
from base import SAIDA, desfoca, grava, hexa, mist, nivel, normal_altura, ruido  # noqa: E402
from lb_onibus_medidas import *  # noqa: E402,F403

T, SS = 2048, 2
FT = os.environ.get("FONTES_TTF", "/tmp/lb-fontes")
AM, CR, PE, LA, VM = "#D9982A", "#E9E1CC", "#1F5F64", "#C4552B", "#7A2A1E"


def fonte(nome, peso, px):
    return ImageFont.truetype(f"{FT}/node_modules/@fontsource/{nome}/files/{nome}-latin-{peso}-normal.woff2", int(px))


im = Image.new("RGB", (T * SS, T * SS), CR)
d = ImageDraw.Draw(im)
linhas = Image.new("L", (T * SS, T * SS), 0)      # emendas (sulco)
dl = ImageDraw.Draw(linhas)
rebites = Image.new("L", (T * SS, T * SS), 0)
dr = ImageDraw.Draw(rebites)
ferr = np.zeros((T, T))                            # onde a ferrugem nasce
P = lambda uv: (uv[0] * T * SS, (1 - uv[1]) * T * SS)


def pol(f, pts, cor):
    d.polygon([P(f(*q)) for q in pts], fill=cor)


def faixa(f, a0, a1, z0, z1, cor):
    pol(f, [(a0, z0), (a1, z0), (a1, z1), (a0, z1)], cor)


def emenda(f, pts, larg=1.5):
    dl.line([P(f(*q)) for q in pts], fill=255, width=int(larg * SS))


def rebita(f, a, b, passo=.55):
    a, b = np.array(a, float), np.array(b, float)
    n = max(1, int(np.linalg.norm(b - a) / passo))
    for i in range(n + 1):
        x, y = P(f(*(a + (b - a) * i / n)))
        dr.ellipse((x - 2.0 * SS, y - 2.0 * SS, x + 2.0 * SS, y + 2.0 * SS), fill=255)


def texto(f, a, z, t, alt, cor, nome="overpass", peso=800, anc="lm", sombra=None):
    """Texto com altura de maiúscula alt (studs), ancorado em (a, z)."""
    fo = fonte(nome, peso, alt * ESC * SS * 1.38)
    x, y = P(f(a, z))
    if sombra:
        d.text((x + 3 * SS, y + 3 * SS), t, font=fo, fill=sombra, anchor=anc)
    d.text((x, y), t, font=fo, fill=cor, anchor=anc)
    return d.textlength(t, font=fo) / (ESC * SS)


def lado(f, frente_dir):
    """Ocre embaixo, petróleo no meio e fio laranja; as três mergulham na diagonal antes da roda da frente."""
    pol(f, [(-23, 1.05), (-23, 4.36), (10.41, 4.36), (15.6, 1.05)], AM)
    pol(f, [(-23, 4.35), (-23, 5.25), (11.0, 5.25), (17.6, 1.05), (15.6, 1.05), (10.41, 4.35)], PE)
    pol(f, [(-23, 5.45), (-23, 5.62), (11.17, 5.62), (18.35, 1.05), (17.95, 1.05), (11.04, 5.45)], LA)
    faixa(f, -23, 23, 10.62, 11.33, PE)


for f, s in ((uv_d, 1), (uv_e, -1)):
    lado(f, s > 0)
    for z in (4.1, 6.4, 10.6):
        emenda(f, [(-22.4, z), (22.4, z)], 1.3)
        rebita(f, (-22.2, z - .13), (22.2, z - .13), .62)
    for y in np.arange(-20.0, 21, 4.0):
        emenda(f, [(y, 1.2), (y, 6.4)], 1.2)
        rebita(f, (y - .14, 1.6), (y - .14, 6.2), .62)
        rebita(f, (y + .14, 1.6), (y + .14, 6.2), .62)
# lado direito
y0, y1 = BAGAGEIRO
for a, b in ((y0, (y0 + y1) / 2), ((y0 + y1) / 2, y1)):
    emenda(uv_d, [(a, 1.42), (b, 1.42), (b, 3.42), (a, 3.42), (a, 1.42)], 2.2)
yy, zz = TAMPA_DIESEL
texto(uv_d, yy, zz - .98, "DIESEL", .26, "#2A2A26", anc="mm")
texto(uv_d, -21.6, 2.65, "1013", 1.05, "#F2EBD8", "overpass", 900, sombra="#8A5A12")
texto(uv_d, -9.6 + 1.8, 5.98, "SAÍDA", .30, VM, anc="mm") if False else None
texto(uv_d, 18.4, 11.0, "ENTRADA", .34, "#F2EBD8", anc="mm")
texto(uv_d, -3.5, 11.0, "SAÍDA", .34, "#F2EBD8", anc="mm")
texto(uv_d, 7.0, 11.0, "RODOVIÁRIA  ·  CENTRO  ·  ABRIGO KM 100", .34, "#F2EBD8", anc="mm")
texto(uv_d, -13.0, 11.0, "VIAÇÃO JÁ VOU", .34, "#F2EBD8", anc="mm")
# lado esquerdo: o letreiro grande
texto(uv_e, 7.2, 2.40, "Viação", .84, "#F4ECD9", "lobster", 400, sombra="#8A5A12")
texto(uv_e, 2.45, 2.40, "Já Vou", 1.42, "#F4ECD9", "lobster", 400, sombra="#8A5A12")
texto(uv_e, -17.0, 2.65, "1013", 1.05, "#F2EBD8", "overpass", 900, sombra="#8A5A12")
texto(uv_e, 0, 11.0, "RODOVIÁRIA  ·  CENTRO  ·  ZONA RURAL  ·  ABRIGO KM 100", .34, "#F2EBD8", anc="mm")
for a, b, c, e in ((-20.9, -15.0, 1.42, 3.42),):
    pass
emenda(uv_e, [(-8.4, 1.42), (-4.6, 1.42), (-4.6, 3.3), (-8.4, 3.3), (-8.4, 1.42)], 2.2)   # baterias
texto(uv_e, -6.5, 2.4, "BATERIA", .22, "#2A2A26", anc="mm")
# frente
faixa(uv_f, 6.6, -6.6, 1.05, 2.36, PE)
faixa(uv_f, 6.6, -6.6, 2.36, 2.46, LA)
pol(uv_f, [(-5.9, 5.28), (5.9, 5.28), (5.3, 4.98), (-5.3, 4.98)], PE)
pol(uv_f, [(-5.1, 4.88), (5.1, 4.88), (4.9, 4.78), (-4.9, 4.78)], LA)
pol(uv_f, [(6.6, 10.85), (-6.6, 10.85), (-6.6, 12.6), (6.6, 12.6)], PE)
texto(uv_f, 0, 5.62, "Já Vou", .42, PE, "lobster", 400, "mm")
texto(uv_f, -4.6, 5.62, "1013", .36, "#2A2A26", "overpass", 900, "mm")
texto(uv_f, 4.6, 5.62, "LINHA 100", .30, "#2A2A26", "overpass", 900, "mm")
emenda(uv_f, [(-6.3, 3.95), (6.3, 3.95)], 1.4)
rebita(uv_f, (-6.0, 4.1), (6.0, 4.1), .6)
# traseira
faixa(uv_t, -6.6, 6.6, 1.05, 4.35, AM)
faixa(uv_t, -6.6, 6.6, 4.35, 5.25, PE)
faixa(uv_t, -6.6, 6.6, 5.45, 5.62, LA)
faixa(uv_t, -6.6, 6.6, 10.62, 12.6, PE)
texto(uv_t, 0, 11.35, "LINHA 100 — ABRIGO", .52, "#F4ECD9", "overpass", 900, "mm")
texto(uv_t, 0, 6.62, "COMO ESTOU FUGINDO? BUZINE 2x", .30, VM, "overpass", 900, "mm")
texto(uv_t, 0, 6.12, "MANTENHA DISTÂNCIA (DO TORNADO TAMBÉM)", .20, "#2A2A26", "overpass", 800, "mm")
texto(uv_t, -4.4, 6.72, "1013", .42, "#2A2A26", "overpass", 900, "mm") if False else None
# folhas das portas
for i in (0, 1):
    pw = lambda a, z, i=i: uv_porta(i, a, z)
    faixa(pw, 0, 1, 1.05, 4.35, AM)
    faixa(pw, 0, 1, 4.35, 5.25, PE)
    faixa(pw, 0, 1, 5.45, 5.62, LA)
    faixa(pw, 0, 1, 5.62, 12.4, CR)
# teto
pol(uv_teto, [(-6.5, -23), (6.5, -23), (6.5, 23), (-6.5, 23)], "#E3DDCB")
for y in np.arange(-19.5, 21, 6.5):
    emenda(uv_teto, [(-6.5, y), (6.5, y)], 1.6)
    rebita(uv_teto, (-6.2, y + .2), (6.2, y + .2), .6)
fo = fonte("overpass", 900, 5.2 * ESC * SS)
tt = Image.new("L", (int(16 * ESC * SS), int(8 * ESC * SS)), 0)
ImageDraw.Draw(tt).text((tt.size[0] / 2, tt.size[1] / 2), "1013", font=fo, fill=255, anchor="mm")
x, y = P(uv_teto(0, 0))
im.paste(Image.new("RGB", tt.size, PE), (int(x - tt.size[0] / 2), int(y - tt.size[1] / 2)), tt)

red = lambda i: np.asarray(i.resize((T, T), Image.LANCZOS), float) / 255
cor, sulco, reb = red(im), red(linhas), red(rebites)
G = lambda *a, **k: ruido(*a, n=T, **k)
yy, xx = np.mgrid[0:T, 0:T] + .5
zface = ZA - ((yy % 512) / 512) * 11.5                 # altura (studs) nas três faixas de cima
teto = yy >= 1536
alt = np.where(teto, 9.0, zface)
# tinta queimada de sol e manchada
sol = nivel(G(301, 2.0, 1, 60), .35, .95)
cor = mist(cor, cor * .80 + .16, .34 * sol * np.where(teto, 1.4, 1.0).clip(0, 1))
cor = cor * (.955 + .09 * G(302, 1.6, 3, 500))[..., None]
# risco e desgaste
risco = nivel(G(303, .3, 40, 1000, ax=14), .955, 1.0) * nivel(G(304, 1.8, 2, 30), .45, .8)
cor = mist(cor, cor * .72 + .20, .55 * risco)
# ferrugem: saia, arcos, emendas e escorrido embaixo das janelas
arco = np.zeros((T, T))
for lin, sinal in ((0, -1), (1, 1)):
    for c in (EIXO_F, EIXO_T):
        cx = ((c + L2) if sinal > 0 else (L2 - c)) * ESC
        cy = lin * 512 + (ZA - ZR) * ESC
        r = np.hypot(xx - cx, yy - cy) / ESC
        arco = np.maximum(arco, np.exp(-((r - ARCO - .1) / .42) ** 2) * (np.abs(yy - (lin * 512 + 256)) < 256))
saia = np.exp(-((alt - 1.25) / .60) ** 2) * (~teto)
emd = desfoca(sulco, 3.2)
emd = emd / max(emd.max(), 1e-6)
base = .62 * saia + .66 * arco + .42 * emd + .16 * teto
gr = .62 * G(305, 1.5, 4, 300) + .38 * G(306, 1.0, 30, 900)
fer = nivel(base + gr * .92, .95, 1.16)
jan = np.zeros((T, T))
for lin, L in ((0, JAN_E), (1, JAN_D)):
    for a, b in L:
        for q in (a + .1, b - .1):
            cx = ((L2 - q) if lin == 0 else (q + L2)) * ESC
            z = ZA - ((yy - lin * 512) / 512) * 11.5
            jan = np.maximum(jan, np.exp(-((xx - cx) / 5.0) ** 2) * nivel(z, 6.45 - 2.4, 6.4) * (z < 6.42) * (yy >= lin * 512) * (yy < lin * 512 + 512))
esc = np.clip(jan * (.55 + .7 * G(307, .9, 4, 700, ay=9)), 0, 1)
fcor = hexa("#6E3B22")[None, None] * (.55 + .9 * G(308, 1.3, 8, 700))[..., None]
fcor = mist(fcor, hexa("#A85A2A"), .55 * nivel(G(309, 1.2, 10, 400), .55, .9))
halo = np.clip(desfoca(fer, 5) * 1.7 - fer, 0, 1)
cor = mist(cor, cor * np.array([.86, .66, .46]), .75 * halo)
cor = mist(cor, cor * np.array([.74, .54, .36]), .62 * esc)
cor = mist(cor, fcor, fer)
# poeira de barro subindo da saia e fuligem na traseira
p = nivel(3.9 - alt, 0, 2.9) * (~teto) * (.45 + .75 * G(310, 1.8, 2, 200, ay=.5))
cor = mist(cor, hexa("#7B5A40"), np.clip(.58 * p, 0, .7))
cor = mist(cor, hexa("#54483B"), .30 * nivel(G(311, 2.0, 1, 40), .5, 1.0) * np.where(teto, 1.0, .45))
fx = (xx > 587) & (xx < 1175) & (yy >= 1024) & (yy < 1536)
cor = mist(cor, hexa("#2B2622"), .42 * fx * nivel(7.5 - alt, 0, 6) * (.5 + .6 * G(312, 1.8, 2, 90)))
cor = cor * (1 - .62 * sulco)[..., None]
cor = mist(cor, cor * 1.12 + .02, .5 * reb)
am = G(313, 2.9, 1, 14)
h = -2.6 * desfoca(sulco, .7) + 1.9 * desfoca(reb, .8) + 30 * am + 1.6 * fer * G(314, .9, 30, 900) - .7 * desfoca(fer, 1)
rug = .30 + .20 * sol + .42 * fer + .34 * np.clip(p, 0, 1) + .10 * teto
metal = .10 * (1 - fer)
grava(os.path.join(SAIDA, "bus_fora_cor.png"), cor)
grava(os.path.join(SAIDA, "bus_fora_normal.png"), normal_altura(h, .55) * .5 + .5)
grava(os.path.join(SAIDA, "bus_fora_rugosidade.png"), np.clip(rug, .05, 1), 1024)
grava(os.path.join(SAIDA, "bus_fora_metal.png"), metal, 1024)
rec = os.path.join(os.path.dirname(SAIDA), "receitas.json")
R = json.load(open(rec))
R["bus_fora"] = dict(nome="LB_BusFora", base="Metal", studs=46, padrao="Regular", metal=True, alfa=False, unico=True, tom=[200, 180, 140], rug=.45)
json.dump(dict(sorted(R.items())), open(rec, "w"), indent=1, ensure_ascii=False)
Image.open(os.path.join(SAIDA, "bus_fora_cor.png")).resize((1400, 1400)).save("/tmp/claude-0/s/468859224698/scratchpad/lb/bus_cor.png")
