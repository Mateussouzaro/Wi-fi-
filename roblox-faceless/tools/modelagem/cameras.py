"""cameras.py — imagens do circuito interno (monitores e fitas do capítulo 1). Story: FACELESS-KIT

blender -b -t 2 --python cameras.py -- pasta cam_saguao cam_corredor ... [--am 20]
python3 cameras.py fita pasta_de_entrada pasta_de_saida     (vídeo antigo: cinza, linhas, chuvisco, lente)
Sem textos: nome da câmera, data e hora são escritos pelo jogo, nas duas línguas.
"""
import math
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
W, H = 512, 384

# chave: cena, posição da câmera, alvo, lente, infravermelho (energia)
VISTAS = {
    "cam_saguao": ("saguao", (2.2, -9.0, 11.3), (-1.2, 15, 1.4), 15, 5200),
    "cam_corredor": ("corredor", (-1.6, -19.0, 11.2), (.5, 6, 1.6), 17, 3600),
    "cam_quarto": ("quarto", (8.8, -10.6, 10.8), (-3.4, 6.5, 1.4), 15, 3000),
    "cam_geradores": ("geradores", (-13.4, -8.6, 10.8), (3.2, 10, 1.4), 15, 4200),
    "cam_garagem": ("garagem", (-22.4, -8.4, 11.0), (5, 22, .5), 15, 9000),
    "cam_seguranca": ("seguranca", (8.2, 4.6, 11.2), (-4.2, -7.4, 2.4), 14, 2200),
}


def monta(k):
    import bpy
    import kit_cenas
    import kit_previa as V
    cena, pos, alvo, lente, ir = VISTAS[k]
    kit_cenas.CENAS[cena](W, H, 20)
    for o in list(bpy.data.objects):  # sai a lanterna do jogador
        if o.type == "LIGHT" and o.data.type == "SPOT":
            bpy.data.objects.remove(o)
    if cena == "seguranca":
        V.poe("parede_escritorio_porta", -5, -10)
        V.poe("parede_escritorio_10", 5, -10)
        V.poe("porta_seguranca", -5, -10, 0, 0, 78)
    if cena == "quarto":
        V.poe("parede_quarto_10", 5, -12.5)
        V.poe("parede_quarto_porta", -5, -12.5)
    d = np.array(alvo, float) - pos
    d /= np.linalg.norm(d)
    V.luz("SPOT", tuple(np.array(pos) + d * .3 + [0, 0, -.35]), ir, (1, 1, 1), alvo, raio=.10, ang=118)
    V.camera(pos, alvo, lente)
    return V


def fita(ent, sai, seed):
    from PIL import Image
    from scipy.ndimage import gaussian_filter as g, gaussian_filter1d as g1, map_coordinates, median_filter
    r = np.random.default_rng(seed)
    im = np.asarray(Image.open(ent).convert("RGB"), float) / 255 @ [.34, .52, .14]
    m = median_filter(im, 3)
    im = np.where(im > m * 1.6 + .05, m, im)
    im = np.clip(im / max(.35, np.percentile(im, 99.2)), 0, 1.25) ** 1.12
    im = im + .55 * g(np.clip(im - .72, 0, 1), 6)  # brilho que vaza do tubo
    h, w = im.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    u, v = (xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2)
    k = 1 + .085 * (u * u + v * v)  # lente grande-angular
    desl = g1(r.standard_normal(h), 3) * 1.1
    for _ in range(2):  # rasgos horizontais da fita
        y0 = r.integers(int(h * .1), int(h * .92))
        desl += 9 * r.choice((-1, 1)) * np.exp(-((np.arange(h) - y0) / 2.6) ** 2)
    im = map_coordinates(im, [v * k * h / 2 + h / 2, u * k * w / 2 + w / 2 + desl[:, None]], order=1, mode="constant", cval=0)
    im = .80 * g1(im, .85, axis=1) + .20 * np.roll(g1(im, 1.4, axis=1), 4, 1)
    im = im * .95 + .030
    im += r.normal(0, .034, (h, w)) + g1(r.normal(0, .085, (h, w)), 1.6, axis=1)
    im *= np.where(np.arange(h) % 2, .90, 1.0)[:, None]
    im *= 1 + .05 * np.sin(np.arange(h) / h * 2 * math.pi * 1.5 + r.uniform(0, 6))[:, None]
    for _ in range(9):  # falhas brancas curtas
        y, x, n = r.integers(0, h), r.integers(0, w), r.integers(5, 34)
        im[y, x:x + n] += np.linspace(.55, .05, len(im[y, x:x + n]))
    im *= 1 - .50 * np.clip(np.hypot(u, v) - .55, 0, 1) ** 1.4
    im = np.clip(im, 0, 1)
    Image.fromarray((np.stack([im * .93, im, im * .965], -1) * 255).astype("uint8")).save(sai, optimize=True)


if __name__ == "__main__":
    if "--" in sys.argv:
        import bpy
        a = sys.argv[sys.argv.index("--") + 1:]
        am = int(a[a.index("--am") + 1]) if "--am" in a else 20
        for k in [x for x in a[1:] if x in VISTAS]:
            monta(k)
            S = bpy.context.scene
            S.cycles.samples = am
            S.render.filepath = os.path.join(os.path.abspath(a[0]), k + ".png")
            bpy.ops.render.render(write_still=True)
    elif sys.argv[1] == "fita":
        os.makedirs(sys.argv[3], exist_ok=True)
        for i, f in enumerate(sorted(os.listdir(sys.argv[2]))):
            if f.endswith(".png"):
                fita(os.path.join(sys.argv[2], f), os.path.join(sys.argv[3], f), 100 + i)
