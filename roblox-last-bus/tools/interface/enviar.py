#!/usr/bin/env python3
"""enviar.py — envia as imagens da interface e das partículas ao Roblox (só as que mudaram) e grava os números em config/ids.json > imagens.
uso: python3 -I tools/interface/enviar.py [confere]      Story: LASTBUS-INTERFACE"""
import concurrent.futures as cf
import hashlib, importlib.util, json, os, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, "../.."))
IMG, IDS, REG = (os.path.join(RAIZ, p) for p in ("assets/interface", "config/ids.json", "assets/interface/envios.json"))
esp = importlib.util.spec_from_file_location("enviar_tex", os.path.join(AQUI, "../materiais/enviar.py"))
T = importlib.util.module_from_spec(esp)
esp.loader.exec_module(T)
T.TEX = IMG

if __name__ == "__main__":
    reg = json.load(open(REG)) if os.path.exists(REG) else {}
    if "confere" in sys.argv:
        for f, r in reg.items():
            o = json.loads(T.curl(T.API + f"assets/{r['id']}") or "{}")
            print(f, r["id"], (o.get("moderationResult") or {}).get("moderationState"))
        sys.exit()
    sha = {f: hashlib.sha256(open(os.path.join(IMG, f), "rb").read()).hexdigest()[:16] for f in sorted(os.listdir(IMG)) if f.endswith(".png")}
    pend = [f for f, h in sha.items() if reg.get(f, {}).get("sha") != h]
    print(len(pend), "a enviar", flush=True)
    with cf.ThreadPoolExecutor(3) as ex:
        for nome, i, st in ex.map(T.enviar, pend):
            print(nome, i, st, flush=True)
            if i:
                reg[nome] = {"id": i, "sha": sha[nome]}
    json.dump(reg, open(REG, "w"), indent=1)
    ids = json.load(open(IDS))
    ids["imagens"] = {f[:-4]: r["id"] for f, r in sorted(reg.items()) if f in sha}
    json.dump(ids, open(IDS, "w"), indent=2, ensure_ascii=False)
