"""Folha de texturas dos sobreviventes (Story: LASTBUS-GENTE): pele, rosto, cabelo e roupa de todo mundo numa imagem só, 8 x 8 quadros.

Tudo desenhado aqui (nada baixado). Cada quadro cobre uma parte do corpo uma vez: u dá a volta (0 e 1 nas costas, 0,5 na frente; no rosto,
da esquerda para a direita de quem olha), v sobe. O modelador (lb_gente.py) lê onde está cada quadro em assets/materiais/gente.json.
Quem chama: gerar.py (material `gente`) e, para olhos e bocas, `rostos`.
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

from base import hexa, mist, nivel, ruido, SAIDA

T, LADO = 256, 8
AQUI = os.path.dirname(SAIDA)
U, V = np.meshgrid((np.arange(T) + .5) / T, 1 - (np.arange(T) + .5) / T)
QUADROS = {}


def quadro(f):
    QUADROS[f.__name__] = f
    return f


def rd(s, beta=2., lo=1, hi=90, ax=1., ay=1.):
    return ruido(s, beta, lo, hi, ax, ay, n=T)


def cor(c):
    return hexa(c) if isinstance(c, str) else np.asarray(c, float)


def cheio(c):
    return np.ones((T, T, 1)) * cor(c)[None, None]


def sai(c, h=None, r=.85):
    return np.clip(c, 0, 1), np.full((T, T), .5) if h is None else h, np.ones((T, T)) * r


def faixa(x, a, b, m=.006):
    """1 dentro de a..b, com a beirada macia."""
    return nivel(x, a - m, a + m) * nivel(x, b + m, b - m)


def desenha(f, fundo=0, modo="L", k=4):
    """Desenho vetorial no quadro: f(d, P), com P(u, v) -> pixel (v para cima). Devolve 0..1."""
    im = Image.new(modo, (T * k, T * k), fundo)
    f(ImageDraw.Draw(im), lambda u, v: (u * T * k, (1 - v) * T * k))
    return np.asarray(im.resize((T, T), Image.LANCZOS), float) / 255


def pinta(c, m, tom):
    return mist(c, cheio(tom) * (.94 + .12 * rd(5, 1.6, 2, 60))[..., None], m)


# ---------------------------------------------------------------------------- pano
def pano(c, s, fio=46, trama=.07, dobra=.16, sujo=.10, ax=.5, ay=1.5, uso=.0):
    """Tecido liso: trama fina, dobras largas e desgaste. -> cor, altura"""
    t = np.sin(U * fio * 2 * np.pi) * np.sin(V * fio * 2 * np.pi)
    d = rd(s, 2.6, 1, 9, ax, ay)
    g = rd(s + 1, 1.8, 2, 40)
    base = cheio(c) if not hasattr(c, "ndim") or c.ndim == 1 else c
    k = (1 + trama * t * .6) * (1 - dobra / 2 + dobra * d) * (1 - sujo / 2 + sujo * g)
    out = base * k[..., None]
    if uso:
        out = mist(out, out * .4 + .5, uso * nivel(rd(s + 2, 2.2, 1, 16), .62, .95))
    return out, .5 + .32 * (d - .5) + .05 * t


def letra(nome, peso, tam):
    from letreiros import FT
    return ImageFont.truetype(f"{FT}/node_modules/@fontsource/{nome}/files/{nome}-latin-{peso}-normal.woff2", tam)


def escrito(txt, nome, peso, tam, u, v, asp=None):
    """Letras já encolhidas na largura, para saírem certas no tronco."""
    im = Image.new("L", (T * 4, T * 4), 0)
    f = letra(nome, peso, tam)
    q = Image.new("L", (int(f.getlength(txt)) + 8, tam * 2), 0)
    ImageDraw.Draw(q).text((q.width / 2, tam), txt, font=f, fill=255, anchor="mm")
    q = q.resize((max(1, int(q.width / (asp or AS))), q.height), Image.LANCZOS)
    im.paste(q, (int(u * T * 4 - q.width / 2), int((1 - v) * T * 4 - q.height / 2)))
    return np.asarray(im.resize((T, T), Image.LANCZOS), float) / 255


def costura(c, h, m, tom, forca=.12):
    """Linha pespontada na máscara m (já em tracinhos)."""
    return mist(c, cheio(tom), m), h - forca * m


def pesponto(u0, v0, u1, v1, n=26, larg=.006):
    def f(d, P):
        a, b = np.array(P(u0, v0)), np.array(P(u1, v1))
        for i in range(n):
            p, q = a + (b - a) * (i + .18) / n, a + (b - a) * (i + .78) / n
            d.line([tuple(p), tuple(q)], fill=255, width=max(1, int(larg * T * 4)))
    return desenha(f)


def bainha(c, h, v=.04, tom=.82):
    m = faixa(V, v - .006, v + .006, .004)
    return c * (1 - (1 - tom) * m)[..., None], h - .16 * m


# ---------------------------------------------------------------------------- pele e cabelo
def _pele(c, s):
    n = rd(s, 1.8, 2, 60)
    k = 1 + .07 * (n - .5) + .03 * (rd(s + 1, .6, 30, 110) - .5)
    b = cheio(c) * k[..., None]
    return sai(b * (1 + np.array([.05, -.01, -.03]) * (rd(s + 2, 2.2, 1, 8) - .5)[..., None]), .5 + .05 * (n - .5), .62)


PELES = dict(pele_a="#E3B08C", pele_b="#C98F66", pele_c="#9A6441", pele_d="#6C432B")
for _n, _c in PELES.items():
    QUADROS[_n] = (lambda c, s: lambda: _pele(c, s))(_c, 11 + len(QUADROS))


def _cabelo(c, s, luz=1.0, cacho=False):
    if cacho:                                               # rolinhos
        h = np.zeros((T, T))
        r = np.random.default_rng(s)
        for _ in range(420):
            x, y, a = r.random(), r.random(), r.uniform(.022, .045)
            q = np.hypot((U - x + .5) % 1 - .5, (V - y + .5) % 1 - .5) / a
            h = np.maximum(h, np.where(q < 1, (.45 + .55 * r.random()) * (.55 + .45 * np.cos(q * 9)) * (1 - q ** 4), 0))
        fio = h
    else:
        fio = .65 * rd(s, 1.0, 6, 120, .05, 1) + .35 * rd(s + 1, 1.8, 2, 18, .12, 1)          # fios ao longo de v
    k = (.52 + .86 * fio) * luz
    return sai(cheio(c) * k[..., None] + .05 * nivel(fio, .74, 1)[..., None], fio, .58)


CABELOS = dict(cab_preto=("#33271F", 1, 0), cab_castanho=("#6A432A", 1, 0), cab_grisalho=("#8E8982", 1, 0), cab_branco=("#D9D4C8", 1, 0), cab_cacho=("#3A271D", 1.1, 1), cab_loiro=("#B98A4C", 1, 0))
for _n, _q in CABELOS.items():
    QUADROS[_n] = (lambda q, s: lambda: _cabelo(q[0], s, q[1], q[2]))(_q, 40 + 3 * len(QUADROS))


# ---------------------------------------------------------------------------- roupa
AS = 2.25                                                   # o quadro do tronco dá a volta no corpo: é 2,25 vezes mais largo que alto. Desenho redondo encolhe na largura


def _flores(c, h, s, n, tons, folha, r0=.046, r1=.074, longe=.150):
    r = np.random.default_rng(s)
    P = []
    for _ in range(6000):                                   # espalha sem encostar, dando a volta
        q = r.random(2)
        if all(np.hypot(((q[0] - a + .5) % 1 - .5) * AS, (q[1] - b + .5) % 1 - .5) > longe for a, b, *_ in P):
            P.append((q[0], q[1], r.uniform(r0, r1), r.uniform(0, 6.28), tons[int(r.integers(len(tons)))]))
        if len(P) >= n:
            break

    def petalas(d, Q, qual):
        for x, y, R, a, tom in P:
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    cx, cy = x + dx, y + dy
                    if not (-.1 < cx < 1.1 and -.1 < cy < 1.1):
                        continue
                    q = lambda x_, y_: Q(cx + x_ / AS, cy + y_)
                    if qual == "folha":
                        for k in (0, 1):
                            b = a + 2.1 + k * 2.4
                            e = np.array([np.cos(b), np.sin(b)]) * R * 1.7
                            t = np.array([-np.sin(b), np.cos(b)]) * R * .42
                            d.polygon([q(0, 0), q(*(e / 2 + t)), q(*e), q(*(e / 2 - t))], fill=255)
                    elif qual == "miolo":
                        d.ellipse([*q(-R * .34, R * .34), *q(R * .34, -R * .34)], fill=255)
                    elif tom == qual:
                        for k in range(5):
                            b = a + k * 2 * np.pi / 5
                            e, f = np.cos(b) * R * .62, np.sin(b) * R * .62
                            d.ellipse([*q(e - R * .46, f + R * .46), *q(e + R * .46, f - R * .46)], fill=255)
    c = mist(c, cheio(folha), desenha(lambda d, Q: petalas(d, Q, "folha")))
    for tom in tons:
        c = mist(c, cheio(tom), desenha(lambda d, Q: petalas(d, Q, tom)))
    return mist(c, cheio("#E9BE52"), desenha(lambda d, Q: petalas(d, Q, "miolo"))), h


@quadro
def vestido():
    """Vestido florido da Dona Zefa."""
    c, h = pano("#7C3F55", 101, dobra=0)
    c, h = _flores(c, h, 7, 74, ("#EFD9C8", "#D98A8F", "#E9BE7A"), "#5E7A58")
    d = rd(103, 2.4, 2, 12, 1.6, .35)
    return sai(c * (.80 + .36 * d)[..., None], .5 + .4 * (d - .5), .88)


@quadro
def avental():
    """Avental de algodão cru com bolso e pano de prato (só a frente: u 0..1 = largura do avental)."""
    c, h = pano("#DDD0B4", 111, dobra=.14, sujo=.16)
    b = desenha(lambda d, P: d.rounded_rectangle([*P(.27, .46), *P(.73, .17)], 30, outline=255, width=9))
    c, h = mist(c, c * .72, b), h + .10 * faixa(U, .28, .72) * faixa(V, .18, .45)
    for q in ((.05, .02, .05, .98), (.95, .02, .95, .98), (.05, .035, .95, .035), (.27, .435, .73, .435)):
        c, h = costura(c, h, pesponto(*q, 30), "#9C5148")
    for i in range(3):                                      # barrado xadrez
        c = mist(c, cheio("#A3524A"), .55 * faixa(V, .075 + i * .032, .087 + i * .032) + .0 * U)
    c = mist(c, cheio("#A3524A"), .45 * faixa(V, .07, .152) * (np.sin(U * 2 * np.pi * 26) > .2))
    c = mist(c, c * hexa("#B9925A"), .5 * nivel(rd(113, 2.2, 1, 12), .70, .95))
    return sai(c, h, .9)


@quadro
def croche():
    """Casaquinho de crochê."""
    k = np.abs(np.sin((U * 40 + .5 * np.floor(V * 18)) * np.pi)) * np.abs(np.sin(V * 18 * np.pi))
    c = cheio("#C9A24E") * (.58 + .55 * k)[..., None] * (.92 + .16 * rd(121, 2, 1, 20))[..., None]
    f = faixa(U, .465, .535, .004)                          # abertura da frente e botões
    c = mist(c, cheio("#A8823A"), f * .85)
    b = desenha(lambda d, P: [d.ellipse([*P(.5 - .010, y + .022), *P(.5 + .010, y - .022)], fill=255) for y in (.18, .36, .54, .72)])
    return sai(mist(c, cheio("#5B3A28"), b), .3 + .5 * k + .3 * b, .95)


@quadro
def listra():
    """Camiseta listrada do Bento, com o número da escolinha."""
    c, h = pano("#E8E2D2", 131, dobra=.18)
    c = mist(c, c * hexa("#C2453A") / .9, ((V * 7.0) % 1 < .46).astype(float))
    g = faixa(V, .93, 1.01)
    return sai(mist(c, cheio("#A83A32"), g), h, .92)


@quadro
def sarja():
    """Bermuda e calça de sarja azul."""
    c, h = pano("#3E5A78", 141, fio=60, dobra=.24, uso=.35)
    for u in (.25, .75):
        c, h = costura(c, h, pesponto(u + .012, 0, u + .012, 1, 40), "#C9B48C")
        c = c * (1 - .35 * faixa(U, u - .004, u + .004, .003))[..., None]
    c, h = bainha(c, h, .05)
    return sai(c, h, .9)


@quadro
def jeans():
    """Calça jeans gasta no joelho."""
    d = np.sin((U * 90 + V * 90) * 2 * np.pi)
    c, h = pano("#44597A", 151, dobra=.26, uso=.30)
    c = c * (1 + .07 * d)[..., None]
    joelho = np.exp(-(((U - .5) / .16) ** 2 + ((V - .46) / .12) ** 2))
    c = mist(c, c * .45 + hexa("#A9B8C8") * .55, .8 * joelho * (.55 + .45 * rd(153, 1.2, 8, 90)))
    for u in (.25, .75):
        c, h = costura(c, h, pesponto(u + .012, 0, u + .012, 1, 40), "#C08A46")
        c = c * (1 - .4 * faixa(U, u - .004, u + .004, .003))[..., None]
    c, h = bainha(c, h, .045)
    return sai(c, h, .88)


@quadro
def mochila():
    """Mochila de escola vermelha com adesivos."""
    c, h = pano("#B23A32", 161, fio=70, dobra=.10)
    b = desenha(lambda d, P: d.rounded_rectangle([*P(.16, .52), *P(.84, .08)], 40, outline=255, width=12))
    c, h = mist(c, cheio("#5E2320"), b), h + .16 * faixa(U, .18, .82) * faixa(V, .10, .50)
    e = desenha(lambda d, P: d.polygon([P(.5 + .11 * np.sin(k * np.pi / 5) * (1 if k % 2 == 0 else .42), .30 + .11 * np.cos(k * np.pi / 5) * (1 if k % 2 == 0 else .42)) for k in range(10)], fill=255))
    c = mist(c, cheio("#EFC94C"), e)
    z = faixa(V, .515, .545, .004) + faixa(V, .90, .93, .004)
    return sai(mist(c, cheio("#D9D3C4") * (.6 + .4 * (np.sin(U * 90 * np.pi) > 0))[..., None], np.clip(z, 0, 1)), h, .8)


@quadro
def tenis():
    """Tênis: sola branca, cano colorido, cadarço (v = altura, frente em u 0,5)."""
    c, h = pano("#2F6E8C", 171, dobra=.06)
    c = mist(c, cheio("#E9E4D8"), nivel(V, .30, .27))
    c = mist(c, cheio("#C2453A"), faixa(V, .13, .19))
    lac = desenha(lambda d, P: [d.line([P(.40, .52 + i * .10), P(.60, .56 + i * .10)], fill=255, width=16) for i in range(4)])
    return sai(mist(c, cheio("#F0ECE2"), lac), h + .25 * lac, .75)


@quadro
def jaleco():
    """Uniforme do posto de saúde: gola V, bolso, coração bordado e crachá."""
    c, h = pano("#4FA3A0", 181, dobra=.22)
    gola = desenha(lambda d, P: d.polygon([P(.40, 1), P(.60, 1), P(.5, .78)], fill=255))
    borda = desenha(lambda d, P: d.line([P(.395, 1.0), P(.5, .765), P(.605, 1.0)], fill=255, width=26, joint="curve"))
    c = mist(mist(c, cheio("#F0EDE4"), gola), cheio("#2F7472"), borda)
    bol = desenha(lambda d, P: d.rectangle([*P(.560, .62), *P(.655, .40)], outline=255, width=9))
    c = mist(c, cheio("#2F7472"), bol)
    cor_ = desenha(lambda d, P: (d.ellipse([*P(.587, .545), *P(.609, .497)], fill=255), d.ellipse([*P(.606, .545), *P(.628, .497)], fill=255), d.polygon([P(.588, .512), P(.627, .512), P(.6075, .450)], fill=255)))
    c = mist(c, cheio("#E2574C"), cor_)
    cr = desenha(lambda d, P: d.rounded_rectangle([*P(.372, .60), *P(.432, .40)], 8, fill=255))
    c = mist(c, cheio("#F4F1E8"), cr)
    c = mist(c, cheio("#C58A62"), desenha(lambda d, P: d.ellipse([*P(.386, .580), *P(.418, .500)], fill=255)))
    c = mist(c, cheio("#4A5A66"), desenha(lambda d, P: [d.line([P(.380, y), P(.424, y)], fill=255, width=7) for y in (.465, .435)]))
    c, h = bainha(c, h, .03)
    return sai(c, h + .06 * cr, .9)


@quadro
def calca_saude():
    c, h = pano("#46918F", 191, dobra=.26)
    for u in (.25, .75):
        c = c * (1 - .25 * faixa(U, u - .004, u + .004, .003))[..., None]
    c, h = bainha(c, h, .04)
    return sai(c, h, .9)


def _graxa(c, s, a=.62):
    m = nivel(rd(s, 2.3, 1, 26), a, a + .22)
    return mist(c, c * .30 + hexa("#171512") * .3, .85 * m)


@quadro
def macacao():
    """Macacão azul de mecânico, com graxa (pernas e mangas)."""
    c, h = pano("#33527A", 201, dobra=.26, uso=.2)
    for u in (.25, .75):
        c, h = costura(c, h, pesponto(u, 0, u, 1, 40), "#8FA3BE")
    joelho = np.exp(-(((U - .5) / .17) ** 2 + ((V - .46) / .13) ** 2))
    c, h = bainha(_graxa(mist(c, c * .55, .6 * joelho), 203), h, .045)
    return sai(c, h, .86)


@quadro
def macacao_f():
    """Tronco do macacão: zíper, bolsos e o nome no peito."""
    c, h = pano("#33527A", 211, dobra=.20, uso=.2)
    z = faixa(U, .490, .510, .003)
    c = mist(c, cheio("#B9B4A6") * (.55 + .45 * (np.sin(V * 120 * np.pi) > 0))[..., None], z)
    for u in (.462, .538):
        c, h = costura(c, h, pesponto(u, 0, u, .96, 36), "#8FA3BE")
    for a, b in ((.29, .43), (.57, .71)):
        q = desenha(lambda d, P: (d.rectangle([*P(a, .70), *P(b, .44)], outline=255, width=8), d.line([P(a, .645), P(b, .645)], fill=255, width=8)))
        c, h = mist(c, c * .5, q), h + .08 * faixa(U, a, b) * faixa(V, .44, .70)
    e = desenha(lambda d, P: d.rounded_rectangle([*P(.590, .81), *P(.690, .718)], 12, fill=255))
    c = mist(c, cheio("#E9E2CF"), e)
    return sai(_graxa(mist(c, cheio("#A33B2E"), escrito("Tião", "kalam", 700, 74, .640, .764)), 213, .70), h, .86)


def _xadrez(a, b, c3, s, nu=12, nv=5):
    x, y = (U * nu) % 1, (V * nv) % 1
    c = cheio(a)
    c = mist(c, cheio(b), .62 * ((x < .5).astype(float)))
    c = mist(c, cheio(b), .62 * ((y < .5).astype(float)))
    c = mist(c, cheio(c3), .75 * np.maximum(faixa(x, .73, .77, .01), faixa(y, .73, .77, .01)))
    c, h = pano(c, s, dobra=.22)
    return c, h


def _camisa(c, h, tom, botao="#E9E2CF", v0=0.):
    """Carcela com botões, na frente."""
    f = faixa(U, .468, .532, .003)
    c = mist(c, c * .90, f)
    for u in (.468, .532):
        c = c * (1 - .35 * faixa(U, u - .003, u + .003, .002))[..., None]
    b = desenha(lambda d, P: [d.ellipse([*P(.5 - .008, y + .018), *P(.5 + .008, y - .018)], fill=255) for y in np.linspace(v0 + .10, .86, 5)])
    return mist(c, cheio(botao), b), h + .3 * b


@quadro
def xadrez_verde():
    c, h = _xadrez("#6F8A5B", "#2F4A3A", "#E3D6A8", 221)
    return sai(*_camisa(c, h, None), .92)


@quadro
def xadrez_azul():
    c, h = _xadrez("#B4453C", "#2A3650", "#E3D6C2", 231)
    return sai(*_camisa(c, h, None), .92)


@quadro
def colete():
    """Colete de bolsos do radioamador (frente aberta em u 0,42..0,58: ali aparece a camisa)."""
    c, h = pano("#A08A60", 241, fio=60, dobra=.14, uso=.25)
    for a, b, y0, y1 in ((.21, .37, .50, .74), (.63, .79, .50, .74), (.20, .38, .12, .40), (.62, .80, .12, .40)):
        q = desenha(lambda d, P: (d.rounded_rectangle([*P(a, y1), *P(b, y0)], 14, outline=255, width=8), d.line([P(a, y1 - .07), P(b, y1 - .07)], fill=255, width=9)))
        c, h = mist(c, c * .52, q), h + .16 * faixa(U, a, b) * faixa(V, y0, y1)
    for u in (.43, .57):
        c, h = costura(c, h, pesponto(u, 0, u, 1, 40), "#5E4C30")
    return sai(c, h, .9)


@quadro
def tropical():
    """Camisa de estampa tropical do vendedor."""
    c, h = pano("#1F6F78", 251, dobra=0)
    r = np.random.default_rng(5)

    def folhas(d, P, qual):
        q = np.random.default_rng(9)
        for i in range(60):
            x, y, a, L = q.random(), q.random(), q.uniform(0, 6.28), q.uniform(.13, .22)
            if (i % 3 == 0) != (qual == 1):
                continue
            for dx in (-1, 0, 1):
                e = np.array([np.cos(a), np.sin(a)])
                t = np.array([-e[1], e[0]])
                e, t = e / (AS, 1), t / (AS, 1)
                o = np.array([x + dx, y])
                for s in np.linspace(.12, .95, 7):
                    for l in (-1, 1):
                        m = o + e * L * s
                        k = m + (e * .5 + t * l) * L * .42 * (1 - .55 * s)
                        d.polygon([P(*m), P(*(m + (k - m) * .55 + e * .012)), P(*k), P(*(m + (k - m) * .55 - e * .012))], fill=255)
                d.line([P(*o), P(*(o + e * L))], fill=255, width=6)
    c = mist(c, cheio("#8CC084"), desenha(lambda d, P: folhas(d, P, 0)))
    c = mist(c, cheio("#F2A541"), desenha(lambda d, P: folhas(d, P, 1)))
    c, h = _flores(c, h, 21, 24, ("#F26B5B", "#F7E3B0"), "#2E8B6E", .075, .105, .27)
    d = rd(253, 2.4, 1, 10, .6, 1.4)
    return sai(*_camisa(c * (.82 + .32 * d)[..., None], .5 + .3 * (d - .5), None, "#F4EFE2"), .82)


@quadro
def linho_bege():
    c, h = pano("#C2AE86", 261, fio=52, dobra=.30)
    c = c * (1 - .20 * faixa(U, .492, .508, .006) * nivel(V, .02, .10))[..., None]          # vinco
    for u in (.25, .75):
        c = c * (1 - .25 * faixa(U, u - .004, u + .004, .003))[..., None]
    c, h = bainha(c, h, .04)
    return sai(c, h, .92)


@quadro
def maleta():
    """Maleta do vendedor, forrada de adesivos de cidade."""
    c, h = pano("#7A4A2E", 271, fio=80, dobra=.08, uso=.3)
    r = np.random.default_rng(3)
    for i, tom in enumerate(("#EFC94C", "#E2574C", "#4FA3A0", "#F0EDE4", "#3E5A78", "#D98A8F")):
        x, y, a = .14 + .28 * (i % 3) + r.uniform(-.03, .03), .28 + .42 * (i // 3) + r.uniform(-.04, .04), r.uniform(-.3, .3)

        def est(d, P, borda):
            w, k = .11 - borda * .014, .075 - borda * .014
            Q = [(x + sx * w * np.cos(a) - sy * k * np.sin(a), y + sx * w * np.sin(a) + sy * k * np.cos(a)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            d.polygon([P(*q) for q in Q], fill=255)
        c = mist(mist(c, cheio("#F4F1E8"), desenha(lambda d, P: est(d, P, 0))), cheio(tom), desenha(lambda d, P: est(d, P, 1)))
    return sai(mist(c, c * .75, .5 * nivel(rd(273, 2, 1, 30), .6, .9)), h, .7)


@quadro
def camuflado():
    c = cheio("#7C7A56")
    for i, (tom, a) in enumerate((("#4C5A3A", .54), ("#5B4632", .64), ("#2B2E24", .74))):
        c = mist(c, cheio(tom), nivel(rd(281 + i * 7, 2.6, 2, 14, 1, 1.5), a, a + .02))
    c, h = pano(c, 291, dobra=.22)
    for u in (.25, .75):
        c = c * (1 - .25 * faixa(U, u - .004, u + .004, .003))[..., None]
    return sai(c, h, .92)


@quadro
def farda():
    """Tronco da farda: bolsos, tarja do nome e zíper coberto."""
    c, h, r = camuflado()
    f = faixa(U, .47, .53, .003)
    c = mist(c, c * .86, f)
    for a, b in ((.29, .42), (.58, .71)):
        q = desenha(lambda d, P: (d.rectangle([*P(a, .68), *P(b, .42)], outline=255, width=8), d.polygon([P(a, .68), P(b, .68), P((a + b) / 2, .585)], outline=255, width=7)))
        c, h = mist(c, c * .45, q), h + .10 * faixa(U, a, b) * faixa(V, .42, .68)
    e = desenha(lambda d, P: d.rectangle([*P(.588, .775), *P(.702, .705)], fill=255))
    c = mist(c, cheio("#20241C"), e)
    c = mist(c, cheio("#D9D3B0"), escrito("NUNES", "oswald", 600, 60, .645, .740))
    return sai(c, h, .92)


@quadro
def coturno():
    """Coturno do Cabo Nunes: engraxado, sem um grão de poeira (é a pista de que ele não veio andando pelo mato)."""
    n = rd(301, 2.4, 1, 14)
    c = cheio("#2B2724") * (.88 + .26 * n)[..., None]
    c = c + (.16 * np.exp(-((U - .40) / .035) ** 2) * nivel(V, .20, .34))[..., None]          # risco de brilho no bico e no cano
    c = mist(c, cheio("#171412"), nivel(V, .17, .15))
    lac = desenha(lambda d, P: [d.line([P(.43, .34 + i * .085), P(.57, .37 + i * .085)], fill=255, width=11) for i in range(7)])
    return sai(mist(c, cheio("#6B6255"), lac), .5 + .08 * n + .25 * lac, .22)


@quadro
def bota():
    """Botina de trabalho marrom, com barro."""
    n = rd(311, 2.1, 1, 30)
    c = cheio("#6E4A2E") * (.80 + .40 * n)[..., None]
    c = mist(c, cheio("#241C16"), nivel(V, .17, .15))
    e = faixa(U, .22, .30) * nivel(V, .45, .47) + faixa(U, .70, .78) * nivel(V, .45, .47)
    c = mist(c, cheio("#2A211A") * (.6 + .5 * (np.sin(U * 220 * np.pi) > 0))[..., None], np.clip(e, 0, 1))
    c = mist(c, cheio("#8A5A3A"), .9 * nivel(V + .22 * rd(313, 2, 1, 20), .46, .32))
    return sai(c, n, .7)


@quadro
def sapato_branco():
    n = rd(321, 1.8, 2, 50)
    c = cheio("#E6E2D8") * (.90 + .16 * n)[..., None]
    c = mist(c, cheio("#B9B4A6"), nivel(V, .20, .18))
    lac = desenha(lambda d, P: [d.line([P(.41, .50 + i * .11), P(.59, .54 + i * .11)], fill=255, width=13) for i in range(4)])
    return sai(mist(c, cheio("#FBF9F2"), lac), n * .3 + .3 + .25 * lac, .6)


@quadro
def chinelo():
    """Sandália de couro com o pé aparecendo (Dona Zefa)."""
    c, h, _ = _pele(PELES["pele_c"], 331)
    c = mist(c, cheio("#4A2E1E"), nivel(V, .20, .18))
    t = faixa(V, .45, .72) * nivel(np.abs(U - .5), .34, .32)
    return sai(mist(c, cheio("#7A4A2E") * (.8 + .4 * rd(333, 1.8, 2, 40))[..., None], t), h + .25 * t, .7)


@quadro
def capa():
    """Capa de chuva amarela: vinil, botões de pressão, faixa refletiva."""
    d = rd(341, 2.3, 2, 13, 1.3, .5)
    c = cheio("#E9B52E") * (.78 + .38 * d)[..., None]
    f = faixa(U, .462, .538, .003)
    c = mist(c, c * .88, f)
    b = desenha(lambda d_, P: [d_.ellipse([*P(.5 - .009, y + .020), *P(.5 + .009, y - .020)], fill=255) for y in (.14, .32, .50, .68, .86)])
    c = mist(c, cheio("#F4F1E8"), b)
    r = faixa(V, .20, .28, .003)
    c = mist(c, cheio("#C9CCC6") * (.86 + .2 * (np.sin(U * 160 * np.pi) * np.sin(V * 160 * np.pi)))[..., None], r)
    return sai(c, .5 + .5 * (d - .5) + .2 * b, .32)


@quadro
def meia_escura():
    c, h = pano("#2F3440", 351, fio=70, dobra=.20)
    return sai(c, h, .9)


@quadro
def galocha():
    """Galocha de borracha azul com respingo de lama."""
    n = rd(361, 2.2, 1, 12)
    c = cheio("#2E6E9A") * (.80 + .3 * n)[..., None]
    c = mist(c, cheio("#17405C"), nivel(V, .15, .13) + faixa(V, .95, 1.01))
    c = mist(c, cheio("#7A5638"), .9 * nivel(V + .34 * rd(363, 1.6, 2, 50), .42, .30))
    return sai(c, n, .34)


@quadro
def blusa_moca():
    """Moletom cinza por baixo da capa, com um raio desenhado."""
    c, h = pano("#8D949C", 371, dobra=.20)
    r = desenha(lambda d, P: d.polygon([P(.509, .74), P(.473, .52), P(.50, .52), P(.487, .34), P(.531, .58), P(.504, .58), P(.527, .74)], fill=255))
    return sai(mist(c, cheio("#EFC94C"), r), h, .95)


# ---------------------------------------------------------------------------- miudezas
def _liso(c, s, n=.2, r=.5, m=None):
    g = rd(s, 1.9, 2, 50)
    return sai(cheio(c) * (1 - n / 2 + n * g)[..., None], .5 + .15 * (g - .5), r)


for _n, _q in dict(couro_marrom=("#6B4328", .4, .6), couro_preto=("#2A2623", .4, .5), metal_g=("#A9ABA8", .25, .32), dourado=("#D9A93E", .3, .28), plast_preto=("#24262A", .15, .42), plast_verm=("#B5382F", .15, .4),
                   branco_g=("#EDE9DE", .12, .7), papel_g=("#E6DCC0", .22, .95), lente=("#1E2A33", .08, .08), madeira_g=("#8C6239", .45, .8), boca_dentro=("#5A1F1E", .2, .6), vermelho_g=("#C0392F", .25, .9)).items():
    QUADROS[_n] = (lambda q, s: lambda: _liso(q[0], s, q[1], q[2]))(_q, 400 + 3 * len(QUADROS))


@quadro
def palha_g():
    """Chapéu de palha: trança em espiral."""
    a = np.sin(V * 44 * np.pi) * .5 + .5
    b = np.sin((U * 70 + V * 22) * 2 * np.pi) * .5 + .5
    c = cheio("#D6B77A") * (.62 + .30 * a + .20 * b)[..., None] * (.9 + .2 * rd(451, 2, 1, 30))[..., None]
    return sai(c, .3 + .4 * a + .2 * b, .92)


@quadro
def radio_painel():
    """Painel do rádio portátil: visor, botões e alto-falante."""
    c = cheio("#3A3F3C") * (.88 + .2 * rd(461, 1.8, 2, 60))[..., None]
    c = mist(c, cheio("#E9B34A"), desenha(lambda d, P: d.rounded_rectangle([*P(.10, .88), *P(.90, .62)], 10, fill=255)))
    c = mist(c, cheio("#4A2E12"), desenha(lambda d, P: ([d.line([P(.14 + i * .038, .84), P(.14 + i * .038, .80 - (.03 if i % 5 == 0 else 0))], fill=255, width=6) for i in range(20)], d.line([P(.58, .86), P(.58, .65)], fill=255, width=9))))
    c = mist(c, cheio("#C9C3B0"), desenha(lambda d, P: [d.ellipse([*P(x - .075, .50 + .075), *P(x + .075, .50 - .075)], fill=255) for x in (.20, .44)]))
    c = mist(c, cheio("#B5382F"), desenha(lambda d, P: d.ellipse([*P(.66, .55), *P(.76, .45)], fill=255)))
    f = desenha(lambda d, P: [d.line([P(.12, y), P(.88, y)], fill=255, width=11) for y in np.linspace(.08, .34, 7)])
    return sai(mist(c, cheio("#141614"), f), .5 - .3 * f, .5)


def _pelo(c, s, claro=None):
    f = .6 * rd(s, 1.1, 8, 120, .16, 1) + .4 * rd(s + 1, 2, 1, 14)
    k = cheio(c) * (.82 + .30 * f)[..., None]
    if claro:
        k = mist(k, cheio(claro) * (.78 + .36 * f)[..., None], nivel(rd(s + 2, 2.4, 1, 6), .60, .80))
    return sai(k, f, .92)


QUADROS["pelo"] = lambda: _pelo("#C4823F", 471)
QUADROS["pelo_claro"] = lambda: _pelo("#E6CDA2", 481)

# ---------------------------------------------------------------------------- rostos: a frente da cabeça (pele, sobrancelha, rugas, barba, boca fica à parte)
# quem -> pele, sobrancelha (cor, grossura, inclinação), idade 0..1, barba (cor, 0..1 = cerrada), bochecha, extras
ROSTOS = {
    "zefa": dict(pele="pele_c", sob=("#B9B4AC", .024, .0), idade=1., bochecha=.35),
    "bento": dict(pele="pele_c", sob=("#2A1C14", .022, -.05), idade=0., bochecha=.4, sardas=True),
    "socorro": dict(pele="pele_d", sob=("#1D1410", .022, .02), idade=.25, bochecha=.25, labio="#8A3B3A"),
    "tiao": dict(pele="pele_b", sob=("#A7A29A", .036, .04), idade=.9, bochecha=.3, barba=("#A39C92", .25), graxa=True),
    "abdias": dict(pele="pele_b", sob=("#6E6358", .034, .06), idade=.6, bochecha=.2, barba=("#6E6358", .55)),
    "valdo": dict(pele="pele_b", sob=("#2A1C14", .026, .12), idade=.3, bochecha=.25, barba=("#3A2A20", .30)),
    "nunes": dict(pele="pele_c", sob=("#1D1410", .028, -.10), idade=.05, bochecha=.15),
    "iris": dict(pele="pele_a", sob=("#4A2E1E", .020, .0), idade=0., bochecha=.5, labio="#B5564E", sardas=True),
    "genival": dict(pele="pele_a", sob=("#4A382A", .036, .02), idade=.6, bochecha=.45, barba=("#7A6A5C", .5)),
}


def _rosto(q, s):
    c, h, r = _pele(PELES[q["pele"]], s)
    base = cor(PELES[q["pele"]])
    esc = base * np.array([.62, .50, .46])
    g = lambda u, v, a, b: np.exp(-(((U - u) / a) ** 2 + ((V - v) / b) ** 2))
    # luz pintada: covinha dos olhos, sombra do nariz e do queixo, testa clara
    c = mist(c, cheio(esc), .34 * (g(.31, .60, .12, .075) + g(.69, .60, .12, .075)))
    c = mist(c, cheio(esc), .30 * g(.5, .385, .085, .035) + .22 * nivel(V, .16, .0))
    c = mist(c, cheio(np.clip(base * 1.16, 0, 1)), .35 * g(.5, .86, .26, .10) + .28 * g(.5, .50, .035, .12))
    c = mist(c, cheio(base * np.array([1.05, .66, .62])), q["bochecha"] * (g(.20, .40, .10, .075) + g(.80, .40, .10, .075)))
    # beirada: volta à cor da pele do resto da cabeça (a emenda some)
    puro = _pele(PELES[q["pele"]], s)[0]
    c = mist(puro, c, faixa(U, .07, .93, .05) * nivel(V, .0, .07) * nivel(V, 1., .93))
    i = q["idade"]
    if i > .1:
        def rugas(d, P):
            w = 7
            for k in range(3 if i > .5 else 1):
                y = .845 + k * .036
                d.line([P(.28 + .44 * t, y + .012 * np.sin(t * 9 + k)) for t in np.linspace(.08 * k, 1 - .08 * k, 14)], fill=int(150 * i), width=w)
            for l in (-1, 1):
                d.line([P(.5 + l * (.135 + .075 * t), .40 - .17 * t) for t in np.linspace(0, 1, 10)], fill=int(210 * i), width=w + 3)
                for k in range(3):
                    d.line([P(.5 + l * (.335 + .055 * t), .585 + (k - 1) * .026 * (1 + 1.4 * t)) for t in np.linspace(0, 1, 5)], fill=int(170 * i), width=w - 1)
                d.arc([*P(.5 + l * .19 - .085, .585), *P(.5 + l * .19 + .085, .490)], 25, 155, fill=int(190 * i), width=w)
        c = mist(c, cheio(esc), .55 * nd.gaussian_filter(desenha(rugas), .8))
    if q.get("sardas"):
        r_ = np.random.default_rng(s)
        m = desenha(lambda d, P: [d.ellipse([*P(x - .007, y + .007), *P(x + .007, y - .007)], fill=255) for x, y in [(.5 + l * r_.uniform(.10, .30), r_.uniform(.38, .47)) for l in (-1, 1) for _ in range(11)]])
        c = mist(c, cheio(esc), .55 * m)
    if q.get("barba"):
        tom, a = q["barba"]
        m = nivel(V, .40, .24) * nivel(np.abs(U - .5), .02, .12) + nivel(V, .20, .10) + faixa(V, .305, .375, .02) * nivel(np.abs(U - .5), .22, .16)
        c = mist(c, cheio(tom) * (.65 + .6 * rd(s + 5, .7, 20, 120))[..., None], np.clip(m, 0, 1) * a)
    if q.get("graxa"):
        c = mist(c, cheio("#1D1A17"), .75 * g(.76, .41, .06, .022) * (.6 + .4 * rd(s + 7, 1.2, 5, 90)))
    ct, w, inc = q["sob"]

    def sobr(d, P):
        r_ = np.random.default_rng(s + 9)
        for l in (-1, 1):
            t = np.linspace(0, 1, 16)
            x = .5 + l * (.095 + .215 * t)
            y = .725 + .035 * np.sin(t * 2.6) - inc * (.5 - t) * -1 * .5 * (1 if inc > 0 else 1)
            e = w * np.clip(np.sin((.16 + .84 * (1 - t)) * 2.2), .18, 1)
            d.polygon([P(a, b + k) for a, b, k in zip(x, y, e)] + [P(a, b - k * .8) for a, b, k in zip(x[::-1], y[::-1], e[::-1])], fill=255)
            for _ in range(26):
                k = int(r_.integers(1, 15))
                d.line([P(x[k], y[k] - e[k] * .6), P(x[k] + l * .022, y[k] + e[k] * r_.uniform(.7, 1.5))], fill=255, width=5)
    c = mist(c, cheio(ct), desenha(sobr))
    return sai(c, h, .60)


for _k, _q in ROSTOS.items():
    QUADROS["rosto_" + _k] = (lambda q, s: lambda: _rosto(q, s))(_q, 500 + 11 * len(QUADROS))


# ---------------------------------------------------------------------------- montagem
def lugar(i):
    return i % LADO, i // LADO


def indice():
    """nome -> [u0, v0, u1, v1] com folga de um pixel e meio (sem vazar o vizinho)."""
    f = 1.5 / T
    out = {}
    for i, n in enumerate(QUADROS):
        x, y = lugar(i)
        out[n] = [(x + f) / LADO, 1 - (y + 1 - f) / LADO, (x + 1 - f) / LADO, 1 - (y + f) / LADO]
    return out


def atlas():
    """cor, normal, rugosidade da folha inteira (2048 px)."""
    assert len(QUADROS) <= LADO * LADO, len(QUADROS)
    L = T * LADO
    C, Nm, R = np.ones((L, L, 3)) * .5, np.zeros((L, L, 3)), np.ones((L, L)) * .8
    Nm[..., 2] = 1
    for i, (n, f) in enumerate(QUADROS.items()):
        c, h, r = f()
        x, y = lugar(i)
        s = np.s_[y * T:(y + 1) * T, x * T:(x + 1) * T]
        h = nd.gaussian_filter(h, .7)
        dy, dx = np.gradient(h)
        v = np.stack([-dx * 9, dy * 9, np.ones_like(h)], -1)
        C[s], Nm[s], R[s] = c, v / np.linalg.norm(v, axis=-1, keepdims=True), r
    json.dump(indice(), open(os.path.join(AQUI, "gente.json"), "w"), indent=1)
    return C, Nm, R


# ---------------------------------------------------------------------------- olhos e bocas (folha com transparência, 1024 px)
OLHOS = {"castanho": "#5B3A22", "preto": "#2A1A12", "verde": "#5E7A4A", "azul": "#4A7A9A"}
# nome -> (coluna, linha, largura, altura) em quadros de 128 px
R_LUGAR = {}


def rostos():
    """Olhos abertos, assustados e fechados (por cor de olho e pele) e bocas (fechada, sorriso, falando, susto, com e sem batom)."""
    k, L = 4, 1024
    im = Image.new("RGBA", (L * k, L * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    hx = lambda c: tuple(int(v * 255) for v in cor(c)) + (255,)
    R_LUGAR.clear()
    pos = [0, 0]

    def cela(nome, w, h, f):
        if pos[0] + w > 8:
            pos[0], pos[1] = 0, pos[1] + 1
        x, y = pos
        pos[0] += w
        R_LUGAR[nome] = [x / 8 + .002, 1 - (y + h) / 8 + .002, (x + w) / 8 - .002, 1 - y / 8 - .002]
        ox, oy, W, H = x * 128 * k, y * 128 * k, w * 128 * k, h * 128 * k
        f(lambda u, v: (ox + u * W, oy + (1 - v) * H), 128 * k)

    def olhos(P, S, iris, abre, palp, cil, olheira=False):
        for l in (-1, 1):
            cx, cy, rx, ry = .5 + l * .245, .50, .150, .40 * abre
            d.ellipse([*P(cx - rx - .012, cy + ry + .05), *P(cx + rx + .012, cy - ry - .03)], fill=hx(palp))
            d.ellipse([*P(cx - rx, cy + ry), *P(cx + rx, cy - ry)], fill=hx("#F6F1E6"))
            a, b = .080, .235 if abre <= 1 else .20
            ix = cx - l * .012
            d.ellipse([*P(ix - a, cy + b * 1.12), *P(ix + a, cy - b * 1.12)], fill=hx(iris))
            d.ellipse([*P(ix - a * .55, cy + b * .62), *P(ix + a * .55, cy - b * .62)], fill=hx("#15100C"))
            d.ellipse([*P(ix + a * .10, cy + b * .86), *P(ix + a * .58, cy + b * .26)], fill=(255, 255, 255, 255))
            t = np.linspace(.12, np.pi - .12, 22)
            top = [P(cx + rx * 1.08 * np.cos(q), cy + ry * 1.05 * np.sin(q)) for q in t]
            d.line(top, fill=hx("#1B120D"), width=int(S * (.055 if cil else .038)), joint="curve")
            if cil:
                for q in ((.20, .34, .48) if l > 0 else (np.pi - .20, np.pi - .34, np.pi - .48)):
                    e = np.array([np.cos(q), np.sin(q)])
                    d.line([P(cx + rx * 1.05 * e[0], cy + ry * 1.02 * e[1]), P(cx + rx * 1.36 * e[0], cy + ry * 1.36 * e[1] + .03)], fill=hx("#1B120D"), width=int(S * .030))

    def fechado(P, S, palp, cil):
        for l in (-1, 1):
            cx, rx = .5 + l * .245, .150
            d.ellipse([*P(cx - rx, .82), *P(cx + rx, .20)], fill=hx(palp))
            t = np.linspace(np.pi + .15, 2 * np.pi - .15, 20)
            d.line([P(cx + rx * np.cos(q), .46 + .24 * np.sin(q)) for q in t], fill=hx("#1B120D"), width=int(S * .045), joint="curve")

    palp = {n: tuple(np.clip(cor(c) * .86, 0, 1)) for n, c in PELES.items()}
    for quem, (iris, pele, cil) in OLHAR.items():
        cela(f"olho_{quem}", 2, 1, lambda P, S: olhos(P, S, OLHOS[iris], .86, palp[pele], cil))
        cela(f"susto_{quem}", 2, 1, lambda P, S: olhos(P, S, OLHOS[iris], 1.08, palp[pele], cil))
    for n in PELES:
        cela(f"fecha_{n}", 2, 1, lambda P, S: fechado(P, S, palp[n], False))

    def boca(P, S, tipo, labio):
        lab, esc = hx(labio), hx("#4A1816")
        if tipo == "calma":
            t = np.linspace(0, 1, 20)
            d.line([P(.16 + .68 * q, .54 - .10 * np.sin(q * np.pi)) for q in t], fill=esc, width=int(S * .040), joint="curve")
            d.line([P(.34 + .32 * q, .34 - .04 * np.sin(q * np.pi)) for q in t], fill=lab, width=int(S * .045), joint="curve")
        elif tipo == "sorriso":
            t = np.linspace(np.pi, 2 * np.pi, 26)
            Q = [(.5 + .36 * np.cos(q), .62 + .40 * np.sin(q)) for q in t]
            d.polygon([P(*q) for q in Q], fill=esc)
            d.polygon([P(.17, .62), P(.83, .62), P(.78, .47), P(.22, .47)], fill=hx("#F6F1E6"))
            d.line([P(*q) for q in [(.13, .64)] + Q[1:-1] + [(.87, .64)]], fill=lab, width=int(S * .045), joint="curve")
            d.line([P(.13, .64), P(.87, .64)], fill=lab, width=int(S * .035))
        elif tipo == "fala":
            d.ellipse([*P(.24, .80), *P(.76, .18)], fill=lab)
            d.ellipse([*P(.29, .74), *P(.71, .25)], fill=esc)
            d.chord([*P(.31, .74), *P(.69, .40)], 180, 360, fill=hx("#F6F1E6"))
            d.ellipse([*P(.38, .42), *P(.62, .24)], fill=hx("#B5524E"))
        else:                                               # susto
            d.ellipse([*P(.30, .92), *P(.70, .08)], fill=lab)
            d.ellipse([*P(.345, .86), *P(.655, .15)], fill=esc)
    for nome, lab in (("a", "#A8604E"), ("b", "#7E4334"), ("c", "#A8453F")):
        for tipo in ("calma", "sorriso", "fala", "susto"):
            cela(f"boca_{tipo}_{nome}", 1, 1, lambda P, S: boca(P, S, tipo, lab))
    a = np.asarray(im.resize((L, L), Image.LANCZOS), float) / 255
    alfa = a[..., 3]
    # sem auréola escura: a cor transparente herda a do vizinho pintado
    ij = nd.distance_transform_edt(alfa < .5, return_distances=False, return_indices=True)
    c = a[..., :3][tuple(ij)]
    json.dump(R_LUGAR, open(os.path.join(AQUI, "rostos.json"), "w"), indent=1)
    n = np.zeros((L, L, 3))
    n[..., 2] = 1
    return c, n, np.full((L, L), .35), alfa


OLHAR = {"zefa": ("castanho", "pele_c", False), "bento": ("castanho", "pele_c", False), "socorro": ("preto", "pele_d", True), "tiao": ("azul", "pele_b", False), "abdias": ("castanho", "pele_b", False),
         "valdo": ("verde", "pele_b", False), "nunes": ("preto", "pele_c", False), "iris": ("verde", "pele_a", True), "genival": ("castanho", "pele_a", False)}
