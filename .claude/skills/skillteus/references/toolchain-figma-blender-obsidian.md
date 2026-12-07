# Ferramentas complementares do fluxo de criação

Este módulo foi acrescentado a partir do vídeo enviado pelo usuário. O vídeo identifica nominalmente Figma, Blender e Obsidian, além de mostrar referências chamadas “free Roblox AI guides” e “free game dev AI vault”. Ele não exibe URLs legíveis nem identifica os autores dessas duas bibliotecas; portanto, não invente links nem afirme que são pacotes oficiais ou verificados. Pesquise a origem antes de recomendar ou baixar.

## 1. Figma — planejamento visual e UI para Roblox

Use o Figma para projetar e revisar a experiência visual antes de implementar no Roblox Studio:
- fluxos de telas: lobby, loading, HUD, inventário, loja, configurações, missões e menus;
- componentes reutilizáveis, variantes, estilos, tipografia, cores, espaçamento e estados (normal, hover, pressionado, desativado, selecionado);
- protótipos clicáveis para validar navegação e hierarquia;
- layouts responsivos para celular, tablet e desktop, considerando safe areas e controles por toque;
- especificação de medidas, margens, estados, ícones e comportamento para implementação em `ScreenGui`, `Frame`, `TextLabel`, `ImageLabel`, `UIListLayout`, `UIScale` e constraints adequadas.

### Handoff Figma → Roblox
1. Defina resolução-base e cenários de tela; não desenhe apenas para desktop.
2. Organize páginas e componentes por sistema do jogo.
3. Exporte somente imagens necessárias (ícones, ilustrações e texturas) em formatos adequados; elementos que podem ser construídos com UI nativa devem permanecer vetoriais/paramétricos no projeto de design e ser recriados com instâncias Roblox quando fizer sentido.
4. Registre nome do asset, dimensões, escala, transparência e destino no jogo.
5. Recrie a interface com componentes nativos do Roblox sempre que isso melhorar nitidez, acessibilidade, localização e adaptação a telas.
6. Compare uma captura do jogo com o design e ajuste espaçamento, tipografia, contraste e estados.

Não prometa importação automática de um arquivo Figma para uma interface Roblox funcional. Verifique plugins e exportadores individualmente, suas permissões e licenças.

## 2. Blender — modelagem, rigging, animação e assets 3D

Use Blender para criar ou preparar:
- personagens, NPCs, cenários, prédios, props, veículos e peças modulares;
- UVs, materiais, texturas, bake e otimização de malha;
- rigging e animações quando o fluxo e o rig forem compatíveis;
- cloth/simulação apenas como ferramenta de criação ou bake quando necessário — não dependa de simulação pesada em tempo real no dispositivo móvel;
- versões low-poly/LOD e colisões simplificadas para desempenho.

### Pipeline Blender → Roblox
1. Confirme escala, orientação, origem/pivô, nomes e hierarquia.
2. Limpe malhas, remova geometria oculta e reduza polígonos sem destruir a silhueta.
3. Verifique UVs, normais, materiais, texturas e limites de resolução.
4. Para personagens, confirme rig, nomes dos ossos e compatibilidade R6/R15; não assuma retarget automático.
5. Exporte em formato suportado pelo importador atual do Roblox Studio (por exemplo, FBX ou glTF, conforme o caso) e teste o arquivo exportado.
6. Reimporte em uma cópia de teste, confira escala, materiais, animações, colisões e peso do arquivo.
7. Faça LODs e reduza materiais/draw calls quando necessário; priorize celulares modestos.

O Blender é um aplicativo de desktop. Se o usuário estiver trabalhando apenas pelo Android, explique que o pipeline completo de modelagem/exportação no Blender exige acesso a um computador; ofereça preparação de especificações, prompts, referências e alternativas móveis sem fingir que o Blender está rodando no telefone.

## 3. Obsidian — documentação e memória técnica do projeto

Use Obsidian como base de conhecimento em Markdown para manter decisões e reduzir perda de contexto entre sessões:
- `00-Visao-Geral.md`: conceito, público, plataformas e pilares do jogo;
- `01-Game-Design.md`: loops, sistemas, progressão e economia;
- `02-Arquitetura.md`: módulos, serviços, eventos e responsabilidades;
- `03-UI-UX.md`: telas, fluxos e links para arquivos Figma;
- `04-Assets.md`: modelos, animações, áudio, fontes e estado de integração;
- `05-Decisoes.md`: decisões técnicas, alternativas avaliadas e motivos;
- `06-Bugs-e-Testes.md`: bugs, passos para reproduzir, testes e resultados;
- `CREDITOS-E-LICENCAS.md`: autores, URLs, licenças, atribuições e restrições.

Crie links internos entre sistemas e notas relacionadas. Use templates para tarefas, assets e decisões. Mantenha notas curtas, datadas quando necessário e atualizadas após mudanças reais. Não armazene senhas, tokens, chaves de API, cookies ou dados pessoais sensíveis no vault. O Obsidian organiza conhecimento; não substitui controle de versão, backup ou testes.

## 4. Bibliotecas “Free Roblox AI Guides” e “Free Game Dev AI Vault”

O vídeo mostra imagens com esses nomes, mas não fornece endereço, autor, licença, conteúdo completo ou prova de gratuidade. Trate-os como pistas de pesquisa, não como recursos já incorporados.

Ao localizar uma biblioteca equivalente:
1. encontre a página original do autor;
2. confira licença, termos de uso, data de atualização e se a gratuidade inclui uso comercial;
3. verifique se prompts, modelos, scripts, imagens e exemplos têm licenças diferentes;
4. não copie conteúdo fechado, pago ou protegido para dentro da skill;
5. registre somente links e resumos próprios, com créditos e restrições;
6. adapte guias genéricos ao Roblox/Luau e à versão atual das APIs, validando cada instrução;
7. descarte instruções inseguras, desatualizadas, que peçam credenciais ou que recomendem contornar pagamentos, permissões ou proteções.

Se não for possível confirmar a origem/licença, apenas indique como referência não verificada e não faça download nem redistribua seu conteúdo.

## 5. Fluxo combinado recomendado

1. **Obsidian:** registre objetivo, requisitos, decisões e tarefas.
2. **Figma:** desenhe os fluxos e a UI; valide a experiência em telas móveis.
3. **Blender:** produza/prepara modelos e animações 3D, quando houver acesso a desktop.
4. **Roblox Studio:** implemente UI, gameplay, assets e scripts Luau; mantenha autoridade e validação no servidor.
5. **Obsidian:** atualize changelog, decisões, testes, assets e licenças.

A skill deve escolher apenas as ferramentas relevantes para cada tarefa, em vez de obrigar o uso de todas em todo projeto.
