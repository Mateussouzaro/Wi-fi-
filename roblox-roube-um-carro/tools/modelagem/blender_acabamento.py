"""blender_acabamento.py — headless finishing pass for the Forma car pilot.

Usage: blender -b --python blender_acabamento.py -- <forma.glb> <out.glb> <evidence_prefix>
Input: Forma GLB (Z-up in Blender, front = +X, 1 unit = 1 stud).
Output: GLB with Roblox axes (Y up, -Z forward), origin at ground centre, objects:
  Body (empty) -> Body_<material> meshes (one colour/material per MeshPart, as Roblox expects)
  Wheel_FL/FR/RL/RR (empty at hub) -> Wheel_XX_Tyre, Wheel_XX_Rim (origin at hub, spin axis = X)
Plus 4 preview renders <evidence_prefix>{1..4}.png at 1280x720.
"""
import sys, math, bpy, bmesh
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT_GLB, EVID = argv[0], argv[1], argv[2]

# Glossy stylized palette (sRGB 0-255). Style: design/referencias/categorias.png panel 5; paint = Épico purple
# (brief.md §2). Provisional — art-director owns final values. Roblox mapping: paint/trim SmoothPlastic,
# vidro -> Glass, farol/lanterna -> Neon.
PAL = {
    "carroceria": dict(c=(170, 80, 255), r=0.1, coat=1.0),      # Épico purple, glossy paint
    "acento":     dict(c=(14, 14, 18), r=0.3),                   # carbon black trim: skirts, splitter, mirrors, diffuser
    "interior":   dict(c=(50, 45, 60), r=0.8),
    "vidro":      dict(c=(20, 26, 36), r=0.03, a=0.8),           # dark tinted glass
    "farol":      dict(c=(235, 248, 255), r=0.3, e=8.0),         # LED headlights (Neon)
    "lanterna":   dict(c=(255, 60, 70), r=0.3, e=6.0),           # alert red LED (Neon)
    "pneu":       dict(c=(24, 24, 27), r=0.85),
    "pinca":      dict(c=(230, 30, 30), r=0.3),                  # red brake calipers (static, part of Body)
    "aro":        dict(c=(38, 38, 44), r=0.2, m=0.85),           # dark gunmetal multi-spoke rims
}

def lin(c):
    f = lambda v: (v / 255) / 12.92 if v / 255 <= 0.04045 else (((v / 255) + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]), 1.0)

def make_mat(name):
    p = PAL[name]
    m = bpy.data.materials.new("M_" + name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(p["c"])
    b.inputs["Roughness"].default_value = p["r"]
    b.inputs["Metallic"].default_value = p.get("m", 0.0)
    if "e" in p:
        b.inputs["Emission Color"].default_value = lin(p["c"])
        b.inputs["Emission Strength"].default_value = p["e"]
    if "coat" in p:
        b.inputs["Coat Weight"].default_value = p["coat"]
    if "a" in p:
        b.inputs["Alpha"].default_value = p["a"]
        m.blend_method = "BLEND"
    return m

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
for o in meshes:  # Forma instances share mesh data (FR/RL/RR reuse FL) -> make single-user first
    o.data = o.data.copy()
for o in meshes:  # bake transforms into vertices, then rotate front +X -> +Y (glTF -Z after Y-up export)
    o.data.transform(Matrix.Rotation(math.radians(90), 4, "Z") @ o.matrix_world)
    o.matrix_world = Matrix.Identity(4)

# Ground-centre origin: centre X/Y on the bbox, min Z = 0.
pts = [v.co for o in meshes for v in o.data.vertices]
mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
off = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
for o in meshes:
    o.data.transform(Matrix.Translation(-off))

mats = {}
def mat_for(o):
    key = o.data.materials[0].name.split(".")[0]
    if key not in mats:
        mats[key] = make_mat(key)
    return key, mats[key]

def smooth(o, angle=40):
    for pl in o.data.polygons:
        pl.use_smooth = True
    o.data.use_auto_smooth = True          # Blender 4.0 API (removed in 4.1)
    o.data.auto_smooth_angle = math.radians(angle)

def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = name
    return o

def empty(name, loc):
    e = bpy.data.objects.new(name, None)
    e.location = loc
    bpy.context.scene.collection.objects.link(e)
    return e

wheel_parts = {t: [o for o in meshes if o.name.startswith(f"wheel_{t}_")] for t in ("FL", "FR", "RL", "RR")}
for t in wheel_parts:
    for o in wheel_parts[t]:
        mat_for(o)
        o["kind"] = "Tyre" if o.data.materials[0].name.startswith("pneu") else "Rim"
# --- Body: join non-wheel parts per material ---
body_root = empty("Body", (0, 0, 0))
groups = {}
for o in [o for o in meshes if not o.name.startswith("wheel_")]:
    groups.setdefault(mat_for(o)[0], []).append(o)
for key, objs in groups.items():
    ob = join(objs, "Body_" + key.capitalize())
    ob.data.materials.clear(); ob.data.materials.append(mats[key])
    if key == "carroceria":  # soften panel edges a bit more than Forma's bevel
        bv = ob.modifiers.new("Bevel", "BEVEL")
        bv.width, bv.segments, bv.limit_method, bv.angle_limit = 0.06, 2, "ANGLE", math.radians(35)
        bv.harden_normals = True
    smooth(ob)
    ob.parent = body_root

# --- Wheels: empty at hub, meshes with origin at hub ---
for tag in ("FL", "FR", "RL", "RR"):
    parts = wheel_parts[tag]
    vs = [v.co for o in parts for v in o.data.vertices]
    hub = Vector(((min(v.x for v in vs) + max(v.x for v in vs)) / 2,
                  (min(v.y for v in vs) + max(v.y for v in vs)) / 2,
                  (min(v.z for v in vs) + max(v.z for v in vs)) / 2))
    root = empty(f"Wheel_{tag}", hub)
    for o in parts:
        m = mats["pneu" if o["kind"] == "Tyre" else "aro"]
        o.name = o.data.name = f"Wheel_{tag}_" + o["kind"]
        o.data.transform(Matrix.Translation(-hub))
        o.data.materials.clear(); o.data.materials.append(m)
        smooth(o, 35)
        o.parent = root          # parent at hub, child local origin = hub

# --- Triangle report (evaluated, after modifiers) ---
dg = bpy.context.evaluated_depsgraph_get()
def tris(o):
    me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); n = len(me.loop_triangles)
    o.evaluated_get(dg).to_mesh_clear(); return n
