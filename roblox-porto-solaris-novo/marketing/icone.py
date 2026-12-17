#!/usr/bin/env python3
"""The game icon (512x512): the Diário de Bordo's cover made square, with the same leather, gold foil and emblem as
tools/arte_livro.py (whose helpers it imports), the emblem large and the title on two lines so it reads at a small size.

usage: python3 marketing/icone.py <output folder>   ->  <output folder>/icone_512.png
"""
import os, pathlib, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "tools"))
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import arte_livro as A  # noqa: E402  (reads sys.argv[1] as its output folder; the drawing runs only as a script)

S = 2
W = H = 512 * S
n1, n2 = A.noise(H, W, 70 * S), A.noise(H, W, 5 * S, 2)
base = np.array((26, 44, 74), float)
img = base * (0.80 + 0.32 * n1[..., None]) * (0.92 + 0.12 * n2[..., None])
v = A.vignette(H, W, 3.0)[..., None]
img = img * (0.6 + 0.4 * np.clip(v * 2.2, 0, 1))
y, x = np.mgrid[0:H, 0:W]
img = img + np.exp(-(((x / W) * 0.8 + (y / H) - 0.30) / 0.25) ** 2)[..., None] * 22
leather = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA")

mask = Image.new("L", (W, H), 0)
d = ImageDraw.Draw(mask)
for inset, w in ((22, 6), (34, 2)):
    d.rectangle([inset * S, inset * S, W - inset * S, H - inset * S], outline=255, width=w * S)
for sx in (0, 1):
    for sy in (0, 1):  # gold corner plates
        cx, cy = (0 if sx == 0 else W), (0 if sy == 0 else H)
        dx, dy = (1 if sx == 0 else -1), (1 if sy == 0 else -1)
        k = 46 * S
        d.polygon([(cx, cy), (cx + dx * k, cy), (cx, cy + dy * k)], fill=255)
A.emblem(d, W / 2, H * 0.335, 132 * S, 255, 0, 5 * S)
f_title = ImageFont.truetype(A.SERIF_B, 70 * S)
A.spaced(d, W / 2, H * 0.605, "PORTO", f_title, 255, 10 * S)
A.spaced(d, W / 2, H * 0.605 + 80 * S, "SOLARIS", f_title, 255, 10 * S)

gy = np.linspace(0, 1, H)[:, None]
gx = np.linspace(0, 1, W)[None, :]
t = 0.5 + 0.5 * np.sin((gx * 1.3 + gy * 0.9) * 6.5)
gold_a, gold_b = np.array((180, 132, 54), float), np.array((255, 226, 146), float)
gold = (gold_a + (gold_b - gold_a) * t[..., None]) * (0.9 + 0.18 * A.noise(H, W, 3 * S, 1)[..., None])
foil = Image.fromarray(np.clip(gold, 0, 255).astype(np.uint8)).convert("RGBA")
shadow = mask.filter(ImageFilter.GaussianBlur(3 * S))
leather = Image.composite(Image.new("RGBA", (W, H), (6, 10, 20, 255)), leather, shadow.point(lambda p: int(p * 0.6)))
out = Image.composite(foil, leather, mask).convert("RGB").resize((512, 512), Image.LANCZOS)
dst = os.path.join(sys.argv[1], "icone_512.png")
out.save(dst)
print("ok", dst)
