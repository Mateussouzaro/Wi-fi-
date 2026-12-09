"""Sculpts the Giant Skull of the Vale do Crânio (an original design: a horned demon skull with a
third eye socket) as signed distance fields, meshes it (marching cubes), simplifies it to Roblox
mesh limits, unwraps it (xatlas) and bakes a bone texture with ambient occlusion, cracks and grime.

Writes to OUT: cranio.glb (meshes Corpo, ChifreE, ChifreD, in units of 10 per skull unit, UVs only),
Corpo.png / ChifreE.png / ChifreD.png, and cranio.json (bounding box and the eye positions, in the
skull's own units, so the game can place lights in the sockets).

Usage: python gen_cranio.py OUT   (needs numpy scikit-image trimesh xatlas fast-simplification scipy pillow)
"""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
from skimage import measure
import trimesh, xatlas, fast_simplification

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
F = np.float32

# ------------------------------------------------------------------ noise
_rng = np.random.default_rng(7)
_TAB = _rng.uniform(-1, 1, 1 << 16).astype(F)


def _hash(ix, iy, iz):
    h = (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791)
    return _TAB[h & 0xFFFF]


def vnoise(P):
    """value noise in [-1, 1] at points P (N, 3)"""
    i = np.floor(P).astype(np.int64)
    f = (P - i).astype(F)
    u = f * f * (3 - 2 * f)
    out = np.zeros(len(P), F)
    for dx in (0, 1):
        wx = u[:, 0] if dx else 1 - u[:, 0]
        for dy in (0, 1):
            wy = u[:, 1] if dy else 1 - u[:, 1]
            for dz in (0, 1):
                wz = u[:, 2] if dz else 1 - u[:, 2]
                out += wx * wy * wz * _hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz)
    return out


def fbm(P, oct=4, lac=2.0, gain=0.5):
    s, a, q = np.zeros(len(P), F), 1.0, P.astype(F)
    tot = 0
    for _ in range(oct):
        s += a * vnoise(q)
        tot += a
        a *= gain
        q = q * lac + 17.3
    return s / tot


# ------------------------------------------------------------------ SDF on a grid with boxed edits
class Grid:
    def __init__(self, lo, hi, h):
        self.lo, self.h = np.array(lo, F), F(h)
        self.n = np.ceil((np.array(hi) - np.array(lo)) / h).astype(int) + 1
        self.d = np.full(self.n, 10.0, F)

    def box(self, lo, hi):
        a = np.clip(np.floor((np.array(lo) - self.lo) / self.h).astype(int), 0, self.n - 1)
        b = np.clip(np.ceil((np.array(hi) - self.lo) / self.h).astype(int) + 1, 1, self.n)
        sl = tuple(slice(a[i], b[i]) for i in range(3))
        ax = [self.lo[i] + self.h * np.arange(a[i], b[i], dtype=F) for i in range(3)]
        X, Y, Z = np.meshgrid(*ax, indexing="ij")
        return sl, X, Y, Z

    def apply(self, fn, lo, hi, op="union", k=0.0):
        m = k + 0.03
        sl, X, Y, Z = self.box(np.array(lo) - m, np.array(hi) + m)
        p = fn(X, Y, Z)
        d = self.d[sl]
        if op == "union":
            self.d[sl] = smin(d, p, k) if k > 0 else np.minimum(d, p)
        else:
            self.d[sl] = smax(d, -p, k) if k > 0 else np.maximum(d, -p)

    def sample(self, P):
        c = ((P - self.lo) / self.h).T
        return ndimage.map_coordinates(self.d, c, order=1, mode="nearest").astype(F)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def ellipsoid(c, r):
    c, r = np.array(c, F), np.array(r, F)

    def fn(X, Y, Z):
        px, py, pz = (X - c[0]) / r[0], (Y - c[1]) / r[1], (Z - c[2]) / r[2]
        k0 = np.sqrt(px * px + py * py + pz * pz)
        k1 = np.sqrt((px / r[0]) ** 2 + (py / r[1]) ** 2 + (pz / r[2]) ** 2) + 1e-6
        return k0 * (k0 - 1) / k1
    return fn, c - r, c + r


