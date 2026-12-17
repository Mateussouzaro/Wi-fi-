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
IDS_CARREGAMENTO = src / "ReplicatedFirst" / "IdsCarregamento.luau"  # só as imagens (a tela de carregamento roda antes do ReplicatedStorage)
MODELOS_JSON = root / "assets" / "modelos" / "ids.json"  # ids das malhas enviadas (chave "modelos")
EXPORTADO = root / "assets" / "exportado"  # <nome>_info.json de cada malha (eixos Roblox)
BARCOS_DADOS = src / "ReplicatedStorage" / "Shared" / "BarcosDados.luau"  # WILD-BARCOS: números dos barcos novos
PEIXES_DADOS = src / "ReplicatedStorage" / "Shared" / "PeixesDados.luau"  # WILD-PEIXES: faixas reais e nado de cada peixe
SERVICES = ("Workspace", "Lighting", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "StarterGui", "SoundService")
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
    """{nome: assetId} das malhas enviadas (assets/modelos/ids.json, chave "modelos"); vazio sem o arquivo."""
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


def _v3(v):
    return "Vector3.new(" + ", ".join(repr(round(float(x), 4)) for x in v) + ")"


def gen_barcos_dados(path=MODELOS_JSON, exportado=EXPORTADO):
    """Text of Shared/BarcosDados.luau (WILD-BARCOS): for every uploaded boat whose <arquivo>_info.json has "tipo"
    (barco_tipos.py), the Roblox-axis numbers BarcoModelo needs (the upload drops the seat/wake empties). jon14 has no
    "tipo": it keeps Config.BARCO. Keyed by the Ids.modelos key (Config.LOJA.BARCOS[i].modelo)."""
    cen = json.loads(path.read_text(encoding="utf-8")).get("modelos", {}) if path.exists() else {}
    out = ["-- GERADO pelo build.py a partir de assets/exportado/<barco>_info.json (WILD-BARCOS). NÃO EDITAR: rode python3 build.py.",
           "-- Eixos Roblox, origem = fundo do casco (y 0 = quilha no meio), frente = -Z. caixa = colisão (fundo em y 0);",
           "-- pontos = amostras de empuxo; centros = centro da caixa de cada malha; motores: pivo (leme), hub (hélice).",
           "return {"]
    for chave in sorted(cen):
        arq = (cen[chave] or {}).get("arquivo", "")
        info_p = exportado / (pathlib.Path(arq).stem + "_info.json")
        if not chave.startswith("barco_") or not info_p.exists():
            continue
        d = json.loads(info_p.read_text(encoding="utf-8"))
        if "tipo" not in d:
            continue
        a = d["anexos"]
        dx, dy, dz = d["dims_studs_xyz"]  # Blender x, y (comprimento), z (altura)
        out.append(f"\t{chave} = {{")
        out.append(f"\t\tnome = {json.dumps(d['nome'], ensure_ascii=False)}, tipo = {json.dumps(d['tipo'])},")
        out.append(f"\t\tcomprimento = {d['comprimento']}, comprimentoCasco = {d['comprimento_casco']}, boca = {d['boca']}, "
                   f"pontal = {d['pontal']}, calado = {d['calado']},")
        out.append(f"\t\tdims = {_v3([dx, dz, dy])}, caixa = {_v3(d['caixa_colisao_roblox'])},")
        out.append("\t\tpontos = { " + ", ".join(_v3(p) for p in d["pontos_casco_roblox"]) + " },")
        out.append(f"\t\tmotorista = {_v3(a[d['assentos']['motorista']]['roblox'])},")
        out.append("\t\tpassageiros = { " + ", ".join(_v3(a[n]["roblox"]) for n in d["assentos"]["passageiros"]) + " },")
        out.append(f"\t\testeira = {_v3(a['Esteira']['roblox'])}, proa = {_v3(a['Proa']['roblox'])},")
        out.append("\t\tmotores = {")
        for m in d["motores"]:
            mal = ", ".join(json.dumps(x) for x in m["malhas"])
            out.append(f"\t\t\t{{ pivo = {_v3(m['pivo_roblox'])}, hub = {_v3(m['hub_roblox'])}, malhas = {{ {mal} }}, "
                       f"heliceGiraComMotor = {'true' if m['helice_gira_com_motor'] else 'false'}, tipo = {json.dumps(m['tipo'])} }},")
        out.append("\t\t},")
        out.append("\t\tcentros = {")
        for n, c in sorted(d["centro_caixa_roblox"].items()):
            out.append(f"\t\t\t{n} = {_v3(c)},")
        out.append("\t\t},")
        out.append("\t},")
    out.append("}")
    return "\n".join(out) + "\n"


