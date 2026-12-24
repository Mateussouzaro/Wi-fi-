#!/usr/bin/env python3
"""Packs src/*.lua into place.rbxlx (Roblox XML place):
  ReplicatedStorage.Config (shared data)
  ServerScriptService.MagicEra (Script) with its modules: world, data, combat, enemies, game
  StarterPlayerScripts.MagicEraCliente (LocalScript) with its modules: effects, movement, UI, ceremony"""
import pathlib
root = pathlib.Path(__file__).parent
SERVER_MODS = ("Mundo", "MapaDados", "TerrenoDados", "ValeDados", "Dados", "Combate", "Inimigos", "Loja", "Jogo")
CLIENT_MODS = ("Efeitos", "Movimento", "Interface", "Cerimonia", "Guia", "Historia", "Finalizacoes", "Musica")
def src(name): return (root / "src" / name).read_text()
files = {n: src(n + ".lua") for n in ("Server", "Client", "Config", "AssetIds", "RobuxIds", "AudioIds") + SERVER_MODS + CLIENT_MODS}
for n, s in files.items():
    assert "]]>" not in s, n
ref = iter(f"RBX{i:032X}" for i in range(1, 1000))
def item(cls, name, body="", children=""):
    return f'<Item class="{cls}" referent="{next(ref)}"><Properties><string name="Name">{name}</string>{body}</Properties>{children}</Item>'
def script(cls, name, s, children=""):
    dis = "" if cls == "ModuleScript" else '<bool name="Disabled">false</bool>'
    return item(cls, name, f'{dis}<ProtectedString name="Source"><![CDATA[{s}]]></ProtectedString>', children)
smods = "".join(script("ModuleScript", n, files[n]) for n in SERVER_MODS)
cmods = "".join(script("ModuleScript", n, files[n]) for n in CLIENT_MODS)
ws = '<float name="Gravity">196.2</float><bool name="StreamingEnabled">true</bool><int name="StreamingMinRadius">128</int><int name="StreamingTargetRadius">640</int>'
xml = '<roblox version="4">'
xml += item("Workspace", "Workspace", ws)
# ShadowMap: real shadows, lighter than Future on phones (Technology cannot be set by a script)
xml += item("Lighting", "Lighting", '<token name="Technology">3</token><bool name="GlobalShadows">true</bool>')
xml += item("ReplicatedStorage", "ReplicatedStorage", children=script("ModuleScript", "Config", files["Config"]) + script("ModuleScript", "AssetIds", files["AssetIds"]) + script("ModuleScript", "RobuxIds", files["RobuxIds"]) + script("ModuleScript", "AudioIds", files["AudioIds"]))
xml += item("ServerStorage", "ServerStorage")
xml += item("ServerScriptService", "ServerScriptService", children=script("Script", "MagicEra", files["Server"], smods))
xml += item("StarterPlayer", "StarterPlayer", children=item("StarterPlayerScripts", "StarterPlayerScripts", children=script("LocalScript", "MagicEraCliente", files["Client"], cmods)))
xml += item("StarterGui", "StarterGui")
xml += item("SoundService", "SoundService")
xml += "</roblox>"
(root / "place.rbxlx").write_text(xml, encoding="utf-8")
print("place.rbxlx", len(xml), "bytes")