def cone(a, b, ra, rb):
    a, b = np.array(a, F), np.array(b, F)
    ba = b - a
    L2 = float(ba @ ba)

    def fn(X, Y, Z):
        qx, qy, qz = X - a[0], Y - a[1], Z - a[2]
        t = np.clip((qx * ba[0] + qy * ba[1] + qz * ba[2]) / L2, 0, 1)
        dx, dy, dz = qx - t * ba[0], qy - t * ba[1], qz - t * ba[2]
        return np.sqrt(dx * dx + dy * dy + dz * dz) - (ra + (rb - ra) * t)
    r = max(ra, rb)
    return fn, np.minimum(a, b) - r, np.maximum(a, b) + r


def torus(c, n, R, r):
    c, n = np.array(c, F), np.array(n, F) / np.linalg.norm(n)

    def fn(X, Y, Z):
        qx, qy, qz = X - c[0], Y - c[1], Z - c[2]
        al = qx * n[0] + qy * n[1] + qz * n[2]
        rx, ry, rz = qx - al * n[0], qy - al * n[1], qz - al * n[2]
        rad = np.sqrt(rx * rx + ry * ry + rz * rz)
        return np.sqrt((rad - R) ** 2 + al * al) - r
    return fn, c - (R + r), c + (R + r)


def bezier(pts, n):
    pts = np.array(pts, F)
    out = []
    for t in np.linspace(0, 1, n):
        q = pts.copy()
        while len(q) > 1:
            q = q[:-1] * (1 - t) + q[1:] * t
        out.append(q[0])
    return np.array(out, F)


# ------------------------------------------------------------------ the skull (units: the cranium is ~2 wide)
EYES = [(-0.37, -0.10, 0.86), (0.37, -0.10, 0.86)]
THIRD = (0.0, 0.60, 0.96)


