# Roube um Carro

Jogo Roblox (pt-BR, celular primeiro): compre carros na esteira da avenida, colecione os 36 carros em 8 raridades
(Comum a Edição Limitada), receba renda da garagem e roube os carros das outras 7 garagens. Tranque o portão, faça
upgrades e aproveite os eventos. Universo 10781707792, lugar 111847059153946, **versão publicada 6** (2026-12-08):
https://www.roblox.com/games/111847059153946

## Como jogar

- Compre um carro na esteira (botão/prompt "Comprar"); ele vai para uma vaga da sua garagem e rende dinheiro por segundo.
- Entre na garagem de outro jogador, segure o prompt num carro e leve-o até a sua garagem para roubá-lo.
- Trave o portão para se proteger por um tempo; compre upgrades (vagas, portão, decoração) na loja.
- Eventos mudam as chances de raridade; os Secretos ficam na Área Secreta.

## Como montar e testar

Requisitos: Python 3, Node, fengari em `/tmp/luacheck` (`npm i --prefix /tmp/luacheck fengari`).

```
python3 build.py                  # gera Shared/Ids.luau, place.rbxlx (versionado) e place.rbxl (ignorado; é o publicado)
bash tests/run_all.sh             # testes offline (Lua + rbxmock)
python3 -I tests/test_lugar.py    # confere o place.rbxl (tamanho, Future, streaming, scripts == src/, 36 carros, 9 malhas)
```

## Como publicar (só este universo/lugar; a chave vem do proxy)

```
python3 tools/publicar.py --saved                                      # versão Saved
python3 tools/testar_no_roblox.py 10781707792 111847059153946 <versão>  # smoke no servidor real (Luau Execution)
python3 tools/publicar.py --published                                  # versão Published (jogadores)
python3 tools/publicar.py --renomear                                   # nome "Roube um Carro" + descrição pt-BR
```

`tools/publicar.py` recusa qualquer par universo/lugar diferente de 10781707792 / 111847059153946. Nunca commitar
`place.rbxl`. IDs externos só em `config/ids.json`.
