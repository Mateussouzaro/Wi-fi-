# trilha.py: som do trailer, todo sintetizado (as funções de tools/gerar_sons.py são do próprio projeto + os golpes daqui)
import sys, os, wave
H = os.environ.get("ESTUDIO", "/tmp/estudio"); sys.path[:0] = [H + "/hotfix/roblox-faceless/tools", H + "/trailer"]
import numpy as np, gerar_sons as G
from gerar_sons import SR, PI2, R, T, norm, filtro, eco, seno, varre, morre, ruido
from edl import *
N = int((FIM / FPS + .4) * SR); MIX = np.zeros((N, 2)); GUARDA = {}


def som(n):
    if n not in GUARDA: GUARDA[n] = np.asarray(getattr(G, n)() if hasattr(G, n) else G.SONS[n](), float)
    return GUARDA[n]


def poe(x, t, g=1.0, pan=0.0, vel=1.0, ini=0.0, dur=None, ent=.003, sai=.03, lo=None, hi=None, sala=0.0, dec=1.6):
    """Coloca o som x no instante t (s). vel muda o tom; ini/dur recortam; sala = quanto de eco."""
    x = np.asarray(som(x) if isinstance(x, str) else x, float)
    if x.ndim > 1: x = x.mean(1)
    if vel != 1: x = np.interp(np.arange(0, len(x) - 1, vel), np.arange(len(x)), x)
    x = x[int(ini * SR):]; x = x[:int(dur * SR)] if dur else x
    x = x.copy(); a, b = min(len(x), int(ent * SR)), min(len(x), int(sai * SR)); x[:a] *= np.linspace(0, 1, a); x[len(x) - b:] *= np.linspace(1, 0, b)
    if lo or hi: x = filtro(x, lo, hi)
    if sala: x = eco(np.concatenate([x, np.zeros(int(dec * SR))]), dec, sala)
    i = int(t * SR); j = min(N, i + len(x)); x = x[:max(0, j - i)]; p = (pan + 1) * np.pi / 4
    MIX[i:j, 0] += x * g * np.cos(p) * 1.414; MIX[i:j, 1] += x * g * np.sin(p) * 1.414


def golpe(d=2.6, f0=96, f1=31, s=1, aspero=1.6):
    """Pancada grave de cinema: seno que despenca, ar e cauda de sala."""
    t = T(d); r = R(500 + s); c = np.tanh(varre(f1 + (f0 - f1) * np.exp(-t * 11)) * aspero * np.exp(-t * 2.1)); e = filtro(ruido(r, d), 40, 900) * np.exp(-t * 9) * .9 + filtro(ruido(r, d), 1500, 7000) * np.exp(-t * 60) * .5
    return norm(eco(c + e, 2.2, .35, 2200, s=s), .95)


def metal(d=3.0, s=1, base=61):
    """Lâmina de metal raspada: parciais inarmônicos com batimento."""
    t = T(d); r = R(540 + s); x = np.zeros(len(t))
    for i in range(16): f = base * (1.0 + i * 1.37 + r.uniform(-.2, .2)); x += np.sin(PI2 * f * t * (1 + .002 * np.sin(PI2 * r.uniform(.2, 2) * t)) + r.uniform(0, 6)) * np.exp(-t * (.5 + i * .16)) / (1 + i * .22)
    return norm(eco(np.tanh(x * .5), 2.6, .4, s=s), .9)


def cordas(d, notas, r, tremolo=11, sobe=1.0, abre=0.0):
    """Naipe de cordas desafinado: cada voz com vibrato e ruído de arco próprios."""
    t = T(d); x = np.zeros(len(t))
    for k, n in enumerate(notas):
        for v in range(3):
            f = n * 2 ** (r.uniform(-.35, .35) / 12) * 2 ** (abre * (t / d) ** 2 * r.uniform(.3, 1.0) / 12 * 6); fase = np.cumsum(f * (1 + .004 * np.sin(PI2 * r.uniform(4.6, 6.6) * t + r.uniform(0, 6)))) / SR + r.uniform()
            serra = 2 * (fase % 1) - 1; x += serra * (.75 + .25 * np.sin(PI2 * tremolo * r.uniform(.9, 1.1) * t + r.uniform(0, 6)))
    x = filtro(x, 180, 5200) + filtro(ruido(r, d), 2400, 7800) * .35 * len(notas) ** .5
    return norm(eco(x * np.minimum(1, (t / d) ** sobe + .02), 1.8, .3), .9)


