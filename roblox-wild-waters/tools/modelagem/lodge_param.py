"""lodge_param.py — pousada de pesca de toras (original) do Lago da Névoa + a cabana da ilha (Story: WILD-REGIAO2).
Blender 4.0, headless:
  blender -b --factory-startup --python tools/modelagem/lodge_param.py -- assets/exportado [render_dir]
1 unidade = 1 stud; Blender (x, y, z) = Roblox (x, z, -y): a VARANDA fica em +X (Roblox +X = de frente para o lago).
Um objeto por material (viram MeshParts com estes nomes; cor/material aplicados no jogo por Modules/Lago):
  Toras (paredes de toras), Tabuas (varanda, portas, empenas, degraus), Telhado (telhas), Pedra (alicerce, chaminé),
  Janelas (vidro), Ferro (lanternas), Luz (miolo das lanternas, Neon), Placa (tábua da placa).
UV em projeção de caixa (8 studs por repetição) para o material do Roblox ladrilhar. Alvos: pousada <= 8k, cabana <= 3k tris.
Grava <nome>.glb e <nome>_info.json (tris, tamanho, centro da caixa de cada malha em eixos do Roblox relativo ao chão
no centro da planta, e a placa: centro + normal).
"""
import bpy, bmesh, json, math, os, sys
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "assets/exportado"
RENDER = argv[1] if len(argv) > 1 else None

COR = {"Toras": (0.42, 0.29, 0.18), "Tabuas": (0.52, 0.38, 0.25), "Telhado": (0.20, 0.22, 0.23), "Pedra": (0.45, 0.44, 0.42),
       "Janelas": (0.55, 0.68, 0.72), "Ferro": (0.08, 0.08, 0.09), "Luz": (1.0, 0.78, 0.45), "Placa": (0.35, 0.24, 0.15)}

VARIANTES = {
    # L = comprimento (X, frente), P = profundidade (Y), camadas de toras, varanda, chaminé, lanternas, alvo de tris
    "lodge": dict(L=26, P=16, camadas=9, r=0.45, varanda=6.5, chamine=True, lanternas=3, janelas=4, alvo=8000, seg=8),
    "cabana": dict(L=12, P=10, camadas=6, r=0.42, varanda=3.5, chamine=False, lanternas=1, janelas=2, alvo=3000, seg=6),
}


