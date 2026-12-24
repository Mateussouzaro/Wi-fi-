# Grimório e Magias

> **Sistemas:** Grimório (nº 1) + Atributos e magias (nº 2) · **Camada:** Core
> **Status:** Implementado v0.2 · GDD em rascunho (aguarda revisão do dono)
> **Números:** `roblox-magic-era/src/Config.lua` — `C.FOLHAS`, `C.ATRIBUTO_PESO`,
> `C.ATRIBUTOS`, `C.ANTIMAGIA`, `C.SLOT_NIVEL`, `C.PERSONAGEM`
> **Balanceamento:** `design/balance/balance-v0.2.md` · Combate: `combate-e-progressao.md`
>
> Regras marcadas **(proposta)** não estão no Config: são a decisão de design desta GDD
> e precisam ser conferidas no código.

---

## 1. Visão geral (Overview)

Na primeira entrada, o servidor sorteia um grimório de 1 a 5 folhas e um dos 17
atributos mágicos. As folhas multiplicam a mana máxima e o dano das magias. O atributo
dá 4 magias: Básico (nível 1), Especial (nível 1), Técnica (nível 5) e Suprema
(nível 10). Toda magia custa mana e tem recarga; o servidor valida mana, recarga,
alcance e acertos. A Anti-Magia (raridade Mítico) não é sorteada: vem da missão
"O Grimório Sem Cor" (nível 12, ou 8 com grimório de 5 folhas) e não gasta mana.

## 2. Fantasia do jogador (Player Fantasy)

"O grimório me escolheu — e esta magia é minha." O jogador deve sentir surpresa e
orgulho no sorteio, e depois domínio ao aprender as 4 magias do seu atributo.

- **MDA — estéticas-alvo:** Fantasia (ser um cavaleiro-mago), Descoberta (o que eu
  tirei? o que cada magia faz?), Expressão (cada atributo luta de um jeito),
  Sensação (efeitos e impacto).
- **SDT:** Competência (mirar, gastar mana na hora certa); Autonomia (quando usar cada
  magia, onde pôr pontos); Pertencimento (comparar grimórios com amigos).
- **Pilar 1 — Minha magia, minha identidade:** a raridade dá brilho, não obrigação.
  1 folha precisa ser viável: a diferença de dano entre 1 e 5 folhas é no máximo 18%.

## 3. Regras detalhadas (Detailed Design)

### 3.1 Sorteio do grimório
1. Acontece uma única vez por conta, no servidor, na primeira entrada, **só depois** que
   os dados do jogador carregaram com sucesso.
2. Folhas: sorteio ponderado por `C.FOLHAS[i].chance` (soma 100).
3. Atributo: sorteio ponderado; cada atributo pesa `C.ATRIBUTO_PESO[sua raridade]`
   (5×12 + 4×6 + 4×3 + 3×1,1 + 1×0,7 = 100).
4. Os dois sorteios são independentes.
5. O resultado é salvo na hora, antes da cena de escolha. A cena (livros flutuando,
   grimório na mão) só mostra o que já foi decidido. Sair e voltar não sorteia de novo.
6. v0.2: não existe re-sorteio. (Planejado: evolução de folhas e maestria.)

### 3.2 Folhas

| Folhas | Raridade | Chance | Mana × | Dano × |
|---|---|---|---|---|
| 1 | Comum | 40% | 1,00 | 1,00 |
| 2 | Incomum | 30% | 1,08 | 1,04 |
| 3 | Raro | 20% | 1,16 | 1,08 |
| 4 | Épico | 8,5% | 1,25 | 1,13 |
| 5 | Lendário | 1,5% | 1,35 | 1,18 |

Bônus extra de 5 folhas: a missão da Anti-Magia libera no nível 8 (`C.ANTIMAGIA_NIVEL_5F`).

### 3.3 Espaços de magia (slots)
- Slot 1 **Básico** (nível 1) · Slot 2 **Especial** (nível 1) · Slot 3 **Técnica**
  (nível 5) · Slot 4 **Suprema** (nível 10) — `C.SLOT_NIVEL = {1, 1, 5, 10}`.
