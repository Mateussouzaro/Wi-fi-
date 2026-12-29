#!/usr/bin/env python3
"""Art of the drift and turbo effects (StarterPlayerScripts/EfeitosCarro.client.luau), drawn here, uploaded by
tools/enviar_imagens.py. Transparent PNGs, no text. The particle ones are white/grey: the ParticleEmitter's Color
tints them (orange, the turbo's blue core), so one flame serves every exhaust. A ParticleEmitter shows its texture
on a square, so the particle ones are square; the long shapes sit in the middle of the square.

  efeito_fumaca.png  tyre smoke: a billowing puff (lumps of soft noise), lit from above, soft edges (256x256)
  efeito_chama.png   a flame tongue: round white-hot base at the bottom, licking up to a thin tip (256x256);
                     the emitter aligns the picture's up with the particle's motion, so the tip trails behind
  efeito_faisca.png  a spark streak: bright head, tapering glowing tail (128x128)
  efeito_clarao.png  the backfire flash: white core, glow and uneven rays (256x256)
  efeito_marca.png   a skid mark: dark rubber smear with the tread's long grooves, soft sides; repeats from top to
                     bottom so the pieces of a mark join up (128x512, a Decal on top of a thin part)

Everything is drawn from fixed seeds: the same files every run (enviar_imagens.py only sends changed ones).

usage: python3 tools/arte_efeitos.py <folder> && python3 tools/enviar_imagens.py <folder>
       python3 tools/arte_efeitos.py <folder> --folha <sheet.png>   (also the contact sheet for the QA evidence:
       each texture on a checkerboard, on asphalt grey, and tinted the way the emitters tint it in the game)
"""
import os, sys

import numpy as np
from PIL import Image


def ruido(h, w, escala, oitavas, seed, periodico_y=False):
    """fractal value noise in 0..1 (bilinear-interpolated random grids, halved amplitude per octave)"""
    rng = np.random.default_rng(seed)
    total, amp, soma = np.zeros((h, w)), 1.0, 0.0
    for o in range(oitavas):
        gy, gx = max(2, int(h / escala * 2 ** o)), max(2, int(w / escala * 2 ** o))
        grade = rng.random((gy + 1, gx + 1))
        if periodico_y:
            grade[-1, :] = grade[0, :]  # the last row repeats the first: the noise tiles top to bottom
        y = np.linspace(0, gy, h, endpoint=not periodico_y)
        x = np.linspace(0, gx, w)
        y0, x0 = np.floor(y).astype(int), np.floor(x).astype(int)
        y0, x0 = np.minimum(y0, gy - 1), np.minimum(x0, gx - 1)
        fy, fx = (y - y0)[:, None], (x - x0)[None, :]
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)  # smoothstep
        a = grade[y0][:, x0] * (1 - fx) + grade[y0][:, x0 + 1] * fx
        b = grade[y0 + 1][:, x0] * (1 - fx) + grade[y0 + 1][:, x0 + 1] * fx
        total += (a * (1 - fy) + b * fy) * amp
        soma += amp
        amp *= 0.5
    return total / soma


def rgba(cor, alfa):
    """cor: (h, w) grey or (h, w, 3) in 0..1; alfa: (h, w) in 0..1"""
    h, w = alfa.shape
    out = np.zeros((h, w, 4), np.uint8)
    c = cor if cor.ndim == 3 else np.repeat(cor[..., None], 3, axis=2)
    out[..., :3] = (np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8)
    out[..., 3] = (np.clip(alfa, 0, 1) * 255 + 0.5).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def fumaca(n=256):
    y0, x0 = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1  # -1..1
    # the heap is laid out at 0.64 of this scale, so it fills the square (a particle draws all of its square:
    # a puff in the middle half of it would cost the phone the same and look half the size)
    y, x = y0 * 0.64, x0 * 0.64
    rng = np.random.default_rng(11)
    det = ruido(n, n, 36, 5, 13)
    # the puff is a heap of soft round billows, each one lit like a ball from above-left, painted back to
    # front (outer ones first) so the lumps overlap
    bolas = []
    for k in range(17):
        ang, dist = rng.uniform(-np.pi, np.pi), rng.uniform(0.12, 0.6) * (1 - 0.5 * k / 17)
        r = rng.uniform(0.2, 0.31) * (1.1 - 0.4 * dist)
        bolas.append((dist, np.cos(ang) * dist, np.sin(ang) * dist * 0.85, r))
    bolas.sort(key=lambda b: -b[0])
    L = np.array([-0.35, -0.55, 0.76])  # light: left, up (image y grows down), towards the viewer
    cor, alfa = np.zeros((n, n)), np.zeros((n, n))
    for _, cx, cy, r in bolas:
        nx, ny = (x - cx) / r, (y - cy) / r
        d = np.sqrt(nx ** 2 + ny ** 2) * (0.92 + 0.16 * det)  # a ragged edge
        nz = np.sqrt(np.clip(1 - np.minimum(d, 1) ** 2, 0, 1))
        luz = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
        a = np.clip((1 - d) / 0.45, 0, 1) ** 1.2 * 0.7
        c = 0.7 + 0.3 * luz
        cor = c * a + cor * (1 - a)
        alfa = a + alfa * (1 - a)
    cor = cor / np.maximum(alfa, 1e-6)  # un-premultiply
    alfa *= 0.75 + 0.25 * det
    r = np.sqrt(x0 ** 2 + y0 ** 2)
    alfa *= np.clip((0.99 - r) / 0.16, 0, 1)
    return rgba(np.clip(cor + 0.05 * (det - 0.5), 0, 1), np.clip(alfa * 0.95, 0, 1))


