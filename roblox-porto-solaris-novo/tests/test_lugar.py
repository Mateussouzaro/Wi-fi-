#!/usr/bin/env python3
"""Checks the published place file, place.rbxl (python3 build.py first): the game in it is exactly src/ and
assets/carros.xml, the Clearview City is in it without a single script, the Workspace settings are the game's plus
streaming, the Encontro's spot on the map is free, and an independent reader (the older rbxm.py of the first Porto
Solaris, when it is next to this project) reads the same file the same way. Part 7: the build-time cuts for phones
and consoles (tools/otimizar_mapa.py) changed only what they should, compared with assets/clearview.rbxl.

usage: python3 -I tests/test_lugar.py
"""
import math, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import rbxl  # noqa: E402

falhas = 0
checks = 0


def check(cond, msg):
    global falhas, checks
    checks += 1
    if not cond:
        falhas += 1
        print("FALHOU", msg)


def nome(i):
    return i.name


def caminho(i):
    p = []
    while i is not None:
        p.append(i.name)
        i = i.parent
    return "/".join(reversed(p))


roots, meta = rbxl.read(str(ROOT / "place.rbxl"))
por = {r.cls: r for r in roots}
for s in ("Workspace", "Lighting", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "StarterGui",
          "SoundService", "MaterialService"):
    check(s in por, f"o lugar tem {s}")
ws = por["Workspace"]

# 1. the game's scripts are exactly the files in src/
scripts = {}
for r in roots:
    for d in r.walk():
        if d.cls in ("Script", "LocalScript", "ModuleScript"):
            scripts[caminho(d)] = d
arquivos = {}
for f in (ROOT / "src").rglob("*.luau"):
    rel = f.relative_to(ROOT / "src")
    n = rel.name
    for suf, cls in ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript")):
        if n.endswith(suf):
            arquivos["/".join(rel.parts[:-1] + (n[: -len(suf)],))] = (cls, f.read_text(encoding="utf-8"))
            break
# botão ENTRAR (Story: BOTAO-ENTRAR): o "Enter" do CarAction passa pelo limite de pedidos (throttled) antes
boot = arquivos.get("ServerScriptService/Bootstrap", ("", ""))[1]
bloco = re.search(r"carAction\.OnServerEvent:Connect\(function\(player, action\)(.*?)\nend\)", boot, re.S)
corpo = bloco.group(1) if bloco else ""
LIM = "throttled(player, lastCarAction)"
check(LIM in corpo and 'action == "Enter"' in corpo and corpo.index(LIM) < corpo.index('action == "Enter"'),
      'CarAction: "Enter" (ENTRAR) depois do limite de pedidos, com a tabela própria do carro')
# BUGS-AUDITORIA: o CarAction tem o limite próprio (a loja e a vitrine não comem o ENTRAR) e o ENTRAR que falha avisa
check(re.search(r"local lastCarAction\b", boot) is not None and boot.count("lastCarAction[player] = nil") == 1,
      "CarAction com tabela de limite própria, limpa ao sair")
check(re.search(r"EntrarCarro\.entrar\(player, playerCars\[player\]\)", corpo) is not None
      and re.search(r"aviso:FireClient\(player, AVISO_ENTRAR\[motivo", corpo) is not None,
      "ENTRAR que não deu: recado ao jogador pelo motivo")
avisos = re.search(r"local AVISO_ENTRAR = \{(.*?)\n\}", boot, re.S)
for m in ("carro", "personagem", "dono", "distancia", "ocupado"):
    check(avisos is not None and re.search(r"\b" + m + r" = \"[^\"]+\"", avisos.group(1)) is not None, f"recado do ENTRAR para o motivo {m}")
# BUGS-AUDITORIA: o dinheiro de dirigir vem da distância que o carro andou no servidor, não da velocidade do cliente
din = re.search(r"-- ===== Dinheiro ao dirigir =====(.*?)-- ===== Entrada e saída", boot, re.S)
din = din.group(1) if din else ""
check(din != "" and "AssemblyLinearVelocity" not in din and "Velocity" not in din, "dinheiro de dirigir não usa a velocidade do cliente")
check("seat.Position" in din and re.search(r"Vector3\.new\([^)]*\.X[^)]*, 0, [^)]*\.Z", din) is not None,
      "dinheiro de dirigir: distância horizontal medida no servidor")
