# Plano visual — Chute e Rouba: Craques Brainrot

Objetivo do dono: transformar o jogo num **simulador Roblox de futebol e brainrot com aparência profissional**,
usando o **Bloxstack**, **sem apagar nem substituir** o que já funciona.

Escrito em 1 dez 2026, a partir da análise do código, das imagens em `production/qa/evidence/` e do histórico
(`PLANO.md`). Ponto de partida: versão 11 publicada no Roblox, commit `760f27a`.

## Regras do dono (valem para toda sessão)

- Responder **em português** (inclusive as mensagens curtas de andamento). O dono joga e acompanha **pelo celular Android**, não tem PC.
- **Não excluir objetos, não substituir scripts, nada destrutivo sem autorização.** Toda melhoria entra *por cima*:
  peças antigas, quando trocadas, ficam **escondidas e guardadas** (nunca apagadas) e voltam se o novo falhar.
- Trabalhar em etapas, testar cada uma antes de seguir, nunca tirar o que já funciona.
- Depois de cada etapa: publicar no Roblox (Saved, depois Published), commit + push.
- **Autorizado em 1 dez 2026: Fases 1, 2, 3 e 4.** Os itens marcados 🔐 abaixo ainda precisam de um "sim" do dono,
  item por item, na hora de fazer.
- Não mexer no MT_CITY / Magic Era (universo 7123596760) nem no Porto Solaris (10777060687).
- Nada de jogadores reais, escudos de times, marcas reais nem logotipos em imagens e modelos.
- Nunca pedir chave de API no chat, nunca usar cookie .ROBLOSECURITY, nunca mandar dados pessoais do dono para fora.

## Como o projeto funciona (ler antes de mexer)

- O jogo inteiro é **gerado por código**: `src/Craques.lua` (dados + modelos dos craques, ReplicatedStorage),
  `src/Server.lua` (mapa e regras), `src/Client.lua` (interface, câmera, efeitos), `src/AudioIds.lua` (sons).
  `python3 build.py` monta `place.rbxlx`, que é publicado pela Open Cloud:
  `POST https://apis.roblox.com/universes/v1/10776836403/places/97293088316275/versions?versionType=Saved|Published`
  (a chave é injetada pelo proxy do ambiente; também injeta a do ElevenLabs).
- ⚠️ **Mexer direto no Roblox Studio (inclusive no Studio do Bloxstack) é perdido na próxima publicação pelo código.**
  O Bloxstack entra como **fábrica de modelos 3D (Blender) e lugar de teste/fotos reais**, não como editor do jogo.
  Modelos novos entram assim: exportar GLB/FBX → enviar como asset **Model** pela Open Cloud
  (`POST https://apis.roblox.com/assets/v1/assets`, dono userId 7901217110) → o servidor carrega pelo id
  (`InsertService:LoadAsset`) e posiciona. Já funcionou no Magic Era (caveira do Vale do Crânio: ver
  `../roblox-magic-era/tools/upload_modelo.py` só para consulta — o MT_CITY não deve ser alterado).
- Imagens (ícones, texturas de interface): asset **Image** pela mesma rota. Para ícone/miniaturas do jogo use
  `creationContext.assetPrivacy = "OpenUse"` e `PATCH assets/v1/assets/97293088316275?updateMask=icon,previews`.
- Nome/descrição: `PATCH cloud/v2/universes/10776836403/places/97293088316275?updateMask=displayName,description`.

### Preparar uma sessão nova

1. O trabalho está no ramo **`ccr-95230c41-9dxmhm`** (o ramo padrão do repositório ainda não tem o jogo):
   `git fetch origin ccr-95230c41-9dxmhm` e partir dele (merge no ramo da sessão).
2. Testes (simulador do Roblox em Lua): `mkdir -p /tmp/luacheck && cd /tmp/luacheck && npm install fengari`;
   depois, em `roblox-fazenda-amiga/tests`: `node run_t.js test_server.lua` e `node run_t.js test_client.lua`
   (os dois têm de terminar em `ALL OK`).
