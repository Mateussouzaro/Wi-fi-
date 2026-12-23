"""faceless_furos.py — see-through test. Roblox hides the back of every face and Cycles draws it, so photos cannot show an inverted piece or
cloth without an inner side. Each view is rendered twice in flat colours (both sides / backs hidden) and the pixels that change are counted.
Usage: blender -b --factory-startup -P faceless_furos.py -- folder out.png [--poses=parado,correr_a] [--az=0,60,120,180,240,300] [--alt=-4] [--max=0.6]
Picture: magenta = the background shows through the monster, yellow = another piece shows. Exit code 4 above --max percent.   Story: FACELESS-MONSTRO"""
import sys, os, math
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
a = sys.argv[sys.argv.index("--") + 1:]; B, SAIDA = a[:2]; opt = dict(x[2:].split("=", 1) for x in a[2:]); sys.argv = ["x", "--", B, "nada"]
import numpy as np, bpy
from mathutils import Vector
import faceless_fotos as Fo

W, H = 230, 360; COR = {"Cabeca": (0, 1, 0), "Flor": (0, 1, 1), "Maos": (0, 1, 0), "Corpo": (0, 1, 0), "Casaco": (1, 0, 0), "Calca": (0, 0, 1)}


def chapado(m, oculta):
    """Flat colour; with `oculta` the back of the faces lets the ray through, as in the game. The loose threads are left out."""
    nt = m.node_tree; nt.nodes.clear(); N, L = nt.nodes.new, nt.links.new; sai, tr = N("ShaderNodeOutputMaterial"), N("ShaderNodeBsdfTransparent"); cor = COR.get(m.name.split(".")[0][9:])
    if cor is None: L(tr.outputs[0], sai.inputs[0]); return
    e, g, mx = N("ShaderNodeEmission"), N("ShaderNodeNewGeometry"), N("ShaderNodeMixShader"); e.inputs[0].default_value = (*cor, 1); mx.inputs[0].default_value = 0
    if oculta: L(g.outputs["Backfacing"], mx.inputs[0])
    L(e.outputs[0], mx.inputs[1]); L(tr.outputs[0], mx.inputs[2]); L(mx.outputs[0], sai.inputs[0])


def vista(pose, az, alt, oculta):
    Fo.novo(pose); Fo.cena(W, H, 0); s = bpy.context.scene; s.view_settings.view_transform = "Raw"; s.view_settings.look = "None"; s.cycles.use_adaptive_sampling = False; s.cycles.samples = 1; s.cycles.filter_width = .01; s.cycles.transparent_max_bounces = 40; s.world.node_tree.nodes["Background"].inputs[1].default_value = 0
    for m in bpy.data.materials:
        if m.name.startswith("Faceless_") and m.node_tree: chapado(m, oculta)
    c = Vector((0, 0, 5)); t = math.radians(az); Fo.camera(c + Vector((21.5 * math.sin(t), 21.5 * math.cos(t), alt)), c, 62); arq = SAIDA + "_t.exr"; s.render.filepath = arq; s.render.image_settings.file_format = "OPEN_EXR"; bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(arq); x = np.empty(W * H * 4, np.float32); im.pixels.foreach_get(x); os.remove(arq); return x.reshape(H, W, 4)[:, :, :3] > .5


linhas, corpo, furo = [], 0, 0
for pose in opt.get("poses", "parado,andar_a,correr_a,rastejar,atacar_a,atacar_b,espiar,rosto_aberto").split(","):
    fila = []
    for az in opt.get("az", "0,60,120,180,240,300").split(","):
        A, C = (vista(pose, float(az), float(opt.get("alt", -4)), k) for k in (0, 1)); d = (A != C).any(2); x = np.ones((H, W, 4), np.float32); x[:, :, :3] = np.where(A.any(2)[..., None], A * .35 + .1, .03); x[d] = (1, 1, 0, 1); x[d & ~C.any(2)] = (1, 0, 1, 1); fila.append(x); corpo += int(A.any(2).sum()); furo += int(d.sum())
        if d.sum() > .006 * A.any(2).sum(): print("FUROS %s az %s: %.2f%%" % (pose, az, 100 * d.sum() / A.any(2).sum()))
    linhas.append(np.concatenate(fila, 1))
x = np.concatenate(linhas[::-1], 0); im = bpy.data.images.new("f", x.shape[1], x.shape[0]); im.colorspace_settings.name = "Non-Color"; im.pixels.foreach_set(x.ravel()); im.filepath_raw = SAIDA; im.file_format = "PNG"; im.save(); p = 100 * furo / corpo
print("FUROS total %.2f%% of the pixels of the monster" % p); sys.stdout.flush(); os._exit(4 if p > float(opt.get("max", .6)) else 0)
