"""uniformes.py — alfaiataria: as formas e a pintura dos uniformes vestidos por cima do corpo R15 (Story: FACELESS-LOJA).

Cada uniforme é um atlas de 1024 px (cor, normal, rugosidade, metal) e uma casca por membro. As cascas ficam em pé, cada uma no centro do membro do
corpo de referência (o R15 clássico: tronco 2 x 1,6, braço 1 x 1,169...); quem as ajusta ao corpo de cada pessoa é Shared/Uniformes.luau.
Eixos do Blender: x = direita de quem veste, y = frente, z = cima; a sola fica em z = 0.

Os cinco trajes estão em kit_uniformes.py (é ele que pinta e registra as peças no kit); aqui ficam as ferramentas.
"""
import math
import os
import re
import sys
import zlib

import numpy as np

try:  # só a pintura usa; o Python do Blender (prévia) não tem
    from PIL import Image, ImageDraw, ImageFont
    from scipy.ndimage import gaussian_filter, map_coordinates
except ImportError:
    def gaussian_filter(a, *_, **__):
        return a

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit_base as K

PX, SS, MARGEM = 1024, 2, 4
CHAO = 3.0  # a sola do corpo de referência está 3 studs abaixo do centro dele
# centro de cada membro (x do lado direito, z) com a sola em 0
CENTRO = {"UpperTorso": (0, 3.2), "LowerTorso": (0, 2.2), "UpperArm": (1.5, 3.369), "LowerArm": (1.5, 2.776), "Hand": (1.5, 2.15), "UpperLeg": (.5, 1.579),
          "LowerLeg": (.5, .799), "Foot": (.5, .15), "Head": (0, 4.6)}
UNIFORMES = {}  # nome -> (pinta(atlas), veste(peça)); quem preenche é kit_uniformes.py