def corpo():
    g = Grid((-2.15, -1.95, -1.35), (2.15, 1.40, 1.55), 0.017)
    g.apply(*ellipsoid((0, 0.30, -0.05), (0.98, 0.92, 1.08)), op="union")
    g.apply(*ellipsoid((0, -0.42, 0.30), (0.70, 0.55, 0.70)), op="union", k=0.25)
    for s in (-1, 1):
        g.apply(*ellipsoid((s * 0.66, -0.30, 0.42), (0.27, 0.20, 0.40)), op="union", k=0.15)
        # temples: a slight hollow behind the cheekbones
        g.apply(*ellipsoid((s * 1.02, -0.05, 0.10), (0.18, 0.30, 0.35)), op="sub", k=0.12)
    g.apply(*cone((-0.62, 0.06, 0.80), (0.62, 0.06, 0.80), 0.13, 0.13), op="union", k=0.12)
    # the third eye: a raised ring on the forehead, then the socket
    n3 = (0, 0.40, 0.92)
    g.apply(*torus((THIRD[0], THIRD[1], THIRD[2] - 0.02), n3, 0.20, 0.065), op="union", k=0.05)
    g.apply(*ellipsoid(THIRD, (0.165, 0.165, 0.42)), op="sub", k=0.03)
    for (x, y, z) in EYES:
        g.apply(*ellipsoid((x, y, z + 0.02), (0.27, 0.29, 0.78)), op="sub", k=0.06)
    for s in (-1, 1):  # nose
        g.apply(*ellipsoid((s * 0.065, -0.43, 1.00), (0.09, 0.19, 0.33)), op="sub", k=0.03)
    # upper teeth along the jaw arc; two long fangs
    for i, th in enumerate(np.radians(np.linspace(-68, 68, 12))):
        x, z = 0.56 * math.sin(th), 0.36 + 0.56 * math.cos(th)
        fang = i in (2, 9)
        tip = -1.30 if fang else -1.06 - 0.04 * math.cos(th * 3)
        g.apply(*cone((x, -0.70, z), (x * 1.02, tip, z + 0.02), 0.11 if fang else 0.095, 0.03), op="union", k=0.03)
    # the lower jaw: a U-shaped bone with rami up to the cheeks, lower teeth pointing up
    arc = [(0.55 * math.sin(t), -1.40 + 0.05 * math.cos(t), 0.30 + 0.60 * math.cos(t)) for t in np.radians(np.linspace(-95, 95, 13))]
    for a, b in zip(arc[:-1], arc[1:]):
        g.apply(*cone(a, b, 0.14, 0.14), op="union", k=0.06)
    g.apply(*ellipsoid((0, -1.42, 0.86), (0.26, 0.15, 0.14)), op="union", k=0.08)  # chin
    for s, end in ((-1, arc[0]), (1, arc[-1])):
        g.apply(*cone(end, (s * 0.66, -0.62, 0.0), 0.14, 0.12), op="union", k=0.10)
    for i, th in enumerate(np.radians(np.linspace(-60, 60, 10))):
        x, z = 0.52 * math.sin(th), 0.32 + 0.55 * math.cos(th)
        fang = i in (1, 8)
        g.apply(*cone((x, -1.30, z), (x, -0.92 if fang else -1.04, z + 0.02), 0.085 if fang else 0.075, 0.025), op="union", k=0.03)
    # bone spikes out of the sides, sweeping back
    for s in (-1, 1):
        for a, b, r in (((0.86, 0.05, -0.20), (2.05, -0.05, -0.95), 0.085),
                        ((0.80, -0.32, -0.08), (1.90, -0.58, -0.62), 0.075),
                        ((0.88, 0.36, -0.45), (1.70, 0.62, -1.25), 0.07)):
            g.apply(*cone((s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), r, 0.012), op="union", k=0.05)
    # organic surface: a little noise near the surface
    m = np.abs(g.d) < 0.06
    idx = np.argwhere(m)
    P = g.lo + idx * g.h
    g.d[m] += 0.014 * fbm(P * 5.0, 3)
    return g


def chifre(s):
    """one big horn: out of the side of the cranium, up, the tip curling over the head"""
    ctrl = [(0.78, 0.56, -0.12), (1.60, 0.52, 0.02), (1.86, 1.62, 0.12), (1.20, 2.40, -0.04), (0.72, 2.18, 0.04)]
    if s > 0:  # the right one curls a little tighter
        ctrl = [(0.78, 0.56, -0.12), (1.58, 0.50, 0.00), (1.78, 1.55, 0.10), (1.25, 2.30, 0.02), (0.92, 1.98, 0.18)]
    ctrl = [(s * x, y, z) for (x, y, z) in ctrl]
    C = bezier(ctrl, 46)
    R = 0.30 * (1 - np.linspace(0, 1, len(C))) ** 0.85 + 0.028
    lo, hi = C.min(0) - 0.4, C.max(0) + 0.4
    g = Grid(lo, hi, 0.014)
    for j in range(len(C) - 1):
        g.apply(*cone(C[j], C[j + 1], float(R[j]), float(R[j + 1])), op="union")
    # growth ridges: shallow rings along the horn
    m = np.abs(g.d) < 0.05
    idx = np.argwhere(m)
    P = g.lo + idx * g.h
    dist = np.linalg.norm(P[:, None, :] - C[None, ::3, :], axis=2)
    t = np.argmin(dist, axis=1) * 3 / (len(C) - 1)
    g.d[m] += 0.010 * np.sin(t * 70) * (1 - t) + 0.006 * fbm(P * 6.0, 2)
    return g, C


