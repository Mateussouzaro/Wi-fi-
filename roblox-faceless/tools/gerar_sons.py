#!/usr/bin/env python3
"""FACELESS: todos os sons do jogo, sintetizados aqui (numpy -> wav -> ogg pelo ffmpeg; método copiado de roblox-noite-sem-natal). Nenhuma
gravação de terceiros, nenhuma voz humana: não há licença a conferir. OGG porque o MP3 deixa uma falha no ponto de repetição dos laços.

uso: python3 tools/gerar_sons.py --so-gerar [nome ...]     gera .sons/<nome>.ogg (fora do git) e mostra duração, pico e RMS
     python3 tools/gerar_sons.py --enviar [nome ...]       também envia o que mudou como áudio do dono e grava os ids em config/ids.json
O proxy injeta a chave da Open Cloud; este script nunca lê nem imprime chave. Retomável: config/sons_enviados.json guarda o hash de cada
som já enviado. A ordem de SONS é a de importância (se a cota mensal de áudio acabar, faltam os últimos). Story: FACELESS-SISTEMAS
"""
import hashlib, json, pathlib, subprocess, sys, time, wave
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
SAIDA, IDS, ENVIADOS, CRIADOR = ROOT / ".sons", ROOT / "config" / "ids.json", ROOT / "config" / "sons_enviados.json", "7901217110"
SR, PI2 = 44100, 2 * np.pi


def R(s): return np.random.default_rng(1997 + s)
def T(d): return np.arange(int(round(d * SR))) / SR
def norm(x, p=0.9): return x / (np.max(np.abs(x)) + 1e-9) * p
def rms(x, alvo): return np.tanh(x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * alvo * 1.02)  # laços: volume médio igual, sem estalar
def ruido(r, d): return r.standard_normal(int(round(d * SR)))
def seno(f, t, fase=0.0): return np.sin(PI2 * f * t + fase)
def varre(f): return np.sin(PI2 * np.cumsum(f) / SR)  # frequência variável (vetor)
def morre(t, k): return np.exp(-t * k)
def sobe(t, a): return np.minimum(1, t / a)


def filtro(x, lo=None, hi=None, ordem=4):
    X, f = np.fft.rfft(x), np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    if hi: X *= 1 / (1 + (f / hi) ** ordem)
    if lo: X *= 1 / (1 + (lo / f) ** ordem)
    return np.fft.irfft(X, len(x))


def eco(x, dec=1.2, mix=0.3, brilho=4500, anel=False, s=0, pre=0.012):
    """Sala: resposta de ruído que decai. anel = convolução circular (laço sem emenda)."""
    n = int(dec * SR); r = R(900 + s)
    ir = filtro(r.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.9 / dec), 120, brilho)
    ir = np.concatenate([np.zeros(int(pre * SR)), ir])
    m = len(x) if anel else len(x) + len(ir)
    if anel and len(ir) > m: ir = ir[:m]
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    seco = np.zeros(m); seco[:len(x)] = x
    return seco * (1 - mix) + norm(y, np.max(np.abs(x)) + 1e-9) * mix


def por(out, t0, s, g=1.0):
    """Soma s em out a partir de t0; o que passar do fim volta ao começo (bom para laços)."""
    i, n = int(t0 * SR) % len(out), len(out)
    s = s[:n] * g; k = min(len(s), n - i)
    out[i:i + k] += s[:k]
    if k < len(s): out[:len(s) - k] += s[k:]


def corta(out, t0, s, g=1.0):
    i = int(t0 * SR); k = min(len(s), len(out) - i)
    if k > 0: out[i:i + k] += s[:k] * g


def laco(x, fade=0.5):
    k = int(fade * SR); w = np.linspace(0, 1, k); y = x[:-k].copy(); y[:k] = y[:k] * np.sqrt(w) + x[-k:] * np.sqrt(1 - w)
    return y


def modos(d, lista, r=None):
    """Corpo que ressoa: [(freq, ganho, amortecimento)]."""
    t = T(d)
    return sum(g * np.sin(PI2 * f * t + (r.uniform(0, 6.28) if r else 0)) * np.exp(-t * k) for f, g, k in lista)


def rangido(d, f0, f1, r, dur=0.07, lo=220, hi=2400):
    """Madeira presa e solta: trem de pulsos irregular passando por ressonâncias."""
    t = T(d); f = f0 + (f1 - f0) * (t / d) + 0.12 * f0 * np.sin(PI2 * r.uniform(0.6, 1.4) * t) + 0.05 * f0 * np.sin(PI2 * 7 * t)
    ph = np.cumsum(f) / SR; p = (np.mod(ph, 1) < dur) * (1 + 0.5 * r.standard_normal(len(t)))
    c = filtro(p, lo, hi)
    return c + 0.7 * filtro(p, f0 * 3, f0 * 5) + 0.5 * filtro(p, f0 * 7, f0 * 9)


def estalos(d, n, r, lo=700, hi=6000, junto=1.0):
    x = np.zeros(int(d * SR))
    for i in range(n):
        k = T(0.05); s = filtro(r.standard_normal(len(k)), lo, hi) * morre(k, r.uniform(90, 200)) + seno(r.uniform(140, 260), k) * morre(k, 90) * 0.5
        corta(x, r.uniform(0, d - 0.06) ** junto if junto != 1 else r.uniform(0, d - 0.06), s, r.uniform(0.35, 1))
    return x


