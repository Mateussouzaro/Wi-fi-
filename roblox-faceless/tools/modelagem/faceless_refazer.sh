#!/bin/bash
# faceless_refazer.sh — rebuilds the FACELESS from nothing: sculpt, cloth, game mesh, bakes and textures.   Story: FACELESS-MONSTRO
# Usage: tools/modelagem/faceless_refazer.sh <folder> [stage ...]        no stage = all of them, in this order
#   changed a mesh   -> its stages, montagem, flor, then uv + assar + texturas (pass one atlas: uv:Casaco assar:Casaco,Metal texturas:Casaco)
#   changed the face -> flor uv:Flor carne   (the open face: five petals, thorns, ring of teeth; the skin of the head also needs uv:Cabeca assar:Cabeca texturas:Cabeca)
#   changed a colour -> escultura, roupa_alta or montagem, then texturas only (colour is looked up at the baked positions)
# CAREFUL: texturas overwrites the delivered maps in assets/exportado/texturas. To try things out: SAI=other_folder (TAM=1024 bakes faster)
# Not run here on purpose: faceless_exportar.py, faceless_furos.py (test), faceless_enviar.py, faceless_sonda.py, faceless_dados.py
set -euo pipefail
cd "$(dirname "$0")"; A=$(realpath -m "$1"); shift; mkdir -p "$A"
bl() { nice blender -b -t "${THREADS:-2}" --factory-startup --python-exit-code 3 -P "$@"; }
etapa() {
  local e=${1%%:*} v=""; [[ $1 == *:* ]] && v=${1#*:}
  case $e in
    escultura) python3 faceless_escultura.py --um-lado ${v:+--regioes=$v} --out="$A" ;;
    base) python3 faceless_base.py ${v:+--so=$v} --out="$A" ;;
    roupa_base) python3 faceless_roupa_base.py --out="$A" ;;
    roupa_sim) python3 faceless_roupa_sim.py ${v:+--so=$v} --out="$A" ;;
    roupa_alta) python3 faceless_roupa_alta.py ${v:+--so=$v} --out="$A" ;;
    baixa) bl faceless_baixa.py -- "$A" ${v:+$v} ;;
    metal) python3 faceless_metal.py --out="$A" ;;
    montagem) python3 faceless_montagem.py --out="$A"; python3 faceless_poses.py --out="$A" ;;      # twice in a full run: the 2nd sees the poses
    flor) python3 faceless_flor.py --out="$A"; python3 faceless_poses.py --out="$A" ;;      # cuts the closed face into petals; always restarts from the last montagem
    uv) bl faceless_uv.py -- "$A" ${v:+$v} ;;
    assar) for a in ${v//,/ }; do bl faceless_assar.py -- "$A" "$a" "${TAM:-2048}"; done ;;
    texturas) python3 faceless_texturas.py ${v:+--so=$v} ${SAI:+--sai="$SAI"} --out="$A" ;;
    carne) python3 faceless_carne.py ${SAI:+--sai="$SAI"} --out="$A" ;;      # paints the inside of the face: no bake, the light is in the colour
    *) echo "unknown stage $e"; exit 2 ;;
  esac
  echo "OK $1 $(date +%T)"
}
[ $# -gt 0 ] || set -- escultura base roupa_base roupa_sim roupa_alta baixa metal montagem montagem flor uv assar:Cabeca,Maos,Corpo,Calca,Casaco,Metal texturas carne
for e in "$@"; do etapa "$e"; done
