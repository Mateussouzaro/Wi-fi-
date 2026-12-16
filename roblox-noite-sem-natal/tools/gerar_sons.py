#!/usr/bin/env python3
"""NOITE SEM NATAL: every sound of the game made HERE, procedurally (numpy + wave, ffmpeg -> mp3), so there is no licence
question, plus the snowflake and footprint textures (PNG). Uploads them as Audio / Image assets of the owner (Open Cloud;
the proxy adds the API key, this script never reads or prints it) and records the ids in config/ids.json (sons / imagens).
Resumable: a file whose bytes did not change is not uploaded again (hashes in assets/audio/enviados.json).

usage: python3 tools/gerar_sons.py [--so-gerar]          Story: NOITE-FATIA, NOITE-PEGOU
"""
import hashlib, json, pathlib, subprocess, sys, time, wave
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
AUD = ROOT / "assets" / "audio"
IMG = ROOT / "assets" / "imagens"
IDS = ROOT / "config" / "ids.json"
ENV = AUD / "enviados.json"
USER = "7901217110"
SR = 44100
rng = np.random.default_rng(1225)


def t_(d): return np.arange(int(d * SR)) / SR
def env(n, a, r): e = np.ones(n); ia = max(1, int(a * SR)); e[:ia] = np.linspace(0, 1, ia); e *= np.exp(-np.arange(n) / SR / max(r, 1e-3)) if r else 1; return e
def norm(x, p=0.9): return x / (np.max(np.abs(x)) + 1e-9) * p
def lpf(x, hz):  # FFT brick-ish low pass (fast)
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); X *= 1 / (1 + (f / hz) ** 4); return np.fft.irfft(X, len(x))
def bpf(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); X *= np.exp(-((np.log(f + 1) - np.log((lo * hi) ** 0.5)) / np.log(hi / lo + 1)) ** 2 * 2); return np.fft.irfft(X, len(x))
def reverb(x, dec=1.6, mix=0.35):
    n = int(dec * SR); ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.9 / dec); ir = lpf(ir, 5000); ir[0] = 0
    y = np.fft.irfft(np.fft.rfft(x, len(x) + n) * np.fft.rfft(ir, len(x) + n))[: len(x) + n]
    out = np.zeros(len(x) + n); out[: len(x)] += x * (1 - mix); return out + norm(y, np.max(np.abs(x)) + 1e-9) * mix
def loopify(x, fade=0.5):  # crossfade tail into head -> seamless loop
    k = int(fade * SR); w = np.linspace(0, 1, k); y = x[:-k].copy(); y[:k] = y[:k] * w + x[-k:] * (1 - w); return y
def pad(x, d): return np.concatenate([x, np.zeros(max(0, int(d * SR) - len(x)))])[: int(d * SR)]


def sino(f0=1480, seed=0, n_toques=3, dt=0.13):
    """belt bell: inharmonic metal partials, fast strike, long decay; a little jingle of a few hits"""
    r = np.random.default_rng(seed); out = np.zeros(int(2.4 * SR))
    for k in range(n_toques):
        f = f0 * (1 + r.uniform(-0.03, 0.03)); st = int((k * dt + r.uniform(0, 0.03)) * SR); tt = t_(1.8)
        s = sum(a * np.sin(2 * np.pi * f * m * tt + r.uniform(0, 6)) * np.exp(-tt * d) for m, a, d in
                ((1, 1, 2.2), (2.76, 0.55, 3.5), (5.4, 0.35, 6), (8.93, 0.2, 9), (1.003, 0.6, 2.4)))
        s += r.standard_normal(len(tt)) * np.exp(-tt * 90) * 0.3  # clack
        out[st: st + len(s)] += s[: len(out) - st] * r.uniform(0.6, 1)
    return norm(reverb(out, 1.2, 0.25))