# ---------------------------------------------------------------------------------------------------- passos
def passo(tipo):
    r = R({"carpete": 1, "madeira": 2, "azulejo": 3, "concreto": 4, "metal": 5, "molhado": 6}[tipo]); t = T(0.42); n = ruido(r, 0.42)
    baque = seno(74, t) * morre(t, 34) + seno(118, t) * morre(t, 46) * 0.5
    ponta = np.concatenate([np.zeros(int(0.062 * SR)), n[:-int(0.062 * SR)]])  # calcanhar e depois a ponta do pé
    kp = np.maximum(0, t - 0.062)
    if tipo == "carpete": x = baque + filtro(n, 90, 520) * morre(t, 30) * 1.3 + filtro(ponta, 400, 2200) * morre(kp, 40) * (t > 0.062) * 0.25
    elif tipo == "madeira": x = baque * 0.9 + modos(0.42, [(187, .9, 26), (322, .7, 34), (518, .45, 44), (873, .25, 60)], r) + filtro(n, 1200, 5000) * morre(t, 160) * 0.8 + filtro(ponta, 900, 3500) * morre(kp, 120) * (t > 0.062) * 0.45
    elif tipo == "azulejo": x = baque * 0.5 + modos(0.42, [(640, .4, 60), (1430, .35, 80), (2610, .25, 110)], r) + filtro(n, 1800, 8000) * morre(t, 190) * 1.3 + filtro(ponta, 1500, 7000) * morre(kp, 150) * (t > 0.062) * 0.6
    elif tipo == "concreto": x = baque * 0.8 + filtro(n, 500, 3200) * morre(t, 70) + filtro(ponta, 900, 5200) * morre(kp, 55) * (t > 0.062) * 0.55
    elif tipo == "metal": x = baque * 0.6 + modos(0.42, [(241, .6, 9), (423, .5, 11), (737, .4, 14), (1213, .3, 18), (1891, .2, 24)], r) + filtro(n, 1500, 7000) * morre(t, 170)
    else:
        x = baque * 0.7 + filtro(n, 250, 1500) * morre(t, 22) * (0.6 + 0.4 * seno(46, t)) + filtro(ponta, 700, 3600) * morre(kp, 20) * (t > 0.062) * 0.5
        for _ in range(9): corta(x, r.uniform(0.05, 0.3), varre(np.linspace(r.uniform(700, 1500), r.uniform(1600, 2900), int(0.03 * SR))) * morre(T(0.03), 90), r.uniform(0.05, 0.2))
    return norm(eco(x, {"azulejo": .7, "concreto": .6, "metal": .8}.get(tipo, .3), {"azulejo": .24, "concreto": .18, "metal": .22}.get(tipo, .1)), 0.85)


def passo_ele():
    """Pé descalço, dez studs de altura: o baque, a pele batendo e a tábua que cede."""
    r = R(10); t = T(0.9); n = ruido(r, 0.9)
    x = varre(62 - 24 * np.minimum(1, t / 0.25)) * morre(t, 9) * 1.5 + filtro(n, 260, 1300) * morre(t, 38) * 0.9
    corta(x, 0.085, filtro(n, 500, 2600) * morre(t, 46), 0.45)
    corta(x, 0.16, rangido(0.5, 62, 88, r) * np.sin(np.pi * T(0.5) / 0.5) ** 2, 0.4)
    return norm(eco(x, 1.1, 0.24, 2600), 0.95)


# ---------------------------------------------------------------------------------------------------- ele
def ele_respira():
    """Ar passando por onde não há boca: oco, abafado, com um assobio fino no fundo. Dois ciclos, laço."""
    r = R(20); d = 7.2; t = T(d); n = r.standard_normal(len(t)); x = np.zeros(len(t))
    fase = np.mod(t, 3.6)
    ins, exp = np.clip(np.sin(np.pi * fase / 1.3), 0, 1) * (fase < 1.3), np.clip(np.sin(np.pi * (fase - 1.5) / 1.9), 0, 1) ** 1.3 * (fase > 1.5) * (fase < 3.4)
    x += filtro(n, 260, 620) * (ins * 0.7 + exp * 1.2) + filtro(n, 1100, 1700) * (ins * 0.35 + exp * 0.12)
    bolha = np.sin(PI2 * np.cumsum(23 + 6 * np.sin(PI2 * 0.9 * t)) / SR)
    x += filtro(n, 70, 260) * exp * (1 + 0.9 * np.sign(bolha)) * 0.9 + varre(41 + 5 * np.sin(PI2 * 1.7 * t)) * exp * 0.35
    x += varre(1480 + 130 * np.sin(PI2 * t / 3.6)) * ins * 0.045
    return rms(eco(filtro(x, 40, 3200), 0.8, 0.25, 2500, True, 1), 0.16)


def ele_grito():
    """O rosto se abre: puxa o ar para dentro e devolve um uivo metálico. Sem palavra, sem voz humana."""
    r = R(21); d = 3.0; t = T(d); n = r.standard_normal(len(t))
    puxa = filtro(n, 900, 5200) * np.clip(t / 0.42, 0, 1) ** 3 * (t < 0.42) * 0.9
    u = np.maximum(0, t - 0.42); a = np.minimum(1, u / 0.05) * np.exp(-np.maximum(0, u - 1.1) * 2.1) * (t > 0.42)
    x = np.zeros(len(t))
    for i, f in enumerate((587, 622, 881, 1318, 1409, 2093)):
        x += varre(f * (1 + 0.32 * np.exp(-u * 3.2) - 0.16 * np.minimum(1, u / 2) + 0.018 * np.sin(PI2 * (6.1 + i * .7) * t + i))) * (0.9 / (1 + i * 0.4))
    x = np.tanh(x * 1.4) * 0.6 + filtro(np.tanh(3 * varre(88 * (1 + 0.5 * np.exp(-u * 4)))) * (1 + 0.7 * seno(33, t)), 90, 1500) * 1.1 + filtro(n, 700, 3600) * 0.45
    return norm(eco(puxa + x * a + seno(38, t) * np.exp(-u * 3) * (t > 0.42) * 1.6, 1.9, 0.32), 0.95)


def ele_abre():
    r = R(22); x = np.zeros(int(1.9 * SR)); t = T(1.9); n = r.standard_normal(len(t))
    for i in range(16): corta(x, 0.05 + 1.1 * (i / 16) ** 1.3 + r.uniform(0, .03), estalos(0.08, 1, r, 600, 5200), 0.4 + 0.6 * i / 16)
    x += filtro(n, 180, 900) * np.clip(np.sin(np.pi * t / 1.5), 0, 1) ** 2 * (1 + np.sign(seno(17, t))) * 0.35 + filtro(n, 1500, 5000) * np.exp(-((t - 1.25) / 0.22) ** 2) * 0.35
    return norm(eco(x, 0.7, 0.2), 0.85)


