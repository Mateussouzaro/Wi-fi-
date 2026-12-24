"""faceless_sdf.py — implicit (signed distance) sculpting toolkit for the FACELESS monster. Pure numpy/scipy/skimage.

A model is a list of Grupo; each Grupo is an ordered list of primitives blended with polynomial smooth unions, so thin
cords (tendons, bones) are linked by concave webs of skin instead of reading as separate cylinders. Volumes are evaluated
only in 16^3 blocks near the surface, then meshed with marching cubes.
Also: vectorised Perlin noise, cellular noise and helpers used to displace the high-poly along its normals.
Units: studs. Front = +Y, up = +Z, the monster's right side = +X. Story: FACELESS-MONSTRO
"""
import os
import numpy as np

F = np.float32
PROCS = int(os.environ.get("FACELESS_PROCS", "3"))


# ------------------------------------------------------------------ basic maths ---------------------------------------
def V(*a):
    return np.array(a, dtype=np.float64)


def unit(v):
    v = np.asarray(v, float); return v / (np.linalg.norm(v) + 1e-12)


def sstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)


def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * F(0.25)


def smax(a, b, k):
    return -smin(-a, -b, k)


def rot(axis, ang):
    """Rodrigues rotation matrix (radians)."""
    x, y, z = unit(axis); c, s = np.cos(ang), np.sin(ang); C = 1 - c
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s],
                     [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def catmull(P, n):
    """Centripetal-ish Catmull-Rom through the rows of P (any dimension); n samples per span."""
    P = np.asarray(P, float)
    if len(P) == 2 or n <= 1:
        if n <= 1: return P
        t = np.linspace(0, 1, n + 1)[:, None]; return P[0] * (1 - t) + P[1] * t
    Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); out = []
    for i in range(1, len(Q) - 2):
        p0, p1, p2, p3 = Q[i - 1:i + 3]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    out.append(P[-1]); return np.array(out)


# ------------------------------------------------------------------ primitives ----------------------------------------
class Prim:
    op = "add"; tag = ""

    def espelho(s, jit=None):
        raise NotImplementedError


class Corda(Prim):
    """Spline tube: control points, radii (same count or scalar), smooth-union k. flat = (normal, f): the section is
    squashed f times along that normal (tendon sheets, nails)."""
    def __init__(s, pts, r, k=0.05, n=5, flat=None, op="add", tag=""):
        pts = np.asarray(pts, float); r = np.broadcast_to(np.asarray(r, float), (len(pts),)).copy()
        s.pts, s.r, s.k, s.n, s.flat, s.op, s.tag = pts, r, k, n, flat, op, tag
        Q = catmull(np.column_stack([pts, r]), n)
        s.P, s.R = Q[:, :3], np.clip(Q[:, 3], r.min() * 0.7, r.max() * 1.15)
        s.A = s.P[:-1].astype(F); s.D = (s.P[1:] - s.P[:-1]).astype(F)
        s.L2 = np.maximum((s.D ** 2).sum(1), 1e-10); s.ra = s.R[:-1].astype(F); s.dr = (s.R[1:] - s.R[:-1]).astype(F)
        if flat is not None:
            nn = np.asarray(flat[0], float)
            nn = nn / np.linalg.norm(nn, axis=-1, keepdims=True)
            s.fn = np.broadcast_to(nn, (len(s.A), 3)).astype(F) if nn.ndim == 1 else \
                catmull(nn, n)[:-1].astype(F); s.ff = F(flat[1])
        s.sel = None

    def d(s, P, sel=None):
        idx = range(len(s.A)) if sel is None else sel
        best = None
        for i in idx:
            q = P - s.A[i]
            h = np.clip((q @ s.D[i]) / s.L2[i], 0, 1)
            q = q - h[:, None] * s.D[i]
            if s.flat is not None:
                t = q @ s.fn[i]
                l = np.sqrt((q * q).sum(1) + t * t * (s.ff * s.ff - 1))
            else:
                l = np.sqrt((q * q).sum(1))
            e = l - (s.ra[i] + h * s.dr[i])
            best = e if best is None else np.minimum(best, e)
        return best

    def segsel(s, c, R):
        """Segments that can matter inside the ball (c, R)."""
        q = c - s.A; h = np.clip((q * s.D).sum(1) / s.L2, 0, 1)
        e = np.linalg.norm(q - h[:, None] * s.D, axis=1) - (s.ra + h * s.dr)
        m = e.min(); return np.nonzero(e < m + 2 * R)[0]

    def espelho(s, jit=None):
        p = s.pts * V(-1, 1, 1); r = s.r.copy()
        if jit is not None:
            p = p + jit.normal(0, 0.006, p.shape); r = r * (1 + jit.normal(0, 0.08))
        fl = None if s.flat is None else (np.asarray(s.flat[0]) * V(-1, 1, 1), s.flat[1])
        return Corda(p, r, s.k, s.n, fl, s.op, s.tag)


