# FACELESS [HORROR] — contexto do projeto
Terror cooperativo original para Roblox, 1-4 jogadores, primeira pessoa, celular primeiro. Pedido do dono: 2026-12-22.
**Universo 10780697961 / lugar 112805580385076** (dono 7901217110). Nunca tocar outro universo. O FACELESS está no ar ali desde a versão 12
(o Linha 13, que ele substituiu com autorização do dono, está em `roblox-linha-13/backup-v9`). Só publicar o que passou no smoke real.
Base de código e ferramentas: copiar de `roblox-noite-sem-natal` (não alterar aquele jogo). Ler as lições no PROJECT_CONTEXT dele.

## Regra de originalidade (vale para todos)
`design/referencias/` (local, fora do git) traz imagens de OUTROS jogos e artistas: servem para clima, proporção, luz e material,
nunca para copiar um desenho. Proibido: terno preto com gravata em figura sem rosto (Slender Man); mandíbula esticada com olhos brancos
em corpo nu pálido (SCP-096); cachorro/persianas/nome/capa do GOOF; tapete hexagonal do Overlook; marcas e placas de outros jogos.
Recursos de terceiros só CC0 (Poly Haven, ambientCG), anotados em `docs/LICENCAS.md`.

## O FACELESS (o monstro)
- 10 studs (2,80 m; 1 stud = 0,28 m), magérrimo, coluna saltada, costelas, tendões, braços até abaixo do joelho, dedos longos de
  4 falanges visíveis e deformados. Pele cinza enrugada, úmida, veias; PBR.
- Cabeça ovalada totalmente LISA: sem olhos, nariz, boca, orelhas; só relevo de pele esticada sobre o crânio.
- Roupa original: **uniforme de mensageiro do Hotel Blackwood de 1997** (casaco curto vinho com duas fileiras de botões de latão,
  dragonas desfiadas, calça escura com friso), podre, rasgado, pequeno demais para o corpo; descalço.
- Perseguição: o rosto rasga em **cinco pétalas de carne** (pedido do dono em 23/12, com imagem), garganta preta com uma coroa de dentes longos de marfim.
  Fechado continua liso. Carne vinho-escura molhada, sem sangue escorrendo e sem gore. Para ser nosso e não o Demogorgon: pétalas irregulares da pele
  cinza dele, poucos dentes soltos nelas, uniforme de mensageiro.
- Animações: parado (inclina a cabeça devagar), andar, correr, perseguir, espiar na porta, rastejar, atacar, abrir o rosto.

## Hotel Blackwood (1997) — planta alvo
Pé-direito 12 studs (saguão 26), corredor 10 de largura, porta 5 x 8,5, paredes de 1 stud.
- **Térreo:** saguão/recepção com escadaria, 2 elevadores de grade, escritório, sala de segurança, restaurante, cozinha.
- **1º andar:** corredor longo em L, 8 quartos com banheiro, passagem de manutenção, passagem secreta entre dois quartos.
- **Subsolo:** corredor técnico azulejado, geradores, lavanderia, porão, laboratório escondido, estacionamento (fuga). Dutos e escada de emergência.
- Luz: âmbar quente das arandelas contra azul frio; sombras fortes; lanterna decide o que se vê. Após a energia voltar, a luz muda.

## Capítulo 1 (20-30 min)
Chave da recepção -> energia (geradores) -> 3 fusíveis (um por zona: quartos; restaurante ou cozinha; lavanderia ou porão; às vezes dentro de um móvel fechado) -> sala de segurança -> gravações -> código do elevador
-> identificar a imitação -> fuga pelo estacionamento. Abertura: "Vocês entraram em quatro... mas cinco vão sair." (ajustar ao nº de
jogadores: N entraram, N+1 vão sair).

## IMITAÇÃO
Usa HumanoidDescription do colega (nunca voz real). Sinais para descobrir: não pisca a lanterna, passo sem som, não responde ao gesto,
mensagem repetida, reflexo errado no espelho. Falas falsas rotuladas como mensagem do jogo, nunca como chat real do jogador.
- **Como ficou (etapa 2a, `Config.IMITACAO`):** digitado o código, o saguão apaga e quatro reflexos dos vivos (sozinho: quatro de você) ficam de pé no
  escuro. Cada um obedece ao dono (lanterna, agachar, cair, virar); um não: é ele. Apontar o certo abre o elevador (+10 fichas, 14 s de folga); errar
  quebra o reflexo e ele surge e caça; três erros (150 s por roda contam como erro) abrem o elevador com ele atrás. Nunca tranca o capítulo.
