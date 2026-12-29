# Skill de Modelagem 3D e Cenários

## Objetivo
Produzir ou selecionar modelos 3D que correspondam ao pedido, às referências visuais e ao estilo do jogo. A prioridade é fidelidade ao briefing, qualidade visual consistente e compatibilidade técnica — não criar algo apenas parecido ou genérico.

## Antes de gerar ou modelar
- Leia o pedido inteiro e examine todas as imagens/referências fornecidas.
- Extraia os requisitos obrigatórios: forma, silhueta, proporções, cores, materiais, detalhes, estilo, escala, uso no gameplay e plataforma.
- Separe claramente o que é obrigatório do que é apenas sugestão estética.
- Não invente mudanças de design, não remova detalhes pedidos e não substitua o tema por outro.
- Se duas instruções forem incompatíveis, pergunte apenas sobre o conflito que impede a execução. Caso contrário, prossiga e preserve as instruções.
- Defina escala, pivô, orientação, colisão, orçamento de polígonos e nível de detalhe antes da produção.

## Pipeline com Tencent Hunyuan 3D
Ferramenta web: https://3d.hunyuanglobal.com/

Use o Hunyuan quando o usuário pedir geração de modelos 3D por IA, ou quando isso melhorar concretamente o asset solicitado. O Hunyuan é uma ferramenta externa; não afirme que está conectado ao Claude, que foi executado automaticamente ou que o modelo foi gerado sem confirmação real.

### Fluxo de geração
1. Escolha o modo adequado: texto-para-3D para conceitos descritos; imagem-para-3D quando houver referência visual; múltiplas vistas quando o usuário fornecer imagens de ângulos diferentes e a ferramenta aceitar esse fluxo.
2. Antes de gerar, escreva um prompt técnico específico com objeto, silhueta, proporções, detalhes, materiais, cores, estilo, pose, enquadramento e elementos que não podem ser alterados.
3. Use as imagens do usuário como referência prioritária. Não acrescente logotipos, textos, acessórios ou partes que não foram pedidos.
4. Gere uma primeira versão e examine o resultado. Não trate a primeira geração como aprovada automaticamente.
5. Se houver divergências, ajuste o prompt e regenere somente o necessário. Compare com a referência usando uma lista de requisitos.
6. Exporte o formato mais adequado disponível, normalmente GLB/OBJ conforme a opção oferecida pela ferramenta. Em OBJ, mantenha junto os arquivos de materiais e texturas associados.
7. Registre a origem do modelo, data, modo de geração, formato e eventuais restrições de uso em `ASSET_SOURCES.md`.

### Prompt-base para Hunyuan
Adapte o texto abaixo ao asset real. Não deixe instruções genéricas que contrariem o pedido:

"Create a production-ready 3D game asset based strictly on the supplied reference. Preserve the reference's main silhouette, proportions, recognizable shapes, color placement and all explicitly requested details. [DESCRIBE THE OBJECT AND ITS PARTS]. Use clean, coherent geometry, well-defined forms, consistent surface materials, clean UVs and high-quality textures. Keep the model centered with a sensible origin and correct orientation. No extra objects, no invented accessories, no text, no watermark, no detached floating parts, and no changes to the requested design. The asset must be suitable for [TARGET ENGINE / GAME STYLE] and optimized for real-time use."

O prompt deve ser reescrito para cada objeto. Não inclua “no text” quando o usuário pedir explicitamente texto ou logotipo no modelo.

## Preparação e qualidade da malha
- Confira geometria, silhueta, proporções, normais, faces duplicadas, buracos, interseções, peças soltas e superfícies não-manifold quando aplicável.
- Confira UVs, materiais, texturas, canais PBR e resolução. Não confunda resolução de textura com quantidade de polígonos.
- Remova geometria interna/oculta quando seguro; simplifique partes invisíveis sem alterar a silhueta.
- Use topologia limpa e densidade de malha coerente com a distância de câmera e a importância do objeto.
- Use LODs, instancing e colisões simplificadas quando a engine suportar.
- Para personagens, confira anatomia estilizada, simetria quando necessária, articulações, deformação, rig e pesos. Não prometa rigging ou animação automática sem validar.
- Para mapas, planeje módulos reutilizáveis, pontos de interesse, rotas, limites, navegação e variedade visual.
- Para veículos, confira proporções, rodas, eixos, peças móveis, pivô e colisões separadas.
- Evite aparência de “bloco genérico” quando o pedido exigir acabamento detalhado; adicione detalhes de forma controlada e coerente com a referência.

## Hunyuan → Roblox
- Não presuma que um GLB/OBJ baixado está pronto para publicar no Roblox.
- Verifique os formatos aceitos pelo importador atual do Roblox Studio antes de definir o formato final. Se necessário, converta por uma ferramenta compatível e teste a conversão.
- Confira escala, orientação, pivô, hierarquia, materiais, texturas, colisões e limites de malha.
- Para assets estáticos, crie colisões simples e eficientes, separadas da malha visual quando apropriado.
- Para personagens, planeje rig compatível com o sistema Roblox desejado; um modelo gerado sem esqueleto não vira personagem animável automaticamente.
- Para modelos com várias peças, preserve separação lógica quando ela for necessária para animação ou interação.
- Faça importação de teste em uma cópia do projeto e valide no Studio antes de substituir o asset original.

## Compatibilidade e desempenho
- Roblox: confirme limites e requisitos atuais de importação, materiais, texturas, colisões e rigs.
- Godot 4: prefira GLB/glTF quando compatível com o projeto; confira escala, materiais e recursos importados.
- Mobile: reduza polígonos, materiais, resolução de textura, transparência e draw calls conforme a importância do objeto.
- Não imponha uma contagem fixa de polígonos sem considerar o tipo de asset, distância de câmera, plataforma e orçamento total da cena.
- Preserve uma versão-fonte e gere cópias otimizadas para o jogo.

## Critérios de aprovação
Antes de declarar o modelo pronto, confira:
1. Corresponde à referência e ao pedido?
2. Silhueta e proporções estão corretas?
3. Todos os detalhes obrigatórios foram preservados?
4. Materiais e texturas estão aplicados corretamente?
5. Escala, pivô e orientação estão corretos?
6. Malha e colisões são adequadas à engine?
7. Desempenho é compatível com a plataforma?
8. Exportação e importação foram realmente testadas?

Se algum critério falhar, informe o problema e corrija. Não declare sucesso sem verificar. Nunca diga que exportou/importou um modelo se apenas forneceu instruções ou um prompt.
