# Porto Solaris: contexto do projeto

Resumo curto e atualizado. Detalhes de cada sistema ficam no `LEIA-ME.md`.

## Resumo

- Jogo de carros e encontro no Roblox ("🚗 Porto Solaris: Carros e Encontro"), feito a partir do zip do dono.
- Lugar **91632191355714**, universo **10777067411**.
- **Nunca mexer no universo 10777060687** (o outro Porto Solaris, pasta `roblox-porto-solaris/`).
- Última versão publicada: **34** (controles na tela e DRIFT).
- `src/` é o código do jogo; `python3 build.py` gera `place.rbxlx` (sem mapa) e `place.rbxl` (com a Clearview City,
  26 MB, fora do Git).

## Sistemas implementados

- Mapa Clearview City (v30), sem scripts, peças ancoradas, streaming ligado.
- 13 carros do pacote (v26), com o Encontro e a exposição.
- Diário de Bordo: menu em forma de livro (v26).
- Oficina de peças (v28): loja de peças, save e peças montadas nos carros.
- Seu Personagem (v29): catálogo, R15/R6, cabeça dinâmica (rosto na v31).
- Loja com Robux, etapa 1 (v32): Edições VIP e Vitrine VIP com 3 carros VIP.
- Efeitos de drift e turbo (v33): fumaça, marcas de pneu, chamas no escape.
- Controles na tela e DRIFT (v34): botões de toque, DRIFT no Espaço/B, opção "Botões / Joystick" no Diário.
- Ícone e miniaturas: `marketing/icone.py` e `marketing/enviar_capa.py`.

## Decisões

- "Robux" se escreve com a palavra ou o ícone do Robux (U+E002); nunca "R$".
- Não destrutivo: esconder em vez de apagar.
- Publicar primeiro como `Saved`, depois como `Published`.
- Gráficos: nível automático mais a opção no Diário "Gráficos: Automático/Alto/Médio/Baixo".
- Otimização que mexe no mapa inteiro exige capturas de tela de antes e depois antes de publicar.
- Números de jogabilidade ficam em módulos de dados (ex.: `Shared/Controles.luau`), com contas em funções puras testadas.

## Pendências

- Otimização em andamento, nos ramos `otim-a` a `otim-d`:
  - A: mapa e iluminação na hora do build.
  - B: nível de gráficos.
  - C: rede, HUD e controle (gamepad).
  - D: Diário com controle e TV.
- Loja com Robux, etapas 2 a 4: bloqueadas. A chave da API precisa das permissões de game pass e developer
  product no universo 10777067411.
- Teste num servidor real (`tools/testar_no_roblox.py`) ainda não rodou: precisa de
  **luau-execution-sessions: write** na chave da Open Cloud.

## Como testar e publicar

```
python3 -I tests/luau2lua.py src tests/_lua && python3 -I tests/fixture_carros.py
node tests/run_t.js tests/test_carros.lua      # também: test_oficina, test_personagem, test_livro,
                                               # test_robux, test_efeitos, test_controles
python3 build.py && python3 -I tests/test_lugar.py   # confere o place.rbxl que vai ser publicado
python3 tools/testar_no_roblox.py 10777067411 91632191355714 <versão>
```

- Publicar `place.rbxl` pela Open Cloud (`Content-Type: application/octet-stream`): `versionType=Saved`, depois
  `versionType=Published`.
- Imagens de evidência em `production/qa/evidence/porto-*.png` (renderizadas por `tests/render_*.js`).
