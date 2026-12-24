# estudio.py: hotel do jogo + monstro com as poses do jogo + personagens em bloco. Usado por previa.py e passes.py (Blender 4.5)
import sys, os, math, json, time
H = os.environ.get("ESTUDIO", "/tmp/estudio")
R = H + "/hotfix/roblox-faceless"
sys.path.insert(0, R + "/tools/modelagem"); sys.path.insert(0, H + "/trailer")
os.chdir(R)
import bpy, bmesh, numpy as np
from mathutils import Vector, Matrix
import foto_lugar as F, kit_previa as V, faceless_jogo as J
bl = F.bl
if not hasattr(bpy.types.Mesh, "use_auto_smooth"): bpy.types.Mesh.use_auto_smooth, bpy.types.Mesh.auto_smooth_angle = bpy.props.BoolProperty(), bpy.props.FloatProperty()  # saiu do Blender 4.1 em diante; as normais próprias bastam
D = F.le(H + "/lugar2/d.txt")
POSES = {}
for l in open(H + "/trailer/poses.txt"):
    c = l.split()
    if c and c[0] == "@S": POSES.setdefault(c[1], {})[int(c[2])] = dict(x=float(c[3]), y=float(c[4]), z=float(c[5]), yaw=float(c[6]), flor=float(c[7]), ossos={})
    elif c and c[0] == "@P": POSES[c[1]][int(c[2])]["ossos"][c[3]] = dict(r=[float(x) for x in c[4:7]], t=[float(x) for x in c[7:10]])


def abre(w, h, am, fios=4):
    F.cena(H + "/lugar2/d.txt", D, True, w, h, am, .9, fios)
    S = V.S; c = S.cycles
    c.use_denoising, c.denoiser, c.denoising_prefilter, c.denoising_quality = True, "OPENIMAGEDENOISE", "FAST", "BALANCED"
    c.use_adaptive_sampling = False; c.max_bounces, c.diffuse_bounces, c.glossy_bounces, c.transparent_max_bounces, c.transmission_bounces = 4, 2, 2, 8, 2
    c.sample_clamp_indirect, c.sample_clamp_direct, c.blur_glossy = 2.0, 0, 1.0
    S.render.film_transparent = False; S.render.use_persistent_data = True
    F.limpa_luzes(); S.world.cycles_visibility.camera = False
    return S


ARM = None
def monstro():
    global ARM
    if ARM: return ARM[0]
    arm, obs, rig = J.montar(R + "/assets/fonte/faceless_montagem")
    ARM = (arm, obs)
    return arm


def ele(cena, q, x, y, z, yaw):
    """Põe o monstro no quadro q da cena, com a origem em (x, y, z) do Roblox olhando para yaw (graus; 0 = -Z, 90 = -X)."""
    arm = monstro(); p = POSES[cena][min(q, max(POSES[cena]))]
    J.posar(arm, p["ossos"])
    a = math.radians(yaw); f = Vector((-math.sin(a), 0, -math.cos(a)))  # frente no Roblox
    pos = Vector((x, y, z)) + f * p["x"]
    arm.matrix_world = Matrix.Translation(bl((pos.x, pos.y + p["y"], pos.z))) @ Matrix.Rotation(a + math.radians(p["yaw"]), 4, "Z")
    for o in ARM[1]: o.hide_render = o.name.startswith("Faceless_Flor") and p["flor"] < .004
    bpy.context.view_layer.update()
    return arm


def face():
    """Centro do rosto dele agora, em coordenadas do Roblox."""
    arm = ARM[0]; b = arm.pose.bones["Head"]; p = arm.matrix_world @ (b.head + (b.tail - b.head) * .5); return Vector((p.x, p.z, -p.y))


def some():
    if ARM:
        for o in ARM[1]: o.hide_render = True


def cor(h): h = h.lstrip("#"); return tuple(V.linear(h)) if callable(getattr(V, "linear", None)) else tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
MT = {}
def tinta(h, rug=.75):
    if (h, rug) not in MT:
        m = bpy.data.materials.new("av_" + h); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*cor(h)[:3], 1); b.inputs["Roughness"].default_value = rug
        MT[(h, rug)] = m
    return MT[(h, rug)]


