#!/usr/bin/env bash
# Converte src/ (Luau) para tests/_lua (Lua 5.3) e lista os módulos em tests/_lua/_lista.lua. Story: FACELESS-SISTEMAS
cd "$(dirname "$0")/.." || exit 1
rm -rf tests/_lua && python3 -I tests/luau2lua.py src tests/_lua >/dev/null || exit 1
python3 build.py --kit-lua > tests/_lua/kit_malhas.lua || exit 1
python3 tools/modelagem/uniformes.py > tests/_lua/ajuste_uniformes.lua || exit 1
python3 build.py --sonda-lua > tests/_lua/sonda.lua || exit 1
{ echo "return {"; for d in ReplicatedStorage/Shared ServerStorage/Modules StarterPlayer/StarterPlayerScripts; do
  echo "[\"$d\"] = {"; for f in tests/_lua/$d/*.lua; do [[ -e "$f" ]] && echo "\"$(basename "$f" .lua)\","; done; echo "},"; done; echo "}"; } > tests/_lua/_lista.lua
