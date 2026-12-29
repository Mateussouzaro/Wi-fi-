#!/usr/bin/env python3
"""Turns the owner's Clearview City place (.rbxl from the Creator Store) into assets/clearview.rbxl: only what the
map looks like, ready for build.py to put into the game.

Kept: the Workspace content (in a folder "Clearview"), the Lighting look (sky, atmosphere, effects and the Lighting
settings) and the MaterialService road materials.

Taken out, because nothing in the map may run code in this game (the file had 1,481 scripts; one of them,
the A-Chassis of a police car, loads code from the internet with InsertService):
  * every Script, LocalScript and ModuleScript, with everything inside them;
  * what only scripts used: RemoteEvent/RemoteFunction/Bindable*, ClickDetector, ProximityPrompt (would show a
    button that does nothing), ScreenGui (police-car HUDs), sounds that were not already playing on their own,
    and the saved editor Camera.
Changed: every part is anchored (the doors, cars and hospital beds were held together by those scripts), and
the police cars' VehicleSeats are disabled (an anchored car cannot drive, and our DriveController only binds
to our own cars anyway).

Writes a report of what was removed. Usage: python3 -I tools/limpar_mapa.py <map.rbxl> [assets/clearview.rbxl]
"""
import collections, pathlib, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import rbxl  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
FOLDER = "Clearview"

CODE = {"Script", "LocalScript", "ModuleScript"}
ONLY_FOR_SCRIPTS = {"RemoteEvent", "RemoteFunction", "BindableEvent", "BindableFunction", "UnreliableRemoteEvent",
                    "ClickDetector", "ProximityPrompt", "ScreenGui", "Camera"}
BASEPARTS = {"Part", "MeshPart", "UnionOperation", "IntersectOperation", "NegateOperation", "WedgePart",
             "CornerWedgePart", "TrussPart", "Seat", "VehicleSeat", "SpawnLocation"}
KEEP_SERVICES = ("Workspace", "Lighting", "MaterialService")


def limpar(roots):
    """Cleans the map in place; returns (new roots, report Counter)."""
    rel = collections.Counter()
    by_cls = {r.cls: r for r in roots}
    for s in KEEP_SERVICES:
        if s not in by_cls:
            raise SystemExit(f"o arquivo não tem {s}: não parece um lugar do Roblox")
    ws, lighting, materials = by_cls["Workspace"], by_cls["Lighting"], by_cls["MaterialService"]

    # 1. code and what only code used (a removed instance goes with everything inside it)
    def sai(d):
        return d.cls in CODE or d.cls in ONLY_FOR_SCRIPTS or (d.cls == "Sound" and not d.props.get("Playing", ("bool", False))[1])

    def varrer(i):
        for c in list(i.children):
            if sai(c):
                rel["removido " + c.cls] += 1
                rel["removido junto (dentro de um desses)"] += sum(1 for _ in c.walk()) - 1
                c.remove()
            else:
                varrer(c)

    for svc in (ws, lighting, materials):
        varrer(svc)

    # 2. what is left: no code anywhere
    for svc in (ws, lighting, materials):
        for d in svc.walk():
            assert d.cls not in CODE, d.name
            src = d.props.get("Source")
            assert src is None, (d.cls, d.name)

    # 3. anchored parts, seats of the parked cars switched off
    for d in ws.walk():
        if d.cls in BASEPARTS:
            if not d.props.get("Anchored", ("bool", False))[1]:
                rel["ancorada"] += 1
            d.props["Anchored"] = ("bool", True)
        if d.cls == "VehicleSeat":
            d.props["Disabled"] = ("bool", True)
            rel["VehicleSeat desligado"] += 1

    # 4. the map content in one folder (Terrain stays where Roblox wants it)
    folder = rbxl.Inst("Folder", {"Name": ("string", FOLDER.encode())})
    terrain = None
    for c in list(ws.children):
        c.remove()
        if c.cls == "Terrain":
            terrain = c
        else:
            folder.add(c)
    new_ws = rbxl.Inst("Workspace", {"Name": ("string", b"Workspace")})  # the game decides the Workspace settings
    if terrain is not None:
        new_ws.add(terrain)
    new_ws.add(folder)
    return [new_ws, lighting, materials], rel


def main():
    src = sys.argv[1]
    dst = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "assets" / "clearview.rbxl"
    roots, _ = rbxl.read(src)
    antes = collections.Counter(d.cls for d in rbxl.walk_all(roots))
    roots = [r for r in roots if r.cls in KEEP_SERVICES]
    novos, rel = limpar(roots)
    depois = collections.Counter(d.cls for d in rbxl.walk_all(novos))
    rbxl.fill_missing(novos, lambda cls, p, n, v: print(f"  {cls}.{p} completado em {n}: {v[1]!r}"))
    data = rbxl.write(novos, str(dst))
    print(f"{dst}: {len(data) / 1e6:.1f} MB, {sum(depois.values())} instâncias (o arquivo tinha {sum(antes.values())})")
    for k, v in sorted(rel.items()):
        print(f"  {k}: {v}")
    print("  scripts que sobraram:", sum(depois[c] for c in CODE))


if __name__ == "__main__":
    main()
