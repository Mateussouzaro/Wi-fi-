# Roube um Carro — brief de design

Todos os números abaixo são valores iniciais e ficam em `Shared/Config.luau` (ajustáveis). Contas em
`Shared/Economia.luau` e `Shared/Roubo.luau` (funções puras, testadas).

## 1. Laço principal

1. **Comprar**: carros passam na esteira da avenida central; o jogador compra um (só um comprador por unidade).
2. **Guardar**: o carro dirige sozinho até a garagem do comprador e ocupa uma vaga.
3. **Render**: cada carro na garagem gera dinheiro por segundo (cofre da garagem, coleta automática).
4. **Melhorar**: mais vagas, portão melhor, bônus de renda, expansão, decoração.
5. **Roubar / proteger**: entrar na garagem rival, segurar o carro (barra de progresso), levar até a própria garagem;
   o dono é avisado e pode impedir. Trava do portão, escudos e proteções evitam abuso.
6. **Eventos** a cada 20 min mudam as chances e a renda.

## 2. As 8 raridades

Chances da esteira fora de evento (somam 100%). Edição Limitada só aparece em eventos.

| Raridade | Cor (RGB) | Chance | Preço | Renda/s (base) | Apresentação (FX) |
|---|---|---|---|---|---|
| Comum | cinza claro 200,205,215 | 50% | 100 – 200 | 5 | etiqueta simples |
| Incomum | verde 80,220,100 | 25% | 750 – 1,5 mil | 15 | brilho verde no chão |
| Raro | azul 60,150,255 | 13% | 3 mil – 6 mil | 40 | anel azul + faíscas |
| Épico | roxo 170,80,255 | 7% | 12 mil – 25 mil | 100 | coluna de luz roxa, som "uau" |
| Lendário | dourado 255,190,40 | 3,5% | 60 mil – 120 mil | 300 | coluna dourada, confete, aviso no servidor |
| Mítico | magenta 255,60,140 | 1,2% | 250 mil – 500 mil | 800 | raios vermelhos, câmera treme leve, aviso no servidor |
| Secreto | preto 25,25,35 + neon ciano 0,255,230 | 0,29% | 1,2 mi – 2,5 mi | 2.000 | escurece a avenida 2 s, fumaça, "???" até revelar |
| Edição Limitada | arco-íris (ciclo de cor) | 0,01% (só em evento) | 5 mi – 10 mi | 5.000 | arco-íris girando, fogos, contador "1 de 1 no servidor" |

**Garantia (pity)**: se o servidor passa 150 carros sem Lendário ou acima, o próximo é Lendário+.

## 3. Os 36 carros (originais)

Lendário+ (12) recebem malha Lupa depois; até lá usam a forma de código.

| Raridade | Carros (categoria) |
|---|---|
| Comum (7) | Bolinha (popular), Tijolinho (popular), Caixote (popular), Rodinha (popular), Chiclete (popular), Marmita (sedan), Pastel (sedan) |
| Incomum (6) | Sabiá (sedan), Tucano (sedan), Jabuti (SUV), Capivara (SUV), Cometa Azul (esportivo), Paçoca (clássico) |
| Raro (6) | Relâmpago (esportivo), Furacão Mirim (esportivo), Garoa GT (esportivo), Onça (SUV), Tamanduá (SUV), Brisa (clássico) |
| Épico (5) | Trovão (supercarro), Vendaval (supercarro), Lobo-Guará (esportivo), Faísca (corrida), Boto Rosa (clássico) |
| Lendário (4) | Dragão do Asfalto (hipercarro), Fênix (supercarro), Curupira (corrida), Coroa de Ouro (clássico) |
| Mítico (3) | Saci Turbo (hipercarro), Boitatá (hipercarro), Iara (corrida) |
| Secreto (3) | Fantasma (secreto), Disco Voador (secreto), Nave Neon (secreto) |
| Edição Limitada (2) | Cometa Arco-Íris (hipercarro), Diamante Real (supercarro) |

## 4. Fórmulas da economia

Variáveis: `r` = índice da raridade (1 Comum … 8 Limitada), `f` = fator do carro dentro da raridade (1,0 a 2,0, fixo
no catálogo).

- **Preço**: `preco = PRECO_BASE[r] × f`, com `PRECO_BASE = {100, 750, 3000, 12000, 60000, 250000, 1200000, 5000000}`.
- **Renda/s do carro**: `renda = RENDA_BASE[r] × f^0,8`, com `RENDA_BASE = {5, 15, 40, 100, 300, 800, 2000, 5000}`.
  Retorno (preço/renda) sobe de ~20–80 s (Comum) até ~1.000–2.000 s (Limitada): quem sobe de raridade investe mais tempo.
- **Renda total/s**: `soma(renda dos carros na garagem) × (1 + 0,10 × nivelBonusRenda) × (1 + 0,02 × min(nivel, 50))
  × multEvento × multRobux`. Arredondar para baixo no fim.
- **Cofre e coleta**: a renda cai no cofre da garagem a cada 1 s; coleta automática a cada 15 s (FX de moedas) ou na
  hora ao pisar no tapete. Fora do jogo: `offline = renda × min(tempoFora, 2 h) × 0,25`, entregue ao entrar.
- **Bônus de progressão**: +2% de renda por nível (até +100% no nível 50).
- **Dinheiro inicial**: 250 + um Bolinha de presente na primeira entrada.

### Upgrades

