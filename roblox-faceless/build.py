#!/usr/bin/env python3
"""FACELESS [HORROR] (copiado de roblox-noite-sem-natal/build.py, adaptado): empacota a árvore src/ (estilo Rojo) em place.rbxlx
(XML) e place.rbxl (binário, fora do git; é o arquivo que vai para o Roblox).

Antes de empacotar, gera (nunca editar à mão):
  Shared/Ids.luau         de config/ids.json + assets/modelos/ids.json (malhas Approved)
  Shared/Kit.luau         das tabelas de design/kit.md (caixas, pivôs, partes móveis, colisão, estragos)
  Shared/Materiais.luau   de assets/materiais/materiais.json (vazio enquanto não existir)
  Shared/RigMonstro.luau  de faceless_rig.json + faceless_poses.json em assets/exportado (ou assets/modelos); esqueleto simples enquanto não existir
  Shared/Sons.luau        de assets/audio/profissionais.json (gravações liberadas) + config/sons.json (os sons próprios que faltam lá)
E grava no lugar, porque scripts não podem: MaterialService/<nome> (MaterialVariant), ServerStorage/Kit/<chave> (peças do hotel de
assets/modelos/kit.json, já com SurfaceAppearance dentro), Lighting (Technology, LightingStyle, PrioritizeLightingQuality) e o
StreamingEnabled.

src/<Serviço>/...  X.server.luau -> Script, X.client.luau -> LocalScript, X.luau -> ModuleScript, pasta -> Folder

uso: python3 build.py            Story: FACELESS-SISTEMAS
"""
import json, pathlib, re, sys
from xml.sax.saxutils import escape

root = pathlib.Path(__file__).parent
src = root / "src"
SHARED = src / "ReplicatedStorage" / "Shared"
IDS_JSON = root / "config" / "ids.json"
MODELOS_JSON = root / "assets" / "modelos" / "ids.json"  # ids das malhas enviadas (chave "modelos")
MATERIAIS_JSON = root / "assets" / "materiais" / "materiais.json"
KIT_JSON = root / "assets" / "modelos" / "kit.json"  # peças do hotel já enviadas: {chave: [{nome, malha, tam, pos}]} (dono: sessão principal)
KIT_MD = root / "design" / "kit.md"
RIG_JSON, POSES_JSON = (next((d / f for d in (root / "assets" / "exportado", root / "assets" / "modelos") if (d / f).exists()), root / "assets" / "exportado" / f)
                        for f in ("faceless_rig.json", "faceless_poses.json"))
SONS_PRO = root / "assets" / "audio" / "profissionais.json"  # {nome: {ids, vol, alcance, laco, uso}} (dono: sessão principal)
SONS_PROPRIOS = root / "config" / "sons.json"  # {nome: {vol, alcance, laco}} dos sons de tools/gerar_sons.py
MEGAFONE_JSON = root / "assets" / "audio" / "megafone.json"  # {id, trechos: {<pt|en>_<grave|aguda>_<frase>: [começo, fim]}} de tools/megafone_som.py
IMAGENS_JSON = root / "assets" / "modelos" / "imagens.json"  # {nome: id} quadros, câmeras de segurança e fitas (dono: sessão principal)
FITAS_JSON = IMAGENS_JSON.with_name("fitas.json")  # pontos das filmagens: centro do relógio, placa do quarto
SERVICES = ("Workspace", "Lighting", "MaterialService", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage",
            "StarterPlayer", "StarterGui", "SoundService", "VoiceChatService")
