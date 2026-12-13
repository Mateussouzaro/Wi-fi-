#!/usr/bin/env python3
"""Wild Waters (copied from roblox-roube-um-carro/build.py): packs the Rojo-style tree in src/ into place.rbxlx (Roblox XML, tracked) and place.rbxl (binary,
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
MODELOS_JSON = root / "assets" / "exportado" / "ids.json"  # ids das malhas enviadas (chave "modelos")
SERVICES = ("Workspace", "Lighting", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "StarterGui", "SoundService")
CONTAINERS = {"StarterPlayerScripts": "StarterPlayerScripts", "StarterCharacterScripts": "StarterCharacterScripts"}
GROUPS = ("produtos", "passes", "insignias", "sons", "imagens", "malhas")


def load_ids(path=IDS_JSON):
    """config/ids.json as a dict; every group present (empty when missing)."""
    ids = json.loads(path.read_text(encoding="utf-8"))
    for g in GROUPS:
        ids.setdefault(g, {})
    ids["modelos"] = load_modelos()
    return ids


def load_modelos(path=MODELOS_JSON):
    """{nome: assetId} das malhas do cenário (assets/modelos/ids.json, chave "modelos"); vazio sem o arquivo."""
    if not path.exists():
        return {}
    cen = json.loads(path.read_text(encoding="utf-8")).get("modelos", {})
    return {k: int(v.get("assetId") or 0) for k, v in cen.items() if isinstance(v, dict)}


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
    for g in GROUPS + ("modelos",):
        lines.append(f"\t{g} = {luau_value(ids.get(g, {}))},")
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
    # ROUBE-BONITO-MAPA: luz Future com sombras macias e reflexo do céu; MapBuilder.luz usa os mesmos números (o
    # cliente, StarterPlayerScripts/ClimaBioma, muda hora/cor por bioma só no Lighting local). Technology SÓ aqui.
    "Lighting": '<token name="Technology">4</token><float name="Brightness">2.2</float>'
                '<float name="ExposureCompensation">-0.15</float><float name="ShadowSoftness">0.25</float>'
                '<float name="EnvironmentDiffuseScale">1</float><float name="EnvironmentSpecularScale">1</float>'
                '<bool name="GlobalShadows">true</bool><float name="ClockTime">14</float>'
                '<float name="GeographicLatitude">23</float>'
                '<Color3 name="Ambient"><R>0.36</R><G>0.36</G><B>0.44</B></Color3>'
                '<Color3 name="OutdoorAmbient"><R>0.55</R><G>0.55</G><B>0.64</B></Color3>',
}


def _cor(nome, r, g, b):
    return f'<Color3 name="{nome}"><R>{r / 255:.4f}</R><G>{g / 255:.4f}</G><B>{b / 255:.4f}</B></Color3>'


# Filhos do Lighting gravados no lugar (os nomes são os que MapBuilder.luz e o cliente procuram). Sky fica no
# MapBuilder.luz: as texturas padrão do Sky são Content e o rbxl.py não grava Content no binário.
# DepthOfField vem desligado: o cliente liga um desfoque leve de longe só sem toque (PC); no celular fica desligado.
LIGHTING_FILHOS = (
    ("Atmosphere", "WildAtmosfera", '<float name="Density">0.24</float><float name="Offset">0.12</float>'
     '<float name="Glare">0.25</float><float name="Haze">0.8</float>' + _cor("Color", 190, 225, 255) + _cor("Decay", 95, 160, 255)),
    ("BloomEffect", "WildBloom", '<bool name="Enabled">true</bool><float name="Intensity">0.55</float>'
     '<float name="Size">28</float><float name="Threshold">1.25</float>'),
    ("SunRaysEffect", "WildRaios", '<bool name="Enabled">true</bool><float name="Intensity">0.06</float>'
     '<float name="Spread">0.55</float>'),
    ("ColorCorrectionEffect", "WildCor", '<bool name="Enabled">true</bool><float name="Brightness">0</float>'
     '<float name="Contrast">0.12</float><float name="Saturation">0.28</float>' + _cor("TintColor", 255, 255, 255)),
    ("DepthOfFieldEffect", "WildFoco", '<bool name="Enabled">false</bool><float name="FarIntensity">0.12</float>'
     '<float name="FocusDistance">120</float><float name="InFocusRadius">90</float><float name="NearIntensity">0</float>'),
)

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
            kids = "".join(item(c, n, b) for c, n, b in LIGHTING_FILHOS) if s == "Lighting" else ""
            xml += item(s, s, SERVICE_PROPS.get(s, ""), children=kids)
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
