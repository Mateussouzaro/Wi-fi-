#!/usr/bin/env python3
"""gerar_icones.py — draws the game's own flat cartoon icons (Story: ROUBE-BONITO-UI).

Original vector-style art drawn with PIL masks (no external art): each icon is a list of parts (mask + colour); every part
gets a vertical shade, a glossy highlight and a dark outline, and the whole icon a thicker outer outline
(art direction: dark stroke 40,40,60, bright flat colours). Drawn at 512 px, saved at 256 px.

usage (from roblox-roube-um-carro/): python3 tools/icones/gerar_icones.py [out_dir]   (default assets/ui/icones)
Writes <name>.png per icon and _folha.png (contact sheet, review only, not uploaded).
"""
import math, pathlib, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

S = 512
OUT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "assets/ui/icones")
CONTORNO = (40, 40, 60)
FONTE = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def nova():
    return Image.new("L", (S, S), 0)


def elipse(x0, y0, x1, y1):
    m = nova(); ImageDraw.Draw(m).ellipse((x0, y0, x1, y1), fill=255); return m


def ret(x0, y0, x1, y1, r=0):
    m = nova(); ImageDraw.Draw(m).rounded_rectangle((x0, y0, x1, y1), r, fill=255); return m


def poli(pts):
    m = nova(); ImageDraw.Draw(m).polygon(pts, fill=255); return m


def arco(caixa, a0, a1, w):
    m = nova(); ImageDraw.Draw(m).arc(caixa, a0, a1, fill=255, width=w); return m


def texto(s, cx, cy, tam):
    m = nova(); d = ImageDraw.Draw(m); f = ImageFont.truetype(FONTE, tam)
    d.text((cx, cy), s, font=f, fill=255, anchor="mm"); return m


def uniao(*ms):
    r = ms[0]
    for m in ms[1:]: r = ImageChops.lighter(r, m)
    return r


def menos(a, b):
    return ImageChops.subtract(a, b)


def girar(m, graus, centro=(S / 2, S / 2)):
    return m.rotate(graus, resample=Image.BICUBIC, center=centro)


def dilatar(m, px):
    if px <= 0: return m
    b = m.filter(ImageFilter.GaussianBlur(px * 0.55))
    return b.point(lambda v: 255 if v > 10 else int(v * 25.5))


