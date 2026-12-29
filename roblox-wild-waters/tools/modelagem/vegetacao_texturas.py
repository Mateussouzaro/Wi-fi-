"""vegetacao_texturas.py — painted texture atlases for the Emerald River vegetation (Story: WILD-AMBIENTE).

Pure PIL + numpy (runs inside Blender's Python or the system one). Every atlas is OPAQUE: Open Cloud GLB uploads become
MeshPart.TextureID only (no SurfaceAppearance, no AlphaMode, DoubleSided off; probed 2026-12-13), and alpha-blended
TextureIDs self-sort badly and drop shadows. So foliage silhouettes are cut in the geometry and the texture fills them.

Tree atlas (1024², one per species, + a tinted twin for runtime TextureID variety):
  u 0.00-0.25  bark strip (CC0 bark photo tiled 4x up the trunk, darker/mossy base)   -> trunk and branch UVs
  u 0.25-1.00  3 cols x 4 rows of 256 px foliage tiles; row 0 (top) brightest -> row 3 darkest (fake crown AO)
Shore atlas (1024²): blades (grass green, grass dry, reed, cattail leaf) | 2 fern fronds | lily pad + petal | cattail
head + stem. UV helpers: TILE(col,row) and SHORE[name] give (u0, v0, u1, v1) in Blender UV space (v up).
"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 1024
HERE = os.path.dirname(os.path.abspath(__file__))
CC0 = os.path.join(HERE, "..", "..", "assets", "fonte", "texturas_cc0")
BRILHO = (1.24, 1.1, 0.95, 0.8)          # foliage tile rows, top -> bottom of the crown


def TILE(col, row, inset=3 / N):
    u0 = 0.25 + col * 0.25; v1 = 1 - row * 0.25
    return (u0 + inset, v1 - 0.25 + inset, u0 + 0.25 - inset, v1 - inset)


BARK_UV = (2 / N, 0.0, 0.25 - 2 / N, 1.0)
SHORE = {  # name -> (u0, v0, u1, v1)
    "grama": (0.0, 0.5, 0.125, 1.0), "grama_seca": (0.125, 0.5, 0.25, 1.0), "junco": (0.25, 0.5, 0.375, 1.0),
    "taboa_folha": (0.375, 0.5, 0.5, 1.0), "samambaia1": (0.5, 0.5, 0.75, 1.0), "samambaia2": (0.75, 0.5, 1.0, 1.0),
    "ninfeia": (0.0, 0.0, 0.25, 0.25), "petala": (0.25, 0.0, 0.375, 0.25), "miolo": (0.375, 0.0, 0.5, 0.25),
    "taboa": (0.5, 0.0, 0.625, 0.25), "haste": (0.625, 0.0, 0.75, 0.25), "talo_ninfeia": (0.75, 0.0, 0.875, 0.25),
}


def px(box):
    """Blender UV box -> PIL pixel box (x0, y0, x1, y1)."""
    u0, v0, u1, v1 = box
    return int(u0 * N), int((1 - v1) * N), int(u1 * N), int((1 - v0) * N)


def _jit(c, r, k=1.0):
    return tuple(int(max(0, min(255, v * k + r.uniform(-9, 9)))) for v in c)


def _noise(w, h, seed, scale=6, octaves=4):
    rs = np.random.RandomState(seed); out = np.zeros((h, w))
    for o in range(octaves):
        s = scale * 2 ** o
        g = rs.rand(s + 1, s + 1)
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        out += np.asarray(img, float) / 255 / 2 ** o
    return out / sum(1 / 2 ** o for o in range(octaves))


def bark_strip(img, kind, seed):
    """Bark strip into u 0-0.25. kind: 'abeto' (bark_brown_02), 'amieiro' (bark_willow_02), 'betula' (painted)."""
    W, H = 256, 1024
    if kind == "betula":
        r = random.Random(seed)
        n = _noise(W, H, seed, 5)
        base = np.stack([228 + 18 * n, 224 + 16 * n, 212 + 14 * n], -1)
        strip = Image.fromarray(base.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(strip)
        for _ in range(520):   # lenticels: short dark horizontal dashes
            x, y = r.uniform(-20, W), r.uniform(0, H); L = r.uniform(6, 34)
            d.line((x, y, x + L, y + r.uniform(-1.5, 1.5)), fill=_jit((52, 46, 42), r), width=r.choice((1, 2, 2, 3)))
        for _ in range(60):    # black diamond scars, more near the base
            y = H - abs(r.gauss(0, H * 0.35)); x = r.uniform(0, W); s = r.uniform(8, 26)
            d.polygon([(x - s, y), (x, y - s * 0.5), (x + s, y), (x, y + s * 0.5)], fill=_jit((30, 28, 26), r))
        strip = strip.filter(ImageFilter.GaussianBlur(0.6))
        a = np.asarray(strip, float)
    else:
        src = Image.open(os.path.join(CC0, "bark_brown_02_diff_1k.jpg" if kind == "abeto" else "bark_willow_02_diff_1k.jpg")).convert("RGB")
        tile = src.resize((W, W), Image.LANCZOS)
        strip = Image.new("RGB", (W, H))
        for k in range(4): strip.paste(tile, (0, k * W))
        a = np.asarray(strip, float)
        if kind == "abeto": a = a * np.array([0.92, 0.88, 0.86])
        else: a = a * np.array([0.78, 0.76, 0.74])          # greyer, colder conifer bark
    y = np.linspace(0, 1, H)[:, None, None]                              # 0 = top of strip (crown), 1 = base
    base = np.clip((y - 0.86) / 0.14, 0, 1)
    moss = np.array([70, 88, 44]) if kind != "betula" else np.array([82, 84, 70])
    a = a * (1 - 0.35 * base) + moss * 0.35 * base * (0.6 if kind == "betula" else 1)
    a = a * (0.9 + 0.1 * (1 - y))
    img.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (0, 0))


def _leaf(d, c, ang, L, wd, col, vein, pts=9):
    ca, sa = math.cos(ang), math.sin(ang); P = []
    for k in range(pts):
        t = k / (pts - 1)
        P.append((t * L, wd * math.sin(math.pi * t) ** 0.8 * (1 - 0.25 * t)))
    for k in range(pts - 2, 0, -1):
        t = k / (pts - 1)
        P.append((t * L, -wd * math.sin(math.pi * t) ** 0.8 * (1 - 0.25 * t)))
    d.polygon([(c[0] + x * ca - y * sa, c[1] + x * sa + y * ca) for x, y in P], fill=col)
    if vein: d.line((c[0], c[1], c[0] + L * 0.85 * ca, c[1] + L * 0.85 * sa), fill=vein, width=1)


def leaf_tile(img, box, species, level, seed):
    """Disc of overlapping leaves filling the tile (the card polygon is a jagged ~disc of radius 0.47 tile)."""
    r = random.Random(seed)
    x0, y0, x1, y1 = px(box); T = x1 - x0; c = ((x0 + x1) / 2, (y0 + y1) / 2)
    pal = {"betula": [(132, 158, 62), (150, 170, 70), (112, 140, 52), (168, 176, 84)],
           "amieiro": [(66, 98, 40), (78, 110, 44), (58, 86, 36), (92, 118, 52)]}[species]
    fundo = {"betula": (74, 96, 40), "amieiro": (44, 64, 30)}[species]
    k = BRILHO[level]
    d = ImageDraw.Draw(img)
    P = [(c[0] + T * 0.5 * (0.93 + 0.07 * r.random()) * math.cos(a), c[1] + T * 0.5 * (0.93 + 0.07 * r.random()) * math.sin(a))
         for a in [2 * math.pi * i / 40 for i in range(40)]]
    d.polygon(P, fill=_jit(fundo, r, k * 0.85))
    n = 230 if species == "betula" else 170
    for i in range(n):
        rr = T * 0.47 * math.sqrt(r.random()); a = r.uniform(0, 2 * math.pi)
        p = (c[0] + rr * math.cos(a), c[1] + rr * math.sin(a))
        luz = 0.78 + 0.32 * (-(p[1] - c[1]) / T + 0.5) + 0.12 * (-(p[0] - c[0]) / T)   # lit from the top-left
        depth = 0.72 + 0.38 * i / n                                                  # later = on top = brighter
        col = _jit(r.choice(pal), r, k * luz * depth)
        L = T * (0.075 if species == "betula" else 0.1) * r.uniform(0.8, 1.25)
        wd = L * (0.36 if species == "betula" else 0.48)
        ang = a + r.uniform(-0.9, 0.9)
        _leaf(d, p, ang, L, wd, col, _jit(col, r, 1.15) if species == "amieiro" else None)


def frond_tile(img, box, level, seed):
    """Spruce spray: twig up the middle, needles both sides; the frond strip maps u across, v along (base at bottom)."""
    r = random.Random(seed)
    x0, y0, x1, y1 = px(box); T = x1 - x0; cx = (x0 + x1) / 2
    k = BRILHO[level]
    d = ImageDraw.Draw(img)
    d.rectangle((x0, y0, x1, y1), fill=_jit((22, 40, 28), r, k * 0.8))
    pal = [(40, 74, 50), (48, 84, 56), (34, 64, 44), (58, 92, 58)]
    for i in range(1500):
        t = r.random() ** 0.8                     # along the spray, 0 = base (bottom of tile)
        y = y1 - t * T; half = T * 0.5 * (0.9 - 0.55 * t)
        s = r.choice((-1, 1)); x = cx + s * r.uniform(0, half * 0.5)
        L = T * r.uniform(0.05, 0.11) * (1 - 0.4 * t)
        a = -math.pi / 2 + s * r.uniform(0.5, 1.3)
        luz = 0.8 + 0.3 * (i / 1500) + (0.1 if s < 0 else 0)
        d.line((x, y, x + L * math.cos(a) * 1.4, y + L * math.sin(a)), fill=_jit(r.choice(pal), r, k * luz), width=2)
    d.line((cx, y1, cx, y0 + T * 0.04), fill=_jit((84, 62, 44), r, k), width=3)
    img.paste(img.crop((x0, y0, x1, y1)).filter(ImageFilter.GaussianBlur(0.5)), (x0, y0))


def tree_atlas(species, seed=1, tint=(1.0, 1.0, 1.0)):
    img = Image.new("RGB", (N, N), (30, 40, 26))
    bark_strip(img, species, seed)
    for row in range(4):
        for col in range(3):
            box = TILE(col, row, 0)
            if species == "abeto": frond_tile(img, box, row, seed * 100 + row * 3 + col)
            else: leaf_tile(img, box, species, row, seed * 100 + row * 3 + col)
    a = np.asarray(img, float)
    fol = np.zeros((N, N, 1)); fol[:, 256:] = 1
    a = a * (1 - fol) + a * np.array(tint) * fol
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def _blade(img, box, base, tip, seed, veins=True):
    r = random.Random(seed); x0, y0, x1, y1 = px(box)
    h = y1 - y0
    for y in range(y0, y1):
        t = (y1 - y) / h
        col = tuple(int(base[i] + (tip[i] - base[i]) * t) for i in range(3))
        ImageDraw.Draw(img).line((x0, y, x1 - 1, y), fill=col)
    if veins:
        d = ImageDraw.Draw(img)
        for _ in range(int((x1 - x0) / 5)):
            x = r.uniform(x0, x1); d.line((x, y0, x + r.uniform(-2, 2), y1), fill=_jit(tip, r, r.uniform(0.82, 1.1)), width=1)


def _fern(img, box, seed, col=(64, 104, 46)):
    r = random.Random(seed); x0, y0, x1, y1 = px(box); W, H = x1 - x0, y1 - y0; cx = (x0 + x1) / 2
    d = ImageDraw.Draw(img); d.rectangle((x0, y0, x1, y1), fill=(30, 50, 24))
    for i in range(34):
        t = i / 33; y = y1 - t * H * 0.97; L = W * 0.48 * (math.sin(math.pi * min(1, t * 1.15 + 0.08)) ** 0.7)
        for s in (-1, 1):
            for j in range(7):
                u = (j + 0.5) / 7; px_ = cx + s * u * L; py = y - u * L * 0.35
                _leaf(d, (px_ - s * L / 14, py), -math.pi / 2 + s * 0.35 - (0 if s > 0 else 0), L * 0.16, L * 0.06, _jit(col, r, 0.85 + 0.3 * t), None)
            d.line((cx, y, cx + s * L, y - L * 0.35), fill=_jit((58, 86, 38), r), width=2)
    d.line((cx, y1, cx, y0), fill=(86, 104, 50), width=3)


def shore_atlas(seed=7):
    img = Image.new("RGB", (N, N), (40, 56, 30))
    _blade(img, SHORE["grama"], (44, 66, 30), (118, 150, 70), seed)
    _blade(img, SHORE["grama_seca"], (96, 98, 52), (198, 178, 112), seed + 1)
    _blade(img, SHORE["junco"], (64, 80, 44), (140, 150, 92), seed + 2)
    _blade(img, SHORE["taboa_folha"], (58, 82, 42), (120, 140, 70), seed + 3)
    _fern(img, SHORE["samambaia1"], seed + 4)
    _fern(img, SHORE["samambaia2"], seed + 5, (84, 116, 50))
    r = random.Random(seed); d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = px(SHORE["ninfeia"]); c = ((x0 + x1) / 2, (y0 + y1) / 2); R = (x1 - x0) / 2
    for rr in range(int(R), 0, -1):
        k = 0.8 + 0.25 * rr / R
        d.ellipse((c[0] - rr, c[1] - rr, c[0] + rr, c[1] + rr), fill=_jit((66, 104, 48), r, k) if rr % 3 else (60, 98, 44))
    for i in range(26):
        a = 2 * math.pi * i / 26; d.line((c[0], c[1], c[0] + R * math.cos(a), c[1] + R * math.sin(a)), fill=(98, 132, 66), width=2)
    _blade(img, SHORE["petala"], (226, 196, 206), (252, 246, 246), seed + 6, False)
    _blade(img, SHORE["miolo"], (196, 150, 30), (240, 208, 70), seed + 7)
    _blade(img, SHORE["talo_ninfeia"], (70, 60, 40), (96, 110, 52), seed + 8, False)
    _blade(img, SHORE["haste"], (70, 88, 44), (112, 124, 66), seed + 9)
    x0, y0, x1, y1 = px(SHORE["taboa"]); n = _noise(x1 - x0, y1 - y0, seed, 8)
    img.paste(Image.fromarray(np.stack([88 + 34 * n, 56 + 22 * n, 34 + 14 * n], -1).astype(np.uint8)), (x0, y0))
    return img


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    for sp in ("abeto", "betula", "amieiro"):
        tree_atlas(sp).save(os.path.join(out, f"atlas_{sp}.png"))
    shore_atlas().save(os.path.join(out, "atlas_margem.png"))
