# Pedido do dono — loja (2026-12-13)

"Crie barcos para ser comprados com moeda, e coloca barcos vips e iscas e molinetes vips para ser comprado com robux"

## Escopo combinado (rascunho para a etapa Economia/Loja)
- **Barcos por moeda (5):** Bote de alumínio (inicial, grátis) · Canoa de madeira · Barco de pesca com cabine pequena ·
  Lancha de pesca (estilo bass boat, original) · Barco de pesca profissional (traineira pequena, original, sem marcas).
- **Barcos VIP (Robux):** 2 modelos exclusivos (ex.: lancha esportiva VIP, barco de exploração VIP) — mais rápidos/estáveis,
  visual próprio; vantagem sem quebrar o jogo para quem não paga.
- **Iscas VIP (Robux):** ex.: isca dourada (sorte maior de raros), isca lendária por tempo limitado (produto consumível).
- **Molinetes VIP (Robux):** ex.: molinete lendário (puxa mais rápido, aguenta mais tensão).
- **Regras:** compras validadas no servidor (MarketplaceService ProcessReceipt / UserOwnsGamePassAsync), recibos
  idempotentes, ids em config (0 = "Em breve"), nada pay-to-win extremo.
- **Pendente:** criar Game Passes / Developer Products no painel do Roblox (ou via API se a chave permitir) e preços.

## Pedido do dono (2026-12-14)
"Faltou também a loja de barcos e a loja de varinhas, use os ícones que tem na skill pra melhorar o jogo e arrumar
todos os bugs e erros, deixar uma experiência melhor para os jogadores"
- Loja de barcos (moedas + VIP Robux) e loja de varas/molinetes/iscas (moedas + VIP Robux), na doca, com NPC/balcão.
- UI com os packs da SkillTEUS V8 (dev-supply): botões Buy/Sell/Shop/Inventory/Settings/VIP e Facet Icons
  (coin, diamond, star, luck, target, chest, clock...) enviados como Image do dono; arquivos originais fora do git.
- Passe geral de bugs e de experiência do jogador depois da correção crítica da região 1.
