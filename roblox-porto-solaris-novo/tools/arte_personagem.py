#!/usr/bin/env python3
"""Art of "Seu Personagem" (the character page of the Diário de Bordo), drawn here and uploaded by
tools/enviar_imagens.py. The ids are the ones in Shared/Aparencia.luau.

  rosto_<id>.png    9 faces, 512x512, transparent around the features (a Decal on the head's front)
  camisa_<id>.png   8 shirts, Roblox classic clothing template 585x559 (Shirt.ShirtTemplate)
  calca_<id>.png    7 trousers, the same template (Pants.PantsTemplate)
  roupa_icones.png  atlas 1024x1024 of 128 px cells: shirts, then trousers, then shoes (the grid on the page)
  previa_roupas.png not uploaded: the front and back of every piece on a flat mannequin, to check the art

The template (585x559): the torso block on top (U above F, D below it, R | F | L | B in a row) and one block
per limb at the bottom (right arm/leg on the left: L B R F, left arm/leg on the right: F L B R, each with U
above and D below its F). Every face is drawn the right way up; on side faces of a limb "outer" is R for the
right one and L for the left one. Hands and feet are the bottom ~14 % of the limb faces: sleeves and trousers
stop above them, so hands show the skin and the 3D shoes (Shared/Vestir.luau) cover the feet.

usage: python3 tools/arte_personagem.py <folder> [bold font .ttf]
"""
import math, os, random, sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 4  # drawn at 4x and reduced, for smooth edges
TW, TH = 585, 559
TRONCO = {"U": (231, 8, 128, 64), "R": (165, 74, 64, 128), "F": (231, 74, 128, 128), "L": (361, 74, 64, 128),
          "B": (427, 74, 128, 128), "D": (231, 204, 128, 64)}
DIREITO = {"U": (217, 289, 64, 64), "L": (19, 355, 64, 128), "B": (85, 355, 64, 128), "R": (151, 355, 64, 128),
           "F": (217, 355, 64, 128), "D": (217, 485, 64, 64)}
ESQUERDO = {"U": (308, 289, 64, 64), "F": (308, 355, 64, 128), "L": (374, 355, 64, 128), "B": (440, 355, 64, 128),
            "R": (506, 355, 64, 128), "D": (308, 485, 64, 64)}
REGIOES = {"tronco": TRONCO, "dir": DIREITO, "esq": ESQUERDO}
MAO = 0.86  # where the hand / foot starts on a limb face

FONTE = None


def fonte(px):
    return ImageFont.truetype(FONTE, max(8, int(px)))


def rgb(c, k=1.0):
    return tuple(max(0, min(255, int(round(v * k)))) for v in c[:3])