def sobe_ar(d, s=1):
    """Subida: ar que abre do grave para o agudo + tom que não para de subir."""
    t = T(d); r = R(560 + s); n = ruido(r, d); X = np.zeros(len(t)); B = 10
    for i in range(B):
        a, b = i / B, (i + 1) / B; x = filtro(n, 180 * 2 ** (i * .52), 180 * 2 ** (i * .52 + 1.1)); c = np.exp(-((t / d - (a + b) / 2) / .10) ** 2); X += x * c * (.5 + a)
    tom = sum(varre(110 * 2 ** (k + 1.4 * t / d)) * np.exp(-((k + 1.4 * t / d - 2.2) / 1.1) ** 2) for k in range(5))
    return norm((X * .9 + tom * .45) * (t / d) ** 1.8, .9)


def trovao(d=3.4, s=1, perto=1.0):
    t = T(d); r = R(580 + s); e = np.zeros(len(t))
    for _ in range(9): c = r.uniform(0, 1.5) ** 1.5; e += np.where(t > c, np.exp(-(t - c) * r.uniform(2.2, 6)), 0) * r.uniform(.4, 1)
    x = filtro(ruido(r, d), 28, 240) * e * 1.6 + filtro(ruido(r, d), 300, 3800) * np.exp(-t * 7) * perto * 1.1
    return norm(eco(np.tanh(x * 1.2), 2.4, .3, 1600, s=s), .95)


def chuva(d, s=1):
    r = R(600 + s); t = T(d); x = filtro(ruido(r, d), 900, 6500) * .5 + filtro(ruido(r, d), 150, 900) * .35; g = np.zeros(len(t))
    for _ in range(int(d * 60)): i = r.integers(0, len(t) - 900); g[i:i + 900] += np.sin(PI2 * r.uniform(1500, 4200) * t[:900]) * np.exp(-t[:900] * 420) * r.uniform(.1, .8)
    return norm(x * (1 + .12 * np.sin(PI2 * .4 * t)) + g * .8, .8)


def tambor(s=1, f=62):
    t = T(1.1); r = R(620 + s); return norm(np.tanh(varre(f + 85 * np.exp(-t * 34)) * np.exp(-t * 5.5) * 1.9) + filtro(ruido(r, 1.1), 120, 2600) * np.exp(-t * 38) * .7, .95)


def osso(n=5, s=1, d=.55):
    t = T(d); r = R(640 + s); x = np.zeros(len(t))
    for k in range(n):
        i = int((k / n * .6 + r.uniform(0, .06)) * d * SR); m = min(len(t) - i, int(.05 * SR)); u = t[:m]
        x[i:i + m] += (filtro(r.standard_normal(len(u)), 500, 5200) * np.exp(-u * 190) + np.sin(PI2 * r.uniform(420, 900) * u) * np.exp(-u * 130) * .6) * r.uniform(.5, 1)
    return norm(eco(x, .5, .16), .9)


# ---------- cama: nota grave que cresce, chuva fora do hotel, zumbido das lâmpadas ----------
dT = FIM / FPS; t = T(dT); r = R(1)
grave = sum(np.sin(PI2 * f * t + 1.7 * np.sin(PI2 * m * t)) for f, m in ((36.7, .07), (37.1, .11), (55.0, .05), (73.6, .13))) / 4
env = np.interp(t, [0, 3.0, 3.4, 9.3, 14.9, 18.9 + X / FPS, s(RASGA) - .5, s(RASGA) - .45, s(608), s(695), s(696), s(740), s(808), s(816), s(LOGO), dT - .8, dT], [.12, .16, .22, .26, .34, .42, .30, .05, .0, .0, .0, .12, .34, 0, 0, 0, 0])
MIX += (grave * env)[:, None][:N] * .9 if len(t) == N else np.pad((grave * env)[:, None] * .9, ((0, N - len(t)), (0, 0)))
poe(chuva(s(LAV[0][0]) - s(81) + .6), s(81) - .1, .055, .15, ent=.25, sai=.6); poe(filtro(som("ambiente_hotel"), 60, 2400), 3.3, .22, 0, dur=min(11, len(som("ambiente_hotel")) / SR), ent=1, sai=1.5)

