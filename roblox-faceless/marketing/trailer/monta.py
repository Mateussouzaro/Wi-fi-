# monta.py [h] [q0 q1 | folha n] : junta passes, letreiros e som. Saída: trailer_vertical.mp4 / trailer_horizontal.mp4
import sys, os, subprocess, math
H = os.environ.get("ESTUDIO", "/tmp/estudio") + "/trailer"; sys.path[:0] = [H + "/pylib", H]
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from edl import *
A = sys.argv[1:]; HZ = "h" in A; A = [a for a in A if a != "h"]; cv2.setNumThreads(2)
W, HH = (1920, 1080) if HZ else (1080, 1920); P = H + ("/passes_h" if HZ else "/passes"); SOBRA = 1.07
L = np.load(H + "/lut.npz"); LX, LY = np.log2(L["x"]), L["y"][:, 0]; LUT = np.interp(np.linspace(-14, 8, 8192), LX, LY).astype(np.float32)
CACHE = {}
RETOQUE = {"jantar": [(914, 931, 214, 256, 0, -46)]}  # mancha preta no canto da toalha


def still(n):
    if n not in CACHE:
        if len(CACHE) > 3: CACHE.pop(next(iter(CACHE)))
        z = np.load(P + "/" + n + ".npz"); d = {k: z[k].astype(np.float32) for k in z.files}; g = [k for k in d if k not in ("tudo", "z", "fov")]
        for y0, y1, x0, x1, dy, dx in RETOQUE.get(n, []) if not HZ else []:  # cópia suave da toalha ao lado
            m = np.zeros(d["tudo"].shape[:2], np.float32); m[y0:y1, x0:x1] = 1; m = cv2.GaussianBlur(m, (0, 0), 1.6)[..., None]
            for k in ["tudo"] + g: d[k] = d[k] * (1 - m) + np.roll(d[k], (dy, dx), (0, 1)) * m
        d["resto"] = np.maximum(d["tudo"] - sum(d[k] for k in g), 0); d["grupos"] = g; CACHE[n] = d
    return CACHE[n]


DIS = None


