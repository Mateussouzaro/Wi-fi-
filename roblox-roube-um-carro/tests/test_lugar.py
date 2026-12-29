#!/usr/bin/env python3
"""Roube um Carro: checks the published file, place.rbxl (python3 build.py first). Size budget, Lighting.Technology =
Future, Workspace streaming, scripts == src/ (byte for byte), the 36 cars of the catalog, the 9 base mesh ids
(CarFormas.BASES == assets/modelos/ids.json), the map, the remotes and the UI modules. Adapted from
roblox-porto-solaris-novo/tests/test_lugar.py. Story: ROUBE-F

usage: python3 -I tests/test_lugar.py
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import rbxl  # noqa: E402

LIMITE_BYTES = 2_000_000
checks = falhas = 0


def check(cond, msg):
    global checks, falhas
    checks += 1
    if not cond:
        falhas += 1
        print("FALHOU", msg)


def caminho(i):
    p = []
    while i is not None:
        p.append(i.name)
        i = i.parent
    return "/".join(reversed(p))


def texto(v):
    v = v[1] if isinstance(v, tuple) else v
    return v.decode("utf-8") if isinstance(v, bytes) else str(v)


arq = ROOT / "place.rbxl"
tam = arq.stat().st_size
check(0 < tam < LIMITE_BYTES, f"place.rbxl tem {tam} bytes (limite {LIMITE_BYTES})")
roots, _ = rbxl.read(str(arq))
por = {r.cls: r for r in roots}
for s in ("Workspace", "Lighting", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "StarterGui", "SoundService"):
    check(s in por, f"o lugar tem {s}")

# Lighting e streaming (build.py; enums só pelo arquivo do lugar)
check(por["Lighting"].props.get("Technology") == ("token", 4), "Lighting.Technology = Future (4)")
ws = por["Workspace"].props
for k, v in (("StreamingEnabled", ("bool", True)), ("StreamOutBehavior", ("token", 2)), ("ModelStreamingBehavior", ("token", 2)),
             ("StreamingTargetRadius", ("int", 400)), ("StreamingMinRadius", ("int", 128))):
    check(ws.get(k) == v, f"Workspace.{k} = {v[1]} (é {ws.get(k)})")

# scripts == src/
scripts = {}
for r in roots:
    for d in r.walk():
        if d.cls in ("Script", "LocalScript", "ModuleScript"):
            scripts[caminho(d)] = (d.cls, texto(d.props.get("Source", ("string", b""))))
arquivos = {}
for f in (ROOT / "src").rglob("*.luau"):
    rel = f.relative_to(ROOT / "src")
    for suf, cls in ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript")):
        if rel.name.endswith(suf):
            arquivos["/".join(rel.parts[:-1] + (rel.name[: -len(suf)],))] = (cls, f.read_text(encoding="utf-8"))
            break
check(set(scripts) == set(arquivos), f"scripts do lugar == src/ (sobra {set(scripts) - set(arquivos)}, falta {set(arquivos) - set(scripts)})")
for k, (cls, fonte) in arquivos.items():
    check(scripts.get(k, ("", ""))[0] == cls, f"{k} é {cls}")
    check(scripts.get(k, ("", ""))[1] == fonte, f"{k}: fonte igual ao arquivo")

src = lambda k: scripts.get(k, ("", ""))[1]  # noqa: E731
# 36 carros, 9 categorias
cat = src("ReplicatedStorage/Shared/CarCatalog")
carros = re.findall(r'^\s*\{ "([a-z_]+)", "[^"]+", "([a-z]+)", rgb', cat, re.M)
check(len(carros) == 36 and len({c for c, _ in carros}) == 36, f"36 carros com id único (achei {len(carros)})")
check(len({k for _, k in carros}) == 9, "carros nas 9 categorias")
# 9 malhas base == assets/modelos/ids.json
formas = src("ServerStorage/Modules/CarFormas")
bases = dict(re.findall(r"^\s*([a-z]+) = \{ malha = (\d+),", formas, re.M))
ids = json.loads((ROOT / "assets/modelos/ids.json").read_text(encoding="utf-8"))
esperado = {k: str(v["assetId"]) for k, v in ids.items() if isinstance(v, dict) and "assetId" in v}
check(len(bases) == 9 and bases == esperado, f"CarFormas.BASES (9 malhas) == assets/modelos/ids.json ({bases} vs {esperado})")
# ROUBE-BONITO-MAPA: 8 malhas do cenário (assets/modelos/ids.json "cenario") -> Ids.cenario; luz Future no lugar
cen = {k: str(v["assetId"]) for k, v in ids.get("cenario", {}).items() if isinstance(v, dict)}
bloco = re.search(r"cenario = \{(.*?)\}", src("ReplicatedStorage/Shared/Ids"), re.S)
noIds = dict(re.findall(r"(\w+) = (\d+)", bloco.group(1))) if bloco else {}
check(len(cen) == 8 and noIds == cen and "0" not in cen.values(), f"Ids.cenario == assets/modelos/ids.json cenario ({noIds} vs {cen})")
luz = por["Lighting"]
filhos = {c.name: c for c in luz.children}
for cls, nome in (("Atmosphere", "RoubeAtmosfera"), ("BloomEffect", "RoubeBloom"), ("SunRaysEffect", "RoubeRaios"),
                  ("ColorCorrectionEffect", "RoubeCor"), ("DepthOfFieldEffect", "RoubeFoco")):
    check(nome in filhos and filhos[nome].cls == cls, f"Lighting/{nome} ({cls}) no lugar")
check("RoubeFoco" in filhos and filhos["RoubeFoco"].props.get("Enabled") == ("bool", False), "profundidade de campo desligada no lugar")
for k in ("ShadowSoftness", "EnvironmentDiffuseScale", "EnvironmentSpecularScale"):
    check(k in luz.props, f"Lighting.{k} gravado pelo build.py")
# mapa, remotos, interface
main = src("ServerScriptService/Main")
check("Boot.iniciar" in main, "Main.server chama Boot.iniciar")
boot = src("ServerStorage/Modules/Boot")
check("Remotes.criar(RS)" in boot, "Boot cria os remotos")
check("MapBuilder.essencial" in boot and "MapBuilder.decor" in boot, "Boot monta o mapa v2 (MapBuilder.essencial + decor)")
check("GarageBuilder.base" in src("ServerStorage/Modules/MapBuilder"), "MapBuilder v2 monta as bases")
check("GarageBuilder.build" in src("ServerStorage/Modules/MapBuilder"), "MapBuilder monta as garagens")
rem = src("ReplicatedStorage/Shared/Remotes")
for g in ("FUNCOES", "PEDIDOS", "EVENTOS"):
    check(re.search(r"Remotes\." + g + r" = \{", rem) is not None, f"Remotes.{g}")
for ui in ("App", "HUD", "Inventario", "MenuPrincipal", "Notificacoes", "RouboUI", "UpgradesUI", "Veiculos", "Chegada", "PortaSecreta"):
    check(f"StarterPlayer/StarterPlayerScripts/UI/{ui}" in scripts, f"UI/{ui} no lugar")
check(scripts.get("StarterPlayer/StarterPlayerScripts/Main", ("",))[0] == "LocalScript", "LocalScript Main do cliente")

print(f"{checks} checks, {falhas} falhas")
if falhas == 0:
    print("ALL OK")
sys.exit(1 if falhas else 0)
