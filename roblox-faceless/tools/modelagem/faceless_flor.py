"""faceless_flor.py — the face that opens like a flower: the smooth skin tears from the middle of the face into five uneven petals and shows wet dark
flesh, a gum ring with thin teeth and a black throat. Stage between montagem and uv.
Closed (rest pose) it is the same smooth head: both sides of every tear share position, normal, texture coordinate and weight, and everything else is
folded inside the skull. Each petal has a chain of four bones and one on each side that spreads it: FaceU (up), FaceR / FaceL (sides), FaceRD / FaceLD (down),
1-4 A B; FaceG pushes the throat, FaceC lets the crown of the skull sink behind the flower.
Reads montagem.npz + rig.json (pieces of faceless_montagem.py) and base_cabeca.npz; rewrites both with the pieces `cabeca` and `flor`.
Usage: python3 faceless_flor.py --out=dir            Story: FACELESS-ROSTO"""
import json, os, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy import ndimage as nd
from scipy.interpolate import LinearNDInterpolator, PchipInterpolator
from scipy.optimize import least_squares
import faceless_sdf as S, faceless_escultura as E, faceless_rig as R
from faceless_sdf import F, V, unit, sstep, perlin

B, T = E.OUT, E.TORCAO; TAU = 2 * np.pi
O = np.array([0, .10, 9.12]); A = np.array([0, 1.0, 0])          # eye of the chart (straight space) and the way the face looks

# ------------------------------------------------------------------ design ----------------------------------------------
# angle seen by who looks at him: 0 = right hand side of the viewer (his left), 90 = up. Tears between petals, first one = right side of petal U.
CORTES = np.radians([57., 132., 208., 283., 356.])
NOMES = ("U", "R", "RD", "LD", "L")                             # petal k lies between CORTES[k] and CORTES[k+1]; R/L = his right and left
# outline of the open petals traced over the owner's picture (px, y down, 357 px = 1 stud) from the web to the tip: side of the 1st tear, side of the 2nd
CONTORNO = {"U": ([(765, 292), (757, 262), (752, 225), (728, 180), (700, 142), (666, 104), (640, 70), (624, 38), (603, 15)], [(495, 318), (480, 280), (488, 245), (512, 215), (521, 165), (533, 120), (552, 84), (576, 52), (603, 15)]),
            "R": ([(495, 325), (455, 305), (410, 291), (350, 288), (295, 282), (255, 300), (220, 338), (188, 396), (156, 450), (130, 502)], [(470, 545), (430, 542), (380, 546), (335, 545), (290, 516), (240, 498), (190, 490), (130, 502)]),
            "RD": ([(480, 590), (450, 614), (418, 646), (404, 690), (411, 740), (424, 790), (432, 838)], [(640, 670), (602, 700), (560, 745), (505, 782), (462, 806), (432, 838)]),
            "LD": ([(745, 665), (800, 700), (850, 734), (905, 748), (960, 758), (1035, 770)], [(835, 500), (862, 530), (902, 548), (936, 582), (955, 625), (968, 668), (1002, 704), (1035, 770)]),
            "L": ([(835, 500), (842, 468), (880, 456), (930, 466), (985, 470), (1040, 462), (1085, 430), (1120, 385), (1152, 318)], [(765, 300), (800, 285), (850, 262), (905, 240), (990, 235), (1060, 262), (1112, 294), (1152, 318)])}
GANCHOS = {("U", -1): [(733, 180), (752, 250)], ("R", 1): [(345, 548), (160, 498)], ("RD", -1): [(411, 735)], ("LD", -1): [(872, 742)], ("LD", 1): [(958, 650)], ("L", -1): [(925, 466), (1022, 466)]}      # long hooks of the picture
PASSA = {"U": .13, "R": .12, "RD": .13, "LD": .12, "L": .12}       # the flesh ends this far past the middle of the face
JUNTAS = (0.0, .22, .48, .74)                                   # joints of a petal, fraction of its length from the hinge
TEIA = .90                                                      # the tears stop here (fraction from the tip to the hinge): webs between petals
GARG = (.335, .445)                                             # half width and half height of the throat
N_MEIO = 13                                                     # rows in the middle of a petal
BASE = .085                                                     # flesh over the hinge: the ridge between a petal and the throat
AFUNDA = (-.10, .18)                                            # open, the crown of the skull goes back and down, out of sight behind the flower
RECUO = .12                                                     # closed, the throat waits this much deeper (FaceG brings it forward)


def comprimento(ph): return .66 + .28 * np.cos(ph) ** 2         # skin from the middle of the face to the hinge


