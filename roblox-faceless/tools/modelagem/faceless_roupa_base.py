"""faceless_roupa_base.py — garment shells of the rotten bellhop uniform (before the cloth simulation) + collision body.
The shells are iso-surfaces of the closed body distance field at a variable offset, cut along noisy level lines (hem, cuffs,
burst back seam, open front, torn knees), so the simulation starts from cloth that already has its tears.
Usage: python3 faceless_roupa_base.py --out=dir            Story: FACELESS-MONSTRO"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy import ndimage as nd
import faceless_sdf as S, faceless_anatomia as A, faceless_escultura as E
from faceless_sdf import F, V, sstep, perlin, fbm

OUT = E.OUT


def membro(q, lado, m):
    """t and radial distance of straight-space points around a limb of the given side (+1 right, -1 left)."""
    r = q * np.array([lado, 1, 1], F); d = r - m.A.astype(F); t = (d @ m.w.astype(F)) / F(m.L); return t, np.linalg.norm(d - np.outer(t * m.L, m.w).astype(F), axis=1), r


def relaxar(v, f, vol, lo, h, it=12):
    """Evens out the triangles while staying on the iso-surface vol = 0."""
    A_ = S.adjacencia(f, len(v)); g = np.gradient(vol, h)
    for _ in range(it):
        v = v + F(.5) * (A_ @ v - v); c = ((v - lo) / h).T; d = nd.map_coordinates(vol, c, order=1, mode="nearest")
        n = np.column_stack([nd.map_coordinates(x, c, order=1, mode="nearest") for x in g]); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; v = (v - n * d[:, None]).astype(F)
    return v


def cortar(v, f, phi):
    """Keeps phi >= 0. Vertices next to the line are snapped onto it: a clean border without slivers."""
    phi = phi.astype(np.float64).copy(); e = np.unique(np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0)
    a, b = phi[e[:, 0]], phi[e[:, 1]]; x = (a * b) < 0; e, a, b = e[x], a[x], b[x]; t = a / (a - b)
    perto0 = t < .5; i = np.where(perto0, e[:, 0], e[:, 1]); j = np.where(perto0, e[:, 1], e[:, 0]); tt = np.where(perto0, t, 1 - t)
    o = np.lexsort((tt, i)); i, j, tt = i[o], j[o], tt[o]; _, k = np.unique(i, return_index=True); i, j, tt = i[k], j[k], tt[k]
    v = v.copy(); v[i] = v[i] + (v[j] - v[i]) * tt[:, None]; phi[i] = 0
    ff = f[(phi[f] >= -1e-9).all(1) & (phi[f] > 1e-9).any(1)]; return v, ff


def limpar(v, f, minimo=.02):
    """Drops small loose islands and unused vertices; returns also the kept original indices."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = len(v); e = np.vstack([f[:, [0, 1]], f[:, [1, 2]]]); _, lab = connected_components(coo_matrix((np.ones(len(e), bool), (e[:, 0], e[:, 1])), shape=(n, n)), directed=False)
    us = np.zeros(n, bool); us[f] = True; cnt = np.bincount(lab[us], minlength=lab.max() + 1); ok = us & (cnt[lab] > minimo * us.sum()); mp = np.cumsum(ok) - 1
    ff = f[ok[f].all(1)]; return v[ok], mp[ff].astype(np.int32), np.nonzero(ok)[0]


def ruido1(x, y, seed, esc): return perlin(np.column_stack([x * esc, y * esc, np.full(len(x), seed * 3.7)]).astype(F), seed)


def rasgo(s, z, seed):
    """Raggedness of a torn hem as a function of the position s along it: long strips + bites + fine teeth (studs)."""
    a = ruido1(s, z * 0, seed, 2.4); b = ruido1(s, z * 0, seed + 1, 6.1)
    return .16 * a - .34 * np.maximum(b - .12, 0) ** .8 + .20 * np.maximum(-b - .25, 0) + .030 * ruido1(s, z * .4, seed + 2, 15.0)


# ------------------------------------------------------------------ jacket -------------------------------------------
def casca(lo, hi, h, desloc, fecha, liso=.035):
    """Iso-surface of the closed body field at the offset desloc(straight points)."""
    vol, lo = E.forma(lo, hi, h, borrar=.6)
    ed = np.minimum(vol, S.fechar(vol, h, fecha, 1) + F(.004)); ed = nd.gaussian_filter(ed, liso / h)
    X = np.stack(np.meshgrid(*E.eixos(ed, lo, h), indexing="ij"), -1).reshape(-1, 3); q = S.torcer(X, E.TORCAO); ed = ed - desloc(q).reshape(ed.shape).astype(F)
    v, f = S.malha(ed, lo, h); v = relaxar(v, f, ed, lo, h); return v, f


