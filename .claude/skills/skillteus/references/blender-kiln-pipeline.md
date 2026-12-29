# Integração Blender Kiln e produção de assets

## Referências
- Repositório: https://github.com/elithril/blender-kiln
- Documentação rápida: https://github.com/elithril/blender-kiln
- Blender MCP: https://github.com/ahujasid/blender-mcp
- Blender: https://www.blender.org/

## Função no pipeline
Usar Blender/Kiln quando o jogo exigir assets com acabamento além de geometria procedural: UVs, texturas, materiais, limpeza, rigging, animações, LOD e exportação. Kiln descreve um fluxo de produção de assets com revisão e validação. Confirmar requisitos e versão no repositório.

## Processo para assets de jogo
1. Reunir referência visual e definir escala em studs.
2. Bloquear a silhueta e validar proporções.
3. Modelar high/low conforme distância de câmera e orçamento.
4. UV unwrap e materiais coerentes.
5. Bake mapas quando realmente necessário.
6. Criar colisores separados e simplificados.
7. Preparar pivô e orientação.
8. Rigging e animações apenas se necessários.
9. Criar LODs/variações para objetos repetidos.
10. Exportar e testar no Roblox Studio.

## Regras
- Não gerar personagens ou props com excesso de polígonos sem benefício visível.
- Não usar textura 4K para objeto minúsculo ou distante.
- Não usar geometria de render como colisão automaticamente.
- Não aceitar artefatos de IA sem inspeção de malha, UV, normais, materiais, escala e rig.
- Conferir licença de cada textura, scan, modelo, plugin e motion.
- Para materiais de terceiros, preferir CC0/uso claramente permitido e registrar atribuição.
- Não instalar Blender MCP/Kiln automaticamente; verificar o ambiente e pedir autorização antes de alterar configurações.
- Se MCP não estiver conectado, oferecer scripts Blender reproduzíveis ou instruções, sem alegar que controlou o Blender.
