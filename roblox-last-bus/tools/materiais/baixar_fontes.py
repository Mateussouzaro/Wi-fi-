#!/usr/bin/env python3
"""Baixa as fontes CC0 (ambientCG e Poly Haven) usadas por gerar.py. Ficam em assets/materiais/fontes (fora do git).

python3 -I tools/materiais/baixar_fontes.py [nomes...]      Story: LASTBUS-MATERIAIS
"""
import concurrent.futures as cf
import io
import json
import os
import sys
import time
import urllib.request
import zipfile

DEST = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/materiais/fontes"))
H = {"User-Agent": "texture-fetch/1.0"}
ACG = "Asphalt031 Asphalt026C LeafSet024 LeafSet029 LeafSet022 LeafSet019 LeafSet017 Foliage001 Foliage006 Bark012 Grass004 Rust001 PaintedMetal012 PavingStones136 PavingStones142 CorrugatedSteel007B Fabric030".split()
PH = "worn_asphalt asphalt_02 clay_roof_tiles_02 clay_roof_tiles_03 painted_metal_shutter worn_corrugated_iron corrugated_iron_02 red_dirt_mud_01 withered_grass square_cobblestone concrete_pavement_02 rusty_metal_05 bark_brown_02 rock_face_04 forest_leaves_03 brown_mud_leaves_01".split()


def get(u, t=90):
    return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=t).read()


def acg(n):
    d = os.path.join(DEST, n)
    if os.path.isdir(d) and len(os.listdir(d)) > 1:
        return n, "ja"
    err = ""
    for fmt in ("1K-PNG", "1K-JPG"):
        try:
            z = zipfile.ZipFile(io.BytesIO(get(f"https://ambientcg.com/get?file={n}_{fmt}.zip")))
            os.makedirs(d, exist_ok=True)
            for m in z.namelist():
                b = os.path.basename(m)
                if b.lower().endswith((".png", ".jpg")) and "NormalDX" not in b and not b.startswith("."):
                    open(os.path.join(d, b.replace(n + "_", "").replace(fmt + "_", "")), "wb").write(z.read(m))
            return n, "ok"
        except Exception as e:
            err = repr(e)[:90]
    return n, err


def ph(n):
    d = os.path.join(DEST, n)
    if os.path.isdir(d) and len(os.listdir(d)) > 2:
        return n, "ja"
    try:
        j = json.loads(get(f"https://api.polyhaven.com/files/{n}"))
        os.makedirs(d, exist_ok=True)
        for k, out in (("Diffuse", "Color"), ("nor_gl", "NormalGL"), ("Rough", "Roughness"), ("Displacement", "Displacement"), ("AO", "AmbientOcclusion"), ("Metal", "Metalness")):
            if k in j and "1k" in j[k]:
                fm = j[k]["1k"]
                f = "png" if "png" in fm else "jpg"
                open(f"{d}/{out}.{f}", "wb").write(get(fm[f]["url"]))
        return n, "ok"
    except Exception as e:
        return n, repr(e)[:90]


if __name__ == "__main__":
    t, so = time.time(), set(sys.argv[1:])
    with cf.ThreadPoolExecutor(8) as ex:
        r = list(ex.map(lambda j: j[0](j[1]), [(acg, a) for a in ACG if not so or a in so] + [(ph, p) for p in PH if not so or p in so]))
    print(round(time.time() - t), "s", sum(x[1] in ("ok", "ja") for x in r), "de", len(r), [x for x in r if x[1] not in ("ok", "ja")])
