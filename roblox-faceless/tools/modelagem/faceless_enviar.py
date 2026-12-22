#!/usr/bin/env python3
"""faceless_enviar.py — uploads one GLB to Roblox Open Cloud Assets as a Model (adapted from roblox-noite-sem-natal).
Usage (from roblox-faceless/): python3 tools/modelagem/faceless_enviar.py <file.glb> <display name> <chave>
- The agent proxy adds the Open Cloud key; this script never reads or prints one. The creator is fixed.
- Upload-once guard: assets/exportado/<chave>_upload.json exists -> only re-checks the moderation state.
- Only an Approved asset is written to assets/modelos/ids.json["modelos"][chave] (read-modify-write, other keys kept).
Story: FACELESS-MONSTRO"""
import json, os, subprocess, sys, time

API, CRIADOR = "https://apis.roblox.com/assets/v1", "7901217110"; RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")); IDS = os.path.join(RAIZ, "assets/modelos/ids.json")


def curl(args):
    out = subprocess.run(["curl", "-sS", "-m", "300", "-w", "\n%{http_code}", *args], capture_output=True, text=True); body, _, code = out.stdout.rpartition("\n"); return int(code or 0), body, out.stderr


def estado(asset_id):
    code, body, _ = curl([f"{API}/assets/{asset_id}"]); return (json.loads(body).get("moderationResult") or {}).get("moderationState") if code == 200 else None


def registrar(chave, arquivo, r):
    ids = json.load(open(IDS)) if os.path.exists(IDS) else {}; ids.setdefault("modelos", {})[chave] = {"assetId": int(r["assetId"]), "arquivo": arquivo, "estado": r["moderation"]}; json.dump(ids, open(IDS, "w"), indent=1, ensure_ascii=False)


def main():
    path, nome, chave = sys.argv[1:4]; reg = os.path.join(RAIZ, f"assets/exportado/{chave}_upload.json")
    if os.path.exists(reg):
        r = json.load(open(reg))
        if r.get("assetId") and r.get("moderation") != "Approved":
            r["moderation"] = estado(r["assetId"]) or r.get("moderation"); json.dump(r, open(reg, "w"), indent=1)
        if r.get("moderation") == "Approved": registrar(chave, os.path.basename(path), r)
        sys.exit(f"already uploaded: {json.dumps(r)}")
    req = {"assetType": "Model", "displayName": nome[:50], "description": "FACELESS - malha 3D original (gerador Blender).", "creationContext": {"creator": {"userId": CRIADOR}}}
    code, body, err = curl(["-X", "POST", f"{API}/assets", "--form-string", "request=" + json.dumps(req), "-F", f"fileContent=@{path};type=model/gltf-binary"]); print("POST", code, body[:300], err[-200:])
    if code >= 300 or code == 0: sys.exit(f"upload failed with HTTP {code}")
    op = json.loads(body); r = {"operation": op.get("path") or op.get("operationId"), "status": "pending", "arquivo": os.path.basename(path)}; json.dump(r, open(reg, "w"), indent=1)      # written at once: guards against a second upload
    for _ in range(60):
        if op.get("done"): break
        time.sleep(4); code, body, _ = curl([f"{API}/{op.get('path') or 'operations/' + op.get('operationId', '')}"]); op = json.loads(body) if code == 200 else op
    x = op.get("response", {}); r.update(status="done" if op.get("done") else "timeout", assetId=x.get("assetId"), moderation=(x.get("moderationResult") or {}).get("moderationState"), error=op.get("error"))
    for _ in range(20):
        if not r["assetId"] or r["moderation"] == "Approved": break
        time.sleep(6); r["moderation"] = estado(r["assetId"]) or r["moderation"]
    json.dump(r, open(reg, "w"), indent=1)
    if r["assetId"] and r["moderation"] == "Approved": registrar(chave, os.path.basename(path), r)
    print("RESULT", chave, json.dumps(r))


if __name__ == "__main__": main()
