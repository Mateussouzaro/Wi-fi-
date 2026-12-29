# Combate e Progressão

> **Sistemas:** Combate (nº 3), Movimento (nº 4, resumo), Progressão (nº 5),
> Esquadrões e hierarquia (nº 6, resumo), Inimigos e chefes (nº 7) · **Camada:** Core
> **Status:** Implementado v0.2 · GDD em rascunho (aguarda revisão do dono)
> **Números:** `roblox-magic-era/src/Config.lua` — `C.PERSONAGEM`, `C.xpPara`, `C.vidaMax`,
> `C.COMBATE`, `C.MOVIMENTO`, `C.INIMIGOS`, `C.ZONAS`, `C.DROPS`, `C.RANKS`, `C.ESQUADROES`,
> `C.MISSOES`, `C.CACADA` · Magias: `grimorio-e-magias.md` · Balanço: `design/balance/balance-v0.2.md`
>
> Regras marcadas **(proposta)** não estão no Config: são a decisão desta GDD e precisam
> ser conferidas no código.

---

## 1. Visão geral (Overview)

Combate de ação em tempo real, validado no servidor: combo de 3 golpes, magias do
grimório, esquiva com invulnerabilidade, bloqueio que corta 75% do dano (o bloqueio
perfeito atordoa quem atacou), golpe aéreo mais forte e crítico. Os inimigos têm faixa
de nível, golpe telegrafado (preparo), aggro, coleira e renascimento; o Golem Ancestral
é o chefe da região. A progressão vem de abates e missões: XP → nível (até 50), 3 pontos
por nível (Força, Poder, Vitalidade, Espírito), novos slots e movimentos, méritos →
patente, e um esquadrão a partir do nível 3.

## 2. Fantasia do jogador (Player Fantasy)

"Eu vejo o golpe vindo, desvio no último instante e respondo com a minha magia."

- **MDA — estéticas-alvo:** Desafio (principal), Sensação (impacto, empurrão),
  Fantasia (cavaleiro de um esquadrão); na progressão, conquista (nível, patente).
- **SDT:** Competência — todo ataque inimigo tem preparo visível (0,45–1,1 s), então o
  jogador sabe por que levou dano. Autonomia — onde pôr os pontos, qual esquadrão,
  combo ou magia. Pertencimento — esquadrão e chefe em grupo.
- **Flow:** dente de serra. Cada tipo novo de inimigo recomeça a dificuldade e ela sobe
  dentro da faixa; o chefe fecha o capítulo.
- **Pilar 2 — Ação legível no celular:** lutas curtas (4–15 s por inimigo comum),
  resposta imediata ao toque. **Pilar 3 — Crescer juntos:** o Golem foi feito para grupo.

## 3. Regras detalhadas (Detailed Design)

### 3.1 Personagem
- Vida máxima: F1. Mana e regeneração: `grimorio-e-magias.md` F2/F3.
- Nível 1 a `C.PERSONAGEM.nivelMax` (50). Cada nível ganho dá `pontosNivel` (3) pontos:
  no nível n o jogador tem 3 × (n − 1) pontos.
- Pontos (no Mestre Orvin): **Força** +4% no combo · **Poder** +2,5% nas magias ·
  **Vitalidade** +10 de vida · **Espírito** +8 de mana e +0,3 de regeneração/s.
- Itens somam os mesmos atributos (`C.ITENS[i].bonus`). `vel` das botas: sem valor por
  ponto no Config — decisão em aberto.
- Redistribuir pontos: grátis na v0.2 (proposta; no futuro pode custar moedas).
- Subir de nível enche vida e mana (proposta).

### 3.2 Combo corpo a corpo
1. Cada toque no botão de golpe dá o próximo golpe de `C.COMBATE.combo` = {9, 10, 16}.
2. Intervalo mínimo entre golpes: `comboIntervalo` (0,32 s); toques antes disso são ignorados.
3. Acerta inimigos a ≤ `comboAlcance` (9 studs) num cone de 90° à frente (proposta).
4. O 3º golpe empurra o alvo (`comboEmpurra` = 30).
5. **Depois do 3º golpe há recuperação de `comboReset` (1,2 s)** antes do golpe 1 voltar.
   Se o jogador ficar `comboReset` sem golpear, o combo volta ao golpe 1. **(proposta —
   obrigatória para o balanço; sem ela o combo dá ~1,9× o DPS do Básico, ver balance R4)**
6. Esquivar, bloquear ou lançar magia volta o combo ao golpe 1.

