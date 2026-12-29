#!/usr/bin/env python3
"""LAST BUS: empacota src/ (estilo Rojo) + modelos + materiais em place.rbxlx (abre no Roblox Studio) e place.rbxl (vai para o Roblox).

Gera antes (nunca editar à mão), em src/ReplicatedStorage/Shared:
  Ids.luau        config/ids.json
  KitDados.luau   colisões e pontos de cada peça (assets/modelos/kit.json)
  Materiais.luau  nomes das MaterialVariant (assets/materiais/materiais.json)
  Sons.luau       assets/audio/sons.json
E grava no lugar o que scripts não podem criar: MaterialService (MaterialVariant), ServerStorage/Kit (peças com SurfaceAppearance),
Lighting (Technology...) e as propriedades de streaming.

X.server.luau -> Script, X.client.luau -> LocalScript, X.luau -> ModuleScript, pasta -> Folder
uso: python3 build.py [--kit-lua]            Story: LASTBUS-BASE
"""
import json
import pathlib
import re
import sys
from xml.sax.saxutils import escape

root = pathlib.Path(__file__).resolve().parent
src = root / "src"
SHARED = src / "ReplicatedStorage" / "Shared"
SERVICES = ("Workspace", "Lighting", "MaterialService", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage",
            "StarterPlayer", "StarterGui", "SoundService")
CONTAINERS = {"StarterPlayerScripts": "StarterPlayerScripts", "StarterCharacterScripts": "StarterCharacterScripts"}
MATERIAL = {"Plastic": 256, "SmoothPlastic": 272, "Neon": 288, "Wood": 512, "WoodPlanks": 528, "Marble": 784, "Slate": 800, "Concrete": 816,
            "Granite": 832, "Pavement": 836, "Brick": 848, "Pebble": 864, "Cobblestone": 880, "Rock": 896, "Sandstone": 912, "CorrodedMetal": 1040,
            "DiamondPlate": 1056, "Foil": 1072, "Metal": 1088, "Grass": 1280, "LeafyGrass": 1284, "Sand": 1296, "Fabric": 1312, "Mud": 1344,
            "Ground": 1360, "Asphalt": 1376, "Glass": 1568, "ForceField": 1584, "Cardboard": 2304, "Carpet": 2305, "CeramicTiles": 2306,
            "ClayRoofTiles": 2307, "RoofShingles": 2308, "Leather": 2309, "Plaster": 2310, "Rubber": 2311}
# materiais sem foto: (Material, cor padrão, transparência, sombra)
ESPECIAIS = {"vidro": ("Glass", 0x2A3A3C, .55, False), "luz": ("Neon", 0xFFF2D0, 0, False), "liso": ("SmoothPlastic", 0xC8C8C4, 0, True),
             "tela": ("SmoothPlastic", 0x0B0D0E, 0, False)}
# pedaços do áudio próprio (tools/audio/proprio.py): volume e alcance em studs (0 = na cabeça)
SONS_PROPRIOS = {"radio_voz": (1.0, 0), "conversa_a": (.62, 70), "conversa_b": (.62, 70), "passo_chao": (.5, 60), "passo_metal": (.42, 50), "certo": (.55, 0), "alarme": (.4, 0), "bipe_re": (.4, 170)}
SERVICE_PROPS = {
    "Workspace": '<float name="Gravity">196.2</float><bool name="StreamingEnabled">true</bool><int name="StreamingMinRadius">220</int>'
                 '<int name="StreamingTargetRadius">720</int><token name="StreamingIntegrityMode">3</token>'
                 '<token name="SignalBehavior">2</token><float name="FallenPartsDestroyHeight">-300</float>',
    "Lighting": '<token name="Technology">4</token><token name="LightingStyle">0</token><bool name="PrioritizeLightingQuality">true</bool>',
    "StarterPlayer": '<token name="GameSettingsAvatar">1</token><float name="CameraMaxZoomDistance">26</float><float name="CharacterWalkSpeed">16</float>',
}
LUA_RESERVADAS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or",
                  "repeat", "return", "then", "true", "until", "while"}
ROT0 = "<R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22>"


def le(caminho, padrao=None):
    p = root / caminho
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else ({} if padrao is None else padrao)


def lua(v, ind="\t"):
    """Valor JSON -> literal Luau."""
    if isinstance(v, dict):
        if not v:
            return "{}"
        o = []
        for k, x in v.items():
            c = k if re.fullmatch(r"[A-Za-z_]\w*", k) and k not in LUA_RESERVADAS else "[" + json.dumps(k, ensure_ascii=False) + "]"
            o.append(f"{ind}\t{c} = {lua(x, ind + chr(9))},")
        return "{\n" + "\n".join(o) + "\n" + ind + "}"
    if isinstance(v, list):
        return "{ " + ", ".join(lua(x, ind) for x in v) + " }" if v else "{}"
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return str(int(v)) if v == int(v) else repr(round(v, 4))
    return json.dumps(str(v), ensure_ascii=False)


