"""som.py: trilha e efeitos do trailer, tudo sintetizado aqui (baião épico: zabumba, triângulo e sanfona com metais de cinema).
Só as falas vêm de fora: vozes Piper pt-BR com licença CC0 (ver LEIA.md). ESTUDIO/voz = falas; saída ESTUDIO/som/trilha.wav.
Story: LASTBUS-TRAILER"""
import os
import sys
import wave

import numpy as np
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, sosfilt

from edl import BAT, COR, CORTES, FIM, FPS, INI, NOME  # noqa: F401

E = os.environ.get("ESTUDIO", "/tmp/estudio")
SR, PI2 = 48000, 2 * np.pi
N = int((FIM / FPS + .3) * SR)
BUS = {k: np.zeros((N, 2)) for k in ("mus", "fx", "voz", "sala", "tunel")}
R = lambda s: np.random.default_rng(7100 + s)
T = lambda d: np.arange(int(round(d * SR))) / SR
norm = lambda x, p=.9: x / (np.max(np.abs(x)) + 1e-9) * p
ruido = lambda r, d: r.standard_normal(int(round(d * SR)))
varre = lambda f, fase=0.0: np.sin(PI2 * np.cumsum(f) / SR + fase)
P0 = {p: (a - q0) / FPS for a, _, p, q0 in CORTES[4:] if p}
no = lambda plano, t: P0[plano] + t                          # instante t do plano, em segundos do trailer


def filtro(x, lo=None, hi=None, ordem=3):
    if lo and hi:
        return sosfilt(butter(ordem, [lo, hi], "band", fs=SR, output="sos"), x)
    return sosfilt(butter(ordem, lo or hi, "high" if lo else "low", fs=SR, output="sos"), x)


def poe(x, t, g=1.0, pan=0.0, vel=1.0, ini=0.0, dur=None, ent=.002, sai=.03, lo=None, hi=None, sala=.0, tunel=.0, q="fx"):
    """som x no instante t. pan = -1..1 (ou uma curva); sala/tunel = quanto vai para o eco grande e para o eco do túnel."""
    x = np.asarray(x, float)
    if vel != 1:
        x = np.interp(np.arange(0, len(x) - 1, vel), np.arange(len(x)), x)
    x = x[int(ini * SR):]
    x = (x[:int(dur * SR)] if dur else x).copy()
    a, b = min(len(x), int(ent * SR)), min(len(x), int(sai * SR))
    x[:a] *= np.linspace(0, 1, a)
    x[len(x) - b:] *= np.linspace(1, 0, b)
    if lo or hi:
        x = filtro(x, lo, hi)
    i = int(t * SR)
    if i < 0:
        x, i = x[-i:], 0
    j = min(N, i + len(x))
    x = x[:max(0, j - i)]
    p = np.interp(np.linspace(0, 1, len(x)), np.linspace(0, 1, len(pan)), pan) if np.ndim(pan) else pan
    a = (np.clip(p, -1, 1) + 1) * np.pi / 4
    y = np.stack([x * np.cos(a), x * np.sin(a)], 1) * g * 1.414
    BUS[q][i:j] += y
    if sala:
        BUS["sala"][i:j] += y * sala
    if tunel:
        BUS["tunel"][i:j] += y * tunel


# ---------------------------------------------------------------- instrumentos
def _env(t, a, d, s=0.0, r=None):
    e = np.minimum(1, t / a) * (s + (1 - s) * np.exp(-np.maximum(0, t - a) / d))
    return e if r is None else e * np.minimum(1, np.maximum(0, t[-1] - t) / r)


def zabumba(aberto=True, s=1):
    """couro grave: 'tum' solto ou abafado."""
    t = T(.75 if aberto else .30)
    r = R(s)
    f = 62 + 58 * np.exp(-t * 42)
    x = varre(f) * np.exp(-t * (6.0 if aberto else 17)) + .35 * varre(f * 1.59) * np.exp(-t * 15) + filtro(ruido(r, t[-1] + 1 / SR), 300, 2600)[:len(t)] * np.exp(-t * 130) * .30
    return norm(np.tanh(x * 2.0), .95)


def bacalhau(s=1):
    """a vareta na pele de baixo da zabumba."""
    t = T(.11)
    r = R(20 + s)
    return norm(filtro(ruido(r, .11), 1400, 7000) * np.exp(-t * 75) + (np.sin(PI2 * 830 * t) + .7 * np.sin(PI2 * 1910 * t)) * np.exp(-t * 95) * .8, .9)


def triangulo(aberto=False, s=1):
    t = T(.55 if aberto else .07)
    r = R(40 + s)
    x = np.zeros(len(t))
    for f, a, d in ((2830, .5, 5), (4170, 1, 6), (5480, .9, 7), (7260, .8, 9), (8940, .5, 12), (11300, .4, 15), (13800, .25, 20)):
        x += a * np.sin(PI2 * f * (1 + r.uniform(-.004, .004)) * t + r.uniform(0, 6)) * np.exp(-t * d * (1 if aberto else 9))
    return norm(x + filtro(ruido(r, t[-1] + 1 / SR), 6000)[:len(t)] * np.exp(-t * 300) * .6, .9)


HZ = lambda n: 440 * 2 ** ((n - 69) / 12)                    # número da nota (69 = lá 440)
NOTA = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
nota = lambda s: 12 * (int(s[-1]) + 1) + NOTA[s[0]] + (1 if "#" in s else -1 if "b" in s else 0)


def sanfona(notas, d, s=1, fole=None, brilho=1.0):
    """acordeão: palhetas afinadas um pouco para lados diferentes (musette) + a oitava de baixo."""
    t = T(d + .05)
    r = R(80 + s)
    x = np.zeros(len(t))
    for n in notas:
        f0 = HZ(nota(n) if isinstance(n, str) else n)
        for cent, amp, oit in ((-9, .8, 1), (0, 1, 1), (11, .8, 1), (-3, .55, .5)):
            f = f0 * oit * 2 ** (cent / 1200) * (1 - .009 * np.exp(-t * 70)) * (1 + .0012 * np.sin(PI2 * 5.1 * t + r.uniform(0, 6)))
            fase = PI2 * np.cumsum(f) / SR + r.uniform(0, 6)
            for k in range(1, int(min(34, 9500 / (f0 * oit))) + 1):
                fk = f0 * oit * k
                forma = .35 + 1.5 * np.exp(-((fk - 1150) / 620) ** 2) + .9 * np.exp(-((fk - 2700) / 900) ** 2) * brilho
                x += amp * forma / k ** .82 * (1 if k % 2 else .8) * np.sin(k * fase + r.uniform(0, 6))
    x /= len(notas) ** .6
    e = np.minimum(1, t / .016) * np.minimum(1, np.maximum(0, d + .045 - t) / .045)
    e *= np.interp(t / d, np.linspace(0, 1, len(fole)), fole) if fole is not None else 1 - .22 * np.minimum(1, t / max(d, .3))
    ar = filtro(ruido(r, d + .05), 2200, 7000)[:len(t)] * .02 * np.max(np.abs(x))
    return norm((x + ar) * e, .9)