def passo_neve(peso=1.0, seed=0):
    """snow crunch: bursts of filtered grains, heavier = lower and longer"""
    r = np.random.default_rng(seed); d = 0.22 + 0.18 * peso; tt = t_(d); x = np.zeros(len(tt))
    for _ in range(int(60 * peso + 30)):
        p = int(r.uniform(0, 0.7) * len(tt)); g = r.standard_normal(int(r.uniform(0.002, 0.008) * SR)) * r.uniform(0.3, 1)
        x[p: p + len(g)] += g[: len(x) - p]
    x = bpf(x, 500 / peso, 4000 / peso) * env(len(tt), 0.01, d * 0.5)
    if peso > 1.2: x += np.sin(2 * np.pi * 55 * tt) * np.exp(-tt * 18) * 0.6  # thud
    return norm(x, 0.8)


def rangido():
    """door creak: stick-slip friction, a pitch that wanders, resonant wood"""
    tt = t_(1.6); f = 180 + 120 * np.sin(2 * np.pi * 0.7 * tt) + 60 * np.sin(2 * np.pi * 2.3 * tt)
    ph = np.cumsum(f / SR); puls = (np.mod(ph, 1) < 0.08).astype(float) * (1 + 0.4 * rng.standard_normal(len(tt)))
    x = bpf(puls, 300, 2500) * np.sin(np.pi * np.clip(tt / 1.6, 0, 1)) ** 0.5
    return norm(reverb(x, 0.8, 0.2))


def batida():
    tt = t_(1.2); x = np.sin(2 * np.pi * (70 * tt - 20 * tt ** 2)) * np.exp(-tt * 7) + lpf(rng.standard_normal(len(tt)), 900) * np.exp(-tt * 25) * 1.5
    return norm(reverb(x, 1.0, 0.3))


def vento(d=24.0):
    tt = t_(d + 0.5); n = rng.standard_normal(len(tt)); a = 0.5 + 0.35 * np.sin(2 * np.pi * tt / 7.3) + 0.15 * np.sin(2 * np.pi * tt / 2.9 + 1)
    x = lpf(n, 700) * a + bpf(n, 300, 1400) * (0.3 + 0.3 * np.sin(2 * np.pi * tt / 5.1) ** 2) * 0.6
    # a whistle that comes and goes
    x += np.sin(2 * np.pi * np.cumsum(620 + 80 * np.sin(2 * np.pi * tt / 4)) / SR) * np.clip(np.sin(2 * np.pi * tt / 12), 0, 1) ** 3 * 0.05
    return norm(loopify(x), 0.7)


def risada():
    """distant creepy laugh: granular 'ha' syllables from a formant-filtered buzz, pitched down, smeared; not a human voice"""
    out = np.zeros(int(3.0 * SR))
    for k in range(6):
        d = 0.16; tt = t_(d); f0 = 150 - k * 9 + 12 * np.sin(2 * np.pi * 9 * tt)
        buzz = np.sign(np.sin(2 * np.pi * np.cumsum(f0) / SR)) + 0.4 * rng.standard_normal(len(tt))
        s = sum(bpf(buzz, fm * 0.8, fm * 1.25) * g for fm, g in ((700, 1), (1150, 0.6), (2600, 0.25)))
        s *= np.sin(np.pi * tt / d) ** 2; st = int((0.15 + k * 0.24) * SR); out[st: st + len(s)] += s * (1 - k * 0.1)
    out = lpf(out, 2500)  # distance
    return norm(reverb(out, 2.6, 0.55), 0.8)


NOTAS = {"A3": 220.0, "B3": 246.94, "C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G#4": 415.3, "A4": 440.0, "B4": 493.88, "C5": 523.25, "E5": 659.25}
# original melody (A minor, a lullaby that falls on the wrong note), composed for this game
MELODIA = [("E5", 1), ("C5", .5), ("B4", .5), ("A4", 1), ("E4", 1), ("F4", 1), ("E4", .5), ("D4", .5), ("G#4", 2),
           ("A4", 1), ("B4", .5), ("C5", .5), ("E4", 1), ("A3", 1), ("D4", .5), ("F4", .5), ("E4", 1), ("A3", 2)]


