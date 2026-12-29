"""cameras.py — imagens do circuito interno (monitores e fitas do capítulo 1), tiradas do hotel como o servidor monta.

node tests/run_t.js tools/modelagem/foto_lugar.lua > d.txt
blender -b -t 2 --python cameras.py -- d.txt pasta cam_saguao cam_saguao_m ... [--am 20] [--monstro pasta_do_assado]
python3 cameras.py fita pasta_de_entrada pasta_de_saida     (vídeo antigo: cinza, linhas, chuvisco, lente)
_m = a mesma câmera com ele no quadro (o ruído é igual ao da imagem vazia: só ele muda).
Sem textos: nome da câmera, data e hora são escritos pelo jogo, nas duas línguas. Story: FACELESS-KIT
"""
import math
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
W, H = 512, 338  # a proporção do vidro do monitor

# chave: posição da câmera, alvo (coordenadas do Roblox), lente, infravermelho (energia)
VISTAS = {
    "cam_saguao": ((-27.0, 12.0, 46.6), (7, 1.0, 17), 16, 11000),
    "cam_corredor": ((-28.7, 23.6, -5.0), (0, 16.4, -5.0), 18, 4200),
    "cam_quarto": ((28.7, 24.0, -33.6), (15.5, 14.4, -21.5), 15, 3200),
    "cam_geradores": ((1.5, -4.2, -11.6), (17, -13.2, -30), 15, 5200),
    "cam_garagem": ((41.8, -4.0, 2.2), (72, -14.0, 30), 16, 12000),
    "cam_seguranca": ((50.8, 11.2, 10.4), (35, 2.6, 10.1), 14, 4200),
}
# chave: posição dos pés, giro (graus; 0 = olha para +z do Roblox), pose
MONSTRO = {
    "cam_saguao_m": ((-8.0, 0, 32), -54, "parado"),
    "cam_corredor_m": ((-11.0, 14, -5.0), -90, "parado"),
    "cam_quarto_m": ((17.2, 14, -26.5), 118, "espiar"),
    "cam_geradores_m": ((13.2, -14, -20.5), -50, "parado"),
    "cam_garagem_m": ((60.5, -14, 13), -122, "parado"),
    "cam_seguranca_m": ((37.0, 0, 9.4), 88, "parado"),
}
# fitas: monstro (ou None) e câmera próprios; fita_3_n = n vultos no total (n - 1 hóspedes e ele)
VISTAS.update({
    "fita_1": ((18.2, 7.2, 22.6), (27.9, 7.9, 24.7), 33, 1200),
    "fita_2": ((11.4, 20.2, -1.4), (15.2, 18.6, -10.4), 25, 2600),
    **{"fita_3_%d" % n: ((-3.0, 9.4, 28.5), (.9, 5.0, 47.5), 28, 13000) for n in (2, 3, 4, 5)},
})
MONSTRO.update({"fita_1": ((25.9, 0, 25.9), -72, "parado"), "fita_2": ((17.0, 14, -12.6), 8, "espiar"), **{"fita_3_%d" % n: ((1.5, 0, 47.4), 180, "parado") for n in (2, 3, 4, 5)}})
HOSPEDES = [((-.4, 0, 43.6), 176, "5B6B74", True), ((-4.2, 0, 45.4), 160, "7A4A3C", False), ((4.9, 0, 44.6), 200, "8A8574", False), ((-7.4, 0, 43.8), 150, "39423A", True)]


def boneco(p, giro, cor, lanterna):
    """Hóspede de blocos (as proporções do personagem do Roblox), só para o vulto na fita."""
    import bpy
    import foto_lugar as F
    import kit_previa as V
    pele, pano, calca = V.linear("B89A80"), V.linear(cor), V.linear("2B2D35")
    M = F.Matrix.Translation(F.bl(p)) @ F.Matrix.Rotation(math.radians(giro) + math.pi, 4, "Z")
    for x, y, z, tx, ty, tz, c, ang in ((0, 0, 3, 2, 1, 2, pano, 0), (0, 0, 4.6, 1.15, 1.15, 1.15, pele, 0), (-.5, 0, 1, .96, .96, 2, calca, 4), (.5, 0, 1, .96, .96, 2, calca, -5),
                                        (-1.5, 0, 3, .96, .96, 2, pano, 7), (1.5, .55 if lanterna else 0, 3.1, .96, .96, 2, pano, 62 if lanterna else -6), (0, -.06, 4.95, 1.3, 1.3, .62, V.linear("1D1712"), 0)):
        me = bpy.data.meshes.new("h")
        v = [(a * tx / 2, b * ty / 2, e * tz / 2) for a in (-1, 1) for b in (-1, 1) for e in (-1, 1)]
        me.from_pydata(v, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
        m = bpy.data.materials.new("h")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*c, 1)
        me.materials.append(m)
        o = bpy.data.objects.new("hospede", me)
        o.matrix_world = M @ F.Matrix.Translation((x, y, z)) @ F.Matrix.Rotation(math.radians(ang), 4, "X")
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments = .12, 2
        V.S.collection.objects.link(o)
        o["monstro"] = 1
    if lanterna:
        q = M @ F.Vector((1.5, 1.7, 3.2))
        l = V.luz("SPOT", q, 700, (1, .95, .85), M @ F.Vector((1.9, 14, .4)), .10, 50)
        l["monstro"] = 1


