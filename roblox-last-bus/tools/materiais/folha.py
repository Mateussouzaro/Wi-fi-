"""Folha de contato das texturas próprias: python3 -I tools/materiais/folha.py saida.png [regex]"""
import os, re, sys
from PIL import Image, ImageDraw
D = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/materiais/tex"))
rx = re.compile(sys.argv[2] if len(sys.argv) > 2 else ".")
ns = [f[:-8] for f in sorted(os.listdir(D)) if f.endswith("_cor.png") and not os.path.islink(os.path.join(D, f)) and rx.search(f)]
W, T = 5, 290
im = Image.new("RGB", (W * T, ((len(ns) + W - 1) // W) * (T + 14)), "#667")
dr = ImageDraw.Draw(im)
for i, n in enumerate(ns):
    a = Image.open(os.path.join(D, n + "_cor.png")).convert("RGBA").resize((T, T))
    im.paste(a, ((i % W) * T, (i // W) * (T + 14) + 14), a)
    dr.text(((i % W) * T + 2, (i // W) * (T + 14) + 1), n, fill="white")
im.save(sys.argv[1])
print(im.size, ns)
