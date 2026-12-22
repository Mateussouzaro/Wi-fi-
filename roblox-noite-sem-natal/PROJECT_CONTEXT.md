# NOITE SEM NATAL: contexto do projeto

Survival horror de Natal original para Roblox. **Universo 10780913958 / lugar raiz 134205211375844**, criador usuário
7901217110. Nunca tocar outro universo. Nunca publicar sem pedido do dono. Layout Rojo e ferramentas copiados de `roblox-wild-waters`
(`build.py` gera `Shared/Ids.luau` + `Shared/SombraRig.luau`; `tools/rbxl.py`; `tools/modelagem/enviar_malha.py`; `tools/sonda_no_roblox.py`).

## Regra de PI
O monstro é **O Sombra**, personagem ORIGINAL: pelo PRETO com pontas cinza-geada, máscara de porcelana rachada com sorriso
costurado em linha vermelha e olhos vermelhos, casaco vinho rasgado. **Não pode lembrar o Grinch**: nada de pelo verde,
nariz achatado, rosto ou sorriso do Grinch.

## O Sombra (2026-12-16) — Story: NOITE-SOMBRA
- Gerador Blender 4.0.2 headless: `tools/modelagem/sombra_param.py` (+ `sombra_geo.py` geometria, `sombra_tex.py` UV/bake/
  export, `sombra_render.py` previews + andar, `noite_comum.py` copiado do wild_comum). Saco: `saco_param.py`.
- Corpo: UMA malha skinned (`assets/fonte/sombra.blend`, objeto `Sombra`, 7 slots Pelo/Casaco/Mascara/Olhos/Botas/Metal/Gorro),
  **14.927 tris**, ≤ 4 influências (pesos por calor + cópia do vértice mais próximo para tufos/botas, casaco/gorro analíticos).
  Pelo = tufos de seção triangular (opacos, sem alpha: o upload não garante AlphaMode) com UV num atlas de faixas pintadas
  (fios, pontas de geada) + mapa normal de fios. Barra do casaco em geometria serrilhada, 6 furos queimados.
- Rig R15: HumanoidRootPart, Lower/UpperTorso, Head, braços Upper/Lower/Hand + 4 dedos × 3 ossos (garras no 3º), pernas
  Upper/Lower/Foot, CoatFront/Back L/R 1-2, HatTip1-2 (50 ossos). Pose de repouso: `assets/exportado/sombra_rig.json`.
- Texturas 1024 (`assets/exportado/texturas/sombra_<mat>_{cor,normal,rugosidade}.png`, normal OpenGL, rugosidade R=G, B=metal,
  `sombra_olhos_emissivo.png`). Máscaras: `mascara_<variante>_*`. Cores provisórias (art-director decide).
- Export: o corpo sai DIVIDIDO por material (uma SurfaceAppearance por MeshPart no Roblox), todas as partes no mesmo esqueleto.

## Ids (Approved, `assets/modelos/ids.json` -> `Ids.modelos`)
sombra_corpo **95723610737348** (v2; v1 73705084329864 = sombra_corpo_v1) · mascara_costurada 106259221587395 · mascara_rasgando 137390085606899 ·
mascara_mandibula 121479654498395 · saco 135588057145352 (5,5k tris: saco, correntes, presentes).

## Sonda real (`production/qa/noite-sombra-sonda.json`, Luau Execution somente leitura, nada publicado)
- 50 ossos e 7 MeshParts skinned com SurfaceAppearance (cor/normal/rugosidade/metal) sobreviveram; 7 Motor6D + RootPart.
- **O upload gira 180° em Y** (cabeça e máscara em +Z): aplicar `CFrame.Angles(0, math.pi, 0)` no pivô ao montar.
- Trocar expressão: `Sombra_Mascara` Transparency = 1 e soldar a máscara variante (RigidConstraint) ao osso Head
  (offset em `sombra_info.json` -> `mascaras.*.centro_caixa_relativo_osso_Head_roblox`, antes do giro).
- Olhos: usar Material Neon vermelho + PointLight em `Sombra_Olhos` (o emissivo do glTF não é garantido).

## Evidência
`production/qa/evidence/noite-sombra-{frente,lado,costas,34,mascaras,garras,saco,andar}.png`, `noite-sombra-andar.mp4`, folha `noite-sombra.png`.

