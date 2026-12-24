# Balance Check v0.2 — MAGIC ERA

> 2026-11-30 · Escopo: combate (TTK), progressão (XP 1→15), chefe, mana e sorteio ·
> Dados: `roblox-magic-era/src/Config.lua` 0.2.0 · Metas: as GDDs abaixo (propostas)

## Balance Check: Combate + Progressão + Sorteio

### Data Sources Analyzed
- `roblox-magic-era/src/Config.lua` — FOUND (lido inteiro)
- `roblox-magic-era/PLANO.md` — FOUND
- `design/gdd/grimorio-e-magias.md`, `design/gdd/combate-e-progressao.md` — FOUND
  (escritas nesta mesma passada; as metas são **propostas** e aguardam o dono)
- `design/registry/entities.yaml` — FOUND, vazio (nenhuma meta registrada)
- `assets/data/` — ABSENT (os dados do jogo vivem no Config.lua)
- Código de combate no servidor — ABSENT no momento da leitura (`src/` tinha só o
  mundo, fase 1). As regras que o Config não diz seguem as GDDs (Premissas abaixo).

### Health Summary: CRITICAL ISSUES
1. **Farm do Golem domina tudo** a partir do nível 6 em trio: mais XP/min que qualquer
   zona, 500 moedas e item garantido com 22% de chance de Mítico, e risco zero fugindo
   dele (velocidade 12 < andar 16, sem ataque à distância). A luta dura 19–43 s em trio.
2. **A história entrega menos XP que as faixas dos inimigos:** o jogador chega aos
   Cavaleiros 3 níveis abaixo e ao Golem 8 abaixo; depois do Golem há um muro de
   ~26 min de farm até o nível 12 da Anti-Magia.
3. Riscos que dependem do código: combo sem recuperação (1,9× o DPS do Básico) e
   atordoar que reinicia o preparo (Faísca trava inimigos).

---

## 0. Premissas (leia primeiro)
- **Build de referência ("meio"):** grimório de 3 folhas (dano ×1,08, mana ×1,16),
  Fogo, 1 ponto por nível em Poder, Vitalidade e Espírito (poder = vit = esp = nível − 1),
  sem esquadrão. Sem crítico e sem queima (os dois somados cortariam ~10% dos tempos).
- **Com itens:** os melhores itens de Poder que caem nas zonas **anteriores** (mais a
  loja): +2 (Anel de Cobre) até Bandidos; +12 (Brinco Rúnico 6 + Manto do Mago 3 + Sabre
  Rúnico 3) nos Cavaleiros; +15 (troca o Sabre pela Espada da Aurora 6) no Golem.
  É o melhor caso: em 6 Bandidos a chance de cair o Brinco é só 24%.
- **TTK** = acertos do Básico (Bola de Fogo, 16 base, a cada 0,9 s) × 0,9 s. Dano por
  acerto arredondado. **Tempo por abate no farm** = TTK + 6 s (andar e mirar).
- Nível do inimigo sorteado por igual na faixa; XP do abate fixo; Caçada repetível
  sem espera (+37,5 XP por abate em média).
- Golem: sem escala por jogador; cada participante ganha 1500 XP. Modelo de luta:
  Básico sempre que dá, a mana que sobra vai para Suprema → Leque (3 de 5 projéteis
  acertam) → Pilar; mana e regeneração reais de cada nível.
- Combo: recuperação de 1,2 s depois do 3º golpe (regra da GDD de combate).

---

## 1. Tempo para matar (TTK) — onde a história manda o jogador

Dano do Básico por acerto: nível 2 = 19 (20 com itens) · 3 = 20 (21) · 4 = 22 (23) ·
5 = 24 (30) · 6 = 25 (34).

**Lobo da Névoa — jogador nível 2** (faixa 1–3)

| Nv | Vida | Acertos | TTK |
|---|---|---|---|
| 1 | 70 | 4 | 3,6 s |
| 2 | 91 | 5 | 4,5 s |
| 3 | 112 | 6 | 5,4 s |

Itens: iguais. O lobo tira 4,4–5,4/s → mata o jogador (125 de vida) em 23–29 s; 3 lobos em ~8 s.

