"""capa_cena.py — cenas da capa e das miniaturas, com os modelos de verdade do jogo (Blender/Cycles).
blender -b --python marketing/capa_cena.py -- <cena> saida.png [--tam 960x540] [--am 32] [--passe cor|nevoa]
Cenas: icone (quadrado), fuga (16:9), posto (16:9), dentro (16:9). marketing/capa_final.py junta névoa, brilho, chuva e nome. Story: LASTBUS-PAGINA"""
import math
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(AQUI, "../tools/mapa"), os.path.join(AQUI, "../tools/modelagem")]
a = sys.argv[sys.argv.index("--") + 1:]
sys.argv = [sys.argv[0], "--", "x"]
import bmesh  # noqa: E402
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
import kit_base as K  # noqa: E402
import previa as V  # noqa: E402
import regiao1 as M1  # noqa: E402

TRAB = os.environ.get("CAPA_TRAB", "/tmp/capa")
op = lambda n, d: a[a.index(n) + 1] if n in a else d
CENA, SAIDA = a[0], a[1]
W, H = map(int, op("--tam", "960x540").split("x"))
PASSE = op("--passe", "cor")


# ---------- céu de supercélula: faixa quente no horizonte, nuvem escura em cima
def ceu(quente, lado, forca=1.0):
    t = V.S.world.node_tree
    n, l = t.nodes, t.links
    n.clear()
    co = n.new("ShaderNodeTexCoord")
    sp = n.new("ShaderNodeSeparateXYZ")
    l.new(co.outputs["Generated"], sp.inputs[0])
    r = n.new("ShaderNodeValToRGB")
    e = r.color_ramp.elements
    base = [(.0, (1.0, .46, .16)), (.055, (.95, .40, .17)), (.13, (.50, .27, .22)), (.24, (.17, .17, .21)), (.45, (.075, .09, .12)), (1.0, (.03, .036, .05))]
    frio = [(.0, (.36, .33, .34)), (.055, (.27, .27, .30)), (.13, (.19, .20, .24)), (.24, (.12, .135, .17)), (.45, (.07, .083, .11)), (1.0, (.03, .036, .05))]
    e[0].position, e[1].position = 0, 1
    r2 = n.new("ShaderNodeValToRGB")
    for rr, cs in ((r, base), (r2, frio)):
        el = rr.color_ramp.elements
        el[0].position, el[0].color = cs[0][0], (*cs[0][1], 1)
        el[1].position, el[1].color = cs[-1][0], (*cs[-1][1], 1)
        for p, c in cs[1:-1]:
            q = el.new(p)
            q.color = (*c, 1)
        l.new(sp.outputs["Z"], rr.inputs[0])
    # o lado do pôr do sol
    dt = n.new("ShaderNodeVectorMath")
    dt.operation = "DOT_PRODUCT"
    dt.inputs[1].default_value = Vector(lado).normalized()
    l.new(co.outputs["Generated"], dt.inputs[0])
    mp = n.new("ShaderNodeMapRange")
    mp.inputs["From Min"].default_value, mp.inputs["From Max"].default_value = quente
    l.new(dt.outputs["Value"], mp.inputs["Value"])
    mx = n.new("ShaderNodeMixRGB")
    l.new(mp.outputs[0], mx.inputs[0])
    l.new(r2.outputs[0], mx.inputs[1])
    l.new(r.outputs[0], mx.inputs[2])
    # nuvens rasgadas
    m = n.new("ShaderNodeMapping")
    m.inputs["Scale"].default_value = (1.4, 1.4, 5.5)
    l.new(co.outputs["Generated"], m.inputs[0])
    z = n.new("ShaderNodeTexNoise")
    z.inputs["Scale"].default_value, z.inputs["Detail"].default_value, z.inputs["Roughness"].default_value, z.inputs["Distortion"].default_value = 2.6, 9, .62, .7
    l.new(m.outputs[0], z.inputs["Vector"])
    zr = n.new("ShaderNodeMapRange")
    zr.inputs["From Min"].default_value, zr.inputs["From Max"].default_value, zr.inputs["To Min"].default_value, zr.inputs["To Max"].default_value = .33, .68, .42, 1.5
    l.new(z.outputs[0], zr.inputs["Value"])
    mu = n.new("ShaderNodeMixRGB")
    mu.blend_type = "MULTIPLY"
    mu.inputs[0].default_value = 1
    l.new(mx.outputs[0], mu.inputs[1])
    l.new(zr.outputs[0], mu.inputs[2])
    b = n.new("ShaderNodeBackground")
    b.inputs[1].default_value = forca
    l.new(mu.outputs[0], b.inputs[0])
    o = n.new("ShaderNodeOutputWorld")
    l.new(b.outputs[0], o.inputs[0])


