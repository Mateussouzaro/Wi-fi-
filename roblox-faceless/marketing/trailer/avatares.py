# avatares.py: os três personagens principais (dono, convidado e peixe), esculpidos a partir das fotos dos avatares.
# Blender local do personagem: +Y frente, +X direita dele, Z para cima, pés em 0. Fotos: 700 px, X = (uc - px) * k.
import bpy, bmesh, math, os, numpy as np
from mathutils import Matrix, Vector
P = os.environ.get("ESTUDIO", "/tmp/estudio") + "/avatar/"
RG = np.random.default_rng(11); MATS, MESHES = {}, {}
AN = np.linspace(-1, 1, 6); RS = np.array([*AN, .5, 0, -.5, -1.]); RH = np.array([*(np.sqrt(1 - AN ** 2)), -.22, -.28, -.22, 0]); RU = np.array([0, .2, .4, .6, .8, 1, .75, .5, .25, 0])


def mat(n, img=None, cor=(.5, .5, .5), rug=.7, esp=.35, relevo=0, esc=60, ilha=None, mistura=None):
    if n in MATS: return MATS[n]
    m = bpy.data.materials.new("av_" + n); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = rug; b.inputs["Specular IOR Level"].default_value = esp
    if img:
        i = t.nodes.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(P + "tex/" + img + ".png", check_existing=True); i.extension = "EXTEND"; i.interpolation = "Cubic"; t.links.new(i.outputs["Color"], b.inputs["Base Color"])
    elif ilha:
        g = t.nodes.new("ShaderNodeNewGeometry"); r = t.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = (*[ilha[0]] * 3, 1), (*[ilha[1]] * 3, 1); t.links.new(g.outputs["Random Per Island"], r.inputs[0]); t.links.new(r.outputs[0], b.inputs["Base Color"])
    else: b.inputs["Base Color"].default_value = (*cor, 1)
    if relevo:
        c = t.nodes.new("ShaderNodeTexCoord"); z = t.nodes.new("ShaderNodeTexNoise"); z.inputs["Scale"].default_value = esc; z.inputs["Detail"].default_value = 3; u = t.nodes.new("ShaderNodeBump"); u.inputs["Strength"].default_value = relevo; u.inputs["Distance"].default_value = .02
        t.links.new(c.outputs["Object"], z.inputs["Vector"]); t.links.new(z.outputs["Fac"], u.inputs["Height"]); t.links.new(u.outputs[0], b.inputs["Normal"])
    MATS[n] = m; return m


class Malha:
    def __init__(s): s.v, s.f, s.uv, s.m, s.liso, s.nr, s.n = [], [], [], [], [], [], 0
    def junta(s, V, F, UV, m, liso=True, N=None): V, F = np.asarray(V, float).reshape(-1, 3), np.asarray(F, int); s.nr.append(np.zeros((len(V), 3)) if N is None else np.asarray(N, float).reshape(-1, 3)); s.v.append(V); s.uv.append(np.asarray(UV, float).reshape(-1, 2)); s.f.append(F + s.n); s.m.append(np.full(len(F), m)); s.liso.append(np.full(len(F), liso)); s.n += len(V)
    def grade(s, V, UV, m, liso=True):
        a, b = V.shape[:2]; i = (np.arange(a - 1)[:, None] * b + np.arange(b - 1)[None]).ravel(); s.junta(V, np.stack([i, i + b, i + b + 1, i + 1], -1), UV, m, liso)
    def faz(s, nome, mats):
        V, UV = np.concatenate(s.v), np.concatenate(s.uv); L = []; T = []
        for f in s.f: L.append(f.ravel()); T.append(np.full(len(f), f.shape[1]))
        L, T = np.concatenate(L), np.concatenate(T); me = bpy.data.meshes.new(nome); me.vertices.add(len(V)); me.vertices.foreach_set("co", V.astype(np.float32).ravel()); me.loops.add(len(L)); me.loops.foreach_set("vertex_index", L.astype(np.int32)); me.polygons.add(len(T))
        me.polygons.foreach_set("loop_start", np.concatenate([[0], np.cumsum(T)[:-1]]).astype(np.int32)); me.polygons.foreach_set("material_index", np.concatenate(s.m).astype(np.int32)); me.polygons.foreach_set("use_smooth", np.concatenate(s.liso))
        me.uv_layers.new(name="UV").data.foreach_set("uv", UV[L].astype(np.float32).ravel()); me.update(calc_edges=True); NR = np.concatenate(s.nr); (me.normals_split_custom_set_from_vertices(NR.tolist()) if np.abs(NR).max() > 0 else None); [me.materials.append(m) for m in mats]; return me


def cat(Q, n):
    Q = np.array(Q, float); Q = np.concatenate([[2 * Q[0] - Q[1]], Q, [2 * Q[-1] - Q[-2]]]); d = np.linalg.norm(np.diff(Q[1:-1], axis=0), axis=1); s = np.concatenate([[0], np.cumsum(d)]) / d.sum(); R = []
    for t in np.linspace(0, 1, n):
        i = min(np.searchsorted(s, t, "right") - 1, len(d) - 1); u = (t - s[i]) / (s[i + 1] - s[i]); a, b, c, e = Q[i:i + 4]; R.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - e) * u * u + (3 * b - a - 3 * c + e) * u ** 3))
    return np.array(R)


nz = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)


def fita(M, C, N, w, col, m, gordo=.34, teto=.075):
    """mecha 3D: C = linha do meio, N = para fora, w = largura em cada ponto, col = (u0, du) na textura."""
    T = nz(np.gradient(C, axis=0)); N = nz(N - (N * T).sum(1, keepdims=True) * T); S = np.cross(T, N); h = np.minimum(gordo * w, teto)
    V = C[:, None] + S[:, None] * (RS[None, :, None] * w[:, None, None] * .5) + N[:, None] * (RH[None, :, None] * h[:, None, None]); t = np.linspace(1, 0, len(C)); UV = np.stack([np.broadcast_to(col[0] + RU * col[1], V.shape[:2]), np.broadcast_to(t[:, None], V.shape[:2])], -1); M.grade(V, UV, m)


PERF = ([0, .10, .42, .72, .88, .96, 1], [.72, .90, 1, .74, .42, .19, .0])


def mecha(M, F, pts, w, tom, camada=0., n=16, perf=PERF, arco=.04, toe=0.):
    """pts em pixels da foto; F = (uc, vc, k, giro, funcao de profundidade)."""
    uc, vc, k, gi, prof = F; p = cat(pts, n); t = np.linspace(0, 1, n); X, Z = (uc - p[:, 0]) * k, (vc - p[:, 1]) * k; Y = prof(X, Z) + camada + arco * np.sin(np.pi * t) - toe * t ** 2; X = X + gi * Y
    N = np.stack([X * .85, np.maximum(Y, .1) * 1.25, np.clip(Z, 0, 1) * .5], -1); a, b = dict(n=(0, .5), claro=(.5, .25), esc=(.75, .25))[tom]; du = b * min(.9, .16 + w / 90) * .6; fita(M, np.stack([X, Y, Z], -1), N, w * k * np.interp(t, *perf), (a + RG.uniform(.01, b - du - .01), du), 0)