- Custos padrão: 6 / 20 / 28 / 60 de mana. Recargas: 0,7–1,0 s / 6–10 s / 8–14 s /
  35 s (Tempo 40 s; Anti-Magia 45 s).
- Subiu de nível no meio da luta: o slot novo já pode ser usado.

### 3.4 Lançar uma magia (ordem do servidor)
1. O jogador está vivo e não está atordoado nem congelado.
2. O slot está liberado (nível ≥ `C.SLOT_NIVEL[slot]`).
3. A recarga do slot acabou.
4. Mana atual ≥ custo.
5. Gasta a mana, começa a recarga e executa o tipo da magia (3.5).

Se qualquer passo falhar: nada é gasto e o HUD avisa (botão treme; "Sem mana" ou o
tempo restante). A mira é a direção da câmera, ou o alvo travado se houver.
Não há recarga global: magias de slots diferentes podem sair em sequência imediata.

### 3.5 Tipos de magia
- **projetil** `{dano, vel, alcance, raio, qtd?, abertura?}` — sai na direção da mira a
  `vel` studs/s até `alcance`; acerta o primeiro inimigo a ≤ `raio` da trajetória e some;
  some também ao bater no terreno. Com `qtd` > 1: `qtd` projéteis em leque de
  `abertura` graus, espaçados por igual; cada um acerta 1 inimigo (o mesmo inimigo pode
  levar vários).
- **area** `{dano, alcance, raio, atraso, ticks?, intervalo?}` — no ponto mirado (no chão,
  limitado a `alcance`); depois de `atraso` s acerta todos no `raio`. Com `ticks`: repete
  `ticks` vezes a cada `intervalo` s (o 1º no fim do atraso). Um círculo no chão mostra
  a área durante o atraso.
- **aura** `{dano, raio, ticks, intervalo}` — centrada no lançador e o acompanha;
  `ticks` pulsos a cada `intervalo` s; o 1º é imediato.
- **linha** `{dano, comprimento, largura}` — instantânea; retângulo à frente do lançador.
- **investida** `{dano, distancia, largura}` — o lançador avança `distancia` studs (para em
  obstáculo) e acerta uma vez cada inimigo no corredor de `largura`.
- **escudo** `{valor, duracao}` — absorve até `valor` de dano por `duracao` s. Um escudo
  novo substitui o anterior (não soma).
- **cura** `{valor, raio}` — cura `valor` no lançador e em aliados a ≤ `raio`;
  `raio = 0` = só o lançador. Nunca passa da vida máxima.
- **teleporte** `{alcance, dano, raio}` — pisca até o ponto mirado (≤ `alcance`, chão
  válido mais próximo) e causa `dano` em `raio` no destino.

### 3.6 Efeitos (status)
- **queima** `{dps, dur}` — `dps` de dano por segundo durante `dur` s. Reaplicar renova a
  duração e fica com o maior `dps` (não soma). O `dps` é fixo: não usa a fórmula F1.
- **lento** `{pct, dur}` — velocidade −`pct`%. Vale só o maior ativo.
- **atordoa** `{dur}` — o alvo não anda nem ataca. **Pausa** o preparo do ataque, não
  o reinicia (proposta; ver balance R7). Reaplicar fica com a maior duração restante.
- **congela** `{dur}` — igual a atordoa, com visual de gelo.
- **puxa** `{forca}` / **empurra** `{forca}` — impulso de `forca` studs/s na direção do
  lançador / para longe dele. Chefes não são puxados nem empurrados (proposta).
- **drena** `{pct}` — o lançador cura `pct`% do dano realmente causado.
- **anula** `{}` — quebra o escudo do alvo; ×1,5 de dano contra inimigos com `magico = true`
  (Mago Bandido e Golem).
- **Controle em chefes (proposta, balance R7):** atordoa/congela duram ×0,5 e o chefe fica
  imune a controle por 4 s depois de cada um.

### 3.7 Atributos e magias
Formato: magia (dano · recarga · efeito). Custos e recargas exatos: `C.ATRIBUTOS`.

