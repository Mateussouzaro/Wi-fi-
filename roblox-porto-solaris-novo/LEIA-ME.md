# Porto Solaris (versão do zip do dono)

- Publicado no universo **10777067411**, lugar **91632191355714** (onde estava o Guerreiras Estelares), versão 30
  (com a Clearview City como mapa), em 6 dez 2026. O Guerreiras continua no Git (`roblox-guerreiras/`) e no histórico de versões do Roblox.
- O outro Porto Solaris (universo 10777060687, pasta `roblox-porto-solaris/`) não foi mexido.
- `src/` é o projeto do dono como veio no zip, mais o que está listado abaixo. `python3 build.py` monta `place.rbxlx`
  (o jogo sem o mapa) e, com `assets/clearview.rbxl` presente, `place.rbxl` (o jogo com a Clearview City). O que é
  publicado é o `place.rbxl` (Open Cloud, `Content-Type: application/octet-stream`, primeiro `versionType=Saved`,
  depois `Published`). Ele tem 26 MB e é refeito pelo build, por isso fica fora do Git.
- Teste num servidor de verdade do Roblox: `python3 tools/testar_no_roblox.py 10777067411 91632191355714 <versão>`
  (precisa da permissão **luau-execution-sessions: write** na chave da Open Cloud; ainda não rodou).
- Nome e descrição trocados em 2 dez 2026 (com o "sim" do dono): "🚗 Porto Solaris: Carros e Encontro". No mesmo
  dia: ícone novo (a capa do Diário de Bordo), duas miniaturas (o livro fechado na mesa e o menu aberto) e a
  descrição falando dos 13 carros e do livro.

## Mapa: Clearview City (versão 30)

O mapa do jogo agora é a Clearview City que o dono mandou (`Clearview-City---Realistic-Town-Map-Free.rbxl`), com
o Encontro (exposição, vitrine, placa, postes e o ponto de nascer) no estacionamento do shopping, em
`MapBuilder.CLEARVIEW_MEET = (500, 421.831, 6240)`: um trecho plano, sem nada do mapa em cima.

- `tools/limpar_mapa.py <mapa.rbxl>` faz `assets/clearview.rbxl`: fica só o que o mapa tem de visual (o Workspace,
  numa pasta `Clearview`, mais a luz, o céu e os materiais das ruas). Sai **todo** script (eram 1.481, um deles
  baixava código da internet), e o que só os scripts usavam (botões de clique e de segurar, sons parados, telas
  das viaturas, eventos). As peças ficam todas ancoradas e os bancos das viaturas paradas desligados. Por isso
  portas, sirenes e luzes do mapa não mexem: o mapa é cenário.
- `tools/rbxl.py` lê e escreve o formato binário do Roblox (o mapa tem 235 mil objetos, grande demais para o XML).
  `build.py` junta o jogo (`place.rbxlx`) com o mapa e liga o **streaming** (raio 300 a 1024, espera o chão chegar),
  para a cidade carregar aos poucos no celular. Carros e exposição são **Atomic** (chegam inteiros).
- A luz é a do mapa (Future, 14h42, céu e atmosfera dele); o `buildLighting` antigo não roda.
- O mapa antigo de Porto Solaris continua no código: se `Workspace.Clearview` não existir, o `Bootstrap` monta o
  mapa antigo como antes (`MapBuilder.build`). Com a cidade, só o Encontro é montado (`MapBuilder.buildEncontro`).
- O mapa veio sem script nenhum de quem fez; os da cidade não voltam. Outras coisas que o dono mandar passam pelo
  mesmo caminho (só o visual, sem scripts).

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

## Efeitos de drift e turbo

Só no cliente de cada jogador (`StarterPlayerScripts/EfeitosCarro.client.luau`), para todos os carros de
`Workspace.Cars` perto da câmera, inclusive os dos outros jogadores. Não muda a física nem o servidor.