- Em grupo, durante a ronda, quem está a mais de 45 studs de todos pode ver um "colega" que não é ninguém (`Modules/Imitacao`), sempre rotulado.

## Etapas
1. **Fatia publicada para o dono testar no celular:** lobby + elevador-sala, saguão, corredor, 4+ quartos, segurança, geradores,
   estacionamento, monstro com IA completa de caça e esconderijos, objetivos do começo ao fim.
2. **2a, só código (no ar desde a versão 35):** imitação, espiar, memória, fingir que foi embora, apagar o trecho, rastejar. **2b, parte 1 (no ar desde a versão 39):**
   restaurante, cozinha, lavanderia, fusíveis por zona, sustos dos cômodos, 12 papéis. **2b, parte 2 (no ar desde a versão 42):** laboratório
   secreto com o susto do tanque, parede que corre entre 106 e 107, fundo falso do guarda-roupa do porão, ventilação só agachado, ele de rastro lá dentro, 13º papel.
3. Cinemáticas, loja (gamepasses), capítulos/dificuldade, legendas PT/EN, qualidade gráfica baixa-ultra, capa.

## Orçamentos (celular intermediário)
Malha <= 20k tris; monstro <= 18k no total; módulo de parede/porta <= 1,5k; móvel <= 3k; textura 1024 (móveis pequenos em atlas);
<= 8 luzes com sombra visíveis; StreamingEnabled; colisão em caixas próprias; <= 4 influências por vértice.

## Donos de pasta
- **Arte:** `assets/`, `tools/modelagem/`, `tools/materiais/`, `docs/LICENCAS.md`. **Código:** `src/`, `tests/`, `tools/*.py`, `build.py`, `config/`.
- Contrato dos modelos: `design/kit.md`; contrato dos materiais: `design/materiais.md`.

## O que já existe (24/12/2026)
- **Materiais:** 46 PBR + 31 decalques, `assets/materiais/materiais.json` (enviados). `tools/materiais/`.
- **Kit do hotel:** 270 peças / 1.327 malhas, `assets/modelos/kit.json` (enviado e aprovado; 51 são da etapa 2b). Módulos
  `tools/modelagem/kit_*.py`; `kit_previa.py` renderiza folha ou cena; `kit_enviar.py confere|envia [regex]`.
- **Quadros e câmeras:** `quadros.py` (pinturas), `cameras.py` (imagens dos monitores e das fitas), ids em `assets/modelos/imagens.json`.
- **Som:** `assets/audio/profissionais.json` (111 nomes, 277 gravações oficiais da Creator Store: Pro Sound Effects e APM) +
  sintetizados do código (`tools/gerar_sons.py`, ids em `config/ids.json`). Não reenviar o que o catálogo já cobre.
- **Fotógrafo do lugar:** `foto_lugar.lua` despeja o hotel como o servidor monta e `foto_lugar.py` renderiza qualquer ambiente
  (`todas`, `planta:<y>`, `--luz nao` = apagão com lanterna). Rodar depois de mexer na planta: mostra buraco, peça virada, móvel flutuando.
  Container novo não tem as texturas: `FACELESS_FONTES=<pasta> python3 -I tools/materiais/baixar_fontes.py`, `gerar.py` e `decalques.py` (2 min, precisa de scipy).
  Mudou uma peça? Apagar `<despejo>.aceso.blend` e `.apagado.blend`: o cache só compara a data do despejo e mostraria a peça velha.
- **Código (etapa 1 PUBLICADA em 23/12/2026, versão 12):** lobby com 4 elevadores, partidas de 1 a 4, capítulo 1 do começo ao fim, IA, cliente
  completo. Provas: `tests/run_all.sh` 101.537 verificações; no Roblox: partida 40/40 e lobby 18/18 (`production/qa/smoke-faceless-12.json`) e
  cliente 27/27 (`tools/testar_no_roblox.py ... --so cliente`). Prontos e desligados: gamepasses (faltam os ids), capítulos 2 a 5.
