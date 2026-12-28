#!/usr/bin/env python3
"""imagens.py — imagens próprias do LAST BUS feitas por código: partículas (fumaça, folhas, chuva, respingo, brilho), gotas do para-brisa, vinheta,
grade do letreiro e o nome do jogo em LED. uso: python3 tools/interface/imagens.py [nome...] -> assets/interface/*.png   Story: LASTBUS-INTERFACE"""
import math, os, random, subprocess, sys, tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
SAIDA = os.path.join(RAIZ, "assets/interface")
FONTES = os.environ.get("FONTES_TTF", "/tmp/lb-fontes") + "/node_modules/@fontsource/overpass/files"
rng = np.random.default_rng(7)


def ruido(n, oitavas=5, base=4):
    """ruído suave 0..1 que emenda nas bordas."""
    t = np.zeros((n, n))
    amp, tot = 1.0, 0.0
    for o in range(oitavas):
        m = min(n, base * 2 ** o)
        g = rng.random((m, m))
        g = np.kron(g, np.ones((n // m, n // m)))
        t += amp * gaussian_filter(g, n / m * .45, mode="wrap")
        tot += amp
        amp *= .55
    t /= tot
    return (t - t.min()) / (t.max() - t.min())


def rgba(cor, a):
    h, w = a.shape
    o = np.zeros((h, w, 4), np.uint8)
    o[..., :3] = np.clip(cor, 0, 255)
    o[..., 3] = np.clip(a * 255, 0, 255)
    return Image.fromarray(o)


def fumaca():
    """2x2 baforadas diferentes, brancas; o jogo pinta de fumaça, vapor ou poeira."""
    n = 256
    o = Image.new("RGBA", (512, 512))
    yy, xx = np.mgrid[0:n, 0:n] / n - .5
    for i in range(4):
        a = np.zeros((n, n))
        r = random.Random(40 + i)
        for _ in range(16):
            g, d, s = r.uniform(0, 6.283), r.uniform(0, .27), r.uniform(.09, .15)
            a += np.exp(-(((xx - d * math.cos(g)) ** 2 + (yy - d * math.sin(g)) ** 2) / (2 * s * s)))
        a /= a.max()
        f = ruido(n, 6, 4)
        borda = np.clip((.49 - np.hypot(xx, yy)) / .15, 0, 1)
        alfa = np.clip(a * 1.5 - .75 * f * (1.15 - a), 0, 1) ** 1.05 * borda
        luz = 205 + 50 * np.clip(.5 - yy * 1.1 + (ruido(n, 5, 8) - .5) * .8, 0, 1)
        o.paste(rgba(luz[..., None], alfa * .9), (i % 2 * n, i // 2 * n))
    return o


def svg(corpo, w, h, defs="", fator=1):
    js = """const {chromium}=require('/opt/node22/lib/node_modules/playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:%d,height:%d},deviceScaleFactor:%d});
await p.goto('file://'+process.argv[1]);await p.screenshot({path:process.argv[2],omitBackground:true});await b.close()})()""" % (w, h, fator)
    with tempfile.TemporaryDirectory() as t:
        open(t + "/a.html", "w").write(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}"><defs>{defs}</defs>{corpo}</svg></body>')
        subprocess.run(["node", "-e", js, t + "/a.html", t + "/a.png"], check=True)
        return Image.open(t + "/a.png").convert("RGBA").copy()


def folhas():
    """2x2: folha verde, folha seca, papel e sacola: o que o vento leva primeiro."""
    d = """<linearGradient id="v" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8fae4a"/><stop offset="1" stop-color="#3f6a2c"/></linearGradient>
<linearGradient id="s" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#d79a45"/><stop offset="1" stop-color="#7d4a22"/></linearGradient>
<linearGradient id="p" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fbf6e6"/><stop offset=".55" stop-color="#d9d0b6"/><stop offset="1" stop-color="#f3ecd8"/></linearGradient>
<linearGradient id="b" x1="0" y1="0" x2=".3" y2="1"><stop offset="0" stop-color="#eef4f6"/><stop offset="1" stop-color="#a9b9c2"/></linearGradient>"""
    folha = lambda g: f'<path d="M38 218 C30 120 92 40 218 34 C226 150 150 226 38 218z" fill="url(#{g})" stroke="#00000055" stroke-width="4"/><path d="M34 226 Q120 140 200 54" fill="none" stroke="#0000004d" stroke-width="6"/><path d="M84 176 Q80 130 92 104 M120 140 Q122 100 140 76 M92 168 Q140 168 166 152 M126 134 Q166 134 190 112" fill="none" stroke="#00000038" stroke-width="4"/>'
    papel = '<path d="M46 60 L176 34 Q214 90 206 186 L78 222 Q40 150 46 60z" fill="url(#p)" stroke="#0000003a" stroke-width="3"/><path d="M176 34 Q150 80 206 186" fill="none" stroke="#00000022" stroke-width="7"/><path d="M72 88 L166 68 M76 112 L176 90 M80 136 L182 113 M86 160 L160 144" stroke="#5a5650" stroke-width="6" fill="none" opacity=".55"/>'
    sacola = '<path d="M74 84 Q30 170 70 214 Q128 236 190 212 Q230 160 182 82 L170 34 Q160 26 156 40 L152 84 Q128 96 104 84 L98 40 Q92 26 84 36z" fill="url(#b)" stroke="#00000033" stroke-width="4" opacity=".93"/><path d="M92 110 Q84 160 100 204 M130 112 Q136 160 128 212 M166 108 Q180 150 166 200" stroke="#0000001f" stroke-width="7" fill="none"/>'
    c = f'<g>{folha("v")}</g><g transform="translate(256,0)">{folha("s")}</g><g transform="translate(0,256)">{papel}</g><g transform="translate(256,256)">{sacola}</g>'
    return svg(c, 512, 512, d)


def chuva():
    """alguns riscos finos por partícula."""
    n = 256
    a = np.zeros((n, n))
    r = random.Random(3)
    for _ in range(7):
        x, y, c, f = r.randint(10, n - 11), r.randint(0, 110), r.randint(70, 140), r.uniform(.45, 1)
        t = np.linspace(0, 1, c)
        a[y:y + c, x] = np.maximum(a[y:y + c, x], np.sin(t * math.pi) ** .8 * f)
        a[y:y + c, x + 1] = np.maximum(a[y:y + c, x + 1], np.sin(t * math.pi) * f * .6)
    a = np.clip(gaussian_filter(a, (1.2, .55)) * 1.9, 0, 1)
    return rgba(np.full((n, n, 1), 235), a)


def respingo():
    """2x2 quadros: gota batendo e a coroa abrindo."""
    n = 256
    o = Image.new("RGBA", (512, 512))
    yy, xx = np.mgrid[0:n, 0:n] / n - .5
    for i in range(4):
        a = np.zeros((n, n))
        r = random.Random(9)
        raio = .06 + .09 * i
        anel = np.exp(-((np.hypot(xx, yy) - raio) / (.016 + .004 * i)) ** 2) * (1 - i * .2)
        a = np.maximum(a, anel)
        for _ in range(9):
            g, k = r.uniform(0, 6.283), r.uniform(.7, 1.25)
            d = raio * 1.35 * k
            a = np.maximum(a, np.exp(-(((xx - d * math.cos(g)) ** 2 + (yy - d * math.sin(g)) ** 2) / (2 * .009 ** 2))) * (1 - i * .22))
        o.paste(rgba(np.full((n, n, 1), 240), np.clip(a, 0, 1)), (i % 2 * n, i // 2 * n))
    return o


def brilho():
    n = 256
    yy, xx = (np.mgrid[0:n, 0:n] + .5) / n - .5
    d = np.hypot(xx, yy) * 2
    a = np.clip(1 - d, 0, 1) ** 2.4 * .85 + np.exp(-(d / .09) ** 2) * .5
    return rgba(np.full((n, n, 1), 255), np.clip(a + (rng.random((n, n)) - .5) * .012 * (a > .02), 0, 1))


def gotas():
    """gotas paradas no vidro, em ladrilho que emenda (512)."""
    n = 512
    alt = np.zeros((n, n))
    r = random.Random(12)
    yy, xx = np.mgrid[0:n, 0:n]
    for _ in range(150):
        cx, cy, R = r.uniform(0, n), r.uniform(0, n), r.choice([3, 4, 5, 6, 8, 11, 15])
        dx = (xx - cx + n / 2) % n - n / 2
        dy = (yy - cy + n / 2) % n - n / 2
        forma = (dx / R) ** 2 + (dy / (R * (1.15 + .25 * (dy < 0)))) ** 2 + .12 * np.sin(np.arctan2(dy, dx) * 3 + cx)
        alt = np.maximum(alt, np.sqrt(np.clip(1 - forma, 0, 1)) * min(1, R / 8))
    gy, gx = np.gradient(gaussian_filter(alt, 1.0, mode="wrap"))
    luz = np.clip(gy * 7 + gx * 2, -1, 1)
    cor = 128 + 120 * luz
    borda = np.clip(np.hypot(gx, gy) * 7, 0, 1)
    a = np.where(alt > .02, .16 + .62 * borda, 0)
    return rgba(cor[..., None], np.clip(a, 0, .85))


def vinheta():
    w, h = 512, 256
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt(((xx + .5) / w * 2 - 1) ** 2 * .82 + ((yy + .5) / h * 2 - 1) ** 2 * .82)
    a = np.clip((d - .52) / .72, 0, 1) ** 1.7
    return rgba(np.full((h, w, 1), 255), np.clip(a + (rng.random((h, w)) - .5) * .02 * (a > .01), 0, 1))


def led():
    """máscara escura com furos: 8x8 pontos por ladrilho de 64."""
    n = 256
    yy, xx = np.mgrid[0:n, 0:n]
    p = n // 8
    d = np.hypot((xx % p) - p / 2 + .5, (yy % p) - p / 2 + .5)
    a = np.clip((d - p * .36) / (p * .12), 0, 1)
    return rgba(np.full((n, n, 1), 10) + rng.integers(0, 5, (n, n, 1)), a)


def pontos(texto, fonte, tam, larg, alt):
    """texto como matriz de LEDs, bem no meio -> pontos acesos (alt x larg)."""
    f = ImageFont.truetype(os.path.join(FONTES, fonte), tam)
    m = Image.new("L", (larg, alt), 0)
    d = ImageDraw.Draw(m)
    a, b, c, e = d.textbbox((0, 0), texto, font=f)
    d.text(((larg - (c - a)) // 2 - a, (alt - (e - b)) // 2 - b), texto, font=f, fill=255)
    return np.asarray(m) > 118


def logo():
    """o letreiro de destino de um ônibus: LAST BUS em LED âmbar, faixa verde-petróleo e o subtítulo."""
    W, H = 1024, 512
    base = """<linearGradient id="c" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2b2f31"/><stop offset=".5" stop-color="#15181a"/><stop offset="1" stop-color="#0a0c0d"/></linearGradient>
<linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#277a83"/><stop offset="1" stop-color="#17545c"/></linearGradient>"""
    fita = '<path d="M60 352 H964 L934 452 H90z" fill="url(#f)" stroke="#0b2b2f" stroke-width="6"/><path d="M52 338 H972" stroke="#ef9f2b" stroke-width="12"/><path d="M90 462 H934" stroke="#e9e1c9" stroke-width="7"/>'
    corpo = f'<rect x="14" y="34" width="996" height="300" rx="34" fill="#e9e1c9" stroke="#6b6350" stroke-width="5"/><rect x="34" y="52" width="956" height="264" rx="22" fill="url(#c)" stroke="#000" stroke-width="6"/>{fita}'
    im = svg(corpo, W, H, base)
    passo, x0, y0 = 7, 42, 62
    nx, ny = 940 // passo, 246 // passo
    aceso = pontos("LAST BUS", "../../bebas-neue/files/bebas-neue-latin-400-normal.woff2", 37, nx, ny)
    camada = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(camada)
    r = 2.7
    for j in range(ny):
        for i in range(nx):
            x, y = x0 + i * passo + passo / 2, y0 + j * passo + passo / 2
            if aceso[j, i]:
                d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 190, 70, 255))
            else:
                d.ellipse([x - 1.7, y - 1.7, x + 1.7, y + 1.7], fill=(58, 48, 34, 255))
    luz = Image.new("RGBA", (W, H), (255, 140, 20, 0))
    luz.putalpha(camada.split()[0].point(lambda v: 255 if v > 200 else 0).filter(ImageFilter.GaussianBlur(9)).point(lambda v: min(255, int(v * 1.25))))
    im.alpha_composite(luz)
    im.alpha_composite(camada)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(os.path.join(FONTES, "overpass-latin-800-normal.woff2"), 74)
    t = "FUJA DO TORNADO"
    larg = sum(d.textlength(c, font=f) + 7 for c in t) - 7
    x = (W - larg) / 2
    for c in t:
        d.text((x, 403), c, font=f, fill=(246, 239, 220, 255), anchor="lm")
        x += d.textlength(c, font=f) + 7
    return im


TODAS = {"p_fumaca": fumaca, "p_folhas": folhas, "p_chuva": chuva, "p_respingo": respingo, "p_brilho": brilho, "gotas": gotas, "vinheta": vinheta, "led": led, "logo": logo}
if __name__ == "__main__":
    for n in sys.argv[1:] or TODAS:
        TODAS[n]().save(os.path.join(SAIDA, n + ".png"))
        print(n, "ok")
