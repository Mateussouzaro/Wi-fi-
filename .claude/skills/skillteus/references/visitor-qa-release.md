# QA de visitante, testes e preparação para publicação

## Teste de primeira entrada

Executar como se nunca tivesse visto o jogo:
- O spawn é seguro e visualmente claro?
- Existe uma instrução inicial curta?
- O primeiro objetivo é óbvio sem ler um manual?
- O jogador consegue começar em poucos segundos?
- Os controles estão visíveis e respondem?
- O caminho até o primeiro objetivo está legível?
- Há feedback para cada ação?
- O jogo explica como recuperar-se de erro/falha?
- A recompensa/progresso é percebida?
- Sair e voltar mantém o progresso esperado?

## Matriz mínima de testes

| Cenário | Verificação |
|---|---|
| Primeiro ingresso | Spawn, tutorial, objetivo e HUD |
| Jogador recorrente | Dados carregam e progresso continua |
| Celular | Botões, escala, toque, safe area, legibilidade |
| Tela pequena/grande | UI não corta nem sobrepõe ações |
| Ping/latência | Interações toleram atraso |
| Dois ou mais clientes | Estado compartilhado correto |
| Respawn | HUD, câmera, controles e estado restaurados |
| Desconexão | Dados e estado tratados sem corrupção |
| Erros de rede | Mensagens e recuperação |
| Entradas inválidas | Servidor rejeita sem quebrar a sessão |
| Sessão longa | Sem crescimento descontrolado de memória/conexões |
| Reentrada após falha | Fluxo continua sem softlock |

## Testes automatizados

- Unit tests para módulos de regras, inventário, economia e validação.
- Testes de integração para serviços que comunicam entre si.
- Lint e formatação em cada alteração relevante.
- Testes manuais no Studio para física, câmera, UI, streaming, áudio e multiplayer.
- Não confundir teste unitário com Play Test.
- Salvar evidências: logs, screenshots, passos de reprodução e resultado.

## Revisão visual por screenshots

Capturar:
1. Spawn/primeiros segundos.
2. Vista ampla do mapa.
3. Área principal de gameplay.
4. Close de personagem/asset central.
5. HUD em jogo.
6. Menu e inventário/loja quando existirem.
7. Celular em orientação suportada.
8. Estado de vitória/recompensa e estado de falha.

Comparar lado a lado com as referências. Corrigir primeiro problemas de composição, escala, contraste, densidade, consistência e legibilidade.

## Critérios de bloqueio

Não marcar como pronto se:
- O objetivo principal não pode ser concluído.
- O jogador fica preso ou não consegue retornar ao loop.
- Há erros críticos no Output.
- Dados podem ser corrompidos/perdidos em fluxo normal.
- Remotes permitem alterar estado sem validação.
- UI essencial está cortada/inacessível.
- A experiência quebra em celular quando celular é plataforma-alvo.
- Assets essenciais estão ausentes ou placeholders.
- Não houve teste real; nesse caso, declarar "não testado no Studio".

## Entrega profissional

Criar/atualizar:
- `README.md`: resumo, requisitos, como abrir e testar.
- `CHANGELOG.md`: alterações por versão.
- `ASSET_SOURCES.md`: origem e licença de cada asset externo.
- `CREDITS.md`: atribuições obrigatórias.
- `TEST_REPORT.md`: testes executados, resultados, limitações e bugs conhecidos.
- `KNOWN_ISSUES.md`: problemas que ainda existem.
- `ROADMAP.md`: próximos passos, sem confundir planejado com concluído.

## Métricas após publicação

Quando o jogo estiver publicado e houver dados disponíveis, acompanhar:
- Retenção e duração de sessão.
- Funil do tutorial/primeiro objetivo.
- Abandono em telas de carregamento.
- Erros, crashes e desempenho.
- Uso de recursos e equilíbrio da progressão.

Não inventar métricas nem afirmar melhora sem comparação de dados reais.
