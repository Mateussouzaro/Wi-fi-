#!/usr/bin/env python3
"""Atlas de placas, letreiros, cartazes e prateleiras (2048 x 2048): tudo desenhado aqui, com fontes OFL e nomes inventados.
Grava lb_placas_* em assets/materiais/tex e as regiões em assets/materiais/placas.json ({nome: [u0, v0, u1, v1, proporção]}).

python3 -I tools/materiais/letreiros.py      Story: LASTBUS-CIDADE
"""
import json
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from base import SAIDA, desfoca, grava, hexa, mist, nivel, normal_altura, ruido  # noqa: E402

T = 2048
FT = os.environ.get("FONTES_TTF", "/tmp/lb-fontes")
REG, IMGS = {}, []
LUZ = {}


def F(nome, peso, px):
    return ImageFont.truetype(f"{FT}/node_modules/@fontsource/{nome}/files/{nome}-latin-{peso}-normal.woff2", max(6, int(px)))


class Arte:
    """Tela com o dobro da resolução; medidas em pixels do atlas."""

    def __init__(s, nome, w, h, fundo, luz=0):
        s.nome, s.w, s.h = nome, w, h
        s.i = Image.new("RGB", (w * 2, h * 2), fundo)
        s.d = ImageDraw.Draw(s.i)
        IMGS.append(s)
        LUZ[nome] = luz

    def t(s, x, y, txt, px, cor, fonte="overpass", peso=900, anc="mm", contorno=None, esp=0, larg=None):
        f = F(fonte, peso, px * 2)
        if larg:
            while s.d.textlength(txt, font=f) > larg * 2 and px > 6:
                px -= 1
                f = F(fonte, peso, px * 2)
        s.d.text((x * 2, y * 2), txt, font=f, fill=cor, anchor=anc, stroke_width=int(esp * 2), stroke_fill=contorno)

    def r(s, x0, y0, x1, y1, cor=None, borda=None, esp=0, raio=0):
        s.d.rounded_rectangle((x0 * 2, y0 * 2, x1 * 2, y1 * 2), raio * 2, fill=cor, outline=borda, width=int(esp * 2))

    def p(s, pts, cor):
        s.d.polygon([(x * 2, y * 2) for x, y in pts], fill=cor)

    def e(s, cx, cy, rx, ry, cor=None, borda=None, esp=0):
        s.d.ellipse(((cx - rx) * 2, (cy - ry) * 2, (cx + rx) * 2, (cy + ry) * 2), fill=cor, outline=borda, width=int(esp * 2))

    def l(s, pts, cor, esp):
        s.d.line([(x * 2, y * 2) for x, y in pts], fill=cor, width=int(esp * 2), joint="curve")


def gota(a, cx, cy, r, cor, brilho="#FFFFFF"):
    a.e(cx, cy, r, r, cor)
    a.p([(cx - r * .94, cy - r * .34), (cx, cy - r * 2.1), (cx + r * .94, cy - r * .34)], cor)
    a.d.arc(((cx - r * .62) * 2, (cy - r * .62) * 2, (cx + r * .62) * 2, (cy + r * .62) * 2), 100, 170, fill=brilho, width=max(2, int(r * .28)))