def tufos(M, C, D, L, W, m, N=None):
    """pelo do gorro: pirâmides finas."""
    D = nz(D); A = nz(np.cross(D, nz(RG.normal(size=D.shape)))); B = np.cross(D, A); L, W = np.asarray(L)[:, None], np.asarray(W)[:, None]; V = np.stack([C + A * W, C - A * W * .5 + B * W * .55, C - A * W * .5 - B * W * .55, C + D * L], 1); i = np.arange(len(C))[:, None] * 4
    M.junta(V, np.concatenate([i + [0, 1, 3], i + [1, 2, 3], i + [2, 0, 3]]), np.zeros((len(C) * 4, 2)), m, N is not None, None if N is None else nz(np.repeat(N, 4, 0) + .55 * nz(V - V.mean(1, keepdims=True)).reshape(-1, 3)))


def tubo(M, C, r, m, lados=14, uv=(.5, .5)):
    T = nz(np.gradient(C, axis=0)); A = nz(np.cross(T, [0.13, 1, .2])); B = np.cross(T, A); a = np.linspace(0, 2 * math.pi, lados + 1); r = np.broadcast_to(np.asarray(r, float), len(C)); V = C[:, None] + (A[:, None] * np.cos(a)[None, :, None] + B[:, None] * np.sin(a)[None, :, None]) * r[:, None, None]; M.grade(V, np.full((*V.shape[:2], 2), .5), m)


def bola(M, c, r, m, a=18, b=10): 
    u, v = np.meshgrid(np.linspace(0, 2 * math.pi, a + 1), np.linspace(.01, math.pi - .01, b), indexing="ij"); M.grade(np.array(c) + np.stack([np.sin(v) * np.cos(u), np.sin(v) * np.sin(u), np.cos(v)], -1) * np.array(r), np.full((*u.shape, 2), .5), m)


def anel(M, c, r, m, eixo=(0, 1, 0), fino=.0075): 
    e = nz(np.array(eixo, float)); A = nz(np.cross(e, [.3, .2, 1])); B = np.cross(e, A); a = np.linspace(0, 2 * math.pi, 22); tubo(M, np.array(c) + r * (np.cos(a)[:, None] * A + np.sin(a)[:, None] * B), fino, m, 6)


def cabeca_base(nome, pele, F, caixa_px):
    """bloco arredondado; a frente recebe o rosto pintado."""
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1.2); bmesh.ops.bevel(b, geom=list(b.edges), offset=.27, segments=7, profile=.5, affect="EDGES"); me = bpy.data.meshes.new(nome); uv = b.loops.layers.uv.new("UV"); x0, y0, w, h = caixa_px; uc, vc, k, gi, _ = F
    for f in b.faces:
        f.smooth = True
        for l in f.loops:
            c = l.vert.co; px, py = (uc - (c.x - gi * .6) / k, vc - c.z / k) if f.normal.y > .12 else (x0 + 30, y0 + h * .62); l[uv].uv = ((px - x0) / w, 1 - (py - y0) / h)
    b.to_mesh(me); b.free(); me.materials.append(pele); return me


# ---------- dono: gorro preto de Natal, cabelo loiro ----------
def topo(M, F, raio=(.93, .84, .86), baixo=(66, 60), tons=("esc", "n"), arco=180, n=58):
    """cabelo do alto da cabeça (para quem não usa gorro): mechas saindo do redemoinho."""
    for cam in (0, 1):
        for i in range(n):
            f = 2 * math.pi * (i + .5 * cam) / n + RG.uniform(-.04, .04); fr = math.cos(f); fim = math.radians(baixo[0] + baixo[1] * min(1, (1 - fr) / 1.15) + RG.uniform(-5, 7)); th = np.linspace(math.radians(5), fim, 13); r = np.array(raio) + .035 * cam
            if abs((math.degrees(f) + 180) % 360 - 180) > arco: continue
            C = np.stack([r[0] * np.sin(th) * math.sin(f + .22), r[1] * np.sin(th) * math.cos(f + .22) - .04, r[2] * np.cos(th) + .02], -1); w = np.interp(np.linspace(0, 1, 13), [0, .3, .75, 1], [.03, .12, .13, .0]) * RG.uniform(.9, 1.25); a, b = dict(esc=(.75, .25), n=(0, .5))[tons[cam]]; fita(M, C, C.copy(), w, (a + RG.uniform(.01, b - .09), .08), 0, .3, .05)


def touca(M):
    a = np.linspace(0, 2 * math.pi, 181); V = [np.stack([.90 * np.cos(a) * c * (1 + .014 * np.sin(a * 40)), .84 * np.sin(a) * c * (1 + .014 * np.sin(a * 40)) - .02, np.full(181, z) + .06 * np.sin(a) * c], -1) for z, c in ((.36, 1), (.50, 1.0), (.66, .96), (.80, .86), (.92, .70), (1.0, .48), (1.04, .24), (1.05, .0))]; V = np.array(V); M.grade(V, np.full((*V.shape[:2], 2), .5), 0)
    V = np.array([np.stack([(.90 + e) * np.cos(a) * (1 + .020 * np.sin(a * 40)), (.84 + e) * np.sin(a) * (1 + .020 * np.sin(a * 40)) - .02, np.full(181, z) + .06 * np.sin(a)], -1) for e, z in ((-.02, .30), (.06, .29), (.085, .34), (.09, .44), (.085, .54), (.06, .585), (-.02, .59))]); M.grade(V, np.full((*V.shape[:2], 2), .5), 0)


