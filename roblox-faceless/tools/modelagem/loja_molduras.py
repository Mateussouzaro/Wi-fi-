#!/usr/bin/env python3
"""loja_molduras.py — dos recortes de loja_icones.py saem, em assets/loja/: <item>.png (512, ícone do produto no Roblox: veludo escuro, aro de latão e o
item por cima) e assets/modelos/imagens/loja_<item>.png (256, só o item, para a vitrine do jogo; quadros.py envia).

Dos retratos de uniformes_retratos.py saem o busto da vitrine ("skins", dissolvido embaixo) e assets/modelos/imagens/uni_<traje>.png (324x495, com a sombra
no chão), para o guarda-roupa.

uso (em roblox-faceless/): python3 tools/modelagem/loja_molduras.py <pasta dos recortes> [item ...]
Story: FACELESS-LOJA
"""
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
TEX, SAIDA = os.path.join(RAIZ, "assets/materiais/tex/"), os.path.join(RAIZ, "assets/loja/")
L, K = 512, 3  # lado final e quantas vezes maior se desenha


def fundo():
    """Papel adamascado do corredor no escuro, com um foco de luz atrás do item."""
    n = L * K
    y, x = np.mgrid[0:n, 0:n] / n - .5
    r = np.hypot(x, y * 1.02 + .02)
    p = Image.open(TEX + "papel_vinho_cor.png").convert("RGB").resize((n // 2, n // 2), Image.LANCZOS)
    t = Image.new("RGB", (n, n))
    for i in range(2):
        for j in range(2):
            t.paste(p, (i * n // 2, j * n // 2))
    a = np.asarray(t, float) / 255
    a = a / a.mean() * .5
    foco = np.exp(-(r / .30) ** 2)[..., None]
    cor = np.array([.50, .13, .17]) * (.16 + 1.05 * foco) + np.array([.42, .20, .10]) * .42 * np.exp(-(r / .17) ** 2)[..., None]
    b = np.clip(cor * (.45 + 1.1 * a) * np.clip(1.25 - 1.5 * r[..., None], .10, 1), 0, 1)
    return Image.fromarray((b * 255).astype("uint8"))


def aro(img):
    """Aro de latão com luz de cima, filete escuro e oito rebites; dentro do círculo que o Roblox recorta."""
    n = L * K
    y, x = np.mgrid[0:n, 0:n] / n - .5
    r = np.hypot(x, y)
    ang = np.arctan2(y, x)
    luz = .52 + .34 * np.clip(-np.sin(ang + .5), -1, 1) + .16 * np.cos(3 * ang + .8) ** 8
    R0, R1 = .447, .488
    meio, meia = (R0 + R1) / 2, (R1 - R0) / 2
    perfil = np.sqrt(np.clip(1 - ((r - meio) / meia) ** 2, 0, 1))
    inclina = np.clip((meio - r) / meia, -1, 1) * -np.sin(ang + .5)
    v = np.clip(luz * (.40 + .65 * perfil) + .30 * inclina, .05, 1.25)
    ouro = np.stack([v * .97, v * .74, v * .36], -1) + (np.clip(v - .86, 0, 1) * 1.3)[..., None]
    m = np.clip((meia - np.abs(r - meio)) * n / 1.5, 0, 1)[..., None]
    b = np.asarray(img, float) / 255
    sombra = np.clip(1 - np.exp(-np.clip(R0 - r, 0, 1) / .035), 0, 1)[..., None] * .82 + .18
    b = np.where(r[..., None] < R0, b * sombra, b * .22)
    out = Image.fromarray((np.clip(b * (1 - m) + ouro * m, 0, 1) * 255).astype("uint8"))
    d = ImageDraw.Draw(out)
    for i in range(8):
        a = np.pi / 8 + i * np.pi / 4
        cx, cy, q = n * (.5 + meio * np.cos(a)), n * (.5 + meio * np.sin(a)), n * .0105
        d.ellipse([cx - q, cy - q, cx + q, cy + q], fill=(58, 38, 16))
        d.ellipse([cx - q * .72, cy - q * .86, cx + q * .62, cy + q * .5], fill=(236, 190, 104))
    return out


def recorte(caminho):
    im = Image.open(caminho).convert("RGBA")
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 6 else 0).getbbox())


def sombra(alfa, raio, forca):
    return alfa.filter(ImageFilter.GaussianBlur(raio)).point(lambda v: int(v * forca))


def icone(item, base, maior=1):
    n = L * K
    im = recorte(item)
    w, h = im.size  # o maior tamanho que cabe no círculo de dentro
    f = 2 * .405 * n / np.hypot(w * .93, h * .93) * maior
    im = im.resize((round(w * f), round(h * f)), Image.LANCZOS)
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.10)).enhance(1.05)
    out = base.copy()
    cheio = Image.new("L", (n, n))
    pos = ((n - im.width) // 2, (n - im.height) // 2)
    cheio.paste(im.getchannel("A"), pos)
    halo = sombra(cheio, n * .045, .40)
    out = Image.composite(Image.new("RGB", (n, n), (226, 140, 74)), out, halo.point(lambda v: int(v * .62)))
    out = Image.composite(Image.new("RGB", (n, n), (6, 3, 4)), out, ImageChops.offset(sombra(cheio, n * .014, .85), round(n * .010), round(n * .020)))
    out.paste(im, pos, im)
    return out.resize((L, L), Image.LANCZOS)


def figura(item, lado=256):
    """Só o item, com sombra curta, sem bordas escuras quando o Roblox reduz (a cor continua por baixo do transparente)."""
    im = recorte(item)
    g = 4 * lado
    f = min(g * .94 / im.width, g * .94 / im.height)
    im = im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS)
    tela = Image.new("RGBA", (g, g), (0, 0, 0, 0))
    pos = ((g - im.width) // 2, (g - im.height) // 2)
    a = Image.new("L", (g, g))
    a.paste(im.getchannel("A"), pos)
    s = ImageChops.offset(sombra(a, g * .012, .55), round(g * .006), round(g * .014))
    tela = Image.merge("RGBA", (*Image.new("RGB", (g, g), (10, 5, 6)).split(), s))
    tela.alpha_composite(im, pos)
    b = np.asarray(tela.resize((lado, lado), Image.LANCZOS)).copy()
    b[b[..., 3] == 0, :3] = (30, 18, 16)
    return Image.fromarray(b)


TRAJES = ("mensageiro", "governanta", "zelador", "gerente", "honra")


def busto(caminho):
    """O busto sai cortado na cintura: dissolve a parte de baixo e guarda ao lado do original."""
    b = np.asarray(Image.open(caminho).convert("RGBA")).copy()
    h = b.shape[0]
    y = np.arange(h) / h
    b[..., 3] = (b[..., 3] * (1 - np.clip((y - .80) / .19, 0, 1) ** 1.6)[:, None]).astype("uint8")
    sai = caminho[:-4] + "_busto.png"
    Image.fromarray(b).save(sai)
    return sai


def retrato(caminho, w=324, h=495):
    """O traje inteiro, com a sombra nos pés; mesmo quadro para todos, então o chão e a escala combinam entre os cartões."""
    im = Image.open(caminho).convert("RGBA")
    k = im.width / w
    pe = im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()[3]
    s = Image.new("L", im.size)
    ImageDraw.Draw(s).ellipse([im.width * .17, pe - 13 * k, im.width * .83, pe + 9 * k], fill=205)
    s = s.filter(ImageFilter.GaussianBlur(7 * k))
    tela = Image.merge("RGBA", (*Image.new("RGB", im.size, (10, 5, 6)).split(), s))
    tela.alpha_composite(ImageEnhance.Contrast(im).enhance(1.04))
    b = np.asarray(tela.resize((w, h), Image.LANCZOS)).copy()
    b[b[..., 3] == 0, :3] = (30, 18, 16)
    return Image.fromarray(b)


if __name__ == "__main__":
    pasta, quais = sys.argv[1], sys.argv[2:] or sorted(f[:-4] for f in os.listdir(sys.argv[1]) if f.endswith(".png") and f != "folha.png" and "_busto" not in f)
    os.makedirs(SAIDA, exist_ok=True)
    base = aro(fundo())
    for q in quais:
        a = os.path.join(pasta, q + ".png")
        if q in TRAJES:
            retrato(a).save(os.path.join(SAIDA, "../modelos/imagens", "uni_" + q + ".png"), optimize=True)
            print("uni_" + q)
            continue
        if q == "skins":
            a = busto(a)
        icone(a, base, 1.16 if q == "skins" else 1).save(SAIDA + q + ".png", optimize=True)
        figura(a).save(os.path.join(SAIDA, "../modelos/imagens", "loja_" + q + ".png"), optimize=True)
        print(q)
