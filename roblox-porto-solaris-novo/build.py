#!/usr/bin/env python3
"""Packs the Rojo-style tree in src/ into place.rbxlx (Roblox XML place) and, with the imported map in
assets/clearview.rbxl (tools/limpar_mapa.py), into place.rbxl: the same game plus the Clearview City, as a binary
place (as XML the map alone would be far over Roblox's upload limit). place.rbxl is the one that gets published.

src/<Service>/...  one folder per service (ServerScriptService, ServerStorage, ReplicatedStorage, StarterPlayer)
  X.server.luau -> Script X      X.client.luau -> LocalScript X      X.luau -> ModuleScript X
  any other folder -> Folder (StarterPlayer/StarterPlayerScripts -> the StarterPlayerScripts container)
"""
import pathlib, sys
from xml.sax.saxutils import escape

root = pathlib.Path(__file__).parent
src = root / "src"
ref = iter(f"RBX{i:032X}" for i in range(1, 100000))
SERVICES = ("Workspace", "Lighting", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "StarterGui", "SoundService")
CONTAINERS = {"StarterPlayerScripts": "StarterPlayerScripts", "StarterCharacterScripts": "StarterCharacterScripts"}


def item(cls, name, body="", children=""):
    return f'<Item class="{cls}" referent="{next(ref)}"><Properties><string name="Name">{escape(name)}</string>{body}</Properties>{children}</Item>'


def script(path):
    n = path.name
    if n.endswith(".server.luau"):
        cls, name = "Script", n[: -len(".server.luau")]
    elif n.endswith(".client.luau"):
        cls, name = "LocalScript", n[: -len(".client.luau")]
    else:
        cls, name = "ModuleScript", n[: -len(".luau")]
    code = path.read_text(encoding="utf-8")
    assert "]]>" not in code, path
    dis = "" if cls == "ModuleScript" else '<bool name="Disabled">false</bool>'
    return item(cls, name, f'{dis}<ProtectedString name="Source"><![CDATA[{code}]]></ProtectedString>')


CAR_MODELS = root / "assets" / "carros.xml"  # tools/extrair_carros.py: the owner's cars, looks only


def folder(path, cls="Folder"):
    kids = ""
    if cls == "ReplicatedStorage" and CAR_MODELS.exists():
        kids += item("Folder", "CarModels", children=CAR_MODELS.read_text(encoding="utf-8"))
    for p in sorted(path.iterdir()):
        if p.is_dir():
            kids += folder(p, CONTAINERS.get(p.name, "Folder"))
        elif p.suffix == ".luau":
            kids += script(p)
    return item(cls, path.name, children=kids)


xml = '<roblox version="4">'
for s in SERVICES:
    d = src / s
    if d.is_dir():
        xml += folder(d, s)
    else:
        xml += item(s, s, '<float name="Gravity">196.2</float>' if s == "Workspace" else "")
xml += "</roblox>"
(root / "place.rbxlx").write_text(xml, encoding="utf-8")
print("place.rbxlx", len(xml), "bytes")

# ===== with the imported map: place.rbxl =====
MAP = root / "assets" / "clearview.rbxl"
# Workspace: the game's own settings plus streaming, so a phone only loads the part of the city around the player
# (the map has about 135 thousand parts). MinimumRadiusPause stops a player (and the car they drive) while the
# ground around them has not arrived yet, instead of letting them fall through it. Radius 256 to 768 (was 300 to
# 1024): less of the city in memory on phones and consoles. StreamOutBehavior Opportunistic lets the client drop
# far parts before memory runs low; ModelStreamingBehavior Improved sends models only when they are needed.
#   Enum.StreamingIntegrityMode.MinimumRadiusPause = 2, Enum.StreamOutBehavior.Opportunistic = 2,
#   Enum.ModelStreamingBehavior.Improved = 2
STREAMING = {"StreamingEnabled": ("bool", True), "StreamingMinRadius": ("int", 256), "StreamingTargetRadius": ("int", 768),
             "StreamingIntegrityMode": ("token", 2), "StreamOutBehavior": ("token", 2), "ModelStreamingBehavior": ("token", 2)}
# what version 34 (the last one published before these cuts) had, only for the before/after lines in the output
STREAMING_V34 = {"StreamingEnabled": True, "StreamingMinRadius": 300, "StreamingTargetRadius": 1024,
                 "StreamingIntegrityMode": "MinimumRadiusPause (2)", "StreamOutBehavior": "não definido (Default)",
                 "ModelStreamingBehavior": "não definido (Default)"}
TOKENS = {"StreamingIntegrityMode": "MinimumRadiusPause", "StreamOutBehavior": "Opportunistic", "ModelStreamingBehavior": "Improved"}


def with_map(xml_text: str, verbose: bool):
    sys.path.insert(0, str(root / "tools"))
    import rbxl

    ours = rbxl.read_xml(xml_text)
    theirs, _ = rbxl.read(str(MAP))
    by_cls = {r.cls: r for r in ours}
    for svc in theirs:
        mine = by_cls.get(svc.cls)
        if mine is None:  # MaterialService: the map's road materials, as they are
            ours.append(svc)
            continue
        if svc.cls == "Lighting":  # the map's look: its Lighting settings, sky and effects
            props = dict(svc.props)
            props.update(mine.props)
            mine.props = props
        for c in list(svc.children):
            c.remove()
            mine.add(c)
    by_cls["Workspace"].props.update(STREAMING)
    # the cuts for phones and consoles (tools/otimizar_mapa.py): light shadows, mesh LOD, small-part shadows, sign
    # distance; only properties change
    import otimizar_mapa

    print("otimização (antes -> depois):")
    for k, v in STREAMING.items():
        print(f"  Workspace.{k}: {STREAMING_V34[k]} -> " + (f"{TOKENS[k]} ({v[1]})" if k in TOKENS else str(v[1])))
    for nome, a, d in otimizar_mapa.otimizar(ours):
        print(f"  {nome}: {a} -> {d}")
    fills = []
    rbxl.fill_missing(ours, lambda cls, p, n, v: fills.append((cls, p, n, v)))
    for cls, p, n, v in fills:
        if verbose:
            print(f"  {cls}.{p}: {n} completado(s) com {v[1]!r}"[:160])
    data = rbxl.write(ours, str(root / "place.rbxl"))
    print("place.rbxl", len(data), "bytes,", sum(1 for _ in rbxl.walk_all(ours)), "instâncias,", len(fills), "propriedades completadas")


if MAP.exists():
    with_map(xml, "-v" in sys.argv)