CONTAINERS = {"StarterPlayerScripts": "StarterPlayerScripts", "StarterCharacterScripts": "StarterCharacterScripts"}
GROUPS = ("produtos", "passes", "insignias", "sons", "imagens")
MATERIAL = {"Plastic": 256, "SmoothPlastic": 272, "Neon": 288, "Wood": 512, "WoodPlanks": 528, "Marble": 784, "Basalt": 788, "Slate": 800,
            "CrackedLava": 804, "Concrete": 816, "Limestone": 820, "Granite": 832, "Pavement": 836, "Brick": 848, "Pebble": 864,
            "Cobblestone": 880, "Rock": 896, "Sandstone": 912, "CorrodedMetal": 1040, "DiamondPlate": 1056, "Foil": 1072, "Metal": 1088,
            "Grass": 1280, "LeafyGrass": 1284, "Sand": 1296, "Fabric": 1312, "Snow": 1328, "Mud": 1344, "Ground": 1360, "Asphalt": 1376,
            "Salt": 1392, "Ice": 1536, "Glacier": 1552, "Glass": 1568, "Cardboard": 2304, "Carpet": 2305, "CeramicTiles": 2306,
            "ClayRoofTiles": 2307, "RoofShingles": 2308, "Leather": 2309, "Plaster": 2310, "Rubber": 2311}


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
    ids["imagens"] = {**ids["imagens"], **ler_imagens()}
    ids["fitas"] = json.loads(FITAS_JSON.read_text(encoding="utf-8")) if FITAS_JSON.exists() else {}
    return ids


def ler_imagens(path=IMAGENS_JSON):
    d = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    return {k: int(v) for k, v in d.items() if v}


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
    for g in [g for g in GROUPS if g != "sons"] + ["fitas", "modelos"]:  # os sons estão em Shared/Sons
        lines.append(f"\t{g} = {luau_value(ids.get(g, {}))},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def gen_sons(ids):
    """Shared/Sons.luau: { nome = { ids, vol, alcance, laco } }. A gravação profissional vale mais que o som próprio de mesmo nome."""
    pro = json.loads(SONS_PRO.read_text(encoding="utf-8")) if SONS_PRO.exists() else {}
    t = {k: {"ids": [int(x["id"] if isinstance(x, dict) else x) for x in v["ids"]], "vol": v["vol"], "alcance": v["alcance"], "laco": bool(v.get("laco"))} for k, v in pro.items() if v.get("ids")}
    for k, v in json.loads(SONS_PROPRIOS.read_text(encoding="utf-8")).items():
        if k not in t:
            t[k] = {"ids": [int(ids["sons"][k])], **v} if ids["sons"].get(k) else {"ids": [], **v}
    meg = json.loads(MEGAFONE_JSON.read_text(encoding="utf-8"))  # um arquivo só, com todas as frases: cada uma é um trecho
    t["megafone"] = {"ids": [int(meg["id"])] if meg.get("id") else [], "vol": 1, "alcance": 260, "laco": False, "trechos": meg["trechos"]}
    return ("-- GERADO pelo build.py a partir de assets/audio/profissionais.json + config/sons.json. NÃO EDITAR.\n"
            "-- alcance em studs (0 = na cabeça do jogador); vários ids = sorteia sem repetir o anterior (StarterPlayerScripts/Som); trechos = pedaços de um arquivo só, em segundos.\n"
            "return {\n" + "".join(f"\t{k} = {{ ids = {lua_lit(v['ids'])}, vol = {v['vol']}, alcance = {v['alcance']}, laco = {'true' if v.get('laco') else 'false'}{', trechos = ' + lua_lit(v['trechos']) if v.get('trechos') else ''} }},\n" for k, v in sorted(t.items())) + "}\n")


def lua_lit(v, ind="\t"):
    """JSON value -> Luau literal (keys quoted when they are not identifiers)."""
    if isinstance(v, dict):
        if not v:
            return "{}"
        out = []
        for k, x in v.items():
            key = k if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", k) and k not in LUA_RESERVADAS else "[" + json.dumps(k, ensure_ascii=False) + "]"
            out.append(f"{ind}\t{key} = {lua_lit(x, ind + chr(9))},")
        return "{\n" + "\n".join(out) + "\n" + ind + "}"
    if isinstance(v, list):
        if all(isinstance(x, (int, float, str)) and not isinstance(x, bool) for x in v):
            return "{ " + ", ".join(lua_lit(x) for x in v) + " }" if v else "{}"
        return "{\n" + "\n".join(f"{ind}\t{lua_lit(x, ind + chr(9))}," for x in v) + "\n" + ind + "}"
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return repr(round(v, 5))
    return json.dumps(str(v), ensure_ascii=False)


LUA_RESERVADAS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or",
                  "repeat", "return", "then", "true", "until", "while"}


