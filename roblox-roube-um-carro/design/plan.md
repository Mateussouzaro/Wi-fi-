# Roube um Carro — plano técnico

Plano do Diretor Técnico (ROUBE-000). Nenhum código de jogo ainda.

## 1. Fontes de reuso (o que já existe no repo)

| Pasta | O que tem | Pipeline |
|---|---|---|
| `roblox-idols-neon/` | Rouba-idol: passarela-esteira, compra, renda, roubo, trava, renascer, 8 bases (`src/Server.lua` 1,2 mil linhas, `Idols.lua`, `Client.lua`) | `build.py` (3 arquivos → `place.rbxlx`); `tests/run_t.js` + `rbxmock.lua` + `test_server/test_client.lua`; render: `dump.lua` + `render.html`/`shoot.js` (three.js) |
| `roblox-fazenda-amiga/` | **Chute e Rouba: Craques Brainrot** — evolução do idols: 8 bases, passarela, roubo com carregar/golpe (`stealPrompt`, `returnCarried`, `deliver`, `hit`, `walkHome`, `spawnIdol`), trava (`LOCK_TIME`), missões, sons, malhas 3D enviadas (`Modelos3D.lua`, `tools/enviar_craque3d.py`), UI desenho testada a 800×360 | `build.py` (monolito); `cd tests && node run_t.js test_server.lua`; provas: `dump_mapa.lua`+`shoot.js`, `shots.lua`+`gui_render.js` → `production/qa/evidence/`; publica via Open Cloud (Saved → Published) |
| `roblox-porto-solaris-novo/` | Árvore estilo Rojo `.luau`; `PlayerData` (trava de sessão `lockServer/lockTime`, recibos Robux, dados temporários se falhar), `Robux.luau` + `LojaRobux`/`IdsRobux`, `Graficos.luau` (níveis de qualidade), `CarCatalog`/`CarBuilder` (carro de blocos de reserva) | `build.py` (árvore `src/` → `place.rbxlx`); `python3 tests/luau2lua.py src tests/_lua` e `node tests/run_t.js tests/test_x.lua`; `tests/test_lugar.py` (pytest); `tools/testar_no_roblox.py` |

Requisito dos testes: fengari em `/tmp/luacheck` (`npm i --prefix /tmp/luacheck fengari`). Renders: Chromium headless
+ `three.module.js` (cópia em `roblox-idols-neon/tests/`).

## 2. Arquitetura (árvore `src/`, empacotada pelo build.py do Porto Solaris)

```text
config/ids.json                      ÚNICO arquivo de IDs (universo, lugar, produtos, passes, insígnias, sons, imagens, malhas)
src/ReplicatedStorage/Shared/
  Ids.luau            (GERADO pelo build.py a partir de config/ids.json — não editar)
  Config.luau         todos os números: raridades, chances, preços, renda, upgrades, roubo, eventos, XP
  CarCatalog.luau     36 carros: id, nome, categoria, raridade, fator, cores, visual = {codigo=forma} | {malha=nome}
  Economia.luau       puras: preco, renda, rendaTotal, custoUpgrade, nivelDeXP, sortearRaridade(evento, pity)
  Roubo.luau          puras: tempoRoubo, podeRoubar(ctx) -> ok, motivo; regras de proteção e recarga
  Formato.luau        números pt-BR (mil, mi, bi), tempo mm:ss
  Textos.luau         todo o texto pt-BR (chaves → frases)
  Remotes.luau        nomes e formatos dos RemoteEvents/Functions (contrato servidor↔cliente)
  Graficos.luau       níveis de gráficos
src/ServerScriptService/Main.server.luau      liga tudo (ordem de início, PlayerAdded/Removing, BindToClose)
src/ServerStorage/Modules/
  PlayerData.luau     save, trava de sessão, recibos, uids, removidos pendentes
  Robux.luau          produtos/passes, ProcessReceipt
  AntiAbuso.luau      limite de remotos, distância, velocidade
  MapBuilder.luau     avenida, esteira (geometria), prédios, áreas, decoração
  GarageBuilder.luau  geometria de 1 garagem → GarageHandle {vagas, portao, painel, placa, tapetes, vitrine, area}
  GarageService.luau  dono da garagem, vagas, portão/trava, cofre, painel, vitrine
  CarBuilder.luau     constrói Model de um carro: forma de código ou malha (cai no código sem id)
  CarFormas.luau      9 formas de categoria (Parts/Wedge/SpecialMesh) parametrizadas por cor/tamanho
  Esteira.luau        spawns, unidades, contagem, compra com trava de unidade, carro dirige até a garagem
  Concessionaria.luau venda fixa e de evento
  Renda.luau          tick 1 s, coleta automática 15 s, offline
  RouboService.luau   início/progresso/carregar/entregar/impedir
  Upgrades.luau       vagas, expansão, portão, bônus, escudo, visual
  Eventos.luau        rodízio, multiplicadores, recompensas
  Progresso.luau      XP, níveis, conquistas, ranking, histórico de compras
src/StarterPlayer/StarterPlayerScripts/
  Main.client.luau
  UI/Tema.luau UI/HUD.luau UI/MenuPrincipal.luau UI/Veiculos.luau UI/Inventario.luau UI/Raridades.luau
  UI/RouboUI.luau UI/Notificacoes.luau UI/Loja.luau UI/UpgradesUI.luau UI/Ranking.luau UI/Configuracoes.luau
  UI/EventosUI.luau UI/Etiquetas.luau (billboards da esteira) UI/Efeitos.luau (FX locais) UI/Tutorial.luau
tests/  run_t.js rbxmock.lua luau2lua.py run_all.sh test_*.lua dump_*.lua shoot.js gui_render.js
tools/  publicar.py enviar_malha.py enviar_imagens.py gerar_audio.py
```

