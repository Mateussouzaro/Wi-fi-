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

## Car meshes (base per category, all Approved 2026-12-08)

Original, made with the same Forma + Blender pipeline as the pilot (`tools/modelagem/`); ids in `assets/modelos/ids.json`,
copied to `CarFormas.BASES`. Older ids are kept under `historico` there and are not used.

| Category | GLB | Roblox asset id |
|---|---|---|
| popular | `assets/modelos/popular/popular.glb` | 72428335441759 |
| sedan | `assets/modelos/sedan/sedan.glb` | 112225044384529 |
| suv | `assets/modelos/suv/suv.glb` | 136330579991566 |
| esportivo | `assets/modelos/esportivo/esportivo.glb` | 108656286296018 |
| supercarro | `assets/modelos/piloto/trovao.glb` | 77320140443871 |
| hipercarro | `assets/modelos/hipercarro/hipercarro.glb` | 134233984655986 |
| corrida | `assets/modelos/corrida/corrida.glb` | 124153164517514 |
| classico | `assets/modelos/classico/classico.glb` | 91340559764852 |
| secreto | `assets/modelos/secreto/secreto.glb` | 76300580222056 |

## Sounds (reused, all Approved 2026-12-08)

Generated with ElevenLabs for the owner's other games and uploaded as the owner's Audio assets; reused here through
`config/ids.json` → `sons`. Sources: `roblox-fazenda-amiga/tools/gerar_audio.py` ("Craques ...") and
`roblox-porto-solaris-novo/tools/gerar_sons_livro.py` ("Porto Solaris livro ...").

| Key | Roblox asset id | Original asset |
|---|---|---|
| compra | 119525922373144 | Craques sfx_compra |
| moedas | 75259543495469 | Craques sfx_moedas |
| sirene | 125310891822408 | Craques sfx_alarme |
| roubo_ok | 119232964074182 | Craques sfx_perfeito |
| upgrade | 77072688927182 | Craques sfx_missao |
| clique | 81705501040975 | Porto Solaris livro caneta |
| evento | 80764234556249 | Craques sfx_apito |
| musica | 132246017282206 | Craques mus_estadio |
| uau | 97341868649482 | Craques sfx_torcida |
| portao | 140633489238179 | Porto Solaris livro abre |
| golpe | 87669156660479 | Craques sfx_chute |

## Fonts and images

UI font: Roblox built-in GothamSSm (`Enum.Font`/`Font.fromEnum`). No uploaded images (`config/ids.json` → `imagens` is empty).
