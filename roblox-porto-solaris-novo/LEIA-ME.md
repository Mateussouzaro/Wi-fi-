# Porto Solaris (versão do zip do dono)

- Publicado no universo **10777067411**, lugar **91632191355714** (onde estava o Guerreiras Estelares), versão 40
  (botão ENTRAR/SAIR do carro), em 7 dez 2026; a 37 voltou o streaming ao da 34 (carro não respondia aos botões no celular); a 36 a loja Robux completa (11 itens à venda), a 35 trouxe a otimização celular e console, a 34 os controles na tela e o DRIFT, a 33 os efeitos de
  drift e turbo (fumaça, marcas de pneu e chamas no escape), a 32 a Vitrine
  VIP com os 3 carros VIP (etapa 1 da loja com Robux), a 31 o rosto do Seu Personagem nas cabeças dinâmicas e a 30
  a Clearview City como mapa. O Guerreiras continua no Git (`roblox-guerreiras/`) e no histórico de versões do Roblox.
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
- Rosto nas cabeças dinâmicas (versão 31): desde a migração das cabeças dinâmicas do Roblox (2026) a cabeça do R15
  é uma MeshPart com o rosto do avatar pintado na malha, e o Decal "face" não aparecia nela (no celular do dono o
  rosto não mudava, nem na foto do livro nem no jogo). Agora `Shared/Vestir` deixa a cabeça de verdade invisível
  (cabelo e chapéus continuam presos nela) e solda no lugar uma `CabecaClassica` (a malha "Head" de sempre, com a
  cor da pele) com o nosso rosto; cabeças clássicas (Part, R6) seguem com o Decal de sempre. O servidor veste de
  novo se a cabeça for trocada depois, e o "Avatar Roblox" usa `ApplyDescriptionReset` (a cabeça do avatar volta
  inteira). Foto: `production/qa/evidence/porto-livro-11d_rosto_cabeca_classica*.png` (a cabeça clássica ali é
  redesenhada pelo `render_livro`, não é o Roblox). `tests/teste_no_roblox.luau` confere a cabeça num servidor de
  verdade (quando a chave tiver a permissão).

## Loja com Robux, etapa 1: Edições VIP e Vitrine VIP (versão 32)

- `Shared/LojaRobux.luau` é a fonte única dos itens: 8 passes (3 carros VIP de 299 Robux, Dinheiro em dobro 199,
  Passe VIP 249, Rodas de ouro 99, Asa cromada 99, Neon arco-íris 149) e 3 pacotes de Solaris$ (49/149/399 Robux
  por 15.000/50.000/150.000). Nesta etapa só os carros VIP têm `venda = true`. Os ids do Roblox ficam em
  `Shared/IdsRobux.luau` (vazio: tudo aparece "em breve" e nenhuma janela de compra abre). Preço na tela é
  "299 Robux" ou o ícone do Robux (U+E002); nunca "R$".
- `CarCatalog.vip`: Sora GT VIP (cromado), Brava Charger VIP (cromo negro) e Vulpes GT-S VIP (dourado), mais
  rápidos e fortes que o carro de base e abaixo do Mistral W16, com neon de fábrica. `CarCatalog.list` continua com
  os 13 de Solaris$; `CarCatalog.todos` = os 16. O acabamento (material e reflexo) é dado em `CarPaint.ACABAMENTOS`.
  `CarPaint.PINTURA_MODELO` diz pelo nome a pintura do Sora GT (a carroceria verde; antes a regra geral pintava o
  interior) e do Brava Charger Wide (só as peças COLOR).
- `ServerStorage/Modules/Robux.luau`: quem tem o passe é o Roblox (`UserOwnsGamePassAsync`, 3 tentativas); o save
  guarda uma cópia (`robux.passes`) que vale se o Roblox não responder e nunca é tirada sozinha; uma conferência
  extra 60 s depois. Comprou agora: concede na hora. `PlayerData.save` devolve se gravou e junta as compras feitas
  em outro servidor (`mesclarRobux`, recibos de 30 dias). Carro VIP só sai da garagem com o passe
  (`ShopService.podeDirigir`); Solaris$ não compra carro VIP.
- `ServerStorage/Modules/Vitrine.luau`: loja de vidro no lado +X do Encontro (nos dois mapas), três giratórios com
  anel dourado, placas com nome e preço e, com o passe à venda, um botão (ProximityPrompt): quem tem o passe sai
  dirigindo pela porta, quem não tem vê a janela de compra do Roblox. `Vitrine.client` troca o texto do botão
  (Comprar/Dirigir); o `DriveHUD` mostra os recados do servidor (`Aviso`). No Diário, as Edições VIP aparecem no fim
  da lista "na Vitrine VIP".
- `python3 -I tools/criar_robux.py <pasta dos ícones>`: nesta etapa só simula (lê os itens, acha os ícones do dono,
  a versão mais nova de cada, e faz um GET da lista). A chave ainda recebe 403 "Scope not authorized" em passes e
  produtos; nada é criado. Imagens: `production/qa/evidence/porto-vitrine-vip-*.png`
  (`VISTAS=vitrine,vitrine_porta,vitrine_dentro,vitrine_placa,vitrine_cima node tests/render_mapa.js ...`).

