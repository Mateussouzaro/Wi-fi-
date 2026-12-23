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
- Perseguição: o rosto se abre numa **fenda vertical** da testa ao queixo, com dobras de pele em camadas e fundo escuro. Sem sangue, sem gore.
- Animações: parado (inclina a cabeça devagar), andar, correr, perseguir, espiar na porta, rastejar, atacar, abrir o rosto.

## Hotel Blackwood (1997) — planta alvo
Pé-direito 12 studs (saguão 26), corredor 10 de largura, porta 5 x 8,5, paredes de 1 stud.
- **Térreo:** saguão/recepção com escadaria, 2 elevadores de grade, escritório, sala de segurança, restaurante, cozinha, lavanderia.
- **1º andar:** corredor longo em L, 8 quartos com banheiro, passagem de manutenção, passagem secreta entre dois quartos.
- **Subsolo:** corredor técnico azulejado, geradores, porão, laboratório escondido, estacionamento (fuga). Dutos e escada de emergência.
- Luz: âmbar quente das arandelas contra azul frio; sombras fortes; lanterna decide o que se vê. Após a energia voltar, a luz muda.

## Capítulo 1 (20-30 min)
Chave da recepção -> energia (geradores) -> 3 fusíveis nos quartos (sorteados) -> sala de segurança -> gravações -> código do elevador
-> identificar a imitação -> fuga pelo estacionamento. Abertura: "Vocês entraram em quatro... mas cinco vão sair." (ajustar ao nº de
jogadores: N entraram, N+1 vão sair).

## IMITAÇÃO
Usa HumanoidDescription do colega (nunca voz real). Sinais para descobrir: não pisca a lanterna, passo sem som, não responde ao gesto,
mensagem repetida, reflexo errado no espelho. Falas falsas rotuladas como mensagem do jogo, nunca como chat real do jogador.

## Etapas
1. **Fatia publicada para o dono testar no celular:** lobby + elevador-sala, saguão, corredor, 4+ quartos, segurança, geradores,
   estacionamento, monstro com IA completa de caça e esconderijos, objetivos do começo ao fim.
2. Imitação, espiar, memória, dutos, restaurante, cozinha, lavanderia, laboratório, passagens secretas.
3. Cinemáticas, loja (gamepasses), capítulos/dificuldade, legendas PT/EN, qualidade gráfica baixa-ultra, capa.

## Orçamentos (celular intermediário)
Malha <= 20k tris; monstro <= 18k no total; módulo de parede/porta <= 1,5k; móvel <= 3k; textura 1024 (móveis pequenos em atlas);
<= 8 luzes com sombra visíveis; StreamingEnabled; colisão em caixas próprias; <= 4 influências por vértice.

## Donos de pasta
- **Arte:** `assets/`, `tools/modelagem/`, `tools/materiais/`, `docs/LICENCAS.md`. **Código:** `src/`, `tests/`, `tools/*.py`, `build.py`, `config/`.
- Contrato dos modelos: `design/kit.md`; contrato dos materiais: `design/materiais.md`.

## O que já existe (22/12/2026)
- **Materiais:** 45 PBR + 30 decalques, `assets/materiais/materiais.json` (enviados). `tools/materiais/`.
- **Kit do hotel:** 214 peças / 940 malhas / 283 mil triângulos, `assets/modelos/kit.json` (enviado e aprovado). Módulos
  `tools/modelagem/kit_*.py`; `kit_previa.py` renderiza folha ou cena; `kit_enviar.py confere|envia [regex]`.
- **Quadros e câmeras:** `quadros.py` (pinturas), `cameras.py` (imagens dos monitores e das fitas), ids em `assets/modelos/imagens.json`.
- **Som:** `assets/audio/profissionais.json` (89 nomes, 226 gravações oficiais da Creator Store: Pro Sound Effects e APM) +
  sintetizados do código (`tools/gerar_sons.py`, ids em `config/ids.json`). Não reenviar o que o catálogo já cobre.
- **Fotógrafo do lugar:** `foto_lugar.lua` despeja o hotel como o servidor monta e `foto_lugar.py` renderiza qualquer ambiente
  (`todas`, `planta:<y>`, `--luz nao` = apagão com lanterna). Rodar depois de mexer na planta: mostra buraco, peça virada, móvel flutuando.
- **Código (etapa 1 PUBLICADA em 23/12/2026, versão 12):** lobby com 4 elevadores, partidas de 1 a 4, capítulo 1 do começo ao fim, IA, cliente
  completo. Provas: `tests/run_all.sh` 101.537 verificações; no Roblox: partida 40/40 e lobby 18/18 (`production/qa/smoke-faceless-12.json`) e
  cliente 27/27 (`tools/testar_no_roblox.py ... --so cliente`). Prontos e desligados: gamepasses (faltam os ids), imitação, capítulos 2 a 5.
- **Página:** capa e miniaturas `marketing/enviar_capa.py`; nome e descrição `marketing/pagina.py texto`; o tamanho do servidor (hoje 200, o certo é 10)
  e a classificação de conteúdo só o dono muda no painel (a chave responde 403).
- **Monstro:** pronto, enviado e conferido no servidor (seção "Monstro").

## Monstro
- **Asset 123043074336298** (aprovado; `assets/modelos/ids.json` → `modelos.faceless`): 17.979 triângulos, 6 malhas `Faceless_{Cabeca,Maos,Corpo,Casaco,
  Calca,Fiapos}`, 72 ossos, SurfaceAppearance nas seis. O 80273149155063 é a versão anterior: não usar.
- **No servidor:** a `RootPart` invisível (2×2×1, `CanCollide` ligado) fica no chão, entre os pés; os ossos são filhos dela. O modelo chega virado para
  +Z: desfazer com `CFrame.Angles(0, math.pi, 0)`. Os eixos dos ossos são os do Blender (erro 0,00001).
- **Poses:** `assets/exportado/faceless_poses.json`, 12 poses-chave, vão direto em `Bone.Transform` (R = Rz·Ry·Rx, graus). O rosto abre com
  `FaceR1-3` + `FaceL1-3` juntos; em zero está fechado. Medidas e convenções: `faceless_info.json`. Repouso: `faceless_rig.json`.
- **Pôr em cena no Blender:** `faceless_jogo.montar("assets/fonte/faceless_montagem")` → (arm, obs, rig); `posar(arm, pose)`. Fonte: `assets/fonte/faceless.blend`.
- **Interior do rosto:** cinza-frio quase preto, sem rosado (moderação). Não voltar atrás.
- **O Roblox não desenha o verso das faces** e ignora `doubleSided`; o Cycles desenha e esconde o defeito. Depois de mexer na malha: `faceless_furos.py`
  (limite 0,6%), e refazer `uv` + `assar` + `texturas` do atlas cujo número de faces mudou.
- **Refazer do zero:** `tools/modelagem/faceless_refazer.sh <pasta>` (testado de uma pasta vazia: 17.972 triângulos, casaco com caimento quase igual, não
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
- A qualidade automática espera 20 s depois de carregar e sobe de volta quando sobra desempenho (`Config.QUADROS`).

## Limites conhecidos
- Não há Studio nem captura de tela do jogo aqui: as fotos são renders do Blender com as mesmas malhas, posições e texturas.
- Os sons foram escolhidos pela ficha da gravação (ninguém ouviu ainda): o dono precisa avaliar volume e gosto no celular.
- Universe PATCH, tamanho do servidor e gamepasses dão 403 com a chave atual: dependem do painel do dono.