def meio(a, b, k):
    """quadro entre dois vizinhos: cada ponto anda metade do caminho (fluxo óptico nos dois sentidos)."""
    global DIS
    if DIS is None: DIS = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); DIS.setFinestScale(1)
    tom = lambda x: (np.clip((x[..., :3] @ np.float32([.3, .6, .1]) * 1.6 + (x[..., 3] * .25 if x.shape[2] > 3 else 0)) ** .45, 0, 1) * 255).astype(np.uint8)
    ga, gb = tom(a), tom(b); fab, fba = DIS.calc(ga, gb, None), DIS.calc(gb, ga, None); h, w = ga.shape; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    pa = cv2.remap(a, xx - k * fab[..., 0], yy - k * fab[..., 1], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); pb = cv2.remap(b, xx - (1 - k) * fba[..., 0], yy - (1 - k) * fba[..., 1], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    return pa * (1 - k) + pb * k


def quadro(n, q):
    d = P + "/" + n; ks = sorted(int(f[:3]) for f in os.listdir(d) if f.endswith(".npy")) if os.path.isdir(d) else []
    if not ks: return None
    le = lambda k: np.load(d + "/%03d.npy" % k).astype(np.float32); m = [k for k in ks if k <= q]; r = [k for k in ks if k > q]
    if m and m[-1] == q: return le(q)
    if m and r and r[0] - m[-1] <= 3: return meio(le(m[-1]), le(r[0]), (q - m[-1]) / (r[0] - m[-1]))
    return le(m[-1] if m else ks[0])


def luzes(n, **w):
    d = still(n); o = d["resto"] * w.get("resto", 1.0)
    for g in d["grupos"]:
        k = w.get(g, 1.0)
        if np.ndim(k) or k > 1e-4: o = o + d[g] * k
    return o


def sobre(bg, lay, k=1.0):
    """Monstro (cor já multiplicada pelo alfa) por cima do fundo."""
    if lay is None: return bg, None
    l = cv2.resize(lay, (bg.shape[1], bg.shape[0]), interpolation=cv2.INTER_CUBIC); a = np.clip(l[..., 3:4], 0, 1); return bg * (1 - a) + np.maximum(l[..., :3], 0) * k, a[..., 0]


def tapa(y, furo, pesos):
    """buraco atrás do que está na frente: recebe a cor do fundo em volta, macia (pirâmide), sem copiar listras."""
    h, w = furo.shape; c = np.clip(cv2.resize(y, (w, h), interpolation=cv2.INTER_AREA), 0, 4); pir = [(c * pesos[..., None], pesos)]
    while min(pir[-1][1].shape) > 6: pir.append((cv2.pyrDown(pir[-1][0]), cv2.pyrDown(pir[-1][1])))
    a = pir[-1][0] / np.maximum(pir[-1][1], 1e-4)[..., None]
    for cp, pp in pir[-2::-1]: up = cv2.resize(a, (pp.shape[1], pp.shape[0]), interpolation=cv2.INTER_LINEAR); k = np.clip(pp * 1.5, 0, 1)[..., None]; a = up * (1 - k) + cp / np.maximum(pp, 1e-4)[..., None] * k
    m = cv2.GaussianBlur(cv2.dilate(furo.astype(np.float32), np.ones((3, 3), np.uint8)), (0, 0), 1.0); m = cv2.resize(np.maximum(m, furo.astype(np.float32)), (y.shape[1], y.shape[0]))[..., None]; return y * (1 - m) + cv2.resize(a.astype(np.float32), (y.shape[1], y.shape[0])) * m


def camera(im, z=None, fov=62, t=0.0, avanca=0.0, mao=(.05, .22), zoom=1.0, lado=0.0, dy=0.0, folga=SOBRA, fase=0.0):
    """Reprojeta com profundidade: avanca/lado em studs, mao = (balanço em studs, em graus)."""
    h, w = im.shape[:2]; f = (h / 2) / math.tan(math.radians(fov) / 2)  # foco em pixels da imagem guardada (já com folga)
    fo = f * folga * (HH / h) * zoom / 1.0; yy, xx = np.mgrid[0:HH, 0:W].astype(np.float32); X, Y = (xx - W / 2 + .5) / fo, (yy - HH / 2 + .5) / fo; b = t * 2 * math.pi + fase
    s1, s2 = mao; rx, ry, rz = [math.radians(s2) * (math.sin(b * p + q) + .5 * math.sin(b * p * 2.3 + q * 3)) for p, q in ((.43, 0), (.37, 2), (.29, 4))]; X, Y = X * math.cos(rz * .7) - Y * math.sin(rz * .7) + ry, X * math.sin(rz * .7) + Y * math.cos(rz * .7) + rx
    tx, ty = lado + s1 * (math.sin(b * .31 + 1) + .4 * math.sin(b * .83)), dy + s1 * (math.sin(b * .47 + 3) + .4 * math.sin(b * 1.1)); cx, cy = w / 2 - .5, h / 2 - .5; u, v = X * f + cx, Y * f + cy
    if z is not None and (avanca or s1 or lado or dy):
        # cada ponto da imagem guardada vai para o lugar dele na câmera nova (o mais perto ganha); os buracos copiam o fundo ao lado
        z = np.clip(z, .5, 400); e = .5; gw, gh = int(W * e), int(HH * e); zm = float(np.percentile(z, .2)); dens = int(np.clip(np.ceil(1.25 * fo / f * zm / max(zm - avanca, .3)), 1, 3)); zs = np.repeat(np.repeat(z, dens, 0), dens, 1) if dens > 1 else z  # objeto que cresce na tela precisa de mais pontos
        vv, uu = np.mgrid[0:h * dens, 0:w * dens].astype(np.float32); vv, uu = (vv + .5) / dens - .5, (uu + .5) / dens - .5; z = zs; Zn = np.maximum(z - avanca, .3); xs, ys = ((uu - cx) / f * z - tx) / Zn, ((vv - cy) / f * z - ty) / Zn
        c_, s_ = math.cos(rz * .7), math.sin(rz * .7); xs, ys = xs - ry, ys - rx; xo, yo = xs * c_ + ys * s_, -xs * s_ + ys * c_; iu, iv = np.rint((xo * fo + W / 2 - .5) * e).astype(np.int32), np.rint((yo * fo + HH / 2 - .5) * e).astype(np.int32)
        ok = (iu >= 0) & (iu < gw) & (iv >= 0) & (iv < gh); ii, zz = (iv * gw + iu)[ok], Zn[ok]; o = np.argsort(-zz, kind="stable"); D = np.full(gw * gh, 1e4, np.float32); D[ii[o]] = zz[o]; D = D.reshape(gh, gw); k3 = np.ones((3, 3), np.uint8); k5 = np.ones((5, 5), np.uint8)
        for k_ in (k3, k5): ab = cv2.dilate(cv2.erode(D, k_), k_); D = np.where(D > ab * 1.06, ab, D)  # fresta de 1 ou 2 pontos no que está na frente: fecha
        furo = D > 9e3; furo = cv2.dilate(furo.astype(np.uint8), k3) > 0; D0 = np.where(furo, 0, D); U, V_ = np.mgrid[0:gh, 0:gw][::-1].astype(np.float32)
        pesos = None
        if furo.any(): mx = cv2.dilate(D0, np.ones((61, 61), np.uint8)); pesos = (~furo & (D0 > mx * .72)).astype(np.float32); D = np.where(furo, mx, D)
        Dz = cv2.resize(D.astype(np.float32), (W, HH), interpolation=cv2.INTER_NEAREST); du = cv2.resize(U - np.mgrid[0:gh, 0:gw][1], (W, HH), interpolation=cv2.INTER_NEAREST) / e; dv = cv2.resize(V_ - np.mgrid[0:gh, 0:gw][0], (W, HH), interpolation=cv2.INTER_NEAREST) / e
        Xo, Yo = (xx + du - W / 2 + .5) / fo, (yy + dv - HH / 2 + .5) / fo; X, Y = Xo * c_ - Yo * s_ + ry, Xo * s_ + Yo * c_ + rx; Zs = Dz + avanca; u, v = (X * Dz + tx) / Zs * f + cx, (Y * Dz + ty) / Zs * f + cy
        y = cv2.remap(im, u.astype(np.float32), v.astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
        return y if pesos is None else tapa(y, furo, pesos)
    return cv2.remap(im, u.astype(np.float32), v.astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)


def tremor(im, q, forca, zoom=1.03, borra=0.0):
    """Quadro inteiro já rendido: aumenta para a tela, treme e, correndo, borra do centro para fora."""
    h, w = im.shape[:2]; r = np.random.default_rng(q + 7); a = forca * r.uniform(-1, 1, 3); M = cv2.getRotationMatrix2D((w / 2, h / 2), a[2] * .12, HH / h * zoom); M[:, 2] += (W / 2 - w / 2 + a[0], HH / 2 - h / 2 + a[1])
    o = cv2.warpAffine(im, M, (W, HH), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
    if borra:
        c = np.zeros_like(o)
        for k in np.linspace(-borra, borra, 7): c += cv2.warpAffine(o, cv2.getRotationMatrix2D((W / 2, HH * .42), 0, 1 + k), (W, HH), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
        yy, xx = np.mgrid[0:HH, 0:W].astype(np.float32); m = np.clip(np.hypot((xx - W / 2) / W, (yy - HH * .42) / HH) * 2.2 - .25, 0, 1)[..., None]; o = o * (1 - m) + c / 7 * m
    return o


yy, xx = np.mgrid[0:HH, 0:W].astype(np.float32); VIN = (1 - .50 * np.clip(((xx / W - .5) * 1.5) ** 2 + ((yy / HH - .5) * 1.5) ** 2, 0, 1) ** 1.2)[..., None]


def revela(lin, q, expo=1.0, brilho=.10, satur=1.0, grao=.030, verm=0.0):
    lin = np.maximum(lin, 0) * expo; p = cv2.resize(np.minimum(lin, 24), (W // 4, HH // 4), interpolation=cv2.INTER_AREA); hi = np.maximum(p - .55, 0); g = cv2.GaussianBlur(hi, (0, 0), 5) * .6 + cv2.GaussianBlur(hi, (0, 0), 18) * .4 + cv2.GaussianBlur(hi, (0, 0), 50) * .22
    lin = lin + cv2.resize(g, (W, HH), interpolation=cv2.INTER_LINEAR) * brilho; lin = lin * VIN; x = np.log2(np.maximum(lin, 2.0 ** -14)); y = LUT[np.clip((x + 14) / 22 * 8191, 0, 8191).astype(np.int32)]
    l = y @ np.array([.2126, .7152, .0722], np.float32); y = l[..., None] + (y - l[..., None]) * satur; s_ = (1 - l[..., None]) ** 3; y = y + s_ * np.array([-.004, .004, .010], np.float32) * np.minimum(1, l[..., None] * 12)
    n = cv2.GaussianBlur(y, (0, 0), 1.3); y = y + (y - n) * .55; r = np.random.default_rng(1000 + q); gr = cv2.GaussianBlur(r.standard_normal((HH // 2, W // 2)).astype(np.float32), (0, 0), .7); gr = cv2.resize(gr, (W, HH), interpolation=cv2.INTER_CUBIC); y = y + gr[..., None] * grao * ((.35 + np.sqrt(np.clip(l, 0, 1))) * (1 - np.clip(l, 0, 1) ** 2))[..., None] * 1.3
    if verm: y = y * (1 - verm) + verm * np.stack([l * 1.25 + .05, l * .12, l * .10], -1)
    return np.clip(y, 0, 1)


# ---------- letreiros ----------
def fonte(p, t): return ImageFont.truetype(H + "/fonte/" + p, t)
BOD = "bodoni-moda-latin-700-normal.ttf"; LETRAS = {}


def texto(linhas, chave, larg=None):
    """Cada linha: (texto, tamanho, espaço entre letras, cor, distância até a próxima). Devolve alfa e cor com sombra macia."""
    if chave in LETRAS: return LETRAS[chave]
    im = Image.new("L", (W, HH), 0); d = ImageDraw.Draw(im); y = 0; hs = sum(t + g for _, t, _, _, g in linhas); y = (HH - hs) // 2; cor = np.zeros((HH, W, 3), np.float32)
    for tx, tam, esp, c, g in linhas:
        f = fonte(BOD, tam); wd = [f.getlength(ch) + esp for ch in tx]; x = (W - sum(wd) + esp) / 2; assert x > W * .04, (tx, x)
        for ch, k in zip(tx, wd): d.text((x, y), ch, font=f, fill=255); x += k
        cor[max(0, y - 10):y + tam + g // 2 + 20] = c; y += tam + g
    a = np.asarray(im, np.float32) / 255; som = cv2.GaussianBlur(a, (0, 0), 16) * 1.7 + cv2.GaussianBlur(a, (0, 0), 5) * .7; LETRAS[chave] = (a, np.clip(som, 0, .78), cor); return LETRAS[chave]


OSSO = (.93, .90, .82)
def letreiro(y, linhas, chave, q, a, b, alto=.66, ent=8, sai=6, treme=True):
    """Aparece em [a, b): sobe da sombra, respira e some."""
    if not a <= q < b: return y
    k = min(1, (q - a + 1) / ent) * min(1, (b - q) / sai); r = np.random.default_rng(q // 2 + 50); k *= 1 - (.10 * r.random() if treme else 0); al, so, cor = texto(linhas, chave); z = 1 + .03 * (q - a) / (b - a)
    M = cv2.getRotationMatrix2D((W / 2, HH / 2), 0, z); M[1, 2] += (alto - .5) * HH; f = lambda m: cv2.warpAffine(m, M, (W, HH), flags=cv2.INTER_LINEAR); bl = max(0, 1 - (q - a) / ent) * 9; al, so = f(al), f(so)
    if bl > .4: al = cv2.GaussianBlur(al, (0, 0), bl)
    return y * (1 - so[..., None] * k) * (1 - al[..., None] * k) + np.array(OSSO, np.float32) * al[..., None] * k


def pisca(q, s, a=.55, b=1.0): r = np.random.default_rng(s * 1000 + q // 2); return a + (b - a) * r.random()
def raio(q, q0):
    """relâmpago: dois clarões e o rescaldo."""
    k = q - q0; return 0 if k < 0 else (1.0, .9, .25, .12, .8, 1.0, .6, .38, .24, .15, .09, .05)[k] if k < 12 else 0
def lisa(a, b, x): x = min(1, max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x)
PRETO = np.zeros((HH, W, 3), np.float32)
AL = lambda v: .80 if HZ else v  # altura do letreiro: no vertical fica acima dos botões do TikTok e do Reels
LOGO_IM = None


def fim(q):
    """cartela: nome, quantos jogam, onde."""
    global LOGO_IM
    k = q - LOGO
    if LOGO_IM is None:
        l = np.asarray(Image.open(H + "/../lugar/logo_v.png").convert("RGB"), np.float32) / 255; l = np.clip((l - .06) / .94, 0, 1); lw = int(W * (.62 if HZ else .94)); l = cv2.resize(l, (lw, int(l.shape[0] * lw / l.shape[1])), interpolation=cv2.INTER_AREA); LOGO_IM = np.zeros((HH, W, 3), np.float32); y0 = int(HH * (.40 if HZ else .42) - l.shape[0] / 2); x0 = (W - lw) // 2; LOGO_IM[y0:y0 + l.shape[0], x0:x0 + lw] = l
    r = np.random.default_rng(q); a = 1.0 if k in (0, 1, 2) else (.15 if k in (3, 4) else (.9 if k in (5, 6) else (.35 if k == 7 else 1))); a *= 1 - .06 * r.random(); a *= min(1, (FIM - q) / 14)
    M = cv2.getRotationMatrix2D((W / 2, HH * .42), 0, 1 + .035 * k / 120); l = cv2.warpAffine(LOGO_IM, M, (W, HH), flags=cv2.INTER_LINEAR); 
    if k < 8 or 78 <= k < 82:  # rasgo de interferência
        for _ in range(9): y0 = int(r.uniform(.33, .50) * HH); h_ = int(r.uniform(4, 40)); l[y0:y0 + h_] = np.roll(l[y0:y0 + h_], int(r.uniform(-70, 70)), 1)
    g = cv2.GaussianBlur(cv2.resize(l, (W // 4, HH // 4)), (0, 0), 14); y = l + cv2.resize(g, (W, HH)) * .35; n = cv2.resize(cv2.GaussianBlur(np.random.default_rng(5).standard_normal((HH // 8 + 40, W // 8 + 40)).astype(np.float32), (0, 0), 9), (W + 320, HH + 320)); n = n[int(k * 1.1):int(k * 1.1) + HH, int(k * .7):int(k * .7) + W] * 6
    y = (y + np.clip(n + .35, 0, 1)[..., None] * np.array([.030, .022, .020]) * VIN) * a; gr = r.standard_normal((HH // 2, W // 2)).astype(np.float32); y = y + cv2.resize(gr, (W, HH))[..., None] * .012 * a
    t1 = [("1 a 4 jogadores", 62, 3, OSSO, 22)]; t2 = [("Jogue de graça no Roblox", 58, 1, OSSO, 18), ("Link na descrição", 50, 1, OSSO, 0)]; t3 = [("Cinemática feita com os modelos do jogo", 28, 1, OSSO, 0)]
    y = letreiro(y, t1, "f1", q, LOGO + 22, FIM + 6, .60 if HZ else .545, treme=False); y = letreiro(y, t2, "f2", q, LOGO + 36, FIM + 6, .74 if HZ else .625, treme=False); y = letreiro(y, t3, "f3", q, LOGO + 48, FIM + 6, .90 if HZ else .74, treme=False)
    return np.clip(y, 0, 1)


def faz(q):
    t = q / FPS
    if q < GANCHO[-1][1]:
        im = next(i for a, b, i in GANCHO if a <= q < b); a = next(a for a, b, i in GANCHO if a <= q < b)
        if im is None: y = revela(camera(luzes("corredor0", lamp=.012, lant=0, resto=.05), None, 62, t, mao=(0, .3)), q) if q < 69 else PRETO.copy()
        else:
            k = pisca(q, 1, .72) if im != "corredor0" else (1 if q % 9 else .5); k = .35 if q == a else k; d = still(im); y = revela(camera(luzes(im, lamp=k, lant=1.0 if q > a else .3), d["z"], float(d["fov"]), t, avanca=(.05 if im != "corredor3" else .12) * (q - a), mao=(.06, .35 if im != "corredor3" else 1.1)), q, 1.15)
        y = letreiro(y, [("ELE NÃO TEM", 96, 8, OSSO, 12), ("ROSTO.", 96, 8, OSSO, 0)], "sem", q, 2, 52, AL(.66), 5, 3); return letreiro(y, [("MAS JÁ", 96, 8, OSSO, 12), ("VIU VOCÊ.", 96, 8, OSSO, 0)], "viu", q, 57, GANCHO[-1][1] - 1, AL(.66), 2, 4)
    if q < SAGUAO[1]:
        k = q - SAGUAO[0]; n = "saguao1" if RAIO2 - 1 <= q else "saguao0"; r = max(raio(q, RAIO1) * .75, raio(q, RAIO2)); lm = pisca(q, 2, .85) * (1 if q < RAIO2 + 12 else .8); d = still(n); vis = 1.0 if q >= RAIO2 else 0
        rl = d["raio"] * (r * .70 + .015); rl = rl / (1 + rl.max(-1, keepdims=True) / .16) * np.array([.50, .74, 1.10], np.float32)  # o clarão da janela não pode virar uma placa branca na escada
        y = revela(camera(luzes(n, lamp=1.5 * lm * (1 - .5 * r), raio=0, resto=1.5) + rl, d["z"], float(d["fov"]), t, avanca=.009 * k, mao=(.03, .16), zoom=1 + .0016 * k), q, 1.95) * min(1, (k + 1) / 10)
        y = letreiro(y, [("HOTEL BLACKWOOD", 82, 6, OSSO, 26), ("1997", 66, 12, OSSO, 0)], "hotel", q, 96, 134, .80 if HZ else .205, 9, 3); return y
    if q < ELEV[1]:
        k = q - ELEV[0]; f = lisa(GRADE[0], GRADE[1], q); lm = pisca(q, 3, .9); lm = (0, .8, .15, .6, 0, 0, .5, 0)[q - APAGA_ELEV] if q >= APAGA_ELEV else lm; g = dict(lamp=1.2, cab=1.35 * lm, frente=1.25 * (1 if q < APAGA_ELEV else .35), resto=1.2); a = luzes("elevador0", **g); d = still("elevador2" if f > 0 else "elevador0")
        if f > 0: b = luzes("elevador2", **g); w = a.shape[1]; x = np.arange(w, dtype=np.float32); m = 1 / (1 + np.exp(-(x - w * (1.02 - 1.06 * f)) / 5)) if f < 1 else np.ones(w, np.float32); a = a * (1 - m[None, :, None]) + b * m[None, :, None]
        tr = .5 * max(0, 1 - abs(q - GRADE[1]) / 5); y = revela(camera(a, None, float(d["fov"]), t, mao=(0, .18 + tr), zoom=1 + .0011 * k), q, 1.55); return letreiro(y, [("Vocês entraram", 88, 1, OSSO, 14), ("em quatro...", 88, 1, OSSO, 0)], "quatro", q, ELEV[0] + 10, ELEV[1] - 4, AL(.742))
    if q < JANTAR[1]:
        k = q - JANTAR[0]; br = BREU_JANTAR[0] <= q < BREU_JANTAR[1]; ele_ = q >= BREU_JANTAR[1]; lm = 0 if br else pisca(q, 4, .5 if BREU_JANTAR[0] - 6 <= q < BREU_JANTAR[1] + 8 else .88); d = still("jantar"); a = luzes("jantar", lustre=lm, lamp=.04 if br else .9 * lm + .1, resto=.35 if br else 1); z = d["z"]
        if ele_:
            pq = 8 if q < TIQUE_JANTAR - 4 else 22 + q - (TIQUE_JANTAR - 4); a, al = sobre(a, quadro("jantar_ele", pq), lm); z = z if al is None else np.where(cv2.resize(al, (z.shape[1], z.shape[0])) > .4, 27.0, z).astype(np.float32)
        y = revela(camera(a, z, float(d["fov"]), t, avanca=.010 * k, mao=(.03, .14), zoom=1 + .0026 * k), q, 1.12); return letreiro(y, [("Ele ouve vocês.", 92, 1, OSSO, 0)], "ouve", q, JANTAR[0] + 6, JANTAR[1] - 2, AL(.70))
    if q < LAV[-1][1]:
        a, b, im = next(x for x in LAV if x[0] <= q < x[1]); k = q - LAV[0][0]; lm = 0 if im is None else (.25 if im == "lav0" and q % 3 else 1.0) * (.5 if q == a else pisca(q, 5, .8)); n = im or "lav0"; d = still(n); y = revela(camera(luzes(n, tras=lm, teto=.25 + .75 * lm, resto=1), d["z"], float(d["fov"]), t, avanca=.022 * k, mao=(.04, .22 if im != "lav3" else .7)), q, 1.25)
        return letreiro(y, [("Ele procura vocês.", 92, 1, OSSO, 0)], "procura", q, LAV[0][0] + 4, LAV[-1][1] - 2, AL(.70))
    if q < ARMARIO[1]:
        if ESCONDE[0] <= q < ESCONDE[1]:
            k = q - ESCONDE[0]; y = revela(tremor(quadro("esconde", k)[..., :3], q, 2.2, 1.03), q, 1.25); return letreiro(y, [("Não respirem.", 96, 1, OSSO, 0)], "respira", q, ESCONDE[0] + 3, ESCONDE[1], AL(.74))
        k = q - ARMARIO[0] - (X if q >= ESCONDE[1] else 0); pq = k + ARM_Q0; d = still("armario"); a = luzes("armario", lamp=1.2, lua=1.0, resto=1); z = d["z"]
        if pq >= 22: a, _ = sobre(a, quadro("armario_ele", pq), 1.5)
        y = revela(camera(a, None, float(d["fov"]), t, mao=(0, .30), zoom=1 + .0006 * k), q, 1.7) * (1 - lisa(ARMARIO[1] - 3, ARMARIO[1], q)); return letreiro(y, [("Escondam-se.", 96, 1, OSSO, 0)], "esconde", q, ARMARIO[0] + 4, ESCONDE[0], AL(.715))
    if q < IMITA[1]:
        k = q - IMITA[0]; d = still("imita"); v = q - VIRA; lm = (.2 if q % 5 < 2 else 1) if q >= 500 + X else pisca(q, 7, .82); lm = 0 if q >= 509 + X else lm; a = luzes("imita", lamp=lm, lant=1 if q < 509 + X else .05, resto=1 if q < 509 + X else .1)
        if v >= 0: a = still("imita_fundo")["tudo"] * lm if os.path.exists(P + "/imita_fundo.npz") else a; a, _ = sobre(a, quadro("imita_ele", min(14, v)), max(lm, .05))
        y = camera(a, d["z"], float(d["fov"]), t, avanca=.014 * k, mao=(.05, .22)); s_ = 1 + .0018 * k + .27 * lisa(VIRA + 2, VIRA + 15, q); o_ = min(1, (s_ - 1) / .30); hx, hy = .55 * W, .30 * HH  # quando a cabeça vira, a câmera corre para o rosto
        y = cv2.warpAffine(y, np.float32([[s_, 0, hx * (1 - s_) - .05 * W * o_], [0, s_, hy * (1 - s_) + .08 * HH * o_]]), (W, HH), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
        y = revela(y, q, 1.3); return letreiro(y, [("Ele imita", 92, 1, OSSO, 12), ("seus amigos.", 92, 1, OSSO, 0)], "imita", q, IMITA[0] + 5, IMITA[1] - 4, AL(.74))
    if q < ROSTO[1]: k = q - ROSTO[0]; im = quadro("rosto", k)[..., :3]; return revela(tremor(im, q, 1.5 if k < 26 else 16, 1.03 + .0012 * k), q, 1.35 * min(1, (k + 1) / 5))
    if q < CACA[-1][1]:
        a, b, im, q0 = next(x for x in CACA if x[0] <= q < x[1]); k = q - a
        if im is None: return revela(tremor(quadro("rosto", 57)[..., :3], q, 30, 1.5 + .2 * k), q, 1.2, verm=.8) if k < 2 else PRETO.copy()
        if im == "rosto": return revela(tremor(quadro("rosto", q0)[..., :3], q, 26, 1.35 + .12 * k), q, 1.6, verm=.35)
        if im in ("lav3", "corredor3"): d = still(im); return revela(camera(d["tudo"], None, float(d["fov"]), t, mao=(0, 1.4), zoom=1.12 + .1 * k), q, 1.4)
        return revela(tremor(quadro(im, q0 + k)[..., :3], q, 11, 1.05, .016 if im == "fuga" else .006), q, dict(fuga=1.75, rasteja=1.45).get(im, 1.25))
    if q < BREU[1]: y = PRETO.copy()
    elif q < CINCO[1]:
        k = q - CINCO[0]; lm = 0 if k < 4 else ((.9, .1, .05, .7, 1, .2)[k - 4] if k < 10 else pisca(q, 9, .78)); lm = (.1, .9, 0, 0, .8, .1, 0, 0)[q - APAGA_CINCO] if q >= APAGA_CINCO else lm; d = still("elevador1"); y = revela(camera(luzes("elevador1", lamp=1.2 * min(1, k / 4), cab=1.7 * lm, frente=1.15 * lm, resto=1.2), None, float(d["fov"]), t, mao=(0, .22), zoom=1 + .0030 * k), q, 1.7)
    if BREU[0] <= q < CINCO[1]: return letreiro(y, [("...mas cinco", 100, 1, OSSO, 14), ("vão sair.", 100, 1, OSSO, 0)], "cinco", q, BREU[0] + 18, CINCO[1] - 8, AL(.742), 14, 8)
    if BOTE[0] <= q < BOTE[1]: k = q - BOTE[0]; return revela(tremor(quadro("bote", k)[..., :3], q, 22 + 2 * k, 1.05 + .02 * k), q, 1.5, verm=.12 if k % 4 < 2 else 0)
    if q >= LOGO: return fim(q)
    return PRETO.copy()


if __name__ == "__main__":
    if A and A[0] == "folha":  # folha de contato: quadros pedidos
        qs = [int(x) for x in A[2:]]; col = int(A[1]); e = .25 if not HZ else .28; w, h = int(W * e), int(HH * e); o = np.zeros((-(-len(qs) // col) * (h + 4), col * (w + 4), 3), np.uint8)
        for i, q in enumerate(qs):
            try: y = faz(q)
            except FileNotFoundError as x: print("falta", q, str(x)[-60:]); continue
            o[(i // col) * (h + 4):(i // col) * (h + 4) + h, (i % col) * (w + 4):(i % col) * (w + 4) + w] = (cv2.resize(y.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA) * 255).astype(np.uint8)
        Image.fromarray(o).save(H + "/prev/monta.jpg", quality=90); print(o.shape); sys.exit()
    q0, q1 = (int(A[0]), int(A[1])) if len(A) > 1 else (0, FIM); sai = H + "/partes/%s_%04d.mp4" % ("h" if HZ else "v", q0); os.makedirs(H + "/partes", exist_ok=True)
    ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, HH), "-r", str(FPS), "-i", "-", "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv", "-c:v", "libx264", "-preset", "fast", "-crf", "12", "-pix_fmt", "yuv420p", "-threads", "1", sai], stdin=subprocess.PIPE)
    for q in range(q0, q1): ff.stdin.write((np.clip(faz(q), 0, 1) * 255 + .5).astype(np.uint8).tobytes())
    ff.stdin.close(); ff.wait(); print("PARTE", sai, q1 - q0)
