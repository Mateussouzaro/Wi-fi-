"""Generates the second map, the Vale do Crânio, east of the Kingdom of Aurélia and joined to it:
the ground (a farming valley ringed by hills, its west edge blending into Aurélia's east edge), the
fields, roads, a pond, the village Vila Espiga, the forested hill where the Giant Skull rests, and the
placement of trees, buildings and props (pieces of the same pack as the first map).

Writes src/ValeDados.lua and, when given a folder, the illustrated map picture mapa_vale.png
(drawn from the same data; the skull preview picture, if present there as cranio_icone.png, is pasted on it).

Usage: python3 tools/gen_vale.py [folder for the map picture]
"""
import math, os, re, sys
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
rng = np.random.default_rng(20261130)

# ------------------------------------------------------------------ the grid (4-stud cells, like the first map)
X0, Z0, NX, NZ = 372, -372, 161, 187          # x 372..1016, z -372..376 (column 0 overlaps Aurélia's last one)
xs = X0 + 4 * np.arange(NX) + 2.0
zs = Z0 + 4 * np.arange(NZ) + 2.0
X, Z = np.meshgrid(xs, zs)                      # [k, i]

VILA = (640.0, 150.0)
LAGO = (520.0, -90.0)
MORRO = (860.0, -40.0)
CRANIO = (888.0, -40.0)
PORTAO = (374.0, 205.0)
ESCALA_CRANIO = 60.0   # studs per skull unit (the cranium is ~2 units wide)


def ss(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def vnoise2(x, z, seed):
    xi, zi = np.floor(x).astype(np.int64), np.floor(z).astype(np.int64)
    fx, fz = x - xi, z - zi
    ux, uz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)

    def h(a, b):
        v = (a * 374761393 + b * 668265263 + seed * 1442695041) & 0xFFFFFFFF
        v = (v ^ (v >> 13)) * 1274126177 & 0xFFFFFFFF
        return ((v & 0xFFFF) / 32767.5) - 1.0
    return (h(xi, zi) * (1 - ux) * (1 - uz) + h(xi + 1, zi) * ux * (1 - uz) +
            h(xi, zi + 1) * (1 - ux) * uz + h(xi + 1, zi + 1) * ux * uz)


def fbm2(x, z, seed=1, oct=4):
    s, a, tot = 0.0, 1.0, 0.0
    for o in range(oct):
        s = s + a * vnoise2(x * 2 ** o, z * 2 ** o, seed + o)
        tot += a
        a *= 0.5
    return s / tot


# ------------------------------------------------------------------ heights
def aurelia_borda():
    s = open(os.path.join(RAIZ, 'src', 'TerrenoDados.lua')).read()
    alt = [int(v) for v in re.search(r'M.ALT = "([^"]+)"', s).group(1).split(',')]
    N = 187
    return np.array([(alt[k * N + 184] + alt[k * N + 185]) / 4.0 for k in range(N)])


H = 3.5 + 2.6 * fbm2(X / 110, Z / 110, 3)
rimN = 52 * (1 - ss((Z + 372) / 140)) * (0.75 + 0.5 * fbm2(X / 70 + 3, Z / 70, 5))
rimS = 34 * (1 - ss((376 - Z) / 110)) * (0.75 + 0.5 * fbm2(X / 60, Z / 60 + 7, 6))
rimE = 62 * (1 - ss((1016 - X) / 130)) * (0.80 + 0.4 * fbm2(X / 80 + 9, Z / 80, 7))
H = H + rimN + rimS + rimE
# the skull's hill, with a flat top under the skull
dM = np.hypot(X - MORRO[0], Z - MORRO[1])
H = H + 40 * np.clip(1 - (dM / 175) ** 2, 0, 1) ** 1.6
dC = np.hypot(X - CRANIO[0], Z - CRANIO[1])
topo = float(np.median(H[dC < 40]))
H = np.where(dC < 70, topo, np.where(dC < 100, topo + (H - topo) * ss((dC - 70) / 30), H))
# the west edge follows Aurélia's east edge, then opens into the valley
borda = aurelia_borda()[:, None]
w = ss((X - 372) / 130)
H = borda * (1 - w) + H * w
# the village: flat ground
dV = np.hypot(X - VILA[0], Z - VILA[1])
hV = 4.0
H = np.where(dV < 100, hV, np.where(dV < 140, hV + (H - hV) * ss((dV - 100) / 40), H))
# the pond
dL = np.hypot(X - LAGO[0], Z - LAGO[1])
H = np.where(dL < 46, np.minimum(H, -3.5 + 7.5 * (dL / 46) ** 2), H)
H = np.clip(H, -20, 70)