AZ, LA, CR = "#17355E", "#E8641B", "#F3EBD6"
# ------------------------------------------------------------------ grandes
a = Arte("posto", 1024, 120, AZ, 1)
a.r(0, 92, 1024, 106, LA)
gota(a, 70, 60, 26, LA)
gota(a, 954, 60, 26, LA)
a.t(512, 48, "POSTO ÚLTIMA GOTA", 82, CR, "bebas-neue", 400)
a = Arte("mercado", 1024, 160, "#B3231B", 1)
a.r(0, 128, 1024, 160, "#F2B21B")
a.t(512, 144, "TEM DE TUDO · MENOS SOSSEGO", 22, "#7A1510")
a.t(560, 66, "SUPER DONA NENA", 100, "#FFF1C9", "alfa-slab-one", 400, contorno="#6E120D", esp=3, larg=850)
a.e(76, 66, 56, 56, "#F2B21B")
a.e(76, 72, 30, 34, "#8C5A3C")
a.e(76, 42, 34, 22, "#E9E4DC")
a.e(76, 18, 16, 14, "#E9E4DC")
a.e(64, 70, 9, 9, None, "#3A1A12", 2.5)
a.e(88, 70, 9, 9, None, "#3A1A12", 2.5)
a.l([(73, 70), (79, 70)], "#3A1A12", 2)
a.d.arc((62 * 2, 74 * 2, 90 * 2, 96 * 2), 20, 160, fill="#3A1A12", width=6)
a = Arte("oficina", 1024, 150, "#E3C23A", 1)
a.r(0, 0, 1024, 12, "#22211F")
a.r(0, 138, 1024, 150, "#22211F")
a.t(600, 62, "OFICINA DO BIGODE", 84, "#22211F", "bebas-neue", 400)
a.t(600, 114, "mecânica · borracharia · conselho grátis", 26, "#7A2A1E", "overpass", 800)
for s in (-1, 1):
    a.p([(130, 58)] + [(130 + s * x, y) for x, y in ((24, 46), (58, 50), (88, 74), (112, 62), (104, 92), (70, 104), (34, 92), (0, 74))], "#22211F")
a = Arte("rodoviaria", 1024, 110, "#24534F", 1)
a.t(512, 44, "TERMINAL RODOVIÁRIO DE BOM SOSSEGO", 50, CR, "oswald", 700, larg=980)
a.t(512, 88, "EMBARQUE · DESEMBARQUE · DESESPERO", 24, "#E9B949", "overpass", 800)
a = Arte("abrigo", 1024, 120, "#D7601C", 1)
for k in range(-1, 18):
    a.p([(k * 64, 120), (k * 64 + 32, 120), (k * 64 + 52, 100), (k * 64 + 20, 100)], "#1E1D1B")
a.t(512, 34, "ABRIGO PROVISÓRIO", 58, "#FFF4DC", "overpass", 900)
a.t(512, 80, "DEFESA CIVIL DE BOM SOSSEGO · KM 10", 26, "#2A1206", "overpass", 800)
# ------------------------------------------------------------------ outdoors
a = Arte("outdoor1", 512, 200, "#DDE7E4")
a.r(0, 0, 512, 40, "#2C6A9A")
a.t(256, 21, "PREFEITURA DE BOM SOSSEGO INFORMA", 22, "#FFFFFF", "overpass", 800)
a.t(256, 98, "É SÓ UMA BRISA", 66, "#1E3F5C", "bangers", 400)
a.t(256, 160, "FIQUE TRANQUILO · MANTENHA AS JANELAS ABERTAS", 17, "#5A6B70", "overpass", 700)
a = Arte("outdoor2", 512, 200, "#F0C63C")
a.t(186, 60, "VENDE-SE", 56, "#A3251B", "alfa-slab-one", 400)
a.t(180, 112, "TERRENO COM VISTA", 28, "#22211F", "overpass", 900)
a.t(180, 144, "PARA O TORNADO", 28, "#22211F", "overpass", 900)
a.t(180, 178, "aceito trocar por ônibus", 18, "#5A4A1A", "kalam", 700)
a.p([(360, 26), (490, 26), (452, 66), (470, 86), (430, 112), (446, 132), (420, 180), (408, 132), (416, 108), (384, 84), (394, 62)], "#6A7074")
a.p([(384, 34), (470, 34), (440, 62), (404, 60)], "#8C9296")
# ------------------------------------------------------------------ lojas
LOJAS = [("padaria", "PADARIA PÃO NOSSO", "#7A3B1C", "#F7DDA0", "lobster", 400), ("farmacia", "FARMÁCIA SARA JÁ", "#F1F1EC", "#1F7A54", "overpass", 900),
         ("bazar", "BAZAR TEM DE TUDO", "#C7285C", "#FFF3B8", "bangers", 400), ("acougue", "AÇOUGUE BOI FELIZ", "#9E1C1C", "#FFFFFF", "alfa-slab-one", 400),
         ("salao", "SALÃO DA CIDA", "#6B2C73", "#F9D9EF", "lobster", 400), ("lan", "LAN HOUSE CONEXÃO", "#101E3A", "#5BE0E6", "bungee", 400),
         ("chaveiro", "CHAVEIRO 24 HORAS", "#F2C319", "#1D1D1B", "bebas-neue", 400), ("eletronica", "ELETRÔNICA FAÍSCA", "#23484F", "#FFC531", "oswald", 700),
         ("sorvete", "SORVETERIA GELADÃO", "#CBE9F2", "#D4417C", "lobster", 400), ("papelaria", "PAPELARIA LETRINHA", "#2B5DA8", "#FFFFFF", "kalam", 700),
         ("lanches", "LANCHONETE DO ZÉ", "#E9D9B4", "#B3231B", "alfa-slab-one", 400), ("moveis", "MÓVEIS BOM DESCANSO", "#5B4630", "#F3E6C8", "montserrat", 700),
         ("pet", "PET SHOP AU-AU", "#F4A63A", "#3A2416", "bungee", 400), ("guiche", "BILHETERIA", "#24534F", "#F3EBD6", "oswald", 700)]