**Javali de Pedra — jogador nível 3** (faixa 3–5)

| Nv | Vida | Acertos (sem / com itens) | TTK |
|---|---|---|---|
| 3 | 140 | 7 / 7 | 6,3 s |
| 4 | 182 | 10 / 9 | 9,0 / 8,1 s |
| 5 | 224 | 12 / 11 | 10,8 / 9,9 s |

O javali tira 5,5–6,8/s → mata o jogador (150) em 22–28 s.

**Mago Bandido — jogador nível 4** (faixa 5–8, chega 1 abaixo)

| Nv | Vida | Acertos | TTK |
|---|---|---|---|
| 5 | 150 | 7 | 6,3 s |
| 6 | 195 | 9 | 8,1 s |
| 7 | 240 | 11 | 9,9 s |
| 8 | 285 | 13 | 11,7 s |

Itens (+2): iguais. Tira 5,8–7,9/s → um mata o jogador (175) em 22–30 s; três (aggro 70)
em 7–10 s.

**Cavaleiro Corrompido — jogador nível 5** (faixa 8–12, chega 3 abaixo)

| Nv | Vida | Acertos (sem / com itens) | TTK |
|---|---|---|---|
| 8 | 300 | 13 / 10 | 11,7 / 9,0 s |
| 9 | 390 | 17 / 13 | 15,3 / 11,7 s |
| 10 | 480 | 20 / 16 | 18,0 / 14,4 s |
| 11 | 570 | 24 / 19 | 21,6 / 17,1 s |
| 12 | 660 | 28 / 22 | 25,2 / 19,8 s |

Tira 10–14,8/s → mata o jogador (200) em 13,5–20 s. **Contra Cavaleiro 11–12 o jogador
nível 5 perde a troca** se não esquivar (morre em 13,5 s, precisa de 25 s).

**Golem Ancestral — jogador nível 6** (nível 14, 5000 de vida): só Básico = 200 acertos
(180 s); com itens 148 (133 s). Com todas as magias e mana real: §3.

**Combo × Básico** (nível 1, sem pontos): combo 35 a cada 1,84 s = **19,0/s**; Bola de
Fogo de 3 folhas = **19,2/s** → 0,99× (meta 1,0–1,3 ✓). **Se o código repetir o combo sem
a recuperação:** 35 a cada 0,96 s = 36,5/s = **1,9×**, de graça (sem mana).

---

## 2. Progressão do nível 1 ao 15

### 2.1 XP e abates por nível (inimigo da faixa do jogador)

| Nv | XP p/ subir | Inimigo | Abates (só abate / com Caçada) | Tempo com Caçada |
|---|---|---|---|---|
| 1 | 80 | Lobo | 4 / 2 | 0,4 min |
| 2 | 242 | Lobo | 13 / 5 | 0,9 min |
| 3 | 463 | Javali | 12 / 6 | 1,5 min |
| 4 | 735 | Javali | 19 / 10 | 2,4 min |
| 5 | 1.050 | Bandido | 17 / 11 | 2,8 min |
| 6 | 1.406 | Bandido | 22 / 14 | 3,3 min |
| 7 | 1.799 | Bandido | 28 / 18 | 4,2 min |
| 8 | 2.228 | Cavaleiro | 21 / 16 | 5,7 min |
| 9 | 2.690 | Cavaleiro | 25 / 19 | 6,5 min |
| 10 | 3.184 | Cavaleiro | 29 / 22 | 7,2 min |
| 11 | 3.709 | Cavaleiro | 34 / 26 | 8,1 min |
| 12 | 4.263 | Cavaleiro | 39 / 29 | 8,6 min |
| 13 | 4.846 | Cavaleiro | 45 / 33 | 9,7 min |
| 14 | 5.456 | Cavaleiro ou Golem | 50 / 37 (Golem: 4) | 10,4 min |
| 15 | 6.093 | Cavaleiro ou Golem | 56 / 42 (Golem: 5) | 11,8 min |

Caçadas por nível ≈ abates com Caçada ÷ 8 (ex.: nível 8 = 2 Caçadas). Só farmando,
do nível 1 ao 15: **~71 min**.

