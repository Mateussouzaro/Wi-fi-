#!/usr/bin/env python3
"""LAST BUS (copiado de roblox-lastbus): smoke real num servidor Roblox (Luau Execution da Open Cloud; o proxy
injeta a chave) contra uma versão SAVED do lugar. Os testes são os mesmos do simulador (tests/test_*.lua) sobre o palco de tests/real; uma sessão por teste, até 6 ao mesmo tempo; imprime a saída e grava production/qa/smoke-lastbus-<versão>.json. Sai com 0 só quando todas passam.

Recusa outro par e qualquer versão que tools/publicar.py --saved não registrou como Saved.

uso: python3 tools/testar_no_roblox.py <universo> <lugar> <versão> [--so nome,nome | --script ARQ [--saida NOME.json]]
     ... <versão> --completa   repete só os que não passaram na última rodada desta versão (os outros ficam se o texto do teste é o mesmo)
  ARQ: script de diagnóstico; com --saida a linha "PROBE_JSON {...}" vai para production/qa/NOME.json
Story: LASTBUS-BASE
"""
import concurrent.futures as cf
import hashlib, json, pathlib, re, subprocess, sys, threading, time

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
          "lugar_terminal": 9, "terminal": 75, "turma": 18, "cliente_lobby": 113, "cliente_turma_a": 17, "cliente_turma_b": 14,
          "roca_a": 41, "roca_b": 30, "roca_c": 12, "roca_d": 21, "alcance_roca": 58, "piloto_roca_a": 20, "piloto_roca_b": 21, "cliente_roca": 37, "cliente_tunel10": 20, "engenhocas": 15, "detalhe_roca": 19,
          "gente_a": 56, "gente_b": 28, "gente_alcance": 41, "cliente_gente": 40}
# rodam no simulador e aqui não: só contas puras ou desenho de tela, que um servidor não tem. Teste novo fora das duas listas é erro (tests/test_modelos.py confere)
SO_SIMULADOR = {"boot", "camera", "caminho_a", "caminho_b", "cliente_telas", "cliente_telas_lobby", "gente_regras", "lint", "regras", "roca_regras", "salas_regra", "salvar", "tornado"}
DO_SIMULADOR = {"comum.lua", "palco.lua", "aparelho.lua"}  # o palco de mentira: aqui entra o de tests/real
VEZ = threading.Lock()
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
        return "" if dentro.name in DO_SIMULADOR else sem_dofile(dentro.read_text(encoding="utf-8"))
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


LIMITE = 120  # segundos de vida de uma sessão (o teste mais demorado leva menos de 40)
FINAIS = ("COMPLETE", "FAILED", "CANCELLED")


def digital(nome):
    """Fingerprint of the exact text sent for that test."""
    return hashlib.sha256(montar(nome).encode("utf-8")).hexdigest()[:16]


def rodar(U, P, V, arq, saida=None, diz=print):
    """Runs one script in a new session of that place version -> (task state, SMOKE_JSON or None). diz receives the session's lines."""
    url = f"https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}/versions/{V}/luau-execution-session-tasks"
    corpo = json.dumps({"script": arq.read_text(encoding="utf-8") if isinstance(arq, pathlib.Path) else montar(arq), "timeout": f"{LIMITE}s"})
    st, resultado = uma_sessao(U, P, V, url, corpo, saida, diz)
    if st.get("state") not in FINAIS and st.get("path"):
        # teste travado o próprio Roblox encerra (FAILED) dentro do LIMITE; sem estado final depois dele, a sessão ficou presa na fila deles
        diz("sessão sem resposta: abri outra")
        st, resultado = uma_sessao(U, P, V, url, corpo, saida, diz)
        st["sessoes"] = 2
    return st, resultado


def uma_sessao(U, P, V, url, corpo, saida, diz):
    with VEZ:  # o Roblox aceita poucas sessões novas por minuto: uma pede de cada vez, e quem está na fila não gasta a cota
        for _ in range(40):
            out = curl(["-X", "POST", url, "-H", "Content-Type: application/json", "-w", "\nHTTP %{http_code}"], corpo)
            out, _, codigo = out.rpartition("\nHTTP ")
            if codigo != "429" and not codigo.startswith("5"):
                break
            time.sleep(6)
    diz(f"sessão criada às {time.strftime('%H:%M:%S')}")
    try:
        tarefa = json.loads(out)
    except ValueError:
        tarefa = {}
    if "path" not in tarefa:
        diz(f"não consegui criar a tarefa: HTTP {codigo} {out[:500]}")
        return {}, None
    st = {}
    for _ in range((LIMITE + 45) // 3):
        try:
            st = json.loads(curl(["https://apis.roblox.com/cloud/v2/" + tarefa["path"]]))
        except ValueError:
            st = {}
        if st.get("state") in FINAIS:
            break
        time.sleep(3)
    st.setdefault("path", tarefa["path"])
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
    velho = QA / f"smoke-lastbus-{V}.json"
    ficam = {}
    if "--completa" in a and not so and velho.exists():  # mesma versão e mesmo texto de teste: só repete o que não passou
        q = json.loads(velho.read_text(encoding="utf-8"))
        ficam = {k: q[k] for k in SMOKES if q.get(k, {}).get("ok") and q[k].get("texto") == digital(k)}
        nomes = [k for k in SMOKES if k not in ficam]
        registro["completado"] = {"desde": q.get("data"), "arquivos": nomes}
        print(f"{len(ficam)} já aprovados nesta versão com o mesmo texto; faltam: {', '.join(nomes) or 'nenhum'}", flush=True)
    linhas = {k: [] for k in nomes}
    total, prontos = sum((v.get("smoke") or {}).get("total", 0) for v in ficam.values()), {k: ficam.get(k) for k in (SMOKES if ficam else nomes)}
    ex = cf.ThreadPoolExecutor(6)  # sessões separadas: uma não vê a outra
    feitos = {ex.submit(rodar, U, P, V, k, None, linhas[k].append): k for k in nomes}
    for f in cf.as_completed(feitos):  # conta cada uma assim que acaba; o registro sai na ordem da lista
        chave, (st, r) = feitos[f], f.result()
        ok = st.get("state") == "COMPLETE" and (st.get("output") or {}).get("results") == [0] and bool(r and r.get("ok"))
        registro["ok"] = registro["ok"] and ok
        prontos[chave] = {"ok": ok, "estado": st.get("state"), "erroTarefa": st.get("error"), "smoke": r, "texto": digital(chave), **({"sessoes": 2} if st.get("sessoes") else {})}
        total += (r or {}).get("total", 0)
        print(f"{'ok    ' if ok else 'FALHOU'} {chave}: {(r or {}).get('total')} verificações, {(r or {}).get('nFalhas')} falhas, {(r or {}).get('segundos')} s, {st.get('state')}", flush=True)
        if not ok:
            for q in ("harness", "falhas", "erros", "log"):
                v = (r or {}).get(q)
                if v:
                    print("   ", q + ":", *([v] if isinstance(v, str) else v[:12]), sep="\n      ")
            if not r:
                print("    erro:", st.get("error"), *linhas[chave][-12:], sep="\n      ")
        elif "-v" in a:
            print(*linhas[chave], sep="\n    ")
    registro.update(prontos)
    print(total, "verificações no servidor de verdade")
    if so:
        return 0 if registro["ok"] else 1
    QA.mkdir(parents=True, exist_ok=True)
    velho.write_text(json.dumps(registro, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(("PASSOU" if registro["ok"] else "FALHOU") + f" -> production/qa/smoke-lastbus-{V}.json")
    return 0 if registro["ok"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