def ler_kit(path=KIT_MD):
    """Linhas das tabelas de design/kit.md entre KIT:INICIO e KIT:FIM -> {chave: {caixa, pivo, partes, colisao, estrago}}."""
    t = path.read_text(encoding="utf-8")
    t = t[t.index("<!-- KIT:INICIO -->"): t.index("<!-- KIT:FIM -->")]
    kit = {}
    for ln in t.splitlines():
        if not ln.startswith("| `"):
            continue
        c = [x.strip() for x in ln.strip().strip("|").split("|")]
        chave = c[0].strip("`")
        caixa = [float(x) for x in c[1].split("×")]
        assert len(caixa) == 3 and chave not in kit, f"kit.md: linha inválida ou repetida: {chave}"
        lista = lambda x: [] if x in ("—", "") else [y.strip() for y in x.split(",")]
        kit[chave] = {"caixa": caixa, "pivo": c[2], "partes": lista(c[3]), "colisao": c[4],
                      "estrago": [] if c[5] in ("—", "") else c[5].split()}
    return kit


def gen_kit():
    kit = ler_kit()
    out = ["-- GERADO pelo build.py a partir das tabelas de design/kit.md (Story: FACELESS-SISTEMAS). NÃO EDITAR.",
           "-- chave = { caixa = { largura, altura, profundidade }, pivo, partes, colisao, estrago }. Regras: design/kit.md.", "return {"]
    for k, v in kit.items():
        out.append(f"\t{k} = {{ caixa = {lua_lit(v['caixa'])}, pivo = \"{v['pivo']}\", partes = {lua_lit(v['partes'])}, "
                   f"colisao = \"{v['colisao']}\", estrago = {lua_lit(v['estrago'])} }},")
    return "\n".join(out + ["}"]) + "\n"


def ler_materiais(path=MATERIAIS_JSON):
    """assets/materiais/materiais.json (dono: sessão principal) ou tabelas vazias enquanto não existir."""
    d = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    return {"materiais": d.get("materiais") or {}, "decalques": d.get("decalques") or {}}


def gen_materiais():
    d = ler_materiais()
    for m in d["materiais"].values():
        assert m.get("base") in MATERIAL, f"material base desconhecido: {m}"
    return ("-- GERADO pelo build.py a partir de assets/materiais/materiais.json (contrato: design/materiais.md). NÃO EDITAR.\n"
            "-- Vazio = a biblioteca ainda não existe: o código usa o material e a cor nativos de Shared/Acabamentos.\n"
            "return " + lua_lit(d, "") + "\n")


