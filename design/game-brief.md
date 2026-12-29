# Game Brief: MAGIC ERA — Cavaleiros do Grimório

> Design v0.2 · 2026-11-30 · Números: `roblox-magic-era/src/Config.lua` (0.2.0) ·
> Plano: `roblox-magic-era/PLANO.md` · Sistemas: `design/gdd/systems-index.md` ·
> Balanceamento: `design/balance/balance-v0.2.md`

## In your words
*(resumo fiel — o pedido original cita a obra que inspira o jogo e não é copiado aqui,
porque o jogo usa só nomes próprios)* MMORPG de ação de fantasia medieval no Roblox,
mundo aberto com 6 regiões, grimórios de 1 a 5 folhas, 18 atributos mágicos (básico,
especiais e suprema), anti-magia por missão especial, esquadrões de cavaleiros com
hierarquia (Novato → Capitão), níveis, missões com NPCs, chefes com fases, equipamentos
em 6 raridades, pulo duplo/planar/voo/teletransporte, interface de celular, multiplayer
(grupos, duelos, masmorras) e salvamento seguro. "Quero um jogo de verdade… com
excelente experiência em celulares."

**Pitch:** Um grimório escolhe você: descubra sua magia entre 18 e suba de Novato a
Capitão dos cavaleiros de Aurélia, direto do celular.

**Genre:** MMORPG de ação, fantasia medieval, mundo aberto.

**Controls:** Celular em paisagem: analógico à esquerda; à direita golpe (combo),
4 magias (Básico, Especial, Técnica, Suprema), esquiva, bloqueio (segurar) e pulo.
PC: WASD + mouse, teclas 1–4.

**Question:** Mirar magias e ler o golpe telegrafado do inimigo é divertido por
20 minutos no celular?

**Hooks:** o sorteio do grimório (folhas + atributo) e a Anti-Magia conquistada na história.

## Pillars
1. **Minha magia, minha identidade** — cada atributo tem 4 magias com cara própria.
   Raridade dá orgulho, não domínio: 1 folha continua viável (diferença máxima de dano 18%).
2. **Ação legível no celular** — lutas curtas; todo golpe inimigo tem preparo visível
   (0,45–1,1 s); esquiva e bloqueio respondem na hora; poucos botões, grandes.
3. **Crescer juntos** — nível, patente e esquadrão visíveis para todos; o chefe pede aliados.

Tensão em aberto (decisão do dono): Pilar 1 × Pilar 3 — o sorteio cria desigualdade
entre amigos. Hoje ela é pequena de propósito (ver `balance-v0.2.md` §5).

## Look and references
- Look: vila medieval do pacote "Slavic World Free" (EmacEArt) + efeitos mágicos em
  estilo anime; dia de 20 min e clima (limpo, nublado, chuva, neblina). *(do pedido do dono)*
- View: 3D · Camera: terceira pessoa, atrás do ombro, ajustada ao celular. *(guessed)*

## First minute
O reino carrega; o jogador surge na Vila de Aurélia; livros flutuam e um grimório o
escolhe, mostrando folhas e atributo na cor da raridade. A Capitã Liora pede "lance
8 magias"; ao cumprir, o jogador chega ao nível 2 (pulo duplo).

## Challenge
Primeiro perigo em ~2 min: Lobos da Névoa em grupo (golpe em 0,45 s). Morrer custa
só voltar a pé do obelisco. Depois: Javalis que investem, Magos Bandidos à distância,
Cavaleiros Corrompidos que batem forte e o Golem Ancestral (chefe para grupo).

## Core loop
- 30 s: mirar → lançar magia/combo → ver o preparo do inimigo → esquivar ou bloquear.
- 5–15 min: missão (Liora) ou Caçada → XP, moedas, méritos, item → 3 pontos, equipar,
  nova magia (níveis 5 e 10) ou movimento.
- Sessão (15–25 min): fechar um capítulo ou subir 2–3 níveis; voltar pela Anti-Magia,
  pela patente seguinte ou pelo voo (nível 15).

## Goal & fail state
- Meta: os 3 capítulos (derrotar o Golem, pegar o Grimório Sem Cor) e chegar a Capitão.
  Uma sessão está completa com uma missão da história ou uma patente nova.
- Falha: vida 0 → renasce no obelisco ativo mais próximo, sem perder XP nem itens.

## Features
- [x] Grimório de 1–5 folhas + 17 atributos sorteados; Anti-Magia por missão (72 + 4 magias)
- [x] Combate: combo, esquiva, bloqueio e contra-ataque, golpe aéreo, crítico, efeitos
- [x] 4 inimigos com faixas de nível + Golem Ancestral
- [x] 8 missões em 3 capítulos + Caçada repetível; 4 NPCs
- [x] 5 esquadrões e 6 patentes (méritos)
- [x] 22 itens em 5 espaços, loja, venda, inventário de 40
- [x] Aurélia, 5 obeliscos, dia/noite, clima e salvamento (DataStore)

`[x]` = definido no Config 0.2.0 e nas novidades da versão; confirmar jogando (`/smoke-check`).

## Your systems
- grimório e atributos · in the slice
- combate e magias · in the slice
- anti-magia · in the slice
- níveis e progressão · in the slice *(guessed)*
- missões e NPCs · in the slice *(guessed)*
- esquadrões e hierarquia · thin stand-in *(guessed)*
- chefes e inimigos · thin stand-in *(guessed)*
- equipamentos e inventário · in the slice *(guessed)*
- movimento e teletransporte · in the slice *(guessed)*
- interface de celular · in the slice *(guessed)*
- otimização para celular · thin stand-in *(guessed)*
- multiplayer (grupos, duelos, masmorras) · later
- regiões 2–6 · later

## Keep
- (ainda não jogado)

## Avoid
- Nomes, personagens, esquadrões e reinos da obra de inspiração.
- Botões sem função; dizer que algo está pronto sem testar. *(você disse)*
- Efeitos que custam jogabilidade ou FPS no celular. *(você disse)*

## Out of scope
Fica para as próximas versões (ordem a decidir com o dono):
- Regiões 2–6: Floresta Mística, Império de Cristal, Cardia, Nocturna e as Masmorras.
- Masmorras em equipe e chefes com fases.
- Grupos e convites; duelos (PvP).
- Evolução e maestria de magias, títulos, conquistas, armazenamento, equipamento visível.
- Escalada; eventos especiais.

## Build order
1. Mundo aberto e mapa (Aurélia com o mapa enviado).
2. Personagem, movimento e câmera.
3. Grimórios e atributos.
4. Combate e magias.
5. NPCs, missões, inimigos e chefe.
6. Esquadrões e progressão.
7. Interface e inventário.
8. Multiplayer e salvamento.
9. Otimização para Android.

---
**Kill condition:** se, após 2 rodadas de ajuste, testadores no celular não conseguirem
acertar magias e esquivar com conforto, simplificar a mira (mira assistida) antes de
criar mais conteúdo. *(guessed)*

**Who it's for / what they feel:** jogadores de Roblox de ~10 a 17 anos, fãs de anime de
fantasia, no Android, jogando com amigos — sentir-se um cavaleiro-mago escolhido. *(guessed)*

**Games you love / don't:** (não informado)
