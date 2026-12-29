# Wild Waters: contexto do projeto

Simulador de pesca realista para Roblox (PC + Android). Prioridades do dono: (1) barco (modelagem + navegação),
(2) peixes (modelagem + nado), (3) ambiente (água + vegetação). Layout Rojo copiado de `roblox-roube-um-carro`.

## Fatia vertical (2026-12-13) — Story: WILD-FATIA
- **Roblox:** universo 10781751037 / lugar 116965007626839, renomeado "Wild Waters"; **Published v5** (smoke real da
  Saved v5 PASSOU: `production/qa/smoke-wild-5.json`). Ferramentas travadas nesse par: `tools/publicar.py`, `tools/testar_no_roblox.py`.
- **Barco jon14** enviado (Model **139214793963959**, Approved) -> `assets/modelos/ids.json` -> `Ids.modelos.jon14`;
  `Modules/BarcoModelo` carrega por InsertService (reserva de Parts se falhar), rig Motor6D do motor/hélice.
- **Mundo:** `Shared/Terreno` (funções puras) -> `Modules/Mundo` (Terrain:WriteVoxels em tempo de execução, ~887k voxels,
  água/ondas do Terrain, cachoeira FillWedge + partículas, paredes invisíveis). Doca em x=120 (margem de dentro, lama),
  `Modules/Doca` (spawn, prompt Pegar barco, 4 vagas, ponto de pesca), `Modules/Vegetacao` (~1.700 Parts).
- **Física:** `Shared/FisicaBarco` (empuxo por 6 pontos, motor/arrasto com VMAX exata, giro, inclinação limitada) +
  `Shared/ControleBarco` (VectorForce + AlignOrientation); servidor roda sem piloto, cliente do piloto com posse de rede.
  Cliente: câmera de perseguição, botão "Sair do barco", velocímetro, motor/hélice/espuma/borrifo/som (`Barco*.client`).
- **Testes:** `bash tests/run_all.sh` (fengari + rbxmock, 106 checks) e lint `tools/lint_api.py`. Renders: `node tests/shoot.js`.
- **Limite conhecido:** a sessão de Luau Execution não roda o solver de física; o smoke integra a vertical com a força real.
- **Pendente:** som do motor (Ids.sons.motor = 0), testar no Studio/celular (sentir da direção, rastro, câmera, alinhamento
  da malha), peixes, texturas de material do Terrain, árvores em malha.

## Estado (2026-12-13): PILOTO DE ARTE, aguardando aprovação do dono antes da produção em massa
- **Barco jon14** (`tools/modelagem/barco_param.py` + `barcos.json`): jon boat de alumínio de 14 studs, com motor de popa de cana do leme;
  6.6k tris, 8 malhas (uma por material). Motor = empty no eixo de direção, Propeller = empty no cubo (gira em Y no Blender, Z no Roblox).
  Texturas assadas: casco pintado 1024, alumínio 1024, madeira 512, plástico do convés 512, plástico e metal do motor 512, metal do convés 256, hélice 128.
- **Carpa v5** (`tools/modelagem/peixe_param.py` + `peixes.json`): 3.0k tris, uma superfície contínua do focinho à cauda (opérculo só no normal e na cor),
  escamas imbricadas em crescente (treliça meio-deslocada), cor RGBA 1024 (alpha = membrana), normal 1024 (OpenGL), rugosidade 1024 (G = rugosidade). Rig: Root (sem peso) -> Head -> Spine1..4 -> Tail, no máximo 2 influências por vértice.
  Nado procedural: `src/ReplicatedStorage/Shared/NadoPeixe.luau` (mesma fórmula do preview).
- Evidência: `production/qa/evidence/wild-piloto-{barco,peixe}*.png`, `wild-piloto-peixe-nado.mp4` (v1/v2 = passes anteriores).

## Decisões
- 1 unidade Blender = 1 stud; frente = +Y Blender = -Z Roblox; FBX com FBX Unit Scale, sem leaf bones, Z forward/Y up (`docs/pesquisa-tecnica.md` §4).
- Texturas: shader procedural (DSL de nós em `wild_comum.py`) assado no Cycles com AO; sem texturas de terceiros por enquanto.
- Cores provisórias tiradas das referências; o art-director decide as finais.

