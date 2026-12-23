"""faceless_assar.py — bakes one atlas from the sculpt to the game mesh (Cycles CPU, selected to active).
Passes: normal (OpenGL, with pores / wool grain), pos (where the ray hit the sculpt: faceless_texturas.py looks colour and roughness up there,
so repainting needs no new bake) and ao. Raw files at double size.
Usage: blender -b --factory-startup -P faceless_assar.py -- pasta Atlas [tamanho=2048]            Story: FACELESS-MONSTRO"""
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy
import faceless_malha as M
from faceless_atlas import CENA

a = sys.argv[sys.argv.index("--") + 1:]; B, ATLAS = a[0], a[1]; TAM = int(a[2]) if len(a) > 2 else 2048; T0 = time.time()
Z, U = np.load(os.path.join(B, "montagem.npz")), np.load(os.path.join(B, "uv.npz")); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.render.threads_mode = "FIXED"; sc.render.threads = 2; sc.cycles.use_denoising = False; sc.cycles.use_adaptive_sampling = False
diz = lambda *x: print("ASSAR %s %5.0fs" % (ATLAS, time.time() - T0), *x, flush=True)
baixas, altas, sombra, CAGE, RAIO, GRAO = CENA[ATLAS]


def cortar(nome, v, f):
    """The body sculpt overlaps the finer hands, feet and head: keep it only where they do not exist."""
    if nome != "corpo": return f
    c = v[f].mean(1); x = np.abs(c[:, 0]); return f[~((x > 1.64) & (c[:, 2] < 5.42)) & ~((c[:, 2] < 2.18)) & ~((c[:, 2] > 7.92) & (x < .36))]


def material(grao):
    m = bpy.data.materials.new("alta"); m.use_nodes = True; nt = m.node_tree; n, l = nt.nodes, nt.links; b = n["Principled BSDF"]; out = n["Material Output"]
    tc = n.new("ShaderNodeNewGeometry")
    # micro relief below the resolution of the sculpt
    def ruido(tipo, esc, det=2): x = n.new("ShaderNodeTexNoise" if tipo == "n" else "ShaderNodeTexVoronoi"); x.inputs["Scale"].default_value = esc; l.new(tc.outputs["Position"], x.inputs["Vector"]); return x.outputs["Fac" if tipo == "n" else "Distance"]
    def mat(op, a_, b_): x = n.new("ShaderNodeMath"); x.operation = op; [l.new(q, x.inputs[i]) if hasattr(q, "node") else setattr(x.inputs[i], "default_value", q) for i, q in enumerate((a_, b_))]; return x.outputs[0]
    if grao == "pele": h = mat("ADD", mat("MULTIPLY", ruido("v", 62), .55), mat("ADD", mat("MULTIPLY", ruido("n", 38, 3), .8), mat("MULTIPLY", ruido("v", 120), .30))); d = .0022
    elif grao == "rosto": h = mat("ADD", mat("MULTIPLY", ruido("v", 62), .45), mat("ADD", mat("MULTIPLY", ruido("n", 38, 3), .8), mat("MULTIPLY", ruido("v", 120), .35))); d = .0010
    elif grao == "la": h = mat("ADD", mat("MULTIPLY", ruido("n", 95, 3), 1.0), mat("MULTIPLY", ruido("n", 34, 3), .22)); d = .0036
    else: h = ruido("n", 60, 3); d = .0012
    bp = n.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 1.0; bp.inputs["Distance"].default_value = d; l.new(h, bp.inputs["Height"]); l.new(bp.outputs[0], b.inputs["Normal"])
    ao = n.new("ShaderNodeAmbientOcclusion"); ao.samples = 6; ao.inputs["Distance"].default_value = .42; em = n.new("ShaderNodeEmission"); return m, dict(pos=tc.outputs["Position"], ao=ao.outputs["AO"]), em, out, b, l


mt, FONTES, EM, OUT, BSDF, LK = material(GRAO); obs = []
for nome in altas + sombra:
    d = np.load(os.path.join(B, nome + ".npz")); f = cortar(nome, d["v"], d["f"]); o = M.criar("alta_" + nome, d["v"], f); M.liso(o); me = o.data
    me.materials.append(mt); o["usa"] = nome in altas; obs.append(o)
V, F_, UV, N_, k = [], [], [], [], 0
for p in baixas:
    ab = p + "|aberto" in Z.files; v = Z[p + ("|aberto" if ab else "|v")]; f = Z[p + "|f"][U[p + "|dono"]]; V.append(v); F_.append(f + k); UV.append(U[p + "|uvf"]); N_.append(Z[p + ("|n_aberto" if ab else "|n")]); k += len(v)
V, F_, UV, N_ = np.vstack(V), np.vstack(F_), np.vstack(UV), np.vstack(N_); lo = M.criar("baixa", V, F_); u = lo.data.uv_layers.new(name="UVMap"); u.data.foreach_set("uv", UV.astype(np.float32).ravel()); M.liso(lo); lo.data.use_auto_smooth = True; lo.data.normals_split_custom_set(N_[F_.ravel()].astype(np.float32)); lm = bpy.data.materials.new("baixa"); lm.use_nodes = True; lo.data.materials.append(lm); diz("scene", len(F_), "low", sum(len(o.data.polygons) for o in obs), "high")
im = bpy.data.images.new("assado", TAM, TAM, alpha=True, float_buffer=True); im.colorspace_settings.name = "Non-Color"; t = lm.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im; lm.node_tree.nodes.active = t; bk = sc.render.bake; bk.use_selected_to_active = True; bk.cage_extrusion = CAGE; bk.max_ray_distance = RAIO; bk.margin = 0; bk.use_clear = True
bpy.ops.object.select_all(action="DESELECT")
for o in obs: o.select_set(bool(o["usa"]))
lo.select_set(True); bpy.context.view_layer.objects.active = lo
for passe, am in (("normal", 1 if TAM > 1024 else 2), ("pos", 1), ("ao", 4 if TAM > 1024 else 10)):      # halving the size later averages 4 texels
    sc.cycles.samples = am
    if passe == "normal": LK.new(BSDF.outputs[0], OUT.inputs["Surface"]); bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT", normal_g="POS_Y")
    else: LK.new(FONTES[passe], EM.inputs["Color"]); LK.new(EM.outputs[0], OUT.inputs["Surface"]); bpy.ops.object.bake(type="EMIT")
    x = np.empty(TAM * TAM * 4, np.float32); im.pixels.foreach_get(x); x = x.reshape(TAM, TAM, 4); np.save(os.path.join(B, "assado_%s_%s.npy" % (ATLAS, passe)), x[..., :3] if passe == "pos" else x[..., :3].astype(np.float16)); diz(passe, "cover %.1f%%" % (100 * (np.abs(x[..., :3]).sum(-1) > 1e-6).mean()))
