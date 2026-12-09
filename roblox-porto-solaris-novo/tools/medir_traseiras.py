#!/usr/bin/env python3
"""Prints, per car of assets/carros.xml, the clues used to fill PecasCarro.ENCAIXE (where the Oficina's wing and
exhaust go). The car meshes cannot be downloaded, so the shape of each body is only known from its parts' boxes:

  * the body box (lo/hi from CarGeometry), wheel radius, wheelbase and track;
  * the rear parts that are short along the car (< 35 % of its length) and sit near its middle: trunk lid, tail
    lights, factory spoiler. The top of the highest of them is about the trunk lid's height; a box reaching the
    roof there means a hatch (SUV, estate): the wing goes on the end of the roof;
  * the rear-most low parts (the bumper) and the factory exhausts (names with "exh", "glushak", "muffler").

It prints only; the numbers in ENCAIXE were picked by hand from this output.

usage: python3 -I tools/medir_traseiras.py
"""
import math, pathlib, re, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import xml.etree.ElementTree as ET

import extrair_carros as E  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]


def geometria():
    txt = (ROOT / "src/ReplicatedStorage/Shared/CarGeometry.luau").read_text()
    geo = {}
    for m in re.finditer(r'CarGeometry\["([^"]+)"\] = \{(.*?)\n\}', txt, re.S):
        b = m.group(2)
        vec = lambda k: [float(x) for x in re.search(k + r" = Vector3.new\(([^)]*)\)", b).group(1).split(",")]
        geo[m.group(1)] = {
            "lo": vec("lo"), "hi": vec("hi"),
            "raio": float(re.search(r"radius = ([\d.]+),\n\tseat", b).group(1)),
            "FL": [float(x) for x in re.search(r"FL = \{ pos = Vector3.new\(([^)]*)\)", b).group(1).split(",")],
            "RL": [float(x) for x in re.search(r"RL = \{ pos = Vector3.new\(([^)]*)\)", b).group(1).split(",")],
        }
    return geo


def caixa(it):
    c, s = E.cframe(it), E.size(it)
    R = [c[3:6], c[6:9], c[9:12]]
    h = [sum(abs(R[r][k]) * s[k] / 2 for k in range(3)) for r in range(3)]
    return c[0], c[1] - h[1], c[1] + h[1], c[2] - h[2], c[2] + h[2], h[0]


def main():
    root = ET.fromstring("<r>" + (ROOT / "assets/carros.xml").read_text(encoding="utf-8") + "</r>")
    geo = geometria()
    for car in E.kids(root):
        nm = E.name(car)
        g = geo[nm]
        lo, hi = g["lo"], g["hi"]
        L = hi[2] - lo[2]
        print("== %-18s lo=%s hi=%s raio=%.2f eixos z=%.2f/%.2f bitola=%.2f altura/comprimento=%.2f" % (
            nm, [round(v, 2) for v in lo], [round(v, 2) for v in hi], g["raio"], g["FL"][2], g["RL"][2], abs(g["FL"][0]), (hi[1] - lo[1]) / L))
        tampa, para_choque, escape = [], [], []
        for it in car.iter("Item"):
            if it.get("class") not in E.BASEPARTS or E.transparency(it) >= 0.5:
                continue
            p = E.props(it)
            if "Material" in p and int(p["Material"].text) == 1568:  # glass
                continue
            x, y0, y1, z0, z1, hx = caixa(it)
            n = E.name(it)
            if (z1 - z0) < 0.35 * L and z1 > hi[2] - 2.0 and z0 < hi[2] - 0.6 and abs(x) < 2.5 and hx > 0.3:
                tampa.append((y1, n[:26], y0, z0, z1))
            if y0 < lo[1] + 0.8:
                para_choque.append((z1, n[:26], y0, y1))
            if re.search("exh|glushak|muffler", n, re.I):
                escape.append((n[:26], x, y0, y1, z1))
        for t in sorted(tampa, reverse=True)[:5]:
            print("   tampa?   topo=%.2f %-26s y0=%.2f z=%.2f..%.2f" % t)
        for t in sorted(para_choque, reverse=True)[:2]:
            print("   traseira z=%.2f %-26s y=%.2f..%.2f" % t)
        for t in escape[:4]:
            print("   escape   %-26s x=%.2f y=%.2f..%.2f z1=%.2f" % t)


if __name__ == "__main__":
    main()