def caixinha():
    beat = 0.46; total = sum(b for _, b in MELODIA) * beat; out = np.zeros(int((total + 2) * SR)); pos = 0.0
    for nm, b in MELODIA:
        f = NOTAS[nm] * 2; tt = t_(2.0)
        s = (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * f * 3.9 * tt) * np.exp(-tt * 8) + 0.15 * np.sin(2 * np.pi * f * 5.2 * tt) * np.exp(-tt * 14)) * np.exp(-tt * 2.6)
        s *= 1 + 0.004 * np.sin(2 * np.pi * 5 * tt)  # worn mechanism
        st = int(pos * SR); out[st: st + len(s)] += s * 0.6; pos += b * beat
    out = out[: int(total * SR) + int(1.2 * SR)]
    tt = t_(len(out) / SR); out *= 1 - 0.03 * np.sin(2 * np.pi * 0.3 * tt)  # spring winding down
    return norm(loopify(reverb(out, 2.0, 0.3)[: len(out)], 1.2), 0.6)


def drone(d=20.0):
    tt = t_(d + 1); x = np.zeros(len(tt))
    for f, a in ((55, 1), (55 * 1.5, 0.4), (58.3, 0.6), (110 * 1.06, 0.15)):
        x += a * np.sin(2 * np.pi * f * tt + 0.3 * np.sin(2 * np.pi * 0.07 * tt))
    x += lpf(rng.standard_normal(len(tt)), 200) * 0.6; x *= 0.75 + 0.25 * np.sin(2 * np.pi * tt / 9.7)
    return norm(loopify(x, 1.0), 0.75)


def perseguicao():
    bpm = 150; b = 60 / bpm; bars = 4; d = bars * 4 * b; tt = t_(d); out = np.zeros(len(tt))
    def hit(t0, s):
        st = int(t0 * SR); out[st: st + len(s)] += s[: len(out) - st]
    kick = np.sin(2 * np.pi * (60 * t_(0.35) - 60 * t_(0.35) ** 2)) * np.exp(-t_(0.35) * 12)
    tom = np.sin(2 * np.pi * 110 * t_(0.25)) * np.exp(-t_(0.25) * 16) + lpf(rng.standard_normal(int(0.25 * SR)), 1500) * np.exp(-t_(0.25) * 30) * 0.5
    metal = bpf(rng.standard_normal(int(0.12 * SR)), 3000, 9000) * np.exp(-t_(0.12) * 40)
    for i in range(bars * 8):
        t0 = i * b / 2
        if i % 4 in (0, 3): hit(t0, kick)
        if i % 8 in (2, 5, 7): hit(t0, tom * 0.7)
        hit(t0, metal * (0.5 if i % 2 else 0.25))
    # dissonant string stabs (minor second cluster) and a rising siren
    for i in range(bars * 2):
        tt2 = t_(b * 1.6); s = sum(np.sign(np.sin(2 * np.pi * f * tt2)) for f in (233, 247, 349)) * np.exp(-tt2 * 2.2)
        hit(i * 2 * b, lpf(s, 2500) * 0.35)
    out += np.sin(2 * np.pi * np.cumsum(600 + 500 * (tt / d)) / SR) * 0.05
    return norm(out, 0.85)


def chave():
    tt = t_(1.6); x = sum(a * np.sin(2 * np.pi * f * tt) * np.exp(-tt * dd) for f, a, dd in ((1318.5, 1, 3), (1975.5, 0.6, 4), (2637, 0.3, 6)))
    x2 = np.concatenate([np.zeros(int(0.09 * SR)), x])[: len(tt)] * 0.0
    y = sum(a * np.sin(2 * np.pi * f * tt) * np.exp(-tt * 3.5) for f, a in ((1760, 0.8), (2217, 0.4)))
    y = np.concatenate([np.zeros(int(0.11 * SR)), y])[: len(tt)]
    return norm(reverb(x + y + x2, 1.0, 0.3))


def pagina():
    tt = t_(0.7); n = rng.standard_normal(len(tt)); a = np.exp(-((tt - 0.18) / 0.08) ** 2) + 0.6 * np.exp(-((tt - 0.42) / 0.06) ** 2)
    return norm(bpf(n, 1500, 9000) * a * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 40 * tt))), 0.7)