## Pendente
- Animação procedural em Luau (Bone.Transform) com os mesmos eixos do preview do andar; conferir no Studio/celular
  (sombras dos tufos, brilho dos olhos, desempenho de 7 partes skinned). Pelo ainda lê como tufos pontudos de perto.
- Outro agente: casa da vila e props (`tools/modelagem/casa*`, `props*`).

## Vila: casas e props (2026-12-16) — Story: NOITE-VILA
- Geradores Blender 4.0 (`tools/modelagem/`): `vila_texturas.py` (texturas procedurais numpy, sem terceiros: madeira, telhado,
  neve, tijolo, vidro, gelo, atlas `vila_decor.png` com a placa "Brinquedos"), `vila_kit.py` (kit de geometria, colisão),
  `casa_param.py` (casa_vila 10,6k tris, chale 4,0k, loja 5,8k), `props_param.py` (14 props, textura assada com neve + AO).
  `vila_base.py` = cópia do `wild_comum.py`. Rodar da pasta do jogo: `blender -b --factory-startup --python tools/modelagem/<x>.py`.
- Casas: partes Madeira/Telhado/Neve/Gelo/Tijolo/Vidro/Decor/Luzes_<cor>, Door + Door_Back (pivô na dobradiça),
  HidingSpot_Wardrobe/HidingSpot_Bed, Collision_Walls/Floors/Furniture/Door/Door_Back (proxies). `assets/exportado/<k>_info.json`:
  dobradiças, esconderijos (centro/entrada), cômodos, lâmpadas por cor + 8 PointLights sugeridas, caixas de colisão (CFrame), spawn.
- 17 Models Approved em `assets/modelos/ids.json` (chaves `vila_*`). Evidência: `production/qa/evidence/noite-vila-*.png`, `noite-vila-kit.png`.
- **Não conferido no Studio:** giro/escala do upload, se o TextureID com repetição (UV > 1) ladrilha nas casas, MeshParts das
  colisões, Neon das luzes. Boneco de neve pouco assustador de longe; guirlanda e boneca simples.

## Fatia vertical Capítulo 1 "A Chegada" (2026-12-16) — Story: NOITE-FATIA — NÃO PUBLICADA
- Código: Shared (Config, Mapa, Terreno, SombraIA, Percepcao, Respirar, Rodada, Objetivos, Textos, AnimSombra, VilaDados gerado),
  Modules (Boot, Modelos com giro de 180° desfeito, Mundo, Vila, Construcoes, Floresta, Portas, Esconderijos, Jogadores, Itens,
  Sombra, Medo, Partida, Teste = gancho TesteNoite do smoke), cliente (Interface, Cliente, Sombra, Clima, Medo .client).
- Testes `bash tests/run_all.sh`: 522 checks, 0 falhas; lint 0 erros. Ferramentas travadas em 10780913958/134205211375844.
- **A sessão de Luau Execution não roda os Scripts do lugar** (Wild Waters também: autoRun false): o smoke sobe o Boot uma vez.
- **PUBLICADA 2026-12-16 (Published 11)** depois do smoke real Saved 11 PASSOU 51/51 (`production/qa/smoke-noite-11.json`).
  Nome "Noite Sem Natal", serverSize 4, ícone 129662064207766 + miniatura 96217999834262 e descrição em português (`marketing/enviar_capa.py`).
- Caminho nas casas (corrigido): sonda `tests/sonda_portas.luau` -> `production/qa/noite-portas-sonda.json`: agente 2,2/7,2 só 6/20 portas;
  **1,5/5 = 20/20** (Config.SOMBRA.PATH). Causa = tamanho do agente (não a porta PassThrough nem o degrau). Sonda do terreno:
  superfície = altura da coluna + 2; o terreno cobria o assoalho térreo -> colunas sob os pisos térreos em MUNDO.CHAO_SOB_PISO = -2.
  O Sombra se curva no vão (atributo Agachar, AnimSombra.agachar). Smoke exige ida e volta em todas as 20 portas.
