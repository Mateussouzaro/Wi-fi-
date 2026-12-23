"""noite.py — pinta o que se vê pelas janelas do hotel: noite de chuva, névoa, lua e árvores secas atrás de um vidro embaçado.

python3 -I tools/modelagem/noite.py saida.png [--visto visto.png]
A imagem (1024 x 768) é um panorama; cada janela mostra um recorte de 512 x 768 (Modules/Telas). O Roblox passa o quadro por uma curva que
escurece e satura (medida nos prints da versão 12): a imagem sai compensada, e --visto grava como deve aparecer na tela. Story: FACELESS-KIT
"""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H, S = 1024, 768, 2
rng = np.random.default_rng(1997)
# entrada (albedo x luz) -> saída na tela, em escala linear
CX = np.log([.001, .003, .0066, .0159, .0374, .06, .141, .476, 1, 3])
CY = np.log([.0001, .0005, .0012, .02, .064, .10, .33, .789, .95, 1])


def ruido(w, h, passo, oit=5, seed=0):
    r, s, a = np.random.default_rng(seed), np.zeros((h, w)), 1.0
    for _ in range(oit):
        g = Image.fromarray(r.random((max(2, int(h / passo[1]) + 2), max(2, int(w / passo[0]) + 2))).astype("f4"))
        s += a * np.asarray(g.resize((w, h), Image.BICUBIC))
        a, passo = a * .5, (max(2, passo[0] / 2), max(2, passo[1] / 2))
    return (s - s.min()) / (s.max() - s.min())


def arvore(d, x, y, ang, comp, esp, r, nivel=0, sobe=1):
    """Galho com torção; cada ponta se divide e fica mais fina. Desenha direto em d (máscara)."""
    if esp < .55 or nivel > 13:
        return
    passos = max(3, int(comp / 9))
    for i in range(passos):
        ang = ang * (1 - .012 * sobe) + r.normal(0, .07)
        nx, ny = x + np.sin(ang) * comp / passos, y - np.cos(ang) * comp / passos
        e = esp * (1 - .28 * i / passos)
        d.line([x, y, nx, ny], fill=255, width=max(1, int(round(e))))
        d.ellipse([nx - e / 2, ny - e / 2, nx + e / 2, ny + e / 2], fill=255)
        x, y = nx, ny
        if nivel > 0 and r.random() < .16:
            arvore(d, x, y, ang + r.choice([-1, 1]) * r.uniform(.5, 1.1), comp * r.uniform(.4, .65), e * .42, r, nivel + 2, sobe)
    for lado in ((-1, 1) if r.random() < .86 else (r.choice([-1, 1]),)):
        arvore(d, x, y, ang + lado * r.uniform(.22, .62), comp * r.uniform(.7, .9), esp * r.uniform(.58, .76), r, nivel + 1, sobe)


def camada(lista, desf):
    m = Image.new("L", (W * S, H * S))
    d = ImageDraw.Draw(m)
    for x, y, ang, comp, esp, seed in lista:
        arvore(d, x * S, y * S, ang, comp * S, esp * S, np.random.default_rng(seed), 0, 0 if abs(ang) > .8 else 1)
    m = m.resize((W, H), Image.LANCZOS)
    return np.asarray(m.filter(ImageFilter.GaussianBlur(desf)) if desf else m, "f4")[..., None] / 255


def cor(*c):
    return np.array(c, "f4") / 255


