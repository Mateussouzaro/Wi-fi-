"""Desenhos ORIGINAIS do Hotel Blackwood (papéis de parede, carpetes, colcha). Só geometria; sem terceiros."""
import numpy as np
from base import *


def selo_folha(comp, larg, nerv=True, ang=0.0):
    """Folha seca estilizada, com nervura vazada. Quadro 2*comp."""
    T = int(comp * 2.2)
    t = Tela(T, T, 4)
    c = T / 2
    ca, sa = np.cos(ang), np.sin(ang)
    R = lambda p: np.stack([c + p[:, 0] * ca - p[:, 1] * sa, c + p[:, 0] * sa + p[:, 1] * ca], -1)
    u = np.linspace(0, 1, 60)
    w = larg / 2 * np.sin(np.pi * u ** 0.8) * (1 + 0.10 * np.abs(np.sin(9 * np.pi * u)))
    a = np.stack([(u - 0.5) * comp, w], -1)
    b = np.stack([(u[::-1] - 0.5) * comp, -w[::-1]], -1)
    t.forma(R(np.r_[a, b]))
    if nerv:
        t.traco(R(np.array([[-0.5 * comp, 0], [0.42 * comp, 0]])), max(1.1, larg * 0.07), 0.6, cor=0)
        for k in np.linspace(-0.28, 0.25, 5):
            for s in (-1, 1):
                t.traco(R(np.array([[k * comp, 0], [(k + 0.13) * comp, s * larg * 0.36]])), max(0.9, larg * 0.045), 0.5, cor=0)
    t.traco(R(np.array([[-0.5 * comp, 0], [-0.66 * comp, larg * 0.05]])), larg * 0.10, larg * 0.05)
    return t.mascara()


def papel_vinho():
    """Treliça em ogiva feita de galho espinhento, emblema em cada célula. Devolve (ouro, relevo)."""
    d, u = malha_ogiva(4, 3)
    esp = 2.6 + 1.5 * np.abs(np.sin(u * np.pi * 4.0)) ** 6
    m = np.maximum(linha(d, esp), 0)
    m = np.maximum(m, linha(np.abs(d) - 11, 1.15) * 0.75)
    W, H = N / 4, N / 3
    e = emblema(172)
    f = selo_folha(34, 13, ang=np.radians(-58))
    for i in range(4):
        for j in range(3):
            for k in (0, 1):
                cx, cy = (i + 0.5 * k) * W, (j + 0.5 * k) * H
                carimba(m, e, cx, cy + 4)
                for s in (-1, 1):  # folhas penduradas na treliça
                    ff = f if s > 0 else f[:, ::-1]
                    carimba(m, ff, cx + s * W * 0.335, cy + H * 0.205)
                    carimba(m, ff[::-1], cx + s * W * 0.335, cy - H * 0.205)
    return m


def damasco():
    """Damasco grande do saguão: volutas espelhadas, palmeta e chave. Devolve máscara."""
    W, H = 512, 1024
    t = Tela(W, H, 3)
    cx = W / 2

    def par(pts, a, b=None):
        pts = np.asarray(pts, float)
        for s in (-1, 1):
            q = pts.copy()
            q[:, 0] = cx + s * q[:, 0]
            t.traco(q, a, b)

    y0 = 470
    for k, (r, w) in enumerate(((150, 30), (128, 26), (104, 22), (78, 18))):  # palmeta central
        for a in np.linspace(8, 82, 5 - k):
            a = np.radians(a)
            p = curva((0, y0 - 40), (r * 0.25 * np.sin(a), y0 - 40 - r * 0.5), (r * 0.95 * np.sin(a), y0 - 40 - r * 0.62 * np.cos(a) - 20),
                      (r * np.sin(a) * 1.02, y0 - 40 - r * 1.25 * np.cos(a)))
            par(p, 3 + 1.2 * k, w * 0.55)
    t.traco([(cx, y0 - 20), (cx, y0 - 250)], 9, 26)
    t.disco(cx, y0 - 262, 15)
    # volutas laterais
    par(curva((10, y0 + 6), (120, y0 + 40), (215, y0 - 60), (188, y0 - 190)), 16, 9)
    par(espiral(150, y0 - 196, 40, 9, 0, 4.6 * np.pi / 1.4), 9, 6)
    par(curva((186, y0 - 140), (235, y0 - 210), (228, y0 - 300), (150, y0 - 352)), 11, 5)
    par(espiral(128, y0 - 330, 32, 7, -0.4, -5.2 * np.pi / 1.8), 7, 5)
    par(curva((12, y0 + 24), (110, y0 + 90), (205, y0 + 60), (222, y0 + 150)), 15, 9)
    par(espiral(180, y0 + 156, 42, 9, -0.1, 3.2 * np.pi), 9, 5)
    par(curva((150, y0 + 192), (120, y0 + 250), (60, y0 + 280), (4, y0 + 352)), 11, 7)
    for i, (x, y, a, c) in enumerate(((214, y0 - 98, -70, 76), (240, y0 + 66, 62, 70), (96, y0 - 398, -128, 66), (92, y0 + 292, 128, 72),
                                      (62, y0 + 118, 70, 74), (232, y0 - 262, -62, 58), (30, y0 + 210, 78, 58))):
        f = selo_folha(c, c * 0.40, ang=np.radians(a))
        h = f.shape[0]
        for s in (-1, 1):
            ff = f if s > 0 else f[:, ::-1]
            im = Image.fromarray((ff * 255).astype(np.uint8)).resize((h * 3, h * 3))
            t.im.paste(255, (int((cx + s * x - h / 2) * 3), int((y - h / 2) * 3)), im)
    m0 = t.mascara()
    e = emblema(212)
    m = np.zeros((N, N))
    for i in (0, 1):  # duas colunas; a segunda em meia queda
        g = np.roll(m0, 512 * i, 0)
        m[:, i * W:(i + 1) * W] = np.maximum(m[:, i * W:(i + 1) * W], g)
        carimba(m, e, (i + 0.5) * W, (y0 + 512 * i + 452) % N)
    return m


