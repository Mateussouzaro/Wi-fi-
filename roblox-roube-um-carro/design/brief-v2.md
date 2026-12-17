# Roube um Carro v2: brief (decisões finais do dono, 2026-12-08)

Substitui o loop da v1 (esteira + compra + roubo entre jogadores). O que funciona continua: catálogo de 36 carros,
8 raridades, 9 malhas base, renda e coleta, upgrades (vagas, bônus de renda, decoração/iluminação), eventos, níveis,
save com trava de sessão, framework e tema de UI, sons, efeito de chegada. Todos os números abaixo vão para
`Shared/Config.luau` (pontos de ajuste); nenhum fica no código.

**Decisões do dono sobre o plano v2 (2026-12-08, aprovadas):** (1) a base começa com **8 vagas**
(`Config.BASES.VAGAS_INICIAIS = 8`); (2) álbum: **+5% de renda por raridade completa** (`Config.COLECAO`, teto +40%);
(3) **sim** à v7 provisória da build do G1 (mapa + bases, loop velho desligado), só depois do smoke real PASSOU.

## 1. Loop central

1. **Arremesso da chave.** Na linha de arremesso (início do corredor) o jogador segura o botão; o medidor de força
   oscila 0→100→0; ao soltar, a chave voa reto pelo corredor.
2. **Onde cai, tem carro.** A chave encaixa no ponto livre mais próximo. Quanto mais longe, mais raro: a faixa de
   bioma é o tier de raridade.
3. **Lona.** O carro fica coberto por uma lona na cor do tier. Ao pegar, a lona é puxada (1,5 s) e a raridade pisca.
4. **Carregar.** O carro vai encolhido nas costas (o mesmo esquema do Chute e Rouba) até a base do jogador.
5. **Dono (NPC).** Cada carro tem um dono parado ao lado. Ao pegar, ele se assusta (durante a revelação) e persegue;
   é mais rápido quanto mais raro o carro. Se te pegar: atordoado, o carro volta, você renasce na base.
6. **Sniper da polícia.** Nos telhados, laser vermelho trava no alvo e depois atira; acerto = atordoamento +
   empurrão. Só mira em quem carrega um carro.
7. **Entrega.** Entrou na cerca da própria base com o carro → vai para uma vaga livre, efeito de chegada, renda.
   Base cheia: vender o carro carregado no tapete da barraca Vender (na praça, perto das bases) ou fundir.

Removido (desligado por flag, módulos preservados): esteira, compra na concessionária, roubo entre jogadores,
trava de portão, escudo.

## 2. Números iniciais (ajustar no playtest)

| Sistema | Valor |
|---|---|
| Corredor | 10 faixas × 40 studs (Z 0 → 400), largura 60 |
| Medidor | onda triangular, ciclo 1,2 s: `p(t) = 100 × (1 − |1 − 2·frac(t/1,2)|)` |
| Distância | `d = 10 + (p/100)^1,3 × 390`; janela perfeita p ≥ 94 (6%) → +15; teto 399 |
| Faixa | `faixa = floor(d/40) + 1` (1..10) |
| Encaixe | ponto livre mais próximo em ≤ 8 studs; senão o ponto livre mais próximo da mesma faixa; faixa cheia → chave volta ("Todos os carros daqui já têm dono!"), recarga 2 s |
| Pontos por faixa | 6 (faixas 1–3), 5 (4–7), 4 (8–10) = 50; reaparece 45 s depois de levado |
| Reserva | o ponto fica reservado ao arremessador por 20 s; uma chave ativa por jogador |
| Pegar | segurar 0,5 s a ≤ 8 studs; lona 1,5 s (o jogador já pode andar) |
| Dono | parado a 6 studs do carro; aggro 25 studs; susto = 1,5 s (a revelação); velocidade `16 + 2·tier` (18..36); pega a ≤ 4 studs; coleira 45 studs do ponto de origem (depois volta) |
| Pego pelo dono | atordoado 2 s, carro volta ao ponto (mesmo carro, coberto de novo), renasce na base |
| Carregando | WalkSpeed 14 (normal 16); bônus somados com teto +45% |
| Sniper | um a cada 3 faixas: telhados nas faixas 3, 6, 9 (alcance 3 faixas); faixa 1 sem sniper; laser 1,5 s, tiro = raycast na hora (cobertura salva); acerto: 1,2 s atordoado + empurrão (impulso 60); recarga 6 s; imune 3 s depois de atordoado |
| Tutorial | 3 primeiros arremessos com ciclo 1,8 s |

**Leitura do medidor** (início de cada faixa em p): 2: 13,9 · 3: 26,7 · 4: 37,8 · 5: 48,0 · 6: 57,5 · 7: 66,6 ·
8: 75,4 · 9: 83,8 · 10: 92,0. A faixa 10 é 8% do medidor (~96 ms no pico). A perfeita (≥ 94) sempre cai na 10.

**A perseguição é real (conta):** escapa se `coleira ≤ susto / (1/v_carga − 1/v_dono)`. Com v_carga 14, susto 1,5 e
coleira 45: tiers 1–5 escapam a pé (tier 5 no limite); 6–10 exigem bônus (com +45% → 20,3: até o tier 10 escapa),
desvio de obstáculo ou sorte. O sniper (1,2 s parado) entrega o jogador ao dono: os dois sistemas se somam.

## 3. Faixa → bioma → raridade