def cabeca_dono(cor="loiro", chapeu="gorro", quem="dono"):
    ft = lambda X, Z: .765 * np.sqrt(np.maximum(.02, 1 - np.minimum(np.abs(X) / 1.15, 1) ** 2.4)); ft = ft if chapeu else (lambda g: lambda X, Z: g(X, Z) * np.sqrt(np.maximum(.03, 1 - np.clip((Z - .40) / .50, 0, 1) ** 2)))(ft); F = (388, 455, .003488, 0, ft); M = Malha(); k = F[2]; sobe = lambda p: p if chapeu else [(388 + (p[0][0] - 388) * .10, 205), (388 + (p[0][0] - 388) * .58, 238), (388 + (p[1][0] * .35 + p[0][0] * .65 - 388) * .98, 300)] + list(p[1:])
    # base escura, para não aparecer testa entre as mechas
    for i in range(46):
        x = 196 + 382 * (i + .5) / 46 + RG.uniform(-5, 5); f = (x - 388) / 200; mecha(M, F, [(388 + (x - 388) * .74, 322), (x, 372), (x + f * 46, 420), (x + f * 84, 448 + RG.uniform(-6, 26) + 12 * abs(f))], 34, "esc" if i % 3 else "n", -.075, 9)
    E = [([(215, 345), (185, 362), (155, 372), (138, 368), (123, 340)], 14), ([(225, 350), (190, 372), (160, 383), (140, 383), (122, 359)], 14), ([(235, 355), (195, 385), (160, 405), (135, 410), (110, 392)], 16), ([(250, 340), (215, 395), (175, 430), (145, 428), (109, 414)], 40), ([(262, 340), (225, 405), (185, 445), (150, 458), (115, 455)], 28), ([(275, 338), (240, 420), (200, 460), (165, 482), (115, 481)], 44), ([(285, 338), (255, 430), (220, 480), (185, 505), (138, 502)], 42), ([(295, 336), (270, 430), (240, 480), (205, 512), (170, 519)], 30), ([(305, 336), (282, 430), (255, 480), (225, 515), (197, 519)], 28), ([(312, 336), (295, 430), (275, 480), (255, 512), (225, 522)], 28), ([(320, 336), (302, 425), (283, 455), (285, 490), (305, 519)], 21), ([(330, 336), (312, 430), (300, 465), (306, 495), (328, 521)], 24), ([(338, 334), (325, 430), (325, 470), (335, 500), (367, 521)], 32),
         ([(372, 330), (365, 420), (358, 470), (365, 500), (386, 522)], 24), ([(395, 330), (398, 430), (403, 470), (414, 498), (431, 513)], 18), ([(418, 332), (425, 420), (415, 470), (395, 500), (376, 516)], 34), ([(440, 332), (447, 400), (443, 440), (428, 463), (419, 473)], 26), ([(462, 332), (468, 400), (460, 445), (445, 475), (425, 488)], 28), ([(478, 332), (487, 400), (480, 450), (465, 485), (445, 520)], 28), ([(494, 334), (500, 400), (494, 450), (482, 490), (455, 520)], 28), ([(507, 336), (514, 420), (517, 470), (510, 500), (490, 512)], 20),
         ([(515, 334), (537, 420), (547, 480), (542, 510), (520, 526)], 28), ([(525, 334), (555, 430), (575, 480), (600, 496), (645, 496)], 34), ([(530, 332), (570, 420), (600, 460), (630, 473), (672, 462)], 44), ([(540, 330), (590, 405), (620, 436), (650, 451), (686, 444)], 18), ([(545, 330), (600, 385), (640, 405), (660, 425), (664, 445)], 38), ([(555, 330), (610, 370), (645, 385), (670, 388), (693, 381)], 32), ([(575, 330), (610, 355), (640, 367), (670, 362), (692, 350)], 15), ([(585, 322), (612, 352), (628, 375), (631, 398), (625, 418)], 10), ([(572, 332), (600, 355), (625, 370), (645, 368), (655, 355)], 10)]
    for i, (p, w) in enumerate(E): lado = abs(p[-1][0] - 388) > 170; mecha(M, F, sobe(p), w * 1.1, "n", RG.uniform(-.018, .03), toe=0 if lado else .05, n=16 if chapeu else 22)
    mecha(M, F, sobe([(342, 326), (345, 380), (360, 430), (385, 465), (415, 476)]), 29, "claro", .065); mecha(M, F, sobe([(359, 326), (366, 375), (382, 415), (405, 445), (428, 454)]), 15, "claro", .095)
    # nuca e laterais de trás
    fb = lambda X, Z: -.62 + .55 * np.minimum(np.abs(X) / .8, 1) ** 2; G = (388, 455, k, 0, fb)
    for p, w in (([(400, 540), (393, 600), (393, 660)], 62), ([(330, 560), (345, 615), (372, 645)], 40), ([(455, 560), (435, 615), (410, 647)], 40), ([(300, 560), (312, 615), (331, 636)], 36), ([(480, 560), (470, 615), (450, 636)], 36), ([(262, 540), (276, 605), (267, 637)], 40), ([(515, 540), (508, 605), (517, 637)], 40), ([(222, 480), (232, 560), (226, 600)], 44), ([(205, 470), (200, 530), (184, 560)], 38), ([(565, 440), (578, 500), (602, 559)], 40), ([(560, 470), (562, 550), (560, 600)], 34)): mecha(M, G, p, w, "esc", 0, 10); mecha(M, G, [(a + 6, b - 8) for a, b in p], w * .7, "n", .03, 10)
    for i in range(26):
        x = 210 + 356 * (i + .5) / 26; f = (x - 388) / 178; mecha(M, (388, 455, k, 0, lambda X, Z: -.72 + .5 * np.minimum(np.abs(X) / .82, 1) ** 2), [(x, 330), (x + f * 10, 430), (x + f * 14, 520), (x + f * 4, 575 + RG.uniform(-14, 40))], 46, "n" if i % 2 else "esc", 0, 9)
    if chapeu != "gorro":
        topo(M, F) if not chapeu else None; r = [M.faz("av_%s_cabelo" % quem, [mat(cor, "cabelo_" + cor, rug=.5, esp=.45)])]
        if chapeu == "touca": M = Malha(); touca(M); r.append(M.faz("av_%s_touca" % quem, [mat("touca", cor=(.045, .012, .016), rug=.92, esp=.15, relevo=.5, esc=55)]))
        return r, cabeca_base("av_%s_rosto" % quem, mat("rosto_" + quem, "rosto_" + quem, rug=.55, esp=.3), F, (180, 280, 420, 380))
    cab = M.faz("av_dono_cabelo", [mat("loiro", "cabelo_loiro", rug=.52, esp=.45)])
    # gorro: fatias da base à ponta, inclinado para trás; rabo dobrado para a direita dele
    M = Malha(); FA = [(318, 170, 598), (300, 172, 600), (270, 178, 594), (240, 183, 583), (210, 192, 570), (185, 205, 558), (160, 219, 541), (135, 236, 503), (112, 252, 454), (90, 270, 406), (70, 285, 379), (52, 300, 354), (42, 309, 337), (35, 317, 322)]; V = []
    a = np.linspace(0, 2 * math.pi, 73)
    for j, (y, l, r) in enumerate(FA):
        t = j / (len(FA) - 1); cx, rx = (388 - (l + r) / 2) * k, (r - l) / 2 * k; ry = rx * (.86 - .1 * t); d = 1 + .035 * np.sin(a * 3 + j * .55) * np.sin(math.pi * t) + .022 * np.sin(a * 7 - j * .9) * np.sin(math.pi * t); V.append(np.stack([cx + rx * np.cos(a) * d, -.06 + .05 * t + ry * np.sin(a) * d, np.full(len(a), (455 - y) * k) - .10 * (1 - t) * (1 - np.sin(a)) / 2 * 2], -1))
    V = np.array(V); M.grade(V, np.full((*V.shape[:2], 2), .5), 0)
    q = cat([(330, 40), (283, 62), (236, 108), (190, 165), (150, 235), (118, 305), (104, 365), (95, 425)], 40); t = np.linspace(0, 1, 40); C = np.stack([(388 - q[:, 0]) * k, .06 + .22 * np.sin(t * math.pi * .8), (455 - q[:, 1]) * k], -1); tubo(M, C, np.interp(t, [0, .15, .4, .7, .9, 1], [.03, .095, .118, .115, .07, .032]) * (1 + .05 * np.sin(t * 40)), 0, 20)
    # faixa de pelo: anel inclinado (a frente mais alta)
    ic = math.radians(10); c0 = np.array([-.075, .0, .475]); th = RG.uniform(0, 2 * math.pi, 2300); ph = RG.uniform(-2.1, 2.1, 2300); Rx, Ry, rv, rr = .815, .745, .165, .135; ce, se = np.cos(th), np.sin(th)
    def anel_p(ce, se, ph): 
        n = nz(np.stack([ce / Rx, se / Ry, 0 * ce], -1)); b = np.stack([Rx * ce, Ry * se, 0 * ce], -1); return b + n * (rr * np.cos(ph))[..., None] + np.array([0, 0, 1.]) * (rv * np.sin(ph))[..., None], n
    gira = lambda p: np.stack([p[..., 0], p[..., 1] * math.cos(ic) - p[..., 2] * math.sin(ic), p[..., 1] * math.sin(ic) + p[..., 2] * math.cos(ic)], -1)
    A, B = np.meshgrid(np.linspace(0, 2 * math.pi, 73), np.linspace(0, 2 * math.pi, 15), indexing="ij"); p, _ = anel_p(np.cos(A), np.sin(A), B); M.grade(c0 + gira(p * .985), np.full((*A.shape, 2), .5), 1)
    p, n = anel_p(ce, se, ph); tg = np.stack([se * Rx, -ce * Ry, 0 * ce], -1); D = nz(tg) * RG.uniform(.7, 1.1, (2300, 1)) * np.where(RG.random((2300, 1)) < .9, 1, -1) + n * RG.uniform(.10, .34, (2300, 1)) + np.array([0, 0, 1.]) * (np.sin(ph) * .42 + RG.normal(0, .20, 2300))[:, None]; NN = gira(n * np.cos(ph)[:, None] + np.array([0, 0, 1.]) * np.sin(ph)[:, None]); tufos(M, c0 + gira(p), gira(D), RG.uniform(.15, .26, 2300), RG.uniform(.036, .058, 2300), 2, NN)
    # pompom
    c = np.array([(388 - 96) * k, .24, (455 - 478) * k]); bola(M, c, (.185, .17, .195), 1); u = nz(RG.normal(size=(620, 3))); tufos(M, c + u * [.17, .155, .18], u + np.array([0, 0, -.75]) + RG.normal(0, .18, (620, 3)), RG.uniform(.13, .30, 620), RG.uniform(.034, .054, 620), 2, u)
    gor = M.faz("av_dono_gorro", [mat("gorro", cor=(.0135, .0135, .0155), rug=.50, esp=.5, relevo=.35, esc=26), mat("pelo_base", cor=(.42, .42, .43), rug=.95), mat("pelo", ilha=(.60, .93), rug=.9, esp=.1)])
    return [cab, gor], cabeca_base("av_dono_rosto", mat("rosto_dono", "rosto_dono", rug=.55, esp=.3), F, (180, 280, 420, 380))