def ele_estalo():
    r = R(23); x = estalos(0.5, 5, r, 800, 5500); corta(x, 0.02, modos(0.3, [(210, .8, 40), (480, .5, 60)], r), 0.7)
    return norm(eco(x, 0.6, 0.2), 0.8)


def ele_pega():
    r = R(24); t = T(1.8); n = ruido(r, 1.8)
    x = filtro(n, 400, 2600) * np.exp(-((t - 0.1) / 0.07) ** 2) * 0.8
    corta(x, 0.18, varre(90 - 50 * np.minimum(1, t / 0.3)) * morre(t, 6) * 2.2 + filtro(n, 150, 1600) * morre(t, 18) * 1.5)
    corta(x, 0.18, sum(np.sign(seno(f, t)) for f in (146, 155, 233, 247, 370)) * morre(t, 2.6) * 0.16)
    return norm(eco(np.tanh(x), 1.4, 0.28), 0.95)


def sussurro():
    r = R(25); d = 3.4; t = T(d); x = np.zeros(len(t)); p = 0.1
    while p < d - 0.5:
        L = r.uniform(0.1, 0.3); n = ruido(r, L); f1, f2 = r.uniform(420, 900), r.uniform(1300, 2700)
        s = (filtro(n, f1 * .8, f1 * 1.25, 8) * .8 + filtro(n, f2 * .85, f2 * 1.2, 8) + filtro(n, 4200, 9000) * .5 * (r.random() < .4)) * np.sin(np.pi * np.linspace(0, 1, len(n))) ** 1.4
        corta(x, p, s, r.uniform(.4, 1)); p += L + r.uniform(.02, .16)
    return norm(eco(x, 1.2, 0.35), 0.6)


def passos_atras():
    r = R(26); x = np.zeros(int(3.2 * SR)); p = passo("madeira")
    for i, t0 in enumerate((0.05, 0.62, 1.2, 1.76, 2.2)): corta(x, t0, p, (0.5, .62, .74, .9, 1)[i])
    corta(x, 2.35, rangido(0.6, 90, 130, r) * np.sin(np.pi * T(0.6) / 0.6), 0.35)
    return norm(eco(filtro(x, None, 2400), 0.9, 0.3), 0.8)


def batidas():
    r = R(27); x = np.zeros(int(3.4 * SR))
    for t0, g in ((0.05, .8), (0.42, .9), (0.8, 1), (2.0, .55), (2.16, .5)):
        k = T(0.35); corta(x, t0, modos(0.35, [(96, 1, 20), (171, .8, 26), (289, .5, 36), (452, .3, 50)], r) + filtro(ruido(r, .35), 300, 2200) * morre(k, 80), g)
    return norm(eco(x, 1.1, 0.3, 2600), 0.9)


# ---------------------------------------------------------------------------------------------------- portas e móveis
def trinco(r, g=1.0):
    x = np.zeros(int(0.22 * SR))
    for t0, a in ((0, .7), (0.055, 1), (0.09, .5)): corta(x, t0, modos(0.12, [(1250, .5, 60), (2350, .5, 80), (3900, .3, 110), (310, .6, 60)], r), a * g)
    return x


def porta_abre():
    r = R(30); x = np.zeros(int(1.9 * SR)); corta(x, 0, trinco(r), .8)
    k = T(1.35); corta(x, 0.16, rangido(1.35, 150, 235, r) * np.sin(np.pi * np.clip(k / 1.35, 0, 1)) ** .6, .8)
    return norm(eco(x, 0.9, 0.22), 0.8)


def porta_fecha():
    r = R(31); x = np.zeros(int(1.5 * SR)); k = T(0.4); corta(x, 0, rangido(0.4, 210, 160, r) * np.sin(np.pi * k / .4), .4)
    t = T(0.8); corta(x, 0.36, seno(66, t) * morre(t, 12) * 1.4 + modos(0.8, [(112, .8, 16), (204, .6, 22), (356, .3, 34)], r) + filtro(ruido(r, .8), 200, 1800) * morre(t, 40)); corta(x, 0.38, trinco(r), .6)
    return norm(eco(x, 1.0, 0.25), 0.9)


def porta_devagar():
    r = R(32); d = 3.8; k = T(d); x = rangido(d, 58, 118, r, .06, 200, 2100) * np.sin(np.pi * k / d) ** .45 * (0.55 + 0.45 * np.sin(PI2 * 0.55 * k) ** 2)
    return norm(eco(x, 1.3, 0.3), 0.75)


def trancada():
    r = R(33); x = np.zeros(int(1.1 * SR))
    for t0 in (0, .13, .3, .41, .6): corta(x, t0, trinco(r), r.uniform(.6, 1)); corta(x, t0 + .01, modos(.2, [(130, 1, 30), (245, .6, 40)], r), .7)
    return norm(eco(x, 0.7, 0.2), 0.8)


def armario():
    r = R(34); x = np.zeros(int(1.2 * SR)); k = T(.6); corta(x, 0, rangido(.6, 240, 330, r) * np.sin(np.pi * k / .6), .6); corta(x, .55, modos(.4, [(150, 1, 18), (268, .7, 26), (430, .4, 34)], r) + filtro(ruido(r, .4), 300, 2000) * morre(T(.4), 60), .9)
    return norm(eco(x, .5, .16), .75)


def pano():
    r = R(35); t = T(0.9); n = ruido(r, .9); a = np.exp(-((t - .14) / .07) ** 2) + .8 * np.exp(-((t - .38) / .1) ** 2) + .4 * np.exp(-((t - .66) / .06) ** 2)
    return norm(filtro(n, 700, 5200) * a * (.6 + .4 * np.abs(seno(31, t))), .6)


# ---------------------------------------------------------------------------------------------------- máquinas e energia
def motor(d, hz, r, aspereza=1.0):
    """Explosões de um motor velho: trem de pulsos com cilindros desiguais; d múltiplo de 4 ciclos para fechar o laço."""
    x = np.zeros(int(round(d * SR))); n = int(round(d * hz)); g = (1, .82, .93, .7)
    for i in range(n):
        k = T(0.09); s = seno(58, k) * morre(k, 42) * 1.5 + filtro(ruido(R(4000 + i % 4), .09), 90, 900) * morre(k, 55) * aspereza + modos(.09, [(173, .5, 50), (341, .35, 60)], R(4100 + i % 4))
        por(x, i / hz, s, g[i % 4])
    return x


