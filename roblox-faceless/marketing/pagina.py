#!/usr/bin/env python3
"""Página do FACELESS [HORROR]: nome e descrição (marketing/descricao.txt) pela API de assets, como a capa; tamanho do servidor do lobby
pela API de lugares (a chave atual responde 403: falta a permissão de editar lugares). O proxy injeta a chave.
uso: python3 marketing/pagina.py ver | texto | servidor        Só toca no lugar deste jogo. Story: FACELESS-CAPA"""
import json, pathlib, subprocess, sys

U, P = 10780697961, 112805580385076  # the only pair this tool may touch
NOME, SERVIDOR = "FACELESS [HORROR]", 10  # lobby for 10 (design); each match runs in its own reserved server for 1-4
URL = f"https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}"
DESCRICAO = (pathlib.Path(__file__).parent / "descricao.txt").read_text(encoding="utf-8").strip()


def curl(args, corpo=None):
    r = subprocess.run(["curl", "-sS", "-m", "60", "-w", "\n%{http_code}"] + args + (["--data-binary", "@-"] if corpo else []),
                       input=corpo, capture_output=True, text=True)
    txt, _, code = r.stdout.rpartition("\n")
    return code, txt


def ver():
    code, txt = curl([URL])
    d = json.loads(txt)
    print(code, {k: d.get(k) for k in ("displayName", "serverSize", "updateTime")})
    print((d.get("description") or "")[:200])
    return d


def mudar(args, corpo=None):
    code, txt = curl(["-X", "PATCH"] + args, corpo)
    print("HTTP", code, "" if code == "200" else txt[:400])


if __name__ == "__main__":
    modo = (sys.argv[1:] or ["ver"])[0]
    if modo == "texto":
        pedido = json.dumps({"assetId": P, "displayName": NOME, "description": DESCRICAO}, ensure_ascii=False)
        mudar([f"https://apis.roblox.com/assets/v1/assets/{P}?updateMask=displayName,description", "--form-string", "request=" + pedido])
    elif modo == "servidor":
        mudar([URL + "?updateMask=serverSize", "-H", "Content-Type: application/json"], json.dumps({"serverSize": SERVIDOR}))
    d = ver()
    certo = {"texto": (d.get("displayName"), (d.get("description") or "").strip()) == (NOME, DESCRICAO), "servidor": d.get("serverSize") == SERVIDOR}
    sys.exit(0 if certo.get(modo, True) else 1)