class Elip(Prim):
    """Ellipsoid (approximate distance). M: rows = local axes in world space."""
    def __init__(s, c, r, k=0.08, M=None, op="add", tag=""):
        s.c = np.asarray(c, float); s.r = np.broadcast_to(np.asarray(r, float), (3,)).copy()
        s.M = np.eye(3) if M is None else np.asarray(M, float); s.k, s.op, s.tag = k, op, tag

    def d(s, P, sel=None):
        q = (P - s.c.astype(F)) @ s.M.T.astype(F)
        a = q / s.r.astype(F); k0 = np.sqrt((a * a).sum(1)); b = q / (s.r * s.r).astype(F)
        k1 = np.sqrt((b * b).sum(1)) + F(1e-9)
        return np.where(k0 < 1e-4, F(-s.r.min()), k0 * (k0 - 1) / k1)

    def segsel(s, c, R): return None

    def espelho(s, jit=None):
        c = s.c * V(-1, 1, 1); r = s.r.copy()
        if jit is not None: c = c + jit.normal(0, 0.006, 3); r = r * (1 + jit.normal(0, 0.06, 3))
        return Elip(c, r, s.k, s.M * V(-1, 1, 1), s.op, s.tag)


class Pilha(Prim):
    """Stack of superellipse sections along z (torso volume). sec rows: z, half-width, y front, y back; p = exponent."""
    def __init__(s, sec, p=2.3, k=0.1, op="add", tag="", cx=None):
        from scipy.interpolate import PchipInterpolator
        S = np.asarray(sec, float); S = S[np.argsort(S[:, 0])]
        zz = np.linspace(S[0, 0], S[-1, 0], 256); f = PchipInterpolator(S[:, 0], S[:, 1:], axis=0)(zz)
        s.zz, s.f, s.p, s.k, s.op, s.tag, s.sec = zz.astype(F), f.astype(F), p, k, op, tag, S
        s.z0, s.z1 = S[0, 0], S[-1, 0]

    def corte(s, z):
        return tuple(np.interp(z, s.zz, s.f[:, i]) for i in range(3))

    def d(s, P, sel=None):
        z = P[:, 2]; zc = np.clip(z, s.z0, s.z1)
        a = np.interp(zc, s.zz, s.f[:, 0]).astype(F); yf = np.interp(zc, s.zz, s.f[:, 1]).astype(F); yb = np.interp(zc, s.zz, s.f[:, 2]).astype(F)
        cy = (yf + yb) / 2; b = (yf - yb) / 2
        x, y = P[:, 0], P[:, 1] - cy
        u, v = np.abs(x) / a, np.abs(y) / b
        rho = (u ** s.p + v ** s.p + F(1e-9)) ** F(1 / s.p)
        L = np.sqrt(x * x + y * y) + F(1e-6)
        d = L * (1 - 1 / np.maximum(rho, F(1e-3)))                 # radial distance to the section outline
        d = np.where(rho < 0.05, -np.minimum(a, b), d)
        nx, ny = u ** (s.p - 1) / a, v ** (s.p - 1) / b            # foreshorten to the outline normal
        cosn = (nx * np.abs(x) + ny * np.abs(y)) / (L * np.sqrt(nx * nx + ny * ny) + F(1e-9))
        d = d * np.clip(cosn, 0.35, 1)
        dz = np.abs(z - zc)
        return np.where(dz > 0, np.sqrt(np.maximum(d, 0) ** 2 + dz * dz) + np.minimum(d, 0) * 0, d)

    def segsel(s, c, R): return None

    def espelho(s, jit=None): return s


