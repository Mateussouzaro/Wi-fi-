# LAST BUS — FUJA DO TORNADO · contexto do projeto

Co-op de 1 a 12 pessoas para Roblox (celular, PC, controle). Um ônibus velho foge do tornado "O Devorador" até o abrigo do km 100.
Pedido completo do dono: `design/pedido.md`. Primeira entrega: km 0 a 10; o mesmo projeto cresce até o km 100 (guia: `design/viagem-100km.md`).
Lugar no Roblox: universo 10781707792 / place 111847059153946 (era "Roube um Carro"). **Público desde 29/12/2026 (hoje: versão 19, com lobby e estrada até o km 25)**: o dono autorizou publicar as versões deste jogo direto, sem passar por teste privado. Compras continuam proibidas. Não tocar no FACELESS.

## Onde fica cada coisa
- `src/ReplicatedStorage/Shared`: números (`Config`) e regras puras (Rota, OnibusFisica, OnibusControle, TempestadeRegra, SobrevivenciaRegra, PartidaRegra, Titulos) usadas pelos dois lados. `Ids`, `KitDados`, `Materiais`, `Sons`, `RotaDados` são **gerados** (não editar). `Rota` = geometria da estrada inteira; `Viagem` = o que vale nesta partida (destino, fim, paradas, abrigo); `Regioes` = textos e lugares de cada região.
- `src/ServerStorage/Mapas/RegiaoN`: peças de cada região por trecho de 100 studs (**gerado**).
- `src/ServerStorage/Modules`: servidor. `Boot` liga tudo; `Partida` é o fluxo; `Onibus`, `Bordo` (passageiros), `Lugares` (posto, mercado, oficina), `Tempestade`, `Perigos`, `Resgate`, `Jogadores`, `Interacoes`, `Salvamento` (DataStore "LastBus_v1"), `Mapa` (monta a estrada por trechos).
- `src/StarterPlayer/StarterPlayerScripts`: cliente. `Nucleo` (estado e opções), `Entrada` (toque, teclado, controle), `Direcao` + `Piloto` (ônibus), `Hud`, `HudMotorista`, `Paineis`, `Interacao`, `Camera`, `Som`, `TornadoVisual`, `ClimaVisual`, `Eventos` (mensagens do servidor).
- **Direção automática** (padrão): `Piloto` decide (lado, parada, resgate, ré), `Shared/Solidos` lê o que é sólido no mundo e `Shared/Caminho` (puro) planeja a linha e vira o volante. Números em `Config.PILOTO`.
- `tools/modelagem/lb_*.py`: modelos 3D no Blender. `tools/mapa/regiaoN.py`: planta de cada região (`base.py` = ferramentas, `gerar.py` = junta tudo). `tools/materiais`: texturas.
- `tests/palco.lua`: simulador do jogo inteiro (física própria do ônibus + servidor de verdade).

## Comandos (na pasta do jogo)
`python3 tools/mapa/gerar.py` → mapa · `python3 tools/interface/minimapa.py` → minimapa (um par de ladrilhos por imagem) · `python3 build.py` → place.rbxlx · `bash tests/run_all.sh [filtro]` → testes (~75 s, 45 arquivos)
`bash tools/foto/foto.sh` → fotos pelo motor do Roblox (despeja as cenas do simulador, manda como Model privado, baixa a foto) e caça de faces do avesso
`python3 -I tools/testar_no_roblox.py 10781707792 111847059153946 <versão>` → os MESMOS testes no servidor de verdade (34 arquivos, ~6 min; `--so nome,nome` para alguns; `--completa` repete só o que não passou na última rodada da mesma versão)
`python3 -I tools/lint_api.py` → nomes da API · `python3 -I tools/moderacao.py` → situação de cada asset na Roblox · `python3 tools/publicar.py --saved` → sobe sem publicar
Fotos da interface: `APARELHO=toque|pequeno|teclado|controle node tests/gui_render.js` (folhas prontas em `production/qa/evidence/lastbus-interface-*.jpg`)

## Testes em dois mundos
`tests/test_*.lua` roda no simulador (`tests/palco.lua`, `tests/aparelho.lua`) e no Roblox (`tests/real/palco.luau`, `tests/real/aparelho.luau`); o que é comum está em `tests/palco_comum.lua` e `tests/aparelho_comum.lua`.
**Teste novo entra numa das duas listas de `tools/testar_no_roblox.py`** (`SMOKES` = roda também no Roblox; `SO_SIMULADOR` = não roda, só conta pura ou desenho de tela); `tests/test_listas.py` cobra isso.
O servidor só espera por `Relogio.espera/depois/solta` (o teste troca o relógio) e acha jogadores por `J.porId`. No Roblox a física e a tela não rodam: o ônibus anda pelo integrador do teste e o toque chama a função do botão.

