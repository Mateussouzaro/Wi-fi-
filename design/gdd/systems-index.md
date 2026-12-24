# Systems Index: MAGIC ERA — Cavaleiros do Grimório

> **Status**: Draft (aguarda revisão do dono)
> **Created**: 2026-11-30
> **Last Updated**: 2026-11-30
> **Source Concept**: design/game-brief.md
> **Números**: roblox-magic-era/src/Config.lua (0.2.0)

---

## Overview

MMORPG de ação no Roblox para celular. O loop de 30 s (mirar magia, combo, ler o
preparo do inimigo, esquivar) vive em Combate + Atributos e magias. O loop de
5–15 min (missão → XP, moedas, méritos, item) vive em Missões, Progressão e
Equipamentos. O loop da sessão (capítulo, patente, chefe em grupo) vive em
Esquadrões, Inimigos e chefes e no Mundo. Pilares: "Minha magia, minha
identidade", "Ação legível no celular", "Crescer juntos".

**Status:** "Implementado v0.2" = o sistema está nos dados do Config 0.2.0 e na lista
de novidades da versão. Confirmar jogando (`/smoke-check`) antes de fechar a versão.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|---|---|---|---|---|---|
| 1 | Grimório (folhas, sorteio) | Core | MVP | Implementado v0.2 | grimorio-e-magias.md | Salvamento, Interface |
| 2 | Atributos e magias (17 + Anti-Magia) | Gameplay | MVP | Implementado v0.2 | grimorio-e-magias.md | Grimório, Combate, Progressão, Missões |
| 3 | Combate (combo, esquiva, bloqueio, dano) | Gameplay | MVP | Implementado v0.2 | combate-e-progressao.md | Movimento, Atributos e magias, Inimigos |
| 4 | Movimento (pulo duplo, planar, voo) | Core | MVP | Implementado v0.2 · escalada: Planejado | combate-e-progressao.md §3.12 | Mundo, Progressão |
| 5 | Progressão (XP, nível, pontos) | Progression | MVP | Implementado v0.2 · maestria, títulos, conquistas: Planejado | combate-e-progressao.md | Combate, Inimigos, Missões |
| 6 | Esquadrões e hierarquia | Progression | Vertical Slice | Implementado v0.2 · bases, uniformes, missões de esquadrão: Planejado | combate-e-progressao.md §3.10–3.11 (resumo) | Progressão, Missões, Salvamento, Interface |
| 7 | Inimigos e chefes | Gameplay | MVP | Implementado v0.2 · fases e ataques especiais do chefe: Planejado | combate-e-progressao.md §3.7 | Combate, Mundo |
| 8 | Missões e NPCs | Narrative | MVP | Implementado v0.2 · rotinas de NPC: Planejado | — (a escrever) | Inimigos, Mundo, Progressão, Interface |
| 9 | Equipamentos e inventário | Economy | Vertical Slice | Implementado v0.2 · armazenamento, item visível: Planejado | — (a escrever) | Inimigos (drops), Combate (bônus), Salvamento, Interface |
| 10 | Mundo, obeliscos e clima | Core | MVP | Implementado v0.1 (mapa) e v0.2 (obeliscos, clima) | — | — |
| 11 | Salvamento (DataStore) | Persistence | MVP | Implementado v0.2 | — (a escrever) | — (os outros dependem dele) |
| 12 | Interface (HUD, menus) | UI | MVP | Implementado v0.2 | — (a escrever) | todos acima |
| 13 | Otimização mobile | Meta | Vertical Slice | Parcial v0.2 (StreamingEnabled) · qualidade gráfica e corte de efeitos: Planejado | — | Mundo, Interface, efeitos das magias |
| 14 | Áudio (inferred) | Audio | Vertical Slice | Planejado (v0.2 usa sons padrão do Roblox) | — | Combate, Mundo |
| 15 | Economia de moedas (inferred) | Economy | Vertical Slice | Planejado (sem destino para moedas após a loja) | — | Equipamentos, Missões, Inimigos |
| 16 | Grupos e convites | Meta | Alpha | Planejado | — | Salvamento, Interface |
| 17 | Duelos (PvP) | Gameplay | Alpha | Planejado | — | Combate, Grupos |
| 18 | Masmorras em equipe | Gameplay | Alpha | Planejado | — | Inimigos e chefes, Grupos |
| 19 | Regiões 2–6 (Floresta Mística, Império de Cristal, Cardia, Nocturna, Masmorras) | Core | Full Vision | Planejado | — | Mundo, Inimigos, Missões |

