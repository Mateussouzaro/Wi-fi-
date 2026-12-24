#!/usr/bin/env python3
"""enviar_bases.py — upload each finished category base once and record its id.

Usage (from roblox-roube-um-carro/): python3 tools/modelagem/enviar_bases.py cat1 cat2 ...
For each category: assets/modelos/<cat>/<cat>.glb -> enviar_malha.py (upload-once guard: upload_resultado.json),
then assets/modelos/ids.json[cat] and CarFormas.BASES[cat].malha are updated with the asset id.
"""
import json, os, re, subprocess, sys

ROOT = os.getcwd()
IDS = os.path.join(ROOT, "assets/modelos/ids.json")
FORMAS = os.path.join(ROOT, "src/ServerStorage/Modules/CarFormas.luau")

for cat in sys.argv[1:]:
    glb = f"assets/modelos/{cat}/{cat}.glb"
    res = f"assets/modelos/{cat}/upload_resultado.json"
    if not os.path.exists(glb):
        print(cat, "sem GLB"); continue
    if not os.path.exists(res):
        subprocess.run([sys.executable, "tools/modelagem/enviar_malha.py", glb, f"Roube um Carro - base {cat}", res])
    r = json.load(open(res))
    aid = r.get("assetId")
    if not aid:
        print(cat, "sem assetId:", r); continue
    ids = json.load(open(IDS))
    ids[cat] = {"assetId": int(aid), "glb": f"{cat}/{cat}.glb", "historico": ids.get(cat, {}).get("historico", [])}
    json.dump(ids, open(IDS, "w"), indent=1, ensure_ascii=False)
    s = open(FORMAS).read()
    s = re.sub(rf"(\t{cat} = {{ malha = )\d+", rf"\g<1>{aid}", s)
    open(FORMAS, "w").write(s)
    print(cat, aid, r.get("moderation"))