# ------------------------------------------------------------------ chart: closed face as (arc length from the middle, angle) ----------
class Carta:
    DS, NP = .01, 240

    def __init__(s, q):
        d = q - O; r = np.linalg.norm(d, axis=1); th = np.arccos(np.clip(d @ A / r, -1, 1)); ph = np.arctan2(d[:, 2], -d[:, 0]); m = th < 2.75
        li = LinearNDInterpolator(np.column_stack([th * np.cos(ph), th * np.sin(ph)])[m], r[m]); s.TH = np.linspace(0, 2.6, 261); s.PH = np.arange(s.NP) * TAU / s.NP; t, p = np.meshgrid(s.TH, s.PH, indexing="ij"); R_ = li(t * np.cos(p), t * np.sin(p)); R_ = nd.gaussian_filter1d(R_, 2.0, axis=1, mode="wrap"); volta = np.roll(R_[1:13][::-1], s.NP // 2, 1); R_ = nd.gaussian_filter1d(np.vstack([volta, R_]), 1.5, axis=0, mode="nearest")[12:]; R_[0] = R_[0].mean()      # the smoothing goes across the middle
        X = O + R_[..., None] * s.direcao(t, p); s.S = np.vstack([np.zeros(s.NP), np.cumsum(np.linalg.norm(np.diff(X, axis=0), axis=2), 0)]); s.smax = s.S[-1].min(); g = np.arange(0, s.smax, s.DS); s.X = np.stack([np.column_stack([np.interp(g, s.S[:, k], X[:, k, c]) for k in range(s.NP)]) for c in range(3)], -1)
        ds = np.gradient(s.X, s.DS, axis=0); dp = (np.roll(s.X, -1, 1) - np.roll(s.X, 1, 1)); n = np.cross(dp, ds); n[0] = A; n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-12; n[1:] *= np.sign((n[1:] * (s.X[1:] - O)).sum(-1, keepdims=True)); n[0] = n[1].mean(0) / np.linalg.norm(n[1].mean(0)); s.N = n
        s.k = np.linalg.norm(dp, axis=2) / (2 * TAU / s.NP) / np.maximum(g[:, None], 1e-6); s.k[0] = s.k[1:3].mean()      # width of one radian / arc length: 1 on a flat face, less where it curves

    @staticmethod
    def direcao(t, p): return np.stack([-np.sin(t) * np.cos(p), np.cos(t), np.sin(t) * np.sin(p)], -1)

    def _em(s, M, a, p):
        a, p = np.broadcast_arrays(np.asarray(a, float), np.asarray(p, float)); c = np.array([np.atleast_1d(a) / s.DS, np.mod(np.atleast_1d(p), TAU) / TAU * s.NP]); M = np.concatenate([M, M[:, :1]], 1); f = lambda m: nd.map_coordinates(m, c, order=1, mode="nearest")
        r = np.stack([f(M[..., i]) for i in range(M.shape[2])], -1) if M.ndim == 3 else f(M); return r if a.ndim else r[0]

    def ponto(s, a, p): return s._em(s.X, a, p)
    def normal(s, a, p): n = s._em(s.N, a, p); return n / np.linalg.norm(n, axis=-1, keepdims=True)
    def largura(s, a, p): return s._em(s.k, a, p)

    def inverso(s, q):
        d = q - O; r = np.linalg.norm(d, axis=1); th = np.arccos(np.clip(d @ A / r, -1, 1)); ph = np.mod(np.arctan2(d[:, 2], -d[:, 0]), TAU); S_ = np.concatenate([s.S, s.S[:, :1]], 1); return nd.map_coordinates(S_, [th / (s.TH[1]), ph / TAU * s.NP], order=1, mode="nearest"), ph


# plane of the chart: x = to the viewer's right, y = up, studs along the skin
polar = lambda xy: (np.hypot(xy[..., 0], xy[..., 1]), np.arctan2(xy[..., 1], xy[..., 0]))
plano = lambda a, p: np.stack([a * np.cos(p), a * np.sin(p)], -1)


def costura(k, t, rng_):
    """Tear k at t (0 middle of the face .. 1 hinge): a wandering radial line with small ragged teeth; it straightens at both ends."""
    fa, am, z = rng_[k]; env = np.sin(np.pi * np.clip(t / TEIA, 0, 1)) ** .7; a = CORTES[k % 5] + (TAU if k >= 5 else 0)
    w = am[0] * np.sin(3.1 * t + fa[0]) + am[1] * np.sin(7.3 * t + fa[1]) + am[2] * np.sin(15.0 * t + fa[2]) + z(t); return a + env * w / np.maximum(comprimento(a) * t * .85, .16)


def sorteio(g):
    o = []
    for k in range(5): n = g.uniform(-.016, .016, 30); o.append((g.uniform(0, TAU, 3), g.uniform(.6, 1, 3) * (.040, .026, .012), lambda t, n=n: np.interp(t, np.linspace(0, 1, 30), n)))
    return o + [o[0]]


# ------------------------------------------------------------------ meshing helpers -------------------------------------
class Malha:
    """Collects vertices with their attributes; a column is a list of vertex ids with a rising parameter."""
    def __init__(s): s.at, s.f, s.rot = {}, [], []; s.n = 0

    def por(s, **k):
        m = len(k["p"])
        for a, x in k.items(): s.at.setdefault(a, []).append(np.asarray(x, float).reshape(m, -1))
        s.n += m; return np.arange(s.n - m, s.n)

    def fecho(s, a, ta, b, tb, rot, inv=False):
        """Triangles between two columns whose rows may differ in number."""
        i = j = 0; fs = []
        while i < len(a) - 1 or j < len(b) - 1:
            anda_a = j == len(b) - 1 or (i < len(a) - 1 and (ta[i + 1] + ta[i]) <= (tb[j + 1] + tb[j])); t = (a[i], b[j], a[i + 1]) if anda_a else (a[i], b[j], b[j + 1]); i, j = (i + 1, j) if anda_a else (i, j + 1)
            if len(set(t)) == 3: fs.append(t[::-1] if inv else t)
        s.f += fs; s.rot += [rot] * len(fs)

    def fim(s):
        o = {a: np.vstack(x) for a, x in s.at.items()}; f = np.array(s.f, np.int64); p = o["p"][f]; bom = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) > 1e-7; f = f[bom]; u, r = np.unique(f, return_inverse=True)      # no triangles without area
        o = {a: x[u] for a, x in o.items()}; o["f"] = r.reshape(-1, 3); o["rot"] = np.array(s.rot, float)[bom]; return o