def pinta():
    y = np.linspace(0, 1, H)[:, None, None]
    x = np.linspace(0, 1, W)[None, :, None]
    im = np.concatenate([np.interp(y[:, :, 0], [0, .35, .62, .74, 1], [c[k] / 255 for c in ((11, 15, 24), (26, 35, 50), (58, 72, 90), (50, 62, 78), (13, 16, 22))]) for k in range(3)], 1)[:, None, :] * np.ones((1, W, 1))
    nuv = ruido(W, H, (420, 150), 6, 3)[..., None]
    im *= .62 + .76 * nuv
    dl = np.hypot((x - .67) * W, (y - .2) * H)
    im += cor(150, 164, 178) * np.exp(-(dl / 46) ** 2) * .85 + cor(72, 88, 106) * np.exp(-dl / 120) * (.55 + .7 * nuv)
    im = im * (1 - .55 * np.clip(1 - np.abs(nuv - .52) * 9, 0, 1) * (dl < 170))  # nuvem fina passando na frente da lua
    nev = ruido(W, H, (500, 90), 5, 8)[..., None]
    longe = camada([(k * 78 + 20, 640, (k % 3 - 1) * .06, 66 + (k * 37) % 34, 10, 40 + k) for k in range(14)], 1.6)
    im = im * (1 - longe * .62) + cor(36, 46, 60) * longe * .62
    im = im + (cor(66, 80, 98) - im) * np.clip(1 - np.abs(y - .74) / .2, 0, 1) * (.25 + .5 * nev)
    meio = camada([(140, 800, .05, 176, 30, 5), (405, 790, -.06, 138, 22, 17), (640, 800, .07, 150, 24, 29), (900, 800, -.05, 184, 32, 23)], .8)
    im = im * (1 - meio * .9) + cor(15, 20, 28) * meio * .9
    im = im + (cor(52, 64, 80) - im) * np.clip((y - .78) / .22, 0, 1) * (.12 + .4 * nev)
    perto = camada([(-20, 150, 1.25, 120, 13, 71), (1050, 70, -1.3, 128, 13, 77)], .7)
    im = im * (1 - perto * .96) + cor(5, 7, 10) * perto * .96
    return np.clip(im, 0, 1)


def vidro(im):
    """Vidro embaçado com caminhos de água: onde a gota escorreu se enxerga nítido; em volta, borrado e leitoso."""
    p = Image.fromarray((im * 255).astype("u1"))
    borr = np.asarray(p.filter(ImageFilter.GaussianBlur(3.2)), "f4") / 255
    m, luz = Image.new("L", (W, H)), Image.new("L", (W, H))
    d, dl = ImageDraw.Draw(m), ImageDraw.Draw(luz)
    for _ in range(230):
        x, y, fim, e = rng.uniform(0, W), rng.uniform(-60, H * .8), 0, rng.uniform(1.6, 5.2)
        fim = y + rng.uniform(40, 420) * (e / 4)
        while y < fim:
            nx, ny = x + rng.normal(0, .9), y + rng.uniform(5, 12)
            d.line([x, y, nx, ny], fill=int(rng.uniform(170, 255)), width=int(e))
            x, y = nx, ny
        d.ellipse([x - e, y - e * 1.5, x + e, y + e * 1.4], fill=255)
        dl.arc([x - e, y - e * 1.5, x + e, y + e * 1.4], 20, 160, fill=220, width=1)
        dl.point([(x - e * .3, y - e * .7)], fill=150)
    for _ in range(1500):
        x, y, e = rng.uniform(0, W), rng.uniform(0, H), rng.uniform(.5, 2.1)
        d.ellipse([x - e, y - e, x + e, y + e], fill=int(rng.uniform(90, 220)))
        if e > 1.2:
            dl.point([(x, y + e * .6)], fill=int(rng.uniform(80, 190)))
    a = np.asarray(m.filter(ImageFilter.GaussianBlur(.8)), "f4")[..., None] / 255
    b = np.asarray(luz.filter(ImageFilter.GaussianBlur(.5)), "f4")[..., None] / 255
    sujo = ruido(W, H, (60, 90), 5, 21)[..., None]
    leite = borr * .82 + cor(40, 48, 58) * .22 * (.5 + sujo)
    r = leite * (1 - a * .85) + im * a * .85 * .92 + cor(150, 168, 186) * b * .5
    return np.clip(r * (.86 + .22 * sujo), 0, 1)


def grao(im):
    return np.clip(im + rng.normal(0, .004, im.shape), 0, 1)


if __name__ == "__main__":
    im = grao(vidro(pinta()))
    if "--visto" in sys.argv:
        Image.fromarray((im * 255).astype("u1")).save(sys.argv[sys.argv.index("--visto") + 1])
    li = im ** 2.2
    lum = np.maximum(li @ np.array([.2126, .7152, .0722]), .0004)[..., None]
    ent = (li * .86 + lum * .14) * np.exp(np.interp(np.log(lum), CY, CX)) / lum  # só a luminância: a curva por canal mudaria a cor
    Image.fromarray((np.clip(ent, 0, 1) ** (1 / 2.2) * 255).round().astype("u1")).save(sys.argv[1], optimize=True)