check("MAX_PER_SECOND" in din and "math.min(" in din and "Robux.ganhar(player, whole)" in din, "dinheiro de dirigir com teto, pelo Robux.ganhar (dobro)")
check(len(scripts) == len(arquivos), f"{len(scripts)} scripts no lugar, {len(arquivos)} arquivos em src/")
for k, (cls, code) in arquivos.items():
    d = scripts.get(k)
    check(d is not None and d.cls == cls, f"{k} está no lugar como {cls}")
    if d is not None:
        check(d.props["Source"][1].decode("utf-8") == code, f"{k}: o código no lugar é o do arquivo")
        if cls != "ModuleScript":
            check(d.props.get("Disabled", ("bool", True))[1] is False, f"{k} está ligado")

# 2. the map: big, inside Workspace.Clearview, with no code and nothing that only code used
cv = [c for c in ws.children if c.cls == "Folder" and c.name == "Clearview"]
check(len(cv) == 1, "Workspace.Clearview existe uma vez")
BP = {"Part", "MeshPart", "UnionOperation", "IntersectOperation", "WedgePart", "CornerWedgePart", "TrussPart", "Seat", "VehicleSeat"}
n_partes = 0
proibidas = {"Script", "LocalScript", "ModuleScript", "RemoteEvent", "RemoteFunction", "BindableEvent", "BindableFunction",
             "ClickDetector", "ProximityPrompt", "ScreenGui", "Camera"}
achadas = []
soltas = 0
for d in cv[0].walk() if cv else []:
    if d.cls in BP:
        n_partes += 1
        if not d.props.get("Anchored", ("bool", False))[1]:
            soltas += 1
    if d.cls in proibidas:
        achadas.append(caminho(d))
    if d.cls == "VehicleSeat":
        check(d.props["Disabled"][1] is True, f"{caminho(d)}: o assento do carro estacionado não dirige")
check(n_partes > 100000, f"a cidade tem {n_partes} peças")
check(not achadas, f"nada de código no mapa: {achadas[:5]}")
check(soltas == 0, f"todas as peças do mapa ancoradas ({soltas} soltas)")
fora = [caminho(d) for d in ws.walk() if d.cls in ("Script", "LocalScript", "ModuleScript")]
check(not fora, f"nenhum script no Workspace: {fora[:5]}")

# 3. Workspace: the game's settings plus streaming; Lighting and materials from the map
p = ws.props
check(p.get("StreamingEnabled") == ("bool", True), "streaming ligado")
check(p.get("StreamingMinRadius") == ("int", 300), f"raio mínimo de streaming 300, o da v34 ({p.get('StreamingMinRadius')})")
check(p.get("StreamingTargetRadius") == ("int", 1024), f"raio de streaming 1024, o da v34 ({p.get('StreamingTargetRadius')})")
check(p.get("StreamingIntegrityMode") == ("token", 2), "espera o chão chegar (MinimumRadiusPause)")
check("StreamOutBehavior" not in p, f"StreamOutBehavior no padrão, como na v34 ({p.get('StreamOutBehavior')})")
check("ModelStreamingBehavior" not in p, f"ModelStreamingBehavior no padrão, como na v34 ({p.get('ModelStreamingBehavior')})")
check(abs(p["Gravity"][1] - 196.2) < 1e-3, "gravidade do jogo")
check("AuthorityMode" not in p and "SignalBehavior2" not in p, "o resto do Workspace como era (sem as configurações do mapa)")
lig = por["Lighting"]
check(lig.props.get("Technology") == ("token", 4), "a luz do mapa (Future)")
check(lig.props.get("PrioritizeLightingQuality") == ("bool", False), "PrioritizeLightingQuality desligado")
check(any(c.cls == "Sky" for c in lig.children), "o céu do mapa")
check(sum(1 for d in por["MaterialService"].walk() if d.cls == "MaterialVariant") >= 15, "os materiais das ruas do mapa")

# 4. the cars of the game (ReplicatedStorage.CarModels) are as in assets/carros.xml
xml = (ROOT / "assets" / "carros.xml").read_text(encoding="utf-8")
car_xml = rbxl.read_xml("<roblox>" + xml + "</roblox>")
cm = [c for c in por["ReplicatedStorage"].children if c.name == "CarModels"]
check(len(cm) == 1, "ReplicatedStorage.CarModels existe")


def igual(a, b):
    if isinstance(a, float) and isinstance(b, float) and math.isnan(a) and math.isnan(b):
        return True
    if isinstance(a, float) or isinstance(b, float):
        return math.isclose(a, b, rel_tol=1e-6, abs_tol=1e-5)
    if isinstance(a, (tuple, list)) and isinstance(b, (tuple, list)):
        return len(a) == len(b) and all(igual(x, y) for x, y in zip(a, b))
    return a == b


