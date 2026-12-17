#!/usr/bin/env bash
# Roda os testes do Roube um Carro: bash tests/run_all.sh [filtro]   (ex.: test_mapa)
# Requisito: fengari em /tmp/luacheck (npm i --prefix /tmp/luacheck fengari). Rode python3 build.py antes (gera Ids.luau).
cd "$(dirname "$0")/.." || exit 1
python3 -I tests/luau2lua.py src tests/_lua || exit 1
total=0; falhas=0; ruins=()
for t in tests/test_*.lua; do
  [[ -n "$1" && "$t" != *"$1"* ]] && continue
  out=$(node tests/run_t.js "$t" 2>&1)
  linha=$(grep -E '^[0-9]+ checks, [0-9]+ falhas' <<<"$out" | tail -1)
  c=$(awk '{print $1}' <<<"$linha"); f=$(awk '{print $3}' <<<"$linha")
  if [[ -z "$linha" ]] || ! grep -q '^ALL OK' <<<"$out"; then ruins+=("$t"); grep -E 'FAIL|ERROR' <<<"$out" | head -20; fi
  echo "$t: ${c:-?} checks, ${f:-?} falhas"
  total=$((total + ${c:-0})); falhas=$((falhas + ${f:-0}))
done
echo "TOTAL: $total checks, $falhas falhas, ${#ruins[@]} arquivo(s) com problema ${ruins[*]}"
[[ ${#ruins[@]} -eq 0 ]]