### 3.3 Golpe aéreo
Golpe de combo dado em queda livre (depois de pular, sem planar e sem voar) causa
× `aereoDano` (1,5). Planando ou voando: sem bônus (proposta).

### 3.4 Esquiva
Avança `esquivaDist` (26 studs) na direção do movimento (para trás se parado), com
invulnerabilidade por `esquivaInvul` (0,4 s); recarga `esquivaCd` (1,1 s). Para em obstáculo.

### 3.5 Bloqueio e contra-ataque
- Segurar bloqueio: dano frontal (180° à frente) × (1 − `bloqueioReducao`) = ×0,25.
  Bloqueando não dá para golpear nem lançar magia, e o jogador anda a 50% (proposta).
- **Bloqueio perfeito:** se o golpe chega até `bloqueioPerfeito` (0,3 s) depois de começar
  a bloquear: dano 0 e o atacante corpo a corpo fica atordoado por `contraAtordoa` (1,2 s).
  Contra projétil: dano 0, sem atordoar.
- Chefes: atordoamento ×0,5 e 4 s de imunidade depois (proposta, ver magias 3.6).

### 3.6 Crítico e dano recebido
- Crítico: `critChance` 8% em todo acerto direto (combo e magia), × `critMult` 1,6.
  Não vale para queima, cura nem escudo (proposta).
- Ordem do dano recebido: esquiva (anula) → escudo absorve → bloqueio reduz → vida.
- Dano mostrado e aplicado: inteiro mais próximo, mínimo 1 (proposta).

### 3.7 Inimigos e chefes

| Inimigo | Faixa | Vida / dano (1º nível) | Ataque | XP / moedas |
|---|---|---|---|---|
| Lobo da Névoa | 1–3 | 70 / 7 | mordida 6 studs · 1,6 s · preparo 0,45 s | 20 / 5 |
| Javali de Pedra | 3–5 | 140 / 12 | investida de 30 studs · 2,2 s · 0,7 s | 40 / 9 |
| Mago Bandido | 5–8 | 150 / 14 | magia a 55 studs · 2,4 s · 0,7 s · mágico | 65 / 15 |
| Cavaleiro Corrompido | 8–12 | 300 / 20 | espada 8 studs · 2,0 s · 0,6 s · armadura | 110 / 25 |
| Golem Ancestral (chefe) | 14 | 5000 / 35 | golpe 20 studs · 3,0 s · 1,1 s · mágico | 1500 / 500 |

Velocidade (studs/s): 18 / 16 / 14 / 15 / 12. Aggro: 55 / 45 / 70 / 60 / 90 studs.

1. **Zonas** (`C.ZONAS`): cada zona mantém `qtd` inimigos dentro de `raio` do `centro`.
   Lobos: 6 a oeste + 4 ao norte; Javalis: 5 a sudoeste; Bandidos: 6 na planície leste;
   Cavaleiros: 5 perto da aldeia da colina; Golem: 1 na Clareira Antiga.
2. **Nível:** sorteado por igual dentro da faixa a cada nascimento; aparece na placa ("Nv 10").
3. **Força por nível:** F4 (vida +30% e dano +12% por nível acima do 1º do tipo).
4. **Comportamento:** passeia; entra em aggro com jogador a ≤ `aggro` studs ou ao levar
   dano; persegue a `vel`; ao chegar a ≤ `alcance` começa o **preparo** (brilho + animação,
   `preparo` s) e então ataca; espera `cd` s. Bandido (`distancia`) atira projétil.
   Javali: o preparo vira uma investida em linha de `investida` studs.
5. **Coleira:** a mais de `C.INIMIGO_LONGE` (130 studs) do ponto de nascimento, volta
   para casa; na volta ignora jogadores, não leva dano e recupera toda a vida (proposta).
6. **Renascer:** `C.INIMIGO_RENASCER` (20 s) após morrer; Golem: `renascer` (120 s).
7. **Marcas:** `magico` — leva ×1,5 de magias com `anula`. `armadura` (Cavaleiro) — sem
   efeito numérico na v0.2 (decisão em aberto). `chefe` — barra de vida no topo da tela,
   não é puxado/empurrado, controle reduzido (proposta).
8. **Golem — Planejado:** fases e um ataque à distância (sem isso, quem é mais rápido
   que 12 studs/s foge dele para sempre; ver balance R8).