def desloc_casaco(q):
    x, y, z = q.T; ax = np.abs(x); r = q.copy(); r[:, 0] = ax
    t, d = [k for k in membro(r, 1, A.ARM)[:2]]; tf, df = membro(r, 1, A.FORE)[:2]
    man = np.where(tf > 0, .088 + .045 * np.clip(tf, 0, .6), .056 + .034 * np.clip(t, 0, 1)); tor = .058 + .040 * sstep(7.5, 6.6, z) - .012 * sstep(7.9, 8.2, z)
    w = sstep(.60, .90, ax); return tor * (1 - w) + man * w


def buraco(phi, q, lista):
    for c, r_, sd in lista:
        d = np.linalg.norm(q - np.asarray(c, F), axis=1); phi = np.where(d < r_ * 2.2, np.minimum(phi, d - r_ * (1 + .55 * perlin(q * F(6.5), sd) + .3 * perlin(q * F(17), sd + 1))), phi)
    return phi


def casaco(h=.022):
    v, f = casca((-2.75, -1.05, 4.0), (2.75, .85, 8.75), h, desloc_casaco, .13, .050); q = S.torcer(v, E.TORCAO); x, y, z = q.T; ax = np.abs(x); lado = np.where(x >= 0, 1, -1)
    ang = np.arctan2(x, y + .12); phi = np.full(len(v), 9.0)
    # collar: plane tilted with the neck, higher at the nape
    pesc = (ax < .42) & (z > 7.85); topo = 8.285 - .28 * (y + .10) + .020 * ruido1(ang * .6, z * 0, 5, 3.0) - z; phi = np.where(pesc, np.minimum(phi, topo), phi)
    vao = np.abs(x - .02) - (.012 + .42 * np.clip(z - 8.00, 0, 1)) * (1 + .3 * ruido1(z, z * 0, 6, 9.0)); phi = np.where(pesc & (y > 0) & (z > 8.0), np.minimum(phi, vao), phi)      # collar open at the throat
    # sleeves: torn at different heights, the left one shorter
    for s, corte, seed in ((1, .34, 11), (-1, .20, 21)):
        tf, d, r = membro(q, s, A.FORE); m = (x * s > .75); a = np.arctan2(*(r - A.FORE.A.astype(F)) @ np.array([np.cross(A.FORE.w, A.FORE.fa), A.FORE.fa]).T.astype(F)[:, [0, 1]].T if False else ((r - A.FORE.A.astype(F)) @ A.FORE.fa.astype(F), (r - A.FORE.A.astype(F)) @ np.cross(A.FORE.w, A.FORE.fa).astype(F)))
        borda = corte * A.FORE.L + rasgo(a * .30, z, seed) * 1.15; phi = np.where(m & (z < 6.6), np.minimum(phi, borda - tf * A.FORE.L), phi)
    # hem of the short jacket: over the lower ribs, longer behind
    tronco = ax < .80; bar = 6.52 - .10 * np.cos(ang) + .05 * np.sin(ang * 1.0 + .6) + rasgo(ang * .55, z, 31); phi = np.where(tronco & (z < 7.2) & ~((ax > .72) & (z > 6.9)), np.minimum(phi, z - bar), phi)
    # open front below the last button (inverted V, off centre), burst seam along the spine
    fr = (y > -.05) & tronco; w = .020 + .30 * np.clip(7.02 - z, 0, 1) ** 1.15; ab = np.abs(x - .045 - .05 * (7.0 - z)) - w * (1 + .35 * ruido1(z, x * 0, 41, 7.0)); phi = np.where(fr & (z < 7.02), np.minimum(phi, ab), phi)
    co = (y < -.12) & (ax < .45); k = sstep(6.62, 6.86, z) * sstep(7.93, 7.66, z); wb = (.150 * k + .012) * (1 + .55 * ruido1(z, np.sign(x) * 4, 51, 4.2) + .30 * ruido1(z, np.sign(x) * 4, 52, 11.0)); costa = np.abs(x + .018 * np.sin(z * 5)) - wb
    phi = np.where(co & (z > 6.60) & (z < 7.95), np.minimum(phi, costa), phi)
    # torn holes: the elbow is a real opening, the small ones are only marked (furo < 0) and baked through to the skin
    phi = buraco(phi, q, ((A.ELB + V(.07, -.17, .02), .150, 61),)); furo = buraco(np.full(len(v), 9.0), q, ((A.SHO * V(-1, 1, 1) + V(.06, .16, .10), .100, 62), (V(.50, .10, 6.98), .105, 63), (V(-.44, -.33, 7.02), .095, 64), (V(-1.42, -.20, 6.75), .09, 65), (V(.62, -.42, 7.42), .07, 66)))
    v = np.column_stack([v, np.clip(furo, -9, 9)]).astype(F)
    v, f = cortar(v, f, phi); v, f, _ = limpar(v, f, .05); furo = v[:, 3]; v = v[:, :3]; q = S.torcer(v, E.TORCAO); x, y, z = q.T; ax = np.abs(x); sg = np.sign(x)
    # material metric: axis of the cloth, extra length along (gu) and across (gc) it, shear (tau, twisted sleeves)
    r = q.copy(); r[:, 0] = ax; tf = membro(r, 1, A.FORE)[0]; t = membro(r, 1, A.ARM)[0]; mg = sstep(.70, .95, ax); no = sstep(0, .06, tf)[:, None]; eixo = A.ARM.w * (1 - no) + A.FORE.w * no; eixo[:, 0] *= sg
    eixo = eixo * mg[:, None] + np.array([0, 0, -1.0]) * (1 - mg)[:, None]; eixo /= np.linalg.norm(eixo, axis=1, keepdims=True); cot = np.exp(-(np.minimum(np.abs(t - 1), np.abs(tf)) / .16) ** 2)
    baixo = sstep(7.35, 6.7, z); bot = np.exp(-((ax - .20) / .10) ** 2) * (y > 0) * np.cos(np.clip(z - 7.0, 0, 9) * 2 * np.pi / .235)
    gu = mg * (.13 + .24 * cot + .06 * sstep(.1, .3, tf)) + (1 - mg) * (.075 + .03 * baixo); gc = mg * (.03 + .05 * cot) + (1 - mg) * (.004 + .080 * baixo - .045 * bot * (1 - .6 * baixo))
    tau = mg * (.30 * np.sin(t * 5.0 + sg) + .38 * np.sin(tf * 9 - sg)) + (1 - mg) * .10 * np.sin(z * 4 + ax * 3)
    pino = (sstep(7.90, 7.98, z) * (ax < .74) + (z > 8.04)) > .5
    return dict(v=v, f=f, q=q, furo=furo, pino=pino.astype(F), eixo=eixo.astype(F), gu=gu.astype(F), gc=gc.astype(F), tau=tau.astype(F))


