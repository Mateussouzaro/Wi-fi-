#!/usr/bin/env python3
"""Draws the art of the book menu ("Diário de Bordo"), all original:
  livro_capa.png        the front cover: navy leather, gold foil borders, corner plates, the emblem
                        (sun on the horizon, waves, a coupé on the coast road) and the title
  livro_pagina.png      aged paper with an ink double border and small compass stars in the corners
  livro_ilustracao.png  an ink drawing for the menu's right page: the port at sunset seen through an arch
                        (sun, sea, a crane, palms, the coast road and a car), transparent background
  livro_emblema.png     the emblem alone (gold, transparent) for the book's title page
  livro_cacos.png       the pieces of a broken pane cut out of a zoomed-in page (atlas), for the exit
  livro_rachaduras.png  the cracks of that pane (white, transparent)
Drawn at 2x and reduced (smooth edges). Uploaded with tools/enviar_imagens.py.

usage: python3 tools/arte_livro.py <output folder>
"""
import math, os, pathlib, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
SERIF_B = "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf"
SERIF = "/usr/share/fonts/truetype/liberation/LiberationSerif-Regular.ttf"
SERIF_I = "/usr/share/fonts/truetype/liberation/LiberationSerif-Italic.ttf"
rng = np.random.default_rng(2026)


