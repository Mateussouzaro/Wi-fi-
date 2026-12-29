#!/bin/bash
# renderiza.sh: renderização completa do trailer, em pedaços (fila.txt: plano início fim passo tamanho [--sem-m]), 4 de cada vez.
# export ESTUDIO=pasta BLENDER=caminho/blender; bash renderiza.sh < fila.txt        Pode ser interrompido: rodando de novo, só faz os quadros que faltam. Story: LASTBUS-TRAILER
set +m
A="$(cd "$(dirname "$0")" && pwd)"; R="${PASTA:-r}"; export A R
mkdir -p "$ESTUDIO/$R/log"
faz() {
  L="$ESTUDIO/$R/log/$1_$2.log"; T0=$(date +%s)
  nice -n 8 "$BLENDER" -b -t 1 --python "$A/cenas.py" -- "$1" "$ESTUDIO/$R/$1" --tam "$5" --am "${AM:-6}" --quadros "$2:$3" --passo "$4" --falta $6 > "$L" 2>&1
  echo "$(date +%H:%M:%S) $1 $2:$3 $(grep -c QUADRO "$L") quadros em $(( $(date +%s) - T0 )) s $(grep -E 'Error:|Traceback' "$L" | grep -v CUEW | tail -2 | cut -c1-200 | tr '\n' ' ')"
}
export -f faz
xargs -P "${JUNTOS:-4}" -L 1 bash -c 'faz "$@"' _