## Loja Robux (etapas 2-4, versão 36, publicada em 7 dez 2026)

- 11 itens, todos com `venda = true` em `Shared/LojaRobux.luau` e ids reais em `Shared/IdsRobux.luau`:
  Sora GT VIP 299, Brava Charger VIP 299, Vulpes GT-S VIP 299, Dinheiro em dobro 199, Passe VIP 249,
  Rodas de ouro 99, Asa cromada 99, Neon arco-íris 149 (passes); 15.000 Solaris$ 49, 50.000 Solaris$ 149,
  150.000 Solaris$ 399 (produtos). Todos à venda no Roblox desde a publicação da versão 36.
- Dinheiro em dobro: o dinheiro ganho vale 2x para quem tem o passe.
- Solaris$: `ProcessReceipt` em `ServerStorage/Modules/Robux.luau` credita o pacote e guarda o recibo (não paga duas vezes).
- Passe VIP: tag VIP no jogador. Peças exclusivas (rodas de ouro, asa cromada) ficam trancadas na Oficina sem o
  passe e o carimbo leva à página **Loja VIP** do diário. Neon arco-íris: `NeonArcoiris.client.luau`.
- Imagens: `production/qa/evidence/porto-loja-pagina.png` e `porto-loja-pecas.png`.

## Efeitos de drift e turbo (versão 33)

Só no cliente de cada jogador (`StarterPlayerScripts/EfeitosCarro.client.luau`), para todos os carros de
`Workspace.Cars` perto da câmera, inclusive os dos outros jogadores e as Edições VIP que o dono tira da Vitrine VIP
(os carros parados em exposição, em `Workspace.VitrineVIP`, ficam sem efeito). Não muda a física nem o servidor.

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

## Controles na tela e DRIFT (versão 34)

- **Celular deitado**: quem está no banco do motorista do próprio carro, num aparelho de toque, vê botões grandes
  (no mínimo 72 pontos): **ACELERAR**, **FREIO/RÉ** e **DRIFT** à direita, **◀** e **▶** à esquerda. Vários dedos
  ao mesmo tempo; dedo que escorrega para fora solta o botão (ou passa para a outra seta). Enquanto aparecem, o
  joystick e o pulo do Roblox somem (voltam ao sair do carro) e os botões CHAMAR/VIRAR/GUARDAR/SAIR ficam numa
  fileira pequena em cima, à direita. A direção vira aos poucos (rampa), não de uma vez.
- **DRIFT** (botão, **Espaço** no teclado, **B** no controle): acima de 25 studs/s as rodas de trás perdem aderência
  (30% do atrito), a traseira escorrega, aparecem fumaça e marcas de pneu, e um contra-esterço leve ajuda a segurar;
  ao soltar a aderência volta suave. Parado ou devagar, o Espaço continua sendo pular (sair do carro). Teclado e
  controle dirigem como antes.
- **Diário → Configurações → "Controles: Botões / Joystick"** (padrão Botões), guardado no save (`prefs.botoes`).
  Joystick volta ao controle normal do Roblox; o DRIFT segue no Espaço/B.
- Todos os números (tamanhos, margens, transparência, rampa da direção, ângulos, aderência, tempos do drift,
  contra-esterço) ficam em `Shared/Controles.luau`, com comentários; as contas são funções puras testadas.
- Imagens: `production/qa/evidence/porto-controles-*.png` (dirigindo, acelerando + ◀, drift, joystick e a página de
  Configurações), desenhadas dos quadros do `test_controles.lua` e do `test_livro.lua` com `tests/render_livro.js`.

## Correções v39

- A roda não bate mais na base do carro (NoCollisionConstraint roda–base).
- Os pedais não trocam: o dedo que escorrega para outro pedal solta, não troca.
- Toques presos soltam sozinhos.
- Trava de sessão nos dados do jogador.
- Save em paralelo ao desligar o servidor.
- ENTRAR mostra o motivo quando não dá para entrar.
- Renda pela distância percorrida.
- Loja com "Carregando" e nova tentativa.
- ENTRAR funciona no carro de bloco.

## Botão ENTRAR / SAIR (versão 38)

- Botão grande (112x72) à esquerda do DRIFT, na altura dele, dentro da área segura. A pé, a até 20 studs do próprio
  carro com o banco livre: **ENTRAR** (toque, **E** no teclado, **X** no controle, com a dica X no botão); o servidor
  (`ServerStorage/Modules/EntrarCarro.luau`, pelo CarAction "Enter" com o limite de pedidos) confere dono, distância
  (20 + 6 de folga), personagem a pé e banco livre e senta no VehicleSeat. Sentado no próprio carro: **SAIR** (pula,
  como o SAIR de antes; o SAIR pequeno da fileira fica escondido). Dirigindo com controle, some (a faixa diz A Sair).
  Perto de um botão da Vitrine, E/X ficam com ele. Números em `Shared/Controles.luau` (`ENTRAR`).
