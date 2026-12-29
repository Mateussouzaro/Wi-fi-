"""celular.py — imita o que o Roblox mostra num celular na qualidade "baixa". O Blender só dá a geometria (posição, normal, cor, aspereza, metal
e neon por ponto); a luz é conta aqui, sem chuvisco, e trocar cor ou brilho não pede outro render. Usado por foto_lugar.py --celular.

Medido num print do lobby (Android, versão 12, mesma câmera, 26 mil pontos, erro médio 9 em 255): nessa qualidade o motor usa a luz por blocos:
a lâmpada clareia igual para todos os lados da peça (sem frente e costas, sem relevo, sem reflexo), some só perto do alcance, a cor passa pela
curva ACES e depois vêm tinta, contraste e saturação do ColorCorrection. Quem dá volume ali é a textura, a marca de sombra e a queda da luz.
A força do Ambient o print não deixou separar: as HIPOTESES A e B dão o mesmo print e só discordam no escuro. A luz tem que servir nas duas.

Acender de novo sem o Blender (segundos), com as camadas de `foto_lugar.py --celular ... --guarda sim` e as luzes do código de agora:
  node tests/run_t.js tools/modelagem/foto_lugar.lua > despejo.txt      (foto_lobby.lua para o lobby; antes, tests/converter.sh)
  python3 tools/modelagem/celular.py PASTA despejo.txt jogo|lobby aceso|apagao SAIDA.jpg [--luzes 14] camada[=ambiente] ...
Uma linha por hipótese; no apagão a lanterna está ligada. Story: FACELESS-KIT
"""
import math
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from brilhos import perfil  # noqa: E402

AJUSTE = {"exposicao": .577, "ambiente": 2.9, "queda": (6.87, .768), "blocos": True, "brilho": 0.0, "neon": 1.0}
HIPOTESES = {"A": {"exposicao": .684, "ambiente": 1, "queda": (6.93, .83)}, "B": {"exposicao": .573, "ambiente": 2.9, "queda": (6.4, .89)}}
CAMADAS = ("Pos", "Nor", "Cor", "Mat", "Neon")
RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def lin(c):
    return (np.array(c, float) / 255) ** 2.2


# ------------------------------------------------------------------ Blender: um ponto de cada vez, sem luz
def camadas(mat, neon=None):
    """Põe em cada material as saídas que a conta usa, já multiplicadas pela transparência (decalque sobre parede soma certo)."""
    n, l = mat.node_tree.nodes, mat.node_tree.links
    if "AOV_Pos" in n:
        return
    b = n["Principled BSDF"]

    def fonte(nome, padrao):
        e = b.inputs[nome]
        return (e.links[0].from_socket, None) if e.is_linked else (None, padrao if padrao is not None else e.default_value)
    alfa, a0 = fonte("Alpha", None)

    def grava(nome, soc, val):
        o = n.new("ShaderNodeOutputAOV")
        o.name = nome  # até o Blender 4.0 o nome da saída é o nome do nó
        if hasattr(o, "aov_name"):
            o.aov_name = nome
        m = n.new("ShaderNodeVectorMath")
        m.operation = "SCALE"
        if soc is not None:
            l.new(soc, m.inputs[0])
        else:
            m.inputs[0].default_value = tuple(val)[:3]
        if alfa is not None:
            l.new(alfa, m.inputs["Scale"])
        else:
            m.inputs["Scale"].default_value = float(a0)
        l.new(m.outputs[0], o.inputs["Color"])
    g = n.new("ShaderNodeNewGeometry")
    g.name = "AOV_Pos"
    grava("Pos", g.outputs["Position"], None)
    s, v = fonte("Normal", (0, 0, 0))
    grava("Nor", s if s is not None else g.outputs["Normal"], None)
    s, v = fonte("Base Color", None)
    grava("Cor", s, v)
    j = n.new("ShaderNodeCombineXYZ")
    for i, nome in enumerate(("Roughness", "Metallic")):
        s, v = fonte(nome, None)
        if s is not None:
            l.new(s, j.inputs[i])
        else:
            j.inputs[i].default_value = float(v)
    j.inputs[2].default_value = 1
    grava("Mat", j.outputs[0], None)
    s, v = fonte("Emission Color", None)
    if neon is not None:
        s, v = None, neon
    elif b.inputs["Emission Strength"].default_value == 0:
        s, v = None, (0, 0, 0)
    grava("Neon", s, v)