# ------------------------------------------------------------------ bones -----------------------------------------------
def ossos(ca):
    """(name, parent, head, tail, z axis) in straight space: chain just under the skin along the middle of each petal, z = way out."""
    o = []
    for k, nm in enumerate(NOMES):
        pc = (CORTES[k] + CORTES[(k + 1) % 5] + (TAU if k == 4 else 0)) / 2; L = comprimento(pc); s_ = [L * (1 - j) for j in JUNTAS] + [.03]; P = [ca.ponto(a, pc) - ca.normal(a, pc) * .035 for a in s_]; pai = "Head"
        for i in range(4): n = unit(ca.normal((s_[i] + s_[i + 1]) / 2, pc)); o.append(("Face%s%d" % (nm, i + 1), pai, P[i], P[i + 1], n)); pai = o[-1][0]
        y, z = unit(P[3] - P[2]), o[-2][4]; x = unit(np.cross(y, z)); o += [("Face%s%s" % (nm, q), "Face%s3" % nm, P[2] + x * l, P[2] + x * l + y * .2, z) for q, l in (("A", -.16), ("B", .16))]      # +x = way of the growing angle
    o.append(("FaceG", "Head", O + V(0, .05, 0), O + V(0, .35, 0), V(0, 0, 1))); o.append(("FaceC", "Head", O + V(0, -.45, .45), O + V(0, -.45, .75), V(0, 1, 0))); return o


def rig_novo(velho, ca):
    """The skeleton without the old flaps and with the petals."""
    m = [i for i, n in enumerate(velho.nomes) if not n.startswith("Face")]; w = lambda p: S.destorcer(np.array([p], F), T)[0].astype(float); N = ossos(ca)
    return R.Rig([velho.nomes[i] for i in m] + [b[0] for b in N], [velho.pais[i] for i in m] + [b[1] for b in N], [velho.cab[i] for i in m] + [w(b[2]) for b in N], [velho.cau[i] for i in m] + [w(b[3]) for b in N], [velho.zz[i] for i in m] + [b[4] for b in N])


def pesos_petala(rig, k, a, p, base=None):
    """Weights of points of petal k at chart position (a, p). Webs share the first bones of both neighbours. base: rows for the still skull (default Head)."""
    a, p = np.asarray(a, float), np.asarray(p, float); n = len(a); W = np.zeros((n, len(rig.nomes))); pc = (CORTES[k] + CORTES[(k + 1) % 5] + (TAU if k == 4 else 0)) / 2; dp = np.angle(np.exp(1j * (p - pc))); q = pc + np.clip(dp, -.75, .75); L = comprimento(q); d = 1 - a * np.clip(np.cos(dp), .3, 1) ** .3 / L      # 0 hinge .. 1 tip
    r = (.085, .11, .12, .12); t = [np.asarray(sstep(j - x, j + x, d), float) for j, x in zip(JUNTAS, r)]; res = np.ones(n)
    own = np.zeros((n, 5)); H = np.zeros((n, len(rig.nomes))); H[:, rig.i["Head"]] = 1; H = H if base is None else base
    for i in range(4):
        w = res * t[i]; prox = t[i + 1] if i < 3 else 0; own[:, i] = w * (1 - prox); res = w
    # how much of the neighbour: half on the web, nothing a little further
    larg = np.maximum(a, .02); viz = [(k - 1) % 5, (k + 1) % 5]; cs = [CORTES[k], CORTES[(k + 1) % 5]]; mis = np.zeros((n, 2))
    for j in range(2): g = np.abs(np.angle(np.exp(1j * (p - cs[j])))) * larg * .62; s_ = np.maximum(0, TEIA * L - a); mis[:, j] = .5 * (1 - np.asarray(sstep(0, .17, np.hypot(g, s_)), float))
    eu = 1 - mis.sum(1)
    # the sides of the petal belong to the bones A and B
    x = np.clip(dp / ((CORTES[(k + 1) % 5] + (TAU if k == 4 else 0) - CORTES[k]) / 2), -1, 1); al = np.asarray(sstep(.16, .50, d) * sstep(1.0, .74, d), float) * .92; ab = np.column_stack([np.asarray(sstep(.05, 1.0, -x), float), np.asarray(sstep(.05, 1.0, x), float)]) * al[:, None]; M = own.sum(1); own *= (1 - ab.sum(1))[:, None]
    for j in range(2): W[:, rig.i["Face%s%s" % (NOMES[k], "AB"[j])]] += M * ab[:, j]
    for i in range(4):
        W[:, rig.i["Face%s%d" % (NOMES[k], i + 1)]] += own[:, i] * eu
        for j in range(2): W[:, rig.i["Face%s%d" % (NOMES[viz[j]], i + 1)]] += own[:, i] * mis[:, j]
    return W + H * (1 - W.sum(1, keepdims=True))


