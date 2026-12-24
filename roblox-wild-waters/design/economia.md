# Economia — curva de venda e metas (Story: WILD-TEMPO-ECONOMIA, 2026-12-14)

Pedido do dono: "uma carpa de 6,4 kg vende por 13 moedas" — pouco demais perto dos preços da loja. Com os pesos reais
(carpa 1-30 kg, peso médio 10 kg) o preço linear por peso derrubou o peixe comum.

## 1. Fórmula (Shared/Pesca.preco, Config.VENDA / ESPECIES / RARIDADES)
`preço = base_espécie × (peso / peso_médio)^EXP_PESO × mult_raridade × bônus_evento`, inteiro >= 1, sempre no servidor.
- `EXP_PESO = 0,5`: achata a faixa. Carpa: 1 kg = 17, 6,4 kg = 44 (antes 13), peso médio = 55, 30 kg = 95.
- Bases (moedas no peso médio): carpa 55, bagre 50, truta 48, black bass 52, salmão 55, lúcio 56, esturjão 30,
  koi 20 (×25 = 500), Míticos 12-14 (×80 ≈ 1.000), Aurora 6 (×300 = 1.800). Multiplicadores de raridade = design
  `peixes-venda-raridade.md` (sem mudança). Os peixes raros pagam por raridade; o comum paga o aluguel.
- Saves antigos continuam válidos: o save guarda espécie/raridade/peso; o preço é calculado na venda.

## 2. Modelo do jogador (tests/economia_sim.lua)
Regras reais (agenda, rolagem com sorte/isca, briga, preço, noite/chuva do ciclo). Jogador competente no celular:
carga 0,9 s (força 0,8), reação 0,5 s, segura PUXAR com tensão < 0,5 e solta > 0,66, relança em 1 s, 40 s de ida ao
peixeiro a cada 30 peixes. Isca gasta = preço do pacote / 10 por fisgada (descontada). ~2 peixes/min em todos os tiers
(a espera da mordida domina); o equipamento rende pela SORTE (mais Raros/Lendários).

## 3. Tiers e moedas/min (mediana de 9 sessões de 30 min no Rio Esmeralda, líquido da isca)
| Tier | Equipamento | Meta | Medido |
|---|---|---|---|
| inicial | bambu + básico, sem isca | 130-200 | ~154 |
| primeiros | fibra + rápido + minhoca | 150-230 | ~175 |
| meio | carbono + forte + artificial | 150-240 | ~171 |
| topo | mestre + pro + artificial | 180-280 | ~214 |

Sorte da loja ajustada para o equipamento valer: fibra 0,08, carbono 0,3, titânio 0,5, mestre 0,8; molinete rápido
0,02, forte 0,08, pro 0,15. Isca artificial 150 (era 400), ova 500 (era 900).

## 4. Preços e tempo para comprar
| Item | Preço | Tempo (na taxa do tier anterior) | Meta |
|---|---|---|---|
| Vara de fibra | 800 | ~5 min | primeiros: 3-12 min |
| Molinete rápido | 1.500 | ~10 min | 5-15 min |
| Canoa | 2.000 (era 2.500) | ~13 min | 10-20 min |
| Carbono + forte + cabine | 3.000 + 4.500 + 8.000 | ~90 min juntos | meio: 1-2 h |
| Vara de titânio | 12.000 (era 15.000) | ~70 min | meio-alto |
| Molinete pro | 18.000 (era 20.000) | ~1,7 h | meio-alto |
| Lancha | 35.000 | ~3,4 h | topo: 2-8 h |
| Vara do mestre | 45.000 (era 50.000) | ~4,4 h | 2-8 h |
| Traineira | 75.000 (era 90.000) | ~5,8 h | 2-8 h |

Progressão completa simulada (compra na ordem acima assim que pode): fibra ~2 min, canoa ~27 min, cabine ~1,8 h,
molinete pro ~4,8 h, lancha ~7,5 h, tudo ~17 h.

## 5. VIP = conveniência
Molinete lendário (passe): recolhe e aguenta mais, sorte 0,08 (< pro 0,15). Isca dourada (produto): sorte 0,25
(era 0,4), entre a artificial e o topo. Barcos VIP: velocidade/estabilidade, não pescam mais.

## 6. Testes
`tests/test_economia.lua`: fórmula (carpa de 6,4 kg entre 35 e 60), faixas por tier, tempo por item, progressão,
VIP <= topo por moedas. Ajustar um número aqui = rodar `bash tests/run_all.sh economia`.
Ainda não conferido: o Lago da Névoa (Região 2: truta/salmão) não entra nas metas; revisar quando a região abrir.
