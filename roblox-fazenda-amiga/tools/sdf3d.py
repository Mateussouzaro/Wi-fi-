"""Sculpting toolkit for the craques in 3D: shapes as signed distance fields on a grid, smooth unions,
marching cubes, simplification to Roblox mesh limits, UV unwrap (xatlas) and texture baking with
ambient occlusion. (The same method as the Giant Skull of the Magic Era, copied here so this project
stands on its own.)

Needs: numpy scipy scikit-image trimesh xatlas fast-simplification pillow
"""
import math
import numpy as np
from PIL import Image
from scipy import ndimage
from skimage import measure
import trimesh, xatlas, fast_simplification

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


# ------------------------------------------------------------------ shapes: fn(X, Y, Z) -> distance, plus a bounding box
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


def sphere(c, r):
    c = np.array(c, F)

    def fn(X, Y, Z):
        return np.sqrt((X - c[0]) ** 2 + (Y - c[1]) ** 2 + (Z - c[2]) ** 2) - r
    return fn, c - r, c + r


def cone(a, b, ra, rb):
    """a round cone (capsule with two radii) from a to b"""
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


def caixa_redonda(c, b, r):
    """a box with rounded edges: centre c, half sizes b (to the edge of the rounding), corner radius r"""
    c, b = np.array(c, F), np.array(b, F)

    def fn(X, Y, Z):
        qx, qy, qz = np.abs(X - c[0]) - b[0] + r, np.abs(Y - c[1]) - b[1] + r, np.abs(Z - c[2]) - b[2] + r
        fora = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2 + np.maximum(qz, 0) ** 2)
        return fora + np.minimum(np.maximum(qx, np.maximum(qy, qz)), 0) - r
    return fn, c - b, c + b


def chain(C, R):
    """a tube along points C with radii R (a run of round cones)"""
    segs = [cone(C[j], C[j + 1], float(R[j]), float(R[j + 1])) for j in range(len(C) - 1)]

    def fn(X, Y, Z):
        d = segs[0][0](X, Y, Z)
        for s in segs[1:]:
            d = np.minimum(d, s[0](X, Y, Z))
        return d
    lo = np.min([s[1] for s in segs], axis=0)
    hi = np.max([s[2] for s in segs], axis=0)
    return fn, lo, hi


def slab_y(y0, y1):
    def fn(X, Y, Z):
        return np.maximum(y0 - Y, Y - y1)
    return fn


def intersect(shape, fn2, k=0.0):
    fn1, lo, hi = shape

    def fn(X, Y, Z):
        a, b = fn1(X, Y, Z), fn2(X, Y, Z)
        return smax(a, b, k) if k > 0 else np.maximum(a, b)
    return fn, lo, hi


def bezier(pts, n):
    pts = np.array(pts, F)
    out = []
    for t in np.linspace(0, 1, n):
        q = pts.copy()
        while len(q) > 1:
            q = q[:-1] * (1 - t) + q[1:] * t
        out.append(q[0])
    return np.array(out, F)


# ------------------------------------------------------------------ SDF on a grid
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

    def apply(self, shape, op="union", k=0.0):
        fn, lo, hi = shape
        m = k + 0.05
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


# ------------------------------------------------------------------ mesh, unwrap, bake
def malha(g, alvo, suave=1.0):
    # a light blur of the distance field and a Taubin pass take out the grid's ripples
    d = ndimage.gaussian_filter(g.d, suave) if suave > 0 else g.d
    v, f, _, _ = measure.marching_cubes(d, 0.0, spacing=(g.h,) * 3)
    v = v + g.lo
    m = trimesh.Trimesh(v, f, process=True)
    m.update_faces(m.nondegenerate_faces())
    trimesh.smoothing.filter_taubin(m, lamb=0.5, nu=-0.53, iterations=12)
    parts = sorted(m.split(only_watertight=False), key=lambda p: -p.area)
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
    return m.vertices[vmap], idx, uv, m.vertex_normals[vmap]


def rasterizar(v, f, uv, n, R):
    """position and normal of every texel covered by a triangle (with a small border)"""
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
        W = np.clip(np.stack([w0, w1, w2], -1)[inside], 0, 1)
        W /= W.sum(1, keepdims=True)
        vi = f[t]
        yy, xx = ys[inside], xs[inside]
        pos[yy, xx] = W @ v[vi]
        nn = W @ n[vi]
        nor[yy, xx] = nn / (np.linalg.norm(nn, axis=1, keepdims=True) + 1e-6)
        cov[yy, xx] = True
    return pos, nor, cov


def ao(sdf, P, N, escala=1.0):
    occ = np.zeros(len(P), F)
    for d, w in ((0.08, 0.8), (0.16, 0.6), (0.30, 0.4), (0.50, 0.25)):
        d = d * escala
        occ += w * np.clip(d - sdf(P + N * d), 0, None) / d
    return np.clip(1 - 0.6 * occ, 0.25, 1)


def dilatar(img, cov, n=6):
    img, cov = img.copy(), cov.copy()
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


def assar(m, sdf, R, pintar, escala_ao=1.0):
    """unwrap mesh m, paint every texel with pintar(P, N, A) -> (n, 3) RGB or (n, 4) RGBA, 0..255;
    returns v, f, uv, image (RGBA when the painter gives alpha: there the part's own Color shows through)"""
    v, f, uv, n = desembrulhar(m)
    pos, nor, cov = rasterizar(v, f, uv, n, R)
    P, N = pos[cov], nor[cov]
    A = ao(sdf, P, N, escala_ao)
    cor = np.clip(pintar(P, N, A), 0, 255)
    img = np.zeros((R, R, cor.shape[1]), F)
    img[cov] = cor
    img = dilatar(img, cov)
    img = ndimage.gaussian_filter(img, (0.7, 0.7, 0))  # soften the texel noise
    # glTF UV origin is top-left with v down; xatlas v goes up the rows we wrote -> flip rows
    return v, f, uv, Image.fromarray(img[::-1].astype(np.uint8))
