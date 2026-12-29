#!/usr/bin/env python3
"""enviar_malha.py — upload one GLB to Roblox Open Cloud Assets as a Model (mesh pilot test).

Usage: python3 enviar_malha.py <file.glb> <display name> <result.json>
- Auth: the agent proxy injects the Open Cloud API key; this script never reads or prints a key.
- Upload-once guard: refuses to run if <result.json> already exists.
- Stops on 401/403 (key lacks asset write permission) and reports it.
"""
import json, os, subprocess, sys, time

API = "https://apis.roblox.com/assets/v1"
CREATOR_USER_ID = "7901217110"

def curl(args):
    out = subprocess.run(["curl", "-sS", "-w", "\n%{http_code}", *args], capture_output=True, text=True)
    body, _, code = out.stdout.rpartition("\n")
    return int(code or 0), body, out.stderr

def main():
    path, name, result_path = sys.argv[1], sys.argv[2], sys.argv[3]
    if os.path.exists(result_path):
        sys.exit(f"already uploaded (see {result_path}); refusing to upload again")
    req = {"assetType": "Model", "displayName": name[:50],
           "description": "Wild Waters - malha 3D original (gerador Blender).",
           "creationContext": {"creator": {"userId": CREATOR_USER_ID}}}
    code, body, err = curl(["-X", "POST", f"{API}/assets",
                            "--form-string", "request=" + json.dumps(req),
                            "-F", f"fileContent=@{path};type=" + ("model/fbx" if path.endswith(".fbx") else "model/gltf-binary") + ""])
    print("POST", code, body[:400], err[-300:])
    if code in (401, 403):
        sys.exit("STOP: 401/403 — API key has no asset write permission for this creator")
    if code >= 300:
        sys.exit(f"upload failed with HTTP {code}")
    op = json.loads(body)
    result = {"operation": op.get("path") or op.get("operationId"), "status": "pending"}
    json.dump(result, open(result_path, "w"), indent=1)  # write immediately: guards against a second upload
    op_path = op.get("path") or f"operations/{op.get('operationId')}"
    for _ in range(30):
        if op.get("done"):
            break
        time.sleep(3)
        code, body, _ = curl([f"{API}/{op_path}"])
        print("POLL", code, body[:300])
        if code == 200:
            op = json.loads(body)
    resp = op.get("response", {})
    result.update(status="done" if op.get("done") else "timeout", assetId=resp.get("assetId"),
                  moderation=resp.get("moderationResult"), error=op.get("error"))
    json.dump(result, open(result_path, "w"), indent=1)
    print("RESULT", json.dumps(result))

if __name__ == "__main__":
    main()