def gerador():
    r = R(40); d = 4.0; x = motor(d, 24, r); t = T(d); v = r.standard_normal(len(t))
    x += filtro(v, 300, 1600) * (.12 + .06 * seno(24, t)) + seno(120, t) * .12 + seno(360, t) * .05
    for i in range(10): por(x, r.uniform(0, d), modos(.12, [(1730, .3, 70), (2950, .25, 90)], r), r.uniform(.1, .35))
    return rms(eco(x, 1.0, .2, 2500, True, 2), .2)


def gerador_liga():
    r = R(41); x = np.zeros(int(4.2 * SR)); corta(x, 0, modos(.3, [(190, 1, 22), (520, .6, 30), (1300, .4, 50)], r))
    t0, hz = .35, 3.2
    while t0 < 4.1:
        k = T(.1); corta(x, t0, seno(56, k) * morre(k, 36) * 1.4 + filtro(ruido(r, .1), 90, 1000) * morre(k, 45), .45 + .55 * min(1, hz / 20)); t0 += 1 / hz; hz = min(24, hz * (1.09 if t0 < 1.7 else 1.16))
    return norm(eco(x, 1.0, .22), .92)


def fusivel():
    r = R(42); x = np.zeros(int(1.1 * SR)); corta(x, 0, modos(.25, [(880, .8, 40), (1710, .6, 55), (3120, .4, 80)], r) + filtro(ruido(r, .25), 1500, 7000) * morre(T(.25), 120)); k = T(.5)
    corta(x, .16, filtro(np.sign(seno(100, k)) * (r.random(len(k)) < .5), 900, 7000) * morre(k, 8), .8); corta(x, .12, trinco(r), .5)
    return norm(eco(x, .6, .15), .8)


def energia():
    r = R(43); d = 3.4; t = T(d); x = np.zeros(len(t)); corta(x, 0, modos(.6, [(78, 1.6, 9), (143, 1, 14), (390, .5, 26)], r) + filtro(ruido(r, .6), 200, 3000) * morre(T(.6), 40)); s = np.minimum(1, t / 1.1)
    x += (varre(120 * s) * .5 + varre(240 * s) * .25 + varre(360 * s) * .12) * np.minimum(1, t / .8) * np.exp(-np.maximum(0, t - 1.6) * 1.1)
    for i in range(9): corta(x, .5 + i * .17 + r.uniform(0, .1), modos(.25, [(r.uniform(2100, 3900), .5, 26), (r.uniform(4200, 6200), .3, 36)], r), .35)
    return norm(eco(x, 1.6, .28), .9)


def apagao():
    r = R(44); d = 3.6; t = T(d); q = np.exp(-t * 1.5); x = (varre(120 * q) * .6 + varre(240 * q) * .3 + varre(480 * q) * .12) * np.exp(-t * .9)
    corta(x, .04, modos(.8, [(52, 2.2, 6), (97, 1.2, 9), (260, .6, 20)], r) + filtro(ruido(r, .8), 150, 2600) * morre(T(.8), 26), 1.1); corta(x, .3, filtro(ruido(r, .5), 2500, 9000) * morre(T(.5), 30), .25)
    return norm(eco(x, 2.4, .4), .95)


def zumbido():
    r = R(45); d = 4.0; t = T(d); x = sum(seno(120 * k, t, k) * g for k, g in ((1, .5), (2, .8), (3, .35), (4, .45), (6, .25), (8, .16), (11, .1))) * (1 + .12 * seno(.75, t) + .06 * seno(3.25, t))
    for _ in range(14): por(x, r.uniform(0, d), filtro(ruido(r, .02), 2000, 9000), r.uniform(.2, .8))
    return rms(filtro(x, 90, 5200), .1)


def estalo_luz():
    r = R(46); x = np.zeros(int(.8 * SR))
    for t0 in (0, .07, .11, .26, .31, .5): corta(x, t0, filtro(ruido(r, .05), 1800, 9000) * morre(T(.05), 130) + modos(.05, [(3300, .5, 90)], r), r.uniform(.4, 1))
    return norm(eco(x, .5, .15), .7)


def elevador():
    r = R(47); d = 5.0; t = T(d); x = seno(50, t) * .7 + seno(100, t) * .5 + seno(150, t) * .2 + filtro(r.standard_normal(len(t)), 80, 700) * (.3 + .1 * seno(3.2, t))
    for i in range(16): por(x, i * d / 16, modos(.12, [(410, .5, 50), (980, .3, 70)], r), .35)
    for _ in range(3): por(x, r.uniform(0, d), rangido(.7, 130, 190, r) * np.sin(np.pi * T(.7) / .7), .35)
    return rms(eco(x, 1.0, .25, 2600, True, 3), .16)


def sino(f0, d, r, k=1.0):
    return modos(d, [(f0, 1, 1.6 * k), (f0 * 2.76, .5, 2.8 * k), (f0 * 5.4, .28, 5 * k), (f0 * 8.93, .14, 9 * k), (f0 * 1.004, .5, 1.8 * k)], r) + filtro(ruido(r, d), 2500, 8000) * morre(T(d), 120) * .4


def elevador_ding(): return norm(eco(sino(1174.7, 2.4, R(48)), 1.6, .28), .8)


def grade():
    r = R(49); x = np.zeros(int(2.0 * SR))
    for i in range(20): corta(x, .02 + .95 * (i / 20) ** .8 + r.uniform(0, .012), modos(.14, [(r.uniform(900, 1500), .6, 44), (r.uniform(2300, 3600), .5, 60), (r.uniform(4500, 6400), .25, 80)], r), r.uniform(.3, .7))
    corta(x, 1.05, modos(.8, [(147, 1.3, 8), (318, .9, 10), (691, .7, 12), (1490, .5, 16), (2710, .3, 22)], r) + filtro(ruido(r, .8), 300, 4000) * morre(T(.8), 36), 1.0)
    return norm(eco(x, 1.2, .25), .9)