def gen_rig():
    """Shared/RigMonstro.luau: ossos (nome, pai, CFrame local de repouso em studs) e poses exportados pela arte.
    No JSON tudo está nos eixos do Blender (frente +Y, cima +Z): mundo Roblox = C . mundo Blender, C = (x, z, -y); o referencial local de cada
    osso (Y ao longo dele) não muda, então as rotações das poses valem como estão (R = Rz Ry Rx, graus)."""
    import numpy as np
    cab = ["-- GERADO pelo build.py a partir de faceless_rig.json + faceless_poses.json (arte). NÃO EDITAR.",
           "-- existe = false: a arte ainda não exportou; o cliente usa o esqueleto simples de Shared/AnimMonstro.",
           "-- poses: osso = { rx, ry, rz (graus), tx, ty, tz } no referencial local do osso, aplicado como Rz . Ry . Rx. l = comprimento do osso (eixo Y)."]
    if not RIG_JSON.exists() or not POSES_JSON.exists():
        return "\n".join(cab + ["return { existe = false }"]) + "\n"
    C = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)
    mundo, linhas = {}, []
    for b in json.loads(RIG_JSON.read_text(encoding="utf-8"))["ossos"]:
        m = np.eye(4)
        m[:3, :3], m[:3, 3] = C @ np.array(b["matriz"], float), C @ np.array(b["cabeca"], float)
        mundo[b["nome"]] = m
        loc = np.linalg.inv(mundo[b["pai"]]) @ m if b.get("pai") else m
        nums = [*loc[:3, 3], *loc[:3, :3].reshape(-1)]
        linhas.append(f"\t\t{{ nome = {json.dumps(b['nome'])}, pai = {json.dumps(b['pai']) if b.get('pai') else 'nil'}, cf = C({', '.join(num(x) for x in nums)}), l = {num(float(np.linalg.norm(np.array(b['cauda']) - np.array(b['cabeca']))))} }},")
    out = cab + ["local C = CFrame.new", "return {", "\texiste = true,", "\tossos = {", *linhas, "\t},", "\tposes = {"]
    for nome, pose in json.loads(POSES_JSON.read_text(encoding="utf-8")).items():
        if nome != "rosto_aberto":  # o rosto abre à parte, por cima de qualquer pose (AnimMonstro.rosto)
            pose = {o: v for o, v in pose.items() if not o.startswith("Face")}
        itens = [f"{o} = {{ {', '.join(num(x) for x in [*v['r'], *v.get('t', [0, 0, 0])])} }}" for o, v in pose.items() if any(v["r"]) or any(v.get("t", []))]
        out.append(f"\t\t{nome} = {{ {', '.join(itens)} }},")
    return "\n".join(out + ["\t},", "}"]) + "\n"


def num(x):
    x = round(float(x), 4)
    return str(int(x)) if x == int(x) else repr(x)