3. Fotos de prova: `npm install three` (copiar `three.module.js` para `tests/`, está no .gitignore);
   mapa 3D: `node run_t.js dump_mapa.lua` → `idols_parts.json` → `node shoot.js '{...}' ../production/qa/evidence`;
   telas: `node run_t.js shots.lua > x.txt` → `node gui_render.js x.txt ../production/qa/evidence <fundo.png>`.
   As fotos são de um simulador: a conferência final deve ser no Roblox Studio real (Bloxstack, Fase 5).

## Bloxstack

- Conector **Bloxstack** já conectado na conta do dono (claude.ai) e `bloxstack.app` liberado na rede do ambiente.
  Guia: https://bloxstack.app/start.md — começar com `get_studio` e `get_started`; abrir uma conversa visível com
  `start_thread` (passar o id em `thread` em cada chamada) e fechar com `end_thread` + resumo.
- Contas novas: **até 2 horas grátis de Studio** (1 hora ao abrir o studio, `claim_free_hour`; +15 min ao verificar o
  e-mail; +15 min ao ligar o jogo). **Só um "sim" do dono é autorização** para gravar algo
  (e-mail, perfil, ligar o jogo, posts). Nunca inventar e-mail ou dados de perfil: perguntar.
- Ligar o jogo: `link_experience` com o universo **10776836403** (só depois do sim).
- Gastar as horas **só no que só o Bloxstack faz**: modelos no Blender e fotos/medidas no Roblox Studio real.
  Iluminação, interface e todo o código são feitos sem gastar horas.
- Alternativas se as horas acabarem: skill `meshy-3d-agent` (modelos 3D) e ForgeGUI (imagens de interface).

## Análise: o que está fraco hoje

**Mapa** — 3.121 peças, só blocos/bolas/cilindros, nenhum MeshPart, nenhuma textura.
- Estádio solto num chão verde infinito: sem cidade, árvores, muro, céu personalizado.
- Arquibancadas = 1.600 peças (metade do mapa), torcedores de bloco, sem cobertura nem estrutura.
- Bases parecem caixas de concreto; pedestais discos lisos; neon demais (220 peças só nas bases).
- Pista do chute: zonas planas com enfeites repetidos; vulcão de cilindros empilhados ("bolo");
  paredes laterais cinza lisas. A placa "CAMPO DO CHUTE" tapa a visão de quem chega no pênalti.
- Luz: `Technology = ShadowMap`, céu padrão.

**Craques** — feitos de formas básicas, rostos de discos planos; raridades altas quase não se destacam.

**Interface** — ícones são emojis (mudam de celular para celular); sem tela de carregamento nem logo no jogo;
texto pequeno nas Melhorias; avisos no meio da tela; barra de força simples; 3 fontes misturadas
(FredokaOne, GothamBold, GothamBlack).

**Código e organização** — 3 arquivos grandes (Server 1.276, Client 1.521, Craques 792 linhas); nomes que sobraram
de outro jogo (script `RoubeAIdol`, "idols"); salvamento com `GetAsync/SetAsync` (pode perder progresso numa troca
rápida de servidor).

## Plano por fases

✅ só acrescenta · 🔐 precisa do "sim" do dono item por item

**Fase 0 — preparação**
- ✅ Ponto de restauração: versão 11 no Roblox + commit `760f27a` no Git (o GitHub daqui não aceita tags).
- ✅ Bloxstack: `get_started`, hora grátis (com sim), ligar o jogo (com sim).

**Fase 1 — luz e céu** (autorizada)
- ✅ `Technology = Future`, céu de estádio personalizado, correção de cor, névoa que esconde o horizonte vazio.
- ✅ Na Final do Campeonato: fim de tarde com refletores acesos.