if cm:
    lugar = list(rbxl.walk_all(cm[0].children))
    orig = list(rbxl.walk_all(car_xml))
    check(len(lugar) == len(orig), f"{len(lugar)} peças dos carros no lugar, {len(orig)} no xml")
    dif = 0
    precise = 0
    for a, b in zip(orig, lugar):
        if a.cls != b.cls:
            dif += 1
            continue
        for k, (kind, v) in a.props.items():
            kb, vb = b.props.get(k, (None, None))
            if kind == "Ref":
                continue
            if k == "RenderFidelity":  # the one change (part 7): Precise (1) -> Automatic (0), the rest as it was
                precise += vb == 1
                if (kb, vb) != (kind, 0 if v == 1 else v):
                    dif += 1
                continue
            if kb != kind or not igual(v, vb):
                dif += 1
                if dif < 5:
                    print("   diferente:", a.cls, a.name, k, repr(v)[:60], repr(vb)[:60])
    check(dif == 0, f"os carros iguais ao xml ({dif} diferenças)")
    check(precise == 0, f"nenhuma peça dos carros com RenderFidelity Precise ({precise})")

# 5. the Encontro's square on the map is free (only the flat lot under it): 170 x 170 lot, signs up to 24 high
sys.path.insert(0, str(ROOT / "src"))
cx, cy, cz = 500.0, 421.831, 6240.0  # MapBuilder.CLEARVIEW_MEET
mb = (ROOT / "src/ServerStorage/Modules/MapBuilder.luau").read_text(encoding="utf-8")
check("MapBuilder.CLEARVIEW_MEET = Vector3.new(500, 421.831, 6240)" in mb, "o Encontro no lugar medido")
dentro = []
for d in cv[0].walk() if cv else []:
    if d.cls not in BP or "CFrame" not in d.props:
        continue
    cf, s = d.props["CFrame"][1], d.props["size"][1]
    R = [cf[3:6], cf[6:9], cf[9:12]]
    ext = [sum(abs(R[i][j]) * s[j] / 2 for j in range(3)) for i in range(3)]
    lo = [cf[i] - ext[i] for i in range(3)]
    hi = [cf[i] + ext[i] for i in range(3)]
    if hi[0] > cx - 95 and lo[0] < cx + 95 and hi[2] > cz - 95 and lo[2] < cz + 95 and hi[1] > cy + 0.01 and lo[1] < cy + 30:
        dentro.append((caminho(d), [round(x, 1) for x in lo], [round(x, 1) for x in hi]))
check(not dentro, f"nada do mapa em cima do Encontro: {dentro[:3]}")

# 6. an independent reader agrees (the first Porto Solaris' rbxm.py, written separately)
velho = ROOT.parent / "roblox-porto-solaris" / "tools" / "rbxm.py"
if velho.exists():
    sys.path.insert(0, str(velho.parent))
    import rbxm  # noqa: E402

    vr, vi = rbxm.parse(str(ROOT / "place.rbxl"))
    check(len(vi) == sum(1 for _ in rbxl.walk_all(roots)), f"o leitor independente vê {len(vi)} instâncias")
    def vcaminho(i):
        p = []
        while i is not None:
            n = i.name
            p.append(n.decode() if isinstance(n, bytes) else n)
            i = i.parent
        return "/".join(reversed(p))

    fontes = {vcaminho(i): i.props["Source"][1] for i in vi.values() if i.cls in ("Script", "LocalScript", "ModuleScript")}
    for k, (cls, code) in arquivos.items():
        v = fontes.get(k)
        check(v is not None and (v.decode("utf-8") if isinstance(v, bytes) else v) == code, f"o leitor independente lê {k}")
else:
    print("(sem o leitor independente ao lado: parte 6 pulada)")

# 7. the build-time cuts (tools/otimizar_mapa.py): the map is assets/clearview.rbxl with only these changes:
#    lights Shadows true -> false; RenderFidelity Precise (1) -> Automatic (0); CastShadow true -> false on parts
#    whose largest side is under 4 studs or with Transparency >= 0.3; SurfaceGui MaxDistance 0 or > 150 -> 150.
#    Nothing added, nothing removed, every other property as it was.
LUZES = {"PointLight", "SpotLight", "SurfaceLight"}
LADO, TRANSP, DIST = 4.0, 0.3, 150.0
fonte, _ = rbxl.read(str(ROOT / "assets" / "clearview.rbxl"))
fws = next(r for r in fonte if r.cls == "Workspace")
fcv = next(c for c in fws.children if c.cls == "Folder" and c.name == "Clearview")
a_lista, b_lista = list(fcv.walk()), list(cv[0].walk()) if cv else []
check(len(a_lista) == len(b_lista), f"o mapa tem as mesmas {len(a_lista)} instâncias do assets/clearview.rbxl ({len(b_lista)})")
c = {k: 0 for k in ("luzes", "luzes ligadas", "luzes com sombra", "Precise", "sombra pequena/transparente", "sombra grande antes",
                     "sombra grande depois", "SurfaceGuis", "SurfaceGui sem limite", "classe diferente", "outra mudança")}