Dependências nos dois sentidos: quem depende de Salvamento, Interface e Mundo está
listado na linha do próprio sistema; Salvamento, Interface e Mundo atendem todos.

---

## Dependency Map

### Foundation Layer (no dependencies)
1. Mundo, obeliscos e clima — o chão, as zonas e os pontos de viagem.
2. Salvamento — guarda o grimório (sorteio único) e todo o progresso.

### Core Layer (depends on foundation)
1. Movimento — depends on: Mundo, Progressão (níveis de desbloqueio).
2. Grimório — depends on: Salvamento.
3. Atributos e magias — depends on: Grimório.
4. Combate — depends on: Movimento, Atributos e magias.
5. Inimigos e chefes — depends on: Combate, Mundo.
6. Progressão — depends on: Combate, Inimigos.

### Feature Layer (depends on core)
1. Missões e NPCs — depends on: Inimigos, Mundo, Progressão.
2. Esquadrões e hierarquia — depends on: Progressão, Missões.
3. Equipamentos e inventário — depends on: Inimigos, Combate.
4. Economia de moedas — depends on: Equipamentos, Missões.

### Presentation Layer (depends on features)
1. Interface — depends on: todos os sistemas de jogo.
2. Áudio — depends on: Combate, Mundo.

### Polish Layer (depends on everything)
1. Otimização mobile — depends on: Mundo, Interface, efeitos.

---

## Recommended Design Order

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|---|---|---|---|---|---|
| 1 | Grimório + Atributos e magias | MVP | Core | game-designer | feito (rascunho) |
| 2 | Combate + Progressão + Inimigos | MVP | Core | game-designer, systems-designer | feito (rascunho) |
| 3 | Missões e NPCs | MVP | Feature | game-designer, narrative-director | S |
| 4 | Equipamentos, inventário e economia | Vertical Slice | Feature | economy-designer | M |
| 5 | Esquadrões e hierarquia | Vertical Slice | Feature | game-designer | S |
| 6 | Interface (HUD de celular) | MVP | Presentation | ux-designer | M |

---

## Circular Dependencies

- Combate ↔ Progressão: o combate dá XP; a progressão aumenta o dano. Resolvido por
  fórmulas no Config: a Progressão fornece nível e pontos; o Combate só lê esses
  valores e emite o evento "abate".
- Atributos e magias ↔ Combate: a magia calcula o dano; o Combate aplica e valida.
  Contrato em `grimorio-e-magias.md` §6.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|---|---|---|---|
| Combate | Design / Technical | Mira e latência no celular; acertos validados no servidor | Mira assistida; playtest no Android cedo |
| Inimigos e chefes | Design | Golem curto demais e farm dominante (balance-v0.2) | Ajustes R1, R2, R8 do balanço |
| Progressão | Design | História entrega menos XP que as faixas dos inimigos | Pacote A (balance-v0.2 R3) |
| Salvamento | Technical | Falha no DataStore pode re-sortear ou apagar o grimório | Sortear só após carregar com sucesso; nunca gravar perfil vazio |
| Mundo / Otimização | Technical | 4.570 peças + partículas em celular fraco | StreamingEnabled, níveis de qualidade |

---

## Progress Tracker

| Metric | Count |
|---|---|
| Total systems identified | 19 |
| Design docs started | 2 (cobrem os sistemas 1–7) |
| Design docs reviewed | 0 |
| Design docs approved | 0 |
| MVP systems designed | 7/10 |
| Vertical Slice systems designed | 1/6 (esquadrões, em resumo) |

---

## Next Steps

- [ ] Dono aprova (ou recusa) as mudanças de `design/balance/balance-v0.2.md`
- [ ] `/design-review` em `grimorio-e-magias.md` e `combate-e-progressao.md`
- [ ] Escrever as GDDs de Missões, Equipamentos/economia e Interface
- [ ] `/smoke-check` no jogo para confirmar os status "Implementado v0.2"
