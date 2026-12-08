#!/usr/bin/env python3
"""Roube um Carro: uploads place.rbxl (python3 build.py first) to the game's place through Open Cloud. The proxy adds
the API key; this script never reads or prints it.

Refuses anything but the one universe/place pair of this game, read from config/ids.json (protection against
publishing over another game: Porto Solaris, Fazenda Amiga, ...).

usage: python3 tools/publicar.py --saved | --published | --renomear
  --saved      POST .../versions?versionType=Saved      (test it in Roblox: tools/testar_no_roblox.py)
  --published  POST .../versions?versionType=Published  (players get it)
  --renomear   PATCH the root place's displayName/description (the universe shows it) (NOME, DESCRICAO below)
Story: ROUBE-F
"""
import json, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from build import load_ids, publish_blockers  # noqa: E402

PAR = (10781707792, 111847059153946)  # the only pair this tool may touch
NOME = "Roube um Carro"
DESCRICAO = ("Compre carros na esteira, colecione 36 modelos em 8 raridades e roube os carros das outras garagens!\n"
             "Proteja a sua garagem com o portão, faça upgrades e aproveite os eventos especiais.\n"
             "Do Comum à Edição Limitada: quem monta a garagem mais rara do servidor?")


def curl(args):
    r = subprocess.run(["curl", "-sS", "-m", "300", "-w", "\n%{http_code}"] + args, capture_output=True, text=True)
    corpo, _, code = r.stdout.rpartition("\n")
    return code, corpo


def main(modo):
    ids = load_ids()
    u, p = int(ids.get("universo", 0)), int(ids.get("lugar", 0))
    if publish_blockers(ids) or (u, p) != PAR:
        sys.exit(f"recusado: config/ids.json aponta para {u}/{p}; este jogo só publica em {PAR[0]}/{PAR[1]}")
    if modo in ("--saved", "--published"):
        arq = ROOT / "place.rbxl"
        if not arq.exists():
            sys.exit("place.rbxl não existe: rode python3 build.py")
        tipo = "Saved" if modo == "--saved" else "Published"
        url = f"https://apis.roblox.com/universes/v1/{u}/places/{p}/versions?versionType={tipo}"
        code, corpo = curl(["-X", "POST", url, "-H", "Content-Type: application/octet-stream", "--data-binary", f"@{arq}"])
    elif modo == "--renomear":
        # the universe PATCH answered 403 "Scope not authorized"; the root place PATCH works (as in Chute e Rouba)
        url = f"https://apis.roblox.com/cloud/v2/universes/{u}/places/{p}?updateMask=displayName,description"
        code, corpo = curl(["-X", "PATCH", url, "-H", "Content-Type: application/json",
                            "--data-binary", json.dumps({"displayName": NOME, "description": DESCRICAO})])
    else:
        sys.exit(__doc__)
    print(f"HTTP {code}: {corpo[:400]}")
    sys.exit(0 if code.startswith("2") else 1)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "")
