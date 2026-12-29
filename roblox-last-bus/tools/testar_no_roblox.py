#!/usr/bin/env python3
"""LAST BUS (copiado de roblox-lastbus): smoke real num servidor Roblox (Luau Execution da Open Cloud; o proxy
injeta a chave) contra uma versão SAVED do lugar. Os testes são os mesmos do simulador (tests/test_*.lua) sobre o palco de tests/real; uma sessão por teste, até 6 ao mesmo tempo; imprime a saída e grava production/qa/smoke-lastbus-<versão>.json. Sai com 0 só quando todas passam.

Recusa outro par e qualquer versão que tools/publicar.py --saved não registrou como Saved.

uso: python3 tools/testar_no_roblox.py <universo> <lugar> <versão> [--so nome,nome | --script ARQ [--saida NOME.json]]
  ARQ: script de diagnóstico; com --saida a linha "PROBE_JSON {...}" vai para production/qa/NOME.json
Story: LASTBUS-BASE
"""
import concurrent.futures as cf
import json, pathlib, re, subprocess, sys, time

PAR = ("10781707792", "111847059153946")
PROIBIDOS = {"10780697961", "112805580385076", "10780913958", "134205211375844", "10781751037", "116965007626839", "10777067411", "10777060687", "10776836403", "7123596760"}
ROOT = pathlib.Path(__file__).resolve().parents[1]
QA = ROOT.parent / "production" / "qa"
SAVED = QA / "lastbus-versoes-saved.json"
ANTIGAS = {"10"}  # última versão do jogo anterior neste lugar: só para diagnósticos sem o jogo (leitura das malhas)
CLIENTE = ROOT / "src" / "StarterPlayer" / "StarterPlayerScripts"
T = ROOT / "tests"
# nome -> mínimo de verificações. NO_MOTOR ficam em tests/real/<nome>.luau; os outros são os mesmos tests/test_<nome>.lua do simulador
NO_MOTOR = {"arquivo", "lugar_terminal"}
SMOKES = {"arquivo": 15, "solo": 54, "dupla": 44, "grupo": 58, "perdas": 40, "seguranca": 25, "direcao": 33, "piloto_regras": 53, "alcance": 74, "cliente_viagem": 73, "cliente_chamada": 53,
          "cliente_controle": 64, "cliente_mundo": 26, "detalhe": 20, "piloto_escolhas": 36, "piloto_a": 19, "piloto_b": 21,
          "lugar_terminal": 9, "terminal": 75, "turma": 18, "cliente_lobby": 113, "cliente_turma_a": 17, "cliente_turma_b": 14}
TROCAS = [("workspace:GetServerTimeNow()", "HORA()"), ("workspace.CurrentCamera:GetPropertyChangedSignal(\"ViewportSize\"):Connect(", "TELA_MUDOU:Connect("),
          ("workspace.CurrentCamera.ViewportSize", "TELA()"), ("cam.ViewportSize", "TELA()"), ("tela.AbsoluteSize", "TELA(tela)"),
          ("q.b.AbsolutePosition", "POSICAO(q.b)"), ("q.b.AbsoluteSize", "TAMANHO(q.b)"),
          ("tela.AbsolutePosition - telaMarcas.AbsolutePosition", "Vector2.zero")]


def cliente():
    """The real client modules, each one a function that takes its stand-ins. Only what a server does not have is swapped in the text."""
    mods = []
    for p in sorted(CLIENTE.glob("*.luau")):
        nome = p.name.split(".")[0]
        if nome == "RbxCharacterSounds":
            continue
        fonte = p.read_text(encoding="utf-8")
        for a, b in TROCAS:
            fonte = fonte.replace(a, b)
        fonte = re.sub(r"\b(?!UIS\b)(\w+)\.(Activated|InputBegan|InputEnded):Connect\(", r'LIGA(\1, "\2", ', fonte)
        assert "ViewportSize" not in fonte and "AbsoluteSize" not in fonte and "AbsolutePosition" not in fonte, nome
        mods.append(f"FONTES.{nome} = function(game, script, require, os, task)\n{fonte}\nend\n")
    return "".join(mods)


def sem_dofile(txt):
    """The simulator test, minus the lines that load the simulator."""
    def troca(m):
        dentro = T / m.group(1)
        return sem_dofile(dentro.read_text(encoding="utf-8")) if dentro.name in ("piloto.lua", "caminho.lua", "chegada.lua") else ""
    txt = txt.replace("workspace:GetServerTimeNow()", "MOCK_TIME")
    return re.sub(r'^dofile\("tests/([\w./]+)"\)$', troca, txt, flags=re.M)


