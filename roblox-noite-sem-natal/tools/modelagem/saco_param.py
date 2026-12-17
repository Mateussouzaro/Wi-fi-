"""saco_param.py — the Sombra's red gift sack wrapped in chains, with a padlock and gifts on top (NOITE SEM NATAL prop).

Usage: blender -b --factory-startup --python saco_param.py -- [--rapido] <evid_prefix>
Out: assets/exportado/saco.glb (3 meshes: Saco_Saco, Saco_Correntes, Saco_Presentes), texturas/saco_<mat>_{cor,normal,rugosidade}.png,
     saco_info.json, assets/fonte/saco.blend, <evid_prefix>.png (Cycles preview). Story: NOITE-SOMBRA
"""
import sys, os, json, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, bmesh
from mathutils import Vector, Matrix
from noite_comum import reset, lin, tris, Nd, stage_noite, camera, render
import sombra_geo as SG
import sombra_tex as ST
from sombra_geo import V, sstep

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAPIDO = "--rapido" in argv; EVID = [a for a in argv if not a.startswith("--")][0]
S = 256 if RAPIDO else 1024
PROJ = os.path.normpath(os.path.join(HERE, "../..")); OUT = os.path.join(PROJ, "assets/exportado"); TEX = os.path.join(OUT, "texturas")
rng = random.Random(2512)
sc = reset()
SM = ["Saco", "Correntes", "Presentes"]
SG.REG.update({"saco": 1, "saco_dentro": 2, "ferro": 1, "cadeado": 2, "papel1": 1, "papel2": 2, "papel3": 3, "papel4": 4, "fita_ouro": 5, "fita_verm": 6})


def prof(z):
    pts = [(0.0, 0.0), (0.12, 0.95), (0.45, 1.28), (0.9, 1.38), (1.4, 1.28), (1.8, 0.98), (2.05, 0.55), (2.16, 0.36), (2.28, 0.48), (2.38, 0.6)]
    for (z0, r0), (z1, r1) in zip(pts, pts[1:]):
        if z <= z1:
            t = (z - z0) / (z1 - z0); t = t * t * (3 - 2 * t); return r0 + (r1 - r0) * t
    return pts[-1][1]


def rad(th, z):
    neck = sstep(1.85, 2.15, z) * sstep(2.4, 2.2, z)
    return prof(z) * (1 + 0.05 * math.sin(5 * th + z * 2) + 0.03 * math.sin(11 * th - z * 3) + 0.14 * neck * math.sin(13 * th)
                      + 0.06 * sstep(2.25, 2.38, z) * math.sin(17 * th + 1))


g = SG.GeoW(); g.spec = ("fix", {})
NS, NZ = 26, 22
rings = []
for i in range(NZ):
    z = 0.02 + 2.36 * (i / (NZ - 1)) ** 0.95
    rings.append([V(math.cos(2 * math.pi * j / NS) * rad(2 * math.pi * j / NS, z), math.sin(2 * math.pi * j / NS) * rad(2 * math.pi * j / NS, z) * 0.92, z)
                  for j in range(NS)])
inner = [V(p.x * 0.85, p.y * 0.85, 2.22) for p in rings[-1]]
rings.append(inner)
SG.loft_rings(g, rings, SG.col("saco", 0.0, 0.5), 0, ref_pts=[V(0, 0, rings[i][0].z * 0.5 + rings[i + 1][0].z * 0.5) for i in range(len(rings) - 1)],
              cap0=True)
c_in = g.vert(V(0, 0, 2.2), SG.col("saco_dentro", 0.0, 0.5)); I = [g.vert(p, SG.col("saco_dentro", 0.0, 0.5)) for p in inner]
g.ref = (V(0, 0, 1.0), 1)
for j in range(NS): g.face((c_in, I[j], I[(j + 1) % NS]), mat=0)
g.ref = None


def surf_pt(th, z, off=0.07):
    r = rad(th, z) + off; return V(math.cos(th) * r, math.sin(th) * r * 0.92, z)


