"""Draws the pieces of the MAGIC ERA interface (style: slanted game buttons with a thick black outline,
soft vertical shading, halftone dots, a light stripe; the game tints them with ImageColor3).
Every piece is white/grey so one image serves every colour; the masks are for the moving gleam.
Usage: gerar_ui.py <output folder>"""
import sys, os, json, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
SS = 4  # supersampling

def cisalhar(im, s):
    # slants an image: the top moves right by s pixels (s in final pixels * SS)
    w, h = im.size
    k = s / h
    return im.transform((w, h), Image.AFFINE, (1, k, -s, 0, 1, 0), resample=Image.BICUBIC)

def forma(w, h, raio, inclin, borda=0):
    # a rounded rectangle slanted by `inclin`, as an L mask (SS scale)
    W, H = w * SS, h * SS
    m = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(m)
    b = borda * SS
    # drawn upright, then slanted: the top moves right by `inclin`, so leave that room on the right
    d.rounded_rectangle([b, b, W - 1 - inclin * SS - b, H - 1 - b], radius=max(1, raio * SS - b), fill=255)
    return cisalhar(m, inclin * SS)

def sombreado(W, H, topo, base):
    g = Image.new('L', (1, H))
    for y in range(H):
        f = y / max(1, H - 1)
        g.putpixel((0, y), int(topo + (base - topo) * f))
    return g.resize((W, H))

def meio_tom(W, H, passo, rmax, canto='dir'):
    # halftone dots, bigger towards one corner
    m = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(m)
    for y in range(0, H, passo):
        for x in range(0, W, passo):
            ox = (passo // 2) if (y // passo) % 2 else 0
            cx, cy = x + ox, y
            f = (cx / W) * 0.7 + (1 - cy / H) * 0.3 if canto == 'dir' else ((1 - cx / W) * 0.6 + (1 - cy / H) * 0.4)
            r = rmax * max(0.0, f - 0.25) / 0.75
            if r > 0.6:
                d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    return m

def peca(nome, w, h, raio, inclin, contorno, redondo=False):
    W, H = w * SS, h * SS
    if redondo:
        externo = Image.new('L', (W, H), 0)
        ImageDraw.Draw(externo).ellipse([0, 0, W - 1, H - 1], fill=255)
        interno = Image.new('L', (W, H), 0)
        c = contorno * SS
        ImageDraw.Draw(interno).ellipse([c, c, W - 1 - c, H - 1 - c], fill=255)
    else:
        externo = forma(w, h, raio, inclin)
        interno = forma(w, h, raio, inclin, contorno)
    # fill: light grey shading (the tint makes it the colour), white dots, a light stripe, a lower shadow
    corpo = sombreado(W, H, 238, 168)
    dots = meio_tom(W, H, 9 * SS, 3.2 * SS)
    corpo = Image.composite(Image.new('L', (W, H), 255), corpo, dots.point(lambda v: v * 0.75))
    faixa = Image.new('L', (W, H), 0)
    fd = ImageDraw.Draw(faixa)
    x0 = int(W * 0.16)
    fd.polygon([(x0, 0), (x0 + int(W * 0.07), 0), (x0 + int(W * 0.07) - int(H * 0.45), H), (x0 - int(H * 0.45), H)], fill=120)
    faixa = faixa.filter(ImageFilter.GaussianBlur(2 * SS))
    corpo = Image.composite(Image.new('L', (W, H), 255), corpo, faixa)
    sombra = sombreado(W, H, 0, 0)
    sd = ImageDraw.Draw(sombra)
    sd.rectangle([0, int(H * 0.78), W, H], fill=70)
    sombra = sombra.filter(ImageFilter.GaussianBlur(3 * SS))
    corpo = ImageChops.subtract(corpo, sombra)
    rgb = Image.merge('RGB', (corpo, corpo, corpo))
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    img.paste((14, 12, 20, 255), (0, 0), externo)            # black outline
    img.paste(rgb, (0, 0), interno)                          # the body
    img = img.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(OUT, nome + '.png'))
    mask = Image.new('RGBA', (W, H), (255, 255, 255, 0))
    mask.paste((255, 255, 255, 255), (0, 0), interno)
    mask.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, nome + '_mascara.png'))
    return [nome, nome + '_mascara']

def barra(nome, w, h, inclin, contorno, fundo):
    W, H = w * SS, h * SS
    externo = forma(w, h, h // 2 - 2, inclin)
    interno = forma(w, h, h // 2 - 2, inclin, contorno)
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    if fundo:
        img.paste((14, 12, 20, 255), (0, 0), externo)
        corpo = sombreado(W, H, 40, 62)
        img.paste(Image.merge('RGB', (corpo, corpo, corpo)), (0, 0), interno)
    else:
        corpo = sombreado(W, H, 255, 175)
        faixa = Image.new('L', (W, H), 0)
        ImageDraw.Draw(faixa).rectangle([0, int(H * 0.12), W, int(H * 0.36)], fill=150)
        faixa = faixa.filter(ImageFilter.GaussianBlur(2 * SS))
        corpo = Image.composite(Image.new('L', (W, H), 255), corpo, faixa)
        img.paste(Image.merge('RGB', (corpo, corpo, corpo)), (0, 0), interno)
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, nome + '.png'))
    return [nome]

lista = {}
for n in peca('ui_botao', 512, 176, 30, 34, 13): lista[n] = 'Botão inclinado'
for n in peca('ui_tile', 300, 260, 34, 30, 13): lista[n] = 'Bloco inclinado'
for n in peca('ui_redondo', 256, 256, 0, 0, 13, redondo=True): lista[n] = 'Botão redondo'
for n in barra('ui_barra_fundo', 512, 64, 18, 7, True): lista[n] = 'Barra (fundo)'
for n in barra('ui_barra_cheia', 512, 64, 18, 7, False): lista[n] = 'Barra (cheia)'
saida = {k: {'arquivo': os.path.join(OUT, k + '.png'), 'desc': 'Interface: ' + v} for k, v in lista.items()}
json.dump(saida, open(os.path.join(OUT, 'lista.json'), 'w'), ensure_ascii=False, indent=1)
print(len(saida), 'pieces')