- **Página:** capa (desde 28/12 de volta ao rosto fechado, imagem 111548849650400, a pedido do dono; a da flor, 75247229920848, saiu porque o Roblox proíbe rosto desfigurado em ícone: não recolocar) e miniaturas `marketing/enviar_capa.py`; nome e descrição `marketing/pagina.py texto`; o tamanho do servidor (10 desde 28/12, mudado
  pelo dono; com mais de 100 o Roblox desliga a voz) e a classificação de conteúdo só o dono muda no painel (a chave responde 403).
- **Classificação de conteúdo:** questionário enviado pelo dono em 28/12, em análise no Roblox. Respostas certas para este jogo: violência sim (contra
  humanos, realista, com frequência e de perto, sem sangue); medo com frequência, com elementos aterrorizantes; compras com Robux sim (sem item aleatório,
  sem troca); o resto não (mídia, formato livre, feed, outras experiências, IA generativa, ponto de encontro, tema sensível). Se um recurso novo mudar
  alguma, o dono refaz. Conferir sem login: `games.roblox.com/v1/games?universeIds=10780697961` com esse id SOZINHO; `isContentRestricted: true` =
  ainda fechado para visitante (junto com outros ids a resposta engana e diz liberado). Até a análise, só maiores de 16 entram.
- **Trailer das redes sociais:** `marketing/trailer/` (cinemática de 40 s no Blender, vertical e deitada, com os avatares dos dois donos e de um amigo como
  os três personagens principais; `LEIA.md` explica). Não serve para a página do Roblox. O vídeo e as fotos dos avatares ficam fora do Git.
- **Monstro:** pronto, enviado e conferido no servidor (seção "Monstro").

## Monstro
- **Asset 75973891841569** (aprovado; `assets/modelos/ids.json` → `modelos.faceless`): 21.567 triângulos, 7 malhas `Faceless_{Cabeca,Flor,Maos,Corpo,Casaco,
  Calca,Fiapos}`, 98 ossos (66 do corpo, 32 do rosto), SurfaceAppearance nas sete. O 123043074336298 é o do rosto em fenda (serve de volta atrás).
- **No servidor:** a `RootPart` invisível (2×2×1, `CanCollide` ligado) fica no chão, entre os pés; os ossos são filhos dela. O modelo chega virado para
  +Z: desfazer com `CFrame.Angles(0, math.pi, 0)`. Os eixos dos ossos são os do Blender (erro 0,00001).
- **Poses:** `assets/exportado/faceless_poses.json`, 12 poses-chave, vão direto em `Bone.Transform` (R = Rz·Ry·Rx, graus). O rosto abre à
  parte, por cima de qualquer pose. Medidas e convenções: `faceless_info.json`. Repouso: `faceless_rig.json`.
- **Pôr em cena no Blender:** `faceless_jogo.montar("assets/fonte/faceless_montagem")` → (arm, obs, rig); `posar(arm, pose)`. Fonte: `assets/fonte/faceless.blend`.
- **Rosto:** cada pétala (U, R, RD, LD, L) tem os ossos `Face?1-4` + laterais A e B; `FaceG` = garganta, `FaceC` = topo do crânio. `AnimMonstro.florir` dá a
  cada uma a sua mola (rasga por baixo, a de cima por último, passa do ponto e assenta), `AnimMonstro.rosto` põe nos ossos com tremor; números em
  `Config.CORPO_MONSTRO.FLOR`. `Faceless_Flor` fica transparente com o rosto fechado. O susto entra pela garganta, com luz própria (`SUSTO.LUZ`).
  Pintura do celular: luz, brilho e sombra estão na cor (`faceless_carne.py`). O Roblox aprovou modelo, texturas e capa.
- **O Roblox não desenha o verso das faces** e ignora `doubleSided`; o Cycles desenha e esconde o defeito. Depois de mexer na malha: `faceless_furos.py`
  (limite 0,6%), e refazer `uv` + `assar` + `texturas` do atlas cujo número de faces mudou.
- **Refazer do zero:** `tools/modelagem/faceless_refazer.sh <pasta>` (só o rosto: etapas `flor uv:Flor carne`, ensaio idêntico ao entregue; o corpo foi testado de uma pasta vazia, casaco com caimento quase igual, não
  idêntico). A etapa `texturas` grava por cima das entregues; para testar, `SAI=outra_pasta`. Depois: exportar, furos, enviar, sonda, dados.

