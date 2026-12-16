#!/usr/bin/env python3
"""vila_texturas.py — procedural textures of the NOITE SEM NATAL village kit (numpy + PIL, no third-party images).
Story: NOITE-VILA.

Usage (from roblox-noite-sem-natal/): python3 tools/modelagem/vila_texturas.py
Writes assets/exportado/texturas/vila_*.png:
  TILING (seamless, FFT noise is periodic; patterns use integer counts per tile):
    vila_madeira.png  1024  weathered clapboard siding, 8 boards per tile   (tile = TILE["madeira"] studs)
    vila_telhado.png  1024  dark wood shingles, 8 staggered rows             (tile = TILE["telhado"])
    vila_neve.png     1024  snow                                             (tile = TILE["neve"])
    vila_tijolo.png   1024  brick + mortar + soot                            (tile = TILE["tijolo"])
    vila_gelo.png      256  icicle streaks (mapped 0-1 per icicle)
  PER-PIECE:
    vila_vidro.png     512  grimy dark glass, frost at the edges, cracks (0-1 per pane)
    vila_decor.png    1024  atlas; regions in REGIOES (UV space, v up): door, needles, ribbon, iron, brass, soot,
                            fabric, velvet, furniture wood, and the painted shop sign "Brinquedos"
    vila_placa_texto.png 1024x256  carved-letter mask "Vila do Natal" (used by props_param.py)
Colours are provisional (art-director decides the final palette).
"""
import json, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = "assets/exportado/texturas"
TILE = {"madeira": 6.0, "telhado": 4.0, "neve": 10.0, "tijolo": 4.0}
REGIOES = {  # u0, v0, u1, v1 in UV space (v = 0 at the bottom of the image)
    "porta": (0.0, 0.0, 0.25, 0.5), "folhas": (0.25, 0.0, 0.5, 0.25), "fita": (0.25, 0.25, 0.5, 0.5),
    "ferro": (0.5, 0.0, 0.625, 0.125), "latao": (0.625, 0.0, 0.75, 0.125), "fuligem": (0.5, 0.125, 0.625, 0.25),
    "vela": (0.625, 0.125, 0.75, 0.25), "tecido": (0.5, 0.25, 0.75, 0.5), "veludo": (0.75, 0.25, 1.0, 0.5),
    "movel": (0.75, 0.0, 1.0, 0.25), "placa_loja": (0.0, 0.75, 1.0, 1.0), "papel": (0.0, 0.5, 1.0, 0.75),
}
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
rng = np.random.default_rng(1225)


def fnoise(h, w, beta=1.6, ax=1.0, ay=1.0, lo=1.0):
    """Periodic 1/f^beta noise in 0..1. ax/ay > 1 stretch features along that axis (grain)."""
    fy = np.fft.fftfreq(h)[:, None] * h * ay; fx = np.fft.fftfreq(w)[None, :] * w * ax
    f = np.sqrt(fx ** 2 + fy ** 2); f[0, 0] = 1e9; amp = np.where(f < lo, 0, f ** -beta)
    n = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((h, w))) * amp))
    return (n - n.min()) / (n.max() - n.min() + 1e-9)


def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)


def rgb(c): return np.array(c, float) / 255.0


def save(a, name):
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name)); print("TEX", name, a.shape)