def quatro(W):
    k = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, k, 1); w[w < .012] = 0; w /= w.sum(1, keepdims=True); return k.astype(np.int16), w.astype(F)


# ------------------------------------------------------------------ the petals ------------------------------------------
def fileiras(g):
    """Rows of a tear (fraction tip .. web): thorns are three rows close together. Returns the rows and the indices of the thorns."""
    c = np.linspace(.13, .84, 8) + g.uniform(-.03, .03, 8); r = np.r_[0, .045, (c[:, None] + [-.020, 0, .020]).ravel(), 1.0]; x = [r[0]]
    for q in r[1:]:
        while q - x[-1] > .062: x.append(x[-1] + (q - x[-1]) / np.ceil((q - x[-1]) / .062))
        x.append(q)
    x = np.array(x); return x * TEIA, np.array([np.argmin(np.abs(x - q)) for q in c])


def folha(ca, nm, meio, lado, t, xy, c, esp, g, poda):
    """Torn edge of the flesh in the chart, row by row with the tear: the traced outline, never narrower than the skin, with thorns."""
    A_, B_ = (np.array(q, float) * [1, -1] / 357 for q in CONTORNO[nm]); base = (A_[0] + B_[0]) / 2; e = A_[-1] - base; comp = np.linalg.norm(e); e /= comp; l = np.array([-e[1], e[0]]); Q = (A_ if lado < 0 else B_) - base; s_, y = Q @ e / comp, Q @ l
    ac = np.r_[0, np.cumsum(np.hypot(np.diff(Q[:, 0]), np.diff(Q[:, 1])))]; u = 1 - t / TEIA; ac /= ac[-1]; s_, y = PchipInterpolator(ac, s_)(u), PchipInterpolator(ac, y)(u); eixo = np.array([np.cos(meio), np.sin(meio)]); lat = np.array([-eixo[1], eixo[0]]); aw = TEIA * comprimento(meio); ax = aw - s_ * (aw + PASSA[nm])
    kk = ca.largura(np.abs(ax), np.full(len(ax), meio + (np.pi if 0 else 0))); q = eixo * ax[:, None] + lat * (y / np.maximum(kk, .5))[:, None]
    # never narrower than the skin of the petal
    a, p = polar(q); cs = c(np.clip(a / comprimento(p), 0, 1)); falta = .016 / np.maximum(a * .8, .03) - np.angle(np.exp(1j * (p - cs))) * lado; frente = (q @ eixo) > .03; p = np.where(frente & (falta > 0), p + lado * falta, p); q = plano(a, p)
    fim = np.asarray(sstep(TEIA, TEIA - .16, t), float)[:, None]; q = xy * (1 - fim) + q * fim
    tg = np.gradient(q, axis=0); n = np.column_stack([tg[:, 1], -tg[:, 0]]); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; n *= np.sign((n @ lat) * lado + 1e-9)[:, None]; n[0] = -eixo; w = .008 * np.sin(40 * t + g.uniform(0, 6)); w[esp] = .006 + .040 * g.uniform(0, 1, len(esp)) ** 2.2; tr = np.array(CONTORNO[nm][0 if lado < 0 else 1], float); fa = np.r_[0, np.cumsum(np.hypot(*np.diff(tr, axis=0).T))]; fa /= fa[-1]; w[[esp[np.argmin(np.abs(t[esp] / TEIA - 1 + np.interp(np.argmin(np.hypot(*(np.array(PchipInterpolator(fa, tr)(np.linspace(0, 1, 200))) - q).T)) / 199, [0, 1], [0, 1])))] for q in GANCHOS.get((nm, lado), [])]] = g.uniform(.075, .105, len(GANCHOS.get((nm, lado), []))); w[[i for i in range(len(t)) if (nm, lado, i) in poda]] = -.004; return q + n * (w * fim[:, 0])[:, None]


COLUNAS = (0, .10, .24, .40, .56, .70, .84, .94, 1.0)