outras = []
for a, b in zip(a_lista, b_lista):
    if a.cls != b.cls:
        c["classe diferente"] += 1
        continue
    pa, pb = a.props, b.props
    pequena = "CastShadow" in pb and "size" in pb and (max(pb["size"][1]) < LADO or pb.get("Transparency", ("float", 0))[1] >= TRANSP)
    for k, va in pa.items():
        vb = pb.get(k)
        if va == vb or (vb is not None and va[0] == vb[0] and va[0] != "Ref" and igual(va[1], vb[1])):
            continue
        if va[0] == "Ref" and vb is not None and vb[0] == "Ref":
            continue  # references point at the new tree's own instances
        ok = ((k == "Shadows" and b.cls in LUZES and va == ("bool", True) and vb == ("bool", False))
              or (k == "RenderFidelity" and va == ("token", 1) and vb == ("token", 0))
              or (k == "CastShadow" and pequena and va == ("bool", True) and vb == ("bool", False))
              or (k == "MaxDistance" and b.cls == "SurfaceGui" and (va[1] == 0 or va[1] > DIST) and vb == ("float", DIST)))
        if not ok:
            c["outra mudança"] += 1
            if len(outras) < 5:
                outras.append((caminho(b), k, repr(va)[:40], repr(vb)[:40]))
    if b.cls in LUZES:
        c["luzes"] += 1
        c["luzes ligadas"] += pb.get("Enabled") == ("bool", True)
        c["luzes com sombra"] += pb.get("Shadows") == ("bool", True)
    if pb.get("RenderFidelity") == ("token", 1):
        c["Precise"] += 1
    if "CastShadow" in pb and "size" in pb:
        if pequena:
            c["sombra pequena/transparente"] += pb["CastShadow"] == ("bool", True)
        else:
            c["sombra grande antes"] += pa.get("CastShadow") == ("bool", True)
            c["sombra grande depois"] += pb["CastShadow"] == ("bool", True)
    if b.cls == "SurfaceGui":
        c["SurfaceGuis"] += 1
        md = pb["MaxDistance"][1]
        c["SurfaceGui sem limite"] += md == 0 or md > DIST
check(c["classe diferente"] == 0, f"as instâncias do mapa na mesma ordem e classe ({c['classe diferente']} diferentes)")
check(c["outra mudança"] == 0, f"só as propriedades da otimização mudaram ({c['outra mudança']} outras: {outras})")
print("   mapa:", c)
check(c["luzes"] == sum(1 for d in a_lista if d.cls in LUZES) and c["luzes"] > 1000, f"todas as {c['luzes']} luzes do mapa continuam lá")
check(c["luzes ligadas"] == sum(1 for d in a_lista if d.cls in LUZES and d.props.get("Enabled") == ("bool", True)),
      f"as {c['luzes ligadas']} luzes ligadas continuam ligadas")
check(c["luzes com sombra"] == 0, f"nenhuma luz do mapa faz sombra ({c['luzes com sombra']})")
check(c["Precise"] == 0, f"nenhuma MeshPart/união do mapa com RenderFidelity Precise ({c['Precise']})")
check(c["sombra pequena/transparente"] == 0, f"peças pequenas (< 4 studs) e transparentes (>= 0.3) sem sombra ({c['sombra pequena/transparente']})")
check(c["sombra grande depois"] == c["sombra grande antes"] > 10000,
      f"prédios e peças grandes com a sombra de antes ({c['sombra grande depois']} de {c['sombra grande antes']})")
check(c["SurfaceGuis"] > 700 and c["SurfaceGui sem limite"] == 0, f"SurfaceGuis do mapa até 150 studs ({c['SurfaceGui sem limite']} de {c['SurfaceGuis']} sem limite)")

print(f"lugar: {checks} checks, {falhas} falhas")
print("ALL OK" if falhas == 0 else "FALHOU")
sys.exit(1 if falhas else 0)
