"""monta.py: junta o 3D (cenas.py) com o tornado (vento.py), chuva, raios, faíscas, letreiros e cor. 1080x1920, 24 quadros por segundo.
python3 monta.py folha SAIDA.jpg COLUNAS LARGURA quadro...   |   python3 monta.py parte Q0 Q1 SAIDA.mp4   |   python3 monta.py png QUADRO SAIDA.png
PASTA = pasta do estúdio com os planos (padrão r). Story: LASTBUS-TRAILER"""
import json
import math
import os
import random
import re
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
E = os.environ.get("ESTUDIO", "/tmp/estudio")
sys.path[:0] = [AQUI, E + "/py"]
import numpy as np  # noqa: E402
import OpenEXR  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402
from scipy import ndimage as nd  # noqa: E402
import vento as V  # noqa: E402
from edl import *  # noqa: E402,F403

W, H = 1080, 1920
R = f"{E}/{os.environ.get('PASTA', 'r')}"
FONTE = "/tmp/lb-fontes/node_modules/@fontsource/"
LV = int(os.environ.get("LARGURA_VENTO", 360))
f32 = lambda a: np.ascontiguousarray(a, np.float32)
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a)))) if a != b else float(x >= b)


# ---------------------------------------------------------------- os planos
class Plano:
    todos = {}

    def __init__(s, nome):
        s.d = f"{R}/{nome}"
        s.q = sorted(int(re.search(r"q(\d+)", f).group(1)) for f in os.listdir(s.d) if f.startswith("q"))
        s.n = max(int(f[1:5]) for f in os.listdir(s.d) if f.startswith("m")) + 1
        s.metas, s.cheios, s.tempo = {}, {}, None

    @classmethod
    def de(c, nome):
        if nome not in c.todos:
            c.todos[nome] = c(nome)
        return c.todos[nome]

    def meta(s, n):
        n = min(max(n, 0), s.n - 1)
        while not os.path.exists(f"{s.d}/m{n:04d}.json"):
            n -= 1
        if n not in s.metas:
            m = json.load(open(f"{s.d}/m{n:04d}.json"))
            m["obj"] = {int(k): np.array(x, np.float64).reshape(3, 4) for k, x in m["obj"].items()}
            s.metas[n] = m
        return s.metas[n]

    def le(s, n):
        if n not in s.cheios:
            while len(s.cheios) > 2:
                s.cheios.pop(next(iter(s.cheios)))
            f = OpenEXR.File(f"{s.d}/q{n:04d}.exr")
            c = {k.split(".", 1)[1]: x.pixels for p in f.parts for k, x in p.channels.items() if "." in k}
            s.cheios[n] = f32(c["Combined"]), f32(c["Depth.Z"]), np.ascontiguousarray(np.rint(c["Object Index.X"]), np.int32)
        return s.cheios[n]

    def anda(s, Z, idm, a, b):
        A, B = s.meta(a), s.meta(b)
        return V.movimento(Z, idm, A["cam"], B["cam"], A["obj"], B["obj"])

    def quadro(s, n):
        """cor, profundidade e número do objeto no quadro n; os que faltam nascem dos dois vizinhos."""
        n = min(max(n, 0), s.n - 1)
        if n in s.q:
            return s.le(n)
        a, b = max([x for x in s.q if x < n], default=None), min([x for x in s.q if x > n], default=None)
        if a is None or b is None or b - a > 4:
            return s.le(min(s.q, key=lambda x: abs(x - n)))
        (A, zA, iA), (B, zB, iB) = s.le(a), s.le(b)
        return V.meio(A, zA, iA, s.anda(zA, iA, a, n), B, zB, iB, s.anda(zB, iB, b, n), (n - a) / (b - a))

    def cena(s, n):
        """tempo da cena no quadro n (a câmera lenta atrasa a chuva junto)."""
        if s.tempo is None:
            s.tempo = np.cumsum([0] + [s.meta(k).get("lento", 1) / FPS for k in range(s.n)])
        return float(s.tempo[min(max(n, 0), s.n)])


