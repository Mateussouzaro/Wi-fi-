#!/usr/bin/env python3
"""Art of the Oficina parts (Shared/PecasCarro.luau), drawn here, uploaded by tools/enviar_imagens.py:

  peca_neon.png     the underglow on the ground: white (the Decal's Color3 tints it), brightest under the car,
                    fading out past the sides; 256 wide (across the car) x 512 long (along the car)
  peca_carbono.png  2x2 twill carbon fibre, tiles seamlessly (a Texture on the wing, StudsPerTile 0.8)

usage: python3 tools/arte_pecas.py <folder> && python3 tools/enviar_imagens.py <folder>
"""
import os, sys

import numpy as np
from PIL import Image


def neon(w=256, h=512):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    # the car's footprint is a rounded rectangle in the middle (PecasCarro makes the plane 4.5 studs wider and
    # 15 % longer than the car); light is strongest just under its edges (where the neon bars are) and fades out
    hx, hy, r = w * 0.27, h * 0.40, w * 0.13
    dx = np.maximum(np.abs(x - (w - 1) / 2) - (hx - r), 0)
    dy = np.maximum(np.abs(y - (h - 1) / 2) - (hy - r), 0)
    d = np.sqrt(dx ** 2 + dy ** 2) - r  # < 0 inside the footprint
    fora = np.exp(-np.maximum(d, 0) / (w * 0.075))
    dentro = 0.62 + 0.38 * np.exp(-np.maximum(-d, 0) / (w * 0.06))
    a = np.where(d > 0, fora, dentro)
    # no hard border at the image edge
    borda = np.minimum(np.minimum(x, w - 1 - x) / (w * 0.06), np.minimum(y, h - 1 - y) / (w * 0.06))
    a = a * np.clip(borda, 0, 1) * 0.9
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def carbono(n=256, fios=8):
    # 2x2 twill: each tow is a cell; warp over two, under two, shifted one per row
    y, x = np.mgrid[0:n, 0:n].astype(float)
    cel = n / fios
    cx, cy = np.floor(x / cel), np.floor(y / cel)
    fx, fy = (x % cel) / cel, (y % cel) / cel
    por_cima = ((cx + cy) % 4) < 2  # warp on top (runs along y) or weft on top (runs along x)
    # a tow is a rounded bundle: bright along its centre line, darker at the edges, with fine fibres
    t = np.where(por_cima, fx, fy)
    ao_longo = np.where(por_cima, fy, fx)
    bojo = np.sin(np.pi * t) ** 0.45
    fibras = 0.93 + 0.07 * np.sin(2 * np.pi * (np.where(por_cima, x, y) / (cel / 9)))
    brilho = np.where(por_cima, 0.85, 0.6)  # the two directions catch the light differently
    v = 26 + 40 * bojo * brilho * fibras * (0.9 + 0.1 * np.sin(np.pi * ao_longo))
    img = np.stack([v * 0.98, v * 1.0, v * 1.06], -1)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


if __name__ == "__main__":
    pasta = sys.argv[1]
    os.makedirs(pasta, exist_ok=True)
    neon().save(os.path.join(pasta, "peca_neon.png"))
    carbono().save(os.path.join(pasta, "peca_carbono.png"))
    print("ok", pasta)
