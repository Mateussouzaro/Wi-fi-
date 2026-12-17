#!/usr/bin/env python3
"""Uploads the icon and the thumbnails as Image assets of the owner and sets them (and the description) on the place
(Open Cloud; the proxy adds the API key). The pictures come from marketing/icone.py and tests/render_livro.js
(see LEIA-ME.md). Prints every id; writes nothing to the repository.

usage: python3 marketing/enviar_capa.py <folder with icone_512.png, miniatura_livro.png, miniatura_menu.png>
"""
import json, pathlib, subprocess, sys, time

PASTA = pathlib.Path(sys.argv[1])
USER = "7901217110"
LUGAR = "116965007626839"
IMAGENS = [
    ("icone_512.png", "Wild Waters - icone", None),
    ("miniatura_1.png", "Wild Waters - miniatura 1",
     "Pescador na doca fisgando um peixe que salta da água, com lago, cachoeira e montanhas ao pôr do sol"),
    ("miniatura_2.png", "Wild Waters - miniatura 2",
     "Pescador na doca de madeira fisgando um peixe, com lancha, cabana e cachoeira ao fundo"),
]
DESCRICAO = (
    "🎣 WILD WATERS: REALISTIC FISHING 🎣\n"
    "🌲 Explore o Rio Esmeralda: floresta, cachoeira, pedras com musgo e montanhas ao entardecer.\n"
    "🚤 Pegue seu barco na doca e navegue pelo rio.\n"
    "🐟 Lance a linha, espere a mordida e vença a briga com o peixe na barra de tensão.\n"
    "⭐ Peixes de Comum a Lendário, com peso e tamanho diferentes em cada captura.\n"
    "💰 Venda suas capturas no peixeiro da doca e evolua.\n"
    "📱 Feito para celular e computador. Seu progresso é salvo!\n"
    "Novas regiões, barcos e peixes em breve."
)


def curl(args):
    return subprocess.run(["curl", "-s", "-m", "120"] + args, capture_output=True, text=True).stdout


def enviar(f, nome):
    req = json.dumps({"assetType": "Image", "displayName": nome, "description": "Wild Waters: Realistic Fishing",
                      "creationContext": {"creator": {"userId": USER}}})
    op = {}
    for tentativa in range(4):
        out = curl(["-X", "POST", "https://apis.roblox.com/assets/v1/assets", "--form-string", "request=" + req,
                    "-F", "fileContent=@" + str(f) + ";type=image/png"])
        try:
            op = json.loads(out)
        except Exception:
            op = {}
        if "path" in op:
            break
        print(f.name, "erro no envio", out[:300], flush=True)
        time.sleep(5 * (tentativa + 1))
    else:
        return None
    for _ in range(60):
        st = json.loads(curl(["https://apis.roblox.com/assets/v1/" + op["path"]]) or "{}")
        if st.get("done"):
            return st.get("response", {}).get("assetId")
        time.sleep(3)
    return None


def moderacao(aid):
    out = curl(["https://apis.roblox.com/assets/v1/assets/%s?readMask=moderationResult" % aid])
    return (json.loads(out or "{}").get("moderationResult") or {}).get("moderationState")


ids = {}
for arq, nome, _ in IMAGENS:
    ids[arq] = enviar(PASTA / arq, nome)
    print(arq, "->", ids[arq], flush=True)
if not all(ids.values()):
    sys.exit("faltou enviar uma imagem; o lugar não foi mexido")
for _ in range(40):  # the place shows an image only after it is approved
    estados = {a: moderacao(i) for a, i in ids.items()}
    if all(e != "Reviewing" for e in estados.values()):
        break
    time.sleep(15)
print("moderação:", estados, flush=True)
if any(e != "Approved" for e in estados.values()):
    sys.exit("alguma imagem não foi aprovada; o lugar não foi mexido")

pedido = {"assetId": LUGAR, "description": DESCRICAO, "icon": "assets/" + ids["icone_512.png"],
          "previews": [{"asset": "assets/" + ids[a], "altText": alt} for a, _, alt in IMAGENS if alt]}
out = curl(["-X", "PATCH", "https://apis.roblox.com/assets/v1/assets/%s?updateMask=description,icon,previews" % LUGAR,
            "--form-string", "request=" + json.dumps(pedido, ensure_ascii=False)])
print("PATCH:", out[:600])
print("agora:", curl(["https://apis.roblox.com/assets/v1/assets/%s?readMask=displayName,icon,previews" % LUGAR])[:600])
