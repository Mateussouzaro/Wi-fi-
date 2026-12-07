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
- Estado: **plano (ROUBE-000)**. Nenhum código de jogo escrito ainda.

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
| Esqueleto, build.py, testes, Config/Catálogo | pendente (etapa A) |
| Mapa + garagens | pendente (B) |
| Esteira, compra, renda, roubo, trava, upgrades, eventos, save | pendente (C) |
| Carros de código (36, 9 categorias) | pendente (D) |
| Interface (HUD, menus, roubo, notificações) | pendente (E) |
| Testes integrados, renders, publicação | pendente (F) |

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

- Trocar o nome "Roube o Ovo" para "Roube um Carro" na primeira publicação.
- Dono: aprovar o custo do Lupa antes de gerar as 12 malhas Lendário+.
- Dono: confirmar se quer "Renascer" (prestígio) na v1 ou depois.
- Produtos Robux (escudo, dinheiro em dobro, vaga VIP): criar depois da primeira publicação.