def braam(raiz, d=2.8, s=1, abre=1.0):
    """metais graves de cinema: pilha de serras que abre e fecha."""
    t = T(d)
    r = R(140 + s)
    f0 = HZ(nota(raiz))
    x = np.zeros(len(t))
    for m, a in ((1, 1), (2, .9), (3, .55), (4, .5), (6, .22)):
        for _ in range(4):
            f = f0 * m * 2 ** (r.uniform(-11, 11) / 1200)
            x += a * (2 * ((f * t * (1 + .0015 * np.sin(PI2 * r.uniform(3, 5) * t)) + r.uniform()) % 1) - 1)
    c = np.exp(-((t - .10) / (.34 * abre)) ** 2 * (t > .10)) * np.minimum(1, t / .03)
    y = filtro(x, 30, 260) * np.exp(-t * 1.0) + filtro(x, 260, 700) * (.25 + .75 * c) * np.exp(-t * 1.25) + filtro(x, 700, 1700) * (.05 + .95 * c) * np.exp(-t * 1.5) * 1.1 + filtro(x, 1700, 4800) * c * .9
    return norm(np.tanh(norm(y, 2.4)) * np.minimum(1, t / .012), .95)


def baixo(n, d, s=1):
    t = T(d)
    f = HZ(nota(n))
    x = np.tanh((2 * ((f * t) % 1) - 1 + .7 * np.sign(np.sin(PI2 * f * 1.004 * t))) * 1.6)
    y = np.sin(PI2 * f * t) * .9 + filtro(x, 110, 900) * .75 + filtro(x, 900, 2800) * .30 * np.exp(-t * 14)
    return norm(y * _env(t, .004, d * .7, .25, .02), .9)


def tambor(f=58, s=1, d=1.2):
    """taiko."""
    t = T(d)
    r = R(180 + s)
    x = np.tanh(varre(f + 95 * np.exp(-t * 36)) * np.exp(-t * 4.8) * 2.0) + .4 * varre((f + 95 * np.exp(-t * 36)) * 1.52) * np.exp(-t * 9) + filtro(ruido(r, d), 140, 3200) * np.exp(-t * 42) * .8
    return norm(x, .95)


def prato(d=2.4, s=1):
    t = T(d)
    r = R(220 + s)
    x = filtro(ruido(r, d), 3200) * np.exp(-t * 2.4) + filtro(ruido(r, d), 900, 3200) * np.exp(-t * 5) * .5
    for _ in range(50):
        x += .05 * np.sin(PI2 * r.uniform(2400, 11000) * t + r.uniform(0, 6)) * np.exp(-t * r.uniform(1.6, 6))
    return norm(x * np.minimum(1, t / .003), .9)


def cordas(notas, d, s=1, ataque=.02, solta=.05, tremolo=0, abre=0.0):
    t = T(d)
    r = R(260 + s)
    x = np.zeros(len(t))
    for n in notas:
        f0 = HZ(nota(n) if isinstance(n, str) else n)
        for _ in range(5):
            f = f0 * 2 ** (r.uniform(-9, 9) / 1200) * 2 ** (abre * (t / d) ** 2 / 12) * (1 + .0035 * np.sin(PI2 * r.uniform(4.6, 6.4) * t + r.uniform(0, 6)))
            v = 2 * ((np.cumsum(f) / SR + r.uniform()) % 1) - 1
            x += v * (1 if not tremolo else .7 + .3 * np.sin(PI2 * tremolo * r.uniform(.92, 1.08) * t + r.uniform(0, 6)))
    x = filtro(x, 170, 4200) + filtro(ruido(r, d), 2500, 7500) * .25 * len(notas) ** .5
    return norm(x * np.minimum(1, t / ataque) * np.minimum(1, np.maximum(0, d - t) / solta), .9)


def coro(notas, d, s=1, curva=(0, 1, 1, 0)):
    """vozes em 'á', bem abertas."""
    t = T(d)
    r = R(300 + s)
    x = np.zeros(len(t))
    for n in notas:
        f0 = HZ(nota(n))
        for _ in range(6):
            f = f0 * 2 ** (r.uniform(-16, 16) / 1200) * (1 + .005 * np.sin(PI2 * r.uniform(4.4, 6) * t + r.uniform(0, 6)))
            x += 2 * ((np.cumsum(f) / SR + r.uniform()) % 1) - 1
    y = filtro(x, 550, 850, 2) + .8 * filtro(x, 1000, 1350, 2) + .35 * filtro(x, 2500, 3100, 2) + .25 * filtro(x, 120, 500, 2)
    return norm((y + filtro(ruido(r, d), 1200, 6000) * .05) * np.interp(t / d, np.linspace(0, 1, len(curva)), curva), .9)


def golpe(d=2.4, f0=110, f1=33, s=1, aspero=1.8):
    t = T(d)
    r = R(340 + s)
    x = np.tanh(varre(f1 + (f0 - f1) * np.exp(-t * 12)) * aspero * np.exp(-t * 2.2)) + filtro(ruido(r, d), 60, 1200) * np.exp(-t * 10) * .8 + filtro(ruido(r, d), 1800, 8000) * np.exp(-t * 60) * .5
    return norm(x, .95)


def subida(d, s=1, tom=True):
    t = T(d)
    r = R(380 + s)
    n = ruido(r, d)
    x = np.zeros(len(t))
    for i in range(9):
        x += filtro(n, 200 * 1.5 ** i, 200 * 1.5 ** (i + 1.6), 2) * np.exp(-((t / d - (i + .5) / 9) / .12) ** 2) * (.5 + i / 9)
    if tom:
        x += .5 * sum(varre(147 * 2 ** (k + t / d)) * np.exp(-((k + t / d - 1.7) / 1.0) ** 2) for k in range(4))
    return norm(x * (t / d) ** 2, .9)


# ---------------------------------------------------------------- mundo
def vento(d, f=420, abre=.5, largo=70, s=1, grave=.6, ar=.35):
    """vento que uiva: ruído estreito em volta de uma nota que passeia, mais o ronco e o ar."""
    t = T(d)
    r = R(420 + s)
    x = np.zeros(len(t))
    for k, (m, a) in enumerate(((1, 1), (1.52, .6), (2.3, .35))):
        c = np.interp(t, np.linspace(0, d, int(d * 2.2) + 3), uniform_filter1d(r.uniform(-1, 1, int(d * 2.2) + 3), 2))
        lp = lambda: filtro(ruido(r, d), hi=largo * m)
        fase = PI2 * np.cumsum(f * m * 2 ** (c * abre)) / SR
        v = lp() * np.cos(fase) + lp() * np.sin(fase)
        x += a * v / (np.std(v) + 1e-9) * (.55 + .45 * np.interp(t, np.linspace(0, d, int(d * 1.6) + 3), r.uniform(0, 1, int(d * 1.6) + 3)))
    b = filtro(ruido(r, d), 32, 190)
    h = filtro(ruido(r, d), 1800, 6500)
    return norm(np.tanh((x + grave * 3 * b / np.std(b) * (.8 + .2 * np.sin(PI2 * 7.3 * t)) + ar * h / np.std(h)) * .30), .9)


def trovao(d=3.6, s=1, perto=1.0):
    t = T(d)
    r = R(460 + s)
    e = np.zeros(len(t))
    for _ in range(10):
        c = r.uniform(0, 1.6) ** 1.5
        e += np.where(t > c, np.exp(-(t - c) * r.uniform(2, 6)), 0) * r.uniform(.4, 1)
    x = filtro(ruido(r, d), 30, 260) * e * 1.7 + filtro(ruido(r, d), 260, 1400) * e * .35
    if perto:
        g = np.zeros(len(t))
        for _ in range(26):
            i = int(r.uniform(0, .20) ** 1.3 * SR)
            m = min(len(t) - i, 1400)
            g[i:i + m] += r.standard_normal(m) * np.exp(-np.arange(m) / 260) * r.uniform(.3, 1)
        x += filtro(g, 500, 9000) * perto * .55
    return norm(np.tanh(x * 1.3), .95)


