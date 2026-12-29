"""vara_param.py — vara de pesca original com molinete (Story: WILD-PESCA). Blender 4.0, headless:
  blender -b --factory-startup --python tools/modelagem/vara_param.py -- assets/exportado [render.png]
1 unidade = 1 stud; a vara aponta para +Y do Blender (= -Z no Roblox). Objetos (viram MeshParts com estes nomes):
  Cabo (cortiça + talão, o Handle da Tool), Porta (porta-molinete), Molinete (corpo, carretel, manivela),
  Seg1..Seg4 (blank afinando, com os passadores; cada um gira na base para a vara envergar no jogo).
Sem texturas: a cor de cada peça vem do Config.VARA.CORES (MeshPart.Color). Alvo: <= 1,5 mil triângulos.
"""
import bpy, bmesh, json, math, os, sys
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "assets/exportado"
RENDER = argv[1] if len(argv) > 1 else None
bpy.ops.wm.read_homefile(use_empty=True)
cena = bpy.context.scene

CABO = (-0.95, 0.12)   # y0, y1 do cabo
PORTA = (0.12, 0.5)
SEGS = [0.5, 2.0, 3.5, 4.95, 6.4]  # bases e ponta dos 4 segmentos
R_BLANK = [0.055, 0.042, 0.031, 0.021, 0.012]


def malha(nome, geo):
    me = bpy.data.meshes.new(nome)
    bm = bmesh.new()
    geo(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nome, me)
    cena.collection.objects.link(o)
    for p in me.polygons:
        p.use_smooth = True
    return o


def tubo(bm, y0, y1, r0, r1, n=10, x=0.0, z=0.0, tampa=True):
    """cilindro (cone) ao longo de Y."""
    m = Matrix.Translation(Vector((x, (y0 + y1) / 2, z))) @ Matrix.Rotation(-math.pi / 2, 4, "X")
    bmesh.ops.create_cone(bm, cap_ends=tampa, cap_tris=False, segments=n, radius1=r0, radius2=r1, depth=y1 - y0, matrix=m)


def anel(bm, y, z, r, esp, n=8, m=4):
    """passador: toro pequeno no plano XZ, abaixo do blank, com haste."""
    vs = []
    for i in range(n):
        a = 2 * math.pi * i / n
        linha = []
        for j in range(m):
            b = 2 * math.pi * j / m
            rr = r + esp * math.cos(b)
            linha.append(bm.verts.new((rr * math.cos(a), y + esp * math.sin(b), z + rr * math.sin(a))))
        vs.append(linha)
    for i in range(n):
        for j in range(m):
            bm.faces.new((vs[i][j], vs[(i + 1) % n][j], vs[(i + 1) % n][(j + 1) % m], vs[i][(j + 1) % m]))


# Cabo: cortiça + talão de borracha + ponteira
cabo = malha("Cabo", lambda bm: (tubo(bm, CABO[0], CABO[0] + 0.08, 0.085, 0.095, 12),
                                 tubo(bm, CABO[0] + 0.08, CABO[1], 0.095, 0.08, 12)))
porta = malha("Porta", lambda bm: (tubo(bm, PORTA[0], PORTA[1], 0.07, 0.065, 10),
                                   tubo(bm, 0.22, 0.32, 0.03, 0.03, 6, z=-0.1, tampa=True)))


def molinete(bm):
    tubo(bm, 0.2, 0.34, 0.028, 0.028, 6, z=-0.17)         # haste do pé
    tubo(bm, 0.1, 0.42, 0.15, 0.13, 14, z=-0.33)          # corpo
    tubo(bm, 0.42, 0.56, 0.13, 0.12, 14, z=-0.33)         # carretel
    tubo(bm, 0.56, 0.62, 0.07, 0.05, 10, z=-0.33)         # nariz
    m = Matrix.Translation(Vector((0.2, 0.26, -0.33))) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.03, radius2=0.03, depth=0.16, matrix=m)  # eixo
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(Vector((0.29, 0.26, -0.42))) @ Matrix.Diagonal((0.04, 0.05, 0.2, 1)))  # braço
    m = Matrix.Translation(Vector((0.34, 0.26, -0.52))) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.045, radius2=0.045, depth=0.1, matrix=m)  # manopla


mol = malha("Molinete", molinete)
segs = []
for k in range(4):
    y0, y1 = SEGS[k], SEGS[k + 1]

    def seg(bm, k=k, y0=y0, y1=y1):
        tubo(bm, y0, y1, R_BLANK[k], R_BLANK[k + 1], 8)
        if k == 0:
            tubo(bm, y0, y0 + 0.12, R_BLANK[0] + 0.012, R_BLANK[0] + 0.01, 8)  # anel de acabamento
        rg = 0.07 - 0.012 * k
        anel(bm, (y0 + y1) / 2 + 0.2, -(R_BLANK[k] + rg + 0.02), rg, 0.008)  # passador
        if k == 3:
            anel(bm, y1 - 0.03, -(R_BLANK[4] + 0.03), 0.022, 0.006)  # ponteira
    segs.append(malha(f"Seg{k + 1}", seg))

COR = {"Cabo": (0.55, 0.4, 0.25), "Porta": (0.12, 0.12, 0.13), "Molinete": (0.2, 0.22, 0.25),
       "Seg1": (0.1, 0.16, 0.12), "Seg2": (0.1, 0.16, 0.12), "Seg3": (0.1, 0.16, 0.12), "Seg4": (0.85, 0.85, 0.85)}
tris = 0
for o in cena.collection.objects:
    mat = bpy.data.materials.new("M_" + o.name)
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*COR[o.name], 1)
    o.data.materials.append(mat)
    o.data.calc_loop_triangles()
    tris += len(o.data.loop_triangles)
print("TRIS", tris)
assert tris <= 1500, tris
os.makedirs(OUT, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "vara.glb"), export_format="GLB", export_yup=True)
info = {"nome": "Vara com molinete", "tris": tris, "objetos": [o.name for o in cena.collection.objects],
        "segmentos": SEGS, "cabo": CABO, "frente": "Blender +Y = Roblox -Z", "ponta_y": SEGS[-1]}
json.dump(info, open(os.path.join(OUT, "vara_info.json"), "w"), indent=1)
if RENDER:
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cena.collection.objects.link(cam)
    cam.location = (3.2, 2.4, 1.6)
    cam.rotation_euler = (math.radians(75), 0, math.radians(125))
    cam.data.lens = 28
    cena.camera = cam
    luz = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    luz.rotation_euler = (0.6, 0.2, 0.8)
    cena.collection.objects.link(luz)
    cena.world = bpy.data.worlds.new("w")
    cena.world.use_nodes = True
    cena.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.6, 0.65, 1)
    luz.data.energy = 4
    cena.render.engine = "CYCLES"
    cena.cycles.samples = 24
    cena.cycles.device = "CPU"
    cena.cycles.use_denoising = False
    cena.render.resolution_x, cena.render.resolution_y = 900, 600
    cena.render.filepath = RENDER
    bpy.ops.render.render(write_still=True)
