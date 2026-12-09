"""cenario_param.py — original stylised landmark meshes for the map (Blender 4.0 headless). Story: ROUBE-BONITO-MAPA

Usage: blender -b --python cenario_param.py -- <nome|todos> <out_dir> [--folha=<png>] [--amostras=N]
  writes <out_dir>/<nome>/<nome>.glb, <nome>_info.json (triangles + Roblox-axis boxes per part, budget check),
  <nome>_malha.json (triangles for the tests/shoot.js preview) and, for "todos", <out_dir>/cenario_caixas.lua.
  --folha=<png>: also renders one Cycles (CPU) contact sheet with every landmark side by side.
Landmarks (each <= 5000 triangles, one MeshPart per object; the game paints by object name, Cenario.PINTURA):
  arco       Pedra_A, Pedra_B (alternating chamfered voussoirs), Luz (neon tubes on both faces)
  palmeira   Tronco (ringed, leaning), Folhas (8 serrated drooping fronds), Cocos
  pinheiro   Tronco, Folhas (4 star-edged tiers), Neve (snow caps; the game hides it outside the snow biome)
  cristal    Base (rugged rock), Cristal (11 faceted hexagonal points)
  cogumelo   Caule (bulged stem), Chapeu (curled dome), Pintas (spots on the cap)
  pirulito   Palito, Espiral_A, Espiral_B (two interleaved spiral tubes), Miolo (disc behind the swirl)
  planeta    Planeta, Faixas (two latitude bands), Crateras, Anel (flat ring; the game tilts and spins the model)
  vulcao     Rocha (cone with crater, rough), Lava (crater pool + 4 streams)
Axes: Blender up = +Z, front = +Y; glTF export Y-up -> Roblox front = -Z. Origin = bottom centre (planet: centre).
Everything is generated from code here (no third-party asset): original art.
"""
import sys, os, json, math, bpy, bmesh
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
QUAL = argv[0] if argv else "todos"
OUT = argv[1] if len(argv) > 1 else "/tmp/cenario"
FOLHA = next((a.split("=", 1)[1] for a in argv if a.startswith("--folha=")), None)
AMOSTRAS = next((int(a.split("=")[1]) for a in argv if a.startswith("--amostras=")), 48)
ORCAMENTO = 5000
TAU = math.tau


def h1(i):
    s = math.sin(i * 12.9898 + 78.233) * 43758.5453
    return s - math.floor(s)


def lin(c):
    f = lambda v: (v / 255) / 12.92 if v / 255 <= 0.04045 else (((v / 255) + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]), 1.0)


MATS = {}


