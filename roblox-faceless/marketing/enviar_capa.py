#!/usr/bin/env python3
"""FACELESS: envia a capa e as três thumbnails do dono (marketing/capa/, fora do git) como imagens e põe na página do jogo.
Open Cloud; a chave entra pelo proxy e nunca é lida nem impressa. Só mexe no lugar 112805580385076. Story: FACELESS-CAPA

python3 marketing/enviar_capa.py marketing/capa            envia, espera a moderação e troca
python3 marketing/enviar_capa.py --voltar                  devolve a capa anterior (marketing/capa.json)
"""
import json
import pathlib
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

USER, LUGAR = "7901217110", "112805580385076"
AQUI = pathlib.Path(__file__).resolve().parent / "capa.json"
IMAGENS = [
    ("icone_flor_512.png", "FACELESS - icone (rosto aberto)", None),  # escolhida pelo dono em 23/12; a de antes era icone_512.png
    ("miniatura_1.png", "FACELESS - miniatura 1", "Quatro jogadores olham o letreiro do Hotel Blackwood sob a lua; uma criatura alta e sem rosto olha para você"),
    ("miniatura_2.png", "FACELESS - miniatura 2", "Criatura alta e sem rosto, de uniforme rasgado, parada no corredor dos quartos do hotel"),
    ("miniatura_3.png", "FACELESS - miniatura 3", "A rua do Hotel Blackwood à noite, com o letreiro em néon e a criatura entre os jogadores"),
]


def curl(args):
    return subprocess.run(["curl", "-s", "-m", "120"] + args, capture_output=True, text=True).stdout


def le(campos):
    return json.loads(curl(["https://apis.roblox.com/assets/v1/assets/%s?readMask=%s" % (LUGAR, campos)]) or "{}")


def enviar(f, nome):
    req = json.dumps({"assetType": "Image", "displayName": nome, "description": "FACELESS", "creationContext": {"creator": {"userId": USER}}})
    for n in range(4):
        out = curl(["-X", "POST", "https://apis.roblox.com/assets/v1/assets", "--form-string", "request=" + req, "-F", "fileContent=@" + str(f) + ";type=image/png"])
        try:
            op = json.loads(out)
        except ValueError:
            op = {}
        if "path" in op:
            break
        print(f.name, "erro no envio", out[:300], flush=True)
        time.sleep(5 * (n + 1))
    else:
        return None
    for _ in range(60):
        st = json.loads(curl(["https://apis.roblox.com/assets/v1/" + op["path"]]) or "{}")
        if st.get("done"):
            return st.get("response", {}).get("assetId")
        time.sleep(3)


def moderacao(aid):
    return (json.loads(curl(["https://apis.roblox.com/assets/v1/assets/%s?readMask=moderationResult" % aid]) or "{}").get("moderationResult") or {}).get("moderationState")


def troca(icone, previas):
    pedido = {"assetId": LUGAR, "icon": icone, "previews": previas}
    print("troca:", curl(["-X", "PATCH", "https://apis.roblox.com/assets/v1/assets/%s?updateMask=icon,previews" % LUGAR, "--form-string", "request=" + json.dumps(pedido, ensure_ascii=False)])[:300])
    d = le("icon,previews")
    print("agora:", d.get("icon"), [p.get("asset") for p in d.get("previews", [])])
    return d.get("icon") == icone


if __name__ == "__main__":
    J = json.load(open(AQUI)) if AQUI.exists() else {}
    if sys.argv[1] == "--voltar":
        sys.exit(0 if troca(J["anterior"]["icon"], J["anterior"]["previews"]) else 1)
    P = pathlib.Path(sys.argv[1])
    d = le("icon,previews")
    ids = J.setdefault("enviadas", {})
    if d["icon"] != "assets/%s" % ids.get(IMAGENS[0][0]):  # guarda como a página estava antes desta troca
        J.setdefault("primeira", J.get("anterior"))
        J["anterior"] = {"icon": d["icon"], "previews": d["previews"]}
    faltam = [(a, n) for a, n, _ in IMAGENS if a not in ids]
    with ThreadPoolExecutor(2) as ex:
        for (a, _), i in zip(faltam, ex.map(lambda t: enviar(P / t[0], t[1]), faltam)):
            if i:
                ids[a] = i
    json.dump(J, open(AQUI, "w"), indent=1)
    print("enviadas:", ids, flush=True)
    if len(ids) < len(IMAGENS):
        sys.exit("faltou enviar uma imagem; a página não foi mexida")
    for _ in range(80):
        est = {a: moderacao(i) for a, i in ids.items()}
        if all(e != "Reviewing" for e in est.values()):
            break
        time.sleep(15)
    print("moderação:", est, flush=True)
    if any(e != "Approved" for e in est.values()):
        sys.exit("alguma imagem não foi aprovada; a página não foi mexida")
    ok = troca("assets/" + ids[IMAGENS[0][0]], [{"asset": "assets/" + ids[a], "altText": alt} for a, _, alt in IMAGENS if alt])
    sys.exit(0 if ok else "a página não confirmou a capa nova")