### 3.8 Abate e recompensas
- **Crédito (proposta):** todo jogador que causou ≥ 10% da vida máxima do inimigo
  (chefe: ≥ 5%) recebe o abate: XP, moedas, progresso de missão e o próprio sorteio de item.
- XP e moedas por tipo: `C.INIMIGOS[t].xp` / `.moedas` (fixos, não crescem com o nível).
- Item: chance `C.DROPS[t].chance`; se sair, 1 item por igual da lista `C.DROPS[t].itens`.

### 3.9 XP, níveis e desbloqueios
- `C.xpPara(n)` = XP para ir do nível n ao n+1 (F6). Sobra de XP passa para o próximo
  nível; vários níveis de uma vez são possíveis.
- No nível 50 a XP para de contar (barra "MÁX").

| Nível | Desbloqueio |
|---|---|
| 2 | pulo duplo (`puloDuploNivel`) |
| 3 | esquadrão (`C.ESQUADRAO_NIVEL`) |
| 4 | planar (`planarNivel`) |
| 5 | Técnica, slot 3 |
| 8 / 12 | missão da Anti-Magia (5 folhas / demais) |
| 10 | Suprema, slot 4 |
| 15 | voo (`vooNivel`) |

### 3.10 Patentes (méritos)
Méritos vêm de missões e Caçadas. Patente = a maior com méritos ≥ limite (F7):
Novato 0 · Cavaleiro Júnior 150 · Cavaleiro Intermediário 500 · Cavaleiro Sênior 1200 ·
Vice-capitão 2500 · Capitão 5000. Na v0.2 a patente é título (placa e menu).

### 3.11 Esquadrões
A partir do nível 3, no Quadro dos Esquadrões; um por vez.
- Grifos Dourados (Capitã Seraphine): XP +5%
- Corvos de Ferro (Capitão Dorian): combo +8%
- Fênix Carmesim (Capitã Ignis): magia +5%
- Lobos de Prata (Capitão Varek): vida +8%
- Serpentes de Jade (Capitã Nyssa): regeneração de mana +15%

Trocar de esquadrão: permitido, mantém méritos e patente (proposta).
Bases, uniformes e missões de esquadrão: Planejado.

### 3.12 Movimento (resumo)
Andar 16 · correr 28 · pulo 50 (studs/s). Pulo duplo no nível 2. Planar no nível 4:
cai a 10 studs/s e avança a 34. Voo no nível 15 (atributo Vento: nível 6,
`C.MOVIMENTO.vooNivelVento`): 46 studs/s, gasta 6 de mana/s; com
mana 0 passa a planar. Mana não regenera voando (proposta, ver balance R10).
Obeliscos: tocar ativa; menu de viagem entre os ativos. Escalada: Planejado.

### 3.13 Missões (o que importa para a progressão)

| # | Missão | Meta | XP | Moedas | Méritos |
|---|---|---|---|---|---|
| 1 | Primeiras Magias | 8 magias | 80 | 40 | 20 |
| 2 | Lobos na Estrada | 5 lobos | 150 | 60 | 40 |
| 3 | Os Obeliscos Antigos | 3 obeliscos | 200 | 80 | 50 |
| 4 | Pele de Pedra | 5 javalis | 260 | 100 | 60 |
| 5 | Magos Sem Lei | 6 bandidos | 400 | 160 | 90 |
| 6 | Armaduras Vazias | 5 cavaleiros | 600 | 240 | 120 |
| 7 | O Golem Ancestral | 1 Golem | 1500 | 700 | 300 |
| 8 | O Grimório Sem Cor | nível 12 + altar | 800 | 300 | 200 |
| — | Caçada do Reino (repete) | 8 de qualquer tipo | 300 | 120 | 60 |

Em ordem; o campo `nivel` (hoje só na missão 8) exige um nível mínimo para aceitar.
A Caçada pode correr junto com a história (proposta).

### 3.14 Morte
Vida 0 → renasce em 5 s no obelisco ativo mais próximo (ou na Vila de Aurélia), com
vida e mana cheias e recargas zeradas. Não perde XP, moedas, itens nem progresso de
missão (proposta: falha frequente, custo baixo).

## 4. Fórmulas (Formulas)

**F1 — Vida máxima** (`C.vidaMax`)
`vidaMax = (vidaBase + vidaNivel × (nivel − 1) + vidaVit × vit) × (1 + 0,08 nos Lobos de Prata)`
= `100 + 15·(nivel−1) + 10·vit`. Exemplo: nível 10, vit 9 → 100 + 135 + 90 = **325**.
Faixa v0.2: 100 (nível 1) a ~1.250 (nível 50, tudo em Vitalidade + itens).