**Comum (12% cada)**
- **Fogo** — Bola de Fogo (16 · 0,9 s · queima 3/s 3 s) · Leque de Chamas (5×11) ·
  Pilar Ígneo (área 36, queima) · Sol Carmesim (área 125, raio 28, queima 8/s)
- **Água** — Projétil d'Água (15 · 0,9 s · empurra) · Chicote Aquático (linha 28, puxa) ·
  Bênção da Nascente (cura 40, raio 22) · Maremoto do Dragão (área 115, lento 40%)
- **Vento** — Lâmina de Vento (14 · 0,8 s) · Corte Cruzado (3×14) · Rajada Ascendente
  (investida 30, empurra) · Tornado Celeste (área 6×24, puxa)
- **Terra** — Pedra Arremessada (19 · 1,0 s) · Muralha de Rocha (escudo 70, 6 s) ·
  Espinhos da Terra (linha 34, atordoa 0,8 s) · Punho do Titã (área 130, atordoa 1,5 s)
- **Plantas** — Semente Explosiva (15 · 0,9 s) · Vinhas Aprisionadoras (área 18, congela
  1,6 s) · Flor da Vida (cura 38, raio 24) · Jardim Ancestral (área 5×24, drena 30%)

**Incomum (6% cada)**
- **Relâmpago** — Faísca (13 · 0,7 s · atordoa 0,15 s) · Passo Trovejante (investida 26) ·
  Corrente Elétrica (linha 36, atordoa 0,7 s) · Julgamento do Trovão (área 122, atordoa 1,2 s)
- **Gelo** — Estilhaço de Gelo (14 · 0,9 s · lento 30%) · Rajada Glacial (4×12, lento) ·
  Prisão de Gelo (área 22, congela 2 s) · Inverno Eterno (aura 4×30, lento 50%)
- **Cristal** — Lança de Cristal (18 · 1,0 s) · Armadura de Cristal (escudo 75, 7 s) ·
  Chuva de Cristais (área 3×14) · Catedral de Cristal (área 125, atordoa 1 s)
- **Correntes** — Corrente Lançada (15 · 1,0 s · puxa) · Amarras (área 15, congela 1,8 s) ·
  Chicote de Elos (linha 32) · Cárcere Infinito (área 110, congela 2,5 s)

**Raro (3% cada)**
- **Luz** — Flecha de Luz (15 · 0,8 s, a mais rápida) · Passo da Luz (teleporte 55, dano 22)
  · Cura Radiante (cura 45, raio 24) · Espadas do Sol (área 4×33)
- **Trevas** — Esfera Sombria (17 · 1,0 s · drena 15%) · Mão das Sombras (área 26, puxa) ·
  Manto Noturno (escudo 60, 6 s) · Eclipse Abissal (área 130, drena 20%)
- **Espelhos** — Reflexo Cortante (16 · 0,9 s) · Prisma Refletor (escudo 65, 6 s) ·
  Labirinto de Espelhos (aura 3×16, lento) · Mil Reflexos (9×20, leque 90°)
- **Mercúrio** — Bala de Mercúrio (18 · 0,9 s) · Chuva Metálica (área 3×13) · Domo de
  Mercúrio (escudo 85, 6 s) · Lanças Prateadas (7×24, leque 60°)

**Épico (1,1% cada)**
- **Espacial** — Fenda Espacial (17 · 0,9 s) · Portal (teleporte 75, dano 22) · Distorção
  (área 30, puxa) · Colapso Dimensional (área 135, puxa)
- **Gravidade** — Esfera Gravitacional (16 · 1,0 s · lento 30%) · Esmagar (área 32,
  atordoa 0,8 s) · Singularidade (área 4×11, puxa) · Queda dos Céus (área 138, atordoa 1,5 s)
- **Sangue** — Lâmina Rubra (16 · 0,9 s · drena 20%) · Lanças de Sangue (3×14, drena 15%) ·
  Pacto Sanguíneo (cura 50, só em si) · Maré Escarlate (aura 4×32, drena 25%)

