# Roube um Carro: contexto do projeto

Resumo curto e atualizado. Design em `design/brief.md`, arte em `design/art-direction.md`, arquitetura e etapas em
`design/plan.md`.

## Resumo

- Jogo Roblox de coleção e roubo de carros ("Roube um Carro"), estilo desenho colorido, celular primeiro.
- Servidor de 8 jogadores, 8 garagens ao redor de uma avenida central com esteira de carros.
- 36 carros ORIGINAIS (sem marcas, logos ou nomes de modelos reais), 8 raridades.
- Toda a interface e texto em pt-BR.
- Experiência nova: universo **10781707792**, lugar raiz **111847059153946**. O nome na Open Cloud ainda é
  "Roube o Ovo" (trocar para "Roube um Carro" com PATCH do lugar raiz, `updateMask=displayName,description`).
  A mesma chave Open Cloud do Porto Solaris cobre esta experiência. No código, os IDs ficam SÓ em `config/ids.json`.
- Estado (2026-12-08): **etapas A–E e acabamento feitos; F pronta, mas a publicação está BLOQUEADA**: `publicar.py --saved`
  → HTTP 403 "Resources not authorized" (a chave do proxy não tem escrita de lugar neste universo). Nada publicado;
  nome ainda "Roube o Ovo". O dono precisa dar à chave Open Cloud escrita no universo 10781707792.

## Decisões (do dono, finais)

- Raridades: Comum, Incomum, Raro, Épico, Lendário, Mítico, Secreto, Edição Limitada.
- Carros Comum a Épico: feitos em código (Parts + SpecialMesh/Wedge), silhueta própria por categoria
  (popular, sedan, SUV, esportivo, supercarro, hipercarro, corrida, clássico, secreto).
- Lendário ou acima: malha gerada por IA no Lupa (pago, só depois de checar o custo). O `CarCatalog` aponta cada carro
  para `codigo` (forma) ou `malha` (nome em `Ids.malhas`); sem id, cai no carro de código.
- Todos os IDs externos (lugar, universo, produtos, passes, insígnias, sons, imagens, malhas) num arquivo só:
  `config/ids.json` → `build.py` gera `src/ReplicatedStorage/Shared/Ids.luau`.

## Decisões técnicas (Diretor Técnico)

- Árvore estilo Rojo em `src/` (`.luau`), empacotada pelo `build.py` do Porto Solaris Novo (não um Server.lua único:
  permite 2 agentes em paralelo sem conflito).
- Números de jogo só em `Shared/Config.luau`; contas em funções puras (`Shared/Economia.luau`, `Shared/Roubo.luau`) com
  teste unitário.
- Tudo validado no servidor; o cliente só pede. Anti-dupe: cada carro tem `uid` (GUID); no roubo salva a vítima
  primeiro, o ladrão depois (pior caso = perda, nunca cópia).
- Save: `PlayerData` do Porto Solaris (trava de sessão + livro de recibos Robux).
- Testes offline: fengari (`/tmp/luacheck`) + `rbxmock.lua` + `luau2lua.py`.

## Sistemas e status

| Sistema | Status |
|---|---|
| Esqueleto, build.py, testes, Config/Catálogo, contratos + stubs | **feito (A)**: `python3 build.py && bash tests/run_all.sh` → 4 arquivos, 6081 checks, 0 falhas |
| Mapa + garagens | feito (B) |
| Esteira, compra, renda, roubo, trava, upgrades, eventos, save | feito (C) |
| Carros (36, 9 categorias, 9 malhas base Approved) | feito (D) |
| Interface (HUD, menus, roubo, notificações) | feito (E) |
| Testes, publicação | F: 13241 + 119 checks, 0 falhas; `publicar.py`/`testar_no_roblox.py` prontos; **publicar bloqueado (403)** |

## Como publicar (padrão Porto Solaris)

```
python3 build.py && bash tests/run_all.sh
python3 tools/publicar.py --saved       # POST place.rbxlx (Content-Type: application/octet-stream) em
                                        # https://apis.roblox.com/universes/v1/10781707792/places/111847059153946/versions?versionType=Saved
python3 tools/testar_no_roblox.py 10781707792 111847059153946 <versão>
python3 tools/publicar.py --published   # o mesmo com versionType=Published
```

`tools/publicar.py` lê universo e lugar de `config/ids.json` (nunca IDs no código); o proxy põe a chave.
Nunca publicar em outro universo (Porto Solaris 10777067411 / 10777060687, Fazenda 10776836403).

## Pendências

- **Bloqueio:** chave sem escrita no universo 10781707792. Depois de liberar: `publicar.py --saved` → `testar_no_roblox.py` →
  `--published` → `--renomear` (LEIA-ME.md). Versão publicada: nenhuma ainda. Testes de celular/Studio: TEST_REPORT.md.