def noise(h, w, scale, octaves=4):
    """smooth value noise in 0..1"""
    acc = np.zeros((h, w))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = max(2, int(scale / (2 ** o)))
        g = rng.random((h // s + 2, w // s + 2))
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((w + 2 * s, h + 2 * s), Image.BICUBIC)
        acc += amp * (np.asarray(img, float)[s:s + h, s:s + w] / 255)
        tot += amp
        amp *= 0.5
    return acc / tot


def vignette(h, w, power=2.2):
    y = np.linspace(-1, 1, h)[:, None]
    x = np.linspace(-1, 1, w)[None, :]
    return np.clip(1 - (np.abs(x) ** power + np.abs(y) ** power) ** (1 / power), 0, 1)


# ------------------------------------------------------------------ shapes shared by the cover and the emblem
def car_profile(cx, cy, L):
    """a low coupé, side view, facing right; returns (body polygon, wheel circles)"""
    pts = [(-0.50, 0.00), (-0.51, -0.11), (-0.45, -0.18), (-0.26, -0.21), (-0.11, -0.33), (0.07, -0.345),
           (0.22, -0.22), (0.45, -0.17), (0.53, -0.09), (0.51, 0.00)]
    body = [(cx + x * L, cy + y * L) for x, y in pts]
    r = 0.105 * L
    wheels = [(cx - 0.30 * L, cy, r), (cx + 0.30 * L, cy, r)]
    window = [(cx + x * L, cy + y * L) for x, y in [(-0.08, -0.235), (-0.03, -0.30), (0.07, -0.305), (0.165, -0.225)]]
    return body, wheels, window


def emblem(d, cx, cy, R, ink, bg, line):
    """sun on the horizon with rays, three waves, the coast road and a coupé; drawn in `ink` over `bg`"""
    d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=ink, width=line)
    d.ellipse([cx - R + 3 * line, cy - R + 3 * line, cx + R - 3 * line, cy + R - 3 * line], outline=ink, width=max(1, line // 2))
    hy = cy + R * 0.12  # horizon
    sr = R * 0.36
    # rays (above the horizon only)
    for k in range(13):
        a = math.pi + k * math.pi / 12
        r0, r1 = sr * 1.25, R * (0.80 if k % 2 == 0 else 0.68)
        p0 = (cx + r0 * math.cos(a), hy + r0 * math.sin(a))
        p1 = (cx + r1 * math.cos(a), hy + r1 * math.sin(a))
        d.line([p0, p1], fill=ink, width=line)
    d.pieslice([cx - sr, hy - sr, cx + sr, hy + sr], 180, 360, fill=ink)
    d.line([(cx - R * 0.86, hy), (cx + R * 0.86, hy)], fill=ink, width=line)
    # waves
    for i, wy in enumerate((hy + R * 0.12, hy + R * 0.24)):
        span = R * (0.80 - 0.1 * i)
        pts = [(cx + x, wy + R * 0.025 * math.sin(x / (R * 0.07))) for x in np.linspace(-span, span, 80)]
        d.line(pts, fill=ink, width=max(1, line - 1))
    # the coast road and the car
    ry = hy + R * 0.50
    d.line([(cx - R * 0.70, ry), (cx + R * 0.70, ry)], fill=ink, width=line)
    body, wheels, window = car_profile(cx + R * 0.05, ry - R * 0.07, R * 0.95)
    d.polygon(body, fill=ink)
    d.polygon(window, fill=bg)
    for wx, wy, r in wheels:
        d.ellipse([wx - r * 1.25, wy - r * 1.25, wx + r * 1.25, wy + r * 1.25], fill=bg)
        d.ellipse([wx - r, wy - r, wx + r, wy + r], fill=ink)
        d.ellipse([wx - r * 0.4, wy - r * 0.4, wx + r * 0.4, wy + r * 0.4], fill=bg)


def spaced(d, cx, y, text, font, fill, spacing):
    """centred text with extra letter spacing"""
    widths = [d.textlength(c, font=font) for c in text]
    total = sum(widths) + spacing * (len(text) - 1)
    x = cx - total / 2
    for c, w in zip(text, widths):
        d.text((x, y), c, font=font, fill=fill)
        x += w + spacing


# ------------------------------------------------------------------ cover
def capa():
    S = 2
    W, H = 706 * S, 960 * S
    n1, n2 = noise(H, W, 90 * S), noise(H, W, 6 * S, 2)
    base = np.array((26, 44, 74), float)
    img = base * (0.78 + 0.32 * n1[..., None]) * (0.92 + 0.12 * n2[..., None])
    v = vignette(H, W, 3.0)[..., None]
    img = img * (0.62 + 0.38 * np.clip(v * 2.2, 0, 1))
    # soft sheen from the top left
    y, x = np.mgrid[0:H, 0:W]
    sheen = np.exp(-(((x / W) * 0.8 + (y / H) - 0.35) / 0.25) ** 2)[..., None]
    img = img + sheen * 18
    leather = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA")

    # gold drawn as a mask, then filled with a foil gradient
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    for inset, w in ((40, 7), (56, 3)):
        d.rectangle([inset * S, inset * S, W - inset * S, H - inset * S], outline=255, width=w * S // 2 * 2)
    # corner flourishes: a diamond and two little arcs inside each corner of the border
    for sx in (0, 1):
        for sy in (0, 1):
            cx = 56 * S if sx == 0 else W - 56 * S
            cy = 56 * S if sy == 0 else H - 56 * S
            dx, dy = (1 if sx == 0 else -1), (1 if sy == 0 else -1)
            k = 26 * S
            d.polygon([(cx + dx * k, cy), (cx + dx * 2 * k, cy + dy * k), (cx + dx * k, cy + dy * 2 * k), (cx, cy + dy * k)], outline=255, width=3 * S)
            d.ellipse([cx + dx * k - 7 * S, cy + dy * k - 7 * S, cx + dx * k + 7 * S, cy + dy * k + 7 * S], fill=255)
    emblem(d, W / 2, H * 0.36, 175 * S, 255, 0, 5 * S)
    f_title = ImageFont.truetype(SERIF_B, 70 * S)
    f_sub = ImageFont.truetype(SERIF, 28 * S)
    spaced(d, W / 2, H * 0.60, "PORTO", f_title, 255, 14 * S)
    spaced(d, W / 2, H * 0.60 + 82 * S, "SOLARIS", f_title, 255, 14 * S)
    yy = H * 0.60 + 190 * S
    d.line([(W / 2 - 190 * S, yy), (W / 2 - 40 * S, yy)], fill=255, width=2 * S)
    d.line([(W / 2 + 40 * S, yy), (W / 2 + 190 * S, yy)], fill=255, width=2 * S)
    d.polygon([(W / 2, yy - 9 * S), (W / 2 + 9 * S, yy), (W / 2, yy + 9 * S), (W / 2 - 9 * S, yy)], fill=255)
    spaced(d, W / 2, yy + 22 * S, "DIÁRIO DE BORDO", f_sub, 255, 6 * S)
    # gold corner plates
    for sx in (0, 1):
        for sy in (0, 1):
            cx, cy = (0 if sx == 0 else W), (0 if sy == 0 else H)
            dx, dy = (1 if sx == 0 else -1), (1 if sy == 0 else -1)
            k = 70 * S
            d.polygon([(cx, cy), (cx + dx * k, cy), (cx, cy + dy * k)], fill=255)

    gy = np.linspace(0, 1, H)[:, None]
    gx = np.linspace(0, 1, W)[None, :]
    t = 0.5 + 0.5 * np.sin((gx * 1.3 + gy * 0.9) * 7.5)
    gold_a, gold_b = np.array((176, 128, 52), float), np.array((255, 222, 140), float)
    gold = gold_a + (gold_b - gold_a) * t[..., None]
    gold = gold * (0.9 + 0.18 * noise(H, W, 3 * S, 1)[..., None])
    foil = Image.fromarray(np.clip(gold, 0, 255).astype(np.uint8)).convert("RGBA")
    # pressed-in look: a dark rim under the gold
    shadow = mask.filter(ImageFilter.GaussianBlur(3 * S))
    dark = Image.new("RGBA", (W, H), (6, 10, 20, 255))
    leather = Image.composite(dark, leather, shadow.point(lambda p: int(p * 0.55)))
    out = Image.composite(foil, leather, mask)
    out.convert("RGB").resize((W // S, H // S), Image.LANCZOS).save(os.path.join(OUT, "livro_capa.png"))


# ------------------------------------------------------------------ page
INK = (86, 58, 34)


def pagina():
    S = 2
    W, H = 700 * S, 950 * S
    n1, n2, n3 = noise(H, W, 160 * S), noise(H, W, 30 * S), noise(H, W, 3 * S, 1)
    base = np.array((240, 226, 194), float)
    img = base * (0.90 + 0.10 * n1[..., None]) - 14 * (n2[..., None] > 0.72) * (n2[..., None] - 0.72) / 0.28
    img = img * (0.96 + 0.05 * n3[..., None])
    v = vignette(H, W, 2.6)[..., None]
    img = img * (0.80 + 0.20 * np.clip(v * 3.0, 0, 1)) + np.array((6, 0, -10))
    page = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA")
    ink = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(ink)
    c = INK + (190,)
    d.rectangle([30 * S, 30 * S, W - 30 * S, H - 30 * S], outline=c, width=3 * S)
    d.rectangle([40 * S, 40 * S, W - 40 * S, H - 40 * S], outline=INK + (130,), width=1 * S)
    for cx, cy in ((40 * S, 40 * S), (W - 40 * S, 40 * S), (40 * S, H - 40 * S), (W - 40 * S, H - 40 * S)):
        r = 16 * S
        for a in range(8):
            ang = a * math.pi / 4
            rr = r if a % 2 == 0 else r * 0.5
            p = (cx + rr * math.cos(ang), cy + rr * math.sin(ang))
            q1 = (cx + r * 0.18 * math.cos(ang + math.pi / 2), cy + r * 0.18 * math.sin(ang + math.pi / 2))
            q2 = (cx + r * 0.18 * math.cos(ang - math.pi / 2), cy + r * 0.18 * math.sin(ang - math.pi / 2))
            d.polygon([p, q1, q2], fill=c)
        d.ellipse([cx - 4 * S, cy - 4 * S, cx + 4 * S, cy + 4 * S], fill=(240, 226, 194, 255))
    out = Image.alpha_composite(page, ink)
    out.convert("RGB").resize((W // S, H // S), Image.LANCZOS).save(os.path.join(OUT, "livro_pagina.png"))


# ------------------------------------------------------------------ illustration
def ilustracao():
    S = 2
    W, H = 600 * S, 760 * S
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = INK + (235,)
    lw = 3 * S
    # arch window
    ax0, ax1, ay0, ay1 = 40 * S, W - 40 * S, 40 * S, H - 30 * S
    rad = (ax1 - ax0) / 2
    top = ay0 + rad
    clip = Image.new("L", (W, H), 0)
    cd = ImageDraw.Draw(clip)
    cd.pieslice([ax0, ay0, ax1, ay0 + 2 * rad], 180, 360, fill=255)
    cd.rectangle([ax0, top, ax1, ay1], fill=255)
    art = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    a = ImageDraw.Draw(art)
    hy = top + 150 * S  # horizon
    cx = W / 2
    # sun and rays
    sr = 70 * S
    a.arc([cx - sr, hy - sr, cx + sr, hy + sr], 180, 360, fill=c, width=lw)
    for k in range(1, 12):
        ang = math.pi + k * math.pi / 12
        p0 = (cx + sr * 1.25 * math.cos(ang), hy + sr * 1.25 * math.sin(ang))
        p1 = (cx + sr * (1.9 if k % 2 else 1.6) * math.cos(ang), hy + sr * (1.9 if k % 2 else 1.6) * math.sin(ang))
        a.line([p0, p1], fill=c, width=2 * S)
    # horizontal sun hatching
    for yy in range(int(hy - sr * 0.8), int(hy), 9 * S):
        half = math.sqrt(max(0, sr * sr - (hy - yy) ** 2)) * 0.85
        a.line([(cx - half, yy), (cx + half, yy)], fill=INK + (120,), width=1 * S)
    a.line([(ax0, hy), (ax1, hy)], fill=c, width=lw)
    # sea: waves and the sun's reflection
    for i in range(7):
        wy = hy + (14 + i * 17) * S
        amp = (2 + i * 0.6) * S
        span = W
        pts = [(x, wy + amp * math.sin(x / ((22 + i * 4) * S) + i)) for x in np.linspace(ax0, ax1, 120)]
        a.line(pts, fill=INK + (150 + i * 8,), width=max(1, (1 + i // 3)) * S)
    for i in range(6):
        wy = hy + (8 + i * 13) * S
        half = (40 - i * 5) * S
        a.line([(cx - half, wy), (cx + half, wy)], fill=c, width=2 * S)
    # the port crane on the left
    bx, by = ax0 + 70 * S, hy + 4 * S
    for lx in (bx - 26 * S, bx + 26 * S):
        a.line([(lx, by), (lx + (8 * S if lx < bx else -8 * S), by - 150 * S)], fill=c, width=lw)
    for k in range(5):
        y0 = by - k * 30 * S
        a.line([(bx - 24 * S + k * 1.6 * S, y0), (bx + 24 * S - k * 1.6 * S, y0 - 30 * S)], fill=c, width=1 * S)
    a.line([(bx - 60 * S, by - 150 * S), (bx + 120 * S, by - 150 * S)], fill=c, width=lw)
    a.line([(bx - 60 * S, by - 160 * S), (bx + 120 * S, by - 160 * S)], fill=c, width=2 * S)
    a.rectangle([bx - 14 * S, by - 175 * S, bx + 14 * S, by - 150 * S], outline=c, width=2 * S)
    a.line([(bx + 90 * S, by - 150 * S), (bx + 90 * S, by - 100 * S)], fill=c, width=1 * S)
    # palms on the right
    def palm(px, py, h, lean):
        pts = [(px + lean * (t ** 1.6) * h * 0.35, py - t * h) for t in np.linspace(0, 1, 30)]
        a.line(pts, fill=c, width=lw)
        tx, ty = pts[-1]
        for k in range(7):
            ang = math.radians(-160 + k * 26)
            ln = h * 0.42
            fx = [(tx + ln * t * math.cos(ang), ty + ln * t * math.sin(ang) + (ln * 0.35) * t * t) for t in np.linspace(0, 1, 14)]
            a.line(fx, fill=c, width=2 * S)
            for t in np.linspace(0.25, 0.95, 6):
                x, y = tx + ln * t * math.cos(ang), ty + ln * t * math.sin(ang) + (ln * 0.35) * t * t
                a.line([(x, y), (x + 9 * S * math.cos(ang + 1.2), y + 9 * S * math.sin(ang + 1.2) + 5 * S)], fill=c, width=1 * S)
        for k in range(int(h / (12 * S))):
            x, y = pts[int(k * 29 / max(1, h / (12 * S)))]
            a.line([(x - 5 * S, y), (x + 5 * S, y - 2 * S)], fill=INK + (150,), width=1 * S)
    palm(ax1 - 80 * S, ay1 - 160 * S, 260 * S, -1)
    palm(ax1 - 30 * S, ay1 - 130 * S, 190 * S, -0.6)
    # the beach (stippled sand) and the coast road seen from the side, with the car driving along it
    sand_top, road_top, road_bot = hy + 128 * S, ay1 - 96 * S, ay1 - 40 * S
    for k in range(260):
        x = ax0 + rng.random() * (ax1 - ax0)
        y = sand_top + rng.random() * (road_top - sand_top - 10 * S)
        a.ellipse([x - 1.4 * S, y - 1.4 * S, x + 1.4 * S, y + 1.4 * S], fill=INK + (150,))
    a.line([(ax0, road_top), (ax1, road_top)], fill=c, width=lw)
    a.line([(ax0, road_bot), (ax1, road_bot)], fill=c, width=lw)
    mid = (road_top + road_bot) / 2
    for x0 in np.arange(ax0 + 10 * S, ax1, 46 * S):
        a.line([(x0, mid + 10 * S), (x0 + 24 * S, mid + 10 * S)], fill=c, width=3 * S)
    body, wheels, window = car_profile(cx - 60 * S, mid + 2 * S, 170 * S)
    a.polygon(body, fill=INK + (240,))
    a.polygon(window, fill=(0, 0, 0, 0))
    for wx, wy, r in wheels:
        a.ellipse([wx - r, wy - r, wx + r, wy + r], fill=INK + (255,))
        a.ellipse([wx - r * 0.4, wy - r * 0.4, wx + r * 0.4, wy + r * 0.4], fill=(0, 0, 0, 0))
    for k in range(3):  # speed lines behind the car
        yy = mid - (18 + k * 14) * S
        a.line([(cx - 190 * S - k * 12 * S, yy), (cx - 160 * S, yy)], fill=INK + (170,), width=2 * S)
    # birds
    for bx2, by2, s in ((cx + 110 * S, hy - 170 * S, 12), (cx + 140 * S, hy - 190 * S, 9), (cx - 120 * S, hy - 140 * S, 10)):
        s *= S
        a.line([(bx2 - s, by2 - s * 0.4), (bx2, by2), (bx2 + s, by2 - s * 0.4)], fill=c, width=2 * S)
    im = Image.composite(art, im, clip)
    d = ImageDraw.Draw(im)
    d.arc([ax0, ay0, ax1, ay0 + 2 * rad], 180, 360, fill=c, width=lw)
    d.line([(ax0, top), (ax0, ay1)], fill=c, width=lw)
    d.line([(ax1, top), (ax1, ay1)], fill=c, width=lw)
    d.line([(ax0, ay1), (ax1, ay1)], fill=c, width=lw)
    d.arc([ax0 - 10 * S, ay0 - 10 * S, ax1 + 10 * S, ay0 + 2 * rad + 10 * S], 180, 360, fill=INK + (140,), width=1 * S)
    im.resize((W // S, H // S), Image.LANCZOS).save(os.path.join(OUT, "livro_ilustracao.png"))


def emblema():
    S = 2
    W = H = 400 * S
    mask = Image.new("L", (W, H), 0)
    emblem(ImageDraw.Draw(mask), W / 2, H / 2, 190 * S, 255, 0, 5 * S)
    gold = Image.new("RGBA", (W, H), INK + (255,))
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out = Image.composite(gold, out, mask)
    out.resize((W // S, H // S), Image.LANCZOS).save(os.path.join(OUT, "livro_emblema.png"))


# ------------------------------------------------------------------ broken glass ("Pegar a estrada")
def vidro():
    """The screen breaking like glass when the player leaves the book: a spider-web of cracks (radial lines and
    rings around the impact in the middle), livro_rachaduras.png = the cracks alone (white on transparent), and
    livro_cacos.png = an atlas with every piece of the web cut out of a zoomed-in page (paper with light glass
    edges). The cracks are exactly the edges of the pieces, so they open along the lines the player saw.
    The layout (where each piece goes on the screen, where it is in the atlas) is written to
    src/ReplicatedStorage/Shared/LivroCacos.luau."""
    SW, SH = 1000, 500
    cx, cy = SW / 2, SH / 2
    K = 12
    raios = [55, 135, 250, 410, 700]
    ang = [2 * math.pi * j / K + rng.uniform(-0.17, 0.17) for j in range(K)]
    V = [[None] * K for _ in raios]
    for i, r in enumerate(raios):
        for j in range(K):
            rr = r * (1 + rng.uniform(-0.12, 0.12))
            a = ang[j] + rng.uniform(-0.06, 0.06)
            V[i][j] = (cx + rr * math.cos(a), cy + rr * math.sin(a) * 0.9)
    celulas = []
    for i in range(len(raios)):
        for j in range(K):
            j2 = (j + 1) % K
            if i == 0:
                poly = [(cx, cy), V[0][j], V[0][j2]]
            else:
                poly = [V[i - 1][j], V[i - 1][j2], V[i][j2], V[i][j]]
            celulas.append((i, poly))

    # a zoomed-in page: warm paper, soft blotches, fibres (no border: the zoom ends inside the page)
    n1, n2, n3 = noise(SH, SW, 220), noise(SH, SW, 40), noise(SH, SW, 4, 1)
    base = np.array((240, 226, 194), float)
    img = base * (0.92 + 0.08 * n1[..., None]) - 10 * np.clip((n2[..., None] - 0.7) / 0.3, 0, 1)
    img = img * (0.97 + 0.04 * n3[..., None])
    papel = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA")

    def contorno(d, poly, largura, cor):
        pts = poly + [poly[0]]
        d.line(pts, fill=cor, width=largura, joint="curve")

    pecas = []
    for anel, poly in celulas:
        mask = Image.new("L", (SW, SH), 0)
        ImageDraw.Draw(mask).polygon(poly, fill=255)
        bb = mask.getbbox()
        if not bb:
            continue
        x0, y0, x1, y1 = bb
        if x1 - x0 < 3 or y1 - y0 < 3:
            continue
        peca = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
        peca.paste(papel, (0, 0), mask)
        brilho = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
        d = ImageDraw.Draw(brilho)
        contorno(d, poly, 3, (255, 255, 255, 190))
        contorno(d, [(px + (cx - px) * 0.012, py + (cy - py) * 0.012) for px, py in poly], 1, (120, 96, 64, 90))
        brilho.putalpha(Image.fromarray(np.minimum(np.asarray(brilho.getchannel("A")), np.asarray(mask))))
        peca = Image.alpha_composite(peca, brilho).crop(bb)
        pecas.append((anel, bb, peca, poly))

    # pack the pieces in a 1024 x 1024 atlas (rows by height); smaller if they do not fit
    ATLAS = 1024
    for escala in (1.0, 0.94, 0.88, 0.82, 0.76, 0.7, 0.64):
        ordem = sorted(range(len(pecas)), key=lambda k: -pecas[k][2].size[1])
        lugares, x, y, alt = {}, 0, 0, 0
        cabe = True
        for k in ordem:
            w, h = pecas[k][2].size
            w, h = max(1, round(w * escala)), max(1, round(h * escala))
            if x + w + 2 > ATLAS:
                x, y, alt = 0, y + alt + 2, 0
            if y + h > ATLAS:
                cabe = False
                break
            lugares[k] = (x, y, w, h)
            x += w + 2
            alt = max(alt, h)
        if cabe:
            break
    atlas = Image.new("RGBA", (ATLAS, ATLAS), (0, 0, 0, 0))
    linhas = []
    for k, (anel, bb, peca, poly) in enumerate(pecas):
        ax, ay, aw, ah = lugares[k]
        atlas.paste(peca.resize((aw, ah), Image.LANCZOS), (ax, ay))
        x0, y0, x1, y1 = bb
        mx = sum(p[0] for p in poly) / len(poly)
        my = sum(p[1] for p in poly) / len(poly)
        linhas.append("\t\t{ x = %.4f, y = %.4f, w = %.4f, h = %.4f, ax = %d, ay = %d, aw = %d, ah = %d, mx = %.4f, my = %.4f, anel = %d },"
                      % (x0 / SW, y0 / SH, (x1 - x0) / SW, (y1 - y0) / SH, ax, ay, aw, ah, mx / SW, my / SH, anel))
    atlas.save(os.path.join(OUT, "livro_cacos.png"))

    # the cracks: every edge of the web, white with a soft glow, and a small burst at the impact
    S = 2
    glow = Image.new("RGBA", (SW * S, SH * S), (0, 0, 0, 0))
    linha = Image.new("RGBA", (SW * S, SH * S), (0, 0, 0, 0))
    dg, dl = ImageDraw.Draw(glow), ImageDraw.Draw(linha)
    for anel, poly in celulas:
        pts = [(px * S, py * S) for px, py in poly]
        contorno(dg, pts, 7 * S, (255, 255, 255, 70))
        contorno(dl, pts, max(2, int((2.6 - 0.3 * anel) * S)), (255, 255, 255, 235))
    for a in range(16):
        t = a * 2 * math.pi / 16 + rng.uniform(-0.1, 0.1)
        r = rng.uniform(18, 42)
        dl.line([(cx * S, cy * S), ((cx + r * math.cos(t)) * S, (cy + r * math.sin(t)) * S)], fill=(255, 255, 255, 220), width=2 * S)
    dl.ellipse([(cx - 9) * S, (cy - 9) * S, (cx + 9) * S, (cy + 9) * S], fill=(255, 255, 255, 160))
    glow = glow.filter(ImageFilter.GaussianBlur(4 * S))
    rach = Image.alpha_composite(glow, linha).resize((SW, SH), Image.LANCZOS)
    rach.save(os.path.join(OUT, "livro_rachaduras.png"))

    lua = ["-- GENERATED by tools/arte_livro.py (vidro): the pieces of the broken-glass exit of the book menu.",
           "-- x, y, w, h: where the piece goes, as a fraction of the screen; ax, ay, aw, ah: where it is in the",
           "-- atlas (ImagensLivro.livro_cacos, %d x %d px); mx, my: its middle (fraction of the screen);" % (ATLAS, ATLAS),
           "-- anel: 0 = around the impact (in the middle of the screen) .. 4 = the outer ring.",
           "return {",
           "\tatlas = %d," % ATLAS,
           "\tcacos = {"] + linhas + ["\t},", "}"]
    dst = pathlib.Path(__file__).resolve().parents[1] / "src/ReplicatedStorage/Shared/LivroCacos.luau"
    dst.write_text("\n".join(lua) + "\n")
    print("vidro:", len(pecas), "pieces, atlas scale", escala)


if __name__ == "__main__":  # (marketing/icone.py imports the drawing helpers)
    capa()
    pagina()
    ilustracao()
    emblema()
    vidro()
    print("ok", sorted(f for f in os.listdir(OUT) if f.startswith("livro_")))