### 2.2 A história hoje (sem farm extra)

| Missão | Nível ao chegar | Faixa | XP total depois | Nível depois |
|---|---|---|---|---|
| Primeiras Magias | 1 | — | 80 | 2 |
| Lobos na Estrada | 2 | 1–3 ✓ | 330 | 3 |
| Os Obeliscos Antigos | 3 | — | 530 | 3 |
| Pele de Pedra | 3 | 3–5 ✓ | 990 | 4 |
| Magos Sem Lei | 4 | 5–8 (−1) | 1.780 | 5 |
| Armaduras Vazias | 5 | 8–12 (**−3**) | 2.930 | 6 |
| O Golem Ancestral | 6 | 14 (**−8**) | 5.930 | 8 |
| O Grimório Sem Cor | exige 12 | — | faltam **11.656 XP** | — |

Os 11.656 XP = ~79 Cavaleiros com Caçada = **~26 min** só de Caçada (zona morta).
A história toda dá 6.730 XP: cobre só até o nível 8.

### 2.3 Curva, zonas mortas e picos
- **Dente de serra:** TTK de nível igual sobe dentro de cada faixa e cai no tipo novo:
  Lobo 4,5 → 5,4 s · Javali 6,3 → 9,0 · Bandido 6,3 → 9,0 · Cavaleiro 9,9 → **16,2 s**
  (meta ≤ 15). Culpa da vida +30% por nível contra +6% de dano do jogador.
- **Razão de troca de nível igual** (tempo para morrer ÷ TTK): Lobo 5,1 · Javali 3,3–4,4 ·
  Bandido 3,9–5,4 · Cavaleiro 2,8 (nv 8) → **1,6** (nv 12).
- **Desbloqueios:** 2, 3, 4, 5, 10, 12, 15. Do 5 ao 10 nada novo (~9.200 XP).
- **Pico de poder:** o conjunto do Golem para mago (Fio do Vazio 15 + Capa Estelar 5 +
  Olho do Dragão 18 = +38 Poder) dá **×1,78** de dano no nível 10. Cinco níveis (10 → 15)
  dão só ×1,32. Itens pesam mais que níveis.
- **Patentes:** a história dá 880 méritos (Intermediário). Sênior: +6 Caçadas.
  Capitão: +69 Caçadas (~552 abates, ~3 h) — meta de longo prazo, ok.

### 2.4 A história com o Pacote A (proposta R3)

| Missão | Nível ao chegar | Faixa | XP total depois | Nível |
|---|---|---|---|---|
| Primeiras Magias | 1 | — | 80 | 2 |
| Lobos na Estrada | 2 | 1–3 | 330 | 3 |
| Os Obeliscos Antigos | 3 | — | 630 | 3 |
| Pele de Pedra | 3 | 3–5 | 1.230 | 4 |
| Magos Sem Lei | 4 | 5–8 (−1) | 2.320 | 5 |
| *farm até o nv 7 (~4 min)* | | | 3.976 | 7 |
| Armaduras Vazias (exige 7) | 7 | 7–11 ✓ | 5.526 | 7 |
| *farm até o nv 9 (~5,5 min)* | | | 8.003 | 9 |
| O Golem Ancestral (exige 9) | 9 | 10 (−1) | 11.003 | 10 |
| *farm até o nv 11 (~6 min)* | | | 13.877 | 11 |
| O Grimório Sem Cor (exige 11) | 11 | — | 14.677 | 11 |

Resultado: sempre na faixa (−1 no máximo), muros ≤ 6 min, Anti-Magia em **~30 min**
(hoje ~45 min, com 26 min seguidos de Caçada). Quer a Anti-Magia mais tarde? Mantenha
12 e aceite um muro final de ~14 min.

---

## 3. Golem Ancestral

### 3.1 Duração da luta hoje (5000 de vida)

| Nível dos jogadores | Sozinho | Trio | Golpes do Golem (trio) |
|---|---|---|---|
| 6 (chegada pela história) | ~160 s | ~43 s | ~14 |
| 8 | ~128 s | ~33 s | ~11 |
| 10 | ~98 s | ~25 s | ~8 |
| 12 | ~77 s | ~21 s | ~7 |
| 14 (nível do Golem) | ~65 s | ~19 s | ~6 |

