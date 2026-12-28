#!/usr/bin/env python3
"""moderacao.py — pergunta ao Roblox a situação de tudo que é nosso (interface, texturas, modelos, áudio) e acusa o que não foi aprovado.
uso: python3 -I tools/moderacao.py      Story: LASTBUS-TESTES"""
import concurrent.futures as cf
import importlib.util, json, os, sys

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
esp = importlib.util.spec_from_file_location("enviar_tex", os.path.join(RAIZ, "tools/materiais/enviar.py"))
T = importlib.util.module_from_spec(esp)
esp.loader.exec_module(T)


def ids():
    r = {}
    def le(p):
        p = os.path.join(RAIZ, p)
        return json.load(open(p)) if os.path.exists(p) else {}
    for grupo, arq in (("interface", "assets/interface/envios.json"), ("textura", "assets/materiais/ids_texturas.json")):
        for nome, v in le(arq).items():
            r[f"{grupo}/{nome}"] = v["id"] if isinstance(v, dict) else v
    for nome, v in le("assets/modelos/kit_envios.json").items():
        if isinstance(v, dict) and v.get("id"):
            r[f"modelo/{nome}"] = v["id"]
        elif nome in ("id", "asset") and isinstance(v, int):
            r["modelo/kit"] = v
    a = le("assets/audio/proprio.json")
    if a.get("id"):
        r["audio/proprio"] = a["id"]
    return r


def situacao(par):
    nome, i = par
    try:
        o = json.loads(T.curl(T.API + f"assets/{i}") or "{}")
    except ValueError:
        o = {}
    return nome, i, (o.get("moderationResult") or {}).get("moderationState") or "sem resposta"


if __name__ == "__main__":
    todos, conta, ruins = ids(), {}, []
    with cf.ThreadPoolExecutor(6) as ex:
        for nome, i, st in ex.map(situacao, sorted(todos.items())):
            g = nome.split("/")[0]
            conta.setdefault(g, {}).setdefault(st, 0)
            conta[g][st] += 1
            if st != "Approved":
                ruins.append(f"{nome} {i}: {st}")
    for g, c in conta.items():
        print(g, c)
    print("\n".join(ruins[:40]) or "tudo aprovado")
    sys.exit(1 if any("Rejected" in r for r in ruins) else 0)
