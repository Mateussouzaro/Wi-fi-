# Roube um Carro — direção de arte

Estilo desenho, colorido, de jogo de coleção/tycoon do Roblox. Leitura fácil em celular deitado (800 × 360).

## Paleta

| Uso | Cor (RGB) |
|---|---|
| Céu (dia) | 110,190,255 → horizonte 190,230,255 |
| Asfalto da avenida | 70,72,85 (nunca preto puro) |
| Faixas e meio-fio | branco 245,245,250 / amarelo 255,210,60 |
| Calçada | 225,215,195 |
| Grama / árvores | 110,210,90 / 60,170,80 |
| Prédios | pastéis saturados: 255,140,120 · 255,200,90 · 120,200,255 · 180,140,255 · 120,230,180 |
| Garagens (cor do time, 1–8) | 255,80,80 · 255,160,40 · 255,220,50 · 90,210,90 · 60,180,255 · 140,100,255 · 255,110,200 · 60,220,210 |
| Raridades | ver `brief.md` §2 (mesmas cores em etiqueta, contorno, coluna de luz e moldura de UI) |
| Dinheiro | verde 90,230,110 com contorno 20,110,40 |
| Alerta de roubo | vermelho 255,60,70 |

## Materiais e formas

- Materiais: `SmoothPlastic` em quase tudo; `Neon` só para faixas de raridade, letreiros e luzes; `Glass` nos vidros
  dos carros (transparência 0,3, cor azul-céu); sem texturas realistas.
- Linguagem de forma: cantos arredondados (cilindros/esferas nas pontas), proporções exageradas (rodas grandes, cabine
  curta), contornos claros. Carros com "olhos" (faróis grandes) para personalidade.
- Silhueta por categoria: popular (bolha curta), sedan (3 volumes), SUV (alto, rodas grandes), esportivo (cunha baixa),
  supercarro (largo, nariz em cunha, entradas de ar), hipercarro (barbatana, cabine-bolha), corrida (aerofólio, número,
  rodas expostas), clássico (para-lamas redondos, cromado), secreto (flutua, neon, translúcido).
- Orçamento: carro de código ≤ 60 peças; garagem ≤ 400 peças; mapa inteiro ≤ 15 mil peças.

## Luz

- Dia: `ClockTime` 14, `Brightness` 3, `OutdoorAmbient` 150,150,170, `ColorCorrection` saturação +0,2, contraste +0,05;
  `Bloom` leve (intensidade 0,4, limiar 1,5); sem sombras duras exageradas.
- Noite dos Supercarros: `ClockTime` 21, neon das garagens ligado, postes acesos.
- Níveis de gráficos (`Graficos.luau` do Porto Solaris): baixo desliga Bloom, partículas e luzes de garagem.

## Identidade da interface

- Painéis: cantos arredondados (`UICorner` 16), fundo branco 250,250,255 com faixa colorida no topo, contorno
  `UIStroke` 3 px escuro 40,40,60, sombra deslocada (frame escuro 4 px abaixo).
- Botões: estilo desenho inclinado com brilho (reaproveitar do Chute e Rouba), mínimo 48 × 48 px de toque.
- Fontes: `FredokaOne` em títulos e números; `GothamBold` em textos; números grandes com sufixos pt-BR
  (mil, mi, bi) via `Formato.luau`.
- Ícones: emoji estilizado + ícones próprios (moeda, carro, chave inglesa, cadeado, escudo, troféu, engrenagem,
  calendário), enviados como Image e listados em `config/ids.json`.
- HUD: dinheiro e renda/s no topo ao centro; nível à esquerda; botões Loja, Inventário, Upgrades, Config à direita
  (coluna 2 × 2 no celular).

## Mapa (vista de cima)

Norte para cima. Medidas em studs. Avenida central N–S com a esteira no meio.

```text
 z=+300 ┌──────────────────────────────────────────────────────────┐
        │  PRÉDIOS        [CONCESSIONÁRIA 120x60]       PRÉDIOS    │
 z=+230 │                 ║ portal de saída da esteira ║            │
        │ ESTACIONAMENTO  ╠═════════════╦═════════════╣ OFICINA     │
        │  (80x100)  ┌────┤ G1 garagem  ║  G5 garagem ├────┐(80x60)│
 z=+150 │            │    │  80x90      ║   80x90     │    │       │
        │  árvores   └────┤             ║             ├────┘       │
        │            ┌────┤ G2          ║  G6         ├────┐ LOJA   │
 z=+50  │            │    │             ║             │    │UPGRADES│
        │            └────┤             E             ├────┘(80x60)│
        │            ┌────┤ G3          S  G7         ├────┐       │
 z=-50  │ ÁREA       │    │             T             │    │ prédios│
        │ SECRETA    └────┤             E             ├────┘       │
        │ (60x60,    ┌────┤ G4          I  G8         ├────┐       │
 z=-150 │  escondida)│    │             R             │    │       │
        │            └────┤             A             ├────┘       │
 z=-210 │                 ╠═════════════╩═════════════╣            │
        │   PRAÇA DOS EVENTOS (140x70)  túnel de fim da esteira    │
 z=-300 └──────────────────────────────────────────────────────────┘
      x=-220   x=-130  x=-40   x=-30 .. +30   x=+40  x=+130   x=+220
```

- Avenida: x −30 a +30, z −210 a +230 (60 × 440). Esteira: faixa de 16 studs no meio (x −8 a +8), 300 studs úteis.
- Garagens: 4 de cada lado, 80 (frente) × 90 (fundo), centros z = +150, +50, −50, −150; vão de 20 entre elas; portão
  virado para a avenida. Dentro: 20 vagas em 4 fileiras (base 6 vagas; o resto atrás de tapume até expandir), painel do
  dono, tapete de coleta (verde), tapete de trava (vermelho), placa de dinheiro sobre o portão, vitrine de 1 carro na
  frente.
- Ponto de nascimento: dentro da própria garagem.
- Mapa total ~440 × 600 studs; `StreamingEnabled` ligado (Opportunistic, raio alvo 400), cada garagem e cada carro
  como `Model` Atomic.

## Lista de recursos-chave

- Garagem (cor do time): portão animado de enrolar, 20 vagas, painel do dono (SurfaceGui), placa de dinheiro,
  tapetes coletar/trancar, vitrine, letreiro neon.
- Esteira: rolos, faixas laterais neon, portal de entrada (Concessionária) e túnel de saída, pedestal de etiqueta.
- 36 carros (9 formas de código + 12 malhas Lupa para Lendário+).
- Prédios pastéis (8 modelos), árvores redondas (3), postes, placas de rua com nomes inventados, semáforos, bancos.
- Áreas: Concessionária, Oficina (tinta e rodas), Loja de Upgrades, Praça dos Eventos (palco + telão), Estacionamento,
  Área Secreta (porta que abre no evento).
- FX: coluna de luz por raridade, confete, moedas, fumaça, sirene, arco-íris (Limitada).
- Sons: moeda, compra, sirene de roubo, alerta, evento, música de fundo (cidade alegre) — gerados como no Chute e Rouba.
- Ícone e 2 miniaturas da experiência (depois da v1).