def mat(nome, cor, rough=0.5, emis=0.0, metal=0.0):
    k = (nome, cor)
    if k in MATS:
        return MATS[k]
    m = bpy.data.materials.new("M_" + nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(cor)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emis:
        b.inputs["Emission Color"].default_value = lin(cor)
        b.inputs["Emission Strength"].default_value = emis
    MATS[k] = m
    return m


def objeto(nome, verts, faces, material, suave=45):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.validate()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = suave > 0
    if suave > 0:
        me.use_auto_smooth = True
        me.auto_smooth_angle = math.radians(suave)
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(material)
    return ob


class Malha:
    """Accumulates vertices/faces of one part (one MeshPart in game)."""

    def __init__(self):
        self.v, self.f = [], []

    def add(self, verts, faces):
        o = len(self.v)
        self.v += [Vector(x) for x in verts]
        self.f += [tuple(i + o for i in fc) for fc in faces]

    def anel_faces(self, a, b, n, fechado=True):
        """quads between ring a (start index) and ring b, n verts each."""
        r = range(n) if fechado else range(n - 1)
        return [(a + i, a + (i + 1) % n, b + (i + 1) % n, b + i) for i in r]


def lathe(m, perfil, lados, centro=Vector((0, 0, 0)), raio_fn=None):
    """Revolves [(r, z)] around Z. r == 0 -> single pole vertex. raio_fn(i_ring, j, ang) -> radius multiplier."""
    o = len(m.v)
    idx = []
    for i, (r, z) in enumerate(perfil):
        if r <= 1e-6:
            idx.append(("p", len(m.v)))
            m.v.append(centro + Vector((0, 0, z)))
        else:
            idx.append(("r", len(m.v)))
            for j in range(lados):
                a = TAU * j / lados
                k = raio_fn(i, j, a) if raio_fn else 1.0
                m.v.append(centro + Vector((math.cos(a) * r * k, math.sin(a) * r * k, z)))
    for (ta, a), (tb, b) in zip(idx, idx[1:]):
        for j in range(lados):
            j2 = (j + 1) % lados
            if ta == "r" and tb == "r":
                m.f.append((a + j, a + j2, b + j2, b + j))
            elif ta == "p" and tb == "r":
                m.f.append((a, b + j2, b + j))
            elif ta == "r" and tb == "p":
                m.f.append((a + j, a + j2, b))
    return o


def tubo(m, pts, raios, lados=8, tampa=True, sec=None):
    """Tube along pts (Vectors) with per-point radius; parallel-transport frames. sec = list of (x, y) unit section."""
    sec = sec or [(math.cos(TAU * j / lados), math.sin(TAU * j / lados)) for j in range(lados)]
    n = len(sec)
    t0 = (pts[1] - pts[0]).normalized()
    up = Vector((0, 0, 1)) if abs(t0.z) < 0.9 else Vector((1, 0, 0))
    nrm = t0.cross(up).normalized()
    ini = len(m.v)
    tprev = t0
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        ax = tprev.cross(t)
        if ax.length > 1e-6:
            ang = math.asin(max(-1, min(1, ax.length)))
            nrm = (Matrix.Rotation(ang, 3, ax.normalized()) @ nrm).normalized()
        tprev = t
        bi = t.cross(nrm).normalized()
        for (x, y) in sec:
            m.v.append(p + nrm * (x * raios[i]) + bi * (y * raios[i]))
    for i in range(len(pts) - 1):
        m.f += m.anel_faces(ini + i * n, ini + (i + 1) * n, n)
    if tampa:
        for k, i in ((0, 0), (1, len(pts) - 1)):
            c = len(m.v)
            m.v.append(pts[i].copy())
            for j in range(n):
                a, b = ini + i * n + j, ini + i * n + (j + 1) % n
                m.f.append((c, b, a) if k == 0 else (c, a, b))


def esfera(m, c, r, seg=10, aneis=6, esc=(1, 1, 1)):
    perfil = [(r * math.sin(math.pi * i / aneis), -r * math.cos(math.pi * i / aneis)) for i in range(aneis + 1)]
    o = len(m.v)
    lathe(m, perfil, seg)
    for i in range(o, len(m.v)):
        v = m.v[i]
        m.v[i] = Vector((v.x * esc[0], v.y * esc[1], v.z * esc[2])) + c


def transformar(m, desde, mat4):
    for i in range(desde, len(m.v)):
        m.v[i] = mat4 @ m.v[i]


# ----------------------------------------------------------------------------------------------- landmarks
def arco():
    A, B, L = Malha(), Malha(), Malha()
    N, RI, RO, D, ch = 13, 34.5, 39.5, 2.0, 0.55
    # chamfered rectangle section in the (radial, y) plane
    sec = [(RI + ch, -D), (RO - ch, -D), (RO, -D + ch), (RO, D - ch), (RO - ch, D), (RI + ch, D), (RI, D - ch), (RI, -D + ch)]
    for i in range(N):
        m = A if i % 2 == 0 else B
        a0, a1 = math.pi * i / N + 0.006, math.pi * (i + 1) / N - 0.006
        ini = len(m.v)
        passos = 4
        for s in range(passos + 1):
            a = a0 + (a1 - a0) * s / passos
            for (r, y) in sec:
                m.v.append(Vector((math.cos(a) * r, y, math.sin(a) * r)))
        for s in range(passos):
            m.f += m.anel_faces(ini + s * 8, ini + (s + 1) * 8, 8)
        m.f.append(tuple(ini + k for k in reversed(range(8))))
        m.f.append(tuple(ini + passos * 8 + k for k in range(8)))
    for y in (-D - 0.35, D + 0.35):
        pts = [Vector((math.cos(a) * 36.2, y, math.sin(a) * 36.2)) for a in [math.pi * (0.02 + 0.96 * k / 56) for k in range(57)]]
        tubo(L, pts, [0.45] * len(pts), lados=8)
    return [("Pedra_A", A, mat("pedra_a", (255, 120, 150), 0.45), 35), ("Pedra_B", B, mat("pedra_b", (245, 245, 250), 0.45), 35),
            ("Luz", L, mat("luz", (255, 236, 90), 0.3, 6), 60)]


def palmeira():
    T, F, C = Malha(), Malha(), Malha()
    H = 13.0
    def eixo(t):
        return Vector((2.6 * t * t, 0.4 * math.sin(t * 3), H * t))
    pts, rs = [], []
    seg = 11
    for k in range(seg):  # sawtooth rings: wide at the bottom of each segment, narrow at the top
        for u, extra in ((0.0, 0.13), (0.82, -0.04)):
            t = (k + u) / seg
            pts.append(eixo(t))
            rs.append((0.78 - 0.32 * t) + extra)
    pts.append(eixo(1.0)); rs.append(0.42)
    tubo(T, pts, rs, lados=10)
    topo = eixo(1.0)
    for k in range(8):
        ang = TAU * k / 8 + 0.3 * h1(k)
        d = Vector((math.cos(ang), math.sin(ang), 0))
        lado = Vector((-d.y, d.x, 0))
        comp = 6.4 + 1.2 * h1(k + 9)
        queda = 0.75 + 0.5 * h1(k + 3)
        n = 12
        ini = len(F.v)
        for i in range(n + 1):
            s = i / n
            c = topo + d * (comp * s) + Vector((0, 0, 1.4 * s - 4.2 * queda * s * s))
            w = (1.55 * math.sin(math.pi * min(1, s * 1.05)) ** 0.6 + 0.04) * (1.0 if i % 2 == 0 else 0.62)
            F.v += [c - lado * w + Vector((0, 0, -0.35 * w)), c + Vector((0, 0, 0.12)), c + lado * w + Vector((0, 0, -0.35 * w)),
                    c + Vector((0, 0, -0.06))]
        for i in range(n):
            a, b = ini + i * 4, ini + (i + 1) * 4
            F.f += [(a, a + 1, b + 1, b), (a + 1, a + 2, b + 2, b + 1), (a + 2, a + 3, b + 3, b + 2), (a + 3, a, b, b + 3)]
    for k in range(4):
        ang = TAU * k / 4 + 0.6
        esfera(C, topo + Vector((math.cos(ang) * 0.7, math.sin(ang) * 0.7, -0.75)), 0.55, 10, 7)
    return [("Tronco", T, mat("tronco", (165, 112, 66), 0.8), 50), ("Folhas", F, mat("folhas", (60, 190, 80), 0.6), 70),
            ("Cocos", C, mat("cocos", (120, 80, 50), 0.6), 60)]


def pinheiro():
    T, F, N = Malha(), Malha(), Malha()
    lathe(T, [(0.75, 0), (0.62, 0.8), (0.5, 4.5), (0, 4.6)], 10)
    P = 11
    for j in range(4):
        zb = 3.2 + j * 2.9
        R = 5.0 - j * 1.05
        alt = 5.0 - j * 0.45
        def estrela(i, k, a, j=j):
            return 1.0 if k % 2 == 0 else 0.8
        lathe(F, [(0.35 * R, zb + 0.7), (R, zb - 0.25), (0.62 * R, zb + alt * 0.45), (0.25 * R, zb + alt * 0.8), (0, zb + alt)],
              P * 2, raio_fn=lambda i, k, a: (1.0 if k % 2 == 0 else 0.8) if i in (1, 2) else 1.0)
        # snow cap: the upper part of the tier, a hair bigger, with a wavy rim
        lathe(N, [(0.66 * R * 1.04, zb + alt * 0.42), (0.6 * R * 1.03, zb + alt * 0.5), (0.27 * R * 1.05, zb + alt * 0.8), (0, zb + alt + 0.12)],
              P * 2, raio_fn=lambda i, k, a: (1.0 + 0.12 * math.sin(a * 5 + j)) if i == 0 else (1.0 if k % 2 == 0 else 0.85) if i == 1 else 1.0)
    return [("Tronco", T, mat("tronco", (110, 75, 50), 0.8), 50), ("Folhas", F, mat("folhas", (40, 130, 70), 0.6), 40),
            ("Neve", N, mat("neve", (250, 252, 255), 0.4), 50)]


def cristal():
    B, C = Malha(), Malha()
    perfil = [(0, -0.2), (3.0, 0.0), (3.4, 0.8), (2.6, 1.6), (1.2, 2.0), (0, 2.1)]
    lathe(B, perfil, 14, raio_fn=lambda i, j, a: 0.82 + 0.3 * h1(i * 31 + j * 7))
    lista = [(0, 0, 9.5, 1.1, 0, 0)] + [(2.0 * math.cos(TAU * k / 10 + 0.4), 2.0 * math.sin(TAU * k / 10 + 0.4), 3.5 + 4.5 * h1(k + 5),
                                          0.5 + 0.45 * h1(k + 11), 0.45 + 0.25 * h1(k + 2), TAU * k / 10 + 0.4) for k in range(10)]
    for (x, y, alt, r, incl, ang) in lista:
        ini = len(C.v)
        lathe(C, [(r, 0), (r * 1.05, alt * 0.72), (0, alt)], 6)
        rot = Matrix.Rotation(ang, 4, "Z") @ Matrix.Rotation(incl, 4, "Y") @ Matrix.Rotation(-ang, 4, "Z")
        transformar(C, ini, Matrix.Translation((x, y, 1.0)) @ rot @ Matrix.Rotation(ang * 2, 4, "Z"))
    return [("Base", B, mat("base", (90, 90, 130), 0.85), 50), ("Cristal", C, mat("cristal", (120, 230, 255), 0.1, 2.5), 0)]


def cogumelo():
    S, Cp, P = Malha(), Malha(), Malha()
    lathe(S, [(1.45, 0), (1.2, 0.5), (0.95, 1.6), (0.92, 3.0), (1.05, 4.6), (1.25, 5.8), (0, 6.0)], 24)
    perfil = [(0, 9.8), (1.6, 9.7), (3.1, 9.3), (4.4, 8.6), (5.5, 7.6), (6.2, 6.6), (6.35, 6.0), (6.0, 5.6), (5.2, 5.7),
              (3.6, 5.95), (1.5, 6.1), (0, 6.15)]
    lathe(Cp, perfil, 40)
    for k in range(9):  # spots on the cap surface (profile interpolation by height)
        a = TAU * k / 9 + h1(k) * 0.5
        alto = k % 3 == 0
        r, z = (2.0, 9.45) if alto else (4.7, 8.35) if k % 3 == 1 else (5.75, 7.2)
        nrm = Vector((math.cos(a) * (r / 6.3), math.sin(a) * (r / 6.3), (z - 6.0) / 4.0)).normalized()
        c = Vector((math.cos(a) * r, math.sin(a) * r, z))
        ini = len(P.v)
        esfera(P, Vector((0, 0, 0)), 0.85 + 0.25 * h1(k + 4), 10, 5, (1, 1, 0.35))
        rot = Vector((0, 0, 1)).rotation_difference(nrm).to_matrix().to_4x4()
        transformar(P, ini, Matrix.Translation(c) @ rot)
    return [("Caule", S, mat("caule", (250, 240, 220), 0.6), 50), ("Chapeu", Cp, mat("chapeu", (255, 70, 80), 0.4), 50),
            ("Pintas", P, mat("pintas", (255, 255, 255), 0.4), 60)]


def pirulito():
    Pa, A, B, Mi = Malha(), Malha(), Malha(), Malha()
    lathe(Pa, [(0.28, 0), (0.28, 8.6), (0, 8.7)], 10)
    cz, R, rt = 12.6, 4.6, 0.46
    esp = 2 * rt * 0.98
    b = 2 * esp / TAU
    for m, fase in ((A, 0.0), (B, math.pi)):
        pts, rs = [], []
        th = 0.35
        while b * th < R - rt:
            r = b * th
            a = th + fase
            pts.append(Vector((math.cos(a) * r, 0, cz + math.sin(a) * r)))
            rs.append(rt * min(1, 0.5 + th / 3))
            th += max(0.12, 0.55 / max(1, r))
        tubo(m, pts, rs, lados=8)
    ini = len(Mi.v)
    lathe(Mi, [(0, -0.25), (R - 0.3, -0.25), (R - 0.3, 0.25), (0, 0.25)], 32)
    transformar(Mi, ini, Matrix.Translation((0, 0, cz)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    esfera(Mi, Vector((0, 0, cz)), 0.75, 10, 6)
    return [("Palito", Pa, mat("palito", (250, 250, 250), 0.5), 50), ("Espiral_A", A, mat("esp_a", (255, 90, 160), 0.25), 60),
            ("Espiral_B", B, mat("esp_b", (250, 250, 255), 0.25), 60), ("Miolo", Mi, mat("miolo", (255, 200, 225), 0.3), 40)]


def planeta():
    P, Fx, Cr, An = Malha(), Malha(), Malha(), Malha()
    R = 5.0
    esfera(P, Vector((0, 0, 0)), R, 32, 18)
    for (l0, l1) in ((0.18, 0.36), (-0.52, -0.40)):
        perfil = [(R * 1.012 * math.cos(l), R * 1.012 * math.sin(l)) for l in (l0, (l0 + l1) / 2, l1)]
        lathe(Fx, perfil, 32)
        lathe(Fx, list(reversed([(r * 0.99, z * 0.99) for r, z in perfil])), 32)
    for k in range(6):
        lat, lon = (h1(k + 2) - 0.5) * 1.6, TAU * h1(k + 7)
        nrm = Vector((math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon), math.sin(lat)))
        ini = len(Cr.v)
        rr = 0.6 + 0.6 * h1(k)
        lathe(Cr, [(0, 0.05), (rr * 0.7, -0.02), (rr, 0.08), (rr * 1.15, 0.0)], 12)
        rot = Vector((0, 0, 1)).rotation_difference(nrm).to_matrix().to_4x4()
        transformar(Cr, ini, Matrix.Translation(nrm * R * 0.995) @ rot)
    lathe(An, [(6.6, 0.0), (8.4, 0.12), (10.6, 0.0), (8.4, -0.12), (6.6, 0.0)], 64)
    return [("Planeta", P, mat("planeta", (140, 100, 255), 0.5), 60), ("Faixas", Fx, mat("faixas", (255, 170, 120), 0.5), 60),
            ("Crateras", Cr, mat("crateras", (90, 60, 170), 0.6), 60), ("Anel", An, mat("anel", (0, 255, 230), 0.3, 3), 30)]


def vulcao():
    Ro, La = Malha(), Malha()
    perfil = [(0, 0), (7.4, 0), (7.0, 0.9), (5.8, 2.2), (4.6, 3.6), (3.4, 5.0), (2.5, 6.2), (2.7, 6.6), (2.1, 6.35), (0, 5.9)]
    def bruto(i, j, a):
        return 1.0 if i in (0, len(perfil) - 1) else 0.86 + 0.26 * h1(i * 13 + j * 5) + 0.06 * math.sin(a * 3 + i)
    lathe(Ro, perfil, 30, raio_fn=bruto)
    lathe(La, [(0, 6.05), (2.0, 6.02), (0, 5.97)], 16)
    for k in range(4):
        a0 = TAU * k / 4 + 0.5
        pts, rs = [], []
        for i in range(13):
            s = i / 12
            r = 2.6 + s * 4.5
            z = 6.4 - s * 6.0 - 0.6 * s * s
            a = a0 + 0.25 * math.sin(s * 5 + k)
            pts.append(Vector((math.cos(a) * r * 1.03, math.sin(a) * r * 1.03, max(0.15, z))))
            rs.append(0.55 * (1 - 0.6 * s) + 0.12)
        tubo(La, pts, rs, lados=6, sec=[(math.cos(t), 0.45 * math.sin(t)) for t in [TAU * j / 6 for j in range(6)]])
    return [("Rocha", Ro, mat("rocha", (58, 46, 52), 0.85), 35), ("Lava", La, mat("lava", (255, 110, 20), 0.3, 8), 60)]


LANDMARKS = {"arco": arco, "palmeira": palmeira, "pinheiro": pinheiro, "cristal": cristal, "cogumelo": cogumelo,
             "pirulito": pirulito, "planeta": planeta, "vulcao": vulcao}


def limpar():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def montar(nome, desloc=Vector((0, 0, 0)), esc=1.0):
    obs = []
    for (parte, m, material, suave) in LANDMARKS[nome]():
        ob = objeto(parte, [desloc + v * esc for v in m.v], m.f, material, suave)
        obs.append(ob)
    return obs


def exportar(nome):
    limpar()
    obs = montar(nome)
    d = os.path.join(OUT, nome)
    os.makedirs(d, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    glb = os.path.join(d, nome + ".glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
    partes = {o.name: tris(o) for o in obs}
    mn = [min(v.co[i] for o in obs for v in o.data.vertices) for i in range(3)]
    mx = [max(v.co[i] for o in obs for v in o.data.vertices) for i in range(3)]
    caixas, malha = {}, {}
    for o in obs:  # Roblox axes: (x, z, -y); bbox -> MeshPart Size/Position; triangles -> tests/shoot.js preview
        rv = [(v.co.x, v.co.z, -v.co.y) for v in o.data.vertices]
        a = [min(v[i] for v in rv) for i in range(3)]
        b = [max(v[i] for v in rv) for i in range(3)]
        caixas[o.name] = [[round(x, 3) for x in a], [round(x, 3) for x in b]]
        o.data.calc_loop_triangles()
        malha[o.name] = {"v": [round(x, 3) for v in rv for x in v], "i": [i for t in o.data.loop_triangles for i in t.vertices]}
    info = {"nome": nome, "tris": sum(partes.values()), "partes": partes, "ok_orcamento": sum(partes.values()) <= ORCAMENTO,
            "bbox_blender": [round(mx[i] - mn[i], 2) for i in range(3)], "caixas_roblox": caixas}
    json.dump(info, open(os.path.join(d, nome + "_info.json"), "w"), indent=1)
    json.dump(malha, open(os.path.join(d, nome + "_malha.json"), "w"), separators=(",", ":"))
    print("MALHA", json.dumps(info))
    return info


def folha(png):
    limpar()
    sc = bpy.context.scene
    lista = list(LANDMARKS)
    largura = {"arco": 0.16}
    for i, n in enumerate(lista):
        x = (i % 4 - 1.5) * 16
        y = (i // 4) * 18
        z = 5.5 if n == "planeta" else 0
        montar(n, Vector((x, y, z)), largura.get(n, 1.0))
    chao = objeto("Chao", [(-80, -40, 0), (80, -40, 0), (80, 80, 0), (-80, 80, 0)], [(0, 1, 2, 3)], mat("chao", (120, 200, 255), 0.7), 0)
    _ = chao
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    cam.location = (0, -62, 34)
    cam.rotation_euler = (math.radians(66), 0, 0)
    cam.data.lens = 34
    sc.camera = cam
    sol = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", "SUN"))
    sol.data.energy = 4.0
    sol.data.angle = math.radians(8)
    sol.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
    sc.collection.objects.link(sol)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.45, 0.65, 1.0, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sc.world = w
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = AMOSTRAS
    sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    sc.view_settings.view_transform = "AgX" if "AgX" in [v.identifier for v in type(sc.view_settings).bl_rna.properties["view_transform"].enum_items] else "Filmic"
    sc.render.filepath = png
    bpy.ops.render.render(write_still=True)
    print("FOLHA", png)


if __name__ == "__main__":
    nomes = list(LANDMARKS) if QUAL == "todos" else [QUAL]
    res = [exportar(n) for n in nomes]
    ruins = [r["nome"] for r in res if not r["ok_orcamento"]]
    if QUAL == "todos":  # bounding boxes per part for the mock loader (tests/cenario_caixas.lua)
        with open(os.path.join(OUT, "cenario_caixas.lua"), "w") as f:
            f.write("-- GERADO por tools/modelagem/cenario_param.py: caixas (Roblox) de cada parte das malhas do cenário.\nreturn {\n")
            for r in res:
                f.write("\t%s = {\n" % r["nome"])
                for k, (a, b) in sorted(r["caixas_roblox"].items()):
                    f.write("\t\t%s = { {%s}, {%s} },\n" % (k, ", ".join(map(str, a)), ", ".join(map(str, b))))
                f.write("\t},\n")
            f.write("}\n")
    print("ORCAMENTO", "OK" if not ruins else "ACIMA: " + ", ".join(ruins))
    if FOLHA:
        folha(FOLHA)
