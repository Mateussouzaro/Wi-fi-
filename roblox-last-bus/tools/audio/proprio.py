#!/usr/bin/env python3
"""O áudio próprio do jogo, tudo num arquivo só (um envio): as falas da Rádio Estrada, a conversa enrolada dos sobreviventes (palavras que não
existem, só a melodia da fala: o texto está no balão), os passos (asfalto e chão do ônibus), o aviso de tarefa feita, o bipe do painel e o da marcha à ré. Cada pedaço vira um trecho { começo, fim } de assets/audio/proprio.json, que o build.py
leva a Shared/Sons.

As falas saem do texto de Shared/Textos.RADIO (a mesma legenda que aparece na tela), lidas pelo Piper com a voz pt_BR cadu (CC0); passos e
bipes são sintetizados abaixo.
  <python com piper> tools/audio/proprio.py --voz PASTA   grava duas tomadas de cada fala nova ou mudada em PASTA (MODELOS = pasta das vozes)
  python3 tools/audio/proprio.py --monta PASTA            escolhe as tomadas (PASTA/escolha.json), monta assets/audio/proprio.ogg e proprio.json
  python3 tools/audio/proprio.py --enviar                 envia ao Roblox (a chave vem do proxy; nada é lido nem impresso)
Story: LASTBUS-SONS
"""
import hashlib, json, os, pathlib, re, subprocess, sys

RAIZ = pathlib.Path(__file__).resolve().parents[2]
SAIDA, MAPA = RAIZ / "assets/audio/proprio.ogg", RAIZ / "assets/audio/proprio.json"
FS = 32000
# ritmo de cada fala: 1 = normal, menor = mais depressa. As urgentes correm
RITMO = {"boiada": .92, "tornadinho": .92, "fervendo": .94, "aqui": .84, "perto": .9, "portao": .82, "poste": .92, "chamada": .95, "tunel": .92, "tombou": .95, "papo4": 1.05, "vitoria": 1.02, "derrota": 1.08}


# frases inventadas: a = voz de homem (faber); b = as mesmas gravadas mais devagar e subidas de tom (mulheres e criança)
ENROLADO = ["Balê dorimi tucanê.", "Narubi, solê tapicá!", "Lemorá bidu vanico?", "Tepalô mirená.", "Ô, rabilô demunê lacá.", "Vicu damorê, lipatu nê!"]
SOBE = 1.3


def falas():
    t = (RAIZ / "src/ReplicatedStorage/Shared/Textos.luau").read_text(encoding="utf-8")
    bloco = t[t.index("T.RADIO = {"):]
    bloco = bloco[:bloco.index("\n}")]
    return dict(re.findall(r'^\t(\w+) = "(.*)",$', bloco, re.M))


def novas(pasta):
    """Falas que ainda não têm tomada com este texto (textos.json lembra o que foi gravado)"""
    f = pasta / "textos.json"
    feito = json.loads(f.read_text()) if f.exists() else {}
    return {k: t for k, t in falas().items() if feito.get(k) != t}


def voz(pasta):
    import wave
    from piper import PiperVoice, SynthesisConfig
    v = PiperVoice.load(os.environ["MODELOS"] + "/pt_BR-cadu-medium.onnx")
    for k, texto in novas(pasta).items():
        for s, (a, b) in enumerate(((.6, .5), (.75, .65))):
            with wave.open(str(pasta / f"{k}_{s}.wav"), "wb") as w:
                v.synthesize_wav(texto, w, syn_config=SynthesisConfig(length_scale=RITMO.get(k, .97), noise_scale=a, noise_w_scale=b, normalize_audio=True))


