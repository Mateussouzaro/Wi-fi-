# Direção de arte e produção visual

## Brief visual obrigatório

Criar antes de construir:
1. Uma frase que descreve o estilo.
2. Paleta com cores principais, secundárias e de destaque.
3. Linguagem de formas (arredondada, angular, orgânica, industrial etc.).
4. Referências de escala e câmera.
5. Materiais dominantes e regras de textura.
6. Regras de iluminação, céu, atmosfera e hora do dia.
7. Lista dos 10–20 assets que definem a identidade visual.
8. Exemplos do que NÃO fazer.

## Critérios de composição

- Criar primeiro plano, plano médio e fundo.
- Estabelecer ponto focal e hierarquia espacial.
- Usar landmarks para orientar visitantes.
- Controlar densidade: áreas de descanso visual alternadas com áreas ricas.
- Construir silhuetas reconhecíveis à distância.
- Usar repetição com variação planejada, não cópia literal em série.
- Diferenciar visualmente áreas seguras, objetivos, caminhos e limites.
- Evitar poluição de partículas, luzes e transparências.

## Pipeline de modelos

1. Blockout de escala e gameplay.
2. Modelagem de silhueta.
3. Retopologia/otimização quando necessário.
4. UV e materiais.
5. Colisões simples e funcionais.
6. Pivô/orientação corretos.
7. LOD ou versões simplificadas para objetos distantes, quando útil.
8. Exportação e importação de teste.
9. Validação de escala, textura, colisão, rig e desempenho no Roblox.
10. Registrar fonte, autor e licença.

Não confiar cegamente em modelos gerados por IA: verificar geometria, partes soltas, faces invertidas, UV, textura, escala, rig e direitos de uso. Para o Hunyuan 3D, gerar variações de conceito e selecionar pelo resultado inspecionado, não apenas pelo prompt.

## UI / UX

- Construir design system: cores, tipografia, espaçamentos, bordas, sombras, ícones e estados.
- Manter hierarquia e contraste.
- Usar `Scale` e constraints responsivas em vez de depender apenas de pixels.
- Respeitar safe areas, notch e diferentes proporções.
- Botões com estados normal, pressionado, desativado e foco.
- Textos curtos; ícones acompanhados por rótulos quando não forem óbvios.
- Não cobrir a área de ação principal com HUD.
- Testar toque, mouse e gamepad se suportados.
- Criar estados vazios, carregando, erro, sucesso e confirmação.
- Todo botão deve ter ação real e feedback.

## VFX e áudio

- Efeitos apoiam a leitura do jogo; não escondem personagens, objetivos ou interface.
- Limitar partículas e transparências simultâneas.
- Usar áudio com variação e mixagem; evitar loops repetitivos cansativos.
- Normalizar volumes e oferecer controle de áudio.
- Sincronizar VFX/áudio com eventos reais, não apenas com animações decorativas.
- Fornecer fallback visual/sonoro quando asset externo falhar.

## Referências

Usar as referências do usuário como alvo de qualidade, enquadramento, densidade e identidade. Não copiar mapas, personagens, logos, modelos ou elementos protegidos de forma substancial. Criar uma solução original que capture princípios visuais gerais.
