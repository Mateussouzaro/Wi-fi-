#!/usr/bin/env python3
"""NOITE SEM NATAL (copied from Wild Waters): uploads place.rbxl (python3 build.py first) to the game's place through Open Cloud. The proxy adds
the API key; this script never reads or prints it.

Refuses anything but the one universe/place pair of this game, read from config/ids.json (protection against
publishing over another game) and every id in PROIBIDOS.

usage: python3 tools/publicar.py --saved | --published | --renomear
  --saved      POST .../versions?versionType=Saved; records the version and the sha256 of place.rbxl in
               production/qa/noite-versoes-saved.json (then: tools/testar_no_roblox.py <u> <p> <version>)
  --published  POST .../versions?versionType=Published  (players get it). REFUSED unless a Saved version of this very
               place.rbxl (same sha256) has production/qa/smoke-noite-<version>.json with ok=true (plan-v2 §1.6)
  --renomear   PATCH the root place's displayName/description (the universe shows it) (NOME, DESCRICAO below)
Story: NOITE-FATIA
"""
import hashlib, json, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from build import load_ids, publish_blockers  # noqa: E402

PAR = (10780913958, 134205211375844)  # the only pair this tool may touch
PROIBIDOS = {10781751037, 116965007626839, 10781707792, 10777067411, 10777060687, 10776836403, 7123596760}  # other games: never
QA = ROOT.parent / "production" / "qa"
SAVED = QA / "noite-versoes-saved.json"


def smoke_aprovado(sha):
    """The Saved version whose smoke passed for this exact place.rbxl, or None."""
    vers = json.loads(SAVED.read_text(encoding="utf-8")) if SAVED.exists() else {}
    for v, info in sorted(vers.items(), key=lambda kv: -int(kv[0])):
        sm = QA / f"smoke-noite-{v}.json"
        if info.get("sha256") != sha or not sm.exists():
            continue
        r = json.loads(sm.read_text(encoding="utf-8"))
        if r.get("ok") is True and str(r.get("versao")) == v and (r.get("universo"), r.get("lugar")) == tuple(map(str, PAR)):
            return v
    return None
NOME = "Noite Sem Natal"
DESCRICAO = ("Survival horror cooperativo de Natal para 1 a 3 jogadores. Entre num ônibus da garagem com seus amigos: "
             "a Vila do Natal ficou às escuras e algo anda pelas ruas tocando um sino. Encontre as chaves, leia o Diário do Prefeito e chegue à torre do relógio. Capítulo 1: A Chegada.")
SERVIDOR = 12  # Players.MaxPlayers (serverSize do lugar): o LOBBY enche os 4 ônibus de 3 (NOITE-LOBBY); a partida reservada
#              recebe só a sala (até 3) e manda qualquer excesso de volta (Partida.entrar)


def curl(args):
    r = subprocess.run(["curl", "-sS", "-m", "300", "-w", "\n%{http_code}"] + args, capture_output=True, text=True)
    corpo, _, code = r.stdout.rpartition("\n")
    return code, corpo


def main(modo):
    ids = load_ids()
    u, p = int(ids.get("universo", 0)), int(ids.get("lugar", 0))
    if u in PROIBIDOS or p in PROIBIDOS or publish_blockers(ids) or (u, p) != PAR:
        sys.exit(f"recusado: config/ids.json aponta para {u}/{p}; este jogo só publica em {PAR[0]}/{PAR[1]}")
    if modo in ("--saved", "--published"):
        arq = ROOT / "place.rbxl"
        if not arq.exists():
            sys.exit("place.rbxl não existe: rode python3 build.py")
        tipo = "Saved" if modo == "--saved" else "Published"
        sha = hashlib.sha256(arq.read_bytes()).hexdigest()
        if tipo == "Published":
            v = smoke_aprovado(sha)
            if not v:
                sys.exit("recusado: sem smoke real PASSOU numa versão Saved deste place.rbxl "
                         "(--saved -> tools/testar_no_roblox.py -> --published)")
            print(f"smoke real da versão Saved {v} PASSOU para este place.rbxl")
        url = f"https://apis.roblox.com/universes/v1/{u}/places/{p}/versions?versionType={tipo}"
        code, corpo = curl(["-X", "POST", url, "-H", "Content-Type: application/octet-stream", "--data-binary", f"@{arq}"])
    elif modo == "--renomear":
        # the universe PATCH answered 403 "Scope not authorized"; the root place PATCH works (as in Chute e Rouba)
        url = f"https://apis.roblox.com/cloud/v2/universes/{u}/places/{p}?updateMask=displayName,description,serverSize"
        code, corpo = curl(["-X", "PATCH", url, "-H", "Content-Type: application/json",
                            "--data-binary", json.dumps({"displayName": NOME, "description": DESCRICAO, "serverSize": SERVIDOR})])
    else:
        sys.exit(__doc__)
    print(f"HTTP {code}: {corpo[:400]}")
    if modo == "--saved" and code.startswith("2"):
        v = str(json.loads(corpo).get("versionNumber"))
        vers = json.loads(SAVED.read_text(encoding="utf-8")) if SAVED.exists() else {}
        vers[v] = {"sha256": sha}
        QA.mkdir(parents=True, exist_ok=True)
        SAVED.write_text(json.dumps(vers, indent=1) + "\n", encoding="utf-8")
        print(f"versão Saved {v} registrada; agora: python3 tools/testar_no_roblox.py {u} {p} {v}")
    sys.exit(0 if code.startswith("2") else 1)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "")
