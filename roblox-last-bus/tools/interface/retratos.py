#!/usr/bin/env python3
"""retratos.py — o rosto de cada sobrevivente para a conversa, a lista da turma e o final (Story: LASTBUS-GENTE).
  blender -b -t 2 --python tools/interface/retratos.py -- PASTA [nome,nome]   desenha os bustos (boca fechada e falando) em PASTA/<nome>_<0|1>.png
  python3 tools/interface/retratos.py PASTA                                  recorta, põe o contorno e monta assets/interface/retratos.png e retratos2.png
A folha tem 4 x 4 casas de 256; a ordem é a de GenteDados.ORDEM e o build.py leva a posição de cada um a Shared/Icones."""
import json, os, re, sys

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
DADOS = open(os.path.join(RAIZ, "src/ReplicatedStorage/Shared/GenteDados.luau"), encoding="utf-8").read()
ORDEM = re.findall(r'"(\w+)"', re.search(r"D\.ORDEM = \{(.*?)\}", DADOS).group(1))
CASA, COL = 256, 4
TROCA = {"Olho", "Susto", "Fecha", "BocaCalma", "BocaSorriso", "BocaFala", "BocaSusto"}
# boca fechada de cada um: quem chega sorrindo e quem chega sério
SORRI = {"zefa", "bento", "valdo", "iris", "genival", "nunes"}
# { giro, centro a mais em x, em z, meia altura do quadro } em unidades do tamanho da pessoa
QUADRO = {"caramelo": (-30, .5, -.02, .98), "socorro": (-22, 0, .24, 1.56), "nunes": (-20, 0, .1, 1.42), "tiao": (-22, 0, .1, 1.42)}


def desenha(pasta, nomes):
    sys.path.insert(0, os.path.join(RAIZ, "tools/modelagem"))
    sys.argv = sys.argv[:sys.argv.index("--")] + ["--", "nada"]
    import previa as V, bpy
    import kit_enviar
    for q in nomes:
        esc = float(re.search(r"\n\t" + q + r" = \{.*?esc = ([\d.]+)", DADOS, re.S).group(1))
        pts = {n: p for n, p, *_ in kit_enviar.K.constroi("gente_" + q).pts}
        pesc = pts.get("Pescoco") or list(pts.values())[0]
        giro, dx, dz, meia = QUADRO.get(q, (-22, 0, .06, 1.38))
        for fala in (0, 1):
            V.inicia(CASA * 2, CASA * 2, 24, "dia", .25)
            V.S.render.film_transparent = True
            V.S.render.image_settings.file_format, V.S.render.image_settings.color_mode = "PNG", "RGBA"
            boca = "BocaFala" if fala else "BocaSorriso" if q in SORRI else "BocaCalma"
            V.poe("gente_" + q, 0, 0, 0, giro + (5 if fala else 0), TROCA - {"Olho", boca})
            c = (dx * esc, 0, pesc[2] + (.42 + dz) * esc)
            V.camera((c[0], 30, c[2] + 1.2), c, 60, 2 * meia * esc)
            V.luz("AREA", (-7, 13, c[2] + 6), 1500, (1, .95, .88), c, 5)
            V.luz("AREA", (10, 9, c[2] + 1), 420, (.75, .86, 1), c, 6)
            V.luz("AREA", (6, -9, c[2] + 7), 1700, (1, .78, .5), c, 4)
            V.S.render.filepath = os.path.join(pasta, f"{q}_{fala}.png")
            bpy.ops.render.render(write_still=True)


def monta(pasta):
    import numpy as np
    from PIL import Image, ImageFilter
    from scipy import ndimage
    onde = {}
    for fala, nome in ((0, "retratos"), (1, "retratos2")):
        folha = Image.new("RGBA", (CASA * COL, CASA * COL), (0, 0, 0, 0))
        for i, q in enumerate(ORDEM):
            im = Image.open(os.path.join(pasta, f"{q}_{fala}.png")).convert("RGBA").resize((CASA, CASA), Image.LANCZOS)
            grupo, _ = ndimage.label(np.asarray(im.getchannel("A")) > 90)          # só a figura: uma ponta solta na beirada do quadro sai
            maior = grupo == np.bincount(grupo[grupo > 0]).argmax()
            perto = ndimage.binary_dilation(maior, iterations=3)
            im.putalpha(Image.fromarray(np.where(perto, np.asarray(im.getchannel("A")), 0).astype("uint8")))
            a = Image.fromarray((maior * 255).astype("uint8"))
            borda = a.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.1))
            casa = Image.new("RGBA", im.size, (22, 34, 40, 0))
            casa.putalpha(borda)
            casa.alpha_composite(im)
            folha.paste(casa, (i % COL * CASA, i // COL * CASA))
            onde[q] = [i % COL, i // COL]
        folha.save(os.path.join(RAIZ, "assets/interface", nome + ".png"))
    json.dump({"casa": CASA, "onde": onde}, open(os.path.join(RAIZ, "assets/interface/retratos.json"), "w"))
    print(len(onde), "retratos")


if __name__ == "__main__":
    if "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        desenha(a[0], a[1].split(",") if len(a) > 1 else ORDEM)
    else:
        monta(sys.argv[1])