# ---------- gente: bonecos de blocos arredondados, desenhados para a capa
def mat(nome, cor, rug=.7, emite=0, img=None):
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*V.linear(cor.lstrip("#")), 1)
    b.inputs["Roughness"].default_value = rug
    if emite:
        b.inputs["Emission Color"].default_value = (*V.linear(cor.lstrip("#")), 1)
        b.inputs["Emission Strength"].default_value = emite
    if img:
        t = n.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(img, check_existing=True)
        t.extension = "CLIP"
        l.new(t.outputs[0], b.inputs["Base Color"])
        l.new(t.outputs[1], b.inputs["Alpha"])
    return m


def malha(nome, bm, m, pai, liso=True):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    if liso:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    o = bpy.data.objects.new(nome, me)
    V.S.collection.objects.link(o)
    o.parent = pai
    return o


def bloco(sx, sy, sz, r, m, pai, M=Matrix(), topo=1.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = topo if v.co.z > 0 else 1
        v.co = Vector((v.co.x * sx * k, v.co.y * sy * k, v.co.z * sz))
    bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=r, segments=4, profile=.5, affect="EDGES")
    o = malha("b", bm, m, pai)
    o.matrix_local = M
    return o


def torno(perfil, m, pai, M=Matrix(), seg=32, a0=0, a1=2 * math.pi):
    bm = bmesh.new()
    L = []
    cheio = abs(a1 - a0 - 2 * math.pi) < 1e-6
    n = seg if cheio else seg + 1
    for r, z in perfil:
        L.append([bm.verts.new((r * math.sin(a0 + (a1 - a0) * i / seg), r * math.cos(a0 + (a1 - a0) * i / seg), z)) for i in range(n)])
    for A, B in zip(L, L[1:]):
        for i in range(seg):
            j = (i + 1) % n
            try:
                bm.faces.new((A[i], A[j], B[j], B[i]))
            except ValueError:
                pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = malha("t", bm, m, pai)
    o.matrix_local = M
    return o


def rx(g): return Matrix.Rotation(math.radians(g), 4, "X")
def ry(g): return Matrix.Rotation(math.radians(g), 4, "Y")
def rz(g): return Matrix.Rotation(math.radians(g), 4, "Z")
def tr(x, y, z): return Matrix.Translation((x, y, z))


def mira(orig, alvo, comp):
    """Matriz com -Z apontando de orig para alvo (membro pendurado) e o ponto de chegada a `comp`."""
    d = (Vector(alvo) - Vector(orig)).normalized()
    q = (-d).to_track_quat("Z", "Y").to_matrix().to_4x4()
    return tr(*orig) @ q, Vector(orig) + d * comp


def membro(pai, om, meio, fim, larg, m_a, m_b, ponta=None, r=.16):
    """dois blocos encaixados (braço ou perna): ombro -> cotovelo -> mão."""
    om, meio, fim = map(Vector, (om, meio, fim))
    for p, q, m, folga in ((om, meio, m_a, .14), (meio, fim, m_b, .14)):
        c = (q - p).length
        M, _ = mira(p, q, c)
        bloco(larg, larg, c + folga * 2, r, m, pai, M @ tr(0, 0, -c / 2))
    if ponta:
        M, _ = mira(meio, fim, 1)
        c = (fim - meio).length
        bloco(larg * .98, larg * .98, .42, .15, ponta, pai, M @ tr(0, 0, -c - .1))


def cotovelo(om, mao, L1, L2, dobra):
    """ponto do meio de um membro de dois ossos; `dobra` = direção para onde o cotovelo/joelho aponta."""
    om, mao, dobra = Vector(om), Vector(mao), Vector(dobra)
    d = mao - om
    c = min(d.length, (L1 + L2) * .999)
    u = d.normalized()
    x = (L1 ** 2 - L2 ** 2 + c * c) / (2 * c)
    h = math.sqrt(max(0, L1 ** 2 - x * x))
    lado = (dobra - u * dobra.dot(u)).normalized()
    return om + u * x + lado * h, om + u * c


