#!/usr/bin/env python3
"""Página do LAST BUS no Roblox: nome e descrição (marketing/descricao.txt), capa e miniaturas, tudo pela API de assets. O proxy injeta a chave.
O nome e a descrição que o público vê são os da experiência: mudam pelo lugar principal na API v2 (permissão universe.place:write). Nota de
conteúdo e aparelhos liberados só o dono muda no site. Só toca no lugar deste jogo.
uso: python3 marketing/pagina.py ver | texto | capa PASTA | voltar        (PASTA tem icone.png e miniatura_N.png)   Story: LASTBUS-PAGINA"""
import json, pathlib, subprocess, sys, time

U, P, USER = 10781707792, 111847059153946, "7901217110"  # the only place this tool may touch
NOME = "LAST BUS: Fuja do Tornado"
AQUI = pathlib.Path(__file__).resolve().parent
DESCRICAO = (AQUI / "descricao.txt").read_text(encoding="utf-8").strip()
REG = AQUI / "capa.json"
ALT = {"miniatura_1.png": "Um ônibus urbano velho foge por uma avenida brasileira com um tornado gigante logo atrás",
       "miniatura_2.png": "O ônibus parado num posto de gasolina enquanto a tempestade se aproxima",
       "miniatura_3.png": "O interior do ônibus com cozinha, bancada de oficina e enfermaria"}
API = "https://apis.roblox.com/assets/v1/"


def curl(args):
    r = subprocess.run(["curl", "-sS", "-m", "120", "-w", "\n%{http_code}"] + args, capture_output=True, text=True)
    txt, _, code = r.stdout.rpartition("\n")
    return code, txt


def le(campos):
    return json.loads(curl([f"{API}assets/{P}?readMask={campos}"])[1] or "{}")


def ver():
    code, txt = curl([f"https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}"])
    d = json.loads(txt)
    _, t = curl([f"https://apis.roblox.com/cloud/v2/universes/{U}"])
    u = json.loads(t)
    q = le("icon,previews")
    print({k: d.get(k) for k in ("displayName", "serverSize", "updateTime")}, {k: u.get(k) for k in ("displayName", "visibility", "ageRating", "mobileEnabled", "consoleEnabled")})
    print("capa:", q.get("icon"), [x.get("asset") for x in q.get("previews", [])])
    print((u.get("description") or "")[:120].replace("\n", " "))
    return u


def mudar(campos, corpo):
    code, txt = curl(["-X", "PATCH", f"{API}assets/{P}?updateMask={campos}", "--form-string", "request=" + json.dumps({"assetId": P, **corpo}, ensure_ascii=False)])
    print("HTTP", code, "" if code == "200" else txt[:400])
    return code == "200"


def texto():
    """nome e descrição da experiência (os que aparecem na página pública)."""
    def poe(nome, desc):
        code, txt = curl(["-X", "PATCH", f"https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}?updateMask=displayName,description",
                          "-H", "Content-Type: application/json", "--data", json.dumps({"displayName": nome, "description": desc}, ensure_ascii=False)])
        print("HTTP", code, "" if code == "200" else txt[:300])
        return code == "200"

    def publico():
        u = json.loads(curl([f"https://apis.roblox.com/cloud/v2/universes/{U}"])[1] or "{}")
        return u.get("displayName") == NOME and (u.get("description") or "").strip() == DESCRICAO
    if not poe(NOME, DESCRICAO):
        return False
    if not publico():  # o lugar já tinha este nome: sem mudança o Roblox não repassa à experiência; muda um pouco e volta
        ok = poe(NOME.split(":")[0], DESCRICAO.splitlines()[0])
        time.sleep(3)
        ok = poe(NOME, DESCRICAO) and ok
        for _ in range(8):
            if publico():
                return ok
            time.sleep(4)
        return False
    return True


def enviar(f):
    req = json.dumps({"assetType": "Image", "displayName": f"LAST BUS - {f.stem}", "description": "LAST BUS", "creationContext": {"creator": {"userId": USER}}}, ensure_ascii=False)
    code, txt = curl(["-X", "POST", API + "assets", "--form-string", "request=" + req, "-F", f"fileContent=@{f};type=image/png"])
    op = json.loads(txt).get("path") if code == "200" else sys.exit(f"{f.name}: HTTP {code} {txt[:300]}")
    for _ in range(60):
        st = json.loads(curl([API + op])[1] or "{}")
        if st.get("done"):
            return st["response"]["assetId"]
        time.sleep(3)
    sys.exit(f"{f.name}: o envio não terminou")


def aprovada(aid):
    for _ in range(40):
        s = (json.loads(curl([f"{API}assets/{aid}?readMask=moderationResult"])[1] or "{}").get("moderationResult") or {}).get("moderationState")
        if s in ("Approved", "Rejected"):
            return s == "Approved"
        time.sleep(4)
    return False


def capa(pasta):
    antes = le("icon,previews")
    J = json.loads(REG.read_text()) if REG.exists() else {"historico": []}
    J["historico"].append({"icon": antes.get("icon"), "previews": antes.get("previews", [])})
    ids = {f.name: enviar(f) for f in sorted(pasta.glob("*.png")) if f.name == "icone.png" or f.name in ALT}
    for n, i in ids.items():
        print(n, i, "aprovada" if aprovada(i) else sys.exit(f"{n} não foi aprovada pela Roblox: a página fica como estava"))
    J["atual"] = ids
    REG.write_text(json.dumps(J, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    novo = {}
    if "icone.png" in ids:
        novo["icon"] = f"assets/{ids['icone.png']}"
    mini = [{"asset": f"assets/{i}", "altText": ALT[n]} for n, i in ids.items() if n in ALT]
    if mini:
        novo["previews"] = mini
    return mudar(",".join(novo), novo)


if __name__ == "__main__":
    modo = (sys.argv[1:] or ["ver"])[0]
    ok = True
    if modo == "texto":
        ok = texto()
    elif modo == "capa":
        ok = capa(pathlib.Path(sys.argv[2]))
    elif modo == "voltar":
        h = json.loads(REG.read_text())["historico"][-1]
        ok = mudar("icon,previews", h)
    d = ver()
    sys.exit(0 if ok and (modo != "texto" or d.get("displayName") == NOME) else 1)