# ---------- 1. gancho ----------
for a, b, im in GANCHO:
    if im: poe("zumbido", s(a), .42, .2, dur=s(b - a), ent=.004, sai=.004, lo=90)
for k, (a, g) in enumerate(((17, .55), (36, .62), (52, .7), (69, .8))): poe("estalo_luz", s(a), .5 + .1 * k, (-.3, .3, -.1, 0)[k]); poe("apagao", s(a), .20 + .05 * k, 0, dur=.8, sai=.3)
poe(golpe(1.5, 80, 34, 1), s(21), .42); poe(golpe(1.7, 92, 32, 2), s(39), .60); poe(cordas(.55, (622, 659, 698), R(3), 17, .4), s(39), .13, sai=.05)
poe(golpe(2.6, 130, 28, 3, 2.4), s(56), .95); poe(cordas(.56, (932, 988, 1047, 1109, 1175), R(4), 19, .15, .5), s(56), .42, sai=.02); poe("ele_grito", s(56), .34, 0, 1.12, ini=.42, dur=.56, sai=.03); poe(osso(4, 2), s(56) + .05, .4, .2)
poe(metal(2.4, 2, 47), s(69), .10, 0, sai=1.2)

# ---------- 2. saguão ----------
val = G.gramofone(G.valsa(G.VALSA, .62, R(77)), R(78)); val = norm(val, .9); val = val if val.ndim == 1 else val.mean(1); q = s(BREU_JANTAR[0]) - s(81)
v = val[:int(q * SR)] if len(val) >= q * SR else np.tile(val, 3)[:int(q * SR)]; tv = np.arange(len(v)) / SR
longe_ = filtro(v, 250, 1500); perto_ = filtro(v, 160, 4200); k = np.clip((tv - (s(ELEV[1]) - s(81)) + .3) / .6, 0, 1); poe(longe_ * (1 - k) * .55 + perto_ * k, s(81), .34, -.12, ent=1.2, sai=.02, sala=.22, dec=1.4)
fim = v[-int(.5 * SR):]; idx = np.cumsum(np.linspace(1, .05, int(.55 * SR))); poe(np.interp(idx, np.arange(len(fim)), fim), s(BREU_JANTAR[0]), .34, -.12, sai=.2)
poe(trovao(3.0, 1, .5), s(RAIO1) + .20, .42, -.4); poe(trovao(3.2, 2, 1.0), s(RAIO2) + .10, .78, .25); poe(golpe(2.0, 70, 30, 5), s(RAIO2), .40); poe(cordas(.8, (311, 330, 466), R(6), 12, .6), s(RAIO2), .13, sai=.4)

# ---------- 3. elevador ----------
poe("elevador_ding", s(ELEV[0]) + .05, .34, .1); poe("elevador", s(ELEV[0]), .20, 0, dur=2.8, ent=.3, sai=.3); poe("grade", s(GRADE[0]) - .05, .75, .1); poe(golpe(1.3, 120, 44, 6), s(GRADE[1]), .55); poe(metal(1.6, 5, 83), s(GRADE[1]), .22)
for f in (APAGA_ELEV, APAGA_ELEV + 4): poe("estalo_luz", s(f), .5, .2)
poe("apagao", s(ELEV[1]) - .06, .30, 0, dur=.8, sai=.4)

# ---------- 4. jantar ----------
poe("estalo_luz", s(BREU_JANTAR[0]), .7); poe("apagao", s(BREU_JANTAR[0]), .4, dur=1.0, sai=.5); poe(golpe(2.2, 100, 30, 7), s(BREU_JANTAR[1]), .72); poe(cordas(1.3, (415, 440, 466, 622), R(8), 13, .3), s(BREU_JANTAR[1]), .20, sai=.7)
poe(osso(6, 3), s(TIQUE_JANTAR) - .04, .85, .05); poe("ele_respira", s(BREU_JANTAR[1]) + .3, .22, 0, dur=1.1, sai=.3)

