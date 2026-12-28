#!/usr/bin/env bash
# Testes do LAST BUS em paralelo: bash tests/run_all.sh [filtro]   (JOBS=n muda os processos; padrão 4)
# Usa LUA_PY (python com o pacote lupa; padrão: procura) ou, sem ele, node + fengari. Rode python3 build.py antes (gera Ids, KitDados...).
cd "$(dirname "$0")/.." || exit 1
[[ -n "$SEM_CONVERTER" ]] || bash tests/converter.sh || exit 1
for p in "$LUA_PY" /tmp/claude-0/s/*/scratchpad/lua53/bin/python python3; do [[ -n "$p" && -x "$(command -v "$p")" ]] && "$p" -c 'import lupa' 2>/dev/null && { export RODA="$p tests/run_t.py"; break; }; done
export RODA="${RODA:-node tests/run_t.js}"
if [[ -n "$SAIDA" ]]; then saida=$SAIDA; mkdir -p "$saida"; else saida=$(mktemp -d); trap 'rm -rf "$saida"' EXIT; fi # SAIDA=pasta guarda o que cada teste escreveu
# cada teste tem 150 s: um laço infinito aparece como falha em vez de travar tudo
ls tests/test_*.lua tests/test_*.py 2>/dev/null | { [[ -n "$1" ]] && grep -E -- "$1" || cat; } | xargs -P "${JOBS:-4}" -I{} bash -c 'case "$1" in *.py) python3 "$1";; *) timeout "${LIMITE:-150}" $RODA "$1" || { [[ $? == 124 ]] && echo "ERROR passou do tempo"; };; esac >"$2/$(basename "$1").txt" 2>&1' _ {} "$saida"
total=0; falhas=0; ruins=()
for f in "$saida"/*.txt; do
  t=$(basename "$f" .txt); linha=$(grep -E '^[0-9]+ checks, [0-9]+ falhas' "$f" | tail -1)
  c=$(awk '{print $1}' <<<"$linha"); n=$(awk '{print $3}' <<<"$linha")
  if [[ -z "$linha" ]] || ! grep -q '^ALL OK' "$f"; then ruins+=("$t"); grep -E -A6 'FAIL|ERROR|FALHOU|rror' "$f" | cut -c1-400 | head -40; fi
  echo "$t: ${c:-?} checks, ${n:-?} falhas"
  total=$((total + ${c:-0})); falhas=$((falhas + ${n:-0}))
done
echo "TOTAL: $total checks, $falhas falhas, ${#ruins[@]} arquivo(s) com problema ${ruins[*]}"
[[ ${#ruins[@]} -eq 0 ]]