PLACA = [None]
PELE = {"fita_1": .15, "fita_2": .5, "cam_geradores_m": .4, "cam_quarto_m": .5}  # força da luz que só ele recebe


def prepara(k):
    """O que muda no cenário de cada fita: relógio sem ponteiros (o jogo desenha a hora) e porta entreaberta."""
    import bpy
    import foto_lugar as F
    for o in bpy.data.objects:
        if o.name.startswith("relogio_carrilhao:") and o.data.name.startswith("Fixo__ferro"):
            o.hide_render = k == "fita_1"
        if o.name.startswith("porta_quarto:Porta_q103") and o.data.name.startswith("Folha"):
            if "antes" not in o:
                o["antes"] = [x for l in o.matrix_world for x in l]
            A = np.array(list(o["antes"])).reshape(4, 4)
            M = F.Matrix([list(l) for l in A])
            R = F.Matrix.Rotation(math.radians(38 if k == "fita_2" else 0), 4, "Z")
            D = F.Matrix.Translation((2.35, 0, 0))
            o.matrix_world = M @ D @ R @ D.inverted()
            PLACA[0] = o.matrix_world @ F.Vector((0, .27, 6.2))  # onde o jogo escreve o número do quarto


def onde(p, raio=None):
    """Posição (0-1) de um ponto do mundo na imagem final, já com a lente da fita; com raio, também o tamanho (fração da largura)."""
    import bpy
    import foto_lugar as F
    from bpy_extras.object_utils import world_to_camera_view as wc
    S = bpy.context.scene
    bpy.context.view_layer.update()

    def uv(q):
        c = wc(S, S.camera, q)
        alvo = np.array([c.x * 2 - 1, 1 - c.y * 2])
        x = alvo.copy()
        for _ in range(30):
            x = alvo / (1 + .085 * (x @ x))
        return (x + 1) / 2
    a = uv(F.bl(p) if len(p) == 3 and not isinstance(p, F.Vector) else p)
    if raio is None:
        return a.round(4).tolist()
    b = uv(F.bl((p[0], p[1] + raio, p[2])))
    return a.round(4).tolist(), round(float(abs(b[1] - a[1]) * H / W), 4)


def monta(k, d, B):
    import bpy
    import foto_lugar as F
    import kit_previa as V
    base = k[:-2] if k.endswith("_m") else k
    pos, alvo, lente, ir = VISTAS[base]
    P, T = F.bl(pos), F.bl(alvo)
    F.luzes(d, True, P, 60, {a[0] for a in d["A"] if float(a[1]) <= pos[0] <= float(a[3]) and float(a[2]) <= pos[2] <= float(a[4]) and float(a[5]) - 1 <= pos[1] <= float(a[5]) + float(a[6])})
    n = (T - P).normalized()
    q = V.luz("SPOT", P + n * .3 + F.Vector((0, 0, -.35)), ir, (1, 1, 1), T, raio=.10, ang=86)
    q.visible_camera = False
    V.camera(P, T, lente)
    for o in [o for o in bpy.data.objects if o.get("monstro")]:
        bpy.data.objects.remove(o)
    prepara(k)
    if k.startswith("fita_3"):
        for h in HOSPEDES[:int(k[-1]) - 1]:
            boneco(*h)
    if k in MONSTRO and B:
        import json
        import faceless_jogo as J
        pes, giro, pose = MONSTRO[k]
        antes = set(bpy.data.objects)
        arm, obs, rig = J.montar(B)
        J.posar(arm, json.load(open(os.path.join(B, "poses.json"))).get(pose, {}))
        arm.location, arm.rotation_euler = F.bl(pes), (0, 0, math.pi + math.radians(giro))
        ele = bpy.data.collections.new("ele")  # luz ligada só a ele: a pele devolve o infravermelho
        for o in set(bpy.data.objects) - antes:
            o["monstro"] = 1
            if o.type == "MESH":
                ele.objects.link(o)
        c = F.bl(pes) + F.Vector((0, 0, 6))
        q = V.luz("SPOT", P + F.Vector((0, 0, .4)), PELE.get(k, 1.0) * 26 * (c - P).length_squared, (1, 1, 1), c, raio=.05, ang=50)
        q.visible_camera = False
        q.light_linking.receiver_collection = ele
        q["monstro"] = 1