## Pendente
- Importar FBX/GLB no Studio: conferir escala, eixo do nado (`NadoPeixe.CARPA.eixo`), pivôs do motor e da hélice, e alpha das nadadeiras (SurfaceAppearance AlphaMode).
- Carpa v5: cabeça com poros, manchas, rugosidade fosca/úmida, dobra suave do opérculo e narinas; nadadeiras translúcidas com babado; barbilhões grossos e caídos. Ainda: dorsal escura e com aspecto de pente, pélvica/anal laranja saturado demais, barbilhões longos e rígidos.
- Blender: rodar com `--factory-startup`. `wm.read_factory_settings` foi removido; o crash intermitente era um ponteiro de UV pendente em `smart_uv(fill=True)`, já corrigido.
- Barco: pintura limpa demais em relação à referência, porta-varas finos. Depois: navegação, mais barcos (bass boat, traineira), espécies, ambiente.

## Ambiente (2026-12-14) — Story: WILD-AMBIENTE
- **Assets** (`tools/modelagem/vegetacao_param.py` + `vegetacao_texturas.py`, Blender 4.0): Abeto1-3, Betula1-2, Amieiro1-3 (≤3k tris,
  copa de silhueta recortada na geometria + atlas OPACO, normais da copa para fora), Pedra1-5 + Falesia1-2 (alta -> baixa, cor+musgo+AO assados),
  Grama1-2, Junco1, Samambaia1-2, Ninfeia1-2, Tronco1. CC0: bark_brown_02, bark_willow_02 (Poly Haven), Moss002 (ambientCG). Folha: `wild-vegetacao-assets.png`.
- **Roblox:** Models veg_arvores 137098994480554, veg_rochas 74292368447879, veg_margem 73162184962065 + atlas tingidos (Ids.imagens.veg_*_b).
  Upload GLB pela Open Cloud vira MeshPart só com TextureID (sem SurfaceAppearance/AlphaMode, DoubleSided off) -> folhagem opaca e faces duplas.
  `Modules/Vegetacao`: moldes por AssetService:CreateMeshPartAsync (Box plantas, Hull pedras/tronco), bosques, margem densa, colisor invisível no tronco,
  reserva de Parts por pacote. Catálogo gerado: `Modules/VegetacaoCatalogo`. Céu: padrão + Atmosphere + Clouds do Terrain (`Mundo.ceu`).
- **Orçamento:** 688 instâncias (563 malhas), ~433k tris de malha (antes ~1.700 Parts). Smoke real Saved 7 PASSOU -> **Published v9**.
- **Pendente:** ver no celular (tris altos: considerar menos árvores longe do rio ou LOD manual), confirmar no Studio a orientação/escala das malhas
  e o brilho das copas; renders `wild-fatia2-*.png` são aproximação three.js.

## Pesca (2026-12-14) — Story: WILD-PESCA
- **Regras puras** `Shared/Pesca` (lance validado em água, agenda sombra/mordidas/fisgada, briga tensão x fôlego x linha com
  arrebenta/escapa/pega, peso assimétrico, raridade renormalizada por região, preço = base × peso/médio × mult, XP/nível).
  Config anexado: RARIDADES, ESPECIES (8), PESCA, PESO, VENDA, INVENTARIO, NIVEL, SAVE, VARA, CARDUMES.
- **Servidor**: `ServidorPesca` (tabela de transições, atributos Pesca* no Player), `PlayerData` + `Shared/Esquema` v1
  (tentativas, trava de sessão, save futuro não sobrescreve, autosave), `Mercado` (peixeiro de Parts + prompt; vender
  um/selecionados/tudo, favoritos e raros protegidos), `Modelos` (carpa e vara por InsertService), `Vara` (Tool, 4 Motor6D).
- **Cliente**: `PescaUI/Interface` (mobile primeiro), `PescaUI/Visual` (boia/linha/poses/vara envergando), `PescaUI/Peixes`,
  `Cardumes.client`. Renders: `node tests/gui_render.js` -> `production/qa/evidence/wild-pesca-*.png`.