def chuva(d, s=1, lata=.0):
    t = T(d)
    r = R(500 + s)
    x = filtro(ruido(r, d), 1100, 7000) * .5 + filtro(ruido(r, d), 200, 1100) * .25
    g = np.zeros(len(t))
    for _ in range(int(d * (90 if lata else 45))):
        i = r.integers(0, len(t) - 1200)
        u = t[:1200]
        g[i:i + 1200] += np.sin(PI2 * r.uniform(1400, 4300) * (.45 if lata else 1) * u) * np.exp(-u * (190 if lata else 420)) * r.uniform(.1, .8)
    return norm(x + g * (.5 + lata), .8)


def sirene(d, s=1, f0=250, f1=640, sobe=1.6):
    """sirene antiga de defesa civil: sobe, segura e geme."""
    t = T(d)
    c = np.minimum(1, t / sobe) ** .7
    f = f0 + (f1 - f0) * c + 14 * np.sin(PI2 * .55 * t)
    fase = np.cumsum(f) / SR
    x = sum(a * np.sin(PI2 * k * fase) for k, a in ((1, 1), (2, .55), (3, .5), (4, .25), (5, .22), (7, .1))) + .5 * sum(a * np.sin(PI2 * k * fase * 1.189) for k, a in ((1, 1), (2, .5), (3, .4)))
    return norm(x * np.minimum(1, t / .25) * np.minimum(1, (d - t) / .4), .9)


def motor(d, rpm, carga=1.0, s=1):
    """motor de ônibus velho. rpm = curva de rotações."""
    t = T(d)
    r = R(540 + s)
    rp = np.interp(t / d, np.linspace(0, 1, len(rpm)), rpm)
    fase = PI2 * np.cumsum(rp / 60 * 3) / SR
    x = np.zeros(len(t))
    for k, a in ((.5, .35), (1, 1), (1.5, .30), (2, .8), (3, .55), (4, .45), (5, .28), (6, .25), (8, .16), (10, .10)):
        x += a * np.sin(k * fase + r.uniform(0, 6))
    pulso = (.5 + .5 * np.cos(fase)) ** 3
    n = filtro(ruido(r, d), 180, 2600)
    x = x / 2.2 + n / np.std(n) * pulso * .42 * carga + .10 * carga * np.sin(PI2 * np.cumsum(rp / 60 * 21) / SR)
    return norm(np.tanh(x * 1.1), .9)


def canta_pneu(d, s=1, f=980):
    t = T(d)
    r = R(580 + s)
    m = np.interp(t, np.linspace(0, d, int(d * 26) + 3), r.uniform(-1, 1, int(d * 26) + 3))
    fase = PI2 * np.cumsum(f * (1 + .07 * m) * (1.08 - .16 * t / d)) / SR
    x = np.sin(fase) + .6 * np.sin(2.02 * fase) + .3 * np.sin(3.01 * fase)
    n = filtro(ruido(r, d), 900, 4200)
    return norm(np.tanh((x * (.7 + .3 * np.sin(PI2 * 61 * t)) + n / np.std(n) * .5) * 1.2) * np.minimum(1, t / .03) * np.minimum(1, (d - t) / .12), .9)


def buzina(d, s=1):
    """buzina de ônibus: duas cornetas."""
    t = T(d)
    x = np.zeros(len(t))
    for f, a in ((349.2, 1), (440.0, .9), (351.0, .5), (174.6, .35)):
        for k in range(1, 18):
            x += a * np.sin(PI2 * f * k * t + k) / k ** .7 * (.4 + 1.2 * np.exp(-((f * k - 1500) / 900) ** 2))
    return norm(np.tanh(norm(x, 1.8)) * np.minimum(1, t / .025) * np.minimum(1, (d - t) / .05), .9)


def ar_porta(d=.75, s=1):
    t = T(d)
    r = R(620 + s)
    return norm(filtro(ruido(r, d), 1500, 9000) * np.minimum(1, t / .02) * np.exp(-t * 5.5) + filtro(ruido(r, d), 250, 900) * np.exp(-((t - d + .16) / .03) ** 2) * 1.6 + np.sin(PI2 * 84 * t) * np.exp(-np.maximum(0, t - d + .16) * 30) * (t > d - .16) * 1.2, .9)


def baque(s=1, f=88, lata=.4, d=.5):
    """coisa pesada em chapa: passo no degrau, caixa no chão."""
    t = T(d)
    r = R(660 + s)
    x = varre(f + 60 * np.exp(-t * 60)) * np.exp(-t * 20) + filtro(ruido(r, d), 200, 3000) * np.exp(-t * 60) * .7
    for _ in range(9):
        x += lata * r.uniform(.1, .35) * np.sin(PI2 * r.uniform(240, 2300) * t + r.uniform(0, 6)) * np.exp(-t * r.uniform(14, 34))
    return norm(np.tanh(x * 1.4), .9)


def ferragem(d=1.8, s=1, grave=1.0, vidro=1.0):
    """carro batendo: lataria que amassa, vidro que espalha."""
    t = T(d)
    r = R(700 + s)
    x = np.tanh(varre(38 + 120 * np.exp(-t * 20)) * np.exp(-t * 5) * 2) * grave + filtro(ruido(r, d), 160, 5200) * np.exp(-t * 13) * 1.2
    for _ in range(46):
        c = r.uniform(0, .10)
        x += (t > c) * r.uniform(.05, .22) * np.sin(PI2 * r.uniform(130, 3300) * t + r.uniform(0, 6)) * np.exp(-np.maximum(0, t - c) * r.uniform(3.5, 16))
    for _ in range(int(70 * vidro)):
        c = r.uniform(.02, .8) ** 1.4
        x += (t > c) * r.uniform(.02, .10) * np.sin(PI2 * r.uniform(3200, 9800) * t) * np.exp(-np.maximum(0, t - c) * r.uniform(28, 90))
    return norm(np.tanh(x * 1.5), .95)


def sopro(d, s=1, f0=300, f1=1800, pico=.6):
    """coisa grande passando perto."""
    t = T(d)
    r = R(740 + s)
    k = np.exp(-((t / d - pico) / .20) ** 2)
    f = f0 + (f1 - f0) * k
    a, b = filtro(ruido(r, d), hi=260), filtro(ruido(r, d), hi=260)
    fase = PI2 * np.cumsum(f) / SR
    return norm((a * np.cos(fase) + b * np.sin(fase)) / np.std(a) * k + filtro(ruido(r, d), 60, 400) * k * 2, .9)


def muuu(d=1.5, s=1):
    """a vaca: garganta grave, boca que abre do 'm' para o 'u' e o 'ó'."""
    t = T(d)
    r = R(780 + s)
    u = t / d
    f = np.interp(u, [0, .12, .45, .78, 1], [128, 158, 182, 160, 118]) * (1 + .012 * np.sin(PI2 * 6.1 * t) * u) * (1 + .010 * np.interp(t, np.linspace(0, d, 60), r.uniform(-1, 1, 60)))
    fase = PI2 * np.cumsum(f) / SR
    F1, F2 = np.interp(u, [0, .15, .4, .7, 1], [240, 300, 480, 520, 300]), np.interp(u, [0, .15, .4, .7, 1], [800, 760, 900, 980, 720])
    x = np.zeros(len(t))
    for k in range(1, 30):
        fk = f * k
        a = (np.exp(-((fk - F1) / 130) ** 2) + .55 * np.exp(-((fk - F2) / 170) ** 2) + .16 * np.exp(-((fk - 2350) / 420) ** 2) + .05) / k ** .35
        x += a * np.sin(k * fase + .4 * k)
    x += filtro(ruido(r, d), 300, 2200) * .06 * np.max(np.abs(x))
    return norm(np.tanh(norm(x, 1.5)) * np.interp(u, [0, .10, .5, .85, 1], [0, .8, 1, .8, 0]), .9)


