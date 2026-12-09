#!/usr/bin/env python3
"""enviar_icones.py — uploads the icons drawn by gerar_icones.py as Image assets (Open Cloud) and records the ids.

Story: ROUBE-BONITO-UI. Auth: the agent proxy injects the Open Cloud key; this script never reads or prints a key.
Upload-once per content: assets/ui/icones/ids.json keeps {name: {id, hash}}; only new or changed PNGs go up.
Then config/ids.json "imagens" gets "ic_<name>" = id (the only file with Roblox ids; build.py regenerates Ids.luau).

usage (from roblox-roube-um-carro/): python3 tools/icones/enviar_icones.py [dir]   (default assets/ui/icones)
"""
import hashlib, json, pathlib, subprocess, sys, time

PASTA = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "assets/ui/icones")
REG = PASTA / "ids.json"
IDS = pathlib.Path("config/ids.json")
USER = "7901217110"
API = "https://apis.roblox.com/assets/v1"
feitos = json.loads(REG.read_text()) if REG.exists() else {}


def curl(args):
    r = subprocess.run(["curl", "-sS", "-m", "120", "-w", "\n%{http_code}"] + args, capture_output=True, text=True)
    corpo, _, cod = r.stdout.rpartition("\n")
    return int(cod or 0), corpo


for arq in sorted(PASTA.glob("*.png")):
    nome = arq.stem
    if nome.startswith("_"):
        continue
    h = hashlib.sha1(arq.read_bytes()).hexdigest()[:12]
    if feitos.get(nome, {}).get("hash") == h and feitos[nome].get("id"):
        continue
    req = json.dumps({"assetType": "Image", "displayName": ("Roube um Carro icone " + nome)[:50],
                      "description": "Roube um Carro - icone original da interface: " + nome,
                      "creationContext": {"creator": {"userId": USER}}})
    op = {}
    for tentativa in range(4):
        cod, corpo = curl(["-X", "POST", API + "/assets", "--form-string", "request=" + req, "-F", f"fileContent=@{arq};type=image/png"])
        if cod in (401, 403):
            sys.exit(f"STOP: HTTP {cod} (a chave não tem permissão de escrita de assets)")
        try:
            op = json.loads(corpo)
        except Exception:
            op = {}
        if "path" in op:
            break
        print("tentar de novo", nome, cod, corpo[:200], flush=True)
        time.sleep(5 * (tentativa + 1))
    aid = None
    for _ in range(60):
        if not op.get("path"):
            break
        cod, corpo = curl([API + "/" + op["path"]])
        st = json.loads(corpo or "{}") if cod == 200 else {}
        if st.get("done"):
            aid = st.get("response", {}).get("assetId")
            break
        time.sleep(2)
    print(nome, aid, flush=True)
    if aid:
        feitos[nome] = {"id": int(aid), "hash": h}
        REG.write_text(json.dumps(feitos, indent=1, sort_keys=True) + "\n")

ids = json.loads(IDS.read_text(encoding="utf-8"))
img = ids.setdefault("imagens", {})
for nome, v in sorted(feitos.items()):
    img["ic_" + nome] = int(v["id"])
IDS.write_text(json.dumps(ids, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print("config/ids.json imagens:", len(img))