Com itens (+15 Poder): nível 6 → ~120 s sozinho, ~33 s em trio; nível 8 → ~97 s / ~25 s.
Anti-Magia nível 12 (×1,5 no Golem, sem mana): ~57 s sozinho.
**Meta:** trio 60–120 s; sozinho no nível 14 2,5–4 min → **curto demais em todos os casos.**
O Golem tira 11,7/s; quem é mais rápido que 12 studs/s e ataca de longe (magias 55–140)
nunca é atingido.

### 3.2 Com vida 12000 (proposta R1)

| Nível | Sozinho | Trio |
|---|---|---|
| 8 | ~5,6 min | ~99 s |
| 9 | ~5,1 min | ~89 s |
| 10 | ~4,6 min | ~74 s |
| 12 | ~3,7 min | ~60 s |
| 14 | ~3,1 min | ~49 s |

Trio no nível da missão (9 no Pacote A): ~89 s, ~30 golpes do Golem → cada um leva ~10
golpes (350 de dano) contra 300 de vida: precisa esquivar ou bloquear. ✓

### 3.3 Farm: XP por minuto

| Fonte | XP/min | Extra |
|---|---|---|
| Bandidos (nv 6) com Caçada | ~436 | 15 moedas, 18% de item |
| Cavaleiros (nv 8) com Caçada | ~415 | 25 moedas, 20% de item |
| Cavaleiros (nv 10) com Caçada | ~454 | idem |
| Golem em trio, hoje (nv 6 / 8 / 10) | ~552 / ~588 / ~621 | 500 moedas + item garantido |
| Golem em trio, vida 12000 (nv 10) | ~464 | 500 moedas + item 50% (R2) |

Hoje: **1,3–1,4× a melhor zona** (meta ≤ 1,1), mais moedas e itens. Com R1: 1,02×.

### 3.4 O que cai do Golem
Hoje: 1 item sempre, de 9 por igual: 4 Épicos (44%), 3 Lendários (33%), **2 Míticos (22%)**.
Um item específico: ~9 abates; o conjunto todo: ~25 abates (~66 min em trio).
Com R2 (sem Míticos, chance 0,5): item específico ~14 abates; conjunto ~36 (~2 h);
pico de dano do conjunto ×1,78 → ×1,51.

---

## 4. Mana

### 4.1 Dá para lançar o Básico para sempre?
Regeneração = 5 + 0,3 × Espírito por segundo. O Básico custa 6 em todos os atributos.

| Recarga do Básico (atributos) | Mana/s no ritmo máx. | Espírito p/ infinito (sem / Serpentes) | Nível na build ref. |
|---|---|---|---|
| 1,0 s (Terra, Cristal, Correntes, Trevas, Gravidade) | 6,0 | 4 / 1 | 5 |
| 0,9 s (Fogo, Água, Plantas, Gelo, Espelhos, Mercúrio, Espacial, Sangue, Tempo) | 6,7 | 6 / 3 | 7 |
| 0,8 s (Vento, Luz) | 7,5 | 9 / 6 | 10 |
| 0,7 s (Relâmpago) | 8,6 | **12** / 9 | 13 |

- Com Espírito 0: **não** (nenhum atributo). A reserva do nível 1 (116) dura 116 / 70 /
  46 / 32 s de Básico sem parar; depois o ritmo cai para 83% / 75% / 67% / 58% do máximo.
- Com Capa de Viajante + Amuleto de Mana da loja (+6 Espírito, 480 moedas, ~nível 5):
  recargas 0,9–1,0 viram infinitas já no nível 1; Relâmpago só no nível 7.
- Anti-Magia: custo 0 → infinito.
- **Dano por mana do Básico:** Terra 3,17 · Mercúrio/Cristal 3,00 · Trevas/Espacial 2,83 ·
  Fogo/Espelhos/Gravidade/Sangue 2,67 · Água/Plantas/Correntes/Tempo/Luz 2,50 ·
  Vento/Gelo 2,33 · **Relâmpago 2,17**. Em luta longa (chefe), Relâmpago rende ~32%
  menos que Terra.

