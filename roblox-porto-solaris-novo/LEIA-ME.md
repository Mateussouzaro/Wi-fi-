# Porto Solaris (versão do zip do dono)

- Publicado no universo **10777067411**, lugar **91632191355714** (onde estava o Guerreiras Estelares), versão 29
  (com a Oficina e o Seu Personagem), em 2 dez 2026. O Guerreiras continua no Git (`roblox-guerreiras/`) e no histórico de versões do Roblox.
- O outro Porto Solaris (universo 10777060687, pasta `roblox-porto-solaris/`) não foi mexido.
- `src/` é o projeto do dono como veio no zip, mais o que está listado abaixo. `python3 build.py` monta `place.rbxlx`.
- Teste num servidor de verdade do Roblox: `python3 tools/testar_no_roblox.py 10777067411 91632191355714 <versão>`
  (precisa da permissão **luau-execution-sessions: write** na chave da Open Cloud; ainda não rodou).
- Nome e descrição trocados em 2 dez 2026 (com o "sim" do dono): "🚗 Porto Solaris: Carros e Encontro". No mesmo
  dia: ícone novo (a capa do Diário de Bordo), duas miniaturas (o livro fechado na mesa e o menu aberto) e a
  descrição falando dos 13 carros e do livro.

## Os 13 carros do pacote (versão 26)

- `assets/carros.xml`: só a parte visual dos carros do pacote que o dono mandou (MeshParts, texturas). O pacote
  tinha scripts com `require(...)` de fora (backdoor); `tools/extrair_carros.py` tira **todos** os scripts.
- `CarCatalog` lista os 13 carros (preço, velocidade, força); `CarBuilder.buildPack` monta o carro dirigível em
  volta do modelo; `CarPaint` pinta carroceria e aros; `Exposicao` mostra os carros na concessionária.

## Menu em livro: o "Diário de Bordo" (versão 26)

Ao entrar, um livro cai numa mesa (cena 3D só no celular do jogador), a capa abre, e as páginas viram o menu:

- **Jogar** vira a folha para **Seu Carro**: lista dos carros, foto com o carro girando em 3D, comprar, usar,
  pintar (cor e aros). **Pegar a estrada** mergulha na página, o vidro racha, os cacos voam e o jogo aparece com o
  carro chamado na sua frente.
- **Configurações**: abrir o diário ao entrar (sim/não) e efeito de vidro ao sair (sim/não), guardadas no save
  (`PlayerData.prefs`, ação `"Prefs"` do ShopAction).
- **Sobre** e **Ajuda**. O botão **DIÁRIO** (à esquerda) abre o livro de novo; o **✕** fecha.
- Código: `StarterPlayerScripts/Livro.client.luau` (tela e fluxo) e `Shared/LivroCena.luau` (contas da cena, câmera,
  encaixe das páginas 2D nas 3D, cacos).
- Arte própria: `tools/arte_livro.py` desenha capa, página, emblema, ilustração, rachaduras e o atlas dos cacos;
  `tools/enviar_imagens.py` envia para a conta do dono (`data/imagens.json` -> `Shared/ImagensLivro.luau`).
- Sons: `tools/gerar_sons_livro.py` (ElevenLabs, volume normalizado) -> `data/sons.json` -> `Shared/SonsLivro.luau`
  (cai, abre, folha, caneta, carimbo, vidro).

## Oficina de peças (versão 28)

No menu (**Oficina**) ou em **Seu Carro** (botão **Oficina ›** de um carro da garagem), a folha vira para as peças
do carro. Tocar numa peça só mostra na foto e nas barras; o carimbo compra (Solaris$) ou instala. Peça comprada
fica do jogador naquele carro: tirar e pôr de novo não cobra.

- Categorias (`Shared/Pecas.luau`, a única tabela de nomes, preços e efeitos): **rodas** (as de qualquer outro dos
  13 carros, no tamanho das suas), **aerofólio** (esportiva na cor do carro, corrida e pista em fibra de carbono),
  **suspensão** (rebaixada, na régua), **neon** (7 cores, com brilho no chão), **escapamento** (duplo, quádruplo,
  central; estala ao soltar o acelerador), **motor** (3 estágios) e **turbo** (turbo, biturbo). Motor e turbo
  multiplicam a velocidade máxima e a força do carro.