- Dono: aprovar o custo do Lupa antes de gerar as 12 malhas Lendário+.
- **Futuro (fora da v1, decisão do dono):** Renascer/prestígio (brief §8: zera dinheiro e carros, +25% de renda por
  renascimento). Não está no Config nem no Esquema; entra depois com `Esquema.VERSAO` 2 e migração.
- Produtos Robux (escudo, dinheiro em dobro, vaga VIP): criar depois da primeira publicação.

## Etapa A: como ficou (contratos congelados)

- `python3 build.py` gera `Shared/Ids.luau`, `place.rbxlx` (versionado) e `place.rbxl` (ignorado pelo git; binário via
  `tools/rbxl.py`). `bash tests/run_all.sh [filtro]` converte com `luau2lua.py`, roda `tests/test_*.lua` e soma.
- Base de teste: `tests/comum.lua` (registra Shared/* e os Modules que existirem; `check`, `near`, `FIM`).
  `tests/rbxmock.lua` = mock do Porto Novo + Players simulados (`NOVO_JOGADOR`, `SAIR`), DataStore em memória com
  falha (`DATASTORE_MEMORIA`, campo `falhar`) e `PROMPT`/`PROMPT_SEGURAR`.
- Contratos (mudar = pedir ao Diretor Técnico; `tests/test_contratos.lua` tem de continuar passando):
  `Shared/Remotes.luau` (remotos, tipos, `Remotes.validar`, atributos), `Shared/Esquema.luau` (save v1),
  `GarageBuilder.build` → GarageHandle, `CarBuilder.build(def, cf, opts)` → Model, `MapBuilder.build` → MapHandle.
- Leituras do brief (o designer pode mudar no Config): expansão nível 0 = teto 6, P/M/G = 10/15/20 com os 3 custos.
  **Conflito a decidir:** o §9 (4:00) compra a 7ª vaga por 400, mas com teto inicial 6 é preciso a expansão P
  (25 mil) antes; opção: teto inicial 10. Portão começa no 0 (sem trava). Preço do Comum pela fórmula fica 100–200
  (a tabela do §2 diz 100–400). Fora de evento a Limitada tem chance 0 e as outras são normalizadas (soma 100).

## Donos de arquivo por etapa (paralelo sem colisão)

- **B** (mapa): `ServerStorage/Modules/{MapBuilder,GarageBuilder}.luau`, `tests/{test_mapa,dump_mapa}.lua`, `tests/shoot.js`,
  `production/qa/evidence/roube-mapa-*.png`.
- **D** (carros): `ServerStorage/Modules/{CarBuilder,CarFormas}.luau`, `tests/{test_carros,dump_carros}.lua`, `tools/modelagem/**`,
  `production/qa/evidence/roube-carros*.png`.
- **C** (servidor): `ServerScriptService/Main.server.luau`, `ServerStorage/Modules/{PlayerData,Robux,AntiAbuso,GarageService,
  Esteira,Concessionaria,Renda,RouboService,Upgrades,Eventos,Progresso}.luau`, `tests/test_{compra,esteira,renda,roubo,protecao,save}.lua`.
- **E** (interface): `StarterPlayer/StarterPlayerScripts/**`, `Shared/Textos.luau`, `tests/{shots,test_ui_mobile}.lua`,
  `tests/gui_render.js`, `production/qa/evidence/roube-ui-*.png`.
- Só leitura para todos (dono A / Diretor Técnico): `build.py`, `config/ids.json`, `Shared/{Config,CarCatalog,Economia,Roubo,
  Formato,Remotes,Esquema,Graficos,Ids}.luau`, `tests/{comum.lua,rbxmock.lua,run_t.js,luau2lua.py,run_all.sh}`,
  `tests/test_{catalogo,economia,roubo_regras,contratos}.lua`. Precisa de número novo no Config? Pedir, não editar.
  `place.rbxlx` é regenerado por quem rodar o build: commitar só o gerado do próprio commit.

## Acabamento ROUBE-F1 (feito)

- Área Secreta = hangar escuro em arco com neon ciano, porta de cofre redonda (UI/PortaSecreta abre no cliente com
  SecretaLiberada ou Trancada=false), névoa/brilhos, 3 pedestais com holofote e os Secretos em vitrine (Main.server), "???".
- Garagens: paredes na cor do time, rodapé brilhante, frisos neon, piso polido, letreiro aceso; `handle.visual`
  desenha Iluminacao (2 luminárias/nível + cor) e Decoracao (12 itens + pôsteres); máx. 312 peças por garagem.
- Chegada: servidor põe o carro na vaga e marca ChegadaTipo/De/Portao/Em; UI/Chegada rola o carro e solta faísca/confete.
- leaderstat Dinheiro; sons reaproveitados (Fazenda/Porto) em config/ids.json; faixas quadriculadas limpas no banner.
