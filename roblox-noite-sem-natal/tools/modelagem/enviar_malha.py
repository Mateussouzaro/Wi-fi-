#!/usr/bin/env python3
"""enviar_malha.py — upload one GLB/FBX to Roblox Open Cloud Assets as a Model (copied from roblox-wild-waters, adapted).

Usage (from roblox-noite-sem-natal/): python3 tools/modelagem/enviar_malha.py <file.glb> <display name> <chave>
- Auth: the agent proxy injects the Open Cloud API key; this script never reads or prints a key.
- Creator is fixed: user 7901217110 (NOITE SEM NATAL). Never another creator.
- Upload-once guard: assets/exportado/<chave>_upload.json exists -> refuses.
- Only a moderation state of Approved is written to assets/modelos/ids.json["modelos"][chave] (read-modify-write, other keys kept).
Story: NOITE-SOMBRA
"""
import json, os, subprocess, sys, time

API = "https://apis.roblox.com/assets/v1"
CREATOR_USER_ID = "7901217110"
IDS = "assets/modelos/ids.json"


def curl(args):
    out = subprocess.run(["curl", "-sS", "-m", "300", "-w", "\n%{http_code}", *args], capture_output=True, text=True)
    body, _, code = out.stdout.rpartition("\n")
    return int(code or 0), body, out.stderr


def poll(op, result, result_path, tries=60):
    op_path = op.get("path") or f"operations/{op.get('operationId')}"
    for _ in range(tries):
        if op.get("done"):
            break
        time.sleep(4)
        code, body, _ = curl([f"{API}/{op_path}"])
        if code == 200:
            op = json.loads(body)
    resp = op.get("response", {})
    result.update(status="done" if op.get("done") else "timeout", assetId=resp.get("assetId"),
                  moderation=(resp.get("moderationResult") or {}).get("moderationState"), error=op.get("error"))
    json.dump(result, open(result_path, "w"), indent=1)
    return result


def estado(asset_id):
    """Moderation state of an existing asset (GET assets/v1/assets/<id>)."""
    code, body, _ = curl([f"{API}/assets/{asset_id}"])
    return (json.loads(body).get("moderationResult") or {}).get("moderationState") if code == 200 else None


def registrar(chave, arquivo, r):
    ids = json.load(open(IDS)) if os.path.exists(IDS) else {"modelos": {}}
    ids.setdefault("modelos", {})[chave] = {"assetId": int(r["assetId"]), "arquivo": arquivo, "estado": r["moderation"]}
    json.dump(ids, open(IDS, "w"), indent=1, ensure_ascii=False)


def main():
    path, name, chave = sys.argv[1], sys.argv[2], sys.argv[3]
    result_path = f"assets/exportado/{chave}_upload.json"
    if os.path.exists(result_path):
        r = json.load(open(result_path))
        if r.get("assetId") and r.get("moderation") != "Approved":   # re-check a pending moderation, never re-upload
            r["moderation"] = estado(r["assetId"]) or r.get("moderation"); json.dump(r, open(result_path, "w"), indent=1)
            if r["moderation"] == "Approved": registrar(chave, os.path.basename(path), r)
        sys.exit(f"already uploaded (see {result_path}): {json.dumps(r)}")
    req = {"assetType": "Model", "displayName": name[:50],
           "description": "NOITE SEM NATAL - malha 3D original (gerador Blender).",
           "creationContext": {"creator": {"userId": CREATOR_USER_ID}}}
    mime = "model/fbx" if path.endswith(".fbx") else "model/gltf-binary"
    code, body, err = curl(["-X", "POST", f"{API}/assets", "--form-string", "request=" + json.dumps(req),
                            "-F", f"fileContent=@{path};type={mime}"])
    print("POST", code, body[:300], err[-200:])
    if code in (401, 403):
        sys.exit("STOP: 401/403 — API key has no asset write permission for this creator")
    if code >= 300:
        sys.exit(f"upload failed with HTTP {code}")
    op = json.loads(body)
    result = {"operation": op.get("path") or op.get("operationId"), "status": "pending", "arquivo": os.path.basename(path)}
    json.dump(result, open(result_path, "w"), indent=1)   # written at once: guards against a second upload
    r = poll(op, result, result_path)
    if r.get("assetId") and r.get("moderation") != "Approved":
        for _ in range(20):
            time.sleep(6); r["moderation"] = estado(r["assetId"]) or r["moderation"]
            if r["moderation"] == "Approved": break
        json.dump(r, open(result_path, "w"), indent=1)
    if r.get("assetId") and r.get("moderation") == "Approved":
        registrar(chave, os.path.basename(path), r)
    print("RESULT", chave, json.dumps(r))


if __name__ == "__main__":
    main()
