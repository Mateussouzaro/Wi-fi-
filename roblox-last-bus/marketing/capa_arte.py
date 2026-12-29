#!/usr/bin/env python3
"""capa_arte.py — desenhos usados por capa_cena.py: rostos dos bonecos da capa e o letreiro de LED. Uso: python3 marketing/capa_arte.py PASTA   Story: LASTBUS-PAGINA"""
import pathlib, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

P = pathlib.Path(sys.argv[1])
P.mkdir(parents=True, exist_ok=True)
F = "/tmp/lb-fontes/node_modules/@fontsource/"


def rosto(nome, olho, boca, sobr):
    n = 512
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for s in (-1, 1):
        cx, cy = 256 + s * 92, 220
        rx, ry = olho
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(255, 255, 255, 255), outline=(30, 20, 16, 255), width=9)
        k = min(rx, ry) * .58
        d.ellipse([cx - k + s * -4, cy - k, cx + k + s * -4, cy + k], fill=(28, 20, 18, 255))
        d.ellipse([cx - k * .15 - 8, cy - k * .75, cx + k * .55 - 8, cy - k * .1], fill=(255, 255, 255, 255))
        x0, x1, y0, y1 = cx - 46, cx + 46, cy - ry - 24, cy - ry - 24
        if sobr == "susto":
            y0, y1 = (y0 - 16, y1 + 8) if s > 0 else (y0 + 8, y1 - 16)
        elif sobr == "forca":
            y0, y1 = (y0 + 20, y1 - 14) if s > 0 else (y0 - 14, y1 + 20)
        d.line([x0, y0, x1, y1], fill=(46, 28, 18, 255), width=20)
        d.ellipse([x0 - 10, y0 - 10, x0 + 10, y0 + 10], fill=(46, 28, 18, 255))
        d.ellipse([x1 - 10, y1 - 10, x1 + 10, y1 + 10], fill=(46, 28, 18, 255))
    w, h = boca
    b = [256 - w, 352 - h * .35, 256 + w, 352 + h * 1.2]
    d.rounded_rectangle(b, radius=min(w, h) * .8, fill=(70, 22, 22, 255), outline=(40, 16, 14, 255), width=9)
    d.rounded_rectangle([b[0] + 18, b[1] + 9, b[2] - 18, b[1] + 9 + h * .34], radius=10, fill=(250, 246, 238, 255))
    m = Image.new("L", (n, n), 0)
    ImageDraw.Draw(m).rounded_rectangle([b[0] + 9, b[1] + 9, b[2] - 9, b[3] - 9], radius=min(w, h) * .7, fill=255)
    l = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(l).ellipse([256 - w * .62, b[3] - h * .62, 256 + w * .62, b[3] + h * .5], fill=(214, 96, 92, 255))
    im.paste(l, (0, 0), Image.composite(l.split()[3], Image.new("L", (n, n), 0), m))
    im.save(P / f"rosto_{nome}.png")


rosto("susto", (44, 52), (40, 44), "susto")
rosto("grito", (40, 46), (62, 58), "susto")
rosto("corre", (40, 44), (74, 44), "forca")
rosto("feliz", (38, 46), (66, 40), "calma")

# letreiro de LED "LAST BUS"
nx, ny, p = 148, 16, 14
f = ImageFont.truetype(F + "bebas-neue/files/bebas-neue-latin-400-normal.woff2", 19)
m = Image.new("L", (nx, ny), 0)
d = ImageDraw.Draw(m)
t = "LAST  BUS"
a, b, c, e = d.textbbox((0, 0), t, font=f)
esc = Image.new("L", (c - a, e - b), 0)
ImageDraw.Draw(esc).text((-a, -b), t, font=f, fill=255)
esc = esc.resize((int(esc.width * 1.75), 14), Image.LANCZOS)
m.paste(esc, ((nx - esc.width) // 2, 1))
im = Image.new("RGB", (nx * p, ny * p), (5, 4, 3))
d = ImageDraw.Draw(im)
for j in range(ny):
    for i in range(nx):
        on = m.getpixel((i, j)) > 105
        r = p * .46 if on else p * .26
        x, y = i * p + p / 2, j * p + p / 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 158, 32) if on else (26, 17, 8))
g = im.filter(ImageFilter.GaussianBlur(9))
im = Image.blend(im, Image.eval(g, lambda v: min(255, int(v * 1.5))), .35)
im.save(P / "led.png")
