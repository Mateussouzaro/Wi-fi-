#!/usr/bin/env python3
"""Checks the published place file, place.rbxl (python3 build.py first): the game in it is exactly src/ and
assets/carros.xml, the Clearview City is in it without a single script, the Workspace settings are the game's plus
streaming, the Encontro's spot on the map is free, and an independent reader (the older rbxm.py of the first Porto
Solaris, when it is next to this project) reads the same file the same way.

usage: python3 -I tests/test_lugar.py
"""
import math, pathlib, sys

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
check(p.get("StreamingMinRadius") == ("int", 300), "raio mínimo de streaming 300")
check(p.get("StreamingTargetRadius") == ("int", 1024), "raio de streaming 1024")
check(p.get("StreamingIntegrityMode") == ("token", 2), "espera o chão chegar (MinimumRadiusPause)")
check(abs(p["Gravity"][1] - 196.2) < 1e-3, "gravidade do jogo")
check("AuthorityMode" not in p and "SignalBehavior2" not in p, "o resto do Workspace como era (sem as configurações do mapa)")
lig = por["Lighting"]
check(lig.props.get("Technology") == ("token", 4), "a luz do mapa (Future)")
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
    for a, b in zip(orig, lugar):
        if a.cls != b.cls:
            dif += 1
            continue
        for k, (kind, v) in a.props.items():
            kb, vb = b.props.get(k, (None, None))
            if kind == "Ref":
                continue
            if kb != kind or not igual(v, vb):
                dif += 1
                if dif < 5:
                    print("   diferente:", a.cls, a.name, k, repr(v)[:60], repr(vb)[:60])
    check(dif == 0, f"os carros iguais ao xml ({dif} diferenças)")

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

print(f"lugar: {checks} checks, {falhas} falhas")
print("ALL OK" if falhas == 0 else "FALHOU")
sys.exit(1 if falhas else 0)