class Grupo:
    """Ordered primitives blended together (each with its own k), joined to the previous groups with k."""
    def __init__(s, nome, prims, k=0.05):
        s.nome, s.prims, s.k = nome, list(prims), k


# ------------------------------------------------------------------ evaluation (C kernel) ----------------------------
_LIB = None


def nucleo():
    """Compiles faceless_nucleo.c once (gcc) and loads it."""
    global _LIB
    if _LIB is None:
        import ctypes, hashlib, subprocess, tempfile
        src = os.path.join(os.path.dirname(os.path.abspath(__file__)), "faceless_nucleo.c")
        so = os.path.join(tempfile.gettempdir(), "faceless_nucleo_%s.so" % hashlib.md5(open(src, "rb").read()).hexdigest()[:10])
        if not os.path.exists(so):
            subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-shared", "-fPIC", src, "-o", so + ".tmp", "-lm"], check=True)
            os.replace(so + ".tmp", so)
        _LIB = ctypes.CDLL(so); _LIB.volume.restype = ctypes.c_long
    return _LIB


def _p(a):
    import ctypes
    return a.ctypes.data_as(ctypes.c_void_p)


def compilar(prims):
    """Flat arrays for the kernel: pi (type, op, seg0, seg1), pf (20 floats), segments (13 floats), section tables."""
    pi, pf, sg, tab, ns = [], [], [], [], 0
    for p in prims:
        f = np.zeros(20, F); f[0] = p.k; f[19] = 1.0; op = 0 if p.op == "add" else 1
        if isinstance(p, Corda):
            n = len(p.A); q = np.zeros((n, 13), F); q[:, 0:3] = p.A; q[:, 3:6] = p.D; q[:, 6] = p.L2; q[:, 7] = p.ra; q[:, 8] = p.dr; q[:, 12] = 1
            if p.flat is not None: q[:, 9:12] = p.fn; q[:, 12] = p.ff; f[19] = p.ff
            pi.append((0, op, ns, ns + n)); sg.append(q); ns += n
        elif isinstance(p, Elip):
            f[1:4] = p.c; f[4:13] = p.M.ravel(); f[13:16] = p.r; f[19] = 1.3; pi.append((1, op, 0, 0))
        elif isinstance(p, Pilha):
            f[16:19] = p.p, p.z0, p.z1; f[19] = 1.3; pi.append((2, op, len(tab), 0)); tab.append(p.f)
        else:
            f[1] = p.z0; pi.append((3, op, 0, 0))
        pf.append(f)
    return (np.array(pi, np.int32).reshape(-1, 4), np.array(pf, F).reshape(-1, 20), np.vstack(sg).astype(F) if sg else np.zeros((1, 13), F),
            np.array(tab, F).ravel() if tab else np.zeros(1, F))


def volume(grupos, lo, hi, h, margem=0.06, torcao=0.0):
    """Dense float32 grid of the model in the box lo..hi (voxel h). Blocks of 8^3 far from the surface only hold the
    distance of their centre. torcao = amplitude of the organic warp."""
    import ctypes as ct
    lo = np.asarray(lo, F); nb = np.ceil((np.asarray(hi) - lo) / (h * 8)).astype(np.int32)
    prims = [p for g in grupos for p in g.prims]; pi, pf, sg, tab = compilar(prims); n = np.cumsum([0] + [len(g.prims) for g in grupos])
    gi = np.column_stack([n[:-1], n[1:]]).astype(np.int32); gi = np.ascontiguousarray(gi); gf = np.array([g.k for g in grupos], F); vol = np.empty(tuple(nb * 8), F)
    nucleo().volume(len(prims), len(sg), len(grupos), _p(pi), _p(pf), _p(sg), _p(gi), _p(gf), _p(tab), _p(lo), ct.c_float(h), _p(nb), ct.c_float(margem),
                    ct.c_float(torcao), _p(vol), PROCS)
    return vol, lo