# ------------------------------------------------------------------ trousers -----------------------------------------
def corda_z(ang):
    """Height of the cord that holds the trousers up, around the waist (ang: 0 front, + right): it hangs from the hip bones."""
    return 5.415 - .120 * np.cos(ang) + .020 * np.sin(ang * 2 + .8) + .010 * np.sin(ang * 5 + 1)


def desloc_calca(q):
    """Clearance of the cloth: pinched under the cord, flaring in gathers above it, blousing below, baggy at the knees."""
    x, y, z = q.T; ang = np.arctan2(x, y + .05); h = z - corda_z(ang); on = ruido1(np.cos(ang), np.sin(ang), 72, 1.6); prega = .5 + .5 * np.sin(ang * 23 + 5.0 * on); aperto = np.exp(-(h / .030) ** 2)
    boca = np.asarray(sstep(.015, .12, h)); blusa = np.asarray(sstep(-.02, -.16, h) * sstep(-.75, -.30, h)); return .034 + .020 * sstep(5.3, 4.7, z) + .042 * sstep(4.4, 2.9, z) + .018 * sstep(2.6, 1.6, z) - .021 * aperto + boca * (.020 + .052 * prega * np.clip(.7 + 1.2 * on, .2, 1.3)) + blusa * .026 + .020 * prega * np.exp(-((h + .05) / .11) ** 2) * (1 - aperto) * (h < .015)