def gera():
    ids = le("config/ids.json")
    kit = le("assets/modelos/kit.json")
    mats = le("assets/materiais/materiais.json").get("materiais", {})
    cab = "-- GERADO pelo build.py. NÃO EDITAR.\n"
    r = {"Ids": cab + "-- 0 = ainda não existe no Roblox.\nreturn " + lua(ids, "") + "\n"}
    linhas = [cab + "-- peça = { c = colisões { x, y, z, sx, sy, sz, giro, tipo }, p = pontos { nome = { { x, y, z, giro }, ... } } }", "return {"]
    for k, v in sorted(kit.items()):
        c = [[*q["p"], *q["t"], q["g"], q["k"]] for q in v.get("cols", [])]
        p = {}
        for q in v.get("pts", []):
            p.setdefault(q["n"], []).append([*q["p"], q["g"]])
        linhas.append(f"\t{k} = {{ c = {lua(c)}, p = {{ " + ", ".join(f'["{n}"] = {lua(q)}' for n, q in p.items()) + " } },")
    r["KitDados"] = "\n".join(linhas + ["}"]) + "\n"
    r["Miudezas"] = cab + "-- peça = { área total, { área que conta na tela, malha }, ... } em studs², da menor para a maior (tools/modelagem/detalhe.py)\nreturn {\n" + "".join(
        f"\t{k} = {lua(v)},\n" for k, v in le("assets/modelos/detalhe.json").items() if k in kit) + "}\n"
    r["Materiais"] = cab + "-- chave = { base, variante, studs }\nreturn {\n" + "".join(
        f'\t{k} = {{ "{m["base"]}", "{m["nome"]}", {m.get("studs") or 5} }},\n' for k, m in sorted(mats.items())) + "}\n"
    sons = {n: {k: v for k, v in d.items() if k != "uso"} for n, d in le("assets/audio/sons.json").items()}
    pr = le("assets/audio/proprio.json")
    for n, (vol, alcance) in SONS_PROPRIOS.items() if pr.get("id") else ():
        t = pr["trechos"][n]
        sons[n] = {"ids": [pr["id"]], "vols": [vol], "alcance": alcance, "laco": False, "trechos": t if n == "radio_voz" else list(t.values())}
    r["Sons"] = cab + "-- nome = { ids, vols (um por id), alcance (0 = na cabeça), laco[, regiao { de, ate } | trechos] }\nreturn " + lua(sons, "") + "\n"
    r["Icones"] = cab + "-- atlas de 8 x 8 (ids.imagens.icones, icones2...): nome = { coluna, linha, folha }; _mapa = escala do minimapa; _retratos = { coluna, linha } nas folhas de 4 x 4\nreturn " + lua({**le("assets/interface/icones.json"), "_mapa": le("assets/interface/minimapa.json"), "_retratos": le("assets/interface/retratos.json")["onde"]}, "") + "\n"
    SHARED.mkdir(parents=True, exist_ok=True)
    for n, t in r.items():
        (SHARED / f"{n}.luau").write_text(t, encoding="utf-8")


ref = iter(f"RBX{i:032X}" for i in range(1, 10000000))


def item(cls, nome, corpo="", filhos=""):
    return f'<Item class="{cls}" referent="{next(ref)}"><Properties><string name="Name">{escape(nome)}</string>{corpo}</Properties>{filhos}</Item>'


def script(p):
    for fim, cls in ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript")):
        if p.name.endswith(fim):
            nome = p.name[:-len(fim)]
            break
    cod = p.read_text(encoding="utf-8")
    assert "]]>" not in cod, p
    dis = "" if cls == "ModuleScript" else '<bool name="Disabled">false</bool>'
    return item(cls, nome, f'{dis}<ProtectedString name="Source"><![CDATA[{cod}]]></ProtectedString>')


def pasta(p, cls="Folder", extra=""):
    filhos = extra
    for q in sorted(p.iterdir()):
        if q.is_dir():
            filhos += pasta(q, CONTAINERS.get(q.name, "Folder"))
        elif q.suffix == ".luau":
            filhos += script(q)
    return item(cls, p.name, SERVICE_PROPS.get(cls, "") if cls == p.name else "", filhos)


def conteudo(nome, i):
    """Sempre presente, vazia quando não há mapa (rbxl.fill_missing copiaria a de outra peça)."""
    return f'<Content name="{nome}"><url>{"rbxassetid://" + str(int(i)) if i else ""}</url></Content>'


def mapas(m):
    return conteudo("ColorMap", m.get("cor")) + conteudo("NormalMap", m.get("normal")) + conteudo("RoughnessMap", m.get("rugosidade")) + conteudo("MetalnessMap", m.get("metal"))


def cor3(c):
    r, g, b = (round((c >> s & 255) / 255, 5) for s in (16, 8, 0))
    return f'<Color3 name="Color"><R>{r}</R><G>{g}</G><B>{b}</B></Color3>'


