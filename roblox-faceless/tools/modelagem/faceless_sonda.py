#!/usr/bin/env python3
"""faceless_sonda.py — read-only probe in a real Roblox server (Open Cloud Luau Execution; the proxy adds the key; nothing is saved or
published). Locked to universe 10780697961 / place 112805580385076. The script prints its JSON in "SONDA i/n ..." pieces.
Usage: python3 tools/modelagem/faceless_sonda.py <script.luau> <saida.json> [NOME=valor ...]     ({{NOME}} is replaced in the script)
Story: FACELESS-MONSTRO"""
import json, pathlib, re, subprocess, sys, time

U, P = "10780697961", "112805580385076"; BASE = "https://apis.roblox.com/cloud/v2/"


def curl(args): return subprocess.run(["curl", "-sS", "-m", "60"] + args, capture_output=True, text=True).stdout


def rodar(texto):
    out = curl(["-X", "POST", f"{BASE}universes/{U}/places/{P}/luau-execution-session-tasks", "-H", "Content-Type: application/json", "--data-binary", json.dumps({"script": texto, "timeout": "120s"})])
    try: t = json.loads(out)
    except ValueError: t = {}
    if "path" not in t: sys.exit("could not create the task: " + out[:400])
    st = {}
    for _ in range(80):
        try: st = json.loads(curl([BASE + t["path"]]))
        except ValueError: st = {}
        if st.get("state") in ("COMPLETE", "FAILED", "CANCELLED"): break
        time.sleep(3)
    logs = json.loads(curl([BASE + t["path"] + "/logs"]) or "{}"); ped = {}
    for e in logs.get("luauExecutionSessionTaskLogs", []):
        for m in e.get("messages", []):
            k = re.match(r"SONDA (\d+)/(\d+) (.*)", m, re.S)
            if k: ped[int(k[1])] = k[3]
            else: print(m[:300])
    print("state:", st.get("state"), "| error:", st.get("error")); return json.loads("".join(ped[i] for i in sorted(ped))) if ped else None


if __name__ == "__main__":
    s = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
    for a in sys.argv[3:]: k, v = a.split("=", 1); s = s.replace("{{%s}}" % k, v)
    d = rodar(s)
    if d is not None: pathlib.Path(sys.argv[2]).write_text(json.dumps(d, ensure_ascii=False) + "\n", encoding="utf-8"); print("->", sys.argv[2])