def _faixa(v):
    return "{ " + ", ".join(repr(float(x)) for x in v) + " }"


def gen_peixes_dados(path=MODELOS_JSON, exportado=EXPORTADO):
    """Text of Shared/PeixesDados.luau (WILD-PEIXES): for every uploaded fish (Ids.modelos key "peixe_<chave>") the
    numbers of assets/exportado/<chave>_info.json: real length/weight ranges and class ("especie"), the swim wave
    ("nado"), the model length in studs, emissive flag. Keyed by the Ids.modelos key (Config.ESPECIES[].visual.modelo)."""
    cen = json.loads(path.read_text(encoding="utf-8")).get("modelos", {}) if path.exists() else {}
    out = ["-- GERADO pelo build.py a partir de assets/exportado/<peixe>_info.json (WILD-PEIXES). NÃO EDITAR: rode python3 build.py.",
           "-- Chave = Ids.modelos (peixe_<chave>). comprimento cm / peso kg = faixas reais da espécie; raridade = classe do design;",
           "-- comprimentoStuds = comprimento do modelo; nado = onda do NadoPeixe (freq Hz, fase rad, amp rad por osso).",
           "return {"]
    for chave in sorted(cen):
        arq = (cen[chave] or {}).get("arquivo", "")
        info_p = exportado / (pathlib.Path(arq).stem + "_info.json")
        if not chave.startswith("peixe_") or not info_p.exists():
            continue
        d = json.loads(info_p.read_text(encoding="utf-8"))
        e, n = d.get("especie"), d.get("nado")
        if not e or not n:
            continue
        amp = ", ".join(f"{k} = {float(v)!r}" for k, v in n["amp_rad"].items())
        out.append(f"\t{chave} = {{")
        out.append(f"\t\tnome = {json.dumps(d['nome'], ensure_ascii=False)}, raridade = {json.dumps(e['raridade'], ensure_ascii=False)}, "
                   f"regiao = {json.dumps(e.get('regiao'), ensure_ascii=False) if e.get('regiao') else 'nil'},")
        out.append(f"\t\tcomprimento = {_faixa(e['comprimento_cm'])}, peso = {_faixa(e['peso_kg'])},")
        out.append(f"\t\tcomprimentoStuds = {float(d['comprimento_studs'])!r}, emissivo = {'true' if d.get('emissivo') else 'false'}, "
                   f"ossos = {{ {', '.join(json.dumps(o) for o in d.get('ossos', []))} }},")
        out.append(f"\t\tnado = {{ freq = {float(n['freq_hz'])!r}, fase = {float(n['fase_rad'])!r}, eixo = {json.dumps(n.get('eixo_roblox', 'Z'))}, amp = {{ {amp} }} }},")
        out.append("\t},")
    out.append("}")
    return "\n".join(out) + "\n"


def gen_ids_carregamento(ids):
    """Text of ReplicatedFirst/IdsCarregamento.luau: the image ids the loading screen shows and preloads (WILD-MARKETING)."""
    return ("-- GERADO pelo build.py a partir de config/ids.json (só as imagens). NÃO EDITAR.\n"
            "-- A tela de carregamento roda no ReplicatedFirst, antes do ReplicatedStorage.Shared.Ids chegar.\n"
            f"return {{\n\timagens = {luau_value(ids.get('imagens', {}))},\n}}\n")