- Imagens: `production/qa/evidence/porto-entrar-a_pe.png` e `porto-entrar-dirigindo.png` (quadros do `test_controles.lua`).

## Otimização celular e console (versão 35)

- Gráficos (`Shared/Graficos.luau`, `Graficos.client.luau`): opção `auto`/`alto`/`medio`/`baixo` no save
  (`prefs.graficos`, ação "Prefs"; o Diário tem a linha "Gráficos"). `auto` escolhe pelo aparelho; o nível em uso
  fica no atributo `Graficos` do jogador e decide luz, sombras e quantas partículas os efeitos soltam.
- Controle (`Shared/Controles.luau`): no carro **X** e **Y** e **↓** (direcional) têm ação na tela; **Y** abre o
  Diário, **B** volta (fecha a página/loja) e é o DRIFT quando nada está aberto. Na TV (`IsTenFootInterface`) HUD,
  loja e Diário ficam maiores e respeitam a área segura. O HUD atualiza a 10 Hz e o dinheiro chega só no atributo
  `Dinheiro` (sem snapshot).
- Build (`tools/otimizar_mapa.py`, só propriedades mudam):

```
otimização (antes -> depois):
  Workspace.StreamingEnabled: True -> True
  Workspace.StreamingMinRadius: 300 -> 256
  Workspace.StreamingTargetRadius: 1024 -> 768
  Workspace.StreamingIntegrityMode: MinimumRadiusPause (2) -> MinimumRadiusPause (2)
  Workspace.StreamOutBehavior: não definido (Default) -> Opportunistic (2)
  Workspace.ModelStreamingBehavior: não definido (Default) -> Improved (2)
  Lighting.PrioritizeLightingQuality: 1 -> 0
  MeshParts do mapa Precise: 21427 -> 0
  SurfaceGuis do mapa: 728 -> 728
  SurfaceGuis do mapa sem limite ou acima de 150: 728 -> 0
  luzes do mapa: 1935 -> 1935
  luzes do mapa com sombra: 1261 -> 0
  luzes do mapa ligadas: 1188 -> 1188
  luzes do mapa ligadas com sombra: 1173 -> 0
  peças do mapa: 135590 -> 135590
  peças do mapa com CastShadow: 133112 -> 66748
  peças dos carros (CarModels) Precise: 1163 -> 0
  peças pequenas ou transparentes com CastShadow: 66364 -> 0
  uniões do mapa Precise: 8156 -> 0
```

- Imagens: `production/qa/evidence/porto-otim-*.png` (mapa antes/depois, HUD e loja na TV, Diário, efeitos alto/baixo).

## Testes

```
python3 -I tests/luau2lua.py src tests/_lua && python3 -I tests/fixture_carros.py
node tests/run_t.js tests/test_carros.lua     # 1221 verificações (inclui o Encontro, a exposição e a Vitrine VIP nos dois mapas)
node tests/run_t.js tests/test_oficina.lua    # 2096 verificações (peças, loja, save e as peças montadas nos 13 carros)
node tests/run_t.js tests/test_personagem.lua # 793 verificações (catálogo, vestir R15/R6 e cabeça dinâmica, sapatos, save, ordem do servidor)
node tests/run_t.js tests/test_livro.lua      # 618 verificações (fluxo inteiro do livro num cliente simulado)
node tests/run_t.js tests/test_robux.lua      # 332 verificações (loja com Robux: itens, Edições VIP, save, passes)
node tests/run_t.js tests/test_efeitos.lua    # 304 verificações (contas do drift/turbo nos 16 carros e o script num cliente simulado, com um VIP)
node tests/run_t.js tests/test_controles.lua  # 583 verificações (botões na tela, multitoque, DRIFT, ENTRAR/SAIR, opção no save, sem sobrepor o HUD)
node tests/run_t.js tests/test_graficos.lua    # 78 verificações (níveis, auto pelo aparelho, luz devolvida, efeitos por nível)
python3 build.py && python3 -I tests/test_lugar.py  # 182 verificações no place.rbxl publicado
```

`test_lugar.py` confere o arquivo que vai para o Roblox: os scripts são exatamente os de `src/`, a cidade não tem
nenhum script nem botão, todas as peças ancoradas, streaming ligado, os carros iguais a `assets/carros.xml`, nada do
mapa em cima do Encontro, e um segundo leitor (o `rbxm.py` do outro Porto Solaris) lê o arquivo do mesmo jeito.

Imagens do Encontro na cidade (`production/qa/evidence/porto-mapa-clearview-*.png`):
`node tests/run_t.js tests/dump_encontro.lua > enc.txt`, `python3 -I tests/cena_mapa.py enc.txt cena.json [raio]` e
`node tests/render_mapa.js cena.json <destino>` (`VISTAS=cidade` com raio 1600 para a vista da cidade). As malhas
aparecem como caixas do tamanho delas; no Roblox é o modelo de verdade.

`node tests/render_livro.js <saída do test_livro> <pasta da arte> <pasta das fontes> <destino>` desenha os 21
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