### 4.2 Supremas por minuto
- Pela recarga: **1,71/min** (35 s); Tempo 1,5/min (40 s); Anti-Magia 1,33/min (45 s).
- Só a Suprema nunca falta mana (60 de custo; em 35 s regeneram 175).
- Suprema na recarga **junto** com Básico no ritmo máximo pede 8,4 de regen/s →
  Espírito 12 (nível 13 na build; 7 com os itens da loja). No nível 10, quando a Suprema
  chega, a build faz 7,7/s: ou Básico cheio, ou Suprema a cada ~58 s.
- Com mana curta, em alvo único, 60 de mana renderiam mais em 10 Básicos (160) que na
  Sol Carmesim (125). A Suprema vale pela área.
- Rotação completa (4 magias na recarga, Fogo) = 14,5 mana/s → Espírito 32: fora de
  alcance na v0.2 (correto: a mana limita as especiais).
- Dano por mana por slot (alvo único): Básico 2,2–3,2 · Especial 0,7–2,1 · Técnica
  0,8–1,7 · Suprema 1,8–2,4 (projéteis múltiplos sobem se todos acertarem). As magias
  de controle (Amarras, Pausa, Prisão) são as mais baixas: pagam pelo controle.
  Contra 3 alvos o Pilar Ígneo sobe de 1,3 para ~3,9.

---

## 5. Sorteio do grimório

### 5.1 Folhas

| Folhas | Chance | 1 em | Dano × | Mana × |
|---|---|---|---|---|
| 1 | 40% | 2,5 | 1,00 | 1,00 |
| 2 | 30% | 3,3 | 1,04 | 1,08 |
| 3 | 20% | 5 | 1,08 | 1,16 |
| 4 | 8,5% | 11,8 | 1,13 | 1,25 |
| 5 | 1,5% | 66,7 | 1,18 | 1,35 |

3 folhas ou mais: 30% · 4 ou mais: 10% · multiplicador de dano médio da população: 1,042.
Maior vantagem real de 5 folhas hoje: Anti-Magia no nível 8 em vez de 12 (~26 min antes).

### 5.2 Atributos (17 sorteáveis; pesos somam 100)

| Raridade | Atributos | Cada um | Total |
|---|---|---|---|
| Comum | Fogo, Água, Vento, Terra, Plantas | 12% | 60% |
| Incomum | Relâmpago, Gelo, Cristal, Correntes | 6% | 24% |
| Raro | Luz, Trevas, Espelhos, Mercúrio | 3% | 12% |
| Épico | Espacial, Gravidade, Sangue | 1,1% | 3,3% |
| Lendário | Tempo | 0,7% (1 em 143) | 0,7% |

Combinações: 1 folha + Comum = 24% · 5 folhas + Épico ou Tempo = 0,06% (1 em 1.667) ·
5 folhas + Tempo = 0,0105% (1 em ~9.500). Num servidor de 20: 26% de chance de ter alguém
com 5 folhas e 13% de ter alguém com Tempo.

### 5.3 Paridade entre atributos (base, alvo único)
- **DPS do Básico:** Mercúrio 20,0 · Terra 19,0 · Espacial 18,9 · Luz 18,8 · Relâmpago 18,6 ·
  Cristal 18,0 · Fogo/Espelhos/Sangue 17,8 · Vento 17,5 · Trevas 17,0 · Água/Plantas/Tempo
  16,7 · Gravidade 16,0 · Gelo 15,6 · **Correntes 15,0**. Mediana 17,8; Correntes fica 16%
  abaixo (meta ±15%; tem puxão como compensação).
- **Supremas:** 110–145 de dano base (Épicos ~+8% sobre os Comuns). Ok.
- **Controle:** Pausa (Tempo) congela 24% do tempo, Amarras 22%, Vinhas 23%, Faísca
  atordoa 21%. Três jogadores de controle + bloqueio perfeito → Golem travado > 90%.

---

### Outliers Detected

