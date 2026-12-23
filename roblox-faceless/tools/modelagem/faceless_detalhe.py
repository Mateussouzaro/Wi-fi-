"""faceless_detalhe.py — directed detail of the FACELESS sculpt: skin folds, joint wrinkles, strings along the limbs, veins,
stretched skin on the blank face; plus the colour / roughness painted per vertex. All fields are functions of anatomical
coordinates (along a limb, around it, distance to a joint), applied as displacement along the normals.
Story: FACELESS-MONSTRO"""
import numpy as np
from scipy.spatial import cKDTree
import faceless_sdf as S
import faceless_anatomia as A
from faceless_sdf import F, V, sstep, unit, perlin, fbm, crista, celular

gs = lambda x, s: np.exp(-(x / s) ** 2)


def col(*c):
    """sRGB 0-255 -> linear."""
    c = np.array(c, float) / 255; return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4).astype(F)


def mix(a, b, w):
    w = np.asarray(w, F); w = w[:, None] if w.ndim == 1 else w; return a * (1 - w) + b * w


class Corpo:
    """Per vertex anatomical coordinates in the straight (unwarped) space."""
    def __init__(s, v, n, torcao):
        s.v, s.n = v, n; s.q = S.torcer(v, torcao); s.segs = A.segmentos(); s.nomes = list(s.segs); s.torcao = torcao
        best = np.full(len(v), 1e9, F); s.seg = np.zeros(len(v), np.int16); dp, df = best.copy(), best.copy()
        cresce = {"cabeca": .33, "pescoco": .10, "coluna": .24, "ombro": .10, "coxa": .08, "bacia": .15}
        for i, nm in enumerate(s.nomes):     # nearest segment, thick regions get a head start
            a, b = s.segs[nm]; d = s.dist(a, b)[0] - next((r for k, r in cresce.items() if nm.startswith(k)), .0)
            m = d < best; best[m] = d[m]; s.seg[m] = i
            if nm.startswith("pescoco"): dp = np.minimum(dp, d)
            else: df = np.minimum(df, d)
        s.mpesc = (df - dp).astype(F)        # signed margin of the neck: > 0 inside, fades its pattern into head and trunk
        s.lado = np.where(s.q[:, 0] >= 0, 1, -1).astype(F)
        s.r = s.q * np.column_stack([s.lado, np.ones(len(v)), np.ones(len(v))]).astype(F)       # mirrored to the right side
        membro = s.em("ombro", "braco", "antebraco", "palma", *A.DEDOS, "coxa", "canela", "pe", "calcanhar", "artelhos") & ~s.em("pescoco"); s.P = s.q + (s.lado * membro)[:, None] * F(3.1) * np.array([0, 1, 0], F)      # noise space: limbs differ per side, head and trunk are continuous across x = 0

    def dist(s, a, b, P=None):
        P = s.q if P is None else P
        d = (b - a).astype(F); q = P - a.astype(F); h = np.clip((q @ d) / F(d @ d), 0, 1); return np.sqrt(((q - h[:, None] * d) ** 2).sum(1)), h

    def em(s, *pref):
        ok = np.array([any(nm.startswith(p) for p in pref) for nm in s.nomes]); return ok[s.seg]

    def limb(s, m):
        """t, angle (rad; 0 front, pi/2 lateral), rho around a Membro, on the mirrored side."""
        q = s.r - m.A.astype(F); t = (q @ m.w.astype(F)) / F(m.L); tc = np.clip(t, 0, 1)[:, None]
        f = m.fa.astype(F) * (1 - tc) + m.fb.astype(F) * tc; f /= np.linalg.norm(f, axis=1, keepdims=True); l = np.cross(np.broadcast_to(m.w.astype(F), f.shape), f)
        a, b = (q * f).sum(1), (q * l).sum(1); return t, np.arctan2(b, a), np.sqrt(a * a + b * b)


def cordas_pele(t, ang, L, seed, lado, larg=9.0, passo=1.5, octs=2):
    """Taut skin strings along a limb: ridged noise, long along t and narrow around it, slowly spiralling."""
    a = ang + .5 * np.sin(t * 2.2 + lado * 1.7); P = np.column_stack([np.cos(a) * larg * .5, np.sin(a) * larg * .5, t * L * passo + lado * 5.3])
    return crista(P, seed, octs, .5, 2.2)


