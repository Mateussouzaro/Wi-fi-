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

  src/ReplicatedStorage/Shared/VilaDados.luau from assets/exportado/<k>_info.json (village kit metadata)

usage: python3 build.py            Story: NOITE-SOMBRA, NOITE-FATIA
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
INFO_DIR = root / "assets" / "exportado"
VILA_LUAU = src / "ReplicatedStorage" / "Shared" / "VilaDados.luau"
VILA_KIT = ("casa_vila", "chale", "loja", "poste", "cerca", "banco", "arvore", "boneco_neve", "caminhonete", "coreto",
            "placa_vila", "guirlanda", "boneca", "chave", "presente_embrulhado", "presente_rasgado", "presente_amassado")
VILA_FORA = {"story", "origem", "aviso_upload", "dica", "colisao_dica", "limite_tris", "textura_px", "tris_visiveis",
             "tris_colisao", "tris", "textura"}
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


def lua_lit(v, ind="\t"):
    """JSON value -> Luau literal (keys quoted when they are not identifiers)."""
    import re as _re
    if isinstance(v, dict):
        if not v:
            return "{}"
        out = []
        for k, x in v.items():
            if k in VILA_FORA:
                continue
            key = k if _re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", k) else "[" + json.dumps(k, ensure_ascii=False) + "]"
            out.append(f"{ind}\t{key} = {lua_lit(x, ind + chr(9))},")
        return "{\n" + "\n".join(out) + "\n" + ind + "}"
    if isinstance(v, list):
        if all(isinstance(x, (int, float)) and not isinstance(x, bool) for x in v):
            return "{ " + ", ".join(repr(round(float(x), 4)) for x in v) + " }"
        return "{\n" + "\n".join(f"{ind}\t{lua_lit(x, ind + chr(9))}," for x in v) + "\n" + ind + "}"
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(round(float(v), 4))
    return json.dumps(str(v), ensure_ascii=False)


def gen_vila():
    """Shared/VilaDados.luau: metadata of the village kit (<k>_info.json, ORIGINAL frame before the upload's 180° turn):
    parts (centre/size/material/neon), doors (hinge), hiding spots, rooms, lights, collision boxes. Story: NOITE-FATIA."""
    out = ["-- GERADO pelo build.py a partir de assets/exportado/<k>_info.json (Story: NOITE-FATIA). NÃO EDITAR.",
           "-- Coordenadas no referencial ORIGINAL do Blender convertido (frente = -Z). O upload gira 180° em Y: Modules/Modelos",
           "-- desfaz o giro, então mundo = cfAlvo * CFrame(info).", "return {"]
    for k in VILA_KIT:
        f = INFO_DIR / f"{k}_info.json"
        if f.exists():
            out.append(f"\t{k} = {lua_lit(json.loads(f.read_text(encoding='utf-8')))},")
    out.append("}")
    return "\n".join(out) + "\n"


SERVICE_PROPS = {
    "Workspace": '<float name="Gravity">196.2</float><bool name="StreamingEnabled">true</bool>'
                 '<int name="StreamingMinRadius">128</int><int name="StreamingTargetRadius">384</int>',
    # NOITE-FATIA: o arquivo do lugar só define Technology = Future; o resto da noite (lua, névoa, cores) é do
    # Modules/Ambiente em tempo de execução (scripts não podem gravar Technology).
    "Lighting": '<token name="Technology">4</token>',
    # NOITE-MEDO: primeira pessoa travada (CameraMode 1 = LockFirstPerson); o lobby devolve a câmera livre por jogador
    "StarterPlayer": '<token name="CameraMode">1</token><float name="CameraMaxZoomDistance">0.5</float>',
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
    VILA_LUAU.write_text(gen_vila(), encoding="utf-8")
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