def cor(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def suave(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def giro(a):
    """ângulo entre -pi e pi"""
    return (a + math.pi) % (2 * math.pi) - math.pi


# ------------------------------------------------------------------------------------------------------------------ formas
def curva(t, y):
    """interpolação monótona por partes (Fritsch-Carlson): passa nos pontos sem estufar entre eles"""
    h, d = np.diff(t)[:, None], np.diff(y, axis=0) / np.diff(t)[:, None]
    m = np.zeros_like(y)
    w1, w2 = 2 * h[1:] + h[:-1], h[1:] + 2 * h[:-1]
    ok = d[:-1] * d[1:] > 0
    with np.errstate(divide="ignore", invalid="ignore"):
        m[1:-1] = np.where(ok, (w1 + w2) / (w1 / np.where(ok, d[:-1], 1) + w2 / np.where(ok, d[1:], 1)), 0)
    m[0], m[-1] = d[0], d[-1]

    def f(x):
        x = np.asarray(x, float)
        i = np.clip(np.searchsorted(t, x, "right") - 1, 0, len(t) - 2)
        hh = (t[i + 1] - t[i])[..., None]
        u = ((x - t[i]) / (t[i + 1] - t[i]))[..., None]
        return (2 * u ** 3 - 3 * u ** 2 + 1) * y[i] + (u ** 3 - 2 * u ** 2 + u) * hh * m[i] + (3 * u ** 2 - 2 * u ** 3) * y[i + 1] + (u ** 3 - u ** 2) * hh * m[i + 1]
    return f


class Tubo:
    """Superfície em volta de z. aneis = [(z, cx, cy, rx, rf, rb, n)] de baixo para cima (o perfil pode voltar por dentro): meio, meia largura, frente,
    costas e quadratura. macro(teta, z) = dobras grandes, em studs para fora. teta = 0 na frente, + para a direita de quem veste."""

    def __init__(s, aneis, macro=None, nt=20, vs=None, eixo="z", erro=.006, desce=None):
        a = np.array(aneis, float)
        for i in (0, -1):  # ponta quase fechada fecha de vez
            if a[i, 3] < .13:
                a[i, 3:6] = 1e-4
        d = np.linalg.norm(np.diff(np.c_[a[:, 0], a[:, 1], a[:, 2], a[:, 3], a[:, 4], a[:, 5]], axis=0) * (1, 1, 1, .7, .5, .5), axis=1)
        s.t = np.r_[0, np.cumsum(np.maximum(d, 1e-4))]
        s.comp, s.t = s.t[-1], s.t / s.t[-1]
        s.f, s.macro, s.nt, s.eixo, s.desce = curva(s.t, a), macro, nt, eixo, desce
        s.vs = s.escolhe(erro) if vs is None else np.asarray(vs, float)
        m = a[np.argmax(a[:, 3])]
        s.volta = math.pi * (3 * (m[3] + (m[4] + m[5]) / 2) - math.sqrt((3 * m[3] + (m[4] + m[5]) / 2) * (m[3] + 3 * (m[4] + m[5]) / 2)))

    def escolhe(s, erro):
        """os anéis da malha: só onde o perfil dobra, até o desvio ficar menor que erro (studs)"""
        v = np.linspace(0, 1, 600)
        a = s.f(v)[:, :6]
        ks = [0, len(v) - 1]
        while len(ks) < 40:
            q = np.stack([np.interp(v, v[ks], a[ks, i]) for i in range(6)], 1)
            # distância ao segmento, não na vertical: um degrau reto não pede anel
            d = np.abs(a - q)
            d = np.maximum(d[:, 3], np.maximum(d[:, 4], d[:, 5])) + d[:, 1:3].max(1) + d[:, 0] * .5
            k = int(np.argmax(d))
            if d[k] < erro:
                break
            ks = sorted(ks + [k])
        return v[ks]

    def anel(s, v):
        return s.f(np.clip(v, 0, 1))

    def pos(s, u, v, macro=True):
        u, v = np.broadcast_arrays(u, v)
        a = s.anel(v)
        th = 2 * math.pi * (.5 - u)
        sn, cs, e = np.sin(th), np.cos(th), 2 / a[..., 6]
        x, y = np.sign(sn) * np.abs(sn) ** e, np.sign(cs) * np.abs(cs) ** e
        P = np.stack([a[..., 1] + a[..., 3] * x, a[..., 2] + np.where(cs > 0, a[..., 4], a[..., 5]) * y, a[..., 0]], -1)
        if macro and s.macro:
            m = s.macro(giro(th), a[..., 0])
            P[..., 0] += m * sn
            P[..., 1] += m * cs
        if macro and s.desce:
            P[..., 2] += s.desce(giro(th), a[..., 0])
        return P if s.eixo == "z" else np.stack([P[..., 0], P[..., 2], P[..., 1]], -1)  # eixo y (sapato): o anel fica em pé

    def grade(s):
        """pontos, normais (da superfície lisa, não das faces) e coordenadas da malha"""
        u, v = np.broadcast_arrays(np.linspace(0, 1, s.nt + 1)[None, :], np.asarray(s.vs)[:, None])
        P, e = s.pos(u, v), 2e-3
        n = np.cross(s.pos(u + e, v) - s.pos(u - e, v), s.pos(u, v + e) - s.pos(u, v - e))
        c = P.mean((0, 1)) if s.eixo == "o" else P.mean(1, keepdims=True)
        n *= np.sign((n * (P - c)).sum(-1).sum()) or 1
        L = np.linalg.norm(n, axis=-1, keepdims=True)
        polo = np.zeros_like(n)
        polo[..., 1 if s.eixo == "y" else 2] = np.where(v < .5, -1, 1)
        return P, np.where(L > 1e-9, n / np.maximum(L, 1e-12), polo), np.stack([u, v], -1)


class Caroco:
    """Superfície esculpida por funções de distância, vista do centro para fora: a malha segue a forma lisa e o detalhe vira relevo na pintura.
    forma(P, k) = distância com união suave de raio k. teta como no Tubo; v = 0 embaixo, 1 em cima."""
    eixo, macro = "o", None

    def __init__(s, forma, centro, nt=22, nv=15, liso=.045, fino=.010, raio=.26):
        s.forma, s.c, s.nt, s.liso, s.fino = forma, np.array(centro, float), nt, liso, fino
        s.vs, s.volta, s.comp = np.linspace(0, 1, nv + 1), 2 * math.pi * raio * .92, math.pi * raio

    def raio(s, u, v, k):
        u, v = np.broadcast_arrays(u, np.clip(v, 0, 1))
        th, f = 2 * math.pi * (.5 - u), math.pi * (v - .5)
        d = np.stack([np.cos(f) * np.sin(th), np.cos(f) * np.cos(th), np.sin(f)], -1)
        r = np.full(u.shape, .62)
        for _ in range(26):
            r = r - .92 * s.forma(s.c + d * r[..., None], k)
        return d, np.maximum(r, .02)

    def pos(s, u, v, macro=True):
        d, r = s.raio(u, v, s.liso)
        return s.c + d * r[..., None]

    def relevo(s, u, v):
        return s.raio(u, v, s.fino)[1] - s.raio(u, v, s.liso)[1]

    grade = Tubo.grade


def capsula(P, a, b, ra, rb=None):
    a, b = np.asarray(a, float), np.asarray(b, float)
    ab = b - a
    t = np.clip((P - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(P - a - t[..., None] * ab, axis=-1) - (ra + ((ra if rb is None else rb) - ra) * t)


def bloco(P, c, h, r):
    q = np.abs(P - np.asarray(c, float)) - (np.asarray(h, float) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def une(ds, k):
    d = ds[0]
    for e in ds[1:]:
        h = np.clip(.5 + .5 * (e - d) / k, 0, 1)
        d = e + (d - e) * h - k * h * (1 - h)
    return d


# ------------------------------------------------------------------------------------------------------------------ atlas
class Atlas:
    """Duas passagens: a primeira só mede os retalhos (em studs) e os encaixa na maior densidade que cabe; a segunda pinta."""

    def __init__(s, nome):
        s.nome, s.mat, s.pintando, s.dens, s.tam, s.rets = nome, "uni_" + nome, False, 150, {}, {}

    def lugar(s, nome, w, h):
        """retalho de w x h studs -> (x, y, w, h) em px"""
        if not s.pintando:
            s.tam[nome] = (w, h)
            return 0, 0, 8, 8
        return s.rets[nome]

    def arruma(s):
        """encaixe por linha do horizonte, dos mais altos para os mais baixos"""
        def tenta(dens):
            rets, linha = {}, [(0, PX, 0)]  # trechos (x, largura, altura ocupada)
            for nome, (w, h) in sorted(s.tam.items(), key=lambda q: (-q[1][1], -q[1][0])):
                w, h = [int(math.ceil(q * dens / 4) * 4) + 2 * MARGEM for q in (w, h)]
                melhor = None
                for i, (x, _, _) in enumerate(linha):
                    if x + w > PX:
                        break
                    y = max(c for a, b, c in linha if a < x + w and a + b > x)
                    if y + h <= PX and (melhor is None or (y + h, x) < melhor):
                        melhor = (y + h, x)
                if not melhor:
                    return None
                y, x = melhor
                rets[nome] = (x + MARGEM, y - h + MARGEM, w - 2 * MARGEM, h - 2 * MARGEM)
                nova = []
                for a, b, c in linha:
                    if a < x:
                        nova.append((a, min(b, x - a), c))
                    if a + b > x + w:
                        nova.append((max(a, x + w), a + b - max(a, x + w), c))
                linha = sorted(nova + [(x, w, y)])
            return rets
        s.dens = next(d for d in range(260, 40, -2) if tenta(d))
        s.rets = tenta(s.dens)

    def abre(s):
        n = PX * SS
        s.pintando, s.cor = True, np.zeros((n, n, 3), np.float32)
        s.nor = np.dstack([np.full((n, n), .5, np.float32)] * 2 + [np.ones((n, n), np.float32)])
        s.rug, s.met = np.full((n, n), .8, np.float32), np.zeros((n, n), np.float32)

    def uv(s, nome, U):
        x, y, w, h = s.rets[nome]
        return np.stack([(x + U[..., 0] * w) / PX, 1 - (y + h - U[..., 1] * h) / PX], -1)

    def amostra(s, nome, studs):
        """coordenadas em studs -> dentro do quadrado da amostra, indo e voltando (sem emenda)"""
        x, y, w, h = s.rets["@" + nome]
        lim = np.array([w, h]) / s.dens
        t = np.abs((np.asarray(studs, float) / lim + 1) % 2 - 1) * .96 + .02
        return np.stack([(x + t[..., 0] * w) / PX, 1 - (y + h - t[..., 1] * h) / PX], -1)

    def grava(s, pasta):
        def reduz(a):
            return a.reshape(PX, SS, PX, SS, *a.shape[2:]).mean((1, 3))
        os.makedirs(pasta, exist_ok=True)
        n = reduz(s.nor) * 2 - 1
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
        for suf, a in (("cor", reduz(s.cor)), ("normal", n * .5 + .5), ("rugosidade", reduz(s.rug)), ("metal", reduz(s.met))):
            Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(pasta, f"{s.mat}_{suf}.png"))


class Pano:
    """Um retalho do atlas em pintura. Com tubo, cada ponto sabe onde fica no corpo: x, y, z (m), teta; sem tubo, x e z vão em studs a partir do meio."""

    def __init__(s, at, nome, tubo=None, w=None, h=None, dens=1.0):
        s.at, s.nome, s.tubo = at, nome, tubo
        if tubo is not None:
            w, h = tubo.volta * dens, tubo.comp * dens
        s.ret, s.dens = at.lugar(nome, w, h), at.dens
        x, y, w, h = s.ret
        m = MARGEM * SS
        s.W, s.H = w * SS + 2 * m, h * SS + 2 * m
        u, v = (np.arange(s.W) + .5 - m) / (w * SS), 1 - (np.arange(s.H) + .5 - m) / (h * SS)
        s.u, s.v = np.meshgrid(u, v)
        if tubo is not None:
            P = tubo.pos(s.u % 1, np.clip(s.v, 0, 1), False).astype(np.float32)
            s.x, s.y, s.z, s.th = P[..., 0], P[..., 1], P[..., 2], giro(2 * math.pi * (.5 - s.u))
            Q = tubo.pos(s.u % 1, np.clip(s.v, 0, 1))
            s.du = np.maximum(np.linalg.norm(np.roll(Q, -1, 1) - np.roll(Q, 1, 1), axis=2) / 2, tubo.volta / s.W * .12)
            s.du[:, [0, -1]] = s.du[:, [1, -2]]
            s.dv = np.full((s.H, 1), tubo.comp / (h * SS), np.float32)
            if isinstance(tubo, Caroco):
                s.dv = np.maximum(np.linalg.norm(np.gradient(Q, axis=0), axis=2), tubo.comp / s.H * .2)
        else:
            s.x, s.z = ((s.u - .5) * w / s.dens).astype(np.float32), ((s.v - .5) * h / s.dens).astype(np.float32)
            s.y, s.th = np.zeros_like(s.x), np.zeros_like(s.x)
            s.du, s.dv = np.full_like(s.x, 1 / s.dens / SS), np.full((s.H, 1), 1 / s.dens / SS, np.float32)
        s.r = np.random.default_rng(zlib.crc32((at.nome + nome).encode()))
        s.cor, s.alt = np.zeros((s.H, s.W, 3), np.float32), np.zeros((s.H, s.W), np.float32)
        s.rug, s.met, s.luz = np.full((s.H, s.W), .85, np.float32), np.zeros((s.H, s.W), np.float32), np.ones((s.H, s.W), np.float32)

    # ---------------------------------------------------------------- ruído e tecido
    def ruido(s, escala, estica=(1, 1)):
        """ruído macio de -1 a 1; escala em studs"""
        a = s.r.standard_normal((s.H, s.W)).astype(np.float32)
        a = gaussian_filter(a, (escala * s.dens * SS * estica[1], escala * s.dens * SS * estica[0]), mode="wrap")
        return a / max(1e-6, np.abs(a).max())

    def pinta(s, m, c, forca=1.0):
        m = (np.clip(m, 0, 1) * forca)[..., None]
        s.cor = s.cor * (1 - m) + (cor(c) if isinstance(c, str) else c) * m

    def tecido(s, c, onde=1.0, grao=.07, rug=.88, fio=.0016, sujo=.10):
        """pano de lã ou algodão: cor com variação de lote, trama fina e poeira nas partes altas"""
        m = np.broadcast_to(np.asarray(onde, np.float32), s.u.shape)
        base = cor(c) * (1 + (s.ruido(.004) * grao + s.ruido(.10) * grao * .7 + s.ruido(.45) * grao * .3)[..., None])
        base = base + (cor("#8A7E6A") - base) * (np.clip(s.ruido(.22), 0, 1) ** 1.5 * sujo)[..., None]
        s.cor = s.cor * (1 - m[..., None]) + base * m[..., None]
        diag = (s.u * s.W + s.v * s.H) / SS
        s.alt += m * fio * (np.sin(diag * 2 * math.pi / 3.2) * .5 + s.ruido(.0035))
        s.rug = s.rug * (1 - m) + (rug + s.ruido(.05) * .05) * m
        s.met = s.met * (1 - m)
        return s

    def liso(s, c, onde=1.0, rug=.4, met=0.0, grao=.05, risco=.0):
        """couro, metal, borracha: cor com manchas miúdas; risco = arranhões"""
        m = np.broadcast_to(np.asarray(onde, np.float32), s.u.shape)
        n1, n2 = s.ruido(.012), s.ruido(.07)
        s.pinta(m, cor(c) * (1 + ((n1 + n2) * grao)[..., None]))
        s.rug = s.rug * (1 - m) + np.clip(rug + n2 * .10 + n1 * .05, .05, 1) * m
        s.met = s.met * (1 - m) + met * m
        if risco:
            a = s.ruido(.002, (30, .6)) + s.ruido(.002, (.6, 22))
            s.rug += m * np.clip(a, 0, 1) * risco
            s.alt -= m * np.clip(a - .35, 0, 1) * .004
        return s

    # ---------------------------------------------------------------- desenho
    def relevo(s, d, larg, alto, onde=1.0):
        """cordão ou vivo ao longo de d = 0"""
        s.alt += np.where(np.abs(d) < larg, np.sqrt(np.clip(1 - (d / larg) ** 2, 0, 1)), 0) * alto * onde

    def degrau(s, d, alto=.014, macio=.010, onde=1.0):
        """borda de uma camada por cima da outra: sobe onde d > 0"""
        s.alt += suave(d, -macio, macio) * alto * onde
        s.luz *= 1 - .45 * np.exp(-(np.clip(-d, 0, 9) / .03) ** 2) * (d < macio) * onde

    def pesponto(s, d, ao_longo, c, onde=1.0, passo=.052, larg=.0065):
        """linha de costura tracejada ao longo de d = 0, com o tecido puxado"""
        s.alt -= np.exp(-(d / .018) ** 2) * .005 * onde
        tr = suave(np.abs((ao_longo / passo) % 1 - .5), .36, .30)
        m = suave(np.abs(d), larg * 1.6, larg * .7) * tr * onde
        s.pinta(m, c, .85)
        s.alt += m * .004

    def costura(s, d, onde=1.0, fundo=.012):
        """emenda de dois panos: sulco com as beiras altas e um fio escuro no fundo"""
        s.alt += (np.exp(-((np.abs(d) - .022) / .016) ** 2) * .5 - np.exp(-(d / .009) ** 2)) * fundo * onde
        s.luz *= 1 - .24 * np.exp(-(d / .010) ** 2) * onde

    def galao(s, d, larg, ao_longo, c="#B98A3C", onde=1.0, alto=.012):
        """fita ou cordão dourado trançado: d = distância ao meio"""
        m = suave(np.abs(d), larg, larg * .86) * onde
        tr = np.sin(ao_longo * 2 * math.pi / .034 + d / larg * 2.2) * np.sin(ao_longo * 2 * math.pi / .034 - d / larg * 2.2)
        s.luz *= 1 - .35 * np.exp(-((np.abs(d) - larg) / .02) ** 2) * onde * (np.abs(d) > larg)
        s.pinta(m, cor(c) * (1 + .22 * tr + .10 * s.ruido(.03))[..., None])
        s.alt += m * (alto * np.sqrt(np.clip(1 - (d / larg) ** 2 * .7, 0, 1)) + tr * .0035)
        s.met, s.rug = s.met * (1 - m) + .72 * m, s.rug * (1 - m) + (.46 + .1 * tr) * m

    def dobras(s, lista):
        """[(z, teta, alcance em rad, inclinação, largura, altura, curva)]: pregas do pano, mais fortes no meio"""
        for z0, t0, al, inc, lg, am, cv in lista:
            dt = giro(s.th - t0)
            d = s.z - (z0 + inc * dt + cv * dt ** 2)
            w = np.exp(-(dt / al) ** 2) * am
            s.alt += w * (np.exp(-(d / lg) ** 2) - .55 * np.exp(-((d + lg * 1.25) / (lg * .8)) ** 2))

    def acaso_dobras(s, n, z, teta, alcance=(.5, 1.2), larg=(.035, .07), alto=(.010, .022), inc=(-.10, .10)):
        s.dobras([(s.r.uniform(*z), teta + s.r.uniform(-.6, .6), s.r.uniform(*alcance), s.r.uniform(*inc), s.r.uniform(*larg), s.r.uniform(*alto), s.r.uniform(-.05, .05)) for _ in range(n)])

    def sombra(s, d, raio, forca):
        s.luz *= 1 - forca * np.exp(-(np.clip(d, 0, 9) / raio) ** 2)

    def gasto(s, forca=.18, c="#A79A86"):
        """as beiras altas perdem cor e o fundo das pregas escurece"""
        alto = s.alt - gaussian_filter(s.alt, .05 * s.dens * SS, mode="nearest")
        s.pinta(np.clip(alto / .012, 0, 1) ** 2, c, forca * .5)
        s.luz *= 1 - np.clip(-alto / .014, 0, 1) * .42

    def po(s, z0, z1, c="#6E6354", forca=.3):
        s.pinta(suave(s.z, z1, z0) * (.55 + .45 * s.ruido(.12)), c, forca)

    def escreve(s, txt, x, z, alt, c, costas=False, fonte="DejaVuSerif-Bold.ttf", relevo=0.0, gasta=0.0):
        """escreve com o meio em (x, z) na frente ou nas costas, na medida do corpo (não da pintura); alt = altura das maiúsculas em studs"""
        if not s.at.pintando:
            return
        f = ImageFont.truetype(fonte, 160)
        a = f.getbbox(txt)
        im = Image.new("L", (a[2] - a[0] + 40, a[3] - a[1] + 40), 0)
        ImageDraw.Draw(im).text((20 - a[0], 20 - a[1]), txt, 255, f)
        im, px = np.asarray(im, np.float32) / 255, alt / (a[3] - a[1])  # studs por pixel da letra
        col, lin = im.shape[1] / 2 + (s.x - x) * (1 if costas else -1) / px, im.shape[0] / 2 - (s.z - z) / px
        k = max(1.0, 1 / s.dens / SS / px * .5)
        im = gaussian_filter(im, k * .8)
        m = map_coordinates(im, [lin.ravel(), col.ravel()], order=1, cval=0.0).reshape(s.x.shape) * ((s.y < 0) == costas)
        if gasta:
            m = m * (1 - gasta * np.clip(s.ruido(.02) * 1.6 + s.ruido(.09), 0, 1))
        s.pinta(m, c)
        s.alt += gaussian_filter(m.astype(np.float32), 1.2) * relevo

    # ---------------------------------------------------------------- fim
    def fecha(s, forca=1.0):
        if not s.at.pintando:
            return
        x, y, w, h = s.ret
        gx = np.gradient(s.alt, axis=1) / s.du * forca
        gy = -np.gradient(s.alt, axis=0) / s.dv * forca
        n = np.dstack([-gx, -gy, np.ones_like(gx)])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        fatia = (slice((y - MARGEM) * SS, (y - MARGEM) * SS + s.H), slice((x - MARGEM) * SS, (x - MARGEM) * SS + s.W))
        s.at.cor[fatia] = np.clip(s.cor * s.luz[..., None], 0, 1)
        s.at.nor[fatia], s.at.rug[fatia], s.at.met[fatia] = n * .5 + .5, np.clip(s.rug, .08, 1), np.clip(s.met, 0, 1)


# ------------------------------------------------------------------------------------------------------------------ peças
class Roupa(K.Peca):
    """Peça do kit cujas partes são os membros e cujo material é o atlas. Nos desenhos soltos (botões, fivelas), o material é o nome de uma amostra."""

    def __init__(s, chave, at):
        super().__init__(chave)
        s.at = at

    def poly(s, mat, P, n=None, uv=None, veio=None, desl=(0, 0)):
        if mat != s.at.mat:
            P = np.asarray(P, float)
            if uv is None:
                a = K.normal_pol(P)
                if np.linalg.norm(a) < 1e-9:
                    return
                t, b = K.eixos_uv(mat, a / np.linalg.norm(a), veio)
                uv = np.stack([P @ t, P @ b], -1)
            else:
                uv = np.asarray(uv, float) * 4
            uv = s.at.amostra(mat, uv)
        super().poly(s.at.mat, P, n, uv)

    def tubo_de(s, nome, tubo):
        G, N, U = tubo.grade()
        T = s.at.uv(nome, U)
        for i in range(len(G) - 1):
            for j in range(G.shape[1] - 1):
                ids = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                P = np.array([G[k] for k in ids])
                if np.dot(K.normal_pol(P), sum(N[k] for k in ids)) < 0:
                    ids = ids[::-1]
                ids = [k for i, k in enumerate(ids) if np.linalg.norm(G[k] - G[ids[i - 1]]) > 1e-6]  # no polo dois cantos são o mesmo ponto: triângulo, não quadro
                if len(ids) > 2:
                    s.poly(s.at.mat, [G[k] for k in ids], np.array([N[k] for k in ids]), np.array([T[k] for k in ids]))


def lados(p, membro, f):
    """desenha f para o lado direito e o espelho para o esquerdo, no centro do membro"""
    x, z = CENTRO[membro]
    for lado, sx in (("Right", 1), ("Left", -1)):
        with p.como(lado + membro), p.em(K.mov(sx * x, 0, z), K.esc(sx, 1, 1)):
            f()


def meio(p, membro, f):
    x, z = CENTRO[membro]
    with p.como(membro), p.em(K.mov(x, 0, z)):
        f()


def folha(p, mat, G, esp=.012, beira=False):
    """pano solto com espessura: frente e verso com normais lisas (sem fresta entre os quadros); beira = fecha a volta"""
    G = np.asarray(G, float)
    du, dv = np.gradient(G, axis=0), np.gradient(G, axis=1)
    N = np.cross(du, dv)
    N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9)
    A, B = G + N * esp / 2, G - N * esp / 2
    lu = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2).mean(1))] / 4
    lv = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=1), axis=2).mean(0))] / 4
    ni, nj = G.shape[:2]
    for i in range(ni - 1):
        for j in range(nj - 1):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            uv = np.array([(lu[a], lv[b]) for a, b in q])
            p.poly(mat, [A[k] for k in q], np.array([N[k] for k in q]), uv)
            p.poly(mat, [B[k] for k in q[::-1]], np.array([-N[k] for k in q[::-1]]), uv[::-1])
    if beira:
        volta = [(i, 0) for i in range(ni)] + [(ni - 1, j) for j in range(1, nj)] + [(i, nj - 1) for i in range(ni - 2, -1, -1)] + [(0, j) for j in range(nj - 2, 0, -1)]
        for a, b in zip(volta, volta[1:] + volta[:1]):
            p.poly(mat, [A[b], A[a], B[a], B[b]])


