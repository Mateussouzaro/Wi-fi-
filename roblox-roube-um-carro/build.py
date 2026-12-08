#!/usr/bin/env python3
"""Roube um Carro: packs the Rojo-style tree in src/ into place.rbxlx (Roblox XML, tracked) and place.rbxl (binary,
gitignored; the file that gets published). Adapted from roblox-porto-solaris-novo/build.py (no imported map here).

Before packing, generates src/ReplicatedStorage/Shared/Ids.luau from config/ids.json, the ONLY file with Roblox ids
(universe, place, products, passes, badges, sounds, images, meshes). Never edit Ids.luau by hand.

src/<Service>/...  one folder per service (ServerScriptService, ServerStorage, ReplicatedStorage, StarterPlayer)
  X.server.luau -> Script X      X.client.luau -> LocalScript X      X.luau -> ModuleScript X
  any other folder -> Folder (StarterPlayer/StarterPlayerScripts -> the StarterPlayerScripts container)

usage: python3 build.py
"""
import json, pathlib, sys
from xml.sax.saxutils import escape

root = pathlib.Path(__file__).parent
src = root / "src"
IDS_JSON = root / "config" / "ids.json"
IDS_LUAU = src / "ReplicatedStorage" / "Shared" / "Ids.luau"
SERVICES = ("Workspace", "Lighting", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "StarterGui", "SoundService")
CONTAINERS = {"StarterPlayerScripts": "StarterPlayerScripts", "StarterCharacterScripts": "StarterCharacterScripts"}
GROUPS = ("produtos", "passes", "insignias", "sons", "imagens", "malhas")


def load_ids(path=IDS_JSON):
    """config/ids.json as a dict; every group present (empty when missing)."""
    ids = json.loads(path.read_text(encoding="utf-8"))
    for g in GROUPS:
        ids.setdefault(g, {})
    return ids


def publish_blockers(ids):
    """Reasons publishing must be refused: only a universe or place id equal to 0 (tools/publicar.py uses this)."""
    return [k for k in ("universo", "lugar") if int(ids.get(k, 0)) == 0]


def luau_value(v, indent="\t"):
    if isinstance(v, dict):
        if not v:
            return "{}"
        body = "".join(f"{indent}\t{k} = {luau_value(x, indent + chr(9))},\n" for k, x in sorted(v.items()))
        return "{\n" + body + indent + "}"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(int(v))
    return json.dumps(str(v), ensure_ascii=False)


def gen_ids(ids):
    """Text of Shared/Ids.luau."""
    lines = ["-- GERADO pelo build.py a partir de config/ids.json. NÃO EDITAR: mude o JSON e rode python3 build.py.",
             "-- Id 0 = ainda não existe no Roblox (o jogo usa a reserva: carro de código, som/imagem ausente).", "return {"]
    for k in ("universo", "lugar"):
        lines.append(f"\t{k} = {int(ids.get(k, 0))},")
    for g in GROUPS:
        lines.append(f"\t{g} = {luau_value(ids[g])},")
    lines.append("}")
    return "\n".join(lines) + "\n"


# Lighting.Technology = Future (Enum.Technology.Future = 4): só o arquivo do lugar pode escolher (script não pode).
# Streaming (design/art-direction.md "Mapa"): StreamingEnabled, Opportunistic (StreamOutBehavior = 2), raio alvo 400.
# ModelStreamingBehavior = Improved (2). As garagens são Models Atomic (GarageBuilder) e a esteira é Persistent
# (Main.server), então compra e roubo nunca veem um carro ou garagem pela metade.
# Valores de enum conferidos de memória (sem docs/engine-reference para Roblox): verificar no Studio.
SERVICE_PROPS = {
    "Workspace": '<float name="Gravity">196.2</float><bool name="StreamingEnabled">true</bool>'
                 '<int name="StreamingMinRadius">128</int><int name="StreamingTargetRadius">400</int>'
                 '<token name="StreamOutBehavior">2</token><token name="ModelStreamingBehavior">2</token>',
    # G3: Brightness 2 + ExposureCompensation -0.3 (a praça estourava quase branca no celular; MapBuilder.luz igual).
    "Lighting": '<token name="Technology">4</token><float name="Brightness">2</float>'
                '<float name="ExposureCompensation">-0.3</float>',
}

ref = iter(f"RBX{i:032X}" for i in range(1, 1000000))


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


def folder(path, cls="Folder"):
    kids = ""
    body = SERVICE_PROPS.get(cls, "") if cls == path.name else ""
    for p in sorted(path.iterdir()):
        if p.is_dir():
            kids += folder(p, CONTAINERS.get(p.name, "Folder"))
        elif p.suffix == ".luau":
            kids += script(p)
    return item(cls, path.name, body, children=kids)


def build_xml():
    xml = '<roblox version="4">'
    for s in SERVICES:
        d = src / s
        if d.is_dir():
            xml += folder(d, s)
        else:
            xml += item(s, s, SERVICE_PROPS.get(s, ""))
    return xml + "</roblox>"


def main():
    ids = load_ids()
    IDS_LUAU.write_text(gen_ids(ids), encoding="utf-8")
    print("Ids.luau gerado de config/ids.json")
    xml = build_xml()
    (root / "place.rbxlx").write_text(xml, encoding="utf-8")
    print("place.rbxlx", len(xml), "bytes")
    sys.path.insert(0, str(root / "tools"))
    import rbxl

    roots = rbxl.read_xml(xml)
    rbxl.fill_missing(roots)
    data = rbxl.write(roots, str(root / "place.rbxl"))
    print("place.rbxl", len(data), "bytes,", sum(1 for _ in rbxl.walk_all(roots)), "instâncias")
    bloq = publish_blockers(ids)
    print("publicar:", "BLOQUEADO (id 0: " + ", ".join(bloq) + ")" if bloq else "liberado (universo e lugar definidos)")


if __name__ == "__main__":
    main()
