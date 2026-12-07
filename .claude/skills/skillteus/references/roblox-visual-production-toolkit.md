# Roblox Visual Production Toolkit — SkillTEUS

Este guia organiza ferramentas e etapas para produzir jogos Roblox com aparência consistente e gameplay pronto para visitantes. Confira documentação, compatibilidade, termos e preços atuais antes de depender de qualquer ferramenta.

## Ferramentas e fontes oficiais

| Ferramenta | Uso principal | Quando escolher | Cuidados |
|---|---|---|---|
| Roblox Studio | Construção, Luau, importação, Play Test, publicação | Sempre que houver acesso ao Studio | A validação final deve ocorrer no Studio real |
| Roblox Creator Hub | Documentação de APIs, assets, publicação e boas práticas | Conferir APIs e limites atuais | Priorizar documentação oficial |
| Blender | Modelos, UV, materiais, rig, otimização e exportação | Props, personagens, prédios, veículos e cenários | Conferir escala, pivô, colisão e formato |
| Tencent Hunyuan 3D | Gerar modelos a partir de texto/imagem | Quando um asset 3D específico estiver faltando | Serviço externo; conta, créditos e termos variam |
| AstroBlox | Fluxos de VFX, UI, modelos e animações R15 | Quando o recurso estiver disponível e autorizado | Não presumir conexão; confirmar custo e aprovação |
| Figma | UI/UX, layout e protótipos | Jogos com menus, HUD, inventário e loja | Protótipo não é UI funcional |
| Rojo | Fluxo de arquivos e sincronização | Projeto Luau com editor externo e Studio | Requer setup local compatível |
| Wally | Dependências Luau | Projeto que usa pacotes versionados | Auditar origem, versão e licença |
| StyLua | Formatação Luau | Padronização de código | Não verifica comportamento |
| Selene | Lint/análise estática Luau | Detectar padrões e erros estáticos | Configurar regras compatíveis |
| TestEZ | Testes automatizados Luau | Lógica modular e sistemas com regras | Complementa, não substitui, testes no jogo |
| Git/GitHub | Histórico e colaboração | Mudanças frequentes ou projeto grande | Não incluir chaves, tokens ou arquivos privados |
| Obsidian | Documentação do projeto | Sistemas, decisões, bugs e roadmap | Manter notas úteis e atualizadas |

### Links oficiais
- Roblox Creator Hub: https://create.roblox.com/docs
- Roblox Studio: https://www.roblox.com/create
- Blender: https://www.blender.org/
- Tencent Hunyuan 3D: https://3d.hunyuanglobal.com/
- AstroBlox: https://astroblox.site/
- Figma: https://www.figma.com/
- Rojo: https://rojo.space/
- Wally: https://wally.run/
- StyLua: https://github.com/JohnnyMorganz/StyLua
- Selene: https://github.com/Kampfkarren/selene
- TestEZ: https://github.com/Roblox/testez
- GitHub: https://github.com/
- Obsidian: https://obsidian.md/

## Pipeline recomendado de arte e integração

### 1. Planejamento visual
- Fazer inventário de todas as referências fornecidas.
- Definir estilo visual, paleta, materiais, iluminação, câmera e densidade de detalhes.
- Criar uma lista de assets críticos por prioridade: cenário, personagem principal, NPCs, props, itens, UI e VFX.
- Separar asset essencial de decoração opcional.
- Definir orçamento visual compatível com a plataforma alvo.

### 2. Produção de modelos
- Usar Hunyuan 3D para gerar conceitos ou modelos específicos quando útil; usar Blender para corrigir, otimizar, UV, materiais, pivôs, colisões e rig.
- Para cada modelo, registrar: finalidade, origem, licença/termos, formato, tamanho, triângulos, texturas, escala, pivô, colisão, rig e animações.
- Gerar variações visuais planejadas em vez de duplicar um único modelo por todo o mapa.
- Importar uma amostra no Studio e verificar aparência sob a iluminação do jogo antes de produzir dezenas de assets.
- Se o modelo for gerado sem rig, não o apresentar como personagem pronto para animação.