def petalas(ca, rig, g, poda=()):
    """Outer skin (piece cabeca) and flesh (piece flor) of the five petals, in straight space, closed. The skin goes on past the tear to the ragged edge:
    closed, that surplus lies folded under the neighbours and shows the same texels as the skin above it."""
    pele, carne = Malha(), Malha(); sorte = sorteio(np.random.default_rng(21)); aro, alvos, fios = [], [], []; tm = np.r_[0, np.linspace(.09, TEIA, N_MEIO - 1)]; fundo = np.array([.95, 1.0, 1.10]); fil = [fileiras(g) for _ in range(5)]
    for k, nm in enumerate(NOMES):
        cc = [lambda t, j=j: costura(k + j, t, sorte) for j in (0, 1)]; meio = (CORTES[k] + CORTES[(k + 1) % 5] + (TAU if k == 4 else 0)) / 2; tt = [fil[(k + j) % 5][0] for j in (0, 1)]; so = lambda q, h, W: dict(p=ca.ponto(*polar(q)) - ca.normal(*polar(q)) * np.asarray(h)[:, None], n=ca.normal(*polar(q)), xy=q, W=W, frente=np.ones(len(q)))
        # ---- skin: columns from the middle of the face to behind the hinge
        cols = []
        for u in np.linspace(0, 1, 7): t = np.r_[tt[0] if u == 0 else tt[1] if u == 1 else tm, fundo]; p = (1 - u) * cc[0](t) + u * cc[1](t); a = t * comprimento(p); cols.append((pele.por(**so(plano(a, p), 0 * t, pesos_petala(rig, k, a, p))), t))
        for (a, ta), (b, tb) in zip(cols[:-1], cols[1:]): pele.fecho(a, ta, b, tb, 1.0, inv=True)
        aro += [c[0][-1] for c in cols][:-1]
        # ---- surplus of the skin, up to the ragged edge
        beira, sob = [], []
        for j, lado in enumerate((-1, 1)):
            t = tt[j]; p = cc[j](t); xy = plano(t * comprimento(p), p); e = folha(ca, nm, meio, lado, t, xy, cc[j], fil[(k + j) % 5][1], g, poda); alvos.append((k, e, t)); w = np.linalg.norm(e - xy, axis=1); vivo = np.asarray(sstep(TEIA, TEIA - .12, t), float); s_ = np.clip(w / .12, 0, 1.2); W = pesos_petala(rig, k, t * comprimento(p), p); h = .034 + .046 * s_ * vivo
            linhas = [(xy, 0 * t), (xy * .7 + e * .3, .024 + .014 * s_ * vivo), (e, h)]; ids = [pele.por(**so(q, d, W)) for q, d in linhas]; beira.append((t, xy, e, h)); fios += [(nm, lado, i, q) for i, q in enumerate(ids[2])]; sob += [np.column_stack([q, d]) for q, d in linhas]
            for a_, b_ in zip(ids[:-1], ids[1:]): pele.fecho(a_, t, b_, t, 1.5, inv=lado > 0)
        sob = np.vstack(sob); casca = LinearNDInterpolator(sob[:, :2] + g.normal(0, 1e-6, (len(sob), 2)), sob[:, 2], fill_value=0)
        # ---- flesh: columns between the two edges; towards the hinge they follow the ring instead of the chord
        f2 = fundo[:2]; dentro = []; reta = lambda j, t, i: np.column_stack([np.interp(t, np.r_[beira[j][0], f2], np.r_[beira[j][i][:, c], plano(f2 * comprimento(cc[j](f2)), cc[j](f2))[:, c]]) for c in (0, 1)]); fio = [np.column_stack([reta(j, q, 2)]) for j in (0, 1) for q in [np.linspace(0, TEIA, 160)]]
        for u in COLUNAS:
            t = np.r_[(tt[0] if u < .5 else tt[1]) if u in (0, .10, .94, 1.0) else tm, f2]; q = reta(0, t, 2) * (1 - u) + reta(1, t, 2) * u; pr = (1 - u) * cc[0](t) + u * cc[1](t); arco = plano(t * comprimento(pr), pr) - (reta(0, t, 1) * (1 - u) + reta(1, t, 1) * u); q = q + arco * np.asarray(sstep(.30, .88, t), float)[:, None]
            a, p = polar(q); viva = np.asarray(sstep(TEIA + .02, TEIA - .18, t), float); x = abs(2 * u - 1); j = 0 if u < .5 else 1; borda = np.interp(t, beira[j][0], beira[j][3]); almofada = .140 * np.exp(-((x - .74) / .19) ** 2) + .034 * (1 - float(sstep(.35, .75, x))); rug = .014 * np.sin(p * 9 + 5 * a) * (1 - x ** 4) + .018 * np.asarray(perlin(np.column_stack([q * 5.5, np.full(len(q), k * 3.7)]).astype(F), 77), float)
            h = borda if x > .999 else np.maximum((almofada + .024 + rug) * (1 - .5 * np.exp(-(t / .10) ** 2)), casca(q) + .030); h = h * viva + BASE * (1 - viva); r = np.min([np.linalg.norm(q[:, None] - f_[None], axis=2).min(1) for f_ in fio], 0)
            dentro.append((carne.por(p=ca.ponto(a, p) - ca.normal(a, p) * h[:, None], W=pesos_petala(rig, k, a, p), uv=q * [-1, 1], peca=np.full(len(t), k), ang=pr, vai=1 - t, beira=r), t))      # seen from inside the picture is mirrored
        for (a, ta), (b, tb) in zip(dentro[:-1], dentro[1:]): carne.fecho(a, ta, b, tb, 20 + k)
    return pele, carne, aro, sorte, alvos, fios


def viradas(rig, pele, fios, pose):
    """Edge points of the open flower whose outer side looks at the prey: (petal, side, row)."""
    m = {k: np.vstack(pele.at[k]) for k in ("p", "W")}; wi, wv = quatro(m["W"]); v = rig.pele(S.destorcer(m["p"].astype(F), T).astype(float), wi, wv, rig.mundo(pose)); f = np.array(pele.f); n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12; ruim = set(f[(np.array(pele.rot) == 1.5) & (n[:, 1] > .15)].ravel().tolist()); return {(a, b, i) for a, b, i, q in fios if int(q) in ruim}


