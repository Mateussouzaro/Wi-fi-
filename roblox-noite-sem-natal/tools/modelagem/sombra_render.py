"""sombra_render.py — Cycles previews of O Sombra on a dark night stage (cold moon + red rim).
Usage: blender -b --factory-startup <blend> --python sombra_render.py -- <out_prefix> [--rapido] [--vistas=frente,lado,...]
Views: frente lado costas 34 mascaras garras andar(72 frames). Story: NOITE-SOMBRA"""
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
from noite_comum import stage_noite, camera, render

argv = sys.argv[sys.argv.index("--") + 1:]
PRE = argv[0]; RAPIDO = "--rapido" in argv
VIS = next((a.split("=")[1].split(",") for a in argv if a.startswith("--vistas=")), ["frente", "lado", "costas", "34", "mascaras", "garras"])
sc = bpy.context.scene
for o in list(sc.objects):
    if o.type in ("LIGHT", "CAMERA"): bpy.data.objects.remove(o)
stage_noite()
cam, tgt = camera(50, (0, 0, 4.3))
sc.render.film_transparent = False
corpo = bpy.data.objects["Sombra"]; rig = bpy.data.objects["SombraRig"]
olh = bpy.data.materials["Olhos"].node_tree.nodes.get("Principled BSDF")
if olh: olh.inputs["Emission Strength"].default_value = 9.0
for o in sc.objects:
    if o.name.startswith("Mascara_"): o.hide_render = True
RES = (540, 720) if RAPIDO else (1080, 1440)
SMP = 24 if RAPIDO else 128
D = 15.5
views = {"frente": (0, 1), "lado": (90, 1), "costas": (180, 1), "34": (35, 1)}
for v in VIS:
    if v in views:
        az = math.radians(views[v][0])
        cam.location = (math.sin(az) * D, math.cos(az) * D, 4.6); tgt.location = (0, 0.3, 4.25); cam.data.lens = 50
        render(f"{PRE}-{v}.png", RES, SMP)
if "mascaras" in VIS:
    import sombra_geo as SG
    M = SG.mask_frame(); c = M @ Vector((0, 0, 0.0))
    body_mask_slot = SG.MI["Mascara"]
    outs = []
    for var in ("costurada", "rasgando", "mandibula"):
        for o in sc.objects:
            if o.name.startswith("Mascara_"): o.hide_render = (o.name != "Mascara_" + var)
        # hide the body's own mask (slot) by swapping its material for a holdout while a variant is shown
        hold = bpy.data.materials.get("_holdout") or bpy.data.materials.new("_holdout")
        hold.use_nodes = True; nt = hold.node_tree; nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial"); tr = nt.nodes.new("ShaderNodeBsdfTransparent"); nt.links.new(tr.outputs[0], out.inputs[0])
        keep = corpo.data.materials[body_mask_slot]; corpo.data.materials[body_mask_slot] = hold
        cam.location = c + Vector((0.9, 3.6, 0.35)); tgt.location = c + Vector((0, 0, -0.05)); cam.data.lens = 55
        p = f"{PRE}-mascara-{var}.png"; render(p, (720, 720) if not RAPIDO else (400, 400), SMP); outs.append(p)
        corpo.data.materials[body_mask_slot] = keep
    for o in sc.objects:
        if o.name.startswith("Mascara_"): o.hide_render = True
    from PIL import Image
    ims = [Image.open(p) for p in outs]; W = sum(i.width for i in ims)
    sheet = Image.new("RGB", (W, ims[0].height)); x = 0
    for i in ims: sheet.paste(i, (x, 0)); x += i.width
    sheet.save(f"{PRE}-mascaras.png")
    for p in outs: os.remove(p)
if "garras" in VIS:
    import sombra_geo as SG
    k = SG.side(SG.J["knuck"], -1)
    cam.location = k + Vector((-1.6, 2.2, 0.5)); tgt.location = k + Vector((0.0, 0.1, -0.35)); cam.data.lens = 50
    render(f"{PRE}-garras.png", (900, 900) if not RAPIDO else (450, 450), SMP)