- **Drift**: o ângulo entre a frente do carro e para onde ele vai, mais a velocidade, soltam fumaça das rodas de trás
  e deixam marcas de pneu no chão (raio para baixo, somem em ~6 s, no máximo 240 pedaços reaproveitados). Arrancada
  com o pé no fundo e freada forte (roda girando ao contrário) também soltam fumaça.
- **Escape**: pé no fundo perto da velocidade máxima solta chamas nas ponteiras: laranja de fábrica, maiores e com
  núcleo azul com **turbo**, mais fortes ainda com **biturbo**. Soltar o acelerador em alta solta um clarão e
  faíscas, no mesmo quadro do estalo do escapamento da Oficina. Sem escapamento da Oficina, as chamas saem das
  ponteiras de fábrica medidas (Sora GT, Mustero Mach, Superbo) ou de duas saídas no para-choque.
- **Celular**: atualiza a 15–30 vezes por segundo (não a cada quadro), só os carros mais perto (3 a 10 conforme a
  qualidade gráfica do Roblox, até 250 studs), tetos duros de partículas e marcas; na qualidade 1 desliga; tudo
  some quando o carro some.
- Todos os números (ângulos, taxas, tamanhos, cores, vidas, limites por qualidade) ficam em
  `Shared/EfeitosCarro.luau`, com comentários; as contas são funções puras testadas.
- Arte própria: `tools/arte_efeitos.py` desenha fumaça, chama, faísca, clarão e marca de pneu (`efeito_*`, enviados
  com `tools/enviar_imagens.py`, aprovados). Se uma imagem falhar no jogo, o script usa as texturas do próprio
  Roblox no lugar.
- Imagens (`production/qa/evidence/porto-efeitos-*.png`): `node tests/run_t.js tests/dump_efeitos.lua > efeitos.txt`
  roda o script de verdade no cliente simulado em quatro cenas, e
  `node tests/render_efeitos.js cena.json efeitos.txt <pasta da arte> <destino>` desenha (o `cena.json` é o do
  `cena_mapa.py`). As partículas são simuladas de novo no desenho como o ParticleEmitter é documentado, e as malhas
  aparecem como caixas: é uma aproximação, não uma captura do Roblox.

## Testes

```
python3 -I tests/luau2lua.py src tests/_lua && python3 -I tests/fixture_carros.py
node tests/run_t.js tests/test_carros.lua     # 865 verificações (inclui o Encontro e a exposição na Clearview City)
node tests/run_t.js tests/test_oficina.lua    # 1894 verificações (peças, loja, save e as peças montadas nos 13 carros)
node tests/run_t.js tests/test_personagem.lua # 733 verificações (catálogo, vestir R15/R6, sapatos, save, ordem do servidor)
node tests/run_t.js tests/test_livro.lua      # 441 verificações (fluxo inteiro do livro num cliente simulado)
node tests/run_t.js tests/test_efeitos.lua    # 267 verificações (contas do drift/turbo e o script num cliente simulado)
python3 build.py && python3 -I tests/test_lugar.py  # 124 verificações no place.rbxl publicado
```

`test_lugar.py` confere o arquivo que vai para o Roblox: os scripts são exatamente os de `src/`, a cidade não tem
nenhum script nem botão, todas as peças ancoradas, streaming ligado, os carros iguais a `assets/carros.xml`, nada do
mapa em cima do Encontro, e um segundo leitor (o `rbxm.py` do outro Porto Solaris) lê o arquivo do mesmo jeito.

Imagens do Encontro na cidade (`production/qa/evidence/porto-mapa-clearview-*.png`):
`node tests/run_t.js tests/dump_encontro.lua > enc.txt`, `python3 -I tests/cena_mapa.py enc.txt cena.json [raio]` e
`node tests/render_mapa.js cena.json <destino>` (`VISTAS=cidade` com raio 1600 para a vista da cidade). As malhas
aparecem como caixas do tamanho delas; no Roblox é o modelo de verdade.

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
