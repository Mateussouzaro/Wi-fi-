#!/usr/bin/env python3
"""Envia as texturas ao Roblox (Open Cloud Assets; o proxy injeta a chave) e escreve o contrato lido por build.py.

python3 -I tools/materiais/enviar.py [--so N]
Só envia o que mudou (sha256). Ids em assets/materiais/ids_texturas.json; contrato em assets/materiais/materiais.json.
"""
import concurrent.futures as cf
import hashlib
import json
import os
import subprocess
import sys
import threading
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
MAT = os.path.normpath(os.path.join(AQUI, "../../assets/materiais"))
TEX = os.path.join(MAT, "tex")
IDS = os.path.join(MAT, "ids_texturas.json")
DONO = "7901217110"
API = "https://apis.roblox.com/assets/v1/"
trava = threading.Lock()


def curl(*a):
    return subprocess.run(["curl", "-s", "-m", "120", *a], capture_output=True, text=True).stdout


def enviar(nome):
    req = json.dumps({"assetType": "Image", "displayName": ("LB " + nome[:-4])[:50], "description": "Textura do cidade do LAST BUS",
                      "creationContext": {"creator": {"userId": DONO}}})
    erro = ""
    for t in range(5):
        out = curl("-X", "POST", API + "assets", "--form-string", "request=" + req, "-F", f"fileContent=@{os.path.join(TEX, nome)};type=image/png")
        try:
            op = json.loads(out)
        except ValueError:
            op = {}
        if "path" not in op:
            erro = out[:160]
            time.sleep(4 * (t + 1))
            continue
        for i in range(40):
            time.sleep(1.2 if i < 5 else 3)
            try:
                st = json.loads(curl(API + op["path"]) or "{}")
            except ValueError:
                continue
            if st.get("done"):
                r = st.get("response", {})
                if r.get("assetId"):
                    return nome, int(r["assetId"]), (r.get("moderationResult") or {}).get("moderationState")
                erro = json.dumps(st)[:160]
                break
    return nome, None, erro


def contrato(ids):
    """materiais.json: ids de cada mapa. Os herdados do FACELESS (mesma conta) só apontam para as fotos que já existem lá."""
    i = lambda n: ids[n]["id"] if n in ids else None
    rec = json.load(open(os.path.join(MAT, "receitas.json")))
    la = json.load(open(os.path.join(MAT, "../../../roblox-faceless/assets/materiais/materiais.json")))["materiais"]
    m = {}
    for k, v in rec.items():
        if v.get("de") == "faceless":
            m[k] = {**la[k], "nome": "LB_" + la[k]["nome"][3:]}
        else:
            m[k] = dict(nome=v["nome"], base=v["base"], studs=v["studs"], padrao=v["padrao"], cor=i(f"{k}_cor.png"), normal=i(f"{k}_normal.png"),
                        rugosidade=i(f"{k}_rugosidade.png"), metal=i(f"{k}_metal.png") if v["metal"] else None, alfa=v["alfa"], unico=bool(v.get("unico")), tom=v["tom"])
        if v.get("sombra") is False:
            m[k]["sombra"] = False
    json.dump({"materiais": m}, open(os.path.join(MAT, "materiais.json"), "w"), indent=1, ensure_ascii=False)
    return [k for k, v in m.items() if not v["cor"]]


if __name__ == "__main__":
    ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
    sha = {f: hashlib.sha256(open(os.path.join(TEX, f), "rb").read()).hexdigest()[:16] for f in sorted(os.listdir(TEX)) if f.endswith(".png") and not os.path.islink(os.path.join(TEX, f))}
    pend = [f for f, h in sha.items() if ids.get(f, {}).get("sha") != h]
    if "--so" in sys.argv:
        pend = pend[:int(sys.argv[sys.argv.index("--so") + 1])]
    print(len(pend), "a enviar", flush=True)
    t0, falhas = time.time(), []
    with cf.ThreadPoolExecutor(6) as ex:
        for f in cf.as_completed([ex.submit(enviar, n) for n in pend]):
            n, a, st = f.result()
            if a:
                with trava:
                    ids[n] = {"id": a, "sha": sha[n], "mod": st}
                    json.dump(ids, open(IDS, "w"), indent=0, sort_keys=True)
            else:
                falhas.append((n, st))
                print("FALHOU", n, st, flush=True)
    faltam = contrato(ids)
    print(f"{len(pend) - len(falhas)} enviadas em {time.time() - t0:.0f} s; sem id: {len(faltam)}; estados: {sorted({v['mod'] or '-' for v in ids.values()})}")
