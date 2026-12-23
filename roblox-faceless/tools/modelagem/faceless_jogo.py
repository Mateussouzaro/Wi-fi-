"""faceless_jogo.py — the game model in Blender: one skinned mesh per material + armature, with the exported textures.
As a script it writes assets/fonte/faceless.blend:  blender -b --factory-startup -P faceless_jogo.py -- pasta_alta
As a module:  montar(pasta, colecao) / posar(arm, pose) are used by the photo and export stages.            Story: FACELESS-MONSTRO"""
import sys, os, json, math
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import numpy as np, bpy
from mathutils import Matrix, Vector
import faceless_malha as M, faceless_rig as R

TEX = os.environ.get("FACELESS_TEX") or os.path.normpath(os.path.join(AQUI, "../../assets/exportado/texturas")); FONTE = os.path.normpath(os.path.join(AQUI, "../../assets/fonte"))
MALHAS = {"Cabeca": ["cabeca"], "Flor": ["flor"], "Maos": ["mao", "mao_L"], "Corpo": ["tronco", "pe", "pe_L"], "Casaco": ["casaco", "metal", "casaco_dentro"], "Calca": ["calca", "calca_dentro"], "Fiapos": ["fiapos"]}


def material(nome):
    """glTF friendly material (what the game shows): colour, OpenGL normal, roughness/metal packed."""
    m = bpy.data.materials.new("Faceless_" + nome); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Specular IOR Level"].default_value = .5

    def img(suf, dado):
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(TEX, "faceless_%s_%s.png" % (nome, suf)), check_existing=True); t.image.colorspace_settings.name = "Non-Color" if dado else "sRGB"; return t
    c = img("cor", False); nt.links.new(c.outputs["Color"], b.inputs["Base Color"])
    if nome == "Fiapos": nt.links.new(c.outputs["Alpha"], b.inputs["Alpha"]); m.blend_method = "BLEND"
    o = img("orm", True); s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(o.outputs["Color"], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs["Roughness"]); nt.links.new(s.outputs[2], b.inputs["Metallic"])
    k = nt.nodes.new("ShaderNodeNormalMap"); k.uv_map = "UVMap"; nt.links.new(img("normal", True).outputs["Color"], k.inputs["Color"]); nt.links.new(k.outputs[0], b.inputs["Normal"]); m.use_backface_culling = True; return m      # Roblox ignores doubleSided on these meshes (probed): the cloth carries its own inner faces


def uv_de(Z, U, p):
    """Per corner UVs of a piece, resolving mirrored / inner / repeated pieces."""
    f = Z[p + "|f"]
    if p == "fiapos": return Z["fiapos|uv"][f]
    if p + "|uvf" in U.files:
        proprias = len(f) - (int(Z[p + "|copia"].sum()) if p + "|copia" in Z.files else 0); assert len(U[p + "|dono"]) == proprias, "uv.npz is older than montagem.npz for %s: run faceless_uv.py again" % p
        uv = np.zeros((len(f), 3, 2), np.float32); uv[U[p + "|dono"]] = U[p + "|uvf"]
        if p + "|copia" in Z.files:
            cop = Z[p + "|copia"]
            if p + "|uvx" in U.files: uv[cop] = U[p + "|uvx"]; return uv
            pc = np.round(Z[p + "|rot"]).astype(int); og = Z[p + "|origem"] + 20 if p + "|origem" in Z.files else np.full(len(pc), pc[~cop].min())
            for i in np.unique(pc[cop]): uv[pc == i] = uv[pc == og[pc == i][0]]
        return uv
    fonte = {"mao_L": "mao", "pe_L": "pe", "casaco_dentro": "casaco", "calca_dentro": "calca"}[p]; return uv_de(Z, U, fonte)[Z[p + "|fonte"]][:, ::-1]