body_t = sum(tris(o) for o in body_root.children)
print("TRIS Body", body_t, {o.name: tris(o) for o in body_root.children})
for tag in ("FL", "FR", "RL", "RR"):
    r = bpy.data.objects[f"Wheel_{tag}"]
    print("TRIS", r.name, sum(tris(o) for o in r.children))
dims = mx - mn
print("DIMS studs (X width, Y length, Z height):", tuple(round(v, 2) for v in dims))

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_format="GLB", export_yup=True, export_apply=True,
                          use_selection=False, export_cameras=False, export_lights=False)
print("EXPORTED", OUT_GLB)

# --- Preview renders (not exported): sky, asphalt ground, sun, 4 cameras ---
sc = bpy.context.scene
w = bpy.data.worlds.new("Sky"); sc.world = w; w.use_nodes = True
sky = w.node_tree.nodes.new("ShaderNodeTexSky"); sky.sky_type = "NISHITA"; sky.sun_elevation = math.radians(20)
sky.sun_rotation = math.radians(150)
w.node_tree.links.new(sky.outputs[0], w.node_tree.nodes["Background"].inputs[0])
w.node_tree.nodes["Background"].inputs[1].default_value = 0.07
bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
g = bpy.context.object; gm = bpy.data.materials.new("Asfalto"); gm.use_nodes = True
gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = lin((70, 72, 85))
gm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.35; g.data.materials.append(gm)  # damp asphalt
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
sun.data.energy = 1.4; sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
tgt = empty("CamTarget", (0, 0, 1.6))
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 45
tc = cam.constraints.new("TRACK_TO"); tc.target = tgt; tc.track_axis = "TRACK_NEGATIVE_Z"; tc.up_axis = "UP_Y"
sc.render.resolution_x, sc.render.resolution_y = 1280, 720
sc.view_settings.view_transform = "Standard"
# Eevee/Workbench need an OpenGL/EGL context, which a headless server lacks (Blender aborts) -> Cycles CPU.
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 64
sc.cycles.use_denoising = False  # Ubuntu build ships without OIDN
sc.cycles.samples = 64; sc.cycles.max_bounces = 6
# front 3/4, rear 3/4, side, high front, 5 = low front 3/4 matching the reference sheet's panel-5 framing
VIEWS = [(13, 17, 7), (-14, -16, 8), (24, 0, 3.0), (6, 22, 16), (-14, 18, 3.6)]
for i, loc in enumerate(VIEWS, 1):
    cam.location = loc
    sc.render.filepath = f"{EVID}{i}.png"
    bpy.ops.render.render(write_still=True)
    print("RENDERED", sc.render.filepath)