def enrola(pasta):
    """Grava as frases inventadas -> PASTA/enrola_<a|b>_<n>.wav"""
    import wave
    from piper import PiperVoice, SynthesisConfig
    v = PiperVoice.load(os.environ["MODELOS"] + "/pt_BR-faber-medium.onnx")
    for n, texto in enumerate(ENROLADO):
        for q, passo in (("a", .82), ("b", .82 * SOBE)):
            with wave.open(str(pasta / f"enrola_{q}_{n + 1}.wav"), "wb") as w:
                v.synthesize_wav(texto, w, syn_config=SynthesisConfig(length_scale=passo, noise_scale=.7, noise_w_scale=.7, normalize_audio=True))


def confere(pasta):
    """Transcreve cada tomada e fica com a que se entende melhor -> escolha.json"""
    import difflib, unicodedata
    import numpy as np
    import scipy.io.wavfile as wf
    import scipy.signal as sg
    from faster_whisper import WhisperModel
    m = WhisperModel("small", device="cpu", compute_type="int8", cpu_threads=4)
    limpa = lambda t: re.sub(r"[^a-z0-9 ]", "", "".join(c for c in unicodedata.normalize("NFD", t.lower().replace("10", "dez")) if unicodedata.category(c) != "Mn")).split()
    f, t = pasta / "escolha.json", pasta / "textos.json"
    escolha, feito = (json.loads(q.read_text()) if q.exists() else {} for q in (f, t))
    for k, texto in novas(pasta).items():
        notas = []
        for s in (0, 1):
            fs, x = wf.read(pasta / f"{k}_{s}.wav")
            x = sg.resample_poly(x.astype("float32") / 32768, 16000, fs).astype("float32")
            seg, _ = m.transcribe(x, language="pt", beam_size=3)
            ouviu = " ".join(z.text.strip() for z in seg)
            notas.append((difflib.SequenceMatcher(None, limpa(texto), limpa(ouviu)).ratio(), -s, ouviu))
            if notas[0][0] > .97:
                break
        n = max(notas)
        escolha[k], feito[k] = -n[1], texto
        print(f"{k:12s} {n[0]:.2f} tomada {-n[1]} | {n[2]}", flush=True)
    f.write_text(json.dumps(escolha))
    t.write_text(json.dumps(feito, ensure_ascii=False))


