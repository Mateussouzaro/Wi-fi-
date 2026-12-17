#!/usr/bin/env python3
"""Uploads the icon and the thumbnails as Image assets of the owner and sets them (and the description) on the place
(Open Cloud; the proxy adds the API key). The pictures come from marketing/icone.py and tests/render_livro.js
(see LEIA-ME.md). Prints every id; writes nothing to the repository.

usage: python3 marketing/enviar_capa.py <folder with icone_512.png, miniatura_livro.png, miniatura_menu.png>
"""
import json, pathlib, subprocess, sys, time

PASTA = pathlib.Path(sys.argv[1])
USER = "7901217110"
LUGAR = "91632191355714"
IMAGENS = [
    ("icone_512.png", "Porto Solaris - icone", None),
    ("miniatura_livro.png", "Porto Solaris - miniatura Diario de Bordo",
     "O Diário de Bordo do Porto Solaris, um livro de capa azul e dourada, fechado na mesa"),
    ("miniatura_menu.png", "Porto Solaris - miniatura menu",
     "O Diário de Bordo aberto: Jogar, Configurações, Sobre e Ajuda, e o desenho do porto ao entardecer"),
]
DESCRICAO = (
    "🚗 PORTO SOLARIS: CARROS E ENCONTRO 🚗\n"
    "📖 Comece pelo Diário de Bordo: abra o livro, escolha seu carro e pegue a estrada.\n"
    "🏁 13 carros para comprar, da rua aos supercarros.\n"
    "🎨 Pinte a carroceria e as rodas do seu carro.\n"
    "💰 Ganhe Solaris$ dirigindo rápido.\n"
    "🌅 Dirija pela cidade: ruas com semáforos, o porto com navios e guindaste, a praia com coqueiros e o "
    "estacionamento do Encontro.\n"
    "📱 Feito para celular: botões grandes para chamar, virar e guardar o carro.\n"
    "Seu progresso é salvo!"
)


def curl(args):
    return subprocess.run(["curl", "-s", "-m", "120"] + args, capture_output=True, text=True).stdout


def enviar(f, nome):
    req = json.dumps({"assetType": "Image", "displayName": nome, "description": "Porto Solaris: Carros e Encontro",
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