def boneco(M, pele, camisa, calca, tenis, rosto, cabelo, bd, be, pd, pe, cab=Matrix(), tronco=Matrix(), mochila=None, estampa=None):
    """M = base (origem no quadril). bd/be = (mão, dobra); pd/pe = (pé, dobra), tudo no espaço do quadril. +Y é a frente."""
    raiz = bpy.data.objects.new("gente", None)
    V.S.collection.objects.link(raiz)
    raiz.matrix_world = M
    mp, mc, mk, mt = mat("pele" + pele, pele, .55), mat("cam" + camisa, camisa, .85), mat("cal" + calca, calca, .8), mat("ten" + tenis, tenis, .5)
    T = bpy.data.objects.new("tronco", None)
    V.S.collection.objects.link(T)
    T.parent = raiz
    T.matrix_local = tronco
    bloco(2.0, 1.0, .5, .14, mk, raiz, tr(0, 0, .12))
    bloco(2.0, 1.02, 1.7, .20, mc, T, tr(0, 0, 1.12), topo=.98)
    if estampa:
        bloco(2.03, 1.05, .34, .06, mat("est" + estampa, estampa, .8), T, tr(0, 0, 1.18))
    if mochila:
        bloco(1.45, .75, 1.5, .24, mat("moc" + mochila, mochila, .8), T, tr(0, -.82, 1.2))
        bloco(1.05, .32, .62, .12, mat("moc2", "#2E2B28", .8), T, tr(0, -1.28, .95))
        for s in (-1, 1):
            bloco(.22, 1.14, 1.35, .06, mat("moc2", "#2E2B28", .8), T, tr(s * .62, -.02, 1.32))
    # cabeça de cilindro arredondado
    C = bpy.data.objects.new("cabeca", None)
    V.S.collection.objects.link(C)
    C.parent = T
    C.matrix_local = tr(0, 0, 1.98) @ cab
    pf = [(0, 0)] + [(.62 - .20 + .20 * math.sin(t), .20 - .20 * math.cos(t)) for t in np.linspace(0, math.pi / 2, 6)] + \
         [(.62 - .22 + .22 * math.cos(t), .98 + .22 * math.sin(t)) for t in np.linspace(0, math.pi / 2, 6)] + [(0, 1.20)]
    torno(pf, mp, C)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    n, k = 12, math.radians(62)
    L = [[bm.verts.new((.632 * math.sin(t), .632 * math.cos(t), z)) for t in np.linspace(-k, k, n + 1)] for z in (.10, 1.10)]
    for i in range(n):
        f = bm.faces.new((L[0][i + 1], L[0][i], L[1][i], L[1][i + 1]))
        for lp, q in zip(f.loops, ((i + 1, 0), (i, 0), (i, 1), (i + 1, 1))):
            lp[uv].uv = (1 - q[0] / n, q[1])
    malha("rosto", bm, mat("rosto" + rosto, "#ffffff", .5, img=f"{TRAB}/rosto_{rosto}.png"), C)
    cabelo(C)
    mundo = lambda s, z: tronco @ Vector((s * 1.46, 0, z))
    for s, (mao, dob) in ((1, bd), (-1, be)):
        om = mundo(s, 1.68)
        c, m = cotovelo(om, mao, 1.0, .95, dob)
        membro(raiz, om, c, m, .92, mc, mp, None)
    for s, (pes, dob) in ((1, pd), (-1, pe)):
        q = Vector((s * .5, 0, .02))
        c, m = cotovelo(q, pes, .98, .98, dob)
        membro(raiz, q, c, m, .94, mk, mk, mt)
    return raiz


def cab_curto(cor):
    def f(C):
        m = mat("cab" + cor, cor, .6)
        rnd = random.Random(4)
        torno([(.66, .62), (.69, .86), (.66, 1.10), (.52, 1.27), (.25, 1.35), (0, 1.37)], m, C, seg=28)
        for i in range(26):
            t = rnd.uniform(0, 2 * math.pi)
            r = rnd.uniform(.1, .55)
            bloco(.26, .26, .30, .08, m, C, tr(r * math.sin(t), r * math.cos(t) + .02, 1.22 + (.55 - r) * .25) @ rx(rnd.uniform(-40, 20)) @ rz(rnd.uniform(0, 90)))
        for t in np.linspace(-1.05, 1.05, 7):
            bloco(.22, .16, .30, .06, m, C, tr(.60 * math.sin(t), .60 * math.cos(t), 1.07) @ rz(-math.degrees(t)) @ rx(12) @ ry(rnd.uniform(-18, 18)))
    return f


