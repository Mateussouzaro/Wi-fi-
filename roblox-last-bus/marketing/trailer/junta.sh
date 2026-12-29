#!/bin/bash
# junta.sh SAIDA.mp4 [--falta]: monta os quadros em partes de ~1,5 s ao mesmo tempo, cola e põe a trilha (1080x1920, H.264, AAC).
# --falta aproveita as partes já montadas; SALTA=858:924 adianta tudo menos esse trecho (ainda filmando) e para antes de colar.   Story: LASTBUS-TRAILER
set -e
A="$(cd "$(dirname "$0")" && pwd)"; cd "$A"; P="$ESTUDIO/partes"; mkdir -p "$P"; rm -f "$P"/tmp_*
[ "$2" = "--falta" ] || [ -n "$SALTA" ] || rm -f "$P"/*
FIM=$(python3 -c "from edl import FIM; print(FIM)")
python3 -c "
import os
from edl import CORTES, FIM
c = [a for a, *_ in CORTES] + [FIM]; m = 14; o = []
for a, b in zip(c, c[1:]):
    n = max(1, round((b - a) / 36)); o += [(a + (b - a) * i // n, a + (b - a) * (i + 1) // n) for i in range(n)]
s = os.environ.get('SALTA')
if s: x, y = map(int, s.split(':')); o = [q for q in o if q[1] <= x or q[0] >= y]
print('\n'.join('%d %d' % x for x in o))" | OMP_NUM_THREADS=1 xargs -P "${JUNTOS:-4}" -L 1 bash -c 'n=$(printf %05d $1).mp4; [ -s "$ESTUDIO/partes/$n" ] || { nice -n 4 python3 monta.py parte $1 $2 "$ESTUDIO/partes/tmp_$n" && mv "$ESTUDIO/partes/tmp_$n" "$ESTUDIO/partes/$n"; }' _
[ -z "$SALTA" ] || exit 0
ls "$P"/*.mp4 | sort | sed "s/^/file '/;s/$/'/" > "$P/lista.txt"
ffmpeg -y -loglevel error -f concat -safe 0 -i "$P/lista.txt" -i "$ESTUDIO/som/trilha.wav" -map 0:v -map 1:a -c:v libx264 -preset slow -crf 19 -maxrate 14M -bufsize 28M -profile:v high -level 4.2 -pix_fmt yuv420p \
  -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -c:a aac -b:a 256k -ar 48000 -t "$(python3 -c "print($FIM/24)")" -movflags +faststart "$1"
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames,duration -of csv=p=0 "$1"