def coracao():
    b = 60 / 72; out = np.zeros(int(4 * b * SR))
    for i in range(4):
        for off, g in ((0, 1), (0.22, 0.7)):
            tt = t_(0.25); s = np.sin(2 * np.pi * 48 * tt) * np.exp(-tt * 22) * g; st = int((i * b + off) * SR); out[st: st + len(s)] += s
    return norm(lpf(out, 160), 0.9)


def susto():
    tt = t_(2.4); x = sum(np.sign(np.sin(2 * np.pi * f * tt)) for f in (311, 330, 466, 494, 698)) * np.exp(-tt * 1.6)
    x = lpf(x, 4000) + lpf(rng.standard_normal(len(tt)), 3000) * np.exp(-tt * 9) * 2 + np.sin(2 * np.pi * 40 * tt) * np.exp(-tt * 3) * 2
    return norm(reverb(x, 1.8, 0.35))


def grito():
    """NOITE-PEGOU: the Sombra's bite roar/screech sting. Distorted low growl with a pitch swell + rasp, breath noise and an
    inharmonic metallic screech on top; no human voice (no formant speech, no words), no gore sounds."""
    d = 2.0; tt = t_(d)  # even sample count (the FFT reverb needs it)
    f0 = 95 * (1 + 0.6 * np.exp(-((tt - 0.25) / 0.25) ** 2)) * (1 - 0.25 * tt / d)
    ph = 2 * np.pi * np.cumsum(f0 * (1 + 0.02 * np.sin(2 * np.pi * 7 * tt))) / SR
    growl = np.tanh(3 * (np.sin(ph) + 0.5 * np.sin(2 * ph + 1) + 0.3 * np.sin(3.01 * ph))) * (1 + 0.6 * np.sin(2 * np.pi * 31 * tt))
    noise = rng.standard_normal(len(tt))
    screech = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.08 * np.sin(2 * np.pi * 5.3 * tt + i))) / SR) for i, f in enumerate((1730, 2390, 3160))) * 0.25
    e = np.minimum(1, tt / 0.06) * np.exp(-np.maximum(0, tt - 0.9) * 2.2)
    x = (bpf(growl, 150, 1800) + bpf(noise, 600, 3000) * 0.6 + screech * np.exp(-((tt - 0.45) / 0.35) ** 2)) * e
    x += lpf(noise, 120) * np.exp(-tt * 4) * 1.5
    return norm(reverb(x, 1.5, 0.3))


SONS = {
    "sino": lambda: pad(loopify(np.concatenate([sino(1480, 1), sino(1520, 2, 2)]), 0.3), 3.6), "sino_b": lambda: sino(1390, 3, 4, 0.1), "sino_c": lambda: sino(1600, 4, 2, 0.2),
    "passos_sombra": lambda: passo_neve(1.6, 5), "passos_jogador": lambda: passo_neve(0.8, 6), "rangido": rangido, "porta_bate": batida,
    "vento": vento, "risada": risada, "ambiente": caixinha, "tensao": drone, "perseguicao": perseguicao,
    "chave": chave, "pagina": pagina, "coracao": coracao, "susto": susto,
    "grito": grito,  # NOITE-PEGOU: last on purpose (the shared rng keeps the older sounds byte-identical)
}


def salvar(k, x):
    AUD.mkdir(parents=True, exist_ok=True)
    w = AUD / f"{k}.wav"
    with wave.open(str(w), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((np.clip(x, -1, 1) * 32000).astype("<i2").tobytes())
    m = AUD / f"{k}.mp3"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(w), "-codec:a", "libmp3lame", "-b:a", "128k", str(m)], check=True)
    w.unlink()
    return m