| Faixa | Bioma | Lona | Pesos de raridade |
|---|---|---|---|
| 1 | Grama | cinza | Comum 90 · Incomum 10 |
| 2 | Praia | cinza/verde | Comum 50 · Incomum 50 |
| 3 | Deserto | verde | Incomum 80 · Raro 20 |
| 4 | Floresta | azul | Raro 85 · Épico 15 |
| 5 | Neve | azul/roxo | Raro 40 · Épico 60 |
| 6 | Lava | roxo | Épico 85 · Lendário 15 |
| 7 | Cidade neon | dourado | Lendário 90 · Mítico 10 |
| 8 | Doces | rosa | Lendário 40 · Mítico 60 |
| 9 | Cogumelos | rosa | Mítico 90 · Secreto 10 |
| 10 | Espaço | preto/ciano | Secreto 100 (em evento: Secreto 97 · Edição Limitada 3) |

Lona = cor da raridade sorteada para o ponto (já decidida ao reaparecer; o arremessador vê a cor antes de pegar, o
modelo e o nome só na revelação). Dentro da raridade, o carro sai pelo `Economia.sortearCarro` atual (eventos de
categoria continuam valendo). Eventos com `mult` multiplicam os pesos da raridade em todas as faixas.

## 4. Economia

- **Renda:** sem mudança (`Economia.renda`: rendaBase 5 / 15 / 40 / 100 / 300 / 800 / 2.000 / 5.000 por s ×
  fator^0,8; bônus de upgrade, nível e evento). Coleta no tapete da base; coleta automática 15 s como hoje.
- **Venda:** `120 × renda/s` do carro (2 min de renda): Comum ≈ 600, Incomum 1,8 mil, Raro 4,8 mil, Épico 12 mil,
  Lendário 36 mil, Mítico 96 mil, Secreto 240 mil, Limitada 600 mil. Aceita carro da base ou o carro carregado.
- **Fusão:** 3 carros da mesma raridade → 1 carro sorteado da raridade seguinte (até Secreto; Limitada não se funde
  nem sai de fusão). Taxa: `60 × rendaBase` da raridade resultante (900 / 2,4 mil / 6 mil / 18 mil / 48 mil / 120 mil).
  Renda neutra (3×5 = 15 = 1 Incomum), libera 2 vagas e completa a coleção. Sempre dá certo.
- **Barracas** (R = renda/s total do jogador):

| Barraca | Item | Efeito | Preço |
|---|---|---|---|
| Vender | — | vende carro | — |
| Fusão | — | 3 → 1 | taxa acima |
| Rastros | 8 rastros cosméticos | atrás do jogador | 2 mil, 10 mil, 50 mil, 150 mil, 500 mil, 1,5 mi, 5 mi, 20 mi |
| Bônus | Velocidade | +30% andar/carregar, 180 s | max(500, 60R) |
| Bônus | Ímã de dinheiro | coleta a renda da base sem pisar no tapete, 300 s | max(400, 30R) |
| Bônus | Renda ×2 | 300 s | max(1.500, 150R) |
| Lanches (60 s, um por vez) | Pastel | pulo +40% | 100 |
| | Açaí | velocidade +15% | 200 |
| | Cachorro-quente | medidor 25% mais lento + janela perfeita 10% | 300 |
| | Sorvete | atordoamento −40% | 250 |
| Pinturas e decoração | cor da cerca/vagas (6) + os itens atuais de `Upgrades.DECORACAO`/`ILUMINACAO` | base | tabela atual; pinturas 1 mil–100 mil |
| Robux | Passe Vagas VIP (+4 vagas) R$199 · Passe Ímã eterno R$149 · Passe Chave de Ouro (chave e rastro dourados) R$79 · Produto Renda ×2 15 min R$49 · Produto Pacote de dinheiro (600R) R$99 | conveniência/cosmético | IDs só em `config/ids.json` |

- **Upgrades** mantidos: vagas (teto inicial 6 → **8, decidido**, o carro chega mais rápido que na v1), bônus de
  renda. Portão e escudo desligados.
- **Coleção (índice):** 36 carros em silhueta; o carro entra ao ser entregue ou fundido. Completar uma raridade =
  insígnia + 5% de renda permanente (decidido; teto +40%).
- **XP:** arremesso 2, entrega `10 × r`, fusão 25, primeiro de cada modelo 50.

## 5. Os primeiros 5 minutos

- **0:00** Nasce na própria base (1 de 10; cercada, placa com o nome). O carro presente "bolinha" já está na vaga 1
  rendendo. Seta para a linha de arremesso (≤ 170 studs).
- **0:20** Primeiro arremesso (medidor lento do tutorial). Cai na faixa 1–3. Lona cinza/verde.
- **0:35** Pega (0,5 s), a lona sai, raridade pisca. O dono tier 1–2 corre e desiste na coleira. Volta carregando.
- **1:10** Entra na base: efeito de chegada, vaga 2. Pisa no tapete de coleta: primeiro dinheiro.
- **1:40** Seta para a praça: compra um açaí (200). Segundo arremesso mais forte: faixa 3–4, primeiro laser do sniper
  da faixa 3 ("se esconda atrás do prédio!").
- **3:00** Faixa 4–5: é pego pelo dono ou pelo combo sniper+dono → aprende o custo; renasce na base.
- **4:30** 6 vagas cheias → a dica abre a barraca Vender/Fusão; funde 3 Comuns num Incomum; o índice mostra 3/36.
- **5:00** Meta visível: "Chegue à Lava" (faixa 6) + oferta do bônus Velocidade.