# Lighting.Technology = Future (Enum.Technology.Future = 4): só o arquivo do lugar pode escolher (script não pode).
# Streaming: StreamingEnabled, Opportunistic (StreamOutBehavior = 2), raio alvo 512 (o rio tem 600 studs);
# ModelStreamingBehavior = Improved (2); os barcos são Models Atomic (BarcoModelo).
# WILD-FATIA: fim de tarde quente (ClockTime 17,4; sol baixo a oeste), névoa de distância na Atmosphere, Bloom/SunRays/
# ColorCorrection sutis. Valores de enum conferidos de memória (sem docs/engine-reference para Roblox): verificar no Studio.
SERVICE_PROPS = {
    "Workspace": '<float name="Gravity">196.2</float><bool name="StreamingEnabled">true</bool>'
                 '<int name="StreamingMinRadius">192</int><int name="StreamingTargetRadius">512</int>'
                 '<token name="StreamOutBehavior">2</token><token name="ModelStreamingBehavior">2</token>',
    # WILD-REGIAO1-FIX: manhã clara (referências do dono: rio esmeralda, céu azul, névoa leve), sol macio com sombra
    "Lighting": '<token name="Technology">4</token><float name="Brightness">2.4</float>'
                '<float name="ExposureCompensation">0</float><float name="ShadowSoftness">0.25</float>'
                '<float name="EnvironmentDiffuseScale">0.85</float><float name="EnvironmentSpecularScale">0.9</float>'
                '<bool name="GlobalShadows">true</bool><float name="ClockTime">10.2</float>'
                '<float name="GeographicLatitude">38</float>'
                '<Color3 name="Ambient"><R>0.24</R><G>0.25</G><B>0.26</B></Color3>'
                '<Color3 name="OutdoorAmbient"><R>0.47</R><G>0.49</G><B>0.50</B></Color3>'
                '<Color3 name="ColorShift_Top"><R>1</R><G>0.95</G><B>0.86</B></Color3>',
}


def _cor(nome, r, g, b):
    return f'<Color3 name="{nome}"><R>{r / 255:.4f}</R><G>{g / 255:.4f}</G><B>{b / 255:.4f}</B></Color3>'


# Filhos do Lighting gravados no lugar. Sky padrão do Roblox (sem Sky: o Content não vai no binário do rbxl.py),
# tingido pela Atmosphere. DepthOfField desligado (celular).
LIGHTING_FILHOS = (
    # névoa azul de distância (montanhas a 300+ studs somem no azul; o perto fica limpo): Density/Haze baixos, Glare pouco
    ("Atmosphere", "WildAtmosfera", '<float name="Density">0.27</float><float name="Offset">0.1</float>'
     '<float name="Glare">0.18</float><float name="Haze">1.3</float>' + _cor("Color", 196, 211, 222) + _cor("Decay", 108, 128, 150)),
    ("BloomEffect", "WildBloom", '<bool name="Enabled">true</bool><float name="Intensity">0.25</float>'
     '<float name="Size">24</float><float name="Threshold">1.7</float>'),
    ("SunRaysEffect", "WildRaios", '<bool name="Enabled">true</bool><float name="Intensity">0.04</float>'
     '<float name="Spread">0.6</float>'),
    ("ColorCorrectionEffect", "WildCor", '<bool name="Enabled">true</bool><float name="Brightness">0</float>'
     '<float name="Contrast">0.06</float><float name="Saturation">0.08</float>' + _cor("TintColor", 255, 250, 244)),
    ("DepthOfFieldEffect", "WildFoco", '<bool name="Enabled">false</bool><float name="FarIntensity">0.1</float>'
     '<float name="FocusDistance">150</float><float name="InFocusRadius">120</float><float name="NearIntensity">0</float>'),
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


# WILD-REGIAO1-FIX: o Terrain vai no arquivo com a grama animada ligada. Terrain.Decoration NÃO pode ser gravado por script
# no servidor ao vivo (a engine recusa; era isso que matava o terreno do Rio Esmeralda no jogo publicado).
WORKSPACE_FILHOS = (
    ("Terrain", "Terrain", '<bool name="Decoration">true</bool><float name="GrassLength">0.7</float>'),
)


def build_xml():
    xml = '<roblox version="4">'
    for s in SERVICES:
        d = src / s
        if d.is_dir():
            xml += folder(d, s)
        else:
            filhos = {"Lighting": LIGHTING_FILHOS, "Workspace": WORKSPACE_FILHOS}.get(s, ())
            kids = "".join(item(c, n, b) for c, n, b in filhos)
            xml += item(s, s, SERVICE_PROPS.get(s, ""), children=kids)
    return xml + "</roblox>"


def main():
    ids = load_ids()
    IDS_LUAU.write_text(gen_ids(ids), encoding="utf-8")
    IDS_CARREGAMENTO.write_text(gen_ids_carregamento(ids), encoding="utf-8")
    BARCOS_DADOS.write_text(gen_barcos_dados(), encoding="utf-8")
    PEIXES_DADOS.write_text(gen_peixes_dados(), encoding="utf-8")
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