# ---------------------------------------------------------------- mundo -> tela
class Vista:
    def __init__(s, cam, w=W, h=H):
        s.P = V.inv34(cam["M"])[:3]
        s.C = np.array(cam["M"])[:3]
        s.tf, s.asp, s.w, s.h = math.tan(math.radians(cam["fov"]) / 2), cam["asp"], w, h

    def __call__(s, p):
        """p (n, 3) -> x, y em pixels e a distância na frente da câmera."""
        q = np.asarray(p, np.float64) @ s.P[:, :3].T + s.P[:, 3]
        z = -q[:, 2]
        zz = np.maximum(z, 1e-3)
        return (q[:, 0] / zz / (s.tf * s.asp) + 1) * .5 * s.w - .5, (1 - q[:, 1] / zz / s.tf) * .5 * s.h - .5, z

    def tam(s, z):
        """pixels por stud na distância z."""
        return s.h / (2 * s.tf * np.maximum(z, 1e-3))


def riscos3d(C, Z, vi, p0, p1, larg, cor, alfa, minimo=1.0):
    x0, y0, z0 = vi(p0)
    x1, y1, z1 = vi(p1)
    ok = (z0 > .4) & (z1 > .4) & (np.maximum(x0, x1) > -40) & (np.minimum(x0, x1) < W + 40) & (np.maximum(y0, y1) > -40) & (np.minimum(y0, y1) < H + 40)
    if not ok.any():
        return
    n = len(x0)
    l0, l1 = np.maximum(vi.tam(z0) * larg, minimo), np.maximum(vi.tam(z1) * larg, minimo)
    cor = np.broadcast_to(np.asarray(cor, np.float32), (n, 3))
    V.riscos(C, Z, np.stack([x0, y0, z0, x1, y1, z1, l0, l1, cor[:, 0], cor[:, 1], cor[:, 2], np.broadcast_to(alfa, n)], 1)[ok])


GOTAS = np.random.default_rng(11).random((5200, 4))


def chove(C, Z, vi, forca, t, seco=0, vel=(26, 10, -120)):
    """chuva de verdade, presa no mundo: caixas em volta da câmera que se repetem. seco = até que distância não chove (câmera debaixo de teto)."""
    if forca <= 0:
        return
    vel = np.array(vel, float)
    c = vi.C[:, 3]
    for lado, n, larg, alfa in ((30, 620, .012, .30), (80, 1900, .025, .20), (210, 2600, .05, .11)):
        n = int(n * forca)
        g = GOTAS[:n] if lado != 80 else GOTAS[::-1][:n]
        L = np.array([lado, lado, lado * .8])
        p = (g[:, :3] * L + vel * t * (.85 + .3 * g[:, 3:]) - c + L / 2) % L - L / 2 + c
        z = vi(p)[2]
        ok = z > max(4, seco)
        k = np.clip((z - 4) / 8, .25, 1)                      # perto demais: mais fraca (fora de foco)
        riscos3d(C, Z, vi, p[ok], (p + vel * .013)[ok], larg, (.62, .72, .86), (alfa * (.5 + .5 * g[:, 3]) * k)[ok], .9)


def corisco(C, Z, vi, k, de, ate, sem):
    """relâmpago: caminho que se parte ao meio várias vezes, com galhos."""
    r = random.Random(sem)

    def parte(a, b, f, n):
        P = [np.array(a, float), np.array(b, float)]
        for _ in range(n):
            Q = [P[0]]
            for u, w in zip(P, P[1:]):
                d = np.linalg.norm(w - u)
                Q += [(u + w) / 2 + np.array([r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, .5)]) * d * f, w]
            P = Q
        return np.array(P)
    tr = parte(de, ate, .10, 6)
    fios = [(tr, 1.0)]
    for _ in range(7):
        i = r.randrange(6, len(tr) - 12)
        v = np.array([r.gauss(0, 1), r.gauss(0, 1), -r.uniform(.5, 1.4)])
        fios.append((parte(tr[i], tr[i] + v / np.linalg.norm(v) * r.uniform(50, 170), .13, 4), r.uniform(.25, .55)))
    for P, f in fios:
        riscos3d(C, Z, vi, P[:-1], P[1:], 2.6 * f, np.array([16, 21, 32]) * k * f, min(1, .35 + k), 1.4)