| Valor | Meta (GDD) | Atual | Problema |
|---|---|---|---|
| Golem em trio no nível da missão | 60–120 s | 19–43 s | chefe curto |
| Golem sozinho no nível 14 | 2,5–4 min | ~65 s | chefe curto |
| XP/min Golem ÷ Cavaleiros | ≤ 1,1 | 1,3–1,4 (+ itens) | farm dominante |
| Mítico na região 1 | 0% | 22% por abate do Golem | quebra a escada de itens |
| Nível ao chegar (Cavaleiros / Golem) | ≥ faixa − 1 | −3 / −8 | história atrasada |
| Maior muro de farm | ≤ 6 min | ~26 min (nv 8 → 12) | zona morta |
| TTK Cavaleiro de nível igual | ≤ 15 s | 16,2 s (nv 12) | vida +30%/nível |
| Espírito p/ Básico infinito | ≤ 6 | 9 (Vento, Luz), 12 (Relâmpago) | custo fixo 6 |
| DPS do Básico ÷ mediana | ±15% | Correntes −16% | leve |
| Combo ÷ Básico | 1,0–1,3 | 0,99 (com recuperação) / 1,9 (sem) | depende do código |

### Degenerate Strategies Found
- **Farm do Golem em grupo (crítico):** domina XP, moedas e itens a partir do nível 6;
  não há contra-jogo.
- **Fugir do Golem atirando (crítico):** velocidade 12 < andar 16 e alcance 20 < magias
  55–140; a coleira (130) não ajuda. Luta sem risco.
- **Combo em laço (crítico se o código fizer):** sem a recuperação de 1,2 s o combo dá
  1,9× o Básico, sem mana, e Força (4%/ponto) vira a única escolha de pontos.
- **Trava com Faísca (se atordoar reiniciar o preparo):** 0,15 s a cada 0,7 s deixa
  0,55 s livres; Javali, Bandido, Cavaleiro e Golem (preparo 0,6–1,1 s) nunca atacam.
- **Cadeia de controle no chefe:** 3 jogadores de controle mantêm o Golem > 90% parado.
- **Planar + combo aéreo:** se planar contar como queda, ×1,5 permanente.
- **Sangue quase imortal:** no nível 10 drena ~7,3 vida/s + Pacto 4,2/s contra 11,7/s do
  Golem. Aceitável no PvE; rever antes dos duelos.
- **Voo infinito (nível 15):** regen 9,2/s (Espírito 14) > custo 6/s; voando acima de
  inimigos corpo a corpo não há risco.

### Progression Analysis
Curva de XP saudável (potência 1,6, ~20–40% a mais por nível). O problema é a entrega:
a história cobre só até o nível 8 e manda o jogador para faixas mais altas; o resto é
Caçada, com 26 min seguidos antes da Anti-Magia. Do 5 ao 10 não há desbloqueio. Itens
do Golem valem mais que 5 níveis. Detalhes: §2.

### Recommendations

