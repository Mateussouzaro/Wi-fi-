# cenas.py: as cenas do trailer. Cada função monta câmera, luzes (com grupo, para piscar depois), monstro e turma.
from estudio import *
import random
import avatares as AV
QUEM = ("dono", "convidado", "peixe", "amigo2", "amigo1")  # os personagens principais são os três primeiros
QUENTE, FRIA, VERM, LANT = (1, .72, .42), (.55, .68, 1), (1, .13, .07), (1, .93, .80)
VERT = True


def limpa():
    F.limpa_luzes(); some()
    for o in bpy.data.objects:
        if o.name.startswith("Faceless_"): o.visible_camera = True
    for o in [o for o in bpy.data.objects if o.get("solto")]:
        for f in list(o.children): bpy.data.objects.remove(f)
        bpy.data.objects.remove(o)
    for o in bpy.data.objects:
        if o.type == "MESH" and o.name.startswith("luz") is False and o.lightgroup: o.lightgroup = ""


def rosto_bloco(raiz, C, susto=False):
    """Rostinho simples desenhado aqui (não é o do Roblox): dois olhos e uma boca reta, ou a boca aberta de susto."""
    for s in (-1, 1):
        caixa(raiz, "olho", (.15, .05, .30 if susto else .24), C @ T3(.24 * s, .60, .72), "15100E", .02, .4)
        if susto: caixa(raiz, "sobr", (.22, .05, .05), C @ T3(.25 * s, .60, .98) @ RY(-18 * s), "15100E", .01, .4)
    caixa(raiz, "boca", (.26, .05, .26) if susto else (.34, .05, .06), C @ T3(0, .60, .32 if susto else .36), "15100E", .09 if susto else .02, .4)


def pessoa(i, x, y, z, yaw, cab=(0, 0, 0), esc=1.0, expr="", **k):
    o = bpy.data.objects.new("p%d" % i, None); V.S.collection.objects.link(o); o["solto"] = 1; o.matrix_world = Matrix.Translation(bl((x, y, z))) @ RZ(yaw) @ Matrix.Scale(esc, 4)
    return AV.avatar(QUEM[i], i, o, cab=cab, expr=expr, **k)


def lanterna(p, alvo, forca=2600, ang=44, grupo="lant"):
    return luz(grupo, "SPOT", p, forca, LANT, alvo, .08, ang, .55)


def corredor(est=0, q=0):
    """gancho: 0 vazio, 1 longe, 2 no meio, 3 na sua cara."""
    P, T = (-24, 19.0, -5), (60, 18.4, -5)
    if est == 3: T = (0, 24.0, -5)
    camera(P, T, 62 if est < 3 else 66); longe(P, 125, 12, 28); do_jogo("corredor_a", "lamp"); lanterna((-24.4, 18.2, -4.2), (30, 18.6, -5) if est < 3 else (-14, 21.5, -5), 5200 if est < 3 else 700, 40 if est < 3 else 60)
    if est == 1: ele("torto", 0, 15, 14, -5.2, 90); luz("lamp", "SPOT", (6, 25.2, -5), 1700, QUENTE, (15, 21, -5), .3, 60)
    if est == 2: ele("estica", 1, -3.5, 14, -5.0, 90); luz("lamp", "SPOT", (-10, 25.2, -5), 900, QUENTE, (-3.5, 21.5, -5), .3, 70)
    if est == 3: ele("curvo", 0, -17.0, 14, -5.0, 90); luz("lamp", "SPOT", (-11, 25, -7.5), 900, QUENTE, (-17, 21, -5), .3, 80)


def saguao(est=0, q=0):
    """0 vazio, 1 ele no alto da escada."""
    P, T = (2.5, 5.0, 45), (0, 10.6, 8); camera(P, T, 66); longe(P, 90, -2, 30); do_jogo("saguao", "lamp", None, 1.3)
    s = luz("raio", "SUN", (-14, 60, 96), 60, (.62, .76, 1), (2, 6, 6)); s.data.angle = .006
    luz("raio", "AREA", (0, 24, 40), 9000, (.55, .70, 1), (0, 12, 2), tam=14)
    if est == 1: ele("parado", 0, 0, 14, 4.6, 180)