# ---------- convidado: capuz de gato, cabelo branco com preto ----------
def cabeca_convidado():
    k, gi = .0041, .13; fg = lambda X, Z: .80 * np.sqrt(np.maximum(.05, 1 - np.minimum(np.abs(X) / 1.28, 1) ** 2.4)) * np.sqrt(np.maximum(.25, 1 - np.clip((Z - .42) / .62, 0, 1) ** 2)); F = (348, 341, k, gi, fg); M = Malha()
    for i in range(44):
        f = -1 + 2 * (i + .5) / 44; x = 362 + f * 128; mecha(M, F, [(362 + f * 14, 138), (362 + f * 84, 205), (x, 285), (x + f * 16, 338 + RG.uniform(-14, 14) + 18 * abs(f))], 36, "esc" if i % 3 else "n", -.075, 10, arco=.02)
    E = [([(350, 135), (300, 165), (250, 215), (205, 250), (144, 255)], 28, "n"), ([(352, 138), (300, 190), (255, 245), (215, 280), (167, 288)], 34, "n"), ([(354, 140), (305, 210), (265, 290), (215, 328), (154, 327)], 18, "esc"), ([(354, 140), (290, 215), (240, 290), (190, 337), (116, 347)], 44, "n"), ([(356, 142), (300, 230), (260, 310), (215, 357), (155, 365)], 28, "n"), ([(357, 142), (305, 240), (270, 320), (235, 372), (163, 408)], 38, "n"), ([(358, 142), (310, 250), (280, 330), (250, 387), (187, 420)], 32, "n"), ([(358, 145), (314, 250), (290, 322), (268, 372), (228, 402)], 26, "claro"),
         ([(340, 160), (310, 240), (295, 300), (287, 332), (264, 349)], 24, "n"), ([(345, 160), (318, 250), (304, 310), (316, 345), (349, 372)], 26, "n"), ([(348, 165), (330, 250), (322, 310), (338, 345), (365, 386)], 30, "n"), ([(330, 200), (314, 280), (300, 320), (302, 350), (314, 375)], 18, "esc"), ([(352, 165), (340, 230), (345, 300), (360, 345), (392, 372)], 26, "n"), ([(376, 215), (360, 285), (362, 330), (378, 352), (411, 374)], 40, "claro"), ([(402, 225), (388, 285), (382, 325), (392, 350), (413, 374)], 34, "n"), ([(412, 225), (416, 290), (406, 330), (388, 350), (358, 361)], 28, "claro"),
         ([(385, 140), (450, 188), (500, 226), (540, 245), (578, 246)], 26, "claro"), ([(384, 139), (452, 180), (500, 217), (536, 239), (572, 243)], 14, "n"), ([(385, 142), (455, 200), (515, 250), (560, 293), (618, 298)], 40, "n"), ([(384, 143), (450, 215), (505, 280), (540, 316), (592, 324)], 30, "n"), ([(383, 144), (445, 230), (495, 310), (530, 361), (586, 381)], 46, "n"), ([(382, 146), (440, 240), (475, 310), (500, 361), (551, 384)], 28, "n"), ([(380, 148), (430, 240), (468, 300), (486, 332), (471, 362)], 24, "n"), ([(378, 150), (425, 240), (450, 300), (464, 342), (498, 365)], 28, "n"), ([(402, 232), (440, 262), (467, 285), (469, 312), (454, 345)], 17, "claro"), ([(420, 250), (428, 300), (437, 330), (437, 350), (419, 366)], 16, "n"), ([(505, 320), (530, 355), (531, 380), (510, 403)], 17, "n"), ([(512, 325), (522, 368), (497, 394)], 14, "n"), ([(475, 262), (505, 276), (538, 277)], 13, "n"), ([(400, 300), (408, 335), (418, 352), (440, 358)], 13, "esc")]
    for p, w, tom in E: lado = abs(p[-1][0] - 366) > 100; mecha(M, F, p, w * 1.12, tom, RG.uniform(-.02, .03) + (.02 if tom == "claro" else 0), toe=0 if lado else .06)
    mecha(M, F, [(345, 150), (318, 178), (293, 220), (297, 280), (339, 311)], 13, "n", .07); mecha(M, F, [(362, 145), (342, 168), (344, 205), (370, 229), (412, 229)], 17, "n", .06); mecha(M, F, [(372, 143), (400, 165), (413, 200), (400, 245), (362, 305)], 13, "esc", .085); mecha(M, F, [(378, 142), (398, 180), (410, 215), (430, 262), (478, 279)], 12, "n", .09); mecha(M, F, [(380, 137), (388, 122), (386, 103), (376, 90), (363, 83)], 6, "claro", .06, 10)
    topo(M, F, (.70, .70, .80), (62, 52), ("esc", "n"), 128, 50)
    # pelo de dentro das orelhas
    fo = lambda X, Z: 0 * X + .21; O = (348, 341, k, 0, fo)
    for p, w in (([(262, 109), (235, 91), (205, 84)], 15), ([(248, 119), (225, 114), (202, 95)], 18), ([(236, 130), (203, 130), (181, 152)], 13), ([(236, 133), (205, 145), (187, 175)], 15), ([(233, 130), (209, 111), (203, 88)], 15), ([(440, 112), (470, 100), (500, 97)], 13), ([(445, 118), (480, 112), (512, 97)], 17), ([(474, 140), (505, 125), (521, 93)], 17), ([(476, 142), (505, 140), (521, 160)], 13), ([(478, 145), (500, 151), (510, 173)], 15)): mecha(M, O, p, w, "n", RG.uniform(0, .02), 8, arco=.03)
    cab = M.faz("av_convidado_cabelo", [mat("branco", "cabelo_branco", rug=.5, esp=.45)])
    # capuz: anéis do forro até a nuca
    fora = [(337, 74), (365, 78), (390, 85), (420, 97), (450, 115), (480, 140), (510, 175), (530, 200), (545, 230), (556, 260), (565, 300), (575, 350), (581, 400), (575, 442), (558, 458), (525, 463), (500, 474), (480, 487), (455, 505), (425, 530), (405, 562), (391, 587), (355, 540), (335, 518), (300, 500), (270, 485), (240, 474), (205, 471), (170, 463), (150, 452), (129, 428), (118, 400), (116, 370), (128, 310), (140, 260), (165, 205), (190, 170), (215, 140), (240, 115), (270, 97), (300, 82)]
    dentro = [(385, 108), (420, 118), (455, 140), (480, 168), (505, 200), (525, 240), (540, 285), (548, 330), (550, 380), (547, 415), (535, 440), (510, 452), (480, 458), (455, 468), (430, 482), (408, 505), (386, 541), (360, 508), (335, 489), (300, 477), (265, 465), (230, 459), (205, 451), (192, 430), (188, 395), (190, 350), (198, 310), (212, 270), (232, 235), (255, 200), (280, 168), (310, 138), (345, 115)]
    c = np.array([366., 320.]); an = np.linspace(0, 2 * math.pi, 145)
    def raio(P):  # contorno em ângulos iguais
        P = np.array(P, float); Q = np.concatenate([np.linspace(P[i], P[(i + 1) % len(P)], 40, endpoint=False) for i in range(len(P))]) - c; g = np.unwrap(np.arctan2(Q[:, 0], -Q[:, 1])); o = np.argsort(g % (2 * math.pi)); g = g[o] % (2 * math.pi); r = np.hypot(Q[:, 0], Q[:, 1])[o]; return np.interp(an, g, r, period=2 * math.pi)
    ri, ro = raio(dentro), raio(fora); cs = np.abs(np.cos(an)); dr = .43 + .29 * cs ** 1.6; at = np.minimum(ro, np.where(np.cos(an) < 0, 158 / np.maximum(cs, .2), 1e9)); L = []
    def an_px(r, y, cc=c, cor=.5): px = cc[0] + np.sin(an) * r; py = cc[1] - np.cos(an) * r; L.append((np.stack([(348 - px) * k + gi * y, np.broadcast_to(y, an.shape), (341 - py) * k], -1), cor))
    an_px(ri * .74, dr * 0 - .05, cor=.06); an_px(ri * .90, dr - .26, cor=.10); an_px(ri * .985, dr - .06, cor=.16); mm = lambda f: ri + (ro - ri) * f
    for f, y, cc in ((0, 0, .27), (.10, .045, .34), (.24, .062, .42), (.30, .046, .46), (.36, .058, .50), (.52, .04, .56), (.72, -.06, .62), (.90, -.20, .68)): an_px(mm(f), dr + y, cor=cc)
    an_px(ro, dr * .45 - .16, cor=.74); cb = np.array([356., 296.])
    for f, y in ((1.0, -.34), (.95, -.58), (.82, -.80), (.60, -.95), (.32, -1.02), (.0, -1.04)): px = cb + (np.stack([c[0] + np.sin(an) * at, c[1] - np.cos(an) * at], -1) - cb) * f; L.append((np.stack([(348 - px[:, 0]) * k + gi * y, np.full(len(an), y), (341 - px[:, 1]) * k], -1), .9))
    M = Malha(); V = np.array([v for v, _ in L]); V[3:, :, :] += (.012 * np.sin(an * 9 + np.arange(len(L))[:, None] * .8) * np.sin(np.linspace(0, math.pi, len(L)))[:, None])[3:, :, None] * nz(V - [0, -.2, 0])[3:]; V[:, -1] = V[:, 0]; M.grade(V, np.stack([np.full((len(L), len(an)), .5), np.repeat(np.array([q for _, q in L])[:, None], len(an), 1)], -1), 0)
    # orelhas: casca côncava com ponta
    for lado, (A, m1, T, m2, B) in enumerate((((170, 172), (171, 100), (199, 4), (246, 62), (290, 98)), ((404, 94), (470, 70), (543, 34), (541, 100), (516, 180)))):
        n = 18; t = np.linspace(0, 1, n); q = lambda a, m, b: np.array(a) * ((1 - t) ** 2)[:, None] + (2 * np.array(m) - (np.array(a) + np.array(b)) / 2) * (2 * t * (1 - t))[:, None] + np.array(b) * (t ** 2)[:, None]; e, d = q(A, m1, T), q(B, m2, T); u = np.linspace(0, 1, 13)
        px = e[:, None] * (1 - u[None, :, None]) + d[:, None] * u[None, :, None]; s = np.sin(math.pi * u); X, Z = (348 - px[..., 0]) * k, (341 - px[..., 1]) * k; bo = np.abs(2 * u - 1) ** 5
        for y, cor in ((.20 - .15 * s[None] * (1 - t[:, None]) ** .7, .30), (.20 - .015 - .36 * s[None] ** .75 * (1 - t[:, None]) ** .75, .62)): V = np.stack([X, y - .05 * t[:, None] ** 2, Z], -1); M.grade(V, np.stack([np.full(X.shape, .5), np.full(X.shape, cor)], -1), 0)
    # cordões e brincos
    for x, y1 in ((336, 652), (437, 616)): C = np.stack([np.full(9, (348 - x) * k + gi * .62), .60 + .03 * np.sin(np.linspace(0, 3, 9)), np.linspace((341 - 500) * k, (341 - y1) * k, 9)], -1); tubo(M, C, .023, 1, 10); z = (341 - y1) * k; bola(M, (C[-1, 0], C[-1, 1], z - .06), (.029, .029, .078), 2, 12, 8)
    for px, py, y, r in ((232, 50, .16, .042), (241, 54, .16, .042), (275, 152, .60, .030), (466, 93, .20, .034), (476, 478, .60, .030), (481, 480, .60, .030)): anel(M, ((348 - px) * k + gi * y * .5, y, (341 - py) * k), r, 3, (.55, .8, .1))
    C = cat([(474, 72), (484, 56), (499, 47), (498, 62), (484, 84), (474, 98)], 26); tubo(M, np.stack([(348 - C[:, 0]) * k, np.full(26, .22), (341 - C[:, 1]) * k], -1), .0065, 3, 6)
    for a, b in (((275, 166), (275, 188)), ((265, 177), (285, 177))): C = np.linspace(a, b, 5); tubo(M, np.stack([(348 - C[:, 0]) * k + gi * .6, np.full(5, .64), (341 - C[:, 1]) * k], -1), [.002, .006, .011, .006, .002], 3, 6)
    cap = M.faz("av_convidado_capuz", [mat("capuz", "capuz", rug=.78, esp=.3, relevo=.4, esc=70), mat("cordao", cor=(.012, .012, .013), rug=.7), mat("ponteira", cor=(.72, .72, .74), rug=.35), mat("prata", cor=(.75, .75, .78), rug=.22, esp=.9)])
    return [cab, cap], cabeca_base("av_convidado_rosto", mat("rosto_convidado", "rosto_convidado", rug=.55, esp=.3), (348, 341, k, gi, fg), (180, 180, 380, 330))


