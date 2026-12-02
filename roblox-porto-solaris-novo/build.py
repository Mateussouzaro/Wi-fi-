#!/usr/bin/env python3
"""Packs the Rojo-style tree in src/ into place.rbxlx (Roblox XML place).

src/<Service>/...  one folder per service (ServerScriptService, ServerStorage, ReplicatedStorage, StarterPlayer)
  X.server.luau -> Script X      X.client.luau -> LocalScript X      X.luau -> ModuleScript X
  any other folder -> Folder (StarterPlayer/StarterPlayerScripts -> the StarterPlayerScripts container)
"""
import pathlib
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