def montar(nome):
    """The script as sent: real stage + shared stage + [device] + the same test the simulator runs."""
    def le(p):
        return (T / p).read_text(encoding="utf-8")
    teste = le(f"real/{nome}.luau") if nome in NO_MOTOR else sem_dofile(le(f"test_{nome}.lua"))
    txt = le("real/palco.luau") + "do\nlocal task, os = TAREFA, OS_DE_MENTIRA\n" + le("palco_comum.lua") + "\nend\n"
    if "LIGAR_APARELHO" in teste:
        txt += "do\n" + le("real/aparelho.luau").replace("--@CLIENTE\n", cliente()) + "\nend\ndo\nlocal task, os = TAREFA, OS_DE_MENTIRA\n" + le("aparelho_comum.lua") + "\nend\n"
    return txt + "local ok, erro = xpcall(function()\nlocal task, os = TAREFA, OS_DE_MENTIRA\n" + teste + f"\nend, debug.traceback)\nreturn CONCLUIR(ok, erro, {SMOKES[nome]})\n"


def curl(args, corpo=None):
    """corpo goes through stdin: the client smoke is larger than one command-line argument may be."""
    return subprocess.run(["curl", "-sS", "-m", "60"] + args + (["--data-binary", "@-"] if corpo else []),
                          input=corpo, capture_output=True, text=True).stdout


def versoes_saved():
    return json.loads(SAVED.read_text(encoding="utf-8")) if SAVED.exists() else {}


def rodar(U, P, V, arq, saida=None, diz=print):
    """Runs one script in a new session of that place version -> (task state, SMOKE_JSON or None). diz receives the session's lines."""
    url = f"https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}/versions/{V}/luau-execution-session-tasks"
    corpo = json.dumps({"script": arq.read_text(encoding="utf-8") if isinstance(arq, pathlib.Path) else montar(arq), "timeout": "300s"})
    for vez in range(12):  # o Roblox aceita poucas sessões novas por minuto: espera a vez
        out = curl(["-X", "POST", url, "-H", "Content-Type: application/json", "-w", "\nHTTP %{http_code}"], corpo)
        out, _, codigo = out.rpartition("\nHTTP ")
        if codigo != "429" and not codigo.startswith("5"):
            break
        time.sleep(4 + 2 * vez)
    try:
        tarefa = json.loads(out)
    except ValueError:
        tarefa = {}
    if "path" not in tarefa:
        diz(f"não consegui criar a tarefa: HTTP {codigo} {out[:500]}")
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
                diz(f"sonda -> {destino}")
            else:
                diz(m)
    diz(f"estado: {st.get('state')} | retorno: {st.get('output')} | erro: {st.get('error')}")
    return st, resultado


def main(a):
    if len(a) < 3:
        sys.exit(__doc__)
    U, P, V = a[:3]
    if U in PROIBIDOS or P in PROIBIDOS or (U, P) != PAR:
        sys.exit(f"recusado: só o universo {PAR[0]} / lugar {PAR[1]}")
    if V not in versoes_saved() and not (V in ANTIGAS and "--script" in a):
        sys.exit(f"recusado: a versão {V} não está em {SAVED.name} (publique com tools/publicar.py --saved)")
    if "--script" in a:
        st, _ = rodar(U, P, V, pathlib.Path(a[a.index("--script") + 1]), a[a.index("--saida") + 1] if "--saida" in a else None)
        return 0 if st.get("state") == "COMPLETE" else 1
    registro = {"universo": U, "lugar": P, "versao": int(V), "ok": True, "sha256": versoes_saved()[V].get("sha256"),
                "data": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}
    so = a[a.index("--so") + 1].split(",") if "--so" in a else None  # só alguns, para acertar um teste: não grava registro
    nomes = so or list(SMOKES)
    if set(nomes) - set(SMOKES):
        sys.exit(f"testes: {', '.join(SMOKES)}")
    linhas = {k: [] for k in nomes}
    with cf.ThreadPoolExecutor(6) as ex:  # sessões separadas: uma não vê a outra
        feitos = {k: ex.submit(rodar, U, P, V, k, None, linhas[k].append) for k in nomes}
    total = 0
    for chave, f in feitos.items():
        st, r = f.result()
        ok = st.get("state") == "COMPLETE" and (st.get("output") or {}).get("results") == [0] and bool(r and r.get("ok"))
        registro["ok"] = registro["ok"] and ok
        registro[chave] = {"ok": ok, "estado": st.get("state"), "erroTarefa": st.get("error"), "smoke": r}
        total += (r or {}).get("total", 0)
        print(f"{'ok    ' if ok else 'FALHOU'} {chave}: {(r or {}).get('total')} verificações, {(r or {}).get('nFalhas')} falhas, {(r or {}).get('segundos')} s, {st.get('state')}")
        if not ok:
            for q in ("harness", "falhas", "erros", "log"):
                v = (r or {}).get(q)
                if v:
                    print("   ", q + ":", *([v] if isinstance(v, str) else v[:12]), sep="\n      ")
            if not r:
                print("    erro:", st.get("error"), *linhas[chave][-12:], sep="\n      ")
        elif "-v" in a:
            print(*linhas[chave], sep="\n    ")
    print(total, "verificações no servidor de verdade")
    if so:
        return 0 if registro["ok"] else 1
    QA.mkdir(parents=True, exist_ok=True)
    (QA / f"smoke-lastbus-{V}.json").write_text(json.dumps(registro, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(("PASSOU" if registro["ok"] else "FALHOU") + f" -> production/qa/smoke-lastbus-{V}.json")
    return 0 if registro["ok"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
