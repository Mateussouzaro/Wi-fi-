#!/bin/bash
# fecha.sh v|h [q0 q1] (JUNTA=1: só junta as partes prontas): monta as cenas em paralelo (3 por vez), junta e põe o som. Só refaz as cenas do intervalo pedido.
T=${ESTUDIO:-/tmp/estudio}/trailer; cd $T; f=$1; a=${2:-0}; b=${3:-968}; [ "$f" = h ] && k=h || k=
CORTES=(0 87 155 224 296 358 402 442 492 552 608 652 696 816 892 968); L=()
for i in $(seq 0 $((${#CORTES[@]} - 2))); do q0=${CORTES[$i]}; q1=${CORTES[$((i+1))]}; [ $q1 -gt $a ] && [ $q0 -lt $b ] && L+=("$q0 $q1"); done
[ -n "$JUNTA" ] || printf '%s\n' "${L[@]}" | OMP_NUM_THREADS=1 xargs -P 3 -L 1 nice -n 3 python3 monta.py $k
for q in "${CORTES[@]:0:${#CORTES[@]}-1}"; do printf "file '%s/partes/%s_%04d.mp4'\n" "$T" "$f" "$q"; done > partes/$f.txt
ffmpeg -y -loglevel error -f concat -safe 0 -i partes/$f.txt -i som/trilha.wav -map 0:v -map 1:a -c:v libx264 -preset slow -crf ${CRF:-19} -maxrate 16M -bufsize 32M -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -profile:v high -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart trailer_$f.mp4
ffprobe -v error -show_entries format=duration,size,bit_rate -show_entries stream=codec_name,width,height,r_frame_rate,nb_frames -of compact trailer_$f.mp4
