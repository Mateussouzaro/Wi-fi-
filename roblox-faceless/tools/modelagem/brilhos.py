"""brilhos.py — as duas imagens de luz no ar: o halo em volta de uma lâmpada acesa e o feixe de luar que entra pela janela.

python3 -I tools/modelagem/brilhos.py PASTA   -> halo.png (256 x 256) e feixe.png (128 x 128), brancas com alfa; a cor vem do código (LuzesCliente)
Envio: quadros.py envia (assets/modelos/imagens.json). Story: FACELESS-KIT
"""
import os
import sys

import numpy as np
from PIL import Image


def grava(nome, a):
    im = np.full(a.shape + (4,), 255, "u1")
    im[..., 3] = np.clip(a * 255 + np.random.default_rng(7).random(a.shape) - .5, 0, 255)  # o grão desfaz as faixas do degradê
    Image.fromarray(im).save(os.path.join(sys.argv[1], nome))


def perfil(r):
    """Alfa do halo a r (0 = centro, 1 = borda): miolo forte, véu largo e fim sem degrau. A prévia do celular (celular.py) usa a mesma conta."""
    return .50 * np.exp(-(r / .12) ** 2) + .34 * np.exp(-(r / .30) ** 2) * np.clip((1 - r) / .3, 0, 1) + .24 * np.clip(1 - r, 0, 1) ** 2


def halo(n=256):
    y, x = (np.mgrid[:n, :n] + .5) / n * 2 - 1
    r = np.hypot(x, y)
    return perfil(r)


def feixe(n=128):
    """Macio nas quatro bordas e igual nos dois sentidos: tanto faz para que lado o Beam deita a imagem. O sumir até o piso é do código."""
    y, x = np.abs((np.mgrid[:n, :n] + .5) / n * 2 - 1)
    s = lambda t, m: np.clip((1 - t) / m, 0, 1) ** 2 * (3 - 2 * np.clip((1 - t) / m, 0, 1))
    return s(x, .6) * s(y, .6)


if __name__ == "__main__":
    grava("halo.png", halo())
    grava("feixe.png", feixe())
