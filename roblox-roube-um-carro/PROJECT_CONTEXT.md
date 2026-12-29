# Roube um Carro: contexto do projeto

Resumo curto e atualizado. **v2 em andamento: `design/brief-v2.md` + `design/plan-v2.md` substituem o loop da v1.** Design v1 em `design/brief.md`, arte em `design/art-direction.md`, arquitetura e etapas em
`design/plan.md`.

## Resumo

- Jogo Roblox de coleção e roubo de carros ("Roube um Carro"), estilo desenho colorido, celular primeiro.
- Servidor de 8 jogadores, 8 garagens ao redor de uma avenida central com esteira de carros.
- 36 carros ORIGINAIS (sem marcas, logos ou nomes de modelos reais), 8 raridades.
- Toda a interface e texto em pt-BR.
- Experiência nova: universo **10781707792**, lugar raiz **111847059153946**. O nome na Open Cloud ainda é
  "Roube o Ovo" (trocar para "Roube um Carro" com PATCH do lugar raiz, `updateMask=displayName,description`).
  A mesma chave Open Cloud do Porto Solaris cobre esta experiência. No código, os IDs ficam SÓ em `config/ids.json`.
- Estado (2026-12-08): **PUBLICADO, versão 9** (v2 com loop + barracas, G5; ver abaixo); antes versão 8 (v7 provisória do G1); antes: versão 6 (Saved 6 → Published 6), nome "Roube um Carro" + descrição pt-BR (PATCH do
  lugar raiz). https://www.roblox.com/games/111847059153946. Smoke no Roblox não rodou: a chave não tem o escopo de
  Luau Execution (403 "Scope not authorized").

## v2 (decisão final do dono, 2026-12-08) — Story: ROUBE-V2

- **Por quê:** a v6 está no ar quebrada (MapBuilder.build lançou erro em `Main.server.luau:17`: sem mapa, jogadores no
  vazio, remotos sem handler). Smoke real na v6 (escopo de Luau Execution liberado): sem Mapa, 0 garagens, 0 remotos;
  `SCRIPT_ERROR` ao ler `Lighting.Technology` (capacidade RobloxScript). Conclusões: (1) script nunca toca
  `Lighting.Technology`, só o `build.py` no arquivo do lugar; (2) a sessão de Luau Execution não roda os Scripts do
  lugar, então o boot vira o módulo `Boot` que o smoke chama (o harness registra `autoRun`).
- **Loop novo:** arremessar a chave com medidor de força num corredor reto de 10 faixas de bioma (grama, praia,
  deserto, floresta, neve, lava, cidade neon, doces, cogumelos, espaço; faixa = tier de raridade) → carro coberto por
  lona onde a chave cai → pegar, revelar, carregar nas costas (código do Chute e Rouba) até a própria base → dono NPC
  persegue (16 + 2·tier) → sniper da polícia nos telhados (só em quem carrega).
- **Mapa:** 10 bases cercadas no início (servidor de 10), praça com barracas (Vender, Fusão, Rastros, Bônus, Lanches,
  Pinturas/Decoração, Robux), prédios com telhado ao longo do corredor.
- **Desligado por flag (`Config.RECURSOS`), módulos preservados:** esteira, compra, roubo entre jogadores, trava de
  portão, escudo, Área Secreta.
- **Mantido:** 36 carros/8 raridades, 9 malhas, renda/coleta, upgrades (vagas, bônus), eventos, níveis, save com trava,
  UI/tema, sons, efeito de chegada.
- **Robustez:** MapBuilder em seções com xpcall (chão, spawn, bases primeiro; reserva mínima); handlers e PlayerAdded
  antes do mapa; RequestStreamAroundAsync antes de teleportar; lint de API (`tools/lint_api.py`, lista branca + lista
  negra de propriedades restritas); `publicar.py --published` só com smoke real PASSOU na versão Saved.
