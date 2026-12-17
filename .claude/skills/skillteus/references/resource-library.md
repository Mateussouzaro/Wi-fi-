# Biblioteca inicial de recursos — GitHub

Lista inicial pesquisada em 04/12/2026. Use estes links como pontos de partida, não como garantia de que cada arquivo individual serve ao projeto. Sempre reabra README/licença antes de baixar ou publicar.

## Modelos 3D e cenários

| Repositório | Conteúdo indicado | Licença indicada na fonte | Link |
|---|---|---|---|
| mintdotgg/free-3d-models | Catálogo de modelos GLB em categorias como veículos, construções, natureza e objetos | CC0 1.0 | https://github.com/mintdotgg/free-3d-models |
| Hidencod/tge-assets | Modelos Kenney em GLB, incluindo kits de cidade, natureza, carros, móveis e personagens estilizados | CC0 1.0 (Kenney) | https://github.com/Hidencod/tge-assets |
| Mcamento8/omnimod-3d-library | Modelos OBJ, materiais e texturas para cenários, edifícios, veículos, natureza e objetos | CC0 1.0, conforme README | https://github.com/Mcamento8/omnimod-3d-library |
| agentkaerf/FreeModels | Coleções low-poly Quaternius em glTF, incluindo natureza, personagens, animais e kits de cenário | CC0 1.0, conforme README | https://github.com/agentkaerf/FreeModels |

## Personagens e animações

| Repositório | Conteúdo indicado | Observações | Link |
|---|---|---|---|
| Ariescar/gobkit-free-assets | Modelos GLB low-poly rigados e animados; manifesto e prévias | O projeto declara CC0; confira a licença e os clips do pack escolhido | https://github.com/Ariescar/gobkit-free-assets |
| NoLimitNexus/game-models | Personagens modulares e biblioteca de animações KayKit | O README identifica clips KayKit como CC0; confira os arquivos de licença incluídos | https://github.com/NoLimitNexus/game-models |
| MightyBubble/Ludots-Assets | Arquivos de packs Kenney/KayKit e coleções de animação humanoide | O README declara CC0 para o arquivo e registra fontes/licenças; conferir cada manifesto | https://github.com/MightyBubble/Ludots-Assets |

## 2D, interface, ícones e áudio

| Repositório | Conteúdo indicado | Licença indicada na fonte | Link |
|---|---|---|---|
| shorepine/kenney | Sprites 2D, UI, ícones e modelos 3D glTF da biblioteca Kenney | CC0 (arte Kenney) | https://github.com/shorepine/kenney |
| eturner58/game-assets | Catálogo de packs Kenney com sprites, UI, ícones, áudio e kits 3D | Kenney CC0; o catálogo contém também metadados de outra biblioteca — use somente arquivos Kenney licenciados | https://github.com/eturner58/game-assets |
| Tiddybub/2d-assets | Sprites, tilesets, personagens, efeitos 2D e UI | CC0, conforme README e SOURCE.md de cada pack | https://github.com/Tiddybub/2d-assets |
| maximilianfeix/plinkfx | Efeitos sonoros procedurais para jogos e interfaces | CC0, conforme README | https://github.com/maximilianfeix/plinkfx |

## Catálogos amplos para descobrir mais fontes

| Repositório | Para que serve | Cuidados | Link |
|---|---|---|---|
| jammyfu/awesome-game-assets | Diretório por categorias: 3D, UI, áudio, texturas, animação e ferramentas | É um índice de links; cada fonte tem sua própria licença | https://github.com/jammyfu/awesome-game-assets |
| ervin-macic/asset-commons | Catálogo pesquisável de modelos, texturas PBR, HDRIs, áudio, música e UI | Algumas fontes exigem configuração; confira a licença de cada resultado | https://github.com/ervin-macic/asset-commons |
| TMHSDigital/Free-Game-Dev-Assets | Catálogo com licenças e datas de verificação | Use como descoberta, confirme a licença na fonte original | https://github.com/TMHSDigital/Free-Game-Dev-Assets |

## Compatibilidade e importação

- **Godot 4:** priorize GLB/glTF para modelos 3D. Verifique materiais, escala, rig, clips e colisões após importar.
- **Roblox Studio:** modelos 3D podem exigir conversão/importação e ajuste de escala, materiais, rig e animações. Não assuma que GLB será aceito diretamente em todos os fluxos; confira o importador disponível no Studio.
- **Android:** escolha variantes leves, reduza resolução de texturas quando necessário, limite transparências e partículas e teste no aparelho-alvo.
- **Animações:** um arquivo com rig não garante que a animação funcione no rig do projeto. Confirme skeleton, nomes de ossos, retarget e root motion.

## Procedimento de pesquisa no navegador

1. Abra o repositório.
2. Leia `README.md`, `LICENSE`, `COPYING`, `NOTICE` e arquivos `SOURCE.md`/`ATTRIBUTION.md`, se existirem.
3. Navegue pelas pastas e abra a prévia do asset.
4. Confira formato, tamanho, rig, clips, dependências e compatibilidade.
5. Se o asset for adequado, baixe apenas o arquivo ou pack necessário.
6. Guarde a licença e registre autor, origem, URL, data de obtenção e alterações em `ASSET_SOURCES.md`.
7. Se a licença exigir crédito, adicione-o a `CREDITS.md`.

## Modelo para registro de asset

```md
## Nome do asset
- Tipo:
- Autor:
- Repositório/página:
- Arquivo:
- Licença:
- URL da licença:
- Data de verificação:
- Alterações feitas:
- Onde é usado no jogo:
```

## Limites importantes

- “Grátis” não significa automaticamente livre para uso comercial.
- Não misture arquivos de licenças diferentes sem registrar cada uma.
- Não remova créditos exigidos.
- Não copie packs inteiros se os termos só autorizarem uso dentro de um jogo.
- Se não conseguir confirmar a licença, não integre o recurso até esclarecer.