def garganta(ca, rig, carne, sorte):
    """Gum ring, throat and end cap: one continuous wall that hangs from the hinge of the five petals. Returns the line of the lip."""
    G, Hd = rig.i["FaceG"], rig.i["Head"]; lab = lambda p: O + np.stack([-GARG[0] * np.cos(p), .13 + .28 * np.sin(p) ** 2 - RECUO, GARG[1] * np.sin(p)], -1)
    PASSOS = [(0, 0, .0), (.45, .020, .4), (.80, .040, .75), (1.0, .015, 1), (.93, -.09, 1), (.82, -.20, 1), (.60, -.30, 1), (.0, -.36, 1)]; D = np.linspace(0, 1, len(PASSOS))      # hinge -> lip or lip -> middle, depth, share of FaceG
    for k in range(5):
        c0 = CORTES[k]; c1 = CORTES[(k + 1) % 5] + (TAU if k == 4 else 0); cs = []
        for u in COLUNAS:
            p = c0 * (1 - u) + c1 * u; p1 = (1 - u) * costura(k, np.array([1.0]), sorte) + u * costura(k + 1, np.array([1.0]), sorte); a1 = comprimento(p1); H0 = (ca.ponto(a1, p1) - ca.normal(a1, p1) * BASE)[0]; Lb = lab(np.array([p]))[0]; on = .012 * np.sin(5 * p + 1) + .008 * np.sin(11 * p); P, W = [], np.zeros((len(PASSOS), len(rig.nomes)))
            for i, (f, y, gg) in enumerate(PASSOS): P.append(H0 * (1 - f) + Lb * f + A * (y + .15 * ((H0 - Lb) @ A) * np.sin(np.pi * f)) if i < 4 else O + (Lb - O) * [f, 1, f] + A * (y + on)); W[i, G] = gg; W[i, Hd] = 1 - gg
            W[0] = pesos_petala(rig, k, a1, p1)[0]; n = len(P); an = np.full(n, p1[0] * 1.0) * (1 - D) + p * D; cs.append((carne.por(p=np.array(P), W=W, uv=plano(.55 * (1 - D), np.full(n, p)), peca=np.full(n, 5), ang=an, vai=-D, beira=np.ones(n)), D))
        for (a, ta), (b, tb) in zip(cs[:-1], cs[1:]): carne.fecho(a, ta, b, tb, 25)
    return lab


def dente(carne, base, dirc, comp, raio, W, curva, rot, lados=5):
    """Thin needle, bent, five sided. All of them share the texels of the first."""
    d = unit(dirc); x = unit(np.cross(d, curva)); y = np.cross(d, x); cols = []; t = np.array([0, .30, .66, 1.0]); r = np.array([1.0, .82, .50, 0])
    for a in np.arange(lados + 1) * TAU / lados: P = base + np.outer(t, d) * comp - np.outer(t * t, y) * comp * .16 + np.outer(r, x * np.cos(a) + y * np.sin(a)) * raio; cols.append((carne.por(p=P, W=np.repeat(W[None], 4, 0), uv=np.column_stack([np.full(4, a / TAU * .12), t * .26]), peca=np.full(4, 6), ang=np.full(4, a), vai=t, beira=np.ones(4)), t))
    for (a, ta), (b, tb) in zip(cols[:-1], cols[1:]): carne.fecho(a, ta, b, tb, rot)


def dentes(ca, rig, carne, lab, g):
    W = np.zeros(len(rig.nomes)); W[rig.i["FaceG"]] = 1; n = 24; rot = iter(range(26, 99))
    for i in range(n): p = (i + g.uniform(-.28, .28)) / n * TAU; comp = (.15 + .14 * np.sin(p) ** 2) * g.uniform(.70, 1.28); b = lab(np.array([p]))[0]; para = unit((O - b) * [1, 0, 1]); q = np.radians(g.uniform(18, 40)); dente(carne, b - para * .012, para * np.cos(q) + A * np.sin(q) + g.normal(0, .07, 3), comp, .0165 * g.uniform(.85, 1.2) * (.8 + 1.2 * comp), W, A, next(rot))
    # a few loose ones on the petals, rooted in the flesh near the throat: petal, fraction hinge -> tip, across, length
    for nm, d, c, comp in (("U", .42, -.10, .20), ("U", .52, .03, .17), ("U", .38, .15, .13), ("R", .40, .05, .12), ("L", .74, -.04, .10), ("L", .46, .10, .13), ("RD", .40, -.04, .11), ("LD", .44, .08, .12)):
        k = NOMES.index(nm); pm = (CORTES[k] + CORTES[(k + 1) % 5] + (TAU if k == 4 else 0)) / 2; ex = np.array([np.cos(pm), np.sin(pm)]); q = ex * comprimento(pm) * (1 - d) + np.array([-ex[1], ex[0]]) * c; a, p = polar(q); nn = ca.normal(a, p); rad = unit(ca.ponto(a + .05, p) - ca.ponto(a - .05, p)); dente(carne, ca.ponto(a, p) - nn * .030, -nn + rad * .55 + g.normal(0, .06, 3), comp, .0165, pesos_petala(rig, k, np.array([a]), np.array([p]))[0], rad, next(rot))


