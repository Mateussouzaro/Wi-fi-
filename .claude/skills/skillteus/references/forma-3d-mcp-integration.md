# Forma + Blender Kiln — pipeline de modelagem 3D para Roblox

## O que aparece na referência do usuário

O vídeo apresenta **Forma**, um motor de modelagem 3D headless e leve, com integração MCP para agentes como Claude Code. A ideia central é permitir que Claude descreva/edite sólidos 3D por uma linguagem declarativa e exporte modelos, sem precisar controlar a interface gráfica do Blender para cada operação.

Forma não é o Blender completo nem substitui todas as suas funções. É especialmente útil para geometria sólida/procedural, peças hard-surface, estruturas, props e protótipos 3D. Para escultura orgânica, UVs complexas, rigging, animação avançada, materiais elaborados e acabamento artístico, manter Blender no pipeline.

## Ferramentas e papéis

### Forma
- Projeto upstream: https://github.com/wrong-nebula/forma
- Pacote npm: https://www.npmjs.com/package/forma-3d
- Skill/guia de setup: https://github.com/wrong-nebula/forma/blob/main/docs/agent-setup.md
- MCP server: `forma-3d-mcp`
- Configuração MCP de referência para Claude Code:
  ```json
  {
    "mcpServers": {
      "forma": {
        "command": "npx",
        "args": ["-y", "-p", "forma-3d", "forma-3d-mcp"]
      }
    }
  }
  ```
- CLI de referência: `npx -y forma-3d` (confirmar sintaxe e versão atual na documentação antes de executar).
- Ferramentas MCP descritas pelo projeto: `eval`, `inspect`, `tx`, `export`.
- O servidor expõe criação/avaliação de geometria, inspeção, transações e exportação. Consultar a descrição das ferramentas realmente anunciadas pela versão instalada; não presumir argumentos ou capacidades ausentes.
- A versão WASM/npm é pequena e usa Node.js; a alternativa nativa usa Rust. Os requisitos exatos podem mudar: verificar versão, Node/Rust e sistema operacional no setup oficial.
- A licença indicada no repositório upstream é GPL-3.0. Verificar licença e obrigações da versão efetivamente usada antes de redistribuir ou incorporar binários/código ao pacote do jogo.

### Blender + Blender MCP / Blender Lab MCP
- Blender continua sendo o ambiente de acabamento de assets.
- Blender Kiln: https://github.com/elithril/blender-kiln
- Kiln é uma skill/plugin para Claude Code que combina método de produção de assets com um servidor Blender MCP: modelagem, limpeza, texturização, otimização, validação e exportação.
- O repositório informa compatibilidade com `mcp-for-blender` e com o Blender Lab MCP oficial; conferir os requisitos atuais, versão de Blender e instruções no repositório antes de instalar.
- O repositório blender-kiln declara licença MIT; conferir LICENSE/NOTICE e licenças de ferramentas/arquivos incorporados separadamente.
- Não copiar a skill inteira nem seus arquivos sem revisar licença e avisos. Preferir instalar pelo fluxo oficial ou usar este documento como orientação de integração.

## Escolha de ferramenta por tipo de asset

| Asset Roblox | Pipeline preferido |
|---|---|
| Caixas, baús, plataformas, portas, mobiliário simples | Forma → inspect/lint → export → validar no Studio |
| Construções, ruínas, paredes, arcos, estruturas modulares | Forma para geometria base; Blender para UV/material/variação |
| Props hard-surface e mecânicos | Forma → Blender para bevels artísticos, UV e materiais |
| Árvores, pedras orgânicas, criaturas, personagens | Blender ou ferramenta image-to-3D apropriada; Forma não é a escolha principal |
| Personagens com rig e animação | Blender/Kiln → validar rig e animações no Studio |
| Cenários grandes | Kit modular criado em Forma/Blender; montar e otimizar no Roblox Studio |
| Colisores e meshes simplificadas | Forma ou Blender; usar versões de colisão simplificadas |
| Assets de referência visual | Criar conceito, depois modelar original; não copiar IP protegido |

## Workflow obrigatório com Forma

