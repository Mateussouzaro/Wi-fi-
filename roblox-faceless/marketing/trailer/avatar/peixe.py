import os
# peixe.py: roupa, rosto e cabelo do terceiro personagem principal (desenhados aqui, a partir da foto do avatar)
# rosto em pixels do recorte da foto (dobro do tamanho): caixa (100, 150, 736, 736)
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, gaussian_filter1d
P = os.environ.get("ESTUDIO", "/tmp/estudio") + "/avatar/"; O = P + "tex/"
PELE = np.array([208, 209, 206.])


def curva(P, n=40):
    P = np.array([2 * np.array(P[0]) - P[1], *P, 2 * np.array(P[-1]) - P[-2]], float); r = []
    for i in range(1, len(P) - 2):
        t = np.linspace(0, 1, n, endpoint=False)[:, None]; a, b, c, d = P[i - 1:i + 3]; r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.concatenate(r + [P[-2:-1]])


def dobras(w, h, seed, f=.13):
    r = np.random.default_rng(seed); n = gaussian_filter(r.standard_normal((h, w)), (h * .07, w * .025)) ; n /= np.abs(n).max(); m = gaussian_filter(r.standard_normal((h, w)), (h * .02, w * .07)); m /= np.abs(m).max(); t = gaussian_filter(r.standard_normal((h, w)), .8); t /= np.abs(t).max()
    return 1 + f * (n + .6 * m) + .10 * t


# ---------- camiseta ----------
W, HT = 1024, 1382; E = 3; PRETO = np.array([25, 25, 27.])
def tela(): return Image.new("L", (W * E, HT * E), 0)
uv = lambda P: [(x * W * E, y * HT * E) for x, y in P]