## Como o celular do dono mostra (medido no print da versão 12)
- O motor abre os moldes do kit com o pivô no meio da caixa: quem corrige é `Modelos.molde` (`WorldPivot`), não o arquivo. Sem isso o hotel afunda
  metade da altura de cada peça (versão 12; corrigido na 14). O que depende do motor (pivô, tamanho, posição) se mede no smoke real.
- Lá a luz é por blocos: clareia todos os lados da peça por igual, sem relevo, sem reflexo, e quase não cai até o fim do alcance. Uma lâmpada só vira
  um disco chapado: por isso `LuzDados` usa `aneis` (duas ou três luzes, uma dentro da outra). Volume vem da textura e da marca de sombra.
- A tela satura: luz quase branca, vidro mais escuro do que se quer ver. Conferir com `tools/modelagem/celular.py` (segundos, sem Blender) nas
  hipóteses A e B: a força do `Ambient` ainda não foi medida (falta um print de lugar escuro). O jogador tem a barra "Brilho" (`Config.BRILHO`).
- **Luz no ar (versão 23, 23/12):** em celular fraco não há Bloom nem névoa, então `LuzNoAr` põe um halo em cada lâmpada acesa, um feixe de luar em cada
  janela e o clarão do relâmpago (`CeuRegra`, igual para todos pelo relógio do servidor) com o trovão atrasado; a sombra das quinas são véus `sombra_quina`.
  Números em `Config.AR`, `LuzDados.halo` e `Marcas`. Provas: 114.476 verificações e `production/qa/smoke-faceless-21.json`.
- **Medido dentro do hotel, no escuro (quatro fotos do dono, 28/12):** aí as peças têm frente e costas (a lâmpada só clareia a face virada para ela); o facho
  da lanterna abre uns 40 graus para cada lado do eixo, com borda macia; o halo dela quase não aparece; o `Ambient` vale uns 0,4 do que as hipóteses A e B supõem;
  a luz vermelha de emergência atravessa a parede. Papel de parede liso nos primeiros segundos = textura ainda baixando: `PreloadAsync` não serve para
  `MaterialVariant` nem `SurfaceAppearance` (documentação do Roblox).
- **No ar: versão 53 (28/12) = 52 (megafone, microfone e loja por Robux) + uniformes do hotel.** Provas: 147.623 verificações locais,
  `production/qa/smoke-faceless-53.json` (306 no Roblox, 0 falhas); da 48, a largada ao vivo nos dois modos (`tests/sonda_nascer_no_roblox.luau`) e partidas ao acaso.
- A qualidade automática espera 20 s depois de carregar e sobe de volta quando sobra desempenho (`Config.QUADROS`).

## Sistemas (código)
- **Onde:** regra pura em `Shared` (testada sem motor), quem executa em `ServerStorage/Modules`, o aparelho em `StarterPlayerScripts`, números em
  `Shared/Config`, planta em `HotelDados` → `Planta.montar`. `Boot` liga tudo por `ctx`; `Modo` decide lobby, partida ou teste.
- **Ele, no servidor:** `MonstroIA` decide 10 vezes por segundo, `Monstro` anda e percebe, `Espreita` cuida de porta entreaberta e passagem, `Diretor` e
  `Assombro` escolhem a hora. Cada truque conta em `Monstro.diag`: lembrou, checou, fingiu, voltou, espiou, aparicoes, apagou, rastejou, aoLado.
- **Corpo sólido (FACELESS-COLISAO):** ele não atravessa parede, porta nem móvel. `Shared/Colisao` é a geometria (caixas da planta, puro). No servidor,
  `Rotas` acha o caminho numa grade de 1 stud que conhece a largura dele (na ronda pelo meio, na caça rente às quinas; passagem de 2,2 studs ele cruza
  espremido; o PathfindingService ficou de reserva) e `Monstro.passo` encosta e desliza. No aparelho, `Shared/Encosto` faz coluna, cabeça, braços e pernas pararem na superfície. De quatro na
  passagem, espiando e na ventilação a conta fica desligada: ali ele está na parede de propósito. Entulho, cones e brinquedos ele pisa. Números em
  `MONSTRO.CORPO`, `MONSTRO.ROTA` e `CORPO_MONSTRO.ENCOSTO`. Medir: `tests/sonda_colisao_no_roblox.luau` (tronco e ossos por dentro, quantos ele pega).