def prepara(S, amostras=6):
    import bpy
    c, v = S.cycles, S.view_layers[0]
    for m in bpy.data.materials:
        if m.use_nodes and "Principled BSDF" in m.node_tree.nodes:
            camadas(m)
    for o in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    c.max_bounces = c.diffuse_bounces = c.glossy_bounces = 0
    c.samples, c.use_adaptive_sampling, c.use_denoising, c.transparent_max_bounces = amostras, False, False, 10
    c.pixel_filter_type, c.filter_width = "BOX", .01
    S.world.node_tree.nodes["Background"].inputs[1].default_value = 0
    v.pass_alpha_threshold = 1.0  # com o padrão (0,5) o Cycles para de somar as camadas numa marca mais forte que isso: a sombra virava buraco preto
    while v.aovs:
        v.aovs.remove(v.aovs[0])
    for nome in CAMADAS:
        a = v.aovs.add()
        a.name, a.type = nome, "COLOR"
    novo = hasattr(S, "compositing_node_group")  # do Blender 5 em diante
    if novo:
        t = S.compositing_node_group = bpy.data.node_groups.new("Camadas", "CompositorNodeTree")
    else:
        S.use_nodes = True
        t = S.node_tree
        t.nodes.clear()
    r = t.nodes.new("CompositorNodeRLayers")
    f = t.nodes.new("CompositorNodeOutputFile")
    if novo:
        f.format.media_type, f.directory, f.file_name = "IMAGE", bpy.app.tempdir, ""
    else:
        f.base_path = bpy.app.tempdir
        f.file_slots.clear()
    f.format.file_format, f.format.color_mode, f.format.color_depth = "OPEN_EXR", "RGB", "32"
    for i, nome in enumerate(CAMADAS):
        if novo:
            f.file_output_items.new("RGBA", nome + "_")
        else:
            f.file_slots.new(nome + "_")
        t.links.new(r.outputs[nome], f.inputs[i])
    if not novo:
        t.links.new(r.outputs["Image"], t.nodes.new("CompositorNodeComposite").inputs[0])


def le_camadas(S):
    import bpy
    d = {}
    for nome in CAMADAS:
        arq = [os.path.join(bpy.app.tempdir, nome + "_" + q + ".exr") for q in ("%04d" % S.frame_current, "")]
        im = bpy.data.images.load(arq[0] if os.path.exists(arq[0]) else arq[1])
        im.colorspace_settings.name = "Non-Color"
        w, h = im.size
        a = np.empty(w * h * 4, "f4")
        im.pixels.foreach_get(a)
        bpy.data.images.remove(im)
        d[nome] = a.reshape(h, w, 4)[::-1, :, :3].copy()
    return d