## Decisões que valem
- O ônibus é movido no aparelho de quem dirige (VectorForce + AlignOrientation, sem rodas físicas); o servidor confere velocidade, desfaz teleporte e calcula dano.
- Passageiro fica preso por Motor6D (`JuntaPassageiro`), sem peso: não treme em curva. Anda dentro por `OnibusDados.anda`.
- Quem dirige só acelera e freia; o ônibus faz curvas, desvia, para no lugar marcado e, se ficar preso, dá ré até ter espaço. Botões POSTO/MERCADO e PARAR/SEGUIR ficam no lugar das setas; dirigir na mão é uma opção. Virar no teclado/controle toma o volante só enquanto segura.
- O servidor só derruba poste ou carro onde o ônibus ainda passa com folga (`Perigos` pergunta a `Solidos.passa`), contando com o que já está no ar.
- O servidor conta o tempo de segurar o botão (`usar`/`solta`); o cliente só mostra a barra.
- **Lobby e partida são o mesmo place.** Servidor público = terminal (`Modo`, `Terminal`, mapa `tools/mapa/terminal.py`); quem aperta COMEÇAR A PARTIDA vai com a turma para um servidor reservado (`Teleporte`, com `TeleportData`), que monta a viagem. Regras puras das salas em `Shared/SalasRegra`: VAZIA → ABERTA → SAINDO → VIAJANDO. Cada ônibus parado é uma sala de 1 a 12: entrar num ônibus livre já abre a sala; código, só amigos ou todo mundo. No Studio, sem teleporte, a viagem abre ali mesmo.
- Destino da partida em `Estado.Destino` ("curta" = km 10, "longa" = até onde a estrada existe). Números por destino em `Config.VIAGENS`. Cada parada tem a sua conta de diesel.
- Página do jogo: `marketing/pagina.py ver | texto | capa PASTA`. Nome e descrição que o público vê mudam pela permissão `universe.place:write`.
- Peça da Roblox tem no máximo 2048 studs de lado (o motor corta calado): chão e paredes invisíveis são partidos em pedaços de até 2000.
- O tornado anda sempre. Em cima do ônibus ele fica rondando até destruir ou o ônibus sair.
- Sem beco sem saída: sem diesel na estrada aparece um galão por perto; ponto de resgate à frente para quem ficou.
- Nada de marca real, emblema de cruz vermelha, álcool, cigarro ou aposta (regras de conteúdo do Roblox).
- **Celular:** `Detalhe` (cliente) deixa de desenhar de longe a miudeza listada em `assets/modelos/detalhe.json`; peça nova no kit → `python3 -I tools/modelagem/detalhe.py`, que testa com raios que a fachada não fura. Orçamento: ≤ 2650 malhas a 720 studs na qualidade média (`tests/test_detalhe.lua`).
- **O Roblox só desenha a frente das faces** (a prévia do Blender desenha os dois lados e esconde o erro). O que se vê dos dois lados está em `config/dois_lados.json` (vira `DoubleSided`); `tools/modelagem/avesso.py` acha o resto, `tests/test_modelos.py` segura.
- Textura com transparência em camadas (tornado, nuvem): borda **rasgada** (0 ou 1), nunca esfumada: pixel meio transparente tapa o que está atrás.
- Calçada: guia em 28, fachada em 40, toldo até 35,6. Coisa alta fica entre a guia e o toldo; atrás de ponto de ônibus só prédio de `M.LISOS`.
- **Sobreviventes:** `Shared/GenteDados` (dez pessoas: falas, pistas, ajuda, segredo), `Shared/GenteRegra` (quem aparece, banco, caminho, final), `Shared/GenteCorpo` (pose e passo, sem Motor6D). O servidor (`Sobreviventes`) só publica atributos em `ReplicatedStorage.Gente.<id>`; o corpo, a boca, o olhar e a voz são do aparelho (`Gente.luau`). Vozes são frases inventadas (`conversa_a/b`), o texto está no balão, na ficha ou na legenda. Retratos: `tools/interface/retratos.py`. Pontos de espera: `<lugar>.Gente<k>` no gerador do mapa.
- Hora do servidor: sempre por `Relogio` (os testes trocam o relógio). Cada gravação leva um número de pacote: progresso repetido não conta duas vezes.

## Situação
- Pronto: km 0 a 10 inteiro (rodoviária, dois caminhos, posto, mercado, oficina, túnel), 8 profissões, perigos, resgate, interface nos quatro aparelhos, sons com legendas, direção automática.
- Pronto: km 10 a 25, "Vale do Sossego" (fazenda ou cooperativa, água para o radiador, boiada, poeirão, tornadinho, coisas que se mexem com o vento em `Engenhocas`). O túnel do km 10 é parada de descanso: portão fechado segura o vento por 45 s, avisa 12 s antes e cede (`Config.PARTIDA.PORTAO_*`, `Tempestade.segura`).
- Pronto: sobreviventes (dez, dois por parada, até 6 a bordo): conversar, revistar, acolher, pedir para descer; comem, ajudam ou furtam; final muda com quem chegou.
- Lobby com 8 ônibus-salas (1 a 12 pessoas), publicado em 29/12/2026 na versão 16. Servidor público de 24; a viagem leva no máximo 12.
- Rodou no servidor de verdade: 1279 verificações, 0 falhas (versão 19). Cenas vistas pelo motor do Roblox em `production/qa/evidence/lastbus-motor-*.jpg`, `lastbus-lobby-*.jpg` e `lastbus-roca-*.jpg`. **O teleporte entre lobby e viagem só existe no jogo publicado: falta alguém confirmar jogando.**
- Entregue: `.rbxlx` do km 0 ao 25 + `LEIA-ME.md`; capa, miniaturas, nome e descrição no ar. O dono já enviou a classificação de conteúdo.
- Trailer para redes (vertical, 44 s) entregue em 29/12/2026: código em `marketing/trailer/`; imagens, quadros e vídeo só no estúdio (variável `ESTUDIO`), nunca no git.
- Pronto para várias regiões: gerador do mapa, rota, paradas, bifurcações, minimapa, piloto, portões. Falta, nesta ordem: melhorias do ônibus, km 25–55, km 55–100 com os finais, missões/garagem/conquistas.
- Nunca foi ouvido nem jogado por uma pessoa: mistura do som, sensação da direção e quadros por segundo ainda precisam de alguém testar.