def dobras(x, larg, seed, P, irreg=.55):
    """Transverse folds: soft crests with narrow creases. x = coordinate across the folds (studs), larg = spacing."""
    w = perlin(P * F(1 / (larg * 5.0)), seed) * F(irreg * 2) + perlin(P * F(1 / (larg * 1.9)), seed + 3) * F(irreg * .55)
    c = np.abs(np.sin(np.pi * (x / larg + w))); return 1 - (1 - c) ** 3.0        # 0 in the crease, 1 on the crest


# ------------------------------------------------------------------ veins --------------------------------------------
def veias(c, rng):
    """Random walks on the skin following the limb direction, with forks. Returns points and radii."""
    arv = cKDTree(c.v); pts, rr = [], []

    def anda(p, d, comp, r, prof=0, eixo=None, giro=.55, fino=False):      # fino: both ends fade out
        L, passo, curva, ant = 0, .020, 0.0, None
        while L < comp:
            _, i = arv.query(p); q, n = c.v[i], c.n[i]; alvo = eixo(q) if eixo else d
            curva = curva * .86 + rng.normal(0, giro * .30); d = unit(d * .82 + unit(alvo) * .18); d = unit(d - n * (d @ n)); d = unit(d + np.cross(n, d) * curva * .30)
            
            for k in ((.2, .4, .6, .8, 1.0) if ant is not None else (1.0,)): pts.append(q if ant is None else ant + (q - ant) * k); rr.append(r * (1 - .5 * L / comp) * (min(1, .15 + L / .14) * max(.02, 1 - max(0, (L / comp - .5) / .5) ** 2) if fino else 1))
            ant = q; p = q + d * passo; L += passo
            if prof < 2 and rng.random() < .045:
                lat = np.cross(n, d) * rng.choice((-1, 1)); anda(q, unit(d + lat * .7), comp * rng.uniform(.3, .55), r * .72, prof + 1, eixo, giro, fino)
    x = c.v; esc = lambda m: x[rng.choice(np.nonzero(m)[0])]
    for lado, m in ((1, V(1, 1, 1)), (-1, V(-1, 1, 1))):
        no_lado = c.lado == lado; mao_dir = A.HDIR * m; fw = A.FORE.w * m
        t, ang, rho = c.limb(A.FORE); fa = c.em("antebraco") & no_lado; pl = c.em("palma") & no_lado; dorso = (c.n @ (A.HN * m).astype(F)) > .45
        for _ in range(5):                                            # back of the hand to the elbow
            mk = pl & dorso
            if mk.any(): anda(esc(mk), -mao_dir, rng.uniform(1.0, 2.2), rng.uniform(.0085, .0125), 0, lambda q: -fw)
        for _ in range(3):
            if fa.any(): anda(esc(fa & (np.abs(ang) < 1.6)), -fw, rng.uniform(.8, 1.6), rng.uniform(.008, .011), 0, lambda q: -fw)
        pe = c.em("pe", "canela") & no_lado & (c.q[:, 2] < 1.4) & (c.q[:, 2] > .15)
        for _ in range(4):
            if pe.any(): anda(esc(pe), V(0, 0, 1), rng.uniform(.6, 1.4), rng.uniform(.008, .011), 0, lambda q: V(0, 0, 1))
        cb = c.em("cabeca") & no_lado & (c.q[:, 2] > 9.05) & (np.abs(c.q[:, 0]) > .28)
        for _ in range(3):
            if cb.any(): anda(esc(cb), V(0, -.3, 1), rng.uniform(.5, .9), rng.uniform(.0065, .0090), 0, lambda q: V(-lado * .3, -.4, .8), .9, True)
        nk = c.em("pescoco") & no_lado
        if nk.any(): anda(esc(nk), V(0, .1, 1), .7, .010, 0, lambda q: V(0, .15, 1))
    tr = c.em("coluna") & (c.q[:, 1] > .0) & (c.q[:, 2] < 6.6)
    for _ in range(4):
        if tr.any(): anda(esc(tr), V(0, 0, 1), rng.uniform(.6, 1.2), .009, 0, lambda q: V(0, 0, 1), .8)
    return (np.array(pts), np.array(rr)) if pts else (np.zeros((0, 3)), np.zeros(0))