- **Etapas:** G1.0 → (G1a mapa ∥ G1b boot/harness/lint) → (G2 loop ∥ G3 barracas/fusão) → (G4a UI loop ∥ G4b UI loja)
  → G5 smoke real + publicar. Donos de arquivo em `design/plan-v2.md` §3.
- **Decidido pelo dono (2026-12-08):** base começa com 8 vagas; álbum +5% de renda por raridade completa; sim à v7
  provisória da build do G1 depois do smoke real PASSOU.
- **G1.0 feito (contratos):** Config v2 (`RECURSOS`, `BASES`, `CORREDOR`, `ARREMESSO`, `LONA`, `CARREGAR`, `DONO`,
  `SNIPER`, `BARRACAS`, `BOOSTS`, `LANCHES`, `FUSAO`, `COLECAO`, `MAPA_V2`), `Shared/{Arremesso,Faixas}`, Economia v2,
  Remotes v2 (+`DESLIGADOS`/`ligado`), Esquema v2 com migração v1→v2, stubs (`Corredor`, `Arremesso`, `Lona`,
  `Carregar`, `DonoNPC`, `Sniper`, `Barracas`, `Fusao`), `Boot` esqueleto; Main.server respeita `RECURSOS`.
  Próximo: G1a ∥ G1b (donos em `design/plan-v2.md` §3).

## v7 provisória (G1 stopgap, 2026-12-08) — Story: ROUBE-V2-G1-stopgap

- **PUBLICADO, versão 8** (Saved 8 → Published 8; a "v7" do dono): mapa v2 (G1a) + Boot/smoke/lint (G1b).
- Smoke real na Saved 8 PASSOU (`production/qa/smoke-roblox-8.json`): 2316 peças, 10 bases, SpawnLocation,
  28 remotos (13 ligados), 0 erros de Diagnostico, 0 MessageError; autoRun = false (o harness chamou o Boot).
- Piso do smoke baixado de 3.000 para 2.000 peças (o mapa v2 tem ~2.315; os 3.000 eram da v1).
- Sem loop ainda (chave, lonas, donos, sniper = G2). Próximo: G2 ∥ G3.

## G2 + G4a: loop jogável (2026-12-08) — Story: ROUBE-V2-G2

- **Servidor:** `Arremesso` (medidor autoritativo, encaixe ≤ 8/fallback da faixa/faixa cheia, reserva 20 s, uma chave
  por jogador, reaparece 45 s), `Lona` (cor da raridade, `PegarPrompt` 0,5 s, revelação 1,5 s), `Carregar` (carro
  erguido sobre a cabeça, WalkSpeed 14, entrega no passo ao entrar na área da própria base com tempo mínimo,
  `vender`/`devolver`/`atordoar`), `DonoNPC` (rig R6 em código, máquina de estados com `TRANSICOES`), `Sniper`
  (laser 1,5 s, raycast na hora, recarga 6 s, imune 3 s). Ajustes novos em `Config.LOOP`. Nenhum remoto novo
  (Arremesso/Pegar ligados no Boot); atributos novos do jogador: `CarregandoPonto`, `Arremessando`; Sniper: `TiroEm`,
  `Acertou`. Sem `rouboPvP`, carro da base não tem prompt ROUBAR.
- **Cliente:** `UI/{Medidor,Revelacao,Carga,Ameacas,Poses}` (opcionais em `App.MODULOS_V2`); poses por C0 de Motor6D
  (sem animação enviada). HUD esconde TRANCAR e LOJA pelas flags.
- **Testes:** `tests/test_g2_{regras,loop,ui}.lua`; fotos `SHOTS=tests/shots_g2.lua node tests/gui_render.js v2-g2`
  (renomeadas para `production/qa/evidence/roube-v2-g2-*.png`).
- **Pendente:** smoke real do loop (G5, com personagem injetado); confirmar no celular o rig R6 do dono andando e a pose.

## Decisões (do dono, finais — v1)

- Raridades: Comum, Incomum, Raro, Épico, Lendário, Mítico, Secreto, Edição Limitada.
- Carros Comum a Épico: feitos em código (Parts + SpecialMesh/Wedge), silhueta própria por categoria
  (popular, sedan, SUV, esportivo, supercarro, hipercarro, corrida, clássico, secreto).
