#!/usr/bin/env python3
"""folha_contato.py — contact sheet (2 columns, labelled) from preview renders.
Usage: python3 folha_contato.py [--cols=N] <out.png> <titulo> <img1> [img2 ...]   (default 2 columns, 960 px each)"""
import sys
from PIL import Image, ImageDraw, ImageFont

COLS = int(next((a.split("=")[1] for a in sys.argv if a.startswith("--cols=")), 2)); args = [a for a in sys.argv[1:] if not a.startswith("--cols=")]
out, titulo, paths = args[0], args[1], args[2:]; imgs = [Image.open(p).convert("RGB") for p in paths]
W = 960 if COLS <= 2 else 640; th = [int(W * i.height / i.width) for i in imgs]; cols = min(COLS, len(imgs))
rows = (len(imgs) + cols - 1) // cols; H = max(th)
sheet = Image.new("RGB", (cols * W + (cols + 1) * 8, 56 + rows * (H + 8)), (18, 20, 22))
d = ImageDraw.Draw(sheet)
try:
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26)
except OSError:
    f = ImageFont.load_default()
d.text((12, 14), titulo, fill=(235, 235, 235), font=f)
for k, (im, p) in enumerate(zip(imgs, paths)):
    x = 8 + (k % cols) * (W + 8); y = 56 + (k // cols) * (H + 8)
    sheet.paste(im.resize((W, th[k]), Image.LANCZOS), (x, y))
    d.text((x + 8, y + 6), p.rsplit("/", 1)[-1].replace(".png", ""), fill=(255, 255, 255), font=f)
sheet.save(out); print("sheet", out, sheet.size)
