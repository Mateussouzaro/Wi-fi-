# LAST BUS — viagem inteira (km 0 a 100)

Guia da ampliação (tarefa 95). Pedido completo: `pedido.md`. Regra de ouro: o km 0–10 entregue continua funcionando igual.

## Dois destinos
| Destino | Fim | Duração | Diesel por km | Desgaste do motor por km |
|---|---|---|---|---|
| `curta` (treino) | abrigo provisório, km 10 | ~5 min | 4 L | 6,5 |
| `longa` (padrão) | Abrigo Nacional, km 100 | ~30 min | 2 L | 1,6 |

Escolha no painel da rodoviária até o ônibus sair. Na `longa` o abrigo do km 10 é um **túnel de passagem** (`tunel10`): dá para fechar o portão atrás do ônibus e segurar o Devorador por um tempo.

## Estrada
Todas as regiões se encadeiam no mesmo eixo: começam e terminam em u = 0, rumo 0. Cada uma é um arquivo `tools/mapa/regiaoN.py`; `tools/mapa/gerar.py` junta tudo em:
- `Shared/RotaDados.luau` (os dois lados leem): eixo das rotas A e B, pontos com nome, paradas, bifurcações, lugares.
- `ServerStorage/Mapas/RegiaoN.luau` (só o servidor): peças por trecho de 100 studs, vagas de prédio, chão, limites.

Convenções: meia pista 28; parada sempre à **direita**, ônibus a ~54 do eixo; braços A (esquerda) e B (direita) com o mesmo comprimento; tudo que é pista fica em y = 0 (o que muda é o que está em volta).

## Regiões
| # | km | Nome | Céu | Estrada | Parada A | Parada B | Tarefa obrigatória | Perigos próprios |
|---|---|---|---|---|---|---|---|---|
| 1 | 0–10 | Bom Sossego | fim de tarde | avenida | posto | mercado + oficina | 20 L de diesel | rajada, raio, granizo, carro, vaca, apagão |
| 2 | 10–25 | Vale do Sossego | pôr do sol | asfalto rural / terra | fazenda | cooperativa (silos) | **água no radiador** (60 L) + diesel | boiada na pista (buzine), poeirão, raio em árvore |
| 3 | 25–40 | Mata do Jacarandá | crepúsculo | asfalto estreito com folhas | estrada fechada por árvore: motosserra da serraria | trilha dos madeireiros: chave do portão | **abrir caminho** + diesel | árvore caindo, deslizamento, incêndio |
| 4 | 40–55 | Porto das Águas | noite, água parada | elevado sobre a cidade alagada | hospital | escola-abrigo | **remédios** (3 caixas) + diesel | enchente, ponte cedendo, poste na água |
| 5 | 55–70 | Rodovia do Sertão | noite | pista dupla quebrada | oficina da estrada | shopping (desvio com mais itens) | **alternador** (3 peças) + diesel | pista cedendo, carreta tombada, tornado menor |
| 6 | 70–85 | Base do Cerrado | noite com lua | concreto | base militar | aeroporto | **abrir o portão** (2 fusíveis) + diesel | avião arrastado, incêndio, granizo |
| 7 | 85–95 | Planície dos Raios | só relâmpago | asfalto reto | estação de rádio | — | **avisar o abrigo** (alinhar a antena) | raios, apagão, dois tornados menores |
| 8 | 95–100 | Última descida | primeira luz do dia | serra | — | posto da serra (segundo grupo, final secreto) | correr | tudo |

## Paradas e tarefas
Tarefa obrigatória aparece antes de chegar e some assim que a ação termina. Cada parada também precisa deixar diesel até a próxima. Tarefa especial = passos com pontos de uso; quem é da profissão certa faz mais rápido; sozinho tudo encurta. Itens de carregar: galão, balde d'água, motosserra, caixa de remédio, alternador, fusível.

## Devorador
Velocidade por quilômetro dele: 14 → 16,5 → 20 (região 1), depois 21, 22, 23, 24, 25, 26, 28. Na `longa` a distância máxima antes de ele apertar o passo é 3000 (na `curta`, 1900): dá 115–145 s de parada para quem dirigiu bem.

## Sistemas novos
- **Sobreviventes** (~10, cada um com história curta, lugar que ocupa, consumo, dom e às vezes segredo): cachorro caramelo (avisa perigo antes), cozinheira, enfermeira, mecânico, radioamador (peça de rádio), menino e avó, soldado que mente, vendedor que furta. Pistas e escolha: acolher, revistar, deixar no próximo ponto.
- **Melhorias do ônibus** (11, cada uma visível e com troca de espaço): blindagem, pneus reforçados, tanque extra, motor, para-brisa, radar, gerador, beliches, cozinha, enfermaria, âncora. Feitas com sucata e peças na bancada, com o ônibus parado. 4 vagas dentro, 3 no teto, 2 na frente/baixo.
- **Finais**: bom, só o ônibus, só a pé, último da fila, secreto (3 peças de rádio → segundo grupo no posto da serra).
- **Lobby**: destino, grupo público ou só amigos (servidor reservado), garagem (pinturas e buzinas compradas com XP, nada de vantagem), missões e conquistas.

## Ordem de trabalho
1. Motor para várias regiões + destinos + túnel de passagem (testes da região 1 intactos).
2. Região 2 completa → entrega km 25. 3. Sobreviventes e melhorias. 4. Regiões 3 e 4 → entrega km 55. 5. Regiões 5 e 6 → entrega km 85. 6. Regiões 7 e 8, finais → km 100. 7. Lobby, garagem, missões, conquistas, revisão geral.