# ---------- peixe: cabelo branco liso e desfiado, franja sobre os olhos ----------
def casco(a, b, c, e=3.2):
    """superfície do cabelo em volta da cabeça de bloco: direção -> ponto."""
    return lambda D: D * ((np.abs(D / [a, b, c]) ** e).sum(-1, keepdims=True) ** (-1 / e))


def cabeca_peixe():
    k = .00168; pr = lambda X, Z: .725 * np.maximum(.004, 1 - np.minimum(np.abs(X) / .745, 1) ** 3.2 - np.minimum(np.maximum(Z, 0) / .775, 1) ** 3.2) ** (1 / 3.2); F = (468, 516, k, 0, pr); M = Malha()
    def volta(f0, f1, z1, w, tom, sobe=0., abre=.05, solta=.22, n=20):
        """mecha do redemoinho até a ponta, dando a volta na cabeça: acompanha o casco até perto da ponta e aí se solta (abre > 0 para fora, < 0 para dentro)."""
        th = np.radians(np.linspace(3, 90, 88)); az = lambda q: np.radians(f0 + (f1 - f0) * q); sup = casco(.665 + sobe, .69 + sobe, .755 + sobe); d = np.stack([np.sin(th) * np.sin(az(th / th[-1])), np.sin(th) * np.cos(az(th / th[-1])), np.cos(th)], -1); A = sup(d); A[:, 2] += .035 * np.exp(-(np.hypot(A[:, 0], A[:, 1]) / .22) ** 2)
        fim = np.searchsorted(-A[:, 2], -max(z1 + solta, .02)); A = A[:max(8, fim)]; r = np.hypot(A[-1, 0], A[-1, 1]); z0 = A[-1, 2]; t = np.linspace(0, 1, 24)[1:, None]; u = np.array([math.sin(az(1.)), math.cos(az(1.))]); dr = np.gradient(np.hypot(A[:, 0], A[:, 1]))[-1] / max(1e-6, -np.gradient(A[:, 2])[-1]) * (z0 - z1)
        B = np.concatenate([u * (r + min(dr, .10) * t * (1 - t) + abre * t ** 2), z0 + (z1 - z0) * t], 1); Q = np.concatenate([A, B]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]); C = np.stack([np.interp(np.linspace(0, L[-1], n), L, Q[:, c]) for c in range(3)], -1)
        a, b = dict(n=(0, .5), claro=(.5, .25), esc=(.75, .25))[tom]; du = b * min(.9, .2 + w * 2.2) * .7; fita(M, C, np.stack([C[:, 0], C[:, 1], np.maximum(C[:, 2], 0) * .8], -1), w * np.interp(np.linspace(0, 1, n), [0, .12, .5, .78, .92, 1], [.45, .85, 1, .80, .38, 0]), (a + RG.uniform(.01, b - du - .01), du), 0)
    # base cinzenta colada na cabeça (atrás e dos lados inteira; na frente só o alto, para o rosto ficar livre)
    for i in range(54): f = -180 + 360 * (i + .5) / 54; volta(f, f, (-.46 + RG.uniform(-.05, .05)) if abs(f) > 42 else .43, .17, "esc", -.035, -.02, .06)
    # três camadas: as de baixo fecham para o pescoço, as de cima soltam as pontas para fora
    for cam, (n, so, zm, dz, (a0, a1), sl) in enumerate(((44, 0., -.60, .11, (-.13, -.03), .3), (36, .018, -.30, .12, (.00, .07), .26), (34, .034, .02, .13, (.04, .11), .24))):
        for i in range(n):
            f = -180 + 360 * (i + .33 * cam) / n + RG.uniform(-3, 3); lim = (46, 50, 43)[cam]
            if abs(f) < lim: continue
            volta(f + RG.uniform(-7, 7), f + RG.uniform(-4, 4), zm + RG.uniform(-dz, dz) - .10 * (abs(f) > 125) * (cam == 2), RG.uniform(.11, .18) * (1 - .12 * cam), "claro" if RG.random() < .06 else "n", so, RG.uniform(a0, a1), sl)
    for i in range(26): f = -52 + 104 * (i + .5) / 26; volta(f * .8, f, .42 - .42 * max(0, abs(f) - 34) / 22 + RG.uniform(-.04, .06), RG.uniform(.12, .17), "n", .0, 0., .10)
    for i in range(9): volta(f0 := -180 + 40 * i, f0 + 14, .52, .22, "n", .012, 0., .05)  # tampa do redemoinho
    # frente: traçada em cima da foto
    E = [([(430, 72), (330, 88), (230, 130), (150, 172), (85, 183)], 15, "n"), ([(425, 74), (300, 108), (200, 165), (132, 235), (85, 308)], 34, "n"), ([(425, 76), (290, 128), (190, 215), (120, 320), (65, 445)], 44, "n"), ([(425, 78), (290, 150), (190, 262), (116, 390), (52, 495)], 44, "n"), ([(427, 80), (300, 168), (200, 302), (128, 440), (78, 580)], 50, "n"),
         ([(427, 82), (310, 188), (215, 332), (140, 520), (85, 697)], 52, "n"), ([(430, 84), (320, 198), (230, 362), (165, 560), (115, 785)], 54, "claro"), ([(430, 86), (330, 218), (250, 392), (190, 600), (170, 850)], 56, "n"), ([(432, 88), (340, 228), (265, 420), (212, 640), (200, 860)], 54, "n"), ([(432, 90), (350, 248), (283, 452), (243, 660), (238, 850)], 52, "n"),
         ([(434, 91), (360, 258), (300, 470), (265, 700), (264, 945)], 48, "n"), ([(435, 92), (368, 268), (312, 480), (284, 720), (300, 953)], 44, "n"), ([(433, 90), (345, 240), (275, 440), (228, 660), (222, 835)], 40, "claro"),
         ([(470, 70), (540, 66), (600, 72), (650, 48)], 15, "n"), ([(470, 72), (560, 74), (640, 95), (708, 80)], 18, "n"), ([(470, 74), (570, 86), (650, 118), (713, 118)], 16, "n"), ([(460, 77), (590, 108), (700, 170), (770, 230), (820, 263)], 30, "n"), ([(458, 79), (590, 124), (700, 200), (775, 265), (826, 308)], 34, "n"), ([(455, 81), (580, 138), (700, 240), (790, 350), (875, 460)], 44, "n"),
         ([(455, 83), (570, 160), (690, 282), (790, 430), (860, 545)], 48, "n"), ([(452, 85), (560, 180), (675, 322), (780, 500), (865, 660)], 54, "n"), ([(450, 87), (555, 200), (660, 352), (760, 550), (840, 755)], 54, "n"), ([(450, 89), (545, 215), (645, 382), (735, 600), (795, 820)], 54, "n"), ([(448, 90), (540, 230), (630, 402), (712, 630), (765, 825)], 50, "n"), ([(446, 91), (530, 240), (612, 422), (682, 650), (733, 830)], 48, "claro"),
         ([(445, 92), (522, 250), (604, 442), (664, 680), (697, 910)], 46, "n"), ([(444, 92), (517, 260), (592, 462), (644, 700), (668, 940)], 42, "n")]
    for p, w, tom in E: mecha(M, F, p, w * 1.55, tom, .030 + RG.uniform(-.012, .022), arco=.03, n=22)
    B = [([(436, 92), (380, 240), (340, 365), (330, 440), (346, 520)], 38, "n"), ([(437, 92), (388, 240), (354, 365), (350, 440), (366, 515)], 26, "n"), ([(438, 92), (414, 255), (424, 380), (424, 470), (405, 578)], 32, "n"), ([(440, 92), (434, 270), (444, 395), (440, 470), (420, 530)], 30, "n"), ([(441, 92), (457, 270), (472, 385), (470, 455), (457, 530)], 36, "n"),
         ([(442, 92), (480, 262), (503, 372), (508, 440), (494, 500)], 26, "n"), ([(442, 92), (492, 258), (522, 372), (525, 490), (497, 602)], 24, "n"), ([(443, 92), (520, 250), (574, 380), (580, 500), (571, 662)], 32, "n"), ([(443, 92), (530, 250), (594, 380), (606, 480), (598, 600)], 30, "n"), ([(439, 92), (398, 230), (344, 340), (314, 430), (312, 565)], 34, "n")]
    for p, w, tom in B: mecha(M, F, p, w * 1.30, tom, .045 + RG.uniform(-.010, .015), toe=.085, arco=.025, n=22)
    return [M.faz("av_peixe_cabelo", [mat("prata_c", "cabelo_prata", rug=.46, esp=.45)])], cabeca_base("av_peixe_rosto", mat("rosto_peixe", "rosto_peixe", rug=.55, esp=.3), F, (100, 150, 736, 736))


