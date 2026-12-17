#!/usr/bin/env python3
"""enviar_tintas.py — uploads the tinted tree atlases (assets/exportado/texturas/veg_<espécie>_b.png) once as Image
assets and records them in config/ids.json "imagens" (veg_<espécie>_b) -> Ids.imagens -> Vegetacao (runtime TextureID
variety). Upload-once: assets/exportado/texturas/tintas_ids.json keeps {nome: {id, hash}}. The agent proxy injects the
Open Cloud key; this script never reads or prints it. usage (from roblox-wild-waters/): python3 tools/modelagem/enviar_tintas.py
Story: WILD-AMBIENTE
"""
import hashlib, json, pathlib, subprocess, sys, time

API = "https://apis.roblox.com/assets/v1"
USER = "7901217110"
REG = pathlib.Path("assets/exportado/texturas/tintas_ids.json")
IDS = pathlib.Path("config/ids.json")
feitos = json.loads(REG.read_text()) if REG.exists() else {}


def curl(args):
    r = subprocess.run(["curl", "-sS", "-m", "120", "-w", "\n%{http_code}"] + args, capture_output=True, text=True)
    corpo, _, cod = r.stdout.rpartition("\n")
    return int(cod or 0), corpo


for esp in ("abeto", "betula", "amieiro"):
    nome = f"veg_{esp}_b"; arq = pathlib.Path(f"assets/exportado/texturas/{nome}.png")
    h = hashlib.sha1(arq.read_bytes()).hexdigest()[:12]
    if feitos.get(nome, {}).get("hash") == h and feitos[nome].get("id"):
        continue
    req = json.dumps({"assetType": "Image", "displayName": f"Wild Waters {nome}", "description": "Wild Waters - atlas de árvore tingido (original)",
                      "creationContext": {"creator": {"userId": USER}}})
    cod, corpo = curl(["-X", "POST", API + "/assets", "--form-string", "request=" + req, "-F", f"fileContent=@{arq};type=image/png"])
    if cod in (401, 403):
        sys.exit(f"STOP: HTTP {cod}")
    op = json.loads(corpo or "{}"); aid = None
    for _ in range(60):
        if not op.get("path"): print("falhou", nome, cod, corpo[:200]); break
        cod, c2 = curl([API + "/" + op["path"]]); st = json.loads(c2 or "{}") if cod == 200 else {}
        if st.get("done"): aid = st.get("response", {}).get("assetId"); break
        time.sleep(2)
    print(nome, aid)
    if aid:
        feitos[nome] = {"id": int(aid), "hash": h}; REG.write_text(json.dumps(feitos, indent=1, sort_keys=True) + "\n")
ids = json.loads(IDS.read_text(encoding="utf-8"))
for nome, v in sorted(feitos.items()):
    ids.setdefault("imagens", {})[nome] = int(v["id"])
IDS.write_text(json.dumps(ids, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
