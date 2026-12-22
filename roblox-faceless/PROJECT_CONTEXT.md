# FACELESS [HORROR] — contexto do projeto
Terror cooperativo original para Roblox, 1-4 jogadores, primeira pessoa, celular primeiro. Pedido do dono: 2026-12-22.
**Universo 10780697961 / lugar 112805580385076** (dono 7901217110). Nunca tocar outro universo. Hoje o Linha 13 está no ar ali
(cópia em `roblox-linha-13/backup-v9`); o dono autorizou substituir. Só trocar quando o smoke real do FACELESS passar.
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
- **Arte:** `assets/`, `tools/modelagem/`, `docs/LICENCAS.md`. **Código:** `src/`, `tests/`, `tools/*.py`, `build.py`, `config/`.
- Contrato dos modelos: `design/kit.md` (nome, caixa em studs, pivô, partes móveis). O código usa peça provisória quando falta o id.
- Ids enviados: `assets/modelos/ids.json`.
