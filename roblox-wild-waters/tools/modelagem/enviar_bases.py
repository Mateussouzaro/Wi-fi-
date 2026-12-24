#!/usr/bin/env python3
"""enviar_bases.py — upload each finished export once and record its id (copied from Roube um Carro).

Usage (from roblox-wild-waters/): python3 tools/modelagem/enviar_bases.py jon14 carpa ...
Each name: assets/exportado/<nome>.glb (else .fbx) -> enviar_malha.py (upload-once guard: <nome>_upload.json), then
assets/modelos/ids.json["modelos"][nome] gets the asset id (build.py -> Shared/Ids.modelos). Story: WILD-FATIA.
"""
import json, os, re, subprocess, sys

ROOT = os.getcwd()
IDS = os.path.join(ROOT, "assets/modelos/ids.json")

for nome in sys.argv[1:]:
    arq = f"assets/exportado/{nome}.glb"
    if not os.path.exists(arq):
        arq = f"assets/exportado/{nome}.fbx"
    res = f"assets/exportado/{nome}_upload.json"
    if not os.path.exists(arq):
        print(nome, "sem export"); continue
    if not os.path.exists(res):
        subprocess.run([sys.executable, "tools/modelagem/enviar_malha.py", arq, f"Wild Waters - {nome}", res])
    r = json.load(open(res)); aid = r.get("assetId")
    if not aid:
        print(nome, "sem assetId:", r); continue
    ids = json.load(open(IDS)) if os.path.exists(IDS) else {"modelos": {}}
    ids.setdefault("modelos", {})[nome] = {"assetId": int(aid), "arquivo": os.path.basename(arq)}
    json.dump(ids, open(IDS, "w"), indent=1, ensure_ascii=False)
    print(nome, aid, r.get("moderation"))