def misturar(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def fora(parte):
    return "R" if parte == "dir" else "L"


def dentro(parte):
    return "L" if parte == "dir" else "R"


class Desenho:
    """ImageDraw that blends: each call draws on a clear layer that is then composited over the image, so a
    half-transparent stroke darkens the cloth instead of punching a hole in it (plain ImageDraw on RGBA
    replaces the pixels, alpha included)."""

    def __init__(self, dono):
        self.dono = dono

    def __getattr__(self, nome):
        def chamar(*args, **kw):
            camada = Image.new("RGBA", self.dono.img.size, (0, 0, 0, 0))
            r = getattr(ImageDraw.Draw(camada), nome)(*args, **kw)
            self.dono.img.alpha_composite(camada)
            return r
        return chamar


class Face:
    """One face being drawn: an RGBA canvas of w x h (already at scale S) plus a few helpers in 0..1 units."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = Desenho(self)

    def px(self, x, y):
        return (x * self.w, y * self.h)

    def ret(self, x0, y0, x1, y1, cor, a=255, r=0):
        box = [x0 * self.w, y0 * self.h, x1 * self.w - 1, y1 * self.h - 1]
        if r:
            self.d.rounded_rectangle(box, radius=r * self.w, fill=rgb(cor) + (a,))
        else:
            self.d.rectangle(box, fill=rgb(cor) + (a,))

    def contorno(self, x0, y0, x1, y1, cor, larg=0.02, a=255, r=0):
        box = [x0 * self.w, y0 * self.h, x1 * self.w - 1, y1 * self.h - 1]
        lw = max(1, int(larg * self.w))
        if r:
            self.d.rounded_rectangle(box, radius=r * self.w, outline=rgb(cor) + (a,), width=lw)
        else:
            self.d.rectangle(box, outline=rgb(cor) + (a,), width=lw)

    def linha(self, pts, cor, larg=0.02, a=255):
        self.d.line([self.px(x, y) for x, y in pts], fill=rgb(cor) + (a,), width=max(1, int(larg * self.w)), joint="curve")

    def costura(self, pts, cor, larg=0.012, a=200, passo=0.05):
        """Dashed stitching along a polyline (passo in units of the face width)."""
        lw = max(1, int(larg * self.w))
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            ax, ay = self.px(x0, y0)
            bx, by = self.px(x1, y1)
            comp = math.hypot(bx - ax, by - ay)
            n = max(1, int(comp / (passo * self.w)))
            for i in range(0, n, 2):
                t0, t1 = i / n, min(1, (i + 1) / n)
                self.d.line([(ax + (bx - ax) * t0, ay + (by - ay) * t0), (ax + (bx - ax) * t1, ay + (by - ay) * t1)],
                            fill=rgb(cor) + (a,), width=lw)

    def poligono(self, pts, cor, a=255):
        self.d.polygon([self.px(x, y) for x, y in pts], fill=rgb(cor) + (a,))

    def elipse(self, cx, cy, rx, ry, cor, a=255, contorno=None, larg=0.02):
        box = [(cx - rx) * self.w, (cy - ry) * self.h, (cx + rx) * self.w, (cy + ry) * self.h]
        self.d.ellipse(box, fill=None if cor is None else rgb(cor) + (a,),
                       outline=None if contorno is None else rgb(contorno) + (255,), width=max(1, int(larg * self.w)))

    def circulo(self, cx, cy, r, cor, a=255):
        """A circle with r in units of the face width (round on tall faces too)."""
        x, y, rr = cx * self.w, cy * self.h, r * self.w
        self.d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=rgb(cor) + (a,))

    def texto(self, t, cx, cy, tam, cor, a=255):
        f = fonte(tam * self.w)
        bb = self.d.textbbox((0, 0), t, font=f)
        x = cx * self.w - (bb[2] - bb[0]) / 2 - bb[0]
        y = cy * self.h - (bb[3] - bb[1]) / 2 - bb[1]
        self.d.text((x, y), t, font=f, fill=rgb(cor) + (a,))

    def apagar(self, mascara):
        """Clear the pixels where mascara(x, y) (arrays in 0..1) is true: the skin shows there."""
        y, x = np.mgrid[0:self.h, 0:self.w].astype(float)
        m = mascara((x + 0.5) / self.w, (y + 0.5) / self.h)
        a = np.array(self.img)
        a[m, 3] = 0
        self.img = Image.fromarray(a)

    def manter_ate(self, fim):
        """Keep only the top part (0..fim) of the face."""
        self.apagar(lambda x, y: y > fim)


# ---------------------------------------------------------------- shading and cloth
def volume(img, face, membro):
    """Light from above, sides a little darker, edges of the front/back rounded off; keeps alpha."""
    a = np.array(img).astype(float)
    h, w = a.shape[:2]
    y = np.linspace(0, 1, h)[:, None]
    x = np.linspace(0, 1, w)[None, :]
    k = 1.04 - 0.10 * y
    if face in "LR":
        k = k * 0.93
    elif face == "B":
        k = k * 0.97
    elif face == "U":
        k = np.full_like(k, 1.05)
    elif face == "D":
        k = np.full_like(k, 0.82)
    if face in "FB" or (membro and face in "LR"):
        k = k * (1 - 0.07 * np.abs(x - 0.5) ** 2 * 4)
    a[..., :3] *= k[..., None] if np.ndim(k) == 2 else k
    a[..., :3] = np.clip(a[..., :3], 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def ruido(img, amp, semente, sarja=0.0):
    """Cloth grain (and a diagonal twill for denim)."""
    rng = np.random.default_rng(semente)
    a = np.array(img).astype(float)
    h, w = a.shape[:2]
    n = rng.normal(0, amp, (h, w))
    if sarja:
        y, x = np.mgrid[0:h, 0:w]
        n += sarja * np.sin((x + y) * 2 * math.pi / (2.2 * S))
    a[..., :3] += n[..., None]
    a[..., :3] = np.clip(a[..., :3], 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def rugas(f, ys, cor, a=55, n=3, semente=1):
    """Soft fold lines across a limb (elbow, knee)."""
    rng = random.Random(semente)
    for y in ys:
        for _ in range(n):
            x0 = rng.uniform(0.05, 0.35)
            x1 = rng.uniform(0.6, 0.95)
            dy = rng.uniform(-0.02, 0.02)
            f.linha([(x0, y + dy), ((x0 + x1) / 2, y + dy + rng.uniform(0.01, 0.025)), (x1, y + dy)], cor, larg=0.025, a=a)


# ---------------------------------------------------------------- garments
class Peca:
    tipo = "camisa"
    cor = (200, 200, 200)
    grao = 4
    sarja = 0.0

    def face(self, parte, f, w, h):
        fc = Face(w, h)
        if parte == "tronco":
            self.tronco(fc, f)
        else:
            self.membro(fc, parte, f)
        img = volume(fc.img, f, parte != "tronco")
        img = ruido(img, self.grao, hash((self.__class__.__name__, parte, f)) & 0xFFFF, self.sarja)
        fc.img = img
        self.detalhes(fc, parte, f)
        return fc.img

    def detalhes(self, fc, parte, f):
        pass


class Camisa(Peca):
    tipo = "camisa"
    manga = "curta"  # "curta" | "longa" | "nenhuma"
    punho = None

    def fim_manga(self):
        return {"curta": 0.36, "longa": MAO - 0.02, "nenhuma": 0}[self.manga]

    def tronco(self, fc, f):
        if f == "D":
            return  # under the shirt hem: the trousers show there
        fc.ret(0, 0, 1, 1, self.cor)
        self.corpo(fc, f)

    def corpo(self, fc, f):
        pass

    def membro(self, fc, parte, f):
        if self.manga == "nenhuma" or f == "D":
            return
        fc.ret(0, 0, 1, 1, self.cor)
        self.manga_extra(fc, parte, f)
        if f != "U":
            fim = self.fim_manga()
            if self.punho:
                fc.ret(0, fim - 0.055, 1, fim, self.punho)
                fc.costura([(0, fim - 0.065), (1, fim - 0.065)], rgb(self.punho, 0.7), a=140)
            if self.manga == "longa":
                rugas(fc, [0.46], rgb(self.cor, 0.75), semente=hash((parte, f)) & 255)
            fc.manter_ate(fim)

    def manga_extra(self, fc, parte, f):
        pass


class Calca(Peca):
    tipo = "calca"
    cintura = 0.78
    fim = MAO - 0.02
    cinto = None
    barra = None

    def tronco(self, fc, f):
        if f == "U":
            return
        if f == "D":
            fc.ret(0, 0, 1, 1, self.cor)
            return
        fc.ret(0, self.cintura, 1, 1, self.cor)
        if self.cinto:
            fc.ret(0, self.cintura, 1, self.cintura + 0.07, self.cinto)
        self.quadril(fc, f)

    def quadril(self, fc, f):
        pass

    def membro(self, fc, parte, f):
        if f == "D":
            return
        fc.ret(0, 0, 1, 1, self.cor)
        self.perna(fc, parte, f)
        if f != "U":
            if self.barra:
                fc.ret(0, self.fim - 0.05, 1, self.fim, self.barra)
            fc.manter_ate(self.fim)

    def perna(self, fc, parte, f):
        pass


def sol(fc, cx, cy, r, fundo, sol_cor=(250, 196, 70), mar=(60, 120, 190)):
    """The Porto Solaris emblem: a half sun over waves inside a round badge (r in face widths)."""
    fc.circulo(cx, cy, r, fundo)
    w = fc.w
    x, y, rr = cx * w, cy * fc.h, r * w
    # half sun
    fc.d.pieslice([x - rr * 0.55, y - rr * 0.45, x + rr * 0.55, y + rr * 0.65], 180, 360, fill=rgb(sol_cor) + (255,))
    for i in range(7):
        ang = math.pi + (i + 0.5) * math.pi / 7
        fc.d.line([(x + math.cos(ang) * rr * 0.62, y + 0.1 * rr + math.sin(ang) * rr * 0.62),
                   (x + math.cos(ang) * rr * 0.82, y + 0.1 * rr + math.sin(ang) * rr * 0.82)], fill=rgb(sol_cor) + (255,), width=max(1, int(rr * 0.09)))
    for k in range(3):
        yy = y + rr * (0.22 + 0.2 * k)
        pts = [(x - rr * 0.7 + i * rr * 0.1, yy + math.sin(i * 1.3) * rr * 0.05) for i in range(15)]
        fc.d.line(pts, fill=rgb(mar) + (255,), width=max(1, int(rr * 0.09)))


class CamisetaPorto(Camisa):
    """camisa_porto: sunset tee with the Porto Solaris badge."""
    cor = (230, 108, 74)
    punho = (204, 86, 58)

    def corpo(self, fc, f):
        gola = (196, 78, 52)
        if f == "F":
            fc.elipse(0.5, 0.0, 0.2, 0.12, gola)
            fc.elipse(0.5, -0.01, 0.15, 0.085, self.cor)
            sol(fc, 0.5, 0.42, 0.2, (246, 234, 210))
            fc.texto("PORTO SOLARIS", 0.5, 0.71, 0.085, (246, 234, 210))
            fc.ret(0, 0.93, 1, 1, gola)
        elif f == "B":
            fc.elipse(0.5, 0.0, 0.18, 0.06, gola)
            fc.texto("SOLARIS", 0.5, 0.22, 0.075, (246, 234, 210))
            fc.ret(0, 0.93, 1, 1, gola)
        elif f in "LR":
            fc.ret(0, 0.93, 1, 1, gola)


class Mecanico(Camisa):
    """camisa_mecanico: the top of a mechanic's overall."""
    cor = (64, 94, 130)
    manga = "longa"
    punho = (50, 74, 104)

    def corpo(self, fc, f):
        escuro = rgb(self.cor, 0.72)
        if f == "F":
            # collar points
            fc.poligono([(0.3, 0), (0.5, 0), (0.42, 0.16)], escuro)
            fc.poligono([(0.7, 0), (0.5, 0), (0.58, 0.16)], escuro)
            # zip
            fc.ret(0.485, 0.04, 0.515, 1, (60, 60, 66))
            fc.costura([(0.5, 0.06), (0.5, 0.98)], (200, 204, 210), larg=0.018, a=230, passo=0.025)
            fc.ret(0.47, 0.13, 0.53, 0.2, (210, 214, 220))
            for x0 in (0.1, 0.6):
                fc.ret(x0, 0.28, x0 + 0.3, 0.52, rgb(self.cor, 0.92))
                fc.ret(x0, 0.28, x0 + 0.3, 0.35, escuro)
                fc.costura([(x0 + 0.02, 0.37), (x0 + 0.02, 0.5), (x0 + 0.28, 0.5), (x0 + 0.28, 0.37)], (150, 170, 196), a=150)
            # name patch (wearer's left chest: the viewer's right)
            fc.ret(0.6, 0.18, 0.9, 0.26, (240, 236, 226), r=0.03)
            fc.texto("PORTO", 0.75, 0.22, 0.06, (178, 46, 40))
            fc.ret(0, 0.9, 1, 1, escuro)
            for cx, cy, r in ((0.25, 0.72, 0.06), (0.32, 0.78, 0.035), (0.8, 0.66, 0.045)):
                fc.circulo(cx, cy, r, (30, 30, 34), a=45)
        elif f == "B":
            fc.texto("OFICINA", 0.5, 0.3, 0.15, (236, 226, 200))
            fc.texto("SOLARIS", 0.5, 0.45, 0.09, (236, 226, 200))
            fc.ret(0, 0.9, 1, 1, escuro)
        elif f in "LR":
            fc.ret(0, 0.9, 1, 1, escuro)
            fc.costura([(0.5, 0), (0.5, 0.9)], (150, 170, 196), a=120)

    def manga_extra(self, fc, parte, f):
        if f == fora(parte):
            fc.costura([(0.5, 0), (0.5, 0.82)], (150, 170, 196), a=120)
        if f == "F" and parte == "dir":
            fc.circulo(0.5, 0.6, 0.12, (30, 30, 34), a=40)


class Corrida(Camisa):
    """camisa_corrida: racing jacket, red with white shoulders and black side stripes."""
    cor = (196, 36, 40)
    manga = "longa"
    punho = (28, 28, 30)

    def corpo(self, fc, f):
        branco, preto = (240, 238, 232), (28, 28, 30)
        if f in "FB":
            fc.poligono([(0, 0), (1, 0), (1, 0.16), (0.7, 0.24), (0.3, 0.24), (0, 0.16)], branco)
            fc.linha([(0, 0.17), (0.3, 0.25), (0.7, 0.25), (1, 0.17)], preto, larg=0.025)
            fc.ret(0, 0.92, 1, 1, preto)
        if f == "F":
            fc.ret(0.3, 0, 0.7, 0.06, preto)
            fc.ret(0.488, 0.06, 0.512, 0.92, (40, 40, 44))
            fc.ret(0.47, 0.07, 0.53, 0.13, (200, 204, 210))
            # number on the wearer's right chest, a chequered flag on the left
            fc.ret(0.1, 0.32, 0.4, 0.5, preto, r=0.03)
            fc.texto("07", 0.25, 0.41, 0.13, branco)
            q = 0.05
            for i in range(5):
                for j in range(4):
                    fc.ret(0.6 + i * q, 0.33 + j * q, 0.6 + (i + 1) * q, 0.33 + (j + 1) * q, preto if (i + j) % 2 else branco)
            fc.ret(0.1, 0.58, 0.4, 0.64, (246, 200, 60), r=0.02)
            fc.texto("TURBO", 0.25, 0.61, 0.045, preto)
        elif f == "B":
            fc.texto("SOLARIS", 0.5, 0.36, 0.13, branco)
            fc.texto("RACING", 0.5, 0.5, 0.08, branco)
            fc.texto("07", 0.5, 0.72, 0.2, preto)
        elif f in "LR":
            fc.ret(0.3, 0, 0.7, 1, preto)
            fc.ret(0.42, 0, 0.58, 1, branco)
        elif f == "U":
            fc.ret(0, 0, 1, 1, branco)

    def manga_extra(self, fc, parte, f):
        if f == fora(parte):
            fc.ret(0.3, 0, 0.7, 1, (240, 238, 232))
            fc.ret(0.46, 0, 0.54, 1, (28, 28, 30))
        elif f == "U":
            fc.ret(0, 0, 1, 1, (240, 238, 232))
        elif f in "FB":
            fc.ret(0, 0, 1, 0.12, (240, 238, 232))


def flor(fc, cx, cy, r, petala, miolo):
    for i in range(5):
        ang = i * 2 * math.pi / 5 - math.pi / 2
        fc.circulo(cx + math.cos(ang) * r * 0.55, cy + math.sin(ang) * r * 0.55 * fc.w / fc.h, r * 0.5, petala)
    fc.circulo(cx, cy, r * 0.22, miolo)


def folha(fc, cx, cy, r, ang, cor):
    pts = []
    for i in range(13):
        t = i / 12
        lx = (t - 0.5) * 2 * r
        ly = math.sin(t * math.pi) * r * 0.42
        pts.append((lx, ly))
    for i in range(12, -1, -1):
        t = i / 12
        pts.append(((t - 0.5) * 2 * r, -math.sin(t * math.pi) * r * 0.42))
    ca, sa = math.cos(ang), math.sin(ang)
    fc.poligono([(cx + (x * ca - y * sa), cy + (x * sa + y * ca) * fc.w / fc.h) for x, y in pts], cor)


class Praia(Camisa):
    """camisa_praia: teal beach shirt with hibiscus flowers, open V collar."""
    cor = (28, 146, 156)
    punho = (22, 120, 130)

    def estampa(self, fc, semente):
        rng = random.Random(semente)
        n = int(7 * fc.w * fc.h / (128 * S * 128 * S)) + 3
        for _ in range(n):
            x, y = rng.uniform(0, 1), rng.uniform(0, 1)
            folha(fc, x + 0.08, y + 0.05, 0.13, rng.uniform(0, math.pi), (24, 104, 70))
        for _ in range(n):
            x, y = rng.uniform(0, 1), rng.uniform(0, 1)
            flor(fc, x, y, rng.uniform(0.08, 0.12), rng.choice([(242, 96, 140), (250, 236, 220), (250, 150, 70)]), (250, 214, 80))

    def corpo(self, fc, f):
        self.estampa(fc, hash(("praia", f)) & 0xFFFF)
        if f == "F":
            fc.ret(0.47, 0.3, 0.53, 1, rgb(self.cor, 0.85))
            for y in (0.42, 0.58, 0.74, 0.9):
                fc.circulo(0.5, y, 0.025, (244, 240, 230))
            # lapels along the V
            fc.poligono([(0.26, 0), (0.36, 0), (0.5, 0.32), (0.44, 0.34)], rgb(self.punho))
            fc.poligono([(0.74, 0), (0.64, 0), (0.5, 0.32), (0.56, 0.34)], rgb(self.punho))
        elif f == "B":
            fc.ret(0.25, 0, 0.75, 0.07, rgb(self.punho))

    def tronco(self, fc, f):
        super().tronco(fc, f)
        if f == "F":
            fc.apagar(lambda x, y: (y < 0.3) & (np.abs(x - 0.5) < 0.14 * (1 - y / 0.3)))

    def manga_extra(self, fc, parte, f):
        self.estampa(fc, hash(("praia", parte, f)) & 0xFFFF)


class Moletom(Camisa):
    """camisa_moletom: sage green hoodie, kangaroo pocket, hood on the back."""
    cor = (88, 124, 98)
    manga = "longa"
    punho = (70, 102, 80)

    def corpo(self, fc, f):
        escuro = rgb(self.cor, 0.78)
        if f in "FBLR":
            fc.ret(0, 0.87, 1, 1, self.punho)
            for i in range(24):
                x = (i + 0.5) / 24
                fc.linha([(x, 0.88), (x, 0.99)], rgb(self.punho, 0.8), larg=0.006, a=150)
        if f == "F":
            fc.elipse(0.5, 0.0, 0.26, 0.13, escuro)
            fc.elipse(0.5, -0.01, 0.17, 0.08, rgb(self.cor, 0.9))
            fc.poligono([(0.2, 0.56), (0.8, 0.56), (0.86, 0.86), (0.14, 0.86)], rgb(self.cor, 0.95))
            fc.linha([(0.2, 0.56), (0.8, 0.56), (0.86, 0.86), (0.14, 0.86), (0.2, 0.56)], escuro, larg=0.02)
            fc.linha([(0.2, 0.58), (0.16, 0.7), (0.14, 0.84)], rgb(self.cor, 0.6), larg=0.025)
            fc.linha([(0.8, 0.58), (0.84, 0.7), (0.86, 0.84)], rgb(self.cor, 0.6), larg=0.025)
            for x in (0.42, 0.58):
                fc.linha([(x, 0.08), (x + (0.01 if x > 0.5 else -0.01), 0.34)], (238, 230, 210), larg=0.025)
                fc.ret(x - 0.015, 0.33, x + 0.015, 0.38, (190, 194, 200))
            sol(fc, 0.72, 0.3, 0.07, rgb(self.cor, 0.85), sol_cor=(236, 220, 180), mar=(236, 220, 180))
        elif f == "B":
            fc.ret(0.16, 0.0, 0.84, 0.44, rgb(self.cor, 1.08), r=0.12)
            fc.linha([(0.5, 0.0), (0.5, 0.42)], escuro, larg=0.015, a=180)
            fc.linha([(0.18, 0.45), (0.5, 0.48), (0.82, 0.45)], (30, 40, 34), larg=0.03, a=70)
        elif f == "U":
            fc.elipse(0.5, 0.5, 0.3, 0.38, escuro)

    def manga_extra(self, fc, parte, f):
        if f != "U":
            fim = self.fim_manga()
            for i in range(10):
                x = (i + 0.5) / 10
                fc.linha([(x, fim - 0.05), (x, fim)], rgb(self.punho, 0.8), larg=0.012, a=150)


class Regata(Camisa):
    """camisa_regata: navy and white striped tank top (sailor stripes)."""
    cor = (240, 238, 232)
    manga = "nenhuma"

    def corpo(self, fc, f):
        azul = (36, 54, 98)
        if f in "FBLR":
            for i in range(10):
                y0 = 0.08 + i * 0.1
                fc.ret(0, y0, 1, y0 + 0.05, azul)
        if f == "F":
            fc.apagar(lambda x, y: ((x / 0.2) ** 2 + (y / 0.3) ** 2 < 1) | (((1 - x) / 0.2) ** 2 + (y / 0.3) ** 2 < 1)
                      | (((x - 0.5) / 0.2) ** 2 + (y / 0.18) ** 2 < 1))
        elif f == "B":
            fc.apagar(lambda x, y: ((x / 0.2) ** 2 + (y / 0.3) ** 2 < 1) | (((1 - x) / 0.2) ** 2 + (y / 0.3) ** 2 < 1)
                      | (((x - 0.5) / 0.2) ** 2 + (y / 0.1) ** 2 < 1))
        elif f in "LR":
            fc.apagar(lambda x, y: y < 0.3 - 0.06 * np.sin(x * math.pi))
        elif f == "U":
            fc.apagar(lambda x, y: ~(((x > 0.16) & (x < 0.32)) | ((x > 0.68) & (x < 0.84))))
            fc.ret(0.16, 0, 0.32, 1, azul, a=90)
            fc.ret(0.68, 0, 0.84, 1, azul, a=90)


class Xadrez(Camisa):
    """camisa_xadrez: red and black flannel."""
    cor = (176, 40, 42)
    manga = "longa"
    punho = (60, 24, 26)

    def xadrez(self, fc):
        a = np.array(fc.img).astype(float)
        h, w = a.shape[:2]
        y, x = np.mgrid[0:h, 0:w].astype(float)
        p = 22 * S
        vx = (x % p) < p * 0.38
        vy = (y % p) < p * 0.38
        k = np.ones((h, w))
        k[vx] *= 0.45
        k[vy] *= 0.45
        fino = (np.abs((x % p) - p * 0.7) < S * 0.8) | (np.abs((y % p) - p * 0.7) < S * 0.8)
        a[..., :3] *= k[..., None]
        a[fino, 0] = np.maximum(a[fino, 0], 200)
        a[fino, 1] = np.maximum(a[fino, 1], 160)
        a[fino, 2] = np.maximum(a[fino, 2], 70)
        a[..., 3] = np.where(np.array(fc.img)[..., 3] > 0, 255, 0)
        fc.img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

    def corpo(self, fc, f):
        self.xadrez(fc)
        if f == "F":
            fc.poligono([(0.3, 0), (0.5, 0), (0.42, 0.15)], self.punho)
            fc.poligono([(0.7, 0), (0.5, 0), (0.58, 0.15)], self.punho)
            fc.ret(0.47, 0.12, 0.53, 1, rgb(self.cor, 0.7))
            for y in (0.24, 0.42, 0.6, 0.78, 0.94):
                fc.circulo(0.5, y, 0.022, (230, 226, 214))
            for x0 in (0.12, 0.62):
                fc.contorno(x0, 0.26, x0 + 0.26, 0.48, self.punho, larg=0.018)
                fc.ret(x0, 0.26, x0 + 0.26, 0.31, self.punho)

    def manga_extra(self, fc, parte, f):
        self.xadrez(fc)


class Polo(Camisa):
    """camisa_polo: navy polo shirt of the car dealership."""
    cor = (34, 50, 88)
    punho = (28, 40, 72)

    def corpo(self, fc, f):
        branco = (236, 236, 230)
        if f == "F":
            fc.poligono([(0.26, 0), (0.5, 0.02), (0.4, 0.17), (0.28, 0.1)], rgb(self.cor, 1.15))
            fc.poligono([(0.74, 0), (0.5, 0.02), (0.6, 0.17), (0.72, 0.1)], rgb(self.cor, 1.15))
            fc.linha([(0.28, 0.1), (0.4, 0.17)], branco, larg=0.012)
            fc.linha([(0.72, 0.1), (0.6, 0.17)], branco, larg=0.012)
            fc.contorno(0.45, 0.02, 0.55, 0.32, rgb(self.cor, 0.75), larg=0.012)
            for y in (0.1, 0.18, 0.26):
                fc.circulo(0.5, y, 0.018, branco)
            sol(fc, 0.73, 0.34, 0.075, rgb(self.cor, 1.25))
        elif f == "B":
            fc.elipse(0.5, 0.0, 0.2, 0.07, rgb(self.cor, 1.15))
        elif f in "LR":
            fc.apagar(lambda x, y: (y > 0.9) & (np.abs(x - 0.5) < 0.04))

    def manga_extra(self, fc, parte, f):
        if f != "U":
            fim = self.fim_manga()
            fc.linha([(0, fim - 0.02), (1, fim - 0.02)], (236, 236, 230), larg=0.025)


# ---------------------------------------------------------------- trousers
class Jeans(Calca):
    """calca_jeans: indigo denim, brown belt, orange stitching."""
    cor = (46, 72, 122)
    cinto = (104, 66, 38)
    grao = 6
    sarja = 7.0
    laranja = (214, 140, 60)

    def quadril(self, fc, f):
        c = self.cintura
        if f == "F":
            fc.ret(0.44, c + 0.005, 0.56, c + 0.065, (196, 196, 200))
            fc.ret(0.47, c + 0.02, 0.53, c + 0.05, rgb(self.cinto))
            fc.costura([(0.08, c + 0.09), (0.22, c + 0.2)], self.laranja)
            fc.costura([(0.92, c + 0.09), (0.78, c + 0.2)], self.laranja)
            fc.costura([(0.55, c + 0.08), (0.55, 0.97)], self.laranja)
        elif f == "B":
            fc.costura([(0, c + 0.12), (0.5, c + 0.16), (1, c + 0.12)], self.laranja)
            fc.ret(0.12, c + 0.16, 0.38, 1, rgb(self.cor, 0.92))
            fc.ret(0.62, c + 0.16, 0.88, 1, rgb(self.cor, 0.92))
            fc.costura([(0.13, c + 0.17), (0.13, 1)], self.laranja)
            fc.costura([(0.87, c + 0.17), (0.87, 1)], self.laranja)

    def perna(self, fc, parte, f):
        if f == "F":
            a = np.array(fc.img).astype(float)
            h, w = a.shape[:2]
            y, x = np.mgrid[0:h, 0:w].astype(float)
            luz = np.exp(-(((x / w - 0.5) / 0.3) ** 2 + ((y / h - 0.3) / 0.2) ** 2)) * 14
            luz += np.exp(-(((x / w - 0.5) / 0.26) ** 2 + ((y / h - 0.5) / 0.05) ** 2)) * 8
            a[..., :3] += luz[..., None] * np.array([0.7, 0.85, 1.0])
            fc.img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
            rugas(fc, [0.48, 0.74], rgb(self.cor, 0.7), a=60)
        if f in (fora(parte), dentro(parte)):
            fc.costura([(0.5, 0), (0.5, self.fim)], self.laranja)
        if f in "FBLR":
            fc.costura([(0, self.fim - 0.045), (1, self.fim - 0.045)], self.laranja, a=230)
            fc.ret(0, self.fim - 0.03, 1, self.fim, rgb(self.cor, 0.8))


class MecanicoCalca(Calca):
    """calca_mecanico: the bottom of the mechanic's overall, knee pads and a thigh pocket."""
    cor = (64, 94, 130)
    barra = (50, 74, 104)

    def quadril(self, fc, f):
        fc.ret(0, self.cintura, 1, self.cintura + 0.07, rgb(self.cor, 0.75))

    def perna(self, fc, parte, f):
        escuro = rgb(self.cor, 0.75)
        if f == "F":
            fc.ret(0.14, 0.42, 0.86, 0.58, escuro, r=0.06)
            fc.costura([(0.18, 0.44), (0.82, 0.44), (0.82, 0.56), (0.18, 0.56), (0.18, 0.44)], (150, 170, 196), a=150)
            rugas(fc, [0.66], rgb(self.cor, 0.7))
        elif f == fora(parte):
            fc.ret(0.12, 0.16, 0.88, 0.38, rgb(self.cor, 0.9))
            fc.ret(0.12, 0.16, 0.88, 0.21, escuro)
            fc.costura([(0.15, 0.22), (0.15, 0.36), (0.85, 0.36), (0.85, 0.22)], (150, 170, 196), a=150)
            fc.ret(0.4, 0.42, 0.6, 0.48, (60, 62, 66))


class CorridaCalca(Calca):
    """calca_corrida: black racing trousers with red and white side stripes."""
    cor = (32, 32, 36)
    barra = (24, 24, 26)

    def quadril(self, fc, f):
        fc.ret(0, self.cintura, 1, self.cintura + 0.06, (196, 36, 40))

    def perna(self, fc, parte, f):
        if f == fora(parte):
            fc.ret(0.28, 0, 0.72, 1, (196, 36, 40))
            fc.ret(0.36, 0, 0.42, 1, (240, 238, 232))
            fc.ret(0.58, 0, 0.64, 1, (240, 238, 232))
        elif f == "F":
            fc.ret(0.1, 0.4, 0.9, 0.6, (46, 46, 52), r=0.08)
            fc.costura([(0.12, 0.42), (0.88, 0.42)], (110, 110, 118), a=150)
            fc.costura([(0.12, 0.58), (0.88, 0.58)], (110, 110, 118), a=150)


class Bermuda(Calca):
    """calca_bermuda: khaki cargo shorts to the knee."""
    cor = (192, 166, 120)
    cinto = (40, 56, 96)
    fim = 0.5

    def quadril(self, fc, f):
        if f == "F":
            fc.ret(0.45, self.cintura + 0.005, 0.55, self.cintura + 0.065, (210, 200, 170))

    def perna(self, fc, parte, f):
        if f in "FBLR":
            fc.ret(0, self.fim - 0.07, 1, self.fim, rgb(self.cor, 1.08))
            fc.linha([(0, self.fim - 0.07), (1, self.fim - 0.07)], rgb(self.cor, 0.75), larg=0.025)
        if f == fora(parte):
            fc.ret(0.14, 0.16, 0.86, 0.38, rgb(self.cor, 0.93))
            fc.ret(0.14, 0.16, 0.86, 0.21, rgb(self.cor, 0.8))
            fc.circulo(0.5, 0.19, 0.04, (90, 70, 50))
        if f == "F":
            rugas(fc, [0.3], rgb(self.cor, 0.72))


class Cargo(Calca):
    """calca_cargo: olive cargo trousers with flap pockets."""
    cor = (98, 106, 64)
    cinto = (30, 30, 32)
    barra = (84, 92, 54)

    def quadril(self, fc, f):
        if f == "F":
            fc.ret(0.43, self.cintura + 0.005, 0.57, self.cintura + 0.065, (170, 170, 176))

    def perna(self, fc, parte, f):
        escuro = rgb(self.cor, 0.76)
        if f == fora(parte):
            fc.ret(0.1, 0.3, 0.9, 0.56, rgb(self.cor, 0.94))
            fc.ret(0.1, 0.3, 0.9, 0.36, escuro)
            fc.costura([(0.13, 0.37), (0.13, 0.54), (0.87, 0.54), (0.87, 0.37)], rgb(self.cor, 1.3), a=150)
            fc.circulo(0.5, 0.33, 0.04, (40, 40, 40))
        if f == "F":
            fc.costura([(0, 0.47), (1, 0.47)], escuro, a=170)
            rugas(fc, [0.62, 0.78], escuro)


class Jogger(Calca):
    """calca_moletom: heather grey joggers with ribbed ankles and a drawstring."""
    cor = (150, 150, 156)
    grao = 11
    fim = MAO - 0.02

    def quadril(self, fc, f):
        fc.ret(0, self.cintura, 1, self.cintura + 0.08, rgb(self.cor, 0.86))
        if f == "F":
            fc.linha([(0.47, self.cintura + 0.04), (0.44, self.cintura + 0.17)], (236, 230, 214), larg=0.02)
            fc.linha([(0.53, self.cintura + 0.04), (0.56, self.cintura + 0.17)], (236, 230, 214), larg=0.02)

    def perna(self, fc, parte, f):
        if f in "FBLR":
            fc.ret(0, self.fim - 0.08, 1, self.fim, rgb(self.cor, 0.82))
            for i in range(10):
                x = (i + 0.5) / 10
                fc.linha([(x, self.fim - 0.075), (x, self.fim)], rgb(self.cor, 0.7), larg=0.012, a=150)
            rugas(fc, [self.fim - 0.13, self.fim - 0.2], rgb(self.cor, 0.75), a=70, semente=hash((parte, f)) & 255)
        if f == fora(parte):
            fc.costura([(0.5, 0), (0.5, self.fim - 0.08)], rgb(self.cor, 0.7))


class Saia(Calca):
    """calca_saia: short denim skirt."""
    cor = (80, 112, 162)
    cinto = (66, 94, 140)
    grao = 6
    sarja = 6.0
    fim = 0.4

    def quadril(self, fc, f):
        if f == "F":
            fc.circulo(0.5, self.cintura + 0.035, 0.035, (196, 196, 200))
            fc.costura([(0.5, self.cintura + 0.08), (0.5, 1)], (214, 140, 60))

    def perna(self, fc, parte, f):
        if f in "FBLR":
            fc.costura([(0, self.fim - 0.05), (1, self.fim - 0.05)], (214, 140, 60), a=220)
            rng = random.Random(hash((parte, f)) & 255)
            for i in range(26):
                x = (i + rng.random()) / 26
                fc.linha([(x, self.fim - 0.01), (x + rng.uniform(-0.01, 0.01), self.fim + 0.02)], (210, 220, 236), larg=0.012, a=200)
        if f == "F":
            rugas(fc, [0.25], rgb(self.cor, 0.75))


CAMISAS = {"porto": CamisetaPorto(), "mecanico": Mecanico(), "corrida": Corrida(), "praia": Praia(),
           "moletom": Moletom(), "regata": Regata(), "xadrez": Xadrez(), "polo": Polo()}
CALCAS = {"jeans": Jeans(), "mecanico": MecanicoCalca(), "corrida": CorridaCalca(), "bermuda": Bermuda(),
          "cargo": Cargo(), "moletom": Jogger(), "saia": Saia()}

# shoes (the colours must match Shared/Aparencia.luau): upper, sole, detail, style
SAPATOS = {
    "tenis_branco": ((240, 240, 236), (206, 170, 118), (70, 120, 200), "tenis"),
    "tenis_vermelho": ((200, 40, 44), (244, 244, 240), (244, 244, 240), "tenis"),
    "tenis_preto": ((40, 40, 44), (244, 244, 240), (220, 220, 220), "tenis"),
    "skate": ((44, 70, 140), (244, 244, 240), (250, 200, 60), "tenis"),
    "bota": ((112, 72, 42), (44, 34, 28), (210, 180, 120), "bota"),
    "chinelo": ((240, 240, 236), (40, 120, 200), (240, 240, 236), "chinelo"),
}


def molde(peca):
    """The full 585x559 template of a piece."""
    big = Image.new("RGBA", (TW * S, TH * S), (0, 0, 0, 0))
    for parte, reg in REGIOES.items():
        for f, (x, y, w, h) in reg.items():
            big.paste(peca.face(parte, f, w * S, h * S), (x * S, y * S))
    return big.resize((TW, TH), Image.LANCZOS)


# ---------------------------------------------------------------- faces
TINTA = (36, 26, 24)


class Rosto:
    def __init__(self, n=512):
        self.n = n
        self.img = Image.new("RGBA", (n * 2, n * 2), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self.k = n * 2

    def p(self, x, y):
        return (x * self.k, y * self.k)

    def olho(self, cx, cy, rx=0.034, ry=0.058, brilho=True):
        k = self.k
        self.d.ellipse([(cx - rx) * k, (cy - ry) * k, (cx + rx) * k, (cy + ry) * k], fill=TINTA + (255,))
        if brilho:
            r = rx * 0.42
            self.d.ellipse([(cx + rx * 0.15 - r) * k, (cy - ry * 0.45 - r) * k, (cx + rx * 0.15 + r) * k, (cy - ry * 0.45 + r) * k], fill=(255, 255, 255, 255))

    def arco(self, cx, cy, rx, ry, a0, a1, larg=0.02, cor=TINTA):
        k = self.k
        self.d.arc([(cx - rx) * k, (cy - ry) * k, (cx + rx) * k, (cy + ry) * k], a0, a1, fill=cor + (255,), width=int(larg * k))
        # round caps
        for a in (a0, a1):
            t = math.radians(a)
            x, y = cx + rx * math.cos(t) - 0 * larg, cy + ry * math.sin(t)
            r = larg / 2
            # the arc's stroke is centred inside the box edge; nudge the cap inward
            x -= math.cos(t) * r
            y -= math.sin(t) * r * (ry / rx if rx else 1) * 0 + math.sin(t) * r
            self.d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=cor + (255,))

    def sorriso(self, cx=0.5, cy=0.56, rx=0.11, ry=0.07, larg=0.022):
        self.arco(cx, cy - ry, rx, ry, 25, 155, larg)

    def bochechas(self, a=90):
        k = self.k
        for cx in (0.3, 0.7):
            self.d.ellipse([(cx - 0.055) * k, (0.535 - 0.03) * k, (cx + 0.055) * k, (0.535 + 0.03) * k], fill=(240, 110, 120, a))

    def sobrancelha(self, x0, y0, x1, y1, larg=0.018):
        self.d.line([self.p(x0, y0), self.p(x1, y1)], fill=TINTA + (255,), width=int(larg * self.k))
        for x, y in ((x0, y0), (x1, y1)):
            r = larg / 2
            self.d.ellipse([(x - r) * self.k, (y - r) * self.k, (x + r) * self.k, (y + r) * self.k], fill=TINTA + (255,))

    def final(self):
        bochecha = self.img.filter(ImageFilter.GaussianBlur(0))
        return bochecha.resize((self.n, self.n), Image.LANCZOS)


def rosto(nome):
    r = Rosto()
    E, D, Y = 0.385, 0.615, 0.43
    if nome == "sorriso":
        r.olho(E, Y), r.olho(D, Y)
        r.sorriso()
    elif nome == "alegre":
        r.olho(E, Y, 0.036, 0.062), r.olho(D, Y, 0.036, 0.062)
        k = r.k
        r.d.chord([0.37 * k, 0.45 * k, 0.63 * k, 0.66 * k], 0, 180, fill=TINTA + (255,))
        r.d.chord([0.43 * k, 0.56 * k, 0.57 * k, 0.65 * k], 180, 360, fill=(226, 96, 110, 255))
        r.d.rectangle([0.4 * k, 0.555 * k, 0.6 * k, 0.575 * k], fill=(255, 255, 255, 255))
        r.d.rectangle([0.37 * k, 0.53 * k, 0.63 * k, 0.555 * k], fill=(0, 0, 0, 0))
        r.bochechas(70)
    elif nome == "piscada":
        r.olho(E, Y)
        r.arco(D, Y + 0.02, 0.045, 0.035, 200, 340, 0.02)
        r.sobrancelha(E - 0.05, Y - 0.1, E + 0.04, Y - 0.115)
        r.arco(0.52, 0.5, 0.1, 0.06, 20, 120, 0.022)
    elif nome == "focado":
        r.olho(E, Y + 0.01, 0.034, 0.045), r.olho(D, Y + 0.01, 0.034, 0.045)
        r.sobrancelha(E - 0.06, Y - 0.085, E + 0.05, Y - 0.045, 0.024)
        r.sobrancelha(D + 0.06, Y - 0.085, D - 0.05, Y - 0.045, 0.024)
        r.arco(0.5, 0.52, 0.08, 0.035, 20, 160, 0.02)
    elif nome == "oculos":
        k = r.k
        for cx in (E - 0.01, D + 0.01):
            r.d.rounded_rectangle([(cx - 0.085) * k, (Y - 0.055) * k, (cx + 0.085) * k, (Y + 0.06) * k], radius=0.035 * k, fill=(22, 26, 42, 255), outline=TINTA + (255,), width=int(0.012 * k))
            r.d.polygon([((cx - 0.05) * k, (Y - 0.045) * k), ((cx - 0.02) * k, (Y - 0.045) * k), ((cx - 0.065) * k, (Y + 0.045) * k), ((cx - 0.08) * k, (Y + 0.03) * k)], fill=(150, 170, 220, 160))
        r.d.line([((E + 0.075) * k, (Y - 0.03) * k), ((D - 0.075) * k, (Y - 0.03) * k)], fill=TINTA + (255,), width=int(0.016 * k))
        r.sorriso(0.5, 0.57, 0.1, 0.06)
    elif nome == "tranquilo":
        r.arco(E, Y + 0.02, 0.042, 0.035, 200, 340, 0.02)
        r.arco(D, Y + 0.02, 0.042, 0.035, 200, 340, 0.02)
        r.bochechas(110)
        r.sorriso(0.5, 0.56, 0.09, 0.06)
    elif nome == "sardas":
        r.olho(E, Y), r.olho(D, Y)
        r.arco(E, Y - 0.07, 0.05, 0.025, 200, 340, 0.014)
        r.arco(D, Y - 0.07, 0.05, 0.025, 200, 340, 0.014)
        r.sorriso()
        k = r.k
        for cx in (0.31, 0.69):
            for dx, dy in ((-0.03, -0.01), (0.0, 0.012), (0.03, -0.006), (-0.012, 0.03), (0.022, 0.028)):
                x, y, rr = cx + dx, 0.53 + dy, 0.0075
                r.d.ellipse([(x - rr) * k, (y - rr) * k, (x + rr) * k, (y + rr) * k], fill=(150, 90, 60, 220))
    elif nome == "surpreso":
        for cx in (E, D):
            k = r.k
            rr = 0.042
            r.d.ellipse([(cx - rr) * k, (Y - rr) * k, (cx + rr) * k, (Y + rr) * k], fill=TINTA + (255,))
            r.d.ellipse([(cx + 0.008 - 0.016) * k, (Y - 0.02 - 0.016) * k, (cx + 0.008 + 0.016) * k, (Y - 0.02 + 0.016) * k], fill=(255, 255, 255, 255))
            r.arco(cx, Y - 0.075, 0.045, 0.025, 200, 340, 0.016)
        k = r.k
        r.d.ellipse([0.47 * k, 0.53 * k, 0.53 * k, 0.61 * k], fill=TINTA + (255,))
    elif nome == "bigode":
        r.olho(E, Y), r.olho(D, Y)
        r.sobrancelha(E - 0.055, Y - 0.08, E + 0.045, Y - 0.09, 0.028)
        r.sobrancelha(D + 0.055, Y - 0.08, D - 0.045, Y - 0.09, 0.028)
        r.sorriso(0.5, 0.6, 0.09, 0.05)
        k = r.k
        bigode = (70, 44, 30, 255)
        for lado in (-1, 1):
            pts = []
            for i in range(21):
                t = i / 20
                x = 0.5 + lado * (0.005 + t * 0.13)
                y = 0.525 - math.sin(t * math.pi) * 0.022 + (0.03 * t * t if t > 0.7 else 0) - (0.02 * (t - 0.85) / 0.15 if t > 0.85 else 0)
                pts.append((x * k, y * k))
            for i in range(20, -1, -1):
                t = i / 20
                x = 0.5 + lado * (0.005 + t * 0.13)
                y = 0.525 + 0.035 * math.sin(min(1, t * 1.15) * math.pi) * (1 - t * 0.5) + 0.004
                pts.append((x * k, y * k))
            r.d.polygon(pts, fill=bigode)
    else:
        raise KeyError(nome)
    return r.final()


ROSTOS = ["sorriso", "alegre", "piscada", "focado", "oculos", "tranquilo", "sardas", "surpreso", "bigode"]


# ---------------------------------------------------------------- icons (atlas) and the check sheet
def faces_de(template):
    """Crop the faces of a 585x559 template (at 1x)."""
    out = {}
    for parte, reg in REGIOES.items():
        for f, (x, y, w, h) in reg.items():
            out[(parte, f)] = template.crop((x, y, x + w, y + h))
    return out


def frente(template, tipo, costas=False):
    """The piece seen from the front (or the back), arms/legs hanging: a flat lay."""
    fs = faces_de(template)
    f = "B" if costas else "F"
    if tipo == "camisa":
        img = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
        img.alpha_composite(fs[("esq" if costas else "dir", f)], (0, 0))
        img.alpha_composite(fs[("tronco", f)], (64, 0))
        img.alpha_composite(fs[("dir" if costas else "esq", f)], (192, 0))
        return img
    img = Image.new("RGBA", (128, 158), (0, 0, 0, 0))
    img.alpha_composite(fs[("tronco", f)].crop((0, 98, 128, 128)), (0, 0))
    img.alpha_composite(fs[("esq" if costas else "dir", f)], (0, 30))
    img.alpha_composite(fs[("dir" if costas else "esq", f)], (64, 30))
    return img


def sapato_lado(cores, w=128, h=128):
    cab, sola, det, estilo = cores
    img = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k = w * S
    if estilo == "chinelo":
        d.rounded_rectangle([0.12 * k, 0.6 * k, 0.88 * k, 0.68 * k], radius=0.03 * k, fill=rgb(sola) + (255,))
        d.line([(0.3 * k, 0.6 * k), (0.42 * k, 0.48 * k), (0.62 * k, 0.6 * k)], fill=rgb(cab) + (255,), width=int(0.04 * k))
    else:
        topo = 0.22 if estilo == "bota" else 0.42
        d.rounded_rectangle([0.14 * k, topo * k, 0.62 * k, 0.66 * k], radius=0.06 * k, fill=rgb(cab) + (255,))
        d.rounded_rectangle([0.14 * k, 0.48 * k, 0.88 * k, 0.66 * k], radius=0.09 * k, fill=rgb(cab) + (255,))
        d.rounded_rectangle([0.1 * k, 0.64 * k, 0.9 * k, 0.74 * k], radius=0.04 * k, fill=rgb(sola) + (255,))
        if estilo == "bota":
            for i in range(4):
                y = (0.3 + i * 0.07) * k
                d.line([(0.5 * k, y), (0.62 * k, y + 0.03 * k)], fill=rgb(det) + (255,), width=int(0.018 * k))
        else:
            d.line([(0.3 * k, 0.6 * k), (0.48 * k, 0.5 * k)], fill=rgb(det) + (255,), width=int(0.035 * k))
            d.line([(0.38 * k, 0.62 * k), (0.56 * k, 0.52 * k)], fill=rgb(det) + (255,), width=int(0.035 * k))
            for i in range(3):
                x = (0.52 + i * 0.07) * k
                d.line([(x, 0.47 * k), (x + 0.04 * k, 0.5 * k)], fill=(250, 250, 250, 255) if sum(cab) < 400 else (90, 90, 96, 255), width=int(0.016 * k))
        d.rounded_rectangle([0.14 * k, topo * k, 0.62 * k, 0.66 * k], radius=0.06 * k, outline=rgb(cab, 0.6) + (255,), width=int(0.012 * k))
    return img.resize((w, h), Image.LANCZOS)


def caber(img, w, h, margem=10):
    k = min((w - 2 * margem) / img.width, (h - 2 * margem) / img.height)
    im = img.resize((max(1, int(img.width * k)), max(1, int(img.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.alpha_composite(im, ((w - im.width) // 2, (h - im.height) // 2))
    return out


ORDEM_ICONES = [("camisa", i) for i in CAMISAS] + [("calca", i) for i in CALCAS] + [("sapato", i) for i in SAPATOS]


def atlas(moldes):
    out = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for n, (tipo, i) in enumerate(ORDEM_ICONES):
        if tipo == "sapato":
            icone = caber(sapato_lado(SAPATOS[i]), 128, 128, 4)
        else:
            icone = caber(frente(moldes[(tipo, i)], tipo), 128, 128, 8)
        out.alpha_composite(icone, ((n % 8) * 128, (n // 8) * 128))
    return out


PELE = (214, 160, 118)


def boneco(camisa, calca, sapato, rosto_img, costas=False):
    """Flat front/back of a blocky character wearing the pieces (only for checking the art)."""
    img = Image.new("RGBA", (256, 360), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # skin
    d.rounded_rectangle([82, 4, 174, 80], radius=18, fill=PELE + (255,))
    d.rectangle([64, 84, 192, 212], fill=PELE + (255,))
    d.rectangle([0, 84, 64, 212], fill=PELE + (255,))
    d.rectangle([192, 84, 256, 212], fill=PELE + (255,))
    d.rectangle([64, 212, 192, 340], fill=PELE + (255,))
    if not costas:
        img.alpha_composite(rosto_img.resize((92, 92), Image.LANCZOS), (82, -4))
    fs_c, fs_p = faces_de(camisa), faces_de(calca)
    f = "B" if costas else "F"
    a, b = ("esq", "dir") if costas else ("dir", "esq")
    img.alpha_composite(fs_p[("tronco", f)], (64, 84))
    img.alpha_composite(fs_c[("tronco", f)], (64, 84))
    img.alpha_composite(fs_c[(a, f)], (0, 84))
    img.alpha_composite(fs_c[(b, f)], (192, 84))
    img.alpha_composite(fs_p[(a, f)], (64, 212))
    img.alpha_composite(fs_p[(b, f)], (128, 212))
    cab, sola, det, estilo = SAPATOS[sapato]
    if estilo != "chinelo":
        topo = 300 if estilo == "bota" else 318
        for x in (62, 126):
            d.rounded_rectangle([x, topo, x + 68, 344], radius=6, fill=rgb(cab) + (255,))
            d.rectangle([x - 1, 340, x + 69, 350], fill=rgb(sola) + (255,))
    else:
        for x in (62, 126):
            d.rectangle([x, 344, x + 68, 350], fill=rgb(sola) + (255,))
            d.line([(x + 20, 344), (x + 34, 326), (x + 48, 344)], fill=rgb(cab) + (255,), width=4)
    return img


def previa(moldes, rostos, destino):
    itens = [(c, "jeans", "tenis_branco") for c in CAMISAS] + [("porto", p, s) for p, s in zip(CALCAS, list(SAPATOS) * 2)]
    cols, cw, ch = 5, 300, 236
    linhas = (len(itens) + cols - 1) // cols
    folha = Image.new("RGB", (cols * cw, linhas * ch + 140), (236, 226, 204))
    d = ImageDraw.Draw(folha)
    f = ImageFont.truetype(FONTE, 14)
    for n, (c, p, s) in enumerate(itens):
        x0, y0 = (n % cols) * cw, (n // cols) * ch
        for k, costas in enumerate((False, True)):
            b = boneco(moldes[("camisa", c)], moldes[("calca", p)], s, rostos[ROSTOS[n % len(ROSTOS)]], costas).resize((128, 180), Image.LANCZOS)
            folha.paste(b, (x0 + 14 + k * 140, y0 + 32), b)
        d.text((x0 + 14, y0 + 8), f"{c} + {p} + {s}", font=f, fill=(60, 40, 30))
    for n, nome in enumerate(ROSTOS):
        x, y = 10 + n * 130, linhas * ch + 10
        d.ellipse([x, y, x + 110, y + 110], fill=PELE)
        im = rostos[nome].resize((130, 130), Image.LANCZOS)
        folha.paste(im, (x - 10, y - 10), im)
    folha.save(destino)


if __name__ == "__main__":
    pasta = sys.argv[1]
    FONTE = sys.argv[2] if len(sys.argv) > 2 else "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    os.makedirs(pasta, exist_ok=True)
    moldes = {}
    for i, p in CAMISAS.items():
        moldes[("camisa", i)] = molde(p)
        moldes[("camisa", i)].save(os.path.join(pasta, f"camisa_{i}.png"))
    for i, p in CALCAS.items():
        moldes[("calca", i)] = molde(p)
        moldes[("calca", i)].save(os.path.join(pasta, f"calca_{i}.png"))
    rostos = {}
    for nome in ROSTOS:
        rostos[nome] = rosto(nome)
        rostos[nome].save(os.path.join(pasta, f"rosto_{nome}.png"))
    atlas(moldes).save(os.path.join(pasta, "roupa_icones.png"))
    previa(moldes, rostos, os.path.join(pasta, "previa_roupas.png"))
    print("ok", pasta, len(moldes), "moldes,", len(rostos), "rostos")
