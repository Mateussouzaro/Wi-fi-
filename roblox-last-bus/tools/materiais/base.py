"""Ferramentas comuns da biblioteca de materiais do LAST BUS (copiada do FACELESS) (numpy, tudo ladrilhável).

Convenções: imagens float 0..1 em (linha, coluna[, canal]); linha cresce para baixo; mapa normal OpenGL (verde = para cima).
Uso: importado por gerar.py. As fontes CC0 ficam FORA do git (ver docs/LICENCAS.md); aqui só entra o resultado.
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd

N = 1024
FONTES = os.environ.get("LASTBUS_FONTES", os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/materiais/fontes")))
SAIDA = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/materiais/tex"))


def hexa(h):
    """'#RRGGBB' -> vetor 0..1."""
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def ruido(seed, beta=2.0, lo=1, hi=512, ax=1.0, ay=1.0, n=N):
    """Ruído fractal periódico 0..1 (espectro 1/f^beta entre lo e hi ciclos por ladrilho). ax/ay > 1 estica no eixo."""
    r = np.random.default_rng(seed)
    fy = np.fft.fftfreq(n, 1 / n)[:, None] * ay
    fx = np.fft.rfftfreq(n, 1 / n)[None, :] * ax
    f = np.hypot(fx, fy)
    amp = np.where((f >= lo) & (f <= hi), 1 / np.maximum(f, 1e-6) ** (beta / 2 + 0.5), 0)
    esp = amp * np.exp(2j * np.pi * r.random(amp.shape))
    x = np.fft.irfft2(esp, s=(n, n))
    a, b = np.percentile(x, (0.5, 99.5))
    return np.clip((x - a) / (b - a + 1e-12), 0, 1)


def nivel(x, a, b):
    """Rampa suave de 0 (em a) a 1 (em b); aceita a > b."""
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mist(a, b, m):
    """Mistura a -> b pela máscara m (2D), com a e b em cor ou cinza."""
    m = np.asarray(m, float)
    if max(np.ndim(a), np.ndim(b)) >= 3 and m.ndim == 2:
        m = m[..., None]
    return a * (1 - m) + b * m


def lum(c):
    return c @ np.array([0.299, 0.587, 0.114]) if c.ndim == 3 else c


def desfoca(x, s):
    if x.ndim == 3:
        return np.stack([nd.gaussian_filter(x[..., i], s, mode="wrap") for i in range(x.shape[2])], -1)
    return nd.gaussian_filter(x, s, mode="wrap")


def carrega(nome, mapa="Color", n=N, cinza=None):
    """Mapa de uma fonte CC0. cinza=True força um canal."""
    d = os.path.join(FONTES, nome)
    f = [x for x in os.listdir(d) if x.startswith(mapa + ".")]
    if not f:
        raise FileNotFoundError(f"{nome}/{mapa}")
    im = Image.open(os.path.join(d, f[0]))
    a = np.asarray(im)
    a = a.astype(float) / (65535 if a.dtype in (np.uint16, np.int32) else 255)
    if a.ndim == 3:
        a = a[..., :3] if a.shape[2] >= 3 else a[..., 0]
    um = cinza if cinza is not None else mapa in ("Roughness", "Displacement", "AmbientOcclusion", "Opacity", "Metalness")
    if um and a.ndim == 3:
        a = a[..., 0]
    if not um and a.ndim == 2:
        a = np.repeat(a[..., None], 3, -1)
    if a.shape[0] != n or a.shape[1] != n:
        c = [Image.fromarray((np.clip(a[..., i] if a.ndim == 3 else a, 0, 1) * 65535).astype(np.uint16)).resize((n, n), Image.BICUBIC)
             for i in range(3 if a.ndim == 3 else 1)]
        a = np.stack([np.asarray(x, float) / 65535 for x in c], -1) if a.ndim == 3 else np.asarray(c[0], float) / 65535
    return a


def tinge(c, alvo, gama=1.0, sat=0.0):
    """Recolore mantendo o claro-escuro da foto: alvo x (lum/média)^gama. sat conserva parte da cor original."""
    l = lum(c)
    k = (l / max(l.mean(), 1e-6)) ** gama
    out = np.asarray(alvo)[None, None, :] * k[..., None]
    if sat and c.ndim == 3:
        out = out + sat * (c - l[..., None])
    return np.clip(out, 0, 1)


def normal_altura(h, forca=1.0):
    """Mapa normal (vetores) de uma altura 0..1. forca = inclinação por unidade de altura em pixels."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * forca
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * forca
    v = np.stack([-dx, dy, np.ones_like(h)], -1)
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def vetor(img):
    v = img * 2 - 1
    v[..., 2] = np.maximum(v[..., 2], 0.05)
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def soma_normal(a, b, k=1.0):
    """Combina dois mapas normais (whiteout). k = força do segundo."""
    v = np.stack([a[..., 0] + b[..., 0] * k, a[..., 1] + b[..., 1] * k, a[..., 2] * (b[..., 2] if k > 0.5 else 1)], -1)
    v[..., 2] = np.maximum(v[..., 2], 0.05)
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def forca_normal(v, k):
    w = v.copy()
    w[..., :2] *= k
    return w / np.linalg.norm(w, axis=-1, keepdims=True)