def botao(p, mat, c, n, r=.045, seg=8):
    p.torno(mat, [(r, -.01), (r, r * .28), (r * .82, r * .55), (r * .45, r * .50), (0, r * .62)], c, K.uni(n), seg)


def amostras(at, lista):
    """[(nome, pintor(Pano))]: quadradinhos de material para o que é modelado à parte"""
    for nome, f in lista:
        q = Pano(at, "@" + nome, w=.55, h=.55)
        f(q)
        q.gasto(.1)
        q.fecha()


# ------------------------------------------------------------------------------------------------------------------ cortes comuns
def manga(r=1.0, bojo=1.0):
    """manga de cima (z a partir do centro do membro): cabeça da manga caída no ombro, bola no cotovelo"""
    return [(-.594, 0, 0, .05 * r, .05 * r, .05 * r, 2), (-.55, 0, 0, .17 * r, .17 * r, .17 * r, 2), (-.455, 0, 0, .255 * r, .255 * r, .255 * r, 2),
            (-.334, 0, 0, .290 * r, .290 * r, .290 * r, 2.1), (-.24, 0, 0, .290 * r, .290 * r, .290 * r, 2.1), (-.13, 0, 0, .298 * r, .298 * r, .298 * r, 2.2), (.03, 0, 0, .312 * r, .312 * r, .316 * r, 2.2),
            (.12, -.012, 0, .322 * r * bojo, .326 * r * bojo, .330 * r * bojo, 2.2), (.205, -.045, 0, .298 * r * bojo, .318 * r * bojo, .322 * r * bojo, 2.1),
            (.285, -.095, 0, .245 * r, .290 * r, .294 * r, 2), (.355, -.155, 0, .178 * r, .238 * r, .243 * r, 2), (.41, -.21, 0, .108 * r, .165 * r, .17 * r, 2), (.44, -.25, 0, .02, .03, .03, 2)]