**F2 — Dano do combo (por golpe)**
`golpe = arred( combo[i] × (1 + danoForca × forca) × (1 + danoNivel × (nivel − 1)) × bonusCorvos × aereo × crit )`
`combo` = {9, 10, 16}; `danoForca` 0,04; `danoNivel` 0,06; `bonusCorvos` 1,08 ou 1;
`aereo` 1,5 ou 1; `crit` 1,6 (8%) ou 1. Exemplo: golpe 3, nível 10, força 9:
16 × 1,36 × 1,54 = 33,5 → **34**.

**F3 — DPS do combo**
`DPS = (9 + 10 + 16) × mult / (2 × comboIntervalo + comboReset)` = 35 / 1,84 = **19,0** base
(com a recuperação de 3.2). Sem a recuperação: 35 / 0,96 = 36,5 (a evitar).
Comparação: Bola de Fogo de 3 folhas = 16 × 1,08 / 0,9 = 19,2 base.

**F4 — Inimigo por nível** (`Lmin` = `C.INIMIGOS[t].nivel[1]`)
`vida(L) = vida × (1 + 0,30 × (L − Lmin))` · `dano(L) = dano × (1 + 0,12 × (L − Lmin))`
Exemplo: Cavaleiro nível 10 → 300 × 1,6 = **480** de vida; 20 × 1,24 = **24,8** de dano.
Golem (faixa 14–14) → sempre 5000 / 35. Obs.: 0,30 e 0,12 não têm chave no Config
(balance R5 sugere `C.INIMIGO_VIDA_NIVEL` e `C.INIMIGO_DANO_NIVEL`).

**F5 — Dano recebido**
`recebido = max(0, dano − escudo) × (bloqueando de frente ? 0,25 : 1)`; perfeito ou
esquiva → 0. Exemplo: golpe do Golem 35 bloqueado → 8,75 → **9**.

**F6 — XP por nível** (`C.xpPara`): `xpPara(n) = floor(80 × n^1,6)`
Curva de potência (entre linear e quadrática): cada nível pede ~20–40% a mais.

| Nível | XP p/ subir | XP total p/ chegar ao seguinte |
|---|---|---|
| 1 | 80 | 80 |
| 2 | 242 | 322 |
| 3 | 463 | 785 |
| 4 | 735 | 1.520 |
| 5 | 1.050 | 2.570 |
| 6 | 1.406 | 3.976 |
| 7 | 1.799 | 5.775 |
| 8 | 2.228 | 8.003 |
| 9 | 2.690 | 10.693 |
| 10 | 3.184 | 13.877 |
| 11 | 3.709 | 17.586 |
| 12 | 4.263 | 21.849 |
| 13 | 4.846 | 26.695 |
| 14 | 5.456 | 32.151 |
| 15 | 6.093 | 38.244 |

**F7 — Patente** (`C.rank`): maior i com `meritos ≥ C.RANKS[i].meritos`.
Exemplo: 880 méritos (história inteira) → Cavaleiro Intermediário.

**F8 — XP ganha por abate**: `xp = C.INIMIGOS[t].xp × (1 + 0,05 nos Grifos Dourados)`.
Caçada: +300 a cada 8 abates → média de +37,5 por abate.

**F9 — Tempo para matar** (balanço): `TTK = ceil(vida(L) / dano_por_acerto) × recarga`.
Exemplo: Cavaleiro nível 8 (300) contra Bola de Fogo de 29 → 11 acertos × 0,9 = **9,9 s**.

## 5. Casos-limite (Edge Cases)

- **Vários níveis de uma vez** (ex.: Golem 1500 + missão 1500 no nível 6 → nível 8):
  repete a subida, dá 3 pontos por nível e guarda a sobra.
- **Nível 50:** XP extra é descartada; a barra mostra "MÁX".
- **Morrer no meio da luta com o Golem:** o dano já causado continua valendo para o crédito.
- **Dois jogadores no mesmo inimigo:** ambos ganham se cada um causou ≥ 10% (3.8);
  quem só encostou não ganha (evita "carona").
- **Puxar o inimigo até a coleira:** ele volta invulnerável e com vida cheia (3.7.5).
- **Correr de inimigo corpo a corpo:** correr (28) é mais rápido que todos; é permitido.
  O Golem precisa de ataque à distância (Planejado) para não virar luta sem risco.