- **Malhas**: carpa Model 80116011915664 (ossos e SurfaceAppearance SOBREVIVEM ao upload Open Cloud; conferido), vara
  72283186567914 (`tools/modelagem/vara_param.py`, 832 tris), texturas da carpa como Image (`enviar_imagem.py`, reserva).
- (Substituído em WILD-PEIXES: cada espécie tem a sua malha; Míticos e Secreto existem.)
- **Não conferido no Studio**: Tool.Grip da vara (Config.VARA.INCLINACAO), sinal do envergar, pose do braço.
- Smoke real: Saved v6 PASSOU (pesca inteira). Saved v8 (HEAD limpo) FALHOU só nos checks de vegetação do outro agente
  (ids das malhas de vegetação ainda não commitados): **não publicado**; Published continua v5.

## Tela de carregamento (2026-12-14) — Story: WILD-MARKETING
- `src/ReplicatedFirst/`: `TelaCarregamento` (UI + estados carregando -> pronto -> fechando -> fechado; fade manual, instantâneo
  com ReducedMotion), `Carregamento.client` (RemoveDefaultLoadingScreen; JOGAR quando ServidorPronto + personagem + PreloadAsync,
  máx. 12 s; Enter/A/toque; fecha sozinha em 25 s), `IdsCarregamento` (GERADO pelo build.py: só `imagens` do config/ids.json).
- Capas: Image da Open Cloud usável direto por rbxassetid (smoke: capa_1 124584692262924 e capa_2 Success); capa 2 e depois
  fundo+degradê são a reserva. Crop centralizado: em celular 19,5:9 corta ~9% em cima/embaixo (o logo encosta no topo).
- Teste `tests/test_carregamento.lua`; renders `production/qa/evidence/wild-carregamento-{celular,pc,progresso-*}.png`
  (gui_render.js ganhou FUNDO, IMAGENS e degradê de transparência). Smoke real Saved 10 PASSOU -> **Published v10**.
## Experiência do jogador (2026-12-14) — Story: WILD-EXPERIENCIA
- Teste do dono no celular (v10): rodapé cortado (raiz da UI do tamanho da tela inteira, não da área da ScreenGui), LANÇAR
  sobre o pulo do Roblox, sem aviso nenhum do barco (chaves sem texto), sentava sozinho, câmera em 1ª pessoa entrava no
  casco/debaixo do píer, lance em terra só dava "Mire na água".
- **Shared/Experiencia** (puro): áreas do píer, saída do barco (píer se <= 14 studs, senão convés; nunca na água), guarda da
  câmera (fora do casco, acima da água), câmera de perseguição, analógico -> barco, zonas do pulo/analógico.
  `Config.EXPERIENCIA` (zoom 6..42, oclusão Zoom, spawn 3 studs além da borda).
- Spawn no píer sobre a água olhando o rio; prompts Embarcar (dono) e Sentar (Seat Passageiro); `Pesca.mirarAgua`
  (servidor + prévia); dica da 1ª vez (até `lances` > 0), PEGAR VARA, carpa 3D no cartão (ViewportFrame + WorldModel,
  `Peixes.vitrine`); briga no alto; `PescaUI/PainelBarco`; cardume em x = 118, nado 0,7..1,8.
- Testes: `tests/test_experiencia.lua` (60). Renders `production/qa/evidence/wild-exp-*.png` (vista 3D = render da carpa).
- Smoke real Saved 12 PASSOU (50/50, inclui sentar/sair real e mira com raycast) -> **Published v12**.
- **Não conferido**: Luau Execution não roda o solver (física do barco só pelo integrador do smoke) nem clientes:
  câmera, analógico dirigindo, skinning no ViewportFrame, toque no LANÇAR -> testar no celular.

