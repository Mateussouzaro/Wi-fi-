# Wild Waters (Roblox, PC + Android)

Simulador de pesca realista. Layout Rojo igual ao `roblox-roube-um-carro` (`build.py` gera `place.rbxlx`/`place.rbxl` a partir de `src/`; IDs só em `config/ids.json`).

## Modelos 3D (pipeline reexecutável)
```
blender -b --factory-startup --python tools/modelagem/barco_param.py -- jon14 assets/exportado ../production/qa/evidence/wild-piloto-barco [--rapido]
blender -b --factory-startup --python tools/modelagem/peixe_param.py -- carpa assets/exportado ../production/qa/evidence/wild-piloto-peixe [--rapido]
python3 tools/modelagem/folha_contato.py <saida.png> "<título>" img1.png img2.png ...
```
Parâmetros: `tools/modelagem/barcos.json`, `tools/modelagem/peixes.json`. Fontes `.blend` em `assets/fonte/`, exports (GLB + FBX + texturas + `_info.json`) em `assets/exportado/`.
Nado: `src/ReplicatedStorage/Shared/NadoPeixe.luau`. Importar no Studio: 3D Importer, *Scale Unit = Studs* (1 unidade = 1 stud). Upload (quando a experiência existir): `tools/modelagem/enviar_bases.py` (Open Cloud, envio único).