**Lendário (0,7%)**
- **Tempo** — Projétil Temporal (15 · 0,9 s · lento 40%) · Pausa (área 14, congela 2,2 s) ·
  Retorno (cura 60, só em si) · Mundo Parado (aura 115, raio 34, congela 3 s, recarga 40 s)

### 3.8 Anti-Magia (Mítico)
- **Desbloqueio:** missão "O Grimório Sem Cor" (última da história, depois do Golem).
  Exige nível ≥ `C.ANTIMAGIA_NIVEL` (12), ou ≥ `C.ANTIMAGIA_NIVEL_5F` (8) com 5 folhas.
  O grimório negro fica no Altar Negro (`C.ALTAR_NEGRO`).
- **Magias (custo 0):** Corte Anulador (linha 20 · 1,1 s · anula) · Investida Negra
  (30 · 7 s · anula) · Rebater (escudo 90, 3 s · 12 s) · Lâmina do Vazio (área 145 ·
  45 s · anula). Os slots seguem os mesmos níveis (1, 1, 5, 10).
- **Uso (proposta — decisão do dono):** o jogador alterna entre o seu atributo e a
  Anti-Magia no menu do Grimório, fora de combate. As folhas do grimório continuam
  multiplicando o dano. A mana continua servindo ao voo.

## 4. Fórmulas (Formulas)

**F1 — Dano de uma magia (por acerto, por tick)**
`dano_final = arred( dano × (1 + danoNivel × (nivel − 1)) × (1 + danoPoder × poder) × folha.dano × bonusEsq × crit × anula )`

| Variável | Origem | Faixa (v0.2) |
|---|---|---|
| `dano` | `C.ATRIBUTOS[a].magias[s].dano` | 11–145 |
| `danoNivel` | `C.PERSONAGEM.danoNivel` = 0,06 | — |
| `nivel` | jogador | 1–50 |
| `danoPoder` | `C.PERSONAGEM.danoPoder` = 0,025 | — |
| `poder` | pontos + itens | 0–185 |
| `folha.dano` | `C.FOLHAS[n].dano` | 1,00–1,18 |
| `bonusEsq` | 1,05 na Fênix Carmesim; senão 1 | 1–1,05 |
| `crit` | 1,6 com 8% de chance; senão 1 (proposta: vale para magia) | 1–1,6 |
| `anula` | 1,5 se a magia tem `anula` e o alvo é `magico` | 1–1,5 |

`arred` = inteiro mais próximo, mínimo 1 (proposta). Exemplo: Bola de Fogo, nível 10,
poder 9, 3 folhas: 16 × 1,54 × 1,225 × 1,08 = 32,6 → **33**. Mínimo: 11 (nível 1,
poder 0, 1 folha). Projéteis múltiplos e ticks usam F1 cada um.

**F2 — Mana máxima** (`C.manaMax`)
`manaMax = floor( (manaBase + manaNivel × (nivel − 1) + manaEsp × esp) × folha.mana )`
= `floor((100 + 8·(nivel−1) + 8·esp) × folha.mana)`. Exemplos: nível 1, esp 0, 1 folha
= 100; nível 1, 5 folhas = 135; nível 10, esp 9, 3 folhas = floor(283,04) = **283**.

**F3 — Regeneração de mana (por segundo)**
`regen = (regenBase + regenEsp × esp) × (1 + 0,15 nas Serpentes de Jade)`
= `(5 + 0,3·esp)`. Exemplo: esp 9 → 7,7/s; com Serpentes 8,86/s.

**F4 — Espírito mínimo para lançar o Básico sem parar**
`esp_min = ceil( ((custo / recarga) / bonusRegen − regenBase) / regenEsp )`
Exemplo Fogo: 6 / 0,9 = 6,67 mana/s → (6,67 − 5) / 0,3 = 5,6 → **6**.
Resultados v0.2: recarga 1,0 → 4 · 0,9 → 6 · 0,8 → 9 · 0,7 (Relâmpago) → 12.

