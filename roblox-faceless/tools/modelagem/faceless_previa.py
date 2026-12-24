"""faceless_previa.py — clay contact sheet of sculpt meshes (.npz: v, f, optional per-vertex 'cor').
Usage: blender -b --factory-startup --python faceless_previa.py -- <out.png> <mesh.npz>[,more] --vistas=frente,lado,... [--res=420x760] [--amostras=16]
A view is a preset or x,y,z,tx,ty,tz,lens separated by ':' (camera : target : focal). Story: FACELESS-MONSTRO"""
import sys, os, math
import bpy, numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
OUT, MESH = argv[0], argv[1].split(",")
opt = dict(a[2:].split("=", 1) for a in argv[2:] if a.startswith("--") and "=" in a)
W, H = map(int, opt.get("res", "420x760").split("x")); N = int(opt.get("amostras", "14"))
PRE = {"frente": (0, 24, 5.3, 0, 0, 5.0, 75), "lado": (24, 0, 5.3, 0, 0, 5.0, 75), "costas": (0, -24, 5.3, 0, 0, 5.0, 75), "34": (14, 19, 6.2, 0, 0, 5.0, 75),
       "34c": (-14, -19, 7.0, 0, 0, 5.0, 75), "busto": (3.4, 7.2, 8.9, 0, 0, 8.4, 70), "bustol": (8, .2, 8.7, 0, 0, 8.4, 70), "bustoc": (-3.2, -7.2, 8.6, 0, -.1, 7.9, 60),
       "rosto": (0, 6.2, 9.2, 0, 0, 9.2, 100), "rosto34": (3.6, 5.0, 9.3, 0, .1, 9.15, 100), "barriga": (2.6, 7.4, 6.3, 0, 0, 6.2, 70),
       "mao": (5.2, 3.4, 3.4, 2.62, .33, 2.72, 85), "maop": (.4, -2.3, 2.7, 2.60, .33, 2.75, 85), "maof": (3.2, 4.2, 2.9, 2.62, .33, 2.72, 85), "braco": (6.4, 5.4, 5.4, 1.7, -.1, 5.3, 60), "bracoc": (4.5, -6.6, 5.4, 1.7, -.1, 5.3, 60),
       "pe": (3.0, 3.6, 1.5, .52, .32, .35, 75), "pel": (-2.5, 2.6, 1.0, .48, .3, .35, 75), "perna": (2.5, 7, 2.6, .43, 0, 1.9, 70), "costasp": (0.8, -7.5, 7.3, 0, -.3, 7.0, 60)}
sc = bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.use_denoising = False; sc.cycles.samples = N; sc.cycles.max_bounces = 3
sc.render.threads_mode = "FIXED"; sc.render.threads = 2
m = bpy.data.materials.new("Barro"); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
b.inputs["Base Color"].default_value = (.36, .36, .37, 1); b.inputs["Roughness"].default_value = .42
for p in MESH:
    z = np.load(p); v, f = z["v"], z["f"]; me = bpy.data.meshes.new("m")
    me.vertices.add(len(v)); me.vertices.foreach_set("co", v.astype(np.float32).ravel())
    me.loops.add(len(f) * 3); me.loops.foreach_set("vertex_index", f.astype(np.int32).ravel())
    me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, len(f) * 3, 3, dtype=np.int32)); me.update()
    me.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    o = bpy.data.objects.new("m", me); sc.collection.objects.link(o)
    if "cor" in z and "--cor" in argv:
        ca = me.color_attributes.new("cor", "FLOAT_COLOR", "POINT"); c = np.ones((len(v), 4), np.float32); c[:, :3] = z["cor"]; ca.data.foreach_set("color", c.ravel())
        mm = m.copy(); a = mm.node_tree.nodes.new("ShaderNodeAttribute"); a.attribute_name = "cor"; mm.node_tree.links.new(a.outputs[0], mm.node_tree.nodes["Principled BSDF"].inputs[0]); me.materials.append(mm)
        if "rug" in z:
            ra = me.attributes.new("rug", "FLOAT", "POINT"); ra.data.foreach_set("value", z["rug"].astype(np.float32)); b = mm.node_tree.nodes.new("ShaderNodeAttribute"); b.attribute_name = "rug"; mm.node_tree.links.new(b.outputs["Fac"], mm.node_tree.nodes["Principled BSDF"].inputs["Roughness"])
    else: me.materials.append(m)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.045, .05, .06, 1)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 500
tgt = bpy.data.objects.new("t", None); sc.collection.objects.link(tgt)
c = cam.constraints.new("TRACK_TO"); c.target = tgt; c.track_axis = "TRACK_NEGATIVE_Z"; c.up_axis = "UP_Y"
L = []
for nm, az, el, en, ang, col in (("k", 48, 42, 3.6, 4, (1, .95, .88)), ("f", -65, 12, .7, 20, (.6, .75, 1)), ("r", 165, 35, 2.6, 6, (.75, .85, 1)), ("r2", -140, 20, 1.6, 6, (1, .85, .7))):
    s = bpy.data.objects.new(nm, bpy.data.lights.new(nm, "SUN")); sc.collection.objects.link(s); s.data.energy, s.data.angle, s.data.color = en, math.radians(ang), col; L.append((s, az, el))
sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"
sc.render.resolution_x, sc.render.resolution_y = W, H; ims = []
for i, vw in enumerate(opt.get("vistas", "frente,lado,costas,34").split(",")):
    q = PRE[vw] if vw in PRE else tuple(float(x) for x in vw.split(":"))
    cam.location = q[:3]; tgt.location = q[3:6]; cam.data.lens = q[6]; d = Vector(q[:3]) - Vector(q[3:6]); az0 = math.degrees(math.atan2(d.x, d.y))
    for s, az, el in L:     # lights follow the camera azimuth: every view is lit the same way
        a, e = math.radians(az0 + az), math.radians(el); s.rotation_euler = (-Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = f"{OUT}.{i}.png"; bpy.ops.render.render(write_still=True); ims.append(f"{OUT}.{i}.png")
from PIL import Image
I = [Image.open(p).convert("RGB") for p in ims]; S = Image.new("RGB", (sum(i.width for i in I), I[0].height)); x = 0
for i in I: S.paste(i, (x, 0)); x += i.width
S.save(OUT); [os.remove(p) for p in ims]; print("PREVIA", OUT)
