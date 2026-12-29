"""faceless_exportar.py — GLB for Roblox (rest pose, one mesh per material, shared skeleton) + faceless_rig.json.
Usage: blender -b --factory-startup -P faceless_exportar.py -- pasta_alta            Story: FACELESS-MONSTRO"""
import sys, os, json
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import numpy as np, bpy
import faceless_jogo as J

B = sys.argv[sys.argv.index("--") + 1]; SAI = os.path.normpath(os.path.join(AQUI, "../../assets/exportado")); os.makedirs(SAI, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True); arm, obs, rig = J.montar(B); arm.name = "Faceless"
bpy.ops.object.select_all(action="SELECT"); bpy.context.view_layer.objects.active = arm; saida = os.path.join(SAI, "faceless.glb")
bpy.ops.export_scene.gltf(filepath=saida, export_format="GLB", use_selection=True, export_yup=True, export_apply=False, export_skins=True, export_animations=False, export_image_format="JPEG", export_image_quality=95, export_def_bones=False, export_tangents=False, export_influence_nb=4)
r = lambda a: np.round(np.asarray(a, float), 5).tolist()
json.dump({"unidade": "1 unidade = 1 stud; Blender: frente +Y, cima +Z, direita do monstro +X", "convencao": "matriz = rotacao de repouso do osso no mundo (colunas X, Y, Z); Y ao longo do osso; rotacao +X dobra a ponta para o lado de +Z do osso",
    "ossos": [{"nome": n, "pai": rig.pais[i] or None, "cabeca": r(rig.cab[i]), "cauda": r(rig.cau[i]), "matriz": r(rig.rep[i][:3, :3])} for i, n in enumerate(rig.nomes)]}, open(os.path.join(SAI, "faceless_rig.json"), "w"), indent=0, ensure_ascii=False)
print("GLB", saida, "%.1f MB" % (os.path.getsize(saida) / 1e6), {o.name: (len(o.data.polygons), len(o.data.vertices)) for o in obs})