# ---------- 5. lavanderia ----------
for a, b, im in LAV:
    if im: poe("zumbido", s(a), .26, -.2, 1.25, dur=s(b - a), ent=.003, sai=.003, lo=110); poe("estalo_luz", s(a), .55, -.2)
poe("gota", s(299), .35, .5, sala=.4); poe("gota", s(337), .35, -.5, sala=.4); poe(golpe(1.4, 84, 33, 8), s(302), .42); poe(osso(4, 5), s(323), .5, .1); poe(golpe(1.8, 110, 30, 9, 2.0), s(342), .74); poe(cordas(.52, (740, 784, 831, 880), R(9), 18, .2, .4), s(342), .28, sai=.03); poe("pano", s(341), .5, .2)

# ---------- 6. armário ----------
a0 = s(ARMARIO[0]); poe("armario", a0 - .05, .40, 0, sai=.2); resp = som("respiracao"); e0 = s(ESCONDE[0]); e1 = s(ESCONDE[1]); poe(resp, a0 + .1, .42, .1, dur=min(e0 - a0 + .18, len(resp) / SR), hi=3800, ent=.2, sai=.06)  # prendem a respiração
cor = som("coracao"); u = a0 + .2
for g in (.45, .5, .55, .75, .9, 1.0, .85, .7, .75, .8): poe(cor[:int(.55 * SR)], u, g, 0, sai=.1); u += .62 - .035 * g * 4 / 2
for f, g, p in ((6, .60, .35), (20, .74, 0), (33, .52, -.4)): poe("passo_ele", e0 + s(f), g, p, .9, hi=900)  # passa bem na frente da porta
poe("ele_respira", e0 + s(9), .46, .1, .84, dur=1.2, ent=.15, sai=.3, hi=1500); poe(cordas(e1 - e0, (185, 196, 208), R(61), 7, 1.0, .5), e0, .16, ent=.3, sai=.05)
for i, (f, g, p) in enumerate(((8, .34, .75), (21, .52, .5), (34, .74, .2), (43, .82, 0))): poe("passo_ele", a0 + s(f), g, p, hi=2600)
a0 += s(X); poe("porta_devagar", a0 + s(48), .42, -.1, .82, dur=1.5, sai=.4, hi=2600); poe("ele_respira", a0 + s(58), .46, 0, .9, dur=1.5, sai=.2, hi=3200); poe(osso(7, 7), a0 + s(75), .95, 0); poe(cordas(1.3, (233, 247, 262, 370), R(10), 9, 1.4), a0 + s(62), .22, sai=.05)

# ---------- 7. imitação ----------
i0 = s(IMITA[0]); poe("estalo_luz", i0, .5); poe("zumbido", i0, .20, .1, dur=2.4, lo=90, sai=.05); poe("sussurro", i0 + .15, .42, -.5, dur=1.6, sai=.5, sala=.25)
for k in range(4): poe(osso(3, 20 + k, .3), s(VIRA + k * 3), .62 + .1 * k, .1 - .1 * k)
poe(golpe(1.8, 96, 30, 11), s(VIRA + 11), .62); poe(cordas(1.1, (554, 587, 622, 831), R(12), 14, .5, .3), s(VIRA + 9), .22, sai=.05)
for f in (540, 545, 549): poe("estalo_luz", s(f), .5, .1)

# ---------- 8. rosto ----------
f0 = s(ROSTO[0]); poe("ele_respira", f0 + .05, .62, 0, .86, dur=1.0, sai=.08); poe(osso(5, 31), f0 + s(6), .7, .1); poe(sobe_ar(1.0, 2), s(RASGA) - 1.0, .16)
poe("ele_abre", s(RASGA) - .03, .95, 0); poe(golpe(2.2, 140, 27, 13, 2.6), s(RASGA), .85); poe("ele_grito", s(RASGA) - .30, .85, 0)