def portao():
    r = R(50); d = 4.0; x = motor(d, 12, r, .5) * .5; t = T(d); x += filtro(r.standard_normal(len(t)), 200, 1500) * (.3 + .12 * seno(1.5, t)) + seno(100, t) * .25
    for i in range(48): por(x, i * d / 48 + r.uniform(0, .02), modos(.1, [(r.uniform(700, 1200), .5, 50), (r.uniform(1900, 3300), .4, 70)], r), r.uniform(.15, .5))
    for _ in range(2): por(x, r.uniform(0, d), rangido(1.1, 170, 250, r, .07, 400, 4200) * np.sin(np.pi * T(1.1) / 1.1), .4)
    return rms(eco(x, 1.6, .3, 3500, True, 4), .22)


def alavanca():
    r = R(51); x = np.zeros(int(1.0 * SR))
    for i in range(6): corta(x, i * .055, modos(.08, [(780, .6, 70), (1900, .4, 90)], r), .5)
    corta(x, .36, modos(.5, [(118, 1.3, 14), (265, .9, 20), (640, .6, 28), (1550, .3, 44)], r) + filtro(ruido(r, .5), 300, 3000) * morre(T(.5), 50))
    return norm(eco(x, .9, .22), .88)


# ---------------------------------------------------------------------------------------------------- telefone, TV, relógio, papéis
def telefone():
    r = R(60); x = np.zeros(int(5.0 * SR)); a, b = modos(.4, [(1580, 1, 9), (3170, .5, 14), (4890, .3, 20)], r), modos(.4, [(1890, 1, 9), (3790, .5, 14), (5850, .3, 20)], r)
    for i in range(38): por(x, i / 21.0, a if i % 2 else b, .5 + .1 * np.sin(i))
    return rms(eco(x, .7, .18, 5000, True, 5), .12)


def telefone_fora():
    """O que se ouve no fone: linha, um sopro e sílabas partidas que não dizem nada."""
    r = R(61); d = 5.2; t = T(d); n = r.standard_normal(len(t)); x = filtro(n, 400, 2600) * .18 + seno(100, t) * .05 + filtro(n, 300, 900) * np.clip(np.sin(PI2 * t / 2.6 - .8), 0, 1) ** 2 * .9; p = 1.1
    while p < d - .7:
        L = r.uniform(.12, .34); k = T(L); f0 = r.uniform(84, 118); b = np.sign(varre(np.full(len(k), f0) * (1 + .12 * np.sin(PI2 * 3 * k)))); f1, f2 = r.uniform(380, 760), r.uniform(900, 2000)
        corta(x, p, (filtro(b, f1 * .85, f1 * 1.2, 8) + filtro(b, f2 * .88, f2 * 1.15, 8) * .5) * np.sin(np.pi * k / L) ** 1.5, r.uniform(.5, 1)); p += L + r.uniform(.05, .5)
    corta(x, d - .22, trinco(r), 1.2)
    return norm(np.tanh(filtro(x, 320, 3000, 8) * 1.6), .7)


def estatica():
    r = R(62); d = 4.0; t = T(d + .4); n = r.standard_normal(len(t)); x = filtro(n, 500, 7000) * (.7 + .3 * np.sign(seno(50, t)) * .3) + seno(100, t) * .12
    for _ in range(40): corta(x, r.uniform(0, d), filtro(ruido(r, .03), 200, 5000), r.uniform(1, 3))
    return rms(laco(x, .4), .12)


def fita():
    r = R(63); x = np.zeros(int(2.4 * SR)); corta(x, 0, modos(.3, [(230, 1, 24), (540, .6, 34), (1220, .4, 50)], r)); corta(x, .28, trinco(r), 1); k = T(1.7)
    corta(x, .5, varre(np.minimum(1, k / .5) * 320) * .25 * np.exp(-np.maximum(0, k - .7) * 3) + filtro(ruido(r, 1.7), 600, 6500) * np.minimum(1, k / .3) * .5 * (1 + .6 * np.sign(seno(9, k))) * np.exp(-np.maximum(0, k - 1.1) * 4), .8)
    return norm(x, .75)


def tique():
    r = R(64); x = np.zeros(int(2.2 * SR)); por(x, .05, modos(.12, [(1450, .7, 70), (620, .8, 60), (3100, .3, 110)], r)); por(x, 1.15, modos(.12, [(1210, .7, 70), (520, .8, 60), (2700, .3, 110)], r), .85)
    return norm(eco(x, .7, .2, 4000, True, 6), .6)


def carrilhao():
    r = R(65); x = np.zeros(int(8.6 * SR))
    for t0, g in ((0, 1), (2.7, .95), (5.4, .9)): corta(x, t0, modos(3.1, [(98, .7, .9), (196, 1, 1.1), (233, .6, 1.3), (294, .5, 1.6), (392, .4, 2.2), (587, .25, 3.4), (880, .12, 5)], r) + filtro(ruido(r, 3.1), 300, 2500) * morre(T(3.1), 70) * .5, g)
    return norm(eco(x, 2.6, .3), .9)


def papel():
    r = R(66); t = T(.7); n = ruido(r, .7); a = np.exp(-((t - .13) / .05) ** 2) + .7 * np.exp(-((t - .36) / .07) ** 2)
    return norm(filtro(n, 1500, 9500) * a * (.55 + .45 * np.abs(seno(38, t))), .55)


def pegar():
    r = R(67); x = np.zeros(int(1.0 * SR))
    for i in range(5): corta(x, i * .045 + r.uniform(0, .02), modos(.35, [(r.uniform(2300, 3300), .7, 16), (r.uniform(4100, 5600), .5, 24), (r.uniform(6500, 8200), .3, 34)], r), r.uniform(.4, 1))
    return norm(eco(x, .7, .18), .55)


