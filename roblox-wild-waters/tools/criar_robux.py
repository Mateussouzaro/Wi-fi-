#!/usr/bin/env python3
"""criar_robux.py — creates the Wild Waters game passes and developer products through Open Cloud (Story: WILD-LOJAS).

Official endpoints (create.roblox.com/docs/cloud/reference/features/game-passes and .../developer-products, BETA):
  POST https://apis.roblox.com/game-passes/v1/universes/{u}/game-passes                 (scope game-pass:write)
  POST https://apis.roblox.com/developer-products/v2/universes/{u}/developer-products   (scope developer-product:write)
  multipart/form-data: name, description, isForSale, price (Robux), imageFile (optional)
Idempotent: lists the existing ones (GET .../creator) and reuses an item with the same name; never creates twice.
Writes the ids to config/ids.json ("passes" / "produtos"); an id that could not be created stays 0 ("Em breve").
The agent proxy adds the API key: this script never reads or prints it.

usage (from roblox-wild-waters/): python3 tools/criar_robux.py
"""
import json, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
IDS = ROOT / "config" / "ids.json"
U = 10781751037
# chave, tipo, nome, descrição, preço sugerido (Robux), à venda já (barco VIP só quando a malha existir)
ITENS = [
    ("vip_esportiva", "passe", "Lancha esportiva VIP", "Lancha VIP exclusiva: a mais rápida do rio.", 399, False),
    ("vip_exploracao", "passe", "Barco de exploração VIP", "Barco VIP estável com 5 lugares e muita carga.", 499, False),
    ("molinete_lendario", "passe", "Molinete lendário", "Puxa mais rápido, aguenta mais tensão e dá um pouco mais de sorte.", 249, True),
    ("isca_dourada", "produto", "Isca dourada (10)", "Pacote de 10 iscas douradas: mais chance de peixes raros.", 49, True),
]
BASE = {"passe": f"https://apis.roblox.com/game-passes/v1/universes/{U}/game-passes",
        "produto": f"https://apis.roblox.com/developer-products/v2/universes/{U}/developer-products"}
LISTA = {"passe": "gamePasses", "produto": "developerProducts"}
IDCAMPO = {"passe": ("gamePassId", "id"), "produto": ("productId", "id")}


def curl(args):
    r = subprocess.run(["curl", "-sS", "-m", "60", "-w", "\n%{http_code}"] + args, capture_output=True, text=True)
    corpo, _, code = r.stdout.rpartition("\n")
    return int(code or 0), corpo


def existentes(tipo):
    code, corpo = curl([BASE[tipo] + "/creator?pageSize=50"])
    if code != 200:
        return None, f"HTTP {code}: {corpo[:160]}"
    return {x.get("name"): x for x in json.loads(corpo).get(LISTA[tipo], [])}, None


def ident(tipo, x):
    for k in IDCAMPO[tipo]:
        if x.get(k):
            return int(x[k])
    return 0


def main():
    ids = json.loads(IDS.read_text(encoding="utf-8"))
    grupo = {"passe": ids.setdefault("passes", {}), "produto": ids.setdefault("produtos", {})}
    relatorio = []
    cache = {}
    for chave, tipo, nome, desc, preco, venda in ITENS:
        grupo[tipo].setdefault(chave, 0)
        if grupo[tipo][chave]:
            relatorio.append(f"{chave}: já tem id {grupo[tipo][chave]}")
            continue
        if tipo not in cache:
            cache[tipo] = existentes(tipo)
        lista, erro = cache[tipo]
        if lista is None:
            relatorio.append(f"{chave}: sem acesso ({erro}) -> id 0, passo manual")
            continue
        if nome in lista:
            grupo[tipo][chave] = ident(tipo, lista[nome])
            relatorio.append(f"{chave}: reaproveitado {grupo[tipo][chave]}")
            continue
        code, corpo = curl(["-X", "POST", BASE[tipo], "--form-string", f"name={nome}", "--form-string", f"description={desc}",
                            "--form-string", f"isForSale={'true' if venda else 'false'}", "--form-string", f"price={preco}"])
        if code // 100 == 2:
            grupo[tipo][chave] = ident(tipo, json.loads(corpo))
            relatorio.append(f"{chave}: criado {grupo[tipo][chave]} ({preco} R$, à venda={venda})")
        else:
            relatorio.append(f"{chave}: falhou HTTP {code}: {corpo[:160]} -> id 0, passo manual")
    IDS.write_text(json.dumps(ids, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print("\n".join(relatorio))


if __name__ == "__main__":
    sys.exit(main())