def armadura(rig, nome="Esqueleto"):
    a = bpy.data.armatures.new(nome); o = bpy.data.objects.new(nome, a); bpy.context.scene.collection.objects.link(o); M.ativo(o); bpy.ops.object.mode_set(mode="EDIT")
    for i, n in enumerate(rig.nomes):
        b = a.edit_bones.new(n); b.head, b.tail = Vector(rig.cab[i]), Vector(rig.cau[i]); b.align_roll(Vector(rig.rep[i][:3, 2]))
        if rig.pais[i]: b.parent = a.edit_bones[rig.pais[i]]; b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT"); a.display_type = "STICK"
    for i, n in enumerate(rig.nomes): d = np.abs(np.array(a.bones[n].matrix_local) - rig.rep[i]).max(); assert d < 2e-3, (n, d)
    for b in o.pose.bones: b.rotation_mode = "XYZ"
    return o


def montar(pasta):
    Z, U = np.load(os.path.join(pasta, "montagem.npz")), np.load(os.path.join(pasta, "uv.npz")); rig = R.Rig.ler(os.path.join(pasta, "rig.json")); arm = armadura(rig); obs = []
    for nome, ps in MALHAS.items():
        V, F, UV, N, WI, WV, k = [], [], [], [], [], [], 0
        for p in ps: v, f = Z[p + "|v"], Z[p + "|f"]; V.append(v); F.append(f + k); k += len(v); UV.append(uv_de(Z, U, p)); N.append(Z[p + "|n"]); WI.append(Z[p + "|wi"]); WV.append(Z[p + "|wv"])
        V, F, UV, N, WI, WV = [np.vstack(x) for x in (V, F, UV, N, WI, WV)]; o = M.criar("Faceless_" + nome, V, F); assert len(o.data.polygons) == len(F), (nome, len(F), len(o.data.polygons)); u = o.data.uv_layers.new(name="UVMap"); u.data.foreach_set("uv", UV.astype(np.float32).ravel()); M.liso(o); o.data.use_auto_smooth = True; o.data.auto_smooth_angle = math.pi; o.data.normals_split_custom_set(N[F.ravel()].astype(np.float32))
        for b in np.unique(WI[WV > 0]):
            g = o.vertex_groups.new(name=rig.nomes[b]); i, j = np.nonzero((WI == b) & (WV > 0))
            for a_, c in zip(i.tolist(), WV[i, j].tolist()): g.add([a_], c, "ADD")
        o.data.materials.append(material(nome)); o.parent = arm; m = o.modifiers.new("Esqueleto", "ARMATURE"); m.object = arm; m.use_vertex_groups = True; obs.append(o)
    return arm, obs, rig


def posar(arm, pose):
    for b in arm.pose.bones: p = pose.get(b.name, {}); b.rotation_euler = [math.radians(x) for x in p.get("r", (0, 0, 0))]; b.location = p.get("t", (0, 0, 0))
    bpy.context.view_layer.update()


if __name__ == "__main__":
    B = sys.argv[sys.argv.index("--") + 1]; bpy.ops.wm.read_factory_settings(use_empty=True); arm, obs, rig = montar(B); os.makedirs(FONTE, exist_ok=True)
    for i in bpy.data.images:
        if i.filepath: i.pack()
    P = json.load(open(os.path.join(B, "poses.json"))); arm.animation_data_create()          # every key pose is stored as an action
    for n, p in P.items():
        posar(arm, p); ac = bpy.data.actions.new(n); ac.use_fake_user = True; arm.animation_data.action = ac
        for b in arm.pose.bones: b.keyframe_insert("rotation_euler", frame=1); b.keyframe_insert("location", frame=1)
    arm.animation_data.action = None; posar(arm, {}); bpy.context.scene.render.engine = "CYCLES"; bpy.ops.wm.save_as_mainfile(filepath=os.path.join(FONTE, "faceless.blend"), compress=True); print("JOGO", {o.name: len(o.data.polygons) for o in obs}, "bones", len(rig.nomes))