- Lendário ou acima: malha gerada por IA no Lupa (pago, só depois de checar o custo). O `CarCatalog` aponta cada carro
  para `codigo` (forma) ou `malha` (nome em `Ids.malhas`); sem id, cai no carro de código.
- Todos os IDs externos (lugar, universo, produtos, passes, insígnias, sons, imagens, malhas) num arquivo só:
  `config/ids.json` → `build.py` gera `src/ReplicatedStorage/Shared/Ids.luau`.

## Decisões técnicas (Diretor Técnico)

- Árvore estilo Rojo em `src/` (`.luau`), empacotada pelo `build.py` do Porto Solaris Novo (não um Server.lua único:
  permite 2 agentes em paralelo sem conflito).
- Números de jogo só em `Shared/Config.luau`; contas em funções puras (`Shared/Economia.luau`, `Shared/Roubo.luau`) com
  teste unitário.
- Tudo validado no servidor; o cliente só pede. Anti-dupe: cada carro tem `uid` (GUID); no roubo salva a vítima
  primeiro, o ladrão depois (pior caso = perda, nunca cópia).
- Save: `PlayerData` do Porto Solaris (trava de sessão + livro de recibos Robux).
- Testes offline: fengari (`/tmp/luacheck`) + `rbxmock.lua` + `luau2lua.py`.

## Sistemas e status

| Sistema | Status |
|---|---|
| Esqueleto, build.py, testes, Config/Catálogo, contratos + stubs | **feito (A)**: `python3 build.py && bash tests/run_all.sh` → 4 arquivos, 6081 checks, 0 falhas |
| Mapa + garagens | feito (B) |
| Esteira, compra, renda, roubo, trava, upgrades, eventos, save | feito (C) |
| Carros (36, 9 categorias, 9 malhas base Approved) | feito (D) |
| Interface (HUD, menus, roubo, notificações) | feito (E) |
| Testes, publicação | F: 13241 + 119 checks, 0 falhas; `publicar.py`/`testar_no_roblox.py` prontos; **publicado v6** |

## Como publicar (padrão Porto Solaris)

```
python3 build.py && bash tests/run_all.sh
python3 tools/publicar.py --saved       # POST place.rbxlx (Content-Type: application/octet-stream) em
                                        # https://apis.roblox.com/universes/v1/10781707792/places/111847059153946/versions?versionType=Saved
python3 tools/testar_no_roblox.py 10781707792 111847059153946 <versão>
python3 tools/publicar.py --published   # o mesmo com versionType=Published
```

`tools/publicar.py` lê universo e lugar de `config/ids.json` (nunca IDs no código); o proxy põe a chave.
Nunca publicar em outro universo (Porto Solaris 10777067411 / 10777060687, Fazenda 10776836403).

## Pendências

- Publicado v6 (quebrada no ar; ver v2). Escopo de Luau Execution liberado e smoke da v6 rodado (FALHOU); testes de celular/Studio
  (TEST_REPORT.md).
- Dono: aprovar o custo do Lupa antes de gerar as 12 malhas Lendário+.
- **Futuro (fora da v1, decisão do dono):** Renascer/prestígio (brief §8: zera dinheiro e carros, +25% de renda por
  renascimento). Não está no Config nem no Esquema; entra depois com `Esquema.VERSAO` 2 e migração.
- Produtos Robux (escudo, dinheiro em dobro, vaga VIP): criar depois da primeira publicação.

## Etapa A: como ficou (contratos congelados)

- `python3 build.py` gera `Shared/Ids.luau`, `place.rbxlx` (versionado) e `place.rbxl` (ignorado pelo git; binário via
  `tools/rbxl.py`). `bash tests/run_all.sh [filtro]` converte com `luau2lua.py`, roda `tests/test_*.lua` e soma.
