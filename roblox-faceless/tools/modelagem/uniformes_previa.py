"""uniformes_previa.py — os uniformes vestidos nos corpos R15 medidos no Roblox (tests/r15.lua), no Blender (Story: FACELESS-LOJA).

blender -b --python tools/modelagem/uniformes_previa.py -- <saida.png> <nome[,nome...]> [corpo[:pose[:giro]] ...] [--tam 1600x900] [--am 24] [--perto x,y,z,larg]
corpos: normal alto baixo esguio; poses: pe anda agacha lanterna; giro em graus (0 = de frente, 180 = de costas)
"""
import math
import os
import re
import sys

import bpy
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import kit_base as K
import kit_previa as V
import kit_uniformes  # noqa: F401 (preenche U.UNIFORMES)
import uniformes as U


def rot(x=0, y=0, z=0):
    x, y, z = np.radians([x, y, z])
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


POSES = {
    "pe": {"RightShoulder": rot(4, 0, 3), "LeftShoulder": rot(-3, 0, -3), "RightElbow": rot(10), "LeftElbow": rot(8), "Neck": rot(0, 6)},
    "anda": {"RightShoulder": rot(-38, 0, 4), "LeftShoulder": rot(42, 0, -4), "RightElbow": rot(38), "LeftElbow": rot(62), "RightHip": rot(38), "LeftHip": rot(-26), "RightKnee": rot(-34),
             "LeftKnee": rot(-48), "LeftAnkle": rot(12), "Waist": rot(-6, 8), "Neck": rot(0, -6)},
    "agacha": {"RightHip": rot(95, 0, 6), "LeftHip": rot(70, 0, -6), "RightKnee": rot(-118), "LeftKnee": rot(-118), "RightAnkle": rot(24), "LeftAnkle": rot(40), "Waist": rot(-24), "RightShoulder": rot(48, 0, 6),
               "LeftShoulder": rot(40, 0, -8), "RightElbow": rot(80), "LeftElbow": rot(74), "Neck": rot(16)},
    "lanterna": {"RightShoulder": rot(66, 0, -4), "RightElbow": rot(24), "LeftShoulder": rot(6, 0, -4), "LeftElbow": rot(14), "RightHip": rot(8), "LeftHip": rot(-8), "LeftKnee": rot(-10), "Neck": rot(4, 10)},
}


def dobra(corpo, tr):
    tam, juntas = corpo
    r = {}

    def anda(n, M, p):
        r[n] = (M, p)
        for j, a, b, o, q in juntas:
            if a == n:
                M2 = M @ tr.get(j, np.eye(3))
                anda(b, M2, p + M @ o - M2 @ q)
    anda("HumanoidRootPart", np.eye(3), np.zeros(3))
    return r


def cabeca(tam, M, p, cena):
    """cabeça lisa só para dar escala (no jogo é a da pessoa)"""
    g = []
    n = 2.6
    for i in range(25):
        f = -math.pi / 2 + math.pi * i / 24
        l = []
        for j in range(33):
            a = 2 * math.pi * j / 32
            v = np.array([math.cos(f) * math.sin(a), math.sin(f), math.cos(f) * math.cos(a)])
            v = np.sign(v) * np.abs(v) ** (2 / n)
            l.append(v / max(1e-9, (np.abs(v) ** n).sum() ** (1 / n)) * tam / 2 * (.86, 1, .92))
        g.append(l)
    P = np.array(g).reshape(-1, 3) @ M.T + p
    P = np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1)
    f = [(i * 33 + j, i * 33 + j + 1, (i + 1) * 33 + j + 1, (i + 1) * 33 + j) for i in range(24) for j in range(32)]
    me = bpy.data.meshes.new("cabeca")
    me.from_pydata(P.tolist(), [], f)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    m = bpy.data.materials.new("pele")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value = (.42, .24, .15, 1), .55
    me.materials.append(m)
    o = bpy.data.objects.new("cabeca", me)
    cena.collection.objects.link(o)
    return o


def pessoa(nome, corpo, pose, x, giro, cena, com_cabeca=True):
    c = CORPOS[corpo]
    q = dobra(c, POSES[pose])
    junta = {j[0]: (j[3], j[4]) for j in c[1]}
    chao = min((q[k][1] + q[k][0] @ (np.array([0, -c[0][k][1] / 2, s * .4])))[1] for k in ("RightFoot", "LeftFoot") for s in (-1, 1))
    raiz = bpy.data.objects.new(f"{nome}_{corpo}", None)
    raiz.location, raiz.rotation_euler = (x, 0, -chao), (0, 0, math.radians(giro))
    cena.collection.objects.link(raiz)
    for membro, pos, nor, uv, tri in U.veste(nome, c[0], junta, q):
        o = bpy.data.objects.new(membro, V.malha(membro, "uni_" + nome, (pos, nor, uv, tri)))
        cena.collection.objects.link(o)
        o.parent = raiz
    if com_cabeca:
        o = cabeca(c[0]["Head"], *q["Head"], cena)
        o.parent = raiz
    return raiz


CORPOS = U.corpos()
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    op = lambda n, d: a[a.index(n) + 1] if n in a else d
    pos = [x for i, x in enumerate(a) if not x.startswith("--") and (i == 0 or not a[i - 1].startswith("--"))]
    w, h = map(int, op("--tam", "1600x900").split("x"))
    cena = V.inicia(w, h, int(op("--am", 24)), (.10, .11, .13), .6, .5, threads=int(op("--fios", 4)))
    nomes = pos[1].split(",")
    for n in nomes:
        V.REC["uni_" + n] = {"metal": True, "alfa": False}
    quem = [(n, *(q.split(":") + ["pe", "0"])[:3]) for n in nomes for q in (pos[2:] or ["normal"])]
    passo = float(op("--passo", 3.6))
    for i, (n, corpo, pose, giro) in enumerate(quem):
        if len(quem) and pose.lstrip("-").isdigit():
            pose, giro = "pe", pose
        pessoa(n, corpo, pose, -(i - (len(quem) - 1) / 2) * passo, float(giro), cena)
    larg, alt = max(len(quem) * passo, 6.4 * w / h), 6.4
    cx, cz = 0, 2.72
    if "--perto" in a:
        cx, cz, larg = map(float, op("--perto", "").split(","))
    V.camera((cx, 40, cz + 5), (cx, 0, cz), 50, max(larg, 0 if "--perto" in a else alt * w / h))
    me = bpy.data.meshes.new("chao")
    L = 60
    me.from_pydata([(-L, L, 0), (L, L, 0), (L, -6, 0), (-L, -6, 0), (L, -6, 40), (-L, -6, 40)], [], [(3, 2, 1, 0), (5, 4, 2, 3)])
    m = bpy.data.materials.new("fundo")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.045, .042, .040, 1)
    me.materials.append(m)
    cena.collection.objects.link(bpy.data.objects.new("chao", me))
    e = max(1, len(quem) * passo / 12) ** 2
    V.luz("AREA", (6, 9, 10), 1500 * e, (1, .87, .70), (0, 0, 2.5), tam=5)
    V.luz("AREA", (-9, 7, 5), 520 * e, (.64, .78, 1), (0, 0, 2.5), tam=6)
    V.luz("AREA", (2, -5, 9), 900 * e, (.9, .95, 1), (0, 0, 3), tam=5)
    cena.render.filepath = os.path.abspath(pos[0])
    bpy.ops.render.render(write_still=True)
    print("FOTO", pos[0])
