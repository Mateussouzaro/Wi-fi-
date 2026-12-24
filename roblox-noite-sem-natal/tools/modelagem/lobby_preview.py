"""NOITE-LOBBY: preview do lobby (garagem de ônibus) no Blender 4.0 a partir das partes REAIS que o Modules/Lobby monta
(tests/dump_lobby.lua no mock -> JSON). Não é o render do Roblox: luz/névoa aproximadas, só para ver composição e escala.
blender -b --factory-startup --python tools/modelagem/lobby_preview.py -- lobby.json saida_prefixo
Story: NOITE-LOBBY
"""
import bpy, bmesh, json, math, sys
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
arq, prefixo = args[:2]
CAPA = args[2] if len(args) > 2 else None  # marketing/capa/miniatura_1.png: a mesma imagem do outdoor (Ids.imagens.capa)
partes = json.load(open(arq))
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
mats = {}


def material(cor, mat, transp):
    chave = (tuple(round(c, 2) for c in cor), mat, round(transp, 2))
    if chave in mats:
        return mats[chave]
    m = bpy.data.materials.new(f"{mat}_{len(mats)}")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in cor], 1)
    b.inputs["Roughness"].default_value = {"Metal": 0.45, "CorrodedMetal": 0.8, "Glass": 0.1, "Snow": 0.9, "Neon": 0.5}.get(mat, 0.7)
    b.inputs["Metallic"].default_value = 0.6 if mat in ("Metal", "DiamondPlate") else 0.0
    if mat == "Neon":
        b.inputs["Emission Color"].default_value = (*[c ** 2.2 for c in cor], 1)
        b.inputs["Emission Strength"].default_value = 8.0
    if transp > 0.01:
        b.inputs["Alpha"].default_value = 1 - transp
        m.blend_method = "BLEND"
    mats[chave] = m
    return m


def para_blender(w):
    return Vector((w[0], -w[2], w[1]))


for i, p in enumerate(partes):
    t = float(p["t"])
    if t >= 0.99:
        continue
    forma, mat = p["f"].split(".")[-1], p["m"].split(".")[-1]
    bm = bmesh.new()
    if forma == "Cylinder":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=20, radius1=0.5, radius2=0.5, depth=1.0)
        bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))  # eixo do cilindro em X (Roblox)
    elif forma == "Ball":
        bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=0.5)
    else:
        bmesh.ops.create_cube(bm, size=1.0)
    pos, R, U, L, S = (Vector(p[k]) for k in ("p", "r", "u", "l", "s"))
    for v in bm.verts:
        w = pos + R * (v.co.x * S.x) + U * (v.co.y * S.y) - L * (v.co.z * S.z)
        v.co = para_blender(w)
    me = bpy.data.meshes.new(p["n"])
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(p["n"], me)
    ob.data.materials.append(material(p["c"], mat, t))
    if CAPA and p["n"] == "Painel":
        # a face +Z do Roblox (Back, onde fica o SurfaceGui) recebe a capa projetada pelos eixos do painel
        m = bpy.data.materials.new("capa")
        m.use_nodes = True
        nt = m.node_tree
        em = nt.nodes.new("ShaderNodeEmission")
        tx = nt.nodes.new("ShaderNodeTexImage")
        tx.image = bpy.data.images.load(CAPA)
        tc = nt.nodes.new("ShaderNodeTexCoord")
        sep, comb = nt.nodes.new("ShaderNodeSeparateXYZ"), nt.nodes.new("ShaderNodeCombineXYZ")
        nt.links.new(tc.outputs["Generated"], sep.inputs[0])
        nt.links.new(sep.outputs["X"], comb.inputs["X"])
        nt.links.new(sep.outputs["Z"], comb.inputs["Y"])
        nt.links.new(comb.outputs[0], tx.inputs["Vector"])
        nt.links.new(tx.outputs["Color"], em.inputs["Color"])
        em.inputs["Strength"].default_value = 0.9
        nt.links.new(em.outputs["Emission"], nt.nodes["Material Output"].inputs["Surface"])
        ob.data.materials.append(m)
        for f in ob.data.polygons:
            if f.normal.y < -0.9:  # Roblox +Z = Blender -Y
                f.material_index = 1
    cena.collection.objects.link(ob)
    if float(p["luz"]) > 0:
        ld = bpy.data.lights.new(f"luz{i}", "POINT")
        ld.energy = float(p["luz"]) * 60
        ld.color = tuple(min(1, c * 1.1 + 0.05) for c in p["c"])
        ld.shadow_soft_size = 0.3
        lo = bpy.data.objects.new(f"luz{i}", ld)
        lo.location = para_blender(pos) + Vector((0, 0, -0.8))
        cena.collection.objects.link(lo)

mundo = bpy.data.worlds.new("noite")
mundo.use_nodes = True
mundo.node_tree.nodes["Background"].inputs["Color"].default_value = (0.012, 0.016, 0.035, 1)
mundo.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0
cena.world = mundo
lua = bpy.data.lights.new("lua", "SUN")
lua.energy, lua.color = 0.35, (0.6, 0.7, 1.0)
lo = bpy.data.objects.new("lua", lua)
lo.rotation_euler = (math.radians(55), 0, math.radians(30))
cena.collection.objects.link(lo)
cena.render.engine = "CYCLES"  # headless sem GPU/EGL: Cycles na CPU
cena.cycles.device, cena.cycles.samples, cena.cycles.use_denoising = "CPU", 96, False
cena.cycles.max_bounces = 4
cena.render.resolution_x, cena.render.resolution_y = 1280, 720
cena.view_settings.view_transform = "Filmic"
cena.view_settings.look = "Medium High Contrast"
cam = bpy.data.cameras.new("cam")
cam.lens = 24
co = bpy.data.objects.new("cam", cam)
cena.collection.objects.link(co)
cena.camera = co
for nome, olho, alvo in (("frente", (8, 7, 66), (0, 7, -18)), ("alto", (-70, 40, 75), (0, 2, -10))):
    co.location = para_blender(olho)
    d = para_blender(alvo) - co.location
    co.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cena.render.filepath = f"{prefixo}{nome}.png"
    bpy.ops.render.render(write_still=True)
    print("render ->", cena.render.filepath)
