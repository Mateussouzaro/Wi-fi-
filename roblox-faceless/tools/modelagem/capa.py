"""capa.py — artes da página do jogo fotografadas no hotel de verdade, com o monstro do jogo. Story: FACELESS-KIT
blender -b -t 2 --python tools/modelagem/capa.py -- d.txt pasta_do_assado pasta_saida <cena,cena> [--tam 960x540] [--am 24] [--fios 2]
python3 tools/modelagem/capa.py final entrada.npz saida.png <cena> [logo.png]      (revela.py: limpa, névoa, brilho; aqui vinheta, granulado e logo)
Coordenadas do Roblox; giro 90 = olhando para +x, 0 = +z."""
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

VERM, QUENTE, FRIA = (1, .20, .11), (1, .74, .42), (.62, .78, 1)
# luzes extras: (tipo, posição, energia, cor, alvo, raio, abertura)
CENAS = {
    # "Vocês entraram em quatro... mas cinco vão sair": a saída, contra o letreiro
    "rua": dict(olho=(134.5, 1.3, 19.0), alvo=(170, 5.6, 21.0), lente=27, salas={"rampa"}, luz=2.6, amb=.8, nevoa=(18, 95, (.010, .016, .024), .85),
                monstro=((152.6, 0, 24.6), -100, "parado"), hospedes=[((158.6, 0, 8.5), 84, "5B6B74", True), ((160.4, 0, 12.0), 90, "7A4A3C", False), ((159.4, 0, 15.6), 88, "8A8574", False), ((159.0, 0, 31.6), 94, "39423A", False)],
                luzes=[("SPOT", (171.5, 9.0, 21), 7000, VERM, (158, 1, 21), 1.0, 110), ("SPOT", (136, 9, 4), 260, FRIA, (160, 3, 21), .8, 60), ("SPOT", (163, 15, 21), 200, QUENTE, (175, 9.6, 21), .5, 60),
                       ("SPOT", (137, 7.5, 27.5), 1500, (.86, .92, 1), (152.6, 7.9, 24.6), .25, 36), ("SPOT", (161, 13, 32), 4200, FRIA, (152.6, 7, 24.6), .5, 50)], tira=[(173.6, 9.5, 21, 3.2, True)]),
    "corredor": dict(olho=(-23.4, 18.0, -6.4), alvo=(-7, 19.1, -6.1), lente=25, salas={"corredor_a"}, luz=1.5, amb=.16, nevoa=(10, 48, (.016, .007, .007), .8),
                     monstro=((-10.6, 14, -4.6), -98, "andar_a"), luzes=[("SPOT", (-22.8, 17.2, -5.6), 1500, (1, .93, .80), (-10, 19.4, -5.0), .05, 46), ("SPOT", (-19, 20.5, -8.2), 900, (1, .95, .86), (-10.8, 22.2, -4.8), .12, 24), ("SPOT", (1, 21.5, -5), 1300, VERM, (-10, 20, -5), .4, 60)]),
    "porta": dict(olho=(11.6, 20.0, -1.7), alvo=(15.3, 19.5, -10.4), lente=27, salas={"corredor_a"}, luz=1.6, amb=.16, nevoa=(6, 40, (.012, .010, .014), .5), prepara="fita_2",
                  monstro=((17.0, 14, -12.6), 8, "espiar"), luzes=[("SPOT", (11.2, 18.8, -1.4), 1100, (1, .93, .80), (15.0, 20.4, -10.5), .05, 40), ("POINT", (17, 20, -16), 300, FRIA, None, .3, 0)]),
    "icone": dict(olho=(-10.6, 21.2, -7.6), alvo=(-3.2, 22.28, -4.07), lente=98, salas={"corredor_a"}, luz=2.2, amb=.14, nevoa=(6, 60, (.05, .010, .010), .85), tira=[(14, 21.5, -.6, 2.6, False)],
                  monstro=((-3.0, 14, -4.6), -108, "parado"), luzes=[("SPOT", (-7.8, 25.4, -2.2), 1150, QUENTE, (-3.2, 21.6, -4.8), .10, 40), ("SPOT", (2.4, 22.5, -8.6), 8000, VERM, (-3.2, 21.8, -4.8), .3, 60), ("SPOT", (2.5, 24, -1.0), 1500, FRIA, (-3.2, 21.6, -4.8), .3, 60)]),
    "icone_flor": dict(olho=(-10.9, 21.25, -7.75), alvo=(-4.0, 22.47, -4.72), lente=78, salas={"corredor_a"}, luz=2.2, amb=.16, nevoa=(6, 60, (.05, .010, .010), .85), tira=[(14, 21.5, -.6, 2.6, False)],
                       monstro=((-3.0, 14, -4.6), -94, "rosto_aberto"), luzes=[("SPOT", (-10.0, 23.8, -5.2), 620, (1, .86, .78), (-4.2, 22.2, -4.9), .12, 46), ("SPOT", (-9.0, 20.2, -10.4), 150, (1, .42, .34), (-4.2, 22.0, -4.9), .30, 46),
                                                                              ("SPOT", (1.6, 23.2, -9.4), 17000, (1, .09, .05), (-3.4, 22.2, -4.8), .3, 60), ("SPOT", (1.8, 24.4, -1.2), 6500, (1, .12, .07), (-3.4, 22.2, -4.8), .3, 60)]),
    # a mesma flor contra a luz: só o contorno e os dentes, sem carne à vista (regra do Roblox para ícone: público amplo)
    "icone_silhueta": dict(olho=(-10.9, 21.25, -7.75), alvo=(-4.0, 22.47, -4.72), lente=78, salas={"corredor_a"}, luz=2.2, amb=.10, nevoa=(6, 60, (.09, .012, .010), .95), tira=[(14, 21.5, -.6, 2.6, False)],
                           monstro=((-3.0, 14, -4.6), -94, "rosto_aberto"), luzes=[("SPOT", (-9.4, 26.4, -4.9), 60, (.80, .88, 1), (-4.6, 22.2, -4.9), .10, 30),
                                                                                  ("SPOT", (1.6, 23.2, -9.4), 26000, (1, .09, .05), (-3.4, 22.2, -4.8), .3, 60), ("SPOT", (1.8, 24.4, -1.2), 15000, (1, .12, .07), (-3.4, 22.2, -4.8), .3, 60)]),
    "icone_b": dict(olho=(-10.6, 21.2, -7.6), alvo=(-4.0, 22.35, -4.75), lente=74, salas={"corredor_a"}, luz=2.2, amb=.14, nevoa=(6, 60, (.05, .010, .010), .85), tira=[(14, 21.5, -.6, 2.6, False)],
                    monstro=((-3.0, 14, -4.6), -94, "rosto_aberto"), luzes=[("SPOT", (-10.2, 22.9, -6.4), 900, QUENTE, (-4.2, 22.6, -4.9), .08, 34), ("SPOT", (2.4, 22.5, -8.6), 8000, VERM, (-3.2, 21.8, -4.8), .3, 60), ("SPOT", (2.5, 24, -1.0), 1500, FRIA, (-3.2, 21.6, -4.8), .3, 60)]),
}