def capa():
    """a capa rasgada das costas: contorno da foto, com bojo."""
    import sys; sys.path.append(os.environ.get("ESTUDIO", "/tmp/estudio") + "/bl/py311")
    from skimage.measure import find_contours, approximate_polygon
    from mathutils.geometry import delaunay_2d_cdt
    i = bpy.data.images.load(P + "it_13744441119.png", check_existing=True); w, h = i.size; a = np.array(i.pixels[:], np.float32).reshape(h, w, 4)[::-1, :, 3]; M = Malha(); C = [approximate_polygon(c, .9)[:-1] for c in find_contours(np.pad(a, 1), .5) if len(c) > 60]; V, E = [], []
    for c in C: n = len(V); V += [Vector((q[1], q[0])) for q in c]; E += [(n + j, n + (j + 1) % len(c)) for j in range(len(c))]
    g = np.mgrid[20:h:26, 20:w:26].reshape(2, -1).T; V += [Vector((q[1] + .3, q[0] + .2)) for q in g if a[min(h - 1, q[0]), min(w - 1, q[1])] > .9]; v, _, f, *_ = delaunay_2d_cdt(V, E, [], 1, .01); v = np.array([tuple(q) for q in v]); f = [t for t in f if len(t) == 3 and a[int(np.clip(v[list(t), 1].mean(), 0, h - 1)), int(np.clip(v[list(t), 0].mean(), 0, w - 1))] > .3]
    x0, x1, y0 = v[:, 0].min(), v[:, 0].max(), v[:, 1].min(); kk = 2.62 / (x1 - x0); X = ((x0 + x1) / 2 - v[:, 0]) * kk; q = (v[:, 1] - y0) * kk; Z = 4.12 - q; Y = -.60 - .30 * np.sin(np.clip(q / 1.5, 0, 1) * math.pi / 2) * np.sqrt(np.clip(1 - (X / 1.45) ** 2, 0, 1)) - .05 * np.sin(X * 9) * np.clip(q / 2.8, 0, 1)
    F = np.array(f); M.junta(np.stack([X, Y, Z], -1), F, np.full((len(X), 2), .5), 0); return M.faz("av_convidado_capa", [mat("capa", cor=(.010, .010, .011), rug=.62, esp=.4, relevo=.3, esc=9)])


