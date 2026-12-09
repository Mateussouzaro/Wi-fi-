# Expansão do toolkit profissional Roblox

Este módulo amplia o pipeline sem presumir que Claude tenha acesso automático às ferramentas. Antes de usar qualquer item, verifique instalação, versão, permissões, custos, sistema operacional e conexão real.

## Ferramentas oficiais Roblox

- **Roblox Studio** — editor principal para construir, importar, configurar, executar Play Test e publicar.
- **Studio Assistant** — apoio dentro do Studio para criar/editar instâncias e scripts; revisar manualmente a saída.
- **Studio MCP Server** — integração de agentes externos com uma sessão Studio compatível. Verificar documentação e conexão; não alegar que está conectado se não estiver.
- **Team Create** — colaboração e edição simultânea.
- **Creator Dashboard** — configuração do jogo, métricas, desempenho e operação após publicação.
- **Creator Store / Asset Manager** — localizar, importar e organizar modelos, meshes, imagens, áudio, animações e pacotes; verificar criador, permissões e termos.
- **Animation Editor** — criar e testar animações compatíveis com o rig.
- **Terrain Editor** — construir terreno com relevo e biomas, evitando mapas planos sem intenção.
- **Material Manager / Material Generator** — materiais e variações, quando disponíveis na versão usada.
- **Device Emulator** — revisar layouts e controles em diferentes tamanhos de tela.
- **Studio Test / Start Server + Start Player** — testar servidor e múltiplos clientes.
- **Developer Console, Scene Analysis e MicroProfiler** — investigar erros, rede, memória, CPU e tempo de quadro.
- **Localization tools** — preparar textos para idiomas necessários.

## Ferramentas externas e open source

| Ferramenta | Uso | Quando selecionar |
|---|---|---|
| Rojo | Sincronizar arquivos Luau e DataModel com Studio | Projeto baseado em arquivos |
| Rokit | Fixar/instalar versões de ferramentas Roblox | Pipeline reproduzível |
| Wally | Gerenciar dependências Luau | Quando uma biblioteca externa for realmente necessária |
| pesde | Alternativa moderna de gerenciamento de pacotes Luau | Avaliar compatibilidade antes de adotar |
| Lune | Executar scripts Luau fora do Studio para automação/build | Scripts de pipeline e validações |
| Luau Language Server | Autocomplete, diagnósticos e tipos em editor externo | Desenvolvimento Luau em editor externo |
| Selene | Lint estático | Detectar problemas antes do Play Test |
| StyLua | Formatação consistente | Padronização do código |
| TestEZ | Testes unitários/integrados de módulos Luau | Sistemas com lógica isolável |
| Git + GitHub | Histórico, revisão, backup e colaboração | Todo projeto com arquivos |
| GitHub Actions | CI para lint, testes e builds automatizados | Repositório com pipeline configurado |
| Tarmac | Pipeline de upload de assets locais e mapeamento de IDs | Projetos com gestão de assets por arquivos |
| rbx-merge | Diff/merge de arquivos de place/model Roblox | Equipes e projetos versionados |
| Moonwave | Documentação de bibliotecas Luau | Frameworks e módulos reutilizáveis |
| darklua | Transformação de código Luau/Lua em build | Necessidade técnica comprovada |
| Blender | Modelagem, UV, retopologia, rig, LOD e colisões | Assets 3D próprios |
| Figma | Design system, protótipos e fluxos de UI | HUD, menus, loja, inventário |
| Audacity | Edição e limpeza de áudio | Áudio próprio/licenciado |
| Krita | Pintura 2D, ícones e texturas | Arte 2D original |
| Material Maker | Criação procedural de materiais | Materiais estilizados/PBR |
| Obsidian | Documentação, decisões e planejamento | Projeto de longa duração |

## Fontes oficiais para confirmar versões e instalação

- Roblox ferramentas externas: https://create.roblox.com/docs/projects/external-tools
- Comparação de workflows: https://create.roblox.com/docs/projects/file-based-workflows
- Rojo no Creator Hub: https://create.roblox.com/docs/projects/rojo
- Documentação Rojo: https://rojo.space/docs/v7/
- Roblox onboarding e ferramentas de IA: https://create.roblox.com/docs/onboarding/developers
- Blender: https://www.blender.org/
- Figma: https://www.figma.com/
- GitHub Actions: https://docs.github.com/actions

## Regras de seleção

1. Não instalar tudo por padrão. Escolher ferramentas que resolvam uma necessidade concreta.
2. Não misturar gerenciadores de pacote ou pipelines incompatíveis sem motivo.
3. Fixar versões em `toolchain.toml`, `aftman.toml`/configuração equivalente ou documentação do projeto quando aplicável.
4. Registrar comandos realmente executados e suas saídas.
5. Não incluir tokens, cookies, chaves ou credenciais no repositório, logs, prompts ou arquivos entregues.
6. Verificar a licença de plugins, modelos, texturas, animações, sons e bibliotecas separadamente.
7. Se o ambiente for Android sem Studio/desktop, preparar código, documentação e assets; marcar integração e Play Test como pendentes, nunca simulá-los.

## Workflow recomendado por porte

- **Pequeno/protótipo:** Studio + Assistant + Play Test + Git opcional.
- **Médio:** Studio + Rojo + Git + StyLua + Selene + Device Emulator + TestEZ para lógica crítica.
- **Grande/equipe:** pipeline médio + Rokit + Wally/pesde (um escolhido) + Lune + CI + documentação + profiling + gestão de assets.