## Região 1 refeita (2026-12-14) — Story: WILD-REGIAO1-FIX
- **Causa do chão azul-claro no celular:** `terrain.Decoration = true` por script em `Mundo.agua`. O servidor ao vivo recusa
  e o passo "mundo" morria ANTES do WriteVoxels (sem terreno, sem nuvens: o céu aparecia por baixo da doca). A sessão de
  Luau Execution aceita, então os smokes passavam. Agora: Terrain com Decoration no arquivo (build.py), Mundo escreve o
  terreno primeiro e cada parte roda protegida; mock e lint recusam Decoration. Também: **Pebble não é material de
  Terrain** (WriteVoxels troca em silêncio, SetMaterialColor recusa): cascalho = Limestone tingido (`Ambiente.MATERIAL`).
- `Shared/Ambiente` (dados): cores dos materiais, faixas da margem (cascalho -> campo -> floresta), leito por profundidade,
  corredeiras (x -208..-160 e 234..272), neve > ~112 studs, efeitos e ciclo de chuva (`Ambiente.chuva(t)`, 900 s).
- `Modules/AguaEfeitos` (espuma/borrifo nas corredeiras, anéis nas estacas, cachoeira; 32 emissores) e
  `Clima.client` (gotas, respingos e anéis na água, nuvens fecham; não toca no Lighting). Água: cor 20,72,60, transp. 0.62,
  reflexo 0.3. Luz (build.py): manhã 10.2, Atmosphere azul 0.27/haze 1.3/glare 0.18, efeitos leves.
- Vegetação: 160 árvores (104 abetos), raycast no Terrain + alinhamento à normal (686/687 peças). 884 instâncias, ~563k tris.
- Sonda real: `tests/sonda_agua.luau` (`--script ... --saida`) -> `production/qa/wild-agua-diagnostico.json` (v10 = antes).
  Smoke Saved 14: 60/60 -> **Published v14**. Renders `wild-regiao1-*.png` (aproximação three.js).
- **Pendente (olhos do dono no celular):** tom da água/margens, densidade x desempenho (563k tris), flores (não há malha de
  flor; só a grama do Terrain), anéis com textura de fumaça (não há textura de anel), beira rasa de meio voxel (108 colunas).

## Lojas (2026-12-14) — Story: WILD-LOJAS
- **Catálogo** `Config.LOJA` (7 barcos: jon14 grátis, canoa, cabine, lancha, traineira + VIP esportiva/exploração por passe;
  5 varas; 5 molinetes, lendário por passe; 5 iscas em pacotes, dourada por produto). Regras puras `Shared/Loja`.
- Barco sem malha (`Ids.modelos.barco_<id>` = 0) e Robux com id 0 = "Chegando em breve" (não compra, não nasce, não erra).
- **Save v2** (`Shared/Esquema`): `loja` (posse, estoque de iscas, equipados) + `recibos`; migração v1 -> v2 e saneamento.
- **Servidor** `Modules/LojaServico` (moedas, equipar, passes, ProcessReceipt idempotente + DataStore `WildWaters_recibos`),
  `Modules/LojasMundo` (Loja de Barcos a leste do píer, Loja de Pesca ao norte da peixaria; madeira, telhado, placa,
  vendedor, prompt). Spawner cria o barco escolhido (`BarcoModelo.criar(cf, id)`; física por `Loja.paramsBarco`).
  Pesca usa vara x molinete (alcance, tensão, recolher) e sorte (vara + molinete + isca, `Pesca.pesosRaridade`); 1 isca por fisgada.
- **UI** `LojaUI/Painel` + `Loja.client` (abas, cards 3D, barras com Facet Icons, botões Buy/ShopIcon/VIP do pack dev-supply).
  Renders `production/qa/evidence/wild-loja-*.png` (vista 3D = imagem do jon14 no render).
- **Robux:** produto `isca_dourada` 3745520157 criado pela Open Cloud; passes = 403 (chave sem escopo game-pass): passos em
  `design/robux-produtos.md`. Ferramenta idempotente `tools/criar_robux.py`.
- Smoke real Saved 15: 70/70 (inclui compra salva no DataStore, equipar, barco escolhido) -> **Published v15**.
- **Pendente:** ids das malhas dos barcos novos (outro agente), ids dos passes, `carga` do barco ainda só informativa,
  conferir no celular as vistas 3D e o toque nos cards.