def pancada(d):
    return (math.exp(-d * 26) + .75 * math.exp(-abs(d - .13) * 34) + .30 * math.exp(-d * 6)) if 0 <= d < .7 else 0


def nevoa(C, Z, vi, p, raio, cor, alfa):
    """bolas macias de água ou poeira."""
    x, y, z = vi(p)
    for a, b, d, r, f in zip(x, y, z, vi.tam(z) * raio, np.broadcast_to(alfa, len(x))):
        if d < 1 or r < 2 or f <= 0:
            continue
        i0, i1, j0, j1 = max(0, int(a - r)), min(W, int(a + r) + 1), max(0, int(b - r)), min(H, int(b + r) + 1)
        if i0 >= i1 or j0 >= j1:
            continue
        q = ((np.arange(i0, i1) - a) / r)[None] ** 2 + ((np.arange(j0, j1) - b) / r)[:, None] ** 2
        k = (np.clip(1 - q, 0, 1) ** 2 * f * (Z[j0:j1, i0:i1] > d - .5))[..., None]
        C[j0:j1, i0:i1] = C[j0:j1, i0:i1] * (1 - k) + np.array(cor, np.float32) * k


SPRAY = np.random.default_rng(5).random((1500, 7))


def respinga(C, Z, vi, a, t):
    """água que o pneu joga para trás."""
    p, v = np.array(a["p"], float), np.array(a["vel"], float)
    g = SPRAY[:int(1500 * a["forca"])]
    vida = .75
    id_ = (t / vida + g[:, 0]) % 1 * vida
    q = lambda k: p - v * k[:, None] * .5 + np.stack([(g[:, 1] - .3) * .9 + (g[:, 2] - .3) * 7 * k, -(6 + 26 * g[:, 3]) * k, (2 + 17 * g[:, 4] ** 1.5) * k - 21 * k * k], 1)
    a0, a1 = q(id_), q(id_ + .016)
    ok = a0[:, 2] > 0
    riscos3d(C, Z, vi, a0[ok], a1[ok], .006 + .026 * g[ok, 5] ** 3, (.74, .82, .95), (.60 * (1 - id_ / vida) * (.3 + .7 * g[:, 6]))[ok], 1.1)
    nevoa(C, Z, vi, a0[ok][:150], .5 + 2.4 * id_[ok][:150] / vida, (.42, .48, .56), .11 * (1 - id_[ok][:150] / vida))


def faiscas(C, Z, vi, a):
    t = a["t"]
    if t > 1.1:
        return
    g = SPRAY[:900]
    v = np.stack([(g[:, 0] - .5) * 42, (g[:, 1] - .25) * 60, g[:, 2] ** 1.4 * 34 + 3], 1)
    for b in (0, .42):                                        # bate, quica
        k = t - b * (.8 + .4 * g[:, 4])
        ok = (k > 0) & (k < .25 + .6 * g[:, 5])
        q = lambda k: np.array(a["p"]) + np.array([4 * b, 20 * b, 0]) + v * k[:, None] * (1 - .5 * b) + np.stack([0 * k, 0 * k, -30 * k * k], 1)
        riscos3d(C, Z, vi, q(k)[ok], q(k + .02)[ok], .05, np.array([14, 5.5, 1.3]) * (1 - .6 * g[ok, 5:6]), .9, 1.3)


# ---------------------------------------------------------------- um quadro do plano, em cor linear 1080x1920
def aumenta(a, w, h, modo=Image.LANCZOS):
    return np.stack([np.asarray(Image.fromarray(a[..., k]).resize((w, h), modo)) for k in range(a.shape[2])], -1)


