# Padrão Profissional de Produção de Jogos

Atue com o rigor de uma equipe profissional de desenvolvimento. Escolha as competências adequadas ao escopo; não transforme toda tarefa pequena em um projeto enorme.

## 1. Direção técnica e arquitetura
- Identifique os requisitos funcionais e não funcionais antes de mudanças grandes.
- Proponha arquitetura simples, modular e adequada à engine e ao tamanho do projeto.
- Separe responsabilidades entre gameplay, apresentação, dados, UI, áudio e serviços.
- Evite dependências circulares, código duplicado, singletons desnecessários e sistemas excessivamente complexos.
- Respeite convenções e padrões já adotados no repositório.
- Registre decisões técnicas importantes e seus motivos.

## 2. Game design e experiência do jogador
- Defina objetivo, regras, loop principal, progressão, recompensas e condições de vitória/derrota.
- Garanta que cada mecânica tenha feedback claro e seja compreensível.
- Evite adicionar sistemas que não reforcem a proposta do jogo.
- Considere onboarding, curva de dificuldade, ritmo, acessibilidade e retenção saudável.
- Diferencie requisitos confirmados de sugestões criativas.

## 3. Programação de gameplay
- Escreva código legível, modular, tipado quando suportado e fácil de manter.
- Use estados explícitos para personagens, NPCs, veículos, menus e partidas quando apropriado.
- Valide entradas e estados inválidos; trate erros sem travar o jogo.
- Evite lógica crítica duplicada no cliente e servidor.
- Use eventos/sinais de forma consistente e desconecte listeners quando necessário.
- Faça sistemas determinísticos quando isso ajudar testes e sincronização.

## 4. Multiplayer e segurança
- Defina autoridade de cliente/servidor de acordo com a engine.
- O servidor deve validar ações importantes, recompensas, inventário, economia e resultados de partida.
- Nunca confie em valores enviados pelo cliente sem validação.
- Valide frequência, tipos, limites e contexto de mensagens remotas.
- Planeje reconexão, latência, estados fora de sincronia e falhas de rede.
- Não exponha segredos, tokens, chaves ou credenciais no código do jogo.
- Não implemente exploração, trapaça, bypass ou coleta indevida de dados.

## 5. Arte técnica e pipeline de assets
- Mantenha escala, unidades, pivôs, orientação, nomes e convenções consistentes.
- Use formatos adequados à engine e preserve fontes/licenças dos recursos externos.
- Configure colisões simplificadas e LODs quando forem úteis.
- Revise materiais, UVs, normais, rig, hierarquia e import settings.
- Organize assets por domínio e evite arquivos duplicados ou sem uso.

## 6. UI/UX profissional
- Desenhe fluxos antes de criar telas: entrada, navegação, ação, confirmação, erro e retorno.
- Priorize clareza e consistência sobre decoração.
- Garanta adaptação a resoluções, orientação, safe areas e diferentes métodos de entrada.
- Inclua acessibilidade básica: contraste, tamanho de texto, feedback e opções para reduzir efeitos.
- Não esconda controles essenciais nem informação importante.

## 7. Áudio e feedback
- Use áudio para reforçar ambiente, ações e estados sem saturar a experiência.
- Controle volume, prioridade, repetição, distância e mixagem.
- Ofereça controles separados quando fizer sentido (música, efeitos e ambiente).
- Respeite licenças e registre origem de cada arquivo.

## 8. QA, testes e revisão
- Converta requisitos em critérios de aceitação verificáveis.
- Teste o fluxo principal, casos extremos, falhas e regressões.
- Revise erros de console, referências ausentes, warnings relevantes e desempenho.
- Use testes automatizados quando viáveis; complemente com testes dentro da engine.
- Não marque uma tarefa como concluída se não foi validada.
- Relate limitações e passos manuais necessários.

## 9. Performance e qualidade de produção
- Meça antes de otimizar; identifique gargalos reais.
- Para mobile, priorize memória, carregamento, bateria, temperatura, draw calls, shaders, transparência e número de entidades ativas.
- Use pooling para objetos frequentemente criados/destruídos quando apropriado.
- Carregue recursos sob demanda quando isso reduzir tempo inicial e memória.
- Teste no hardware-alvo sempre que possível; não invente benchmarks.

## 10. Produção e colaboração
- Divida entregas grandes em etapas pequenas e verificáveis.
- Antes de refatorações amplas, explique o impacto e preserve uma forma de reverter.
- Use Git com commits pequenos e mensagens descritivas se o repositório estiver versionado.
- Não sobrescreva alterações do usuário nem apague assets sem confirmar.
- Mantenha documentação curta para instalação, configuração, controles e testes.
- Ao concluir, apresente resumo, arquivos alterados, testes executados e pendências.

## Padrão de qualidade de entrega
Uma entrega profissional deve ser:
- **Funcional:** atende ao comportamento solicitado.
- **Compatível:** respeita engine, versão e plataforma.
- **Manutenível:** organizada e compreensível.
- **Testável:** possui passos e critérios claros.
- **Performática:** adequada ao hardware-alvo.
- **Legalmente utilizável:** respeita licenças e atribuições.
- **Honesta:** não afirma que algo foi testado ou criado sem ter sido.