def lanterna():
    r = R(68); x = np.zeros(int(.25 * SR)); corta(x, 0, modos(.08, [(1900, .7, 110), (900, .6, 90), (4200, .4, 150)], r)); corta(x, .045, modos(.08, [(2400, .6, 130), (1100, .5, 100)], r), .7)
    return norm(x, .6)


def tecla(): return norm(modos(.16, [(1320, .6, 60), (2480, .4, 80), (420, .7, 60)], R(69)) + filtro(ruido(R(69), .16), 1500, 7000) * morre(T(.16), 160) * .5, .6)
def clique(): return norm(filtro(ruido(R(70), .09), 700, 5000) * morre(T(.09), 140) + modos(.09, [(640, .7, 90), (1510, .4, 110)], R(70)), .5)
def erro(): t = T(.75); return norm(filtro(np.sign(seno(98, t)) + np.sign(seno(103.5, t)), 80, 2600) * (t < .55) * np.minimum(1, t / .01), .6)


def certo():
    r = R(71); x = np.zeros(int(1.9 * SR)); corta(x, 0, trinco(r)); corta(x, .1, sino(784, 1.6, r, 1.6), .7); corta(x, .28, sino(1174.7, 1.5, r, 1.6), .8)
    return norm(eco(x, 1.2, .25), .75)


def gota():
    r = R(72); x = np.zeros(int(.9 * SR)); k = T(.09); corta(x, 0, varre(np.linspace(900, 2100, len(k))) * morre(k, 42)); corta(x, .1, varre(np.linspace(1300, 2600, len(k))) * morre(k, 60), .35)
    return norm(eco(x, 1.6, .45), .6)


def coracao():
    d = 1.6; x = np.zeros(int(d * SR))
    for t0, g in ((.02, 1), (.25, .72), (.82, 1), (1.05, .72)): k = T(.3); por(x, t0, varre(58 - 16 * np.minimum(1, k / .1)) * morre(k, 19), g)
    return norm(filtro(x, 25, 190), .95)


def respiracao():
    """Fôlego curto de quem correu: só ar filtrado, sem voz."""
    r = R(73); d = 2.6; t = T(d); n = r.standard_normal(len(t)); f = np.mod(t, 1.3); ins, ex = np.clip(np.sin(np.pi * f / .5), 0, 1) * (f < .5), np.clip(np.sin(np.pi * (f - .58) / .62), 0, 1) * (f > .58) * (f < 1.2)
    return rms(filtro(n, 900, 3600) * ins * .7 + filtro(n, 380, 1900) * ex, .1)


# ---------------------------------------------------------------------------------------------------- ambiente e música
def ambiente_hotel():
    r = R(80); d = 30.0; t = T(d + 1.5); n = r.standard_normal(len(t)); m = r.standard_normal(len(t))
    x = filtro(n, 30, 170) * (1.1 + .5 * seno(1 / 7.5, t)) + filtro(m, 220, 760) * (.10 + .09 * np.clip(seno(1 / 15, t), 0, 1)) + seno(50, t) * .05 + varre(410 + 60 * seno(1 / 6, t)) * np.clip(seno(1 / 15, t, 1), 0, 1) ** 4 * .02
    x = laco(x, 1.5)
    for t0, g in ((4.2, .32), (13.7, .22), (22.1, .3)): por(x, t0, rangido(r.uniform(.7, 1.5), r.uniform(60, 90), r.uniform(80, 130), r) * .35, g)
    for t0 in (8.8, 18.4, 26.6): por(x, t0, modos(.5, [(88, 1, 12), (151, .6, 18)], r), r.uniform(.25, .5))
    return rms(eco(x, 2.6, .35, 1800, True, 7), .085)


def ambiente_subsolo():
    r = R(81); d = 24.0; t = T(d + 1.2); n = r.standard_normal(len(t)); x = laco(filtro(n, 26, 130) * 1.2 + seno(50, t) * .22 + seno(100, t) * .12 + seno(148, t) * .05 * (1 + seno(1 / 6, t)) + filtro(r.standard_normal(len(t)), 500, 1400) * .05, 1.2); g = gota()
    for t0 in (1.3, 3.9, 7.1, 9.6, 14.2, 16.9, 20.8): por(x, t0 + r.uniform(-.3, .3), g, r.uniform(.12, .34))
    for t0 in (5.4, 12.2, 18.3): por(x, t0, modos(1.4, [(r.uniform(180, 260), .8, 4), (r.uniform(430, 560), .5, 6), (r.uniform(900, 1200), .25, 9)], r), .16)
    return rms(eco(x, 3.0, .4, 2200, True, 8), .09)


def tensao():
    r = R(82); d = 24.0; t = T(d); x = np.zeros(len(t))
    for f, g, v in ((46, 1, 8), (46.5, .8, 12), (69, .5, 6), (73.4, .45, 24), (146.9, .16, 12), (155.6, .16, 8)): x += g * seno(round(f * d) / d, t, f) * (.65 + .35 * seno(1 / v, t, f))
    for t0, f in ((3, 622), (9.5, 659), (15, 587), (20, 698)):  # arco num metal, longe
        k = T(4.5); por(x, t0, sum(varre(f * m * (1 + .006 * np.sin(PI2 * 5 * k))) / (1 + i) for i, m in enumerate((1, 1.51, 2.76))) * np.sin(np.pi * k / 4.5) ** 2, .10)
    x += filtro(np.roll(r.standard_normal(len(t)), 0), 40, 150) * .35
    return rms(eco(x, 3.2, .4, 2600, True, 9), .14)