Regras: o cliente só pede (Remotes); o servidor valida tudo. Dados mudam só por `PlayerData`. Cada carro do jogador
tem `uid` (GUID). Roubo: tira o uid da vítima → salva a vítima → só então o uid conta no save do ladrão.

## 3. Mapa de reuso (origem → novo)

| Origem | Novo | Como |
|---|---|---|
| porto-novo `build.py` | `build.py` | adaptar: + gerar `Ids.luau` de `config/ids.json`; sem mapa importado |
| porto-novo `tests/luau2lua.py`, `tests/run_t.js` | `tests/` | copiar |
| fazenda `tests/rbxmock.lua` + porto-novo `tests/rbxmock.lua` | `tests/rbxmock.lua` | juntar (DataStore com falha, Players, ProximityPrompt) |
| porto-novo `PlayerData.luau` | `Modules/PlayerData.luau` | adaptar: esquema novo (dinheiro, carros[uid], upgrades, xp, conquistas, tempo), mantém trava e recibos |
| porto-novo `Robux.luau`, `IdsRobux.luau` | `Modules/Robux.luau`, IDs em `config/ids.json` | adaptar |
| porto-novo `Graficos.luau` (+ `Graficos.client.luau`) | `Shared/Graficos.luau` | copiar |
| porto-novo `CarCatalog.luau` | `Shared/CarCatalog.luau` | adaptar (formato novo) |
| porto-novo `CarBuilder.luau` (carro de blocos) | `Modules/CarBuilder.luau` | adaptar como reserva |
| fazenda `Modelos3D.lua`, `tools/enviar_craque3d.py` | malhas em `config/ids.json`, `tools/enviar_malha.py` | adaptar ao Lupa |
| fazenda `Server.lua` `spawnIdol`, `runwayPos`, `walkHome` | `Esteira.luau` | adaptar |
| fazenda `Server.lua` `baseFrame`, `placeInSlot`, `freeSlot`, `clearSlot`, trava (`LOCK_TIME`) | `GarageBuilder.luau`, `GarageService.luau` | adaptar |
| fazenda `Server.lua` `stealPrompt`, `returnCarried`, `deliver`, `hit` | `RouboService.luau` | adaptar (+ regras de `Roubo.luau`) |
| fazenda `Server.lua` `rendaDe`, `publish`, `leaderstats` | `Renda.luau`, `Progresso.luau` | adaptar |
| fazenda `Craques.lua` (sufixos, maiúsculas pt-BR) | `Shared/Formato.luau` | copiar trechos |
| idols `Server.lua` renascer | `Progresso.luau` | adaptar se o dono aprovar |
| fazenda `Client.lua` (botões desenho, avisos, vinheta de roubo, chuva de moedas) | `UI/Tema.luau`, `UI/Notificacoes.luau`, `UI/Efeitos.luau` | adaptar |
| fazenda `tests/dump_mapa.lua`, `shoot.js`, `shots.lua`, `gui_render.js`, idols `three.module.js` | `tests/` | copiar e ajustar caminhos |
| fazenda `tools/gerar_audio.py` | `tools/gerar_audio.py` | adaptar |
| porto-novo `tools/testar_no_roblox.py` | `tools/` | copiar (teste real depois de publicar) |

## 4. Etapas (no máximo 2 agentes em paralelo, sem arquivo em comum)

Ordem: **A** → (**B** ∥ **D**) → (**C** ∥ **E**) → **F**. A congela os contratos (`Remotes.luau`, assinaturas de
`GarageHandle` e `CarBuilder.build`, esquema de dados) com stubs, para que as duplas não dependam uma da outra.
Mudança de contrato depois de A: pedir ao Diretor Técnico.

### A — Esqueleto, build, testes, Config/Catálogo (sozinho)
Arquivos: `build.py`, `config/ids.json`, `tests/{run_t.js,rbxmock.lua,luau2lua.py,run_all.sh}`, `Shared/*` (todos),
stubs de `GarageBuilder`, `CarBuilder`, `Main.server.luau`, `Main.client.luau`.
Aceite: build gera `place.rbxlx`; `Ids.luau` gerado; 36 carros no catálogo, 8 raridades, chances somam 100%; contas
de `Economia`/`Roubo` com os números do brief.
Teste: `python3 build.py && bash tests/run_all.sh` (roda `test_economia.lua`, `test_catalogo.lua`, `test_roubo_regras.lua`).