def madeira(S=1024, boards=8, base=(88, 76, 64), dark=(52, 45, 39), seed_tint=None):
    y, x = np.mgrid[0:S, 0:S] / S
    vb = (1 - y) * boards; b = np.floor(vb).astype(int) % boards; t = vb - np.floor(vb)          # t: 0 bottom -> 1 top of each board
    tint = rng.uniform(0.78, 1.12, boards)[b % boards]
    grain = fnoise(S, S, 1.3, ax=0.08, ay=1.0) * 0.6 + fnoise(S, S, 1.0, ax=0.03, ay=1.0) * 0.4
    streak = fnoise(S, S, 1.8, ax=1.0, ay=0.12)                               # vertical water stains
    blot = fnoise(S, S, 1.35)
    col = rgb(base)[None, None] * (0.75 + 0.5 * grain[..., None]) * tint[..., None]
    col = col * (1 - 0.45 * ss(0.55, 0.9, streak))[..., None] + rgb(dark) * 0.0
    col = col * (1 - 0.55 * ss(0.80, 1.0, t))[..., None] * (1 + 0.12 * (t < 0.07))[..., None]   # lap shadow / lip
    seams = np.zeros((S, S))
    for k in range(boards):
        for sx in rng.uniform(0, 1, rng.integers(1, 3)):
            d = np.abs(((x - sx + 0.5) % 1.0) - 0.5) * S
            seams = np.maximum(seams, (b == k) * ss(2.5, 0.5, d))
    col = col * (1 - 0.6 * seams)[..., None]
    paint = ss(0.74, 0.78, blot) * ss(0.3, 0.6, grain) * 0.7                       # flakes of old grey paint
    col = col * (1 - paint[..., None]) + rgb((128, 124, 116))[None, None] * (0.8 + 0.3 * grain[..., None]) * paint[..., None]
    rot = ss(0.62, 0.9, fnoise(S, S, 1.7)) * ss(0.5, 0.0, t) * 0.5               # rot at the board bottoms
    col = col * (1 - rot[..., None]) + rgb(dark)[None, None] * 0.7 * rot[..., None]
    return col


def telhado(S=1024, rows=8):
    y, x = np.mgrid[0:S, 0:S] / S
    vr = (1 - y) * rows; r = np.floor(vr).astype(int) % rows; t = vr - np.floor(vr)
    col = np.zeros((S, S, 3)); g = fnoise(S, S, 1.2, ax=1.0, ay=0.1)
    for k in range(rows):
        cuts = np.sort(rng.uniform(0, 1, rng.integers(6, 10)))
        idx = np.searchsorted(cuts, x[r == k]) % len(cuts)
        tone = rng.uniform(0.7, 1.15, len(cuts))[idx]
        m = r == k
        dist = np.min(np.abs(((x[m][:, None] - cuts[None, :] + 0.5) % 1.0) - 0.5), axis=1) * S
        sh = tone * (1 - 0.65 * ss(3, 0.5, dist))
        col[m] = rgb((64, 56, 50))[None] * sh[:, None]
    col *= (0.7 + 0.5 * g[..., None]) * (1 - 0.55 * ss(0.25, 0.0, t))[..., None]   # shadow under the row above
    moss = ss(0.6, 0.85, fnoise(S, S, 1.9)) * 0.6
    return col * (1 - moss[..., None]) + rgb((48, 54, 38))[None, None] * moss[..., None]


def neve(S=1024):
    a = fnoise(S, S, 2.2); b = fnoise(S, S, 1.0)
    col = rgb((214, 224, 238))[None, None] * (0.91 + 0.09 * a[..., None]) * (0.96 + 0.06 * b[..., None])
    sp = (rng.random((S, S)) > 0.9975).astype(float)
    col = col + sp[..., None] * 0.12
    dirt = ss(0.72, 0.95, fnoise(S, S, 2.0)) * 0.25
    return col * (1 - dirt[..., None]) + rgb((150, 146, 136))[None, None] * dirt[..., None]


def tijolo(S=1024, per_row=4, rows=12, mortar=0.07):
    y, x = np.mgrid[0:S, 0:S] / S
    vr = (1 - y) * rows; r = np.floor(vr).astype(int) % rows; t = vr - np.floor(vr)
    u = (x * per_row + 0.5 * (r % 2)); c = np.floor(u).astype(int) % per_row; s = u - np.floor(u)
    tone = rng.uniform(0.7, 1.15, (rows, per_row))[r, c]
    hue = rng.uniform(0, 1, (rows, per_row))[r, c]
    base = rgb((112, 52, 40))[None, None] * (1 - hue[..., None] * 0.3) + rgb((86, 64, 52))[None, None] * hue[..., None] * 0.3
    n = fnoise(S, S, 1.0)
    col = base * tone[..., None] * (0.8 + 0.35 * n[..., None])
    m = np.maximum(ss(mortar, mortar * 0.4, t) , ss(1 - mortar * 0.6, 1.0, t))
    m = np.maximum(m, np.maximum(ss(mortar * 0.5, 0.0, s), ss(1 - mortar * 0.5, 1.0, s)))
    col = col * (1 - m[..., None]) + rgb((112, 106, 96))[None, None] * (0.7 + 0.4 * n[..., None]) * m[..., None]
    soot = ss(0.5, 0.95, fnoise(S, S, 1.6, ax=1, ay=0.3)) * 0.65
    return col * (1 - soot[..., None]) + rgb((26, 24, 23))[None, None] * soot[..., None]