- Base de teste: `tests/comum.lua` (registra Shared/* e os Modules que existirem; `check`, `near`, `FIM`).
  `tests/rbxmock.lua` = mock do Porto Novo + Players simulados (`NOVO_JOGADOR`, `SAIR`), DataStore em memória com
  falha (`DATASTORE_MEMORIA`, campo `falhar`) e `PROMPT`/`PROMPT_SEGURAR`.
- Contratos (mudar = pedir ao Diretor Técnico; `tests/test_contratos.lua` tem de continuar passando):
  `Shared/Remotes.luau` (remotos, tipos, `Remotes.validar`, atributos), `Shared/Esquema.luau` (save v1),
  `GarageBuilder.build` → GarageHandle, `CarBuilder.build(def, cf, opts)` → Model, `MapBuilder.build` → MapHandle.
- Leituras do brief (o designer pode mudar no Config): expansão nível 0 = teto 6, P/M/G = 10/15/20 com os 3 custos.
  **Conflito a decidir:** o §9 (4:00) compra a 7ª vaga por 400, mas com teto inicial 6 é preciso a expansão P
  (25 mil) antes; opção: teto inicial 10. Portão começa no 0 (sem trava). Preço do Comum pela fórmula fica 100–200
  (a tabela do §2 diz 100–400). Fora de evento a Limitada tem chance 0 e as outras são normalizadas (soma 100).

## Donos de arquivo por etapa (paralelo sem colisão)

- **B** (mapa): `ServerStorage/Modules/{MapBuilder,GarageBuilder}.luau`, `tests/{test_mapa,dump_mapa}.lua`, `tests/shoot.js`,
  `production/qa/evidence/roube-mapa-*.png`.
- **D** (carros): `ServerStorage/Modules/{CarBuilder,CarFormas}.luau`, `tests/{test_carros,dump_carros}.lua`, `tools/modelagem/**`,
  `production/qa/evidence/roube-carros*.png`.
- **C** (servidor): `ServerScriptService/Main.server.luau`, `ServerStorage/Modules/{PlayerData,Robux,AntiAbuso,GarageService,
  Esteira,Concessionaria,Renda,RouboService,Upgrades,Eventos,Progresso}.luau`, `tests/test_{compra,esteira,renda,roubo,protecao,save}.lua`.
- **E** (interface): `StarterPlayer/StarterPlayerScripts/**`, `Shared/Textos.luau`, `tests/{shots,test_ui_mobile}.lua`,
  `tests/gui_render.js`, `production/qa/evidence/roube-ui-*.png`.
- Só leitura para todos (dono A / Diretor Técnico): `build.py`, `config/ids.json`, `Shared/{Config,CarCatalog,Economia,Roubo,
  Formato,Remotes,Esquema,Graficos,Ids}.luau`, `tests/{comum.lua,rbxmock.lua,run_t.js,luau2lua.py,run_all.sh}`,
  `tests/test_{catalogo,economia,roubo_regras,contratos}.lua`. Precisa de número novo no Config? Pedir, não editar.
  `place.rbxlx` é regenerado por quem rodar o build: commitar só o gerado do próprio commit.

## Acabamento ROUBE-F1 (feito)

- Área Secreta = hangar escuro em arco com neon ciano, porta de cofre redonda (UI/PortaSecreta abre no cliente com
  SecretaLiberada ou Trancada=false), névoa/brilhos, 3 pedestais com holofote e os Secretos em vitrine (Main.server), "???".
- Garagens: paredes na cor do time, rodapé brilhante, frisos neon, piso polido, letreiro aceso; `handle.visual`
  desenha Iluminacao (2 luminárias/nível + cor) e Decoracao (12 itens + pôsteres); máx. 312 peças por garagem.
- Chegada: servidor põe o carro na vaga e marca ChegadaTipo/De/Portao/Em; UI/Chegada rola o carro e solta faísca/confete.
- leaderstat Dinheiro; sons reaproveitados (Fazenda/Porto) em config/ids.json; faixas quadriculadas limpas no banner.

## G3 + G4b: barracas, fusão, álbum (2026-12-08) — Story: ROUBE-V2-G3

- **Feito (2284f16, 61b5f8f, 86f3e84):** `Barracas` (tapete por distância/Touched + prompt -> evento `BarracaAbrir`;
  remoto `Barraca`: venda 120 × renda/s da base ou carregado, rastros/Trail, bônus por R com acúmulo até 3×, lanche
  um por vez 60 s, pinturas cerca/vagas + decoração via `Upgrades`; Robux sem escudo, id 0 = "em_breve"); `Fusao`
  (3 iguais -> próxima raridade até Secreto, taxa 60 × rendaBase, save único com desfazer se o DataStore falhar);
  álbum +5%/raridade (teto 40%) entra na renda por `Robux.multRenda` (não somar `bonusColecao` de novo no `Renda`).
  PlayerData v2: 8 vagas iniciais (expansão P), `consertarV2` limpa campos da loja; Esquema ganha `passesAplicados`.
  Remotos novos: eventos `BarracaAbrir`, `Loja`; atributos `JogadorLoja`. AntiAbuso: recarga por remoto.
- **Cliente:** `UI/BarracasUI` (7 painéis, confirmação, revelação da fusão), `UI/Colecao` (álbum, botão 📖 no HUD).
- **Mapa/luz:** Brightness 2 + ExposureCompensation −0,3 (build.py e MapBuilder.luz), saguão em concreto médio,
  barracas com postes/laterais com colisão e barreira invisível sobre o balcão.
- **Para o G2/G5:** `Carregar` lê `plr:GetAttribute("BonusVelocidade")` (Barracas só mexe no WalkSpeed fora do carregar
  e do atordoado); `ctx.buffs.multMedidor/janelaPerfeita/multAtordoamento` existem para o medidor e o atordoar;
  `Carregar.vender(plr)` opcional (sem ele a venda do carregado chama `devolver(plr, "vendido")`).
- **Pendente:** ids reais de passes/produtos em `config/ids.json`; insígnias `colecao_<raridade>` em `Ids.insignias`.

## G5: smoke real do loop + publicação (2026-12-08) — Story: ROUBE-V2-G5

- **PUBLICADO, versão 9** (Saved 9 → Published 9): G2 + G3 + G4. Smoke real PASSOU (`production/qa/smoke-roblox-9.json`):
  32 checks, 0 falhas; 3367 peças, 30 remotos; 7 módulos v2 com `iniciar: ok`; Arremesso/Pegar/Barraca/Fusao/Colecao
  respondem pelo handler real; 50 pontos, 3 poleiros, 7 tapetes; dono do ponto 1 solto 3 s fica em pé (HRP 2,95 acima
  do chão da Faixa1, upY 1); arremesso com jogador INJETADO (tabela + Character; sem Player real na sessão) reservou o
  ponto 40 (faixa 8) e o pegar revelou `dragao_do_asfalto` na lona; Diagnostico.erros vazio depois do loop.
- Boot ganhou `ctx.ligarRemoto(nome, fn)` (Barracas/Fusao religam por ele; o Diagnostico vê o handler real).
- **Falta no celular:** medidor/arremesso com toque, voo da chave, PEGAR (segurar), carro sobre a cabeça e pose,
  dono R6 andando/perseguindo, laser do sniper e empurrão, entrega na base, painéis das barracas e álbum.

## v3: voo até a chave, sem dono NPC, sniper de torre única (2026-12-09) — Story: ROUBE-V3-VOO

- **Loop:** arremessar → a chave pousa → o jogador VOA até ela (arco 1,2–2 s pela distância, `Config.VOO`) → pousa a
  7 studs do carro (lado da plataforma) e pega sozinho (revelação ali) → volta a pé carregando (sniper). Decidido pelo dono.
- **Servidor:** `Shared/Voo` (contas puras + transições livre/espera/voando) e `Modules/VooChave` (trava WalkSpeed/pulo,
  servidor dono da física, grupo de colisão "Voando", AlignPosition/AlignOrientation rígidos, recoloca se desviar,
  pouso exato, cancela se o personagem some). Flags: `RECURSOS.vooChave = true`, `RECURSOS.donoNPC = false` (módulo
  preservado). Sniper: 1 poleiro, qualquer faixa do corredor a ≤ `SNIPER.ALCANCE` (420) do olho; cobertura = colisão ou tag
  "Cobertura"; linha bloqueada = mira perdida (`PerdidaEm`), carga zera, `PERDE` s larga; atributo `Escondido`.
- **Cliente:** `UI/Voo` (controles travados, câmera segue com FOV, faixa VOANDO, vento, rastro, poeira), pose de voo
  em `UI/Poses`, selo ESCONDIDO e laser que apaga em `UI/Ameacas`, sem "!" do dono.
- **Testes:** `tests/test_v3_{voo,sniper,dono,ui}.lua`; fotos `SHOTS=tests/shots_v3.lua PREFIXO=roube- node
  tests/gui_render.js v3-` → `production/qa/evidence/roube-v3-{voo,escondido}-*.png`. Smoke (`teste_no_roblox.luau`)
  espera 1 poleiro e nenhum dono.
- **Mapa v3 (agente do mapa: fbf098d, 3995b08, f922a6c):** corredor em degraus com arcos e marcos no céu por bioma;
  coberturas marcadas "Cobertura" (CollectionService); enfeites com CanQuery=false (não param o raio); torre única do
  sniper no fim do corredor (olho ~ (0, 29, 401), `handle.telhados[1]`, Part "Poleiro1"); `SNIPER.ALCANCE = 420` cobre
  até a linha de arremesso, base e praça ficam fora (fora do corredor = sem mira); névoa e tinta por bioma no cliente
  (`Shared/Clima`). Fotos `roube-v3-mapa-*.png`.
- **Falta no celular:** sentir o voo (suavidade da física replicada), câmera, cobertura do mapa novo. Não publicado.

## G5 da v3: smoke real + publicação (2026-12-09) — Story: ROUBE-V3-G5

- **PUBLICADO, versão 10** (Saved 10 → Published 10): v3 (voo até a chave, sem dono NPC, torre única, mapa v3).
  Smoke real PASSOU (`production/qa/smoke-roblox-10.json`): 38 checks, 0 falhas; 4278 peças, 30 remotos, 1 poleiro,
  0 donos, 30 peças "Cobertura"; VooChave `iniciar: ok`; raio da torre (olho 0,29,401) até atrás de cada cobertura
  bloqueado 30/30; injetado (rig R6 solto na física) arremessou (ponto 40, faixa 8), voou 4,7 s / 305 studs pelo Heartbeat
  real e pousou a 7,0 studs (XZ) do ponto, sem NaN, HRP 3,0 acima da pista 1,5 s depois; o pouso pegou e revelou a lona.
- Harness: a lona é lida logo depois do `pegar` do pouso (some `LONA.REVELACAO` s depois); `ctx.enviar` do injetado vai
  para uma lista.
- **Falta no celular:** suavidade do voo replicado e câmera/FOV, toque no medidor, carro na cabeça e pose, laser e
  ESCONDIDO atrás das coberturas, entrega na base, névoa por bioma.

## Efeitos e animações (2026-12-09) — Story: ROUBE-BONITO-FX

- **Cliente só** (`UI/Efeitos` biblioteca + `UI/Juice`; ganchos em Medidor, Voo, Revelacao, Ameacas, Chegada, Poses,
  BarracasUI). Ajustes em `Config.FX`; teto `MAX_ATIVOS` = 60 efeitos vivos, limpeza por Debris + passo, partículas ×
  nível gráfico. Nenhum remoto novo; no servidor `Efeitos.ativo()` = false.
- Voo liso para todos: cada cliente redesenha o HRP de quem voa pelo arco de `Shared/Voo` (atributos VooDe/VooAte/
  VooInicio/VooFim). Os 4,7 s do smoke v10 = atraso do `soltar` no harness (1,08) + voo da chave (1,80) + voo do
  jogador (1,81): não é bug; o smoke agora grava `segundosVoando`.
- Testes `tests/test_fx_{regras,ui}.lua`; fotos `SHOTS=tests/shots_fx.lua PREFIXO=roube-bonito- node tests/gui_render.js fx-`.
- **Falta no celular:** sentir balanço do carro (solda desligada só no cliente), vinheta, câmera que segura na revelação.

## Mapa bonito: malhas, luz por bioma, ambiente (2026-12-09) — Story: ROUBE-BONITO-MAPA

- **Malhas do cenário (originais, código em `tools/modelagem/cenario_param.py`, Blender 4.0 headless):** arco, palmeira,
  pinheiro, cristal, cogumelo, pirulito, planeta, vulcão (310–2.812 triângulos; folha `roube-bonito-malhas.png`),
  enviadas por `enviar_malha.py` (Approved); ids em `assets/modelos/ids.json` "cenario" → `build.py` → `Ids.cenario`.
  `Modules/Cenario` carrega por InsertService no `MapBuilder.decor` (já em task.spawn) e pinta por nome de parte; se
  falhar, o Corredor monta as Parts de antes (Model `Reserva_<nome>`). Um gigante por bioma fora das paredes.
- **Luz:** `build.py` grava Future, Brightness 2,2, ExposureCompensation −0,15, ShadowSoftness 0,25, Environment*Scale 1 e
  os filhos RoubeAtmosfera/RoubeBloom/RoubeRaios/RoubeCor/RoubeFoco (DoF desligado; o cliente liga só sem toque). Sky
  fica no `MapBuilder.luz` (Content não vai no binário). `Shared/Clima` + `ClimaBioma.client`: hora, brilho, ambiente,
  saturação, bloom e estrelas por bioma (dia: grama/praia/doces/neve/deserto; lava crepúsculo; cogumelos anoitecer;
  neon e espaço noite). Céu = céu procedural do Roblox tingido pela Atmosphere + estrelas (sem textura de skybox).
- **Materiais:** CrackedLava (chão da lava), Glacier (pista da neve), Cobblestone, WoodPlanks, Brick, Foil, Pavement, Grass.
- **Ambiente:** 11 emissores (1 por faixa + pétalas no saguão; teto 30, Rate ≤ 10; texturas embutidas rbxasset://).
  `AmbienteMapa.client`: tags "Bandeira" (tremula), "Pulsar" (neon), "Girar" (planetas), só no cliente.
- **Testes:** `tests/test_bonito_mapa.lua` (peças ≤ 9000: 3.841 em reserva; emissores; reserva e malha; luz), `test_lugar.py`
  (Lighting do lugar, Ids.cenario). Renders: `node tests/shoot.js visao grama praia neve lava neon doces espaco` →
  `production/qa/evidence/roube-bonito-mapa-*.png` (malhas pelo `<nome>_malha.json`; aproximação: sem bloom/partículas).
- **Falta no Roblox:** ver as malhas carregadas (escala/nomes das MeshParts do glTF), a noite nos biomas escuros no
  celular, e o custo das 11 partículas. Não publicado.

## PAUSADO (2026-12-13) — o dono pediu outro jogo
- **No ar:** versão 10 (mapa v3, voo até a chave, 1 sniper, coberturas). Tudo depois disso NÃO está publicado.
- **Pronto e salvo, sem publicar:** mapa bonito (malhas Blender, luz por bioma, partículas) e efeitos/animações
  (UI/Efeitos, UI/Juice). Ícones da interface (5b31af2).
- **Pela metade:** telas/botões (etapa 2B: kit de UI, tela de carregamento, polimento) e carros detalhados
  (etapa 2A: piloto do supercarro só no scratchpad, nada salvo).
- **Para retomar:** terminar 2A/2B, rodar o smoke real (`publicar.py --saved` → `testar_no_roblox.py`) e publicar.