# ------------------------------------------------------------------ the rest of the head ---------------------------------
def cranio(ca, rig, Z, velho, pele, aro):
    """Back of the head and neck from the first head mesh, sewn to the last ring of the petals."""
    v, f = S.torcer(Z["cabeca|v"].astype(F), T).astype(float), Z["cabeca|f"]; key = np.unique(np.round(v / 2e-4).astype(np.int64), axis=0, return_index=True, return_inverse=True); v = v[key[1]]; f = key[2].ravel()[f]; wi, wv = Z["cabeca|wi"][key[1]], Z["cabeca|wv"][key[1]]
    a, p = ca.inverso(v); perto = (a < 1.10 * comprimento(p) + .055) & (v[:, 1] > -.12); f = f[~perto[f].any(1)]
    e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True); viz = {}
    for x, y in u[c == 1]: viz.setdefault(x, []).append(y); viz.setdefault(y, []).append(x)
    # the hole of the face = boundary loop whose points are nearest to the ring
    melhor = None; resta = set(viz)
    while resta:
        i = resta.pop(); laco = [i]; ant, at = -1, i
        while True:
            nx = [q for q in viz[at] if q != ant and q in resta]
            if not nx: break
            ant, at = at, nx[0]; resta.discard(at); laco.append(at)
        m = np.abs(a[laco] - 1.1 * comprimento(p[laco])).mean()
        if len(laco) > 12 and (melhor is None or m < melhor[0]): melhor = (m, laco)
    laco = np.array(melhor[1]); us = np.unique(f); mp = np.full(len(v), -1); W = np.zeros((len(us), len(rig.nomes)))
    for j in range(4):
        for i, (b, w) in enumerate(zip(wi[us, j], wv[us, j])): n = velho.nomes[b]; W[i, rig.i["Head" if n.startswith("Face") else n]] += w
    q = v[us]; cr = np.asarray(sstep(O[2] + .22, O[2] + .74, q[:, 2]) * sstep(.04, .34, a[us] - 1.1 * comprimento(p[us])), float); W[:, rig.i["FaceC"]] = W[:, rig.i["Head"]] * cr; W[:, rig.i["Head"]] *= 1 - cr
    nrm = S.normais(v.astype(F), f).astype(float); ids = pele.por(p=v[us], n=nrm[us], xy=np.zeros((len(us), 2)), W=W, frente=np.zeros(len(us))); mp[us] = ids; pele.f += [tuple(x) for x in mp[f]]; cx = v[f].mean(1); pele.rot += [2.0 if x > 0 else 3.0 for x in cx[:, 0]]
    # seam: both loops by angle, starting at the same place
    P = np.vstack(pele.at["p"]); ang = lambda i: ca.inverso(P[i])[1]; A1 = np.array(aro); a1 = ang(A1); o1 = np.argsort(a1); A1, a1 = A1[o1], a1[o1]; L2 = mp[laco]; a2 = ang(L2); passo = np.angle(np.exp(1j * np.diff(np.r_[a2, a2[0]]))).sum(); L2, a2 = (L2, a2) if passo > 0 else (L2[::-1], a2[::-1]); j = np.argmin(np.abs(np.angle(np.exp(1j * (a2 - a1[0]))))); L2 = np.r_[L2[j:], L2[:j]]; un = np.r_[np.angle(np.exp(1j * (ang(L2[:1]) - a1[0]))), np.angle(np.exp(1j * np.diff(ang(L2))))].cumsum() + a1[0]
    ida, ta = np.r_[A1, A1[0]], np.r_[a1, a1[0] + TAU]; idb, tb = np.r_[L2, L2[0]], np.r_[un, un[0] + TAU]
    # the ring belongs to the front texture; its copy opens the texture seam at the back
    dup = pele.por(**{k: np.vstack(x)[A1] for k, x in pele.at.items()}); pele.at["frente"][-1][:] = 0; ida = np.r_[dup, dup[0]]; n0 = len(pele.f); pele.fecho(ida, ta, idb, np.maximum.accumulate(tb), 2.0); Q = np.vstack(pele.at["p"])
    for i in range(n0, len(pele.f)): pele.rot[i] = 2.0 if Q[list(pele.f[i])].mean(0)[0] > 0 else 3.0
    return len(us)


def normais_carne(v, f):
    """Smooth normals; the petals, the gum and the repeated columns of the teeth meet without a crease."""
    g = np.unique(np.round(v / 2e-4).astype(np.int64), axis=0, return_inverse=True)[1].ravel(); c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); n = np.zeros((g.max() + 1, 3))
    for i in range(3): np.add.at(n, g[f[:, i]], c)
    n = n[g]; return (n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)).astype(F)