| # | Prioridade | Problema | Mudança no Config | Impacto |
|---|---|---|---|---|
| R1 | Crítica | Golem curto e farm dominante | `C.INIMIGOS.golem.vida` 5000 → **12000** | trio 60–100 s (nv 8–12); XP/min 1,02× |
| R2 | Crítica | Mítico no chefe da região 1 | `C.DROPS.golem.itens`: tirar `"olho_dragao"` e `"fio_vazio"`; `C.DROPS.golem.chance` 1.0 → **0.5** | pico ×1,78 → ×1,51; conjunto ~2 h |
| R3 | Alta | História atrasada; muro de 26 min | Pacote A (abaixo) | sempre na faixa; muros ≤ 6 min |
| R4 | Alta (conferir código) | Combo em laço | `C.COMBATE.comboReset` 1.2 tem de ser recuperação após o 3º golpe; senão `C.COMBATE.combo` {9,10,16} → **{5,6,9}** | combo/Básico 1,9 → ~1,1 |
| R5 | Média | Vida do inimigo +30%/nível, fora do Config | novas `C.INIMIGO_VIDA_NIVEL = 0.2` (hoje 0,30 no código) e `C.INIMIGO_DANO_NIVEL = 0.12` | Cavaleiro nv 12: 16,2 → 13,5 s; troca 1,6 → 1,9 |
| R6 | Média | Básico rápido gasta mana demais | `C.PERSONAGEM.regenBase` 5 → **6**; `.mana` 6 → **5** em Faísca (`C.ATRIBUTOS[6].magias[1]`), Lâmina de Vento (`[3].magias[1]`) e Flecha de Luz (`[10].magias[1]`) | Espírito p/ infinito 4–12 → 0–4; Suprema + Básico no nv 10 |
| R7 | Média | Trava de controle | regra: atordoar **pausa** o preparo; novas `C.COMBATE.chefeControle = 0.5` e `C.COMBATE.chefeImune = 4` | Golem travado > 90% → ~25% |
| R8 | Média | Golem sem risco | ataque à distância, ex.: `C.INIMIGOS.golem.arremesso = { dano = 25, alcance = 70, cd = 8, preparo = 1.2, raio = 8 }` (novo; precisa de código) | luta exige esquiva |
| R9 | Baixa | Aéreo forte demais | `C.COMBATE.aereoDano` 1.5 → **1.25**; sem bônus planando/voando | pular vira opção, não obrigação |
| R10 | Média | Voo infinito (Vento já no nv 6 por `C.MOVIMENTO.vooNivelVento`: regen 6,5 > 6) | regra: sem regen voando (ou `C.MOVIMENTO.vooMana` 6 → 10) | voo vira viagem (~35–60 s) |
| R11 | Baixa | Correntes −16% | `C.ATRIBUTOS[9].magias[1].dano` 15 → **16** | entra em ±15% |

**Pacote A (R3), tudo junto:**
- `C.MISSOES[3].xp` (Obeliscos) 200 → 300 · `C.MISSOES[4].xp` (Javalis) 260 → 400
- `C.MISSOES[5].xp` (Bandidos) 400 → 700 · `C.MISSOES[6].xp` (Cavaleiros) 600 → 1000
- `C.MISSOES[6].nivel` = 7 (novo) · `C.MISSOES[7].nivel` = 9 (novo; o código precisa
  checar `nivel` em toda missão, hoje só a 8 usa)
- `C.INIMIGOS.cavaleiro.nivel` {8,12} → {7,11} · `C.INIMIGOS.golem.nivel` {14,14} → {10,10}
- `C.ANTIMAGIA_NIVEL` 12 → 11 **e** `C.MISSOES[8].nivel` 12 → 11 (o mesmo valor está nos
  dois lugares). `C.ANTIMAGIA_NIVEL_5F` fica 8.

Depois de mudar, rode de novo este balanço: R1 e R3 mexem juntos no ritmo (sem R1, o farm
do Golem fura o Pacote A).

### Values That Need Attention
Sem meta definida — **não julgados**:
- `C.ITENS[*].bonus.vel` — não existe fórmula de quanto vale 1 de velocidade.
- `C.INIMIGOS.cavaleiro.armadura` — sem efeito numérico.
- Economia: `moedas` dos inimigos, `C.ITENS[*].preco`, `C.VENDA`. A loja inteira custa
  1.380 moedas e a história paga 1.680: depois do nível ~6 as moedas não têm destino.
  Precisa de GDD de economia (sumidouros).
- `C.ESQUADROES[*].valor` — Serpentes (+15% regen) rende ~+10% de DPS em luta longa,
  mais que Fênix (+5%); observar.
- Cura e escudo não crescem com o nível: 40 de cura = 40% da vida no nível 1, 12% no 10.
- `C.xpPara` (80 e 1,6) são números dentro da função; viram chaves se forem ajustados.
- XP do abate não cresce com o nível do inimigo: compensa caçar o mais fraco da faixa.
- Descrição da Anti-Magia diz "magos e chefes"; o código fala em `magico`. Igual hoje
  (o Golem é os dois); decidir antes de um chefe não mágico.
- `C.MOVIMENTO`, `C.CLIMA`, `C.DIA_MINUTOS` — sensação; validar em playtest.

---

## Próximo passo
- [A] Corrigir agora o item de maior prioridade, passo a passo
- [B] Salvar o relatório — **feito** (este arquivo)
- [C] Parar aqui e revisar manualmente

Rode `/balance-check` de novo depois das mudanças.
