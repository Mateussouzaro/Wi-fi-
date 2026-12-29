# Porto Solaris: contexto do projeto

Resumo curto e atualizado. Detalhes de cada sistema ficam no `LEIA-ME.md`.

## Resumo

- Jogo de carros e encontro no Roblox ("🚗 Porto Solaris: Carros e Encontro"), feito a partir do zip do dono.
- Lugar **91632191355714**, universo **10777067411**.
- **Nunca mexer no universo 10777060687** (o outro Porto Solaris, pasta `roblox-porto-solaris/`).
- Última versão publicada: **41** (BUG-DIRECAO-4: servo da direção na escala da massa do carro, CarBuilder.DIRECAO — 1e7 numa manga de 0,15 fazia a roda passar de ±45°, tremer e o carro rodar sozinho; a 40 BUG-DIRECAO-3: atrito traseiro preso ao de fábrica sem DRIFT + diagnóstico do dono, Controles.DIAG; a 39 correções de direção e bugs, BUGS-V39; a 38 o botão ENTRAR/SAIR do carro, BOTAO-ENTRAR; a 37 o streaming da v34 de volta, BUG-DIRECAO; a 36 trouxe a loja Robux completa, 11 itens à venda).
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
- Otimização celular e console (v35, não publicada): níveis de gráficos, controle no carro e no Diário, TV, HUD a 10 Hz, mapa mais leve no build.
- Ícone e miniaturas: `marketing/icone.py` e `marketing/enviar_capa.py`.
- Loja Robux pronta no código (etapas 2-4: peças exclusivas, dinheiro em dobro, ProcessReceipt, tag VIP, neon arco-íris, página Loja VIP). Versão 36 publicada em 7 dez 2026; os 11 itens estão à venda.

## Decisões

- "Robux" se escreve com a palavra ou o ícone do Robux (U+E002); nunca "R$".
- Não destrutivo: esconder em vez de apagar.
- Publicar primeiro como `Saved`, depois como `Published`.
- Gráficos: níveis `auto`/`alto`/`medio`/`baixo` (`prefs.graficos`; `auto` pelo aparelho), opção no Diário "Gráficos".
- Otimização que mexe no mapa inteiro exige capturas de tela de antes e depois antes de publicar.
- Números de jogabilidade ficam em módulos de dados (ex.: `Shared/Controles.luau`), com contas em funções puras testadas.

## Pendências

- Versão 40 publicada em 7 dez 2026 (BUG-DIRECAO-3): a física que o DriveController escreve sem DRIFT é a mesma da v33; a traseira agora volta/fica no atrito de fábrica (atributo AtritoRoda) e o dono vê um diagnóstico (Controles.DIAG) no canto de cima à esquerda dirigindo. Pedir ao dono foto do diagnóstico quando o carro virar sozinho; desligar com DIAG.ATIVO = false.
- Versão 39 publicada em 7 dez 2026 (correções de direção e bugs). Confirmar no celular que o carro não vira mais
  sozinho; se ainda virar, gravar um vídeo com os botões visíveis.
- Versão 36 (loja Robux completa) publicada em 7 dez 2026, com o "Pode" do dono; os 11 itens postos à venda com
  `python3 -I tools/criar_robux.py <ícones> --criar` (8 passes, 3 produtos, nada criado).
- Passe VIP: as pinturas cromo e ouro ainda não foram feitas.
- A proteção contra recibos simultâneos (ProcessReceipt) não tem teste.

- Versão 35 (otimização celular e console) publicada em 7 dez 2026, com o "Pode" do dono.
- Versão 38 publicada em 7 dez 2026: botão grande ENTRAR/SAIR (DriveHUD, à esquerda do DRIFT; E/X a pé; servidor
  `EntrarCarro.luau` confere dono, distância e banco livre pelo CarAction "Enter"; SAIR pequeno escondido; números em
  `Controles.ENTRAR`).
- Versão 37 publicada em 7 dez 2026: streaming de volta ao da v34 (raio 300/1024, StreamOutBehavior e
  ModelStreamingBehavior no padrão), teste A/B do BUG-DIRECAO; a física do carro montado é igual à da v34.
- Confirmar no celular que o carro voltou a responder aos botões (acelerar, ré, direção).
- Diário: linhas empilhadas ficam abaixo de 44 pt em celulares baixos.
- Esconder carros da exposição pela distância ficou de fora (risco com o streaming).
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
