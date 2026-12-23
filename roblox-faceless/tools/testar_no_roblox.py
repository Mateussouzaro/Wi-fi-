#!/usr/bin/env python3
"""FACELESS [HORROR] (copiado de roblox-noite-sem-natal): smoke real num servidor Roblox (Luau Execution da Open Cloud; o proxy
injeta a chave) contra uma versão SAVED do lugar. Roda tests/teste_no_roblox.luau (a partida) e tests/teste_lobby_no_roblox.luau (o hall)
em duas sessões, imprime a saída do servidor e grava production/qa/smoke-faceless-<versão>.json. Sai com 0 só quando os dois passam.

Recusa outro par e qualquer versão que tools/publicar.py --saved não registrou como Saved.

uso: python3 tools/testar_no_roblox.py <universo> <lugar> <versão> [--script ARQ [--saida NOME.json]]
  ARQ: script de diagnóstico; com --saida a linha "PROBE_JSON {...}" vai para production/qa/NOME.json
Story: FACELESS-SISTEMAS
"""
import json, pathlib, subprocess, sys, time

PAR = ("10780697961", "112805580385076")
PROIBIDOS = {"10780913958", "134205211375844", "10781751037", "116965007626839", "10781707792", "10777067411", "10777060687", "10776836403", "7123596760"}
ROOT = pathlib.Path(__file__).resolve().parents[1]
QA = ROOT.parent / "production" / "qa"
SAVED = QA / "faceless-versoes-saved.json"
SMOKES = {"partida": "teste_no_roblox.luau", "lobby": "teste_lobby_no_roblox.luau"}


def curl(args):
    return subprocess.run(["curl", "-sS", "-m", "60"] + args, capture_output=True, text=True).stdout


def versoes_saved():
    return json.loads(SAVED.read_text(encoding="utf-8")) if SAVED.exists() else {}


def rodar(U, P, V, arq, saida=None):
    """Runs one script in a new session of that place version -> (task state, SMOKE_JSON or None)."""
    url = f"https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}/versions/{V}/luau-execution-session-tasks"
    out = curl(["-X", "POST", url, "-H", "Content-Type: application/json",
                "--data-binary", json.dumps({"script": arq.read_text(encoding="utf-8"), "timeout": "300s"})])
    try:
        tarefa = json.loads(out)
    except ValueError:
        tarefa = {}
    if "path" not in tarefa:
        print("não consegui criar a tarefa:", out[:500])
        return {}, None
    st = {}
    for _ in range(110):
        try:
            st = json.loads(curl(["https://apis.roblox.com/cloud/v2/" + tarefa["path"]]))
        except ValueError:
            st = {}
        if st.get("state") in ("COMPLETE", "FAILED", "CANCELLED"):
            break
        time.sleep(3)
    logs = json.loads(curl(["https://apis.roblox.com/cloud/v2/" + tarefa["path"] + "/logs"]) or "{}")
    resultado = None
    for entrada in logs.get("luauExecutionSessionTaskLogs", []):
        for m in entrada.get("messages", []):
            if m.startswith("SMOKE_JSON "):
                resultado = json.loads(m[len("SMOKE_JSON "):])
            elif m.startswith("PROBE_JSON ") and saida:
                sonda = {"universo": U, "lugar": P, "versao": int(V), "data": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                         "sonda": json.loads(m[len("PROBE_JSON "):])}
                destino = QA / pathlib.Path(saida).name
                destino.write_text(json.dumps(sonda, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
                print("sonda ->", destino)
            else:
                print(m)
    print("estado:", st.get("state"), "| retorno:", st.get("output"), "| erro:", st.get("error"))
    return st, resultado


def main(a):
    if len(a) < 3:
        sys.exit(__doc__)
    U, P, V = a[:3]
    if U in PROIBIDOS or P in PROIBIDOS or (U, P) != PAR:
        sys.exit(f"recusado: só o universo {PAR[0]} / lugar {PAR[1]}")
    if V not in versoes_saved():
        sys.exit(f"recusado: a versão {V} não está em {SAVED.name} (publique com tools/publicar.py --saved)")
    if "--script" in a:
        st, _ = rodar(U, P, V, pathlib.Path(a[a.index("--script") + 1]), a[a.index("--saida") + 1] if "--saida" in a else None)
        return 0 if st.get("state") == "COMPLETE" else 1
    registro = {"universo": U, "lugar": P, "versao": int(V), "ok": True, "sha256": versoes_saved()[V].get("sha256"),
                "data": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}
    for chave, arq in SMOKES.items():
        print(f"== {chave}")
        st, resultado = rodar(U, P, V, ROOT / "tests" / arq)
        ok = st.get("state") == "COMPLETE" and (st.get("output") or {}).get("results") == [0] and bool(resultado and resultado.get("ok"))
        registro["ok"] = registro["ok"] and ok
        registro[chave] = {"ok": ok, "estado": st.get("state"), "erroTarefa": st.get("error"), "smoke": resultado}
    QA.mkdir(parents=True, exist_ok=True)
    (QA / f"smoke-faceless-{V}.json").write_text(json.dumps(registro, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(("PASSOU" if registro["ok"] else "FALHOU") + f" -> production/qa/smoke-faceless-{V}.json")
    return 0 if registro["ok"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
