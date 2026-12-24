import os
# amigos.py: roupas, cabelo e rosto dos outros dois amigos (mesmo modelo do avatar do dono, roupas criadas aqui)
import numpy as np, sys, re
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
P = os.environ.get("ESTUDIO", "/tmp/estudio") + "/avatar/"; O = P + "tex/"
src = open(P + "rostos.py").read().replace("\nmain()\n", "\n"); exec(compile(src, "rostos", "exec"))
S = 3; rg = np.random.default_rng(5)


def pano(w, h, seed, forca=.13):
    r = np.random.default_rng(seed); n = gaussian_filter(r.standard_normal((h, w)), (26, 9)) * 30 + gaussian_filter(r.standard_normal((h, w)), (9, 26)) * 18; n /= np.abs(n).max(); t = gaussian_filter(r.standard_normal((h, w)), .7) * .06; return 1 + forca * n + t


def xadrez(w, h):  # flanela vermelha e preta
    x, y = np.meshgrid(np.arange(w), np.arange(h)); q = 48; f = lambda t: ((t % q) < q * .46).astype(float); a = f(x) * .5 + f(y) * .5; C = np.array([168, 34, 30.]) * (1 - a)[..., None] + np.array([26, 14, 15.]) * a[..., None]
    for t in (x, y): m = (np.abs((t % q) - q * .73) < 1.6)[..., None]; C = np.where(m, C * .45 + np.array([214, 190, 160]) * .55, C)
    C *= (1 + .05 * np.sign(np.sin((x + y) * 1.6)))[..., None]; return C


def fecha(n, C, seed, esc=1.0): Image.fromarray(np.clip(C * pano(C.shape[1], C.shape[0], seed)[..., None] * esc, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.5)).save(O + n + ".png")
def des(C): im = Image.fromarray(np.clip(C, 0, 255).astype(np.uint8)); return im, ImageDraw.Draw(im)


PELE = dict(amigo1=(150, 100, 72), amigo2=(226, 178, 150))
# amigo1: camisa xadrez aberta sobre camiseta, jeans e bota
C = xadrez(384, 384); im, d = des(C); d.polygon([(150, 0), (234, 0), (222, 384), (162, 384)], fill=(206, 202, 194)); d.polygon([(160, 0), (224, 0), (206, 30), (178, 30)], fill=PELE["amigo1"]); d.arc([158, -34, 226, 34], 0, 180, fill=(170, 166, 158), width=5)
for x in (150, 234): d.line([(x, 0), (x + (12 if x < 200 else -12), 384)], fill=(20, 10, 10), width=5)
for x in (54, 262): d.rectangle([x, 96, x + 68, 172], outline=(18, 8, 8), width=3); d.line([(x, 116), (x + 34, 126), (x + 68, 116)], fill=(18, 8, 8), width=3)
for y in range(50, 380, 62): d.ellipse([140, y, 149, y + 9], fill=(228, 220, 206))
fecha("amigo1_tronco", np.asarray(im, float), 1); fecha("amigo1_tronco_tras", xadrez(384, 384), 2)
for l in "de":
    C = xadrez(192, 384); im, d = des(C); d.rectangle([0, 292, 192, 322], fill=(120, 22, 20)); d.line([(0, 292), (192, 292)], fill=(20, 8, 8), width=4); d.rectangle([0, 322, 192, 384], fill=PELE["amigo1"]); fecha("amigo1_braco_" + l, np.asarray(im, float), 3 if l == "d" else 4)
    x, y = np.meshgrid(np.linspace(-1, 1, 192), np.linspace(0, 1, 384)); C = np.array([44, 62, 98.]) * (1 + .75 * np.exp(-(x / .45) ** 2) * np.exp(-((y - .42) / .26) ** 2))[..., None] * (1 + .10 * np.sign(np.sin(x * 260)))[..., None]; im, d = des(C)
    for xx in (8, 14, 178, 184): d.line([(xx, 0), (xx, 304)], fill=(176, 122, 60), width=2)
    d.arc([-60, -40, 110, 70] if l == "e" else [82, -40, 252, 70], 0, 180, fill=(170, 118, 60), width=3); d.rectangle([0, 288, 192, 306], fill=(96, 116, 150)); d.rectangle([0, 306, 192, 384], fill=(84, 52, 30)); d.rectangle([0, 366, 192, 384], fill=(24, 18, 14)); [d.line([(66, yy), (126, yy + 6)], fill=(204, 176, 120), width=4) for yy in (314, 328, 342)]; fecha("amigo1_perna_" + l, np.asarray(im, float), 5 if l == "d" else 6)