def bloco(nome, tam, img, v0=0., v1=1., tras=None, topo=(.5, .97), ch=.07, giro=False):
    """peça do corpo; a frente e as costas usam a textura, os lados a mesma espelhada. v0..v1 = faixa da altura."""
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1); bmesh.ops.scale(b, vec=tam, verts=b.verts); bmesh.ops.bevel(b, geom=list(b.edges), offset=min(ch, min(tam) * .4), segments=3, profile=.5, affect="EDGES"); uv = b.loops.layers.uv.new("UV"); w, d, h = tam
    for f in b.faces:
        f.smooth = True; n = f.normal; f.material_index = 1 if tras and n.y < -.5 else 0
        for l in f.loops:
            c = l.vert.co; v = 1 - (v0 + (v1 - v0) * (.5 - c.z / h)); u = .5 - c.x / w if n.y > .3 else .5 + c.x / w if n.y < -.3 else .5 + c.y / d * (1 if n.x > 0 else -1)
            if abs(n.z) > .8: v = 1 - (v0 if n.z > 0 else v1) + (-.03 if n.z > 0 else .03); u = min(max(u, .1), .9)
            l[uv].uv = (min(max(u, .008), .992), min(max(v, .008), .992))
    me = bpy.data.meshes.new(nome); b.to_mesh(me); b.free(); me.materials.append(mat(img, img, rug=.82, esp=.2, relevo=.18, esc=48))
    if tras: me.materials.append(mat(tras, tras, rug=.82, esp=.2, relevo=.18, esc=48))
    return me


