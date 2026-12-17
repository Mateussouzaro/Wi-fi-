# Roblox Asset & Tool Research — GitHub

Pesquisa realizada em 04/12/2026. Os repositórios abaixo são pontos de partida verificados por README/página pública. Antes de importar qualquer arquivo, abra a licença e confirme as condições do asset específico. Um repositório público não significa que todos os arquivos possam ser redistribuídos.

## 1. VFX, auras e animações visuais

### adnvli/vfxskill
https://github.com/adnvli/vfxskill

- Skill aberta para criar VFX Roblox por meio do Roblox Studio MCP.
- Abrange partículas, Beams, Trails, slashes estilizados, impactos, explosões fictícias, feitiços, auras, camera shake, texturas e flipbooks.
- Inclui referências, scripts e templates de efeitos.
- Licença indicada no repositório: MIT. Leia `LICENSE` e `CREDITS.md` antes de reutilizar qualquer conteúdo.
- Requer Claude Code, Roblox Studio MCP com ferramentas adequadas e Node.js 18+; Blender é opcional.
- Não copie o pacote inteiro para dentro da SKILLTEUS sem conferir as regras de terceiros. Use-o como referência e cite a origem.

### KanzeroG/roblox-vfx-animation
https://github.com/KanzeroG/roblox-vfx-animation

- Skill de referência para VFX e animação Roblox via MCP.
- Abrange auras, beams, trails, vento, relâmpagos estilizados, camera shake, animação R6/R15 e rigs de criaturas.
- Inclui uma galeria/pacote de referência de VFX e fluxo de captura de screenshots para revisar o resultado.
- Confira a licença e `CREDITS.md` no repositório antes de reutilizar arquivos.

**Padrão de qualidade para VFX:** construir por camadas, controlar escala relativa ao avatar R15/R6, revisar em diferentes ângulos e capturar imagens no Studio. Não encobrir o personagem ou a leitura do gameplay. Para Android, limitar partículas, transparência, luzes dinâmicas e emissões simultâneas.

## 2. Modelagem 3D e cenários

### Touhid-HZ/shooter-asset-library
https://github.com/Touhid-HZ/shooter-asset-library

- Catálogo informado pelo projeto com mais de 3.300 modelos 3D CC0 em GLB e prévias.
- Inclui ambientes urbanos/natureza, veículos, personagens, criaturas e props.
- O repositório declara CC0 1.0 e mantém `ATTRIBUTION.md`; confira o manifesto e a licença de cada pack antes de uso.
- Modelos GLB não são automaticamente prontos para Roblox: pode ser necessário converter/importar, ajustar escala, colisões, materiais e malha.

### Kenney
https://kenney.nl/assets
GitHub de espelho/catalogação: https://github.com/shorepine/kenney

- Kits de cenário, UI, ícones, áudio, objetos e modelos.
- Muitos pacotes Kenney são CC0; a página individual de cada pacote é a fonte final da licença.
- Prefira baixar do site oficial do pacote e manter o arquivo de licença/documentação.

### Quaternius
https://quaternius.com/
Catálogo de licenças: https://github.com/TMHSDigital/Free-Game-Dev-Assets/blob/main/catalog/3d/quaternius.md

- Personagens, criaturas, cenários modulares e bibliotecas de animação.
- Atenção: um catálogo externo pode estar desatualizado. Verifique a licença vigente na página oficial de cada pacote e registre a data de obtenção. Não assuma que todos os pacotes seguem CC0.

### Poly Haven e ambientCG
- https://polyhaven.com/
- https://ambientcg.com/
- Repositório de referência: https://github.com/rivendale/opensource/blob/main/art/blender.md

- HDRIs, texturas PBR e modelos/props.
- As fontes são conhecidas por disponibilizar recursos CC0, mas confirme a licença e o item específico antes de integrar.
- Para Roblox, ajuste mapas PBR aos materiais suportados e otimize resolução/uso de memória.

## 3. Interfaces animadas e referências visuais

### SmnHrr/roblox-ai-research
https://github.com/SmnHrr/roblox-ai-research

- Biblioteca de referências visuais para UI, thumbnails, logos, animações, VFX e cutscenes.
- O README informa milhares de imagens de referência. Use para estudar composição, hierarquia, paletas e padrões de UX.
- **Não trate imagens de referência como assets livres para copiar ou publicar.** Use como inspiração e crie uma interface original.

### Roblox UI — implementação original
Use a documentação e APIs oficiais do Roblox Studio para construir:
- ScreenGui, Frames, UIListLayout, UIGridLayout, UICorner, UIStroke, UIGradient.
- TweenService para transições e microinterações.
- Estados de hover/selecionado/pressionado/desabilitado, com alternativas para toque.
- Safe areas e layouts responsivos para celular.
- Testes em diferentes resoluções e proporções.

Não copie uma interface de outro jogo pixel por pixel; crie uma solução original com hierarquia e identidade próprias.

## 4. Animações R15

### Cadence Animator
https://github.com/alycoulibal2-sketch/Cadence-Animator