def gelo(S=256):
    st = fnoise(S, S, 1.5, ax=0.05, ay=1.0)
    y = np.mgrid[0:S, 0:S][0] / S
    return rgb((170, 196, 222))[None, None] * (0.7 + 0.5 * st[..., None]) * (0.85 + 0.25 * (1 - y))[..., None]


def vidro(S=512):
    y, x = np.mgrid[0:S, 0:S] / S
    e = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
    n = fnoise(S, S, 1.8); g = fnoise(S, S, 1.4, ax=1, ay=0.15)
    col = rgb((26, 32, 38))[None, None] * (0.8 + 0.5 * n[..., None])
    grime = ss(0.55, 1.0, y) * 0.5 + 0.25 * ss(0.5, 0.9, g)
    col = col * (1 - grime[..., None]) + rgb((70, 64, 52))[None, None] * grime[..., None]
    frost = ss(0.09, 0.01, e + 0.04 * (n - 0.5)) * 0.85
    col = col * (1 - frost[..., None]) + rgb((190, 205, 222))[None, None] * frost[..., None]
    im = Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for _ in range(3):                                                         # crack fans
        cx, cy = rng.uniform(0.25, 0.75, 2) * S
        for _ in range(rng.integers(5, 9)):
            a = rng.uniform(0, 2 * np.pi); L = rng.uniform(0.2, 0.6) * S; p = [(cx, cy)]
            for k in range(4):
                a += rng.normal(0, 0.25); p.append((p[-1][0] + np.cos(a) * L / 4, p[-1][1] + np.sin(a) * L / 4))
            d.line(p, fill=(110, 118, 126), width=1)
    return np.asarray(im).astype(float) / 255


def regiao(img, key, arr):
    u0, v0, u1, v1 = REGIOES[key]; H, W = img.shape[:2]
    r0, r1 = int((1 - v1) * H), int((1 - v0) * H); c0, c1 = int(u0 * W), int(u1 * W)
    img[r0:r1, c0:c1] = arr if arr.shape[:2] == (r1 - r0, c1 - c0) else np.asarray(
        Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)).resize((c1 - c0, r1 - r0))).astype(float) / 255


def porta(w=256, h=512):
    """Panelled door, dark stained wood, worn at the knob height and bottom (u: hinge side 0 -> latch 1)."""
    y, x = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    grain = fnoise(h, w, 1.3, ax=1.0, ay=0.06)
    col = rgb((70, 46, 32))[None, None] * (0.7 + 0.55 * grain[..., None])
    pan = np.zeros((h, w))
    for (x0, x1) in ((0.14, 0.46), (0.54, 0.86)):
        for (y0, y1) in ((0.08, 0.44), (0.52, 0.9)):
            inside = (x > x0) & (x < x1) & (y > y0) & (y < y1)
            edge = np.minimum(np.minimum(x - x0, x1 - x), np.minimum(y - y0, y1 - y))
            pan += inside * (1 - 0.5 * ss(0.025, 0.0, edge))
            col = col * (1 - 0.35 * (inside & (edge < 0.012)))[..., None]
    col *= (1 - 0.25 * ss(0.85, 1.0, y))[..., None] * (1 + 0.15 * (pan > 0))[..., None]
    wear = ss(0.6, 0.85, fnoise(h, w, 1.8)) * 0.5
    return col * (1 - wear[..., None]) + rgb((110, 98, 84))[None, None] * wear[..., None]


def plano(w, h, c, var=0.3, beta=1.6, ax=1.0, ay=1.0):
    return rgb(c)[None, None] * (1 - var / 2 + var * fnoise(h, w, beta, ax, ay)[..., None])


def folhas(S=256):
    n = fnoise(S, S, 0.8); m = fnoise(S, S, 1.8)
    col = rgb((28, 52, 34))[None, None] * (0.45 + 0.9 * n[..., None])
    brown = ss(0.55, 0.8, m) * 0.6                                             # dead, browned needles
    return col * (1 - brown[..., None]) + rgb((70, 52, 30))[None, None] * (0.6 + 0.6 * n[..., None]) * brown[..., None]


