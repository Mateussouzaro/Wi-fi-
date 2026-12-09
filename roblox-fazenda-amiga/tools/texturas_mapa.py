"""Draws the map's tiling textures (PNG 256x256, transparent where the part's own colour should show) into a folder:
  tx_janelas.png  2 x 2 windows with frames, glass and a highlight; one warm lit window (apartment blocks)
  tx_vidro.png    a glass curtain wall: blue panels, thin mullions, a diagonal sheen (office towers)
Uploaded with tools/enviar_icones.py (files named tx_* go up like the icons, into src/IconesUI.lua).

Usage: python tools/texturas_mapa.py <folder>
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PASTA = sys.argv[1]
os.makedirs(PASTA, exist_ok=True)
N = 256


def vidro(w, h, base, claro, aceso=False):
    """one pane: vertical gradient, a soft diagonal highlight, a darker lower sill line"""
    y = np.linspace(0, 1, h)[:, None]
    x = np.linspace(0, 1, w)[None, :]
    c0, c1 = np.array(base, float), np.array(claro, float)
    img = c1 * (1 - y[..., None]) * 0.35 + c0 * (0.65 + 0.35 * y[..., None])
    img = np.broadcast_to(img, (h, w, 3)).copy()
    if aceso:
        quente = np.array((255, 214, 130), float)
        img = quente * (0.75 + 0.25 * (1 - y[..., None])) + img * 0.0
    brilho = np.exp(-((x + y * 0.55 - 0.42) / 0.07) ** 2)[..., None]
    img = img + brilho * (255 - img) * 0.45
    return np.clip(img, 0, 255)


def janelas():
    im = np.zeros((N, N, 4), np.uint8)
    cel = N // 2
    for j in range(2):
        for i in range(2):
            x0, y0 = i * cel, j * cel
            # frame (light grey, opaque) and a sill under the glass
            mx, my = 22, 18
            im[y0 + my - 6:y0 + cel - my + 8, x0 + mx - 6:x0 + cel - mx + 6] = (232, 232, 236, 255)
            gw, gh = cel - 2 * mx, cel - 2 * my
            g = vidro(gw, gh, (40, 70, 110), (150, 200, 240), aceso=(i == 1 and j == 0))
            im[y0 + my:y0 + my + gh, x0 + mx:x0 + mx + gw, :3] = g.astype(np.uint8)
            im[y0 + my:y0 + my + gh, x0 + mx:x0 + mx + gw, 3] = 255
            # the cross bar of the window
            cx = x0 + cel // 2
            im[y0 + my:y0 + my + gh, cx - 2:cx + 2] = (232, 232, 236, 255)
            im[y0 + cel - my + 2:y0 + cel - my + 8, x0 + mx - 10:x0 + cel - mx + 10] = (205, 205, 212, 255)
    return Image.fromarray(im, "RGBA")


def cortina():
    g = vidro(N, N, (34, 78, 128), (140, 200, 245))
    im = np.zeros((N, N, 4), np.uint8)
    im[..., :3] = g.astype(np.uint8)
    im[..., 3] = 235
    pil = Image.fromarray(im, "RGBA")
    d = ImageDraw.Draw(pil)
    for k in range(0, N + 1, N // 4):  # mullions: 4 panels across, 2 floors high
        d.rectangle([k - 2, 0, k + 2, N], fill=(210, 220, 230, 255))
    for k in range(0, N + 1, N // 2):
        d.rectangle([0, k - 4, N, k + 4], fill=(200, 210, 222, 255))
    return pil


janelas().save(os.path.join(PASTA, "tx_janelas.png"))
cortina().filter(ImageFilter.SMOOTH).save(os.path.join(PASTA, "tx_vidro.png"))
print("ok", sorted(f for f in os.listdir(PASTA) if f.startswith("tx_")))
