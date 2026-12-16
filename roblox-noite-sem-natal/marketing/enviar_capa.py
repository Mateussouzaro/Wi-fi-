#!/usr/bin/env python3
"""NOITE SEM NATAL (copied from roblox-wild-waters/marketing/enviar_capa.py): uploads the owner's icon and thumbnail
(marketing/capa/, never committed) as Image assets and sets them and the description on the place (Open Cloud; the proxy
adds the API key, never read or printed here). icone_512.png = icone_src.png resized to 512 (marketing/capa/preparar).
Locked to place 134205211375844 (universe 10780913958). Story: NOITE-FATIA

usage: python3 marketing/enviar_capa.py marketing/capa
"""
import json, pathlib, subprocess, sys, time

PASTA = pathlib.Path(sys.argv[1])
USER = "7901217110"
LUGAR = "134205211375844"  # o único lugar que esta ferramenta mexe
assert LUGAR == "134205211375844"
IMAGENS = [
    ("icone_512.png", "Noite Sem Natal - icone", None),
    ("miniatura_1.png", "Noite Sem Natal - miniatura 1",
     "Vila de Natal coberta de neve à noite, com a árvore iluminada e uma figura sombria de máscara de porcelana"),
]
DESCRICAO = (
    "🎄 NOITE SEM NATAL 🎄 Survival horror cooperativo para 1 a 4 jogadores.\n"
    "❄️ Seu ônibus quebrou na entrada da Vila do Natal. As luzes ainda piscam, mas não há ninguém nas ruas.\n"
    "🔔 Ouça o sino: O Sombra está patrulhando as casas. Não deixe que ele veja a sua lanterna.\n"
    "🔑 Encontre as 3 chaves de latão, abra o portão da prefeitura e leia o Diário do Prefeito.\n"
    "🚪 Esconda-se em guarda-roupas e debaixo das camas, prenda a respiração e corra quando ele te vir.\n"
    "🤝 Reanime seus amigos caídos antes que seja tarde.\n"
    "📱 Feito para celular e computador. Capítulo 1: A Chegada."
)


def curl(args):
    return subprocess.run(["curl", "-s", "-m", "120"] + args, capture_output=True, text=True).stdout


def enviar(f, nome):
    req = json.dumps({"assetType": "Image", "displayName": nome, "description": "Noite Sem Natal",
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