def elevador(est=0, q=0):
    """0 quatro amigos; 1 os mesmos quatro e ele atrás."""
    P, T = (18.6, 5.0, 30), (34, 5.3, 30); camera(P, T, 50.5); longe(P, 60, -2, 30); do_jogo("saguao", "lamp", None, .35)
    luz("cab", "SPOT", (33.6, 9.6, 30), 520, (1, .80, .55), (34.2, 3, 30), .5, 120, .8); luz("cab", "POINT", (36.2, 8.6, 27.4), 36, (1, .72, .42), None, .25)
    luz("frente", "SPOT", (20, 10.5, 25), 2600, (.74, .83, 1), (33.5, 4.2, 30), .6, 50); luz("frente", "SPOT", (22, 4.4, 33.5), 520, (1, .80, .58), (33, 4.6, 29.8), .5, 46); luz("frente", "SPOT", (22.5, 7.6, 25.6), 900, (.80, .87, 1), (33.2, 3.9, 27.5), .4, 26)
    olha = [(3, 3, 0), (-9, 3, 2), (12, 3, -2), (-4, 3, 0)] if est != 1 else [(-14, 3, 0), (-26, 4, 3), (28, 4, -3), (10, 3, 0)]
    for i, (z, x) in enumerate(((29.62, 32.4), (32.72, 33.2), (27.38, 33.2), (31.16, 34.7))): pessoa(i, x, .05, z, 90, olha[i], esc=.92, braco_d=(14, 4, 6, 10)[i], braco_e=(-4, 10, -8, 0)[i], expr="lado" if est == 1 and i < 3 else "")
    for n in range(10, 14):
        for o in acha("elevador_cabine_b:cabine1.%03d" % n): o.hide_render = est == 0 and n < 12
    if est == 1: ele("sobre", 0, 36.9, .05, 30.1, 90); luz("cab", "SPOT", (31.9, 8.8, 29.2), 260, (1, .90, .74), (35.6, 7.4, 30), .2, 46)


def jantar(est=0, q=0):
    P, T = (-70.5, 6.4, 13.5), (-70.5, 3.4, -10); camera(P, T, 64); longe(P, 70, -2, 14); do_jogo("restaurante", lambda p: "lustre" if abs(p[0] + 70.5) < 4.5 and abs(p[2] + 4) < 6 else "lamp")
    if est == 1: ele("mesa", q, -70.5, 0, -14.3, 180); luz("lamp", "SPOT", (-70.5, 10.2, -9.5), 420, QUENTE, (-70.5, 8.4, -14.2), .3, 70)


def lavanderia(est=0, q=0):
    P, T = (-18.4, -8.0, -31.9), (-19.6, -7.6, -41); camera(P, T, 72); longe(P, 40, -16, 0)
    luz("tras", "SPOT", (-19.5, -6.2, -47.4), 3000, (.90, .95, .74), (-19.5, -7.0, -40), .14, 100); luz("teto", "SPOT", (-20.5, -3.2, -34.6), 60, (.75, .9, .8), (-19.4, -9, -39), .4, 100)
    for o in bpy.data.objects:
        if o.name.startswith(("varal_lencois:varal_1.001", "varal_lencois:varal_1.002", "varal_lencois:varal_1.003")): o.data.materials[0] = pano()
    if est: ele(("parado", "torto", "estica")[est - 1], 1 if est == 3 else 0, -19.5, -14, -42.2, 180)


PANO = None
def pano():
    global PANO
    if PANO: return PANO
    m = PANO = bpy.data.materials.new("pano_trailer"); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (.62, .58, .50, 1); b.inputs["Roughness"].default_value = .95
    tr = t.nodes.new("ShaderNodeBsdfTranslucent"); tr.inputs["Color"].default_value = (.70, .66, .55, 1); mx = t.nodes.new("ShaderNodeMixShader"); mx.inputs[0].default_value = .62
    n = t.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 3.2; n.inputs["Detail"].default_value = 6; r = t.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = .32, .62
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = (.40, .34, .24, 1), (.74, .70, .60, 1); t.links.new(n.outputs["Fac"], r.inputs[0]); t.links.new(r.outputs[0], tr.inputs["Color"]); t.links.new(r.outputs[0], b.inputs["Base Color"])
    t.links.new(b.outputs[0], mx.inputs[1]); t.links.new(tr.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], t.nodes["Material Output"].inputs["Surface"])
    return m


