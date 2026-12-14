# Itens por Robux — Wild Waters (Story: WILD-LOJAS)

Ids em `config/ids.json` (`passes` / `produtos`). **Id 0 = "Em breve"**: o card aparece, mas não abre compra e nada
dá erro. Depois de trocar um id: `python3 build.py`, publicar (`tools/publicar.py --saved`, smoke, `--published`).

| Chave | Tipo | O que dá | Preço sugerido | Situação |
|---|---|---|---|---|
| `isca_dourada` | Developer Product | pacote de 10 iscas douradas (sorte +0,4, atrai koi) | 49 R$ | **criado pela Open Cloud: 3745520157** (à venda) |
| `molinete_lendario` | Game Pass | molinete lendário (tensão ×1,4, recolher ×1,45, sorte +0,08) | 249 R$ | manual (id 0) |
| `vip_esportiva` | Game Pass | Lancha esportiva VIP | 399 R$ | manual (id 0); só vende com a malha `barco_vip_esportiva` |
| `vip_exploracao` | Game Pass | Barco de exploração VIP | 499 R$ | manual (id 0); só vende com a malha `barco_vip_exploracao` |

## Por que os passes ficaram manuais
`tools/criar_robux.py` usa os endpoints oficiais da Open Cloud (create.roblox.com/docs/cloud/reference/features/game-passes
e .../developer-products): `POST https://apis.roblox.com/game-passes/v1/universes/{u}/game-passes` e
`POST https://apis.roblox.com/developer-products/v2/universes/{u}/developer-products` (multipart: name, description,
isForSale, price, imageFile). A chave de API atual tem `developer-product:write` (o produto foi criado), mas os passes
responderam **403 "Scope not authorized"** (falta `game-pass:read`/`game-pass:write` na chave).

## Passos para o dono (um dos dois)
**A. Pela API (recomendado):** em create.roblox.com > Open Cloud > API Keys, edite a chave usada pelo agente e adicione
a permissão **game-pass** (read + write) para o universo 10781751037. Depois rode `python3 tools/criar_robux.py`
(idempotente: reaproveita itens com o mesmo nome e grava os ids no `config/ids.json`).

**B. No painel:** create.roblox.com > Creations > Wild Waters > Monetization > **Passes** > Create a Pass:
1. Nome `Molinete lendário`, descrição do quadro acima, imagem 512x512 (opcional) > Create.
2. Abra o passe > Sales > ligue **Item for Sale**, preço **249** > Save. Copie o id (número na URL).
3. Repita para `Lancha esportiva VIP` (399) e `Barco de exploração VIP` (499); deixe os dois **fora de venda** até as
   malhas dos barcos VIP existirem (`assets/modelos/ids.json`: `barco_vip_esportiva`, `barco_vip_exploracao`).
4. Cole os ids em `config/ids.json` > `passes` (`molinete_lendario`, `vip_esportiva`, `vip_exploracao`).

## Regras do jogo (já implementadas)
- Passes: comprado no jogo -> `PromptGamePassPurchaseFinished` + `UserOwnsGamePassAsync`; comprado fora -> conferido
  a cada entrada. Produto: `ProcessReceipt` idempotente (recibo no save do jogador, salvo na hora; save falhou = desfaz e
  `NotProcessedYet`), registro em `WildWaters_recibos`.
- VIP dá vantagem moderada: a lancha VIP (60) é pouco mais rápida que a lancha por moedas (54).
