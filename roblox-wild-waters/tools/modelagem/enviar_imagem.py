#!/usr/bin/env python3
"""enviar_imagem.py — upload one PNG texture to Roblox Open Cloud Assets (Image; Decal if Image is refused).

Usage (from roblox-wild-waters/): python3 tools/modelagem/enviar_imagem.py <arquivo.png> <chave>
- Auth: the agent proxy injects the Open Cloud API key; this script never reads or prints a key.
- Upload-once guard: assets/exportado/texturas_upload.json[chave] already set -> skip.
- On success writes config/ids.json["imagens"][chave] = assetId (build.py -> Shared/Ids.imagens). Story: WILD-PESCA.
"""
import json, os, subprocess, sys, time

API = "https://apis.roblox.com/assets/v1"
CREATOR_USER_ID = "7901217110"
REG = "assets/exportado/texturas_upload.json"
IDS = "config/ids.json"


def curl(args):
    out = subprocess.run(["curl", "-sS", "-m", "120", "-w", "\n%{http_code}", *args], capture_output=True, text=True)
    body, _, code = out.stdout.rpartition("\n")
    return int(code or 0), body


def enviar(path, nome, tipo):
    req = {"assetType": tipo, "displayName": nome[:50], "description": "Wild Waters - textura original (Blender).",
           "creationContext": {"creator": {"userId": CREATOR_USER_ID}}}
    code, body = curl(["-X", "POST", f"{API}/assets", "--form-string", "request=" + json.dumps(req),
                       "-F", f"fileContent=@{path};type=image/png"])
    print(tipo, "POST", code, body[:300])
    if code >= 300:
        return None
    op = json.loads(body)
    op_path = op.get("path") or f"operations/{op.get('operationId')}"
    for _ in range(40):
        if op.get("done"):
            break
        time.sleep(3)
        c, b = curl([f"{API}/{op_path}"])
        if c == 200:
            op = json.loads(b)
    resp = op.get("response", {})
    return {"tipo": tipo, "assetId": resp.get("assetId"), "moderation": resp.get("moderationResult"), "done": op.get("done")}


def main():
    path, chave = sys.argv[1], sys.argv[2]
    reg = json.load(open(REG)) if os.path.exists(REG) else {}
    if reg.get(chave, {}).get("assetId"):
        print(chave, "já enviado:", reg[chave]); return
    r = enviar(path, f"Wild Waters - {chave}", "Image") or enviar(path, f"Wild Waters - {chave}", "Decal")
    if not r:
        sys.exit("upload falhou (Image e Decal)")
    reg[chave] = r
    json.dump(reg, open(REG, "w"), indent=1)
    if r.get("assetId"):
        ids = json.load(open(IDS))
        ids.setdefault("imagens", {})[chave] = int(r["assetId"])
        json.dump(ids, open(IDS, "w"), indent=1, ensure_ascii=False)
    print("RESULT", chave, json.dumps(r))


if __name__ == "__main__":
    main()