- Projeto de aplicativo gratuito para Windows com edição de rigs R6/R15, IK, onion skinning, curvas e exportação para Roblox Studio.
- É uma ferramenta desktop, não um recurso que rode diretamente no Android.
- Confira releases, licença e requisitos antes de instalar.
- Não use IDs de animação inventados. Confirme rig, prioridade, loop, keyframes e permissões de publicação.

### VFX/Animation skills
- https://github.com/adnvli/vfxskill
- https://github.com/KanzeroG/roblox-vfx-animation

Use os guias como referência de processo para animações R15 e revisão visual; valide licença de scripts, templates e assets de terceiros antes de copiar.

## 5. Efeitos sonoros

### Kenney
https://kenney.nl/assets
Catálogo: https://github.com/eturner58/game-assets

- Procure pacotes individuais de áudio na biblioteca Kenney.
- Muitos pacotes são CC0, mas confira a página do pacote e guarde a licença.
- Organize sons por categoria, normalize volumes e evite tocar muitos sons simultaneamente.
- Para uso no Roblox, verifique também os requisitos atuais de upload/moderação e permissões de áudio da plataforma.

Não baixar nem reutilizar arquivos de áudio sem licença clara.

## 6. Thumbnails, ícones e identidade visual

### roblox-ai-research
https://github.com/SmnHrr/roblox-ai-research

- Use como biblioteca de estudo visual para thumbnails, ícones, logos e estilos.
- As imagens são referências, não um pacote automaticamente reutilizável.

### Produção original
- Criar composição própria, foco visual único, título curto e contraste alto.
- Criar versões separadas para thumbnail horizontal e ícone quadrado.
- Não usar logos, personagens ou artes protegidas sem autorização.
- Conferir os tamanhos e políticas atuais do Creator Dashboard antes de enviar.

## 7. Pré-visualização e integração com Roblox Studio

### Roblox/roblox-studio-agent-plugin — oficial
https://github.com/Roblox/roblox-studio-agent-plugin

- Plugin oficial publicado pela Roblox, licença MIT.
- Conecta agentes ao servidor MCP integrado do Studio.
- Documenta leitura de scripts/árvore, inspeção, screenshots, edição, inserção de assets, geração de modelos/materiais/texturas/cenas/animações e Play Test.
- Funciona com Roblox Studio em macOS/Windows e clientes de agente compatíveis. Não funciona conectando Claude Code pelo navegador móvel; o servidor MCP roda no computador.
- Antes de mudanças grandes, salvar uma versão do place. A própria documentação alerta que algumas alterações podem não ser desfeitas pelo Studio.

### Allusia1/RoBridge
https://github.com/Allusia1/RoBridge

- MCP local e plugin Studio para controlar DataModel, scripts, terreno, iluminação, UI e playtests.
- README declara licença MIT.
- Alternativa comunitária; revisar permissões, instruções de instalação, dependências e segurança antes de usar.

### PeerapolSelanon/roblox-mcp-pro
https://github.com/PeerapolSelanon/roblox-mcp-pro

- MCP open-source MIT para editar DataModel, scripts, UI, terreno e iluminação, capturar viewport e sincronizar arquivos.
- Projeto independente; não é oficial da Roblox.
- Confira documentação e estado atual antes de instalar.

**Importante para o usuário que trabalha só pelo Android:** Roblox Studio e esses servidores MCP exigem ambiente desktop compatível. A Skill pode pesquisar, planejar e escrever scripts no celular, mas não deve prometer conexão direta ao Studio/MCP a partir do Android.

## 8. Processo obrigatório de seleção e integração

Para cada recurso escolhido:
1. Identificar o uso exato no jogo e o estilo visual.
2. Abrir README, LICENSE, NOTICE, CREDITS e licença da página original.
3. Confirmar formato, tamanho, rig, animações, dependências e compatibilidade.
4. Fazer prévia antes de importar o pack inteiro.
5. Confirmar que o arquivo pode ser usado no jogo e que o upload/redistribuição é permitido.
6. Registrar no `ASSET_SOURCES.md`: nome, autor, URL, arquivo, licença, data e local de uso.
7. Manter `CREDITS.md` quando a licença exigir atribuição.
8. Converter/otimizar cópias para Roblox sem remover avisos/licenças.
9. Testar no Studio e em dispositivo móvel quando possível.
10. Remover recursos que falhem em licença, compatibilidade ou desempenho.

## 9. Direção de arte: qualidade distinta, não cópia

Para que o jogo tenha identidade própria:
- Defina um tema visual e uma paleta exclusiva antes de importar assets.
- Misture recursos externos com cenários, efeitos e UI originais.
- Evite usar os mesmos packs genéricos em todas as áreas; varie silhuetas, materiais, iluminação e composição.
- Crie um guia visual do projeto e mantenha consistência entre lobby, gameplay, HUD, ícone e thumbnail.
- Não prometa que o jogo será “mil vezes melhor” ou superior a todos; use critérios mensuráveis: legibilidade, desempenho, coesão, qualidade de animação, feedback e testes com jogadores.