## Barcos novos (2026-12-14) — Story: WILD-BARCOS
- `tools/modelagem/barco_tipos.py` (chamado pelo barco_param.py quando barcos.json tem "tipo"; jon14 intacto): casco paramétrico
  (quina viva -> bojo redondo, trincado, tiras) + kit de acessórios. Models Approved em `assets/modelos/ids.json`:
  barco_canoa 121235075017506 (6.7k tris), barco_cabine 124826528089161 (7.0k), barco_lancha 128612309363609 (6.8k),
  barco_traineira 87292610353341 (7.1k), barco_vip_esportiva 81496284824494 (9.0k, 2 motores), barco_vip_exploracao 104017969622827 (6.8k).
- **Importante (sonda real `production/qa/wild-barcos-sonda.json`):** o upload Open Cloud DESCARTA empties folha: SeatDriver,
  SeatPassengerN, Esteira e Proa não viram Attachment (Motor/Propeller sobrevivem só como Model). Quem monta o barco cria os
  Attachments a partir de `assets/exportado/<k>_info.json` (`anexos.*.roblox`, `centro_caixa_roblox` por malha, `motores`,
  `pontos_casco_roblox`, `caixa_colisao_roblox`). Traineira: hélice fixa no casco (`helice_gira_com_motor: false`), leme = Motor_Metal.
- Evidência: `wild-barco-<k>-*.png`, `wild-barcos-novos.png` (v1 = 1º passe).
- **Dirigíveis (WILD-BARCOS):** `build.py` gera `Shared/BarcosDados` dos `<k>_info.json` (bancos, esteira/proa, centros das malhas,
  motores, caixa de colisão, pontos de empuxo). `BarcoModelo`: malha no centro do info (giro do upload por encaixe; atributo
  `EncaixeMalha`), malhas Massless/sem colisão + Casco = caixa do info, VehicleSeat/Seats nos bancos, `EixoMotor[n]/EixoHelice[n]`
  por motor (traineira: hélice fixa no casco), Popa/Proa do info com rastro x boca/5,2 (atributo `Rastro`), `Conves` (saída em pé).
  `Loja.paramsBarco`: pontos e calado do modelo (CALADO da física desconta a altura média dos pontos; `CALADO_ALVO` = calado).
  `Loja.assentos` = bancos do modelo (canoa 3, cabine 4, lancha 5, traineira 4, VIP esportiva 4, VIP exploração 4 — o card
  usa isto; `desc` da VIP exploração ainda diz "5 lugares"). Spawner: vaga pela pegada (borda esquerda + popa do jon14; recusa
  píer/cabeça em T, outro barco, leito; desliza para o rio até 14). Câmera afasta x comprimento/14. jon14 intacto.
  Testes `tests/test_barcos.lua`; smoke com checks por barco (compra, malha, escala, colisão, assentos, saída, calado).
  VIP: passes com id 0 -> "em_breve": no jogo o VIP só nasce quando os ids dos passes existirem (o smoke força a escolha).
  Smoke real Saved 16: 120/120 (escala medida = dims do info nos 6; flutua no calado; saída no píer) -> **Published v16**.
  **Não conferido:** sem solver na Luau Execution (dirigir, leme/hélice e rastro só no Studio/celular); bancos todos de frente.

## Peixes novos (2026-12-14) — Story: WILD-PEIXES
- `tools/modelagem/peixe_param.py` agora é multiespécie (dados em `peixes.json`, `herda` = espécie mãe): nadadeiras como dados
  (dorsal espinhosa com entalhe, adiposa, caudal bifurcada/quadrada/heterocerca), barbilhões, fenda da boca, dentes, escudos,
  musgo/algas, pintas 2D, mapa emissivo. Mesma cadeia Root->Head->Spine1-4->Tail, <= 2 influências, mapas 1024.
- **Causa do brilho nas costas da carpa:** o mapa de rugosidade saía TODO ZERO (trocar o colorspace da imagem recém-assada apagava
  o buffer) -> peixe espelhado. Corrigido (lido antes, convertido de sRGB). Nadadeiras sem AO de folha fina, raios suaves.
