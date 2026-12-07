# Roube um Carro — asset sources

## Tools (used locally; not shipped with the game)

| Tool | Version | License | Role |
|---|---|---|---|
| Forma (`forma-3d`, npm) | 0.4.6 | GPL-3.0-or-later | Parametric solid modelling (Forma-Pipe), lint, GLB/OBJ export. Installed locally in `/home/user/tools-3d/forma`, not a project dependency. |
| Blender (Ubuntu apt) | 4.0.2 | GPL-2.0-or-later | Headless finishing: materials, bevel, smooth shading, axes/pivot, GLB export, Cycles preview renders. |
| python3-numpy (Ubuntu apt) | 1.26.4 | BSD-3-Clause | Required by Blender's glTF importer/exporter on Ubuntu. |

The GPL covers the tools, not their output: models generated with them are project content.

## Models

| Asset | Files | Origin | Roblox asset id |
|---|---|---|---|
| Trovão (Épico, supercarro) — mesh pilot | `assets/modelos/piloto/trovao.glb` (final), `trovao_forma.glb` / `.obj` (Forma output) | **Original**, modelled from scratch with `tools/modelagem/forma_carro.mjs` + `blender_acabamento.py`. Mood and proportions follow `design/referencias/categorias.png` panel 5; no real car's exact shapes, no logos or badges. | 81316202367059 (Model, uploaded 2026-12-07, moderation Approved) |

## Reference material

- `design/referencias/categorias.png` — owner-supplied style sheet (9 categories), used as mood reference only.