def placa_loja(w=1024, h=256):
    y, x = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    g = fnoise(h, w, 1.3, ax=0.06, ay=1.0)
    col = rgb((38, 58, 44))[None, None] * (0.7 + 0.5 * g[..., None])
    border = np.minimum(np.minimum(x * 4, 1 - x), np.minimum(y, 1 - y) * 1)
    col = np.where((border < 0.06)[..., None], rgb((150, 120, 70))[None, None] * (0.6 + 0.4 * g[..., None]), col)
    im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im); f = ImageFont.truetype(FONT, 150)
    bb = d.textbbox((0, 0), "Brinquedos", font=f); tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((w - tw) / 2 - bb[0], (h - th) / 2 - bb[1]), "Brinquedos", fill=255, font=f)
    m = np.asarray(im.filter(ImageFilter.GaussianBlur(0.8))).astype(float) / 255
    chips = ss(0.6, 0.7, fnoise(h, w, 1.6))                                     # paint chipped off the letters
    m = m * (1 - chips * 0.85)
    col = col * (1 - m[..., None]) + rgb((206, 168, 96))[None, None] * (0.75 + 0.35 * g[..., None]) * m[..., None]
    peel = ss(0.7, 0.8, fnoise(h, w, 2.0)) * 0.7
    return col * (1 - peel[..., None]) + rgb((84, 74, 62))[None, None] * g[..., None] * peel[..., None]


def papel(w=1024, h=256):
    y, x = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    stripes = 0.5 + 0.5 * np.cos(x * 2 * np.pi * 24)
    col = rgb((96, 82, 62))[None, None] * (0.85 + 0.15 * stripes[..., None]) * (0.75 + 0.4 * fnoise(h, w, 1.5)[..., None])
    stain = ss(0.55, 0.9, fnoise(h, w, 1.7, ax=1, ay=0.25)) * 0.6
    return col * (1 - stain[..., None]) + rgb((48, 40, 30))[None, None] * stain[..., None]


def decor(S=1024):
    img = np.zeros((S, S, 3))
    regiao(img, "porta", porta())
    regiao(img, "folhas", folhas())
    regiao(img, "fita", plano(256, 256, (128, 20, 24), 0.5, 1.2, 1, 0.2))
    regiao(img, "ferro", plano(128, 128, (34, 32, 31), 0.4))
    regiao(img, "latao", plano(128, 128, (150, 112, 52), 0.4))
    regiao(img, "fuligem", plano(128, 128, (14, 13, 12), 0.3))
    regiao(img, "vela", plano(128, 128, (220, 200, 160), 0.15))
    tec = plano(256, 256, (120, 110, 92), 0.35); yy, xx = np.mgrid[0:256, 0:256] / 256
    check = ((np.floor(xx * 8) + np.floor(yy * 8)) % 2)[..., None]
    regiao(img, "tecido", tec * (0.85 + 0.15 * check))
    regiao(img, "veludo", plano(256, 256, (88, 26, 30), 0.55, 1.4))
    regiao(img, "movel", plano(256, 256, (58, 38, 26), 0.6, 1.3, 1.0, 0.07))
    regiao(img, "placa_loja", placa_loja())
    regiao(img, "papel", papel())
    return img


def placa_texto(w=1024, h=256, txt="Vila do Natal"):
    im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im); f = ImageFont.truetype(FONT, 132)
    bb = d.textbbox((0, 0), txt, font=f); tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((w - tw) / 2 - bb[0], (h - th) / 2 - bb[1]), txt, fill=255, font=f)
    im.filter(ImageFilter.GaussianBlur(1.2)).save(os.path.join(OUT, "vila_placa_texto.png")); print("TEX vila_placa_texto.png")


if __name__ == "__main__":
    save(madeira(), "vila_madeira.png"); save(telhado(), "vila_telhado.png"); save(neve(), "vila_neve.png")
    save(tijolo(), "vila_tijolo.png"); save(gelo(), "vila_gelo.png"); save(vidro(), "vila_vidro.png")
    save(decor(), "vila_decor.png"); placa_texto()
    json.dump({"tile_studs": TILE, "regioes_decor": REGIOES}, open(os.path.join(OUT, "vila_texturas.json"), "w"), indent=1)
