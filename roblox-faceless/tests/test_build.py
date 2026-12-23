#!/usr/bin/env python3
"""FACELESS-SISTEMAS: build.py grava no arquivo do lugar o que script não pode gravar (kit enviado, materiais, luz). Usa um kit.json de
mentira numa pasta temporária: a peça chega como Model com pivô na origem e MeshParts já com SurfaceAppearance."""
import json, pathlib, sys, tempfile
import xml.etree.ElementTree as ET

RAIZ = pathlib.Path(__file__).resolve().parents[1]
sys.path[:0] = [str(RAIZ), str(RAIZ / "tools")]
import build, rbxl

n = falhas = 0


def check(c, msg):
    global n, falhas
    n += 1
    if not c:
        falhas += 1
        print("FAIL\t" + msg)


def prop(i, nome):
    for p in i.find("Properties"):
        if p.get("name") == nome:
            return p
    return None


MAT = {"materiais": {"mogno": {"nome": "FL_Mogno", "base": "Wood", "studs": 5, "padrao": "Regular", "cor": 11, "normal": 12, "rugosidade": 13, "metal": None, "tom": [90, 50, 30]},
                     "vidro_sujo": {"nome": "FL_Vidro", "base": "Glass", "studs": 5, "padrao": "Organic", "cor": 21, "normal": 22, "rugosidade": 23, "metal": None, "alfa": True, "tom": [90, 90, 90]}},
       "decalques": {"mofo_canto_1": {"onde": "parede_alto", "largura": 4, "altura": 3, "cor": 31, "normal": 32, "rugosidade": 33}, "sombra_canto": {"onde": "sombra", "largura": 8, "altura": 1, "cor": 41, "normal": None, "rugosidade": None}}}
KIT = {"porta_quarto": [{"nome": "Fixo__mogno", "malha": 101, "tam": [6, 9, 1.4], "pos": [0, 4.5, 0]}, {"nome": "Folha__mogno", "malha": 102, "tam": [4.7, 8.35, 0.3], "pos": [0, 4.2, 0.1]},
                         {"nome": "Batente__mogno__FF8000", "malha": 105, "tam": [6, 9, 1], "pos": [0, 4.5, 0]}],
       "guarda_roupa_b": [{"nome": "Corpo__vidro_sujo", "malha": 103, "tam": [5, 9, 3], "pos": [0, 4.5, 0]}],
       "quadro_a": [{"nome": "Tela", "malha": 106, "tam": [2, 3, 0.1], "pos": [0, 0, -0.1]}],
       "quadro_b": [{"nome": "Tela", "malha": 107, "tam": [3, 2, 0.1], "pos": [0, 0, -0.1]}],
       "abajur": [{"nome": "LuzCupula", "malha": 104, "tam": [1.2, 1, 1.2], "pos": [0, 1.7, 0]}]}