def caixa(pai, nome, tam, M, h, chanfro=.09, rug=.75):
    me = bpy.data.meshes.new(nome); b = bmesh.new(); bmesh.ops.create_cube(b, size=1)
    bmesh.ops.scale(b, vec=tam, verts=b.verts)
    bmesh.ops.bevel(b, geom=list(b.edges), offset=min(chanfro, min(tam) * .45), segments=3, profile=.5, affect="EDGES")
    for f in b.faces: f.smooth = True
    b.to_mesh(me); b.free(); me.materials.append(tinta(h, rug))
    o = bpy.data.objects.new(nome, me); V.S.collection.objects.link(o); o.parent = pai; o.matrix_local = M
    return o


def T3(x, y, z): return Matrix.Translation((x, y, z))
def RX(g): return Matrix.Rotation(math.radians(g), 4, "X")
def RY(g): return Matrix.Rotation(math.radians(g), 4, "Y")
def RZ(g): return Matrix.Rotation(math.radians(g), 4, "Z")


def boneco(nome, x, y, z, yaw, pele="E0B08C", blusa="3B5BA5", calca="2A2E3A", tenis="E8E8E8", cabelo=("curto", "2A1A12"), braco_d=0, braco_e=0, cabeca=(0, 0, 0), lanterna=False, passo=0):
    """Personagem em blocos (R15 simples): pés em (x, y, z), frente = yaw como no monstro. Blender local: +Y frente, x direita dele = +X."""
    raiz = bpy.data.objects.new(nome, None); V.S.collection.objects.link(raiz)
    raiz.matrix_world = Matrix.Translation(bl((x, y, z))) @ RZ(yaw)
    p = lambda n, t, M, c, ch=.09, r=.75: caixa(raiz, nome + "_" + n, t, M, c, ch, r)
    for s, l in ((-1, "E"), (1, "D")):
        g = passo * s
        M = T3(.5 * s, 0, 2.0) @ RX(-g)
        p("coxa" + l, (.96, .98, 1.02), M @ T3(0, 0, -.45), calca)
        M2 = M @ T3(0, 0, -.95) @ RX(max(0, g) * .9)
        p("canela" + l, (.92, .94, .92), M2 @ T3(0, 0, -.38), calca)
        p("pe" + l, (.98, 1.16, .32), M2 @ T3(0, .08, -.90), tenis, .1)
        b = braco_d if s > 0 else braco_e
        A = T3(1.48 * s, 0, 3.86) @ RY(-4 * s) @ RX(b * .45 - g * .8)
        p("braco" + l, (.92, .92, 1.05), A @ T3(0, 0, -.42), blusa)
        A2 = A @ T3(0, 0, -.92) @ RX(b * .55 + 8)
        p("ante" + l, (.86, .86, .88), A2 @ T3(0, 0, -.36), blusa)
        p("mao" + l, (.80, .80, .36), A2 @ T3(0, 0, -.92), pele, .12)
        if lanterna and s > 0:
            L = A2 @ T3(0, .0, -1.05) @ RX(-90 + (90 - b))
            o = p("lant", (.26, .26, 1.0), A2 @ T3(0, .05, -1.25), "1C1C20", .06, .35)
    p("quadril", (1.94, .98, .50), T3(0, 0, 2.18), calca, .1)
    p("tronco", (1.98, 1.02, 1.62), T3(0, 0, 3.18), blusa, .14)
    p("gola", (.80, .80, .18), T3(0, 0, 4.02), pele, .08)
    C = T3(0, 0, 4.06) @ RZ(cabeca[0]) @ RX(cabeca[1]) @ RY(cabeca[2])
    p("cabeca", (1.18, 1.18, 1.18), C @ T3(0, 0, .60), pele, .34)
    tipo, hc = cabelo
    if tipo == "curto":
        p("cab1", (1.30, 1.28, .55), C @ T3(0, -.03, 1.05), hc, .24); p("cab2", (1.30, .60, .85), C @ T3(0, -.40, .74), hc, .24)
    elif tipo == "longo":
        p("cab1", (1.32, 1.30, .55), C @ T3(0, -.03, 1.05), hc, .24); p("cab2", (1.34, .55, 1.75), C @ T3(0, -.46, .30), hc, .22)
    elif tipo == "bone":
        p("cab1", (1.28, 1.26, .50), C @ T3(0, 0, 1.04), hc, .22); p("aba", (1.05, .75, .10), C @ T3(0, .82, .90), hc, .05); p("cab2", (1.24, .50, .60), C @ T3(0, -.42, .66), "2A1A12", .2)
    elif tipo == "rabo":
        p("cab1", (1.30, 1.28, .55), C @ T3(0, -.03, 1.05), hc, .24); p("cab2", (1.28, .52, .80), C @ T3(0, -.42, .74), hc, .22); p("rabo", (.42, .42, 1.25), C @ T3(0, -.86, .48) @ RX(-14), hc, .18)
    return raiz


