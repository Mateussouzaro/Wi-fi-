"""faceless_pintura.py — colour and roughness of the skin, painted per vertex on the high-poly from anatomical coordinates.
Layers: livid base, mottling, bones close to the skin, veins, creases, damp patches, grime climbing hands and feet, horn nails.
Story: FACELESS-MONSTRO"""
import numpy as np
import faceless_sdf as S, faceless_anatomia as A
from faceless_sdf import F, V, sstep, perlin, fbm, crista
from faceless_detalhe import col, mix


def curvatura(v, f, n, voltas):
    """Signed convexity at the scale of `voltas` smoothing steps (positive on ridges), in studs."""
    A_ = S.adjacencia(f, len(v)); w = v.copy()
    for _ in range(voltas): w += F(.6) * (A_ @ w - w)
    return ((v - w) * n).sum(1)


def norma(x, p=97):
    return x / (np.percentile(np.abs(x), p) + 1e-9)


def pele(c, m, d, v, f):
    """-> linear RGB (N,3), roughness (N)"""
    n = S.normais(v, f); q, r = c.q, c.r; P = c.P; N = len(v)
    fina, media = norma(curvatura(v, f, n, 3)), norma(curvatura(v, f, n, 26)); crista_, cava = np.clip(media, 0, 1), np.clip(-media, 0, 1); poro = np.clip(-fina, 0, 1)
    n1, n2, n3, n4 = fbm(P * F(1.3), 201, 4), fbm(P * F(3.6), 202, 4), fbm(P * F(9.0), 203, 3), fbm(P * F(30), 204, 2); cab = c.em("cabeca"); pes = sstep(-.22, .14, c.mpesc + F(.10) * n2); dedo = c.em(*A.DEDOS); mao = c.em("palma") | dedo; pe = c.em("pe", "calcanhar", "artelhos")
    # base: bloodless grey with livid (purple) and sallow (yellow green) fields
    cor = np.broadcast_to(col(108, 110, 111), (N, 3)).copy(); cor = mix(cor, col(88, 82, 95), .66 * sstep(.02, .30, n1)); cor = mix(cor, col(112, 110, 92), .50 * sstep(.04, .30, -n1 + .25 * n2)); cor = mix(cor, col(134, 132, 128), .55 * sstep(.05, .28, n2))
    cor = mix(cor, col(84, 74, 76), .55 * sstep(.13, .34, n3 + .3 * n2)); cor *= (1 + .16 * n4 + .10 * n3)[:, None].astype(F)
    # skin stretched over bone is paler and yellower
    cor = mix(cor, col(150, 145, 134), .62 * crista_ ** 1.1); cor = mix(cor, col(70, 57, 60), .42 * cava ** 1.2)
    if cab.any():     # the head is the palest thing in the corridor
        z = q[:, 2] - F(A.HC[2]); y = q[:, 1] - F(A.HC[1]); ax = np.abs(q[:, 0]); g = cab * sstep(-.72, -.45, z); cor = mix(cor, col(136, 133, 128) * (1 + .30 * n2 + .16 * n3)[:, None], np.clip(.62 - .9 * np.clip(n1, 0, .3), .3, 1) * g)
        cor = mix(cor, col(112, 98, 101), .22 * g * np.exp(-(((ax - .150) / .115) ** 2 + ((z - .035) / .105) ** 2)) * (y > 0)); cor = mix(cor, col(108, 92, 90), .20 * g * np.exp(-(((ax - .205) / .10) ** 2 + ((z + .30) / .15) ** 2)) * (y > 0))
        cor = mix(cor, col(112, 96, 94), .24 * g * np.exp(-(q[:, 0] / .085) ** 2) * sstep(.20, .40, y) * sstep(-.68, -.40, z) * sstep(.62, .34, z) * np.clip(.7 + 1.0 * n3, 0, 1)); cor = mix(cor, col(116, 106, 92), .5 * cab * sstep(.10, -.25, y) * sstep(-.1, .35, n1 + n2 + .1))
        man = fbm(P * F(1.9), 214, 4) + .16 * n3; cor = mix(cor, col(102, 82, 87), .44 * g * sstep(-.10, .30, man)); cor = mix(cor, col(84, 90, 95), .38 * g * sstep(-.10, .30, -man + .10 * n2))      # livid and bruised patches that still read from far away
        esco = sstep(.04, .30, fbm(P * np.array([5.2, 5.2, 1.7], F), 215, 4) + .30 * n3) * sstep(.10, .34, ax + .5 * np.abs(y - .2) * (y < .2)); cor = mix(cor, col(66, 56, 49), .30 * g * esco)      # damp dirt that ran down from the crown
    if pes.any(): cor = mix(cor, col(96, 86, 84), .45 * pes)
    # veins, crepe lines, creases
    cor = mix(cor, col(60, 66, 80), .62 * m["veia"] ** .8); cor = mix(cor, col(88, 77, 72), .22 * m["rede"] * (1 - .5 * cab)); cor = mix(cor, col(47, 35, 34), .50 * (1 - .78 * cab) * (np.clip(m["vale"], 0, 1) * np.clip(.75 + 1.1 * n3, .25, 1)) ** 1.1); cor = mix(cor, col(56, 45, 45), .32 * poro ** 1.5)
    cap = np.exp(-((1 - crista(P * F(5.2) + F(.35) * np.column_stack([n2, n3, n1]), 209, 1, .5, 1.0)) / .045) ** 2) * sstep(.04, .22, fbm(P * F(1.7), 210, 3)); cor = mix(cor, col(98, 62, 68), .34 * cap)      # broken capillaries under the skin
    baixo = np.clip(sstep(2.6, .4, q[:, 2]) + mao * .8, 0, 1) * (.55 + .8 * n1); cor = mix(cor, col(84, 70, 82), np.clip(.42 * baixo, 0, 1))      # blood settled in hands and feet
    if "fenda" in m: cor = mix(cor, col(70, 54, 53), .20 * np.clip(m["fenda"], 0, 1))
    rug = .56 + .10 * n3 + .07 * n4 - .06 * crista_; agua = sstep(.06, .30, fbm(P * np.array([2.6, 2.6, 1.1], F), 205, 3) + .15 * n3); rug = mix(rug[:, None], np.full((N, 1), .31), (.72 * agua)[:, None])[:, 0]; rug -= .10 * m["vale"]; rug -= .06 * cab * sstep(.10, -.16, c.mpesc); rug += .07 * cab * np.exp(-(q[:, 0] / .10) ** 2) * sstep(.10, .35, q[:, 1] - F(A.HC[1]))
    # grime: climbs from the fingertips and from the soles
    suj = np.zeros(N, F)
    if mao.any():
        ao = (r - A.WRI.astype(F)) @ A.HDIR.astype(F); suj = np.maximum(suj, mao * sstep(.10, 1.75, ao + .55 * n2 + .25 * n3) * .95)
        ponta = np.zeros(N, F)
        for nome in A.DEDOS:
            Pd, fr = A.eixo_dedo(nome); k = c.em(nome); L = sum(np.linalg.norm(Pd[i + 1] - Pd[i]) for i in range(len(Pd) - 1)); ponta = np.maximum(ponta, k * sstep(.42, 1.0, np.linalg.norm(r - Pd[0].astype(F), axis=1) / F(L) + .22 * n2))
        cor = mix(cor, col(40, 33, 31) * (1 + .25 * n3)[:, None], .82 * ponta)
    tr = c.em("coluna", "bacia", "ombro") & (q[:, 2] < 7.6)
    if tr.any():      # trunk: the livid grey of the hands, damp stains that ran down from the jacket and up from the waist
        z = q[:, 2]; fio = fbm(P * np.array([4.2, 4.2, .8], F), 211, 3); cor = mix(cor, col(80, 68, 78), .45 * tr) * (1 - .26 * tr)[:, None].astype(F); esco = np.asarray(sstep(-.02, .26, fbm(P * np.array([6.5, 6.5, .85], F), 212, 3) + .25 * n3)); cor = mix(cor, col(48, 39, 33), .58 * esco * tr); suj = np.maximum(suj, tr * np.clip(.34 + 1.5 * fio + .30 * np.asarray(sstep(6.25, 6.6, z)) + .40 * np.asarray(sstep(5.95, 5.50, z)), 0, .95))
    fa = c.em("antebraco"); t = c.limb(A.FORE)[0]; suj = np.maximum(suj, fa * .55 * sstep(.35, 1.1, t + .8 * n2))
    if pe.any() or c.em("canela").any():
        z = q[:, 2]; k = pe | c.em("canela"); suj = np.maximum(suj, k * np.asarray(sstep(1.25, .10, z + .9 * n2 + .3 * n3)) * .95); cor = mix(cor, col(34, 28, 25), .80 * k * np.asarray(sstep(.13, .03, z + .06 * n3)))
    esc = crista(P * F(5.0), 206, 3, .5, 1.5); k = np.clip(suj * (.45 + .75 * esc) + .35 * suj * m["vale"], 0, 1); cor = mix(cor, col(56, 45, 37) * (1 + .3 * n4)[:, None], .80 * k * (1 - .45 * crista_)); rug = rug * (1 - .7 * k) + .78 * .7 * k
    # nails: horn, darker and dirtier to the tip, lengthwise ridges
    u = m["unha"]
    if u.any():
        ri = crista(np.column_stack([r @ A.HU.astype(F) * 60, r @ A.HN.astype(F) * 60, r @ A.HDIR.astype(F) * 3]), 207, 2, .5, 2); ch = mix(np.broadcast_to(col(104, 94, 76), (N, 3)), col(50, 41, 33), np.clip(.25 + .5 * (1 - ri) + 1.1 * n3, 0, 1)); cor = mix(cor, ch * (1 - .35 * poro)[:, None], u); rug = rug * (1 - u) + (.34 + .12 * (1 - ri)) * u
    return np.clip(cor, .003, .9).astype(F), np.clip(rug, .14, .92).astype(F)