def distancia(prims, P, torcao=0.0):
    """Union distance (no smoothing) of a list of primitives at points P: used for masks."""
    import ctypes as ct
    P = np.ascontiguousarray(P, F); pi, pf, sg, tab = compilar(prims); o = np.empty(len(P), F)
    nucleo().pontos(len(prims), len(sg), _p(pi), _p(pf), _p(sg), _p(tab), _p(P), ct.c_long(len(P)), ct.c_float(torcao), _p(o), PROCS); return o


def torcer(P, amp):
    """World point -> straight (authoring) space: the organic warp applied by volume()."""
    import ctypes as ct
    Q = np.array(P, F, order="C"); nucleo().torcao_pontos(_p(Q), ct.c_long(len(Q)), ct.c_float(amp), PROCS); return Q


def destorcer(P, amp, it=12):
    """Straight space -> world (inverse of torcer): where a joint of the authored skeleton really is in the sculpt."""
    P = np.atleast_2d(np.asarray(P, float)); X = P.copy()
    for _ in range(it): X = X + (P - torcer(X, amp))
    return X


def fechar(vol, h, r, passo=2):
    """Morphological closing (skin stretched between bones and tendons): gaps narrower than 2r are bridged by arcs of
    radius r. Computed on a grid 'passo' times coarser; returns the closed distance on the fine grid."""
    from scipy import ndimage as nd
    v = vol[::passo, ::passo, ::passo] if passo > 1 else vol; hh = h * passo; d1 = v - F(r); dentro = d1 < 0
    e, i = nd.distance_transform_edt(~dentro, return_indices=True); Do = e.astype(F) * F(hh) + d1[tuple(i)]
    e, i = nd.distance_transform_edt(dentro, return_indices=True); Di = -(e.astype(F) * F(hh) - d1[tuple(i)])
    D = np.where(dentro, Di, Do) + F(r)
    return (_ampliar(D, passo, vol.shape) if passo > 1 else D).astype(F)


def _ampliar(D, p, shape):
    """Trilinear upsampling where coarse sample i sits on fine sample i*p."""
    for ax in range(3):
        n = shape[ax]; x = np.minimum(np.arange(n) / p, D.shape[ax] - 1); i0 = np.floor(x).astype(int); i1 = np.minimum(i0 + 1, D.shape[ax] - 1); w = (x - i0).astype(F)
        sh = [1, 1, 1]; sh[ax] = n; w = w.reshape(sh); D = np.take(D, i0, ax) * (1 - w) + np.take(D, i1, ax) * w
    return D


def malha(vol, lo, h, alisa=2):
    """Marching cubes without slivers: values too close to zero are pushed away, then a light vertex relaxation."""
    from skimage.measure import marching_cubes
    e = F(.05 * h); vol = np.where(np.abs(vol) < e, np.where(vol < 0, -e, e), vol)
    v, f, _, _ = marching_cubes(vol, 0.0, allow_degenerate=False); f = f.astype(np.int32)
    if alisa: v = suavizar(adjacencia(f, len(v)), v, alisa, .5)
    n = normais(v, f); i = np.linspace(0, len(v) - 1, 4000).astype(int); g = np.clip((v[i] + 1.5 * n[i]).round().astype(int), 0, np.array(vol.shape) - 1)
    if vol[tuple(g.T)].mean() < 0: f = f[:, ::-1]                      # normals must point to positive distance (outside)
    return (v * h + lo).astype(F), f


