#!/usr/bin/env bash
# Testes do FACELESS em paralelo: bash tests/run_all.sh [filtro]   (JOBS=n muda os processos; padrão 2)
# Requisito: fengari em /tmp/luacheck (npm i --prefix /tmp/luacheck fengari). Rode python3 build.py antes (gera Ids, Kit, ...).
cd "$(dirname "$0")/.." || exit 1
bash tests/converter.sh || exit 1
if [[ -n "$SAIDA" ]]; then saida=$SAIDA; mkdir -p "$saida"; else saida=$(mktemp -d); trap 'rm -rf "$saida"' EXIT; fi # SAIDA=pasta guarda o que cada teste escreveu
ls tests/test_*.lua tests/test_*.py | { [[ -n "$1" ]] && grep -- "$1" || cat; } | xargs -P "${JOBS:-2}" -I{} bash -c 'case "$1" in *.py) python3 "$1";; *) node tests/run_t.js "$1";; esac >"$2/$(basename "$1").txt" 2>&1' _ {} "$saida"
total=0; falhas=0; ruins=()
for f in "$saida"/*.txt; do
  t=$(basename "$f" .txt); linha=$(grep -E '^[0-9]+ checks, [0-9]+ falhas' "$f" | tail -1)
  c=$(awk '{print $1}' <<<"$linha"); n=$(awk '{print $3}' <<<"$linha")
  if [[ -z "$linha" ]] || ! grep -q '^ALL OK' "$f"; then ruins+=("$t"); grep -vE '^@@FOTO' "$f" | grep -E -A6 'FAIL|ERROR|FALHOU|rror' | cut -c1-400 | head -40; fi
  echo "$t: ${c:-?} checks, ${n:-?} falhas"
  total=$((total + ${c:-0})); falhas=$((falhas + ${n:-0}))
done
echo "TOTAL: $total checks, $falhas falhas, ${#ruins[@]} arquivo(s) com problema ${ruins[*]}"
[[ ${#ruins[@]} -eq 0 ]]
