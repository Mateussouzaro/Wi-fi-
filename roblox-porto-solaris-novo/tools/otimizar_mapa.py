#!/usr/bin/env python3
"""Build-time cost cuts for phones and consoles on the Clearview City map and the car templates (called by
build.py, after the map has been joined to the game and before the place is written). Only properties change:
no instance is added or removed, and every light of the map stays where it was, on or off as it was.

What it changes, and why:
  * Lights of the map (PointLight, SpotLight, SurfaceLight): Shadows = false. With Future lighting every
    shadow-casting light renders a shadow map; downtown had up to 302 of them within 1024 studs.
  * Lighting.PrioritizeLightingQuality = false: lets Roblox lower the lighting work on weak devices.
    Technology stays as the map had it (Future); choosing a tier at runtime is not done here.
  * RenderFidelity Precise -> Automatic on the map's MeshParts and unions and on the car templates in
    ReplicatedStorage.CarModels: Automatic uses the engine's distance LODs, Precise always draws the full mesh.
    Parts already on Automatic or Performance are left as they are (Performance is cheaper than Automatic).
  * CastShadow = false on the map's small parts (largest side under SOMBRA_LADO_MAX studs) and see-through
    parts (Transparency >= SOMBRA_TRANSPARENCIA_MIN). Buildings and big opaque props keep their shadows.
  * SurfaceGui.MaxDistance = SURFACEGUI_DISTANCIA on the map's SurfaceGuis that had 0 (no limit) or more.

RenderFidelity, CastShadow-by-size and Shadows on map lights are set here and not by a script because
RenderFidelity cannot be written at runtime, and doing the rest at build time costs nothing on the device.

Usage (from build.py):
    import otimizar_mapa
    linhas = otimizar_mapa.otimizar(roots)        # roots: the place's services, as rbxl.read/read_xml give
    for nome, antes, depois in linhas:
        print(f"  {nome}: {antes} -> {depois}")

Not thread-safe: it mutates the given instance trees in place.
"""
import collections

# Tuning knobs (studs, 0..1, studs).
SOMBRA_LADO_MAX = 4.0  # a part whose largest side is under this casts no shadow
SOMBRA_TRANSPARENCIA_MIN = 0.3  # a part at least this see-through casts no shadow
SURFACEGUI_DISTANCIA = 150.0  # map SurfaceGuis stop drawing beyond this distance

MAPA = "Clearview"  # the Workspace folder with the map (tools/limpar_mapa.py)
CARROS = "CarModels"  # ReplicatedStorage folder with the car templates (build.py)
LUZES = {"PointLight", "SpotLight", "SurfaceLight"}
UNIOES = {"UnionOperation", "IntersectOperation", "NegateOperation"}
# Enum.RenderFidelity: Automatic = 0, Precise = 1, Performance = 2
AUTOMATIC, PRECISE = 0, 1


def _bool(i, k):
    return bool(i.props.get(k, ("bool", False))[1])


def sombra_desnecessaria(parte):
    """True when a part of the map should not cast a shadow: small (largest side under SOMBRA_LADO_MAX) or
    see-through (Transparency >= SOMBRA_TRANSPARENCIA_MIN). The part needs "size"; Transparency defaults to 0.

    >>> sombra_desnecessaria(rbxl.Inst("Part", {"size": ("Vector3", (1, 2, 3.9))}))
    True
    """
    s = parte.props["size"][1]
    t = parte.props.get("Transparency", ("float", 0.0))[1]
    return max(s) < SOMBRA_LADO_MAX or t >= SOMBRA_TRANSPARENCIA_MIN


def contar(roots):
    """The counts that otimizar changes, as {name: number} (also used for the before/after table)."""
    by = {r.cls: r for r in roots}
    c = collections.Counter()
    lig = by.get("Lighting")
    c["Lighting.PrioritizeLightingQuality"] = int(_bool(lig, "PrioritizeLightingQuality")) if lig else 0
    ws = by.get("Workspace")
    mapa = next((x for x in ws.children if x.cls == "Folder" and x.name == MAPA), None) if ws else None
    for d in mapa.walk() if mapa else ():
        p = d.props
        if d.cls in LUZES:
            c["luzes do mapa"] += 1
            c["luzes do mapa ligadas"] += _bool(d, "Enabled")
            c["luzes do mapa com sombra"] += _bool(d, "Shadows")
            c["luzes do mapa ligadas com sombra"] += _bool(d, "Enabled") and _bool(d, "Shadows")
        if p.get("RenderFidelity", ("token", None))[1] == PRECISE:
            c["MeshParts do mapa Precise" if d.cls == "MeshPart" else "uniões do mapa Precise" if d.cls in UNIOES
              else "outras peças do mapa Precise"] += 1
        if "CastShadow" in p and "size" in p:
            c["peças do mapa"] += 1
            if _bool(d, "CastShadow"):
                c["peças do mapa com CastShadow"] += 1
                c["peças pequenas ou transparentes com CastShadow"] += sombra_desnecessaria(d)
        if d.cls == "SurfaceGui":
            md = p.get("MaxDistance", ("float", 0.0))[1]
            c["SurfaceGuis do mapa"] += 1
            c[f"SurfaceGuis do mapa sem limite ou acima de {SURFACEGUI_DISTANCIA:g}"] += md == 0 or md > SURFACEGUI_DISTANCIA
    rs = by.get("ReplicatedStorage")
    carros = next((x for x in rs.children if x.name == CARROS), None) if rs else None
    for d in carros.walk() if carros else ():
        if d.props.get("RenderFidelity", ("token", None))[1] == PRECISE:
            c["peças dos carros (CarModels) Precise"] += 1
    return c


def otimizar(roots):
    """Applies the changes above to the place in roots (in place). Returns [(name, before, after)] for every
    count in contar(), in a stable order, for the build output."""
    antes = contar(roots)
    by = {r.cls: r for r in roots}
    if "Lighting" in by:
        by["Lighting"].props["PrioritizeLightingQuality"] = ("bool", False)
    ws = by.get("Workspace")
    mapa = next((x for x in ws.children if x.cls == "Folder" and x.name == MAPA), None) if ws else None
    for d in mapa.walk() if mapa else ():
        p = d.props
        if d.cls in LUZES and "Shadows" in p:
            p["Shadows"] = ("bool", False)
        if p.get("RenderFidelity", ("token", None))[1] == PRECISE:
            p["RenderFidelity"] = ("token", AUTOMATIC)
        if "CastShadow" in p and "size" in p and _bool(d, "CastShadow") and sombra_desnecessaria(d):
            p["CastShadow"] = ("bool", False)
        if d.cls == "SurfaceGui":
            md = p.get("MaxDistance", ("float", 0.0))[1]
            if md == 0 or md > SURFACEGUI_DISTANCIA:
                p["MaxDistance"] = ("float", SURFACEGUI_DISTANCIA)
    rs = by.get("ReplicatedStorage")
    carros = next((x for x in rs.children if x.name == CARROS), None) if rs else None
    for d in carros.walk() if carros else ():
        if d.props.get("RenderFidelity", ("token", None))[1] == PRECISE:
            d.props["RenderFidelity"] = ("token", AUTOMATIC)
    depois = contar(roots)
    return [(k, antes.get(k, 0), depois.get(k, 0)) for k in sorted(set(antes) | set(depois))]