def tom(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def pintar(img, mask, cor, brilho=True):
    """Fill with a vertical shade (lighter top, darker bottom) and a glossy highlight on the upper part."""
    bb = mask.getbbox()
    if not bb: return
    x0, y0, x1, y1 = bb
    grad = Image.new("RGB", (S, S), cor)
    d = ImageDraw.Draw(grad)
    for y in range(y0, y1 + 1):
        t = (y - y0) / max(1, y1 - y0)
        d.line((0, y, S, y), fill=tom(cor, 1.12 - 0.3 * t))
    img.paste(grad, (0, 0), mask)
    if brilho and (x1 - x0) > 40 and (y1 - y0) > 40:
        hl = elipse(x0 + (x1 - x0) * 0.12, y0 + (y1 - y0) * 0.06, x0 + (x1 - x0) * 0.62, y0 + (y1 - y0) * 0.38)
        dentro = ImageChops.multiply(hl, mask.filter(ImageFilter.MinFilter(9)))
        branco = Image.new("RGB", (S, S), (255, 255, 255))
        img.paste(branco, (0, 0), dentro.point(lambda v: int(v * 0.38)))


def compor(partes, borda=26):
    """partes = [(mask, cor, opts)] painted in order; returns RGBA 256 px."""
    img = Image.new("RGB", (S, S), CONTORNO)
    alfa = dilatar(uniao(*[p[0] for p in partes]), borda)
    for p in partes:
        mask, cor = p[0], p[1]
        o = p[2] if len(p) > 2 else {}
        contorno = o.get("contorno", 12)
        if contorno:
            img.paste(Image.new("RGB", (S, S), CONTORNO), (0, 0), dilatar(mask, contorno))
        pintar(img, mask, cor, o.get("brilho", True))
    rgba = img.convert("RGBA")
    rgba.putalpha(alfa)
    return rgba.resize((256, 256), Image.LANCZOS)


OURO, LARANJA, VERMELHO, VERDE, AZUL = (255, 200, 40), (255, 140, 30), (240, 60, 70), (70, 210, 90), (50, 150, 255)
ROXO, ROSA, CIANO, BRANCO, CINZA = (150, 80, 255), (255, 90, 170), (30, 210, 230), (250, 250, 255), (150, 165, 190)


def chave():
    anel = menos(elipse(40, 150, 240, 350), elipse(100, 210, 180, 290))
    haste = ret(220, 220, 470, 280, 20)
    dentes = uniao(ret(380, 270, 420, 340, 10), ret(430, 270, 465, 320, 10))
    return compor([(uniao(haste, dentes), OURO), (anel, OURO)])


def carro():
    cab = ret(140, 120, 370, 260, 60)
    vidro = uniao(ret(170, 148, 250, 236, 24), ret(268, 148, 345, 236, 24))
    corpo = ret(40, 220, 472, 360, 56)
    faixa = ret(70, 278, 442, 300, 10)
    farol = ret(420, 250, 462, 285, 14)
    rodas = uniao(elipse(80, 310, 200, 430), elipse(312, 310, 432, 430))
    cubos = uniao(elipse(118, 348, 162, 392), elipse(350, 348, 394, 392))
    return compor([(cab, VERMELHO), (vidro, (160, 225, 255), {"contorno": 8}), (corpo, VERMELHO), (faixa, BRANCO, {"contorno": 0, "brilho": False}),
                   (farol, (255, 240, 160), {"contorno": 8}), (rodas, (50, 50, 64)), (cubos, (210, 215, 230), {"contorno": 6})])


def moeda(simbolo="$", cor=OURO, tam=230):
    return compor([(elipse(50, 50, 462, 462), cor), (elipse(110, 110, 402, 402), tom(cor, 0.86), {"contorno": 8, "brilho": False}),
                   (texto(simbolo, 256, 262, tam), BRANCO, {"contorno": 10, "brilho": False})])


def garagem():
    predio = poli([(60, 220), (256, 70), (452, 220), (452, 450), (60, 450)])
    teto = uniao(poli([(30, 230), (256, 50), (482, 230), (450, 262), (256, 112), (62, 262)]))
    porta = ret(140, 260, 372, 450, 14)
    listras = uniao(*[ret(150, y, 362, y + 14, 6) for y in (295, 335, 375, 415)])
    return compor([(predio, (120, 200, 255)), (teto, VERMELHO), (porta, CINZA, {"contorno": 10}),
                   (listras, tom(CINZA, 0.7), {"contorno": 0, "brilho": False})])


def chave_inglesa():
    cabo = ret(226, 160, 286, 470, 30)
    cabeca = menos(elipse(166, 30, 346, 210), ret(226, 20, 286, 120, 8))
    m = girar(uniao(cabo, cabeca), -40)
    return compor([(m, (175, 190, 215))])


def engrenagem():
    dentes = [girar(ret(226, 30, 286, 120, 12), a) for a in range(0, 360, 45)]
    corpo = menos(uniao(elipse(96, 96, 416, 416), *dentes), elipse(196, 196, 316, 316))
    return compor([(corpo, (170, 120, 255))])


def album():
    paginas = ret(100, 70, 450, 450, 24)
    capa = ret(62, 50, 420, 440, 30)
    lombada = ret(62, 50, 120, 440, 20)
    estrela = estrela_m(241, 240, 110, 48)
    return compor([(paginas, BRANCO), (capa, ROXO), (lombada, tom(ROXO, 0.75), {"brilho": False}), (estrela, OURO, {"contorno": 10})])


def estrela_m(cx, cy, r1, r2, pontas=5):
    pts = []
    for i in range(pontas * 2):
        a = -math.pi / 2 + i * math.pi / pontas
        r = r1 if i % 2 == 0 else r2
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return poli(pts)


def trofeu():
    taca = uniao(ret(130, 50, 382, 150, 10), elipse(130, 50, 382, 300))
    alcas = uniao(arco((50, 80, 190, 230), 90, 270, 34), arco((322, 80, 462, 230), 270, 90, 34))
    haste = ret(226, 280, 286, 380, 10)
    base = ret(140, 370, 372, 450, 20)
    return compor([(alcas, OURO), (taca, OURO), (haste, tom(OURO, 0.9)), (base, (160, 100, 60))])


def sacola():
    alca = arco((160, 40, 352, 230), 180, 360, 34)
    corpo = poli([(80, 150), (432, 150), (462, 450), (50, 450)])
    corpo = ImageChops.multiply(corpo, ret(40, 140, 472, 460, 40))
    return compor([(alca, tom(LARANJA, 0.8)), (corpo, LARANJA), (estrela_m(256, 310, 80, 34), BRANCO, {"contorno": 10})])


def rastro():
    partes = []
    for i, (y, x0, cor) in enumerate(((120, 60, CIANO), (230, 20, AZUL), (340, 90, ROXO))):
        partes.append((ret(x0, y, 400 - i * 10, y + 64, 32), cor))
    partes.append((elipse(360, 180, 480, 330), OURO))
    return compor(partes)


def raio():
    return compor([(poli([(300, 30), (110, 290), (240, 290), (190, 482), (402, 200), (268, 200), (340, 30)]), OURO)])


def lanche():
    cone = poli([(150, 250), (362, 250), (256, 490)])
    bolas = uniao(elipse(130, 150, 280, 290), elipse(232, 150, 382, 290))
    topo = elipse(180, 50, 332, 200)
    cereja = elipse(236, 20, 290, 74)
    return compor([(cone, (230, 170, 100)), (bolas, ROSA), (topo, BRANCO), (cereja, VERMELHO, {"contorno": 8})])


def tinta():
    alca = arco((120, 60, 392, 330), 200, 340, 26)
    balde = poli([(110, 180), (402, 180), (372, 460), (140, 460)])
    tampa = elipse(100, 150, 412, 220)
    pingo = uniao(ret(140, 160, 372, 250, 30), ret(180, 200, 222, 330, 21), ret(300, 200, 340, 290, 20))
    return compor([(alca, CINZA), (balde, (120, 200, 255)), (tampa, tom(AZUL, 0.8), {"brilho": False}), (pingo, ROSA, {"contorno": 8})])


def fusao():
    m = nova(); d = ImageDraw.Draw(m)
    for k in range(3):
        a0 = k * 120
        d.arc((70 + k * 40, 70 + k * 40, 442 - k * 40, 442 - k * 40), a0, a0 + 210, fill=255, width=46)
    return compor([(m, ROXO), (elipse(206, 206, 306, 306), ROSA), (estrela_m(400, 110, 70, 26, 4), OURO, {"contorno": 8})])


def mira():
    an1 = menos(elipse(40, 40, 472, 472), elipse(100, 100, 412, 412))
    an2 = menos(elipse(160, 160, 352, 352), elipse(210, 210, 302, 302))
    cruz = uniao(ret(236, 10, 276, 150, 14), ret(236, 362, 276, 502, 14), ret(10, 236, 150, 276, 14), ret(362, 236, 502, 276, 14))
    return compor([(an1, VERMELHO), (an2, VERMELHO), (cruz, BRANCO, {"contorno": 8}), (elipse(236, 236, 276, 276), VERMELHO, {"contorno": 6})])


def escudo():
    fora = poli([(256, 30), (450, 90), (430, 300), (256, 480), (82, 300), (62, 90)])
    dentro = poli([(256, 90), (395, 135), (380, 290), (256, 420), (132, 290), (117, 135)])
    return compor([(fora, AZUL), (dentro, (120, 200, 255), {"contorno": 8}), (estrela_m(256, 240, 90, 38), OURO, {"contorno": 8})])


def etiqueta():
    corpo = menos(poli([(40, 256), (170, 110), (470, 110), (470, 402), (170, 402)]), elipse(130, 226, 190, 286))
    corpo = ImageChops.multiply(corpo, ret(30, 100, 480, 412, 40))
    return compor([(corpo, VERDE), (texto("$", 330, 262, 210), BRANCO, {"contorno": 10, "brilho": False})])


ICONES = {
    "chave": chave, "carro": carro, "moeda": moeda, "garagem": garagem, "chave_inglesa": chave_inglesa, "engrenagem": engrenagem,
    "album": album, "trofeu": trofeu, "sacola": sacola, "rastro": rastro, "raio": raio, "lanche": lanche, "tinta": tinta,
    "fusao": fusao, "rs": lambda: moeda("R$", VERDE, 170), "mira": mira, "escudo": escudo, "etiqueta": etiqueta,
}

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    folha = Image.new("RGBA", (6 * 140, 3 * 140), (30, 48, 112, 255))
    for i, (nome, fn) in enumerate(ICONES.items()):
        im = fn()
        im.save(OUT / f"{nome}.png")
        folha.alpha_composite(im.resize((128, 128), Image.LANCZOS), (6 + (i % 6) * 140, 6 + (i // 6) * 140))
        print("gerou", nome)
    folha.save(OUT / "_folha.png")