def raminhos():
    """Quartos: raminho com flor de cinco pétalas em meia queda + listras finas. Devolve (flor, caule, listra)."""
    T = 236
    fl, ca = Tela(T, T, 4), Tela(T, T, 4)
    c = T / 2
    ca.traco(curva((c - 10, T - 14), (c + 26, c + 50), (c - 30, c + 10), (c + 2, c - 46)), 3.6, 2.0)
    for (x, y, a, l) in ((c - 4, c + 58, 205, 46), (c + 20, c + 40, -28, 44), (c - 18, c + 8, 215, 40), (c + 6, c - 4, -40, 38), (c - 2, T - 40, -20, 36)):
        f = selo_folha(l, l * 0.42, ang=np.radians(a))
        h = f.shape[0]
        ox, oy = np.cos(np.radians(a)) * l * 0.55, np.sin(np.radians(a)) * l * 0.55
        ca.im.paste(255, (int((x + ox - h / 2) * 4), int((y + oy - h / 2) * 4)), Image.fromarray((f * 255).astype(np.uint8)).resize((h * 4, h * 4)))

    def flor(x, y, r, g):
        for k in range(5):
            a = g + k * 2 * np.pi / 5
            fl.forma([(x + r * 0.62 * np.cos(a) + r * 0.46 * np.cos(q) * (1 + 0.12 * np.cos(3 * (q - a))), y + r * 0.62 * np.sin(a) + r * 0.46 * np.sin(q) * (1 + 0.12 * np.cos(3 * (q - a)))) for q in np.linspace(0, 2 * np.pi, 40)])
        for k in range(5):
            a = g + (k + 0.5) * 2 * np.pi / 5
            fl.traco([(x + r * 0.2 * np.cos(a), y + r * 0.2 * np.sin(a)), (x + r * 0.95 * np.cos(a), y + r * 0.95 * np.sin(a))], 1.8, 1.2, cor=0)
        fl.disco(x, y, r * 0.22, cor=0)
        fl.disco(x, y, r * 0.13)

    flor(c + 2, c - 58, 33, 0.3)
    flor(c + 46, c + 14, 20, 1.0)
    flor(c - 48, c + 42, 17, 2.0)
    F, C = np.zeros((N, N)), np.zeros((N, N))
    mf, mc = fl.mascara(), ca.mascara()
    W, H = N / 4, N / 4
    for i in range(4):
        for j in range(4):
            esp = (i + j) % 2 == 1
            y = (j + 0.5 * (i % 2) + 0.25) * H
            for M, s in ((F, mf), (C, mc)):
                carimba(M, (s[:, ::-1] if esp else s), (i + 0.5) * W, y)
    x = np.arange(N) + 0.5
    d = np.abs((x + W / 2) % W - W / 2)
    ls = np.maximum(1 - nivel(np.abs(d - 7), 0.7, 1.9), 0.8 * (1 - nivel(d, 0.5, 1.6)))
    return F, C, np.repeat(ls[None, :], N, 0)


def listras():
    """Escritório: listras largas e finas com chavinha. Devolve (listra_larga, fio, chave)."""
    x = np.arange(N) + 0.5
    P = N / 5
    u = x % P
    larga = nivel(u, P * 0.18, P * 0.18 + 2) * (1 - nivel(u, P * 0.62, P * 0.62 + 2))
    fio = sum(1 - nivel(np.abs(u - P * q), 0.8, 2.0) for q in (0.12, 0.68, 0.80, 0.90))
    ch = np.zeros((N, N))
    e = emblema(92)
    for i in range(5):
        for j in range(8):
            carimba(ch, e, (i + 0.40) * P, (j + 0.5 * (i % 2) + 0.25) * N / 8)
    return np.repeat(larga[None], N, 0), np.repeat(np.clip(fio, 0, 1)[None], N, 0), ch


def carpete():
    """Carpete do corredor: folhas grandes em redemoinho e chaves. Devolve (folha, chave, miudo)."""
    F, K, D = np.zeros((N, N)), np.zeros((N, N)), np.zeros((N, N))
    e = emblema(208)
    for i in range(2):
        for j in range(2):
            for k in (0, 1):
                cx, cy = (i + 0.5 * k + 0.25) * 512, (j + 0.5 * k + 0.25) * 512
                carimba(K, e if k == 0 else e[::-1], cx, cy)
                for q in range(8):
                    a = q * np.pi / 4 + 0.39
                    f = selo_folha(104, 38, ang=a + 0.62)
                    carimba(F, f, cx + 150 * np.cos(a), cy + 150 * np.sin(a))
                for q in range(16):
                    a = q * np.pi / 8
                    s = Tela(26, 26, 4)
                    s.disco(13, 13, 5.2 if q % 2 else 7.6)
                    carimba(D, s.mascara(), cx + 214 * np.cos(a), cy + 214 * np.sin(a))
    return F, K, D


def tecido_pontos(m, k):
    """Quantiza a máscara em 'fios' de k px (aparência de tecido de tear)."""
    n = m.shape[0] // k
    a = m[:n * k, :n * k].reshape(n, k, n, k).mean((1, 3))
    a = (a > 0.5).astype(float) * 0.8 + 0.2 * a
    return np.repeat(np.repeat(a, k, 0), k, 1)
