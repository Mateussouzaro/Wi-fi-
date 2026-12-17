#!/usr/bin/env python3
"""NOITE SEM NATAL: every sound of the game made HERE, procedurally (numpy + wave, ffmpeg -> mp3), so there is no licence
question, plus the snowflake and footprint textures (PNG). Uploads them as Audio / Image assets of the owner (Open Cloud;
the proxy adds the API key, this script never reads or prints it) and records the ids in config/ids.json (sons / imagens).
Resumable: a file whose bytes did not change is not uploaded again (hashes in assets/audio/enviados.json).

usage: python3 tools/gerar_sons.py [--so-gerar]          Story: NOITE-FATIA, NOITE-PEGOU, NOITE-MEDO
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
    y = np.fft.irfft(np.fft.rfft(x, len(x) + n) * np.fft.rfft(ir, len(x) + n), len(x) + n)  # explicit length: odd sizes too (same bytes for even)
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


# ---- NOITE-MEDO: camadas do medo (cada som com o próprio gerador: os anteriores continuam byte a byte iguais) ----
def _r(seed): return np.random.default_rng(9000 + seed)


def sussurro():
    """synthetic whisper: noise through gliding formant bands in syllable bursts; unintelligible, no recorded voice"""
    r = _r(1); d = 3.6; tt = t_(d); n = r.standard_normal(len(tt)); out = np.zeros(len(tt))
    pos = 0.1
    while pos < d - 0.4:
        L = r.uniform(0.12, 0.32); st = int(pos * SR); k = int(L * SR); seg = n[st: st + k]
        f1, f2 = r.uniform(500, 900), r.uniform(1300, 2600)
        s = bpf(seg, f1 * 0.7, f1 * 1.4) * 0.7 + bpf(seg, f2 * 0.8, f2 * 1.3) + bpf(seg, 4000, 9000) * 0.5 * (r.random() < 0.4)
        s *= np.sin(np.pi * np.linspace(0, 1, len(s))) ** 1.5 * r.uniform(0.4, 1)
        out[st: st + len(s)] += s; pos += L + r.uniform(0.03, 0.18)
    out *= 0.6 + 0.4 * np.sin(2 * np.pi * 0.4 * tt)
    return norm(reverb(out, 1.4, 0.4), 0.7)


def caixinha_desafinada():
    """the music-box lullaby (MELODIA) running down: detuned notes, slowing tempo, a wobbling spring"""
    r = _r(2); beat = 0.5; pos = 0.0; total = sum(b for _, b in MELODIA[:12]) * 0.75 + 4; out = np.zeros(int(total * SR) + SR * 3)
    for i, (nm, b) in enumerate(MELODIA[:12]):
        f = NOTAS[nm] * 2 * (1 - 0.012 * i) * (1 + r.uniform(-0.025, 0.025)); tt = t_(2.2)
        s = (np.sin(2 * np.pi * f * tt) + 0.35 * np.sin(2 * np.pi * f * 3.93 * tt) * np.exp(-tt * 8) + 0.2 * np.sin(2 * np.pi * f * 5.07 * tt) * np.exp(-tt * 12)) * np.exp(-tt * 2.2)
        s *= 1 + 0.03 * np.sin(2 * np.pi * 3.2 * tt)
        st = int(pos * SR); out[st: st + len(s)] += s[: len(out) - st] * 0.6; pos += b * beat * (1 + 0.06 * i)
    out = out[: int((pos + 1.6) * SR)]
    return norm(reverb(out, 2.2, 0.35), 0.6)


def correntes():
    """distant chains dragging: irregular metal clinks + a scrape, low-passed by distance"""
    r = _r(3); d = 4.2; tt = t_(d); out = np.zeros(len(tt)); pos = 0.05
    while pos < d - 0.4:
        f = r.uniform(1800, 3400); k = t_(0.25)
        s = sum(a * np.sin(2 * np.pi * f * m * k + r.uniform(0, 6)) * np.exp(-k * dd) for m, a, dd in ((1, 1, 18), (2.7, 0.5, 26), (4.1, 0.3, 35)))
        st = int(pos * SR); out[st: st + len(s)] += s[: len(out) - st] * r.uniform(0.3, 1); pos += r.uniform(0.04, 0.22)
    out += bpf(r.standard_normal(len(tt)), 400, 2500) * (0.3 + 0.2 * np.sin(2 * np.pi * 0.6 * tt)) * 0.5
    return norm(reverb(lpf(out, 2200), 2.0, 0.5), 0.7)


def treno():
    """sleigh bells far away: a jingle pattern of tiny bells, muffled by distance and snow"""
    r = _r(4); d = 4.5; tt = t_(d); out = np.zeros(len(tt)); b = 0.27
    for i in range(int(d / b) - 1):
        for _ in range(3):
            f = r.uniform(3200, 5200); k = t_(0.3)
            s = (np.sin(2 * np.pi * f * k) + 0.5 * np.sin(2 * np.pi * f * 1.48 * k)) * np.exp(-k * 22)
            st = int((i * b + r.uniform(0, 0.05)) * SR); out[st: st + len(s)] += s[: len(out) - st] * (0.5 + 0.5 * (i % 2 == 0))
    out *= np.sin(np.pi * tt / d) ** 0.7
    return norm(reverb(lpf(out, 3000), 2.6, 0.6), 0.55)


def brinquedo():
    """synthetic squeaky toy laugh: rubber-squeak chirps with vibrato, 'hee-hee' rhythm, no human voice"""
    r = _r(5); out = np.zeros(int(2.4 * SR))
    for k in range(5):
        dd = 0.17; tt = t_(dd); f = (1250 - k * 60) * (1 + 0.25 * np.sin(np.pi * tt / dd)) * (1 + 0.04 * np.sin(2 * np.pi * 28 * tt))
        s = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.35 * np.sign(np.sin(2 * np.pi * np.cumsum(f * 2) / SR)) * 0.3
        s += bpf(r.standard_normal(len(tt)), 2000, 6000) * 0.15
        s *= np.sin(np.pi * tt / dd) ** 2; st = int((0.1 + k * 0.23) * SR); out[st: st + len(s)] += s * (1 - k * 0.12)
    return norm(reverb(out, 1.6, 0.45), 0.7)


def passos_telhado():
    """heavy footsteps on the roof above: wood thuds, a creak each step, muffled through the ceiling"""
    r = _r(6); d = 3.6; tt = t_(d); out = np.zeros(len(tt))
    for i in range(4):
        k = t_(0.6); s = np.sin(2 * np.pi * (58 - 10 * k) * k) * np.exp(-k * 14) * 1.2 + lpf(r.standard_normal(len(k)), 500) * np.exp(-k * 30)
        cf = 300 + 90 * np.sin(2 * np.pi * 1.5 * k); ph = np.cumsum(cf / SR)
        s += bpf((np.mod(ph, 1) < 0.07).astype(float), 300, 1500) * np.clip(k - 0.08, 0, 0.3) * 1.5
        st = int((0.15 + i * 0.82 + r.uniform(-0.05, 0.05)) * SR); out[st: st + len(s)] += s[: len(out) - st]
    return norm(reverb(lpf(out, 900), 0.9, 0.25), 0.85)


def rangido_lento():
    """a door creaking SLOWLY open: stick-slip at a crawling rate, long pitch glide, resonant wood"""
    r = _r(7); d = 4.4; tt = t_(d); f = 70 + 90 * (tt / d) + 25 * np.sin(2 * np.pi * 0.35 * tt)
    ph = np.cumsum(f / SR); puls = (np.mod(ph, 1) < 0.06).astype(float) * (1 + 0.5 * r.standard_normal(len(tt)))
    x = bpf(puls, 250, 2200) * np.sin(np.pi * np.clip(tt / d, 0, 1)) ** 0.4
    return norm(reverb(x, 1.2, 0.3), 0.8)


def radio_estatica():
    """old radio: band-limited static, crackles, mains hum and a tuning whistle that drifts; loops"""
    r = _r(8); d = 6.0; tt = t_(d + 0.5); n = r.standard_normal(len(tt))
    x = bpf(n, 500, 4000) * (0.6 + 0.3 * np.sin(2 * np.pi * 0.23 * tt))
    for _ in range(60):
        p = int(r.uniform(0, len(tt) - 300)); x[p: p + 200] += r.standard_normal(200) * r.uniform(1, 3)
    x += np.sin(2 * np.pi * 60 * tt) * 0.08 + np.sin(2 * np.pi * np.cumsum(1800 + 400 * np.sin(2 * np.pi * 0.11 * tt)) / SR) * 0.05
    return norm(loopify(x, 0.4), 0.6)


def radio_voz():
    """garbled voice-like noise from the radio: a formant buzz hopping between random vowels and pitches through a
    telephone band + static. Synthetic: no words, no identifiable human voice."""
    r = _r(9); d = 5.0; tt = t_(d); out = np.zeros(len(tt)); pos = 0.2
    while pos < d - 0.5:
        L = r.uniform(0.1, 0.35); k = t_(L); f0 = r.uniform(90, 160) * (1 + 0.2 * np.sin(2 * np.pi * r.uniform(2, 7) * k))
        buzz = np.sign(np.sin(2 * np.pi * np.cumsum(f0) / SR)) + 0.3 * r.standard_normal(len(k))
        s = sum(bpf(buzz, fm * 0.85, fm * 1.2) * g for fm, g in ((r.uniform(400, 850), 1), (r.uniform(1000, 2300), 0.6), (2700, 0.2)))
        s *= np.sin(np.pi * k / L) ** 2; st = int(pos * SR); out[st: st + len(s)] += s[: len(out) - st]; pos += L + r.uniform(0.02, 0.25)
    out = bpf(out, 350, 2800) * (1 + 0.5 * np.sign(np.sin(2 * np.pi * 7 * tt)))  # radio band + dropouts
    out += bpf(r.standard_normal(len(tt)), 600, 4000) * 0.35
    return norm(np.tanh(out * 1.5), 0.6)


def presenca(d=16.0):
    """sub-bass 'presence' drone: two close low sines beating + a slow swell; felt more than heard; loops"""
    tt = t_(d + 1); x = np.sin(2 * np.pi * 33 * tt) + 0.8 * np.sin(2 * np.pi * 34.3 * tt) + 0.3 * np.sin(2 * np.pi * 49.5 * tt)
    x += lpf(_r(10).standard_normal(len(tt)), 90) * 0.5; x *= 0.7 + 0.3 * np.sin(2 * np.pi * tt / 8)
    return norm(loopify(x, 1.0), 0.85)


def stinger(seed, tipo):
    """jump-scare stingers: a (dissonant hit + rising screech), b (window slam: thud + glass rattle + brass cluster),
    c (reverse swell into a hit). Original, synthetic."""
    r = _r(20 + seed); d = 2.0; tt = t_(d)
    if tipo == "a":
        x = sum(np.sign(np.sin(2 * np.pi * f * tt)) for f in (277, 293, 415, 440, 622)) * np.exp(-tt * 2.2) * 0.5
        x += np.sin(2 * np.pi * np.cumsum(1400 + 1600 * tt / d) / SR) * np.exp(-tt * 1.5) * 0.6
        x += np.sin(2 * np.pi * 38 * tt) * np.exp(-tt * 4) * 2 + lpf(r.standard_normal(len(tt)), 4000) * np.exp(-tt * 12) * 1.5
    elif tipo == "b":
        x = np.sin(2 * np.pi * (75 * tt - 25 * tt ** 2)) * np.exp(-tt * 6) * 2.2 + lpf(r.standard_normal(len(tt)), 1200) * np.exp(-tt * 20) * 2
        g = np.zeros(len(tt))
        for _ in range(40):
            f = r.uniform(3000, 7000); st = int(r.uniform(0.02, 0.5) * SR); k = t_(0.15); s = np.sin(2 * np.pi * f * k) * np.exp(-k * 40)
            g[st: st + len(s)] += s[: len(g) - st] * r.uniform(0.2, 0.6)
        x += g + lpf(sum(np.sign(np.sin(2 * np.pi * f * tt)) for f in (156, 165, 233)), 2000) * np.exp(-tt * 2.5) * 0.6
    else:
        sw = np.flip(reverb(lpf(r.standard_normal(int(0.4 * SR)), 5000) * np.exp(-t_(0.4) * 8), 1.2, 0.9))
        x = np.zeros(len(tt)); x[: len(sw)] += sw[: len(tt)] * 0.8; h = int(len(sw) * 0.98)
        k = t_(d - h / SR); hit = sum(np.sign(np.sin(2 * np.pi * f * k)) for f in (311, 330, 494)) * np.exp(-k * 3) + np.sin(2 * np.pi * 45 * k) * np.exp(-k * 5) * 2
        x[h: h + len(hit)] += hit[: len(x) - h]
    return norm(reverb(x, 1.4, 0.3)[: int(2.6 * SR)], 0.95)


SONS.update({
    "sussurro": sussurro, "caixinha_desafinada": caixinha_desafinada, "correntes": correntes, "treno": treno, "brinquedo": brinquedo,
    "passos_telhado": passos_telhado, "rangido_lento": rangido_lento, "radio_estatica": radio_estatica, "radio_voz": radio_voz,
    "presenca": presenca, "susto_a": lambda: stinger(1, "a"), "susto_b": lambda: stinger(2, "b"), "susto_c": lambda: stinger(3, "c"),
})


# ---- NOITE-SOMBRA-V3: sons NO corpo do Sombra (geradores próprios: os anteriores continuam byte a byte iguais) ----
def respiracao_sombra():
    """wet, rattling breath on him: slow inhale (filtered noise rising) + a long wet rasp exhale (noise through a
    shifting low formant, amplitude-modulated bubbling), 2 breaths, seamless loop. Synthetic, not a human voice."""
    r = _r(50); d = 6.4; tt = t_(d); out = np.zeros(len(tt))
    for k, st in enumerate((0.0, 3.2)):
        n = r.standard_normal(int(3.2 * SR)); k_ = t_(3.2)
        inh = bpf(n, 500, 2200) * np.clip(np.sin(np.pi * k_ / 1.1), 0, None) ** 2 * (k_ < 1.1) * 0.5
        exh_env = np.clip(np.sin(np.pi * (k_ - 1.25) / 1.8), 0, None) ** 1.5 * (k_ > 1.25) * (k_ < 3.05)
        bub = 1 + 0.8 * np.sign(np.sin(2 * np.pi * (11 + 4 * np.sin(2 * np.pi * 0.7 * k_)) * k_)) * (r.random(len(k_)) < 0.6)
        exh = (bpf(n, 120, 700) * 1.2 + bpf(n, 900, 1600) * 0.4) * exh_env * bub
        rattle = np.sin(2 * np.pi * np.cumsum(38 + 9 * np.sin(2 * np.pi * 3 * k_)) / SR) * exh_env * 0.5
        seg = inh + exh + rattle; i0 = int(st * SR); out[i0: i0 + len(seg)] += seg[: len(out) - i0]
    return norm(loopify(reverb(lpf(out, 3500), 0.6, 0.2)[: len(tt)], 0.3), 0.75)


def estalo():
    """bone crack tick for his twitches: a dry snap (short broadband burst) + two little cracks after it"""
    r = _r(51); d = 0.5; out = np.zeros(int(d * SR))
    for st, g in ((0.0, 1.0), (0.045, 0.5), (0.11, 0.35)):
        k = t_(0.06); s = bpf(r.standard_normal(len(k)), 900, 6000) * np.exp(-k * 120) * g
        s += np.sin(2 * np.pi * 180 * k) * np.exp(-k * 90) * 0.6 * g
        i0 = int(st * SR); out[i0: i0 + len(s)] += s
    return norm(reverb(out, 0.4, 0.15)[: int(0.6 * SR)], 0.9)


def dedos():
    """claw tips clicking/drumming on wood: 4 hard taps, glassy tick + small body thump"""
    r = _r(52); d = 0.9; out = np.zeros(int(d * SR))
    for i in range(4):
        k = t_(0.08); f = r.uniform(2600, 3600)
        s = (np.sin(2 * np.pi * f * k) * np.exp(-k * 160) + bpf(r.standard_normal(len(k)), 2000, 7000) * np.exp(-k * 220) * 0.7
             + np.sin(2 * np.pi * 220 * k) * np.exp(-k * 60) * 0.3)
        i0 = int((0.02 + i * 0.13 + r.uniform(-0.01, 0.01)) * SR); out[i0: i0 + len(s)] += s * r.uniform(0.6, 1.0)
    return norm(reverb(out, 0.5, 0.2)[: int(1.0 * SR)], 0.8)


def aviso_rastejar():
    """telegraph of the crawl: a cascade of bone cracks while he drops, then a low wet screech rising (dissonant)"""
    r = _r(53); d = 2.2; tt = t_(d); out = np.zeros(len(tt))
    for i in range(9):
        k = t_(0.05); s = bpf(r.standard_normal(len(k)), 800, 6000) * np.exp(-k * 140)
        i0 = int((0.02 + i * 0.055 + r.uniform(0, 0.02)) * SR); out[i0: i0 + len(s)] += s * r.uniform(0.5, 1.0)
    k = t_(1.5); f = 140 + 520 * (k / 1.5) ** 1.6
    scr = (np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) + np.sign(np.sin(2 * np.pi * np.cumsum(f * 1.06) / SR))) * 0.5
    scr = bpf(scr + r.standard_normal(len(k)) * 0.4, 300, 3000) * np.sin(np.pi * k / 1.5) ** 0.7
    i0 = int(0.5 * SR); out[i0: i0 + len(scr)] += scr * 0.9
    return norm(reverb(out, 1.2, 0.3)[: int(2.6 * SR)], 0.95)


SONS.update({"respiracao_sombra": respiracao_sombra, "estalo": estalo, "dedos": dedos, "aviso_rastejar": aviso_rastejar})


def imagens_medo():
    """NOITE-MEDO: frost on the screen edges, tileable film grain, dark vignette and the red moon (procedural)"""
    from PIL import Image, ImageDraw, ImageFilter
    r = _r(40); S2 = 512
    y, x = np.mgrid[0:S2, 0:S2] / (S2 - 1) * 2 - 1
    borda = np.clip((np.maximum(np.abs(x), np.abs(y)) ** 3 * 0.7 + np.hypot(x, y) ** 4 * 0.25), 0, 1)
    ruido = np.array(Image.fromarray((r.random((64, 64)) * 255).astype("uint8")).resize((S2, S2), Image.BICUBIC)) / 255
    a = np.clip(borda * 1.3 * (0.55 + 0.6 * ruido) - 0.12, 0, 1)
    geada = Image.new("RGBA", (S2, S2), (0, 0, 0, 0)); d = ImageDraw.Draw(geada)
    for _ in range(260):  # dendrites growing in from the edges
        lado = r.integers(4); t = r.uniform(0, S2)
        px, py = [(t, 0), (t, S2), (0, t), (S2, t)][lado]; ang = [np.pi / 2, -np.pi / 2, 0, np.pi][lado] + r.uniform(-0.8, 0.8)
        for _ in range(int(r.uniform(4, 14))):
            nx, ny = px + np.cos(ang) * r.uniform(6, 16), py + np.sin(ang) * r.uniform(6, 16)
            d.line([(px, py), (nx, ny)], fill=(235, 245, 255, int(r.uniform(90, 200))), width=1); px, py = nx, ny; ang += r.uniform(-0.6, 0.6)
    geada = geada.filter(ImageFilter.GaussianBlur(0.6))
    base = np.zeros((S2, S2, 4), dtype=np.uint8); base[..., 0] = 220; base[..., 1] = 236; base[..., 2] = 255; base[..., 3] = (a * 200).astype("uint8")
    im = Image.alpha_composite(Image.fromarray(base, "RGBA"), geada); im.save(IMG / "geada.png")
    g = (r.random((256, 256)) * 255).astype("uint8")
    grao = np.zeros((256, 256, 4), dtype=np.uint8); grao[..., 0] = grao[..., 1] = grao[..., 2] = g; grao[..., 3] = (np.abs(g.astype(int) - 128) * 0.45).astype("uint8")
    Image.fromarray(grao, "RGBA").save(IMG / "grao.png")
    vin = np.zeros((S2, S2, 4), dtype=np.uint8); vin[..., 3] = (np.clip((np.hypot(x, y) - 0.45) / 0.95, 0, 1) ** 1.6 * 235).astype("uint8")
    Image.fromarray(vin, "RGBA").save(IMG / "vinheta_escura.png")
    L = 256; yy, xx = np.mgrid[0:L, 0:L] / (L - 1) * 2 - 1; rr = np.hypot(xx, yy)
    crat = np.array(Image.fromarray((r.random((24, 24)) * 255).astype("uint8")).resize((L, L), Image.BICUBIC)) / 255
    disco = (rr < 0.92).astype(float); lum = (0.65 + 0.35 * crat) * (1 - 0.35 * rr ** 2) * disco
    lua = np.zeros((L, L, 4), dtype=np.uint8); lua[..., 0] = (lum * 235).astype("uint8"); lua[..., 1] = (lum * 52).astype("uint8"); lua[..., 2] = (lum * 38).astype("uint8")
    lua[..., 3] = (np.clip((0.95 - rr) / 0.05, 0, 1) * 255).astype("uint8")
    Image.fromarray(lua, "RGBA").filter(ImageFilter.GaussianBlur(0.8)).save(IMG / "lua_vermelha.png")
    return {k: IMG / f"{k}.png" for k in ("geada", "grao", "vinheta_escura", "lua_vermelha")}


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
    arqs.update({k: (p, "Image", "image/png", "imagens") for k, p in imagens_medo().items()})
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
