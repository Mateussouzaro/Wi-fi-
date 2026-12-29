import os
# rostos.py: pinta (fora do Blender) os rostos, o cabelo, o capuz e as costas das roupas. Coordenadas = pixels da foto de 700 px
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, gaussian_filter1d
P = os.environ.get("ESTUDIO", "/tmp/estudio") + "/avatar/"; O = P + "tex/"; E = 8  # pinta 8x e reduz para 4x
R = np.random.default_rng(3)


class Tela:
    def __init__(s, x0, y0, w, h, cor): s.o = (x0, y0); s.t = (w * E, h * E); s.im = Image.new("RGB", s.t, cor)
    def p(s, P): return [((x - s.o[0]) * E, (y - s.o[1]) * E) for x, y in P]
    def curva(s, P, n=60):  # catmull-rom
        P = np.array([P[0], *P, P[-1]], float); r = []
        for i in range(1, len(P) - 2):
            t = np.linspace(0, 1, n, endpoint=False)[:, None]; a, b, c, d = P[i - 1:i + 3]; r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
        return np.concatenate(r + [P[-2:-1]])
    def masc(s, P, suave=True, borra=0):
        m = Image.new("L", s.t, 0); Q = s.curva(list(P) + [P[0]]) if suave else P; ImageDraw.Draw(m).polygon(s.p(Q), fill=255); return m.filter(ImageFilter.GaussianBlur(borra * E)) if borra else m
    def cola(s, m, cor):
        if isinstance(cor, np.ndarray): s.im.paste(Image.fromarray(np.clip(cor, 0, 255).astype(np.uint8)), (0, 0), m)
        else: s.im.paste(cor, (0, 0, *s.t), m)
    def traco(s, P, w0, w1, wm=None, cor=(12, 11, 12)):
        Q = s.curva(P); t = np.linspace(0, 1, len(Q)); w = np.interp(t, [0, .5, 1], [w0, wm or max(w0, w1), w1]) / 2; d = np.gradient(Q, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9; n = np.stack([-d[:, 1], d[:, 0]], 1) * w[:, None]
        m = Image.new("L", s.t, 0); ImageDraw.Draw(m).polygon(s.p(np.concatenate([Q + n, (Q - n)[::-1]])), fill=255); s.cola(m, cor)
    def xy(s): y, x = np.mgrid[0:s.t[1], 0:s.t[0]]; return x / E + s.o[0], y / E + s.o[1]
    def salva(s, n): s.im.resize((s.t[0] // 2, s.t[1] // 2), Image.LANCZOS).save(O + n + ".png")


def e_masc(a, b):
    return Image.fromarray(np.minimum(np.asarray(a), np.asarray(b)))


def dono(nome, dx=0, dy=0, susto=0, pisca=0, vazio=False):
    pele = (206, 152, 122); T = Tela(180, 280, 420, 380, pele); x, y = T.xy()
    base = np.array(pele, float) * (1 + .05 * np.exp(-((x - 392) / 90) ** 2 - ((y - 520) / 60) ** 2) - .10 * np.clip((y - 575) / 60, 0, 1) - .06 * np.clip(np.abs(x - 387) / 172 - .6, 0, 1) / .4)[..., None]; T.im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    if vazio: T.salva(nome); return
    for e in (0, 1):
        F = (lambda P: P) if e == 0 else (lambda P: [(785 - a, b) for a, b in P]); ab = 4.5 * susto; fe = 26 * pisca
        scl = F([(256, 508 - ab), (275, 503 - ab), (300, 501 - ab), (325, 502 - ab), (345, 508 - ab), (360, 516), (356, 527 + ab), (352, 532 + ab), (300, 534.5 + ab), (276, 535.5 + ab), (265, 527 + ab), (258, 517)])
        ms = T.masc(scl); cx, cy = (324 if e == 0 else 461) + dx, 513 + dy; r = 1 - .16 * susto
        T.cola(ms, np.where((y < 512.5 - ab * .5)[..., None], 136., 228.) * np.ones(3) + np.array([0, 0, 3.])); d = np.hypot((x - cx) / (32.5 * r), (y - cy) / (25.5 * r)); mi = Image.fromarray((np.clip((1 - d) * 40, 0, 1) * 255).astype(np.uint8))
        g = 17 + 92 * np.exp(-((x - cx) / 21) ** 2 - ((y - cy - 15) / 8.5) ** 2) + 10 * (np.sin(np.arctan2(y - cy, x - cx) * 26) > .3) * (d > .55); g = np.where(np.hypot(x - cx, (y - cy + 3) * 1.1) < 9, 9, g); T.cola(e_masc(ms, mi), g[..., None] * np.array([1, 1, 1.03]))
        for q in np.linspace(-150, 150, 40): pass
        a = np.linspace(-2.4, 2.4 + 3.14, 80); an = [(cx + 2 + 3.5 * np.sin(k), cy - 5 - 3.6 * np.cos(k)) for k in np.linspace(.75, 5.55, 40)]
        m = Image.new("L", T.t, 0); D = ImageDraw.Draw(m); D.line(T.p(an), fill=255, width=int(1.3 * E)); D.line(T.p([(cx + 2, cy - 1), (cx + 2, cy + 3.2)]), fill=255, width=int(1.2 * E)); T.cola(e_masc(ms, m), (225, 225, 230))
        if pisca: T.cola(e_masc(ms, T.masc([(180, 440), (620, 440), (620, 503 + fe), (180, 503 + fe)], False)), tuple(int(c * .9) for c in pele))
        T.cola(T.masc(F([(242, 507), (250, 500.5 - ab), (268, 496 - ab), (300, 493.8 - ab), (330, 495.5 - ab), (350, 502 - ab), (362, 511 - ab * .5), (369, 520), (360, 516), (345, 508.5 - ab), (325, 502.5 - ab), (300, 501.5 - ab), (275, 504 - ab), (260, 509 - ab), (258, 520), (252, 512)])), (12, 11, 12))
        T.traco(F([(257, 517), (264, 529 + ab), (277, 536.8 + ab), (300, 536.6 + ab), (354, 533.6 + ab)]), 2.2, .8, 2.4); T.traco(F([(262, 531 + ab), (274, 539.5 + ab), (292, 540.5 + ab)]), .4, .4, 1.3, (120, 74, 58))
        T.traco(F([(270, 488.5 - ab), (285, 485 - ab), (302, 484 - ab), (324, 486 - ab)]), .5, .6, 1.7); T.traco(F([(349, 488 - ab), (360, 494 - ab), (368, 505 - ab)]), .5, .4, 1.8)
        T.traco(F([(264, 463), (282, 452), (305, 453), (330, 462), (356, 474)]), 2, 3, 8.5)
    if susto: T.cola(T.masc([(378, 583), (393, 577.5), (408, 583), (405, 594), (393, 598), (381, 594)]), (44, 16, 16)); T.traco([(376, 583), (393, 576.8), (410, 583)], 1, 1, 2.6)
    else: T.traco([(368, 583.6), (380, 582.6), (394, 582.4), (408, 582.8), (420, 583.6)], .5, .5, 2.9); T.cola(T.masc([(380, 587), (394, 586), (408, 587), (394, 592)], borra=1.6), (172, 112, 88))
    T.salva(nome)


def convidado(nome, dx=0, dy=0, susto=0, vazio=False):
    pele = (209, 161, 127); T = Tela(180, 180, 380, 330, pele); x, y = T.xy()
    base = np.array(pele, float) * (1 + .04 * np.exp(-((x - 368) / 80) ** 2 - ((y - 400) / 50) ** 2) - .10 * np.clip((y - 445) / 50, 0, 1))[..., None]
    if vazio:  # a imitação: pele lisa e cinzenta, só a sombra de onde os olhos deviam estar
        c = np.array([176, 160, 148.]); s = sum(np.exp(-((x - a) / 30) ** 2 - ((y - 372) / 20) ** 2) for a in (313, 423)); base = c * (1 - .30 * s - .10 * np.exp(-((x - 368) / 26) ** 2 - ((y - 452) / 7) ** 2) - .12 * np.clip((y - 445) / 50, 0, 1))[..., None]
    T.im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    if vazio: T.salva(nome); return
    for e in (0, 1):
        F = (lambda P: P) if e == 0 else (lambda P: [(736 - a, b) for a, b in P]); ab = 4 * susto
        ms = T.masc(F([(255, 369), (262, 361 - ab), (280, 356 - ab), (310, 355 - ab), (341, 358 - ab), (341.5, 380), (339, 388 + ab), (293, 388.5 + ab), (278, 387.5 + ab), (264, 381)])); sh = 375 - ab
        T.cola(ms, np.where((y < sh + (x - (300 if e == 0 else 436)) * (.12 if e == 0 else -.12))[..., None], np.array([152, 152, 172.]), np.array([229, 229, 232.])))
        q = [(285, 352), (341, 352), (341.5, 380), (338, 388 + ab), (331, 389 + ab), (299, 389 + ab), (291, 385), (286, 372)]; q = [(313 + (a - 313) * (1 - .15 * susto) + (dx if e == 0 else -dx), b + dy * (b < 385)) for a, b in q]
        T.cola(e_masc(ms, T.masc(F(q))), (13, 13, 14)); cx = (316.5 if e == 0 else 421.5) + dx; T.cola(e_masc(ms, T.masc([(cx + 2 * np.cos(k), 366.5 + dy + 2 * np.sin(k)) for k in np.linspace(0, 5.5, 9)])), (245, 245, 250))
        T.cola(T.masc(F([(247, 363), (256, 355 - ab), (275, 350 - ab), (308, 348.5 - ab), (332, 352 - ab), (342, 359 - ab), (341, 363 - ab), (310, 357 - ab), (283, 358.5 - ab), (268, 362 - ab), (260, 369), (254, 369)])), (10, 10, 11))
        T.traco(F([(260, 379), (272, 387 + ab), (292, 389.6 + ab), (338, 389.4 + ab)]), .8, .8, 1.9); T.traco(F([(296, 346 - ab), (322, 348 - ab), (340, 356 - ab), (350, 370)]), .4, .4, 1.5); T.traco(F([(300, 350 - ab), (330, 353 - ab), (348, 366)]), .4, .4, 1.1)
        T.traco(F([(268, 345 - ab), (290, 339.5 - ab), (318, 341.5 - ab), (334, 347 - ab)]), 2.4, 2, 6.5)
    if susto: T.cola(T.masc([(354, 453), (368, 449), (382, 453), (379, 464), (368, 468), (357, 464)]), (46, 18, 17)); T.traco([(352, 453), (368, 448.4), (384, 453)], 1, 1, 2.4)
    else: T.traco([(349, 452.6), (357, 456.4), (368, 457.6), (379, 456.4), (388, 452.6)], .6, .6, 2.6)
    T.salva(nome)


def fios(w, rampa, esc=(.80, 1.12), seed=1, linhas=0, cor_l=None, h=512):
    r = np.random.default_rng(seed); n = sum(gaussian_filter1d(r.standard_normal(w), s, mode="wrap") * a for s, a in ((1.1, .5), (3, 1.0), (9, 1.6))); n = (n - n.mean()) / n.std(); v = np.linspace(0, 1, h); C = np.stack([np.interp(v, [a for a, _ in rampa], [c[k] for _, c in rampa]) for k in range(3)], -1)
    T = C[:, None] * np.clip(np.interp(n, [-2, 2], esc), .5, 1.3)[None, :, None]
    for i in range(linhas):
        c = r.integers(0, w); lw = r.choice([1.2, 1.8, 3.2]); a = np.exp(-((np.arange(w) - c) / lw) ** 2)[None, :, None] * np.clip(np.sin(v * np.pi) * 2.5, 0, 1)[:, None, None]; T = T * (1 - a * .85) + np.array(cor_l) * a * .85
    return T


def main():
    dono("rosto_dono"); dono("rosto_dono_lado", 9, 0, .35); dono("rosto_dono_susto", 0, 0, 1); dono("rosto_dono_pisca", pisca=1); convidado("rosto_convidado"); convidado("rosto_convidado_lado", 8, 0, .35); convidado("rosto_convidado_susto", 0, 0, 1); convidado("rosto_convidado_vazio", vazio=True)
    a = fios(512, [(0, (142, 84, 54)), (.25, (178, 116, 78)), (.5, (208, 160, 117)), (.8, (228, 190, 145)), (1, (246, 218, 176))], (.74, 1.14), 1, 26, (166, 150, 118)); b = fios(256, [(0, (186, 124, 84)), (.3, (222, 172, 126)), (.7, (238, 204, 160)), (1, (250, 226, 188))], (.84, 1.08), 2, 8, (190, 164, 126)); c = fios(256, [(0, (112, 64, 42)), (.5, (150, 98, 66)), (1, (196, 150, 108))], (.7, 1.1), 3)
    Image.fromarray(np.clip(np.concatenate([a, b, c], 1), 0, 255).astype(np.uint8)).save(O + "cabelo_loiro.png")
    a = fios(512, [(0, (238, 238, 240)), (.6, (226, 226, 229)), (1, (246, 246, 248))], (.86, 1.05), 4, 34, (62, 62, 66)); b = fios(256, [(0, (26, 26, 28)), (1, (20, 20, 22))], (.7, 1.3), 5, 12, (128, 128, 132)); c = fios(256, [(0, (150, 150, 154)), (1, (186, 186, 190))], (.72, 1.12), 6, 14, (52, 52, 56))
    Image.fromarray(np.clip(np.concatenate([a, b, c], 1), 0, 255).astype(np.uint8)).save(O + "cabelo_branco.png")
    for q in ("dono", "convidado"):
        t = np.asarray(Image.open(O + q + "_tronco.png")); w = t.shape[1]; k = w // 4; e, d = t[:, :k], t[:, w - k:]; Image.fromarray(np.concatenate([d[:, ::-1], d, e, e[:, ::-1]], 1)).save(O + q + "_tronco_tras.png")
    L = [np.asarray(Image.open(O + n + ".png").resize((420, 380))) for n in ("rosto_dono", "rosto_dono_lado", "rosto_dono_susto", "rosto_convidado", "rosto_convidado_susto", "rosto_convidado_vazio", "cabelo_loiro", "cabelo_branco", "convidado_tronco_tras")]
    Image.fromarray(np.concatenate([np.concatenate(L[i:i + 3], 1) for i in (0, 3, 6)], 0)).save(P + "z6.png")


main()