def armario(est=0, q=0):
    """dentro do guarda-roupa do 103, olhando pelas frestas da porta."""
    P, T = (12.9, 19.3, -30.6), (24, 19.6, -30.6); camera(P, T, 72); longe(P, 40, 12, 28); do_jogo("q103", "lamp", None, .8)
    for o in acha("guarda_roupa:guarda_roupa"):
        c = o.matrix_world @ (sum((Vector(k) for k in o.bound_box), Vector()) / 8)
        if (c - bl((12.3, 18, -30.6))).length < 6: o.hide_render = True
    r = bpy.data.objects.new("porta", None); S_ = V.S.collection.objects.link(r); r["solto"] = 1; r.matrix_world = Matrix.Translation(bl((14.35, 19.3, -30.6))) @ RZ(-90)
    for i in range(-7, 8): caixa(r, "ripa", (2.9, .05, .20), T3(0, 0, i * .52 + .1) @ RX(14), "2A1710", .02, .6)
    for s in (-1, 1): caixa(r, "montante", (.5, .2, 9), T3(1.5 * s, 0, 0), "1E100B", .03, .6)
    luz("lua", "SPOT", (13.6, 24.6, -24), 700, FRIA, (17.6, 20.6, -30.6), .3, 60); luz("lua", "SPOT", (20.5, 25.2, -36), 420, QUENTE, (17.4, 21, -30.4), .3, 70)
    if est: ele("armario", q, 17.7, 14, -23.9, 0); luz("lua", "SPOT", (14.9, 23.4, -28.2), 130, (.80, .86, 1), (15.9, 20.6, -30.8), .12, 70)


def esconde(est=0, q=0):
    """os três principais dentro do guarda-roupa, a luz entra pelas frestas; a sombra dele passa por cima do rosto."""
    P, T = (20.2, 18.4, -30.6), (13, 18.22, -30.6); camera(P, T, 44.6 - .07 * q); longe(P, .01); r = bpy.data.objects.new("porta", None); V.S.collection.objects.link(r); r["solto"] = 1; r.matrix_world = Matrix.Translation(bl((14.6, 19.3, -30.6))) @ RZ(-90)
    for i in range(-8, 9): o = caixa(r, "ripa", (7.4, .05, .25), T3(0, 0, -.58 + (i + .5) * .68) @ RX(8), "2A1710", .02, .6); o.visible_camera = False
    for k in range(8): caixa(r, "fundo", (.80, .16, 11), T3(-2.95 + .84 * k, -3.95, 0), ("3A2116", "331C12", "40261A")[k % 3], .04, .7)
    for s in (-1, 1): caixa(r, "lado", (.16, 4, 11), T3(3.4 * s, -2, 0), "2C180F", .03, .7)
    caixa(r, "varao", (6.8, .16, .16), T3(0, -2.9, 2.55), "8C8070", .07, .3)
    for k, (x, c, h) in enumerate(((-2.75, "4A1518", 4.6), (-1.55, "22252C", 5.2), (1.35, "2B1A22", 5.3), (2.7, "1F2A26", 4.5))): caixa(r, "casaco", (1.15, .62, h), T3(x, -3.0, 2.2 - h / 2) @ RZ(8 * (-1) ** k), c, .26, .95); caixa(r, "cabide", (.9, .06, .07), T3(x, -2.95, 2.28), "7A6A52", .03, .5)
    a = math.sin(q * .42) * .035; ex = "" if q < 9 else "lado" if q < 27 else "susto"; v = max(0, min(1, (q - 8) / 5)) - 1.6 * max(0, min(1, (q - 27) / 5))
    pessoa(2, 12.0, 14.98 + a * .6, -30.62, -90 + 2, (6 * v, -6 + a * 16, -3 - 2 * v), .92, ex, abre=1)
    pessoa(0, 13.35, 13.20 + a, -29.88, -90 + 9, (-3 - 5 * v, 7 + a * 20, 3), .92, ex, abre=1); pessoa(1, 12.75, 13.20 - a, -31.42, -90 - 10, (5 - 6 * v, 7 - a * 20, -5), .92, ex, abre=1, capa_=False)
    luz("fresta", "SPOT", (27, 17.3, -29.6), 8600, (.80, .87, 1), (13.2, 18.9, -30.6), .75, 40, .3); luz("fresta", "SPOT", (25, 18.2, -36), 1900, (1, .74, .46), (13, 18.8, -30.6), .6, 40); luz("fresta", "AREA", (17.2, 20.6, -30.6), 26, (.55, .68, 1), (13, 18.7, -30.6), tam=3)
    if 10 <= q: ele("parado", 0, 18.2, 14, -25.2 - 4.3 * min(1, (q - 10) / 17), 90)
    for o in bpy.data.objects:
        if o.name.startswith("Faceless_"): o.visible_camera = False


