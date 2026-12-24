#!/usr/bin/env python3
"""Turns the owner's car pack (already cleaned into ../roblox-porto-solaris/assets/cars.xml: every script that
could be a backdoor removed) into LOOKS-ONLY car models for this game, plus the numbers the game needs to put its
own physics under them.

For each car:
  * every visible part of Body and Misc (body panels, glass, lights, doors, steering wheel, interior) goes into
    the model with its meshes, SurfaceAppearances, Textures and Decals; scripts, GUIs, sounds, values, welds,
    motors and lights are dropped;
  * the wheel meshes go into "Roda_FL" ... (they spin with the physics wheel) and "Fixo_FL" ... (brake callipers
    and suspension arms: they do not spin);
  * all parts are anchored, never collide, never touch, never block raycasts (the game adds its own invisible
    chassis, wheels and hull: src/ServerStorage/Modules/CarBuilder.luau);
  * positions are moved so that the origin is the centre between the four wheels, at wheel-centre height, front = -Z.

Writes:
  assets/carros.xml                               the models (build.py puts them in ReplicatedStorage.CarModels)
  src/ReplicatedStorage/Shared/CarGeometry.luau   wheel centres and radii, driver's seat, hull box, size

usage: python3 tools/extrair_carros.py ../roblox-porto-solaris/assets/cars.xml
"""
import math, pathlib, sys
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parents[1]
BASEPARTS = {"Part", "MeshPart", "UnionOperation", "WedgePart", "CornerWedgePart", "TrussPart"}
LOOKS = {"SpecialMesh", "BlockMesh", "CylinderMesh", "SurfaceAppearance", "Texture", "Decal"}
SPIN = "Parts"  # the A-Chassis wheel folder that turns with the wheel
FIXED = {"Fixed", "WheelFixed", "SuspensionFixed", "SuspensionGeometry"}
WHEELS = ("FL", "FR", "RL", "RR")


def props(it):
    return {c.get("name"): c for c in it.find("Properties")}


def name(it):
    e = props(it).get("Name")
    return (e.text or "") if e is not None else ""


def kids(it):
    return it.findall("Item")


