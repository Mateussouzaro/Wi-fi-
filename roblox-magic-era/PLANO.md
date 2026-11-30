# MAGIC ERA — plano de desenvolvimento

## Análise dos arquivos enviados (pacote "Slavic World Free", EmacEArt)
- Licença: uso livre em jogos próprios (inclusive comerciais). Proibido revender ou repassar os
  modelos soltos → os modelos ficam privados na conta do Roblox do dono do jogo e **não** entram neste repositório.
- `glb.zip`: 225 modelos GLB com textura embutida (um atlas de cores). Todos abaixo de 20.000 triângulos
  (o maior: prédio administrativo, 16.969) → aceitos pelo Roblox.
- `Texture.zip`: atlas de cores, grama (cor + normal).
- `SlavicWorldFree` (projeto Godot 4.7): 238 prefabs + a cena do mapa
  `Demo/Slavica Free 2026 Version.scn` (binária). Lida com `tools/godot_rsrc.py` + `tools/godot_scene.py`:
  3.823 nós → **4.570 objetos posicionados**, 201 modelos diferentes (197 existem em GLB), área de 220 × 220 m.
  Chão: malha `EA03.Plane_001` com 3 superfícies (terreno, lama, rio) → vira **Terrain do Roblox** (grama, lama, água).
  Vegetação extra: 63 MultiMesh (grama/flores) → decoração de grama do Terrain + algumas touceiras.

## Como entra no Roblox (sem Roblox Studio)
1. Enviar cada GLB como asset "Model" pela Open Cloud (precisa da permissão **assets: read/write** na chave).
2. O servidor carrega cada modelo uma vez (`InsertService:LoadAsset`) e clona nas 4.570 posições
   (escala 1 m = 3,3 studs), com `StreamingEnabled` para celular.
3. O chão vira Terrain gerado por código a partir das alturas da malha.

## Ordem de desenvolvimento (a pedida)
1. Mundo aberto e mapa — região 1 (capital medieval) com o mapa enviado; floresta ao redor.
2. Personagem, movimentação e câmera (corrida, pulo duplo, planar, voo mágico desbloqueável).
3. Grimórios (1 a 5 folhas, raridade, cena de escolha) e atributos mágicos.
4. Combate e magias (ataque básico, combos, esquiva, bloqueio, contra-ataque, habilidades, suprema).
5. NPCs, missões, inimigos e chefes.
6. Esquadrões, hierarquia e progressão.
7. Interface e inventário (equipamentos visíveis, raridades).
8. Multiplayer (grupos, duelos, masmorras em equipe) e salvamento seguro (DataStore).
9. Otimização para Android/iOS.

## Publicação
- Experiência (antigo MT_CITY): universe **7123596760**, place raiz **135860584837657**.
- v0.2.1 publicada em 2026-11-30 (versão 2 do place); nome trocado para "MAGIC ERA — Cavaleiros do Grimório".
- Publicar de novo: `python3 build.py` e POST `universes/v1/7123596760/places/135860584837657/versions?versionType=Published`.

## Pacote visual (MAGIC_ERA_ROBLOX_ASSETS.zip, do dono do jogo)
- `tools/preparar_imagens.py` recorta os PNGs originais (nada é redesenhado; efeitos e ícones ganham
  transparência pelo brilho; os ícones de magia ganham uma cópia cinza tingida com a cor de cada atributo).
- `tools/upload_imagens.py` envia as 52 peças como Image (Open Cloud) e gera `src/AssetIds.lua` só com IDs
  devolvidos pelo Roblox (`data/imagens.json`). Todas aprovadas pela moderação em 2026-11-30.
- Onde aparecem: logo e cenários na tela de carregamento; o menu principal é a própria imagem com botões reais
  por cima dos desenhados; retrato, moeda e insígnia no HUD; ícones nos botões de magia e no painel do grimório;
  mapa ilustrado com os lugares do jogo presos às legendas (C.noMapa) e zoom nos botões +/− desenhados; ícones
  de itens no inventário e na loja; capitães dos esquadrões; insígnias dos 6 ranks; grimório na cerimônia;
  círculo mágico sob as magias de área e os efeitos de onda/vórtice/gelo/pilar/corte nos impactos.

## Praça dos Cavaleiros (v0.4.2)
- A primeira medição usava caixas e tratava peças "Flat" como chão; no jogo elas são pedras enormes
  (o templo ficou dentro delas). Agora a análise usa os pontos reais das malhas (GLB) de cada peça.
- O mapa tem ~40% da área ocupada; não existe campo aberto grande. A praça é uma clareira aberta de
  propósito em (-96, -160): `tools/remover_pecas.py` tira de MapaDados as 37 peças que tocam o círculo
  de 44 studs (pedras, arbustos, uma árvore, montes de lama/areia, grama); o terreno é nivelado e calçado
  (Mundo.terreno, opts.praca). Conferido em 3D: production/qa/evidence/magic-era-praca-3d.png.
- Lobos num campo aberto a sudoeste da praça; arena do Golem num canto aberto a noroeste.


## Mapa 2 — Vale do Crânio (v0.8.0)
- Fica colado a leste de Aurélia (x 372..1016): o terreno (tools/gen_vale.py -> src/ValeDados.lua) continua a borda leste do
  reino; entra-se pelo Portão do Vale (374, 205), no fim da trilha de terra que sai da planície leste.
- O Crânio Ancestral é um modelo original esculpido por código (tools/gen_cranio.py: campos de distância -> marching cubes ->
  xatlas -> textura de osso assada com oclusão, rachaduras e sujeira), 3 malhas (Corpo, ChifreE, ChifreD), enviado como Model
  (id em data/modelos_extra.json e C.VALE.cranioModelo) com as 3 texturas como Image (AssetIds cranio_*).
- Vila Espiga (obelisco "vale"), lago, campos de trigo/terra/plantação, floresta no morro; inimigos nível 12-18 e Cap. 4.
- Saves antigos que já estavam nas caçadas vão para o Cap. 4 uma vez (Dados: campo historia).
- Zonas de Javali/Bandido/Cavaleiro movidas para áreas livres medidas nas malhas reais (antes caíam dentro de pedras/árvores).
- Troca de grimório no Templo: 1500 moedas ou produto Robux "trocagrimorio" (fica guardado em d.trocas até usar).
- Produtos Robux novos (itens lendários exclusivos e a troca) ficam "em breve" até a chave da API ter permissão de
  developer-products/game-passes; então: python3 tools/criar_robux.py, build e publicar.