def fotografa(d_arq, B, saida, nome, tam, am, fios):
    import bpy
    import cameras as C
    import faceless_jogo as J
    import foto_lugar as F
    import kit_previa as V
    c, d = CENAS[nome], F.le(d_arq)
    F.cena(d_arq, d, True, tam[0], tam[1], am, .9, fios)
    P, T = F.bl(c["olho"]), F.bl(c["alvo"])
    F.luzes(d, True, P, 60, c["salas"])
    for o in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        o.data.energy *= c["amb"]
    bpy.context.view_layer.update()  # luz recém-criada ainda está na origem sem isto
    for alvo in c.get("tira", ()):  # abajur ou lâmpada que rouba a cena: some a peça e a luz dela
        a = F.bl(alvo[:3])
        for o in bpy.data.objects:
            m = o.matrix_world.translation
            if o.type in ("LIGHT", "MESH", "EMPTY") and math.dist(m, a) < alvo[3] and (o.type == "LIGHT" or not alvo[4]):
                o.hide_render = True
    if c.get("prepara"):
        C.prepara(c["prepara"])
    if nome == "rua":  # no jogo este texto é um SurfaceGui (Hotel.luau, exterior)
        x = bpy.data.curves.new("vagas", "FONT")
        x.body, x.size, x.align_x, x.align_y = "HÁ VAGAS", 1.02, "CENTER", "CENTER"
        x.font = bpy.data.fonts.load("/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf")
        m = bpy.data.materials.new("vagas")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.10, .004, .003, 1)
        o = bpy.data.objects.new("vagas", x)
        o.data.materials.append(m)
        o.location, o.rotation_euler, o.scale = F.bl((174.55, 5.42, 21)), (math.pi / 2, 0, -math.pi / 2), (.80, 1, 1)
        bpy.context.collection.objects.link(o)
    chao = lambda p: (p[0], -14 + 14 * (p[0] - 120) / 30 if nome == "rua" and p[0] < 150 else p[1], p[2])
    for p, g, cor, lant in c.get("hospedes", ()):
        C.boneco(chao(p), g, cor, lant)
    pes, giro, pose = c["monstro"]
    arm, _, _ = J.montar(B)
    J.posar(arm, json.load(open(os.path.join(B, "poses.json")))[pose])
    arm.location, arm.rotation_euler = F.bl(pes), (0, 0, math.pi + math.radians(giro))
    for tipo, pos, w, cor, alvo, raio, ab in c["luzes"]:
        q = V.luz(tipo, F.bl(pos), w, cor, F.bl(alvo) if alvo else None, raio=raio, **({"ang": ab} if ab else {}))
        q.visible_camera = q.visible_transmission = q.visible_glossy = False
    V.camera(P, T, c["lente"])
    import revela
    revela.passes(V.S, os.path.abspath(saida), c["nevoa"][:2])
    print("CAPA", nome, flush=True)