def borrar(vol, sig, trunc=2.5):
    """Gaussian blur; large kernels run on a coarser copy of the grid (sig in voxels)."""
    from scipy import ndimage as nd
    p = max(1, int(sig // 3.5))
    if p == 1: return nd.gaussian_filter(vol, sig, truncate=trunc)
    b = nd.gaussian_filter(vol[::p, ::p, ::p], sig / p, truncate=trunc); return _ampliar(b, p, vol.shape).astype(F)


def maior_componente(v, f, minimo=0.0):
    """Keeps the largest connected piece (or every piece with more than 'minimo' of the verts)."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    e = np.vstack([f[:, [0, 1]], f[:, [1, 2]]]); n = len(v)
    _, lab = connected_components(coo_matrix((np.ones(len(e), bool), (e[:, 0], e[:, 1])), shape=(n, n)), directed=False)
    cnt = np.bincount(lab); keep = cnt == cnt.max() if minimo <= 0 else cnt > minimo * n
    kv = keep[lab]; mp = np.cumsum(kv) - 1; ff = f[kv[f].all(1)]
    return v[kv], mp[ff].astype(np.int32)


# ------------------------------------------------------------------ mesh helpers --------------------------------------
def normais(v, f):
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; fn = np.cross(b - a, c - a); n = np.zeros_like(v, dtype=np.float64)
    for i in range(3):
        for ax in range(3): n[:, ax] += np.bincount(f[:, i], fn[:, ax], len(v))
    return (n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)).astype(F)


def adjacencia(f, n):
    from scipy.sparse import coo_matrix
    e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); e = np.vstack([e, e[:, ::-1]])
    A = coo_matrix((np.ones(len(e), F), (e[:, 0], e[:, 1])), shape=(n, n)).tocsr(); A.data[:] = 1
    d = np.asarray(A.sum(1)).ravel(); from scipy.sparse import diags
    return diags(1 / np.maximum(d, 1)).astype(F) @ A


def suavizar(A, x, it, lam=0.6):
    x = np.asarray(x, F)
    for _ in range(it): x = x + F(lam) * (A @ x - x)
    return x


# ------------------------------------------------------------------ noise ---------------------------------------------
def perlin(P, seed=0):
    """Gradient noise about -1..1 at points P (N,3)."""
    import ctypes as ct
    P = np.ascontiguousarray(P, F); o = np.empty(len(P), F); nucleo().perlin(_p(P), ct.c_long(len(P)), ct.c_uint32(seed & 0xffffffff), _p(o), PROCS); return o


def visivel(o, n, tri, nd=140, faixa=None):
    """Open sky seen from points o with normals n past the triangles tri (N,3,3): 0 closed .. 1 open. faixa: only directions between two heights (degrees)."""
    import ctypes as ct
    i = np.arange(nd) + .5; ph = np.arccos(1 - 2 * i / nd); th = np.pi * (1 + 5 ** .5) * i; d = np.ascontiguousarray(np.column_stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)]), F); d = d if faixa is None else np.ascontiguousarray(d[(d[:, 2] > np.sin(np.radians(faixa[0]))) & (d[:, 2] < np.sin(np.radians(faixa[1])))]); nd = len(d); o, n, tri = [np.ascontiguousarray(a, F) for a in (o, n, tri)]; out = np.zeros(len(o), F); p = lambda a: a.ctypes.data_as(ct.POINTER(ct.c_float)); nucleo().visivel(p(o), p(n), len(o), p(tri), len(tri), p(d), nd, p(out)); return out


def fbm(P, seed=0, octs=4, gain=0.5, lac=2.03):
    P = np.asarray(P, F); s = np.zeros(len(P), F); amp, tot = 1.0, 0.0
    for o in range(octs):
        s += F(amp) * perlin(P * F(lac ** o) + F(17.3 * o), seed + 31 * o); tot += amp; amp *= gain
    return s / F(tot)


def crista(P, seed=0, octs=3, gain=0.5, agudo=2.0):
    """Ridged noise 0..1 (thin sharp ridges = 1)."""
    P = np.asarray(P, F); s = np.zeros(len(P), F); amp, tot = 1.0, 0.0
    for o in range(octs):
        s += F(amp) * np.maximum(1 - np.abs(perlin(P * F(2.03 ** o) + F(9.1 * o), seed + 57 * o)), 0) ** F(agudo); tot += amp; amp *= gain
    return s / F(tot)


def celular(P, seed=0, jit=0.9):
    """Cellular noise: distance to the nearest and 2nd nearest jittered lattice point and a 0..1 value per cell."""
    import ctypes as ct
    P = np.ascontiguousarray(P, F); a, b = np.empty(len(P), F), np.empty(len(P), F); c = np.empty(len(P), np.uint32)
    nucleo().celular(_p(P), ct.c_long(len(P)), ct.c_uint32(seed), ct.c_float(jit), _p(a), _p(b), _p(c), PROCS); return a, b, (c / 4294967295.0).astype(F)
