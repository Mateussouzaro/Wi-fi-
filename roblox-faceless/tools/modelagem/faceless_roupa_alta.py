"""faceless_roupa_alta.py — high-poly uniform: subdivided drape + seams, stitches, braid, crumpling, frays, stains (colour, roughness, metal),
and the brass pieces (buttons, badge, epaulettes) as parametric surfaces that also give their own low-poly version.
Usage: python3 faceless_roupa_alta.py --out=dir            Story: FACELESS-MONSTRO"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy.spatial import cKDTree
import faceless_sdf as S, faceless_anatomia as A, faceless_escultura as E
from faceless_sdf import F, V, sstep, perlin, fbm, crista, celular
from faceless_detalhe import col, mix, gs
from faceless_roupa_base import membro, cortar, limpar, corda_z

VINHO, VINHO_CLARO, VINHO_MOLHADO, FIO = col(59, 23, 27), col(88, 52, 50), col(29, 13, 16), col(112, 80, 70)
LATAO, LATAO_ESC, ZINABRE = col(134, 108, 66), col(48, 38, 27), col(70, 88, 74); MOFO, FULIGEM, LAMA, CARVAO, CARVAO_CLARO = col(96, 97, 80), col(22, 17, 16), col(60, 48, 37), col(35, 33, 35), col(70, 65, 62)


def dividir(d, vezes):
    """Midpoint subdivision with a light smoothing that keeps the borders."""
    v, f, extra = d["v"], d["f"], {k: d[k] for k in ("q", "furo", "dobra") if k in d}
    for _ in range(vezes):
        e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, inv = np.unique(e[:, 0].astype(np.int64) * len(v) + e[:, 1], return_inverse=True); a, b = (u // len(v)).astype(int), (u % len(v)).astype(int); n = len(v); m = len(f)
        ab, bc, ca = inv[:m] + n, inv[m:2 * m] + n, inv[2 * m:] + n; v = np.vstack([v, (v[a] + v[b]) * F(.5)]); extra = {k: np.concatenate([x, (x[a] + x[b]) * F(.5)]) for k, x in extra.items()}
        f = np.vstack([np.column_stack([f[:, 0], ab, ca]), np.column_stack([ab, f[:, 1], bc]), np.column_stack([ca, bc, f[:, 2]]), np.column_stack([ab, bc, ca])]).astype(np.int32); A_ = S.adjacencia(f, len(v)); bd = borda(f, len(v))
        for _ in range(3): w = v + F(.45) * (A_ @ v - v); v = np.where(bd[:, None], v, w).astype(F)
    return dict(v=v, f=f, **extra)


def borda(f, n):
    e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, c = np.unique(e[:, 0].astype(np.int64) * n + e[:, 1], return_counts=True); u = u[c == 1]; bd = np.zeros(n, bool); bd[u // n] = True; bd[u % n] = True; return bd


def linha(x, larg): return np.exp(-(x / larg) ** 2)


def pontos_costura(along, passo): return sstep(-.2, .5, np.sin(along * 2 * np.pi / passo))


def comum(v, f, q):
    """Fields shared by both garments: border distance, crumpling, damp, mildew."""
    n = S.normais(v, f); bd = borda(f, len(v)); db = cKDTree(v[bd]).query(v, distance_upper_bound=.4)[0]; db = np.where(np.isfinite(db), db, .4).astype(F); P = q
    wp = P + F(.05) * np.column_stack([perlin(P * F(3), 300 + i) for i in range(3)]); amassa = crista(wp * np.array([4.2, 4.2, 5.2], F), 303, 3, .55, 2.6); amassa2 = crista(wp * np.array([10, 10, 13], F), 304, 2, .5, 2.2)
    grao = perlin(P * F(95), 305) + .6 * perlin(P * F(55), 306); mole = fbm(wp * np.array([5.5, 5.5, 3.2], F), 309, 3); d = (amassa - .4) * .0034 + (amassa2 - .4) * .0010 + mole * .0100 + grao * .0011; desf = sstep(.085, .0, db)
    d += desf * (.0085 * perlin(P * np.array([46, 46, 12], F), 307) + .004 * perlin(P * F(70), 308)); return n, bd, db, amassa, amassa2, grao, d, desf


def acabar(v, n, d, bd, q, f):
    """Applies the displacement and unravels the torn border."""
    v = v + n * d[:, None].astype(F); j = bd[:, None] * F(.011) * np.column_stack([perlin(q * F(60), 310 + i) for i in range(3)]); return (v + j).astype(F)


def casaco(pasta):
    d0 = dividir(dict(np.load(os.path.join(pasta, "casaco_sim.npz"))), 2); v, f = cortar(np.column_stack([d0["v"], d0["q"], d0["furo"]]).astype(F), d0["f"], d0["furo"]); v, f, _ = limpar(v, f, .002); q = v[:, 3:6]; v = v[:, :3]
    n, bd, db, am, am2, grao, d, desf = comum(v, f, q); x, y, z = q.T; ax = np.abs(x); sg = np.where(x >= 0, 1, -1).astype(F); r = q.copy(); r[:, 0] = ax; N = len(v); P = q
    t, dist = membro(r, 1, A.ARM)[:2]; tf = membro(r, 1, A.FORE)[0]; manga = sstep(.76, .90, ax); fr = sstep(-.02, .06, y) * (1 - manga); w1 = .010 * perlin(P * F(4), 320)
    # --- seams (groove + two rows of stitches), placket, plastron braid, collar band
    s_ombro = np.where((ax > .64) & (dist < .42), np.abs(t - .035 + .02 * np.sin(np.arctan2(y + .14, z - 7.74) * 2) + w1) * A.ARM.L, 9.0); s_lado = np.where(ax < .80, np.abs(y + .03 + .2 * w1 * 5), 9.0); aba = z < 7.45
    plas = .345 - .125 * sstep(7.85, 6.7, z); dx = np.abs(ax - plas + w1); gola = sstep(8.035, 8.055, z) * (ax < .5); s_gola = np.where(ax < .5, np.abs(z - 8.045 + .5 * w1), 9.0)
    cost = np.minimum(np.where(manga < 1, s_ombro, 9), np.minimum(np.where(aba, s_lado, 9), s_gola)); along = np.where(cost == s_ombro, np.arctan2(y + .14, z - 7.74) * .22, np.where(cost == s_gola, np.arctan2(x, y) * .25, z)); velho = sstep(-.35, .1, perlin(P * F(2.3), 321))
    sulco = linha(cost, .0085); lado_ = linha(np.abs(cost - .026), .0065) * pontos_costura(along, .034) * velho; d += -.0095 * sulco + .0070 * linha(np.abs(cost - .018), .012) + .0030 * lado_
    trespasse = fr * sstep(-.004, .004, x - .075 - .02 * np.sin(z * 6)) * (z < 8.0); d += .0105 * trespasse; bordo = fr * linha(x - .075 - .02 * np.sin(z * 6), .009) * (z < 8.0)
    galao = fr * sstep(.036, .030, dx) * (z < 7.93); gg = np.where(ax < .5, sstep(.040, .034, np.abs(8.225 - .28 * (y + .10) - z)), 0) * (z > 8.06); galao = np.maximum(galao, gg); al = np.where(gg > 0, np.arctan2(x, y) * .3, z); lado_g = np.where(gg > 0, z - 8.225 + .28 * (y + .10), ax - plas) / .030; tr = np.sin(al * 2 * np.pi / .046 + np.abs(lado_g) * 2.6) * (1 - .5 * linha(lado_g, .16))
    roto = sstep(-.30, -.18, perlin(P * F(2.6), 322) + .25 * perlin(P * F(11), 323)); galao = galao * roto; d += galao * (.0085 + .0034 * tr)
    # --- colour: faded wool, damp, mildew, soot, frayed yarn, brass thread
    n1, n2, n3 = fbm(P * F(1.1), 330, 4), fbm(P * F(3.4), 331, 4), fbm(P * F(12), 332, 3); cor = np.broadcast_to(VINHO, (N, 3)) * (1 + .30 * n2 + .22 * n3 + .10 * grao)[:, None]
    alto = .16 * sstep(.45, .85, am) + .10 * sstep(.5, .9, am2) + .45 * sstep(.02, .30, fbm(P * F(6.0), 338, 3)); cor = mix(cor, VINHO_CLARO, np.clip(.46 * alto + .34 * sstep(.15, .9, n[:, 2]) + .40 * n1 + .05, 0, .85)); agua = np.clip(sstep(.02, .26, fbm(P * np.array([2.2, 2.2, .75], F), 333, 4) + .30 * sstep(7.3, 6.5, z) - .06), 0, 1)
    cor = mix(cor, VINHO_MOLHADO, .74 * agua); marca = gs(fbm(P * np.array([2.2, 2.2, .75], F), 333, 4) + .30 * sstep(7.3, 6.5, z) - .06 - .03, .014); cor = mix(cor, col(116, 88, 74), .13 * marca)
    ck = celular(P * F(16) + F(.8) * np.column_stack([perlin(P * F(7), 334 + i) for i in range(3)]), 337); mofo = sstep(.30, .10, ck[0]) * sstep(.05, .30, n2 + .5 * n1) * .8; cor = mix(cor, MOFO, .55 * mofo)
    cor = mix(cor, VINHO_MOLHADO * F(.7), .75 * sulco); cor = mix(cor, FIO * (1 + .4 * grao)[:, None], .45 * lado_); cor = mix(cor, VINHO_MOLHADO * F(.6), .55 * bordo); cor = mix(cor, FIO * (.75 + .5 * n3 + .25 * grao)[:, None], .50 * desf ** 2 * sstep(-.1, .25, n3 + .1)); suj = np.maximum(manga * sstep(-.1, .45, tf + .5 * n2), (1 - manga) * sstep(6.95, 6.45, z + .5 * n2)); cor = mix(cor, FULIGEM, .62 * suj)
    ouro = mix(np.broadcast_to(LATAO * F(.66), (N, 3)), LATAO_ESC, np.clip(.50 + 1.3 * n2 + .6 * n3 - .26 * tr, 0, 1)); ouro = mix(ouro, ZINABRE, .35 * sstep(.1, .3, n3)); cor = mix(cor, ouro, galao); rug = .95 + .05 * n3; rug = mix(rug[:, None], np.full((N, 1), .76), (.75 * agua)[:, None])[:, 0]; rug = rug * (1 - galao) + (.48 + .2 * n2) * galao; metal = .35 * galao
    v2 = acabar(v, n, d, bd, q, f); return dict(v=v2, f=f, q=q, cor=np.clip(cor, .0015, .9).astype(F), rug=np.clip(rug, .2, .97).astype(F), metal=metal.astype(F))


def calca(pasta):
    ds = dict(np.load(os.path.join(pasta, "calca_sim.npz"))); A_ = S.adjacencia(ds["f"], len(ds["v"])); w = ds["v"].copy()
    for _ in range(9): w += F(.6) * (A_ @ w - w)
    k = ((ds["v"] - w) * S.normais(w, ds["f"])).sum(1); ds["dobra"] = np.clip(k / (np.percentile(np.abs(k), 92) + 1e-9), -1, 1).astype(F)          # +1 on the crest of a fold, -1 in the valley
    d0 = dividir(ds, 2); v, f = cortar(np.column_stack([d0["v"], d0["q"], d0["furo"], d0["dobra"]]).astype(F), d0["f"], d0["furo"]); v, f, _ = limpar(v, f, .002); q = v[:, 3:6]; dob = v[:, 7]; v = v[:, :3]; crest, fundo_ = np.clip(dob, 0, 1), np.clip(-dob, 0, 1)
    n, bd, db, am, am2, grao, d, desf = comum(v, f, q); x, y, z = q.T; ax = np.abs(x); sg = np.where(x >= 0, 1, -1).astype(F); r = q.copy(); r[:, 0] = ax; N = len(v); P = q
    ang = np.where(z > 4.95, np.arctan2(y + .03, ax - .30), np.arctan2(y - np.interp(z, [2.76, 5.1], [.09, -.02]), ax - np.interp(z, [.4, 2.76, 5.1], [.47, .43, .36]))); raio = np.hypot(y - .02, ax - .40); xl = ang * np.clip(raio, .08, .4) + .010 * perlin(P * F(3), 340); lat = np.abs(ang) < 1.5
    gasta = np.clip(sstep(-.30, .10, perlin(P * np.array([2.4, 2.4, 3.6], F), 343) + .55 * perlin(P * np.array([10, 10, 24], F), 344)) - .45 * crest, .06, 1); faixa = lat * sstep(.060, .054, np.abs(xl) + .006 * perlin(P * np.array([20, 20, 60], F), 345)); filete = lat * linha(np.abs(np.abs(xl) - .066), .0085); an_ = np.arctan2(x, y + .05); hc = z - corda_z(an_); s_cos = np.abs(hc + .115 + .008 * np.sin(an_ * 9)); s_fly = np.where((y > 0) & (z < 5.28) & (z > 4.78), np.abs(x - .055 + .02 * np.sin(z * 14) - .16 * np.clip(4.98 - z, 0, 1) ** 1.3), 9.0); pb = np.column_stack([ax - .265, z - 5.20]); ub = np.array([.13, -.36]) / np.hypot(.13, .36); tb = np.clip(pb @ ub, 0, .383); s_bol = np.where((y > -.10) & (z > 4.7), np.linalg.norm(pb - tb[:, None] * ub, axis=1), 9.0); interna = np.where(z < 4.85, np.abs((np.abs(ang) - np.pi) * raio), 9.0); vinco = np.where((z < 4.9) & (y > 0), np.abs(ang - np.pi / 2) * raio, 9.0)
    cost = np.minimum(np.minimum(s_cos, interna), np.minimum(s_fly, s_bol)); along = np.where(cost == s_cos, np.arctan2(x, y) * .5, z); velho = sstep(-.35, .1, perlin(P * F(2.3), 341)); sulco = linha(cost, .0085); lado_ = linha(np.abs(cost - .026), .0065) * pontos_costura(along, .034) * velho
    d += -.0095 * sulco + .0060 * linha(np.abs(cost - .018), .012) + .003 * lado_ + .0045 * faixa * gasta + .0050 * filete - .0080 * linha(s_bol, .007) + .0060 * linha(s_bol - .020, .012) * (ax > .265 + .13 * np.clip((5.20 - z) / .36, 0, 1)) + .0040 * linha(vinco, .012) * velho
    n1, n2, n3 = fbm(P * F(1.1), 350, 4), fbm(P * F(3.4), 351, 4), fbm(P * F(12), 352, 3); cor = np.broadcast_to(CARVAO, (N, 3)) * (1 + .30 * n2 + .25 * n3 + .12 * grao)[:, None]; joelho = np.exp(-((z - 2.95) / .45) ** 2) * sstep(-.05, .12, y); alto = .16 * sstep(.45, .85, am) + .10 * sstep(.5, .9, am2) + .45 * sstep(.02, .30, fbm(P * F(6.0), 338, 3))
    cor = mix(cor, CARVAO_CLARO, np.clip(.45 * alto + .35 * joelho + .30 * n1 + .75 * crest ** 1.3 * (.75 + .9 * n2), 0, .92)); cor = mix(cor, cor * F(.42), .80 * fundo_ ** 1.2); vf = mix(np.broadcast_to(VINHO, (N, 3)) * (1 + .5 * n2 + .2 * n3)[:, None], VINHO_CLARO, .35 * alto); cor = mix(cor, mix(vf, VINHO_CLARO * F(1.15), .55 * crest), faixa * .94 * gasta); roto = sstep(-.10, .06, perlin(P * F(3.1), 342)); fl = filete * roto; cor = mix(cor, mix(np.broadcast_to(LATAO * F(.6), (N, 3)), LATAO_ESC, np.clip(.5 + n2, 0, 1)), .9 * fl)
    agua = np.clip(sstep(.02, .26, fbm(P * np.array([2.2, 2.2, .7], F), 353, 4) + .35 * sstep(2.9, 1.9, z) - .05), 0, 1); cor = mix(cor, cor * F(.42), .8 * agua); ck = celular(P * F(16) + F(.8) * np.column_stack([perlin(P * F(7), 354 + i) for i in range(3)]), 357); cor = mix(cor, MOFO * F(.8), .45 * sstep(.28, .10, ck[0]) * sstep(.05, .3, n2 + .5 * n1))
    lama = np.clip(sstep(3.15, 1.85, z + 1.1 * n2 + .45 * n3) * (.60 + .7 * crista(P * F(4), 358, 3, .5, 1.5)), 0, 1); seco = np.clip(.35 + 1.6 * n3 + .5 * crest, 0, 1); pingo = celular(P * F(10.5), 359); pingo = sstep(.30, .16, pingo[0] + .10 * n3) * (pingo[2] > .72) * sstep(3.9, 2.4, z); lama = np.maximum(lama, .75 * pingo); cor = mix(cor, mix(np.broadcast_to(LAMA * F(.62), (N, 3)), np.broadcast_to(col(98, 82, 62), (N, 3)), seco) * (1 + .3 * n3)[:, None], .84 * lama); cor = mix(cor, FULIGEM, .45 * linha(hc, .06)); cor = mix(cor, FULIGEM * F(.7), .7 * sulco); cor = mix(cor, CARVAO_CLARO, .4 * lado_); cor = mix(cor, col(108, 100, 92) * (.8 + .4 * n3 + .2 * grao)[:, None], .42 * desf ** 2 * sstep(-.1, .25, n3 + .1))
    rug = .95 + .04 * n3; rug = mix(rug[:, None], np.full((N, 1), .72), (.78 * agua)[:, None])[:, 0] * (1 - .2 * fl); v2 = acabar(v, n, d, bd, q, f); return dict(v=v2, f=f, q=q, cor=np.clip(cor, .0015, .9).astype(F), rug=np.clip(rug, .2, .97).astype(F), metal=(.3 * fl).astype(F))


if __name__ == "__main__":
    for nome, fn in (("casaco_alta", casaco), ("calca_alta", calca)):
        if "so" in E.opt and not nome.startswith(E.opt["so"]): continue
        d = fn(E.OUT); np.savez(os.path.join(E.OUT, nome + ".npz"), **d); E.diz(nome, len(d["v"]), len(d["f"]))