def calca(h=.022):
    v, f = casca((-1.05, -.75, .85), (1.05, .75, 6.0), h, desloc_calca, .12); q = S.torcer(v, E.TORCAO); x, y, z = q.T; ax = np.abs(x); ang = np.arctan2(x, y + .05)
    ca, sa = np.cos(ang), np.sin(ang); hc = z - corda_z(ang); cos_ = .128 + .040 * ruido1(ca, sa, 71, 1.7) + .022 * ruido1(ca, sa, 73, 5.5) - .16 * np.maximum(ruido1(ca, sa, 74, 2.6) - .22, 0) - hc; phi = cos_      # frayed waistband, above the cord
    braguilha = np.abs(x - .055 + .02 * np.sin(z * 14)) - .040 * sstep(5.12, 5.42, z) * (1 + .3 * ruido1(z, z * 0, 75, 9.0)); phi = np.where((y > 0) & (ax < .25) & (z > 5.10) & (np.abs(hc) > .030), np.minimum(phi, braguilha), phi)      # the fly lost its buttons
    for s, alt, seed in ((1, 1.86, 81), (-1, 2.12, 91)):
        m = x * s > 0; a = np.arctan2(ax - .46, y); phi = np.where(m & (z < 3.0), np.minimum(phi, z - alt - 1.35 * rasgo(a * .32 + s, z, seed)), phi)
    phi = buraco(phi, q, ((A.KNEE + V(.01, .17, .05), .150, 101),)); furo = buraco(np.full(len(v), 9.0), q, ((A.KNEE * V(-1, 1, 1) + V(-.05, .16, .62), .110, 102), (V(.56, .02, 3.75), .085, 103), (V(-.50, -.16, 2.15), .10, 104), (V(.30, -.22, 4.9), .09, 105)))
    v, f = cortar(np.column_stack([v, np.clip(furo, -9, 9)]).astype(F), f, phi); v, f, _ = limpar(v, f, .05); furo = v[:, 3]; v = v[:, :3]; q = S.torcer(v, E.TORCAO); x, y, z = q.T; ax = np.abs(x); sg = np.sign(x)
    r = q.copy(); r[:, 0] = ax; t, ts = membro(r, 1, A.THIGH)[0], membro(r, 1, A.SHIN)[0]; pe = sstep(4.95, 4.55, z); no = sstep(0, .06, ts)[:, None]; eixo = A.THIGH.w * (1 - no) + A.SHIN.w * no; eixo[:, 0] *= sg
    eixo = eixo * pe[:, None] + np.array([0, 0, -1.0]) * (1 - pe)[:, None]; eixo /= np.linalg.norm(eixo, axis=1, keepdims=True); jo = np.exp(-((z - 2.70) / .32) ** 2)
    vir = np.exp(-((z - 4.72) / .26) ** 2); gu = pe * (.120 + .24 * jo + .17 * sstep(2.7, 2.1, z) + .10 * vir) + (1 - pe) * .05; gc = pe * (.030 + .05 * jo + .03 * vir) + (1 - pe) * .0; tau = pe * (.34 * np.sin(z * 2.6 + sg * 1.3) + .18 * np.sin(z * 6.1 + sg)) + (1 - pe) * .12 * sg
    # wet cloth clings to the skin in patches: the slack between them bunches into folds instead of sliding down the leg
    m1 = perlin(q * np.array([4.0, 4.0, 5.0], F) + F(3.1) * sg[:, None], 106); m2 = perlin(q * np.array([2.6, 2.6, 2.2], F) + F(1.7) * sg[:, None], 107); gruda = ((z < 2.46) & (z > 1.6) & (m1 > .10)) | ((np.abs(z - 2.80) < .10) & (y > .10) & (m1 > -.12)) | ((z > 3.3) & (z < 4.5) & (m2 > .34))
    return dict(v=v, f=f, q=q, furo=furo, pino=np.maximum(z - corda_z(np.arctan2(x, y + .05)) > -.045, gruda).astype(F), eixo=eixo.astype(F), gu=gu.astype(F), gc=gc.astype(F), tau=tau.astype(F))


def colisor(h=.030):
    """Distance volume of the light body used as the collision object (and its mesh for previews)."""
    vol, lo = E.forma((-2.75, -1.0, .4), (2.75, .9, 9.0), h, borrar=.7); v, f = S.malha(vol, lo, h); return dict(v=v, f=f, vol=vol, lo=np.asarray(lo, F), h=F(h))


if __name__ == "__main__":
    for nome, fn in (("casaco_base", casaco), ("calca_base", calca), ("colisor", colisor)):
        d = fn(); np.savez(os.path.join(OUT, nome + ".npz"), **d); E.diz(nome, len(d["v"]), len(d["f"]))
