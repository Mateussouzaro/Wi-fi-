# Roube um Carro v2: plano técnico (Diretor Técnico, 2026-12-08)

Design em `design/brief-v2.md`. Story: ROUBE-V2. Mantém a árvore `src/`, `build.py`, `config/ids.json` e os testes
offline da v1 (`design/plan.md` §5–7 continuam valendo).

## 0. Por que a v6 quebrou e o que muda

Fatos (smoke real na v6, `python3 tools/testar_no_roblox.py 10781707792 111847059153946 6`, depois do escopo de
Luau Execution liberado):

- Falhou: sem `workspace.Mapa`, 0 garagens, 0 remotos em `Shared`, esteira sem carro. Ok: StreamingEnabled.
- Erro final `SCRIPT_ERROR: The current thread cannot read 'Technology' (lacking capability RobloxScript)`. Quem leu
  foi o próprio smoke (`tests/teste_no_roblox.luau:42`); `MapBuilder.luau:157` também escreve `Lighting.Technology`
  (em pcall). **Regra:** script nunca lê nem escreve `Lighting.Technology`; só o arquivo do lugar, via `build.py`
  (já faz: `<token name="Technology">4</token>`). A checagem vira teste offline do `place.rbxlx`, não do smoke.
- **Sessão de Luau Execution não roda os Scripts do lugar.** O smoke esperou 30 s e não havia Mapa nem remotos: a
  tarefa roda só o script enviado (cada tarefa sobe um servidor novo; a doc trata a API como "rodar o script que você
  manda", com acesso ao DataModel). Logo o smoke da v6 não provou nada sobre o servidor real, e o erro do servidor
  real em `Main.server.luau:17` (`MapBuilder.build`) continua sem traceback. **Consequência de projeto:** o boot sai
  do Script e vai para um ModuleScript que o smoke possa chamar (ver `Boot` abaixo). O harness detecta e registra os
  dois casos: se `workspace.Mapa` aparece sozinho em 5 s (`autoRun=true`), só verifica; se não, faz
  `require(ServerStorage.Modules.Boot).iniciar({ teste = true })` e verifica. Assim o harness serve mesmo que a
  Roblox mude o comportamento.
- Capacidade: o thread da tarefa pode ter capacidades diferentes do Script do jogo. Toda chamada do harness vai em
  `xpcall(f, debug.traceback)` e imprime o traceback; uma falha de capacidade no harness é falha do harness, não do
  jogo, e o relatório diz qual foi.

## 1. Robustez (obrigatório, vale para todas as etapas)

1. `MapBuilder.build` em seções, cada uma `xpcall` + `warn("[Mapa] seção X: " .. traceback)`; `handle.erros` lista as
   falhas. Ordem: **chão → spawn → bases** (essenciais, parentadas logo) → corredor → praça → prédios/telhados →
   decoração/luz. Se uma essencial falhar: reserva mínima (Baseplate 600×600 ancorado + SpawnLocation + 10 bases
   simples) para ninguém cair no vazio.
2. `Boot.iniciar(opts)`: `Remotes.criar` → liga **todos** os handlers e `PlayerAdded` (com fila até o mapa
   essencial ficar pronto) → `MapBuilder.essencial` → serviços → `task.spawn(MapBuilder.decor)`. Marca
   `workspace:SetAttribute("ServidorPronto", true)` e cria `ServerStorage.Diagnostico` (BindableFunction, só
   servidor) que devolve `{ partes, bases, spawn, remotos, ligados, erros, autoRun }`.
   `Main.server.luau` vira 3 linhas: `require(Modules.Boot).iniciar({})`.
3. Teleporte: `pcall(plr.RequestStreamAroundAsync, plr, pos, 5)` antes de `PivotTo`. Rede do vazio: HRP com Y < −40 →
   volta à base. `workspace.FallenPartsDestroyHeight` fica como está no arquivo.
4. Propriedades restritas (Technology, StreamingEnabled e afins) só no `place.rbxlx` via `build.py`.
5. **Lint de API Roblox** (`tools/lint_api.py`, roda em `tests/run_all.sh`): extrai de `src/**/*.luau` `Enum.X.Y`,
   `Instance.new("C")`, `GetService("S")`, `x.Prop =` / leitura de propriedades de serviços. Lista branca
   `tools/api_whitelist.json` gerada do código atual e **conferida uma vez** contra o API-Dump.json público
   (baixado como dado não confiável, pasta própria, `python3 -I`); o que não está na lista quebra o teste.
   **Regra extra:** lista negra de membros com segurança ≠ None ou NotScriptable no dump (começa com
   `Lighting.Technology`, `Workspace.StreamingEnabled`, `Workspace.SignalBehavior`): qualquer acesso em script = erro.
6. Publicar só depois de um smoke real **PASSOU** na versão Saved (`publicar.py --published` recusa sem o arquivo
   `production/qa/smoke-roblox-<versão>.json` com `ok=true` para essa versão).

## 2. Módulos

**Novos (servidor, `ServerStorage/Modules/`):**

| Módulo | Faz | Origem |
|---|---|---|
| `Boot` | boot ordenado + Diagnostico (§1.2) | tirado do `Main.server` |
| `Corredor` | geometria: 10 faixas/biomas, linha de arremesso, 50 âncoras de ponto, prédios com telhado, poleiros de sniper; devolve `CorredorHandle { faixas, pontos, telhados, linha }` | novo (seção do MapBuilder) |
| `Arremesso` | medidor autoritativo (padrão `Chute` da Fazenda: `iniciar` → t0; `soltar(tCliente)` aceito se \|t − agora\| ≤ 0,3 s), pouso, encaixe, reserva, estado e reaparecimento dos pontos | fazenda `Chute` |
| `Lona` | modelo da lona por tier, sequência de revelação (atributos `Revelando/RevelaEm/Raridade`; a animação é do cliente) | novo |
| `Carregar` | pegar (prompt 0,5 s), encolher (`Model:ScaleTo(0.35)`, Massless, CanCollide false, solda às costas), velocidade, entregar na cerca, devolver | fazenda `stealPrompt`/`returnCarried`/`deliver` (Server.lua 877–990) |
| `DonoNPC` | 50 donos parados (ancorados, sem física); ao pegar: susto, perseguição por `Humanoid:MoveTo` a 10 Hz (corredor reto, sem Pathfinding), coleira, pega, volta | novo |
| `Sniper` | 3 poleiros; alvo = carregador no alcance com linha de visão; atributo `MiraEm` (o cliente desenha o laser); tiro = raycast; atordoar + empurrão; recarga, imunidade | novo |
| `Barracas` | tapetes de pisar da praça, compras, buffs com expiração (`ctx.buffs:ativo(plr, id)`), pinturas/decoração (delegando a `Upgrades`) | novo |
| `Fusao` | 3 → 1 com uid novo; save único (os 3 saem e o novo entra no mesmo `UpdateAsync`) | novo |

Atordoamento comum (dono e sniper): helper `Atordoar` dentro de `Carregar` (um só dono do WalkSpeed).

**Novos (Shared, funções puras com teste unitário):** `Shared/Arremesso.luau` (p(t), distância, faixa, perfeita),
`Shared/Faixas.luau` (bioma, cores, pesos, sorteio por faixa, velocidade do dono). `Economia` ganha `venda`,
`taxaFusao`, `precoBoost`.

**Adaptar:** `MapBuilder` (seções + layout v2: saguão com 10 bases, praça, corredor), `GarageBuilder` (10 bases
cercadas: portão decorativo, vagas, tapete de renda, placa com nome, tapete de coleta; ≤ 312 peças), `GarageService`
(sem trava/escudo), `Renda` (ímã, ×2), `Upgrades` (decoração vai para a barraca), `Eventos` (mult nos pesos da
faixa; Limitada só na faixa 10), `Progresso` (XP novo, coleção), `PlayerData` + `Esquema` v2 (migração v1→v2:
mantém dinheiro, carros, vagas, bônus, xp; ganha `colecao`, `rastros`, `pinturas`, `boostsAte`), `Robux` (passes/
produtos novos), `AntiAbuso` (limites dos remotos novos), `Remotes` (novos: `Arremesso`, `Pegar`, `Barraca`, `Fusao`,
`Colecao`), `Config` (seções `CORREDOR, ARREMESSO, LONA, DONO, SNIPER, BARRACAS, FUSAO, LANCHES, BOOSTS, RECURSOS`;
`GARAGEM.QUANTIDADE = 10`), `CarBuilder` (`opts.escala`), `Textos`, `tools/testar_no_roblox.py` +
`tests/teste_no_roblox.luau` (harness novo), `tools/publicar.py` (portão do smoke).

**Desligar (não apagar):** `Esteira`, `Concessionaria`, `RouboService`; trava de portão e escudo em `GarageService`/
`Upgrades`; UI `Veiculos`, `RouboUI`, `PortaSecreta` (a Área Secreta sai do mapa). Flags em
`Config.RECURSOS = { esteira = false, compra = false, rouboPvP = false, escudo = false, travaPortao = false }`; o
`Boot` não inicia o que estiver falso. Os testes desses módulos continuam rodando contra os módulos (intactos).

**Cliente novo (`StarterPlayerScripts/UI/`):** `Medidor` (barra, botão segurar, "PERFEITO!", arco da chave),
`Revelacao` (puxar lona + flash da raridade + efeito de chegada reaproveitado), `Ameacas` (laser do sniper, alerta do
dono, atordoado), `BarracasUI`, `Colecao` (livro de 36). Adaptar `HUD`, `MenuPrincipal`, `App`, `Etiquetas`.

## 3. Donos de arquivo (no máximo 2 agentes ao mesmo tempo)

Só leitura para todos fora do G1.0 (pedir ao Diretor Técnico): `Config`, `Remotes`, `Esquema`, `Shared/{Arremesso,
Faixas,Economia}`, `build.py`, `config/ids.json`, `tests/{comum,rbxmock}.lua`, `tests/run_all.sh`.
`place.rbxlx`: cada um commita só o gerado do próprio commit.

| Etapa | Agente | Arquivos |
|---|---|---|
| G1.0 | sozinho | os "só leitura" acima, stubs de todos os módulos novos, `Boot` (esqueleto) — **feito** |
| G1a | Mapa | `MapBuilder`, `Corredor`, `GarageBuilder`, `tests/{test_mapa,test_corredor,dump_mapa}.lua`, renders |
| G1b | Harness | `Boot`, `Main.server`, `tools/{testar_no_roblox,lint_api,publicar}.py`, `tools/api_whitelist.json`, `tests/teste_no_roblox.luau`, `tests/test_{boot,lint}.lua` |

**G1a ∥ G1b (escrito no fim do G1.0).** Nenhum arquivo em comum; os dois só leem os contratos.

| | G1a — Mapa | G1b — Harness |
|---|---|---|
| Escreve | `ServerStorage/Modules/{MapBuilder,Corredor,GarageBuilder}.luau`; `tests/{test_mapa,test_corredor,dump_mapa}.lua`; `production/qa/evidence/roube-v2-mapa-*.png`; `place.rbxlx` do próprio commit | `ServerStorage/Modules/Boot.luau`; `ServerScriptService/Main.server.luau`; `tools/{testar_no_roblox,lint_api,publicar}.py`; `tools/api_whitelist.json`; `tests/teste_no_roblox.luau`; `tests/test_{boot,lint}.lua`; `production/qa/smoke-roblox-*.json`; `place.rbxlx` do próprio commit |
| Contrato que entrega | `MapBuilder.essencial(pai)`/`MapBuilder.decor(handle)` com `handle.erros`; `CorredorHandle` (formato de `Corredor.layout()`, test_contratos); 10 bases lendo `Config.BASES` (`QUANTIDADE`, `VAGAS_INICIAIS`), não mais `GARAGEM.QUANTIDADE` | `Boot.iniciar(opts)` com `Boot.SERVICOS`/`Boot.servicos(RECURSOS)` e `Boot.diagnosticoVazio()` (formatos congelados); Main.server = 3 linhas |
| Só lê | `Config`, `Remotes`, `Esquema`, `Shared/{Arremesso,Faixas,Economia}`, `tests/{comum,rbxmock}.lua`, `run_all.sh` | idem + chama `MapBuilder.essencial/decor` (G1b usa um MapBuilder falso que lança erro no próprio teste) |
| Ponto de encontro | o G1b chama `MapBuilder.essencial`; até o G1a entregar, o Boot usa `MapBuilder.build` (v1) como fallback | — |

Notas do G1.0 para as próximas etapas: `UPGRADES.VAGAS_INICIAIS = 6` e `GARAGEM.QUANTIDADE = 8` ficam como a geometria
da v1 até G1a (bases) e G3 (`PlayerData.EXPANSAO_INICIAL` → `Config.BASES.EXPANSAO_INICIAL`, `Economia.custoVaga`)
passarem a ler `Config.BASES`; o produto Robux "escudo" chama `ctx.roubo.darEscudo` e `ctx.roubo` é nil com
`rouboPvP = false` (G3 tira o produto). Testes dos módulos desligados chamam `LIGAR_V1()` (tests/comum.lua) e seguem
rodando contra os módulos intactos; nenhum foi pulado.
| G2 | Loop | `Arremesso`, `Lona`, `Carregar`, `DonoNPC`, `Sniper`, `GarageService`, `Renda`, `Eventos`, `Progresso`, `Boot`, `tests/test_{arremesso,carregar,dono,sniper,loop}.lua` |
| G3 | Barracas | `Barracas`, `Fusao`, `Upgrades`, `Robux`, `PlayerData`, `AntiAbuso`, `tests/test_{barracas,fusao,save,robux}.lua` (G3 expõe `iniciar(ctx)`; quem liga no `Boot` é o G2, já com stub do G1.0) |
| G4a | UI loop | `UI/{Medidor,Revelacao,Ameacas,HUD,Etiquetas}`, `Main.client` |
| G4b | UI loja | `UI/{BarracasUI,Colecao,MenuPrincipal,App,Inventario,UpgradesUI}`, `Textos` (dono G4b; G4a pede chaves) |
| G5 | sozinho | `tests/test_{multiplayer,exploits}.lua`, evidências, correções |

## 4. Etapas e aceite

Ordem: **G1.0** → (**G1a** ∥ **G1b**) → (**G2** ∥ **G3**) → (**G4a** ∥ **G4b**) → **G5**.
Toda etapa: `python3 build.py && bash tests/run_all.sh` verde (inclui o lint) antes do commit.

### G1.0 — contratos (sozinho)
Config v2, Remotes v2, Esquema v2 + migração, `Shared/{Arremesso,Faixas}`, `Economia` (venda/fusão/boost), flags
`RECURSOS`, stubs. Aceite: `test_arremesso_regras` confere p(t), as 10 entradas de faixa do brief §2, perfeita,
teto 399; pesos de cada faixa somam 100; migração v1→v2 sem perda; `test_contratos` atualizado passa.

### G1a — mapa endurecido + corredor + 10 bases + praça
Aceite: cada seção falhando de propósito (teste injeta erro) deixa chão+spawn+bases de pé e `handle.erros` preenchido;
10 bases com portão, vagas, tapete de renda, placa, tapete de coleta; 10 faixas com bioma; 50 âncoras (6/5/4);
3 poleiros com linha de visão para suas faixas; praça com 7 barracas; ≤ 15 mil peças; nenhum acesso a
`Lighting.Technology`; renders de cima e do corredor em `production/qa/evidence/roube-v2-mapa-*.png`.

### G1b — boot + harness real + lint
Aceite: `Boot.iniciar` liga remotos e `PlayerAdded` antes de qualquer seção de mapa (teste com MapBuilder que lança
erro: remotos existem e o jogador é teleportado para a reserva); lint pega um typo plantado (`Enum.Materail`,
`part.Anchord`) e um acesso a `Lighting.Technology`; `place.rbxlx` tem Technology=4 (teste offline).
**Smoke real** (`tests/teste_no_roblox.luau`, sobre versão **Saved**, nunca Published): registra `autoRun`; chama o
`Boot` se preciso; checa partes > 3.000, 10 bases, SpawnLocation, remotos criados e ligados (Diagnostico), nenhum
erro em `LogService:GetLogHistory()` (MessageError) e `handle.erros` vazio; tudo em `xpcall` com traceback; grava
`production/qa/smoke-roblox-<versão>.json`. Primeiro uso: rodar o MapBuilder da v6 pelo harness para obter o
traceback real do erro da linha 17 e registrar a causa no PROJECT_CONTEXT.

### G2 — loop do servidor (dupla com G3)
Os serviços aceitam um "jogador" injetado (`{ UserId, Name, Character }`) além de `Player`, para o smoke rodar o
loop sem cliente (a tarefa de Luau Execution não tem jogadores). Aceite offline: arremesso fora da janela de tempo
recusado; encaixe ≤ 8 / fallback da faixa / faixa cheia; reserva 20 s; reaparece em 45 s; pegar a > 8 studs recusado;
lona 1,5 s; carregar troca WalkSpeed e volta; entrega só dentro da cerca e com tempo ≥ distância/(16×1,45×1,3);
dono: aggro, susto, coleira, pega → 2 s, carro volta ao mesmo ponto, renasce na base com RequestStreamAroundAsync;
sniper só mira carregador, cobertura bloqueia, recarga 6 s; nenhum uid duplicado. **No smoke real:** com um
personagem de teste (Model + Humanoid + HRP) faz arremesso p=50 → faixa 5, pega, carrega, `PivotTo` na base,
entrega → carro na vaga; e um caso "pego pelo dono" → carro de volta ao ponto.

### G3 — barracas e fusão (dupla com G2)
Aceite: venda = 120×renda (base e carregado); fusão só com 3 da mesma raridade, nunca Limitada, taxa certa, save
atômico (falha de DataStore = nada muda); buffs expiram, lanche substitui lanche, teto +45%; preços por R; produtos
Robux com recibo (livro de recibos atual); pinturas/decoração salvas.

### G4 — interface (G4a ∥ G4b)
Aceite: medidor responsivo ao toque (segurar/soltar, ≥ 48 px), revelação com flash por raridade, laser e alerta do
dono visíveis, barracas, livro de coleção (36, silhuetas); pt-BR; sem sobreposição a 800×360, 1280×720, 1024×768;
capturas `production/qa/evidence/roube-v2-ui-*.png`. Esteira/compra/roubo fora da UI.

### G5 — smoke real, publicar, corrigir (sozinho)
`build.py && run_all.sh` → `publicar.py --saved` → `testar_no_roblox.py ... <v>` (harness do G1b + teste de loop do
G2) → corrigir até PASSOU → `publicar.py --published` (recusa sem o JSON do smoke com ok=true para a versão) →
entrar no jogo publicado (PC + celular), capturas reais. O resultado `autoRun` do smoke vai para o relatório; se
`false`, a prova de que o Script do lugar roda sozinho é a entrada manual no jogo publicado (ou uma 2ª checagem:
`ServidorPronto` visto pelo cliente na captura). Laço: qualquer erro no log real → corrigir → nova Saved → novo smoke.

## 5. Orçamentos

Mapa ≤ 15 mil peças (bases ≤ 312 cada); 50 donos parados ancorados, no máx. 10 perseguindo (1 por carregador), 10 Hz;
3 snipers com 1 raycast por alvo a 10 Hz; laser e lona animados só no cliente; servidor ≥ 55 Hz com 10 jogadores;
≤ 20 remotos/s por jogador; 60 FPS PC / 30 FPS celular fraco; memória cliente < 700 MB.

## 6. Riscos

| Risco | Mitigação |
|---|---|
| Causa real do erro da v6 ainda desconhecida | G1b roda o MapBuilder pelo harness e pega o traceback antes de G1a terminar |
| Smoke "verde" sem rodar o jogo (sessão não roda Scripts) | `Boot` chamável + `autoRun` registrado + Diagnostico; entrada manual no G5 |
| Capacidades do thread da tarefa ≠ Script do jogo | xpcall com traceback; lista negra no lint; propriedades restritas só no arquivo |
| v6 quebrada no ar até o G5 | opção do dono: publicar a build do G1 (mapa + bases, loop velho desligado) como v7 provisória depois do smoke PASSOU |
| Faixa 10 farmável (janela ~96 ms) | dono rápido + sniper + coleira; ajustar expoente, nº de pontos da faixa 10, teto de bônus |
| Dono injusto ou trivial | fórmula da coleira (brief §2) + playtest; susto e coleira no Config |
| Dupe na fusão/venda/entrega | uid; save único na fusão; entrega e venda checam posse do carregado no servidor |
| Exploit de velocidade/teleporte com carro | checagem de tempo mínimo na entrega + AntiAbuso |
| Lista branca do lint herdar um typo | conferência única contra o API-Dump; lista revisada pelo Diretor Técnico |
| Conflito entre agentes | donos de arquivo §3; contratos congelados no G1.0 |
