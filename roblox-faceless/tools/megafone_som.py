#!/usr/bin/env python3
"""O som do megafone: frases prontas (para quem joga sem microfone), sirene, liga e desliga, tudo num áudio só, já com a corneta e o eco.

As falas em assets/audio/fontes/ foram geradas aqui com o Piper e as voz pt_BR cadu (CC0; a aguda é a mesma, mais alta e mais rápida), en_US john (domínio público) e joe (CC0);
a sirene, o clique e a microfonia são sintetizados abaixo. Cada trecho vira um pedaço { começo, fim } de assets/audio/megafone.json, que o
build.py leva ao jogo; no jogo, um só Sound toca o pedaço pedido (PlaybackRegion).

uso: python3 tools/megafone_som.py            monta assets/audio/megafone.ogg e megafone.json e mostra as medidas
     python3 tools/megafone_som.py --enviar   e envia ao Roblox (a chave vem do proxy; nada é lido nem impresso)
Story: FACELESS-MEGAFONE
"""
import hashlib, json, pathlib, subprocess, sys
import numpy as np
import scipy.io.wavfile as wf
import scipy.signal as sg

RAIZ = pathlib.Path(__file__).resolve().parents[1]
FONTES, SAIDA, MAPA = RAIZ / "assets/audio/fontes", RAIZ / "assets/audio/megafone.ogg", RAIZ / "assets/audio/megafone.json"
FS = 44100
FRASES = ("alo", "aqui", "corre", "socorro", "vem")
VOZES = {"pt_grave": 1.0, "pt_aguda": 1.22, "en_grave": 1.0, "en_aguda": 1.1}  # quanto sobe o tom (velocidade junto)
ECO = dict(atraso=.28, volta=.43, molhado=.62)
rng = np.random.default_rng(1997)


def passa(x, lo=None, hi=None, ordem=4):
    if lo: x = sg.sosfilt(sg.butter(ordem, lo, "hp", fs=FS, output="sos"), x)
    if hi: x = sg.sosfilt(sg.butter(ordem, hi, "lp", fs=FS, output="sos"), x)
    return x


def pico(x, f, q, db):
    """Ressonância (biquad de pico)."""
    a, w = 10 ** (db / 40), 2 * np.pi * f / FS
    s = np.sin(w) / (2 * q)
    b = np.array([1 + s * a, -2 * np.cos(w), 1 - s * a]); c = np.array([1 + s / a, -2 * np.cos(w), 1 - s / a])
    return sg.lfilter(b / c[0], c / c[0], x)


def aperta(x, lim=.16, razao=5):
    """Compressor simples: quem fala no megafone fala alto o tempo todo."""
    n = int(.012 * FS)
    env = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same")) + 1e-6
    g = np.where(env > lim, (env / lim) ** (1 / razao - 1), 1)
    return x * np.convolve(g, np.ones(n) / n, "same")


def corneta(x, forca=2.6):
    y = passa(x, 430, 3700)
    y = pico(pico(pico(y, 620, 2.2, 4), 1650, 1.6, 8), 2700, 2.4, 5)
    y /= np.abs(y).max() + 1e-9
    y = np.tanh(y * forca)  # a pastilha satura
    return passa(y, 380, 4300, 2)


def ecoar(x, cauda=1.9):
    """O eco: repetições cada vez mais baixas e abafadas, e a sala por baixo."""
    n = len(x) + int(cauda * FS)
    seco = np.zeros(n); seco[:len(x)] = x
    out, rep = seco.copy(), seco
    d = int(ECO["atraso"] * FS)
    for i in range(6):
        rep = np.concatenate([np.zeros(d), rep[:-d]]) * (ECO["molhado"] if i == 0 else ECO["volta"] + .07)
        rep = passa(rep, 420, 3000 - 330 * i, 1)
        out += rep
    m = int(1.5 * FS)
    ir = passa(rng.standard_normal(m) * np.exp(-np.arange(m) / FS * 6.9 / 1.4), 300, 2600, 2)
    sala = sg.fftconvolve(out, ir)[:n]
    out += sala / (np.abs(sala).max() + 1e-9) * .14 * np.abs(x).max()
    fim = int(.35 * FS)
    out[-fim:] *= np.linspace(1, 0, fim) ** 1.5
    return out


def aparar(x):
    e = np.convolve(np.abs(x), np.ones(400) / 400, "same") > .012 * np.abs(x).max()
    i = np.flatnonzero(e)
    a, b = max(0, i[0] - int(.02 * FS)), min(len(x), i[-1] + int(.05 * FS))
    return x[a:b]


def chiado(n, v): return passa(rng.standard_normal(n), 900, 5200, 2) * v


