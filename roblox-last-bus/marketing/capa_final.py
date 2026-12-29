#!/usr/bin/env python3
"""capa_final.py — junta as fotos de capa_cena.py: névoa pela distância, brilho das luzes, chuva, cor de cinema e o nome do jogo.
Uso: python3 marketing/capa_final.py PASTA SAIDA       (PASTA tem r_<cena>.png e n_<cena>.png)   Story: LASTBUS-PAGINA"""
import pathlib, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

AQUI = pathlib.Path(__file__).resolve().parent
T, D = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
D.mkdir(parents=True, exist_ok=True)
SO = sys.argv[3:]


def le(f):
    return np.asarray(Image.open(f).convert("RGBA")).astype(np.float32) / 255


def acha_raio(c, n):
    """onde está o relâmpago: claro e lá longe."""
    m = (c.min(-1) > .72) & (n[..., 0] * 1000 > 520) & (n[..., 3] > .5)
    return nd.binary_closing(m, iterations=2)


def relampago(c, m):
    """miolo branco e luz azulada em volta."""
    q = nd.gaussian_filter(m.astype(np.float32), .9)
    k = c.shape[0] / 1080
    halo = nd.gaussian_filter(q, 3 * k) * 1.1 + nd.gaussian_filter(q, 11 * k) * 1.5 + nd.gaussian_filter(q, 46 * k) * 2.6
    c = 1 - (1 - c) * (1 - np.clip(halo, 0, .95)[..., None] * np.array([.62, .76, 1.0]))
    return c + (1 - c) * np.clip(q * 1.5, 0, 1)[..., None]


def nevoa(c, n, cor, ini, meio, teto, livre):
    """mistura a cor do ar conforme a distância (n = 0..1000 studs); o céu e o relâmpago ficam como estão."""
    d = n[..., 0] * 1000
    f = np.clip(1 - np.exp(-np.maximum(0, d - ini) / meio), 0, teto) * n[..., 3] * (1 - nd.binary_dilation(livre, iterations=3))
    h = np.linspace(0, 1, c.shape[0])[:, None, None]
    ar = np.array(cor[0]) * (1 - h) + np.array(cor[1]) * h
    return c * (1 - f[..., None]) + ar * f[..., None]


def brilho(c, corte, r, forca):
    q = np.clip(c - corte, 0, 1) / (1 - corte)
    s = sum(nd.gaussian_filter(q, (k, k, 0)) * p for k, p in ((r * .25, .5), (r, .8), (r * 3, .7)))
    return 1 - (1 - c) * (1 - np.clip(s * forca, 0, 1))


def chuva(c, sem, n, forca, ang=-13):
    h, w = c.shape[:2]
    r = np.random.default_rng(sem)
    im = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y, l, v = r.uniform(-.1, 1.1) * w, r.uniform(-.1, 1) * h, r.uniform(.03, .11) * h, int(r.uniform(40, 150))
        d.line([x, y, x + l * np.tan(np.radians(ang)), y + l], fill=v, width=1 if r.random() < .75 else 2)
    m = np.asarray(im.filter(ImageFilter.GaussianBlur(.7))).astype(np.float32) / 255 * forca
    return c + (np.array([.80, .86, .95]) - c) * m[..., None]


def folhas(c, sem, n):
    """folhas e papéis bem perto da câmera, borrados pelo vento."""
    h, w = c.shape[:2]
    r = np.random.default_rng(sem)
    ca = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for _ in range(n):
        s = r.uniform(.010, .034) * h
        x, y = r.uniform(0, 1) * w, r.uniform(0, 1) * h
        if .24 < x / w < .74 and y / h > .28:
            continue
        cor = [(210, 200, 178), (92, 74, 40), (70, 84, 42), (150, 96, 40)][r.integers(4)]
        g = Image.new("RGBA", (int(s * 6), int(s * 6)), (0, 0, 0, 0))
        k, m = s * 3, r.uniform(.35, .9)
        ImageDraw.Draw(g).polygon([(k - s, k), (k - s * .2, k - s * m), (k + s, k - s * .2), (k + s * .3, k + s * m * .8)], fill=(*cor, 235))
        g = g.rotate(r.uniform(0, 360), Image.BICUBIC)
        a = np.asarray(g).astype(np.float32)
        a = nd.uniform_filter1d(a, max(1, int(s * r.uniform(.3, 1.1))), axis=1)
        ca.alpha_composite(Image.fromarray(a.astype(np.uint8)), (max(0, int(x - k)), max(0, int(y - k))))
    a = np.asarray(ca).astype(np.float32) / 255
    return c * (1 - a[..., 3:]) + a[..., :3] * a[..., 3:]