def link(c, d, up, k):
    """Chain link: torus (6 x 3) centred at c, long axis d, alternating 90 degrees around d."""
    d = d.normalized(); a = up - d * up.dot(d); a.normalize()
    if k % 2: a = d.cross(a)
    b = d.cross(a)
    ring_pts = []
    for i in range(6):
        t = 2 * math.pi * i / 6
        ctr = c + d * math.cos(t) * 0.085 + a * math.sin(t) * 0.05
        tang = (-d * math.sin(t) * 0.085 + a * math.cos(t) * 0.05).normalized()
        n1 = (ctr - c).normalized(); n2 = tang.cross(n1)
        ring_pts.append([ctr + (n1 * math.cos(2 * math.pi * q / 3) + n2 * math.sin(2 * math.pi * q / 3)) * 0.022 for q in range(3)])
    R = [[g.vert(p, SG.col("ferro", 0.0, rng.random())) for p in rp] for rp in ring_pts]
    for i in range(6):
        i1 = (i + 1) % 6
        ctr = (sum(ring_pts[i], Vector()) / 3).lerp(sum(ring_pts[i1], Vector()) / 3, 0.5)
        g.ref = (ctr, 1)
        for q in range(3):
            q1 = (q + 1) % 3; g.face((R[i][q], R[i1][q], R[i1][q1], R[i][q1]), mat=1)
    g.ref = None


chain_paths = []
for z0, amp, ph in ((1.05, 0.35, 0.4), (1.6, -0.3, 1.9)):
    pts = [surf_pt(t, z0 + amp * math.sin(t + ph)) for t in [2 * math.pi * k / 400 for k in range(401)]]
    chain_paths.append(pts)
lock_c = surf_pt(math.pi / 2, 1.22, 0.16)
drop = [surf_pt(math.pi / 2 + 0.02 * math.sin(z * 3), z) for z in [2.12 - (2.12 - 1.4) * k / 60 for k in range(61)]]
chain_paths.append(drop)
for pts in chain_paths:
    acc, last, k = 0.0, pts[0], 0
    for p, q in zip(pts, pts[1:]):
        acc += (q - p).length
        if acc >= 0.15:
            acc = 0.0; d = q - last; link((q + last) / 2, d, (q - V(0, 0, q.z)).normalized() if abs(q.x) + abs(q.y) > 0 else V(1, 0, 0), k); k += 1; last = q
# padlock: body + shackle
fwd = V(0, 1, 0)
SG.box(g, lock_c + V(0, 0.03, -0.1), (0.40, 0.14, 0.34), SG.col("cadeado", 0.0, 0.5), 1)
arc = [lock_c + V(math.cos(t) * 0.12, 0.03, 0.06 + math.sin(t) * 0.16) for t in [math.pi * k / 10 for k in range(11)]]
SG.loft_rings(g, [SG.ring_frame(p, (arc[min(k + 1, 10)] - arc[max(k - 1, 0)]), 0.028, 6, ref=fwd) for k, p in enumerate(arc)],
              SG.col("cadeado", 1.0, 0.5), 1, ref_pts=[(arc[k] + arc[k + 1]) / 2 for k in range(10)])
# gifts on top (box + ribbon cross + bow)
gifts = [(V(-0.25, 0.05, 2.35), (0.62, 0.55, 0.5), 0.3, "papel1", "fita_ouro"), (V(0.32, -0.12, 2.3), (0.55, 0.5, 0.46), -0.5, "papel2", "fita_ouro"),
         (V(0.05, 0.38, 2.42), (0.48, 0.44, 0.42), 0.9, "papel3", "fita_verm"), (V(0.0, -0.32, 2.55), (0.42, 0.4, 0.38), 0.2, "papel4", "fita_verm"),
         (V(-0.38, -0.32, 2.62), (0.36, 0.34, 0.32), -0.9, "papel2", "fita_ouro")]
