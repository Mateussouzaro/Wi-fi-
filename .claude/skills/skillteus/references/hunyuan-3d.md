# Tencent Hunyuan 3D — integração de fluxo de trabalho

## Acesso
- Site: https://3d.hunyuanglobal.com/
- Studio: https://3d.hunyuanglobal.com/studio
- A ferramenta é um serviço externo da Tencent. O acesso, os limites gratuitos, os créditos, os formatos e os termos podem mudar; confira o que aparece na conta e os termos oficiais no momento do uso.
- Não prometa quantidade fixa de gerações gratuitas nem que todos os recursos sejam gratuitos.
- A SkillTEUS não possui acesso automático à conta do usuário. O usuário pode abrir o site e enviar o prompt/referências; Claude pode preparar prompts, revisar resultados fornecidos e orientar a integração.
- API é uma integração separada: só implemente quando o usuário pedir, consultar a documentação oficial atual e houver credenciais autorizadas. Nunca peça para colar segredo em conversa ou colocar chave no código-fonte. Use variáveis de ambiente/gerenciador de segredos.

## Usos recomendados
- Personagens e NPCs estilizados.
- Criaturas, mascotes e animais fictícios.
- Prédios, casas, lojas, estações e cenários.
- Veículos, máquinas e props.
- Itens, decoração e objetos colecionáveis.
- Modelos baseados em uma imagem ou em várias vistas.

## Decisão de modo
- Texto → 3D: quando a descrição textual define suficientemente a forma.
- Imagem → 3D: quando existe uma imagem de referência e a semelhança visual é prioridade.
- Multi-view: quando existem vistas frontais/laterais/traseiras úteis e a modalidade está disponível.
- Geometria sem textura: quando o material será criado separadamente.
- Modelo com textura/PBR: quando o asset precisa chegar com aparência de superfície pronta para revisão.

Os nomes exatos dos modos e opções dependem da versão disponível no site. Não invente controles que não estejam visíveis na interface atual.

## Prompt engineering para fidelidade
Monte o prompt na seguinte ordem:
1. Tipo e função do asset no jogo.
2. Silhueta e proporções.
3. Componentes e detalhes obrigatórios.
4. Paleta e distribuição de cores.
5. Materiais e acabamento.
6. Estilo artístico e nível de realismo.
7. Requisitos de pose, orientação e enquadramento.
8. Restrições explícitas: o que não adicionar, remover ou modificar.

Use linguagem concreta e positiva. “Fiel à referência” deve vir acompanhado dos detalhes visuais que precisam ser preservados. Não peça “mais bonito” sem explicar quais melhorias são desejadas.

## Revisão do resultado
Compare o modelo gerado com a referência, item por item. Classifique cada requisito como:
- Atendido
- Parcial
- Não atendido
Não aprove o resultado apenas porque parece 3D. Se houver falha importante, gere uma revisão com instruções específicas. Não altere rosto, identidade visual, logotipo ou proporções de uma referência sem autorização explícita.

## Exportação e engine
- Prefira GLB quando o fluxo de destino aceitar o formato e ele preservar geometria e materiais; OBJ pode exigir arquivos MTL/texturas associados.
- Não presuma compatibilidade direta com Roblox. Confirme os formatos suportados no Roblox Studio atual e converta/teste quando necessário.
- Para rig, skinning e animação, confirme se o resultado realmente contém esqueleto e pesos. Geometria estática não equivale a personagem pronto.
- Para dispositivos móveis, prepare uma versão otimizada e valide no dispositivo/engine-alvo.
- Registre fonte, data, formato, licença/termos aplicáveis e alterações feitas em `ASSET_SOURCES.md`.

## Fontes oficiais para checagem
- Portal: https://3d.hunyuanglobal.com/
- Tencent — anúncio global do Hunyuan 3D: https://www.tencent.com/zh-cn/tencent-announces-global-launch-of-hunyuan-3d-engine-to-empower-creators-with-advanced-creation-tools/
- Documentação Tencent Cloud Hunyuan 3D: https://intl.cloud.tencent.com/document/product/1284
Sempre confira a documentação e os termos vigentes antes de automatizar chamadas ou usar comercialmente os resultados.
