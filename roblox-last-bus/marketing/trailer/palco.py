"""palco.py: o estúdio do trailer (Blender/Cycles): prepara a imagem, o céu, o ônibus com rodas e portas, a cidade e as pessoas articuladas.
Coordenadas do mapa do jogo: u = lado (direita +), v = frente, z = altura, em studs. Usado por cenas.py. Story: LASTBUS-TRAILER"""
import json
import math
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "../.."))
sys.path[:0] = [AQUI, os.path.join(RAIZ, "tools/mapa"), os.path.join(RAIZ, "tools/modelagem")]
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
import avatares as A  # noqa: E402
import kit_base as K  # noqa: E402
import previa as V  # noqa: E402
import regiao1 as M1  # noqa: E402

T3 = lambda x, y, z: Matrix.Translation((x, y, z))
RX = lambda g: Matrix.Rotation(math.radians(g), 4, "X")
RY = lambda g: Matrix.Rotation(math.radians(g), 4, "Y")
RZ = lambda g: Matrix.Rotation(math.radians(g), 4, "Z")
W3 = lambda *a: Vector(a)


def suave(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def entre(a, b, t):
    if isinstance(a, (tuple, list, Vector)):
        return tuple(p + (q - p) * t for p, q in zip(a, b))
    return a + (b - a) * t


def chaves(L, t, lin=False):
    """L = [(tempo, valor), ...]: valor no tempo t, com entrada e saída suaves."""
    if t <= L[0][0]:
        return L[0][1]
    for (a, x), (b, y) in zip(L, L[1:]):
        if t <= b:
            k = (t - a) / (b - a)
            return entre(x, y, k if lin else k * k * (3 - 2 * k))
    return L[-1][1]


def treme(t, s=0, f=1.0):
    """tremor suave e repetível em -1..1 (soma de senos sem período comum)."""
    return (math.sin(t * 7.3 * f + s * 1.7) + .7 * math.sin(t * 12.9 * f + s * 3.1) + .45 * math.sin(t * 23.7 * f + s * 5.3)) / 2.15


# ---------------------------------------------------------------- imagem
def estudio(w, h, am, expo=0.0):
    V.inicia(w, h, am, "tarde", expo)
    for o in list(V.S.collection.objects):
        bpy.data.objects.remove(o)
    S, c, r = V.S, V.S.cycles, V.S.render
    c.max_bounces, c.diffuse_bounces, c.glossy_bounces, c.transmission_bounces, c.transparent_max_bounces = 5, 2, 2, 2, 24
    c.sample_clamp_direct, c.sample_clamp_indirect = 12, 2.5
    c.caustics_reflective = c.caustics_refractive = False
    c.use_adaptive_sampling, c.adaptive_threshold, c.adaptive_min_samples = True, .08, 4
    c.use_denoising, c.denoiser = True, "OPENIMAGEDENOISE"
    c.denoising_input_passes, c.denoising_prefilter, c.denoising_quality = "RGB_ALBEDO_NORMAL", "FAST", "BALANCED"
    c.pixel_filter_type, c.filter_width = "BLACKMAN_HARRIS", 1.5
    c.use_light_tree = True
    r.use_persistent_data = True
    r.film_transparent = True
    c.film_transparent_glass = False
    vl = S.view_layers[0]
    vl.use_pass_z = vl.use_pass_object_index = True
    r.image_settings.media_type = "MULTI_LAYER_IMAGE"
    r.image_settings.file_format = "OPEN_EXR_MULTILAYER"
    r.image_settings.color_depth, r.image_settings.exr_codec = "16", "ZIP"
    r.use_overwrite, r.use_file_extension = True, True
    r.threads_mode, r.threads = "AUTO", 0
    return S


def ceu(quente=(-.35, .75), lado=(.75, -.65, 0), forca=1.0, frio=1.0, calor=1.0, imagem=None, giro=0):
    """a luz do mundo. imagem = panorama feito por vento.py (com o tornado dentro); sem ela, faixa quente no horizonte e nuvem escura em cima."""
    t = V.S.world.node_tree
    n, l = t.nodes, t.links
    n.clear()
    o, b = n.new("ShaderNodeOutputWorld"), n.new("ShaderNodeBackground")
    b.inputs[1].default_value = forca
    l.new(b.outputs[0], o.inputs[0])
    if imagem:
        im = n.new("ShaderNodeTexEnvironment")
        im.image = bpy.data.images.load(imagem, check_existing=True)
        co, mp = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeMapping")
        mp.inputs["Rotation"].default_value = (0, 0, math.radians(giro))
        l.new(co.outputs["Generated"], mp.inputs[0])
        l.new(mp.outputs[0], im.inputs[0])
        l.new(im.outputs[0], b.inputs[0])
        return b
    co, sp = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeSeparateXYZ")
    l.new(co.outputs["Generated"], sp.inputs[0])
    rampas = []
    for k, cs in ((calor, [(.0, (1.0, .46, .16)), (.055, (.95, .40, .17)), (.13, (.50, .27, .22)), (.24, (.17, .17, .21)), (.45, (.075, .09, .12)), (1.0, (.03, .036, .05))]),
                  (frio, [(.0, (.36, .33, .34)), (.055, (.27, .27, .30)), (.13, (.19, .20, .24)), (.24, (.12, .135, .17)), (.45, (.07, .083, .11)), (1.0, (.03, .036, .05))])):
        r = n.new("ShaderNodeValToRGB")
        e = r.color_ramp.elements
        e[0].position, e[0].color = cs[0][0], (*(k * x for x in cs[0][1]), 1)
        e[1].position, e[1].color = cs[-1][0], (*(k * x for x in cs[-1][1]), 1)
        for p, c in cs[1:-1]:
            e.new(p).color = (*(k * x for x in c), 1)
        l.new(sp.outputs["Z"], r.inputs[0])
        rampas.append(r)
    dt = n.new("ShaderNodeVectorMath")
    dt.operation = "DOT_PRODUCT"
    dt.inputs[1].default_value = Vector(lado).normalized()
    l.new(co.outputs["Generated"], dt.inputs[0])
    mr = n.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = quente
    l.new(dt.outputs["Value"], mr.inputs["Value"])
    mx = n.new("ShaderNodeMixRGB")
    l.new(mr.outputs[0], mx.inputs[0])
    l.new(rampas[1].outputs[0], mx.inputs[1])
    l.new(rampas[0].outputs[0], mx.inputs[2])
    l.new(mx.outputs[0], b.inputs[0])
    return b


class Luz:
    """luz que muda de força, lugar e alvo durante o plano."""
    def __init__(s, tipo, p, e, cor=(1, 1, 1), alvo=None, tam=.6, ang=60, pai=None):
        n = len(V.S.collection.objects)
        V.luz(tipo, p, e, cor, alvo, tam, ang)
        s.o = V.S.collection.objects[-1] if len(V.S.collection.objects) > n else None
        s.d, s.e = s.o.data, e
        s.d.cycles.is_portal = False
        if pai:
            s.o.parent = pai

    def forca(s, k):
        s.d.energy = s.e * k

    def poe(s, p, alvo=None):
        s.o.location = p
        if alvo is not None:
            s.o.rotation_euler = (Vector(alvo) - Vector(p)).to_track_quat("-Z", "Y").to_euler()


class Camera:
    def __init__(s, w, h):
        s.c = bpy.data.cameras.new("c")
        s.c.clip_start, s.c.clip_end = .05, 9000
        s.o = bpy.data.objects.new("c", s.c)
        V.S.collection.objects.link(s.o)
        V.S.camera = s.o
        s.asp = w / h

    def poe(s, p, alvo, fov=50, giro=0):
        """fov = abertura vertical em graus; giro = câmera tombada."""
        s.fov = fov
        s.c.sensor_fit = "VERTICAL"
        s.c.angle = math.radians(fov)
        q = (Vector(alvo) - Vector(p)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
        s.M = T3(*p) @ q @ RZ(giro)
        s.o.matrix_world = s.M

    def meta(s):
        return dict(M=[list(r) for r in s.M], fov=s.fov, asp=s.asp)


def ceu_do_vento(v, forca=1.0, w=768, h=384):
    """a luz do mundo tirada do próprio tornado (vento.py): vidros, poças e lataria refletem o mesmo céu que aparece no fundo."""
    import vento
    p = vento.panorama(v, w, h)
    im = bpy.data.images.new("panorama", w, h, float_buffer=True)
    im.colorspace_settings.name = "Linear Rec.709"
    q = np.ones((h, w, 4), np.float32)
    q[..., :3] = np.minimum(p[::-1], 60)
    im.pixels.foreach_set(q.ravel())
    im.update()
    t = V.S.world.node_tree
    n, l = t.nodes, t.links
    n.clear()
    o, b, e = n.new("ShaderNodeOutputWorld"), n.new("ShaderNodeBackground"), n.new("ShaderNodeTexEnvironment")
    e.image = im
    b.inputs[1].default_value = forca
    l.new(e.outputs[0], b.inputs[0])
    l.new(b.outputs[0], o.inputs[0])
    return b


# ---------------------------------------------------------------- o que se mexe
MOVEIS = {}


def movel(raiz):
    """dá um número a tudo o que está preso em raiz: monta.py usa a matriz dela para achar o movimento de cada pixel."""
    n = len(MOVEIS) + 1
    MOVEIS[n] = raiz
    fila = [raiz]
    while fila:
        o = fila.pop()
        o.pass_index = n
        fila += o.children
    return n


def matrizes():
    """número -> matriz no mundo (3 linhas) de tudo o que se mexe, no instante de agora."""
    bpy.context.view_layer.update()
    return {n: [round(x, 5) for l in list(o.matrix_world)[:3] for x in l] for n, o in MOVEIS.items()}


# ---------------------------------------------------------------- objetos do jogo
def ajusta(k, valor=1, sat=1, alfa=None, rug=None):
    for (n, _), m in V.MATS.items():
        if n != k:
            continue
        b = m.node_tree.nodes["Principled BSDF"]
        if alfa is not None:
            for q in list(b.inputs["Alpha"].links):
                m.node_tree.links.remove(q)
            b.inputs["Alpha"].default_value = alfa
        if rug is not None:
            for q in list(b.inputs["Roughness"].links):
                m.node_tree.links.remove(q)
            b.inputs["Roughness"].default_value = rug
        e = b.inputs["Base Color"].links
        if e and (valor != 1 or sat != 1):
            h = m.node_tree.nodes.new("ShaderNodeHueSaturation")
            h.inputs["Value"].default_value, h.inputs["Saturation"].default_value = valor, sat
            o = e[0].from_socket
            m.node_tree.links.new(o, h.inputs["Color"])
            m.node_tree.links.new(h.outputs[0], b.inputs["Base Color"])


def sem_luz_propria():
    """o que brilha continua brilhando, mas quem ilumina são as luzes do plano (menos ruído)."""
    for m in bpy.data.materials:
        try:
            m.cycles.emission_sampling = "NONE"
        except (AttributeError, TypeError):
            pass


def lampadas(k):
    """força de tudo o que é lâmpada no material (as peças 'luz' do jogo): 0 apaga."""
    for (n, _), m in V.MATS.items():
        if n == "luz":
            e = m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"]
            m["base"] = m.get("base", e.default_value)
            e.default_value = m["base"] * k


def molha(f=.45, *nomes):
    """chão molhado: o mesmo material com menos aspereza e um pouco mais escuro."""
    for (n, _), m in V.MATS.items():
        if n not in nomes or m.get("molhado"):
            continue
        m["molhado"] = 1
        b = m.node_tree.nodes["Principled BSDF"]
        r = b.inputs["Roughness"]
        if r.links:
            k = m.node_tree.nodes.new("ShaderNodeMath")
            k.operation = "MULTIPLY"
            k.inputs[1].default_value = f
            m.node_tree.links.new(r.links[0].from_socket, k.inputs[0])
            m.node_tree.links.new(k.outputs[0], r)
        else:
            r.default_value *= f
        ajusta(n, valor=.72)


def emissivo(nome, cor, forca, img=None, alfa=False):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0, 0, 0, 1)
    b.inputs["Emission Color"].default_value = (*cor, 1)
    b.inputs["Emission Strength"].default_value = forca
    if img:
        t = n.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(img, check_existing=True)
        l.new(t.outputs[0], b.inputs["Emission Color"])
        if alfa:
            l.new(t.outputs[1], b.inputs["Alpha"])
    return m


def quadro(nome, P, m, pai=None):
    """retângulo com uma imagem: P = 4 cantos (inferior esquerdo, inferior direito, superior direito, superior esquerdo)."""
    me = bpy.data.meshes.new(nome)
    me.from_pydata(P, [], [(0, 1, 2, 3)])
    u = me.uv_layers.new()
    for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
        u.data[i].uv = q
    me.materials.append(m)
    o = bpy.data.objects.new(nome, me)
    V.S.collection.objects.link(o)
    o.parent = pai
    return o


def vazio(nome="e", pai=None):
    o = bpy.data.objects.new(nome, None)
    V.S.collection.objects.link(o)
    o.parent = pai
    return o


class Pontos(dict):
    def get(s, k, d=None):
        if k not in s:
            r = {}
            for n, c, g in K.constroi(k).pts:
                r.setdefault(n, []).append((*c, g))
            s[k] = r
        return s[k]


_mapa = None


def cidade(us, vs, sem=(), semente=3, tira=None, longe=True, esconde=()):
    """a cidade de verdade do jogo no retângulo us = (u0, u1), vs = (v0, v1). longe = morros e serras além dele."""
    global _mapa
    if _mapa is None:
        _mapa = M1.monta(Pontos())[0]
    r = random.Random(semente)
    n = 0
    for q in _mapa.P:
        gr = q["k"].startswith(("morro", "serra"))
        f = 700 if gr and longe else 0
        if q["k"].startswith(tuple(sem)) if sem else False:
            continue
        if us[0] - f <= q["u"] <= us[1] + f and vs[0] - f <= q["v"] <= vs[1] + f and not (tira and tira(q)):
            V.poe(q["k"], q["u"], q["v"], q["z"], q["g"], esconde)
            n += 1
    for q in _mapa.lotes:
        k = r.choice(M1.LOTES[q["w"]])
        if us[0] <= q["u"] <= us[1] and vs[0] <= q["v"] <= vs[1] and not (tira and tira(dict(q, k=k))):
            V.poe(k, q["u"], q["v"], .5, q["g"], esconde)
            n += 1
    V.chao("terra", 5000)
    return n


BUS = ("onibus_casco", "onibus_dentro", "onibus_bancos", "onibus_cabine", "onibus_cozinha", "onibus_bancada", "onibus_enfermaria", "onibus_estoque")
RODAS = ((5.75, 12.6), (-5.75, 12.6), (5.75, -11.4), (-5.75, -11.4))
CATRACA = 13.3


PORTAS = {"F": (-20.6, 2.16, "onibus_porta_1"), "T": (.6, 2.86, "onibus_porta_2")}


class Onibus:
    """o ônibus do jogo, com tudo preso num só nó: s.poe(u, v, giro, porta=(frente, meio)) acerta rodas, portas e volante."""
    def __init__(s, led=None, faroi=26000, dentro=900, sem=()):
        s.no, s.rodas, s.folhas = vazio("onibus"), [], []
        for k in BUS:
            if k not in sem:
                V.poe(k).parent = s.no
        o = V.poe("onibus_catraca")
        o.parent = s.no
        o.matrix_local = T3(-1.42, CATRACA, 7.15)
        for x in (-3.2, 2.6):
            o = V.poe("onibus_limpador")
            o.parent = s.no
            o.matrix_local = T3(x, 23.35, 5.7) @ RY(55)
        movel(s.no)
        for x, y in RODAS:
            eixo = vazio("eixo", s.no)
            eixo.matrix_local = T3(x, y, 1.75) @ RZ(0 if x > 0 else 180)
            o = V.poe("onibus_roda")
            o.parent = eixo
            movel(o)
            s.rodas.append((eixo, o, x, y))
        s.vol = V.poe("onibus_volante")
        s.vol.parent = s.no
        movel(s.vol)
        for k, (z0, folha, m) in PORTAS.items():
            par = []
            for _ in range(2):
                o = V.poe(m)
                o.parent = s.no
                movel(o)
                par.append(o)
            s.folhas.append((k, -(z0 + .05), folha, par))
        if led:
            s.ledm = emissivo("ledm", (1, 1, 1), 6, led)
            o = quadro("led", [(4.45, 22.90, 11.03), (-4.45, 22.90, 11.03), (-4.45, 22.88, 11.99), (4.45, 22.88, 11.99)], s.ledm, s.no)
            o.pass_index = s.no.pass_index
        s.farol = []
        if faroi:
            for lado in (-1, 1):
                s.farol.append(Luz("SPOT", (lado * 4.3, 23.9, 3.14), faroi, (1, .88, .66), (lado * 5.6, 75, 0), .3, 66, s.no))
        s.lamp = [Luz("AREA", (0, y, 11.0), dentro, (1, .86, .62), (0, y, 0), 2.6, 60, s.no) for y in (17, 8, -1, -10, -18)] if dentro else []

    def poe(s, u, v, giro=0, z=0, cai=0, mergulha=0, volante=0, porta=(0, 0)):
        """volante em graus (as rodas da frente viram 1/9 disso). O giro das rodas sai da posição: igual em qualquer ordem de quadros."""
        s.M = T3(u, v, z) @ RZ(giro) @ T3(0, 0, 3) @ RY(cai) @ RX(mergulha) @ T3(0, 0, -3)
        s.no.matrix_world = s.M
        g = math.radians(giro)
        rolou = math.degrees((v * math.cos(g) - u * math.sin(g)) / 1.75) % 360
        for eixo, o, x, y in s.rodas:
            o.matrix_local = (RZ(volante / 9) if y > 0 else Matrix()) @ RX(-rolou if x > 0 else rolou)
        s.vol.matrix_local = T3(-3.7, 19.86, 6.86) @ RX(28) @ RZ(volante)
        for (k, y, folha, (a, b)), ab in zip(s.folhas, porta):
            t = 82 * ab * ab * (3 - 2 * ab)
            r = math.radians(t)
            a.matrix_local = T3(6.1, y, 0) @ RZ(t)
            b.matrix_local = T3(6.1 + folha * math.sin(r), y - folha * math.cos(r), 0) @ RZ(-t)

    def acende(s, led=1.0, farol=1.0, dentro=1.0):
        s.ledm.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 6 * led
        for l in s.farol:
            l.forca(farol)
        for l in s.lamp:
            l.forca(dentro)

    def __matmul__(s, p):
        return s.M @ Vector(p)

    def em(s, x, y, z, giro=0):
        """matriz no mundo de um ponto do ônibus (coordenadas da peça)."""
        return s.M @ T3(x, y, z) @ RZ(giro)


# ---------------------------------------------------------------- pessoas
OMBRO, COTOV, MAO, QUADRIL, JOELHO, TORNOZ = (1.19, 0, 2.0), .92, 1.07, (.40, 0, 0), 1.0, 1.0
CABELOS = {"av_dono_cabelo": ("av_loiro",), "av_convidado_cabelo": ("av_branco",), "av_peixe_cabelo": ("av_prata_c",)}


def dois_ossos(S, T, polo, L1, L2, sinal=1):
    """matrizes (osso de cima, osso de baixo) de um membro de dois ossos que vai de S a T dobrando para o lado do polo."""
    S, T, polo = Vector(S), Vector(T), Vector(polo)
    d = T - S
    c = max(.15, min(d.length, (L1 + L2) * .998))
    u = d.normalized()
    b = polo - u * polo.dot(u)
    b = b.normalized() if b.length > 1e-5 else u.orthogonal().normalized()
    x = (L1 * L1 - L2 * L2 + c * c) / (2 * c)
    E = S + u * x + b * math.sqrt(max(0, L1 * L1 - x * x))
    F = S + u * c
    X = u.cross(b) * sinal
    def M(p, q):
        z = (p - q).normalized()
        y = z.cross(X).normalized()
        x_ = y.cross(z)
        return Matrix(((x_.x, y.x, z.x, p.x), (x_.y, y.y, z.y, p.y), (x_.z, y.z, z.z, p.z), (0, 0, 0, 1)))
    return M(S, E), M(E, F)


class Gente:
    """um dos três amigos, articulado. pose(Q, ...) com Q = matriz do quadril (altura 2.42 em pé; +Y é a frente dele, +X a direita)."""
    n = 0

    def __init__(s, q, capa=True):
        D = A.prepara(q)
        s.q, s.i, s.o, s.vento = q, Gente.n, {}, 0
        Gente.n += 1
        for k in ("tronco", "rosto", *(n + l for l in "de" for n in ("braco_", "ante_", "mao_", "coxa_", "canela_", "pe_"))):
            s.o[k] = s._novo(k, D[k])
        s.aces = []
        for j, me in enumerate(D["aces"]):
            me = me.copy()
            o = s._novo("aces%d" % j, me)
            base = np.empty(len(me.vertices) * 3, np.float32)
            me.vertices.foreach_get("co", base)
            base = base.reshape(-1, 3).copy()
            s.aces.append((o, me, base, s._soltos(me, base)))
        s.capa = None
        if "capa" in D and capa:
            me = D["capa"].copy()
            base = np.empty(len(me.vertices) * 3, np.float32)
            me.vertices.foreach_get("co", base)
            s.capa = (s._novo("capa", me), me, base.reshape(-1, 3).copy())
        s.expr = None

    def _novo(s, k, me):
        o = bpy.data.objects.new("p%d_%s" % (s.i, k), me)
        V.S.collection.objects.link(o)
        movel(o)
        return o

    @staticmethod
    def _soltos(me, base):
        """quanto cada ponto do cabelo se solta ao vento: a textura das mechas vai de 0 (ponta) a 1 (raiz)."""
        w = np.zeros(len(base), np.float32)
        cab = {i for i, m in enumerate(me.materials) if m and any(m.name.startswith(x) for v in CABELOS.values() for x in v)}
        if not cab:
            return None
        nl = len(me.loops)
        uv = np.empty(nl * 2, np.float32)
        me.uv_layers[0].data.foreach_get("uv", uv)
        vi = np.empty(nl, np.int32)
        me.loops.foreach_get("vertex_index", vi)
        mi = np.empty(len(me.polygons), np.int32)
        me.polygons.foreach_get("material_index", mi)
        lt = np.empty(len(me.polygons), np.int32)
        me.polygons.foreach_get("loop_total", lt)
        dono = np.isin(np.repeat(mi, lt), list(cab))
        w[vi[dono]] = np.clip(1 - uv.reshape(-1, 2)[dono, 1], 0, 1) ** 1.6
        return w

    def cara(s, expr=""):
        if expr == s.expr:
            return
        s.expr = expr
        n = "rosto_%s%s" % (s.q, "_" + expr if expr else "")
        sl = s.o["rosto"].material_slots[0]
        sl.link = "OBJECT"
        sl.material = A.mat(n, n, rug=.55, esp=.3)

    def pose(s, Q, tronco=(0, 0, 0), cab=(0, 0, 0), bd=(8, 4, 0, 14), be=(8, 4, 0, 14), pd=(0, 2, 0, 0), pe=(0, 2, 0, 0), mao_d=None, mao_e=None, pe_d=None, pe_e=None, polo_d=(.4, -1, -.3), polo_e=(-.4, -1, -.3),
             joelho_d=(.1, 1, 0), joelho_e=(-.1, 1, 0), pulso_d=0, pulso_e=0, vento=(0, 0, 0), t=0.0, mexe=1.0):
        """tronco e cab = (frente, vira, tomba) em graus. bd/be = (frente, abre, torce, cotovelo). pd/pe = (frente, abre, joelho, pé).
        mao_*/pe_* = ponto no mundo onde a mão/tornozelo vai (aí o ângulo é resolvido). vento = direção e força no mundo; t = tempo."""
        Q = Q.copy()
        B = Q @ RZ(tronco[1]) @ RX(-tronco[0]) @ RY(tronco[2])
        s.o["tronco"].matrix_world = B @ T3(0, 0, 1.08)
        R = Q.to_3x3()
        RB = B.to_3x3()
        for sg, l, ang, alvo, polo, pulso in ((1, "d", bd, mao_d, polo_d, pulso_d), (-1, "e", be, mao_e, polo_e, pulso_e)):
            om = Vector((OMBRO[0] * sg, OMBRO[1], OMBRO[2]))
            if alvo is not None:
                U, C = dois_ossos(B @ om, alvo, RB @ Vector(polo), COTOV, MAO, -1)
            else:
                U = B @ T3(*om) @ RX(ang[0]) @ RY(-ang[1] * sg) @ RZ(ang[2] * sg)
                C = U @ T3(0, 0, -COTOV) @ RX(ang[3])
            s.o["braco_" + l].matrix_world = U @ T3(0, 0, -.40)
            s.o["ante_" + l].matrix_world = C @ T3(0, 0, -.42)
            s.o["mao_" + l].matrix_world = C @ T3(0, 0, -.88) @ RX(pulso) @ T3(0, 0, -.19)
        for sg, l, ang, alvo, polo in ((1, "d", pd, pe_d, joelho_d), (-1, "e", pe, pe_e, joelho_e)):
            qd = Vector((QUADRIL[0] * sg, 0, 0))
            if alvo is not None:
                U, C = dois_ossos(Q @ qd, alvo, R @ Vector(polo), JOELHO, TORNOZ, 1)
                P = Q.to_3x3().to_4x4()
                P.translation = C @ Vector((0, 0, -TORNOZ))
                P = P @ RX(ang[3])
            else:
                U = Q @ T3(*qd) @ RX(ang[0]) @ RY(-ang[1] * sg)
                C = U @ T3(0, 0, -JOELHO) @ RX(-ang[2])
                P = C @ T3(0, 0, -TORNOZ) @ RX(ang[3])
            s.o["coxa_" + l].matrix_world = U @ T3(0, 0, -.50)
            s.o["canela_" + l].matrix_world = C @ T3(0, 0, -.48)
            s.o["pe_" + l].matrix_world = P @ T3(0, .06, -.18)
        C = B @ T3(0, 0, 2.16) @ RZ(cab[1]) @ RX(-cab[0]) @ RY(cab[2]) @ T3(0, 0, .56)
        s.C, s.B, s.Q = C, B, Q
        s.o["rosto"].matrix_world = C
        vl = C.to_3x3().inverted() @ Vector(vento)
        for j, (o, me, base, w) in enumerate(s.aces):
            o.matrix_world = C @ T3(0, -.02, 0) if j == 0 else C
            if w is not None and mexe:
                f = np.linalg.norm(vento)
                fase = base[:, 0] * 5.1 + base[:, 1] * 3.7 + base[:, 2] * 2.3
                on = .62 + .38 * np.sin(t * 13.0 + fase) + .16 * np.sin(t * 21.0 + fase * 1.9)
                d = np.outer(w * on, np.array(vl, np.float32)) * mexe
                d[:, 2] += w * f * .10 * np.sin(t * 17 + fase * 1.3) * mexe
                # não entra na cabeça: quem anda para dentro do crânio (raio .62) volta para fora
                q = base + d
                r = np.linalg.norm(q * (1, 1, .9), axis=1)
                r0 = np.linalg.norm(base * (1, 1, .9), axis=1)
                m = np.minimum(r0, .70)
                q *= np.maximum(1, m / np.maximum(r, 1e-4))[:, None]
                me.vertices.foreach_set("co", q.astype(np.float32).ravel())
                me.update()
        if s.capa:
            o, me, base = s.capa
            o.matrix_world = B @ T3(0, .13, .62 - 2.42) @ Matrix.Diagonal((.90, 1, .98, 1))
            vb = RB.inverted() @ Vector(vento)
            w = np.clip((4.05 - base[:, 2]) / 2.8, 0, 1) ** 1.35
            f = np.linalg.norm(vento)
            fase = base[:, 2] * 2.6 + base[:, 0] * 1.5
            q = base.copy()
            abre = min(1.0, f * .55)
            q[:, 1] -= w * (1.35 * abre) * (1 + .25 * np.sin(t * 9 + fase)) + w * .10 * np.sin(t * 11 + fase * 1.7) * min(1, f * 2)
            q[:, 0] += w * (vb.x * .75) + w * .16 * np.sin(t * 8 + fase * 1.2) * min(1, f * 2)
            q[:, 2] += w * (1.0 * abre) + w * .08 * np.sin(t * 10 + fase)
            me.vertices.foreach_set("co", q.astype(np.float32).ravel())
            me.update()


def corrida(t, passo=2.6, forca=1.0):
    """ângulos de uma corrida: (dict de pose, sobe) no tempo t; passo = passadas por segundo."""
    f = t * passo * math.pi
    a = math.sin(f)
    b = math.cos(f)
    L = lambda s: (46 * forca * s * a + 8, 3, 18 + 62 * max(0, -s * b * .9 + .15) * forca, -14 * s * a)
    R = lambda s: (-52 * forca * s * a, 7, 0, 74 + 12 * s * a)
    return dict(pd=L(1), pe=L(-1), bd=R(1), be=R(-1), tronco=(17 * forca, 7 * a, 0), cab=(-10 * forca, -6 * a, 0)), .16 * abs(b) * forca


def andar(t, passo=3.3, forca=1.0):
    """caminhada calma: (dict de pose, sobe)."""
    f = t * passo * math.pi
    a, b = math.sin(f), math.cos(f)
    L = lambda s: (25 * forca * s * a + 3, 2, 6 + 30 * max(0, -s * b * .9 + .1) * forca, -8 * s * a)
    R = lambda s: (-22 * forca * s * a, 6, 0, 16 + 8 * s * a)
    return dict(pd=L(1), pe=L(-1), bd=R(1), be=R(-1), tronco=(3 * forca, 4 * a, 0), cab=(0, -3 * a, 0)), .07 * abs(b) * forca


class Voando:
    """destroços: peças do jogo soltas no vento. caixa = ((x0,y0,z0),(x1,y1,z1)), vel = velocidade média; o que sai por um lado volta pelo outro."""
    PECAS = ("destroco_telha", "destroco_tabua", "destroco_chapa", "destroco_tabua", "destroco_telha")

    def __init__(s, n, caixa, vel, sem=1, escala=(.5, 1.3), pecas=None):
        r = random.Random(sem)
        s.a, s.b, s.L = Vector(caixa[0]), Vector(caixa[1]), []
        for i in range(n):
            o = V.poe(r.choice(pecas or s.PECAS))
            movel(o)
            e = r.uniform(*escala)
            s.L.append((o, Vector([r.random() for _ in range(3)]), Vector(vel) * r.uniform(.6, 1.35), [r.uniform(-1, 1) for _ in range(3)], [r.uniform(200, 620) * r.choice((-1, 1)) for _ in range(3)], Matrix.Diagonal((e, e, e, 1)), r.uniform(0, 6.28)))

    def poe(s, t, base=(0, 0, 0)):
        """base = de onde a caixa é medida agora (anda com a câmera ou com o ônibus)."""
        d = s.b - s.a
        for o, p, v, g0, g, e, f in s.L:
            q = [(p[i] * d[i] + v[i] * t - base[i]) % d[i] + s.a[i] + base[i] for i in range(3)]
            q[2] = p[2] * d[2] + s.a[2] + base[2] + 2.5 * math.sin(t * 2.1 + f)
            o.matrix_world = T3(*q) @ RX(g0[0] * 180 + g[0] * t) @ RY(g0[1] * 180 + g[1] * t) @ RZ(g0[2] * 180 + g[2] * t * .4) @ e


def solto(k, escala=1):
    """uma peça do jogo que o plano mexe por conta própria: devolve a raiz (matrix_world)."""
    o = V.poe(k)
    movel(o)
    return o


def mangueira(nome="mangueira", grossura=.13):
    """mangueira preta de P0 a P1 com barriga: s(P0, P1, barriga)."""
    c = bpy.data.curves.new(nome, "CURVE")
    c.dimensions, c.bevel_depth, c.bevel_resolution, c.resolution_u = "3D", grossura, 3, 24
    sp = c.splines.new("BEZIER")
    sp.bezier_points.add(1)
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.012, .012, .013, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .5
    c.materials.append(m)
    o = bpy.data.objects.new(nome, c)
    V.S.collection.objects.link(o)

    def poe(a, b, da, db):
        for q, p, h, s in ((sp.bezier_points[0], a, da, 1), (sp.bezier_points[1], b, db, -1)):
            q.handle_left_type = q.handle_right_type = "FREE"
            q.co = p
            q.handle_right = Vector(p) + Vector(h) * s
            q.handle_left = Vector(p) - Vector(h) * s
    return poe


def de_pe(u, v, giro=0, z=0.0, altura=2.42):
    return T3(u, v, z + altura) @ RZ(giro)
