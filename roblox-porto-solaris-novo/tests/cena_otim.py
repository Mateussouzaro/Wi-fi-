#!/usr/bin/env python3
"""Scene for the before/after images of the map cuts (tools/otimizar_mapa.py), in the format of tests/cena_mapa.py
plus each map part's own CastShadow ("sombra"), so tests/render_otim.js draws the shadows the place really asks for.
The centre is the Encontro's (from the tests/dump_encontro.lua output, whose Encontro and cars are added too) or,
with "-" as the dump, the x y z given (e.g. downtown, 750 421.8 2250, with no Encontro).

usage: python3 -I tests/cena_otim.py <place.rbxl> <dump_encontro output | -> <scene.json> <radius> [x y z]
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import rbxl  # noqa: E402

lugar, dump, destino, raio = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4])
encontro, centro = [], [float(x) for x in sys.argv[5:8]] or None
if dump != "-":
    for linha in pathlib.Path(dump).read_text(encoding="utf-8", errors="replace").splitlines():
        if not linha.startswith("{"):
            continue
        o = json.loads(re.sub(r'"n":".*?","cf"', '"cf"', linha))
        if o["g"] == "centro":
            centro = centro or o["p"]
        elif o["g"] != "barreira":
            o["forma"] = o["forma"].replace("Enum.", "").replace("PartType.", "")
            encontro.append(o)
assert centro, "sem centro: passe o dump do Encontro ou x y z"

FORMAS = {0: "Ball", 1: "Block", 2: "Cylinder"}
roots, _ = rbxl.read(lugar)
ws = next(r for r in roots if r.cls == "Workspace")
cv = next(c for c in ws.children if c.cls == "Folder" and c.name == "Clearview")
mapa = []
for d in cv.walk():  # the same parts as cena_mapa.py
    p = d.props
    if "CFrame" not in p or "size" not in p or "Transparency" not in p:
        continue
    cf, s = p["CFrame"][1], p["size"][1]
    if abs(cf[0] - centro[0]) > raio or abs(cf[2] - centro[2]) > raio or p["Transparency"][1] >= 0.98 or max(s) > 4000:
        continue
    forma = FORMAS.get(p.get("shape", ("token", 1))[1], "Block") if d.cls in ("Part", "Seat", "SpawnLocation") else d.cls
    mapa.append({"cf": [round(x, 4) for x in cf], "s": [round(x, 3) for x in s],
                 "c": list(p.get("Color3uint8", ("Color3uint8", (163, 162, 165)))[1]), "t": round(p["Transparency"][1], 3),
                 "neon": p.get("Material", ("token", 256))[1] == 288, "forma": forma,
                 "sombra": bool(p.get("CastShadow", ("bool", True))[1])})
pathlib.Path(destino).write_text(json.dumps({"centro": centro, "mapa": mapa, "encontro": encontro}), encoding="utf-8")
print(f"{destino}: {len(mapa)} peças do mapa ({sum(not m['sombra'] for m in mapa)} sem sombra), {len(encontro)} do Encontro")
