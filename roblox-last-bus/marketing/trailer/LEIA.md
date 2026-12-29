# Trailer do LAST BUS (vertical, 1080x1920, 44,5 s)

Cinemática feita com os modelos 3D do próprio jogo (ônibus, cidade, posto, túnel, vaca) e os três amigos em R15.
Serve para TikTok, Reels, Shorts e YouTube. **A página do Roblox só aceita vídeo de jogo de verdade**, então este não vai para lá.

| Arquivo | O que faz |
|---|---|
| `avatares.py` | monta os três personagens (peças R15 + texturas do estúdio) |
| `palco.py` | cidade, ônibus, câmera, luzes, poses, destroços |
| `cenas.py` | os 14 planos; grava a cor/profundidade de cada quadro e as posições (`m*.json`) |
| `vento.c` / `vento.py` | o tornado em volume, o borrão de movimento, os quadros do meio, o brilho e a cor |
| `edl.py` | a linha do tempo: cortes, letreiros, falas e a luz de cada plano |
| `monta.py` | junta tudo: tornado, chuva, raios, letreiro de LED, legendas e cartela final |
| `som.py` | a trilha inteira, sintetizada (baião com zabumba, triângulo e sanfona + efeitos) |

## Refazer
```bash
export ESTUDIO=/pasta/de/trabalho BLENDER=/caminho/blender
bash renderiza.sh < fila.txt      # 3D (demora: cerca de 1 h 30 em 4 núcleos)
python3 som.py                    # trilha em ESTUDIO/som/trilha.wav
python3 monta.py folha teste.jpg 4 480 6 50 300 1015   # olhar alguns quadros
bash junta.sh saida.mp4
```
Prévia rápida de um plano: `blender -b --python cenas.py -- fuga pasta --tam 270x480 --am 3 --passo 12`.

## O que não está aqui (de propósito)
Fotos, texturas dos personagens, quadros e vídeos ficam só na pasta de trabalho (`ESTUDIO`), nunca no repositório.

## Licenças
- Modelos, cenas, código e música: próprios.
- Vozes: Piper `pt_BR-faber`, `pt_BR-cadu` e `pt_BR-jeff` (medium), treinadas com dados CC0.
- Letras: Bebas Neue e Oswald (SIL Open Font License).
- Nenhum som do catálogo do Roblox foi usado: eles só podem tocar dentro do Roblox.