def tremula(d, s=1, f=150):
    """telha de zinco tremendo no vento."""
    t = T(d)
    r = R(820 + s)
    x = np.zeros(len(t))
    for _ in range(14):
        x += r.uniform(.3, 1) * np.sin(PI2 * f * r.uniform(1, 9) * t * (1 + .01 * np.sin(PI2 * r.uniform(5, 11) * t)) + r.uniform(0, 6)) * (.5 + .5 * np.sin(PI2 * r.uniform(7, 13) * t + r.uniform(0, 6))) ** 3
    return norm(np.tanh(x * .5) * np.exp(-((t / d - .5) / .24) ** 2), .9)


def coracao(d=.6):
    t = T(d)
    g = lambda c, f: varre(f + 30 * np.exp(-np.maximum(0, t - c) * 40)) * np.exp(-np.maximum(0, t - c) * 17) * (t >= c)
    return norm(np.tanh((g(0, 50) + .7 * g(.21, 46)) * 2.4), .9)


def folego(d, passo, s=1, f=900):
    """respiração ofegante."""
    t = T(d)
    r = R(860 + s)
    k = np.abs(np.sin(np.pi * passo * t))
    dentro = (np.floor(passo * t) % 2) < 1
    n = ruido(r, d)
    return norm(filtro(n, f, f * 3.2) * k ** 2 * np.where(dentro, .7, 1) + filtro(n, f * .45, f * 1.2) * k ** 2 * np.where(dentro, 0, .8), .9)


def alarme(d):
    t = T(d)
    f = np.where((t * 4).astype(int) % 2, 740, 988)
    x = np.sign(varre(f)) * .5 + varre(f * 2) * .3
    return norm(filtro(x, 400, 5000), .9)


def desce_portao(d, s=1):
    t = T(d)
    r = R(900 + s)
    x = filtro(ruido(r, d), 60, 420) * (.7 + .3 * np.sin(PI2 * 23 * t)) + .5 * np.sin(PI2 * np.cumsum(96 + 30 * t / d) / SR) + .25 * np.sin(PI2 * np.cumsum(288 + 90 * t / d) / SR)
    for _ in range(int(d * 34)):
        c = r.uniform(0, d - .05)
        i = int(c * SR)
        u = t[:min(len(t) - i, 3600)]
        x[i:i + len(u)] += np.sin(PI2 * r.uniform(300, 2100) * u) * np.exp(-u * r.uniform(40, 110)) * r.uniform(.2, .9)
    return norm(np.tanh(x), .9)


def bomba(d, s=1):
    """bomba de diesel e o líquido no galão."""
    t = T(d)
    r = R(940 + s)
    m = np.interp(t, np.linspace(0, d, int(d * 17) + 3), r.uniform(0, 1, int(d * 17) + 3)) ** 2
    f = 420 + 380 * t / d + 240 * m
    a, b = filtro(ruido(r, d), hi=120), filtro(ruido(r, d), hi=120)
    ph = PI2 * np.cumsum(f) / SR
    return norm((a * np.cos(ph) + b * np.sin(ph)) / np.std(a) * (.3 + m) + .5 * np.sin(PI2 * 100 * t) + .3 * np.sin(PI2 * 200 * t) + filtro(ruido(r, d), 1500, 5000) * .4, .9)


def zumbe(d, s=1):
    """letreiro de LED ligando."""
    t = T(d)
    r = R(980 + s)
    x = np.sign(np.sin(PI2 * 120 * t)) * .4 + np.sin(PI2 * 240 * t) * .3 + filtro(ruido(r, d), 3000, 9000) * .3
    g = (np.interp(t, np.linspace(0, d, 24), r.uniform(0, 1, 24)) > .45).astype(float)
    return norm(filtro(x * uniform_filter1d(g, 90), 180), .9)


def voz(arq, vel=1.0, pausa=None):
    """fala gravada; pausa = encurta os silêncios do meio para este tanto de segundos."""
    w = wave.open(f"{E}/voz/{arq}.wav")
    x = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768.
    k = w.getframerate() * vel / SR
    x = np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
    a = np.where(np.abs(x) > .02)[0]
    x = x[max(0, a[0] - 400):a[-1] + 1200]
    if pausa is not None:
        a = np.where(np.abs(x) > .02)[0]
        b = [(p, q) for p, q in zip(a, a[1:]) if q - p > .12 * SR]
        for p, q in reversed(b):
            x = np.concatenate([x[:p + int(pausa * SR / 2)], x[q - int(pausa * SR / 2):]])
    return norm(x, .9)


def radio(x, s=1):
    """fala pelo rádio do ônibus: faixa estreita, estalo ao abrir e ao fechar."""
    r = R(1020 + s)
    x = np.concatenate([np.zeros(int(.09 * SR)), x, np.zeros(int(.10 * SR))])
    t = np.arange(len(x)) / SR
    e = uniform_filter1d(np.abs(x), 900)
    y = np.tanh(filtro(filtro(x / (e + .10) * .22, 380), hi=3300) * 3.2) * .8
    c = filtro(ruido(r, len(x) / SR)[:len(x)], 900, 3400) * (.05 + .28 * (np.exp(-t * 34) + np.exp(-np.abs(t[-1] - t - .05) * 40)))
    return norm(y + c, .9)


def grito(x):
    e = uniform_filter1d(np.abs(x), 1200)
    x = x / (e + .06) * .2
    return norm(np.tanh((x + 1.3 * filtro(x, 1700, 4600)) * 1.9), .9)


# ================================================================ a música (120 batidas por minuto; um compasso de baião = 1 s; 16 avos = 0,125 s)
S16 = .125
Z, ZA, BC = [zabumba(True, k) for k in range(3)], [zabumba(False, 10 + k) for k in range(3)], [bacalhau(k) for k in range(4)]
TF, TA = [triangulo(False, k) for k in range(4)], [triangulo(True, 10 + k) for k in range(3)]
TK = [tambor(56, 1), tambor(66, 2), tambor(82, 3)]


