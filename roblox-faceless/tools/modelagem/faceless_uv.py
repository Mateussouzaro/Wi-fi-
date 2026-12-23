"""faceless_uv.py — stage 3 of the game mesh (Blender): seams from the face labels, unwrap, one atlas per material, packing.
Usage: blender -b --factory-startup -P faceless_uv.py -- pasta [Cabeca,Corpo]            Writes uv.npz (per corner UVs).   Story: FACELESS-MONSTRO"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy, bmesh
import faceless_malha as M

ARGS = sys.argv[sys.argv.index("--") + 1:]; B = ARGS[0]; SO = ARGS[1].split(",") if len(ARGS) > 1 else None; Z = np.load(os.path.join(B, "montagem.npz")); L = lambda n, k: Z["%s|%s" % (n, k)]; TEM = set(Z.files)
# atlas -> pieces that own texture space ; copies (mirrored limbs, inner cloth) reuse the UVs of their source face
ATLAS = {"Cabeca": ["cabeca"], "Flor": ["flor"], "Maos": ["mao"], "Corpo": ["tronco", "pe"], "Casaco": ["casaco", "metal"], "Calca": ["calca"]}
ESCALA = {"metal": 1.5, "tronco": .90, "pe": 1.0}; PARTES = {("cabeca", 1): 1.22, ("flor", 25): .80, ("flor", 26): 1.6}      # texel density relative to the rest of the atlas; by label: face, throat, tooth
NOMES = [str(x) for x in np.load(os.path.join(B, "metal_baixa.npz"))["nomes"]]; peca = lambda i: 1.25 if NOMES[i].startswith("dragona") else 1.9 if NOMES[i].startswith("corda") else 3.0      # small brass needs many more texels
bpy.ops.wm.read_factory_settings(use_empty=True); out = dict(np.load(os.path.join(B, "uv.npz"))) if SO else {}


def costuras(bm, rot):
    for e in bm.edges:
        a = e.link_faces
        if len(a) != 2 or rot[a[0].index] != rot[a[1].index]: e.seam = True


def u_ler(o, n): u = np.empty(n * 6, np.float32); o.data.uv_layers[0].data.foreach_get("uv", u); return u.reshape(-1, 3, 2)


def soldar(v, f): u, i, r = np.unique(np.round(v / 2e-4).astype(np.int64), axis=0, return_index=True, return_inverse=True); return v[i], r.ravel()[f]      # torn edges and seams joined again


def escala(p, g): return peca(int(round(g)) - 20) if p == "metal" else PARTES.get((p, int(round(g))), ESCALA.get(p, 1.0))


def area_uv(uv, f3): a, b, c = uv[:, 0], uv[:, 1], uv[:, 2]; return np.abs((b - a)[:, 0] * (c - a)[:, 1] - (b - a)[:, 1] * (c - a)[:, 0]) / 2


def area(v, f): return np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1) / 2


for nome, partes in ATLAS.items():
    if SO and nome not in SO: continue
    objs, info = [], []
    for p in partes:
        v, f, rot = L(p, "v"), L(p, "f"), L(p, "rot"); cop = L(p, "copia") if p + "|copia" in TEM else np.zeros(len(f), bool); keep = np.nonzero(~cop)[0]; f = f[keep]; rot = rot[keep]; dada = L(p, "frente")[f].all(1) if p + "|frente" in TEM else None; o = M.criar(p, *(soldar(v, f) if dada is not None else (v, f))); o.data.uv_layers.new(name="UVMap"); proprio = p + "|uv" in TEM and dada is None
        if proprio: uv = L(p, "uv")[f].astype(np.float32)
        else:
            bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); costuras(bm, rot); bm.to_mesh(o.data); bm.free(); M.ativo(o); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.unwrap(method="ANGLE_BASED", fill_holes=False, correct_aspect=False, margin=.0); bpy.ops.object.mode_set(mode="OBJECT")
            u = np.empty(len(f) * 6, np.float32); o.data.uv_layers[0].data.foreach_get("uv", u); uv = u.reshape(-1, 3, 2)
            if dada is not None: uv[dada] = L(p, "uv")[f[dada]]      # the front of the head is one sheet that ignores the tears
        ar = area(v, f); au = area_uv(uv, f); grp = rot if not proprio or p in ("metal", "flor") else np.zeros(len(f))
        for g in np.unique(grp):           # same texel density for every island group
            m = grp == g; uv[m] *= np.sqrt(ar[m].sum() / max(au[m].sum(), 1e-9)) * escala(p, g)
        dist = np.percentile(np.abs(np.log(np.maximum(area_uv(uv, f), 1e-9) / np.maximum(ar * ESCALA.get(p, 1.0) ** 2, 1e-9))), 90); o.data.uv_layers[0].data.foreach_set("uv", uv.ravel()); objs.append(o); info.append((p, keep, len(f))); print("  unwrap", p, len(f), "stretch p90 %.2f" % np.exp(dist))
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.object.mode_set(mode="OBJECT"); ini = [u_ler(o, n) for o, (_, _, n) in zip(objs, info)]; melhor = (0, None)
    for tenta in range(6):              # the packer is greedy: several starts, keep the fullest atlas
        g = np.random.default_rng(tenta)
        for o, u in zip(objs, ini):
            th = g.uniform(0, np.pi) if tenta else 0; o.data.uv_layers[0].data.foreach_set("uv", (u @ np.array([[np.cos(th), np.sin(th)], [-np.sin(th), np.cos(th)]], np.float32)).ravel())
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(rotate=True, rotate_method=("ANY", "AXIS_ALIGNED")[tenta % 2], scale=True, margin_method="FRACTION", margin=.004, shape_method="CONCAVE"); bpy.ops.object.mode_set(mode="OBJECT")
        us = [u_ler(o, n) for o, (_, _, n) in zip(objs, info)]; t = sum(area_uv(u, None).sum() for u in us)
        if t > melhor[0] and max(u.max() for u in us) <= 1: melhor = (t, us)
    for o, u in zip(objs, melhor[1]): o.data.uv_layers[0].data.foreach_set("uv", u.ravel())
    tu, t3 = 0, 0
    for o, (p, keep, n) in zip(objs, info):
        u = np.empty(n * 6, np.float32); o.data.uv_layers[0].data.foreach_get("uv", u); u = u.reshape(-1, 3, 2)
        if p + "|frente" in TEM:           # the skin beyond the tears follows the same sheet: find where the packer put it
            f = L(p, "f")[keep]; d = L(p, "frente")[f].all(1); a, b = L(p, "uv")[f[d]].reshape(-1, 2), u[d].reshape(-1, 2); X = np.column_stack([a, np.ones(len(a))]); K = np.linalg.lstsq(X, b, rcond=None)[0]; e = np.abs(X @ K - b).max(); assert e < 2e-3, ("the front of the head was split", e); g = L(p, "f")[L(p, "copia")]; out[p + "|uvx"] = (np.concatenate([L(p, "uv")[g], np.ones((len(g), 3, 1))], 2) @ K).astype(np.float32)
        out[p + "|uvf"] = u; out[p + "|dono"] = keep; tu += area_uv(u, None).sum(); t3 += area(L(p, "v"), L(p, "f")[keep]).sum()
    print("UV", nome, "fill %.0f%%" % (tu * 100), "px/stud %.0f" % (1024 * np.sqrt(tu / t3)), "range", min(out[p + "|uvf"].min() for p in partes), max(out[p + "|uvf"].max() for p in partes), flush=True)
np.savez(os.path.join(B, "uv.npz"), **out)