def camiseta():
    C = np.ones((HT, W, 3)) * PRETO; C *= dobras(W, HT, 21, .22)[..., None]
    g = curva([(.075, -.03), (.10, .012), (.17, .075), (.29, .155), (.42, .215), (.54, .247), (.66, .255), (.76, .240), (.84, .195), (.905, .115), (.945, .035), (.955, -.03)])
    def m(P, borra=0, w=None): i = tela(); d = ImageDraw.Draw(i); d.polygon(uv(P), fill=255) if w is None else d.line(uv(P), fill=255, width=int(w * W * E), joint="curve"); i = i.filter(ImageFilter.GaussianBlur(borra * E)) if borra else i; return np.asarray(i.resize((W, HT), Image.LANCZOS), float)[..., None] / 255
    mg = m(g); so = m([(x, y - .010) for x, y in g], 9); y = np.linspace(0, 1, HT)[:, None, None]
    pele = PELE * (1 - .16 * np.clip(y / .26, 0, 1)); pele = pele * (.62 + .38 * so); C = C * (1 - mg) + pele * mg; ba = m(g, 1, .020) * (1 - m([(x, y - .004) for x, y in g])); C = C * (1 - ba) + np.array([44, 44, 47.]) * ba
    # gato + peixe = espinha
    i = tela(); d = ImageDraw.Draw(i); u = W * E; cy = .585 * HT * E; X = lambda x, y: ((x) * u, cy + y * u)
    q = curva([(-.082, .010), (-.084, -.04), (-.066, -.062), (0, -.064), (.066, -.062), (.084, -.04), (.082, .010), (.066, .066), (.030, .092), (0, .096), (-.030, .092), (-.066, .066), (-.082, .010)]); c = .207; d.polygon([X(c + a, b) for a, b in q], fill=255)
    for s in (-1, 1): d.polygon([X(c + s * a, b) for a, b in ((.074, -.028), (.062, -.140), (.052, -.138), (.016, -.056))], fill=255); [d.line([X(c + s * .066, y0), X(c + s * .104, y1)], fill=255, width=int(.0085 * u)) for y0, y1 in ((.018, .010), (.044, .058))]
    for s in (-1, 1): a, b = X(c + s * .034, .006); d.ellipse([a - .0085 * u, b - .020 * u, a + .0085 * u, b + .020 * u], fill=0)
    a, b = X(.348, .022); [d.rectangle([a - p * u, b - r * u, a + p * u, b + r * u], fill=170) for p, r in ((.017, .0052), (.0052, .021))]
    ang = np.radians(-31); co, se = np.cos(ang), np.sin(ang); R = lambda c0, P: [X(c0[0] + x * co - y * se, c0[1] + x * se + y * co) for x, y in P]
    corpo = curva([(-.108, .004), (-.092, -.034), (-.050, -.054), (0, -.050), (.050, -.026), (.080, -.008), (.080, .010), (.046, .032), (-.004, .050), (-.056, .050), (-.094, .034), (-.108, .004)]); d.polygon(R((.470, .016), corpo), fill=255)
    d.polygon(R((.470, .016), curva([(.066, .0), (.100, -.036), (.146, -.070), (.132, -.022), (.126, .010), (.136, .052), (.104, .034), (.066, .004)])), fill=255); a, b = R((.470, .016), [(-.072, -.004)])[0]; d.ellipse([a - .011 * u, b - .018 * u, a + .011 * u, b + .018 * u], fill=0)
    a, b = X(.646, .028); [d.rectangle([a - .019 * u, b + s - .0052 * u, a + .019 * u, b + s + .0052 * u], fill=170) for s in (-.0125 * u, .0125 * u)]
    ang = np.radians(-21); co, se = np.cos(ang), np.sin(ang); c0 = (.776, .014); w = int(.0085 * u)
    cab = curva([(-.100, .010), (-.080, -.024), (-.054, -.036), (-.040, -.004), (-.050, .034), (-.076, .030), (-.100, .010)]); d.line(R(c0, cab), fill=230, width=w, joint="curve"); a, b = R(c0, [(-.070, -.004)])[0]; d.ellipse([a - .006 * u, b - .006 * u, a + .006 * u, b + .006 * u], fill=230)
    d.line(R(c0, [(-.042, .0), (.078, .0)]), fill=230, width=w); [d.line(R(c0, [(x - .008, -r), (x + .008, r)]), fill=230, width=w) for x, r in ((-.014, .038), (.014, .034), (.042, .028))]; d.line(R(c0, [(.076, .0), (.106, -.036), (.100, .034), (.076, .0)]), fill=230, width=w, joint="curve")
    e = np.asarray(i.filter(ImageFilter.GaussianBlur(1.6 * E)).resize((W, HT), Image.LANCZOS), float)[..., None] / 255; C = C * (1 - e) + np.array([205, 207, 202.]) * (.94 + .06 * dobras(W, HT, 5, .5)[..., None]) * e
    C[int(.965 * HT):] *= 1.25; C[int(.963 * HT):int(.966 * HT)] *= .5; Image.fromarray(np.clip(C, 0, 255).astype(np.uint8)).save(O + "peixe_tronco.png")
    C = np.ones((HT, W, 3)) * PRETO; C *= dobras(W, HT, 22, .22)[..., None]; g = curva([(.13, -.03), (.22, .030), (.38, .066), (.5, .074), (.62, .066), (.78, .030), (.87, -.03)]); mg = m(g); C = C * (1 - mg) + PELE * .86 * mg; C[int(.965 * HT):] *= 1.25; Image.fromarray(np.clip(C, 0, 255).astype(np.uint8)).save(O + "peixe_tronco_tras.png")