- Sons: 16 sons originais procedurais + texturas floco/pegadas (`tools/gerar_sons.py`, `assets/audio`, `assets/imagens`), todos
  Approved e ligados (sino e passos 3D no Sombra, portas, chave, página, coração ao prender a respiração, passos do jogador, caixinha
  de música = camada calma, drone = tensão, perseguição). Smoke confere carga (ContentProvider + duração).
- Renders da UI: `production/qa/evidence/noite-ui-*-{celular,pc}.png` (o render não interpreta RichText: a lista do time aparece com tags).
- Pendente: ver no Studio/celular (animação dos ossos e o agachar, volumes/mixagem dos sons, cor das casas, luzes); test_boot
  "gancho mede o encaixe da porta" falhou 1 vez em ~5 execuções (intermitente, não investigado).

## "Pegou" (2026-12-16) — Story: NOITE-PEGOU — PUBLICADA (Published 12, smoke real Saved 12 PASSOU 60/60)
- Estilo "mordida com corte" (escolha do dono): sem sangue, sem partículas, sem gore. `Shared/Abocanhar` (máquina pura
  INICIO->AGARRAR 0,7 s->MORDER 1,1 s->SOLTAR 0,7 s->FIM, timeout 4 s, aborto), `Modules/Pegada` (servidor), Config.PEGOU.
- Regra: devorado = CAÍDO como antes. Pedaços = cópia do personagem sem juntas (some em 8 s); o corpo real volta como espírito
  semitransparente onde caiu e os colegas reanimam na janela de sempre. Uma sequência por vez; escondido nunca é agarrado;
  respiração falhada tira do esconderijo e agarra. IA pausada (Sombra.agarrar/soltar, trava própria) e volta em RETURN/SEARCH.
- Cliente: vítima com câmera na mandíbula, tremor, clarão vermelho, coração para, tela "O SOMBRA TE PEGOU" 2 s; colegas: sino,
  grito 3D e tremor pela distância. Som `grito` procedural (gerar_sons.py, último na lista: os outros ficam idênticos).
- Testes: tests/test_pegou.lua (106) + tests/boot_mock.lua (Boot do mock compartilhado). Render: `noite-pegou-{celular,pc}.png`.
- Não conferido no Studio/celular: ponto da mão (Config.PEGOU.MAO) vs. a pose do braço, leitura da câmera de perto, mixagem do grito.

## Lobby e salas (2026-12-17) — Story: NOITE-LOBBY — PUBLICADA (Published 13, smoke real Saved 13 PASSOU 78/78)
- Um lugar, dois modos (`Shared/Modo`): servidor público = LOBBY (`Modules/Lobby`: garagem à noite, 4 ônibus = salas de 1 a 3,
  placa n/3 + contagem, Sair, capa no outdoor = Ids.imagens.capa 96217999834262); reservado (PrivateServerId sem dono) = PARTIDA
  (sem votação: começa quando a sala chega ou em 20 s; fim -> volta ao lobby em 15 s ou botão; excesso > 3 volta). DEV (votação
  antiga) = testes/smoke/Studio (`ServerStorage` atributo ModoDev força). `Shared/Salas` (máquina pura), `Modules/Viagem`
  (ReserveServer + TeleportAsync injetáveis, 3 tentativas; TeleportInitFailed devolve à sala). Números em Config.SALAS/PARTIDA.
- serverSize 12 (lobby); Players.MaxPlayers não muda por script: a partida é limitada pela sala + Partida.entrar.
- Sessão de Luau Execution tem PrivateServerId e dono 0 (pareceria PARTIDA): o smoke força os modos.
- **Não provado:** o teleporte real (Studio e Luau Execution não teleportam): só jogando o jogo publicado com 1-3 contas.
- Evidência: `noite-lobby-{sala,viagem,fim}-{celular,pc}.png`, preview Blender `noite-lobby-preview-{frente,alto}.png`
  (`tests/dump_lobby.lua` -> `tools/modelagem/lobby_preview.py`). Testes: test_lobby (63) + test_lobby_mundo (44).