SERVICE_PROPS = {
    "Workspace": '<float name="Gravity">196.2</float><bool name="StreamingEnabled">true</bool>'
                 '<int name="StreamingMinRadius">128</int><int name="StreamingTargetRadius">320</int>'
                 '<token name="StreamingIntegrityMode">3</token>',  # o aparelho espera o piso chegar em vez de deixar o corpo cair
    # luz: o arquivo do lugar define a tecnologia; a noite (lua, névoa, cores) é do Modules/Ambiente em tempo de execução
    "Lighting": '<token name="Technology">4</token><token name="LightingStyle">0</token><bool name="PrioritizeLightingQuality">true</bool>',
    # corpo R15 para todos (poses e uniformes dependem dos 15 membros); primeira pessoa travada (CameraMode 1), que o lobby devolve livre por jogador
    "StarterPlayer": '<token name="GameSettingsAvatar">1</token><token name="CameraMode">1</token><float name="CameraMaxZoomDistance">0.5</float>',
    # voz pela API de áudio nova: cria o AudioDeviceInput de cada jogador com voz (só intensidade é lida, no cliente)
    "VoiceChatService": '<token name="UseAudioApi">2</token>',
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


def folder(path, cls="Folder", extra=""):
    kids = extra
    body = SERVICE_PROPS.get(cls, "") if cls == path.name else ""
    for p in sorted(path.iterdir()):
        if p.is_dir():
            kids += folder(p, CONTAINERS.get(p.name, "Folder"))
        elif p.suffix == ".luau":
            kids += script(p)
    return item(cls, path.name, body, children=kids)


def conteudo(nome, aid):
    """Propriedade de textura; vazia quando não há mapa (nunca omitida: rbxl.fill_missing copiaria a de outra peça)."""
    return f'<Content name="{nome}"><url>{"rbxassetid://" + str(int(aid)) if aid else ""}</url></Content>'


def mapas(m):
    return conteudo("ColorMap", m.get("cor")) + conteudo("NormalMap", m.get("normal")) + conteudo("RoughnessMap", m.get("rugosidade")) \
        + conteudo("MetalnessMap", m.get("metal"))


def aparencia(m, nome="SurfaceAppearance", cor=0xFFFFFF):
    """SurfaceAppearance com os mapas de um material (alfa = recorte por transparência; cor multiplica a textura)."""
    r, g, b = (round((cor >> s & 255) / 255, 5) for s in (16, 8, 0))
    return item("SurfaceAppearance", nome, f'<token name="AlphaMode">{1 if m.get("alfa") else 0}</token>'
                f'<Color3 name="Color"><R>{r}</R><G>{g}</G><B>{b}</B></Color3>' + mapas(m))


def v3(nome, v):
    return f'<Vector3 name="{nome}"><X>{v[0]}</X><Y>{v[1]}</Y><Z>{v[2]}</Z></Vector3>'


ROT0 = "<R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22>"


def ler_kit_enviado(path=KIT_JSON):
    """Peças enviadas; toda chave tem de existir em design/kit.md (com ou sem _b/_c)."""
    d = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    kit = ler_kit()
    for k in d:
        assert k in kit or (k[-2:] in ("_b", "_c") and k[:-2] in kit), f"kit.json: {k} não está em design/kit.md"
    return d


# a mesma malha com outro material da biblioteca: chave_<e>__<sufixo> (o carpete dos quartos não é o vinho do corredor)
REVESTIR = {"piso_carpete": ("quarto", "carpete_vinho", "carpete_quarto")}


def pecas_do_lugar():
    """Tudo o que vai para ServerStorage/Kit: as peças enviadas e as revestidas."""
    kit = ler_kit_enviado()
    for base, (sufixo, de, para) in REVESTIR.items():
        for chave in [k for k in kit if k.startswith(base) and "__" not in k]:
            kit[f"{chave}__{sufixo}"] = [{**q, "nome": q["nome"].replace(f"__{de}", f"__{para}")} for q in kit[chave]]
    return kit


def kit_em_lua():
    """Tabela Lua do kit para os testes: { chave = { { nome, tam, pos }, ... } } (tests/converter.sh)."""
    return "return " + lua_lit({k: [{"nome": q["nome"], "tam": q["tam"], "pos": q["pos"]} for q in v] for k, v in sorted(pecas_do_lugar().items())}, "") + "\n"


def sonda_em_lua():
    """Tabela Lua do corpo dele como o Roblox o monta (faceless_sonda.json, lido pela arte num servidor real) para os testes."""
    f = root / "assets" / "exportado" / "faceless_sonda.json"
    d = json.loads(f.read_text(encoding="utf-8")) if f.exists() else {}
    return "return " + lua_lit({"ossos": d.get("ossos", {}), "pais": d.get("pais", {}), "partes": {k: {"tam": v["size"], "cf": v["cf"]} for k, v in d.get("partes", {}).items()}}, "") + "\n"


def itens_kit():
    """ServerStorage/Kit: um Model por peça, pivô na origem, um MeshPart por material, pronto para :Clone() + :PivotTo()."""
    mats, imagens = ler_materiais()["materiais"], ler_imagens()
    out = ""
    for chave, partes in sorted(pecas_do_lugar().items()):
        filhos = ""
        for q in partes:
            _, material, tom = (q["nome"].split("__") + ["", ""])[:3]
            m = mats.get(material)
            tom = int(tom, 16) if tom else 0xFFFFFF
            base, var, cor = (MATERIAL[m["base"]], "" if material.startswith("uni_") else m["nome"], tom) if m else (MATERIAL["SmoothPlastic"], "", 0xC8BEAA)
            x, y, z = q["pos"]
            tela = (imagens.get(chave) or imagens.get(chave[:-2])) if q["nome"] == "Tela" else None  # a pintura do quadro
            filhos += item("MeshPart", q["nome"],
                           '<bool name="Anchored">true</bool><bool name="CanCollide">false</bool><bool name="CanTouch">false</bool>'
                           '<bool name="CanQuery">false</bool><bool name="CastShadow">true</bool><token name="CollisionFidelity">2</token>'
                           f'<token name="RenderFidelity">0</token><Content name="MeshId"><url>rbxassetid://{int(q["malha"])}</url></Content>'
                           + v3("size", q["tam"]) + v3("InitialSize", q["tam"]) +
                           f'<CoordinateFrame name="CFrame"><X>{x}</X><Y>{y}</Y><Z>{z}</Z>{ROT0}</CoordinateFrame>'
                           f'<Color3uint8 name="Color3uint8">{0xFF000000 | cor}</Color3uint8><token name="Material">{base}</token>'
                           f'<string name="MaterialVariantSerialized">{escape(var)}</string>', aparencia(m, cor=tom) if m else aparencia({"cor": tela}) if tela else "")
        # o motor abre o molde com o pivô no meio da caixa mesmo com estes campos (medido na versão 13); quem corrige é Modelos.molde (WorldPivot)
        out += item("Model", chave, f'<bool name="NeedsPivotMigration">false</bool><OptionalCoordinateFrame name="WorldPivotData"><CFrame><X>0</X><Y>0</Y><Z>0</Z>{ROT0}</CFrame></OptionalCoordinateFrame>', filhos)
    return item("Folder", "Kit", children=out)


def itens_marcas():
    """ServerStorage/Marcas: um Decal por decalque, já com cor, normal e rugosidade. Os mapas só entram pelo arquivo do lugar: num servidor
    de verdade o script não tem permissão para gravá-los (capacidade PluginOrOpenCloud); quem monta o hotel só clona (Modules/Decalques)."""
    return item("Folder", "Marcas", children="".join(
        item("Decal", k, '<token name="Face">5</token>' + conteudo("Texture", d["cor"]) + conteudo("NormalMap", d.get("normal"))
             + conteudo("RoughnessMap", d.get("rugosidade"))) for k, d in sorted(ler_materiais()["decalques"].items())))


def itens_materiais():
    """Filhos do MaterialService."""
    mats = ler_materiais()["materiais"]
    var = "".join(item("MaterialVariant", m["nome"], f'<token name="BaseMaterial">{MATERIAL[m["base"]]}</token>'
                       f'<float name="StudsPerTile">{float(m.get("studs") or 5)}</float>'
                       f'<token name="MaterialPattern">{1 if m.get("padrao") == "Organic" else 0}</token>' + mapas(m)) for k, m in mats.items() if not k.startswith("uni_"))  # a pintura de um uniforme só serve à malha dele
    return var


def build_xml():
    extra = {"MaterialService": itens_materiais(), "ServerStorage": itens_kit() + itens_marcas()}
    xml = '<roblox version="4">'
    for s in SERVICES:
        d = src / s
        xml += folder(d, s, extra.get(s, "")) if d.is_dir() else item(s, s, SERVICE_PROPS.get(s, ""), extra.get(s, ""))
    return xml + "</roblox>"


def main():
    if "--kit-lua" in sys.argv:
        print(kit_em_lua())
        return
    if "--sonda-lua" in sys.argv:
        print(sonda_em_lua())
        return
    ids = load_ids()
    SHARED.mkdir(parents=True, exist_ok=True)
    for nome, texto in (("Ids", gen_ids(ids)), ("Kit", gen_kit()), ("Materiais", gen_materiais()), ("RigMonstro", gen_rig()), ("Sons", gen_sons(ids))):
        (SHARED / f"{nome}.luau").write_text(texto, encoding="utf-8")
    print("gerados: Ids, Kit, Materiais, RigMonstro, Sons")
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
    print("enviar:", "BLOQUEADO (id 0: " + ", ".join(bloq) + ")" if bloq else "liberado (universo e lugar definidos)")


if __name__ == "__main__":
    main()