def cinema(c, contraste=1.12, sat=1.14, vin=.42):
    l = c @ np.array([.2126, .7152, .0722])
    c = l[..., None] + (c - l[..., None]) * sat
    c = c + (np.array([-.010, .006, .030]) * (1 - l[..., None]) ** 2 + np.array([.035, .010, -.020]) * l[..., None])
    c = np.clip(c, 0, 1)
    c = np.clip((c - .44) * contraste + .47, 0, 1)
    h, w = l.shape
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot((xx / w - .5) * 1.05, (yy / h - .5) * 1.05)
    return np.clip(c * (1 - vin * np.clip((d - .30) / .45, 0, 1) ** 1.6)[..., None], 0, 1)


def nome(im, larg, x, y):
    lg = Image.open(AQUI.parent / "assets/interface/logo.png").convert("RGBA")
    lg = lg.crop(lg.getbbox())
    lg = lg.resize((larg, int(lg.height * larg / lg.width)), Image.LANCZOS)
    so = Image.new("RGBA", im.size, (0, 0, 0, 0))
    m = Image.new("L", im.size, 0)
    m.paste(lg.split()[3], (x, y + 10))
    so.putalpha(m.filter(ImageFilter.GaussianBlur(18)).point(lambda v: int(v * .75)))
    im = im.convert("RGBA")
    im.alpha_composite(so)
    im.alpha_composite(lg, (x, y))
    return im.convert("RGB")


AR = ((.115, .110, .125), (.44, .33, .29))
CENAS = {
    "icone": dict(saida="icone.png", ar=AR, ini=150, meio=900, teto=.42, br=(.74, 14, .55), chuva=(3, 260, .45), folhas=(5, 26), tam=(1024, 1024)),
    "fuga": dict(saida="miniatura_1.png", ar=AR, ini=150, meio=900, teto=.42, br=(.74, 16, .55), chuva=(3, 420, .45), folhas=(8, 46), nome=(600, 1270, 46)),
    "posto": dict(saida="miniatura_2.png", ar=AR, ini=150, meio=900, teto=.42, br=(.78, 16, .5), chuva=(9, 420, .4), folhas=(4, 30)),
    "dentro": dict(saida="miniatura_3.png", ar=AR, ini=400, meio=2000, teto=.2, br=(.80, 18, .5), con=(1.10, 1.12, .5)),
}
for k, o in CENAS.items():
    if (SO and k not in SO) or not (T / f"r_{k}.png").exists():
        continue
    c = le(T / f"r_{k}.png")[..., :3]
    n = le(T / f"n_{k}.png")
    if n.shape[:2] != c.shape[:2]:
        n = np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize(c.shape[1::-1])).astype(np.float32) / 255
    m = acha_raio(c, n)
    c = nevoa(c, n, o["ar"], o["ini"], o["meio"], o["teto"], m)
    c = brilho(c, *o["br"])
    if "chuva" in o:
        c = relampago(c, m)
    if "folhas" in o:
        c = folhas(c, *o["folhas"])
    if "chuva" in o:
        c = chuva(c, *o["chuva"])
    c = cinema(c, *o.get("con", ()))
    im = Image.fromarray((c * 255 + .5).astype(np.uint8))
    if "nome" in o:
        im = nome(im, *o["nome"])
    im.save(D / o["saida"])
    print(o["saida"], im.size)