def imita(est=0, q=0):
    """um amigo de costas no fim do corredor; a cabeça vira sozinha e não tem rosto."""
    P, T = (76.7, 18.5, -14), (74.75, 17.75, -23.4); camera(P, T, 50); longe(P, 70, 12, 28); do_jogo("corredor_b", "lamp", None, .5); lanterna((76.4, 18.0, -14), (75, 17.4, -34), 2300, 34)
    o = pessoa(1, 75.1, 14, -23.4, 0, cab=(180 * min(1, q / 11) ** 1.6, -9 * min(1, q / 8), 17 * max(0, min(1, (q - 9) / 4))), expr="vazio", franja=.17 * min(1, q / 7))
    for x in [o, *o.children_recursive]: x.visible_camera = est != 1  # 1 = só o corredor, com a sombra dele no chão


def rosto(est=0, q=0):
    a = q * 1.9; tr = 0 if q < 26 else min(1, (q - 26) / 6) * .05
    camera((-8.6 + .012 * q, 22.4 + tr * math.sin(a * 1.7), -4.7 + tr * math.sin(a)), (-3.4, 22.3, -4.8), 46, 3 * tr * 20 * math.sin(a * .8)); longe((-8, 22.4, -4.5), .01)
    luz("chave", "SPOT", (-9.8, 25.0, -2.2), 420, (1, .90, .78), (-4, 22.4, -4.8), .16, 40); luz("contra", "SPOT", (1.6, 24.2, -9.4), 3000, (.55, .70, 1), (-3.4, 22.6, -4.8), .3, 50); luz("contra", "SPOT", (.6, 21.5, .6), 1100, VERM, (-3.4, 22.6, -4.8), .3, 60)
    ele("rosto", q, -3.0, 14, -4.8, 90)


def fuga(est=0, q=0):
    """os três principais correndo para a câmera com ele atrás."""
    t = q / 24; x0 = 6 - 11 * t; k = min(1, max(0, (q - 14) / 11)); k = k * k * (3 - 2 * k); P, T = (x0 - 13 + 2.9 * k, 17.4 - 1.0 * k, -5), (x0 + 20, 17.6 + 4.4 * k, -5); camera(P, T, 60, 2.5 * math.sin(q * 1.3)); longe(P, 100, 12, 28); do_jogo("corredor_a", "lamp"); lanterna((P[0] - .5, 18.4, -4), (x0 + 12, 18, -5), 1500, 52)
    for i, (dx, z, f) in enumerate(((0, -7.05, 0), (1.2, -2.85, 1.9), (2.7, -4.95, 3.6))):
        g = math.sin(q * .62 + f); pessoa(i, x0 + dx, 14 + .35 * abs(math.cos(q * .62 + f)), z, 90, (5 * math.sin(q * .3 + f), 4, 3 * g), passo=46 * g, braco_d=34 - 52 * g, braco_e=34 + 52 * g, expr="susto", tronco_x=-9)
    ele("corre", q, 17.5, 14, -4.8, 90); luz("ele", "SPOT", (x0 + 16, 25, -5), 1300, VERM, (x0 + 6, 20, -5), .3, 80); luz("lant", "SPOT", (x0 - 6, 22.6, -5), 420, LANT, (x0 + 3, 18.4, -5), .4, 40)