def antebraco(r=1.0, punho=1.0):
    return [(-.42, 0, 0, .18 * punho, .18 * punho, .18 * punho, 2), (-.488, 0, 0, .21 * punho, .21 * punho, .21 * punho, 2), (-.500, 0, 0, .250 * punho, .250 * punho, .250 * punho, 2),
            (-.470, 0, 0, .262 * punho, .262 * punho, .262 * punho, 2), (-.30, 0, 0, .255 * r, .255 * r, .255 * r, 2.1), (-.10, 0, 0, .268 * r, .268 * r, .268 * r, 2.1), (.09, 0, 0, .282 * r, .282 * r, .282 * r, 2.1),
            (.259, 0, 0, .284 * r, .284 * r, .284 * r, 2.1), (.38, 0, 0, .248 * r, .248 * r, .248 * r, 2), (.475, 0, 0, .165 * r, .165 * r, .165 * r, 2), (.515, 0, 0, .04, .04, .04, 2)]


def coxa(r=1.0):
    return [(-.73, 0, 0, .05, .05, .05, 2), (-.68, 0, 0, .19 * r, .19 * r, .19 * r, 2), (-.56, 0, 0, .295 * r, .295 * r, .295 * r, 2), (-.401, 0, 0, .338 * r, .336 * r, .338 * r, 2.1),
            (-.31, 0, 0, .338 * r, .336 * r, .338 * r, 2.1), (-.14, 0, 0, .364 * r, .360 * r, .364 * r, 2.2), (.12, 0, 0, .402 * r, .400 * r, .405 * r, 2.2), (.34, 0, 0, .425 * r, .430 * r, .435 * r, 2.2),
            (.45, 0, 0, .415 * r, .412 * r, .425 * r, 2.1), (.56, 0, 0, .365 * r, .368 * r, .39 * r, 2.1), (.67, 0, 0, .27 * r, .28 * r, .30 * r, 2), (.75, 0, 0, .15 * r, .16 * r, .17 * r, 2), (.79, 0, 0, .04, .04, .04, 2)]