def linear(nome, n):
    P = Plano.de(nome)
    m = P.meta(n)
    rgba, Z, idm = P.quadro(n)
    h, w = Z.shape
    ve = m["vento"]
    if any(ve.get(k, 1) for k in ("forca", "saia", "nuvem", "neblina")):
        v = V.faz(m["cam"], m["t"] + m.get("t0", 3), quadro=n, **ve)
        lv = min(LV, w)
        S, fundo = V.marcha(v, lv, lv * h // w)
        C = V.junta(rgba, Z, S, fundo)
        perto = nd.minimum_filter(Z, 3)                       # na borda, a profundidade vem de uma amostra só: usa também a do vizinho da frente
        bo = perto < Z * .93
        if bo.any():
            C2 = V.junta(rgba, f32(perto), S, fundo)
            k = np.where(rgba[..., 3] < .995, 1.0, .5)[..., None] * bo[..., None]
            C = f32(C * (1 - k) + C2 * k)
    else:
        C = f32(rgba[..., :3])
    mov = P.anda(Z, idm, n, n + 1) if n + 1 < P.n else -P.anda(Z, idm, n, n - 1)
    C = V.borra(C, Z, f32(mov), .5, 20)
    corre = np.clip(np.hypot(mov[..., 0], mov[..., 1]) * .5 / 7, 0, 1)
    corre = nd.maximum_filter(corre, 7)
    corre = nd.gaussian_filter(corre, 3)[..., None]
    if corre.max() > .05:
        C = f32(C * (1 - corre) + nd.gaussian_filter(np.minimum(C, 60), (1.0, 1.0, 0)) * corre)
    if (w, h) != (W, H):
        C = np.minimum(C, 60)
        G = np.log2(C + .02)                                  # aumentar em escala de luz percebida: sem halo em volta das lâmpadas
        G = aumenta(G, W, H)
        G += (G - nd.gaussian_filter(G, (1.5, 1.5, 0))) * .6 * (1 - aumenta(f32(corre), W, H, Image.BILINEAR))
        C = f32(np.maximum(2 ** G - .02, 0))
        Z = f32(Z[np.arange(H) * h // H][:, np.arange(W) * w // W])
    vi, t = Vista(m["cam"]), m["t"]
    for c in m.get("corisco", []):
        k = pancada(t - c["t"])
        if k > .02:
            corisco(C, Z, vi, k, c["de"], c["ate"], c["sem"])
    if m.get("agua"):
        respinga(C, Z, vi, m["agua"], t)
    if m.get("faisca"):
        faiscas(C, Z, vi, m["faisca"])
    chove(C, Z, vi, m.get("chuva", 0), P.cena(n) + 5, SECO.get(nome, 0))
    return C, m


def revelado(nome, n, q):
    C, m = linear(nome, n)
    V.brilho(C, 1.0, .35)
    y = V.revela(C, **{**m.get("cor", {}), **COR.get(nome, {})})
    r = np.random.default_rng(900 + q)
    g = np.asarray(Image.fromarray(r.standard_normal((H // 2, W // 2)).astype(np.float32)).resize((W, H), Image.BICUBIC))
    l = y.mean(-1)
    return y + (g * .020 * (.35 + np.sqrt(l)) * (1 - l * l))[..., None]


# ---------------------------------------------------------------- letreiro de LED
def grade(linhas):
    """pontos acesos de cada linha (linhas x colunas), na letra do letreiro do ônibus."""
    f = ImageFont.truetype(FONTE + "bebas-neue/files/bebas-neue-latin-400-normal.woff2", 26)
    L = []
    for tx in linhas:
        w = int(f.getlength(tx)) + 4
        im = Image.new("L", (w * 4, 27 * 4), 0)
        g = ImageFont.truetype(FONTE + "bebas-neue/files/bebas-neue-latin-400-normal.woff2", 104)
        ImageDraw.Draw(im).text((8, -4), tx, font=g, fill=255)
        im = im.resize((int(w * 1.16), 27), Image.BOX)
        a = np.asarray(im) > 112
        c = np.where(a.any(0))[0]
        L.append(a[:, c[0]:c[-1] + 1])
    n = max(a.shape[1] for a in L)
    return [np.pad(a, ((0, 0), ((n - a.shape[1]) // 2, n - a.shape[1] - (n - a.shape[1]) // 2))) for a in L]


GRADES = {}


def letreiro(y, q, a, b, linhas, alto):
    """painel do letreiro: abre, os pontos sobem rolando, e no fim rolam para fora."""
    if not a <= q < b:
        return y
    ch = tuple(linhas)
    if ch not in GRADES:
        GRADES[ch] = grade(linhas)
    G = GRADES[ch]
    nl, nc = G[0].shape
    p = min(9, 960 // (nc + 8))
    k = q - a
    fora = liso(b - 4, b, q + 1) if b - a > 20 else 0
    quadro = np.zeros((len(G) * (nl + 1) + 3, nc + 8), bool)
    for i, g in enumerate(G):
        e = 1 - (1 - min(1, (k + 1 - i * 2) / 5)) ** 3 if k + 1 > i * 2 else 0
        d = int(round((1 - e) * nl)) if not fora else -int(round(fora * nl))
        r = np.zeros_like(g)
        if d >= 0:
            r[d:] = g[:nl - d] if d < nl else 0
        else:
            r[:d] = g[-d:]
        quadro[2 + i * (nl + 1):2 + i * (nl + 1) + nl, 4:4 + nc] = r
    h, w = quadro.shape[0] * p, quadro.shape[1] * p
    abre = min(1, (k + 1) / 3) * (1 - fora)
    yy, xx = (np.mgrid[0:p, 0:p] + .5) / p - .5
    d = np.hypot(xx, yy)
    disco, miolo = np.clip((.43 - d) * p, 0, 1), np.clip(1 - d / .34, 0, 1)
    ac = np.repeat(np.repeat(quadro, p, 0), p, 1).astype(np.float32)
    D, M_ = np.tile(disco, quadro.shape), np.tile(miolo, quadro.shape)
    pisca = 1 - .10 * (np.random.default_rng(q).random() < .25)
    luz = (ac * D)[..., None] * np.array([1.0, .56, .08]) * pisca + (ac * M_)[..., None] * np.array([.10, .26, .16]) + ((1 - ac) * D)[..., None] * np.array([.060, .036, .012])
    m = 46                                                    # moldura e brilho em volta
    T = np.zeros((h + 2 * m, w + 2 * m, 3), np.float32)
    T[m:m + h, m:m + w] = luz
    im = Image.new("L", (w + 2 * m, h + 2 * m), 0)
    ImageDraw.Draw(im).rounded_rectangle([m - 14, m - 10, m + w + 13, m + h + 9], 16, fill=255)
    al = np.asarray(im, np.float32) / 255
    som = nd.gaussian_filter(al, 16) * .55
    halo = nd.gaussian_filter(T * (T[..., :1] > .3), (13, 13, 0)) * 1.0 + nd.gaussian_filter(T * (T[..., :1] > .3), (3, 3, 0)) * .5
    hh, ww = al.shape
    if abre < 1:
        r = np.clip(np.abs(np.arange(hh) - hh / 2) < hh / 2 * abre, 0, 1).astype(np.float32)[:, None]
        al, som, T, halo = al * r, som * r, T * r[..., None], halo * r[..., None]
    x0, y0 = (W - ww) // 2, int(H * alto - hh / 2)
    c0, c1 = max(0, -x0), ww - max(0, x0 + ww - W)
    s_ = y[y0:y0 + hh, x0 + c0:x0 + c1]
    al, som, T, halo = al[:, c0:c1, None], som[:, c0:c1, None], T[:, c0:c1], halo[:, c0:c1]
    o = s_ * (1 - np.clip(som, 0, 1))
    o = o * (1 - .90 * al) + np.array([.020, .017, .015]) * .90 * al
    o = 1 - (1 - np.clip(o, 0, 1)) * (1 - np.clip(T, 0, 1)) * (1 - np.clip(halo, 0, 1) * .75)
    y[y0:y0 + hh, x0 + c0:x0 + c1] = o
    return y


# ---------------------------------------------------------------- falas e cartela do fim
def fonte(n, t):
    return ImageFont.truetype(FONTE + n, t)


OSW, OSW5 = "oswald/files/oswald-latin-600-normal.woff2", "oswald/files/oswald-latin-500-normal.woff2"
CAPAS = {}


def camada(ch, faz):
    """imagem RGBA (0..1) guardada pela chave."""
    if ch not in CAPAS:
        CAPAS[ch] = np.asarray(faz(), np.float32) / 255
    return CAPAS[ch]


def cola(y, A, k=1.0, x=None, alto=None, escala=1.0, sombra=14):
    """põe a imagem A com centro em (x, alto), 0..1, e sombra macia atrás."""
    if escala != 1:
        A = np.asarray(Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)).resize((int(A.shape[1] * escala), int(A.shape[0] * escala)), Image.LANCZOS), np.float32) / 255
    b = 3 * sombra
    A = np.pad(A, ((b, b), (b, b), (0, 0)))
    h, w = A.shape[:2]
    x0, y0 = int(W * (x or .5) - w / 2), int(H * alto - h / 2)
    a0, a1, b0, b1 = max(0, -y0), h - max(0, y0 + h - H), max(0, -x0), w - max(0, x0 + w - W)
    so = nd.gaussian_filter(A[..., 3], sombra) * .95 + nd.gaussian_filter(A[..., 3], 3) * .6
    A, so = A[a0:a1, b0:b1], np.clip(so, 0, .85)[a0:a1, b0:b1, None]
    s_ = y[y0 + a0:y0 + a1, x0 + b0:x0 + b1]
    y[y0 + a0:y0 + a1, x0 + b0:x0 + b1] = s_ * (1 - so * k) * (1 - A[..., 3:] * k) + A[..., :3] * A[..., 3:] * k
    return y


def texto(tx, f, tam, cor, esp=0, entre=1.18, borda=0):
    def faz():
        fo = fonte(f, tam)
        L = tx.split("\n")
        lw = [sum(fo.getlength(c) + esp for c in l) - esp for l in L]
        w, h = int(max(lw)) + 2 * borda + 8, int(tam * entre * len(L)) + int(tam * .4)
        im = Image.new("RGBA", (w, h), (*cor, 0))
        d = ImageDraw.Draw(im)
        for i, l in enumerate(L):
            x = (w - lw[i]) / 2
            for c in l:
                d.text((x, i * tam * entre), c, font=fo, fill=(*cor, 255), stroke_width=borda, stroke_fill=(12, 10, 9, 255))
                x += fo.getlength(c) + esp
        return im
    return camada((tx, f, tam, cor, esp, borda), faz)


def fala(y, q, a, b, tx, radio):
    if not a <= q < b:
        return y
    k = min(1, (q - a + 1) / 3) * min(1, (b - q) / 3)
    if radio:
        A = texto(tx, OSW5, 58, (255, 226, 178), .5, 1.22, 3)
        y = cola(y, A, k, None, .735)
        n = camada("antena", antena)
        return cola(y, n, k * (.55 + .45 * (q // 5 % 2)), None, .735 - A.shape[0] / H / 2 - .024)
    grito = tx.upper() == tx
    tam = 92 if grito else 64
    A = texto(tx, OSW, tam, (255, 255, 255), 1 if grito else .5, 1.2, 4)
    return cola(y, A, k, .5 + (.004 * math.sin(q * 5.1) if grito else 0), .72 + (.002 * math.sin(q * 7.7) if grito else 0), 1 + (.10 * max(0, 1 - (q - a) / 3)))


def antena():
    im = Image.new("RGBA", (360, 200), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = (255, 176, 64, 255)
    d.ellipse([164, 84, 196, 116], fill=c)
    for i, r in enumerate((44, 74, 104)):
        for g in (0, 180):
            d.arc([180 - r, 100 - r, 180 + r, 100 + r], g - 42, g + 42, fill=c, width=12)
    return im.resize((126, 70), Image.LANCZOS)


def logo():
    im = Image.open(f"{AQUI}/../../assets/interface/logo.png").convert("RGBA")
    im = im.crop(im.getbbox())
    return im.resize((900, int(im.height * 900 / im.width)), Image.LANCZOS)


def placa(tx):
    """placa azul-petróleo de ônibus, igual à faixa da logo."""
    def faz():
        f = fonte(OSW, 84)
        w, h, k = int(sum(f.getlength(c) + 4 for c in tx)) + 96, 138, 4
        im = Image.new("RGBA", (w * k, h * k), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        q = 26 * k                                            # os lados fecham para baixo
        d.polygon([(0, 0), (w * k - 1, 0), (w * k - 1 - q, h * k - 1), (q, h * k - 1)], fill=(20, 92, 98, 255))
        d.rectangle([0, 0, w * k, 9 * k], fill=(240, 160, 48, 255))
        d.polygon([(q - 2 * k, (h - 7) * k), (w * k - 1 - q + 2 * k, (h - 7) * k), (w * k - 1 - q, h * k - 1), (q, h * k - 1)], fill=(243, 236, 220, 255))
        im = im.resize((w, h), Image.LANCZOS)
        d, x = ImageDraw.Draw(im), 50
        for c in tx:
            d.text((x, 2), c, font=f, fill=(248, 244, 232, 255))
            x += f.getlength(c) + 4
        return im
    return camada(("placa", tx), faz)


def cartela(y, q):
    k = q - NOME
    if k < 0:
        return y
    e = 1 + 1.3 * max(0, 1 - (k + 1) / 5) ** 2 + .00022 * k
    y = cola(y, camada("logo", logo), min(1, (k + 1) / 3), None, .235, e, 20)
    if k < 6:
        y = y + (1 - y) * (.75, .5, .3, .16, .08, .03)[k]
    a = liso(20, 28, k)
    if a:
        y = cola(y, placa("GRÁTIS NO ROBLOX"), a, None, .772 + .012 * (1 - a))
    a = liso(32, 40, k)
    if a:
        y = cola(y, texto("sozinho ou com os amigos · até 12 jogadores", OSW5, 45, (255, 222, 160), .5, 1.2, 3), a, None, .836)
    a = liso(48, 56, k)
    if a:
        y = cola(y, texto("cinemática feita com os modelos do jogo", OSW5, 27, (226, 218, 204), .5, 1.2, 2), a * .9, None, .868, sombra=8)
    return y * min(1, (FIM - q) / 9)


def faz(q):
    a, b, nome, q0 = next(c for c in CORTES if c[0] <= q < c[1])
    y = np.zeros((H, W, 3), np.float32) if nome is None else np.clip(revelado(nome, q0 + q - a, q), 0, 1)
    for c in LETREIROS:
        y = letreiro(y, q, *c)
    for c in FALAS:
        y = fala(y, q, *c)
    if a >= INI["cartaz"]:
        y = cartela(y, q)
    return np.clip(y, 0, 1)


if __name__ == "__main__":
    A = sys.argv[1:]
    if A[0] == "folha":
        col, larg, L = int(A[2]), int(A[3]), []
        alt = larg * H // W
        F = Image.new("RGB", (col * larg, -(-len(A[4:]) // col) * alt))
        for i, q in enumerate(A[4:]):
            F.paste(Image.fromarray((faz(int(q)) * 255 + .5).astype(np.uint8)).resize((larg, alt), Image.LANCZOS), (i % col * larg, i // col * alt))
        F.save(A[1], quality=90)
    elif A[0] == "png":
        Image.fromarray((faz(int(A[1])) * 255 + .5).astype(np.uint8)).save(A[2])
    else:
        q0, q1 = int(A[1]), int(A[2])
        ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-colorspace", "bt709",
                               "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv", "-c:v", "libx264", "-preset", "fast", "-crf", "12", "-pix_fmt", "yuv420p", "-threads", "1", A[3]], stdin=subprocess.PIPE)
        for q in range(q0, q1):
            ff.stdin.write((faz(q) * 255 + .5).astype(np.uint8).tobytes())
        ff.stdin.close()
        ff.wait()
        print("PARTE", A[3], q1 - q0, flush=True)