def imagens():
    from PIL import Image, ImageDraw, ImageFilter
    IMG.mkdir(parents=True, exist_ok=True)
    # snowflake: soft 6-arm crystal on transparent
    s = 128; im = Image.new("RGBA", (s, s), (0, 0, 0, 0)); d = ImageDraw.Draw(im); c = s / 2
    for k in range(6):
        a = np.pi / 3 * k; e = (c + np.cos(a) * 54, c + np.sin(a) * 54); d.line([(c, c), e], fill=(255, 255, 255, 255), width=5)
        for r0, l in ((22, 14), (38, 10)):
            p = (c + np.cos(a) * r0, c + np.sin(a) * r0)
            for sg in (-1, 1):
                b = a + sg * np.pi / 4; d.line([p, (p[0] + np.cos(b) * l, p[1] + np.sin(b) * l)], fill=(255, 255, 255, 255), width=4)
    im = im.filter(ImageFilter.GaussianBlur(1.6)); halo = Image.new("RGBA", (s, s)); ImageDraw.Draw(halo).ellipse([c - 20, c - 20, c + 20, c + 20], fill=(255, 255, 255, 120))
    im = Image.alpha_composite(halo.filter(ImageFilter.GaussianBlur(10)), im); im.save(IMG / "floco.png")
    # footprints: two big clawed boot prints (the Sombra's) pressed in snow, dark blue-grey on transparent
    W, H = 256, 512; im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for (x, y) in ((80, 330), (176, 110)):
        col = (60, 72, 96, 200); d.ellipse([x - 34, y - 70, x + 34, y + 40], fill=col); d.ellipse([x - 28, y + 46, x + 28, y + 100], fill=col)
        for k in (-1, 0, 1):
            d.polygon([(x + k * 20 - 6, y - 66), (x + k * 24, y - 104), (x + k * 20 + 6, y - 66)], fill=(40, 50, 70, 220))
    im = im.filter(ImageFilter.GaussianBlur(3)); im.save(IMG / "pegadas.png")
    return {"floco": IMG / "floco.png", "pegadas": IMG / "pegadas.png"}


def curl(a): return subprocess.run(["curl", "-s", "-m", "180"] + a, capture_output=True, text=True).stdout


def enviar(nome, arq, tipo, mime):
    req = json.dumps({"assetType": tipo, "displayName": ("Noite Sem Natal " + nome)[:50],
                      "description": "Noite Sem Natal - " + ("som original: " if tipo == "Audio" else "textura: ") + nome,
                      "creationContext": {"creator": {"userId": USER}}})
    op, out = {}, ""
    for i in range(3):
        out = curl(["-X", "POST", "https://apis.roblox.com/assets/v1/assets", "--form-string", "request=" + req, "-F", f"fileContent=@{arq};type={mime}"])
        try: op = json.loads(out)
        except ValueError: op = {}
        if "path" in op: break
        time.sleep(4 * (i + 1))
    if "path" not in op: return None, out[:300]
    for _ in range(60):
        try: st = json.loads(curl(["https://apis.roblox.com/assets/v1/" + op["path"]]) or "{}")
        except ValueError: st = {}
        if st.get("done"):
            r = st.get("response", {}); return r.get("assetId"), (r.get("moderationResult") or {}).get("moderationState")
        time.sleep(3)
    return None, "sem resposta"


def main(a):
    feitos = json.loads(ENV.read_text()) if ENV.exists() else {}
    arqs = {k: (salvar(k, f()), "Audio", "audio/mpeg", "sons") for k, f in SONS.items()}
    arqs.update({k: (p, "Image", "image/png", "imagens") for k, p in imagens().items()})
    print("gerados:", len(arqs), "em", AUD, IMG)
    if "--so-gerar" in a: return 0
    ids = json.loads(IDS.read_text(encoding="utf-8")); falhas = 0
    for k, (p, tipo, mime, grupo) in arqs.items():
        h = hashlib.sha1(p.read_bytes()).hexdigest()[:12]
        if feitos.get(k, {}).get("hash") == h and feitos[k].get("id"):
            ids.setdefault(grupo, {})[k] = int(feitos[k]["id"]); continue
        aid, info = enviar(k, p, tipo, mime)
        print(k, tipo, "->", aid, info, flush=True)
        if aid:
            feitos[k] = {"id": str(aid), "hash": h, "mod": info}; ids.setdefault(grupo, {})[k] = int(aid)
            ENV.write_text(json.dumps(feitos, indent=1, sort_keys=True) + "\n")
        else:
            falhas += 1
    IDS.write_text(json.dumps(ids, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
