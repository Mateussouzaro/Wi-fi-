"""logo.py — letreiro original FACELESS: capitais altas de alto contraste desenhadas aqui (nenhuma fonte), com a faixa do meio
apagada como o rosto de um retrato raspado. python3 logo.py saida.png [largura]   (PNG com transparência). Story: FACELESS-KIT"""
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as g, gaussian_filter1d as g1, map_coordinates

W, H, E = 2048, 640, 3  # tela de trabalho e superamostra
ALT, HASTE, FIO = 470, 50, 9  # altura da letra, haste grossa, fio fino
r = np.random.default_rng(1997)


def traco(d, pts, larg):
    """traço de largura variável: larg(i, n, tangente) por ponto."""
    p = np.array(pts, float)
    t = np.gradient(p, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
    n = np.stack([-t[:, 1], t[:, 0]], 1)
    w = np.array([larg(i / (len(p) - 1), t[i]) for i in range(len(p))])[:, None] / 2
    d.polygon([tuple(q * E) for q in np.concatenate([p + n * w, (p - n * w)[::-1]])], fill=255)


def arco(cx, cy, rx, ry, a0, a1, n=90):
    a = np.radians(np.linspace(a0, a1, n))
    return np.stack([cx + rx * np.cos(a), cy - ry * np.sin(a)], 1)


def letra(d, c, x, y):
    """desenha com o canto superior esquerdo em (x, y); devolve a largura"""
    b, q = y + ALT, lambda *p: d.polygon([(a * E, b_ * E) for a, b_ in p], fill=255)
    ret = lambda x0, y0, x1, y1: q((x0, y0), (x1, y0), (x1, y1), (x0, y1))
    if c in "FEL":
        larg = {"F": 158, "E": 168, "L": 160}[c]
        ret(x + 16, y, x + 16 + HASTE, b)
        for yy in (y, b - FIO):  # serifas em fio
            if yy == y or c != "F":
                ret(x, yy, x + 16 + HASTE + 16, yy + FIO)
        if c == "F":
            ret(x - 2, b - FIO, x + HASTE + 42, b)
        if c in "FE":
            ret(x + 16, y, x + larg, y + FIO)
            q((x + larg - 26, y), (x + larg, y), (x + larg + 3, y + 74), (x + larg - 4, y + 74))
            m = y + ALT * .455
            ret(x + 16, m, x + larg - 34, m + FIO)
            q((x + larg - 40, m - 34), (x + larg - 34, m - 34), (x + larg - 31, m + FIO + 34), (x + larg - 38, m + FIO + 34))
        if c in "EL":
            ret(x + 16, b - FIO, x + larg + 6, b)
            q((x + larg + 6, b), (x + larg - 22, b), (x + larg + 2, b - 86), (x + larg + 9, b - 86))
        return larg
    if c == "A":
        larg, px = 214, x + 104
        q((px - 5, y - 10), (px + 5, y - 10), (x + 26, b), (x + 14, b))
        q((px - 12, y - 10), (px + 14, y - 10), (x + larg - 16, b), (x + larg - 16 - HASTE - 6, b))
        ret(x + 52, y + ALT * .66, x + larg - 62, y + ALT * .66 + FIO)
        ret(x - 4, b - FIO, x + 48, b)
        ret(x + larg - 90, b - FIO, x + larg + 4, b)
        return larg
    if c == "C":
        larg = 176
        lw = lambda u, t: FIO + (HASTE + 4 - FIO) * max(0, abs(t[1])) ** 2.2 * (.35 + .65 * np.sin(np.pi * np.clip(u * 1.05 - .02, 0, 1)))
        traco(d, arco(x + 104, y + ALT / 2, 82, ALT / 2 - 2, 44, 316, 160), lw)
        q((x + larg - 14, y + 30), (x + larg - 6, y + 30), (x + larg - 3, y + 122), (x + larg - 12, y + 122))
        q((x + larg - 12, b - 104), (x + larg - 5, b - 104), (x + larg - 5, b - 34), (x + larg - 14, b - 34))
        return larg
    if c == "S":
        larg = 158
        cx, a, m = x + 80, ALT * .235, y + ALT * .47
        p = np.concatenate([arco(cx, y + a + 2, 62, a, 28, 180, 60), arco(cx, y + a + 2, 62, a, 180, 236, 26)[1:]])
        fim = arco(cx - 4, b - ALT * .265 - 2, 70, ALT * .265, 56, 0, 26)
        s = np.linspace(0, 1, 40)[1:-1, None]
        t0, t1 = p[-1] - p[-2], fim[1] - fim[0]
        t0, t1 = t0 / np.linalg.norm(t0) * 150, t1 / np.linalg.norm(t1) * 150
        h = (2 * s**3 - 3 * s**2 + 1) * p[-1] + (s**3 - 2 * s**2 + s) * t0 + (-2 * s**3 + 3 * s**2) * fim[0] + (s**3 - s**2) * t1
        p = np.concatenate([p, h, fim, arco(cx - 4, b - ALT * .265 - 2, 70, ALT * .265, 0, -150, 70)[1:]])
        traco(d, p, lambda u, t: FIO + (HASTE + 6 - FIO) * np.exp(-((u - .47) / .20) ** 2))
        q((x + larg - 24, y + 26), (x + larg - 16, y + 26), (x + larg - 14, y + 116), (x + larg - 22, y + 116))
        q((x + 8, b - 120), (x + 16, b - 120), (x + 19, b - 24), (x + 11, b - 24))
        return larg


def ruido(h, w, *esc):
    v = sum(g(r.standard_normal((h, w)), s) * s for s in esc)
    return (v - v.mean()) / v.std()


def desenha():
    im = Image.new("L", (W * E, H * E), 0)
    d = ImageDraw.Draw(im)
    vao, ls = 58, [letra(ImageDraw.Draw(Image.new("L", (9, 9))), c, 0, 0) for c in "FACELESS"]
    ajuste = [-26, -22, 0, 0, 0, 0, 0]  # entreletra óptica (F-A e A-C)
    x = (W - sum(ls) - vao * 7 - sum(ajuste)) / 2
    y0 = (H - ALT) / 2
    for i, c in enumerate("FACELESS"):
        letra(d, c, x, y0)
        x += ls[i] + vao + (ajuste[i] if i < 7 else 0)
    a = np.asarray(im.resize((W, H), Image.LANCZOS), float) / 255
    # faixa apagada: esfregada para o lado, em fiapos
    yy = np.arange(H)[:, None]
    faixa = np.exp(-(((yy - H * .44) / 62.0) ** 4))
    onda = g1(r.standard_normal((H, 1)), 9, axis=0) * 60 + g1(r.standard_normal((H, 1)), 2, axis=0) * 14
    xx = np.arange(W)[None, :] + faixa * onda
    des = map_coordinates(a, [np.broadcast_to(yy, (H, W)), np.broadcast_to(xx, (H, W))], order=1)
    borr = sum(g1(des, s, axis=1) for s in (14, 44, 90)) / 3
    fiapo = g1(r.standard_normal((H, W)), 60, axis=1)
    fiapo = np.clip(.5 + .42 * fiapo / fiapo.std(), 0, 1)
    apag = np.clip(borr * 1.35 * fiapo ** 1.5, 0, 1)
    pele = np.clip(.5 + .8 * ruido(H, W, 3, 11), 0, 1)
    m = np.clip(faixa * 1.25 - .12 * pele, 0, 1)
    a = a * (1 - m) + apag * m
    # desgaste de tinta
    n1, n2 = ruido(H, W, 1.2, 3.5), ruido(H, W, 9, 28)
    a *= np.clip(1.25 - .55 * np.clip(n1 - 1.05, 0, 2) * np.clip(n2 + .7, 0, 2) * 2.4, 0, 1)
    for _ in range(34):  # riscos finos
        x0, y1, c, an = r.uniform(0, W), r.uniform(0, H), r.uniform(60, 330), r.normal(np.pi / 2, .35)
        t = np.linspace(0, 1, 500)
        px, py = (x0 + np.cos(an) * c * t + 7 * t * t).astype(int), (y1 + np.sin(an) * c * t).astype(int)
        ok = (px > 0) & (px < W - 1) & (py > 0) & (py < H)
        a[py[ok], px[ok]] *= .25
    a = np.clip(g(a, .55), 0, 1)
    tom = np.clip(1 - .16 * np.clip(n2, 0, 2) - .30 * (yy / H) ** 2, .45, 1)[..., None]
    cor = np.array([236, 229, 212.0]) * tom
    # sombra larga atrás, para ler sobre qualquer fundo
    s = np.clip(g(a, 16) * 1.5, 0, .72)
    b = np.minimum(np.minimum(yy, H - 1 - yy), np.minimum(np.arange(W), W - 1 - np.arange(W))[None, :])
    s *= np.clip(b / 60, 0, 1)  # a sombra morre antes da borda da imagem
    al = a + s * (1 - a)
    rgb = np.where(al[..., None] > 1e-4, cor * (a / np.maximum(al, 1e-4))[..., None], 0)
    return Image.fromarray(np.dstack([rgb, al * 255]).clip(0, 255).astype("uint8"), "RGBA")


if __name__ == "__main__":
    im = desenha()
    l = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
    im.resize((l, round(l * H / W)), Image.LANCZOS).save(sys.argv[1], optimize=True)
