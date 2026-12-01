#!/usr/bin/env python3
"""Packs src/Server.lua into place.rbxlx (Roblox XML place) for Fazenda Amiga (universe 10776836403,
place 97293088316275). For now: the cleared map (a field, a spawn and a sign) while the new game is made."""
import pathlib
root = pathlib.Path(__file__).parent
server = (root / "src" / "Server.lua").read_text()
assert "]]>" not in server
ref = iter(f"RBX{i:032X}" for i in range(1, 1000))
def item(cls, name, body="", children=""):
    return f'<Item class="{cls}" referent="{next(ref)}"><Properties><string name="Name">{name}</string>{body}</Properties>{children}</Item>'
xml = '<roblox version="4">'
xml += item("Workspace", "Workspace", '<float name="Gravity">196.2</float>')
xml += item("Lighting", "Lighting", '<token name="Technology">3</token><bool name="GlobalShadows">true</bool>')
xml += item("ServerScriptService", "ServerScriptService", children=item("Script", "FazendaAmiga", f'<bool name="Disabled">false</bool><ProtectedString name="Source"><![CDATA[{server}]]></ProtectedString>'))
xml += item("StarterGui", "StarterGui")
xml += "</roblox>"
(root / "place.rbxlx").write_text(xml, encoding="utf-8")
print("place.rbxlx", len(xml), "bytes")
