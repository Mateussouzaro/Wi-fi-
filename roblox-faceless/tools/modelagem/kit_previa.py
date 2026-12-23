"""kit_previa.py — prévia das peças no Blender com os materiais reais (Cycles, sem denoiser).

blender -b --python tools/modelagem/kit_previa.py -- <saida.png> folha <chave>... [--am 48] [--tam 1600x900] [--cel 12x13]
blender -b --python tools/modelagem/kit_previa.py -- <saida.png> cena <nome> [--am 48]
Story: FACELESS-KIT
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

for m in sorted(f[:-3] for f in os.listdir(AQUI) if f.startswith("kit_") and f.endswith(".py") and f not in ("kit_base.py", "kit_previa.py", "kit_enviar.py", "kit_cenas.py")):
    importlib.import_module(m)

TEX = os.path.join(K.RAIZ, "assets/materiais/tex/")
REC = json.load(open(os.path.join(K.RAIZ, "assets/materiais/receitas.json")))
DEC = json.load(open(os.path.join(K.RAIZ, "assets/materiais/decalques.json")))
S, MATS, MALHAS = None, {}, {}


def linear(h):
    return tuple(((int(h[i:i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4))


def imagem(p, cor):
    i = bpy.data.images.load(p, check_existing=True)
    i.colorspace_settings.name = "sRGB" if cor else "Non-Color"
    return i


def material(k, tom=None, dec=False, luz=(1, .62, .30), forca=9.0):
    ch = (k, tom, dec) if k != "luz" else (k, luz, forca)
    if ch in MATS:
        return MATS[ch]
    m = bpy.data.materials.new(str(ch))
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    MATS[ch] = m
    if k == "luz":
        b.inputs["Base Color"].default_value = (.9, .8, .65, 1)
        b.inputs["Emission Color"].default_value = (*luz, 1)
        b.inputs["Emission Strength"].default_value = forca
        m.cycles.emission_sampling = "NONE"  # quem ilumina é a luz pontual ao lado; sem chuvisco
        return m
    if k == "tela":  # imagem posta pelo jogo
        b.inputs["Base Color"].default_value = (.030, .026, .022, 1)
        b.inputs["Roughness"].default_value = .25
        return m
    pre = TEX + ("d_" if dec else "") + k
    e = DEC[k] if dec else dict(normal=True, rugosidade=True, metal=REC[k]["metal"], alfa=REC[k]["alfa"])

    def tx(s, c):
        t = n.new("ShaderNodeTexImage")
        t.image = imagem(f"{pre}_{s}.png", c)
        return t
    c = tx("cor", True)
    out = c.outputs[0]
    if tom:
        mx = n.new("ShaderNodeMixRGB")
        mx.blend_type = "MULTIPLY"
        mx.inputs[0].default_value = 1
        mx.inputs[2].default_value = (*linear(tom), 1)
        l.new(out, mx.inputs[1])
        out = mx.outputs[0]
    l.new(out, b.inputs["Base Color"])
    if e["normal"]:
        q = n.new("ShaderNodeNormalMap")
        l.new(tx("normal", False).outputs[0], q.inputs["Color"])
        l.new(q.outputs[0], b.inputs["Normal"])
    if e["rugosidade"]:
        l.new(tx("rugosidade", False).outputs[0], b.inputs["Roughness"])
    else:
        b.inputs["Roughness"].default_value = .95
    if e.get("metal"):
        l.new(tx("metal", False).outputs[0], b.inputs["Metallic"])
    if dec or e.get("alfa"):
        l.new(c.outputs[1], b.inputs["Alpha"])
    return m


def malha(nome, mat, dados, tom=None):
    pos, nor, uv, tri = dados
    me = bpy.data.meshes.new(nome)
    me.from_pydata(pos.tolist(), [], tri.tolist())
    me.uv_layers.new().data.foreach_set("uv", uv[tri.reshape(-1)].reshape(-1).astype("f4"))
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if hasattr(me, "use_auto_smooth"):
        me.use_auto_smooth = True
    me.normals_split_custom_set(nor[tri.reshape(-1)].tolist())
    me.materials.append(material(mat, tom))
    return me


def poe(chave, x=0, y=0, z=0, giro=0, abre=0, esconde=(), tintas=None):
    """Coloca uma peça. Coordenadas do Blender; giro em graus ao redor de z (frente = +y)."""
    if chave not in MALHAS:
        MALHAS[chave] = [(p, m, t, malha(K.nome_obj(p, m, t), m, d, t)) for (p, m, t), d in K.constroi(chave).final().items()]
    raiz = bpy.data.objects.new(chave, None)
    raiz.location, raiz.rotation_euler = (x, y, z), (0, 0, math.radians(giro))
    S.collection.objects.link(raiz)
    for p, m, t, me in MALHAS[chave]:
        if p in esconde:
            continue
        o = bpy.data.objects.new(me.name, me)
        S.collection.objects.link(o)
        o.parent = raiz
        if m == "luz":
            o.visible_diffuse = o.visible_shadow = False
        if p == "Folha" and abre and chave.startswith("porta_"):
            a = math.radians(abre)  # dobradiça em x = 2.35
            o.location = (2.35 - 2.35 * math.cos(a), -2.35 * math.sin(a), 0)
            o.rotation_euler = (0, 0, a)
    return raiz


def decal(k, cx, cy, cz, n="y", esc=1.0, giro=0):
    """Decalque centrado, encostado na superfície de normal n ('x','-x','y','-y','z','-z')."""
    w, h = DEC[k]["largura"] * esc / 2, DEC[k]["altura"] * esc / 2
    N = {"x": (1, 0, 0), "-x": (-1, 0, 0), "y": (0, 1, 0), "-y": (0, -1, 0), "z": (0, 0, 1), "-z": (0, 0, -1)}[n]
    N = Vector(N)
    V = Vector((0, 0, 1)) if abs(N.z) < .5 else Vector((0, 1, 0))
    U = V.cross(N)
    a = math.radians(giro)
    U, V = U * math.cos(a) + V * math.sin(a), V * math.cos(a) - U * math.sin(a)
    c = Vector((cx, cy, cz)) + N * .012
    me = bpy.data.meshes.new(k)
    me.from_pydata([c - U * w - V * h, c + U * w - V * h, c + U * w + V * h, c - U * w + V * h], [], [(0, 1, 2, 3)])
    L = me.uv_layers.new()
    for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
        L.data[i].uv = q
    me.materials.append(material(k, None, True))
    S.collection.objects.link(bpy.data.objects.new(k, me))


def luz(tipo, p, e, cor=(1, 1, 1), alvo=None, raio=.3, ang=60, tam=None):
    d = bpy.data.lights.new("l", tipo)
    d.energy, d.color = e, cor
    if tipo == "AREA":
        d.size = tam or 6
    else:
        d.shadow_soft_size = raio
    if tipo == "SPOT":
        d.spot_size, d.spot_blend = math.radians(ang), .7
    o = bpy.data.objects.new("l", d)
    o.location = p
    if alvo is not None:
        o.rotation_euler = (Vector(alvo) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    S.collection.objects.link(o)
    return o


def camera(p, alvo, lente=24, orto=None):
    c = bpy.data.cameras.new("c")
    c.lens = lente
    if orto:
        c.type, c.ortho_scale = "ORTHO", orto
    o = bpy.data.objects.new("c", c)
    o.location = p
    o.rotation_euler = (Vector(alvo) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    S.collection.objects.link(o)
    S.camera = o


def inicia(w, h, am, fundo=(.02, .03, .05), fo=.35, expo=.3, contraste="Medium High Contrast", threads=3):
    global S
    bpy.ops.wm.read_factory_settings(use_empty=True)
    S = bpy.context.scene
    MATS.clear()
    MALHAS.clear()
    S.world = bpy.data.worlds.new("w")
    S.world.use_nodes = True
    b = S.world.node_tree.nodes["Background"]
    b.inputs[0].default_value, b.inputs[1].default_value = (*fundo, 1), fo
    r, c = S.render, S.cycles
    r.engine = "CYCLES"
    c.samples, c.use_denoising, c.max_bounces, c.diffuse_bounces, c.transparent_max_bounces, c.sample_clamp_indirect = am, False, 4, 2, 10, 3
    c.use_adaptive_sampling, c.adaptive_threshold = True, .04
    r.threads_mode, r.threads = "FIXED", threads
    r.resolution_x, r.resolution_y = w, h
    S.view_settings.view_transform, S.view_settings.look, S.view_settings.exposure = "Filmic", contraste, expo
    return S


def folha(chaves, w, h, am, cel):
    inicia(w, h, am, (.10, .11, .13), .55, .35)
    cx, cz = cel
    n = max(1, int(round(math.sqrt(len(chaves) * w / h * cz / cx))))
    n = min(max(n, 1), len(chaves))
    lin = math.ceil(len(chaves) / n)
    for i, k in enumerate(chaves):
        x, z = -(i % n - (n - 1) / 2) * cx, -(i // n) * cz
        P = np.concatenate([d[0] for d in K.constroi(k).final().values()])
        lo, hi = P.min(0), P.max(0)
        c = (lo + hi) / 2
        o = poe(k, x, 0, z)
        o.rotation_euler = (math.radians(-9), 0, math.radians(-24))
        o.location = (x - c[0] * .9, -c[1], z - c[2])
    larg, alt = n * cx, lin * cz
    esc = max(larg, alt * w / h)
    zc = -(lin - 1) * cz / 2
    camera((0, 120, zc), (0, 0, zc), 50, esc)
    luz("AREA", (-larg * .45, 26, zc + alt * .7 + 8), 9000 * (esc / 40) ** 2, (1, .86, .68), (0, 0, zc), tam=esc * .25)
    luz("AREA", (larg * .6, 20, zc - alt * .1), 2600 * (esc / 40) ** 2, (.62, .76, 1), (0, 0, zc), tam=esc * .4)
    luz("AREA", (0, -18, zc + alt * .8 + 10), 5000 * (esc / 40) ** 2, (.9, .95, 1), (0, 0, zc), tam=esc * .3)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    op = lambda n, d: a[a.index(n) + 1] if n in a else d
    pos = [x for i, x in enumerate(a) if not x.startswith("--") and (i == 0 or not a[i - 1].startswith("--"))]
    w, h = map(int, op("--tam", "1600x900").split("x"))
    am = int(op("--am", 48))
    if pos[1] == "folha":
        folha(pos[2:], w, h, am, tuple(map(float, op("--cel", "12x13").split("x"))))
    else:
        import kit_cenas
        kit_cenas.CENAS[pos[2]](w, h, am)
    S = bpy.context.scene
    if pos[0].endswith(".npz"):  # foto para limpar e revelar depois: revela.py
        import revela
        revela.passes(S, os.path.abspath(pos[0]))
    else:
        S.render.filepath = os.path.abspath(pos[0])
        bpy.ops.render.render(write_still=True)