def clique(alto=1.0):
    t = np.arange(int(.05 * FS)) / FS
    return (np.sin(2 * np.pi * 1450 * t) * np.exp(-t * 260) + np.sin(2 * np.pi * 420 * t) * np.exp(-t * 150) + chiado(len(t), .5) * np.exp(-t * 300)) * .5 * alto


def frase(voz, k):
    fs, x = wf.read(FONTES / f"{voz}_{k}.wav")
    x = x.astype(float) / 32768
    x = sg.resample_poly(x, int(FS / 50 / VOZES[voz]), int(fs / 50))  # subir o tom = tocar mais depressa
    x = aperta(aparar(x) / np.abs(x).max())
    y = corneta(x)
    y += chiado(len(y), .012)
    c = clique(.5)
    return ecoar(np.concatenate([c, np.zeros(int(.03 * FS)), y, clique(.3)]))


def sirene():
    """Sirene de megafone: três subidas e a queda, com o eco do prédio."""
    d = 3.6
    t = np.arange(int(d * FS)) / FS
    f = 520 + 760 * (.5 - .5 * np.cos(2 * np.pi * t / 1.2)) ** .8
    f *= np.where(t > 3.1, 1 - (t - 3.1) * .9, 1)
    fase = 2 * np.pi * np.cumsum(f) / FS
    x = sg.sawtooth(fase, .35) * .6 + np.sign(np.sin(fase * 1.003)) * .25 + np.sin(fase * 2) * .2
    x *= np.minimum(1, t / .05) * np.minimum(1, (d - t) / .28)
    return ecoar(corneta(x, 2.0) * .92, 2.2)


def liga():
    """Aperta o gatilho: estalo e um fio de microfonia."""
    n = int(.62 * FS)
    t = np.arange(n) / FS
    f = 2150 + 240 * np.minimum(1, t / .16)
    x = np.sin(2 * np.pi * np.cumsum(f) / FS) * np.minimum(1, t / .1) * np.exp(-np.maximum(0, t - .2) * 13) * .34
    x += chiado(n, .05) * np.exp(-t * 6)
    c = clique()
    x[:len(c)] += c
    return ecoar(corneta(x, 1.5) * .6, .8)


def desliga(): return ecoar(corneta(np.concatenate([clique(), chiado(int(.05 * FS), .06), clique(.5)]), 1.5) * .5, .5)


def montar():
    partes = {f"{v}_{k}": frase(v, k) for v in VOZES for k in FRASES}
    partes |= {"sirene": sirene(), "liga": liga(), "desliga": desliga()}
    alvo = {"liga": .1, "desliga": .08, "sirene": .24}
    faixa, mapa, vao = [np.zeros(int(.1 * FS))], {}, np.zeros(int(.25 * FS))
    t = .1
    for k, x in partes.items():
        e = np.convolve(x ** 2, np.ones(882) / 882, "same")
        x = np.tanh(x / np.sqrt(e[e > e.max() * .05].mean()) * alvo.get(k, .2)) * .93  # todas com o mesmo volume médio onde soam, sem estalar
        mapa[k] = [round(t, 3), round(t + len(x) / FS, 3)]
        faixa += [x, vao]
        t += (len(x) + len(vao)) / FS
        r = passa(x, 300, 4000)
        print(f"{k:18s} {len(x) / FS:5.2f} s  pico {np.abs(x).max():.2f}  RMS {np.sqrt((x ** 2).mean()):.3f}  fora da faixa {1 - (r ** 2).sum() / (x ** 2).sum():.2f}")
    y = np.concatenate(faixa)
    wav = SAIDA.with_suffix(".wav")
    wf.write(wav, FS, (y * 32767).astype("int16"))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-ac", "1", "-c:a", "libvorbis", "-q:a", "5", str(SAIDA)], check=True)
    wav.unlink()
    velho = json.loads(MAPA.read_text()) if MAPA.exists() else {}
    novo = {"id": velho.get("id", 0), "hash": velho.get("hash", ""), "trechos": mapa}
    MAPA.write_text(json.dumps(novo, indent=1) + "\n")
    print(f"total {len(y) / FS:.1f} s, {SAIDA.stat().st_size // 1024} KB")
    return novo


def main(a):
    m = montar()
    if "--enviar" not in a: return 0
    h = hashlib.sha256(SAIDA.read_bytes()).hexdigest()[:12]
    if m["hash"] == h and m["id"]:
        print("já enviado:", m["id"])
        return 0
    sys.path.insert(0, str(RAIZ / "tools"))
    import gerar_sons
    i, estado = gerar_sons.enviar("megafone", SAIDA)
    print("enviado:", i, estado)
    if not i: return 1
    m |= {"id": int(i), "hash": h, "moderacao": estado}
    MAPA.write_text(json.dumps(m, indent=1) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