for c, (sx, sy, sz), yaw, paper, fita in gifts:
    tilt = Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(rng.uniform(-0.25, 0.25), 3, "X") @ Matrix.Rotation(rng.uniform(-0.2, 0.2), 3, "Y")
    SG.box(g, c, (sx, sy, sz), SG.col(paper, 0.0, 0.5), 2, rot=tilt)
    SG.box(g, c, (sx + 0.02, 0.07, sz + 0.02), SG.col(fita, 0.0, 0.5), 2, rot=tilt)
    SG.box(g, c, (0.07, sy + 0.02, sz + 0.02), SG.col(fita, 0.0, 0.5), 2, rot=tilt)
    top = c + tilt @ V(0, 0, sz / 2 + 0.05)
    for a in (0.6, -0.6):
        SG.box(g, top + tilt @ V(math.sin(a) * 0.07, 0, 0), (0.12, 0.05, 0.09), SG.col(fita, 0.0, 0.5), 2,
               rot=tilt @ Matrix.Rotation(a, 3, "Y"))

mats = [bpy.data.materials.new(n) for n in SM]
o = g.obj("Saco", mats)
bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(o.data); bm.free()


def sh_saco(T, P, A, var):
    x, y, z = P; code, G, B = A; v = T.vec(x, y, z)
    n = T.noise(v, 2.0, 5.0, 0.6)
    c = T.mix(n.ss(0.35, 0.7), ST.lin((70, 8, 16)), ST.lin((140, 22, 34)))
    c = T.mix(T.noise(v, 8.0, 3.0).ss(0.62, 0.75) * 0.5, c, ST.lin((150, 60, 62)))
    hole = T.noise(T.vec(x + 4.0, y, z), 2.4, 3.0).ss(0.66, 0.69)
    edge = T.noise(T.vec(x + 4.0, y, z), 2.4, 3.0).ss(0.6, 0.66) * (1.0 - hole)
    c = T.mix(edge * 0.8, c, ST.lin((60, 22, 14))); c = T.mix(hole, c, ST.lin((10, 5, 5)))
    c = T.mix(ST.sel(code, 2), c, ST.lin((14, 6, 6)))
    c = T.mul(c, T.ao(0.4, 12) * 0.6 + 0.4)
    r = 0.88 + hole * 0.0
    h = T.noise(T.vec(x * 3.0, y * 3.0, z * 3.0), 60.0, 2.0) * 0.25 - hole * 0.8 + T.wave(v, 2.0, 6.0, 2.0, "Z") * 0.3
    return c, T.vec(r, r, 0.0), h


def sh_corr(T, P, A, var):
    x, y, z = P; code, G, B = A; v = T.vec(x, y, z)
    rust = T.noise(v, 9.0, 5.0).ss(0.5, 0.7)
    iron = T.mix(rust, ST.lin((78, 74, 70)), ST.lin((112, 58, 32)))
    brass = T.mix(T.noise(v, 12.0, 4.0).ss(0.45, 0.72), ST.lin((168, 122, 58)), ST.lin((82, 60, 30)))
    kx = (x - lock_c.x).abs(); kz = z - (lock_c.z - 0.12)
    key = (1.0 - ((kx * kx + kz * kz).sqrt()).ss(0.025, 0.035)) + (1.0 - kx.ss(0.01, 0.016)) * kz.lt(0.0) * (kz + 0.09).gt(0.0)
    key = key.clamp() * y.gt(lock_c.y + 0.05) * (1.0 - G)
    s2 = ST.sel(code, 2)
    c = T.mix(s2, iron, brass); c = T.mix(key * s2, c, ST.lin((12, 9, 6)))
    c = T.mul(c, T.ao(0.15, 12) * 0.6 + 0.4)
    r = (0.45 + rust * 0.45) * (1.0 - s2) + s2 * 0.35
    m = (1.0 - rust * 0.85) * (1.0 - s2) + s2 * 0.95
    return c, T.vec(r, r, m), T.noise(v, 40.0, 3.0) * 0.4 + rust * 0.3 - key * 0.8


