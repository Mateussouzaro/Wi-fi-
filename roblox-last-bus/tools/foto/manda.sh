#!/usr/bin/env bash
# manda.sh arquivo.rbxmx nome saida.png [768x432]: envia como Model privado e baixa a foto que o Roblox gera. Guarda os ids em $FOTO_TRAB/ids.txt
# (são modelos de teste no inventário do dono: arquivar no fim). A chave da API entra pelo proxy.
A=$1; N=$2; O=$3; T=${4:-768x432}
r=$(curl -sS -m 120 -X POST https://apis.roblox.com/assets/v1/assets --form-string "request={\"assetType\":\"Model\",\"displayName\":\"$N\",\"description\":\"foto de teste do LAST BUS\",\"creationContext\":{\"creator\":{\"userId\":\"7901217110\"}}}" -F "fileContent=@$A;type=model/x-rbxm")
op=$(echo "$r" | python3 -c "import json,sys; print(json.load(sys.stdin).get('path',''))" 2>/dev/null); [ -z "$op" ] && { echo "envio: $r" | cut -c1-400; exit 1; }
for i in $(seq 1 20); do sleep 2; r=$(curl -sS -m 30 https://apis.roblox.com/assets/v1/$op); id=$(echo "$r" | python3 -c "import json,sys; print(json.load(sys.stdin).get('response',{}).get('assetId',''))" 2>/dev/null); [ -n "$id" ] && break; done
[ -z "$id" ] && { echo "op: $r" | cut -c1-400; exit 1; }
echo "$N $id" | tee -a "${FOTO_TRAB:-/tmp/lastbus_foto}/ids.txt"
for i in $(seq 1 15); do r=$(curl -sS -m 30 "https://thumbnails.roblox.com/v1/assets?assetIds=$id&returnPolicy=PlaceHolder&size=$T&format=Png&isCircular=false"); u=$(echo "$r" | python3 -c "import json,sys; d=json.load(sys.stdin)['data'][0]; print(d['imageUrl'] if d['state']=='Completed' else '')" 2>/dev/null); [ -n "$u" ] && break; sleep 3; done
[ -z "$u" ] && { echo "foto: $r" | cut -c1-300; exit 1; }
curl -sS -m 60 -o "$O" "$u"; file "$O" | cut -c1-140
