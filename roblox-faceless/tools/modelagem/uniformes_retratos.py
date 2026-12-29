"""uniformes_retratos.py — retrato de cada uniforme num manequim de porcelana sem rosto, fundo transparente, para o guarda-roupa e a vitrine da loja.

blender -b -t 2 --python tools/modelagem/uniformes_retratos.py -- <pasta> [--so mensageiro,skins] [--tam 432x660] [--am 64] [--fios 2]
Sai <pasta>/<nome>.png; "skins" é o busto do mensageiro (figura do item). loja_molduras.py apronta e guarda no jogo. Story: FACELESS-LOJA
"""
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit_previa as V
import uniformes_previa as P

rot = P.rot
P.POSES.update({  # parados, cada um do seu jeito
    "r_mensageiro": {"RightShoulder": rot(-14, 0, 5), "RightElbow": rot(6), "LeftShoulder": rot(12, 0, -5), "LeftElbow": rot(12), "Neck": rot(0, 8), "Waist": rot(0, 4), "RightHip": rot(-4), "LeftHip": rot(5)},
    "r_governanta": {"RightShoulder": rot(20, 0, -7), "RightElbow": rot(46, 0, -20), "LeftShoulder": rot(20, 0, 7), "LeftElbow": rot(46, 0, 20), "Neck": rot(-4, 6)},
    "r_zelador": {"RightShoulder": rot(6, 0, 9), "RightElbow": rot(22), "LeftShoulder": rot(-4, 0, -9), "LeftElbow": rot(16), "Neck": rot(-6, -10), "Waist": rot(-3, -4), "RightHip": rot(6, 0, 4), "LeftHip": rot(-5, 0, -4)},
    "r_gerente": {"RightShoulder": rot(-24, 0, 4), "RightElbow": rot(20), "LeftShoulder": rot(18, 0, -3), "LeftElbow": rot(62, 0, 14), "Neck": rot(3, 10), "Waist": rot(2, 5), "RightHip": rot(-3), "LeftHip": rot(4)},
    "r_honra": {"RightShoulder": rot(10, 0, 8), "RightElbow": rot(30, 0, -6), "LeftShoulder": rot(-10, 0, -6), "LeftElbow": rot(18), "Neck": rot(4, 12), "Waist": rot(2, 5), "RightHip": rot(7), "LeftHip": rot(-7), "LeftKnee": rot(-6)},
})
NOMES = ("mensageiro", "governanta", "zelador", "gerente", "honra")
GIRO = {"governanta": 20, "zelador": 24, "honra": 18}


def porcelana(tam, M, p, cena):
    """cabeça oval e lisa, sem rosto: louça creme com brilho"""
    o = P.cabeca_lisa(tam, M, p, cena)
    m = bpy.data.materials.new("louca")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"].inputs
    b["Base Color"].default_value, b["Roughness"].default_value = (.50, .42, .33, 1), .36
    o.data.materials.clear()
    o.data.materials.append(m)
    return o


P.cabeca_lisa, P.cabeca = P.cabeca, porcelana


def foto(nome, w, h, am, fios, saida):
    cena = V.inicia(w, h, am, (.12, .11, .13), .42, .62, threads=fios)
    cena.render.film_transparent = True
    cena.render.image_settings.color_mode = "RGBA"
    traje = "mensageiro" if nome == "skins" else nome
    V.REC["uni_" + traje] = {"metal": True, "alfa": False}
    P.pessoa(traje, "normal", "r_" + traje, 0, GIRO.get(traje, 22) if nome != "skins" else 28, cena)
    if nome == "skins":  # busto quadrado: o gorro e a jaqueta de botões dourados
        alvo, alt = (-.06, 0, 4.04), 3.86
    else:
        alvo, alt = (0, 0, 2.80), 6.05
    V.camera((alvo[0], 40, alvo[2] + 3.2), alvo, 50, alt * max(w / h, 1))
    if h > w:
        cena.camera.data.sensor_fit, cena.camera.data.ortho_scale = "VERTICAL", alt
    c = (0, 0, alvo[2])
    V.luz("AREA", (6.5, 8.5, 9), 1500, (1, .85, .66), c, tam=4)  # a lâmpada do armário, quente
    V.luz("AREA", (-9, 7, 4.5), 560, (.62, .76, 1), c, tam=6)
    V.luz("AREA", (-4.5, -7, 8), 1500, (.74, .85, 1), c, tam=3.5)  # contorno frio
    V.luz("AREA", (6, -7, 4), 900, (1, .62, .36), c, tam=3)
    V.luz("AREA", (0, 11, 1), 170, (1, .93, .84), c, tam=7)
    cena.render.filepath = os.path.abspath(saida)
    bpy.ops.render.render(write_still=True)
    print("RETRATO", nome, flush=True)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    op = lambda n, d: a[a.index(n) + 1] if n in a else d
    os.makedirs(a[0], exist_ok=True)
    w, h = map(int, op("--tam", "432x660").split("x"))
    for n in (op("--so", "").split(",") if "--so" in a else (*NOMES, "skins")):
        foto(n, *((h, h) if n == "skins" else (w, h)), int(op("--am", 64)), int(op("--fios", 2)), os.path.join(a[0], n + ".png"))