def sh_pres(T, P, A, var):
    x, y, z = P; code, G, B = A; v = T.vec(x, y, z)
    n = T.noise(v, 6.0, 4.0)
    cols = {1: (28, 70, 40), 2: (150, 20, 26), 3: (22, 84, 88), 4: (196, 180, 150), 5: (200, 150, 60), 6: (170, 22, 28)}
    c = ST.lin(cols[1])
    for k in range(2, 7): c = T.mix(ST.sel(code, k), c, ST.lin(cols[k]))
    stripe = T.wave(v, 6.0, 0.0, 0.0, "X").ss(0.85, 0.95) * (ST.sel(code, 1) + ST.sel(code, 3))
    c = T.mix(stripe * 0.6, c, ST.lin((200, 190, 160)))
    dirt = T.noise(v, 3.0, 4.0).ss(0.55, 0.75)
    c = T.mul(c, (1.0 - dirt * 0.45) * (n * 0.3 + 0.85))
    c = T.mul(c, T.ao(0.2, 12) * 0.6 + 0.4)
    isr = ST.sel(code, 5) + ST.sel(code, 6)
    r = 0.7 - isr * 0.3
    return c, T.vec(r, r, ST.sel(code, 5) * 0.6), n * 0.2 + dirt * 0.2


ST.SH.update({"Saco": sh_saco, "Correntes": sh_corr, "Presentes": sh_pres})
ST.unwrap(o, region_scale=False)
imgs = ST.bake_object(o, [(m.name, "", "saco_" + m.name.lower()) for m in mats], S, "saco", TEX, paint=False)
for m in mats: ST.final_material(m.name, *imgs[m.name])
T_ = tris(o)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PROJ, "assets/fonte/saco.blend"), compress=True)
cp = o.copy(); cp.data = o.data.copy(); sc.collection.objects.link(cp)
bpy.ops.object.select_all(action="DESELECT"); cp.select_set(True); bpy.context.view_layer.objects.active = cp
bpy.ops.mesh.separate(type="MATERIAL")
parts = list(bpy.context.selected_objects); info = {}
for ob in parts:
    keep = ob.data.materials[min(p.material_index for p in ob.data.polygons)]
    ob.name = ob.data.name = "Saco_" + keep.name
    ob.data.materials.clear(); ob.data.materials.append(keep)
    for p in ob.data.polygons: p.material_index = 0
    for u in [u.name for u in ob.data.uv_layers if u.name != "UVMap"]: ob.data.uv_layers.remove(ob.data.uv_layers[u])
    for a in [a.name for a in ob.data.color_attributes]: ob.data.color_attributes.remove(ob.data.color_attributes[a])
    info[ob.name] = sum(len(p.vertices) - 2 for p in ob.data.polygons)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "saco.glb"), export_format="GLB", use_selection=True, export_yup=True,
                          export_apply=False, export_image_format="JPEG", export_jpeg_quality=88)
for ob in parts: bpy.data.objects.remove(ob)
pts = [v.co for v in o.data.vertices]
json.dump({"modelo": "Saco acorrentado do Sombra", "tris": T_, "partes": info,
           "tamanho_studs_xyz_blender": [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)],
           "frente": "cadeado em Blender +Y = Roblox -Z (antes do upload)", "texturas": "saco_<material>_{cor,normal,rugosidade}.png"},
          open(os.path.join(OUT, "saco_info.json"), "w"), indent=1, ensure_ascii=False)
print("SACO tris", T_, info)
stage_noite()
cam, tgt = camera(50, (0, 0, 1.4)); cam.location = (2.2, 6.2, 2.6); tgt.location = (0, 0, 1.35)
render(EVID + ".png", (800, 800) if RAPIDO else (1080, 1080), 24 if RAPIDO else 128)
