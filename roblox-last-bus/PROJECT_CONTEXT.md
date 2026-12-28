# LAST BUS — FUJA DO TORNADO · contexto do projeto

Co-op de 1 a 12 pessoas para Roblox (celular, PC, controle). Um ônibus velho foge do tornado "O Devorador" até o abrigo do km 100.
Pedido completo do dono: `design/pedido.md`. **Primeira entrega: km 0 a 10**, depois o mesmo projeto cresce até o km 100.
Lugar no Roblox: universo 10781707792 / place 111847059153946 (era "Roube um Carro"). **Não publicar sem o dono mandar.** Não tocar no FACELESS.

## Onde fica cada coisa
- `src/ReplicatedStorage/Shared`: números (`Config`) e regras puras (Rota, OnibusFisica, OnibusControle, TempestadeRegra, SobrevivenciaRegra, PartidaRegra, Titulos) usadas pelos dois lados. `Ids`, `KitDados`, `Materiais`, `Sons`, `MapaDados` são **gerados** (não editar).
- `src/ServerStorage/Modules`: servidor. `Boot` liga tudo; `Partida` é o fluxo; `Onibus`, `Bordo` (passageiros), `Lugares` (posto, mercado, oficina), `Tempestade`, `Perigos`, `Resgate`, `Jogadores`, `Interacoes`, `Salvamento` (DataStore "LastBus_v1"), `Mapa` (monta a estrada por trechos).
- `src/StarterPlayer/StarterPlayerScripts`: cliente.
- `tools/modelagem/lb_*.py`: modelos 3D no Blender. `tools/mapa/regiao1.py`: planta do km 0–10. `tools/materiais`: texturas.
- `tests/palco.lua`: simulador do jogo inteiro (física própria do ônibus + servidor de verdade).

## Comandos (na pasta do jogo)
`python3 tools/mapa/regiao1.py` → mapa · `python3 build.py` → place.rbxlx · `bash tests/run_all.sh [filtro]` → testes (~15 s)
`python3 -I tools/lint_api.py` → nomes da API · `python3 tools/publicar.py --saved` → sobe sem publicar

## Decisões que valem
- O ônibus é movido no aparelho de quem dirige (VectorForce + AlignOrientation, sem rodas físicas); o servidor confere velocidade, desfaz teleporte e calcula dano.
- Passageiro fica preso por Motor6D (`JuntaPassageiro`), sem peso: não treme em curva. Anda dentro por `OnibusDados.anda`.
- O servidor conta o tempo de segurar o botão (`usar`/`solta`); o cliente só mostra a barra.
- O tornado anda sempre. Em cima do ônibus ele fica rondando até destruir ou o ônibus sair.
- Sem beco sem saída: sem diesel na estrada aparece um galão por perto; ponto de resgate à frente para quem ficou.
- Nada de marca real, emblema de cruz vermelha, álcool, cigarro ou aposta (regras de conteúdo do Roblox).