| Upgrade | Níveis | Custo | Efeito |
|---|---|---|---|
| Vagas | 10 → 20 (o jogador novo começa na expansão P, 10 vagas) | `400 × 2,2^(n−7)` para a vaga n (7ª = 400; 10ª ≈ 4,3 mil; 15ª ≈ 220 mil; 20ª ≈ 11,3 mi) | +1 vaga (limitado pela expansão) |
| Expansão da garagem | P → M → G | 25 mil / 750 mil / 20 mi | teto de vagas 10 / 15 / 20 |
| Portão | 1 → 5 | 2 mil, 15 mil, 80 mil, 400 mil, 2 mi | trava 30/45/60/75/90 s; +0,5 s no roubo por nível |
| Bônus de renda | 0 → 10 | `5.000 × 3^nivel` | +10% de renda por nível |
| Escudo temporário | consumível | `max(1.000, 120 × renda/s)` | 120 s sem roubo; recarga 10 min |
| Iluminação | 4 estilos | 1 mil – 50 mil | só visual (neon da garagem) |
| Decoração | 12 itens | 1 mil – 100 mil | só visual (vasos, placas, troféus) |

## 5. Regras de roubo (números)

- Só dentro da garagem rival (servidor confere posição) e a ≤ 12 studs do carro.
- Tempo segurando: `3 + 0,5 × r + 0,5 × nivelPortao` s (Comum/portão 1 = 4 s; Secreto/portão 5 = 9 s). Soltar = cancela.
- Ao começar: alerta ao dono (tela pisca vermelho, sirene, seta até a garagem).
- Carregar: o carro vira miniatura nas costas; ladrão a 70% da velocidade; prazo de 60 s para chegar à própria garagem.
  (v2: Épico+ pode ser dirigido, velocidade máx. 40 studs/s validada no servidor.)
- Impedido se: levar um golpe (2 golpes do dono ou 3 de qualquer um), morrer, sair do jogo, passar do prazo ou entrar
  em área proibida → o carro volta para a vaga do dono.
- Garagem cheia do ladrão: não pode começar o roubo.
- Depois de um roubo: vítima ganha 45 s de proteção; o mesmo ladrão não rouba a mesma vítima por 120 s.
- Recarga do ladrão: 20 s após sucesso, 10 s após falha.
- Jogador novo: 10 min de proteção (tempo total de jogo salvo); se ele roubar, a proteção acaba.
- Portão trancado: barreira física + recusa no servidor. Trava dura o tempo do nível; recarga 20 s.
- Anti-abuso: remotos limitados a 10/s por jogador; checagem de velocidade na entrega (`distância / tempo ≤
  velocidadeMáx × 1,3`); 1 carro carregado por vez; contas com < 1 min de jogo não podem roubar.

## 6. Esteira

- Um carro novo a cada 4 s; anda 8 studs/s por 300 studs (~37 s na tela); máx. 10 unidades vivas.
- Cada unidade: nome, raridade, preço, renda/s, botão COMPRAR (ProximityPrompt + botão na tela), contagem regressiva.
- Compra: servidor marca a unidade como vendida antes de cobrar (um só comprador); sem dinheiro ou garagem cheia =
  recusa com aviso.

## 7. Eventos (um a cada 20 min, 5 min de duração, rodízio)

| Evento | Efeito | Recompensa |
|---|---|---|
| Noite dos Supercarros | céu noturno, neon; supercarro/hipercarro ×3 na esteira | 60 × renda/s no tapete do evento |
| Evento de Carros Secretos | Secreto ×5 (1,45%); Área Secreta abre | 1 sorteio de Secreto pelo tapete (1%) |
| Dinheiro em Dobro | renda ×2 | conquista "Chuva de Grana" |
| Veículos Lendários | Lendário, Mítico ×3 | 60 × renda/s |
| Concessionária Especial | Concessionária vende 1 Edição Limitada por servidor e Míticos a preço fixo; Limitada 0,5% na esteira | conquista + insígnia |

UI: faixa no topo com nome, ícone e cronômetro; aviso 30 s antes de começar.

## 8. Níveis e conquistas

- XP: comprar `10 × r`; roubar `25 × r`; impedir roubo 30; 5 por minuto jogado.
- XP para o nível L: `100 × L^1,6` (acumulado). Nível 2 = 303; nível 10 ≈ 4 mil; nível 50 ≈ 52 mil.
- Conquistas (12): primeira compra, primeiro roubo, primeiro Épico/Lendário/Mítico/Secreto, 10 roubos, 10 defesas,
  garagem cheia, 1 mi de renda acumulada, todos os Comuns, um carro de evento.
- Ranking: renda/s e carros roubados (leaderstats + quadro na avenida).
- Renascer (prestígio, opcional — o dono decide): zera dinheiro e carros, +25% de renda permanente por renascimento.

## 9. Primeiros 5 minutos (visitante novo)

| Tempo | O que acontece |
|---|---|
| 0:00 | Nasce na garagem livre; recebe 250 e o Bolinha; texto "Esta é sua garagem!" e seta até a esteira. |
| 0:30 | Na esteira, o botão COMPRAR pisca no primeiro Comum que cabe no bolso. Compra → carro dirige até a garagem. |
| 1:30 | Renda já em ~10/s; coleta automática com chuva de moedas; dica "Pise no tapete verde para coletar". |
| 2:30 | Segunda compra; painel de raridades abre sozinho uma vez ("Quanto mais raro, mais rende"). |
| 3:30 | Dica de roubo: seta para uma garagem rival destrancada; explica que roubar encerra a proteção de novato. |
| 4:00 | Conquista "Primeira Compra" + nível 2; dica de upgrades (portão 1 = 2 mil; começa com 10 vagas na expansão P). |
| 5:00 | Faixa do próximo evento com cronômetro; dica do portão (trancar). |
