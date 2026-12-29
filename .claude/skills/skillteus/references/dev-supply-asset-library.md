# Biblioteca de assets Dev-Supply incluída na SkillTEUS

Esta pasta contém os arquivos que o usuário forneceu para integrar à SkillTEUS. São assets de produção para usar nos próprios jogos, não apenas links ou recomendações.

## Conteúdo incluído

### `assets/dev-supply/buttons/FreeButtons/`
- `FreeButtons.fig`: arquivo Figma com camadas editáveis.
- `PNG/`: 12 botões em PNG transparente 4x: Buy, Sell, Shop, Roll, Rebirth, Inventory, Settings, VIP, Luck, Auto Coins, ShopIcon e RebirthIcon.
- Uso Roblox: importar PNG pelo Asset Manager e configurar `ImageButton.Image`; preferir `ScaleType = Fit`.
- As camadas Figma têm tags de animação Framewisp segundo o README do pacote. Verificar plugin e licença do Framewisp separadamente antes de usar.

### `assets/dev-supply/facet-icons/FacetIcons/`
- 24 ícones facetados em SVG e PNG.
- PNGs em 64, 128, 256, 512 e 1024 px.
- Inclui moeda, diamante, cursor, pata, baú, espada, alvo, livro, martelo, relógio, estrela e variações de sorte.
- Uso Roblox: importar PNG de 256 ou 512 px para `ImageLabel`/`ImageButton`; SVG pode ser usado em Figma e editores vetoriais, mas não presumir que Roblox aceite SVG diretamente como imagem UI.

### `assets/dev-supply/free-pets/FreePetsPack/`
- 10 pets: bear, cat, cow, dog, dragon, frog, mouse, panda, pig e rabbit.
- `Roblox/FreePetsPack.rbxm`: pacote para inserir no Roblox Studio.
- `FBX/`: modelos com rig e clips indicados no README.
- `GLB/`: modelos para Blender e outros fluxos compatíveis.
- `Textures/`: mapas de cor e roughness.
- O README indica quatro clips por pet: Idle, Walk, Jump e Blink.
- O README informa que animações precisam ser publicadas pelo dono do jogo na própria conta Roblox para serem reproduzidas pelo jogo.

## Fluxo de uso para Claude

1. Ler o README do pack antes de importar.
2. Identificar se o projeto precisa de pets, botões ou ícones; não adicionar assets sem função no gameplay.
3. Para pets, preferir inserir `FreePetsPack.rbxm` no Studio quando o ambiente suportar; alternativamente, trabalhar com FBX/GLB no Blender para ajustes.
4. Verificar rigs, hierarquia, animações, materiais, escala, colisões e nomes no Studio.
5. Publicar as animações necessárias pela conta do dono do jogo, conforme fluxo oficial e permissões do Roblox.
6. Para UI, criar `ImageButton`/`ImageLabel` com proporção e `ScaleType` corretos, estados de hover/pressed/disabled e ação funcional.
7. Adaptar paleta, tamanhos e estilo para combinar com o jogo; não misturar assets com direção de arte incompatível.
8. Testar em telas mobile e desktop.
9. Registrar no `ASSET_SOURCES.md` que o asset veio do pack Dev-Supply e manter os avisos de licença.
10. Nunca afirmar que um asset foi importado, publicado ou testado sem confirmar a operação no Roblox Studio.

## Limites de licença e redistribuição

Os READMEs dos três packs apontam para https://dev-supply.com/#/license e declaram que os assets podem ser usados e modificados nos próprios jogos, inclusive jogos pagos, mas não podem ser revendidos ou compartilhados como arquivos, nem usados para treinar IA.

- Estes arquivos foram incorporados ao pacote de trabalho pessoal do usuário a pedido dele.
- Não publicar, vender, disponibilizar publicamente ou redistribuir os arquivos originais ou um pacote que os contenha.
- Não usar os assets para treinamento de modelos de IA.
- Não incluir os arquivos originais em entregas públicas para jogadores; publicar apenas o jogo final de acordo com os termos aplicáveis.
- Antes de compartilhar o projeto-fonte com terceiros, confirmar se a licença permite incluir os arquivos originais; se não, remover os arquivos ou compartilhar apenas referências/IDs permitidos.
- A página de licença pode mudar; verificar a versão vigente antes de qualquer distribuição comercial ou compartilhamento com equipe.

## Asset pago mostrado na captura

A captura também mostra um "Anime Pets Pack — 162 Models" com preço. O arquivo desse pack não foi enviado nesta conversa, portanto ele não está incluído nesta biblioteca e Claude não deve fingir que tem os 162 modelos. Só integrar se o usuário fornecer os arquivos e os termos de licença permitirem o uso.