### 3. Construção de mapa
- Planejar mapa em zonas: spawn/lobby, área principal, objetivos, progressão, áreas especiais e retorno.
- Cada zona deve ter uma função de gameplay e identidade visual.
- Criar landmarks visíveis que ajudem o visitante a se orientar.
- Usar Terrain, meshes e Parts de forma intencional; não depender de um chão plano.
- Construir variação de alturas, caminhos, silhuetas, vegetação/props, arquitetura e fundo visual.
- Garantir que os caminhos não confundam o jogador e que áreas inacessíveis pareçam claramente decorativas.
- Usar módulos para edifícios e props repetíveis, mas variar composição, escala e detalhes.

### 4. Interface e experiência do visitante
- Desenhar fluxo de telas no Figma ou diretamente no Studio.
- Implementar ScreenGui com layouts responsivos, constraints e áreas seguras.
- Incluir estados de botões, feedback visual/sonoro, transições e acessibilidade básica.
- Em celular, validar tamanho de toque, posição do joystick, botões e leitura sem sobreposição.
- Não deixar texto de placeholder, botões falsos ou telas sem saída.
- Incluir tutorial contextual curto ou sinalização no mundo para o primeiro objetivo.

### 5. Gameplay e multiplayer
- Definir o loop central em uma frase: ação do jogador → desafio → feedback → recompensa/progressão → próxima ação.
- Implementar início, objetivo, estado de sucesso/fracasso e reinício/continuação.
- Validar no servidor ações relevantes: moeda, inventário, dano, recompensa, cooldown, compra e resultado de partida.
- Usar RemoteEvents/RemoteFunctions com validação de tipo, distância, frequência e permissões.
- Persistir dados somente quando necessário e tratar falhas de DataStore sem apagar progresso.
- Testar entrada/saída de jogadores, respawn, latência e mais de um cliente quando o modo multiplayer exigir.

### 6. Animação, VFX e áudio
- Planejar estados de animação e transições; testar no rig final.
- Sincronizar efeitos com eventos reais do gameplay.
- Criar camadas de VFX com limites e opção de reduzir efeitos.
- Ajustar áudio por distância, volume, loop e prioridade.
- Não usar IDs de animação/áudio inventados; verificar permissões e disponibilidade.

## Revisão visual por screenshot

Depois de construir a vertical slice e cada zona importante:
1. Capture screenshots no Roblox Studio ou em Play Test, de pontos de vista relevantes.
2. Compare com as referências e com o mini documento de direção de arte.
3. Avalie: composição, escala, paleta, iluminação, densidade, profundidade, legibilidade, repetição e acabamento.
4. Liste os três problemas visuais mais importantes.
5. Corrija e capture novamente.
6. Não declarar aprovação visual sem uma revisão real. Se não houver acesso ao Studio/screenshot, declarar que a revisão visual final está pendente.

## Matriz de aceitação do jogo

| Área | Critério de aprovação |
|---|---|
| Spawn | Jogador aparece no local correto e entende o próximo passo |
| Mapa | Tem zonas, landmarks, caminhos e limites legíveis |
| Assets | Modelos coerentes com a direção de arte, sem placeholders centrais |
| Gameplay | Loop completo, objetivo, feedback e recompensa funcionais |
| UI | Menus e HUD funcionam e se adaptam a celular/PC |
| Interação | NPCs, portas, itens, botões e portais fazem o que indicam |
| Multiplayer | Dados e ações importantes validados no servidor |
| Persistência | Salvamento testado quando o jogo exige progresso persistente |
| Performance | Sem gargalos óbvios; testar em dispositivo/modo representativo |
| Visitante | Novo jogador consegue entrar e jogar sem ajuda do criador |

## Plano de teste mínimo
- Iniciar o jogo do zero.
- Entrar como jogador novo.
- Completar o primeiro objetivo sem intervenção do desenvolvedor.
- Usar todas as interações principais.
- Testar recompensa, inventário e progressão.
- Testar falha, respawn e reinício quando aplicável.
- Testar em tela pequena e em resolução de desktop.
- Usar Start Server/Start Player ou equivalente para cenários multiplayer.
- Observar Output, Developer Console e MicroProfiler quando disponíveis.
- Registrar bugs e repetir os testes após correções.

## Modelo de relatório final
- **Referências atendidas:** ...
- **Visual:** ...
- **Gameplay testado:** ...
- **Multiplayer/segurança:** ...
- **Mobile:** ...
- **Ferramentas realmente utilizadas:** ...
- **Arquivos criados/alterados:** ...
- **Testes executados:** ...
- **Pendências e limitações:** ...
- **Como abrir e testar no Roblox Studio:** ...
