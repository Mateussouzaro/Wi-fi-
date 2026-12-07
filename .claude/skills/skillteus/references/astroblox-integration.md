# Integração AstroBlox — Roblox Studio

Este módulo permite que a SKILLTEUS trabalhe junto com o AstroBlox sem copiar, modificar ou redistribuir o código proprietário do plugin.

## Capacidades documentadas
O site oficial descreve:
- VFX: auras, golpes, explosões estilizadas, partículas e scripts.
- Modelagem 3D: modelos texturizados, prévias 3D e fluxos de montagem com Blender.
- Interfaces: lojas, menus, HUDs, ícones e painéis animados.
- Animação R15: golpes, danças e idles com KeyframeSequence para Roblox Studio.
- Áudio: efeitos sonoros e músicas.
- Thumbnails: capas 16:9 e ícones de página do jogo, segundo a documentação da versão 1.10.0.
- Instalação: integração com Claude Code/Codex e Roblox Studio por MCP.

O site descreve o catálogo de presets publicados como gratuito e editável em RBXM. Gerações personalizadas consomem créditos; o custo é apresentado antes da aprovação.

## Licença e limites
- O plugin oficial tem direitos reservados. Instalação e execução são permitidas conforme os Termos AstroBlox; não redistribua, venda ou publique cópias modificadas sem autorização escrita.
- Não copie o código do plugin, a skill original, servidor MCP, instaladores ou arquivos privados para esta Skill.
- Não contorne créditos, autenticação, limites, pagamentos ou permissões.
- Presets publicados são compartilhados; resultados gerados na conta ficam na biblioteca privada do titular.
- Confirme licença e condições específicas de cada asset.
- Nunca peça senha, chave privada, token ou código secreto no chat; use o fluxo oficial de autenticação.

## Fontes oficiais
- Site: https://astroblox.site/
- Guia: https://astroblox.site/guia
- Termos: https://astroblox.site/termos
- Repositório oficial: https://github.com/luisgfleite/astroblox-plugin

Reabra as páginas para confirmar versão e instruções atuais antes de orientar instalação.

## Instalação oficial no Claude Code
A documentação apresenta:
```text
/plugin marketplace add luisgfleite/astroblox-plugin
/plugin install astroblox@astroblox
```
Depois, reinicie o Claude Code e siga o fluxo de conexão oficial. O agente apresenta um código temporário e um link para autorizar a conta no navegador. Não solicite que o usuário compartilhe o código ou a chave na conversa.

A instalação por terminal depende de computador, Git/Node.js e ambiente suportado. Não oriente comandos de PowerShell como se fossem executáveis diretamente no Android.

## Integração com Roblox Studio
1. Abra o projeto no Roblox Studio.
2. Ative `Assistant → Manage MCP Servers → Enable Studio as MCP server`.
3. Conecte o Studio ao Claude Code/Codex pelo Quick connect.
4. Peça a criação do asset ou sistema.
5. Confira o orçamento em créditos antes de aprovar qualquer geração.
6. Revise o resultado no Studio antes de publicar.

Não afirme que a integração está ativa sem verificar a conexão e uma operação de teste real.

## Comportamento da SKILLTEUS
- Detecte se o plugin está instalado/conectado usando somente recursos visíveis ao agente.
- Se o pedido envolver um recurso AstroBlox, explique o fluxo oficial e mostre o custo antes de iniciar.
- Nunca aprove geração paga automaticamente; aguarde aprovação explícita após apresentar o orçamento.
- Se o usuário quiser gastar zero, use apenas presets gratuitos publicados e assets alternativos com licença compatível. Não tente gerar conteúdo pago sem créditos.
- Se o usuário não quiser AstroBlox, implemente uma alternativa própria.
- Não dependa do AstroBlox para funcionalidades essenciais do jogo.

## Alternativas originais sem serviço pago
- VFX: ParticleEmitter, Beam, Trail, Attachments, TweenService e módulos Luau.
- Modelos: assets com licença clara ou objetos simples criados com Parts/MeshParts.
- Interface: ScreenGui, Frames, UIStroke, UIGradient, UICorner, layouts e scripts Luau.
- Animação: Animation Editor e recursos R15 autorizados; não invente IDs.
- Áudio: sons próprios ou assets com licença adequada e regras do Roblox respeitadas.
- Thumbnails: arte original, sem logos/personagens protegidos sem autorização.
- Prévia: screenshots, Play Test e inspeção da hierarquia no Studio.

## Modelo de pedido
```text
Analise meu jogo Roblox e proponha um VFX/modelo/interface/animação R15.
Antes de gerar qualquer coisa no AstroBlox, informe o orçamento máximo em créditos
e espere minha autorização explícita. Se houver preset público gratuito ou asset
com licença compatível, priorize essa opção. Depois instale no Studio, teste em Play
e informe os arquivos e alterações. Não contorne créditos, autenticação ou permissões.
```

## Exemplo: aura solar original
Planeje Attachments nas costas e acima da cabeça; halo circular; asas articuladas leves
com juntas Motor6D; Beams/Trails e partículas moderadas; TweenService para pulsação;
controles de ativar/desativar e opção de reduzir efeitos. Limite partículas e luzes
para dispositivos móveis. Use assets externos somente após confirmar a licença.
Identifique a solução como implementação original, não como asset AstroBlox.
