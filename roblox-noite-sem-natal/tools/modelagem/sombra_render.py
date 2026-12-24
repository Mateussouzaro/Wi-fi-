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
import noite_comum; noite_comum.AIM_Z = 6.5
stage_noite(moon=(30, -30, 4.0), rim=(520.0, 0.0))
cam, tgt = camera(50, (0, 0, 6.0))
sc.render.film_transparent = False
corpo = bpy.data.objects["Sombra"]; rig = bpy.data.objects["SombraRig"]
olh = bpy.data.materials["Olhos"].node_tree.nodes.get("Principled BSDF")
if olh: olh.inputs["Emission Strength"].default_value = 9.0
for o in sc.objects:
    if o.name.startswith("Mascara_"): o.hide_render = True
from mathutils import Quaternion
for pb in rig.pose.bones: pb.rotation_mode = "QUATERNION"


def rot(name, axis, ang):
    pb = rig.pose.bones[name]; M = pb.bone.matrix_local.to_3x3()
    pb.rotation_quaternion = pb.rotation_quaternion @ Quaternion(M.inverted() @ Vector(axis), ang)


def pose_idle():
    """Idle stance used by every still (bind pose stays straight): hunched, shoulders forward, head jutting, arms
    hanging long with the claws near the knees, knees slightly bent, hat tip and coat tails settled."""
    for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0)
    X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
    rot("LowerTorso", X, -0.06); rot("UpperTorso", X, -0.30); rot("Head", X, 0.16)
    for s, nm in ((1, "Right"), (-1, "Left")):
        rot(nm + "UpperArm", X, 0.30); rot(nm + "UpperArm", Y, s * 0.30); rot(nm + "LowerArm", X, 0.22)
        rot(nm + "Hand", X, 0.1)
        for i in range(1, 5):
            for j in range(1, 4): rot(f"{nm}Finger{i}_{j}", (-s, 0, 0), 0.12)
        rot(nm + "UpperLeg", X, 0.10); rot(nm + "LowerLeg", X, -0.2); rot(nm + "Foot", X, 0.1)
    rot("HatTip1", X, 0.05); rot("HatTip2", X, 0.1)
    bpy.context.view_layer.update()


pose_idle()
RES = (540, 720) if RAPIDO else (1080, 1440)
SMP = 24 if RAPIDO else 128
D = 22.0
views = {"frente": (0, 1), "lado": (90, 1), "costas": (180, 1), "34": (35, 1)}
if "heroi" in VIS:
    cam.location = (7.6, 11.6, 2.6); tgt.location = (0.1, 0.5, 6.4); cam.data.lens = 40
    render(f"{PRE}-heroi.png", RES, SMP)
for v in VIS:
    if v in views:
        az = math.radians(views[v][0])
        cam.location = (math.sin(az) * D, math.cos(az) * D, 6.2); tgt.location = (0, 0.3, 5.75); cam.data.lens = 50
        render(f"{PRE}-{v}.png", RES, SMP)
if "mascaras" in VIS:
    import sombra_geo as SG
    M = SG.mask_frame(); c = M @ Vector((0, 0, 0.0))
    body_mask_slot = SG.MI["Mascara"]
    import bmesh
    sem = corpo.copy(); sem.data = corpo.data.copy(); sc.collection.objects.link(sem)
    bm = bmesh.new(); bm.from_mesh(sem.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == body_mask_slot], context="FACES"); bm.to_mesh(sem.data); bm.free()
    corpo.hide_render = True
    rig.data.pose_position = "REST"   # the masks sit at the rest head
    outs = []
    for var in ("costurada", "rasgando", "mandibula", "quebrada"):
        for o in sc.objects:
            if o.name.startswith("Mascara_"): o.hide_render = (o.name != "Mascara_" + var)
        cam.location = c + Vector((0.8, 3.4, -0.1)); tgt.location = c + Vector((0, 0, -0.12)); cam.data.lens = 60
        p = f"{PRE}-mascara-{var}.png"; render(p, (720, 720) if not RAPIDO else (400, 400), SMP); outs.append(p)
    for o in sc.objects:
        if o.name.startswith("Mascara_"): o.hide_render = True
    bpy.data.objects.remove(sem); corpo.hide_render = False; rig.data.pose_position = "POSE"
    from PIL import Image
    ims = [Image.open(p) for p in outs]; W = sum(i.width for i in ims)
    sheet = Image.new("RGB", (W, ims[0].height)); x = 0
    for i in ims: sheet.paste(i, (x, 0)); x += i.width
    sheet.save(f"{PRE}-mascaras.png")
    for p in outs: os.remove(p)
