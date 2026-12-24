"""faceless_carne.py — paints the inside of the face (atlas Flor: five petals, gum ring, throat, tooth). Nothing comes from a sculpt: fibres, torn rim
and hollows are fields of the flower itself (angle around the throat, way from the hinge to the tip, distance to the torn edge), so they go on from
one piece to the next. Occlusion of the open flower and cavities go into the colour, because the phone shows neither normal maps nor gloss.
Wet dark-wine flesh, no dripping blood (content rules). Output: faceless_Flor_{cor,normal,orm}.png, 1024.
Usage: python3 faceless_carne.py --out=folder [--sai=other_folder]            Story: FACELESS-ROSTO"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy import ndimage as nd
from PIL import Image
import faceless_escultura as E, faceless_rig as R, faceless_sdf as S
from faceless_detalhe import col, mix
from faceless_sdf import F, celular, crista, fbm, perlin, sstep
from faceless_texturas import B, SAI, metade, oito, srgb

T = 2048
RIMA = np.array([.030, .036, .050, .042, .032, 1, 1], F)        # width of the pale torn rim of petals U R RD LD L
BORDA, BORDA_SOMBRA, CRU = col(143, 117, 112), col(68, 36, 41), col(112, 42, 50)
MEDIO, ESCURO, OCO, TENDAO, GOELA = col(112, 38, 46), col(50, 13, 20), col(20, 5, 9), col(150, 92, 90), col(5, 1, 3)
MARFIM, RAIZ = col(204, 188, 164), col(92, 44, 38)


def raster(uv, f, at):
    """Rasterises triangles (uvf: F,3,2) with the vertex attributes at (N,C) into a T x T sheet; row 0 is v = 0."""
    M_, A = np.zeros((T, T), bool), np.zeros((T, T, at.shape[1]), F); P = uv * T - .5
    for t, i in zip(P, f):
        x0, y0 = np.maximum(np.floor(t.min(0)).astype(int) - 1, 0); x1, y1 = np.minimum(np.ceil(t.max(0)).astype(int) + 2, T); X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); a, b, c = t; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9: continue
        w1 = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / d; w2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / d; w0 = 1 - w1 - w2; e = -.02; m = (w0 >= e) & (w1 >= e) & (w2 >= e)
        yy, xx = Y[m], X[m]; A[yy, xx] = w0[m, None] * at[i[0]] + w1[m, None] * at[i[1]] + w2[m, None] * at[i[2]]; M_[yy, xx] = True
    return M_, A


def ceu(masc, A):
    """Occlusion of the open flower: sky seen from one texel in 16, spread over the sheet."""
    d = np.load(os.path.join(B, "montagem.npz")); rig = R.Rig.ler(os.path.join(B, "rig.json")); Mx = rig.mundo(json.load(open(os.path.join(B, "flor_aberta.json")))); tri = [rig.pele(d[n + "|v"].astype(float), d[n + "|wi"], d[n + "|wv"], Mx)[d[n + "|f"]] for n in ("cabeca", "flor")]
    m = masc[2::4, 2::4]; a = A[2::4, 2::4][m]; n = a[:, 7:10] / (np.linalg.norm(a[:, 7:10], axis=1, keepdims=True) + 1e-9); v = S.visivel(a[:, 4:7] + n * .012, n, np.vstack(tri), 160); i = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); g = np.zeros(m.shape, F); g[m] = v; return np.clip(nd.zoom(nd.gaussian_filter(g[i[0], i[1]], 1.0), 4, order=1)[:T, :T], 0, 1)


if __name__ == "__main__":
    Z, U = np.load(os.path.join(B, "montagem.npz")), np.load(os.path.join(B, "uv.npz")); L = lambda k: Z["flor|" + k]; f = L("f")[U["flor|dono"]]; v = L("aberta"); g = np.unique(np.round(L("v") / 2e-4).astype(np.int64), axis=0, return_inverse=True)[1].ravel(); c = np.cross(v[L("f")[:, 1]] - v[L("f")[:, 0]], v[L("f")[:, 2]] - v[L("f")[:, 0]]); n = np.zeros((g.max() + 1, 3))
    for i in range(3): np.add.at(n, g[L("f")[:, i]], c)
    n = n[g] / (np.linalg.norm(n[g], axis=1, keepdims=True) + 1e-12); masc, A = raster(U["flor|uvf"].astype(float), f, np.column_stack([L("ang"), L("vai"), L("beira"), L("peca"), v, n]).astype(F)); ao = ceu(masc, A); E.diz("CARNE raster", "%.0f%%" % (100 * masc.mean()))
    a = A[masc]; th, vai, beira, pc = a[:, 0], a[:, 1], a[:, 2], np.round(a[:, 3]).astype(int); Q = a[:, 4:7].astype(F); ao = ao[masc]; dente = pc == 6; w1, w2 = perlin(Q * F(3.1), 701), perlin(Q * F(9), 702); z = np.zeros(len(a), F)
    # sinews run from the throat to the tip of each petal, broken and lumpy; the petal is a bowl, deepest near the throat, with a ridge around the throat
    w3 = perlin(Q * F(1.7), 719); f1 = crista(np.column_stack([th * 6.0 + .70 * w1 + .30 * w2, vai * 3.4 + .55 * w1 + .5 * w3, z]).astype(F), 703, 3, .60, 1.6); f2 = crista(np.column_stack([th * 16 + 1.5 * w1 + .8 * w2, vai * 9 + .9 * w2, z + 3]).astype(F), 705, 3, .55, 1.9); fino = perlin(Q * F(34), 706); caroco = fbm(Q * F(6.2), 707, 3); rede = np.asarray(sstep(.60, .92, crista((Q * F(2.6) + .34 * np.column_stack([w2, w1, w2])).astype(F), 717, 2, .4, 3.5)), F)
    base = np.asarray(sstep(0, .17, vai), F); fundo = np.asarray(sstep(.06, .21, beira + .06 * w1) * sstep(.02, .17, vai) * sstep(1.02, .42, vai), F) * ~dente; costa = np.exp(-((vai - .012) / .060) ** 2).astype(F) * ~dente; goela = np.asarray(sstep(.44, .68, -vai), F) * ~dente; labio = np.exp(-((vai + .40) / .10) ** 2).astype(F) * ~dente
    # torn rim: skin pulled into short fibres that run into the flesh, wrinkles, few cracks; wider at the tips
    fibra = crista(np.column_stack([vai * 15 + th * 6 + .8 * w2 + .5 * w1, beira * 7, z + 7]).astype(F), 710, 3, .55, 1.4); ruga = crista((Q * F(5.5) + .55 * np.column_stack([w2, w1, -w2])).astype(F), 715, 3, .55, 2.6); grao = fbm(Q * F(30), 711, 3); d1, d2, _ = celular((Q * F(8.5) + .9 * np.column_stack([w2, w1, w1])).astype(F), 716); racha = np.asarray(sstep(.10, .0, d2 - d1), F); casca = np.clip(.66 * fibra + .20 * ruga + .34 * grao - .18 * racha + .05 + .22 * w3, 0, 1).astype(F)
    lr = RIMA[np.minimum(pc, 6)] * (1 + .60 * np.asarray(sstep(.70, 1.0, vai), F) + 1.9 * np.asarray(sstep(.08, .55, perlin(Q * F(1.9), 718)), F)); b = beira + .105 * (.52 - fibra) * np.asarray(sstep(.0, .06, beira), F) + .020 * perlin(Q * F(8), 708); rima = (1 - np.asarray(sstep(lr * .55, lr * 1.75, b), F)) * base * ~dente
    # relief (studs)
    h = (1 - rima) * (.0150 * f1 + .0052 * f2 + .0095 * caroco) + rima * (.0120 * casca + .0028 * grao) + .0080 * np.exp(-((b - lr) / (lr * .6)) ** 2) * base - .024 * fundo + .0075 * rede * fundo + .013 * costa + .0011 * fino; h = np.where(dente, .0016 * perlin(np.column_stack([a[:, 0] * 3, a[:, 1] * 1.6, z]).astype(F), 712), h).astype(F)
    # colour
    c = mix(np.broadcast_to(ESCURO, (len(a), 3)), MEDIO, np.clip(-.02 + .80 * f1 + .30 * f2 + .30 * caroco + .16 * w1 + .30 * costa, 0, 1)); c = mix(c, OCO, np.clip(fundo * (1.12 - .62 * f1 - .34 * rede), 0, 1)); c = mix(c, TENDAO, .40 * np.asarray(sstep(.66, .92, f1 + .12 * w2), F) * (1 - .55 * fundo))
    c = mix(c, CRU, .50 * np.exp(-((b - lr * 1.75) / (lr * .55)) ** 2).astype(F) * base); casq = mix(np.broadcast_to(BORDA_SOMBRA, (len(a), 3)), BORDA, np.clip(-.12 + 1.45 * casca + .18 * w1, 0, 1)); casq = mix(casq, CRU, .42 * np.asarray(sstep(.35, .85, rima * (1 - rima) * 4), F)); c = mix(c, casq, np.clip(rima * (1.0 + .35 * grao), 0, 1) * .95)
    c = mix(c, MEDIO * F(1.15), .40 * labio); c = mix(c, GOELA, goela); mar = mix(np.broadcast_to(RAIZ, (len(a), 3)), MARFIM, np.asarray(sstep(.0, .55, vai + .10 * w2), F)) * (1 + .16 * perlin(np.column_stack([a[:, 0] * 2.4, a[:, 1] * 1.2, z]).astype(F), 713))[:, None]; c = np.where(dente[:, None], mar, c)
    r = np.where(dente, .27, mix(np.full((len(a), 1), .30, F), F(.64), rima)[:, 0] + .05 * fino + .30 * goela)

    def folha(x): s = np.zeros((T, T) + x.shape[1:], F); s[masc] = x; return s[i0[0], i0[1]]
    i0 = nd.distance_transform_edt(~masc, return_distances=False, return_indices=True); uv = U["flor|uvf"].astype(float); e1, e2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; au = np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]).sum(); a3 = np.linalg.norm(np.cross(L("v")[f[:, 1]] - L("v")[f[:, 0]], L("v")[f[:, 2]] - L("v")[f[:, 0]]), axis=1).sum(); px = T * np.sqrt(au / a3); H_ = folha(h)
    # light painted into the colour: a lamp above and in front of the open flower, its gloss, the sky each spot sees and the cavities
    hv, hu = np.gradient(nd.gaussian_filter(H_, 1.0)); xv, xu = np.gradient(nd.gaussian_filter(folha(Q[:, 0]), 6)); zv, zu = np.gradient(nd.gaussian_filter(folha(Q[:, 2]), 6)); det = xu * zv - zu * xv; det = det / (det ** 2 + (.18 / px) ** 4); N3 = folha(a[:, 7:10]); N3 = np.dstack([N3[..., 0] - (hu * zv - hv * zu) * det, N3[..., 1], N3[..., 2] - (hv * xu - hu * xv) * det]); N3 /= np.linalg.norm(N3, axis=2, keepdims=True) + 1e-9
    lamp = np.array([.28, .52, .81]); meio = lamp + [0, 1, 0]; meio /= np.linalg.norm(meio); carne = folha((~dente & (goela < .6)).astype(F)); luz = np.clip((N3 @ lamp) * .85 + .38, .30, 1.45); brilho = np.maximum(N3 @ meio, 0) ** 34 * folha(np.asarray(sstep(-.10, .42, perlin(Q * F(9), 714)), F)); ceu_, rim_ = folha(ao), folha(rima); cav = np.clip((H_ - nd.gaussian_filter(H_, 9)) / .0075, -1, 1) * .30 + np.clip((H_ - nd.gaussian_filter(H_, 28)) / .016, -1, 1) * .28
    K = folha(np.where(dente, 1, .22 + .90 * ao).astype(F)); C_ = folha(c.astype(F)) * (np.clip(K, 0, 1.08) * (1 + carne * (luz * (1 + cav) - 1)))[..., None]; C_ = C_ + (carne * brilho * (1 - .75 * rim_) * np.clip(ceu_ * 1.6, 0, 1))[..., None] * np.array([.30, .20, .19], F); R_ = folha(r.astype(F))
    gy, gx = np.gradient(nd.gaussian_filter(H_, .8)); N_ = np.dstack([-gx * px, -gy * px, np.ones((T, T))]); N_ /= np.linalg.norm(N_, axis=2, keepdims=True); N_ = metade(N_[::-1]); N_ /= np.linalg.norm(N_, axis=2, keepdims=True); C_, R_, K = metade(np.clip(C_, 0, 1)[::-1]), metade(np.clip(R_, .12, 1)[::-1]), metade(np.clip(K, 0, 1)[::-1]); g = np.random.default_rng(1)
    Image.fromarray(oito(srgb(C_), g)).save(os.path.join(SAI, "faceless_Flor_cor.png")); Image.fromarray(oito(N_ * .5 + .5, g)).save(os.path.join(SAI, "faceless_Flor_normal.png")); Image.fromarray(oito(np.dstack([K, R_, 0 * R_]), g)).save(os.path.join(SAI, "faceless_Flor_orm.png")); E.diz("CARNE", "px/stud %.0f" % (px / 2), "albedo", np.round(C_.reshape(-1, 3).mean(0), 3))