**Fase 2 — mapa** (autorizada)
- ✅ Estádio com estrutura: cobertura nas arquibancadas, placas de propaganda com marcas inventadas, telão,
  bandeiras de escanteio, gols com rede, bancos.
- ✅ Lado de fora: muro, árvores, prédios ao fundo.
- ✅ Pista: enfeites 3D do Blender por zona (coqueiros, pinheiros, dunas, gelo, vulcão com lava brilhando).
- ✅ Bases com cara de vestiário: faixas, luzes, pedestais com anel na cor da raridade.
- 🔐 Esconder (sem apagar) peças antigas substituídas pelas novas (ex.: vulcão de cilindros).
- 🔐 Diminuir os torcedores de bloco (metade das peças) para rodar melhor no celular.
- 🔐 Mudar a placa "CAMPO DO CHUTE" de lugar.

**Fase 3 — craques** (autorizada)
- ✅ Efeitos por raridade: brilho no pedestal, faíscas do Lendário para cima, mutações Ouro/Diamante/Arco-íris mais bonitas.
- 🔐 Modelos 3D de verdade (Blender): primeiro **3 craques de teste** para o dono aprovar o estilo, depois os 23.
  O craque de blocos fica guardado como reserva se o modelo não carregar.

**Fase 4 — interface** (autorizada)
- ✅ Logo e tela de carregamento; ícones desenhados no lugar dos emojis; barra de força em forma de medidor;
  textos maiores nas Melhorias; avisos no canto; uma fonte só; botão de música liga/desliga.

**Fase 5 — conferência no Roblox de verdade**
- ✅ Roblox Studio do Bloxstack: fotos reais em tela de celular e medida de desempenho.

**Opcional (não é visual)**
- 🔐 Dividir os scripts grandes em módulos e trocar os nomes antigos (mesmo funcionamento, conferido pelos testes).
- 🔐 Salvamento mais seguro (`UpdateAsync` com novas tentativas).

## IDs úteis

- Universo 10776836403, lugar raiz 97293088316275, dono userId 7901217110.
- Ícone 87021003908289; miniaturas 102335002969841 (PERFEITO!) e 104003509704519 (ROUBE). Antigos da fazenda:
  ícone 100532522494600, miniatura 93485987028858.
- Sons e música: `data/audios.json` → `src/AudioIds.lua` (`tools/gerar_audio.py`).
- Kit de botões estilo desenho: `UIMG` em `src/Client.lua` (imagens do dono, user 7901217110).

## Andamento

- **Craques em 3D (Fase 3), v12 (1 dez 2026):** o 3D é esculpido por código e sai grátis (o ForgeGUI pede
  plano pago; o Tripo está com 0 créditos de API). Ferramentas:
  `tools/sdf3d.py` + `tools/gen_craque.py <saida> <id>` (esculpe em peças: Corpo, BracoE/D, PernaE/D, Bola)
  → `tools/enviar_craque3d.py <saida> <id>` (envia o modelo e as texturas, grava `data/modelos3d.json` e
  `src/Modelos3D.lua`). Prévia: `tests/glb/`. Feito: **banana**. Próximos: os outros 22, um por vez.
- No jogo: o servidor carrega o modelo (`InsertService:LoadAsset`), `Craques.preparar3D` confere peças, giro
  (o importador pode virar o modelo) e escala, e guarda o molde em `ReplicatedStorage.Craques3D`;
  `Craques.construir` monta o craque com as peças 3D e juntas Motor6D (as animações continuam). Sem molde
  (ainda carregando, ou recusado) o craque é montado em blocos, como antes: os blocos ficam como reserva.
- A camisa do modelo é transparente na textura: a cor da peça aparece por baixo, então as mutações
  (Ouro, Diamante, Arco-íris) continuam pintando a camisa.
- Para conferir o modelo importado: `thumbnails.roblox.com` e `tr.rbxcdn.com` liberados no ambiente.