# amigo2: moletom mostarda com bolso, calça cargo, tênis branco
M = np.array([190, 138, 36.]); C = np.ones((384, 384, 3)) * M; im, d = des(C); d.polygon([(130, 0), (254, 0), (232, 44), (192, 66), (152, 44)], fill=(140, 98, 22)); d.polygon([(158, 0), (226, 0), (210, 26), (174, 26)], fill=PELE["amigo2"]); d.line([(164, 48), (160, 146)], fill=(232, 226, 212), width=6); d.line([(220, 48), (226, 134)], fill=(232, 226, 212), width=6)
d.polygon([(96, 244), (288, 244), (330, 340), (54, 340)], outline=(118, 82, 18)); d.line([(96, 244), (288, 244), (330, 340), (54, 340), (96, 244)], fill=(118, 82, 18), width=5); d.rectangle([0, 350, 384, 384], fill=(156, 110, 26)); [d.line([(x, 352), (x, 384)], fill=(120, 84, 18), width=3) for x in range(0, 384, 12)]
c = (192, 168); q = [(c[0] + (34 if i % 2 == 0 else 14) * np.sin(i * np.pi / 5), c[1] - (34 if i % 2 == 0 else 14) * np.cos(i * np.pi / 5)) for i in range(10)]; d.polygon(q, fill=(40, 34, 30)); fecha("amigo2_tronco", np.asarray(im, float), 7)
C = np.ones((384, 384, 3)) * M; im, d = des(C); d.pieslice([92, -90, 292, 110], 0, 180, fill=(150, 106, 26)); d.rectangle([0, 350, 384, 384], fill=(156, 110, 26)); [d.line([(x, 352), (x, 384)], fill=(120, 84, 18), width=3) for x in range(0, 384, 12)]; fecha("amigo2_tronco_tras", np.asarray(im, float), 8)
for l in "de":
    im, d = des(np.ones((384, 192, 3)) * M); d.rectangle([0, 292, 192, 324], fill=(156, 110, 26)); [d.line([(x, 294), (x, 324)], fill=(120, 84, 18), width=3) for x in range(0, 192, 12)]; d.rectangle([0, 324, 192, 384], fill=PELE["amigo2"]); fecha("amigo2_braco_" + l, np.asarray(im, float), 9 if l == "d" else 10)
    im, d = des(np.ones((384, 192, 3)) * np.array([66, 68, 66.])); x0 = 92 if l == "e" else 14; d.rectangle([x0, 118, x0 + 86, 206], fill=(58, 60, 58), outline=(30, 31, 30), width=4); d.polygon([(x0 - 4, 114), (x0 + 90, 114), (x0 + 84, 140), (x0 + 2, 140)], fill=(76, 78, 76), outline=(30, 31, 30)); d.line([(0, 250), (192, 240)], fill=(40, 41, 40), width=3)
    d.rectangle([0, 308, 192, 384], fill=(226, 224, 218)); d.rectangle([0, 368, 192, 384], fill=(150, 146, 138)); [d.line([(20 + 40 * i, 366), (52 + 40 * i, 322)], fill=(30, 30, 34), width=9) for i in range(3)]; fecha("amigo2_perna_" + l, np.asarray(im, float), 11 if l == "d" else 12)


def rosto(nome, pele, iris, **k):  # mesmo desenho do dono, outra pele e outra cor de olho
    s = src.replace("pele = (206, 152, 122)", "pele = %r" % (pele,)).replace("np.array([1, 1, 1.03])", "np.array(%r)" % (iris,)).replace("(172, 112, 88)", "tuple(int(c * .82) for c in pele)").replace("(120, 74, 58)", "tuple(int(c * .6) for c in pele)"); g = {}; exec(compile(s, "r", "exec"), g); g["dono"](nome, **k)


for n, i in (("amigo1", (1.55, 1.0, .6)), ("amigo2", (.85, 1.35, 1.0))): rosto("rosto_" + n, PELE[n], i); rosto("rosto_" + n + "_susto", PELE[n], i, susto=1)
salva = lambda n, a, b, c: Image.fromarray(np.clip(np.concatenate([a, b, c], 1), 0, 255).astype(np.uint8)).save(O + n + ".png")
salva("cabelo_castanho", fios(512, [(0, (52, 32, 22)), (.5, (84, 54, 36)), (1, (118, 80, 54))], (.7, 1.2), 11, 20, (128, 92, 64)), fios(256, [(0, (78, 50, 34)), (1, (132, 92, 62))], (.8, 1.12), 12), fios(256, [(0, (36, 22, 16)), (1, (66, 42, 28))], (.7, 1.1), 13))
salva("cabelo_preto", fios(512, [(0, (24, 23, 26)), (.5, (38, 37, 42)), (1, (62, 60, 68))], (.7, 1.25), 14, 20, (78, 76, 86)), fios(256, [(0, (38, 36, 42)), (1, (72, 70, 80))], (.8, 1.12), 15), fios(256, [(0, (16, 15, 17)), (1, (30, 29, 33))], (.7, 1.1), 16))
L = [np.asarray(Image.open(O + n + ".png").convert("RGB").resize((w, 300))) for q in ("amigo1", "amigo2") for n, w in ((q + "_tronco", 300), (q + "_tronco_tras", 300), (q + "_braco_d", 150), (q + "_perna_d", 150), (q + "_perna_e", 150), ("rosto_" + q, 330), ("cabelo_" + ("castanho" if q == "amigo1" else "preto"), 200))]; k = len(L) // 2
Image.fromarray(np.concatenate([np.concatenate(L[:k], 1), np.concatenate(L[k:], 1)], 0)).save(P + "z8.png")