with tempfile.TemporaryDirectory() as d:
    d = pathlib.Path(d)
    (d / "kit.json").write_text(json.dumps(KIT)); (d / "materiais.json").write_text(json.dumps(MAT))
    build.ler_kit_enviado.__defaults__ = (d / "kit.json",)
    build.ler_materiais.__defaults__ = (d / "materiais.json",)
    (d / "imagens.json").write_text(json.dumps({"quadro_a": 77, "quadro_b": 78}))
    build.ler_imagens.__defaults__ = (d / "imagens.json",)
    xml = build.build_xml()
    t = ET.fromstring(xml)
    serv = {i.get("class"): i for i in t.findall("Item")}
    pasta = [i for i in serv["ServerStorage"].findall("Item") if prop(i, "Name").text == "Kit"][0]
    pecas = {prop(i, "Name").text: i for i in pasta.findall("Item")}
    check(set(pecas) == set(KIT), "uma peça por chave")
    m = pecas["porta_quarto"]
    check(m.get("class") == "Model" and prop(m, "WorldPivotData") is not None and prop(m, "NeedsPivotMigration").text == "false", "Model com pivô gravado, sem migração do motor")
    partes = {prop(i, "Name").text: i for i in m.findall("Item")}
    f = partes["Folha__mogno"]
    check(f.get("class") == "MeshPart" and prop(f, "MeshId")[0].text == "rbxassetid://102", "malha certa")
    check([float(x.text) for x in prop(f, "size")] == [4.7, 8.35, 0.3] == [float(x.text) for x in prop(f, "InitialSize")], "tamanho nativo")
    check([float(prop(f, "CFrame").find(k).text) for k in "XYZ"] == [0, 4.2, 0.1], "posição em relação ao pivô")
    check(all(prop(f, k).text == v for k, v in (("Anchored", "true"), ("CanCollide", "false"), ("CanQuery", "false"), ("CanTouch", "false"), ("CastShadow", "true"), ("CollisionFidelity", "2"), ("RenderFidelity", "0"))), "sem colisão, com sombra")
    check(prop(f, "MaterialVariantSerialized").text == "FL_Mogno" and prop(f, "Material").text == "512", "material de reserva")
    s = f.findall("Item")
    check(len(s) == 1 and s[0].get("class") == "SurfaceAppearance" and prop(s[0], "NormalMap")[0].text == "rbxassetid://12" and prop(s[0], "AlphaMode").text == "0", "SurfaceAppearance dentro")
    cor = lambda i: [float(x.text) for x in prop(i.findall("Item")[0], "Color")]
    check(cor(f) == [1, 1, 1] and cor(partes["Batente__mogno__FF8000"]) == [1, 0.50196, 0], "terceiro pedaço do nome tinge a textura")
    v = pecas["guarda_roupa_b"].findall("Item")[0].findall("Item")[0]
    check(prop(v, "AlphaMode").text == "1", "vidro recorta pela transparência")
    check(not pecas["abajur"].findall("Item")[0].findall("Item"), "parte que acende não leva textura")
    tela = pecas["quadro_a"].findall("Item")[0].findall("Item")
    check(len(tela) == 1 and prop(tela[0], "ColorMap")[0].text == "rbxassetid://77" and not prop(tela[0], "NormalMap")[0].text, "a pintura do quadro vem na textura da peça")
    check(prop(pecas["quadro_b"].findall("Item")[0].findall("Item")[0], "ColorMap")[0].text == "rbxassetid://78", "quadro_b é outra pintura, não o estrago de quadro")
    # decalques: servidor de verdade não deixa script gravar relevo, então o molde já vem pronto no arquivo
    marcas = {prop(i, "Name").text: i for i in next(i for i in serv["ServerStorage"].findall("Item") if prop(i, "Name").text == "Marcas").findall("Item")}
    check(set(marcas) == {"mofo_canto_1", "sombra_canto"} and prop(marcas["mofo_canto_1"], "NormalMap")[0].text == "rbxassetid://32" and prop(marcas["mofo_canto_1"], "RoughnessMap")[0].text == "rbxassetid://33", "molde de decalque com relevo")
    # esqueleto dele: eixos do Blender (frente +Y) viram os do Roblox (frente -Z); giros das poses ficam no referencial do osso
    ossos = [{"nome": "HumanoidRootPart", "pai": None, "cabeca": [0, 0, 5], "cauda": [0, 0, 6], "matriz": [[1, 0, 0], [0, 0, -1], [0, 1, 0]]},
             {"nome": "Head", "pai": "HumanoidRootPart", "cabeca": [1, 2, 8], "cauda": [1, 2, 9.5], "matriz": [[1, 0, 0], [0, 0, -1], [0, 1, 0]]}]
    (d / "rig.json").write_text(json.dumps({"ossos": ossos})); (d / "poses.json").write_text(json.dumps({"parado": {"Head": {"r": [10, 0, 0], "t": [0, 0, 0]}, "HumanoidRootPart": {"r": [0, 0, 0], "t": [0, 0, 0]}}}))
    build.RIG_JSON, build.POSES_JSON = d / "rig.json", d / "poses.json"
    rig = build.gen_rig()
    check('nome = "HumanoidRootPart", pai = nil, cf = C(0, 5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)' in rig, "raiz em pé nos eixos do Roblox")
    check('nome = "Head", pai = "HumanoidRootPart", cf = C(1, 3, -2,' in rig, "osso filho no referencial do pai (2 à frente = -Z)")
    check("0, 0, 1), l = 1.5 }" in rig, "comprimento do osso (ponta do pé)")
    check("existe = true" in rig and "parado = { Head = { 10, 0, 0, 0, 0, 0 } }" in rig, "pose só com os ossos que se mexem")
    # sons: a gravação vale mais que o som próprio de mesmo nome
    (d / "pro.json").write_text(json.dumps({"porta": {"ids": [1, 2], "vol": 0.5, "alcance": 40, "laco": False, "uso": "x"}})); (d / "meus.json").write_text(json.dumps({"porta": {"vol": 1, "alcance": 1, "laco": False}, "passo": {"vol": 0.3, "alcance": 34, "laco": False}, "mudo": {"vol": 1, "alcance": 1, "laco": False}}))
    build.SONS_PRO, build.SONS_PROPRIOS = d / "pro.json", d / "meus.json"
    sons = build.gen_sons({"sons": {"porta": 9, "passo": 8}})
    check("porta = { ids = { 1, 2 }, vol = 0.5, alcance = 40, laco = false }" in sons, "gravação profissional vence")
    check("passo = { ids = { 8 }, vol = 0.3" in sons and "mudo = { ids = {  }" in sons.replace("{}", "{  }"), "som próprio entra quando falta gravação; sem id fica mudo")
    var = {prop(i, "Name").text: i for i in serv["MaterialService"].findall("Item")}
    check(set(var) == {"FL_Mogno", "FL_Vidro"} and prop(var["FL_Vidro"], "MaterialPattern").text == "1", "MaterialVariant de cada material")
    luz = serv["Lighting"]
    check([prop(luz, k).text for k in ("Technology", "LightingStyle", "PrioritizeLightingQuality")] == ["4", "0", "true"], "luz realista no arquivo do lugar")
    check(prop(serv["Workspace"], "StreamingEnabled").text == "true", "StreamingEnabled ligado")
    roots = rbxl.read_xml(xml)
    rbxl.fill_missing(roots)
    check(len(rbxl.write(roots, str(d / "x.rbxl"))) > 1000, "grava o binário")
    (d / "kit.json").write_text(json.dumps({"peca_inventada": []}))
    try:
        build.ler_kit_enviado()
        check(False, "chave fora do kit.md é recusada")
    except AssertionError:
        check(True, "chave fora do kit.md é recusada")
print(f"{n} checks, {falhas} falhas")
print("ALL OK" if not falhas else "FALHOU")
sys.exit(1 if falhas else 0)
