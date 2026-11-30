#!/usr/bin/env python3
"""Packs src/*.lua into place.rbxlx (Roblox XML place): the server Script with its modules
(Mundo, MapaDados, TerrenoDados) and the client LocalScript."""
import pathlib
root = pathlib.Path(__file__).parent
def src(name): return (root / "src" / name).read_text()
files = {n: src(n + ".lua") for n in ("Server", "Client", "Mundo", "MapaDados", "TerrenoDados")}
for n, s in files.items():
    assert "]]>" not in s, n
ref = iter(f"RBX{i:032X}" for i in range(1, 1000))
def item(cls, name, body="", children=""):
    return f'<Item class="{cls}" referent="{next(ref)}"><Properties><string name="Name">{name}</string>{body}</Properties>{children}</Item>'
def script(cls, name, s, children=""):
    dis = "" if cls == "ModuleScript" else '<bool name="Disabled">false</bool>'
    return item(cls, name, f'{dis}<ProtectedString name="Source"><![CDATA[{s}]]></ProtectedString>', children)
modules = "".join(script("ModuleScript", n, files[n]) for n in ("Mundo", "MapaDados", "TerrenoDados"))
ws = '<float name="Gravity">196.2</float><bool name="StreamingEnabled">true</bool><int name="StreamingMinRadius">128</int><int name="StreamingTargetRadius">640</int>'
xml = '<roblox version="4">'
xml += item("Workspace", "Workspace", ws)
xml += item("Lighting", "Lighting")
xml += item("ReplicatedStorage", "ReplicatedStorage")
xml += item("ServerStorage", "ServerStorage")
xml += item("ServerScriptService", "ServerScriptService", children=script("Script", "MagicEra", files["Server"], modules))
xml += item("StarterPlayer", "StarterPlayer", children=item("StarterPlayerScripts", "StarterPlayerScripts", children=script("LocalScript", "MagicEraCliente", files["Client"])))
xml += item("StarterGui", "StarterGui")
xml += item("SoundService", "SoundService")
xml += "</roblox>"
(root / "place.rbxlx").write_text(xml, encoding="utf-8")
print("place.rbxlx", len(xml), "bytes")