- **Nenhum canto é seguro:** se o corpo não cabe onde a pessoa está (canto apertado, tampo de móvel, carro), a rota para no lugar mais perto e ele estica
  o braço (`PEGAR_LADO`); quem some a menos de 9 studs na mesma sala não o engana (`RENTE`). Quem ele não viu entrar continua escondido.
- **Cômodos (2b):** cada fusível fica numa zona de `D.ZONAS`; os móveis de `D.ABRIR` guardam coisas e só se abrem uma vez (`Itens.abrir`). `Assombro` faz os
  sustos do lugar (panelas, monta-carga, lavadora, lençóis, cozinha, cadeira, piano, jantar), um por vez e nunca com gente longe; `Comodos` desenha no aparelho.
  Porta de vaivém: `Portas.VAIVEM` no servidor, mola de `Articulacoes` no cliente.
- **Ventilação (2b):** o traçado é `D.DUTOS`; `Shared/Dutos` faz a conta (ponto, onde, andar, saída) e `Modules/Ventilacao` diz quem está dentro. O corpo do
  Roblox não encolhe ao agachar: teto, boca e a parede acima dela ficam no grupo de colisão `Duto`, que não colide com `Agachado`. Lá dentro ninguém se levanta
  nem pula, e a chapa faz barulho (`AUDICAO.DUTO`). `Modules/Rastro` leva ele: enfia o braço pela boca ou entra pela outra ponta, só quando sobra uma saída
  para quem está lá; de vez em quando a ronda atravessa. A pose sai de `tools/pose_duto.py` (`Shared/PoseDuto`, gerado: não editar à mão).
- **Segredos (2b):** `Modules/Segredos` cuida da parede do mural (106–107), do fundo do guarda-roupa do porão e do tanque do laboratório (lido o caderno, estoura uma
  vez, quando ninguém olha). São vãos `secreta` de `HotelDados`: planta, rota dele e visão mudam quando se abrem.
- **Nada de vazio (FACELESS-VAZIOS, 28/12):** o céu aparecia onde faltava parede ou onde o aparelho escondia um cômodo que se via. Agora toda parede tem
  miolo opaco, todo vão tem forro e soleira, atrás das portas que nunca abrem há o escuro, e o cliente sabe quais portas deixam ver fechadas
  (`Planta.vazado`: banheiro só com batente, visor, folha arrombada).
- **O que o aparelho desenha:** `Shared/Visibilidade` (gerada) diz, de cada ambiente, o que se vê sempre e o que se vê por cada conjunto de portas abertas;
  `Mundo` confere as portas 8 vezes por segundo. Com portas abertas o celular desenha até 45% menos do que na versão 47.
- **Mexeu na planta, num vão ou numa peça grande?** `bash tests/converter.sh`, `node tests/run_t.js tests/dump_vista.lua > d.txt`, e então
  `python3 tools/olhar.py d.txt --n 40 --tabela` (3 min, refaz `Shared/Visibilidade.luau`); converter e despejar de novo; `python3 tools/olhar.py d.txt` olha de todo
  lugar (FALTA e FRESTAS têm de dar zero ou raios soltos; BURACO só na rampa); `--semente 3` repete com cada ponto fora do lugar; `--peso` = o que o celular
  desenha; `python3 tools/apoio.py d.txt` acha o que flutua ou afunda. Lobby: `tests/dump_lobby.lua`. `tools/render_planta.py` refaz o desenho.
- **Ver através:** o motor ignora `CanQuery = false` em parte com `CanCollide`. O que segura o corpo e deixa ver (guarda-corpo, grade, passa-pratos) mora em
  `Hotel/Colisoes/Vazadas`, fora do filtro de quem olha (`ctx.linha`, `Estado.semVazadas`); quem anda usa `ctx.reto`, que bate nelas.
- **Admins (FACELESS-ADMIN):** `Config.ADMIN.IDS` diz quem são (o dono e o amigo que ele escolheu). O servidor marca o atributo `Admin`, e só com ele o botão
  vermelho da flor e o painel "Serviço de quarto" existem. Pedido `admin_susto` (UserId ou "todos") → `Shared/AdminRegra` confere dono, espera e fase → evento
  `fantasma` para o alvo → `Fantasma` toca o susto só no aparelho dele, dentro de uma caixa preta 64 studs abaixo, sem mexer na partida: não machuca, e o
  monstro de verdade não pega o alvo por `PROTEGE` segundos. Com "reduzir clarões" só escurece. No saguão o corpo dele só carrega quando entra um admin.