- Servidor: `ShopService.peca` valida e cobra (ação `"Part"` do ShopAction), `PlayerData` salva
  (`pecas[carro] = { usando, compradas }`, só peças que existem), `Bootstrap` remonta o carro na rua na hora,
  `CarBuilder` monta as peças (`Shared/PecasCarro.luau`) e põe velocidade/força no banco.
- As malhas dos carros não podem ser baixadas, então o lugar da asa e das ponteiras em cada carro foi medido pelas
  caixas das peças (`tools/medir_traseiras.py` -> tabela `PecasCarro.ENCAIXE`). Se uma asa ficar torta num carro, é
  só ajustar a linha dele nessa tabela.
- Arte própria: `tools/arte_pecas.py` desenha a fibra de carbono e o brilho do neon (enviados com
  `tools/enviar_imagens.py`, aprovados).

## Seu Personagem (versão 29)

No menu (**Personagem**) a folha vira para o boneco do jogador. Tocar numa opção só prova na foto (o boneco gira
num pedestal); o carimbo **Vestir** salva e veste o personagem no jogo. **Sortear** monta um visual ao acaso e
**Avatar Roblox** devolve o avatar do Roblox do jogador. Tudo de graça.

- Categorias (`Shared/Aparencia.luau`, a única tabela): **pele** (10 cores), **rosto** (9), **cabelo** (15 cabelos
  do catálogo feitos pelo próprio Roblox, mais careca), **camisa** (8), **calça** (7) e **sapato** (6: tênis, bota,
  chinelo). Os ids das opções ficam no save: não renomeie um id já publicado.
- Servidor: `ShopService.look` valida (ação `"Look"` do ShopAction), `PlayerData` salva (`visual`, `vestido`),
  `ServerStorage/Modules/Personagem.luau` espera o avatar do Roblox terminar de carregar, guarda esse avatar (para o
  botão Avatar Roblox) e veste: `HumanoidDescription` (pele e cabelo) e depois `Shared/Vestir.luau` (rosto, camisa e
  calça clássicas e os sapatos 3D presos nos pés, R15 e R6). Também prepara o manequim e os cabelos da foto em
  `ReplicatedStorage.Personagem`.
- Arte própria: `tools/arte_personagem.py` desenha os rostos, as camisas e calças no molde clássico do Roblox
  (585x559) e o atlas dos ícones (enviados com `tools/enviar_imagens.py`, 25 imagens, aprovadas).

## Testes

```
python3 -I tests/luau2lua.py src tests/_lua && python3 -I tests/fixture_carros.py
node tests/run_t.js tests/test_carros.lua     # 764 verificações
node tests/run_t.js tests/test_oficina.lua    # 1894 verificações (peças, loja, save e as peças montadas nos 13 carros)
node tests/run_t.js tests/test_personagem.lua # 733 verificações (catálogo, vestir R15/R6, sapatos, save, ordem do servidor)
node tests/run_t.js tests/test_livro.lua      # 441 verificações (fluxo inteiro do livro num cliente simulado)
```

`node tests/render_livro.js <saída do test_livro> <pasta da arte> <pasta das fontes> <destino>` desenha os 20
quadros (cena 3D + tela; `10*` são a Oficina, `11*` o Seu Personagem) em 800x360, mais dois em 1920x1080; as imagens estão em `production/qa/evidence/porto-livro-*.png`. Nessas
imagens o carro (miniatura na mesa e foto girando) é um desenho simples no lugar: as malhas dos carros só existem
dentro do Roblox. O cabelo na foto do boneco é a miniatura do catálogo (passe `CABELOS=<pasta com <id>.png>`); no
jogo é o cabelo 3D de verdade.

## Ícone e miniaturas

- `python3 marketing/icone.py <pasta>` desenha `icone_512.png` com o mesmo couro, dourado e emblema da capa.
- As miniaturas são os quadros `capa_fechado_16x9` e `capa_menu_16x9` do `test_livro` (o livro reencaixado numa tela
  1920x1080), desenhados com `SO="^capa_" SEM="Fechar,Dica,mini" node tests/render_livro.js ...` e reduzidos para
  1920x1080.
- `python3 marketing/enviar_capa.py <pasta>` envia as três, espera a aprovação e coloca no lugar (com a descrição).
- `marketing/cena.html` (a cidade refeita em three.js) ficou de fora: os carros dela são os antigos, de blocos.