# ------------------------------------------------------------------ a conta da luz (só numpy)
def ilumina(g, olho, luzes, aj=AJUSTE):
    """luzes = [(spot, pos, dir, cor linear, brilho, alcance, angulo)], tudo em eixos do Blender. Devolve a luz que sai de cada ponto, sem o ambiente."""
    P, A = g["Pos"], g["Cor"]
    n = g["Nor"] / np.maximum(np.linalg.norm(g["Nor"], axis=-1, keepdims=True), 1e-6)
    v = np.array(olho) - P
    v /= np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-6)
    r = np.zeros_like(A, float)
    for spot, p, q, cor, forca, alc, ang in luzes:
        L = np.array(p) - P
        d = np.linalg.norm(L, axis=-1)
        k = np.clip(1 - (d / alc) ** aj["queda"][0], 0, None) ** aj["queda"][1] * forca
        if not k.any():
            continue
        L = L / np.maximum(d, 1e-3)[..., None]
        if spot:
            c = -(L * np.array(q)).sum(-1)
            c1, c0 = math.cos(math.radians(ang / 2)), math.cos(math.radians(ang / 2) * .6)
            k = k * np.clip((c - c1) / max(c0 - c1, 1e-3), 0, 1)
        nl = 1 if aj["blocos"] else np.clip((n * L).sum(-1), 0, 1)
        e = (k * nl)[..., None] * np.array(cor)
        r += e * A
        if aj["brilho"]:
            asp, met = np.clip(g["Mat"][..., 0], .08, 1), np.clip(g["Mat"][..., 1], 0, 1)[..., None]
            h = L + v
            h /= np.maximum(np.linalg.norm(h, axis=-1, keepdims=True), 1e-6)
            a2 = asp ** 4
            D = a2 / ((np.clip((n * h).sum(-1), 0, 1) ** 2 * (a2 - 1) + 1) ** 2)
            r += aj["brilho"] * e * (.04 * (1 - met) + A * met) * np.minimum(D, 12)[..., None]
    return r


