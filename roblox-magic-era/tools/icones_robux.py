"""Icons for the game passes and developer products of MAGIC ERA (the picture Roblox shows in the purchase
window): a coloured disc (passes are shown round), a picture of the visual pack and a short label.
They are set with Open Cloud (PATCH ... imageFile; the proxy adds the API key).

Usage: python3 tools/icones_robux.py <lista.json of the pack pictures> <folder for the icons> [--enviar]
"""
import json, math, os, re, subprocess, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

LISTA = json.load(open(sys.argv[1]))
PASTA = sys.argv[2]
ENVIAR = '--enviar' in sys.argv
os.makedirs(PASTA, exist_ok=True)
U = '7123596760'
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
IDS = dict((k, int(v)) for k, v in re.findall(r'(\w+) = (\d+)', open(os.path.join(RAIZ, 'src', 'RobuxIds.lua')).read()))
PASSES = ('vip', 'moedas2x', 'mochila', 'asas')
FONTE = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'

# key: (picture of the pack or None, label, colour inside, colour outside)
ICONES = {
    'vip': ('insignia6', 'VIP', (255, 210, 90), (150, 80, 10)),
    'moedas2x': ('moeda', 'x2', (255, 220, 110), (170, 100, 20)),
    'mochila': ('bolsa', '80', (120, 200, 255), (20, 60, 130)),
    'asas': (None, '', (190, 130, 255), (50, 20, 110)),          # the broom is drawn
    'saco': ('moeda', '500', (255, 215, 100), (140, 80, 20)),
    'bau': ('item_bau', '3000', (255, 200, 90), (120, 60, 15)),
    'pocaoxp': (None, 'XP x2', (130, 255, 170), (20, 100, 60)),
    'trocagrimorio': ('grimorio', '', (200, 150, 255), (60, 20, 120)),
    'item_lamina': ('item_arma', '', (255, 150, 120), (110, 20, 20)),
    'item_manto': ('item_capa', '', (170, 140, 255), (30, 20, 80)),
    'item_anel': ('item_acessorio', '', (255, 235, 140), (90, 60, 140)),
}
N = 512


def disco(c0, c1):
    img = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    px = img.load()
    for y in range(N):
        for x in range(N):
            d = math.hypot(x - N / 2, y - N / 2) / (N / 2)
            if d <= 1:
                t = min(1, d * 1.05)
                px[x, y] = tuple(int(c0[i] * (1 - t) + c1[i] * t) for i in range(3)) + (255,)
    d = ImageDraw.Draw(img)
    d.ellipse([10, 10, N - 10, N - 10], outline=(255, 235, 170, 255), width=12)
    d.ellipse([28, 28, N - 28, N - 28], outline=(40, 20, 10, 140), width=4)
    return img


def figura(nome, tam):
    f = Image.open(LISTA[nome]['arquivo']).convert('RGBA')
    bb = f.getbbox()
    if bb:
        f = f.crop(bb)
    k = tam / max(f.size)
    return f.resize((max(1, int(f.width * k)), max(1, int(f.height * k))), Image.LANCZOS)


def vassoura(img):
    d = ImageDraw.Draw(img)
    # handle (diagonal), binding and bristles, a glow at the tip and sparkles
    a, b = (120, 140), (330, 350)
    d.line([a, b], fill=(110, 70, 40, 255), width=22)
    d.line([a, b], fill=(150, 100, 60, 255), width=8)
    d.ellipse([a[0] - 22, a[1] - 22, a[0] + 22, a[1] + 22], fill=(255, 210, 255, 255))
    cx, cy = 360, 380
    pts = [(310, 325), (350, 300), (440, 410), (420, 440), (400, 455), (290, 360)]
    d.polygon(pts, fill=(215, 175, 90, 255), outline=(120, 80, 30, 255))
    for i in range(7):
        t = i / 6
        x0, y0 = 315 + 40 * t, 330 - 25 * t
        d.line([(x0, y0), (x0 + 95 - 20 * t, y0 + 115 + 10 * t)], fill=(170, 130, 60, 255), width=3)
    d.line([(296, 338), (338, 302)], fill=(90, 50, 30, 255), width=14)
    for (x, y, r) in ((180, 330, 12), (230, 400, 9), (120, 250, 8), (260, 180, 10), (380, 200, 7)):
        d.polygon([(x, y - r * 2), (x + r * 0.6, y - r * 0.6), (x + r * 2, y), (x + r * 0.6, y + r * 0.6), (x, y + r * 2),
                   (x - r * 0.6, y + r * 0.6), (x - r * 2, y), (x - r * 0.6, y - r * 0.6)], fill=(255, 250, 200, 255))


def rotulo(img, txt):
    if not txt:
        return
    d = ImageDraw.Draw(img)
    tam = 120 if len(txt) <= 3 else (96 if len(txt) <= 4 else 84)
    f = ImageFont.truetype(FONTE, tam)
    w = d.textlength(txt, font=f)
    x, y = (N - w) / 2, N * 0.62
    d.text((x, y), txt, font=f, fill=(255, 255, 255, 255), stroke_width=10, stroke_fill=(30, 10, 5, 255))


for k, (fig, txt, c0, c1) in ICONES.items():
    img = disco(c0, c1)
    if fig:
        f = figura(fig, 300 if txt else 340)
        sombra = Image.new('RGBA', img.size, (0, 0, 0, 0))
        sombra.paste((0, 0, 0, 120), ((N - f.width) // 2 + 8, (N - f.height) // 2 - (40 if txt else 0) + 10), f)
        img = Image.alpha_composite(img, sombra.filter(ImageFilter.GaussianBlur(8)))
        img.paste(f, ((N - f.width) // 2, (N - f.height) // 2 - (40 if txt else 0)), f)
    elif k == 'asas':
        vassoura(img)
    else:  # the XP potion: a bottle shape
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([206, 110, 306, 170], 16, fill=(230, 220, 200, 255), outline=(60, 40, 20, 255), width=6)
        d.ellipse([136, 150, 376, 390], fill=(80, 230, 140, 255), outline=(20, 80, 40, 255), width=8)
        d.ellipse([176, 180, 246, 240], fill=(220, 255, 230, 200))
    rotulo(img, txt)
    arq = os.path.join(PASTA, k + '.png')
    img.save(arq)
    if ENVIAR and IDS.get(k):
        if k in PASSES:
            url = 'https://apis.roblox.com/game-passes/v1/universes/%s/game-passes/%d' % (U, IDS[k])
        else:
            url = 'https://apis.roblox.com/developer-products/v2/universes/%s/developer-products/%d' % (U, IDS[k])
        r = subprocess.run(['curl', '-s', '-m', '60', '-o', '/dev/null', '-w', '%{http_code}', '-X', 'PATCH', url,
                            '-F', 'imageFile=@' + arq + ';type=image/png'], capture_output=True, text=True)
        print(k, 'icone', r.stdout)
    else:
        print(k, 'gerado', arq)