def cab_rabo(cor, elastico="#E4572E"):
    def f(C):
        m = mat("cab" + cor, cor, .55)
        torno([(.67, .30), (.70, .60), (.70, .92), (.64, 1.14), (.48, 1.29), (.22, 1.36), (0, 1.37)], m, C, seg=28, a0=math.radians(68), a1=math.radians(292))
        torno([(.69, .90), (.665, 1.10), (.50, 1.28), (.22, 1.36), (0, 1.37)], m, C, seg=28)
        for t in np.linspace(-.95, .95, 6):
            bloco(.27, .15, .26, .07, m, C, tr(.62 * math.sin(t), .62 * math.cos(t), 1.0) @ rz(-math.degrees(t)) @ ry(20))
        bloco(.34, .30, .34, .1, mat("elas", elastico, .5), C, tr(0, -.72, 1.05))
        for i, (y, z, s, g) in enumerate(((-.98, 1.02, .46, 30), (-1.30, .98, .44, 62), (-1.62, .98, .38, 80), (-1.90, 1.02, .28, 96))):
            bloco(s, s, .52, .13, m, C, tr(.05 * i, y, z) @ rx(g))
    return f


def bone(cor, aba=None, tras=False):
    def f(C):
        m, m2 = mat("bon" + cor, cor, .75), mat("aba" + (aba or cor), aba or cor, .7)
        torno([(.67, .80), (.69, .95), (.66, 1.12), (.52, 1.28), (.26, 1.36), (0, 1.38)], m, C, seg=28)
        torno([(.655, .52), (.66, .82)], mat("cabbone", "#2B1D14", .6), C, seg=28, a0=math.radians(75), a1=math.radians(285))
        s = -1 if tras else 1
        bloco(.95, .72, .12, .055, m2, C, tr(0, s * .82, .90) @ rx(-10 * s))
        bloco(.16, .16, .1, .04, m2, C, tr(0, 0, 1.38))
    return f


# ---------- luzes e efeitos
def raio(p0, p1, galhos, esp, sem, pot):
    """relâmpago de verdade: tubo quebrado que emite luz."""
    r = random.Random(sem)
    m = mat("raio", "#DDE8FF", 1, 60)
    def linha(A, B, e, prof):
        P = [Vector(A)]
        n = 13
        for i in range(1, n):
            t = i / n
            P.append(Vector(A).lerp(Vector(B), t) + Vector((r.gauss(0, 1), 0, r.gauss(0, .5))) * (Vector(B) - Vector(A)).length * .035)
        P.append(Vector(B))
        cv = bpy.data.curves.new("raio", "CURVE")
        cv.dimensions, cv.bevel_depth, cv.bevel_resolution = "3D", e, 1
        s = cv.splines.new("POLY")
        s.points.add(len(P) - 1)
        for q, v in zip(s.points, P):
            q.co = (*v, 1)
            q.radius = 1
        cv.materials.append(m)
        V.S.collection.objects.link(bpy.data.objects.new("raio", cv))
        if prof:
            for _ in range(galhos):
                i = r.randrange(3, n - 2)
                d = (Vector(B) - Vector(A)) * r.uniform(.16, .32)
                linha(P[i], P[i] + d + Vector((r.choice((-1, 1)) * abs(d.z) * r.uniform(.35, .8), 0, 0)), e * .45, prof - 1)
    linha(p0, p1, esp, 1)
    V.luz("POINT", tuple(Vector(p0).lerp(Vector(p1), .25)), pot, (.75, .84, 1), tam=30)


def detritos(centro, raio_xy, zs, n, sem, escala=(1, 1), vazio=None):
    r = random.Random(sem)
    for i in range(n):
        k = r.choice(("destroco_telha", "destroco_tabua", "destroco_chapa", "destroco_tabua", "destroco_telha"))
        p = Vector((centro[0] + r.uniform(-1, 1) * raio_xy[0], centro[1] + r.uniform(-1, 1) * raio_xy[1], r.uniform(*zs)))
        if vazio and vazio(p):
            continue
        o = V.poe(k, *p)
        o.rotation_euler = [r.uniform(0, 6.28) for _ in range(3)]
        o.scale = [r.uniform(*escala)] * 3