## Medo + primeira pessoa (2026-12-17) — Story: NOITE-MEDO — PUBLICADA (Published 14, smoke real Saved 14 PASSOU 87/87)
- Diretor de tensão (`Shared/Diretor`, puro, servidor, por partida): tensão 0-100 (distância, visão, perseguição, sozinho,
  progresso, tempo sem susto); CALMA->TENSAO->SILENCIO->PICO->ALIVIO com recargas (global, por evento), sustos <= 1 (Normal) /
  2 (Alta) por partida, nunca em escondido nem com "Reduzir sustos". `Modules/Medo` executa (assombrações, espreita, ataque do
  pico com arrancada avisada, sustos "atrás"/"janela" via `Sombra.aparecer/sumir`). Números: Config.DIRETOR/ESPREITA/ATMOSFERA.
- SombraIA: estado STALK (para quando olhado: `Shared/Espreita` produto escalar), memória do último esconderijo, arrancada.
- Cliente: `Assombro.client` (atmosfera, lua vermelha, drone, abafado, vinheta/grão/geada, bonecos/boneca/caixinha/rádio...),
  `PrimeiraPessoa.client` (mão com a lanterna, balanço + passos, respiração, FOV), `Shared/Camera` (LockFirstPerson na partida,
  livre caído/apagado e no lobby; StarterPlayer.CameraMode no build.py). Configurações: Intensidade do medo, Reduzir sustos.
- 13 sons + 4 imagens novos (gerar_sons.py). Testes test_medo (95) + test_medo_boot (32). Renders `noite-medo-*.png`.
- Não conferido no Studio/celular: posição das janelas (aproximada), mão/lanterna em primeira pessoa, mixagem, sensibilidade
  do toque (só o mouse usa a configuração).

## Câmera estável (2026-12-17) — Story: NOITE-CAMERA — PUBLICADA (Published 15, smoke real Saved 15 PASSOU 88/88)
- Causa: a câmera do Roblox lê Camera.CFrame.LookVector a cada quadro; respiração (PrimeiraPessoa) e tremores (Medo/Assombro)
  eram multiplicados por cima e nunca tirados = deriva/chicote. Lobby em primeira pessoa: Cam.LOBBY min 0,5 herdava o zoom 0,5
  do StarterPlayer (LockFirstPerson) e o toque no modo Follow girava com o boneco. Lobby de dia: Boot saía antes do Ambiente.
- Agora: `StarterPlayerScripts/CameraControle` (ModuleScript) é o ÚNICO escritor de Camera.CFrame (Custom) e FieldOfView:
  "NoiteCamLimpar" (Camera-1) tira os efeitos do quadro anterior, "NoiteCamEfeitos" (Camera+1) aplica `Shared/Camera.efeitos`
  (puro, limitado) uma vez; tremer/tranco por API. Lobby: Classic zoom 6-22, DevTouchCameraMode Classic, sem efeitos, Ambiente
  noturno (Lobby passo "noite"). Vinheta vermelha = Camera.vinheta (só < 38 studs). Config.CAMERA; configuração "Balanço da
  câmera" (Desligado/Baixo/Normal, padrão Baixo); Reduzir sustos limita. Trocas de câmera misturam em 0,4 s.
- Testes: tests/test_camera.lua (39: idempotência sem deriva, prova do bug antigo, limites, lobby, configurações, vinheta).
- Não conferido no celular: sensação do balanço Baixo, leitura da noite no lobby.

## PAUSADO (2026-12-22) — o dono pediu outro jogo
- **No ar:** versão 15 (capítulo 1, lobby com ônibus 1-3, primeira pessoa, passe de medo, câmera estável). Usa o Sombra v2.
- **Salvo e NÃO publicado: Sombra v3.** Modelo, máscara quebrada, sons do corpo e apresentação (`Shared/Presenca.luau`,
  `AnimSombra`, rastejar, trancos). Testes offline: 1696 checks, 0 falhas.
- **ATENÇÃO antes de publicar este HEAD:** o v3 ainda não foi enviado ao Roblox. `assets/modelos/ids.json` aponta para o v2,
  mas `SombraRig.luau` já tem a pose de repouso do v3. Enviar corpo + máscaras do v3 e atualizar os ids primeiro.
- **Falta no v3:** envio e sonda no servidor, passes de ajuste nas fotos, checagens novas no smoke real, publicar.
- **Depois:** Floresta, Fábrica, Mansão, Subsolo; capítulos 2-5; 4 finais; sensibilidade do toque na primeira pessoa;
  `test_boot` ("gancho mede o encaixe da porta") falha às vezes (~1 em 5).
