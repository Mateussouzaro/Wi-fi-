"""previa.py — fotos das peças no Blender (Cycles) com as texturas do jogo, em luz de fim de tarde.

blender -b --python tools/modelagem/previa.py -- saida.png <peca[@x,y,z,giro]>... --cam x,y,z --alvo x,y,z [--lente 35] [--am 40] [--tam 960x540]
  [--ceu dia|tarde|noite] [--sem Parte,Parte] [--chao asfalto] [--luz x,y,z,energia,cor;...]
folha: ... -- saida.png folha peca... --cel 12x12
Coordenadas do modelador (x direita, y frente, z cima). Story: LASTBUS-KIT
"""
import importlib
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import kit_base as K

for m in sorted(f[:-3] for f in os.listdir(AQUI) if f.startswith("lb_") and f.endswith(".py")):
    importlib.import_module(m)

TEX = os.path.join(K.RAIZ, "assets/materiais/tex/")
REC = json.load(open(os.path.join(K.RAIZ, "assets/materiais/receitas.json")))
MATS, MALHAS, S = {}, {}, None


def linear(h):
    return tuple(((int(h[i:i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4))


def material(k, tom=None):
    ch = (k, tom)
    if ch in MATS:
        return MATS[ch]
    m = MATS[ch] = bpy.data.materials.new(str(ch))
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    cor = (*linear(tom), 1) if tom else (.8, .8, .8, 1)
    if k == "luz":
        b.inputs["Base Color"].default_value = cor
        b.inputs["Emission Color"].default_value = cor
        b.inputs["Emission Strength"].default_value = 3.0
        return m
    if k == "vidro":
        b.inputs["Base Color"].default_value = (*linear(tom), 1) if tom else (.10, .15, .16, 1)
        b.inputs["Roughness"].default_value = .06
        b.inputs["Alpha"].default_value = .42
        return m
    if k in ("liso", "tela") or k not in REC:
        b.inputs["Base Color"].default_value = cor if tom else ((.02, .02, .02, 1) if k == "tela" else (.7, .7, .7, 1))
        b.inputs["Roughness"].default_value = .35
        return m

    def tx(s, c):
        t = n.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(f"{TEX}{k}_{s}.png", check_existing=True)
        t.image.colorspace_settings.name = "sRGB" if c else "Non-Color"
        return t
    c = tx("cor", True)
    out = c.outputs[0]
    if tom:
        mx = n.new("ShaderNodeMixRGB")
        mx.blend_type = "MULTIPLY"
        mx.inputs[0].default_value = 1
        mx.inputs[2].default_value = cor
        l.new(out, mx.inputs[1])
        out = mx.outputs[0]
    l.new(out, b.inputs["Base Color"])
    q = n.new("ShaderNodeNormalMap")
    l.new(tx("normal", False).outputs[0], q.inputs["Color"])
    l.new(q.outputs[0], b.inputs["Normal"])
    l.new(tx("rugosidade", False).outputs[0], b.inputs["Roughness"])
    if REC[k]["metal"]:
        l.new(tx("metal", False).outputs[0], b.inputs["Metallic"])
    if REC[k]["alfa"]:
        l.new(c.outputs[1], b.inputs["Alpha"])
    return m


def malha(nome, mat, dados, tom=None):
    pos, nor, uv, tri = dados
    me = bpy.data.meshes.new(nome)
    me.from_pydata(pos.tolist(), [], tri.tolist())
    me.uv_layers.new().data.foreach_set("uv", uv[tri.reshape(-1)].reshape(-1).astype("f4"))
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.normals_split_custom_set(nor[tri.reshape(-1)].tolist())
    me.materials.append(material(mat, tom))
    return me


def poe(chave, x=0, y=0, z=0, giro=0, esconde=()):
    if chave not in MALHAS:
        MALHAS[chave] = [(p, malha(K.nome_obj(p, m, t), m, d, t)) for (p, m, t), d in K.junta_tons(K.constroi(chave).final()).items()]
    raiz = bpy.data.objects.new(chave, None)
    raiz.location, raiz.rotation_euler = (x, y, z), (0, 0, math.radians(giro))
    S.collection.objects.link(raiz)
    for p, me in MALHAS[chave]:
        if p not in esconde:
            o = bpy.data.objects.new(me.name, me)
            S.collection.objects.link(o)
            o.parent = raiz
            o.visible_shadow = REC.get(me.name.split("__")[1], {}).get("sombra", True)
    return raiz


def luz(tipo, p, e, cor=(1, 1, 1), alvo=None, tam=.6, ang=60):
    d = bpy.data.lights.new("l", tipo)
    d.energy, d.color = e, cor
    if tipo == "AREA":
        d.size = tam
    elif tipo == "SUN":
        d.angle = math.radians(tam)
    else:
        d.shadow_soft_size = tam
    if tipo == "SPOT":
        d.spot_size, d.spot_blend = math.radians(ang), .6
    o = bpy.data.objects.new("l", d)
    o.location = p
    if alvo is not None:
        o.rotation_euler = (Vector(alvo) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    S.collection.objects.link(o)


def camera(p, alvo, lente=35, orto=None):
    c = bpy.data.cameras.new("c")
    c.lens, c.clip_end = lente, 6000
    if orto:
        c.type, c.ortho_scale = "ORTHO", orto
    o = bpy.data.objects.new("c", c)
    o.location = p
    o.rotation_euler = (Vector(alvo) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    S.collection.objects.link(o)
    S.camera = o


CEUS = {"dia": ((.55, .68, .85), 1.0, 4.0, (1, .95, .86), (60, 40, 70)), "tarde": ((.42, .40, .46), .75, 4.2, (1, .62, .34), (-70, -90, 34)),
        "noite": ((.05, .07, .11), .5, .35, (.6, .7, 1), (40, -30, 60))}


def inicia(w, h, am, ceu="tarde", expo=.0):
    global S
    bpy.ops.wm.read_factory_settings(use_empty=True)
    S = bpy.context.scene
    MATS.clear()
    MALHAS.clear()
    S.world = bpy.data.worlds.new("w")
    S.world.use_nodes = True
    cor, fo, sol, csol, dirs = CEUS[ceu]
    b = S.world.node_tree.nodes["Background"]
    b.inputs[0].default_value, b.inputs[1].default_value = (*cor, 1), fo
    luz("SUN", dirs, sol, csol, (0, 0, 0), 3)
    r, c = S.render, S.cycles
    r.engine = "CYCLES"
    c.samples, c.max_bounces, c.diffuse_bounces, c.transparent_max_bounces, c.sample_clamp_indirect = am, 4, 2, 12, 3
    c.use_adaptive_sampling, c.adaptive_threshold = True, .05
    try:
        c.use_denoising, c.denoiser = True, "OPENIMAGEDENOISE"
    except TypeError:
        c.use_denoising = False
    r.threads_mode, r.threads = "FIXED", 4
    r.resolution_x, r.resolution_y = w, h
    S.view_settings.view_transform, S.view_settings.look, S.view_settings.exposure = "AgX", "AgX - Medium High Contrast", expo
    return S


def chao(mat, lado=400):
    st = K.STUDS.get(mat, 10)
    me = bpy.data.meshes.new("chao")
    me.from_pydata([(-lado, -lado, 0), (lado, -lado, 0), (lado, lado, 0), (-lado, lado, 0)], [], [(0, 1, 2, 3)])
    u = me.uv_layers.new()
    for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
        u.data[i].uv = (q[0] * 2 * lado / st, q[1] * 2 * lado / st)
    me.materials.append(material(mat))
    S.collection.objects.link(bpy.data.objects.new("chao", me))


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    op = lambda n, d: a[a.index(n) + 1] if n in a else d
    pos = [x for i, x in enumerate(a) if not x.startswith("--") and (i == 0 or not a[i - 1].startswith("--"))]
    w, h = map(int, op("--tam", "960x540").split("x"))
    v3 = lambda t: tuple(map(float, t.split(",")))
    inicia(w, h, int(op("--am", 40)), op("--ceu", "tarde"), float(op("--expo", 0)))
    if pos[1] == "folha":
        ks = pos[2:]
        cx, cz = map(float, op("--cel", "12x13").split("x"))
        n = min(max(1, int(round(math.sqrt(len(ks) * w / h * cz / cx)))), len(ks))
        lin = math.ceil(len(ks) / n)
        for i, k in enumerate(ks):
            x, z = -(i % n - (n - 1) / 2) * cx, -(i // n) * cz
            P = np.concatenate([d[0] for d in K.constroi(k).final().values()])
            c = (P.min(0) + P.max(0)) / 2
            o = poe(k)
            o.rotation_euler = (math.radians(-float(op("--inc", 14))), 0, math.radians(-float(op("--gir", 28))))
            o.location = (x - c[0] * .9, -c[1], z - c[2])
        esc, zc = max(n * cx, lin * cz * w / h), -(lin - 1) * cz / 2
        camera((0, 200, zc), (0, 0, zc), 50, esc)
        luz("SUN", (40, 90, 80), 2.6, (1, .97, .92), (0, 0, 0), 5)
    else:
        for q in pos[1:]:
            k, _, t = q.partition("@")
            t = [float(v) for v in t.split(",")] if t else []
            poe(k, *(t + [0] * (4 - len(t))), esconde=tuple(op("--sem", "").split(",")))
        if op("--chao", "asfalto") != "nao":
            chao(op("--chao", "asfalto"))
        for q in [x for x in op("--luz", "").split(";") if x]:
            f = q.split(",")
            luz("POINT", tuple(map(float, f[:3])), float(f[3]), linear(f[4]) if len(f) > 4 else (1, 1, 1))
        camera(v3(op("--cam", "40,40,16")), v3(op("--alvo", "0,0,5")), float(op("--lente", 35)))
    S.render.filepath = os.path.abspath(pos[0])
    bpy.ops.render.render(write_still=True)
