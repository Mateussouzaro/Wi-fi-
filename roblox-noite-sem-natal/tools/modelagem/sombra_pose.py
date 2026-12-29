"""sombra_pose.py — check AnimSombra poses (dumped by tests/dump_pose.lua) on the real rig in Blender.
Usage: blender -b assets/fonte/sombra.blend --python tools/modelagem/sombra_pose.py -- <poses.json> <out_prefix> [--rapido]
Roblox axis (x, y, z) -> Blender (x, -z, y); rotations accumulate per bone in list order (like Sombra.client). Renders a
side + 3/4 view per pose and prints the lowest point of the mesh (the bob that puts hands/feet on the ground).
Story: NOITE-SOMBRA-V3"""
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
from mathutils import Vector, Quaternion
import noite_comum
from noite_comum import stage_noite, camera, render
argv = sys.argv[sys.argv.index("--") + 1:]
poses = json.load(open(argv[0])); PRE = argv[1]; RAP = "--rapido" in argv
sc = bpy.context.scene
for o in list(sc.objects):
    if o.type in ("LIGHT", "CAMERA") or o.name.startswith("Mascara_"): bpy.data.objects.remove(o)
noite_comum.AIM_Z = 4.0
stage_noite(moon=(30, -30, 5.0), rim=(520.0, 0.0))
cam, tgt = camera(45, (0, 0, 3.5))
rig = bpy.data.objects["SombraRig"]; corpo = bpy.data.objects["Sombra"]
olh = bpy.data.materials["Olhos"].node_tree.nodes.get("Principled BSDF")
if olh: olh.inputs["Emission Strength"].default_value = 9.0
for pb in rig.pose.bones: pb.rotation_mode = "QUATERNION"
z0 = rig.location.z
for P in poses:
    for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0)
    for nome, ax, ang in P["rot"]:
        pb = rig.pose.bones.get(nome)
        if not pb: continue
        a = Vector((ax[0], -ax[2], ax[1]))
        M = pb.bone.matrix_local.to_3x3()
        pb.rotation_quaternion = pb.rotation_quaternion @ Quaternion(M.inverted() @ a, ang)
    rig.location.z = z0 + P["bob"] / 0.86
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get(); ev = corpo.evaluated_get(dg); me = ev.to_mesh()
    zs = [(corpo.matrix_world @ v.co).z for v in me.vertices]; ev.to_mesh_clear()
    print("POSE", P["modo"], P["fase"], "min z", round(min(zs), 3), "max z", round(max(zs), 3))
    for b in ("RightHand", "Head"):
        pb = rig.pose.bones[b]; w = rig.matrix_world @ (pb.tail if b == "RightHand" else pb.head.lerp(pb.tail, 0.45))
        print("  ", b, "roblox (sem escala)", [round(w.x, 2), round(w.z, 2), round(-w.y, 2)])
    for vis, (x, y, z) in (("lado", (16, 0, 3.4)), ("34", (10, 12, 4.2))):
        cam.location = (x, y, z); tgt.location = (0, 1.0, 3.0)
        render(f"{PRE}-{P['modo']}-{int(P['fase'] * 100)}-{vis}.png", (480, 400) if RAP else (960, 800), 16 if RAP else 64)