def v3(nome, v):
    return f'<Vector3 name="{nome}"><X>{v[0]}</X><Y>{v[1]}</Y><Z>{v[2]}</Z></Vector3>'


DOIS_LADOS = re.compile("|".join(le("config/dois_lados.json")["regras"]))


def malha(q, mats, peca=""):
    parte, material, tom = (q["nome"].split("__") + ["", ""])[:3]
    cor = int(tom, 16) if tom else None
    filhos, transp, var, reflexo = "", 0, "", 0
    if material in ESPECIAIS:
        base, padrao, transp, sombra = ESPECIAIS[material]
        cor = padrao if cor is None else cor
        reflexo = .12 if material == "vidro" else 0
    else:
        m = mats[material]
        base, var, sombra = m["base"], "" if m.get("unico") else m["nome"], m.get("sombra", True)
        cor = 0xFFFFFF if cor is None else cor
        filhos = item("SurfaceAppearance", "SurfaceAppearance", f'<token name="AlphaMode">{1 if m.get("alfa") else 0}</token>' + cor3(cor) + mapas(m))
    x, y, z = q["pos"]
    return item("MeshPart", q["nome"],
                '<bool name="Anchored">true</bool><bool name="CanCollide">false</bool><bool name="CanTouch">false</bool><bool name="CanQuery">false</bool>'
                f'<bool name="CastShadow">{"true" if sombra else "false"}</bool><bool name="Massless">true</bool>{'<bool name="DoubleSided">true</bool>' if DOIS_LADOS.search(peca + "/" + q["nome"]) else ""}<token name="CollisionFidelity">2</token><token name="RenderFidelity">0</token>'
                f'<Content name="MeshId"><url>{q["malha"]}</url></Content>' + v3("size", q["tam"]) + v3("InitialSize", q["tam"]) +
                f'<CoordinateFrame name="CFrame"><X>{x}</X><Y>{y}</Y><Z>{z}</Z>{ROT0}</CoordinateFrame>'
                f'<Color3uint8 name="Color3uint8">{0xFF000000 | cor}</Color3uint8><token name="Material">{MATERIAL[base]}</token>'
                f'<float name="Transparency">{transp}</float><float name="Reflectance">{reflexo}</float><string name="MaterialVariantSerialized">{escape(var)}</string>', filhos)


def itens_kit():
    """ServerStorage/Kit: um Model por peça, origem no pivô. O motor abre com o pivô no meio da caixa: quem corrige é Modules/Kit.molde."""
    mats = le("assets/materiais/materiais.json").get("materiais", {})
    corpo = f'<bool name="NeedsPivotMigration">false</bool><OptionalCoordinateFrame name="WorldPivotData"><CFrame><X>0</X><Y>0</Y><Z>0</Z>{ROT0}</CFrame></OptionalCoordinateFrame>'
    return item("Folder", "Kit", "", "".join(item("Model", k, corpo, "".join(malha(q, mats, k) for q in v["partes"])) for k, v in sorted(le("assets/modelos/kit.json").items())))


def itens_materiais():
    mats = le("assets/materiais/materiais.json").get("materiais", {})
    return "".join(item("MaterialVariant", m["nome"], f'<token name="BaseMaterial">{MATERIAL[m["base"]]}</token><float name="StudsPerTile">{float(m.get("studs") or 5)}</float>'
                        f'<token name="MaterialPattern">{1 if m.get("padrao") == "Organic" else 0}</token>' + mapas(m))
                   for m in mats.values() if not m.get("unico") and not m.get("alfa"))


def monta():
    extra = {"MaterialService": itens_materiais(), "ServerStorage": itens_kit()}
    xml = '<roblox version="4">'
    for s in SERVICES:
        d = src / s
        xml += pasta(d, s, extra.get(s, "")) if d.is_dir() else item(s, s, SERVICE_PROPS.get(s, ""), extra.get(s, ""))
    return xml + "</roblox>"


def main():
    if "--kit-lua" in sys.argv:
        print("return " + lua({k: [{"nome": q["nome"], "tam": q["tam"], "pos": q["pos"]} for q in v["partes"]] for k, v in sorted(le("assets/modelos/kit.json").items())}, ""))
        return
    gera()
    xml = monta()
    (root / "place.rbxlx").write_text(xml, encoding="utf-8")
    sys.path.insert(0, str(root / "tools"))
    import rbxl

    raizes = rbxl.read_xml(xml)
    rbxl.fill_missing(raizes)
    d = rbxl.write(raizes, str(root / "place.rbxl"))
    print(f"place.rbxlx {len(xml) / 1e6:.1f} MB, place.rbxl {len(d) / 1e6:.1f} MB, {sum(1 for _ in rbxl.walk_all(raizes))} instâncias")


if __name__ == "__main__":
    main()
