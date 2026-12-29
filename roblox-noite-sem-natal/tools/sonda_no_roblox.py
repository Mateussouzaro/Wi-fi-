#!/usr/bin/env python3
"""NOITE SEM NATAL: read-only probe in a real Roblox server (Open Cloud Luau Execution; the proxy adds the API key).
Runs a Luau script against the place's current version (nothing is saved or published) and writes its
"PROBE_JSON {...}" line to production/qa/<saida>.json. Locked to universe 10780913958 / place 134205211375844.
usage: python3 tools/sonda_no_roblox.py <script.luau> <saida.json>        Story: NOITE-SOMBRA
"""
import json, pathlib, subprocess, sys, time

U, P = "10780913958", "134205211375844"
ROOT = pathlib.Path(__file__).resolve().parents[1]
QA = ROOT.parent / "production" / "qa"


def curl(args):
    return subprocess.run(["curl", "-sS", "-m", "60"] + args, capture_output=True, text=True).stdout


def main(a):
    if len(a) != 2:
        sys.exit(__doc__)
    url = f"https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}/luau-execution-session-tasks"
    out = curl(["-X", "POST", url, "-H", "Content-Type: application/json",
                "--data-binary", json.dumps({"script": pathlib.Path(a[0]).read_text(encoding="utf-8"), "timeout": "120s"})])
    try:
        t = json.loads(out)
    except ValueError:
        t = {}
    if "path" not in t:
        print("não consegui criar a tarefa:", out[:400]); return 2
    st = {}
    for _ in range(80):
        try:
            st = json.loads(curl(["https://apis.roblox.com/cloud/v2/" + t["path"]]))
        except ValueError:
            st = {}
        if st.get("state") in ("COMPLETE", "FAILED", "CANCELLED"):
            break
        time.sleep(3)
    logs = json.loads(curl(["https://apis.roblox.com/cloud/v2/" + t["path"] + "/logs"]) or "{}")
    for e in logs.get("luauExecutionSessionTaskLogs", []):
        for m in e.get("messages", []):
            if m.startswith("PROBE_JSON "):
                d = {"universo": U, "lugar": P, "versao_do_lugar": t["path"].split("/versions/")[1].split("/")[0] if "/versions/" in t["path"] else None,
                     "data": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "somente_leitura": True, "sonda": json.loads(m[len("PROBE_JSON "):])}
                QA.mkdir(parents=True, exist_ok=True)
                (QA / pathlib.Path(a[1]).name).write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
                print("sonda ->", QA / pathlib.Path(a[1]).name)
            else:
                print(m[:300])
    print("estado:", st.get("state"), "| erro:", st.get("error"))
    return 0 if st.get("state") == "COMPLETE" else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