- Models Approved (`assets/modelos/ids.json`, chaves `peixe_<key>`): black_bass, truta, salmao, bagre, lucio, koi_dourada,
  esturjao_ancestral, truta_espectral, lucio_musgoso, peixe_aurora (chave `peixe_peixe_aurora`) e `peixe_carpa` (carpa v6;
  `modelos.carpa` continua no v5 até a integração trocar). Faixas reais de comprimento/peso em `<key>_info.json` (`especie`).
- Truta Espectral (alpha do corpo 0.8) e Peixe Aurora: `emissivo: true` + `texturas/<key>_emissivo.png` (Neon/glow no jogo).
- Evidência: `production/qa/evidence/wild-peixe-<key>-{1-lado,2-topo,3-34,4-cabeca}.png`, folha `wild-peixes-novos.png`.
- **Pendente:** boca frontal do bagre/black bass (disco plano com listras claras no close), cabeça do bass ainda estreita;
  ligar NadoPeixe por espécie (`nado` no info) e trocar a carpa tingida no Config (integração, outro passo).

## Peixes no jogo (2026-12-14) — Story: WILD-PEIXES (integração) -> **Published v19**
- `build.py` gera `Shared/PeixesDados` dos `<key>_info.json` (faixas reais, classe, nado). `Config.ESPECIES` (12): carpa (v6; `modelos.carpa`
  também), bagre, truta, black_bass, salmao, lucio, koi_dourada, esturjao (Épico, Deep Waters, SEM malha própria: usa a do Ancestral; fica
  por causa dos saves), Míticos truta_espectral/lucio_musgoso/esturjao_ancestral (presos a Misty Lake/Wild Forest/Deep Waters, regiões
  fora do mapa) e Secreto peixe_aurora (`regioes["*"]`, só noite `ClockTime >= 18,5 ou < 5,5` ou chuva >= 0,3; o jogo não tem ciclo dia/noite:
  hoje só a chuva libera). `regioes = { [r] = peso }`: truta/lúcio visitam o rio com 0,3. Comprimento = interpolação em kg^(1/3) nas faixas.
- `Modules/Modelos`: um LoadAsset por malha -> `RS.Modelos.Peixes.<id>` { Centro (PrimaryPart, pivô), Fish virado 180° (o upload sai de
  cabeça em +Z; PivotOffset NÃO sobrevive ao Clone) }. Máscara emissiva NÃO veio no upload (`rbxassetid://6`): Aurora/Espectral = PointLight;
  Espectral transp. 0,2 + núcleo Neon. `NadoPeixe.de(id)` = onda do info, eixo Z local (conferido nas 11). Cardumes por região; píer = 2 de
  cada espécie do rio. Cartão e mão no comprimento pescado. `Modules/Anuncios`: Lendário+ -> remoto `Anuncio` (chat de sistema + faixa),
  Mítico+ -> partículas no pescador + contorno do cartão. Testes `tests/test_peixes.lua` (216); total 892.
- Smoke real Saved 19: 171/171 (moldes, frente, nado, captura forçada de cada espécie, anúncio) -> Published v19 (17 e 18 falharam na frente).
  Renders `production/qa/evidence/wild-captura-*.png` (vista 3D = render Blender). Sondas `production/qa/wild-peixes-sonda{,2}.json`.
- **Atenção economia:** pesos novos (carpa 1-30 kg) mudam o peso médio -> preço por kg menor que antes. **Não conferido:** brilho/translucidez
  e nado no cliente (Studio/celular), chat do TextChatService.

## Região 2 "Lago da Névoa" (2026-12-14) — Story: WILD-REGIAO2 -> **Published v21** (smoke real Saved 21: 188/188)
- `Shared/TerrenoLago` (puro; `Terreno.coluna` chama para x >= 286, costura de 20 studs): estreito ~70 (paredões, beiral
  norte), bacia ~500x380 em (640, 0), baías, praia de pedra, falésia NE, 4 ilhas, clareira da pousada, poço fundo das vagas,
  plataforma do chalé; moldura até x 1050 (`MOLDURA.X1`), parede leste x 1000. Canal 4,4 no meio da corredeira 2 (espuma nos lados).
