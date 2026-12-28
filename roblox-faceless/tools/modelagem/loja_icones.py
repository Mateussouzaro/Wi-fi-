"""loja_icones.py — fotos de estúdio dos itens da loja, com os materiais do kit e fundo transparente.

blender -b -t 2 --python tools/modelagem/loja_icones.py -- <pasta> [--so radar,vip] [--tam 640] [--am 72]
Sai <pasta>/<item>.png (recorte); tools/modelagem/loja_molduras.py faz o ícone do produto e a figura da vitrine. Story: FACELESS-LOJA
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import kit_base as K
import kit_previa as V

VERDE, QUENTE, BRANCA = (.22, 1, .42), (1, .62, .30), (.92, .96, 1)
# item: peças [(chave, x, y, z, (rx, ry, rz) em graus)], giro do conjunto, altura da câmera em graus, cor e força do que acende
CENAS = {
    "radar": dict(pecas=[("radar", 0, 0, 0, (0, 0, 0))], giro=-27, alto=9, luz=(VERDE, 5)),
    "lanterna": dict(pecas=[("lanterna_especial", 0, 0, 0, (16, 0, 0))], giro=-47, alto=17, luz=(BRANCA, 3.2)),
    "corrida": dict(pecas=[("tenis", 0, 0, 0, (0, 0, 0))], giro=-52, alto=27, luz=(QUENTE, 1)),
    "renascer": dict(pecas=[("relogio_bolso", 0, 0, 0, (0, 0, 0))], giro=-22, alto=10, luz=(QUENTE, 1)),
    "vip": dict(pecas=[("chave_honra", 0, 0, 0, (0, 0, 0))], giro=-30, alto=50, luz=(QUENTE, 1)),
    "renascer1": dict(pecas=[("sais", 0, 0, 0, (0, 0, 0))], giro=-17, alto=9, luz=(QUENTE, 1)),
    "pilhas3": dict(pecas=[("bateria", -.40, -.10, 0, (0, 0, 12)), ("bateria", .38, -.06, 0, (0, 0, -16)), ("bateria", .02, .52, 0, (0, 0, 31))], giro=-24, alto=24, luz=(QUENTE, 1)),
    "megafone": dict(pecas=[("megafone", 0, 0, 0, (0, 0, 0))], giro=-38, alto=9, luz=((1, .12, .08), 6)),
}


def monta(nome, lado, am, linhas=2):
    c = CENAS[nome]
    s = V.inicia(lado, lado, am, (.10, .10, .13), .30, .55, threads=linhas)
    s.render.film_transparent = True
    s.render.image_settings.color_mode = "RGBA"
    V.material("luz", None, False, *c["luz"])
    V.MATS[("luz", (1, .62, .30), 9.0)] = V.MATS[("luz", c["luz"][0], c["luz"][1])]
    raiz = bpy.data.objects.new("conjunto", None)
    s.collection.objects.link(raiz)
    P = []
    R = Matrix.Rotation(math.radians(c["giro"]), 4, "Z")
    for chave, x, y, z, (rx, ry, rz) in c["pecas"]:
        o = V.poe(chave)
        M = Matrix.Translation((x, y, z)) @ Euler([math.radians(a) for a in (rx, ry, rz)]).to_matrix().to_4x4()
        o.matrix_world = R @ M
        for d in K.constroi(chave).final().values():
            P.append(d[0] @ np.array((R @ M).to_3x3()).T + np.array((R @ M).translation))
    P = np.concatenate(P)
    a = math.radians(c["alto"])
    frente = Vector((0, math.cos(a), math.sin(a)))  # da peça para a câmera
    cima = Vector((0, -math.sin(a), math.cos(a)))
    u, v, w = P @ np.array([-1., 0, 0]), P @ np.array(cima), P @ np.array(frente)
    cu, cv, tam = (u.min() + u.max()) / 2, (v.min() + v.max()) / 2, max(u.max() - u.min(), v.max() - v.min())
    alvo = Vector((-cu, 0, 0)) + cima * cv + frente * float(w.mean())
    dist = tam * 5.2
    V.camera(alvo + frente * dist, alvo, 50)
    s.camera.data.angle = 2 * math.atan(tam * 1.10 / 2 / (dist - (w.max() - w.mean()) * .6))
    s.camera.data.clip_end = 1000
    k = tam ** 2
    base = lambda d, f, z: alvo + Vector((d, 0, 0)) * tam + frente * f * tam + Vector((0, 0, z)) * tam
    V.luz("AREA", base(1.5, 1.5, 1.7), 95 * k, (1, .84, .62), alvo, tam=tam * .9)  # a lâmpada quente, à esquerda de quem olha
    V.luz("AREA", base(-1.9, .7, .5), 34 * k, (.58, .74, 1), alvo, tam=tam * 1.6)
    V.luz("AREA", base(-.9, -1.8, 1.5), 120 * k, (.72, .84, 1), alvo, tam=tam * .8)  # contorno frio
    V.luz("AREA", base(1.3, -1.7, .7), 70 * k, (1, .60, .34), alvo, tam=tam * .7)
    V.luz("AREA", base(.1, 2.6, -.2), 16 * k, (1, .95, .88), alvo, tam=tam * 2.2)
    return s


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    op = lambda n, d: a[a.index(n) + 1] if n in a else d
    os.makedirs(a[0], exist_ok=True)
    for nome in (op("--so", "").split(",") if "--so" in a else CENAS):
        s = monta(nome, int(op("--tam", 640)), int(op("--am", 72)))
        s.render.filepath = os.path.abspath(os.path.join(a[0], nome + ".png"))
        bpy.ops.render.render(write_still=True)
        print("ICONE", nome, flush=True)