# onde vai o nome: largura, centro x, topo y (frações da imagem)
NOME = {"rua": (.45, .5, .766), "corredor": (.40, .235, .70), "icone": (.80, .5, .80), "icone_b": (.80, .5, .80), "icone_flor": (.80, .5, .80), "icone_silhueta": (.80, .5, .80)}


def com_nome(s, logo, nome):
    """Cola o logo com uma sombra macia por baixo."""
    from PIL import Image
    from scipy.ndimage import gaussian_filter as g
    w, h = s.size
    lar, cx, top = NOME.get(nome, (.46, .5, .74))
    lg = Image.open(logo).convert("RGBA")
    lg = lg.crop(lg.getchannel("A").point(lambda v: 255 * (v > 12)).getbbox())
    lw = int(w * lar)
    lg = lg.resize((lw, int(lg.height * lw / lg.width)), Image.LANCZOS)
    px, py = int(w * cx - lw / 2), int(h * top)
    a = np.zeros((h, w), np.float32)
    b = np.asarray(lg.getchannel("A"), np.float32) / 255
    b = b[:h - py]
    a[py:py + b.shape[0], px:px + lw] = b
    a = np.clip(g(a, h / 60) * 1.25 + g(a, h / 260) * .6, 0, .88)[..., None]
    s = Image.fromarray((np.asarray(s, np.float32) * (1 - a)).astype("uint8")).convert("RGBA")
    s.alpha_composite(lg, (px, py))
    return s.convert("RGB")


def final(ent, sai, nome, logo=None):
    from PIL import Image
    import revela
    c = CENAS[nome]
    im = revela.revela(ent, c["nevoa"][2:], c["luz"])
    h, w, _ = im.shape
    y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]
    im *= (1 - .42 * np.clip(np.hypot(x * .92, y) - .62, 0, 1) ** 1.5)[..., None]
    im += np.random.default_rng(7).normal(0, .012, (h, w, 1))
    s = Image.fromarray((np.clip(im, 0, 1) * 255).astype("uint8"))
    if logo:
        s = com_nome(s, logo, nome)
    s.save(sai, quality=93)


if __name__ == "__main__":
    if sys.argv[1:2] == ["nome"]:  # nome pronta.png saida.png <cena> logo.png
        from PIL import Image
        com_nome(Image.open(sys.argv[2]).convert("RGB"), sys.argv[5], sys.argv[4]).save(sys.argv[3], quality=93)
    elif "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        op = lambda n, v: a[a.index(n) + 1] if n in a else v
        for nome in a[3].split(","):
            fotografa(a[0], a[1], os.path.join(a[2], nome + ".npz"), nome, tuple(map(int, op("--tam", "960x540").split("x"))), int(op("--am", 24)), int(op("--fios", 2)))
    elif sys.argv[1] == "final":
        final(*sys.argv[2:6])
