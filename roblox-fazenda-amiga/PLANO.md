# Fazenda Amiga → "Chute e Rouba: Craques Brainrot"

- Experiência: "Fazenda Amiga: Vila & Clãs" — universe 10776836403, root place 97293088316275 (dono: o mesmo usuário).
- Publicar: `python3 build.py` e POST `https://apis.roblox.com/universes/v1/10776836403/places/97293088316275/versions?versionType=Saved|Published`
  (a chave da API tem universe-places:write só para esta experiência; o MT_CITY/Magic Era não é mais alterado).
- v5 (1 dez 2026): mapa antigo removido a pedido do dono; ficou um campo de grama, a plataforma de chegada e uma placa
  "Um jogo novo está chegando". O jogo novo ainda será definido pelo dono.
- v6 (1 dez 2026): **Chute e Rouba: Craques Brainrot** — rouba-brainrot misturado com futebol.
  - 23 craques originais (nomes inventados, nenhum jogador real), 7 raridades, mutações Ouro/Diamante/Arco-íris.
  - Estádio: túnel dos craques, passarela, 8 bases com troféu, arquibancadas com torcida, refletores.
  - Campo do Chute: barra de força (PERFEITO/ÓTIMO/BOM/FRACO), pista de 1250 m com 6 zonas
    (Várzea 1x, Praia 1.5x, Floresta 2.5x, Neve 4x, Deserto 6x, Vulcão 10x de sorte); o craque achado vai para a base.
  - Melhorias: velocidade, força do chute, sorte. Cartão Vermelho (atordoa ladrões). Renascer. Final do Campeonato.
  - Interface no estilo desenho (botões inclinados com brilho), testada em tela de celular deitado (800 × 360).
- Testes: `cd tests && node run_t.js test_server.lua` / `test_client.lua` (precisam de fengari em /tmp/luacheck).
  Provas visuais: `dump_mapa.lua` + `shoot.js` (mapa 3D), `shots.lua` + `gui_render.js` (telas) → `production/qa/evidence/`.
- Nome e descrição trocados pela Open Cloud (PATCH do lugar raiz, `updateMask=displayName,description`):
  "Chute e Rouba: Craques Brainrot ⚽" — o nome da experiência acompanha o do lugar raiz.
- v7 (1 dez 2026): **Missões diárias** — 3 por dia (iguais para todos, viram à meia-noite de Brasília): chutar, PERFEITO,
  chegar numa zona, comprar, roubar, coletar, achar raridade. Prêmio = (250 + renda × 120) × peso da missão.
  As 3 pegas → 🍀 sorte 2x no chute por 10 min. Botão 📋 Missões com "!" vermelho quando há prêmio; botões laterais em 3 × 2.
- v8 (1 dez 2026): **Sons e música** — 10 efeitos (chute, voo da bola, torcida, apito, PERFEITO, moedas, sirene de roubo,
  missão, compra, cartão) e a música "mus_estadio" (samba-funk, 60 s em loop), feitos no ElevenLabs por
  `tools/gerar_audio.py` e enviados como Audio do dono (ids em `data/audios.json` → `src/AudioIds.lua`).
  Sem id, o jogo usa um som do próprio Roblox.
- v9 (1 dez 2026): **Pernas e braços animados** — quadris e ombros viram juntas Motor6D (`articular` em Craques.construir);
  `Craques.animarMembros` balança as pernas e os braços: andando na passarela e indo para a base (um passo por pulo),
  passinho de dança na base, e esperneando quando um ladrão carrega o craque. 22 dos 23 craques têm membros.
- v10 (1 dez 2026): **Efeitos visuais** — anel de luz no chute, câmera treme no PERFEITO, flash da cor de cada zona nova,
  coluna de luz da cor da raridade quando cai um Épico ou melhor, chuva de moedas ao coletar, bordas da tela pulsando
  em vermelho quando estão roubando (vinheta: tela toda vermelha sobre a grama ficava marrom).
  Efeitos curtos rodam pelo laço de quadros (`efeito(dur, passo, fim)`), então somem na hora certa.
  Todos os sons já foram aprovados pela moderação do Roblox.
- Capa (1 dez 2026): ícone e 2 miniaturas feitos pelo dono no ChatGPT, enviados como Image "Open Use" e ligados ao lugar raiz
  com `PATCH assets/v1/assets/97293088316275?updateMask=icon,previews` (permissão asset:write, a que a chave já tem).
  Ícone 87021003908289; miniaturas 102335002969841 (PERFEITO!, logotipos de marca apagados) e 104003509704519 (ROUBE).
  Antes: ícone 100532522494600 e miniatura 93485987028858 (os da fazenda), para desfazer se precisar.
- v11 (1 dez 2026): **Animação de chute do personagem** — ao começar a barra o avatar fica atrás da bola, virado para a pista,
  parado; ao parar, a câmera mostra de lado: perna direita para trás com o joelho dobrado (0,22 s), chute (0,30 s: a bola sai
  nesse instante), braços ao contrário e corpo inclinando. Feito nas juntas do próprio avatar (C0 dos Motor6D, R15 ou R6),
  por cima das animações do Roblox; o servidor avisa todos (RemoteEvent ChuteAnim) e cada um anima o chute dos outros.
  A bola fixa da marca some enquanto a chutada voa (antes ficavam duas bolas na tela).