# ------------------------------------------------------------------ materials
MAT = np.full(H.shape, 'G')


def seg_dist(px, pz, a, b):
    ax, az = a
    bx, bz = b
    dx, dz = bx - ax, bz - az
    t = np.clip(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
    return np.hypot(px - (ax + t * dx), pz - (az + t * dz))


ESTRADAS = [
    [PORTAO, (430, 215), (520, 195), (590, 165), VILA],
    [VILA, (700, 110), (760, 50), (800, 0), (835, -30)],
    [VILA, (600, 60), (560, -20), (535, -55)],
    [VILA, (660, 230), (690, 320)],
]
dEst = np.full(H.shape, 1e9)
for linha in ESTRADAS:
    for a, b in zip(linha[:-1], linha[1:]):
        dEst = np.minimum(dEst, seg_dist(X, Z, a, b))

# fields: a patchwork of rectangles on the valley floor
bx = [420, 468, 522, 574, 628, 682, 736, 792]
bz = [-292, -246, -200, -150, -104, -58, -12, 34, 80, 126, 172, 218, 264, 310, 352]
bx = [v + rng.integers(-8, 9) for v in bx]
bz = [v + rng.integers(-8, 9) for v in bz]
TIPOS = np.array(['W', 'T', 'L', 'G', 'W', 'T'])
campo = np.zeros(H.shape, bool)
for a, b in zip(bx[:-1], bx[1:]):
    for c, d in zip(bz[:-1], bz[1:]):
        t = TIPOS[rng.integers(0, len(TIPOS))]
        dentro = (X > a + 3) & (X < b - 3) & (Z > c + 3) & (Z < d - 3)
        MAT[dentro] = t
        campo |= dentro
livre = (dV > 108) & (dL > 58) & (dM > 182) & (H < 13) & (H > -1)
MAT[~livre & campo] = 'G'
campo &= livre
# slopes: rock on the steep parts
gz, gx = np.gradient(H, 4.0)
inc = np.hypot(gx, gz)
MAT[(dM < 182) & (MAT == 'G')] = 'L'                      # the hill's forest floor
MAT[inc > 0.85] = 'R'
MAT[(inc > 0.55) & (H > 24)] = 'R'
MAT[dC < 68] = 'T'                                        # bare earth under the skull
MAT[(dV < 100)] = 'G'                                     # the village green
MAT[(dV >= 26) & (dV < 33)] = 'T'                         # a ring of beaten earth round the square
MAT[(dV < 26)] = 'C'                                      # the village square
MAT[dEst < 5.5] = 'M'
AGUA = np.where((dL < 52) & (H < 1.2), 1.2, -9999.0)

# ------------------------------------------------------------------ pieces (indices of MapaDados.OBJETOS)
ARVORES = [190, 191, 192, 193, 194, 195, 196]
ARV_P = np.array([2, 2, 1.5, 2, 2, 2, 1.0])
ARV_P = ARV_P / ARV_P.sum()
ARBUSTOS = [1, 2, 3, 5, 6, 7, 9, 10, 12, 13]


def altura(x, z):
    fi = (x - X0) / 4 - 0.5
    fk = (z - Z0) / 4 - 0.5
    i0, k0 = int(np.clip(math.floor(fi), 0, NX - 2)), int(np.clip(math.floor(fk), 0, NZ - 2))
    tx, tz = np.clip(fi - i0, 0, 1), np.clip(fk - k0, 0, 1)
    h = H[k0, i0] * (1 - tx) * (1 - tz) + H[k0, i0 + 1] * tx * (1 - tz) + H[k0 + 1, i0] * (1 - tx) * tz + H[k0 + 1, i0 + 1] * tx * tz
    return float(h)


def celula(x, z):
    i = int(np.clip((x - X0) // 4, 0, NX - 1))
    k = int(np.clip((z - Z0) // 4, 0, NZ - 1))
    return k, i


pecas = []
ocupado = []   # (x, z, r) kept clear


def livre_em(x, z, r):
    for (ox, oz, orr) in ocupado:
        if (x - ox) ** 2 + (z - oz) ** 2 < (r + orr) ** 2:
            return False
    return True


def por(obj, x, z, giro=None, esc=1.0, afundar=0.4, raio=0.0, y=None):
    if giro is None:
        giro = rng.uniform(0, 2 * math.pi)
    qy, qw = math.sin(giro / 2), math.cos(giro / 2)
    yy = (altura(x, z) - afundar) if y is None else y
    pecas.append('%d %.2f %.2f %.2f 0 %.5f 0 %.5f %.3f %.3f %.3f' % (obj, x, yy, z, qy, qw, esc, esc, esc))
    if raio > 0:
        ocupado.append((x, z, raio))


# the village (buildings facing the square)
CASAS = [(53, 66, -90), (82, 74, 0), (80, 52, -140), (79, 54, 145), (81, 58, 60), (84, 58, -40),
         (83, 44, 200), (145, 84, 25), (87, 72, 115)]
for obj, dist, ang in CASAS:
    a = math.radians(ang)
    x, z = VILA[0] + dist * math.cos(a), VILA[1] + dist * math.sin(a)
    giro = -a - math.pi / 2          # local -Z towards the square
    por(obj, x, z, giro, 1.0, 0.3, raio=18)
por(171, VILA[0] + 4, VILA[1] + 2, 0.4, 1.0, 0.2, raio=10)             # the well
ocupado.append((626, 130, 8))                                             # the village obelisk
for i, ang in enumerate((-20, 20, 175)):                                  # market stands
    a = math.radians(ang)
    por(169, VILA[0] + 27 * math.cos(a), VILA[1] + 27 * math.sin(a), -a + math.pi / 2, 1.0, 0.2, raio=6)
for _ in range(26):                                                       # barrels, crates, sacks around the houses
    a = rng.uniform(0, 2 * math.pi)
    d = rng.uniform(30, 46)
    x, z = VILA[0] + d * math.cos(a), VILA[1] + d * math.sin(a)
    if dEst[celula(x, z)] > 6 and livre_em(x, z, 3):
        por(int(rng.choice([159, 159, 119, 123, 143, 124, 138, 121])), x, z, None, 1.0, 0.1, raio=2)
por(172, 560, 172, math.radians(110), 1.0, 0.2, raio=4)                  # the sign at the entrance
for (a, b) in (((448, 222), (512, 205)), ((452, 205), (512, 189)), ((700, 124), (742, 80))):   # plank fences by the roads
    L = math.hypot(b[0] - a[0], b[1] - a[1])
    n = int(L // 13)
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    for j in range(n):
        t = (j + 0.5) / n
        x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        por(int(rng.choice([149, 150, 151])), x, z, -ang, 1.0, 0.3)

# keep the roads, the square, the pond, the skull top and the gate clear; and the fighting grounds:
# the clearing in front of the skull's jaw, the cultists' clearing on the road, the village obelisk
ocupado.append((CRANIO[0], CRANIO[1], 74))
ocupado.append((804, -36, 32))
ocupado.append((745, 55, 34))
ocupado.append((626, 130, 8))
ocupado.append((PORTAO[0], PORTAO[1], 30))
ocupado.append((VILA[0], VILA[1], 30))


def ok(x, z, r, chao=True):
    if not (X0 + 8 < x < X0 + 4 * NX - 8 and Z0 + 8 < z < Z0 + 4 * NZ - 8):
        return False
    k, i = celula(x, z)
    if dEst[k, i] < 9 or AGUA[k, i] > -9000 or (chao and MAT[k, i] in 'WTC' and dC[k, i] > 68):
        return False
    if np.hypot(x - LAGO[0], z - LAGO[1]) < 50:
        return False
    return livre_em(x, z, r)


def floresta(cx, cz, r0, r1, n, esc0, esc1, dmin, arbustos=0.6, frente=False):
    feitos, tent = 0, 0
    while feitos < n and tent < n * 40:
        tent += 1
        a = rng.uniform(0, 2 * math.pi)
        if frente and math.cos(a) < -0.6:      # the skull looks west over an open clearing
            continue
        d = math.sqrt(rng.uniform(r0 * r0, r1 * r1))
        x, z = cx + d * math.cos(a), cz + d * math.sin(a)
        if not ok(x, z, dmin):
            continue
        k, i = celula(x, z)
        if inc[k, i] > 1.1:
            continue
        por(int(rng.choice(ARVORES, p=ARV_P)), x, z, None, rng.uniform(esc0, esc1), 0.6, raio=dmin * 0.5)
        feitos += 1
        if rng.random() < arbustos:
            bx_, bz_ = x + rng.uniform(-9, 9), z + rng.uniform(-9, 9)
            if ok(bx_, bz_, 2):
                por(int(rng.choice(ARBUSTOS)), bx_, bz_, None, rng.uniform(0.9, 1.4), 0.3)


# a ring of big dark trees around the skull's jaw, then the hill's forest
floresta(CRANIO[0], CRANIO[1], 74, 98, 30, 1.5, 1.9, 13, 0.8, frente=True)
floresta(MORRO[0], MORRO[1], 95, 178, 150, 1.1, 1.6, 15, 0.6)
# the hills around the valley
cand = [(float(X[k, i]), float(Z[k, i])) for k in range(0, NZ, 2) for i in range(0, NX, 2)
        if 12 < H[k, i] < 48 and inc[k, i] < 0.8 and X[k, i] > 400]
rng.shuffle(cand)
n = 0
for (x, z) in cand:
    if n >= 190:
        break
    if ok(x + rng.uniform(-3, 3), z + rng.uniform(-3, 3), 14):
        por(int(rng.choice(ARVORES, p=ARV_P)), x, z, None, rng.uniform(0.9, 1.4), 0.6, raio=7)
        n += 1
# hedgerow trees along the field edges and a few lone trees in the meadows
for a in bx:
    for c, d in zip(bz[:-1], bz[1:]):
        if rng.random() < 0.45:
            x, z = a + rng.uniform(-2, 2), rng.uniform(c, d)
            if ok(x, z, 10, chao=False) and H[celula(x, z)] < 13:
                por(int(rng.choice(ARVORES, p=ARV_P)), x, z, None, rng.uniform(0.8, 1.2), 0.6, raio=5)
for _ in range(40):
    x, z = rng.uniform(420, 820), rng.uniform(-300, 340)
    k, i = celula(x, z)
    if MAT[k, i] == 'G' and ok(x, z, 14):
        por(int(rng.choice(ARVORES, p=ARV_P)), x, z, None, rng.uniform(0.9, 1.3), 0.6, raio=6)
# reeds around the pond
for j in range(22):
    a = 2 * math.pi * j / 22 + rng.uniform(-0.1, 0.1)
    x, z = LAGO[0] + 47 * math.cos(a), LAGO[1] + 47 * math.sin(a)
    por(int(rng.choice([23, 24, 25, 26, 27, 189])), x, z, None, rng.uniform(0.9, 1.3), 0.2)

# ------------------------------------------------------------------ the skull's place
yCranio = topo + 1.57 * ESCALA_CRANIO - 0.16 * ESCALA_CRANIO


# ------------------------------------------------------------------ write the module
def enc_alt(a):
    return ','.join(str(int(round(v * 2))) for v in a.ravel())


lua = ['-- ValeDados (generated by tools/gen_vale.py): the second map, the Vale do Crânio, east of Aurélia.',
       '-- Ground: a grid of NX x NZ cells of 4 studs from (X0, Z0); ALT = top of the ground (half-studs),',
       '-- MAT = G grass, L leafy grass, T earth, W wheat, M mud road, C cobblestone, R rock; AGUA = water',
       '-- surface (half-studs, -9999 = none). PECAS: "obj x y z qx qy qz qw sx sy sz" with obj = index in',
       '-- MapaDados.OBJETOS (the same pack). CRANIO: where the Giant Skull model rests.',
       'local M = {}',
       'M.NX = %d' % NX, 'M.NZ = %d' % NZ, 'M.X0 = %d' % X0, 'M.Z0 = %d' % Z0,
       'M.ALT = "%s"' % enc_alt(H),
       'M.MAT = "%s"' % ''.join(MAT.ravel()),
       'M.AGUA = "%s"' % ','.join(str(int(v * 2)) if v > -9000 else '-9999' for v in AGUA.ravel()),
       'M.CRANIO = { x = %.1f, y = %.1f, z = %.1f, escala = %.1f, giro = -90 }' % (CRANIO[0], yCranio, CRANIO[1], ESCALA_CRANIO),
       'M.TOPO_MORRO = %.1f' % topo,
       'M.PECAS = [[', '\n'.join(pecas), ']]', 'return M', '']
open(os.path.join(RAIZ, 'src', 'ValeDados.lua'), 'w').write('\n'.join(lua))
print('vale: %d pieces, skull hill top %.1f, skull centre y %.1f, heights %.1f..%.1f' % (len(pecas), topo, yCranio, H.min(), H.max()))

# ------------------------------------------------------------------ the illustrated map picture
if len(sys.argv) > 1:
    from PIL import Image, ImageDraw, ImageFilter
    pasta = sys.argv[1]
    K = 2   # pixels per cell
    COR = {'G': (110, 158, 70), 'L': (72, 120, 52), 'T': (150, 118, 82), 'W': (214, 182, 92), 'M': (168, 132, 90),
           'C': (170, 164, 150), 'R': (128, 124, 116)}
    img = np.zeros((NZ, NX, 3), np.float32)
    for c, v in COR.items():
        img[MAT == c] = v
    # hill shading from the north-west
    sh = np.clip(1 + (-gx * 0.9 - gz * 0.9) * 0.9, 0.55, 1.35)
    img = img * sh[..., None] * (0.92 + 0.16 * np.clip(H / 60, 0, 1))[..., None]
    img[AGUA > -9000] = (70, 140, 190)
    pic = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((NX * K * 2, NZ * K * 2), Image.BICUBIC)
    pic = pic.filter(ImageFilter.SMOOTH)
    d = ImageDraw.Draw(pic, 'RGBA')
    S = K * 2 / 4.0   # pixels per stud

    def px(x, z):
        return ((x - X0) * S, (z - Z0) * S)
    for linha in pecas:
        v = linha.split()
        o = int(v[0])
        x, z = float(v[1]), float(v[3])
        if o in ARVORES:
            r = 5 * S * float(v[8])
            p = px(x, z)
            d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=(38, 78, 40, 235), outline=(24, 50, 26, 255))
        elif o in (53, 82, 80, 79, 81, 84, 83, 145, 87, 169):
            p = px(x, z)
            r = 7 * S if o not in (53, 82) else 11 * S
            d.rectangle([p[0] - r, p[1] - r * 0.7, p[0] + r, p[1] + r * 0.7], fill=(150, 70, 50, 255), outline=(60, 30, 20, 255), width=2)
    icone = os.path.join(pasta, 'cranio_icone.png')
    if os.path.exists(icone):
        ic = Image.open(icone).convert('RGBA')
        larg = int(150 * S)
        ic = ic.resize((larg, int(larg * ic.height / ic.width)), Image.LANCZOS)
        p = px(CRANIO[0], CRANIO[1])
        pic.paste(ic, (int(p[0] - ic.width / 2), int(p[1] - ic.height / 2)), ic)
    # a parchment border
    out = Image.new('RGB', (pic.width + 24, pic.height + 24), (92, 66, 40))
    out.paste(pic, (12, 12))
    out.save(os.path.join(pasta, 'mapa_vale.png'))
    print('map picture', out.size, 'margin 12 px, %.2f px per stud' % S)