def letreiro(raiz_uv, texto_png):
    u, v = raiz_uv
    me = bpy.data.meshes.new("led")
    me.from_pydata([(u + 4.45, v + 22.90, 11.03), (u - 4.45, v + 22.90, 11.03), (u - 4.45, v + 22.88, 11.99), (u + 4.45, v + 22.88, 11.99)], [], [(0, 1, 2, 3)])
    l = me.uv_layers.new()
    for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
        l.data[i].uv = q
    m = bpy.data.materials.new("ledm")
    m.use_nodes = True
    n, lk = m.node_tree.nodes, m.node_tree.links
    t = n.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(texto_png)
    b = n["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0, 0, 0, 1)
    lk.new(t.outputs[0], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 5
    me.materials.append(m)
    V.S.collection.objects.link(bpy.data.objects.new("led", me))


BUS = ("onibus_casco", "onibus_dentro", "onibus_bancos", "onibus_cabine", "onibus_cozinha", "onibus_bancada", "onibus_enfermaria", "onibus_estoque")


def onibus(u, v, giro=0, roda=18):
    for k in BUS:
        V.poe(k, u, v, 0, giro)
    for x in (5.75, -5.75):
        for y in (12.6, -11.4):
            i, j = M1.gira(x, y, giro)
            o = V.poe("onibus_roda", u + i, v + j, 1.75, giro + (0 if x > 0 else 180))
            if y > 0:
                o.rotation_euler.z += math.radians(roda)


class Pontos(dict):
    def get(s, k, d=None):
        if k not in s:
            r = {}
            for n, c, g in K.constroi(k).pts:
                r.setdefault(n, []).append((*c, g))
            s[k] = r
        return s[k]


def cidade(cam, alvo, raio, sem=(), semente=3, tira=None):
    M, _, _ = M1.monta(Pontos())
    r = random.Random(semente)
    d = [alvo[0] - cam[0], alvo[1] - cam[1]]
    n = max(1e-6, math.hypot(*d))
    def ve(u, v, folga):
        x, y = u - cam[0], v - cam[1]
        return x * x + y * y < (raio + folga) ** 2 and (x * d[0] + y * d[1]) / n > -folga
    for q in M.P:
        f = 340 if q["k"].startswith(("morro", "mercado")) else 90
        if not q["k"].startswith(sem) and ve(q["u"], q["v"], f + (700 if q["k"].startswith(("morro", "serra")) else 0)) and not (tira and tira(q)):
            V.poe(q["k"], q["u"], q["v"], q["z"], q["g"])
    for q in M.lotes:
        k = r.choice(M1.LOTES[q["w"]])
        if ve(q["u"], q["v"], 60):
            V.poe(k, q["u"], q["v"], .5, q["g"])
    V.chao("terra", 5000)


def tornado(u, v, esc=1.0, giro=0, teto=True, dz=0):
    o = V.poe("tornado", u, v, dz, giro)
    o.scale = (esc,) * 3
    if teto:
        t = V.poe("nuvem_teto", u, v, dz, giro)
        t.scale = (esc,) * 3


# ---------- cenas
def fuga(quadrado):
    bu, bv = 9, 560
    cam = (bu + (15.5 if quadrado else 20), bv + (45 if quadrado else 48), 2.7 if quadrado else 3.2)
    alvo = (bu + (2.6 if quadrado else -4), bv + 6, 14.6 if quadrado else 11.9)
    ceu((-.35, .75), (.75, -.65, 0), 1.0)
    V.luz("SUN", (26, 120, 46), 4.2, (1, .80, .58), (0, 0, 0), 2)           # sol baixo atrás da câmera, pelo vão da avenida
    V.luz("SUN", (-20, -120, 40), 2.6, (1, .50, .22), (0, 0, 0), 3)         # contraluz do pôr do sol
    cidade(cam, alvo, 420, sem=("arvore_caida",), tira=lambda q: abs(q["u"]) < 26 and bv - 60 < q["v"] < bv + 60 and q["k"].startswith(("carro", "caminhao", "galhos", "entulho")))
    onibus(bu, bv)
    letreiro((bu, bv), f"{TRAB}/led.png")
    tornado(bu - (112 if not quadrado else 84), bv - (400 if not quadrado else 440), .92, 20)
    # faróis
    for s in (-1, 1):
        V.luz("SPOT", (bu + s * 4.3, bv + 23.9, 3.14), 26000, (1, .88, .66), (bu + s * 6, bv + 70, 0), tam=.3, ang=64)
    V.luz("POINT", (bu, bv + 10, 9.6), 900, (1, .82, .55), tam=1.5)
    V.luz("POINT", (bu + 3.5, bv + 18.6, 8.6), 700, (1, .84, .58), tam=.8)
    # quem dirige, quem estende a mão na porta e quem vem correndo com o galão
    Q = tr(bu - 3.7, bv + 17.9, 5.55)
    boneco(Q, "#8D5A3A", "#2F6E78", "#2B3240", "#1D1D1F", "susto", bone("#E0A126", "#8E5A12"), ((.75, 1.75, 1.55), (1, -.4, -1)), ((-.75, 1.75, 1.55), (-1, -.4, -1)), ((.6, 1.5, -.75), (0, 1, 1)), ((-.6, 1.5, -.75), (0, 1, 1)), cab=rz(-10))
    P = tr(bu + 6.3, bv + 18.5, 5.05) @ rz(-72) @ rx(-20)
    maoP = Vector((1.75, 1.80, .75))
    boneco(P, "#C98F63", "#E4572E", "#34507A", "#EDE6D6", "grito", cab_rabo("#3A2216"), (maoP, (.5, -.3, -1)), ((-2.35, -.95, 2.75), (-1, -.8, -.2)), ((.62, .35, -1.90), (0, 1, 0)), ((-.62, -.55, -1.85), (0, 1, 0)), cab=rz(8) @ rx(10), estampa="#F4D9A8")
    giroR = rz(10) @ rx(-12)
    maoR = Vector((-2.45, 1.05, 2.45))
    alvoR = P @ maoP + Vector((.75, .15, -.25))
    baseR = alvoR - giroR @ maoR
    baseR.z = 2.35
    R = tr(*baseR) @ giroR
    print("corredor", tuple(baseR - Vector((bu, bv, 0))), "mãos", P @ maoP, R @ maoR)
    boneco(R, "#E3B088", "#F2B632", "#3E5A46", "#D8433A", "corre", cab_curto("#23180F"), ((2.05, -.35, -.18), (.7, -1, 0)), (maoR, (-.3, -.2, -1)), ((.58, 1.35, -1.15), (0, 1, .4)), ((-.55, -1.45, -1.25), (0, 1, -.2)), cab=rz(-12) @ rx(16), mochila="#3F7F6B", estampa="#2F6E78")
    g = V.poe("item_galao", 0, 0, 0)
    g.matrix_world = R @ tr(2.1, -.4, -2.35) @ rz(82) @ rx(6)
    # passageiros nas janelas
    for i, (y, c, cb, rs) in enumerate(((10.4, "#6B3F28", cab_curto("#15100C"), "susto"), (6.2, "#EBC19E", cab_rabo("#C98A2C", "#2F6E78"), "grito"), (2.0, "#B57A4F", bone("#B53A34"), "susto"))):
        boneco(tr(bu + 3.9, bv + y, 5.5) @ rz(-62), c, ("#4C6FA5", "#7A4E8F", "#4F8A54")[i], "#2B2F38", "#1D1D1F", rs, cb, ((.8, 1.15, 2.1), (1, 0, -1)), ((-.8, 1.15, 2.1), (-1, 0, -1)), ((.5, 1.4, -.5), (0, 1, 1)), ((-.5, 1.4, -.5), (0, 1, 1)))
        V.luz("POINT", (bu + 1.5, bv + y + 2, 9.9), 260, (1, .82, .56), tam=.5)
    # luz de estúdio do lado da câmera: é ela que mostra os rostos
    d = Vector((bu + 11, bv + 18, 5))
    V.luz("AREA", (bu + 27, bv + 47, 13), 5200, (1, .86, .68), tuple(d), tam=9)
    # ar cheio de coisas; a Mimosa passa
    va = V.poe("vaca", bu - (9 if quadrado else 16), bv - 8, 20.5 if quadrado else 18)
    va.rotation_euler = (math.radians(24), math.radians(-22), math.radians(-38))
    va.scale = (1.15,) * 3
    livre = lambda p: abs(p.x - bu) < 20 and p.y > bv - 40 and p.z < 26
    detritos((bu - 40, bv - 120), (150, 90), (14, 120), 60, 5, (.8, 1.7), livre)
    detritos((bu - 90, bv - 380), (190, 60), (10, 260), 90, 8, (1.6, 3.6))
    detritos((bu - 14, bv + 20), (12, 14), (15, 24), 4, 21, (.3, .5))
    r = random.Random(2)
    for i in range(9):
        V.poe(f"poca_{'abcd'[i % 4]}", bu + r.uniform(-24, 18), bv + 16 + r.uniform(0, 34), .062, r.uniform(0, 360))
    raio((bu + (60 if quadrado else 74), bv - 640, 470), (bu + (96 if quadrado else 128), bv - 640, 8), 3, 1.7, 11, 3e6)
    V.camera(cam, alvo, 25.5 if quadrado else 23.5)


def pessoa(M, pele, camisa, calca, rosto, cabelo, mao_d, mao_e, pe_d=((.5, .1, -1.92), (0, 1, 0)), pe_e=((-.5, -.1, -1.92), (0, 1, 0)), **k):
    return boneco(M, pele, camisa, calca, "#2A2A2C", rosto, cabelo, mao_d, mao_e, pe_d, pe_e, **k)


def posto():
    bu, bv = -175.55, 1806.45
    cam, alvo = (bu - 19, bv + 66, 4.2), (bu + 11, bv + 4, 12.5)
    ceu((-.35, .75), (.75, -.65, 0), 1.0)
    V.luz("SUN", (-40, 120, 40), 3.4, (1, .78, .55), (0, 0, 0), 2)
    V.luz("SUN", (40, -120, 36), 2.4, (1, .50, .22), (0, 0, 0), 3)
    cidade(cam, alvo, 330, sem=("arvore_caida",))
    onibus(bu, bv, roda=0)
    letreiro((bu, bv), f"{TRAB}/led.png")
    tornado(bu + 46, bv - 500, .92, 20)
    raio((bu - 86, bv - 640, 440), (bu - 112, bv - 640, 8), 3, 1.6, 7, 3e6)
    for s in (-1, 1):
        V.luz("SPOT", (bu + s * 4.3, bv + 23.9, 3.14), 22000, (1, .88, .66), (bu + s * 6, bv + 70, 0), tam=.3, ang=64)
    V.luz("POINT", (bu, bv + 10, 9.6), 900, (1, .82, .55), tam=1.5)
    for x in (-10, 8, 26):
        V.luz("AREA", (bu + 6 + x, bv + 4, 16.6), 1500, (.86, .95, 1), (bu + 6 + x, bv + 4, 0), tam=6)
    # um enche, um carrega, um vigia o céu
    A = tr(bu + 10.4, bv + 1.5, 2.6) @ rz(-150)
    pessoa(A, "#C98F63", "#E4572E", "#34507A", "susto", cab_rabo("#3A2216"), ((1.6, 1.75, 1.0), (1, 0, -1)), ((-1.4, 1.6, 1.3), (-1, 0, -1)), estampa="#F4D9A8", cab=rz(-50))
    B = tr(bu + 8.6, bv + 21, 2.05) @ rz(158) @ rx(-10)
    pessoa(B, "#E3B088", "#F2B632", "#3E5A46", "corre", cab_curto("#23180F"), ((1.9, -.2, -.2), (.6, -1, 0)), ((-2.0, 1.3, .9), (-1, -.4, -.4)), ((.55, 1.2, -1.3), (0, 1, .4)), ((-.55, -1.3, -1.3), (0, 1, -.2)), mochila="#3F7F6B", estampa="#2F6E78", cab=rz(150))
    V.camera(cam, alvo, 27)


def dentro():
    """de dentro do ônibus, olhando do fundo para a frente: cada um na sua profissão."""
    bu, bv = 9, 560
    cam, alvo = (bu + .5, bv - 18.6, 9.7), (bu - .1, bv + 2, 6.7)
    ceu((-.35, .75), (.75, -.65, 0), 1.6)
    V.luz("SUN", (90, 40, 34), 4.6, (1, .56, .26), (0, 0, 0), 2)
    cidade(cam, (cam[0], cam[1] + 90, 6), 330)
    onibus(bu, bv)
    for y in (14, 6, -1, -8, -15):
        V.luz("AREA", (bu, bv + y, 10.8), 420, (1, .90, .72), (bu, bv + y, 0), tam=2.4)
    piso = 3.9 + 2.0
    # cozinha: mexe a panela e olha para a turma
    pessoa(tr(bu - 2.5, bv - 4.6, piso) @ rz(84), "#8D5A3A", "#F4EFE4", "#2F6E78", "feliz", bone("#F4EFE4", "#F4EFE4"), ((1.35, 1.8, 1.2), (1, 0, -1)), ((-1.5, 1.7, 1.0), (-1, 0, -1)), cab=rz(100), estampa="#E4572E")
    # enfermaria: cuida de quem está na maca
    pessoa(tr(bu + 2.5, bv - 9.0, piso) @ rz(-88), "#EBC19E", "#FFFFFF", "#4C6FA5", "feliz", cab_rabo("#C98A2C", "#2F6E78"), ((1.5, 1.75, .9), (1, 0, -1)), ((-1.3, 1.8, 1.1), (-1, 0, -1)), cab=rz(-84), estampa="#D8433A")
    pessoa(tr(bu + 5.0, bv - 10.4, 7.05) @ rx(-90) @ rz(0), "#C98F63", "#F2B632", "#3E5A46", "susto", cab_curto("#23180F"), ((1.75, .5, .2), (1, 1, 0)), ((-1.75, .5, .2), (-1, 1, 0)), cab=rx(30))
    # bancada: aperta a peça com a chave
    pessoa(tr(bu - 2.5, bv - 11.6, piso) @ rz(76), "#C98F63", "#3E6E58", "#34507A", "grito", bone("#B53A34"), ((1.3, 1.85, .95), (1, 0, -1)), ((-1.45, 1.6, 1.1), (-1, 0, -1)), cab=rz(96))
    # navegador em pé lá na frente, apontando o caminho; motorista ao volante
    pessoa(tr(bu + .2, bv + 8.6, piso) @ rz(8), "#6B3F28", "#7A4E8F", "#2B2F38", "grito", cab_rabo("#15100C", "#F2B632"), ((2.2, 1.7, 2.2), (1, 0, -1)), ((-1.9, .3, 3.2), (-1, 0, 0)), cab=rz(150))
    pessoa(tr(bu - 3.7, bv + 17.9, 5.55), "#8D5A3A", "#2F6E78", "#2B3240", "susto", bone("#E0A126", "#8E5A12"), ((.75, 1.75, 1.55), (1, -.4, -1)), ((-.75, 1.75, 1.55), (-1, -.4, -1)), ((.6, 1.5, -.75), (0, 1, 1)), ((-.6, 1.5, -.75), (0, 1, 1)))
    V.camera(cam, alvo, 17.5)


V.inicia(W, H, int(op("--am", 24)), "tarde", float(op("--expo", .35)))
for o in list(V.S.collection.objects):
    bpy.data.objects.remove(o)
V.S.cycles.max_bounces, V.S.cycles.diffuse_bounces, V.S.cycles.glossy_bounces, V.S.cycles.transparent_max_bounces = 6, 2, 3, 24
{"icone": lambda: fuga(True), "fuga": lambda: fuga(False), "posto": posto, "dentro": dentro}[CENA]()
def ajusta(k, valor=1, sat=1, alfa=None):
    """muda só nesta foto: clareia, escurece ou deixa mais transparente um material do jogo."""
    for (n, _), m in V.MATS.items():
        if n != k:
            continue
        b = m.node_tree.nodes["Principled BSDF"]
        if alfa is not None:
            b.inputs["Alpha"].default_value = alfa
        e = b.inputs["Base Color"].links
        if e:
            h = m.node_tree.nodes.new("ShaderNodeHueSaturation")
            h.inputs["Value"].default_value, h.inputs["Saturation"].default_value = valor, sat
            o = e[0].from_socket
            m.node_tree.links.new(o, h.inputs["Color"])
            m.node_tree.links.new(h.outputs[0], b.inputs["Base Color"])


ajusta("vidro", alfa=.16)
ajusta("funil", .42, 1.1)
ajusta("funil_nevoa", .5, 1.1)
ajusta("nuvem_giro", .55)
ajusta("poeirao", .8)
if PASSE == "nevoa":                                    # distância da câmera em cinza: capa_final.py mistura a névoa
    m = bpy.data.materials.new("dist")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    c = n.new("ShaderNodeCameraData")
    r = n.new("ShaderNodeMapRange")
    r.inputs["From Min"].default_value, r.inputs["From Max"].default_value = 0, 1000
    l.new(c.outputs["View Distance"], r.inputs["Value"])
    e = n.new("ShaderNodeEmission")
    l.new(r.outputs[0], e.inputs[0])
    o = n.new("ShaderNodeOutputMaterial")
    l.new(e.outputs[0], o.inputs[0])
    V.S.view_layers[0].material_override = m
    V.S.world.node_tree.nodes.clear()
    V.S.cycles.samples, V.S.cycles.use_denoising, V.S.cycles.max_bounces = 8, False, 0
    V.S.view_settings.view_transform, V.S.view_settings.look, V.S.view_settings.exposure = "Raw", "None", 0
    V.S.render.film_transparent = True
if "--zona" in a:                                       # só um pedaço da foto, para conferir de perto
    z = list(map(float, op("--zona", "").split(",")))
    R = V.S.render
    R.use_border, R.use_crop_to_border = True, True
    R.border_min_x, R.border_max_x, R.border_min_y, R.border_max_y = z
V.S.render.filepath = os.path.abspath(SAIDA)
V.S.render.threads = int(op("--fios", 4))
bpy.ops.render.render(write_still=True)
