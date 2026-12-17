# Desempenho e experiência mobile

## Projetar para o dispositivo mais limitado da audiência

- Evitar excesso de Parts pequenas, luzes dinâmicas, partículas, transparências e superfícies sobrepostas.
- Reutilizar meshes e materiais com intenção; reduzir variedade desnecessária de materiais.
- Usar colisões simplificadas, sem colisores complexos em cada detalhe decorativo.
- Ancorar objetos estáticos; limitar física dinâmica e constraints ativas.
- Desativar/pausar efeitos fora de alcance quando adequado.
- Controlar quantidade e distância de NPCs e objetos animados.
- Evitar loops por frame quando eventos ou atualizações menos frequentes bastam.
- Quebrar tarefas pesadas em etapas.
- Manter `ReplicatedStorage` enxuto e carregar conteúdo sob demanda.
- Considerar `StreamingEnabled` em mundos grandes e testar scripts que assumem que tudo já está no Workspace.
- Usar modelos e texturas dimensionados para a distância real de visualização.
- Criar configurações de qualidade quando o projeto realmente precisar delas.

## Perfil e diagnóstico

Usar:
- Developer Console para erros, memória, rede e estatísticas de scripts.
- MicroProfiler para picos de tempo de quadro e gargalos.
- Scene Analysis para identificar instâncias e recursos pesados.
- Performance Stats para FPS, memória, CPU/GPU e rede.
- Network Simulation para testar latência, jitter e perda de pacotes.
- Device Emulator para layout e input; não substitui teste em aparelho real.

## Metas de engenharia

Definir metas antes de otimizar: tempo de carregamento, estabilidade de frame time, uso de memória e quantidade de conteúdo ativo. Não prometer FPS universal, pois varia por aparelho, rede, cena e versão do cliente.

## Regras de código

- Evitar conexões duplicadas a `RunService`.
- Não percorrer grandes árvores de instâncias repetidamente.
- Cachear referências quando seguro.
- Usar `task.wait()` ou agendamento apropriado para distribuir trabalho.
- Não fazer chamadas de DataStore em loops frequentes.
- Não replicar dados que o cliente não precisa.
- Usar streaming com testes de carregamento progressivo.
- Medir antes e depois de cada otimização importante.

## Referências oficiais

- Otimização: https://create.roblox.com/docs/performance-optimization
- Melhorar desempenho: https://create.roblox.com/docs/performance-optimization/improve
- MicroProfiler: https://create.roblox.com/docs/performance-optimization/microprofiler
- Identificar problemas: https://create.roblox.com/docs/performance-optimization/identify