# ---------- 9. caçada ----------
c0 = s(CACA[0][0]); per = som("perseguicao"); per = per if per.ndim == 1 else per.mean(1); poe(per, c0, .52, 0, 1.06, dur=s(691) - c0, ent=.01, sai=.01); poe(cordas(s(691) - c0, (440, 466, 622, 659, 880, 932), R(14), 15, 1.2, .7), c0, .34, sai=.01); poe(sobe_ar(s(691) - c0, 3), c0, .42)
for k, (a, b, im, _) in enumerate(CACA[:-1]): poe(golpe(1.0, 128, 36, 30 + k, 2.2), s(a), .62 if b - a > 5 else .8); poe(tambor(k), s(a), .5)
for k in range(14): poe(tambor(40 + k, 58 + 6 * (k % 2)), c0 + k * .257, .42)
for k in range(12): poe("passo_ele", c0 + .06 + k * .16, .30, (-.4, .4)[k % 2], 1.35)
for a in (626, 630, 634, 678, 682, 686): poe("grade", s(a), .62, (-.3, .3)[a % 4 == 2], 1.25, dur=.35, sai=.1); 
poe("ele_grito", s(626), .42, .2, 1.1, ini=.4, dur=1.2, sai=.3); poe("ele_grito", s(657), .46, -.2, .85, ini=.42, dur=1.3, sai=.2); poe(golpe(3.2, 150, 25, 50, 3.0), s(691), 1.0, sai=1.6)

# ---------- 10. escuro, 11. cinco ----------
for k, (f, g) in enumerate(((712, .55), (730, .62), (748, .55), (766, .66), (783, .74), (798, .82))): poe(cor[:int(.6 * SR)], s(f), g, 0, sai=.12)
poe("elevador_ding", s(CINCO[0]), .62, 0); poe("elevador", s(CINCO[0]) + .1, .24, 0, .8, dur=2.4, ent=.3, sai=.1); poe("estalo_luz", s(752), .6); poe("estalo_luz", s(758), .5, .2)
poe(cordas(s(816) - s(756), (277, 294, 311, 415, 440), R(16), 10, 1.8, 1.0), s(756), .40, sai=.012); poe(sobe_ar(s(816) - s(768), 5), s(768), .34, sai=.01); poe("ele_respira", s(762), .5, 0, .8, dur=1.6, sai=.1)
for f in (APAGA_CINCO, APAGA_CINCO + 3): poe("estalo_luz", s(f), .7)

# ---------- 12. bote ----------
b0 = s(BOTE[0]); poe(golpe(2.4, 170, 24, 60, 3.6), b0, 1.15, sai=.6); poe("ele_grito", b0 - .42 / 1.18, 1.25, 0, 1.18, dur=1.25, sai=.05); poe("ele_pega", b0, .9, 0); poe(cordas(.82, (988, 1047, 1109, 1175, 1245, 1319, 1397), R(18), 22, .05, .8), b0, .85, sai=.01)
rr = R(70); n_ = filtro(ruido(rr, .8), 500, 6800); poe(np.tanh(n_ * 2.2) * np.linspace(1, .5, len(n_)), b0, .34, sai=.01)

# ---------- 13. logo ----------
l0 = s(LOGO); poe(golpe(4.2, 88, 26, 80, 2.0), l0, .95, sai=2.0); poe(metal(4.4, 9, 41), l0, .30, sai=2.0); poe(filtro(som("vento") if hasattr(G, "vento") else ruido(R(90), 4.6), 120, 700), l0, .05, ent=1, sai=2.2)
for k, (nota, g) in enumerate((("E5", .5), ("C5", .42), ("A4", .42), ("G#4", .5))):
    poe(norm(G.piano(nota, 2.4, 1.0, R(91 + k))), l0 + .9 + k * .55, g * .95, 0, sala=.3, dec=2.2, sai=.8)
poe(cor[:int(.6 * SR)], l0 + 3.4, .5, sai=.15); poe(osso(5, 99), l0 + 4.0, .55, .1)

# ---------- final: silêncios de verdade nos cortes, saturação suave e limite ----------
t = np.arange(N) / SR; g = np.ones(N)
def corta(a, b, para=.02): g[(t >= a) & (t < b)] *= para
corta(s(842), s(LOGO) - .02, .10)
MIX *= g[:, None]