# ---------------------------------------------------------------------------------------------------------------- síntese
def monta(pasta):
    import numpy as np
    import scipy.io.wavfile as wf
    import scipy.signal as sg
    rng = np.random.default_rng(10)

    def passa(x, lo=None, hi=None, ordem=3):
        if lo: x = sg.sosfilt(sg.butter(ordem, lo, "hp", fs=FS, output="sos"), x)
        if hi: x = sg.sosfilt(sg.butter(ordem, hi, "lp", fs=FS, output="sos"), x)
        return x

    def ruido(s): return rng.standard_normal(int(s * FS))

    def tempo(s): return np.arange(int(s * FS)) / FS

    def aperta(x, lim=.14, razao=4):
        n = int(.012 * FS)
        env = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same")) + 1e-6
        g = np.where(env > lim, (env / lim) ** (1 / razao - 1), 1)
        return x * np.convolve(g, np.ones(n) / n, "same")

    def radio(k, s):
        """voz -> alto-falante pequeno de painel: sem grave nem agudo, um pouco saturada, com chiado e o estalo de quem aperta o botão"""
        fs, x = wf.read(pasta / f"{k}_{s}.wav")
        x = sg.resample_poly(x.astype(float) / 32768, FS // 50, fs // 50)
        e = np.convolve(np.abs(x), np.ones(400) / 400, "same")
        i = np.flatnonzero(e > .012 * np.abs(x).max())
        x = x[max(0, i[0] - int(.02 * FS)):min(len(x), i[-1] + int(.06 * FS))]
        x = aperta(x / np.abs(x).max())
        y = passa(x, 330, 3900)
        y = np.tanh(y / np.abs(y).max() * 2.1)
        y = passa(y, 300, 4600, 2)
        y /= np.sqrt((y ** 2).mean())
        antes, depois = int(.14 * FS), int(.2 * FS)
        y = np.concatenate([np.zeros(antes), y, np.zeros(depois)])
        ch = passa(rng.standard_normal(len(y)), 700, 5200, 2)
        ch *= 1 + .5 * np.interp(np.arange(len(y)), np.linspace(0, len(y), 60), rng.standard_normal(60))
        y = y + ch * .055
        t = tempo(.05)
        clique = (np.sin(2 * np.pi * 900 * t) * np.exp(-t * 180) + ruido(.05) * .7 * np.exp(-t * 220)) * 1.6
        y[:len(clique)] += clique
        y[-len(clique):] += clique * .7
        r = int(.02 * FS)
        y[:r] *= np.linspace(0, 1, r)
        y[-r:] *= np.linspace(1, 0, r)
        return y * .16

    def fala_enrolada(q, n):
        """a voz da pessoa, ao vivo: sem os silêncios das pontas, aparada; a versão b sobe de tom e volta ao ritmo normal"""
        fs, x = wf.read(pasta / f"enrola_{q}_{n}.wav")
        x = sg.resample_poly(x.astype(float) / 32768, int(FS / 50 / (SOBE if q == "b" else 1)), fs // 50)
        e = np.convolve(np.abs(x), np.ones(400) / 400, "same")
        i = np.flatnonzero(e > .015 * np.abs(x).max())
        x = x[max(0, i[0] - int(.01 * FS)):min(len(x), i[-1] + int(.04 * FS))]
        x = passa(aperta(x / np.abs(x).max()), 140, 9000)
        r = int(.012 * FS)
        x[:r] *= np.linspace(0, 1, r)
        x[-r:] *= np.linspace(1, 0, r)
        return x / np.sqrt((x ** 2).mean()) * .13

    def passo(metal, forte):
        """uma pisada: calcanhar grave, sola arrastando; no ônibus a chapa do piso responde"""
        d = .34 if metal else .24
        t = tempo(d)
        x = np.zeros(len(t))
        f = rng.uniform(70, 95)
        x += np.sin(2 * np.pi * f * t * (1 - .5 * t)) * np.exp(-t * rng.uniform(38, 52)) * .9
        x += passa(rng.standard_normal(len(t)), 260, 2100) * np.exp(-t * rng.uniform(60, 90)) * 1.1
        at = rng.uniform(.045, .075)
        ponta = np.where(t > at, np.exp(-(t - at) * rng.uniform(55, 80)), 0)
        x += passa(rng.standard_normal(len(t)), 700, 5200) * ponta * rng.uniform(.35, .6)
        if metal:
            for q in range(5):
                x += np.sin(2 * np.pi * rng.uniform(170, 780) * t + rng.uniform(0, 6)) * np.exp(-t * rng.uniform(16, 34)) * .16
        x[-int(.02 * FS):] *= np.linspace(1, 0, int(.02 * FS))
        return x / np.abs(x).max() * (.5 if forte else .4)

    def certo():
        """tarefa feita: duas notas de lâmina, curtas"""
        t = tempo(.75)
        x = np.zeros(len(t))
        for atraso, f in ((0, 784), (.085, 1175)):
            u = np.maximum(0, t - atraso)
            liga = t >= atraso
            for h, a, q in ((1, 1, 7), (2.76, .35, 14), (5.4, .16, 26)):
                x += np.sin(2 * np.pi * f * h * u) * np.exp(-u * q) * a * liga
        x[:60] *= np.linspace(0, 1, 60)
        return x / np.abs(x).max() * .4

    def bipe(f, ligado, desligado, vezes, forma=.3):
        um = tempo(ligado)
        x = np.sin(2 * np.pi * f * um) + forma * np.sin(2 * np.pi * 3 * f * um)
        r = int(.004 * FS)
        x[:r] *= np.linspace(0, 1, r)
        x[-r:] *= np.linspace(1, 0, r)
        x = np.concatenate([np.concatenate([x, np.zeros(int(desligado * FS))]) for _ in range(vezes)])
        return x / np.abs(x).max() * .3

    escolha = json.loads((pasta / "escolha.json").read_text())
    partes = [(f"radio_voz.{k}", radio(k, escolha[k])) for k in falas()]
    partes += [(f"conversa_{q}.{n + 1}", fala_enrolada(q, n + 1)) for q in "ab" for n in range(len(ENROLADO))]
    partes += [(f"passo_chao.{i + 1}", passo(False, i % 2 == 0)) for i in range(6)]
    partes += [(f"passo_metal.{i + 1}", passo(True, i % 2 == 0)) for i in range(6)]
    partes += [("certo.1", certo()), ("alarme.1", bipe(1950, .11, .09, 4)), ("bipe_re.1", bipe(1180, .42, .4, 1, .12))]
    faixa, mapa, t = [np.zeros(int(.2 * FS))], {}, .2
    vao = np.zeros(int(.22 * FS))
    for k, x in partes:
        nome, qual = k.split(".")
        x = np.clip(x, -.97, .97)
        mapa.setdefault(nome, {})[qual] = [round(t, 3), round(t + len(x) / FS, 3)]
        faixa += [x, vao]
        t += (len(x) + len(vao)) / FS
    y = np.concatenate(faixa)
    wav = SAIDA.with_suffix(".wav")
    wf.write(wav, FS, (y * 32767).astype("int16"))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(SAIDA)], check=True)
    wav.unlink()
    velho = json.loads(MAPA.read_text()) if MAPA.exists() else {}
    velho["trechos"] = mapa
    velho.setdefault("id", 0)
    velho.setdefault("hash", "")
    MAPA.write_text(json.dumps(velho, indent=1) + "\n")
    print(f"{len(partes)} trechos, {len(y) / FS:.1f} s, {SAIDA.stat().st_size // 1024} KB")