def cinza(arq):
    """Luminância sem os pontos brancos do render."""
    from PIL import Image
    from scipy.ndimage import median_filter
    im = np.asarray(Image.open(arq).convert("RGB"), float) / 255 @ [.34, .52, .14]
    m = median_filter(im, 3)
    return np.where(im > m * 1.6 + .05, m, im)


def fita(ent, sai, seed, base=None):
    """Tratamento de fita. A exposição sai de `base` (a mesma cena sem ele): a imagem não pode clarear quando ele aparece."""
    from PIL import Image
    from scipy.ndimage import gaussian_filter as g, gaussian_filter1d as g1, map_coordinates
    r = np.random.default_rng(seed)
    im, ref = cinza(ent), cinza(base or ent)
    branco = max(.35, np.percentile(ref, 99.2))
    gama = np.clip(math.log(.20) / math.log(np.clip(np.median(ref) / branco, .01, .9)), .60, 1.12)  # câmera antiga: ganho automático
    im = np.clip(im / branco, 0, 1.25) ** gama
    im = im + .55 * g(np.clip(im - .72, 0, 1), 6)  # brilho que vaza do tubo
    h, w = im.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    u, v = (xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2)
    k = 1 + .085 * (u * u + v * v)  # lente grande-angular
    desl = g1(r.standard_normal(h), 3) * 1.1
    for _ in range(2):  # rasgos horizontais da fita
        y0 = int(h * r.choice((r.uniform(.08, .26), r.uniform(.70, .92))))  # longe do meio, onde ele aparece
        desl += 9 * r.choice((-1, 1)) * np.exp(-((np.arange(h) - y0) / 2.6) ** 2)
    im = map_coordinates(im, [v * k * h / 2 + h / 2, u * k * w / 2 + w / 2 + desl[:, None]], order=1, mode="constant", cval=0)
    im = .80 * g1(im, .85, axis=1) + .20 * np.roll(g1(im, 1.4, axis=1), 4, 1)
    im = im * .95 + .030
    im += r.normal(0, .034, (h, w)) + g1(r.normal(0, .085, (h, w)), 1.6, axis=1)
    im *= np.where(np.arange(h) % 2, .90, 1.0)[:, None]
    im *= 1 + .05 * np.sin(np.arange(h) / h * 2 * math.pi * 1.5 + r.uniform(0, 6))[:, None]
    for _ in range(9):  # falhas brancas curtas
        y, x, n = r.integers(0, h), r.integers(0, w), r.integers(5, 34)
        im[y, x:x + n] += np.linspace(.55, .05, len(im[y, x:x + n]))
    im *= 1 - .50 * np.clip(np.hypot(u, v) - .55, 0, 1) ** 1.4
    im = np.clip(im, 0, 1)
    Image.fromarray((np.stack([im * .93, im, im * .965], -1) * 255).astype("uint8")).save(sai, optimize=True)


if __name__ == "__main__":
    if "--" in sys.argv:
        import bpy
        import foto_lugar as F
        a = sys.argv[sys.argv.index("--") + 1:]
        op = lambda n, d: a[a.index(n) + 1] if n in a else d
        d = F.le(a[0])
        F.cena(a[0], d, True, W, H, int(op("--am", 20)), .9, int(op("--fios", 2)))
        for k in [x for x in a[2:] if x in VISTAS or x in MONSTRO]:
            monta(k, d, op("--monstro", ""))
            bpy.context.scene.render.filepath = os.path.join(os.path.abspath(a[1]), k + ".png")
            bpy.ops.render.render(write_still=True)
            print("CAMERA", k, *([onde((27.74, 7.53, 22.2), .76)] if k == "fita_1" else [onde(PLACA[0])] if k == "fita_2" else []), flush=True)
    elif sys.argv[1] == "fita":
        os.makedirs(sys.argv[3], exist_ok=True)
        for f in sorted(os.listdir(sys.argv[2])):
            if f.endswith(".png"):  # mesma semente com e sem ele
                b = f[:-4].removesuffix("_m")
                sem = os.path.join(sys.argv[2], b + ".png")
                fita(os.path.join(sys.argv[2], f), os.path.join(sys.argv[3], f), 100 + sum(map(ord, b)), sem if os.path.exists(sem) else None)