for n, t, fundo, cor, fo, pe in LOJAS:
    try:
        F(fo, pe, 20)
    except OSError:
        pe = 700
    a = Arte("loja_" + n, 400, 72, fundo, 1)
    a.r(4, 4, 396, 68, None, cor, 2, 6)
    a.t(200, 37, t, 48, cor, fo, pe, larg=370)
# ------------------------------------------------------------------ placas verdes e de estrada
VD = "#0F5B3A"


def verde(n, w, h, linhas, seta=None):
    a = Arte(n, w, h, VD)
    a.r(4, 4, w - 4, h - 4, None, "#F2F5EE", 3, 10)
    x = w / 2 + (18 if seta in ("esq",) else -18 if seta in ("dir",) else 0)
    for k, (t, px) in enumerate(linhas):
        a.t(x, h * (k + 1) / (len(linhas) + 1) + 2, t, px, "#F2F5EE", "overpass", 800, larg=w - (84 if seta else 24))
    if seta:
        cx = 34 if seta == "esq" else w - 34
        s = -1 if seta == "esq" else 1
        cy = h / 2
        a.p([(cx + s * 16, cy - 20), (cx + s * 16, cy + 6), (cx - s * 10, cy - 20)], "#F2F5EE")
        a.l([(cx - s * 14, cy + 24), (cx + s * 8, cy - 10)], "#F2F5EE", 9)


verde("via_posto", 320, 128, [("POSTO", 34), ("ÚLTIMA GOTA", 34)], "esq")
verde("via_mercado", 320, 128, [("SUPER DONA NENA", 30), ("OFICINA DO BIGODE", 28)], "dir")
verde("via_abrigo", 320, 128, [("BR-EL NIÑO", 26), ("ABRIGO  100 km", 38)])
verde("via_centro", 256, 80, [("BOM SOSSEGO", 32)])
verde("via_provisorio", 320, 128, [("ABRIGO PROVISÓRIO", 30), ("SIGA EM FRENTE", 26)])
for k in range(0, 11):
    a = Arte(f"km{k}", 64, 96, VD)
    a.r(3, 3, 61, 93, None, "#F2F5EE", 2, 6)
    a.t(32, 26, "km", 22, "#F2F5EE", "overpass", 800)
    a.t(32, 62, str(k), 46, "#F2F5EE", "overpass", 900, larg=54)


def losango(n, desenha):
    a = Arte(n, 128, 128, "#8C9089")
    a.p([(64, 2), (126, 64), (64, 126), (2, 64)], "#1B1B19")
    a.p([(64, 7), (121, 64), (64, 121), (7, 64)], "#F2B705")
    a.p([(64, 12), (116, 64), (64, 116), (12, 64)], "#1B1B19")
    a.p([(64, 16), (112, 64), (64, 112), (16, 64)], "#F2B705")
    desenha(a)