def envol(x, sobe_=.004, cai=.12):
    """envelope de volume (o mais alto dos dois lados), rápido para subir e lento para cair."""
    p = np.sqrt(np.mean(x ** 2, 1)) if x.ndim > 1 else np.abs(x); q_ = 64; m = p[:len(p) // q_ * q_].reshape(-1, q_).max(1); a, b = np.exp(-q_ / SR / sobe_), np.exp(-q_ / SR / cai); y = np.empty(len(m)); v_ = 0.0
    for i_, k_ in enumerate(m): v_ = k_ + (v_ - k_) * (a if k_ > v_ else b); y[i_] = v_
    return np.interp(np.arange(len(p)), np.arange(len(m)) * q_ + q_ / 2, y)


def aperta(x, limiar, razao, ganho):
    e = 20 * np.log10(envol(x) + 1e-6); return x * (10 ** ((np.minimum(0, (limiar - e) * (1 - 1 / razao)) + ganho) / 20))[:, None]


faixa = lambda x, lo, hi: np.stack([filtro(x[:, c], lo, hi) for c in (0, 1)], 1)
grv, med, agu = faixa(MIX, 34, 110), faixa(MIX, 110, 1800), faixa(MIX, 1800, None)
# o grave que o celular não toca vira harmônico que ele toca
eg = envol(grv, .003, .09)[:, None]; harm = faixa(np.tanh(grv / (eg + 1e-3) * 2.6) * eg, 150, 1100)
x = grv * .50 + aperta(med, -30, 1.6, 6.0) + aperta(harm, -26, 1.5, 2.5) * .75 + aperta(agu, -34, 1.6, 7.0)
# mão no volume: sussurra antes, bate depois (segundos: decibéis)
MAO = {0: 0, 2.30: 0, 2.34: 7, 2.85: 6, 3.4: -5, 5.52: -5, 5.60: 3, 6.4: -1, 6.6: -4, 8.12: -5, 8.18: 3, 8.8: -2, 9.5: -4, 10.5: -4, 10.88: -8, 10.92: 4, 11.5: -2, 12.4: -5, 14.2: -4, 14.24: 5, 14.9: 0, 15.1: -4, 17.4: -2, 18.2: 0, 18.4: 2, 18.85: 0, 18.95: -5, 19.7: -5, 20.18: -2, 20.22: 4, 21.2: -1, 21.35: -7, 22.36: -10, 22.42: 7, 23.6: 7, 27.1: 8, 27.3: 3, 28.0: 0, 29.4: 0, 29.55: 2, 30.2: -3, 32.0: 3, 32.3: 3, 32.5: 0, 32.58: 9, 33.4: 9, 33.6: 3, 34.5: 1, 39.2: 1}
x = x * (10 ** (np.interp(np.arange(N) / SR, list(MAO), list(MAO.values())) / 20))[:, None]
# limitador com antecipação
x *= 10 ** (float(os.environ.get("GANHO", -1)) / 20); at = int(.004 * SR); pk = np.max(np.abs(x), 1); from scipy.ndimage import maximum_filter1d, uniform_filter1d
red = np.minimum(1, .80 / np.maximum(maximum_filter1d(pk, 2 * at + 1), 1e-6)); red = np.minimum(red, uniform_filter1d(red, int(.030 * SR))); red = uniform_filter1d(red, at); x = np.clip(x * red[:, None], -.85, .85)
b = (x * 32767).astype("<i2"); w = wave.open(H + "/trailer/som/trilha.wav", "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(b.tobytes()); w.close()
fone = faixa(x, 260, 14000); b = (np.clip(fone, -1, 1) * 32767).astype("<i2"); w = wave.open(H + "/trailer/som/celular.wav", "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(b.tobytes()); w.close()
rm = lambda y, a_, b_: 20 * np.log10(np.sqrt(np.mean(y[int(a_ * SR):int(b_ * SR)] ** 2)) + 1e-9)
print("limitador: mínimo %.2f" % red.min()); print("no celular: " + " ".join("%.1f:%.0f" % (i / 2, rm(fone, i / 2, i / 2 + .5)) for i in range(int(N / SR * 2))))