def canela(r=1.0, barra=1.0):
    return [(-.51, 0, 0, .25, .25, .25, 2), (-.578, 0, 0, .285 * barra, .285 * barra, .285 * barra, 2), (-.592, 0, .01, .338 * barra, .352 * barra, .338 * barra, 2.1), (-.565, 0, .01, .346 * barra, .36 * barra, .346 * barra, 2.1),
            (-.40, 0, 0, .326 * r, .326 * r, .336 * r, 2.1), (-.15, 0, 0, .325 * r, .315 * r, .350 * r, 2.1), (.12, 0, 0, .336 * r, .328 * r, .360 * r, 2.1),
            (.379, 0, 0, .336 * r, .336 * r, .338 * r, 2.1), (.53, 0, 0, .292 * r, .292 * r, .292 * r, 2), (.65, 0, 0, .185 * r, .185 * r, .185 * r, 2), (.70, 0, 0, .04, .04, .04, 2)]


def quadril(barriga=1.0):
    """some para dentro das coxas embaixo: a dobra da virilha é a das coxas, não a dele"""
    return [(-.36, 0, 0, .05, .05, .05, 2), (-.33, 0, 0, .26, .16, .18, 2.1), (-.24, 0, 0, .56, .30, .33, 2.3), (-.13, 0, 0, .78, .405, .435, 2.5), (-.02, 0, 0, .830, .440 * barriga, .46, 2.5),
            (.08, 0, 0, .800, .432 * barriga, .445, 2.5), (.20, 0, 0, .755, .410 * barriga, .415, 2.4), (.34, 0, 0, .72, .39, .39, 2.4), (.40, 0, 0, .60, .34, .34, 2.3), (.42, 0, 0, .10, .06, .06, 2)]


