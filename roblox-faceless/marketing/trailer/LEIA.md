# Trailer do FACELESS (vertical 1080x1920, 24 q/s, 40,3 s)

Cinemática para redes sociais, feita com o hotel e o monstro do jogo. Os três personagens principais são os avatares dos dois
donos e de um amigo, esculpidos a partir de fotos mandadas pelo dono; todos usam o mesmo corpo, cada um com a sua roupa. **Não serve para a página do Roblox**: lá só entra
gravação de jogo de verdade (https://create.roblox.com/docs/production/publishing/thumbnails).

Pasta de trabalho: `ESTUDIO` (padrão `/tmp/estudio`), com `trailer/` (estes arquivos) e `lugar2/d.txt`
(`node tests/run_t.js tools/modelagem/foto_lugar.lua`).

1. `poses.sh`: poses do monstro, tiradas da animação do jogo (`AnimMonstro`).
   `avatar/`: `roupas.py` (roupa tirada da foto do avatar), `rostos.py` (rostos e cabelos), `peixe.py` (o terceiro
   principal: cabelo prateado e camiseta do gato com peixe), `amigos.py` (os figurantes), `ver3d.py` (conferência). As fotos e texturas dos avatares **não** vão para o Git. `avatares.py` monta os personagens.
2. `passes.py -- fila.txt [h]` (Blender 4.5): cenários com luzes separadas e quadros em que ele se mexe. `h` = deitado.
3. `edl.py`: a linha do tempo. `trilha.py`: som, todo sintetizado (os sons do catálogo da Roblox não podem sair dela).
4. `fecha.sh v|h`: junta tudo com `monta.py` (câmera, luz piscando, cor, letreiros) e grava o vídeo.
5. `capa_video.py`: imagens de capa (a do monstro e a dos três principais fugindo).

Letreiros na área que TikTok, Reels e Shorts não cobrem. Story: FACELESS-TRAILER
