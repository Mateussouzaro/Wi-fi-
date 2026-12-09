#!/usr/bin/env python3
"""Builds the scene for tests/render_mapa.js: the Clearview City parts around the Encontro (read from place.rbxl,
python3 build.py first) plus the Encontro and the displayed cars as the server builds them there
(tests/dump_encontro.lua). Every part is kept as a box/cylinder/ball/wedge of its own size, colour and position:
meshes show as their bounding box, which is enough to see where things stand.

usage: python3 -I tests/cena_mapa.py <dump_encontro output> <scene.json> [radius, default 420]
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import rbxl  # noqa: E402

dump, destino = sys.argv[1], sys.argv[2]
raio = float(sys.argv[3]) if len(sys.argv) > 3 else 420.0

encontro, centro = [], None
for linha in pathlib.Path(dump).read_text(encoding="utf-8", errors="replace").splitlines():
    if not linha.startswith("{"):
        continue
    linha = re.sub(r'"n":".*?","cf"', '"cf"', linha)  # car part names may carry quotes; the render does not need them
    o = json.loads(linha)
    if o["g"] == "centro":
        centro = o["p"]
    elif o["g"] != "barreira":
        o["forma"] = o["forma"].replace("Enum.", "").replace("PartType.", "")
        encontro.append(o)
assert centro, "o dump não tem o centro"

FORMAS = {0: "Ball", 1: "Block", 2: "Cylinder"}
roots, _ = rbxl.read(str(ROOT / "place.rbxl"))
ws = next(r for r in roots if r.cls == "Workspace")
cv = next(c for c in ws.children if c.cls == "Folder" and c.name == "Clearview")
mapa = []
for d in cv.walk():
    p = d.props
    if "CFrame" not in p or "size" not in p or "Transparency" not in p:
        continue
    cf, s = p["CFrame"][1], p["size"][1]
    if abs(cf[0] - centro[0]) > raio or abs(cf[2] - centro[2]) > raio or p["Transparency"][1] >= 0.98:
        continue
    if max(s) > 4000:  # the far-away skyline backdrop and the sea plane: not part of this view
        continue
    forma = d.cls
    if d.cls in ("Part", "Seat", "SpawnLocation"):
        forma = FORMAS.get(p.get("shape", ("token", 1))[1], "Block")
    c = p.get("Color3uint8", ("Color3uint8", (163, 162, 165)))[1]
    mapa.append({"cf": [round(x, 4) for x in cf], "s": [round(x, 3) for x in s], "c": list(c),
                 "t": round(p["Transparency"][1], 3), "neon": p.get("Material", ("token", 256))[1] == 288, "forma": forma})
pathlib.Path(destino).write_text(json.dumps({"centro": centro, "mapa": mapa, "encontro": encontro}), encoding="utf-8")
print(f"{destino}: {len(mapa)} peças do mapa, {len(encontro)} do Encontro e dos carros")