def gira90(img, normal=False):
    """Gira a textura 90 graus (veio horizontal -> vertical); corrige os vetores quando é normal."""
    r = np.rot90(img, 1).copy()
    if normal:  # rotação anti-horária: (x, y) -> (-y, x)
        x, y = r[..., 0].copy(), r[..., 1].copy()
        r[..., 0], r[..., 1] = -y, x
    return r


def u8(a):
    return (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)


def grava(caminho, a, lado=None):
    im = Image.fromarray(u8(a))
    if lado and lado != im.size[0]:
        im = im.resize((lado, round(lado * im.size[1] / im.size[0])), Image.LANCZOS)
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    im.save(caminho, optimize=True)


# ---------------------------------------------------------------- desenho vetorial -> carimbo
class Tela:
    """Desenho em alta resolução com traços de espessura variável; devolve máscara 0..1 suavizada."""

    def __init__(self, w, h, ss=3):
        from PIL import ImageDraw
        self.w, self.h, self.ss = w, h, ss
        self.im = Image.new("L", (w * ss, h * ss), 0)
        self.d = ImageDraw.Draw(self.im)

    def traco(self, pts, e0, e1=None, cor=255):
        """Polilinha (px) com espessura de e0 a e1."""
        e1 = e0 if e1 is None else e1
        p = np.asarray(pts, float) * self.ss
        seg = np.hypot(*np.diff(p, axis=0).T)
        s = np.r_[0, np.cumsum(seg)]
        if s[-1] < 1e-6:
            return
        k = max(2, int(s[-1] / max(1.0, min(e0, max(e1, 0.5)) * self.ss * 0.18)))
        t = np.linspace(0, s[-1], k)
        xs, ys = np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1])
        r = np.linspace(e0, e1, k) * self.ss / 2
        for x, y, q in zip(xs, ys, r):
            self.d.ellipse((x - q, y - q, x + q, y + q), fill=cor)

    def forma(self, pts, cor=255):
        self.d.polygon([tuple(q) for q in np.asarray(pts, float) * self.ss], fill=cor)

    def disco(self, x, y, r, cor=255):
        s = self.ss
        self.d.ellipse(((x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s), fill=cor)

    def mascara(self):
        return np.asarray(self.im.resize((self.w, self.h), Image.LANCZOS), float) / 255


def carimba(tela, selo, cx, cy, modo="max"):
    """Aplica o selo centrado em (cx, cy) com volta nas bordas (mantém o ladrilho)."""
    H, W = tela.shape
    h, w = selo.shape
    x0, y0 = int(round(cx - w / 2)), int(round(cy - h / 2))
    iy = (np.arange(h) + y0) % H
    ix = (np.arange(w) + x0) % W
    g = np.ix_(iy, ix)
    tela[g] = np.maximum(tela[g], selo) if modo == "max" else np.clip(tela[g] + selo, 0, 1)


def curva(p0, p1, p2, p3, n=40):
    """Bezier cúbica."""
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2, p3 = map(lambda q: np.asarray(q, float), (p0, p1, p2, p3))
    return (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t ** 2 * p2 + t ** 3 * p3


def espiral(cx, cy, r0, r1, a0, a1, n=60):
    a = np.linspace(a0, a1, n)
    r = np.linspace(r0, r1, n)
    return np.stack([cx + r * np.cos(a), cy + r * np.sin(a)], -1)


def emblema(alt):
    """Emblema original do LAST BUS (copiada do FACELESS): árvore sem folhas cujo tronco é uma chave antiga. Máscara alt x alt."""
    t = Tela(alt, alt, 4)
    A = alt
    X = lambda x: A * (0.5 + 0.92 * x)
    Y = lambda y: A * (0.96 - 0.86 * y)
    P = lambda *q: [(X(a), Y(b)) for a, b in q]
    t.traco(P((0, 0.02), (0, 0.60)), A * 0.050, A * 0.040)  # haste
    for s in (-1, 1):  # palhetas da chave (dos dois lados) e raízes
        for y0, y1, larg in ((0.035, 0.085, 0.15), (0.115, 0.145, 0.10), (0.175, 0.225, 0.15)):
            t.forma(P((0, y0), (s * larg, y0), (s * larg, y1), (0, y1)))
        t.traco(curva(P((0, 0.02))[0], P((s * 0.08, -0.01))[0], P((s * 0.16, 0.00))[0], P((s * 0.21, -0.02))[0]), A * 0.022, A * 0.004)
    for y, r in ((0.29, 0.042), (0.325, 0.055), (0.36, 0.042), (0.575, 0.05)):  # anéis
        t.traco(P((-r, y), (r, y)), A * 0.026)
    a = np.linspace(0, 2 * np.pi, 80)  # argola da chave = olho da árvore
    t.traco([(X(0.082 * np.cos(q)), Y(0.665 + 0.082 * np.sin(q))) for q in a], A * 0.030)
    r = np.random.default_rng(7)

    def galho(x, y, ang, comp, esp, nivel_):
        n = 9
        pts = [(x, y)]
        dob = r.uniform(-0.05, 0.05)
        for i in range(n):
            ang += dob + r.uniform(-0.10, 0.10) + 0.035 * np.sign(ang - np.pi / 2) * -1
            x += comp / n * np.cos(ang)
            y += comp / n * np.sin(ang)
            pts.append((x, y))
        for s in (-1, 1):
            t.traco([(X(s * u), Y(v)) for u, v in pts], A * esp, A * esp * 0.35)
        if nivel_ > 0:
            for i in ((3, 5, 7) if nivel_ == 2 else (4, 7)):
                for lado in ((1, -1) if nivel_ == 2 else ((1,) if i == 4 else (-1,))):
                    galho(*pts[i], ang + lado * r.uniform(0.45, 0.8), comp * r.uniform(0.40, 0.58), esp * 0.55, nivel_ - 1)

    for ang, comp, y0, x0 in ((80, 0.24, 0.745, 0.012), (57, 0.30, 0.73, 0.05), (33, 0.33, 0.69, 0.078), (10, 0.31, 0.635, 0.075), (-12, 0.24, 0.585, 0.03)):
        galho(x0, y0, np.radians(ang), comp, 0.024, 2)
    return np.clip(t.mascara(), 0, 1)


def malha_ogiva(nx, ny, n=N, fase=(0, 0)):
    """Distância (px) à treliça em ogiva (meia queda), com nx x ny células por ladrilho, e a coordenada ao longo da linha."""
    W, H = n / nx, n / ny
    y, x = np.mgrid[0:n, 0:n].astype(float)
    x = (x + 0.5 - fase[0] + W / 2) % W - W / 2
    y = (y + 0.5 - fase[1] + H / 2) % H - H / 2
    u = np.abs(2 * y / H)
    g = 0.5 * (1 + np.cos(np.pi * u))
    dgdy = -0.5 * np.pi * np.sin(np.pi * u) * 2 / H
    d = (np.abs(x) - W / 2 * g) / np.sqrt(1 + (W / 2 * dgdy) ** 2)
    return d, u


def linha(d, meia, suave=1.2):
    """Máscara de linha com meia espessura dada, a partir da distância com sinal."""
    return 1 - nivel(np.abs(d), meia - suave / 2, meia + suave / 2)