# ------------------------------------------------------------------ displacement --------------------------------------
def deslocar(c, rng):
    """-> displacement (studs along the normal), dict of masks 0..1."""
    q, r, n, N = c.q, c.r, c.n, len(c.q); d = np.zeros(N, F); vale = np.zeros(N, F); Pn = c.P
    mask = {}

    def soma(m, val, w=1.0):
        d[m] += (val * w).astype(F)

    # --- limbs: strings, elbow / wrist / knee / ankle wrinkles
    for nm, mb, seed, a1 in (("braco", A.ARM, 21, .0050), ("antebraco", A.FORE, 22, .0085), ("coxa", A.THIGH, 23, .0055), ("canela", A.SHIN, 24, .0055)):
        m = c.em(nm); 
        if not m.any(): continue
        sub = Sub(c, m); t, ang, rho = sub.limb(mb); s = cordas_pele(t, ang, mb.L, seed, sub.lado)
        s2 = cordas_pele(t, ang, mb.L, seed + 40, sub.lado, 19.0, 2.6, 1); e = sstep(-.02, .10, t) * (1 - sstep(.90, 1.02, t))
        soma(m, (s - .45) * a1 * 1.7 * e + (s2 - .5) * .0026 * e); vale[m] = np.maximum(vale[m], (1 - s) ** 2 * .6 * e)
    juntas = [(A.ELB, A.ARM.w, "tras", .24, .040, .0125, 31), (A.WRI, A.FORE.w, "tudo", .13, .030, .0070, 32), (A.KNEE, A.THIGH.w, "frente", .26, .045, .0120, 33),
              (A.ANK + V(0, .07, .05), A.SHIN.w, "frente", .16, .034, .0080, 34)]
    lim = c.em("braco", "antebraco", "coxa", "canela", "pe", "palma", "calcanhar")
    for J, w, onde, raio, larg, amp, seed in juntas:
        m = lim & (np.linalg.norm(r - J.astype(F), axis=1) < raio * 1.5)
        if not m.any(): continue
        x = (r[m] - J.astype(F)) @ w.astype(F); k = gs(x, raio * .52); nl = n[m] * np.column_stack([c.lado[m]] + [np.ones(m.sum())] * 2)
        fr = nl[:, 1]; k = k * (sstep(-.25, .55, -fr) if onde == "tras" else sstep(-.25, .5, fr) if onde == "frente" else .75)
        fo = dobras(x * (1 + .4 * np.abs(nl[:, 0])), larg, seed, Pn[m]); soma(m, (fo - .75) * amp * k); vale[m] = np.maximum(vale[m], (1 - fo) * k)
    # --- fingers and toes: knuckle folds on the back, creases on the palm side
    for nome in A.DEDOS:
        P, fr = A.eixo_dedo(nome); m = c.em(nome) | (c.em("palma") & (np.linalg.norm(r - P[0].astype(F), axis=1) < .12))
        if not m.any(): continue
        R = r[m]; nl = n[m] * np.column_stack([c.lado[m]] + [np.ones(m.sum())] * 2); acc = np.zeros(m.sum(), F); va = np.zeros(m.sum(), F)
        for i in range(len(P)):
            dr, up = fr[min(i, len(fr) - 1)]; dm = unit(dr + (fr[i - 1][0] if i else dr)); q_ = R - P[i].astype(F); x = q_ @ dm.astype(F)
            perto = np.linalg.norm(q_, axis=1) < .15; co = nl @ up.astype(F); k = gs(x, .040 if i else .060) * perto
            if i < len(P) - 1:
                lat = q_ @ np.cross(dr, up).astype(F); oval = x + np.tanh(x / F(.012)) * 5.0 * lat * lat
                fo = dobras(oval, .0185, 50 + i, Pn[m], .42); kd = k * sstep(.25, .95, co) * (.55 + .45 * perlin(Pn[m] * F(14), 63)); acc += (fo - .7) * .0062 * kd; va = np.maximum(va, (1 - fo) * kd * .8)
                xc = x + .55 * lat * lat * (1 if i % 2 else -1) + .0055 * perlin(Pn[m] * F(17), 61) + .0022 * perlin(Pn[m] * F(50), 62); cr = np.minimum(np.abs(xc + .005), np.abs(xc - .013) + .0045 * sstep(-.2, .35, perlin(Pn[m] * F(21) + F(i * 7.3), 64))); kp = sstep(.15, .7, -co) * perto * (.55 + .45 * perlin(Pn[m] * F(12) + F(i * 3.1), 65))
                ln = gs(cr, .0048); acc -= ln * .0058 * kp; va = np.maximum(va, ln * kp)
        soma(m, acc); vale[m] = np.maximum(vale[m], va)
    # --- palm: life lines and fine skin
    m = c.em("palma")
    if m.any():
        R = r[m] - A.WRI.astype(F); u, dd = R @ A.HU.astype(F), R @ A.HDIR.astype(F); nl = n[m] * np.column_stack([c.lado[m]] + [np.ones(m.sum())] * 2); pal = sstep(.2, .6, -(nl @ A.HN.astype(F)))
        w = .020 * perlin(Pn[m] * F(6), 71) + .006 * perlin(Pn[m] * F(23), 72); l1 = np.abs(np.hypot(u - .21, dd - .27) - .155 + w); l2 = np.abs(dd - .50 - .35 * (u - .02) ** 2 + .10 * u + w); l3 = np.abs(dd - .40 + .22 * u + w)
        ln = gs(np.minimum(np.minimum(l1, l2), l3), .0070) * (.55 + .55 * perlin(Pn[m] * F(7), 73)); soma(m, -.0078 * ln * pal); vale[m] = np.maximum(vale[m], ln * pal)
    # --- neck: loose rings and long strings
    m = c.mpesc > -.20
    if m.any():
        pp = sstep(-.20, .12, c.mpesc[m] + .10 * perlin(Pn[m] * F(5), 84)); w = unit(V(0, .29, .64)); x = (q[m] - V(0, -.05, 8.3).astype(F)) @ w.astype(F); ang = np.arctan2(q[m, 0], q[m, 1] + .06)
        fo = dobras(x + .03 * np.cos(ang * 2), .105, 81, Pn[m], .60); st = crista(np.column_stack([np.cos(ang) * 6, np.sin(ang) * 6, x * 1.6]), 82, 2, .5, 2.0)
        kf = sstep(-.25, .3, perlin(Pn[m] * F(4.5), 83)); soma(m, ((fo - .8) * .0075 * kf + (st - .5) * .0125) * pp); vale[m] = np.maximum(vale[m], (1 - fo) * .6 * kf * pp)
    # --- trunk: slack belly folds, drapes from the ribs to the hip, skin pulled between the vertebrae
    m = c.em("coluna", "bacia", "ombro")
    if m.any():
        x, y, z = q[m].T; ax = np.abs(x); fr = np.asarray(sstep(-.05, .10, y)); fl_ = np.asarray(sstep(-.16, .02, y)); ang = np.arctan2(x, y + .12); e2 = lambda a, b: np.exp(-(a * a + b * b)); wb = F(.018) * perlin(Pn[m] * F(3.2), 91); faixa = np.asarray(sstep(5.10, 5.30, z) * sstep(6.85, 6.60, z))
        alba = gs(x - .012 * np.sin(z * 6) + wb * .6, .024) * fr * faixa; umb = e2((x - .006) / .017, (z - 5.975) / .034) * fr; capuz = e2((x - .006) / .036, (z - 6.024) / .013) * fr      # middle furrow, navel and its hood
        semi = gs(ax - (.150 + .115 * np.asarray(sstep(5.95, 6.65, z))) + wb, .030) * fr * faixa                                                       # outer edge of the straight muscle
        pq = np.column_stack([ax - .43, z - 5.90]); u_ = np.array([-.33, -.62]) / np.hypot(.33, .62); ao_ = pq @ u_; quadril = gs(pq @ np.array([u_[1], -u_[0]]) + wb, .036) * np.asarray(sstep(-.05, .12, ao_) * sstep(.95, .60, ao_)) * fl_      # furrow from the hip bone to the groin
        oco = e2(ax / .20, (z - 6.06) / .30) * fr
        rugas = np.zeros(len(z)); inch = np.zeros(len(z))                                                                                              # a few slack creases, each from one side only
        for z0, incl, s0, xa, xb, f_ in ((6.235, .16, 1, .02, .11, 1.0), (6.090, -.10, -1, -.06, .06, .8), (5.835, .22, 1, .06, .17, .9), (5.745, .30, -1, .03, .13, 1.0), (6.360, -.05, -1, .08, .18, .6)):
            dz = z - (z0 + incl * (ax - .15) + .9 * wb); w_ = np.asarray(sstep(xa, xb, x * s0)) * fl_ * f_; rugas = np.maximum(rugas, gs(dz, .0085) * w_); inch = np.maximum(inch, gs(dz - .032, .024) * w_)
        fo2 = dobras(z * .55 + ax * .8, .040, 92, Pn[m], .9); pm = np.asarray(sstep(-.05, .30, perlin(Pn[m] * F(2.6), 95) + .5 * perlin(Pn[m] * F(6.5), 96))) * faixa
        soma(m, -.0100 * alba - .0260 * umb + .0065 * capuz - .0095 * semi - .0170 * quadril - .0160 * oco - .0085 * rugas + .0050 * inch + (fo2 - .8) * .0020 * pm); vale[m] = np.maximum(vale[m], np.clip(.35 * alba + 1.0 * umb + .30 * semi + .55 * quadril + .75 * rugas + (1 - fo2) * pm * .25, 0, 1))
        fl = np.asarray(sstep(.16, .34, np.abs(x)) * sstep(5.4, 5.8, z) * sstep(7.4, 6.8, z)); st = crista(np.column_stack([ang * 5.0 + z * 1.1, z * .75, c.lado[m] * 4]), 93, 2, .5, 2.2)
        soma(m, (st - .5) * .0170 * fl); vale[m] = np.maximum(vale[m], (1 - st) ** 2 * fl * .7)
        co = np.asarray(sstep(-.10, -.28, y) * sstep(.42, .10, np.abs(x))); fv = dobras(z + .22 * np.abs(x), .076, 94, Pn[m], .45); soma(m, (fv - .8) * .0125 * co * sstep(.03, .10, np.abs(x)))
        vale[m] = np.maximum(vale[m], (1 - fv) * co * .8)
    # --- foot: strings on the instep, cracks on the heel and sole
    m = c.em("pe", "calcanhar", "artelhos")
    if m.any():
        z = q[m, 2]; ck = celular(Pn[m] * F(17), 101); e = 1 - sstep(.0, .16, ck[1] - ck[0]); s_ = sstep(.16, .05, z); soma(m, -e * .0080 * s_); vale[m] = np.maximum(vale[m], e * s_)
        fo = dobras(r[m, 1] + .3 * np.abs(r[m, 0] - .5), .030, 102, Pn[m], .6); k = sstep(.10, .2, z) * .7; soma(m, (fo - .75) * .0050 * k); vale[m] = np.maximum(vale[m], (1 - fo) * k * .6)
    # --- head
    m = c.em("cabeca")
    if m.any():
        dh, vh, linha = rosto(q[m] - A.HC.astype(F), n[m], Pn[m]); soma(m, dh); vale[m] = np.maximum(vale[m], vh); full = np.zeros(N, F); full[m] = linha; mask["fenda"] = full
    # --- everywhere: crepe skin (cell pattern) and soft lumps
    cel = celular(Pn * F(44) + F(.8) * np.column_stack([perlin(Pn * F(11), s) for s in (111, 112, 113)]), 110); e = 1 - sstep(.0, .22, cel[1] - cel[0]); forca = np.where(c.em("cabeca"), .55, 1.0)
    d -= (e * .0007 * forca * np.where(c.em(*A.DEDOS, "palma", "braco", "antebraco", "coxa", "canela"), .25, 1)).astype(F); d += .0040 * fbm(Pn * F(5.5), 120, 3); d += .0004 * perlin(Pn * F(48), 121)
    mask["rede"] = e; mask["vale"] = np.clip(vale, 0, 1)
    # --- veins
    pv, rv = veias(c, rng); ve = np.zeros(N, F)
    if len(pv):
        cb = c.em("cabeca"); larg = np.where(cb, 2.3, 1.15)[:, None]      # on the head they lie under the skin: wide, low and soft
        dd, i = cKDTree(pv).query(c.v, k=3, distance_upper_bound=.05); i = np.minimum(i, len(rv) - 1); h = np.where(np.isfinite(dd), np.exp(-(dd / (rv[i] * larg)) ** 2) * rv[i], 0); j = h.argmax(1); hh = h[np.arange(N), j]
        d += (hh * np.where(cb, .36, .62)).astype(F); ve = np.clip(hh / np.where(cb, .0125, .0085), 0, 1).astype(F)
    mask["veia"] = ve; return d, mask