K = "#1B1B19"
losango("perigo_vento", lambda a: [a.l([(50, 36), (50, 96)], K, 4), a.p([(52, 38), (92, 44), (88, 58), (52, 62)], K), a.p([(62, 40), (70, 41), (69, 60), (62, 61)], "#F2B705"), a.p([(78, 42), (85, 43), (82, 58), (76, 59)], "#F2B705")])
losango("perigo_curva", lambda a: [a.l([(56, 96), (56, 66), (62, 54), (78, 46)], K, 9), a.p([(74, 32), (96, 42), (78, 60)], K)])
losango("perigo_tornado", lambda a: [a.p([(36, 40), (92, 40), (80, 52), (86, 60), (70, 70), (76, 80), (62, 98), (60, 78), (66, 68), (48, 58), (54, 50)], K)])
losango("perigo_animal", lambda a: [a.e(62, 60, 24, 13, K), a.e(90, 50, 9, 8, K), a.l([(46, 66), (44, 88)], K, 6), a.l([(54, 68), (54, 88)], K, 6), a.l([(74, 68), (74, 88)], K, 6), a.l([(82, 64), (82, 88)], K, 6), a.l([(94, 44), (100, 38)], K, 3), a.l([(38, 56), (32, 70)], K, 3)])
a = Arte("pare", 128, 128, "#8C9089")
o = [(64 + 62 * math.cos(math.radians(22.5 + 45 * k)), 64 + 62 * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
a.p(o, "#F4F2EC")
a.p([(64 + (x - 64) * .92, 64 + (y - 64) * .92) for x, y in o], "#B51E1A")
a.t(64, 67, "PARE", 44, "#F4F2EC", "overpass", 900)
a = Arte("limite60", 128, 128, "#8C9089")
a.e(64, 64, 62, 62, "#B51E1A")
a.e(64, 64, 48, 48, "#F4F2EC")
a.t(64, 67, "60", 56, "#1B1B19", "overpass", 900)
a = Arte("ponto", 96, 144, "#1E4F8C")
a.r(6, 6, 90, 138, None, "#F4F2EC", 3, 8)
a.r(24, 26, 72, 74, "#F4F2EC", None, 0, 8)
a.r(29, 32, 67, 52, "#1E4F8C")
a.e(34, 76, 6, 6, "#F4F2EC")
a.e(62, 76, 6, 6, "#F4F2EC")
a.t(48, 100, "ÔNIBUS", 19, "#F4F2EC")
a.t(48, 120, "LINHA 100", 14, "#F2B705")
a = Arte("rua", 256, 56, "#1E4F8C")
a.r(3, 3, 253, 53, None, "#F4F2EC", 2, 5)
a.t(128, 24, "AV. DA CALMARIA", 25, "#F4F2EC", "overpass", 800)
a.t(128, 44, "BAIRRO SOSSEGO", 12, "#C8D8EA", "overpass", 700)
a = Arte("placa_bus", 192, 64, "#D9D9D4")
a.r(2, 2, 190, 62, None, "#2A4B8C", 3, 6)
a.r(4, 4, 188, 17, "#2A4B8C")
a.t(96, 11, "BRASIL", 11, "#F4F2EC", "overpass", 800)
a.t(96, 42, "JAV0U10", 42, "#1B1B19", "overpass", 900, larg=170)
# ------------------------------------------------------------------ bombas, preços e cartazes
for n, cor, t in (("bomba_diesel", "#23211E", "DIESEL"), ("bomba_gas", "#B3231B", "GASOLINA")):
    a = Arte(n, 128, 224, "#E9E4D6")
    a.r(0, 0, 128, 40, AZ)
    gota(a, 64, 25, 9, LA)
    a.r(12, 50, 116, 112, "#161A18", "#8C9089", 3, 4)
    a.t(110, 66, "000,00", 24, "#FFB43A", "press-start-2p", 400, "rm", larg=92)
    a.t(110, 92, "0,000", 20, "#FFB43A", "press-start-2p", 400, "rm", larg=92)
    a.r(12, 122, 116, 156, cor, None, 0, 4)
    a.t(64, 140, t, 24, "#F4F2EC", "overpass", 900, larg=96)
    a.t(64, 178, "NÃO FUME", 15, "#B3231B", "overpass", 900)
    a.t(64, 200, "SEM LUZ? USE A", 11, "#22211F", "overpass", 700)
    a.t(64, 213, "BOMBA MANUAL ATRÁS", 11, "#22211F", "overpass", 700, larg=118)
a = Arte("precos", 192, 384, AZ, 1)
gota(a, 96, 62, 26, LA)
a.t(96, 104, "ÚLTIMA GOTA", 28, CR, "bebas-neue", 400)
for k, (t, v) in enumerate((("DIESEL", "9,87"), ("GASOLINA", "11,20"), ("ETANOL", "ACABOU"), ("CAFÉ", "GRÁTIS"))):
    y = 128 + k * 62
    a.r(12, y, 180, y + 54, "#101418", "#3C557A", 2, 5)
    a.t(96, y + 13, t, 16, CR, "overpass", 800)
    a.t(96, y + 37, v, 22, "#FFB43A", "press-start-2p", 400, larg=150)
C = [("cartaz_fechado", "#F4F2EC", [("FECHADO", 40, "#B3231B", "overpass", 900), ("por motivo de", 20, "#22211F", "kalam", 700), ("TORNADO", 42, "#22211F", "bangers", 400), ("volto logo (tomara)", 17, "#22211F", "kalam", 700)]),
     ("cartaz_feijao", "#F9DE3C", [("OFERTA!", 34, "#B3231B", "bangers", 400), ("FEIJÃO 1 KG", 22, "#22211F", "overpass", 900), ("8,99", 58, "#B3231B", "alfa-slab-one", 400), ("leve 3 e corra", 17, "#22211F", "kalam", 700)]),
     ("cartaz_agua", "#D9EEF6", [("ÁGUA 20 L", 32, "#17557A", "overpass", 900), ("só 2 por pessoa", 21, "#22211F", "kalam", 700), ("NÃO INSISTA", 28, "#B3231B", "overpass", 900), ("— Dona Nena", 22, "#22211F", "kalam", 700)]),
     ("cartaz_gato", "#F4F2EC", [("PROCURA-SE", 27, "#B3231B", "overpass", 900), ("", 60, "#000000", "overpass", 900), ("atende por PIPOCA", 17, "#22211F", "overpass", 800), ("visto subindo em espiral", 15, "#22211F", "kalam", 700)]),
     ("cartaz_festa", "#2C4F9E", [("ARRAIÁ DO", 24, "#F9DE3C", "bangers", 400), ("BOM SOSSEGO", 30, "#FFFFFF", "bangers", 400), ("CANCELADO", 32, "#F0532D", "overpass", 900), ("(o vento levou a fogueira)", 13, "#FFFFFF", "kalam", 700)]),
     ("cartaz_radio", "#E9E4D6", [("RÁDIO SOSSEGO", 24, "#24534F", "oswald", 700), ("98,7 FM", 38, "#B3231B", "alfa-slab-one", 400), ("frequência de", 16, "#22211F", "overpass", 700), ("EMERGÊNCIA", 24, "#22211F", "overpass", 900)])]
for n, fundo, L in C:
    a = Arte(n, 192, 224, fundo)
    a.r(5, 5, 187, 219, None, "#00000022" if False else "#8A8678", 1.5, 3)
    y = 0
    tot = sum(px for _, px, *_ in L) + 12 * (len(L) - 1)
    y = (224 - tot) / 2
    for t, px, cor, fo, pe in L:
        if t:
            a.t(96, y + px / 2, t, px, cor, fo, pe, larg=172)
        y += px + 12
    if n == "cartaz_gato":
        a.e(96, 108, 30, 26, "#C98A3E")
        a.p([(70, 96), (74, 66), (92, 86)], "#C98A3E")
        a.p([(122, 96), (118, 66), (100, 86)], "#C98A3E")
        for s in (-1, 1):
            a.e(96 + s * 11, 104, 4, 6, "#22211F")
            for k in (-1, 0, 1):
                a.l([(96 + s * 14, 116 + k * 3), (96 + s * 40, 114 + k * 7)], "#22211F", 1)
        a.p([(92, 113), (100, 113), (96, 118)], "#7A2A1E")
# ------------------------------------------------------------------ painel de partidas e quadro de rota
a = Arte("partidas", 512, 200, "#0C0F0E", 2)
a.t(16, 20, "PARTIDAS", 18, "#FFB43A", "press-start-2p", 400, "lm")
a.t(496, 20, "18:47", 18, "#FFB43A", "press-start-2p", 400, "rm")
for k, (h, d, s) in enumerate((("17:30", "SERRA MANSA", "CANCELADO"), ("18:00", "PORTO CALMO", "CANCELADO"), ("18:15", "BRISA LEVE", "VOOU"), ("18:30", "CÉU LIMPO", "CANCELADO"), ("18:50", "ABRIGO KM 100", "EMBARQUE"))):
    y = 56 + 30 * k
    c = "#7DF08A" if s == "EMBARQUE" else "#FF6A3A" if s == "VOOU" else "#E9A13A"
    a.t(16, y, h, 13, c, "press-start-2p", 400, "lm")
    a.t(110, y, d, 13, c, "press-start-2p", 400, "lm")
    a.t(496, y, s, 13, c, "press-start-2p", 400, "rm")
# ------------------------------------------------------------------ prateleiras cheias (faixas de produtos)
R = random.Random(7)
PALETA = ["#C23A2B", "#E0A526", "#2F6F4E", "#2B5DA8", "#EFE6D2", "#7A3B1C", "#D9582A", "#5B2C73", "#3F8FA3", "#C7285C", "#93A23A", "#F0EDE4"]
ROT = {"lata": ["MILHO", "ERVILHA", "MOLHO", "ATUM", "SARDINHA", "DOCE"], "caixa": ["CEREAL", "SABÃO", "LEITE", "BISCOITO", "CHÁ", "GELATINA"],
       "saco": ["ARROZ", "FEIJÃO", "FARINHA", "CAFÉ", "AÇÚCAR", "MACARRÃO"], "garrafa": ["ÁGUA", "SUCO", "ÓLEO", "GUARÁ", "VINAGRE", "LIMPA"]}


def prateleira(n, tipo, w=512, h=84, buraco=.10):
    a = Arte(n, w, h, "#17140F")
    x = 2
    while x < w - 14:
        cor, txt = R.choice(PALETA), R.choice(ROT[tipo])
        lw = {"lata": 26, "caixa": R.choice((34, 40, 46)), "saco": 44, "garrafa": 22}[tipo]
        for _ in range(R.randint(2, 4)):
            if x + lw > w - 2:
                break
            if R.random() > buraco:
                esc = "#1B1B19" if sum(int(cor[i:i + 2], 16) for i in (1, 3, 5)) > 420 else "#FFFFFF"
                if tipo == "lata":
                    a.r(x, 34, x + lw - 2, h - 4, "#B9BCBC", None, 0, 3)
                    a.r(x, 40, x + lw - 2, h - 10, cor)
                    a.r(x, 50, x + lw - 2, 62, esc)
                    a.t(x + lw / 2 - 1, 56.5, txt, 8, cor, "overpass", 900, larg=lw - 4)
                    a.r(x + 3, 38, x + 6, h - 8, "#FFFFFF" if False else mis(cor, .35))
                elif tipo == "caixa":
                    alt = R.choice((14, 20, 10))
                    a.r(x, alt, x + lw - 2, h - 4, cor)
                    a.r(x + 3, alt + 8, x + lw - 5, alt + 26, esc)
                    a.t(x + lw / 2 - 1, alt + 17, txt, 10, cor, "overpass", 900, larg=lw - 10)
                    a.e(x + lw / 2 - 1, h - 20, 8, 8, mis(cor, .4))
                elif tipo == "saco":
                    a.r(x, 24, x + lw - 2, h - 4, cor, None, 0, 7)
                    a.r(x + 4, 18, x + lw - 6, 26, mis(cor, -.25), None, 0, 2)
                    a.e(x + lw / 2 - 1, 52, 16, 14, esc)
                    a.t(x + lw / 2 - 1, 53, txt, 9, cor, "overpass", 900, larg=28)
                else:
                    a.r(x + 6, 10, x + lw - 8, 26, mis(cor, .5))
                    a.r(x, 24, x + lw - 2, h - 4, mis(cor, .25), None, 0, 6)
                    a.r(x, 44, x + lw - 2, 62, esc)
                    a.t(x + lw / 2 - 1, 53.5, txt, 7, cor, "overpass", 900, larg=lw - 3)
            x += lw
        x += R.choice((0, 2, 8))
    a.r(0, h - 4, w, h, "#D8D4C6")


def mis(c, k):
    v = [int(c[i:i + 2], 16) for i in (1, 3, 5)]
    return "#%02X%02X%02X" % tuple(int(q + (255 - q) * k if k > 0 else q * (1 + k)) for q in v)


for n, t in (("prat_lata", "lata"), ("prat_caixa", "caixa"), ("prat_saco", "saco"), ("prat_garrafa", "garrafa"), ("prat_caixa2", "caixa"), ("prat_lata2", "lata")):
    prateleira(n, t)
prateleira("prat_vazia", "lata", buraco=.72)
a = Arte("hortifruti", 512, 64, "#2A2015")
for k in range(8):
    c = ["#D94A2A", "#E9A020", "#6E9A34", "#C73A3A", "#E2C637", "#8A5A2E", "#5E8C3A", "#D97A2A"][k]
    for _ in range(40):
        x, y = k * 64 + R.uniform(8, 56), R.uniform(10, 56)
        a.e(x, y, 8, 7.5, mis(c, R.uniform(-.25, .15)))
        a.e(x - 2, y - 2.5, 2, 1.6, mis(c, .5))
    a.r(k * 64, 0, k * 64 + 3, 64, "#6B4A2A")
a = Arte("faixa_zebra", 256, 32, "#1E1D1B")
for k in range(-1, 9):
    a.p([(k * 32, 32), (k * 32 + 16, 32), (k * 32 + 32, 0), (k * 32 + 16, 0)], "#F2B705")
a = Arte("extintor", 96, 128, "#B51E1A")
a.t(48, 24, "EXTINTOR", 17, "#FFFFFF", "overpass", 900, larg=84)
a.r(34, 48, 62, 112, "#FFFFFF", None, 0, 8)
a.r(42, 38, 54, 50, "#FFFFFF")
a = Arte("saida", 192, 64, "#0E6B3E", 1)
a.t(118, 34, "SAÍDA", 38, "#FFFFFF", "overpass", 900)
a.p([(12, 32), (34, 12), (34, 24), (54, 24), (54, 40), (34, 40), (34, 52)], "#FFFFFF")
a = Arte("doca", 192, 64, "#E3C23A", 0)
a.t(96, 34, "DOCA · CARGA", 28, "#22211F", "overpass", 900, larg=180)
a = Arte("camara_fria", 192, 64, "#17557A", 0)
a.t(96, 34, "CÂMARA FRIA", 28, "#FFFFFF", "overpass", 900, larg=180)
a = Arte("estoque", 192, 64, "#7A2A1E", 0)
a.t(96, 34, "ESTOQUE", 34, "#FFFFFF", "overpass", 900, larg=180)
a = Arte("manual", 192, 64, "#E9E4D6", 0)
a.t(96, 20, "BOMBA MANUAL", 24, "#B3231B", "overpass", 900, larg=180)
a.t(96, 46, "gire a manivela", 20, "#22211F", "kalam", 700)
a = Arte("gerador", 192, 64, "#22211F", 0)
a.t(96, 20, "GERADOR", 26, "#F2B705", "overpass", 900)
a.t(96, 46, "puxe a corda 3x", 20, "#F4F2EC", "kalam", 700)
a = Arte("mapa_rota", 256, 192, "#E9DFC4")
a.l([(20, 160), (70, 140), (90, 90), (150, 80), (170, 120), (236, 40)], "#B3231B", 5)
for (x, y), t, dx, dy in zip(((20, 160), (90, 90), (170, 120), (236, 40)), ("0", "25", "55", "100"), (12, 0, 0, -14), (-18, -16, 18, 18)):
    a.e(x, y, 7, 7, "#22211F")
    a.t(x + dx, y + dy, "km " + t, 12, "#22211F", "overpass", 800)
a.t(128, 16, "LINHA 100 · BOM SOSSEGO → ABRIGO", 12, "#22211F", "overpass", 900, larg=240)
a.t(140, 176, "não confiar no km 40", 14, "#2B5DA8", "kalam", 700)
# ------------------------------------------------------------------ monta a folha (prateleiras por altura)
FOLHA = "placas"


def monta(folha, semente=401):
    """Empacota tudo que está em IMGS na folha (material) e devolve {nome: [u0, v0, u1, v1, proporção, folha]}."""
    reg = {}
    IMGS.sort(key=lambda q: (-q.h, -q.w))
    atlas = Image.new("RGB", (T, T), "#8C8A84")
    x = y = alt = 0
    for q in IMGS:
        if x + q.w + 4 > T:
            x, y, alt = 0, y + alt + 4, 0
        assert y + q.h <= T, "atlas cheio em " + q.nome
        s = q.i.resize((q.w, q.h), Image.LANCZOS)
        for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2), (0, 0)):   # sangria de 2 px
            atlas.paste(s, (max(0, x + dx + 2), max(0, y + dy + 2)))
        reg[q.nome] = [round((x + 2.6) / T, 5), round(1 - (y + 2 + q.h - .6) / T, 5), round((x + 2 + q.w - .6) / T, 5), round(1 - (y + 2.6) / T, 5), round(q.w / q.h, 3)] + ([folha] if folha != "placas" else [])
        x += q.w + 4
        alt = max(alt, q.h)
    print(folha, "ocupada até", y + alt, "de", T, "-", len(reg), "placas")
    cor = np.asarray(atlas, float) / 255
    G = lambda k, *a, **o: ruido(semente + k, *a, n=T, **o)
    suj = G(0, 1.7, 3, 260)
    cor = cor * (.90 + .16 * G(1, 1.2, 60, 1000))[..., None]
    cor = mist(cor, cor * .80 + .10, .42 * nivel(G(2, 2.0, 2, 90), .4, .95))
    cor = mist(cor, hexa("#5A4A3A"), .42 * nivel(suj, .58, .98))
    fer = nivel(G(3, 1.3, 14, 700), .78, .92) * nivel(G(4, 1.8, 2, 40), .52, .8)
    cor = mist(cor, hexa("#7A4526") * (.6 + .8 * G(5, 1.2, 20, 800))[..., None], .75 * fer)
    risco = nivel(G(6, .3, 50, 1000, ay=12), .965, 1) * .5
    cor = mist(cor, cor * .6 + .28, risco)
    h = 14 * G(7, 2.6, 1, 20) + 1.2 * fer * G(8, .9, 40, 900)
    rug = .38 + .28 * suj + .3 * fer
    grava(os.path.join(SAIDA, folha + "_cor.png"), cor)
    grava(os.path.join(SAIDA, folha + "_normal.png"), normal_altura(h, .5) * .5 + .5, 1024)
    grava(os.path.join(SAIDA, folha + "_rugosidade.png"), np.clip(rug, .05, 1), 1024)
    rec = os.path.join(os.path.dirname(SAIDA), "receitas.json")
    Q = json.load(open(rec))
    Q[folha] = dict(nome="LB_" + folha.capitalize(), base="SmoothPlastic", studs=10, padrao="Regular", metal=False, alfa=False, unico=True, tom=[150, 140, 120], rug=.5)
    json.dump(dict(sorted(Q.items())), open(rec, "w"), indent=1, ensure_ascii=False)
    arq = os.path.join(os.path.dirname(SAIDA), "placas.json")
    todas = {k: v for k, v in (json.load(open(arq)) if os.path.exists(arq) else {}).items() if (v[5] if len(v) > 5 else "placas") != folha}
    todas.update(reg)
    json.dump(todas, open(arq, "w"), indent=0, ensure_ascii=False)
    atlas.resize((1500, 1500)).save(f"/tmp/claude-0/s/468859224698/scratchpad/lb/{folha}.png")


def main():
    """uso: letreiros.py [1] [2]   (sem número = todas as folhas)"""
    quais = sys.argv[1:] or ["1", "2"]
    if "1" in quais:
        monta("placas")
    if "2" in quais:
        IMGS.clear()
        from letreiros2 import desenha
        desenha(sys.modules[__name__])
        monta("placas2", 431)


if __name__ == "__main__":
    main()