**F5 — Chances do sorteio**
`P(folhas = n) = C.FOLHAS[n].chance / 100` · `P(atributo a) = C.ATRIBUTO_PESO[raridade(a)] / 100`.
Comum 60% (12% cada) · Incomum 24% (6%) · Raro 12% (3%) · Épico 3,3% (1,1%) · Tempo 0,7%.
Exemplo: 5 folhas + Tempo = 0,015 × 0,007 = 0,0105% (1 em ~9.500).

**F6 — Valor de uma magia**
`DPS_base = dano × acertos × ticks / recarga` · `mana/s = custo / recarga` ·
`dano_por_mana = dano × acertos × ticks / custo`.
Exemplo: Bola de Fogo 16 / 0,9 = 17,8 DPS base; 6 / 0,9 = 6,7 mana/s; 2,67 de dano por mana.

**F7 — Dreno**
`cura = arred(pct / 100 × dano_causado)`, com `dano_causado` ≤ vida que o alvo tinha.

## 5. Casos-limite (Edge Cases)

- **Sair durante a cena do grimório:** o resultado já está salvo; ao voltar, a cena
  mostra o mesmo grimório. Não existe "re-sorteio por reentrada".
- **Falha ao carregar os dados (DataStore):** não sortear e não salvar nada; o jogador
  fica na tela de carregamento com "tentando de novo" (perfil vazio nunca sobrescreve
  um perfil existente).
- **Atributo salvo que não existe mais** (`C.atributo(id)` = nil): usar "fogo", registrar
  erro no log e manter as folhas.
- **Folhas fora de 1–5:** `C.manaMax` já usa 1 folha; o dano também usa `C.FOLHAS[1]`.
- **Mana insuficiente / em recarga / slot bloqueado:** recusado sem gastar nada (3.4).
- **Mira além do alcance (área, teleporte):** o ponto é puxado para o alcance máximo.
- **Teleporte para dentro de parede, água funda ou fora do mapa:** vai ao chão válido
  mais próximo na linha da mira; se não houver, a magia falha e devolve a mana.
- **Investida contra parede ou penhasco:** para no obstáculo; acerta quem estava no caminho.
- **Projétil em terreno:** some sem dano. Leque perto de um alvo grande: vários projéteis
  podem acertar o mesmo alvo (intencional).
- **Dois escudos:** o novo substitui o antigo. Anula quebra o escudo inteiro.
- **Cura com vida cheia:** a mana é gasta normalmente (sem bloqueio).
- **Dreno no golpe final:** cura só sobre a vida que o alvo ainda tinha.
- **Queima reaplicada:** renova a duração; não acumula.
- **Atordoar um inimigo no preparo:** o preparo pausa e continua depois (proposta). Evita
  a trava com a Faísca (0,15 s a cada 0,7 s), que impediria para sempre preparos ≥ 0,6 s.
- **Anti-Magia:** custo 0, nunca bloqueada por mana; a barra de mana continua (voo).
- **Fogo amigo:** não existe na v0.2 (sem PvP). Duelos: planejado.

## 6. Dependências (Dependencies)

**Fornece**
- Ao Combate: dano por acerto (F1), efeitos, custo e recarga, escudos e curas.
- À Interface: folhas, atributo, cores, nomes e ícones das magias, mana e recargas.
- Ao Salvamento: `folhas`, `atributo`, `antimagia` desbloqueada, atributo em uso.
- Aos Inimigos: o efeito `anula` (×1,5 em `magico`).

**Precisa**
- Da Progressão: `nivel` e `poder`/`esp` (pontos + itens) → `combate-e-progressao.md`.
- Do Esquadrão: bônus Fênix Carmesim (magia +5%) e Serpentes de Jade (regen +15%).
- Das Missões: conclusão de "O Grimório Sem Cor" para liberar a Anti-Magia.
- Do Salvamento: carregar antes de sortear.

Contrato com o Combate: o servidor calcula o dano (F1) e aplica no alvo; o cliente só
mostra os efeitos. Nenhum número de dano vem do cliente.

## 7. Botões de ajuste (Tuning Knobs)