- `REGIOES` por zonas x/z (`Pesca.regiaoEm(x, z)`), misty_lake = "Lago da Névoa"; `CARDUMES.ZONAS_LAGO`.
- Malhas `tools/modelagem/lodge_param.py`: pousada 2,3k tris (`lago_pousada` 125699759975561), cabana 1,3k (`lago_cabana`
  120230847070354), cores/material aplicados no jogo; `Modules/Lago` (encaixe do giro do upload, placa, doca com spawner
  `Barcos.pedirNaDoca`, trapiche, névoa 8 emissores). Vegetação do lago (semente própria); rio perdeu 20 árvores longe da
  água: 1186 instâncias, ~745k tris (real). `Regiao.client`: só Atmosphere Density/Haze/Color + WaterColor, faixa e HUD.
- Testes `tests/test_lago.lua`; smoke `lago` (água, histograma, malhas, doca, fisgada, rota da traineira por raycast).
  Renders `production/qa/evidence/wild-regiao2-*.png` (aproximação three.js).
- **Pendente:** o paredão do estreito fecha a clareira da pousada por trás (limitar ao trecho onde o estreito é a água mais
  perto); tinta da água e névoa só conferíveis num cliente (Studio/celular); cores provisórias (art-director).

## Dia/noite e economia (2026-12-14) — Story: WILD-TEMPO-ECONOMIA -> **Published v20** (smoke real Saved 20: 177/177)
- **Ciclo** `Shared/Tempo` (puro) + `Config.TEMPO`: 20 min = nascer 100 s (5-7 h) + dia 660 s + pôr 100 s (17-19 h) + noite 340 s.
  `Modules/Tempo` (servidor): workspace `TempoDia` (s do ciclo), `Hora`, `Noite` a cada 0,5 s; acende/apaga o que tem o atributo
  `LuzNoturna` (2 lampiões na cabeça do píer, lâmpada de cada loja e do peixeiro); Sky `WildCeu` com lua se o lugar não tiver Sky.
  `Tempo.client`: segue o servidor (`Tempo.seguir`), grava SÓ ClockTime/Brightness/Ambient/OutdoorAmbient/ExposureCompensation
  (quadros-chave `Config.TEMPO.LUZ`, chuva escurece), vaga-lumes nas margens à noite seca, relógio sol/lua abaixo das moedas.
  Atmosphere = `Regiao.client` (Região 2). A noite da pesca (Aurora) vem da hora do servidor (Boot `ambiente`).
- **Economia** (`design/economia.md`): preço = base × (peso/médio)^0,5 × mult (carpa 6,4 kg = 44, era 13); bases subiram, koi 20;
  sorte das varas/molinetes maior; canoa 2.000, carbono 3.000, forte 4.500, cabine 8.000, titânio 12.000, pro 18.000,
  mestre 45.000, traineira 75.000; isca artificial 150, ova 500, isca dourada sorte 0,25. ~150-215 moedas/min por tier.
  Simulador `tests/economia_sim.lua` + `tests/test_economia.lua`; `tests/test_tempo.lua`.
- **Não conferido:** visual da noite/nascer/pôr e dos vaga-lumes no celular; lua do Sky criado por script; Lago da Névoa fora das metas.

## PAUSADO (2026-12-16) — o dono pediu outro jogo
- **No ar:** versão 21 (Rio Esmeralda + Lago da Névoa, 7 barcos, 12 peixes, lojas, dia/noite, economia nova).
- **Pendente:** vara de ponta-cabeça na mão (grip do Tool / rotação do upload da vara 72283186567914);
  Floresta Selvagem e Águas Profundas (regiões 3-4); clareira apertada atrás da pousada do lago;
  passes VIP (a chave não tem escopo de game pass; ver design/robux-produtos.md); teste real no celular
  (física do barco, noite, névoa, brilho dos peixes).