### B — Mapa + garagens (dupla com D)
Arquivos: `MapBuilder.luau`, `GarageBuilder.luau`, `tests/dump_mapa.lua`, `tests/test_mapa.lua`.
Aceite: 8 garagens com portão animado, 20 vagas (6 abertas), painel, placa, tapetes, vitrine; avenida + esteira;
6 áreas; ≤ 15 mil peças; render de cima e da rua em `production/qa/evidence/roube-mapa-*.png`.
Teste: `bash tests/run_all.sh test_mapa` + `node tests/shoot.js` (render).

### D — Carros de código (dupla com B)
Arquivos: `CarBuilder.luau`, `CarFormas.luau`, `tests/test_carros.lua`, `tests/dump_carros.lua`.
Aceite: 9 formas distintas, os 36 carros montam sem erro, ≤ 60 peças cada, carro com `malha` e id 0 cai no código;
foto de todos lado a lado em `production/qa/evidence/roube-carros.png`.
Teste: `bash tests/run_all.sh test_carros` + render.

### C — Sistemas do servidor (dupla com E)
Arquivos: `PlayerData`, `Robux`, `AntiAbuso`, `GarageService`, `Esteira`, `Concessionaria`, `Renda`, `RouboService`,
`Upgrades`, `Eventos`, `Progresso`, `Main.server.luau`, `tests/test_{compra,esteira,renda,roubo,protecao,save}.lua`.
Aceite: um comprador por unidade; renda bate com a fórmula; roubo completo, impedido e recusado pelas regras;
proteções e recargas; save com falha não sobrescreve; uid não duplica em nenhum caminho.
Teste: `bash tests/run_all.sh` (todos passam).

### E — Interface (dupla com C)
Arquivos: `StarterPlayerScripts/**`, `Shared/Textos.luau` (dono passa a ser E), `tests/shots.lua`,
`tests/gui_render.js`, `tests/test_ui_mobile.lua`.
Aceite: todas as telas do brief em pt-BR; nada se sobrepõe a 800×360, 1280×720 e 1024×768; toque ≥ 48 px; usa só
`Remotes.luau`; captura de cada tela em `production/qa/evidence/roube-ui-*.png`.
Teste: `bash tests/run_all.sh test_ui_mobile` + `node tests/gui_render.js`.

### F — Testes integrados, renders, publicação (sozinho)
Arquivos: `tests/test_{multiplayer,exploits}.lua`, `tools/publicar.py`, evidências finais.
Aceite: 8 jogadores simulados comprando/roubando ao mesmo tempo sem dupe; fuzz de remotos (tipos errados,
spam, teleporte, carro alheio) sem efeito; `publicar.py` recusa outro universo/lugar; publica Saved → teste no Roblox →
Published; capturas reais no celular.
Teste: `bash tests/run_all.sh && python3 tools/publicar.py --saved`.

## 5. Configuração e publicação (um lugar só)

`config/ids.json` é o único lugar dos IDs:

```json
{ "universeId": 10781707792, "placeId": 111847059153946,
  "produtos": {}, "passes": {}, "insignias": {}, "sons": {}, "imagens": {}, "malhas": {} }
```

- `build.py` gera `Shared/Ids.luau` a partir dele; `tools/publicar.py` e `tools/testar_no_roblox.py` também o leem.
- Publicação no padrão Porto Solaris: `POST https://apis.roblox.com/universes/v1/10781707792/places/111847059153946/versions?versionType=Saved`
  (corpo = `place.rbxlx`, `Content-Type: application/octet-stream`), teste no Roblox, depois `versionType=Published`.
  A mesma chave Open Cloud do Porto Solaris cobre este universo (o proxy põe a chave).
- O nome na Open Cloud ainda é "Roube o Ovo": na primeira publicação, PATCH do lugar raiz com
  `updateMask=displayName,description` para "Roube um Carro" (como no Chute e Rouba).
- `publicar.py` recusa se o `universeId`/`placeId` do JSON não for este par (proteção contra publicar no jogo errado).

## 6. Orçamentos de desempenho

60 FPS no PC, 30 FPS em celular fraco; memória do cliente < 700 MB no celular; servidor ≥ 55 Hz; ≤ 20 remotos/s por
jogador; ≤ 10 unidades na esteira; etiquetas da esteira atualizam a 10 Hz.

## 7. Riscos

| Risco | Mitigação |
|---|---|
| Dupe no roubo/compra | uid + ordem de save (vítima antes); teste de falha de DataStore |
| Ladrão teleportando | checagem de velocidade e área na entrega |
| Lupa caro ou malhas pesadas | checar custo antes; reserva em código; limite de triângulos por malha |
| Publicar no jogo errado | IDs só em `config/ids.json`; `publicar.py` confere o par universo/lugar |
| Conflito entre agentes | donos de arquivo por etapa; contratos congelados em A |