def pintar_calca(at, corpo, listra=None, dens=1.0, vinco=True, fio="#0C0B0D", sobre=None, r=(1.0, 1.0, 1.0)):
    """quadril, coxa e canela da mesma calça. corpo = cor ou função(q); listra = cor da fita lateral; sobre[retalho](q) desenha por cima; r = folga de cada um"""
    base, sobre = corpo if callable(corpo) else (lambda q: q.tecido(corpo)), sobre or {}
    q = Pano(at, "quadril", Tubo(quadril(r[0]), nt=24), dens=.86 * dens)
    base(q)
    q.costura(q.x, (q.z < .30) * 1.0)
    q.acaso_dobras(7, (-.25, .02), 0, (.5, 1.0), (.03, .05), (.010, .020), (-.12, .12))
    q.sombra(.34 - q.z, .16, .40)
    if listra:
        for t in (-1, 1):
            q.galao((giro(q.th - t * math.pi / 2)) * .72, .045, q.z, listra)
    if "quadril" in sobre:
        sobre["quadril"](q)
    q.gasto()
    q.fecha()
    for nome, forma, dobras in (("coxa", coxa(r[1]), [(7, (.05, .5), 0), (4, (-.35, 0), math.pi)]), ("canela", canela(r[2]), [(8, (-.58, -.25), 0), (5, (.0, .45), math.pi), (4, (-.5, -.2), 2.2)])):
        q = Pano(at, nome, Tubo(forma, nt=18), dens=dens)
        base(q)
        for n, z, t in dobras:
            q.acaso_dobras(n, z, t)
        if vinco:
            for t in (0, math.pi):
                q.alt += np.exp(-(giro(q.th - t) / .06) ** 2) * .016
        q.costura(giro(q.th + math.pi / 2) * .35)
        if listra:
            q.galao(giro(q.th - math.pi / 2) * .36, .045, q.z, listra)
        if nome == "canela":
            q.pesponto(q.z + .50, q.th * .35, fio, .6)
            q.po(-.6, .0)
            q.sombra(q.z + .60, .05, .25)
        if nome in sobre:
            sobre[nome](q)
        q.gasto()
        q.fecha()


def vestir_calca(p, r=(1.0, 1.0, 1.0), cintura=None):
    def cima():
        p.tubo_de("quadril", Tubo(quadril(r[0]), nt=20))
        if cintura:
            cintura()
    meio(p, "LowerTorso", cima)
    lados(p, "UpperLeg", lambda: p.tubo_de("coxa", Tubo(coxa(r[1]), nt=14)))
    lados(p, "LowerLeg", lambda: p.tubo_de("canela", Tubo(canela(r[2]), nt=14)))


def pintar_mangas(at, base, cima=None, punho=None, r=1.0, bojo=1.0, forma=None):
    """manga e antebraço do mesmo pano; cima(q) e punho(q) desenham por cima"""
    for nome, tubo, dobras, extra in (("manga", Tubo(manga(r, bojo), nt=20), [(7, (-.45, -.05), 0), (5, (-.4, .2), 2.6)], cima),
                                      ("antebraco", Tubo(forma or antebraco(r), nt=20), [(8, (.0, .4), 0), (5, (-.25, .15), 2.4)], punho)):
        q = Pano(at, nome, tubo)
        base(q)
        for n, z, t in dobras:
            q.acaso_dobras(n, z, t, (.5, 1.2))
        if nome == "manga":
            q.dobras([(.24, a, .30, .0, .045, .010, .02) for a in (-2.2, -.9, .9, 2.2)])
        q.costura(giro(q.th + math.pi / 2) * .32, q.z > (-9 if nome == "manga" else -.3))
        if extra:
            extra(q)
        q.gasto(.16)
        q.fecha()


def vestir_mangas(p, r=1.0, bojo=1.0, forma=None, punho=None, cima=None):
    def alto():
        p.tubo_de("manga", Tubo(manga(r, bojo), nt=16))
        if cima:
            cima()

    def baixo():
        p.tubo_de("antebraco", Tubo(forma or antebraco(r), nt=16))
        if punho:
            punho()
    lados(p, "UpperArm", alto)
    lados(p, "LowerArm", baixo)


def dentro(d):
    """distância (positiva dentro) -> máscara de borda fina"""
    return suave(d, -.005, .005)


def retangulo(x, z, x0, x1, z0, z1, r=.0):
    """distância com sinal (positiva dentro) a um retângulo de cantos redondos"""
    dx, dz = np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + r, np.abs(z - (z0 + z1) / 2) - (z1 - z0) / 2 + r
    return r - np.hypot(np.maximum(dx, 0), np.maximum(dz, 0)) - np.minimum(np.maximum(dx, dz), 0)