def chama(w=256, h=256, largura=0.5):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    u = (x + 0.5) / w * 2 - 1  # -1..1 across
    t = 1 - (y + 0.5) / h  # 0 at the bottom (base), 1 at the top (tip)
    # the tongue's half width along its length: round base, belly, thin tip; the edges lick (noise moves them)
    lamb = ruido(h, w, 40, 4, 21)
    meia = 0.78 * largura * np.sin(np.clip(t * 1.05 + 0.08, 0, 1) * np.pi) ** 0.8 * (1 - t) ** 0.35
    meia = meia * (0.85 + 0.3 * (lamb - 0.5))
    curva = 0.12 * largura * np.sin(t * 5.2 + 0.7) * t  # a slight S along the tongue
    d = np.abs(u - curva) / np.maximum(meia, 1e-3)  # 0 on the axis, 1 at the edge
    corpo = np.clip(1 - d, 0, 1) ** 0.7
    # brightest (white-hot) near the base, on the axis
    nucleo = np.exp(-(((u - curva) / (0.22 * largura)) ** 2)) * np.exp(-((t - 0.16) / 0.22) ** 2)
    alfa = corpo * (0.55 + 0.45 * ruido(h, w, 24, 3, 22)) + nucleo * 0.6
    alfa *= np.clip(t / 0.06, 0, 1) * np.clip((1 - t) / 0.08, 0, 1) * np.clip(meia / 0.02, 0, 1)  # no specks past the tip
    cor = np.clip(0.72 + 0.28 * corpo + 0.4 * nucleo, 0, 1)
    return rgba(cor, np.clip(alfa, 0, 1))


def faisca(w=128, h=128, largura=0.25):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    u = (x + 0.5) / w * 2 - 1
    t = 1 - (y + 0.5) / h  # 1 at the top (the head)
    larg = (0.08 + 0.22 * t ** 2) * largura  # thin tail, fatter head
    nucleo = np.exp(-((u / larg) ** 2) * 2.2)
    brilho = np.exp(-((u / (larg * 3.2)) ** 2))
    longo = np.clip(t / 0.15, 0, 1) * np.clip((1 - t) / 0.05, 0, 1)
    alfa = (nucleo * (0.35 + 0.65 * t) + brilho * 0.35 * t) * longo
    cor = np.clip(0.85 + 0.15 * nucleo, 0, 1)
    return rgba(cor, np.clip(alfa * 1.2, 0, 1))


def clarao(n=256):
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
    r = np.sqrt(x ** 2 + y ** 2)
    ang = np.arctan2(y, x)
    rng = np.random.default_rng(31)
    raios = np.zeros((n, n))
    for _ in range(11):
        a0, larg, comp = rng.uniform(-np.pi, np.pi), rng.uniform(0.05, 0.14), rng.uniform(0.55, 0.95)
        da = np.angle(np.exp(1j * (ang - a0)))
        raios = np.maximum(raios, np.exp(-((da / larg) ** 2)) * np.clip(1 - r / comp, 0, 1) ** 1.4)
    nucleo = np.exp(-((r / 0.16) ** 2))
    halo = np.exp(-((r / 0.42) ** 2))
    borda = np.clip((0.99 - r) / 0.2, 0, 1)
    alfa = np.clip(nucleo + 0.55 * halo + 0.6 * raios * (0.7 + 0.3 * ruido(n, n, 32, 3, 32)), 0, 1) * borda
    cor = np.clip(0.8 + 0.2 * nucleo + 0.1 * halo, 0, 1)
    return rgba(cor, alfa)