| Chave no Config | Valor | Faixa segura | Tipo | Por quê |
|---|---|---|---|---|
| `C.FOLHAS[n].chance` | 40/30/20/8,5/1,5 | soma 100 | gate | 5 folhas raro (~1 em 67) |
| `C.FOLHAS[n].dano` | 1,00–1,18 | até 1,25 | curva | 1 folha viável (Pilar 1) |
| `C.FOLHAS[n].mana` | 1,00–1,35 | até 1,40 | curva | rareza sente-se na mana |
| `C.ATRIBUTO_PESO` | 12/6/3/1,1/0,7 | soma 100 | gate | Tempo ~1 em 143 |
| `C.ATRIBUTOS[a].magias[s].dano` | 11–145 | básico 13–20 | curva | DPS do básico ±15% da mediana |
| `...magias[s].mana` | 6/20/28/60 | 4–8 / 15–25 / 20–35 / 45–70 | curva | mana limita especiais |
| `...magias[s].cd` | 0,7–40 s | básico 0,6–1,2 | feel/gate | ritmo de toque no celular |
| `...magias[s].efeito` | ver 3.6 | atordoa ≤ 1,5 s; congela ≤ 3 s | curva | evitar trava |
| `C.SLOT_NIVEL` | {1,1,5,10} | — | gate | nova magia a cada fase |
| `C.PERSONAGEM.danoNivel` | 0,06 | 0,04–0,08 | curva | +6% por nível |
| `C.PERSONAGEM.danoPoder` | 0,025 | 0,02–0,04 | curva | 1 ponto ≈ +2,5% |
| `C.PERSONAGEM.manaBase/manaNivel/manaEsp` | 100/8/8 | — | curva | tamanho da reserva |
| `C.PERSONAGEM.regenBase` | 5 | 5–7 | curva | básico quase infinito cedo |
| `C.PERSONAGEM.regenEsp` | 0,3 | 0,2–0,5 | curva | valor do Espírito |
| `C.ANTIMAGIA_NIVEL` / `_5F` | 12 / 8 | 10–14 / 6–10 | gate | quando chega o Mítico |
| `C.ANTIMAGIA.magias[s].cd` | 1,1/7/12/45 | — | gate | sem mana → recarga maior |

Mudanças sugeridas pelo balanço (R6, R7, R11): `design/balance/balance-v0.2.md`.

## 8. Critérios de aceitação (Acceptance Criteria)

**Funcionais (teste automático / QA)**
- [ ] 100.000 sorteios simulados: cada nº de folhas a ±0,5 ponto percentual da chance;
      cada atributo a ±0,3 p.p. do seu peso.
- [ ] Reentrar 10 vezes não muda folhas nem atributo.
- [ ] F1: Bola de Fogo (nível 10, poder 9, 3 folhas) = 33; (nível 1, poder 0, 1 folha) = 16.
- [ ] F2: `manaMax(1,0,1)` = 100; `manaMax(1,0,5)` = 135; `manaMax(10,9,3)` = 283.
- [ ] Magia sem mana, em recarga ou com slot bloqueado é recusada e não gasta nada.
- [ ] Técnica só a partir do nível 5; Suprema só a partir do nível 10.
- [ ] Anti-Magia: custo 0; ×1,5 em Mago Bandido e Golem; quebra escudo.
- [ ] Teleporte nunca termina dentro de parede ou fora do mapa (20 tentativas).
- [ ] Queima não acumula; dreno nunca cura mais que o dano causado.

**Experienciais (playtest no Android)**
- [ ] 4 de 5 testadores dizem a raridade do que tiraram sem ajuda.
- [ ] Testadores de 1 folha não se sentem "perdedores" (pergunta pós-teste: nota ≥ 3/5).
- [ ] Cada atributo testado é reconhecido pelo efeito, sem ler o nome.
- [ ] Numa luta comum (≤ 15 s) ninguém fica sem mana usando só o Básico.

**Metas de balanceamento (propostas — aguardam aprovação)**
- DPS base do Básico entre atributos: dentro de ±15% da mediana (17,8).
- Espírito para Básico sem parar: ≤ 6 em todas as recargas.
- Suprema: 1 a cada 35 s; 110–145 de dano base em alvo único.
- Diferença de dano 1 → 5 folhas: ≤ 20%.