def prepara(q):
    if q in MESHES: return MESHES[q]
    if not os.path.exists(P + "tex/capuz.png"):
        T = np.zeros((256, 8, 4), np.float32); t = np.linspace(0, 1, 256); c = np.interp(t, [0, .08, .16, .26, .28, .33, .42, .455, .465, .50, .56, .75, 1], [.10, .22, .25, .23, .10, .095, .125, .03, .10, .12, .10, .105, .10]); T[..., :3] = c[:, None, None]; T[..., 3] = 1; i = bpy.data.images.new("capuz", 8, 256); i.pixels.foreach_set(T.ravel()); i.filepath_raw = P + "tex/capuz.png"; i.file_format = "PNG"; i.save()
    a, r = cabeca_convidado() if q == "convidado" else cabeca_peixe() if q == "peixe" else cabeca_dono(*dict(dono=("loiro", "gorro", "dono"), amigo1=("castanho", "", "amigo1"), amigo2=("preto", "touca", "amigo2"))[q]); D = dict(aces=a, rosto=r); k0 = .09 if q == "dono" else 0
    # todos com o mesmo corpo (o do avatar do dono); só a roupa muda
    D.update(tronco=bloco("av_%s_tronco" % q, (1.60, .86, 2.16), q + "_tronco", tras=q + "_tronco_tras"), **{n + l: bloco("av_%s_%s%s" % (q, n, l), t, "%s_%s_%s" % (q, m, l), a, b) for l in "de" for n, m, t, a, b in (("braco_", "braco", (.74, .78, 1.06), 0, .45), ("ante_", "braco", (.72, .76, .92), .45, .84), ("mao_", "braco", (.70, .74, .38), .84, 1), ("coxa_", "perna", (.79, .84, 1.04), k0, .46), ("canela_", "perna", (.76, .82, .98), .46, .80), ("pe_", "perna", (.80, .98, .44), .80, 1))})
    if q == "convidado": D["capa"] = capa()
    MESHES[q] = D; return D


T3 = lambda x, y, z: Matrix.Translation((x, y, z)); RX = lambda g: Matrix.Rotation(math.radians(g), 4, "X"); RY = lambda g: Matrix.Rotation(math.radians(g), 4, "Y"); RZ = lambda g: Matrix.Rotation(math.radians(g), 4, "Z")


def avatar(q, i, raiz, cab=(0, 0, 0), passo=0, braco_d=0, braco_e=0, expr="", abre=3, capa_=True, tronco_x=0, franja=0):
    """monta o personagem na raiz (matriz do mundo já posta). cab = (vira, abaixa, tomba). O nome começa por p<i> (as máscaras do trailer usam isso)."""
    D = prepara(q); col = bpy.context.scene.collection
    def poe(n, me, M): o = bpy.data.objects.new("p%d_%s" % (i, n), me); col.objects.link(o); o.parent = raiz; o.matrix_local = M; return o
    TX = RX(tronco_x)
    qd = 2.42; B = T3(0, 0, qd) @ TX @ T3(0, 0, -qd); poe("tronco", D["tronco"], B @ T3(0, 0, qd + 1.08)); pes = B @ T3(0, 0, 4.58)
    if "capa" in D and capa_: poe("capa", D["capa"], B @ T3(0, .13, .62) @ Matrix.Diagonal((.90, 1, .98, 1)))
    for s, l, b in ((1, "d", braco_d), (-1, "e", braco_e)):
        g = passo * s; M = T3(.40 * s, 0, qd) @ RY(-1.5 * s) @ RX(-g); poe("coxa" + l, D["coxa_" + l], M @ T3(0, 0, -.50)); K = M @ T3(0, 0, -1.0) @ RX(max(0, g) * 1.0); poe("canela" + l, D["canela_" + l], K @ T3(0, 0, -.48)); poe("pe" + l, D["pe_" + l], K @ T3(0, .06, -1.18))
        A = B @ T3(1.19 * s, 0, 4.42) @ RY(-abre * s) @ RX(b * .5); poe("braco" + l, D["braco_" + l], A @ T3(0, 0, -.40)); C = A @ T3(0, 0, -.92) @ RX(b * .5 + 6); poe("ante" + l, D["ante_" + l], C @ T3(0, 0, -.42)); poe("mao" + l, D["mao_" + l], C @ T3(0, 0, -1.07))
    C = pes @ RZ(cab[0]) @ RX(cab[1]) @ RY(cab[2]) @ T3(0, 0, .56); r = poe("rosto", D["rosto"], C)
    if expr: r.material_slots[0].link = "OBJECT"; n = "rosto_%s_%s" % (q, expr); r.material_slots[0].material = mat(n, n, rug=.55, esp=.3)
    for j, a in enumerate(D["aces"]): poe("aces%d" % j, a, C @ T3(0, -.02, franja) if j == 0 else C)  # franja: sobe o cabelo para mostrar o rosto vazio
    return raiz