def marca(w=128, h=512):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    u = (x + 0.5) / w  # 0..1 across the mark
    # soft sides, a bit uneven along the length (tiles top to bottom)
    lado = ruido(h, 8, 64, 3, 41, periodico_y=True)
    esq = 0.07 + 0.05 * np.repeat(lado[:, 1:2], w, axis=1)
    dir_ = 0.93 - 0.05 * np.repeat(lado[:, 5:6], w, axis=1)
    faixa = np.clip((u - esq) / 0.08, 0, 1) * np.clip((dir_ - u) / 0.08, 0, 1)
    # the tread's long grooves (lighter lines along the length) and blotchy rubber
    sulcos = 1 - 0.4 * np.exp(-(((u * 5.0) % 1 - 0.5) / 0.07) ** 2) * (u > 0.12) * (u < 0.88)
    borrao = ruido(h, w, 40, 5, 42, periodico_y=True)
    grao = ruido(h, w, 6, 2, 43, periodico_y=True)
    alfa = faixa * sulcos * (0.72 + 0.28 * borrao) * (0.88 + 0.12 * grao)
    cor = 0.05 + 0.05 * borrao
    return rgba(cor, np.clip(alfa * 1.05, 0, 0.97))


TEXTURAS = {
    "efeito_fumaca": fumaca,
    "efeito_chama": chama,
    "efeito_faisca": faisca,
    "efeito_clarao": clarao,
    "efeito_marca": marca,
}

def folha(imgs, destino):
    """contact sheet: per texture a checkerboard (shows the alpha), asphalt grey, and the in-game tint"""
    from PIL import ImageDraw, ImageFont

    def fonte(t):
        try:
            return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", t)
        except OSError:
            return ImageFont.load_default()

    def tingir(img, cor, aditivo=False):
        a = np.asarray(img).astype(float) / 255
        c = a[..., :3] * np.array(cor)[None, None, :]
        fundo = np.array([0.37, 0.37, 0.39])
        if aditivo:  # LightEmission 1: adds light
            out = np.clip(fundo + c * a[..., 3:4], 0, 1)
        else:
            out = c * a[..., 3:4] + fundo * (1 - a[..., 3:4])
        return Image.fromarray((out * 255).astype(np.uint8), "RGB")

    def xadrez(w, h):
        q = 16
        y, x = np.mgrid[0:h, 0:w]
        v = np.where(((x // q) + (y // q)) % 2 == 0, 205, 160).astype(np.uint8)
        return Image.fromarray(np.stack([v, v, v], -1), "RGB")

    tintas = {
        "efeito_fumaca": [((0.93, 0.93, 0.94), False, "cor da fumaça")],
        "efeito_chama": [((1.0, 0.55, 0.12), True, "normal"), ((0.45, 0.62, 1.0), True, "núcleo turbo")],
        "efeito_faisca": [((1.0, 0.75, 0.35), True, "faísca")],
        "efeito_clarao": [((1.0, 0.85, 0.55), True, "estouro")],
        "efeito_marca": [],
    }
    lado = 200
    cols = []
    for nome, img in imgs.items():
        s = lado / max(img.size)
        im = img.resize((max(1, round(img.size[0] * s)), round(img.size[1] * s)), Image.LANCZOS)
        cols.append((nome, im))
    # one row per texture: alpha (checkerboard), asphalt grey, then as the emitters tint it in the game
    largura = 12 + max((lado + 6) * (2 + len(tintas[n])) for n, _ in cols) + 6
    sheet = Image.new("RGB", (largura, 44 + len(cols) * (lado + 30)), (30, 33, 40))
    d = ImageDraw.Draw(sheet)
    d.text((12, 10), "Porto Solaris: texturas dos efeitos de drift e turbo (tools/arte_efeitos.py)", fill=(235, 235, 240), font=fonte(18))
    y0 = 44
    for nome, im in cols:
        w, h = im.size
        d.text((12, y0), nome + ".png  " + "x".join(map(str, imgs[nome].size)), fill=(200, 205, 215), font=fonte(13))
        x = 12
        quadros = [("alfa", xadrez(w, h)), ("asfalto", Image.new("RGB", (w, h), (95, 96, 100)))]
        for rotulo, quadro in quadros:
            quadro.paste(im, (0, 0), im)
            sheet.paste(quadro, (x + (lado - w) // 2, y0 + 20))
            d.text((x + 3, y0 + 20 + h - 16), rotulo, fill=(255, 255, 255), font=fonte(11))
            x += lado + 6
        for cor, aditivo, rotulo in tintas[nome]:
            sheet.paste(tingir(im, cor, aditivo), (x + (lado - w) // 2, y0 + 20))
            d.text((x + 3, y0 + 20 + h - 16), rotulo, fill=(255, 255, 255), font=fonte(11))
            x += lado + 6
        y0 += lado + 30
    sheet.save(destino)
    print("folha", destino, sheet.size)


if __name__ == "__main__":
    pasta = sys.argv[1]
    os.makedirs(pasta, exist_ok=True)
    feitas = {}
    for nome, f in TEXTURAS.items():
        img = f()
        img.save(os.path.join(pasta, nome + ".png"), optimize=True)
        feitas[nome] = img
        print(nome, img.size)
    if "--folha" in sys.argv:
        folha(feitas, sys.argv[sys.argv.index("--folha") + 1])