- **Atordoar no preparo:** o preparo pausa e continua (magias 3.6); nunca reinicia.
- **Controle em chefe:** ×0,5 na duração e 4 s de imunidade (proposta).
- **Golpe aéreo planando ou voando:** sem bônus.
- **Bloqueio de costas:** sem redução.
- **Bloqueio perfeito contra projétil:** dano 0, sem atordoar.
- **Esquiva e efeitos já aplicados:** a esquiva evita golpes novos, não remove lento ou
  queima já ativos (na v0.2 os inimigos não aplicam efeitos).
- **Recompensa de inimigo de nível alto:** XP fixo; vale mais caçar o de nível baixo da
  faixa (aceito na v0.2; ver balance "Valores sem meta").
- **Zona cheia de jogadores:** cada zona renasce `qtd` inimigos a cada 20 s; com muitos
  jogadores há disputa (observar nos testes).
- **Sair do jogo no meio da missão:** progresso salvo (a cada 120 s e ao sair).
- **Trocar de esquadrão:** bônus troca na hora; méritos e patente ficam.
- **Voo com mana 0:** passa a planar; não cai em pé de repente.
- **Missão com `nivel` acima do jogador:** Liora mostra "volte no nível X".

## 6. Dependências (Dependencies)

**Fornece**
- À Progressão: evento "abate" (tipo, nível, participantes) e "missão concluída".
- Às Missões: contagem de abates por tipo e de magias lançadas.
- Aos Equipamentos: sorteio de item por abate (`C.DROPS`).
- À Interface: vida, mana, XP, nível, patente, barra do chefe, números de dano.
- Ao Salvamento: nível, XP, pontos, méritos, esquadrão, missões.

**Precisa**
- De Atributos e magias: dano por magia, efeitos e escudos (`grimorio-e-magias.md` §6).
- Do Movimento/Mundo: posição, queda livre (golpe aéreo), obeliscos (renascer).
- Dos Equipamentos: bônus de `forca`, `poder`, `vit`, `espirito`, `vel`.
- Dos Esquadrões: bônus (XP, combo, magia, vida, regen).

Contrato: todo dano, XP e item é decidido no servidor; o cliente só pede a ação e mostra.

## 7. Botões de ajuste (Tuning Knobs)

| Chave no Config | Valor | Faixa segura | Tipo | Efeito / por quê |
|---|---|---|---|---|
| `C.PERSONAGEM.vidaBase/vidaNivel/vidaVit` | 100/15/10 | 80–150 / 10–25 / 5–15 | curva | aguentar 4+ golpes do inimigo da faixa |
| `C.PERSONAGEM.danoNivel` | 0,06 | 0,04–0,08 | curva | crescimento por nível |
| `C.PERSONAGEM.danoForca` | 0,04 | 0,025–0,05 | curva | valor do ponto de Força |
| `C.PERSONAGEM.pontosNivel` | 3 | 2–5 | curva | escolhas por nível |
| `C.PERSONAGEM.nivelMax` | 50 | — | gate | teto |
| `C.xpPara` (80 e 1,6) | 80 / 1,6 | 60–120 / 1,4–1,8 | curva | ritmo de níveis (literais na função) |
| `C.COMBATE.combo` | {9,10,16} | soma 25–40 | curva | DPS do combo ≈ Básico |
| `C.COMBATE.comboIntervalo` | 0,32 s | 0,25–0,45 | feel | ritmo do toque |
| `C.COMBATE.comboReset` | 1,2 s | 0,8–1,5 | feel/gate | recuperação após o 3º golpe |
| `C.COMBATE.comboAlcance/comboEmpurra` | 9 / 30 | 7–12 / 15–40 | feel | alcance e peso |
| `C.COMBATE.esquivaCd/esquivaInvul/esquivaDist` | 1,1 / 0,4 / 26 | 0,8–2 / 0,2–0,5 / 15–35 | feel | esquivar todo golpe exige atenção |
| `C.COMBATE.bloqueioReducao` | 0,75 | 0,5–0,8 | curva | bloquear é seguro, não imortal |
| `C.COMBATE.bloqueioPerfeito/contraAtordoa` | 0,3 / 1,2 s | 0,15–0,35 / 0,6–1,5 | feel | premia o tempo certo |
| `C.COMBATE.aereoDano` | 1,5 | 1,1–1,5 | curva | premia pular sem virar regra |
| `C.COMBATE.critChance/critMult` | 0,08 / 1,6 | 0,05–0,15 / 1,3–2 | curva | ~+5% de dano médio |
| `C.MOVIMENTO.*` | ver 3.12 | — | feel/gate | sensação e desbloqueios |
| `C.INIMIGOS[t].vida/dano` | ver 3.7 | — | curva | TTK e risco |
| `C.INIMIGOS[t].vel/alcance/aggro/cd/preparo` | ver 3.7 | preparo ≥ 0,4 s | feel | legível no celular |
| `C.INIMIGOS[t].nivel` | faixas | — | gate | onde cada tipo aparece |
| `C.INIMIGOS[t].xp/moedas` | ver 3.7 | — | curva | ritmo de progresso |
| `C.INIMIGOS.golem.renascer` | 120 s | 120–600 | gate | quanto dá para repetir o chefe |
| `C.INIMIGO_RENASCER` / `C.INIMIGO_LONGE` | 20 s / 130 | 10–40 / 90–180 | gate/feel | densidade e coleira |
| `C.ZONAS[z].qtd/raio` | ver 3.7 | — | gate | inimigos por zona |
| `C.DROPS[t].chance` | 0,12–1,0 | — | curva | ritmo de itens |
| `C.RANKS[i].meritos` | 0–5000 | — | gate | metas de longo prazo |
| `C.ESQUADROES[e].valor` | 0,05–0,15 | 0,03–0,15 | curva | escolha sem dominante |
| `C.MISSOES[m].xp/moedas/meritos/nivel` | ver 3.13 | — | curva/gate | ritmo da história |
| `C.CACADA.qtd/xp` | 8 / 300 | 5–12 / 150–500 | curva | farm entre capítulos |