def capa(est=0, q=17):
    """imagem de capa: os três principais correndo, ele logo atrás com o rosto aberto."""
    x0 = 6 - 11 * q / 24; P, T = (x0 - 9.9, 16.3, -5), (x0 + 12, 20.7, -5); camera(P, T, 60, -3); longe(P, 100, 12, 28); do_jogo("corredor_a", "lamp"); lanterna((P[0] - .5, 17.6, -4), (x0 + 12, 18.6, -5), 1500, 60)
    g = math.sin(q * .62)
    pessoa(0, x0 + .2, 14.25, -7.0, 90, (4, 2, 4), passo=40, braco_d=76, braco_e=-20, expr="susto", tronco_x=-9); pessoa(1, x0 + .9, 14.1, -2.95, 90, (-5, 2, -5), passo=-38, braco_d=-18, braco_e=74, expr="susto", tronco_x=-9); pessoa(2, x0 + 2.3, 14.15, -4.95, 90, (0, 3, 3), passo=34, braco_d=-14, braco_e=-10, expr="susto", tronco_x=-9); pessoa(3, x0 + 9.4, 14.2, -2.0, 90, (0, 0, 0), passo=-30, braco_d=-10, braco_e=60, expr="susto", tronco_x=-9)
    ele("corre", q, x0 + 16.9, 14, -5.0, 90); luz("ele", "SPOT", (x0 + 14, 25, -5), 1500, VERM, (x0 + 5, 20, -5), .3, 80); luz("ele", "SPOT", (x0 + 5.2, 20.6, -5), 260, (1, .82, .66), (x0 + 13.6, 23.2, -5), .3, 60)


def rasteja(est=0, q=0):
    P, T = (75.2, 15.0, -22), (75, 16.2, -40); camera(P, T, 62, -5); longe(P, 70, 12, 28); do_jogo("corredor_b", "lamp", None, .7); lanterna((74.6, 15.4, -21.6), (75, 16.4, -34), 1500, 50); luz("ele", "SPOT", (75, 24.6, -45), 2600, VERM, (75, 16, -34), .4, 70)
    ele("rasteja", q, 75, 14, -38.5, 180)


def grade(est=0, q=0):
    """de dentro do elevador: ele bate na grade."""
    P, T = (36.4, 5.8, 30), (28, 6.45, 30); camera(P, T, 74, 3 * math.sin(q * 1.9)); longe(P, 60, -2, 30); do_jogo("saguao", "lamp", None, .5); luz("cab", "POINT", (36.2, 8.9, 28), 90, QUENTE, None, .3); lanterna((36.6, 6.6, 31.2), (27.5, 7.6, 30), 900, 60)
    luz("ele", "SPOT", (21, 11, 34), 2600, VERM, (27.6, 6, 30), .3, 60); ele("bate", q, 27.3, 0, 30, -90)
    if est != 9:
        a = math.sin(q * .9); luz("cab", "SPOT", (36.2, 7.6, 30.0), 70, (1, .84, .66), (32.4, 4.6, 30.0), .4, 80)
        pessoa(2, 31.65 + .03 * q, .05 + .05 * abs(a), 31.32, -90 - 4, (10 + 6 * a, 10, 5 * a), .92, "susto", braco_d=50 + 14 * a, braco_e=38 - 14 * a); pessoa(0, 31.55 + .035 * q, .05 + .05 * abs(a), 28.66, -90 + 5, (-9 - 5 * a, 10, -4 * a), .92, "susto", braco_d=36 - 12 * a, braco_e=52 + 12 * a)


def bote(est=0, q=0):
    ele("bote", q, -3.0, 14, -4.8, 90); f = face(); k = min(1, q / 9); d = 6.6 - 5.2 * k ** 1.7; a = q * 2.1
    camera((f.x - .4 - d, f.y + .10 * math.sin(a * 1.7), f.z + .12 * math.sin(a)), (f.x, f.y - .05, f.z), 58, 8 * math.sin(a * .9) * (1 - k * .5)); longe(tuple(f), .01)
    luz("chave", "SPOT", (f.x - d - 1.2, f.y + 1.6, f.z + 1.0), 120 + 40 * d, (1, .92, .82), tuple(f), .15, 70); luz("contra", "SPOT", (f.x + 5, f.y + 1.2, f.z - 4.6), 9000, VERM, tuple(f), .3, 60); luz("contra", "SPOT", (f.x + 5, f.y + 2.2, f.z + 3.6), 3000, VERM, tuple(f), .3, 60)