def segmento(x, z, a, b):
    """distância ao segmento a-b"""
    ax, az, bx, bz = *a, *b
    t = np.clip(((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2), 0, 1)
    return np.hypot(x - ax - t * (bx - ax), z - az - t * (bz - az))


# ---------------------------------------------------------------- sapato: anéis em pé ao longo de y (calcanhar -> bico)
def cabedal(alto=.30, bico=.17, larg=1.0):
    b = .055  # a sola
    f = lambda y, rx, h, n=2.3: (y, 0, b, rx * larg, h, .02, n)
    return [f(-.415, .05, .04), f(-.40, .15, .17), f(-.36, .20, .27), f(-.24, .225, alto + .05), f(-.05, .225, alto + .04), f(.10, .225, alto - .03), f(.26, .245, bico + .055), f(.42, .262, bico + .01),
            f(.56, .245, bico - .02), f(.66, .19, bico - .05), f(.71, .11, .07), f(.725, .02, .02)]


def pintar_sapato(at, couro, costuras=True, rug=.34, forma=None, extra=None, base=None):
    q = Pano(at, "sapato", Tubo(forma or cabedal(), nt=20, eixo="y"), dens=.9)
    base(q) if base else q.liso(couro, rug=rug, grao=.12)
    lado = np.abs(q.x)
    q.acaso_dobras(0, (0, 0), 0)
    for i, y in enumerate((.20, .25, .30)):
        q.alt -= np.exp(-((q.y - y - .03 * np.cos(q.x * 9)) / .014) ** 2) * .010 * (q.z > .1)
    if costuras:
        d = q.y - (.38 - lado * .25)
        q.degrau(d, .012, .006)
        q.pesponto(d - .035, q.x, "#8E7B5C", .7, .04)
        q.pesponto(d - .055, q.x, "#8E7B5C", .7, .04)
    q.pinta(np.clip(q.ruido(.09) - .1, 0, 1) * (q.z < .16), "#7B6F5F", .35)
    if extra:
        extra(q)
    q.gasto(.12)
    q.fecha()


def vestir_sapato(p, forma=None, sola="borracha", alto=.062, cadarco="cadarco", larg=1.0, extra=None):
    forma = forma or cabedal()

    def f():
        with p.em(K.mov(0, 0, -.15)):
            p.tubo_de("sapato", Tubo(forma, nt=14, eixo="y"))
            c = []
            for y, r in ((-.43, .10), (-.36, .215), (-.10, .235), (.12, .238), (.42, .285), (.58, .265), (.69, .20), (.745, .09)):
                c.append((r * larg, y))
            borda = [(x, y) for x, y in c] + [(-x, y) for x, y in c[::-1]]
            for z0, z1, pts in ((0.0, alto, borda),):
                baixo, cima = [(x, y, z0) for x, y in pts], [(x, y, z1) for x, y in pts]
                p.poly(sola, cima)
                p.poly(sola, baixo[::-1])
                n = len(pts)
                for i in range(n):
                    j = (i + 1) % n
                    p.poly(sola, [baixo[i], baixo[j], cima[j], cima[i]])
            if cadarco:
                for i, y in enumerate((-.02, .06, .14)):
                    z = .33 - i * .055
                    for d in (-1, 1):
                        p.tubo(cadarco, [(-.10 * d, y - .035, z - .02), (0, y, z + .018), (.10 * d, y + .035, z - .045)], .014, 4)
        if extra:
            extra()
    lados(p, "Foot", f)


# ---------------------------------------------------------------- mão fechada em volta do cabo (o eixo do cabo é y, 0,14 abaixo do centro da mão)
DEDOS = ((.158, .058, 1.0), (.052, .062, 1.05), (-.056, .060, 1.02), (-.156, .053, .92))  # y, raio e alcance, do indicador ao mínimo


def punho(P, k):
    """mão direita: x+ é o dorso, y+ a frente (indicador e polegar), z+ o pulso"""
    corpo = [bloco(P, (.052, -.004, -.075), (.135, .205, .185), .095), capsula(P, (0, -.165, -.150), (0, .160, -.150), .125), capsula(P, (0, 0, .30), (.012, 0, .02), .185, .165)]
    corpo.append(capsula(P, (-.035, .075, .015), (-.075, .150, -.045), .095, .085))  # a base do polegar
    d = une(corpo, .06)
    for y, r, a in DEDOS:
        n1, n2, n3, n4 = (.150, y, -.095), (.150 * a, y, -.262), (-.095 * a, y * .97, -.292), (-.170, y * .95, -.165)
        dedo = une([capsula(P, n1, n2, r * 1.10, r), capsula(P, n2, n3, r * 1.03, r * .96), capsula(P, n3, n4, r * .96, r * .84), capsula(P, n4, (-.105, y * .95, -.115), r * .84, r * .7)], .022)
        d = une([d, dedo], k)
    polegar = une([capsula(P, (-.075, .150, -.045), (-.168, .205, -.100), .078, .066), capsula(P, (-.168, .205, -.100), (-.166, .196, -.205), .066, .054)], .03)
    return une([d, polegar], k)


def luva(nt=26, nv=17):
    return Caroco(punho, (0, 0, -.115), nt, nv)


def pintar_luva(at, c="#CFC8B8", rug=.86, couro=False, dens=1.5, riscas=True, extra=None):
    q = Pano(at, "luva", luva(), dens=dens)
    if couro:
        q.liso(c, rug=rug, grao=.14)
    else:
        q.tecido(c, rug=rug, grao=.05, sujo=.22)
    r = q.tubo.relevo(q.u % 1, np.clip(q.v, 0, 1)).astype(np.float32) if at.pintando else np.zeros_like(q.x)
    q.alt += r
    q.luz *= 1 - .62 * np.clip(-(r - gaussian_filter(r, .03 * q.dens * SS)) / .022, 0, 1)  # o fundo entre os dedos
    if riscas:  # as três riscas do dorso
        for y in (.100, 0, -.100):
            d = q.y - y * (1 + q.z * .5)
            q.relevo(d, .012, .010, (q.x > .06) * suave(q.z, -.135, -.115) * suave(q.z, .055, .035))
    q.degrau(q.z - .060, .010, .006)
    q.pesponto(q.z - .074, q.th * .18, "#8F8877", .6, .035, .005)
    if extra:
        extra(q)
    q.gasto(.10)
    q.fecha()


def vestir_luva(p, r=1.0):
    def f():
        with p.em(K.esc(r, r, r)):
            p.tubo_de("luva", luva())
    lados(p, "Hand", f)


def na_frente(t, x, z, folga=0.0, costas=False):
    """ponto da superfície do tubo na frente (ou nas costas), em x e z -> (ponto, normal)"""
    v = np.linspace(0, 1, 400)
    a = t.anel(v)
    ok = np.where(np.gradient(a[:, 0]) > 0)[0]
    i = ok[np.argmin(np.abs(a[ok, 0] - z))]
    a = a[i]
    e = a[6]
    y = (1 - min(.999, abs((x - a[1]) / a[3])) ** e) ** (1 / e) * (a[5] if costas else a[4])
    n = np.array([abs(x / a[3]) ** (e - 1) / a[3] * np.sign(x), abs(y / a[4]) ** (e - 1) / a[4], 0])
    n = n / np.linalg.norm(n)
    if costas:
        n[1] = -n[1]
    return np.array([x, a[2] + (-y if costas else y), z]) + n * folga, n


def topo(t, x):
    """altura do ombro em x"""
    a = t.anel(np.linspace(0, 1, 400))
    k = np.argmax(a[:, 3])
    a = a[k:]
    return float(np.interp(-x, -a[:, 3], a[:, 0]))


# ------------------------------------------------------------------------------------------------------------------ ajuste ao corpo
# Junta de cima e de baixo de cada membro no corpo de referência (y para cima, medido do centro do membro). A mesma conta está em ServerStorage/Modules/Uniformes.luau (tests/test_uniformes.lua compara as duas).
JUNTAS = {"UpperTorso": (-.8, .8), "LowerTorso": (.2, -.2), "UpperArm": (.394, -.334), "LowerArm": (.259, -.501), "Hand": (.125, None), "UpperLeg": (.421, -.401),
          "LowerLeg": (.379, -.547), "Foot": (-.15, None), "Head": (.59, None)}


def ajuste(tam, junta):
    """tam[parte] = (x, y, z) e junta[nome] = (C0, C1), nos eixos do Roblox -> {membro: (A, S, R, T)}: ponto p da casca vai para T + R (S * (p - A))."""
    prende = lambda v, a, b: max(a, min(b, v))
    q = {}
    ombro, quadril_x = junta["RightShoulder"][0][0], junta["RightHip"][0][0]
    perna = min(.3 + .7 * tam["RightUpperLeg"][0], quadril_x / .44)
    sq = (quadril_x + .428 * perna) / .928
    sx = max(ombro, .95 * sq)
    sz = prende(tam["UpperTorso"][2], .80 * sx, 1.10 * max(sx, .8))
    base, topo_ = junta["Waist"][1], junta["Neck"][0]
    um = np.eye(3)
    q["UpperTorso"] = (vec(0, -.8, 0), vec(sx, (topo_[1] - base[1]) / 1.6, sz), um, vec(0, base[1], 0))
    for lado, d in (("Right", 1), ("Left", -1)):
        c0, c1 = junta[lado + "Shoulder"][1], junta[lado + "Elbow"][0]
        a, b = vec(c0[0] * .4, c0[1], c0[2]), vec(*c1)
        comp = np.linalg.norm(b - a)
        sy = comp / .728
        w = (tam[lado + "UpperArm"][0] + tam[lado + "LowerArm"][0]) / 2
        t = prende(.45 + .6 * w, .70 * sy, 1.10 * sy)
        eixo = (a - b) / comp
        R = np.stack([np.cross(eixo, vec(0, 0, 1)), eixo, vec(0, 0, 1)], 1)
        q[lado + "UpperArm"] = (vec(0, .394, 0), vec(t, sy, t), R, a)
        a, b = junta[lado + "Elbow"][1], junta[lado + "Wrist"][0]
        q[lado + "LowerArm"] = (vec(0, .259, 0), vec(t, (a[1] - b[1]) / .760, t), um, vec(*a))
        q[lado + "Hand"] = (vec(0, .125, 0), vec(t, t, t), um, vec(*junta[lado + "Wrist"][1]))
        w = tam[lado + "UpperLeg"][0]
        t = min(.3 + .7 * w, quadril_x / .44)
        a, b = junta[lado + "Hip"][1], junta[lado + "Knee"][0]
        q[lado + "UpperLeg"] = (vec(0, .421, 0), vec(t, (a[1] - b[1]) / .822, t), um, vec(*a))
        a, b = junta[lado + "Knee"][1], junta[lado + "Ankle"][0]
        q[lado + "LowerLeg"] = (vec(0, .379, 0), vec(t, (a[1] - b[1]) / .926, t), um, vec(*a))
        p = tam[lado + "Foot"]
        q[lado + "Foot"] = (vec(0, -.15, 0), vec(t, prende(p[1] / .3, .9 * t, 1.25 * t), prende(p[2], .85 * t, 1.25 * t)), um, vec(0, -p[1] / 2, 0))
    a, b = junta["Waist"][0], junta["RightHip"][0]
    q["LowerTorso"] = (vec(0, -.2, 0), vec(sq, max(q["RightUpperLeg"][1][1], (a[1] - b[1]) / .4), sz * .97), um, vec(0, b[1], 0))
    h = tam["Head"]
    s_ = h[0] / 1.18
    q["Head"] = (vec(0, .59, 0), vec(s_, s_, s_), um, vec(0, h[1] / 2, 0))
    return q


def vec(*a):
    return np.array(a, float)


def veste(nome, tam, junta, pose):
    """[(membro, pos, nor, uv, tri)] em eixos do Blender. pose[membro] = (M, p) do centro do membro nos eixos do Roblox."""
    fora, q = [], ajuste(tam, junta)
    for (membro, _, _), (pos, nor, uv, tri) in constroi(nome).final().items():
        base = membro.removeprefix("Left").removeprefix("Right")
        x, z = CENTRO[base]
        x = -x if membro.startswith("Left") else x
        P = np.stack([pos[:, 0] - x, pos[:, 2] - z, -pos[:, 1]], 1)  # no membro, eixos do Roblox
        N = np.stack([nor[:, 0], nor[:, 2], -nor[:, 1]], 1)
        A, S, R, T = q[membro]
        M, p = pose[membro]
        P = (((P - A) * S) @ R.T + T) @ M.T + p
        N = ((N / S) @ R.T) @ M.T
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        fora.append((membro, np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1), np.stack([N[:, 0], -N[:, 2], N[:, 1]], 1), uv, tri))
    return fora


