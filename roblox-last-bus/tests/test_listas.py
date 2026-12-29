"""Todo teste do simulador está numa lista do servidor real (Story: LASTBUS-ROCA): ou roda lá (SMOKES) ou está dito que não roda (SO_SIMULADOR).
A roça inteira ficou fora do servidor real em duas versões porque nada avisava. LISTAS=arquivo troca a ferramenta conferida."""
import os
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "tools"))
fonte = pathlib.Path(os.environ.get("LISTAS", RAIZ / "tools/testar_no_roblox.py"))
espaco = {"__name__": "listas", "__file__": str(RAIZ / "tools/testar_no_roblox.py")}
exec(compile(fonte.read_text(encoding="utf-8"), str(fonte), "exec"), espaco)
feitos = falhas = 0


def check(texto, ok, extra=""):
    global feitos, falhas
    feitos += 1
    if not ok:
        falhas += 1
        print("FAIL", texto, extra)


testes = {p.stem[5:] for p in (RAIZ / "tests").glob("test_*.lua")}
reais, fora, proprios = set(espaco["SMOKES"]), espaco["SO_SIMULADOR"], espaco["NO_MOTOR"]
check("todo teste está numa das duas listas", testes <= reais | fora, sorted(testes - reais - fora))
check("nenhum teste está nas duas", not reais & fora, sorted(reais & fora))
check("as listas não falam de teste que não existe", reais - proprios <= testes and fora <= testes, sorted((reais - proprios | fora) - testes))
check("os testes próprios do motor existem", all((RAIZ / f"tests/real/{n}.luau").exists() for n in proprios), proprios)
check("todo teste real diz quantas verificações tem de haver", all(n >= 5 for n in espaco["SMOKES"].values()), espaco["SMOKES"])
for nome in sorted(reais):
    texto = espaco["montar"](nome)
    check(f"{nome}: nenhum dofile sobra no texto que vai para o servidor", not re.search(r"^\s*dofile\(", texto, re.M), re.findall(r"^\s*dofile.*", texto, re.M)[:3])


# sessão presa na fila do Roblox ganha outra; teste que falhou ou foi encerrado, não
def rodada(*respostas):
    abertas = []

    def sessao(*_):
        abertas.append(1)
        return dict(respostas[len(abertas) - 1], path="x"), None
    velha, espaco["uma_sessao"] = espaco["uma_sessao"], sessao
    st, _ = espaco["rodar"]("u", "p", "v", "arquivo", None, lambda *_: None)
    espaco["uma_sessao"] = velha
    return st, len(abertas)


st, n = rodada({"state": "PROCESSING"}, {"state": "COMPLETE"})
check("sessão sem estado final: abre outra e diz que foram duas", n == 2 and st["state"] == "COMPLETE" and st.get("sessoes") == 2, (st, n))
st, n = rodada({"state": "PROCESSING"}, {"state": "PROCESSING"}, {"state": "COMPLETE"})
check("presa duas vezes: não insiste para sempre", n == 2 and st["state"] == "PROCESSING", (st, n))
for fim in ("FAILED", "COMPLETE", "CANCELLED"):
    st, n = rodada({"state": fim}, {"state": "COMPLETE"})
    check(f"{fim}: vale a primeira", n == 1 and st["state"] == fim and "sessoes" not in st, (st, n))
print(f"{feitos} checks, {falhas} falhas")
print("ALL OK" if falhas == 0 else "FALHOU")