def construir(nome, V):
    bpy.ops.wm.read_homefile(use_empty=True)
    cena = bpy.context.scene
    bms = {k: bmesh.new() for k in COR}

    def caixa(mat, c, s, rot=None):
        m = Matrix.Translation(Vector(c))
        if rot:
            m = m @ rot
        bmesh.ops.create_cube(bms[mat], size=1, matrix=m @ Matrix.Diagonal((s[0], s[1], s[2], 1)))

    def cil(mat, c, raio, comp, eixo="X", seg=8):
        rot = {"X": Matrix.Rotation(math.pi / 2, 4, "Y"), "Y": Matrix.Rotation(math.pi / 2, 4, "X"), "Z": Matrix.Identity(4)}[eixo]
        bmesh.ops.create_cone(bms[mat], cap_ends=True, segments=seg, radius1=raio, radius2=raio, depth=comp,
                              matrix=Matrix.Translation(Vector(c)) @ rot)

    L, P, r, seg = V["L"], V["P"], V["r"], V["seg"]
    base = 1.2  # alicerce de pedra
    caixa("Pedra", (0, 0, base / 2), (L + 0.6, P + 0.6, base))
    # paredes de toras cruzadas nos cantos (as pontas passam do canto)
    for i in range(V["camadas"]):
        z = base + r + i * 2 * r * 0.92
        dz = r * 0.92 if i % 2 else 0
        for s in (-1, 1):
            cil("Toras", (0, s * P / 2, z + dz), r, L + 1.6, "X", seg)
            cil("Toras", (s * L / 2, 0, z + r * 0.92 - dz), r, P + 1.6, "Y", seg)
    topo = base + V["camadas"] * 2 * r * 0.92
    # empenas (tábuas) e telhado de duas águas ao longo de X (cumeeira em Y = 0)
    alt = P * 0.42
    beiral = 1.2
    for s in (-1, 1):
        n = 5
        for k in range(n):
            h = alt * (1 - (k + 0.5) / n)
            w = P * (1 - (k + 0.5) / n) + 0.2
            caixa("Tabuas", (s * (L / 2), 0, topo + (k + 0.5) * alt / n), (0.35, w, alt / n + 0.02))
    ang = math.atan2(alt, P / 2)
    larg = math.hypot(alt, P / 2) + beiral
    for s in (-1, 1):
        rot = Matrix.Rotation(-s * ang, 4, "X")
        c = Vector((0, s * (P / 4 + beiral * math.cos(ang) / 2), topo + alt / 2 - beiral * math.sin(ang) / 2 + 0.3))
        caixa("Telhado", tuple(c), (L + 2 * beiral + 1.6, larg, 0.35), rot)
        # fiadas de telhas: ripas finas por cima para dar relevo
        for k in range(1, 5):
            f = k / 5
            cc = Vector((0, s * (P / 2 + beiral * math.cos(ang)) * (1 - f), topo - beiral * math.sin(ang) + (alt + beiral * math.sin(ang)) * f + 0.55))
            caixa("Telhado", tuple(cc), (L + 2 * beiral + 1.6, 0.25, 0.12), rot)
    cil("Toras", (0, 0, topo + alt + 0.45), 0.4, L + 2 * beiral + 1.8, "X", seg)  # cumeeira
    # varanda na frente (+X): deck, postes, guarda-corpo, telhado de meia-água, degraus
    vd = V["varanda"]
    xv = L / 2 + vd / 2 + 0.4
    caixa("Tabuas", (xv, 0, base - 0.15), (vd, P + 2, 0.3))
    for k in range(int(P + 2)):
        caixa("Tabuas", (xv, -P / 2 - 0.5 + k + 0.5, base + 0.02), (vd - 0.1, 0.9, 0.06))
    npost = 4 if P > 12 else 3
    for k in range(npost):
        y = -P / 2 - 0.6 + k * (P + 1.2) / (npost - 1)
        cil("Toras", (L / 2 + vd + 0.1, y, base + 3.4), 0.28, 6.8, "Z", seg)
        for zz in (base + 1.1, base + 2.3):
            if k < npost - 1:
                yn = -P / 2 - 0.6 + (k + 1) * (P + 1.2) / (npost - 1)
                if abs((y + yn) / 2) > 2.2:  # vão da escada no meio
                    caixa("Tabuas", (L / 2 + vd + 0.1, (y + yn) / 2, zz), (0.18, abs(yn - y), 0.18))
    rotv = Matrix.Rotation(math.radians(14), 4, "Y")
    caixa("Telhado", (xv + 0.4, 0, base + 7.3), (vd + 1.8, P + 3, 0.3), rotv)
    for k in range(3):
        caixa("Tabuas", (L / 2 + vd + 0.7 + k * 0.7, 0, base - 0.35 - k * 0.38), (0.7, 4, 0.3))
    # porta e janelas (molduras de tábua + vidro) na frente e nos lados
    caixa("Tabuas", (L / 2 + r + 0.05, 0, base + 3.2), (0.2, 3.2, 6.0))
    caixa("Ferro", (L / 2 + r + 0.2, 1.1, base + 3.0), (0.12, 0.25, 0.25))
    js = [(L / 2 + r + 0.05, y, "X") for y in (-P / 4 - 0.5, P / 4 + 0.5)]
    if V["janelas"] > 2:
        js += [(x, -P / 2 - r - 0.05, "Y") for x in (-L / 4, L / 4)]
    for (x, y, e) in js:
        sx, sy = (0.15, 3.0) if e == "X" else (3.0, 0.15)
        caixa("Janelas", (x, y, base + 3.6), (sx, sy, 2.6))
        fx, fy = (0.3, 3.6) if e == "X" else (3.6, 0.3)
        for dz in (-1.5, 1.5):
            caixa("Tabuas", (x, y, base + 3.6 + dz), (fx, fy, 0.3))
        caixa("Tabuas", (x, y, base + 3.6), (fx * (0.6 if e == "X" else 0.05) + (0.1 if e == "X" else 0), fy * (0.05 if e == "X" else 0.6) + (0 if e == "X" else 0.1), 2.6))
    # chaminé de pedra no lado -X
    if V["chamine"]:
        caixa("Pedra", (-L / 2 - 1.3, P / 5, (topo + alt + 2.5) / 2), (2.4, 3.0, topo + alt + 2.5))
        caixa("Pedra", (-L / 2 - 1.3, P / 5, topo + alt + 2.7), (2.8, 3.4, 0.5))
    # lanternas penduradas nos postes da varanda
    for k in range(V["lanternas"]):
        y = (-P / 2 - 0.6 + 0.6) if V["lanternas"] == 1 else -P / 2 + (k + 0.5) * P / V["lanternas"]
        x, z = L / 2 + vd - 0.3, base + 5.4
        caixa("Ferro", (x, y, z + 0.75), (0.7, 0.7, 0.12))
        caixa("Ferro", (x, y, z - 0.45), (0.6, 0.6, 0.1))
        for dx in (-0.28, 0.28):
            for dy in (-0.28, 0.28):
                caixa("Ferro", (x + dx, y + dy, z + 0.15), (0.06, 0.06, 1.1))
        cil("Luz", (x, y, z + 0.1), 0.2, 0.7, "Z", 6)
        cil("Ferro", (x, y, z + 1.3), 0.03, 1.0, "Z", 4)
    # placa acima da escada da varanda (texto "Lago da Névoa" vai num SurfaceGui no jogo)
    placa = None
    if nome == "lodge":
        pc = (L / 2 + vd + 0.35, 0, base + 6.0)
        caixa("Placa", pc, (0.25, 5.6, 1.3))
        placa = {"centro": [pc[0] + 0.13, pc[2], -pc[1]], "normal": [1, 0, 0], "tamanho": [5.6, 1.3]}

    objs = []
    for k, bm in bms.items():
        if not bm.verts:
            bm.free()
            continue
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        uv = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            n = f.normal
            a = max(range(3), key=lambda i: abs(n[i]))
            for lp in f.loops:
                c = lp.vert.co
                u, v = [(c.y, c.z), (c.x, c.z), (c.x, c.y)][a]
                lp[uv].uv = (u / 8, v / 8)
        me = bpy.data.meshes.new(k)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(k, me)
        cena.collection.objects.link(o)
        mat = bpy.data.materials.new("M_" + k)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*COR[k], 1)
        bsdf.inputs["Roughness"].default_value = 0.85
        if k == "Luz":
            bsdf.inputs["Emission Color"].default_value = (*COR[k], 1)
            bsdf.inputs["Emission Strength"].default_value = 4
        me.materials.append(mat)
        objs.append(o)
    tris = 0
    lo, hi = [1e9] * 3, [-1e9] * 3
    centros = {}
    for o in objs:
        o.data.calc_loop_triangles()
        tris += len(o.data.loop_triangles)
        vs = [v.co for v in o.data.vertices]
        a = [min(v[i] for v in vs) for i in range(3)]
        b = [max(v[i] for v in vs) for i in range(3)]
        lo, hi = [min(lo[i], a[i]) for i in range(3)], [max(hi[i], b[i]) for i in range(3)]
        c = [(a[i] + b[i]) / 2 for i in range(3)]
        centros[o.name] = [round(c[0], 3), round(c[2], 3), round(-c[1], 3)]  # Roblox (x, y, z)
        centros[o.name + "#tam"] = [round(b[0] - a[0], 3), round(b[2] - a[2], 3), round(b[1] - a[1], 3)]
    print("TRIS", nome, tris)
    assert tris <= V["alvo"], (nome, tris)
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, nome + ".glb"), export_format="GLB", export_yup=True)
    info = {"nome": nome, "tris": tris, "objetos": [o.name for o in objs], "cores": COR,
            "tamanho_roblox": [hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]],
            "origem": "chão (z = 0) no centro da planta das paredes; Roblox = (x, z, -y) do Blender; varanda em +X",
            "centros_roblox": {k: v for k, v in centros.items() if not k.endswith("#tam")},
            "tamanhos_roblox": {k[:-4]: v for k, v in centros.items() if k.endswith("#tam")},
            "placa": placa}
    json.dump(info, open(os.path.join(OUT, nome + "_info.json"), "w"), indent=1)
    if RENDER:
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cena.collection.objects.link(cam)
        d = L * 1.5
        cam.location = (d * 0.9, -d * 0.8, d * 0.55)
        cam.rotation_euler = (math.radians(68), 0, math.radians(48))
        cam.data.lens = 30
        cena.camera = cam
        luz = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
        luz.rotation_euler = (0.7, 0.2, 0.9)
        luz.data.energy = 3.5
        cena.collection.objects.link(luz)
        cena.world = bpy.data.worlds.new("w")
        cena.world.use_nodes = True
        cena.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.6, 0.65, 0.7, 1)
        cena.render.engine = "CYCLES"
        cena.cycles.samples = 24
        cena.cycles.device = "CPU"
        cena.cycles.use_denoising = False
        cena.render.resolution_x, cena.render.resolution_y = 1000, 640
        cena.render.filepath = os.path.join(RENDER, f"wild-regiao2-{nome}.png")
        bpy.ops.render.render(write_still=True)
    return info


for nome, V in VARIANTES.items():
    construir(nome, V)
