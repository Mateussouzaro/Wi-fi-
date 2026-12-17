#!/usr/bin/env python3
"""Packs src/Craques.lua, src/Server.lua and src/Client.lua into place.rbxlx (Roblox XML place)."""
import pathlib
root = pathlib.Path(__file__).parent
idols = (root / "src/Craques.lua").read_text()
server = (root / "src/Server.lua").read_text()
client = (root / "src/Client.lua").read_text()
audio = (root / "src/AudioIds.lua").read_text()
modelos3d = (root / "src/Modelos3D.lua").read_text()
icones = (root / "src/IconesUI.lua").read_text()
assert "]]>" not in idols + server + client + audio + modelos3d + icones
ref = iter(f"RBX{i:032X}" for i in range(1, 100))
def item(cls, name, body="", children=""):
    return f'<Item class="{cls}" referent="{next(ref)}"><Properties><string name="Name">{name}</string>{body}</Properties>{children}</Item>'
def script(cls, name, src):
    dis = "" if cls == "ModuleScript" else '<bool name="Disabled">false</bool>'
    return item(cls, name, f'{dis}<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>')
xml = '<roblox version="4">'
xml += item("Workspace", "Workspace", '<float name="Gravity">196.2</float>')
xml += item("Lighting", "Lighting")
xml += item("ReplicatedStorage", "ReplicatedStorage", children=script("ModuleScript", "Craques", idols) + script("ModuleScript", "AudioIds", audio) + script("ModuleScript", "Modelos3D", modelos3d) + script("ModuleScript", "IconesUI", icones))
xml += item("ServerScriptService", "ServerScriptService", children=script("Script", "RoubeAIdol", server))
xml += item("StarterPlayer", "StarterPlayer", children=item("StarterPlayerScripts", "StarterPlayerScripts", children=script("LocalScript", "RoubeAIdolCliente", client)))
xml += item("StarterGui", "StarterGui")
xml += item("SoundService", "SoundService")
xml += "</roblox>"
(root / "place.rbxlx").write_text(xml, encoding="utf-8")
print("place.rbxlx", len(xml), "bytes")
