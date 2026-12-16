#!/usr/bin/env python3
"""NOITE SEM NATAL (copied from roblox-wild-waters/build.py, trimmed): packs the Rojo-style tree in src/ into place.rbxlx
(Roblox XML, tracked) and place.rbxl (binary, gitignored; the file that would be published).

Before packing it generates, never edit them by hand:
  src/ReplicatedStorage/Shared/Ids.luau       from config/ids.json (universe, place, products, passes, sounds, images)
                                              + assets/modelos/ids.json ("modelos": the uploaded meshes)
  src/ReplicatedStorage/Shared/SombraRig.luau from assets/exportado/sombra_rig.json (rest pose of O Sombra's bones,
                                              Roblox axes, for the procedural animation code)

src/<Service>/...  one folder per service (ServerScriptService, ServerStorage, ReplicatedStorage, StarterPlayer)
  X.server.luau -> Script X      X.client.luau -> LocalScript X      X.luau -> ModuleScript X
  any other folder -> Folder (StarterPlayer/StarterPlayerScripts -> the StarterPlayerScripts container)

usage: python3 build.py            Story: NOITE-SOMBRA
"""
import json, pathlib, sys
from xml.sax.saxutils import escape

root = pathlib.Path(__file__).parent
src = root / "src"
IDS_JSON = root / "config" / "ids.json"
IDS_LUAU = src / "ReplicatedStorage" / "Shared" / "Ids.luau"
MODELOS_JSON = root / "assets" / "modelos" / "ids.json"  # ids das malhas enviadas (chave "modelos")
RIG_JSON = root / "assets" / "exportado" / "sombra_rig.json"
RIG_LUAU = src / "ReplicatedStorage" / "Shared" / "SombraRig.luau"
SERVICES = ("Workspace", "Lighting", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "StarterGui", "SoundService")
CONTAINERS = {"StarterPlayerScripts": "StarterPlayerScripts", "StarterCharacterScripts": "StarterCharacterScripts"}
GROUPS = ("produtos", "passes", "insignias", "sons", "imagens", "malhas")


def load_modelos(path=MODELOS_JSON):
    """{nome: assetId} of the uploaded meshes (only entries whose moderation is Approved count)."""
    if not path.exists():
        return {}
    cen = json.loads(path.read_text(encoding="utf-8")).get("modelos", {})
    return {k: int(v.get("assetId") or 0) for k, v in cen.items() if isinstance(v, dict) and v.get("estado", "Approved") == "Approved"}


def load_ids(path=IDS_JSON):
    ids = json.loads(path.read_text(encoding="utf-8"))
    for g in GROUPS:
        ids.setdefault(g, {})
    ids["modelos"] = load_modelos()
    return ids


def publish_blockers(ids):
    return [k for k in ("universo", "lugar") if int(ids.get(k, 0)) == 0]


def luau_value(v, indent="\t"):
    if isinstance(v, dict):
        if not v:
            return "{}"
        body = "".join(f"{indent}\t{k} = {luau_value(x, indent + chr(9))},\n" for k, x in sorted(v.items()))
        return "{\n" + body + indent + "}"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return repr(round(v, 5))
    if isinstance(v, list):
        return "{ " + ", ".join(luau_value(x, indent) for x in v) + " }"
    return json.dumps(str(v), ensure_ascii=False)


def gen_ids(ids):
    lines = ["-- GERADO pelo build.py a partir de config/ids.json + assets/modelos/ids.json. NÃO EDITAR.",
             "-- Id 0 = ainda não existe no Roblox.", "return {"]
    for k in ("universo", "lugar"):
        lines.append(f"\t{k} = {int(ids.get(k, 0))},")
    for g in GROUPS + ("modelos",):
        lines.append(f"\t{g} = {luau_value(ids.get(g, {}))},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def gen_rig(path=RIG_JSON):
    """Shared/SombraRig.luau: bones (name, parent, rest CFrame relative to the parent, Roblox axes, studs)."""
    if not path.exists():
        return None
    d = json.loads(path.read_text(encoding="utf-8"))
    out = ["-- GERADO pelo build.py a partir de assets/exportado/sombra_rig.json (Story: NOITE-SOMBRA). NÃO EDITAR.",
           "-- ossos[i] = { nome, pai, cf = CFrame de repouso relativo ao pai (eixos Roblox, studs) }. Frente = -Z.",
           "local C = CFrame.new", "return {", f"\taltura = {d['altura_studs']},", "\tossos = {"]
    for b in d["ossos"]:
        cf = ", ".join(repr(round(x, 5)) for x in b["cframe_local_roblox"])
        out.append(f"\t\t{{ nome = {json.dumps(b['nome'])}, pai = {json.dumps(b['pai']) if b['pai'] else 'nil'}, cf = C({cf}) }},")
    out += ["\t},", "}"]
    return "\n".join(out) + "\n"


SERVICE_PROPS = {
    "Workspace": '<float name="Gravity">196.2</float><bool name="StreamingEnabled">true</bool>'
                 '<int name="StreamingMinRadius">128</int><int name="StreamingTargetRadius">384</int>',
    # Noite de inverno provisória (art-director decide): Future, lua, ambiente frio e escuro.
    "Lighting": '<token name="Technology">4</token><float name="Brightness">1.2</float><float name="ClockTime">0.5</float>'
                '<bool name="GlobalShadows">true</bool>'
                '<Color3 name="Ambient"><R>0.06</R><G>0.07</G><B>0.10</B></Color3>'
                '<Color3 name="OutdoorAmbient"><R>0.16</R><G>0.18</G><B>0.24</B></Color3>',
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
        xml += folder(d, s) if d.is_dir() else item(s, s, SERVICE_PROPS.get(s, ""))
    return xml + "</roblox>"


def main():
    ids = load_ids()
    IDS_LUAU.parent.mkdir(parents=True, exist_ok=True)
    IDS_LUAU.write_text(gen_ids(ids), encoding="utf-8")
    rig = gen_rig()
    if rig:
        RIG_LUAU.write_text(rig, encoding="utf-8")
    print("Ids.luau gerado" + (" + SombraRig.luau" if rig else ""))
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