# ------------------------------------------------------------------------------------------------------------------
def constroi(nome):
    """a peça do kit de um uniforme (só a malha; o atlas é medido, sem pintar)"""
    at = atlas(nome)
    p = Roupa("uni_" + nome, at)
    UNIFORMES[nome][1](p)
    return p


_ATLAS = {}


def atlas(nome):
    if nome not in _ATLAS:
        a = _ATLAS[nome] = Atlas(nome)
        UNIFORMES[nome][0](a)
        a.arruma()
    return _ATLAS[nome]


def corpos():
    t = open(os.path.join(K.RAIZ, "tests/r15.lua"), encoding="utf-8").read()
    fora = {}
    num = lambda q: np.array([float(x) for x in q.split(",")])
    for bloco in re.split(r'\{ nome = "', t)[1:]:
        tam = {k: num(v) for k, v in re.findall(r"(\w+) = \{([-\d.]+,[-\d.]+,[-\d.]+)\}", bloco)}
        j = [(a, b, c, num(d), num(e)) for a, b, c, d, e in re.findall(r'\{ "(\w+)", "(\w+)", "(\w+)", \{([-\d.,e]+)\}, \{([-\d.,e]+)\} \}', bloco)]
        fora[bloco.split('"')[0]] = (tam, j)
    return fora


def ajuste_em_lua():
    """A conta de ajuste() nos quatro corpos medidos, em Lua: tests/test_uniformes.lua compara com a do jogo (tests/converter.sh grava em tests/_lua)."""
    v = lambda a: "{" + ",".join(f"{x:.6f}" for x in np.asarray(a).ravel()) + "}"
    linhas = []
    for nome, (tam, juntas) in corpos().items():
        q = ajuste(tam, {j: (o, d) for j, _, _, o, d in juntas})
        linhas.append(f"\t{nome} = {{ " + ", ".join(f"{m} = {{ A = {v(a)}, S = {v(s)}, R = {v(r)}, T = {v(t)} }}" for m, (a, s, r, t) in q.items()) + " },")
    centro = ", ".join(f"{m} = {v(c)}" for m, c in CENTRO.items())
    return "return { CENTRO = { " + centro + " },\n" + "\n".join(linhas) + "\n}"


if __name__ == "__main__":
    print(ajuste_em_lua())