if "garras" in VIS:
    import sombra_geo as SG
    hb = rig.pose.bones["LeftHand"]; k = rig.matrix_world @ hb.tail
    k = rig.matrix_world @ rig.pose.bones["LeftHand"].tail
    cam.location = k + Vector((-2.2, 2.6, 0.3)); tgt.location = k + Vector((0.0, 0.2, -0.6)); cam.data.lens = 55
    render(f"{PRE}-garras.png", (900, 900) if not RAPIDO else (450, 450), SMP)
if "andar" in VIS:
    # 3 s hunched, menacing walk in place (2 strides of 1.5 s); same bone axes the game uses (local rotations)
    from mathutils import Quaternion, Matrix
    FR, PER = 72, 36
    for o in sc.objects:
        if o.name.startswith("Mascara_"): o.hide_render = True
    rig.data.pose_position = "POSE"
    for pb in rig.pose.bones: pb.rotation_mode = "QUATERNION"

    def rot(name, axis, ang):
        pb = rig.pose.bones[name]; M = pb.bone.matrix_local.to_3x3()
        pb.rotation_quaternion = pb.rotation_quaternion @ Quaternion(M.inverted() @ Vector(axis), ang)

    X = (1, 0, 0); Y = (0, 1, 0); Z = (0, 0, 1)
    frames = os.path.join(os.path.dirname(PRE), "_andar"); os.makedirs(frames, exist_ok=True)
    az = math.radians(40)
    cam.location = (math.sin(az) * 21, math.cos(az) * 21, 6.4); tgt.location = (0, 0.3, 5.6); cam.data.lens = 50
    z0 = rig.location.z
    for f in range(FR):
        ph = 2 * math.pi * f / PER
        for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0)
        rig.location.z = z0 - 0.10 * abs(math.cos(ph)) + 0.04
        rig.rotation_euler = (0, 0, 0.06 * math.sin(ph))
        rot("LowerTorso", Y, 0.05 * math.sin(ph))
        rot("UpperTorso", X, -0.32 + 0.05 * math.sin(2 * ph)); rot("UpperTorso", Z, -0.10 * math.sin(ph))
        rot("Head", X, 0.12 - 0.06 * math.sin(2 * ph - 0.6)); rot("Head", Z, 0.08 * math.sin(ph + 0.5))
        for s, nm, off in ((1, "Right", 0.0), (-1, "Left", math.pi)):
            p = ph + off
            th = 0.48 * math.sin(p)
            knee = -(0.12 + 0.85 * max(0.0, math.cos(p)) ** 1.6)
            rot(nm + "UpperLeg", X, th)
            rot(nm + "LowerLeg", X, knee)
            rot(nm + "Foot", X, -(th + knee) * 0.75 + 0.1 * math.sin(p))
            rot(nm + "UpperArm", X, -0.38 * math.sin(p) + 0.15); rot(nm + "UpperArm", Y, s * 0.10)
            rot(nm + "LowerArm", X, 0.35 + 0.2 * math.sin(p - 0.5))
            rot(nm + "Hand", X, 0.15 * math.sin(p - 1.0))
            for i in range(1, 5):
                for j in range(1, 4):
                    rot(f"{nm}Finger{i}_{j}", (-s, 0, 0), 0.08 + 0.06 * math.sin(p - 0.4 * j))
            rot(f"CoatFront{'R' if s > 0 else 'L'}1", X, 0.55 * 0.48 * math.sin(p - 0.5))
            rot(f"CoatFront{'R' if s > 0 else 'L'}2", X, 0.25 * math.sin(p - 1.1))
            rot(f"CoatBack{'R' if s > 0 else 'L'}1", X, 0.30 * 0.48 * math.sin(p - 0.7) + 0.05)
            rot(f"CoatBack{'R' if s > 0 else 'L'}2", X, 0.18 * math.sin(p - 1.3))
        rot("HatTip1", X, 0.14 * math.sin(2 * ph - 1.0)); rot("HatTip2", X, 0.24 * math.sin(2 * ph - 1.8))
        bpy.context.view_layer.update()
        render(os.path.join(frames, f"f{f:03d}.png"), (480, 640), 10 if RAPIDO else 20)