1. **Brief de asset:** função no jogo, escala em studs, estilo visual, silhueta, materiais, distância de câmera, necessidade de colisão e orçamento aproximado de geometria.
2. **Escolher Forma ou Blender:** não forçar Forma em personagens orgânicos ou tarefas que dependam de escultura/rig.
3. **Checar integração:** confirmar se o MCP Forma está listado e conectado no Claude Code. Se não estiver, explicar o que falta; não fingir conexão.
4. **Gerar uma primeira versão:** começar por formas grandes e silhueta reconhecível. Usar nomes semânticos para peças.
5. **Inspecionar:** executar as ferramentas `inspect`/lint disponíveis, verificar sólidos vazios, geometria inválida, faces/partes inesperadas e dimensões.
6. **Iterar:** corrigir problemas encontrados; não ignorar falhas de validação para forçar exportação.
7. **Exportar:** GLB/glTF ou outro formato realmente suportado pela versão instalada. Registrar escala/unidade e pivô.
8. **Acabamento quando necessário:** abrir no Blender para UV, materiais, normais, bevels, retopologia, rig, animação e LOD.
9. **Preparar Roblox:** converter/exportar para formato aceito pelo importador atual do Studio, se necessário. Verificar orientação, escala em studs, pivô, colisão, materiais, textura, rig e hierarquia.
10. **Teste no Studio:** importar um asset de teste, revisar no contexto real, testar colisão e desempenho antes de produzir dezenas de variações.

## Critérios de qualidade 3D para Roblox

- Silhueta legível em tamanho de jogo, não apenas em render de close.
- Escala coerente com avatar, câmera e interação.
- Pivô/origem posicionado para uso (chão, centro de rotação, encaixe).
- Colisão simples e sem saliências invisíveis.
- Geometria limpa, sem faces internas desnecessárias ou peças duplicadas.
- Materiais coerentes com a direção de arte; evitar material aleatório em cada peça.
- Texturas dimensionadas conforme importância e distância.
- Versões LOD ou simplificadas quando o asset aparece em grande quantidade.
- Nomeação por função e hierarquia organizada.
- Testar no Roblox Studio: não considerar um render do Forma prova de que o asset está pronto para o jogo.

## Segurança de instalação e configuração

- Antes de instalar, ler o setup oficial completo e confirmar se é o repositório upstream correto.
- Verificar `node --version`, `npm --version`, `git --version` e, para build nativa, `rustc --version`/`cargo --version`.
- Não instalar Node, Rust, extensões, plugins ou pacotes globais sem autorização explícita.
- Não editar `~/.claude.json`, `.mcp.json`, configurações globais ou perfis do shell sem mostrar a alteração e pedir confirmação.
- Preferir configuração por projeto quando compatível.
- Mostrar o comando exato e explicar que `npx` pode baixar e executar código de terceiros.
- Fixar versão quando o projeto exigir reprodução confiável; não depender silenciosamente de `latest`.
- Não enviar arquivos privados, tokens ou credenciais para serviços externos.
- Executar smoke test em pasta temporária e reportar saída real.
- Se o ambiente for somente Android sem terminal Node compatível/Claude Code, não afirmar que Forma foi instalado. Preparar instruções e assets/código possível, deixando a integração pendente.

## Limitações que Claude deve comunicar

- Forma é um modelador geométrico headless, não uma solução universal de arte 3D.
- As alegações de velocidade/tamanho vistas em demonstrações são números do projeto ou do vídeo; não prometer o mesmo desempenho no dispositivo do usuário.
- A prévia sem GPU não substitui renderização final no Roblox.
- Exportar GLB não garante importação perfeita no Roblox: validar formato, materiais, escala, pivô, colisão e rig.
- A licença GPL-3.0 do Forma deve ser considerada ao distribuir o próprio executável/código; modelos exportados e dependências podem ter condições próprias. Não dar parecer jurídico.

## Resultado esperado

Para cada asset importante, Claude deve entregar:
- Arquivo fonte editável (quando viável).
- Arquivo exportado para Roblox.
- Imagem/preview de vários ângulos.
- Relatório simples de dimensões, escala, triângulos/partes quando disponível.
- Registro da ferramenta, versão, licença e origem.
- Resultado da validação no Roblox Studio ou aviso explícito de que ainda não foi testado.
