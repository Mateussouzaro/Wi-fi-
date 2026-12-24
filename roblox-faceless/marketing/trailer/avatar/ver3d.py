# ver3d.py -- <saida> <amostras> <vistas...>  vista = quem:giro:altura_alvo:dist:fov[:expr]
import sys, math; H = os.environ.get("ESTUDIO", "/tmp/estudio"); sys.path[:0] = [H + "/trailer"]; sys.path.append(H + "/bl/py311")
import bpy, numpy as np, time; from mathutils import Matrix, Vector; import avatares as A
a = sys.argv[sys.argv.index("--") + 1:]; S = bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
S.render.engine = "CYCLES"; S.cycles.samples = int(a[1]); S.cycles.use_denoising = True; S.render.threads_mode = "FIXED"; S.render.threads = 2; S.render.resolution_x, S.render.resolution_y = 480, 640; S.view_settings.view_transform = "Standard"; S.cycles.max_bounces = 3
w = bpy.data.worlds.new("w"); S.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.22, .24, .28, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.6
def lz(p, f, t, c=(1, 1, 1)): l = bpy.data.lights.new("l", "AREA"); l.energy = f; l.size = t; l.color = c; o = bpy.data.objects.new("l", l); S.collection.objects.link(o); o.location = p; o.rotation_euler = (Vector((0, 0, 4.4)) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
lz((-5, 8, 9), 700, 3); lz((6, 6, 5), 220, 3); lz((2, -7, 8), 420, 2, (.8, .9, 1)); c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); S.collection.objects.link(c); S.camera = c; L = []
for v in a[2:]:
    q, g, z, d, fv, *e = v.split(":"); g, z, d, fv = map(float, (g, z, d, fv)); t = time.time(); r = bpy.data.objects.new("r", None); S.collection.objects.link(r); A.avatar(q, 0, r, expr=e[0] if e else "")
    c.data.angle = math.radians(fv); p = Vector((-math.sin(math.radians(g)) * d, math.cos(math.radians(g)) * d, z + .12 * d * .3)); c.location = p; c.rotation_euler = (Vector((0, 0, z)) - p).to_track_quat("-Z", "Y").to_euler(); S.render.filepath = "/tmp/v.png"; bpy.ops.render.render(write_still=True); print("VISTA", v, "%.1f s" % (time.time() - t), sum(len(o.data.polygons) for o in r.children), flush=True)
    i = bpy.data.images.load("/tmp/v.png"); x = np.array(i.pixels[:]).reshape(640, 480, 4)[::-1, :, :3]; L.append(x); bpy.data.images.remove(i)
    for o in list(r.children): bpy.data.objects.remove(o)
from PIL import Image; Image.fromarray((np.concatenate(L, 1) * 255).astype(np.uint8)).save(a[0])