# ------------------------------------------------------------------ mesh, unwrap, bake
def malha(g, alvo):
    v, f, _, _ = measure.marching_cubes(g.d, 0.0, spacing=(g.h,) * 3)
    v = v + g.lo
    m = trimesh.Trimesh(v, f, process=True)
    m.update_faces(m.nondegenerate_faces())
    # keep the largest pieces only (drop specks)
    parts = m.split(only_watertight=False)
    parts = sorted(parts, key=lambda p: -p.area)
    m = trimesh.util.concatenate([p for p in parts if p.area > 0.02 * parts[0].area])
    if m.volume < 0:
        m.invert()
    red = 1 - alvo / len(m.faces)
    if red > 0:
        vv, ff = fast_simplification.simplify(m.vertices.astype(np.float32), m.faces.astype(np.int64), target_reduction=red, agg=6)
        m = trimesh.Trimesh(vv, ff, process=True)
    if m.volume < 0:
        m.invert()
    return m


def desembrulhar(m):
    vmap, idx, uv = xatlas.parametrize(m.vertices.astype(np.float32), m.faces.astype(np.uint32))
    v = m.vertices[vmap]
    n = m.vertex_normals[vmap]
    return v, idx, uv, n


def rasterizar(v, f, uv, n, R):
    """position and normal of every texel covered by a triangle (with a 2 px border)"""
    pos = np.zeros((R, R, 3), F)
    nor = np.zeros((R, R, 3), F)
    cov = np.zeros((R, R), bool)
    T = uv[f] * (R - 1)
    for t in range(len(f)):
        a, b, c = T[t]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, R - 1), min(y1, R - 1)
        if x1 < x0 or y1 < y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        px, py = xs + 0.0, ys + 0.0
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        w0 = ((b[1] - c[1]) * (px - c[0]) + (c[0] - b[0]) * (py - c[1])) / den
        w1 = ((c[1] - a[1]) * (px - c[0]) + (a[0] - c[0]) * (py - c[1])) / den
        w2 = 1 - w0 - w1
        e = -0.6 / max(1.0, math.sqrt(abs(den)))
        inside = (w0 >= e) & (w1 >= e) & (w2 >= e)
        if not inside.any():
            continue
        W = np.stack([w0, w1, w2], -1)[inside]
        W = np.clip(W, 0, 1)
        W /= W.sum(1, keepdims=True)
        vi = f[t]
        yy, xx = ys[inside], xs[inside]
        pos[yy, xx] = W @ v[vi]
        nn = W @ n[vi]
        nor[yy, xx] = nn / (np.linalg.norm(nn, axis=1, keepdims=True) + 1e-6)
        cov[yy, xx] = True
    return pos, nor, cov


def ao(sdf, P, N):
    occ = np.zeros(len(P), F)
    for d, w in ((0.03, 1.0), (0.08, 0.7), (0.16, 0.5), (0.30, 0.35), (0.50, 0.2)):
        occ += w * np.clip(d - sdf(P + N * d), 0, None) / d
    return np.clip(1 - 0.75 * occ, 0.06, 1)


def cavidade(P):
    """0..1: how deep a point is in an eye socket or the nose (painted dark)"""
    c = np.zeros(len(P), F)
    for (x, y, z), r in [((EYES[0][0], EYES[0][1], 0.45), (0.29, 0.31, 0.62)), ((EYES[1][0], EYES[1][1], 0.45), (0.29, 0.31, 0.62)),
                         ((THIRD[0], THIRD[1], 0.70), (0.18, 0.18, 0.4)), ((0, -0.43, 0.80), (0.18, 0.22, 0.35))]:
        k = np.sqrt(((P[:, 0] - x) / r[0]) ** 2 + ((P[:, 1] - y) / r[1]) ** 2 + ((P[:, 2] - z) / r[2]) ** 2)
        c = np.maximum(c, np.clip((1.08 - k) / 0.30, 0, 1))
    return c