def membros():
    w, h = 384, 768
    for k, l in enumerate("de"):
        C = np.ones((h, w, 3)) * PRETO; C *= dobras(w, h, 31 + k, .26)[..., None]; y = np.linspace(0, 1, h)[:, None, None]; C *= 1 + .5 * np.exp(-((y - .455) / .030) ** 2) * np.abs(np.sin(np.linspace(0, 9, w)))[None, :, None] ** 2
        C[int(.925 * h):int(.93 * h)] *= .4; C[int(.93 * h):int(.958 * h)] *= 1.35; C[int(.958 * h):] = PELE * (.80 + .2 * np.linspace(0, 1, h - int(.958 * h)))[:, None, None]; Image.fromarray(np.clip(C, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7)).save(O + "peixe_braco_%s.png" % l)
        C = np.ones((h, w, 3)) * np.array([23, 23, 25.]); C *= dobras(w, h, 41 + k, .30)[..., None]; C *= 1 + .55 * np.exp(-((y - .47) / .035) ** 2) * np.abs(np.sin(np.linspace(1, 8, w)))[None, :, None] ** 2; C[:, 14:17] *= .5; C[:, -17:-14] *= .5
        s = int(.80 * h); C[s - 8:s - 3] *= .45; C[s:] = np.array([15, 15, 16.]) * dobras(w, h, 51 + k, .10)[s:, :, None]; C[int(.952 * h):] = np.array([46, 46, 49.]); C[int(.948 * h):int(.953 * h)] = 6
        im = Image.fromarray(np.clip(C, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im); [d.line([(130, yy), (254, yy + 7)], fill=(58, 58, 62), width=6) for yy in range(int(.825 * h), int(.93 * h), 21)]; im.filter(ImageFilter.GaussianBlur(.7)).save(O + "peixe_perna_%s.png" % l)


# ---------- rosto ----------
def rosto(nome, dx=0, susto=0.):
    X0, Y0, L = 100, 150, 736; T = 1024; e = 3; k = T * e / L; U = lambda P: [((x - X0) * k, (y - Y0) * k) for x, y in P]; y, x = np.mgrid[0:T, 0:T] * (L / T); x, y = x + X0, y + Y0
    C = np.ones((T, T, 3)) * PELE; C *= (1 - .10 * np.clip((y - 740) / 130, 0, 1) - .05 * np.clip((np.abs(x - 468) - 210) / 150, 0, 1) + .02 * np.exp(-((x - 468) / 190) ** 2 - ((y - 560) / 120) ** 2))[..., None]; C *= (.70 + .30 * np.clip((y - 330) / 210, 0, 1))[..., None]  # sombra da franja
    def poe(f, cor, borra=0):
        nonlocal C; i = Image.new("L", (T * e, T * e), 0); f(ImageDraw.Draw(i)); i = i.filter(ImageFilter.GaussianBlur(borra * k)) if borra else i; m = np.asarray(i.resize((T, T), Image.LANCZOS), float)[..., None] / 255; C = C * (1 - m) + np.asarray(cor, float) * m
    for cx, cy in ((394 + dx, 392), (542 + dx, 388)):
        rx, ry = 31 + 12 * susto, 70 + 12 * susto; a = np.linspace(0, 2 * np.pi, 90); el = lambda s=1, ox=0, oy=0: [(cx + ox + rx * s * np.cos(t), cy + oy + ry * s * np.sin(t)) for t in a]
        poe(lambda d: d.polygon(U(el(1.06)), fill=255), (120, 121, 120), 3); poe(lambda d: d.polygon(U(el()), fill=255), (7, 7, 8)); poe(lambda d: d.ellipse([*U([(cx + 5 + dx * .5, cy + 8)])[0], *U([(cx + 17 + dx * .5, cy + 26)])[0]], fill=235), (206, 208, 212), .6)
    ab = 46 * susto; topo = [(347, 742 + ab), (343, 700), (342, 664 - ab * .3), (356, 634 - ab * .5), (387, 606 - ab * .5), (426, 591 - ab * .5), (470, 586 - ab * .5), (519, 590 - ab * .5), (560, 604 - ab * .5), (586, 627 - ab * .5), (597, 656 - ab * .3), (596, 694), (594, 733 + ab)]; b = np.concatenate([curva(topo[:3], 12), curva(topo[2:-2], 24), curva(topo[-3:], 12)])
    poe(lambda d: d.polygon(U(b), fill=255), (150, 151, 149), 5); poe(lambda d: d.polygon(U(b), fill=255), (226, 227, 223))
    for a0, a1 in ((383, 388), (430, 435), (475, 480), (520, 525), (566, 571)): poe(lambda d: d.line(U([(a0, 560), (a1, 830)]), fill=255, width=int(24 * k)), (196, 197, 194), 4) if False else None
    M = Image.new("L", (T * e, T * e), 0); ImageDraw.Draw(M).polygon(U(b), fill=255); M = np.asarray(M.resize((T, T), Image.LANCZOS), float)[..., None] / 255; G = C.copy()
    lin = lambda d: [d.line(U([(a0, 560), (a1, 830)]), fill=255, width=int(11 * k)) for a0, a1 in ((383, 388), (430, 435), (475, 480), (520, 525), (566, 571))]
    poe(lin, (150, 151, 150), 4.5); poe(lin, (8, 8, 9)); poe(lambda d: d.line(U([(338, 681.5), (600, 663.5)]), fill=255, width=int((11 + 62 * susto) * k)), (8, 8, 9)); C = C * M + G * (1 - M)
    poe(lambda d: d.line(U([*b, b[0], b[1]]), fill=255, width=int(13 * k), joint="curve"), (8, 8, 9)); Image.fromarray(np.clip(C, 0, 255).astype(np.uint8)).save(O + nome + ".png")


def fios(w, rampa, esc, seed, linhas=0, cor_l=None, h=512):
    r = np.random.default_rng(seed); n = sum(gaussian_filter1d(r.standard_normal(w), s, mode="wrap") * a for s, a in ((1.1, .4), (3, 1.0), (9, 1.6))); n = (n - n.mean()) / n.std(); v = np.linspace(0, 1, h); C = np.stack([np.interp(v, [a for a, _ in rampa], [c[k] for _, c in rampa]) for k in range(3)], -1); T = C[:, None] * np.clip(np.interp(n, [-2, 2], esc), .5, 1.3)[None, :, None]
    for i in range(linhas): c = r.integers(0, w); lw = r.choice([1.2, 1.8, 3.2]); a = np.exp(-((np.arange(w) - c) / lw) ** 2)[None, :, None] * np.clip(np.sin(v * np.pi) * 2.5, 0, 1)[:, None, None]; T = T * (1 - a * .7) + np.array(cor_l) * a * .7
    return T


camiseta(); membros(); rosto("rosto_peixe"); rosto("rosto_peixe_lado", 12, .12); rosto("rosto_peixe_susto", 0, 1.)
# v = 0 é a ponta, 1 é a raiz
a = fios(512, [(0, (226, 227, 230)), (.5, (233, 234, 236)), (1, (222, 223, 226))], (.86, 1.05), 61, 14, (176, 178, 184)); b = fios(256, [(0, (236, 235, 230)), (1, (232, 231, 228))], (.90, 1.04), 62, 8, (196, 196, 196)); c = fios(256, [(0, (176, 178, 184)), (1, (152, 154, 160))], (.80, 1.10), 63, 8, (120, 122, 128))
Image.fromarray(np.clip(np.concatenate([a, b, c], 1), 0, 255).astype(np.uint8)).save(O + "cabelo_prata.png")
F = Image.new("RGB", (1560, 560), (120, 60, 60)); x = 6
for n, w, h in (("peixe_tronco", 400, 540), ("rosto_peixe", 300, 300), ("rosto_peixe_susto", 300, 300), ("peixe_braco_d", 130, 260), ("peixe_perna_d", 130, 260), ("peixe_tronco_tras", 200, 270)): F.paste(Image.open(O + n + ".png").convert("RGB").resize((w, h), Image.LANCZOS), (x, 6)); x += w + 8
F.paste(Image.open(O + "cabelo_prata.png").convert("RGB").resize((500, 200)), (420, 330)); F.save(P + "../fern/roupa.png")