TURMA = [dict(pele="E3B48F", blusa="B23A34", calca="26304A", cabelo=("curto", "3A2416")), dict(pele="8A5A3C", blusa="E6C14A", calca="33363D", cabelo=("bone", "2F6F5E")),
         dict(pele="F0C9A6", blusa="4B7BC8", calca="2B2B33", cabelo=("rabo", "6E3B1E")), dict(pele="B97F56", blusa="6F9A58", calca="3A3342", cabelo=("longo", "17120F"))]


def grupos(*g):
    v = V.S.view_layers[0]
    while len(v.lightgroups): v.lightgroups.remove(v.lightgroups[0]) if hasattr(v.lightgroups, "remove") else None
    for x in g:
        if x not in [l.name for l in v.lightgroups]: v.lightgroups.add(name=x)


def luz(grupo, tipo, p, forca, cor=(1, .72, .42), alvo=None, raio=.3, ang=60, macio=.35, tam=None):
    o = V.luz(tipo, bl(p), forca, cor, bl(alvo) if alvo else None, raio, ang, tam) if tam else V.luz(tipo, bl(p), forca, cor, bl(alvo) if alvo else None, raio, ang)
    o.visible_camera = False; o.lightgroup = grupo
    if tipo == "SPOT": o.data.spot_blend = macio
    return o


def do_jogo(sala, grupo, filtro=None, k=1.0):
    """Lâmpadas do próprio jogo naquela sala. grupo = nome ou fn(posição) -> nome | None."""
    n = 0
    for tipo, pos, dir_, c, brilho, alc, ang, circ, s, falha, peca in D["L"]:
        if s != sala or circ == "farol": continue
        q = tuple(map(float, pos.split()))
        if circ == "emergencia" and not (filtro == "emerg") or circ != "emergencia" and filtro == "emerg": continue
        g = grupo(q) if callable(grupo) else grupo
        if not g: continue
        alc, brilho = float(alc), float(brilho); dd = tuple(map(float, dir_.split()))
        sp = tipo == "SpotLight"
        o = luz(g, "SPOT" if sp else "POINT", tuple(a + b * .3 for a, b in zip(q, dd)), .9 * brilho * alc * alc * k, V.linear(c), tuple(a + b * 10 for a, b in zip(q, dd)) if sp else None, .35, float(ang) or 60)
        for m in vidros(q): m.lightgroup = g
        n += 1
    return n


VID = None
def vidros(q):
    global VID
    if VID is None: VID = [(o, o.matrix_world @ (sum((Vector(c) for c in o.bound_box), Vector()) / 8)) for o in bpy.data.objects if o.type == "MESH" and o.material_slots and o.material_slots[0].material and o.material_slots[0].material.name.startswith("luz")]
    p = bl(q)
    return [o for o, c in VID if (c - p).length < 2.6]


def camera(p, t, fov=62, giro=0):
    V.camera(bl(p), bl(t), 24); c = V.S.camera; c.data.sensor_fit, c.data.angle, c.data.clip_start = "VERTICAL", math.radians(fov), .05
    bpy.context.view_layer.update()
    if giro: c.matrix_world = c.matrix_world @ RZ(giro)
    return c


def longe(p, raio, ym=None, yM=None):
    """Tira da conta o que está longe da câmera (mais rápido)."""
    P = bl(p)
    for o in bpy.data.objects:
        if o.type != "MESH" or o.name.startswith("Faceless_") or o.parent: continue
        c = o.matrix_world @ (sum((Vector(k) for k in o.bound_box), Vector()) / 8); r = max(o.dimensions) / 2
        o.hide_render = (c - P).length - r > raio or (ym is not None and (c.z + r < ym or c.z - r > yM))


def acha(nome): return [o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith(nome)]