def cor_osso(P, N, A, chifre_t=None, cav=None):
    n1 = fbm(P * 3.0, 4)
    n2 = fbm(P * 1.1 + 5, 3)
    base = np.array([232, 224, 202], F)
    mancha = np.array([186, 168, 132], F)
    col = base[None] * (1 + 0.06 * n1[:, None])
    col = col + (mancha - base)[None] * np.clip(n2 * 1.2, 0, 0.6)[:, None]
    # cracks: thin grey-brown veins in some patches
    v = np.abs(fbm(P * 4.5 + 11, 3))
    patch = np.clip(fbm(P * 1.0 + 3, 2) * 3 - 0.2, 0, 1)
    crack = np.clip(1 - v / 0.022, 0, 1) * patch
    col = col * (1 - 0.45 * crack[:, None])
    # grime: in the crevices (low AO) and at the very bottom; a little moss on the jaw
    sujo = np.clip((0.85 - A) * 1.4, 0, 0.6) + np.clip((-1.15 - P[:, 1]) / 0.4, 0, 0.5)
    col = col * (1 - sujo[:, None]) + np.array([96, 88, 62], F)[None] * sujo[:, None]
    if chifre_t is not None:
        ring = 0.5 + 0.5 * np.sin(chifre_t * 70)
        col = col * (0.86 + 0.14 * ring[:, None])
        col = col * (0.88 + 0.16 * chifre_t[:, None])  # lighter, polished tip
    col = col * (A[:, None] ** 1.1)
    if cav is not None:
        col = col * (1 - 0.88 * cav[:, None]) + np.array([14, 8, 12], F)[None] * 0.88 * cav[:, None]
    return np.clip(col, 0, 255)


def dilatar(img, cov, n=6):
    img = img.copy()
    cov = cov.copy()
    for _ in range(n):
        acc = np.zeros_like(img)
        cnt = np.zeros(cov.shape, F)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            sh = np.roll(np.roll(img, dy, 0), dx, 1)
            sc = np.roll(np.roll(cov, dy, 0), dx, 1)
            acc += sh * sc[..., None]
            cnt += sc
        new = (~cov) & (cnt > 0)
        img[new] = acc[new] / cnt[new][:, None]
        cov = cov | new
    img[~cov] = img[cov].mean(0)
    return img


def assar(nome, m, sdf, R, curva=None):
    v, f, uv, n = desembrulhar(m)
    pos, nor, cov = rasterizar(v, f, uv, n, R)
    P, N = pos[cov], nor[cov]
    A = ao(sdf, P, N)
    t = None
    if curva is not None:
        d = np.linalg.norm(P[:, None, :] - curva[None, :, :], axis=2)
        t = (np.argmin(d, axis=1) / (len(curva) - 1)).astype(F)
    img = np.zeros((R, R, 3), F)
    img[cov] = cor_osso(P, N, A, t, cavidade(P) if curva is None else None)
    img = dilatar(img, cov)
    # glTF UV origin is top-left with v down; xatlas v goes up the image rows we wrote -> flip rows
    Image.fromarray(img[::-1].astype(np.uint8)).save(os.path.join(OUT, nome + ".png"))
    print(nome, len(f), "tris, texels", int(cov.sum()), flush=True)
    return v, f, uv


cena = trimesh.Scene()
info = {"escala_glb": 10}
g = corpo()
m = malha(g, 17000)
v, f, uv = assar("Corpo", m, g.sample, 1024)
geo = {"Corpo": (v, f, uv)}
for s, nome in ((-1, "ChifreE"), (1, "ChifreD")):
    gh, C = chifre(s)
    mh = malha(gh, 6000)
    geo[nome] = assar(nome, mh, gh.sample, 512, C)
allv = np.concatenate([g_[0] for g_ in geo.values()])
info["min"] = allv.min(0).round(4).tolist()
info["max"] = allv.max(0).round(4).tolist()
info["olhos"] = [list(EYES[0]), list(EYES[1])]
info["terceiro"] = list(THIRD)
for nome, (v, f, uv) in geo.items():
    vis = trimesh.visual.TextureVisuals(uv=uv)
    mesh = trimesh.Trimesh(v * 10, f, visual=vis, process=False)
    cena.add_geometry(mesh, node_name=nome, geom_name=nome)
cena.export(os.path.join(OUT, "cranio.glb"))
json.dump(info, open(os.path.join(OUT, "cranio.json"), "w"), indent=1)
print("ok", info)
