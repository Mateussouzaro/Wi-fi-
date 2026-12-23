"""capa.py — artes da página do jogo fotografadas no hotel de verdade, com o monstro do jogo. Story: FACELESS-KIT
blender -b -t 2 --python tools/modelagem/capa.py -- d.txt pasta_do_assado saida.png <cena> [--tam 960x540] [--am 24] [--fios 2]
python3 tools/modelagem/capa.py final entrada.png saida.png <cena> [logo.png]      (brilho, cor, granulado e logo)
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
    "rua": dict(olho=(134.5, 1.3, 19.0), alvo=(170, 5.6, 21.0), lente=27, salas={"rampa"}, expo=1.5, amb=.8, nevoa=(18, 95, (.010, .016, .024), .85),
                monstro=((160.6, 0, 25.6), 84, "parado"), hospedes=[((158.6, 0, 8.9), 84, "5B6B74", True), ((160.4, 0, 13.6), 90, "7A4A3C", False), ((159.6, 0, 30.4), 88, "8A8574", False), ((158.4, 0, 35.0), 94, "39423A", False)],
                luzes=[("SPOT", (173, 9.0, 21), 7000, VERM, (158, 1, 21), 1.8, 110), ("SPOT", (136, 9, 4), 260, FRIA, (160, 3, 21), .8, 60)]),
    "corredor": dict(olho=(-23.4, 18.0, -6.4), alvo=(-7, 19.1, -6.1), lente=25, salas={"corredor_a"}, expo=.7, amb=.16, nevoa=(10, 48, (.016, .007, .007), .8),
                     monstro=((-10.6, 14, -4.6), -98, "andar_a"), luzes=[("SPOT", (-22.8, 17.2, -5.6), 1500, (1, .93, .80), (-10, 19.4, -5.0), .05, 46), ("SPOT", (-19, 20.5, -8.2), 900, (1, .95, .86), (-10.8, 22.2, -4.8), .12, 24), ("SPOT", (1, 21.5, -5), 1300, VERM, (-10, 20, -5), .4, 60)]),
    "porta": dict(olho=(11.6, 20.0, -1.7), alvo=(15.3, 19.5, -10.4), lente=27, salas={"corredor_a"}, expo=.8, amb=.16, nevoa=(6, 40, (.012, .010, .014), .5), prepara="fita_2",
                  monstro=((17.0, 14, -12.6), 8, "espiar"), luzes=[("SPOT", (11.2, 18.8, -1.4), 1100, (1, .93, .80), (15.0, 20.4, -10.5), .05, 40), ("POINT", (17, 20, -16), 300, FRIA, None, .3, 0)]),
    "icone": dict(olho=(-16.4, 21.4, -7.6), alvo=(-9.0, 22.05, -3.95), lente=78, salas={"corredor_a"}, expo=.7, amb=.10, nevoa=(6, 40, (.03, .008, .008), .8),
                  monstro=((-8.8, 14, -4.6), -116, "parado"), luzes=[("SPOT", (-16.5, 23.0, -2.6), 260, QUENTE, (-9, 21.8, -4.8), .25, 50), ("SPOT", (-3, 23, -8.4), 2200, VERM, (-9, 21.6, -4.8), .3, 60)]),
}


def fotografa(d_arq, B, saida, nome, tam, am, fios):
    import bpy
    import cameras as C
    import faceless_jogo as J
    import foto_lugar as F
    import kit_previa as V
    c, d = CENAS[nome], F.le(d_arq)
    F.cena(d_arq, d, True, tam[0], tam[1], am, c["expo"], fios)
    P, T = F.bl(c["olho"]), F.bl(c["alvo"])
    F.luzes(d, True, P, 60, c["salas"])
    for o in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        o.data.energy *= c["amb"]
    if c.get("prepara"):
        C.prepara(c["prepara"])
    chao = lambda p: (p[0], -14 + 14 * (p[0] - 120) / 30 if nome == "rua" and p[0] < 150 else p[1], p[2])
    for p, g, cor, lant in c.get("hospedes", ()):
        C.boneco(chao(p), g, cor, lant)
    pes, giro, pose = c["monstro"]
    arm, _, _ = J.montar(B)
    J.posar(arm, json.load(open(os.path.join(B, "poses.json")))[pose])
    arm.location, arm.rotation_euler = F.bl(pes), (0, 0, math.pi + math.radians(giro))
    for tipo, pos, w, cor, alvo, raio, ab in c["luzes"]:
        q = V.luz(tipo, F.bl(pos), w, cor, F.bl(alvo) if alvo else None, raio=raio, **({"ang": ab} if ab else {}))
        q.visible_camera = False
    V.camera(P, T, c["lente"])
    S = V.S
    ini, fim, cor, forca = c["nevoa"]
    S.view_layers[0].use_pass_mist = True
    S.world.mist_settings.start, S.world.mist_settings.depth, S.world.mist_settings.falloff = ini, fim - ini, "QUADRATIC"
    S.use_nodes = True
    N = S.node_tree
    N.nodes.clear()
    rl, mul, mix, out = (N.nodes.new("CompositorNode" + t) for t in ("RLayers", "Math", "MixRGB", "Composite"))
    mul.operation, mul.inputs[1].default_value = "MULTIPLY", forca
    mix.inputs[2].default_value = (*cor, 1)
    for a, b in ((rl.outputs["Mist"], mul.inputs[0]), (mul.outputs[0], mix.inputs[0]), (rl.outputs["Image"], mix.inputs[1]), (mix.outputs[0], out.inputs[0])):
        N.links.new(a, b)
    S.render.filepath = os.path.abspath(saida)
    bpy.ops.render.render(write_still=True)
    print("CAPA", nome, flush=True)


def final(ent, sai, nome, logo=None):
    from PIL import Image
    from scipy.ndimage import gaussian_filter as g, median_filter
    im = np.asarray(Image.open(ent).convert("RGB"), float) / 255
    h, w, _ = im.shape
    m = median_filter(im, (3, 3, 1))
    L = im.max(-1, keepdims=True)
    im = np.where(L > m.max(-1, keepdims=True) * 1.5 + .06, m, im)
    b = np.clip(im - .62, 0, 1)
    im = im + .55 * g(b, (h / 220, h / 220, 0)) + .75 * g(b, (h / 45, h / 45, 0)) + .5 * g(b, (h / 14, h / 14, 0))  # néon e lâmpadas vazam
    im = 1 - np.exp(-im * 1.45)
    im = np.clip((im - .015) / (.80 - .015), 0, 1) ** 1.06
    y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]
    im *= (1 - .42 * np.clip(np.hypot(x * .92, y) - .62, 0, 1) ** 1.5)[..., None]
    im += np.random.default_rng(7).normal(0, .012, (h, w, 1))
    s = Image.fromarray((np.clip(im, 0, 1) * 255).astype("uint8"))
    if logo:
        lg = Image.open(logo).convert("RGBA")
        lw = int(w * {"corredor": .40, "rua": .40}.get(nome, .46))
        lg = lg.resize((lw, int(lg.height * lw / lg.width)), Image.LANCZOS)
        px, py = {"rua": (int(w * .30), int(h * .745)), "corredor": (int(w * .035), int(h * .70))}.get(nome, (int(w * .27), int(h * .74)))
        sombra = Image.new("RGBA", s.size)
        sombra.paste((0, 0, 0, 215), (px, py), lg.getchannel("A"))
        sombra = Image.fromarray(g(np.asarray(sombra, float), (h / 90, h / 90, 0)).clip(0, 255).astype("uint8"), "RGBA")
        s = Image.alpha_composite(Image.alpha_composite(s.convert("RGBA"), sombra), Image.new("RGBA", s.size))
        s.alpha_composite(lg, (px, py))
        s = s.convert("RGB")
    s.save(sai, quality=93)


if __name__ == "__main__":
    if "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        op = lambda n, v: a[a.index(n) + 1] if n in a else v
        for nome in a[3].split(","):  # saida = pasta quando há mais de uma cena
            fotografa(a[0], a[1], os.path.join(a[2], nome + ".png") if os.path.isdir(a[2]) else a[2], nome, tuple(map(int, op("--tam", "960x540").split("x"))), int(op("--am", 24)), int(op("--fios", 2)))
    elif sys.argv[1] == "final":
        final(*sys.argv[2:6])
