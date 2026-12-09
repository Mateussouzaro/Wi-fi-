# Arquitetura de gameplay profissional

## Antes de programar

Escreva um resumo de uma página:
- Fantasia central: o que o jogador sente que está fazendo?
- Público e faixa de complexidade apropriada.
- Core loop em 3–6 passos.
- Objetivo de curto, médio e longo prazo.
- Condição de sucesso, falha e retorno ao jogo.
- Sistemas mínimos da primeira versão.
- O que diferencia o jogo de experiências genéricas.

## Core loop obrigatório

Exemplo abstrato: explorar → encontrar desafio → interagir → receber feedback/recompensa → desbloquear nova possibilidade → repetir.

Cada loop deve ter:
- Objetivo visível.
- Ação compreensível.
- Resposta audiovisual imediata.
- Consequência no estado do jogo.
- Recompensa/progresso equilibrados.
- Reentrada clara após falha ou conclusão.

## Arquitetura Roblox

Separar responsabilidades:
- `ServerScriptService`: regras autoritativas, economia, persistência, validação e lógica privada.
- `ReplicatedStorage`: módulos e remotes compartilhados estritamente necessários.
- `ServerStorage`: conteúdo privado e assets que não precisam ser enviados no início.
- `StarterPlayer`: controles e apresentação local.
- `StarterGui`: interfaces.
- `Workspace`: mundo e objetos ativos.
- `SoundService`: organização de áudio.
- `Lighting`: atmosfera e pós-processamento.

Preferir módulos pequenos, contratos claros, nomes consistentes, configuração centralizada e dependências explícitas. Evitar scripts gigantes e lógica duplicada.

## Multiplayer e segurança

- Cliente solicita; servidor valida e decide.
- Validar tipo, faixa, distância, estado, cooldown e permissões em toda chamada remota.
- Aplicar rate limit por jogador e por ação.
- Não confiar em preço, quantidade, recompensa, dano, resultado, posição ou propriedade enviados pelo cliente.
- Validar propriedade/estado no servidor antes de concluir interações.
- Tratar desconexões, respawn, jogador removido e chamadas repetidas.
- Nunca expor segredos ou credenciais em LocalScripts.
- Usar DataStore com `pcall`, tratamento de falhas, limites, retries controlados e versionamento de dados.
- Não salvar a cada frame; agrupar operações e evitar perda de dados em encerramentos.
- Testar RemoteEvents/RemoteFunctions com entradas inválidas e spam em ambiente controlado.

## Persistência e economia

Definir schema de dados versionado, valores padrão, migração e recuperação. Criar funções de serviço para saldo, inventário e progresso. Tornar operações importantes idempotentes quando possível. Não implementar compras reais sem pedido explícito e validação dos requisitos da plataforma.

## Interação e feedback

Todo objeto que aparenta ser interativo deve responder. Usar ProximityPrompt, ClickDetector ou controles customizados de forma consistente. Dar feedback visual/sonoro, estados indisponíveis, cooldowns e instruções curtas. Evitar interações que dependam de precisão excessiva em telas sensíveis ao toque.

## Qualidade de código

- Usar `--!strict` quando viável e tipos Luau em interfaces importantes.
- Tratar `nil`, erros e estados inesperados.
- Evitar `while true do` sem espera/condição de parada.
- Evitar trabalho pesado em eventos de alta frequência.
- Limpar conexões, tarefas e instâncias temporárias.
- Usar CollectionService/tags e atributos para sistemas repetíveis quando adequado.
- Não criar abstrações excessivas para um jogo pequeno.
