// forma_carro.mjs — "Trovão" (Épico, supercarro) base solids in Forma-Pipe.
// Usage: node forma_carro.mjs <outDir>
// Forma units: 1 unit = 1 stud, Z-up, front = +X (Blender step converts to Roblox axes).
// Forma is loaded from the local install at /home/user/tools-3d/forma (GPL-3.0-or-later, tool only;
// the generated geometry is original project content).
import { loadForma } from "/home/user/tools-3d/forma/node_modules/forma-3d/lib/index.mjs";
import { writeFileSync, mkdirSync } from "node:fs";

const outDir = process.argv[2] ?? ".";
mkdirSync(outDir, { recursive: true });

// Style: design/referencias/categorias.png panel 5 (Supercarro) mood, original shapes. Paint = Épico purple (brief.md §2), provisional.
const SCRIPT = String.raw`
WX = 4.5
WY = 2.75
RY = 2.9
WR = 1.35
WZ = 1.35
_side = extrude2d([(7.6,0.75),(7.6,1.3),(5.0,2.05),(2.4,2.3),(-3.0,2.45),(-6.6,2.5),(-7.6,2.15),(-7.6,1.25),(-6.6,0.55),(6.9,0.5)], -3.6, 3.6) | rot(90,0,0)
_plan = extrude2d([(7.6,-2.3),(6.2,-3.3),(3.0,-3.3),(1.5,-3.0),(-1.5,-3.0),(-3.0,-3.5),(-6.6,-3.5),(-7.6,-2.9),(-7.6,2.9),(-6.6,3.5),(-3.0,3.5),(-1.5,3.0),(1.5,3.0),(3.0,3.3),(6.2,3.3),(7.6,2.3)], 0, 5)
_scoop = [(-0.7,2.15),(-2.8,2.3),(-2.8,0.95)]
_bulge = cyl(1.72, 1.3, axis=y, segs=32) | scale(1.05,1,0.8)
body = _side | intersect(_plan) | bevel(all, 0.2, segs=2)
  | add(_bulge, at=[(WX,2.61,WZ+0.17),(WX,-2.61,WZ+0.17),(-WX,2.83,WZ+0.17),(-WX,-2.83,WZ+0.17)])
  | cut(cyl(1.5, 1.8, axis=y, segs=30), at=[(WX,2.95,WZ),(WX,-2.95,WZ),(-WX,3.1,WZ),(-WX,-3.1,WZ)])
  | cut(extrude2d(_scoop, -4, -2.75) | rot(90,0,0)) | cut(extrude2d(_scoop, 2.75, 4) | rot(90,0,0))
  | mat("carroceria", color=(0.67,0.31,1.0), roughness=0.15)
intakes = extrude2d([(-0.5,2.2),(-2.9,2.35),(-2.9,0.85)], -2.9, -2.6) | rot(90,0,0) | add(extrude2d([(-0.5,2.2),(-2.9,2.35),(-2.9,0.85)], 2.6, 2.9) | rot(90,0,0))
  | mat("acento", color=(0.06,0.06,0.08), roughness=0.4)
hood = box(2.4, 2.0, 0.12) | bevel(all, 0.04) | cut(box(0.16, 1.5, 0.3), at=[(-0.5,0,0.1),(0,0,0.1),(0.5,0,0.1)]) | rot(0,5,0) | move(3.7,0,2.24)
  | mat("acento", color=(0.06,0.06,0.08), roughness=0.4)
_g = loft([(2.25, [(2.9,-1.7),(2.9,1.7),(1.8,2.55),(-4.0,2.15),(-5.2,1.3),(-5.2,-1.3),(-4.0,-2.15),(1.8,-2.55)]), (3.0, [(1.25,-1.35),(1.25,1.35),(0.6,2.05),(-2.9,2.05),(-3.9,1.2),(-3.9,-1.2),(-2.9,-2.05),(0.6,-2.05)]), (3.45, [(0.15,-1.0),(0.15,1.0),(-0.3,1.5),(-1.7,1.5),(-2.3,0.9),(-2.3,-0.9),(-1.7,-1.5),(-0.3,-1.5)])])
_band = box(6.5, 10, 1.03, at=(0.25,0,2.815))
cabin = _g | cut(_band) | mat("carroceria", color=(0.67,0.31,1.0), roughness=0.15)
glass = _g | intersect(_band) | mat("vidro", color=(0.05,0.06,0.09), alpha=0.8, roughness=0.03)
seats = box(1.0, 0.85, 0.22, at=(-1.0,0.72,2.45)) | add(box(1.0,0.85,0.22), at=(-1.0,-0.72,2.45)) | add(box(0.28,0.85,0.75), at=[(-1.55,0.72,2.85),(-1.55,-0.72,2.85)]) | bevel(all, 0.06)
  | mat("interior", color=(0.2,0.18,0.24), roughness=0.8)
dashboard = box(0.6, 3.0, 0.28, at=(1.4,0,2.5)) | bevel(all, 0.08) | mat("interior", color=(0.2,0.18,0.24), roughness=0.8)
steering = torus(0.24, 0.045) | rot(0,70,0) | move(0.65,0.72,2.78) | add(tube([(1.35,0.72,2.58),(0.65,0.72,2.78)], r=0.05))
  | mat("acento", color=(0.06,0.06,0.08), roughness=0.4)
headlights = extrude2d([(0.75,-0.95),(-0.55,1.05),(-0.72,1.0),(0.58,-0.95)], 0, 0.12) | rot(0,16,0) | move(6.7,1.95,1.68)
  | add(extrude2d([(0.58,0.95),(-0.72,-1.0),(-0.55,-1.05),(0.75,0.95)], 0, 0.12) | rot(0,16,0) | move(6.7,-1.95,1.68))
  | mat("farol", color=(0.9,0.97,1.0), emissive=(0.9,0.97,1.0), emissive_strength=4.0)
taillights = box(0.1, 5.4, 0.09, at=(-7.64,0,1.98)) | add(box(0.1,0.09,0.5), at=[(-7.64,2.7,1.78),(-7.64,-2.7,1.78)])
  | mat("lanterna", color=(1.0,0.16,0.2), emissive=(1.0,0.12,0.15), emissive_strength=4.0)
bumper_front = box(1.1, 6.1, 0.1, at=(7.25,0,0.55)) | add(box(0.12,1.3,0.4), at=[(7.62,1.85,0.98),(7.62,-1.85,0.98)]) | add(box(0.12,1.9,0.3), at=(7.62,0,1.02))
  | mat("acento", color=(0.06,0.06,0.08), roughness=0.4)
bumper_rear = extrude2d([(-6.3,0.5),(-6.3,0.62),(-7.66,1.28),(-7.66,0.85)], -2.7, 2.7) | rot(90,0,0) | add(box(0.9,0.08,0.45), at=[(-7.15,-1.8,0.85),(-7.15,-0.6,0.85),(-7.15,0.6,0.85),(-7.15,1.8,0.85)]) | add(box(0.08,3.6,0.35), at=(-7.62,0,1.55)) | add(cyl(0.16, 0.4, axis=x, segs=16), at=[(-7.6,0.7,1.42),(-7.6,-0.7,1.42)])
  | mat("acento", color=(0.06,0.06,0.08), roughness=0.4)
skirts = box(5.6, 0.22, 0.26, at=(-0.1,3.0,0.66)) | add(box(5.6,0.22,0.26), at=(-0.1,-3.0,0.66)) | mat("acento", color=(0.06,0.06,0.08), roughness=0.4)
spoiler = box(1.1, 6.0, 0.12, at=(-6.6,0,3.3)) | bevel(all, 0.04) | add(box(0.4,0.16,0.9), at=[(-6.5,1.6,2.85),(-6.5,-1.6,2.85)]) | add(box(1.2,0.08,0.45), at=[(-6.6,3.0,3.25),(-6.6,-3.0,3.25)])
  | mat("acento", color=(0.06,0.06,0.08), roughness=0.4)
mirrors = box(0.38, 0.48, 0.24, at=(1.55,2.55,2.62)) | add(box(0.38,0.48,0.24), at=(1.55,-2.55,2.62)) | bevel(all, 0.08) | add(box(0.14,0.5,0.08), at=[(1.55,2.15,2.5),(1.55,-2.15,2.5)])
  | mat("acento", color=(0.06,0.06,0.08), roughness=0.4)
calipers = box(0.3, 0.34, 0.6) | rot(0,40,0) | move(WX+0.5,WY+0.12,WZ+0.45) | add(box(0.3,0.34,0.6) | rot(0,40,0) | move(WX+0.5,-WY-0.12,WZ+0.45)) | add(box(0.3,0.34,0.6) | rot(0,-40,0) | move(-WX-0.5,RY+0.12,WZ+0.45)) | add(box(0.3,0.34,0.6) | rot(0,-40,0) | move(-WX-0.5,-RY-0.12,WZ+0.45))
  | mat("pinca", color=(0.9,0.12,0.12), roughness=0.35)
def tyre(px, py) = cyl(WR, 1.2, axis=y, segs=24) | bevel(all, 0.14, segs=2) | cut(cyl(1.02, 2, axis=y, segs=24)) | move(px, py, WZ) | mat("pneu", color=(0.1,0.1,0.11), roughness=0.85)
def spokes(s) = cyl(1.08, 1.16, axis=y, segs=24) | cut(cyl(0.96, 2, axis=y, segs=24)) | add(box(2.0,0.14,0.09) | move(0,s*0.48,0) | rot(0,0,0)) | add(box(2.0,0.14,0.09) | move(0,s*0.48,0) | rot(0,36,0)) | add(box(2.0,0.14,0.09) | move(0,s*0.48,0) | rot(0,72,0)) | add(box(2.0,0.14,0.09) | move(0,s*0.48,0) | rot(0,108,0)) | add(box(2.0,0.14,0.09) | move(0,s*0.48,0) | rot(0,144,0)) | add(cyl(0.26, 0.3, axis=y, segs=8, at=(0,s*0.45,0))) | add(cyl(0.9, 0.08, axis=y, segs=12, at=(0,-s*0.25,0))) | add(cyl(0.2, 0.8, axis=y, segs=8, at=(0,s*0.05,0)))
def rim(px, py, s) = spokes(s) | move(px, py, WZ) | mat("aro", color=(0.14,0.14,0.16), metallic=0.8, roughness=0.25)
wheel_FL_tyre = tyre(WX, WY)
wheel_FL_rim = rim(WX, WY, 1)
wheel_FR_tyre = tyre(WX, -WY)
wheel_FR_rim = rim(WX, -WY, -1)
wheel_RL_tyre = tyre(-WX, RY)
wheel_RL_rim = rim(-WX, RY, 1)
wheel_RR_tyre = tyre(-WX, -RY)
wheel_RR_rim = rim(-WX, -RY, -1)
`;

const forma = await loadForma();
const s = forma.createSession();
const obs = s.eval(SCRIPT, { strict: true });
const o = typeof obs === "string" ? JSON.parse(obs) : obs;
let total = 0;
for (const [n, p] of Object.entries(o.parts ?? {})) { total += p.tris; console.log(n.padEnd(16), "tris", p.tris, "WT", p.watertight, "NM", p.non_manifold_edges, "comp", p.components, "size", p.size.map(v => v.toFixed(2)).join("x")); }
console.log("TOTAL tris", total, "ok", o.ok);
const lint = s.lint();
console.log("LINT:", JSON.stringify(lint).slice(0, 2500));
for (const fmt of ["glb", "obj"]) writeFileSync(`${outDir}/trovao_forma.${fmt}`, s.exportSceneBytes(fmt));
if (process.env.FORMA_PNG) writeFileSync(`${process.env.FORMA_PNG}`, s.exportScenePngBytes(768, "quad"));
console.log("exported", outDir);