def no_ar(v, g, olho, halos, feixes):
    """Halo (BillboardGui) e feixe de luar (Beam) por cima da luz `v`, cortados pelo que está na frente. halos = [(pos, cor, tam, forca)],
    feixes = [(de, ate, cor, larg0, larg1, visto)]. Supõe que os dois entram antes da curva da tela, como o vidro aceso (sem print que confirme)."""
    r = g["Pos"] - olho
    longe = np.linalg.norm(r, axis=-1)
    r = r / np.maximum(longe, 1e-6)[..., None]
    h, w = longe.shape
    f = r[h // 2 - 1:h // 2 + 1, w // 2 - 1:w // 2 + 1].reshape(-1, 3).mean(0)
    f /= np.linalg.norm(f)
    c = r @ f
    s = lambda t, m: np.clip((1 - t) / m, 0, 1) ** 2 * (3 - 2 * np.clip((1 - t) / m, 0, 1))
    for p, cor, tam, forca in sorted(halos, key=lambda x: -np.linalg.norm(x[0] - olho)):
        d = (p - olho) @ f
        if d < 1:
            continue
        t = d / np.maximum(c, 1e-3)
        q = np.linalg.norm(olho + r * t[..., None] - p, axis=-1) / (tam / 2)
        a = perfil(q)
        a = a * forca * np.clip((np.linalg.norm(p - olho) - 2) / 6, .3, 1) * (longe > t - .8)
        v = v * (1 - a[..., None]) + a[..., None] * np.array(cor)
    for a0, a1, cor, l0, l1, visto in feixes:
        e = a1 - a0
        comp = np.linalg.norm(e)
        e = e / comp
        n = np.cross(e, np.cross(a0 - olho, e))  # plano do feixe: contém o eixo e olha para a câmera
        n /= max(np.linalg.norm(n), 1e-6)
        t = ((a0 - olho) @ n) / np.where(np.abs(r @ n) < 1e-4, 1e-4, r @ n)
        q = olho + r * t[..., None] - a0
        y = (q @ e) / comp
        x = np.abs(q @ np.cross(e, n)) / ((l0 + (l1 - l0) * np.clip(y, 0, 1)) / 2)
        k = s(x, .6) * s(np.abs(y * 2 - 1), .6) * np.interp(y, [0, .45, 1], [visto, visto * .55, 0]) * ((y > 0) & (y < 1) & (t > 0) & (longe > t))
        v = v + k[..., None] * np.array(cor)
    return v


def aces(x):
    return np.clip(x * (2.51 * x + .03) / (x * (2.43 * x + .59) + .14), 0, 1)


def tela(g, olho, luzes, ar, aj=AJUSTE, halos=(), feixes=()):
    """ar = { ambiente (0-255), tinta (0-255), saturacao, exposicao, contraste } do Config. Devolve a imagem em 0 a 255."""
    v = ilumina(g, olho, luzes, aj) + g["Cor"] * np.array(ar["ambiente"]) / 255 * aj["ambiente"] + g["Neon"] * aj["neon"]
    if halos or feixes:
        v = no_ar(v, g, olho, halos, feixes)
    s = aces(v * 2 ** ar["exposicao"] * aj["exposicao"]) ** (1 / 2.2) * np.array(ar["tinta"]) / 255
    s = .5 + (s - .5) * (1 + ar["contraste"])
    c = (s @ np.array([.299, .587, .114]))[..., None]
    return np.clip(c + (s - c) * (1 + ar["saturacao"]), 0, 1) * 255


def grava(img, png, reduz=2):
    from PIL import Image
    im = Image.fromarray(np.asarray(img).astype("u1"))
    if reduz > 1:
        im = im.resize((im.width // reduz, im.height // reduz), Image.BOX)
    im.save(png)


# ------------------------------------------------------------------ prévia rápida: camadas guardadas + luzes do código
def _fonte(nome):
    return open(os.path.join(RAIZ, "src/ReplicatedStorage/Shared", nome), encoding="utf-8").read()


def ar_do_jogo(modo):
    """Ambiente e cor da tela de Config.AMBIENTE, com as mudanças do lobby por cima."""
    s, r = _fonte("Config.luau"), {}
    for bloco in ("AMBIENTE", "AMBIENTE_LOBBY")[:2 if modo == "lobby" else 1]:
        b = s[s.index("Config." + bloco + " = {"):][:900].split("\n}")[0]
        for k, ex in (("ambiente", r"\bAmbient = \{([^}]*)\}"), ("tinta", r"Tint = \{([^}]*)\}"), ("saturacao", r"Saturation = ([-\d.]+)"), ("exposicao", r"Exposicao = ([-\d.]+)"),
                      ("contraste", r"Contrast = ([-\d.]+)")):
            m = re.search(ex, b)
            if m:
                r[k] = [float(x) for x in m.group(1).split(",")] if "," in m.group(1) else float(m.group(1))
    return r


def lampadas(despejo):
    """Cada lâmpada do despejo com os anéis dela: [[{ spot, pos, dir, cor, brilho, alcance, angulo, circuito, sala, falha, peca }, ...], ...]."""
    r = {}
    for ln in open(despejo, encoding="utf-8"):
        f = ln.rstrip("\n").split("\t")
        if f[0] == "L":
            spot, v = f[1] == "SpotLight", lambda t: np.array([float(x) for x in t.split()])[[0, 2, 1]] * (1, -1, 1)
            r.setdefault((f[2], f[11]), []).append(dict(spot=spot, pos=v(f[2]), dir=v(f[3]), cor=tuple(lin([int(f[4][i:i + 2], 16) for i in (0, 2, 4)])), brilho=float(f[5]), alcance=float(f[6]),
                                                       angulo=float(f[7]) if spot else 0, circuito=f[8], sala=f[9], falha=f[10], peca=f[11]))
    return [sorted(g, key=lambda x: -x["alcance"]) for g in r.values()]


def lanterna(g, olho):
    """O facho e o halo de Config.LANTERNA, do olho para o meio da foto."""
    b = _fonte("Config.luau")
    b = b[b.index("Config.LANTERNA = {"):][:600]
    h, w = g["Pos"].shape[:2]
    d = g["Pos"][h // 2 - 6:h // 2 + 6, w // 2 - 6:w // 2 + 6].reshape(-1, 3).mean(0) - olho
    num = lambda k, t: float(re.search(k + r" = ([\d.]+)", t).group(1))
    cor = tuple(lin([float(x) for x in re.search(r"COR = \{([^}]*)\}", b).group(1).split(",")]))
    return [(True, olho + np.array([0, 0, -.7]), d / np.linalg.norm(d), cor, num("BRILHO", t), num("ALCANCE", t), num("ANGULO", t)) for t in (b, b[b.index("HALO"):])]


def previa(a):
    """Uma foto: o jogo escolhe as `n` lâmpadas acesas e visíveis mais próximas (LuzRegra.escolher, distância da qualidade baixa)."""
    camada, sala, despejo, modo, aceso, hip, n = a
    z = np.load(camada, allow_pickle=True)
    g, olho, t = {k: z[k].astype(float) for k in CAMADAS}, z["olho"], []
    dados = _fonte("LuzDados.luau")
    vis = re.search(r"(?m)^\s*%s = \{(.*)\}" % re.escape(sala), _fonte("Visibilidade.luau"))
    vis = set(re.findall(r"(\w+) = true", vis.group(1))) | {sala} if vis and modo == "jogo" else None
    raio, halos, feixes = float(os.environ.get("CLARAO", 0)), [], []
    for gr in lampadas(despejo):
        l = gr[0]
        c = l["circuito"]
        if l["falha"] == "falha" or vis and l["sala"] not in vis or not (c == "sempre" or c == "emergencia" and not aceso or c not in ("emergencia", "carro", "farol") and aceso):
            continue
        pri = re.search(r"(?m)^\t%s = .*\bpri = (-?\d+)" % re.escape(l["peca"]), dados)
        t.append((np.linalg.norm(l["pos"] - olho) - l["alcance"] * .6 - (int(pri.group(1)) if pri else 0), len(t), gr))
        ln = re.search(r"(?m)^\t%s = .*" % re.escape(l["peca"]), dados)
        ha = ln and re.search(r"halo = \{ tam = ([\d.]+), forca = ([\d.]+)", ln.group(0))
        if ha and (l["peca"] not in ("arandela", "luz_emergencia", "placa_saida") or l["sala"] == sala or modo == "lobby"):  # as de parede não vazam para o outro lado
            halos.append((l["pos"], l["cor"], float(ha.group(1)), float(ha.group(2))))
        if ln and "ceu = true" in ln.group(0):
            queda, ang = min(max(l["pos"][2] - (0 if l["pos"][2] < 14 or modo == "lobby" or l["sala"] == "saguao" else 14), 4), 24), math.radians(40)
            comp = min(queda / math.sin(ang), 34)
            feixes.append((l["pos"] + l["dir"] * .4, l["pos"] + l["dir"] * math.cos(ang) * comp - np.array([0, 0, math.sin(ang) * comp]), l["cor"], 4.6, 7.5, min(.16 * (1 + 3 * raio), .9)))
            if raio:
                gr[0] = dict(l, alcance=44, brilho=l["brilho"] + raio * 5)
    ls = [(l["spot"], l["pos"], l["dir"], l["cor"], l["brilho"], l["alcance"], l["angulo"]) for d, _, gr in sorted(t)[:n] if d <= 60 for l in gr]
    ar, aj = ar_do_jogo(modo), dict(AJUSTE, **HIPOTESES[hip])
    if hip == "A":
        ar["ambiente"] = [255 * (x / 255) ** 2.2 for x in ar["ambiente"]]
    halos = sorted(halos, key=lambda x: np.linalg.norm(x[0] - olho))[:n]
    img = tela(g, olho, ls + ([] if aceso else lanterna(g, olho)), ar, aj, halos, feixes)
    h, w = img.shape[0] // 2 * 2, img.shape[1] // 2 * 2
    return img[:h, :w].reshape(h // 2, 2, w // 2, 2, 3).mean((1, 3)).astype("u1")


if __name__ == "__main__":
    from multiprocessing import Pool

    from PIL import Image
    o = sys.argv[1:]
    n = 14
    if "--luzes" in o:
        i = o.index("--luzes")
        n = int(o[i + 1])
        del o[i:i + 2]
    pasta, despejo, modo, luz, saida = o[:5]
    fotos = [(os.path.join(pasta, x.split("=")[0] + ".npz"), x.split("=")[-1]) for x in o[5:]]
    with Pool(3) as p:
        r = p.map(previa, [(c, s, despejo, modo, luz == "aceso", hip, n) for hip in HIPOTESES for c, s in fotos], chunksize=1)
    Image.fromarray(np.concatenate([np.concatenate(r[i:i + len(fotos)], 1) for i in range(0, len(r), len(fotos))], 0)).save(saida, quality=90)