def cframe(it):
    e = props(it).get("CFrame")
    return [float(e.find(k).text) for k in ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")]


def size(it):
    p = props(it)
    e = p.get("size") if p.get("size") is not None else p.get("Size")
    return [float(e.find(k).text) for k in "XYZ"]


def transparency(it):
    e = props(it).get("Transparency")
    return float(e.text) if e is not None else 0.0


def set_prop(it, kind, pname, text):
    pr = it.find("Properties")
    for c in pr:
        if c.get("name") == pname:
            pr.remove(c)
    e = ET.SubElement(pr, kind, {"name": pname})
    e.text = text


def move(it, o):
    """CFrame relative to the car origin o (no rotation: every car of the pack faces -Z)"""
    e = props(it)["CFrame"]
    for k, v in zip("XYZ", o):
        e.find(k).text = repr(float(e.find(k).text) - v)


def walk(it):
    for k in kids(it):
        yield k
        yield from walk(k)


def half_extent(c, s):
    """half size of a rotated box along the world X, Y, Z axes"""
    r = [c[3:6], c[6:9], c[9:12]]
    return [0.5 * sum(abs(r[i][j]) * s[j] for j in range(3)) for i in range(3)]


ref = iter(range(1, 10 ** 7))


def fresh(it):
    """new referents (the pack's ones collide between cars) and no Ref properties left"""
    it.set("referent", f"RBXC{next(ref):028X}")
    pr = it.find("Properties")
    for c in list(pr):
        if c.tag == "Ref":
            pr.remove(c)
    for k in kids(it):
        fresh(k)


def look_part(it, o):
    """a copy of a BasePart with only its looks, ready for the template"""
    p = ET.fromstring(ET.tostring(it))
    for k in list(kids(p)):
        if k.get("class") not in LOOKS:
            p.remove(k)
    move(p, o)
    for b, v in (("Anchored", "true"), ("CanCollide", "false"), ("CanTouch", "false"), ("CanQuery", "false"), ("Massless", "true"), ("Locked", "true")):
        set_prop(p, "bool", b, v)
    fresh(p)
    return p


def model(nm, children):
    m = ET.Element("Item", {"class": "Model", "referent": f"RBXC{next(ref):028X}"})
    pr = ET.SubElement(m, "Properties")
    e = ET.SubElement(pr, "string", {"name": "Name"})
    e.text = nm
    for c in children:
        m.append(c)
    return m


def main(pack):
    src = pathlib.Path(pack).read_text(encoding="utf-8")
    root = ET.fromstring("<r>" + src + "</r>")
    out, geo = [], []
    for car in kids(root):
        nm = name(car)
        parts = {name(k): k for k in kids(car)}
        wheels = {name(w): w for w in kids(parts["Wheels"])}
        seat = parts["DriveSeat"]
        wc = {t: cframe(wheels[t])[:3] for t in WHEELS}
        o = [sum(wc[t][i] for t in WHEELS) / 4 for i in range(3)]
        sc = cframe(seat)
        assert abs(sc[11] - 1) < 0.05 and abs(sc[3] - 1) < 0.01, (nm, "seat not facing -Z")
        assert wc["FL"][2] < wc["RL"][2] and wc["FL"][0] < wc["FR"][0], (nm, "wheels not in the usual places")

        body, lo, hi, dropped = [], [1e9] * 3, [-1e9] * 3, 0
        for grp in ("Body", "Misc"):
            for d in walk(parts[grp]):
                if d.get("class") not in BASEPARTS:
                    continue
                if transparency(d) > 0.98:
                    dropped += 1
                    continue
                body.append(look_part(d, o))
                c, s = cframe(d), size(d)
                h = half_extent(c, s)
                for i in range(3):
                    lo[i] = min(lo[i], c[i] - h[i] - o[i])
                    hi[i] = max(hi[i], c[i] + h[i] - o[i])
        wheel_models, wgeo = [], {}
        for t in WHEELS:
            w = wheels[t]
            spin, fixed = [], []
            for k in kids(w):
                if name(k) == SPIN or name(k) in FIXED:
                    dest = spin if name(k) == SPIN else fixed
                    for d in [k] + list(walk(k)):
                        if d.get("class") in BASEPARTS and transparency(d) <= 0.98:
                            dest.append(look_part(d, o))
            s = size(w)
            wgeo[t] = ([wc[t][i] - o[i] for i in range(3)], max(s) / 2)
            wheel_models += [model("Roda_" + t, spin), model("Fixo_" + t, fixed)]
            assert spin, (nm, t, "no wheel meshes")
        out.append(model(nm, [model("Carroceria", body)] + wheel_models))

        r = sum(v[1] for v in wgeo.values()) / 4
        rel_seat = [sc[i] - o[i] for i in range(3)] + sc[3:]
        geo.append((nm, wgeo, rel_seat, size(seat), lo, hi, r))
        print(f"ok {nm:20s} parts {len(body):4d} (+{dropped} invisible dropped)  wheels r={r:.2f}  "
              f"track {wgeo['FR'][0][0] - wgeo['FL'][0][0]:.2f}  base {wgeo['RL'][0][2] - wgeo['FL'][0][2]:.2f}  "
              f"size {hi[0] - lo[0]:.1f} x {hi[1] - lo[1]:.1f} x {hi[2] - lo[2]:.1f}")

    xml = "".join(ET.tostring(m, encoding="unicode") for m in out)
    (ROOT / "assets").mkdir(exist_ok=True)
    (ROOT / "assets/carros.xml").write_text(xml, encoding="utf-8")
    print("assets/carros.xml", len(xml), "bytes")

    f = lambda v: "%.3f" % v
    vec = lambda v: "Vector3.new(" + ", ".join(f(x) for x in v) + ")"
    lines = [
        "-- GENERATED by tools/extrair_carros.py from the owner's car pack: do not edit by hand.",
        "-- Per model of ReplicatedStorage.CarModels, in the car's own frame (origin = centre between the four",
        "-- wheels at wheel-centre height, front = -Z): wheel centres and radii, the driver's seat, and the box",
        "-- around the visible body (lo/hi corners).",
        "local CarGeometry = {}",
        "",
    ]
    for nm, wgeo, rs, ss, lo, hi, r in geo:
        lines.append(f'CarGeometry["{nm}"] = {{')
        lines.append("\twheels = {")
        for t in WHEELS:
            lines.append(f"\t\t{t} = {{ pos = {vec(wgeo[t][0])}, radius = {f(wgeo[t][1])} }},")
        lines.append("\t},")
        lines.append(f"\tradius = {f(r)},")
        lines.append("\tseat = CFrame.new(" + ", ".join(f(x) for x in rs) + "),")
        lines.append(f"\tseatSize = {vec(ss)},")
        lines.append(f"\tlo = {vec(lo)},")
        lines.append(f"\thi = {vec(hi)},")
        lines.append("}")
    lines += ["", "return CarGeometry", ""]
    (ROOT / "src/ReplicatedStorage/Shared/CarGeometry.luau").write_text("\n".join(lines), encoding="utf-8")
    print("CarGeometry.luau", len(geo), "cars")


if __name__ == "__main__":
    main(sys.argv[1])