- **Só o motor mostra:** a raiz do corpo R15 fica de 2,8 a 4,1 do piso (3,19 no normal); as juntas são `AnimationConstraint`; o Humanoid religa a colisão do
  tronco ao entrar no mundo; não existe rota de tamanho zero nem com destino dentro de uma caixa. Nas sessões de teste não há física nem Animator: as
  poses se medem pelas juntas (`production/qa/evidence/faceless-poses.png`).
- **Ninguém sai do mapa:** abaixo de `Config.JOGADOR.FUNDO` a pessoa volta ao último chão firme; quem morreu ou fugiu fica parado em `FORA_Y`; o mundo pausa em vez de
  deixar cair quando o chão não carregou (`StreamingIntegrityMode`). No jogo ao vivo ninguém nasce antes de o hotel estar de pé; se a montagem emperrar,
  `JOGADOR.NASCER_MAX` solta todos. As cinco sessões rodam com `teste = true`: esse caminho só a sonda `sonda_nascer_no_roblox.luau` confere. Corpo novo no meio da partida ("Redefinir personagem") volta ao estado em que estava.
- **Partidas ao acaso:** `SEMENTE=n SEGUNDOS=300 node tests/run_t.js tests/test_bagunca.lua` = quatro pessoas mexendo em tudo e seguindo a história, com servidor e
  aparelho ligados; confere a cada segundo que ninguém está fora do mapa, preso ou em dois estados ao mesmo tempo.
- **Smoke real, cinco sessões juntas (~4 min):** `python3 tools/testar_no_roblox.py 10780697961 112805580385076 <versão>`: partida 87, lobby 32,
  cliente 101, ia 46, dutos 14. Os mínimos ficam no `concluir(n)` de cada `tests/teste*_no_roblox.luau` e só sobem.

## Megafone e microfone (28/12/2026)
- **Grátis e de todos**, no saguão e na partida. Servidor: `Modules/Megafone` (erguer, frases, sirene, o que ELE ouve, a resposta dele); regras puras em
  `Shared/MegafoneRegra`; números em `Config.MEGAFONE`. A marca de quem está com ele erguido é o atributo `Megafone` do jogador.
- **Voz com eco:** `Eco` (cliente) monta em cada aparelho a corrente microfone -> corneta -> eco -> alto-falante (AudioFilter, AudioDistortion, AudioEcho, Wire)
  para quem tem voz no Roblox; ninguém ouve a voz crua, e quem fala ouve só o próprio eco, baixo. O servidor nunca recebe áudio, só um nível de 0 a 3.
- **Sem microfone:** seis botões com frases gravadas (`assets/audio/megafone.ogg`, um arquivo só com os pedaços em `megafone.json`; `Som.tocar` com `trecho`).
- **Microfone que não aparece:** `Voz.como` diz o motivo ("servidor", "conta", "espera", "fechado", "mudo", "ligado") e `PainelMicrofone` explica na tela.
  A causa do sumiço em 28/12 era o lugar aceitar 200 pessoas; o dono baixou para 10 e o microfone apareceu.
- **A mão no cabo:** `Pose.alcancar` (dois ossos, exato) leva a palma esquerda até o cabo em qualquer corpo R15, de pé ou agachado (`Corpos.segurar`, depois de
  `Pose.somar`). Em primeira pessoa o modelo é `Config.MEGAFONE.MAO`; a boca dele não passa de -0,08 do meio da tela.
- Provas: `tests/test_megafone.lua`, `tests/test_megafone_lobby.lua`, `tests/test_poses.lua` e a parte "megafone" dos testes no Roblox de verdade (fios da voz ligados,
  ele ouve com e não ouve sem o megafone, a frase volta do servidor). O eco de verdade só se ouve no celular, com microfone.

## Loja "Achados e perdidos" (28/12/2026)
- **Preços do dono (Robux):** Radar 30, Lanterna especial 45, Corrida aprimorada 60, Renascimentos infinitos 75, VIP 99; Uniformes (`skins`) 35.
  **Sugeridos por nós:** `renascer1` 15 (ou 120 fichas) e `pilhas3` 10 (ou 40 fichas). Megafone: de graça. Tudo em `Config.LOJA`.
