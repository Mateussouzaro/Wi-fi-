#!/usr/bin/env python3
"""Sound effects of the book menu (Diário de Bordo).

Made with ElevenLabs (the proxy adds the API key), uploaded as Audio assets of the owner (Open Cloud; the proxy adds
that key too) and recorded in data/sons.json; src/ReplicatedStorage/Shared/SonsLivro.luau gets name -> "rbxassetid://..."
(Livro.client.luau plays them by name and stays silent for a name it does not find). Resumable: a sound whose
description did not change is not made again.

usage: python3 tools/gerar_sons_livro.py <folder for the mp3 files> [name ...]
"""
import hashlib, json, os, pathlib, subprocess, sys, time

PASTA = pathlib.Path(sys.argv[1])
SO = set(sys.argv[2:])
PASTA.mkdir(parents=True, exist_ok=True)
RAIZ = pathlib.Path(__file__).resolve().parents[1]
SAIDA = RAIZ / "data" / "sons.json"
USER = "7901217110"  # the owner's Roblox account (same as the images)
# name: (description, seconds) -- each matches the moment it plays in LivroCena.T
SONS = {
    "cai": ("a heavy leather-bound hardcover book dropped flat onto a wooden desk, one soft solid thud, close up, indoors", 0.8),
    "abre": ("an old leather hardcover book being opened slowly, the cover creaks and the thick pages rustle softly", 1.4),
    "folha": ("a single page of thick old paper being turned in a book, a quick soft paper swish", 0.7),
    "caneta": ("a quill pen writing a quick short stroke on parchment paper, soft scratch", 0.5),
    "carimbo": ("a rubber ink stamp pressed firmly on a paper page on a wooden desk, one short muffled thump", 0.5),
    "vidro": ("a pane of glass cracking and then shattering into many pieces, bright tinkling shards falling, short", 1.6),
}

feitos = json.loads(SAIDA.read_text()) if SAIDA.exists() else {}


def curl(args, saida=None):
    cmd = ["curl", "-s", "-m", "300"] + args
    if saida:
        cmd += ["-o", str(saida), "-w", "%{http_code}"]
    return subprocess.run(cmd, capture_output=True, text=True).stdout


def duracao(f):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(f)], capture_output=True, text=True).stdout
    return round(float(out.strip()), 2)


def normalizar(f):
    """Peak-normalises to -1 dB (ElevenLabs returns some of these very quiet) into <name>_n.mp3."""
    out = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(f), "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    pico = float(out.split("max_volume:")[1].split("dB")[0])
    n = f.with_name(f.stem + "_n.mp3")
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(f), "-af", "volume=%.1fdB" % (-1.0 - pico),
                    "-b:a", "128k", str(n)], check=True)
    return n, pico


def enviar(nome, f):
    req = json.dumps({"assetType": "Audio", "displayName": "Porto Solaris livro " + nome, "description": "Porto Solaris - som do menu em livro: " + nome,
                      "creationContext": {"creator": {"userId": USER}}})
    op = {}
    for tentativa in range(4):
        out = curl(["-X", "POST", "https://apis.roblox.com/assets/v1/assets", "--form-string", "request=" + req,
                    "-F", "fileContent=@" + str(f) + ";type=audio/mpeg"])
        try:
            op = json.loads(out)
        except Exception:
            op = {}
        if "path" in op:
            break
        print(nome, "erro no envio", out[:300], flush=True)
        time.sleep(5 * (tentativa + 1))
    else:
        return None, None
    for _ in range(60):
        st = json.loads(curl(["https://apis.roblox.com/assets/v1/" + op["path"]]) or "{}")
        if st.get("done"):
            resp = st.get("response", {})
            return resp.get("assetId"), (resp.get("moderationResult") or {}).get("moderationState")
        time.sleep(3)
    return None, None


for nome, (texto, seg) in SONS.items():
    if SO and nome not in SO:
        continue
    h = hashlib.sha1(("%s|%s" % (texto, seg)).encode()).hexdigest()[:12]
    antes = feitos.get(nome, {})
    if antes.get("hash") == h and antes.get("id") and antes.get("norm"):
        continue
    f = PASTA / (nome + ".mp3")
    # the same description already made (only not normalised yet): reuse that file instead of paying for a new one
    if not (antes.get("hash") == h and f.exists()):
        corpo = json.dumps({"text": texto, "duration_seconds": seg, "prompt_influence": 0.6})
        codigo = curl(["-X", "POST", "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128",
                       "-H", "Content-Type: application/json", "--data-binary", corpo], f)
        if codigo != "200":
            print(nome, "ElevenLabs respondeu", codigo, f.read_text(errors="replace")[:300] if f.exists() else "", flush=True)
            continue
    n, pico = normalizar(f)
    d = duracao(n)
    aid, mod = enviar(nome, n)
    print(nome, d, "s, pico era %.1f dB ->" % pico, aid, mod, flush=True)
    if aid:
        feitos[nome] = {"id": str(aid), "dur": d, "hash": h, "mod": mod, "norm": True}
        SAIDA.write_text(json.dumps(feitos, indent=1, sort_keys=True, ensure_ascii=False))

linhas = ["-- GENERATED by tools/gerar_sons_livro.py: the book menu's sounds (ElevenLabs), uploaded to the owner's account.",
          "return {"]
for nome in sorted(feitos):
    linhas.append('\t%s = "rbxassetid://%s",' % (nome, feitos[nome]["id"]))
linhas.append("}")
(RAIZ / "src/ReplicatedStorage/Shared/SonsLivro.luau").write_text("\n".join(linhas) + "\n")
print("SonsLivro.luau:", len(feitos))
