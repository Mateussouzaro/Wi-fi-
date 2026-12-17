# Roube um Carro — relatório de testes (ROUBE-F, 2026-12-08)

## O que foi testado e como

| Teste | Como | Resultado |
|---|---|---|
| Lógica, servidor, mapa, carros, UI | `bash tests/run_all.sh` (13 arquivos Lua, fengari + `rbxmock.lua`), árvore limpa | **13241 checks, 0 falhas** |
| Arquivo publicado | `python3 -I tests/test_lugar.py` sobre `place.rbxl` | **119 checks, 0 falhas** |
| Build | `python3 build.py` | place.rbxl **147718 bytes**, 54 instâncias; place.rbxlx 319840 bytes |
| Malhas base (9) | `GET apis.roblox.com/assets/v1/assets/<id>` para cada id de `assets/modelos/ids.json` | **9/9 Approved** (Model) |
| Sons (11, reaproveitados) | mesmo GET para `config/ids.json` → `sons` | **11/11 Approved** |
| Publicação | `tools/publicar.py --saved` | depois da permissão do dono: **Saved v6 → Published v6** (HTTP 200); nome/descrição pelo PATCH do lugar raiz (o do universo deu 403) |
| Smoke no Roblox | `tools/testar_no_roblox.py` + `tests/teste_no_roblox.luau` (mapa, 8 garagens, remotos, carro na esteira, log sem erro) | **não rodado**: a chave não tem o escopo de Luau Execution (403 "Scope not authorized") |

`test_lugar.py` confere: tamanho < 2 MB; serviços; `Lighting.Technology = Future`; `StreamingEnabled`,
`StreamOutBehavior = Opportunistic`, `ModelStreamingBehavior = Improved`, raios 128/400; scripts do lugar idênticos a
`src/` (classe e fonte); 36 carros com id único em 9 categorias; `CarFormas.BASES` == `assets/modelos/ids.json`;
Main monta o mapa e cria os remotos; módulos de UI presentes.

## Ainda precisa de Studio real ou celular

- Luzes (Future, PointLight/SpotLight das garagens, neon) e partículas (chegada, faísca, confete, névoa da Área Secreta).
- Sons: todos Approved em 2026-12-08; conferir volume e se tocam (antes estavam em "Reviewing").
- Fonte GothamSSm e pesos (Bold/Heavy/Medium) no celular.
- Enums de streaming aplicados de verdade (Opportunistic, Improved, Persistent na esteira, Atomic nas garagens).
- Malhas: orientação (frente do carro para +Z/-Z), escala por categoria (`comprimento`) e rodas alinhadas.
- Desempenho no celular fraco (30 FPS, < 700 MB), toque nos prompts de compra/roubo, UI a 800×360.