- São **produtos** (a chave não cria gamepass): ids em `config/ids.json` "produtos". `python3 tools/criar_robux.py --ver | --so a,b | --precos` cria, confere e
  muda preço (não repete quem já existe). Um gamepass com a mesma chave também vale como dono do item (`Modules/Passes`).
- **Servidor:** `Modules/Loja` (recibo idempotente por PurchaseId, só confirma ao Roblox depois de gravar; compra fixa repetida vira preço x 10 fichas; avulso é
  saldo que não se perde); regras puras em `Shared/LojaRegra`. O aparelho só pede. Quem tem o quê sai nos atributos `Itens`, `Saldo_renascer`, `Saldo_pilhas`, `Pele`.
- **Aparelho:** `Vitrine` (a tela), `Compras` (a janela do Roblox e o que aconteceu com ela), `Socorro` (oferta de quem caiu), `Radar` (mostrador). Entradas: bandeja no
  balcão do saguão, placa LOJA, menu, pausa e a queda. Admin tem o botão "Testar" (de graça, só naquela partida).
- **Todos no chão:** com loja aberta a partida espera `CAIDO.ULTIMA_S` (14 s; uma compra aberta segura até 30 s) antes de acabar; sem produtos, acaba na hora.
- O radar não enxerga a imitação (dito no texto do item). Os reflexos copiam os itens do dono pela lista do servidor (`ctx.itens`).
- Modelos: `tools/modelagem/kit_loja.py` (8 peças); ícones: `loja_icones.py` + `loja_molduras.py` -> `assets/loja/` e `assets/modelos/imagens/loja_*.png`.
- Provas: `tests/test_loja.lua`, `test_loja_tela.lua`, `test_loja_saguao.lua` e a parte "loja" dos testes no Roblox (preço e venda dos 8 produtos, recibo gravado no
  DataStore de verdade, itens no corpo e na tela). Uma compra paga de verdade só se confirma com uma conta de verdade.

## Uniformes do hotel (28/12/2026)
- `skins` (35 Robux) = mensageiro, governanta, zelador e gerente; o traje "Hóspede de Honra" vem com o VIP. Só muda a aparência. Escolhe-se em Loja -> Uniformes -> guarda-roupa
  (`Vitrine.roupas`); a escolha é a config `pele`, gravada com as outras; quem decide é o servidor (`LojaRegra.pele`), que publica o atributo `Pele`.
- **Como veste:** `Modules/Uniformes` mede cada membro R15 e põe por cima uma casca do kit (`uni_<pele>`, 14 membros + chapéu), soldada, sem peso nem colisão; o membro de dentro fica
  transparente; chapéu, mochila e outros acessórios que atrapalham são guardados e devolvidos ao tirar (cabelo fica). O lugar obriga corpo R15 (`GameSettingsAvatar` em build.py).
- Reflexos e imitação vestem igual (`ctx.vestir(plr, figura)`). Primeira pessoa: `PrimeiraPessoa` copia luva e manga; colega de luva usa as poses `luva`/`luva_e` e a lanterna passa
  pelo Attachment `Punho`. A pintura `uni_*` existe só como SurfaceAppearance da malha (não vira MaterialVariant).
- **Arte:** `tools/modelagem/uniformes.py` (medidas, atlas) e `kit_uniformes.py` (malhas); prévia `uniformes_previa.py`; retratos do guarda-roupa `uniformes_retratos.py` +
  `loja_molduras.py` -> `assets/modelos/imagens/uni_*.png`. Fotos de gente vestida pelo código do jogo: `foto_uniforme.lua` (cenas em `tests/_lua/cenas_uniforme.lua`) + `foto_lugar.py`.
- Provas: `tests/test_uniformes.lua` (quatro corpos medidos, todas as poses), `test_guarda_roupa.lua` e as partes "loja" dos testes no Roblox (cinco trajes num corpo de verdade).

## Limites conhecidos
- Não há Studio nem captura de tela do jogo aqui: as fotos são renders do Blender com as mesmas malhas, posições e texturas.
- Os sons foram escolhidos pela ficha da gravação (ninguém ouviu ainda): o dono precisa avaliar volume e gosto no celular.
- Universe PATCH, tamanho do servidor e gamepasses dão 403 com a chave atual: dependem do painel do dono. Produtos (developer products) a chave cria.