def abrir(ca, rig, alvos):
    """Angles, side bends and stretch of the petals that lay the torn edge over the traced outline seen from the front (least squares). -> pose of the face bones."""
    pose = {"FaceG": dict(r=[0, 0, 0], t=[0, RECUO, 0]), "FaceC": dict(r=[0, 0, 0], t=[0, -AFUNDA[1], AFUNDA[0]])}; ini = dict(U=(72, 22, 2, -10), R=(62, 18, 2, -8), RD=(72, 26, 4, -8), LD=(70, 24, 4, -8), L=(62, 18, 4, -8)); tot = 0
    for k, nm in enumerate(NOMES):
        P, W, Q = [], [], []
        for (_, e, t), px in zip([a for a in alvos if a[0] == k], CONTORNO[nm]):
            a, p = polar(e); P.append(ca.ponto(a, p) - ca.normal(a, p) * .05); W.append(pesos_petala(rig, k, a, p)); c = (np.array(px, float) - (645, 480)) * [1, -1] / 357; ac = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; Q.append(np.column_stack([PchipInterpolator(ac / ac[-1], c[:, i])(1 - t / TEIA) for i in (0, 1)]))
        v = S.destorcer(np.vstack(P).astype(F), T).astype(float); wi, wv = quatro(np.vstack(W)); Q = np.vstack(Q); t_ = np.concatenate([a[2] for a in alvos if a[0] == k]); peso = np.where(t_ < TEIA - .12, 1.0, .0); x0 = np.r_[np.array(ini[nm], float) / 60, np.zeros(7), 1, 0, 1, 0]

        def monta(x): return R.petalas(rig, {nm: x[:4] * 60}, {nm: x[4:8] * 60}, {nm: np.r_[0, x[8:11]] * .1}, {nm: x[11:15] * .1})

        def erro(x): m = rig.pele(v, wi, wv, rig.mundo(monta(x))); return np.r_[((-m[:, 0] - Q[:, 0]) * peso), ((m[:, 2] - O[2] - Q[:, 1]) * peso), (x - x0)[:4] * 1.3, x[4:8] * .8, np.maximum(0, x[8:11] - .9) * 1.5, np.diff(x[8:11]) * .1, np.minimum(0, x[8:11]) * 5, (x[11:15] - [1, 0, 1, 0]) * .06, np.maximum(0, np.abs(x[11:15]) - 2.6) * 1.5]
        r = least_squares(erro, x0, max_nfev=60); m = rig.pele(v, wi, wv, rig.mundo(monta(r.x))); d = np.hypot(-m[:, 0] - Q[:, 0], m[:, 2] - O[2] - Q[:, 1])[peso > 0]; E.diz("  petal", nm, "mean error %.3f max %.3f studs" % (d.mean(), d.max()), "angles", np.round(r.x[:4] * 60).tolist(), "bend", np.round(r.x[4:8] * 60).tolist(), "stretch", np.round(r.x[8:11] * .1, 3).tolist(), "sides", np.round(r.x[11:15] * .1, 2).tolist())
        pose.update({b: dict(r=np.round(q["r"], 2).tolist(), t=np.round(q["t"], 4).tolist()) for b, q in monta(r.x).items()})
    return pose


def origem(nome):
    """File as montagem left it: the first run keeps a copy, the next ones start from the copy."""
    a, c = os.path.join(B, nome), os.path.join(B, "sem_flor_" + nome); nova = "flor|v" not in np.load(a).files if a.endswith(".npz") else not any(n == "FaceG" for n in json.load(open(a))["nomes"])
    if nova: shutil.copy(a, c)
    return c


if __name__ == "__main__":
    Z = dict(np.load(origem("montagem.npz"))); vr = R.Rig.ler(origem("rig.json")); ca = Carta(np.load(os.path.join(B, "base_cabeca.npz"))["q"].astype(float)); rig = rig_novo(vr, ca); poda = set()
    for volta in range(3): g = np.random.default_rng(5); pele, carne, aro, sorte, alvos, fios = petalas(ca, rig, g, poda); pose = abrir(ca, rig, alvos); poda |= viradas(rig, pele, fios, pose)
    lab = garganta(ca, rig, carne, sorte); dentes(ca, rig, carne, lab, g); cranio(ca, rig, Z, vr, pele, aro); novo = {"cabeca": pele.fim(), "flor": carne.fim()}
    out = {k: v for k, v in Z.items() if not k.startswith(("cabeca|", "dobras"))}; troca = np.array([rig.i.get(n, rig.i["Head"]) for n in vr.nomes]); out.update({k: troca[v].astype(np.int16) for k, v in out.items() if k.endswith("|wi")})
    for nm, m in novo.items():
        wi, wv = quatro(m["W"]); d = dict(v=S.destorcer(m["p"].astype(F), T), f=m["f"], wi=wi, wv=wv, rot=np.round(m["rot"] - .1))
        if nm == "cabeca": d.update(n=m["n"].astype(F), uv=m["xy"].astype(F), frente=m["frente"][:, 0] > .5, copia=m["rot"] == 1.5)      # the surplus takes the texels of the skin it lies under
        else: d.update({k: m[k].astype(F).squeeze() for k in ("uv", "peca", "ang", "vai", "beira")}, copia=m["rot"] > 26, origem=np.full(len(m["f"]), 6))
        novo[nm] = d
    d = novo["flor"]; d["n"] = normais_carne(d["v"], d["f"]); Mx = rig.mundo(pose); d["aberta"] = rig.pele(d["v"].astype(float), d["wi"], d["wv"], Mx).astype(F)
    out.update({"%s|%s" % (nm, k): x for nm, d in novo.items() for k, x in d.items()}); np.savez(os.path.join(B, "montagem.npz"), **out); rig.salvar(os.path.join(B, "rig.json")); json.dump(pose, open(os.path.join(B, "flor_aberta.json"), "w")); E.diz("FLOR", {k: len(m["f"]) for k, m in novo.items()}, "bones", len(rig.nomes), "total", sum(len(x) for k, x in out.items() if k.endswith("|f")))
