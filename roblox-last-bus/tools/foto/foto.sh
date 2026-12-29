#!/usr/bin/env bash
# Fotos do LAST BUS tiradas pelo motor do Roblox, a partir do jogo rodando no simulador (Story: LASTBUS-FOTO).
#   foto.sh despeja [jogo|passeio|devorador|terminal|roca|gente]   grava as cenas em $FOTO_TRAB/cenas (tudo, em paralelo, se não disser qual)
#   foto.sh tira cena...                        manda as cenas e baixa c-<cena>.png (MAX=peças, OPC="--longe 2600" passam para cena.py)
#   foto.sh folha saida.jpg colunas cena...     junta as fotos numa folha
#   foto.sh avesso [regex das cenas]            faces do avesso que o jogador veria (precisa de BLENDER=caminho do blender)
cd "$(dirname "$0")/../.." || exit 1
export FOTO_TRAB="${FOTO_TRAB:-/tmp/lastbus_foto}"; mkdir -p "$FOTO_TRAB/cenas"; F=tools/foto; oque=$1; shift
roda() { for p in "$LUA_PY" /tmp/claude-0/s/*/scratchpad/lua53/bin/python python3; do [[ -n "$p" && -x "$(command -v "$p")" ]] && "$p" -c 'import lupa' 2>/dev/null && { timeout 170 "$p" tests/run_t.py "$@" 2>&1 | grep -E "^cena|ERROR|rror" ; return; }; done; echo "falta o pacote lupa"; }
case $oque in
despeja)
  bash tests/converter.sh || exit 1; C=$FOTO_TRAB/cenas
  [[ -z $1 || $1 == jogo ]] && roda $F/cenas.lua "$C" >"$FOTO_TRAB/d1.txt" &
  [[ -z $1 || $1 == passeio ]] && split -n l/2 $F/pontos.txt "$FOTO_TRAB/pontos_" && for l in "$FOTO_TRAB"/pontos_a?; do roda $F/passeio.lua "$C" "$l" >"$l.log" & done
  [[ -z $1 || $1 == devorador ]] && roda $F/devorador.lua "$C" >"$FOTO_TRAB/d2.txt" &
  [[ -z $1 || $1 == terminal ]] && roda $F/terminal.lua "$C" >"$FOTO_TRAB/d3.txt" &
  [[ -z $1 || $1 == roca ]] && for l in 1 2; do roda $F/roca.lua "$C" $l >"$FOTO_TRAB/d$((l + 3)).txt" & done
  [[ -z $1 || $1 == gente ]] && for l in 1 2; do roda $F/gente.lua "$C" $l >"$FOTO_TRAB/d$((l + 5)).txt" & done
  wait; cat "$FOTO_TRAB"/d?.txt "$FOTO_TRAB"/pontos_a?.log 2>/dev/null | grep -v "^cena"; ls "$C" | wc -l ;;
tira)
  python3 -I $F/cena.py "$(ls "$FOTO_TRAB"/cenas/*.txt | head -1)" "$FOTO_TRAB/x.rbxmx" --max 1 >/dev/null   # refaz o molde do kit uma vez só
  for c in "$@"; do ( python3 -I $F/cena.py "$FOTO_TRAB/cenas/toque-$c.txt" "$FOTO_TRAB/c-$c.rbxmx" --max "${MAX:-2600}" $OPC && bash $F/manda.sh "$FOTO_TRAB/c-$c.rbxmx" "foto teste $c" "$FOTO_TRAB/c-$c.png" ) & done; wait ;;
folha) s=$1; n=$2; shift 2; python3 -I $F/folha.py "$s" "$n" $(for c in "$@"; do echo "$FOTO_TRAB/c-$c.png"; done) ;;
avesso)
  ls "$FOTO_TRAB"/cenas/*.txt | grep -E "${1:-.}" | grep -vE "toque-(v[0-9]|w[0-9])" >"$FOTO_TRAB/av.txt"
  for i in 0 1 2 3; do awk "NR%4==$i" "$FOTO_TRAB/av.txt" | xargs -r timeout 170 "${BLENDER:-blender}" -b --python tools/modelagem/avesso.py -- --cena >"$FOTO_TRAB/av$i.txt" 2>&1 & done; wait
  grep -h "Error" "$FOTO_TRAB"/av?.txt | head
  grep -h "^AVESSO" "$FOTO_TRAB"/av?.txt | sed 's/ raios.*perto a / /; s/; em / /' | awk '{k=$2" "$3; n[k]+=$4; if(!(k in d)||$5<d[k]) d[k]=$5; o[k]=o[k]" "$6} END{for(k in n) printf "%6d %6.1f %s |%s\n",n[k],d[k],k,o[k]}' | sort -rn | cut -c1-150 ;;
*) sed -n 2,6p "$0" ;;
esac
