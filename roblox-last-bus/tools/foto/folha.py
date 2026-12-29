"""folha.py saida.jpg colunas foto.png ... : junta fotos (fundo transparente) sobre um céu cinza. Story: LASTBUS-FOTO"""
import sys

from PIL import Image

saida, col, fotos = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
W, H = 768, 432
o = Image.new("RGB", (col * (W + 8) - 8, -(-len(fotos) // col) * (H + 8) - 8), (255, 0, 255))
for k, f in enumerate(fotos):
    try:
        i = Image.open(f).convert("RGBA")
    except OSError as e:
        print(f, e)
        continue
    b = Image.new("RGBA", i.size, (120, 130, 150, 255))
    b.alpha_composite(i)
    o.paste(b.convert("RGB"), ((k % col) * (W + 8), (k // col) * (H + 8)))
o.save(saida, quality=90)