def perseguicao():
    """150 bpm, 8 compassos: tambor grave, arcos em segunda menor e um uivo que sobe até a emenda."""
    r = R(83); b = .4; d = 32 * b; x = np.zeros(int(round(d * SR))); k = T(.42)
    tambor = varre(74 - 34 * np.minimum(1, k / .16)) * morre(k, 9) * 1.5 + filtro(ruido(r, .42), 100, 1100) * morre(k, 34) * .5
    aro = modos(.14, [(410, .7, 44), (930, .5, 60), (2100, .3, 80)], r) + filtro(ruido(r, .14), 1500, 7000) * morre(T(.14), 80) * .5
    for i in range(64):
        t0, c = i * b / 2, i % 16
        if c in (0, 3, 6, 8, 11, 14): por(x, t0, tambor, 1 if c in (0, 8) else .72)
        if c in (4, 12, 15): por(x, t0, aro, .42)
        por(x, t0, filtro(ruido(r, .07), 4500, 11000) * morre(T(.07), 70), .16 if i % 2 else .09)
        f = (73.42, 73.42, 77.78, 73.42, 69.3, 73.42, 77.78, 82.41)[(i // 8) % 8] * (2 if c in (3, 11) else 1); s = T(b * .52)
        por(x, t0, filtro(sum(2 * np.mod(q * s, 1) - 1 for q in (f, f * 1.006, f * 2.003)), 60, 1300) * np.minimum(1, s / .008) * morre(s, 5), .17)
    for i, (t0, notas) in enumerate(((3 * 4 * b, (293.7, 311.1, 440)), (3.5 * 4 * b, (293.7, 311.1, 466.2)), (7 * 4 * b, (311.1, 329.6, 466.2)), (7.5 * 4 * b, (329.6, 349.2, 493.9)))):
        s = T(1.0); por(x, t0, filtro(sum(2 * np.mod(q * s, 1) - 1 + .6 * (2 * np.mod(q * 1.009 * s, 1) - 1) for q in notas), 150, 3800) * np.minimum(1, s / .01) * morre(s, 2.6), .17)
    s = T(d); por(x, 0, varre(330 * 2 ** (s / d * 1.6) * (1 + .01 * np.sin(PI2 * 6 * s))) * (s / d) ** 2.4 * np.minimum(1, (d - s) / .05), .16)
    return rms(eco(np.tanh(x * .9), 1.1, .2, 4500, True, 10), .23)


NOTA = {n: 440 * 2 ** ((i - 57) / 12) for i, n in enumerate(f"{p}{o}" for o in range(9) for p in ("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"))}


def piano(nota, d, forca=1.0, r=None):
    """Piano vertical cansado: parciais levemente inarmônicas, duas cordas desafinadas e o martelo."""
    f, t = NOTA[nota], T(d); x = np.zeros(len(t))
    for i in range(1, 9):
        fi = f * i * np.sqrt(1 + .0006 * i * i)
        if fi < 9000: x += (np.sin(PI2 * fi * t) + .7 * np.sin(PI2 * fi * 1.0032 * t + 1)) * (1 / i ** 1.25) * np.exp(-t * (1.1 + .55 * i) * (f / 330) ** .35)
    return (x * np.minimum(1, t / .003) * np.minimum(1, (d - t) / .08) + filtro(ruido(r or R(1), d), 300, 2400) * morre(t, 120) * .5) * forca


ACORDES = {"Am": ("A2", "E3", "A3", "C4"), "E": ("E2", "D3", "G#3", "B3"), "Dm": ("D2", "F3", "A3", "D4"), "G": ("G2", "D3", "G3", "B3"), "C": ("C3", "G3", "C4", "E4"), "F": ("F2", "F3", "A3", "C4"), "Bb": ("A#2", "F3", "A#3", "D4")}
VALSA = [("Am", [("E5", 2), ("C5", 1)]), ("E", [("D5", 1.5), ("B4", .5), ("G#4", 1)]), ("Am", [("A4", 2), ("C5", 1)]), ("Dm", [("F5", 2), ("E5", 1)]), ("G", [("D5", 2), ("B4", 1)]), ("C", [("C5", 2), ("E5", 1)]),
         ("F", [("A5", 1.5), ("G5", .5), ("F5", 1)]), ("E", [("E5", 3)]), ("Am", [("E5", 1), ("C5", 1), ("A4", 1)]), ("E", [("G#4", 2), ("B4", 1)]), ("F", [("C5", 2), ("A4", 1)]), ("Dm", [("D5", 1.5), ("C5", .5), ("A4", 1)]),
         ("Bb", [("A#4", 2), ("D5", 1)]), ("E", [("E5", 1), ("D5", 1), ("G#4", 1)]), ("Am", [("A4", 3)]), ("E", [(None, 1), ("B4", 1), ("D#5", 1)])]


def valsa(compassos, b, r, crcula=True):
    x = np.zeros(int(round(len(compassos) * 3 * b * SR)))
    for i, (ac, mel) in enumerate(compassos):
        t0 = i * 3 * b; n = ACORDES[ac]; por(x, t0, piano(n[0], 2.6 * b, .75, r))
        for k in (1, 2):
            for q in n[1:]: por(x, t0 + k * b + r.uniform(0, .012), piano(q, 1.1 * b, .2, r))
        p = t0
        for q, dur in mel:
            if q: por(x, p + r.uniform(0, .018), piano(q, dur * b + .5, .78, r))
            p += dur * b
    return x


def gramofone(x, r):
    """Disco velho: a rotação oscila, a banda é estreita, chia e estala; continua fechando o laço."""
    n = len(x); t = np.arange(n) / SR; voltas = round(n / SR * .55); desvio = .0016 * SR * np.sin(PI2 * voltas * t / (n / SR)) + .0004 * SR * np.sin(PI2 * voltas * 5 * t / (n / SR))
    y = np.interp((np.arange(n) + desvio) % n, np.arange(n), x); y = filtro(y, 170, 3900) + filtro(r.standard_normal(n), 900, 6000) * .012 * np.max(np.abs(y))
    for _ in range(int(n / SR * 5)): por(y, r.uniform(0, n / SR), filtro(ruido(r, .006), 1000, 8000), r.uniform(.02, .16) * np.max(np.abs(y)))
    return y


def menu():
    """Valsa do Hotel Blackwood: melodia original, no gramofone do saguão."""
    r = R(84); return rms(eco(gramofone(valsa(VALSA, .74, r), r), 2.4, .32, 3000, True, 11), .12)


def vitoria():
    r = R(85); x = np.zeros(int(9.5 * SR)); corta(x, 0, valsa([("F", [("A5", 1.5), ("G5", .5), ("F5", 1)]), ("G", [("D5", 2), ("G5", 1)]), ("C", [("E5", 3)]), ("C", [("C5", 3)])], .56, r), 1)
    k = T(2.6); corta(x, 6.7, modos(2.6, [(65.4, 1, 1.2), (69.3, .8, 1.3), (138.6, .4, 2)], r), 1.1); corta(x, 7.2, sino(1108.7, 1.8, r), .35)  # e alguém a mais
    return norm(eco(x, 2.2, .3), .85)


def derrota():
    r = R(86); d = 6.5; t = T(d); x = sum(seno(f, t, f) * g for f, g in ((41.2, 1), (43.7, .8), (82.4, .4), (87.3, .4), (123.5, .2), (130.8, .2))) * np.minimum(1, t / .02) * morre(t, .55); corta(x, 1.2, carrilhao()[:int(3.0 * SR)], .8)
    corta(x, 3.4, piano("A4", 2.4, .5, r)); corta(x, 4.2, piano("G#4", 2.2, .5, r))
    return norm(eco(x, 2.6, .35), .88)


SONS = {
    "passo_carpete": lambda: passo("carpete"), "passo_madeira": lambda: passo("madeira"), "passo_azulejo": lambda: passo("azulejo"), "passo_concreto": lambda: passo("concreto"), "passo_metal": lambda: passo("metal"), "passo_molhado": lambda: passo("molhado"),
    "passo_ele": passo_ele, "ele_respira": ele_respira, "ele_grito": ele_grito, "ele_pega": ele_pega, "perseguicao": perseguicao, "ambiente_hotel": ambiente_hotel, "tensao": tensao, "porta_abre": porta_abre, "porta_fecha": porta_fecha,
    "porta_devagar": porta_devagar, "trancada": trancada, "gerador": gerador, "apagao": apagao, "energia": energia, "coracao": coracao, "respiracao": respiracao, "telefone": telefone, "ambiente_subsolo": ambiente_subsolo, "menu": menu,
    "ele_abre": ele_abre, "ele_estalo": ele_estalo, "sussurro": sussurro, "passos_atras": passos_atras, "batidas": batidas, "armario": armario, "pano": pano, "gerador_liga": gerador_liga, "fusivel": fusivel, "elevador": elevador, "elevador_ding": elevador_ding,
    "grade": grade, "portao": portao, "alavanca": alavanca, "estatica": estatica, "fita": fita, "telefone_fora": telefone_fora, "zumbido": zumbido, "estalo_luz": estalo_luz, "carrilhao": carrilhao, "tique": tique, "vitoria": vitoria, "derrota": derrota,
    "pegar": pegar, "papel": papel, "lanterna": lanterna, "tecla": tecla, "clique": clique, "erro": erro, "certo": certo, "gota": gota,
}
LACOS = {"ele_respira", "perseguicao", "ambiente_hotel", "tensao", "gerador", "coracao", "respiracao", "telefone", "ambiente_subsolo", "menu", "elevador", "portao", "estatica", "zumbido", "tique"}


def salvar(k, x):
    SAIDA.mkdir(exist_ok=True)
    w, o = SAIDA / f"{k}.wav", SAIDA / f"{k}.ogg"
    x = x - np.mean(x)
    if k not in LACOS:  # corta a cauda muda e apaga o fim
        vivo = np.nonzero(np.abs(x) > .002)[0]; x = x[:min(len(x), vivo[-1] + int(.05 * SR))]; f = int(.03 * SR); x[-f:] *= np.linspace(1, 0, f)
    with wave.open(str(w), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((np.clip(x, -1, 1) * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(w), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-codec:a", "libvorbis", "-q:a", "5", str(o)], check=True)
    w.unlink()
    emenda = float(abs(x[0] - x[-1])) if k in LACOS else None
    print(f"{k:18s} {len(x) / SR:6.2f} s  pico {np.max(np.abs(x)):.2f}  rms {np.sqrt(np.mean(x ** 2)):.3f}  {o.stat().st_size // 1024} KB" + (f"  emenda {emenda:.3f}" if emenda is not None else ""), flush=True)
    return o


def curl(a): return subprocess.run(["curl", "-sS", "-m", "180", *a], capture_output=True, text=True).stdout


def enviar(nome, arq):
    """-> (id, moderação) ou (None, motivo)."""
    req = json.dumps({"assetType": "Audio", "displayName": f"hotel {nome}"[:50], "description": "som original de jogo, sintetizado", "creationContext": {"creator": {"userId": CRIADOR}}})
    op, out = {}, ""
    for i in range(3):
        out = curl(["-X", "POST", "https://apis.roblox.com/assets/v1/assets", "--form-string", "request=" + req, "-F", f"fileContent=@{arq};type=audio/ogg"])
        try: op = json.loads(out)
        except ValueError: op = {}
        if "path" in op: break
        time.sleep(4 * (i + 1))
    if "path" not in op: return None, out[:300]
    for _ in range(60):
        try: st = json.loads(curl(["https://apis.roblox.com/assets/v1/" + op["path"]]) or "{}")
        except ValueError: st = {}
        if st.get("done"):
            r = st.get("response", {}); return r.get("assetId"), (r.get("moderationResult") or {}).get("moderationState") or json.dumps(st)[:200]
        time.sleep(2)
    return None, "sem resposta"


def main(a):
    nomes = [x for x in a if not x.startswith("--")] or list(SONS)
    feitos = json.loads(ENVIADOS.read_text()) if ENVIADOS.exists() else {}
    falhas = 0
    for k in nomes:
        o = salvar(k, SONS[k]())
        if "--enviar" not in a: continue
        h = hashlib.sha1(o.read_bytes()).hexdigest()[:12]
        if feitos.get(k, {}).get("hash") != h:
            aid, info = enviar(k, o); print("   ->", aid, info, flush=True)
            if not aid: falhas += 1; continue
            feitos[k] = {"id": int(aid), "hash": h, "moderacao": info}
            ENVIADOS.write_text(json.dumps(feitos, indent=1, sort_keys=True) + "\n")
        ids = json.loads(IDS.read_text(encoding="utf-8")); ids.setdefault("sons", {})[k] = int(feitos[k]["id"])
        IDS.write_text(json.dumps(ids, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