class Sub:
    """View of Corpo restricted to a mask."""
    def __init__(s, c, m): s.r, s.lado, s.q = c.r[m], c.lado[m], c.q[m]
    limb = Corpo.limb


def rosto(p, n, Pn):
    """Blank face: one skin stretched over a skull, the ghost of a face without any feature on it, and a soft vertical dip where it will
    open. Only broad forms cross the middle line, so a rim light runs over it without a break. -> displacement, creases, line mask."""
    x, y, z = p.T; ax = np.abs(x); fr = sstep(.05, .30, y); d = np.zeros(len(p), F); e2 = lambda a, b: np.exp(-(a * a + b * b))
    d += -.024 * e2((ax - .160) / .100, (z - .035) / .090) * fr                 # shallow hollows where eyes would be
    d += .009 * e2((ax - .12) / .17, (z - .150) / .065) * fr                    # brow
    d += .012 * e2((ax - .235) / .095, (z + .125) / .075) * fr                  # cheekbones
    d += -.017 * e2((ax - .210) / .090, (z + .300) / .130) * fr                 # hollow cheeks
    d += .007 * e2(x / .13, (z + .56) / .085) * fr                              # chin
    d += -.007 * e2((y - .16) / .24, (z - .13) / .23) * sstep(.08, .46, ax)     # temples: broad and shallow, the skull goes on without a step
    lin = x + .007 * np.sin(z * 7) + .004 * perlin(Pn * F(4), 131); vz = sstep(-.68, -.44, z) * sstep(.62, .34, z) * fr
    d -= .0125 * gs(lin, .058) * vz                                             # the dip
    pux = crista(np.column_stack([np.abs(lin) * 2.0, z * 9.0 + 1.6 * np.abs(lin) * np.sign(z), np.sign(lin) * 3.0]), 132, 1, .5, 1.6); k = np.exp(-((ax - .075) / .060) ** 2) * vz
    d += (pux - .5) * .0022 * k; fenda = gs(lin, .0070) * vz * (.45 + .55 * perlin(np.column_stack([z * 6, z * 0, z * 0 + 3]), 138)); d -= .0007 * fenda
    # tension lines over the cranium and long cracks on the back
    wp = p + .06 * np.column_stack([perlin(p * F(3.1), 135), perlin(p * F(3.1), 136), perlin(p * F(3.1), 137)]); t = crista(wp * np.array([3.4, 2.4, 3.0], F), 133, 2, .45, 5.0)
    kt = (1 - fr * .92) * sstep(-.40, .0, z) * sstep(.02, .20, ax + sstep(.10, -.10, y)); d += (t - .4) * .0036 * kt
    baixo = sstep(-.38, -.62, z) * sstep(.045, .20, ax + sstep(.42, .20, y)); kb = .25 + .75 * sstep(-.25, .3, perlin(Pn * F(3.2), 139)); fo = dobras(z * .5 + y * .55, .062, 134, Pn, .32); d += (fo - .8) * .0070 * baixo * kb; fo = 1 - (1 - fo) * kb
    return d, np.clip((1 - pux) ** 2 * k * .22 + (1 - fo) * baixo * .55 + (1 - t) ** 4 * kt * .2, 0, 1), fenda
