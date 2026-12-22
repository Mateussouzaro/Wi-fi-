"""limpa.py — tira os pontos brilhantes e o grão de um render de conferência. Uso: python3 limpa.py entrada.png saida.jpg [largura]
Story: FACELESS-KIT"""
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import median_filter
from skimage.restoration import denoise_nl_means

im = np.asarray(Image.open(sys.argv[1]).convert("RGB"), np.float32) / 255
for tam, k, piso in ((3, 1.6, .06), (5, 2.0, .05), (3, 1.5, .05)):
    med = np.stack([median_filter(im[..., c], tam) for c in range(3)], -1)
    l, m = im.max(-1), med.max(-1)
    fora = (l > m * k + piso) & (m < .75)
    im = np.where(fora[..., None], med, im)
g = im.mean(-1)
s = max(.004, float(np.median(np.abs(g[1:, 1:] - g[:-1, 1:] - g[1:, :-1] + g[:-1, :-1]))) / 1.349)  # grão pela diferença diagonal
im = denoise_nl_means(im, patch_size=5, patch_distance=6, h=.75 * s, sigma=s, fast_mode=True, channel_axis=-1)
o = Image.fromarray((np.clip(im, 0, 1) * 255).astype("uint8"))
if len(sys.argv) > 3:
    w = int(sys.argv[3])
    o = o.resize((w, round(o.height * w / o.width)), Image.LANCZOS)
o.save(sys.argv[2], quality=92)