Mudanças sugeridas: `design/balance/balance-v0.2.md` (R1–R11).

## 8. Critérios de aceitação (Acceptance Criteria)

**Funcionais (teste automático / QA)**
- [ ] `C.xpPara`: 1 → 80, 5 → 1.050, 10 → 3.184, 14 → 5.456.
- [ ] Ganhar 3.000 XP no nível 6 com 360 de XP leva ao nível 8 com 155 de sobra e +6 pontos.
- [ ] `C.vidaMax(10, 9)` = 325; com Lobos de Prata = 351.
- [ ] Combo: golpe 3 no nível 10 com força 9 = 34; o 4º toque só sai 1,2 s depois do 3º.
- [ ] Cavaleiro nível 10 nasce com 480 de vida e bate 24,8 (25 na tela).
- [ ] Bloqueio frontal: golpe de 35 vira 9; de costas, 35; perfeito, 0 + atordoa 1,2 s.
- [ ] Esquiva: nenhum dano durante os 0,4 s; segunda esquiva só após 1,1 s.
- [ ] Golpe aéreo ×1,5 só em queda livre (não planando, não voando).
- [ ] Crítico em 10.000 golpes: 8% ± 1 ponto percentual.
- [ ] Inimigo além de 130 studs volta e chega em casa com vida cheia.
- [ ] Inimigo renasce em 20 s; Golem em 120 s.
- [ ] Patente: 149 méritos = Novato; 150 = Cavaleiro Júnior; 5000 = Capitão.
- [ ] Dois jogadores com ≥ 10% do dano recebem o abate; um com 5% não (inimigo comum).

**Experienciais (playtest no Android)**
- [ ] 4 de 5 testadores esquivam de um golpe do Cavaleiro olhando só o preparo.
- [ ] Ninguém pergunta "por que eu morri?" sem saber responder (dano sempre telegrafado).
- [ ] O Golem em trio gera pelo menos uma "quase morte" e termina em 1–2 min.

**Metas de balanceamento (propostas — aguardam aprovação)**
- TTK de inimigo comum de nível igual, só com Básico: 4–12 s (Cavaleiro ≤ 15 s).
- Razão de troca (tempo para o inimigo me matar ÷ TTK) de nível igual: ≥ 2
  (Cavaleiro, que é elite: ≥ 1,5).
- DPS do combo ÷ DPS do Básico (mesmo nível, sem pontos): 1,0–1,3.
- Nível ao chegar em cada missão: ≥ mínimo da faixa do inimigo − 1.
- Maior "muro" de farm entre duas missões da história: ≤ 6 min.
- Tempo por nível até o 12: 2–8 min.
- Golem em trio no nível da missão: 60–120 s; sozinho no nível 14: 2,5–4 min.
- XP/min do farm do Golem ÷ XP/min de Cavaleiros: ≤ 1,1.
- Item Mítico: não cai na região 1 (fica para masmorras).