def baiao(t0, t1, g=1.0, epico=1.0, bater=True, tri=1.0):
    """zabumba (tum . . tum), bacalhau, triângulo e taikos no 3-3-2."""
    n = int(round((t1 - t0) / S16))
    for i in range(n):
        t, p, c = t0 + i * S16, i % 8, i // 8
        if bater:
            if p == 0:
                poe(ZA[c % 3], t, .62 * g, 0, q="mus")
            if p == 3:
                poe(Z[c % 3], t, .80 * g, 0, sala=.05, q="mus")
            if p in (2, 4, 6, 7):
                poe(BC[i % 4], t, (.34 if p == 4 else .16) * g, .12, sala=.10, q="mus")
            if epico and p in (0, 3, 6):
                poe(TK[(0, 0, 1)[p // 3]], t, (.62, .50, .46)[p // 3] * g * epico, (-.15, .1, .25)[p // 3], sala=.22, q="mus")
            if epico and c % 4 == 3 and p in (5, 7):
                poe(TK[2], t, .36 * g * epico, .35, sala=.2, q="mus")
        ab = p % 4 == 2
        poe(TA[c % 3] if ab else TF[i % 4], t, (.150 if ab else .075 if p % 4 == 0 else .055) * tri * g, .30, sala=.06, q="mus")


def ostinato(t0, t1, raizes, g=1.0, corda=True):
    """baixo sujo no 3-3-2 e cordas curtas em 16 avos. raizes: uma nota por compasso."""
    n = int(round((t1 - t0) / S16))
    for i in range(n):
        t, p, rz = t0 + i * S16, i % 8, raizes[(i // 8) % len(raizes)]
        if p in (0, 3, 6):
            poe(baixo(rz + "2", (.34, .34, .22)[p // 3]), t, .40 * g, 0, q="mus")
        if corda:
            a = nota(rz + "4")
            m = (a, a, a + 7, a, a + 12, a, a + 7, a)[p]
            poe(cordas([m], .115, 40 + p, .006, .05), t, (.17 if p in (0, 3, 6) else .10) * g, -.35 if i % 2 else .35, sala=.14, q="mus")


# o tema da sanfona: (16 avo, nota, quantos 16 avos)
TEMA = [(0, "A4", 2), (2, "D5", 1), (3, "E5", 1), (4, "F5", 2), (6, "E5", 1), (7, "D5", 1), (8, "C5", 2), (10, "D5", 1), (11, "A4", 3), (14, "G4", 1), (15, "A4", 1),
        (16, "A4", 2), (18, "D5", 1), (19, "E5", 1), (20, "F5", 2), (22, "G5", 1), (23, "A5", 1), (24, "G5", 1), (25, "F5", 1), (26, "E5", 2), (28, "D5", 4)]
ACORDE = {"D": ("D4", "F4", "A4"), "C": ("C4", "E4", "G4"), "Bb": ("Bb3", "D4", "F4"), "F": ("F4", "A4", "C5"), "A": ("A3", "C#4", "E4"), "DM": ("D4", "F#4", "A4", "D5")}


def tema(t0, t1, g=1.0, de=0, vira=0):
    n = int(round((t1 - t0) / S16))
    for v in range(n // 32 + 2):
        for p, nt, d in TEMA:
            i = v * 32 + p - de
            if 0 <= i < n:
                poe(sanfona([nota(nt) + vira, nota(nt) + vira + (3 if nt[0] in "DEAB" else 4)] if d > 1 else [nota(nt) + vira], min(d, n - i) * S16 * .92, i), t0 + i * S16, .40 * g, -.10, sala=.13, q="mus")


def chega(t0, t1, seq, g=1.0):
    """sanfona de base: acorde curto no contratempo."""
    for i in range(int(round((t1 - t0) / S16))):
        if i % 4 == 2:
            poe(sanfona(ACORDE[seq[(i // 8) % len(seq)]], .10, 200 + i % 5), t0 + i * S16, .17 * g, .22, sala=.10, q="mus")


def pancadao(t, raiz="D1", g=1.0, s=1, d=2.6, ab=1.0):
    poe(braam(raiz, d, s, ab), t, .62 * g, 0, sala=.20, sai=.5, q="mus")
    poe(golpe(2.0, 120, 34, s), t, .60 * g, 0, sala=.12, sai=.4, q="mus")
    poe(tambor(50, 30 + s), t, .55 * g, 0, sala=.3, q="mus")


def rufo(t0, t1, g=1.0, junto=False):
    n = int(round((t1 - t0) / (S16 / 2 if junto else S16)))
    for i in range(n):
        poe(TK[i % 3], t0 + i * (t1 - t0) / n, (.15 + .50 * (i / n) ** 1.6) * g, .3 * np.sin(i * 2.1), sala=.2, q="mus")


# ---------- 1. gancho (0 a 3 s): três pancadas ----------
pancadao(0, "D1", .95, 1, 1.5)
poe(sanfona(ACORDE["D"] + ("D5",), .42, 1), 0, .34, -.1, sala=.3, q="mus")
poe(trovao(2.4, 1, 1.0), 0, .50, .3, sala=.1)
poe(sirene(3.0, 1), 0, .11, -.5, sala=.35, sai=.05, dur=2.5)
pancadao(.75, "C1", .95, 2, 1.5)
poe(sanfona(ACORDE["C"] + ("E5",), .42, 2), .75, .34, .1, sala=.3, q="mus")
poe(motor(.80, (1500, 2100, 1900)), .72, .30, (-.6, .5), sai=.12)
poe(buzina(.34), .80, .20, .1, sala=.15)
pancadao(1.5, "Bb0", 1.15, 3, 2.2)
poe(sanfona(ACORDE["Bb"] + ("F5",), .9, 3, (.8, 1, 1)), 1.5, .34, 0, sala=.3, q="mus")
poe(vento(1.15, 380, .6, 80, 3), 1.42, .55, 0, ent=.1, sai=.06, sala=.1)
poe(trovao(2.2, 2, 1.0), 1.54, .42, -.4, sala=.1)
poe(subida(1.0, 1), 1.5, .34, 0, sai=.01, q="mus")
poe(golpe(1.1, 90, 30, 9), 2.5, .34, 0, sala=.3)

# ---------- 2. rodoviária e o olhar (3 a 8,5 s) ----------
a, b = no("estacao", 4 / 24), INI["devorador"] / FPS
poe(vento(b - a + .1, 300, .55, 45, 5, .35, .22), a, .20, (-.3, .3, -.2), ent=.8, sai=.1)
poe(chuva(b - a, 1), a, .07, .1, ent=.6, sai=.2)
poe(motor(3.1, (560, 555, 565), .5, 2), a, .17, 0, ent=.3, sai=.25, hi=1500)
poe(trovao(3.2, 3, .3), no("estacao", .35) + .25, .26, .5, sala=.2, hi=2400)
poe(zumbe(.36, 1), no("estacao", 1.08), .22, 0, sala=.1)
poe(baque(5, 200, .2, .2), no("estacao", 1.42), .20, 0)
poe(ar_porta(.85, 1), no("estacao", 2.08), .34, .1, sala=.15)
poe(sanfona(("D4", "A4"), 2.8, 11, (.15, .55, .8, .55, .25)), 3.05, .15, -.2, sala=.55, q="mus")
for t_, nt, d_, g_ in ((6.0, "A4", .46, .30), (6.5, "D5", .46, .32), (7.0, "F5", .72, .36), (7.75, "E5", .22, .30), (8.0, "D5", .48, .32)):
    poe(sanfona([nt], d_, 12, (.5, 1, .8)), t_, g_, -.1, sala=.6, q="mus")
poe(cordas(("D3", "A3", "D4"), 2.5, 7, .9, .05, 9), 6.0, .11, 0, sala=.3, q="mus")
baiao(6.0, 8.5, .62, 0, False, 1.1)
for k in range(5):
    poe(ZA[k % 3], 6.0 + k * .5, .30 + .06 * k, 0, sala=.1, q="mus")
poe(trovao(2.6, 4, .8), no("olhar", .72) + .05, .42, -.5, sala=.15)
poe(tremula(1.0, 1), no("olhar", 1.1), .10, (.6, -.5))
poe(trovao(2.8, 5, 1.0), no("olhar", 1.95) + .04, .50, .4, sala=.15)
poe(subida(1.0, 2), 7.5, .46, 0, sai=.01, q="mus")

# ---------- 3. o Devorador (8,5 a 11,5 s) ----------
a = INI["devorador"] / FPS
pancadao(a, "D1", 1.25, 4, 3.0, 1.4)
poe(prato(2.6, 1), a, .22, .2, sala=.2, q="mus")
poe(vento(3.05, 260, .5, 60, 7, 1.0, .4), a, .62, (-.2, .2), sai=.08, sala=.08)
poe(sirene(3.0, 2, 230, 610, 1.4), a, .15, -.45, sala=.45, sai=.08)
poe(coro(("D3", "A3", "D4", "F4"), 3.0, 1, (0, 1, .8, 1)), a, .20, 0, sala=.4, sai=.05, q="mus")
poe(trovao(2.8, 6, 1.0), no("devorador", .30) + .03, .52, .5, sala=.15)
pancadao(INI["devorador"] / FPS + 1.25, "Bb0", 1.1, 5, 2.0)
poe(trovao(2.6, 7, 1.0), no("devorador", 1.62) + .03, .48, -.5, sala=.15)
for k in range(5):
    poe(tremula(.8, 3 + k, 120 + 30 * k), a + .3 + k * .5, .09, (.8, -.8) if k % 2 else (-.8, .8))
rufo(a + 2.0, a + 3.0, 1.0)
poe(subida(1.0, 3), a + 2.0, .50, 0, sai=.01, q="mus")

# ---------- 4. a corrida (11,5 a 20,5 s): baião ----------
a, v = INI["embarque"] / FPS, INI["vaca"] / FPS
poe(prato(2.2, 2), a, .24, -.2, sala=.2, q="mus")
pancadao(a, "D1", .85, 6, 1.6)
d_ = INI["pneu"] / FPS                                      # o compasso recomeça no pneu: daqui até a vaca tudo cai no tempo forte
baiao(a, d_, .95, 1.15)
ostinato(a, d_, ("D",), .8)
pancadao(d_, "D1", .55, 16, 1.0)
baiao(d_, v, 1.0, 1.0)
ostinato(d_, v, ("D", "D", "C", "D", "C", "Bb", "C", "D"), 1.0)
chega(d_, v, ("D", "D", "C", "D", "C", "Bb", "C", "D"), 1.0)
tema(INI["volante"] / FPS, v, 1.15)
poe(prato(2.0, 3), INI["volante"] / FPS, .16, .3, q="mus")
poe(prato(2.4, 4), INI["fuga"] / FPS, .24, -.3, sala=.2, q="mus")
pancadao(INI["fuga"] / FPS, "D1", .8, 7, 1.8)
poe(vento(v - a + .05, 340, .6, 70, 9, .7, .4), a, .24, (.3, -.3, .2), ent=.2, sai=.06)
for k, t_ in enumerate((.36, .79, 1.22)):
    poe(baque(k, 92, .5), no("embarque", t_), .55, (-.2, .1, .2)[k], sala=.05)
    poe(baque(20 + k, 120, .4), no("embarque", t_ + .17), .34, .1)
m0 = no("pneu", 0) - .15
poe(motor(1.25, (620, 900, 2100, 2350), 1.3, 3), m0, .42, 0, ent=.05, sai=.06)
poe(canta_pneu(.72, 1), no("pneu", .20), .30, -.2, sala=.08)
poe(filtro(ruido(R(70), .9), 900, 7000) * np.exp(-((T(.9) - .35) / .22) ** 2), no("pneu", .12), .13, -.3)
poe(motor(2.05, (1700, 2250, 1650, 2200), 1.0, 4), INI["volante"] / FPS, .26, 0, sai=.05, hi=1700)
poe(chuva(2.0, 3, .8), INI["volante"] / FPS, .10, 0, sai=.05)
poe(trovao(2.4, 8, .9), no("volante", 1.0) + .03, .40, .4, sala=.1)
f = INI["fuga"] / FPS
poe(motor(4.5, (1500, 2100, 2350, 2000, 2400, 2350), 1.3, 5), f, .34, (.35, .1, -.35, -.5), sai=.06)
poe(buzina(.20), f + .25, .22, .1, sala=.2)
poe(buzina(.46), f + .52, .22, .1, sala=.2)
poe(trovao(2.4, 9, 1.0), no("fuga", .55) + .03, .46, .6, sala=.12)
cai = no("fuga", 2.0)
poe(sopro(1.15, 1, 220, 1500, .86), cai - 1.02, .52, (.9, .5), sai=.02)
t_ = T(.85)
poe(varre(1250 * np.exp(-t_ * 1.25)) * np.minimum(1, t_ / .3), cai - .86, .11, .5, sai=.02, sala=.2)
poe(ferragem(1.9, 1), cai, 1.0, .40, sala=.25)
poe(golpe(1.8, 130, 32, 21, 2.4), cai, .62, .2, sala=.15)
poe(ferragem(1.0, 2, .6, .5), cai + .63, .46, .5, sala=.15)
poe(ferragem(.8, 3, .4, .3), cai + 1.26, .24, .6, sala=.15)
poe(canta_pneu(.95, 2, 900), cai - .34, .30, -.3, sala=.08)
poe(trovao(2.2, 10, 1.0), no("fuga", 3.1) + .03, .42, -.5, sala=.12)
poe(tremula(.9, 12, 170), f + 3.4, .14, (.9, -.7))

# ---------- 5. a vaca (20,5 a 23,5 s): a música some ----------
fim = BUS["mus"][int((v - .5) * SR):int(v * SR)].mean(1)                                 # a fita para
idx = np.cumsum(np.linspace(1, .02, int(.50 * SR)))
poe(np.interp(idx, np.arange(len(fim)), fim), v, .85, 0, sai=.12, q="mus")
BUS["mus"][int(v * SR) + int(.5 * SR):int((v + 2.5) * SR)] *= 0
poe(vento(3.0, 520, .35, 26, 11, .10, .10), v, .20, (.3, -.3), ent=.35, sai=.1, sala=.1)
poe(motor(3.0, (900, 820, 800, 900), .4, 6), v, .10, 0, ent=.3, sai=.1, hi=900)
poe(muuu(1.55, 1), v + .42, .62, (-.95, -.2, .5, .95), sala=.25, vel=1.0)
poe(sopro(1.6, 3, 160, 620, .5), v + .30, .22, (-.9, .9))
for t_, ab in ((2.20, True),):
    poe(TA[1] if ab else TF[0], v + t_, .22, .2, sala=.5)
rufo(v + 2.75, v + 3.0, .8)
poe(subida(.4, 4, False), v + 2.6, .22, 0, sai=.01, q="mus")

# ---------- 6. abasteça, sobreviva, não deixe ninguém (23,5 a 32 s) ----------
a, c, r_, p = INI["bico"] / FPS, INI["carga"] / FPS, INI["resgate"] / FPS, INI["portao"] / FPS
lento, volta, maos = no("resgate", 2.35), no("resgate", 4.2), no("resgate", 3.55)
for t0, rz, s_ in ((a, "D1", 8), (c, "C1", 9), (r_, "Bb0", 10)):
    pancadao(t0, rz, 1.1, s_, 2.0)
    poe(prato(2.2, 4 + s_), t0, .24, .2, sala=.2, q="mus")
baiao(a, r_ + 2.25, 1.0, 1.1)
ostinato(a, r_ + 2.25, ("D", "D", "C", "C", "Bb", "C", "D"), 1.05)
chega(a, r_ + 2.25, ("D", "D", "C", "C", "Bb", "C", "D"), 1.0)
tema(a, r_ + 2.25, 1.2)
poe(coro(("D4", "A4"), 4.0, 3, (0, .6, .8, 1)), a, .10, 0, sala=.4, q="mus")
poe(coro(("Bb3", "F4", "D4"), 2.3, 4, (.4, .8, 1, .6)), r_, .13, 0, sala=.4, q="mus")
poe(vento(r_ - a, 330, .6, 70, 13, .7, .4), a, .24, (-.3, .3), sai=.1)
poe(bomba(1.95, 1), a, .20, .3, sai=.05)
poe(trovao(2.4, 11, 1.0), no("bico", .95) + .03, .44, -.5, sala=.12)
for k in range(8):
    poe(baque(40 + k, 130, .15, .25), c + .06 + k * .27, .30, (-.12, .12)[k % 2])
    poe(baque(60 + k, 150, .10, .22), c + .17 + k * .26, .14, -.4)
poe(baque(80, 110, .1), no("carga", .55) + .22, .50, .3, sala=.05)
poe(baque(81, 170, .5), no("carga", 1.10) + .22, .46, -.3, sala=.05)
poe(baque(82, 190, .4), no("carga", 1.10) + .46, .26, -.4)
poe(trovao(2.2, 12, 1.0), no("carga", 1.3) + .03, .44, .5, sala=.12)
poe(motor(2.4, (1200, 1700, 2000), 1.1, 7), r_, .26, .3, sai=.12)
poe(vento(lento - r_ + .1, 300, .5, 60, 14, .9, .4), r_, .34, 0, sai=.2)
for k in range(9):
    poe(baque(100 + k, 125, .1, .25), r_ + .05 + k * .27, .32, -.25 + .03 * k)
poe(trovao(2.2, 13, 1.0), no("resgate", .9) + .03, .42, -.5, sala=.12)
# câmera lenta: tudo afunda, sobra o coração
u = T(.55)
poe(varre(150 * np.exp(-u * 3.6) + 34) * np.exp(-u * 1.6), lento - .10, .55, 0, sala=.3)
poe(vento(volta - lento, 190, .3, 30, 15, .9, .05), lento, .30, 0, ent=.05, sai=.15, hi=900, sala=.2)
for k, g_ in enumerate((.70, .82, .95)):
    poe(coracao(), lento + .10 + k * .5, g_, 0, sala=.1)
poe(coro(("Bb3", "D4", "F4", "Bb4"), maos - lento + .15, 5, (.1, .5, .8, 1)), lento, .30, 0, sala=.5, sai=.15, q="mus")
poe(cordas(("Bb2", "F3", "D4"), maos - lento + .1, 9, .3, .1, 0), lento, .16, 0, sala=.4, q="mus")
poe(sanfona(("F5",), maos - lento, 31, (.2, .6, 1)), lento, .16, -.1, sala=.6, q="mus")
poe(baque(120, 150, .0, .3), maos, .62, 0, sala=.3)
pancadao(maos, "C1", .75, 11, 1.4, .8)
poe(coro(("C4", "E4", "G4", "C5"), p - maos, 6, (1, 1, .9)), maos, .36, 0, sala=.5, sai=.08, q="mus")
poe(sanfona(("C5", "E5", "G5"), p - maos - .05, 32, (.9, 1, .9)), maos, .22, .1, sala=.4, q="mus")
poe(subida(.95, 5), p - .95, .40, 0, sai=.01, q="mus")
poe(sopro(.5, 5, 200, 1700, .7), volta - .25, .40, (-.5, .5))
poe(trovao(1.6, 14, 1.0), no("resgate", 4.35) + .02, .42, .5, sala=.1)

# ---------- 7. o portão (32 a 35 s) ----------
bate = no("portao", 2.5)
pancadao(p, "D1", 1.1, 12, 2.2)
poe(prato(2.2, 14), p, .24, -.2, sala=.2, q="mus")
baiao(p, bate, 1.05, 1.2)
ostinato(p, bate, ("D", "Bb", "C"), 1.1)
chega(p, bate, ("D", "Bb", "C"), 1.0)
tema(p, bate, 1.15, 16)
poe(motor(2.7, (1500, 2100, 2400, 900), 1.2, 8), p, .30, 0, tunel=.5, sai=.2)
poe(buzina(.72), p + .55, .22, 0, tunel=.7)
poe(alarme(1.45), no("portao", 1.05), .13, .4, tunel=.6)
poe(desce_portao(.72, 1), no("portao", 1.88), .52, 0, tunel=.5)
poe(canta_pneu(.62, 3, 820), no("portao", 1.92), .26, 0, tunel=.5)
poe(golpe(2.6, 150, 28, 31, 3.0), bate, 1.15, 0, tunel=.9, sai=.6)
poe(ferragem(1.6, 9, 1.0, 0), bate, .75, 0, tunel=.9)
poe(ar_porta(.8, 4), bate + .28, .20, 0, tunel=.5)

# ---------- 8. no escuro (35,75 a 38,5 s) ----------
e = INI["escuro"] / FPS
for k, (pp, f_, pn) in enumerate(((2.2, 820, 0), (2.5, 1050, -.4), (2.05, 700, .4))):
    poe(folego(2.6, pp, k, f_), e + .02 + .05 * k, (.17, .11, .12)[k], pn, ent=.05, sai=.2, tunel=.2)
for k, t_ in enumerate((.10, .85, 1.45, 1.95, 2.35)):
    poe(coracao(), e + t_, (.42, .42, .46, .62, .55)[k], 0)
poe(vento(2.75, 150, .3, 30, 21, 1.2, .02), e - .6, .16, 0, ent=.5, sai=.2, hi=500, tunel=.4)
poe(zumbe(.5, 7), e + .3, .05, .5, tunel=.3)
for t_ in (.55, 1.62):
    u = T(.10)
    poe(np.sin(PI2 * (1500 + 900 * u / .1) * u) * np.exp(-u * 50), e + t_, .12, -.5, tunel=1.0)
b_ = no("escuro", 1.75)
poe(golpe(1.8, 120, 30, 41, 2.6), b_, .95, .2, tunel=.8)
poe(ferragem(1.3, 12, .8, 0), b_, .50, .3, tunel=.8, hi=2600)
poe(baque(140, 90, .6), b_ + .34, .34, .4, tunel=.7)
poe(subida(.95, 7), NOME / FPS - .95, .55, 0, sai=.01, q="mus")
poe(prato(1.1, 21)[::-1], NOME / FPS - 1.1, .30, 0, ent=.4, sai=.005, q="mus")

# ---------- 9. o nome (39 a 44,5 s) ----------
c, n_, z = INI["cartaz"] / FPS, NOME / FPS, FIM / FPS
poe(trovao(2.6, 16, 1.0), no("cartaz", .12) + .02, .50, .4, sala=.15)
poe(vento(z - c, 280, .5, 60, 23, .9, .35), c, .26, (-.2, .2), ent=.2, sai=1.2)
pancadao(n_, "D1", 1.35, 14, 3.4, 1.5)
poe(prato(3.2, 22), n_, .28, 0, sala=.3, q="mus")
poe(coro(("D3", "A3", "D4", "F#4", "A4"), 3.4, 8, (1, .9, .7, .5, 0)), n_, .26, 0, sala=.5, q="mus")
poe(sanfona(ACORDE["DM"], .60, 41, (1, 1, .8)), n_, .30, 0, sala=.4, q="mus")
g0 = n_ + .75
baiao(g0, g0 + 2.5, .85, .8)
ostinato(g0, g0 + 2.5, ("D", "C", "D"), .8, False)
chega(g0, g0 + 2.5, ("DM", "C", "DM"), .9)
for p_, nt, d_ in ((0, "A4", 2), (2, "D5", 1), (3, "E5", 1), (4, "F#5", 2), (6, "E5", 1), (7, "D5", 1), (8, "C5", 2), (10, "D5", 1), (11, "E5", 1), (12, "G5", 2), (14, "F#5", 1), (15, "E5", 1), (16, "D5", 4)):
    poe(sanfona([nt, nota(nt) - 12], d_ * S16 * .92, 50 + p_), g0 + p_ * S16, .40, -.1, sala=.18, q="mus")
poe(trovao(2.4, 17, .8), no("cartaz", 2.9) + .03, .34, -.5, sala=.15)
pancadao(g0 + 2.5, "D1", .95, 15, 1.9)
poe(sanfona(ACORDE["DM"], .30, 60), g0 + 2.5, .34, 0, sala=.4, q="mus")
poe(buzina(.13), g0 + 3.0, .26, .1, sala=.25)                                             # bi-bi
poe(buzina(.24), g0 + 3.22, .26, .1, sala=.25)

# ---------- falas ----------
FALAS_ = [(radio(voz("faber_aviso_0", 1.06)), INI["estacao"] / FPS + .22, .60, 0, .05), (grito(voz("jeff_corre_1", 1.12)), INI["embarque"] / FPS + .10, .66, .1, .10), (grito(voz("cadu_acelera_0", 1.10)), INI["volante"] / FPS + .22, .86, -.2, .06),
          (voz("cadu_vacae_0", 1.04, .16), v + 1.42, .80, -.1, .05), (radio(voz("faber_falta_0", 1.0), 2), e + .06, .58, 0, .05), (radio(voz("faber_sorte_2", 1.0), 3), e + 1.95, .56, 0, .05)]
for x, t_, g_, pn, sl in FALAS_:
    poe(x, t_, g_, pn, sala=sl, q="voz")
    print("fala em %.2f a %.2f s (quadros %d a %d)" % (t_, t_ + len(x) / SR, t_ * FPS, (t_ + len(x) / SR) * FPS))


# ---------------------------------------------------------------- ecos, mistura e finalização
def ir(d, brilho, s, atraso=.02):
    t = T(d)
    r = R(1100 + s)
    x = np.stack([filtro(ruido(r, d), 160, brilho) * np.exp(-t * 6.9 / d) + filtro(ruido(r, d), 160, brilho * .4) * np.exp(-t * 4.6 / d) * .6 for _ in range(2)], 1)
    return np.pad(x / np.sqrt((x ** 2).sum(0)), ((int(atraso * SR), 0), (0, 0)))


def eco(b, h):
    return np.stack([fftconvolve(b[:, c], h[:, c])[:N] for c in (0, 1)], 1)


def envol(x, sobe=.004, cai=.12):
    p = np.sqrt(np.mean(x ** 2, 1)) if x.ndim > 1 else np.abs(x)
    q_ = 64
    m = p[:len(p) // q_ * q_].reshape(-1, q_).max(1)
    a, b = np.exp(-q_ / SR / sobe), np.exp(-q_ / SR / cai)
    y, v_ = np.empty(len(m)), 0.0
    for i, k in enumerate(m):
        v_ = k + (v_ - k) * (a if k > v_ else b)
        y[i] = v_
    return np.interp(np.arange(len(p)), np.arange(len(m)) * q_ + q_ / 2, y)


def aperta(x, limiar, razao, ganho):
    e_ = 20 * np.log10(envol(x) + 1e-6)
    return x * (10 ** ((np.minimum(0, (limiar - e_) * (1 - 1 / razao)) + ganho) / 20))[:, None]


t = np.arange(N) / SR
abaixa = 1 / (1 + 2.6 * np.clip(uniform_filter1d(envol(BUS["voz"], .02, .22), 2400) * 3.2, 0, 1))    # a música dá licença para a fala
BUS["mus"] *= abaixa[:, None]
BUS["fx"] *= (.35 + .65 * abaixa)[:, None]
ecos = eco(BUS["sala"], ir(2.2, 5200, 1)) * 1.0 + eco(BUS["tunel"], ir(3.0, 3200, 2, .045)) * 1.0
MIX = BUS["mus"] + BUS["fx"] * .92 + BUS["voz"] * 1.25 + ecos
g = np.ones(N)                                              # silêncios de verdade nos cortes
for a_, b_, k in ((2.5, 2.98, .22), (v + .55, v + .60, 1), (INI["cartaz"] / FPS - .5, INI["cartaz"] / FPS, .55)):
    g[(t >= a_) & (t < b_)] *= k
MIX *= uniform_filter1d(g, 480)[:, None]
faixa = lambda x, lo, hi: np.stack([filtro(x[:, c], lo, hi) for c in (0, 1)], 1)
grv, med, agu = faixa(MIX, 32, 115), faixa(MIX, 115, 1900), faixa(MIX, 1900, None)
eg = envol(grv, .003, .09)[:, None]
harm = faixa(np.tanh(grv / (eg + 1e-3) * 2.6) * eg, 150, 1000)                                  # o grave que o celular não toca vira harmônico que ele toca
x = grv * .62 + aperta(med, -20, 1.7, 2.0) + aperta(harm, -24, 1.6, 0) * .42 + aperta(agu, -28, 1.6, 2.5)
x *= np.minimum(1, (z - t).clip(0) / .55)[:, None]
x *= 10 ** (float(os.environ.get("GANHO", 0)) / 20)
at = int(.004 * SR)                                         # limitador com antecipação
pk = np.max(np.abs(x), 1)
red = np.minimum(1, .84 / np.maximum(maximum_filter1d(pk, 2 * at + 1), 1e-6))
red = np.minimum(red, uniform_filter1d(red, int(.030 * SR)))
red = uniform_filter1d(red, at)
x = np.clip(x * red[:, None], -.89, .89)
os.makedirs(E + "/som", exist_ok=True)


def grava(nome, x):
    w = wave.open(f"{E}/som/{nome}.wav", "wb")
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    w.close()


grava("trilha", x)
fone = faixa(x, 260, 14000)
grava("celular", fone)
if "--partes" in sys.argv:
    for k in ("mus", "fx", "voz"):
        grava(k, BUS[k] * .5)
eng = lambda k: " ".join("%g:%.0f" % (i, 20 * np.log10(np.sqrt(np.mean(filtro(BUS[k].mean(1), 260, 14000)[i * SR:(i + 1) * SR] ** 2)) + 1e-9)) for i in range(int(z)))
print("música:  " + eng("mus"))
print("efeitos: " + eng("fx"))
rm = lambda y, a_, b_: 20 * np.log10(np.sqrt(np.mean(y[int(a_ * SR):int(b_ * SR)] ** 2)) + 1e-9)
print("limitador: mínimo %.2f, abaixo de .7 em %.1f%% do tempo" % (red.min(), 100 * np.mean(red < .7)))
print("cheio:   " + " ".join("%g:%.0f" % (i, rm(x, i, i + 1)) for i in range(int(z))))
print("celular: " + " ".join("%g:%.0f" % (i, rm(fone, i, i + 1)) for i in range(int(z))))
