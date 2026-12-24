"""faceless_baixa.py — stage 1 of the game mesh (Blender): triangle budgets per piece and the cut of the face.
Usage: blender -b --factory-startup -P faceless_baixa.py -- pasta [tronco,mao,...]            Story: FACELESS-MONSTRO"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy, bmesh
import faceless_malha as M

ARGS = sys.argv[sys.argv.index("--") + 1:]; B = ARGS[0]; SO = ARGS[1].split(",") if len(ARGS) > 1 else None; HCZ = 9.22; FENDA = (HCZ - .600, HCZ + .515)      # opening of the face, chin to forehead
ALVO = {"mao": 2300, "pe": 1000, "tronco": 1500, "casaco_sim": 3300, "calca_sim": 1900}; QUADS_CABECA = 1000
bpy.ops.wm.read_factory_settings(use_empty=True)


def salvar(nome, v, f, **k): np.savez(os.path.join(B, "red_%s.npz" % nome), v=v, f=np.array(f, np.int32), **k); print("RED", nome, len(v), len(f), flush=True)


for nome, alvo in ALVO.items():
    if SO and nome.replace("_sim", "") not in SO: continue
    d = np.load(os.path.join(B, (nome if nome.endswith("sim") else "base_" + nome) + ".npz")); o = M.criar(nome, d["v"], d["f"]); M.reduzir(o, alvo); salvar(nome.replace("_sim", ""), *M.ler(o))

if SO and "cabeca" not in SO: sys.exit(0)
# head: quads, a clean middle line, open edges along the slit
d = np.load(os.path.join(B, "base_cabeca.npz")); o = M.criar("cabeca", d["v"], d["f"]); M.quadri(o, QUADS_CABECA); bm = bmesh.new(); bm.from_mesh(o.data)
for v in bm.verts:
    if abs(v.co.x) < .026: v.co.x = 0
bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-4, plane_co=(0, 0, 0), plane_no=(1, 0, 0)); bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if abs(v.co.x) < 1e-3], dist=.010)
meio = lambda e: all(abs(v.co.x) < 1e-3 and v.co.y > .20 and FENDA[0] - .02 < v.co.z < FENDA[1] + .02 for v in e.verts)
bmesh.ops.triangulate(bm, faces=bm.faces[:]); eds = [e for e in bm.edges if meio(e)]; bmesh.ops.split_edges(bm, edges=eds); bm.verts.index_update()
v = np.array([x.co[:] for x in bm.verts], np.float32); f = np.array([[x.index for x in p.verts] for p in bm.faces], np.int32); cx = v[f].mean(1)[:, 0]; lado = np.zeros(len(v), np.int8)
for s in (1, -1): lado[np.unique(f[cx * s > 0])] = s          # split lips keep the side of their faces (middle-line vertices away from the slit do not matter)
salvar("cabeca", v, f, lado=lado, fenda=np.array(FENDA))