def mandar(nome, arq):
    """-> (id, moderação) ou (None, motivo). Mesma API das texturas; a chave é posta pelo proxy."""
    import time
    api = "https://apis.roblox.com/assets/v1/"
    curl = lambda *a: subprocess.run(["curl", "-s", "-m", "120", *a], capture_output=True, text=True).stdout
    req = json.dumps({"assetType": "Audio", "displayName": nome, "description": "som original de jogo", "creationContext": {"creator": {"userId": "7901217110"}}})
    out = curl("-X", "POST", api + "assets", "--form-string", "request=" + req, "-F", f"fileContent=@{arq};type=audio/ogg")
    try:
        op = json.loads(out)
    except ValueError:
        op = {}
    if "path" not in op:
        return None, out[:300]
    for _ in range(40):
        time.sleep(2)
        try:
            st = json.loads(curl(api + op["path"]) or "{}")
        except ValueError:
            continue
        if st.get("done"):
            r = st.get("response", {})
            return r.get("assetId"), (r.get("moderationResult") or {}).get("moderationState") or json.dumps(st)[:200]
    return None, "sem resposta: " + op["path"]


def enviar():
    h = hashlib.sha256(SAIDA.read_bytes()).hexdigest()[:12]
    m = json.loads(MAPA.read_text())
    if m["hash"] == h and m["id"]:
        print("já enviado:", m["id"])
        return 0
    i, estado = mandar("LAST BUS radio e passos", SAIDA)
    print("enviado:", i, estado)
    if not i:
        return 1
    m |= {"id": int(i), "hash": h, "moderacao": estado}
    MAPA.write_text(json.dumps(m, indent=1) + "\n")
    return 0


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["--voz"]:
        voz(pathlib.Path(a[1]))
        enrola(pathlib.Path(a[1]))
    elif a[:1] == ["--confere"]:
        confere(pathlib.Path(a[1]))
    elif a[:1] == ["--monta"]:
        monta(pathlib.Path(a[1]))
    elif a[:1] == ["--enviar"]:
        sys.exit(enviar())
    else:
        print(__doc__)
