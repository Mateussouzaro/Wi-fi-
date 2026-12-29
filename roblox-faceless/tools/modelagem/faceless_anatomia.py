"""faceless_anatomia.py — skeleton and emaciated anatomy of the FACELESS (joints, bones, muscles, tendons, skin folds).
Everything is authored for the monster's RIGHT side (+X) and mirrored with small random differences.
Units: studs; front = +Y, up = +Z. Used by faceless_escultura.py (sculpt) and by the Blender scripts (rig, weights).
Story: FACELESS-MONSTRO
"""
import numpy as np
from faceless_sdf import V, unit, sstep, rot, Corda, Elip, Pilha, Prim, Grupo, F

rad = np.radians
# ------------------------------------------------------------------ joints (right side) --------------------------------
HIP, KNEE, ANK, BALL, TOE = V(.36, -.02, 5.10), V(.43, .09, 2.76), V(.47, -.10, .40), V(.555, .56, .11), V(.62, 1.02, .05)
SHO = V(.86, -.14, 7.74)
ELB = SHO + 2.15 * unit(V(.42, -.04, -.905))
WRI = ELB + 2.20 * unit(V(.27, .17, -.945))
HDIR = unit(V(.17, .20, -.965))                                   # wrist -> knuckles
HN = unit(V(.80, .58, .26)); HN = unit(HN - HDIR * (HN @ HDIR))   # back of the hand: outwards and a little forward
HU = np.cross(HN, HDIR)                                            # towards the thumb
SPINE = V(0, 0, 0) + np.array([[0, -.03, 5.18], [0, -.07, 5.55], [0, -.09, 5.95], [0, -.14, 6.35], [0, -.24, 6.80], [0, -.33, 7.25],
                               [0, -.34, 7.65], [0, -.24, 8.00], [0, -.07, 8.30], [0, .05, 8.55], [0, .12, 8.78]])
HC = V(0, .20, 9.22)                                              # head centre

# torso volume: z, half-width, y front, y back
TORSO = [(4.72, .20, .10, -.16), (4.90, .36, .17, -.23), (5.10, .43, .19, -.27), (5.35, .44, .18, -.28), (5.58, .42, .13, -.26), (5.80, .325, .055, -.24),
         (6.05, .275, .02, -.255), (6.30, .335, .07, -.31), (6.60, .44, .17, -.39), (6.95, .52, .25, -.48), (7.30, .53, .26, -.54),
         (7.60, .47, .20, -.54), (7.85, .34, .10, -.47), (8.05, .21, .02, -.37), (8.22, .14, .02, -.28)]


class Membro:
    """Limb frame between two joints. p(t, ang, rho): t 0..1 along, ang in degrees (0 = front, 90 = lateral, 180 = back,
    270 = towards the body), rho = distance from the axis. The front vector may twist from fa to fb."""
    def __init__(s, A, B, fa, fb=None):
        s.A, s.B, s.L = np.asarray(A, float), np.asarray(B, float), np.linalg.norm(np.asarray(B, float) - A); s.w = (s.B - s.A) / s.L
        s.fa = unit(np.asarray(fa, float) - s.w * (np.asarray(fa, float) @ s.w)); fb = fa if fb is None else fb
        s.fb = unit(np.asarray(fb, float) - s.w * (np.asarray(fb, float) @ s.w))

    def f(s, t):
        t = np.clip(t, 0, 1); return unit(s.fa * (1 - t) + s.fb * t)

    def p(s, t, ang=0, rho=0):
        f = s.f(t); l = np.cross(s.w, f); a = rad(ang); return s.A + s.w * t * s.L + rho * (np.cos(a) * f + np.sin(a) * l)

    def corda(s, rows, k=.05, ini=None, fim=None, n=5, tag="", flat=None):
        """rows: (t, ang, rho, r); ini / fim: extra world points (point, r) before / after."""
        P = [s.p(t, a, q) for t, a, q, _ in rows]; R = [r[3] for r in rows]
        if ini is not None: P = [ini[0]] + P; R = [ini[1]] + R
        if fim is not None: P = P + [fim[0]]; R = R + [fim[1]]
        return Corda(P, R, k, n, flat, tag=tag)

    def base(s, t=0):
        """rows = local axes (lateral, front, along) for Elip."""
        f = s.f(t); return np.array([np.cross(s.w, f), f, s.w])


class Plano(Prim):
    """Half-space below height z0 (used with op='sub' to flatten the soles)."""
    def __init__(s, z0, k=.03): s.z0, s.k, s.op, s.tag = z0, k, "sub", "chao"
    def d(s, P, sel=None): return P[:, 2] - F(s.z0)
    def segsel(s, c, R): return None
    def espelho(s, jit=None): return s


ARM = Membro(SHO, ELB, V(0, 1, 0))
FORE = Membro(ELB, WRI, V(0, 1, 0), HU)
THIGH = Membro(HIP, KNEE, V(0, 1, 0), V(.06, 1, 0))
SHIN = Membro(KNEE, ANK, V(.06, 1, 0), V(.14, 1, 0))


def mao(u, d, n):
    """Hand frame point: u towards the thumb, d towards the fingers, n = back of the hand."""
    return WRI + HU * u + HDIR * d + HN * n


# ------------------------------------------------------------------ fingers -------------------------------------------
DEDOS = {   # name: base (u, d, n), splay deg (+ = thumb side), phalanx lengths, curl deg per joint, side bend per joint
    "Index":  ((.200, .600, .000),  11, (.37, .29, .23, .20), (9, 13, 12, 10), (0, 3, -4, 2)),
    "Middle": ((.068, .650, .020),   2, (.41, .33, .26, .22), (7, 14, 13, 12), (0, -2, 3, 0)),
    "Ring":   ((-.066, .610, .006), -7, (.39, .31, .25, .21), (8, 15, 11, 14), (0, -3, 4, -3)),
    "Pinky":  ((-.188, .525, -.028), -18, (.31, .25, .20, .18), (10, 14, 15, 11), (0, 6, -9, 4)),
    "Thumb":  ((.110, .100, -.030), 44, (.37, .32, .26), (4, 12, 14), (0, -4, 5)),
}
RAIO_DEDO = {"Index": 1.0, "Middle": 1.03, "Ring": .98, "Pinky": .86, "Thumb": 1.15}


def eixo_dedo(nome):
    """Joint positions P[0..n] and per phalanx (direction, back normal) of a finger (right hand, rest pose)."""
    b, sp, L, curl, side = DEDOS[nome]; P = [mao(*b)]
    d = np.cos(rad(sp)) * HDIR + np.sin(rad(sp)) * HU; n = HN.copy()
    if nome == "Thumb":     # the thumb turns its nail towards the other fingers and leaves the palm plane
        d = unit(d - HN * .34); n = unit(HN * .62 + HU * .78); n = unit(n - d * (n @ d))
    fr = []
    for l, c, sb in zip(L, curl, side):
        ax = np.cross(d, n); R = rot(ax, -rad(c)); d, n = R @ d, R @ n
        R = rot(n, rad(sb)); d = R @ d
        n = unit(n - d * (n @ d)); d = unit(d); P.append(P[-1] + d * l); fr.append((d.copy(), n.copy()))
    return np.array(P), fr


def dedo(nome):
    """Knobbly emaciated finger: bone shaft, swollen joints, thin pads, tendon and a long thick broken nail."""
    P, fr = eixo_dedo(nome); q = RAIO_DEDO[nome]; n = len(fr); out = []
    rj = [.056, .050, .045, .040, .030] if n == 4 else [.056, .052, .047, .034]
    pts, rr = [P[0] - fr[0][0] * .03], [rj[0] * q]
    for i in range(n):
        d, up = fr[i]; a, b = P[i], P[i + 1]; r0, r1 = rj[i] * q, rj[i + 1] * q; rs = .73 * (r0 + r1) / 2
        for t, r in ((0, r0 * .97), (.20, r0 * .87), (.45, rs), (.68, rs * 1.01), (.86, r1 * .88)):
            pts.append(a + (b - a) * t + up * (.004 if 0 < t < .8 else 0)); rr.append(r)
    pts.append(P[-1]); rr.append(rj[-1] * q)
    out.append(Corda(pts, rr, .03, 3, tag="dedo"))
    for i in range(n):
        d, up = fr[i]; s = np.cross(d, up); M = np.array([s, up, d]); r = rj[i] * q
        if i > 0 or nome == "Thumb":      # bony condyles left and right of every joint + knuckle cap
            for sg in (-1, 1): out.append(Elip(P[i] + s * sg * r * .56 + up * r * .06, (r * .50, r * .66, r * 1.05), .034, M, tag="osso"))
            out.append(Elip(P[i] + up * r * .50, (r * .62, r * .50, r * 1.15), .034, M, tag="osso"))
        a, b = P[i], P[i + 1]; L = np.linalg.norm(b - a)
        # palm side pads (thin, flat) and the extensor tendon on the back
        out.append(Elip(a + (b - a) * .5 - up * r * .50, (r * .72, r * .56, L * .40), .045, M, tag="polpa"))
        if i < n - 1:
            out.append(Corda([a + up * r * .98, a + (b - a) * .5 + up * r * .80, b + up * rj[i + 1] * q * .96], [.010 * q, .011 * q, .009 * q], .022, 4, tag="tendao"))
    d, up = fr[-1]; s = np.cross(d, up); M = np.array([s, up, d]); r = rj[-1] * q; tip = P[-1]
    out.append(Elip(tip - d * .045 - up * r * .42, (r * .98, r * .70, .062), .03, M, tag="polpa"))
    # nail: groove, then a long curved plate that overshoots the fingertip
    Ln = np.linalg.norm(P[-1] - P[-2]); a = tip - d * Ln * .46 + up * r * .92
    path = [a, tip - d * Ln * .2 + up * r * 1.05, tip + d * .02 + up * r * .80, tip + d * .085 + up * r * .25, tip + d * .135 - up * r * .55]
    w = np.array([.70, .92, .88, .70, .34]) * r * 1.16
    out.append(Corda(path[:3], w[:3] + .006, .012, 4, (up, 2.6), op="sub", tag="sulco"))
    out.append(Corda(path, w, .0, 5, (up, 3.0), tag="unha"))
    return out


# ------------------------------------------------------------------ right side pieces ---------------------------------
def braco():
    m, a = [], ARM
    m.append(a.corda([(0, 0, 0, .092), (.12, 0, 0, .085), (.5, 0, 0, .074), (.9, 0, 0, .078), (1.0, 0, 0, .080)], .07, tag="osso"))
    m.append(Elip(SHO + V(.02, 0, .03), (.115, .12, .115), .09, tag="osso"))
    acr = V(.885, -.15, 7.875)
    m.append(a.corda([(.12, 92, .108, .056), (.27, 88, .090, .047), (.42, 75, .055, .015)], .07, (acr, .026)))
    m.append(a.corda([(.11, 25, .105, .050), (.26, 45, .090, .042), (.41, 68, .055, .014)], .07, (V(.76, -.01, 7.925), .022)))
    m.append(a.corda([(.11, 152, .105, .050), (.26, 125, .090, .042), (.41, 85, .055, .014)], .07, (V(.70, -.31, 7.86), .022)))
    m.append(a.corda([(.04, 350, .055, .018), (.24, 355, .078, .034), (.48, 0, .092, .050), (.70, 0, .086, .036), (.88, 0, .080, .015), (1.03, 350, .074, .013)], .055))
    m.append(a.corda([(.45, 50, .055, .018), (.70, 55, .068, .033), (.95, 40, .055, .018)], .06))
    m.append(a.corda([(.05, 205, .075, .020), (.30, 197, .092, .044), (.54, 190, .092, .042), (.78, 182, .085, .019), (.97, 180, .098, .017)], .055))
    m.append(a.corda([(.15, 140, .075, .018), (.40, 137, .092, .040), (.63, 150, .084, .026), (.85, 172, .080, .013)], .055))
    m.append(a.corda([(.20, 275, .092, .010), (.55, 268, .090, .011), (.93, 262, .112, .011)], .05, (V(.70, -.16, 7.42), .014), tag="tendao"))
    # brachioradialis: one taut string from the upper arm across the elbow to the wrist
    f = FORE
    m.append(Corda([a.p(.68, 85, .055), a.p(.88, 76, .092), f.p(.03, 62, .112), f.p(.17, 50, .096), f.p(.40, 32, .078), f.p(.66, 15, .062), f.p(.92, 5, .078)],
                   [.012, .027, .033, .034, .022, .011, .010], .055))
    # elbow
    m.append(Elip(a.p(1.0, 180, .108), (.050, .055, .078), .045, a.base(1), tag="osso"))
    m.append(Elip(a.p(.965, 268, .118), .043, .045, tag="osso")); m.append(Elip(a.p(.965, 92, .102), .041, .045, tag="osso"))
    m.append(Elip(a.p(1.0, 0, 0), (.085, .075, .09), .07, a.base(1)))
    # forearm: core, ulna, radius, flexors, extensors
    m.append(f.corda([(0, 0, 0, .074), (.3, 0, 0, .046), (.7, 0, 0, .036), (1, 0, 0, .054)], .05))
    m.append(f.corda([(-.02, 180, .094, .030), (.25, 188, .080, .024), (.58, 186, .070, .020), (.86, 168, .074, .022), (.965, 142, .092, .036)], .034, tag="osso"))
    m.append(f.corda([(.02, 78, .080, .034), (.30, 35, .064, .026), (.60, 10, .060, .023), (.88, 5, .076, .030), (1.0, 12, .080, .034)], .038, tag="osso"))
    ep = a.p(.965, 268, .118); el = a.p(.965, 92, .102)
    m.append(f.corda([(.17, 292, .102, .036), (.42, 300, .078, .020), (.70, 302, .068, .0110), (1.02, 300, .070, .0110)], .032, (ep, .020), tag="tendao"))
    m.append(f.corda([(.19, 266, .108, .032), (.42, 274, .084, .017), (.70, 276, .074, .0105), (1.04, 272, .079, .0110)], .030, (ep, .020), tag="tendao"))
    m.append(f.corda([(.15, 236, .100, .032), (.38, 230, .084, .023), (.70, 228, .068, .0120), (1.0, 226, .076, .0125)], .034, (ep, .020), tag="tendao"))
    m.append(f.corda([(.17, 106, .108, .032), (.40, 101, .086, .022), (.68, 96, .068, .0125), (1.0, 92, .073, .0125)], .032, (el, .020), tag="tendao"))
    m.append(f.corda([(.18, 141, .100, .026), (.48, 146, .076, .016), (.90, 130, .070, .0110)], .034, (el, .018), tag="tendao"))
    m.append(f.corda([(.15, 72, .106, .031), (.38, 61, .082, .020), (.74, 46, .068, .0110), (1.0, 50, .073, .0115)], .032, (el, .018), tag="tendao"))
    m.append(Corda([f.p(.52, 112, .058), f.p(.73, 60, .078), f.p(.90, 18, .094), mao(.105, .03, -.005), mao(.150, .17, -.015)], [.010, .020, .016, .012, .010], .035, tag="tendao"))
    return m


def palma():
    m = []; B = np.array([HU, HN, HDIR])
    m.append(Elip(mao(0, .05, 0), (.112, .068, .13), .06, B, tag="osso"))
    m.append(Corda([WRI - HDIR * .12, mao(0, .05, 0)], [.06, .062], .07))
    for nome in ("Index", "Middle", "Ring", "Pinky"):
        u, d, n = DEDOS[nome][0]; c = mao(u * .46, .13, .010); k = mao(u, d, n)
        m.append(Corda([c, c * .5 + k * .5 + HN * .012, k], [.040, .030, .047 * RAIO_DEDO[nome]], .045, 6, tag="osso"))
        m.append(Elip(k + HN * .030 - HDIR * .01, (.034, .026, .046), .028, B, tag="osso"))                          # knuckle head
        m.append(Corda([mao(u * .22, -.10, .070), mao(u * .34, .10, .080), mao(u * .72, d * .6, .068 + n * .6), k + HN * .060], [.0110, .0125, .0125, .0105], .022, 6, tag="tendao"))
        # flexor cords that lift the skin of the palm
        m.append(Corda([mao(u * .30, .12, -.055), mao(u * .70, d * .65, -.050), k - HN * .052], [.018, .015, .017], .04, 5, tag="tendao"))
    m.append(Elip(mao(.135, .25, -.052), (.058, .040, .17), .06, np.array([unit(HU * .9 - HDIR * .35), HN, unit(HDIR * .9 + HU * .35)]), tag="polpa"))    # thenar
    m.append(Elip(mao(-.128, .27, -.045), (.046, .036, .19), .06, np.array([unit(HU + HDIR * .22), HN, unit(HDIR - HU * .22)]), tag="polpa"))   # hypothenar
    m.append(Elip(mao(.005, .47, -.030), (.17, .030, .11), .05, B, tag="polpa"))
    m.append(Elip(mao(.0, .30, -.085), (.055, .036, .13), .06, B, op="sub"))                                                          # hollow palm
    for a_, b_ in ((.10, .13), (.0, .0), (-.10, -.13)):
        m.append(Corda([mao(a_ * .6, .10, .0), mao(a_, .32, .004), mao(b_, .52, .002)], [.040, .030, .030], .05, 5))
    # web of skin thumb - index
    m.append(Corda([mao(.165, .22, -.03), mao(.200, .33, -.022), mao(.190, .46, -.01)], [.022, .013, .020], .07, 5))
    return m


def perna():
    m, a, b = [], THIGH, SHIN
    m.append(a.corda([(0, 0, 0, .11), (.5, 0, 0, .085), (1, 0, 0, .08)], .09, tag="osso"))
    m.append(a.corda([(.02, 10, .135, .030), (.28, 5, .148, .062), (.55, 0, .130, .052), (.80, 0, .108, .020), (.93, 0, .118, .018)], .07))
    m.append(a.corda([(.08, 78, .130, .040), (.38, 62, .132, .058), (.70, 50, .115, .038), (.92, 35, .108, .017)], .07))
    m.append(a.corda([(.35, 320, .105, .028), (.63, 318, .122, .043), (.85, 317, .122, .048), (.98, 330, .105, .018)], .06))
    m.append(a.corda([(0, 95, .185, .014), (.5, 95, .155, .012), (1.0, 86, .130, .013)], .05, tag="tendao"))
    m.append(a.corda([(-.02, 275, .200, .050), (.24, 270, .160, .058), (.55, 280, .115, .038), (.86, 285, .108, .017)], .08))
    m.append(a.corda([(0, 200, .130, .050), (.33, 195, .135, .058), (.64, 165, .115, .033), (.88, 142, .125, .015), (1.05, 126, .128, .013)], .06))
    m.append(a.corda([(.28, 215, .130, .048), (.64, 215, .120, .028), (.88, 225, .128, .014), (1.06, 236, .126, .012)], .06))
    B = b.base(0)
    m.append(Elip(b.p(-.012, 0, .118), (.066, .046, .115), .05, B, tag="osso"))
    for sg in (-1, 1):
        m.append(Elip(b.p(-.035, 90, sg * .062) + V(0, -.01, 0), (.070, .100, .150), .08, B, tag="osso"))      # femoral condyles
        m.append(Elip(b.p(.040, 90, sg * .056), (.068, .092, .100), .08, B, tag="osso"))                         # tibial plateau
    m.append(b.corda([(.035, 0, .125, .017), (.075, 0, .105, .024)], .04, (b.p(-.02, 0, .15), .016), tag="tendao"))
    m.append(b.corda([(0, 0, 0, .080), (.15, 350, .034, .054), (.5, 350, .032, .042), (.85, 330, .02, .044), (1, 0, 0, .062)], .05, tag="osso"))
    m.append(b.corda([(.06, 0, .104, .022), (.2, 355, .108, .013), (.5, 350, .094, .011), (.8, 335, .072, .015)], .04, tag="osso"))
    m.append(b.corda([(.08, 300, .092, .028), (.5, 300, .066, .018), (.92, 288, .078, .018)], .05))
    m.append(Elip(b.p(.985, 275, .098), (.046, .056, .062), .045, b.base(1), tag="osso")); m.append(Elip(b.p(1.01, 95, .094), (.042, .050, .066), .045, b.base(1), tag="osso"))
    m.append(b.corda([(.05, 110, .118, .036), (.4, 110, .080, .018), (.8, 100, .076, .018), (1.0, 95, .088, .026)], .045, tag="osso"))
    m.append(b.corda([(.08, 35, .092, .023), (.25, 30, .098, .033), (.5, 22, .080, .018), (.8, 10, .074, .0115), (1.0, 350, .094, .0125)], .045, tag="tendao"))
    m.append(b.corda([(.1, 95, .096, .023), (.4, 100, .088, .023), (.8, 126, .078, .012), (1.0, 126, .102, .011)], .045, tag="tendao"))
    m.append(b.corda([(-.05, 206, .100, .018), (.10, 216, .128, .040), (.24, 214, .140, .050), (.36, 208, .120, .034), (.5, 195, .088, .014)], .05))
    m.append(b.corda([(-.05, 154, .100, .018), (.10, 147, .122, .036), (.22, 150, .132, .044), (.33, 155, .112, .030), (.48, 170, .086, .014)], .05))
    m.append(b.corda([(.36, 180, .100, .030), (.60, 180, .092, .020), (.80, 180, .108, .0185), (.93, 180, .140, .021)], .050, fim=(V(ANK[0] - .035, ANK[1] - .245, .165), .040), tag="tendao"))
    m.append(b.corda([(-.02, 180, .050, .060), (.12, 180, .070, .062), (.28, 182, .072, .058), (.44, 180, .058, .046), (.66, 180, .056, .036), (.86, 180, .070, .040)], .06))
    for sg in (-1, 1): m.append(Corda([b.p(.86, 180 + sg * 40, .070), V(ANK[0] - .02 + sg * .045, ANK[1] - .13, .25)], [.022, .055], .07, 4))
    # foot
    a_ = unit(V(.14, 1, 0)); l_ = V(a_[1], -a_[0], 0); Z = V(0, 0, 1)
    P = lambda f, l, z: V(ANK[0], ANK[1], 0) + a_ * f + l_ * l + Z * z
    m.append(Corda([P(-.17, -.005, .27), P(-.22, 0, .13)], [.060, .092], .07, 4, tag="osso"))                      # heel
    m.append(Elip(P(-.16, 0, .085), (.090, .150, .085), .06, np.array([l_, a_, Z])))
    m.append(Corda([P(.02, 0, .34), P(-.08, 0, .24), P(-.16, 0, .15)], [.082, .092, .092], .07, 4, tag="osso")); m.append(Elip(P(.06, 0, .19), (.080, .19, .115), .08, np.array([l_, a_, Z])))
    m.append(Corda([P(.0, 0, .36), P(.14, -.01, .285), P(.36, 0, .175), P(.60, .0, .095)], [.085, .078, .070, .050], .08))
    m.append(Corda([P(-.15, .055, .07), P(.2, .085, .062), P(.50, .10, .065)], [.055, .045, .045], .07))            # outer edge of the sole
    mt = [(-.158, .715, .078, .057), (-.068, .755, .066, .044), (.010, .725, .060, .041), (.082, .665, .055, .039), (.145, .590, .050, .038)]
    cp = [(.255, .135), (.215, .125), (.180, .115), (.150, .110)]
    toes = [((.23, .22), (0, 8), .055, -7), ((.25, .17, .13), (-16, 36, 22), .036, -2), ((.24, .165, .125), (-14, 36, 24), .034, 3),
            ((.22, .15, .12), (-12, 36, 26), .033, 9), ((.18, .13, .11), (-8, 32, 26), .032, 17)]
    m2 = []
    for i, ((l, f, z, r), (seg, cur, rt, sp)) in enumerate(zip(mt, toes)):
        m.append(Corda([P(.12, l * .42, .25), P(.36, l * .72, .185 - .010 * i), P(f, l, z)], [.030, .026, r * .92], .045, 6, tag="osso"))
        m.append(Corda([P(.02, l * .15, .385), P(.20, l * .42, .292), P(.46, l * .80, .185 - .008 * i), P(f, l, z + r * .95)], [.011, .012, .011, .009], .028, 5, tag="tendao"))
        d = unit(a_ * np.cos(rad(sp)) + l_ * np.sin(rad(sp))); up = Z.copy(); p = P(f, l, z); pts, rr = [p], [r * .95]; fr = []
        for sl, c in zip(seg, cur):
            R = rot(np.cross(d, up), -rad(c)); d, up = R @ d, R @ up; q = p + d * sl
            q[2] = max(q[2], rt * .8); pts += [p + (q - p) * .5, q]; rr += [rt * .80, rt * 1.05]; fr.append((p, q, d.copy(), up.copy())); p = q
        rr[-1] = rt * .78; t = [Corda(pts, rr, .028, 4, tag="dedo")]
        for (p0, q0, dd, uu) in fr[1:]: t.append(Elip(p0 + uu * rt * .5, (rt * .8, rt * .65, rt * .85), .022, np.array([np.cross(dd, uu), uu, dd]), tag="osso"))
        p0, q0, dd, uu = fr[-1]; L = np.linalg.norm(q0 - p0); w = rt * (.95 if i else 1.0)
        path = [q0 - dd * L * .55 + uu * rt * .86, q0 - dd * L * .2 + uu * rt * .92, q0 + dd * rt * .5 + uu * rt * .55, q0 + dd * (rt * 1.1 + .02) - uu * rt * .05]
        t.append(Corda(path[:3], np.array([.62, .82, .8]) * w + .005, .01, 4, (uu, 2.4), op="sub", tag="sulco"))
        t.append(Corda(path, np.array([.62, .82, .76, .42]) * w, 0, 4, (uu, 2.7), tag="unha"))
        m2.append(t)
    m.append(Elip(P(.27, -.120, -.030), (.080, .20, .085), .06, np.array([l_, a_, Z]), op="sub"))                    # arch
    m.append(Plano(.0, .025))
    return m, m2


def arco_costela(i, tor):
    """Centre line of rib i (0..9): from the spine, down and round to the costal cartilage."""
    zb = 7.98 - .140 * i; drop = .30 + .022 * i; pts, rr = [], []
    zs = [7.70, 7.60, 7.50, 7.40, 7.30, 7.20, 7.10, 7.02, 6.96, 6.90][i]             # breastbone / costal arch height
    lim = [1, 1, 1, 1, 1, 1, .97, .86, .77, .66][i]
    for t in np.linspace(.03, lim, 15):
        ph = np.pi * t; s = sstep(0, .66, t); z = zb - drop * s
        if t > .66: z = z + (zs - (zb - drop)) * sstep(.66, 1.0, t)
        z = max(z, 6.36); a, yf, yb = tor.corte(z); cy, b = (yf + yb) / 2, (yf - yb) / 2
        x = a * abs(np.sin(ph)) ** (2 / tor.p); y = cy - b * np.sign(np.cos(ph)) * abs(np.cos(ph)) ** (2 / tor.p)
        nrm = unit(V(x / a ** 2, (y - cy) / b ** 2, 0)); pts.append(V(x, y, z) - nrm * .010); rr.append(.031 if .1 < t < .7 else .025)
    return Corda(pts, rr, .036, 2, tag="osso")


def tronco_lado(tor):
    m = [arco_costela(i, tor) for i in range(1, 10)]
    # collarbone, shoulder blade
    m.append(Corda([V(.055, .085, 7.775), V(.24, .10, 7.80), V(.46, .02, 7.875), V(.68, -.08, 7.930), V(.875, -.135, 7.895)], [.036, .029, .026, .028, .028], .045, 6, tag="osso"))
    sc = [V(.24, -.50, 7.74), V(.27, -.585, 7.38), V(.345, -.60, 7.02), V(.52, -.50, 7.32), V(.78, -.24, 7.68)]
    m.append(Corda(sc, [.028, .030, .036, .026, .034], .055, 6, tag="osso"))
    m.append(Corda([V(.25, -.545, 7.60), V(.48, -.46, 7.72), V(.70, -.32, 7.84), V(.895, -.165, 7.885)], [.018, .026, .028, .024], .05, 6, tag="osso"))
    m.append(Elip(V(.40, -.505, 7.40), (.17, .035, .30), .07, np.array([unit(V(.95, .33, 0)), unit(V(-.33, .95, .05)), V(0, 0, 1)])))
    # chest: pectoral strings to the arm (front fold of the armpit), back fold (latissimus / teres)
    ins = ARM.p(.24, 330, .075)
    for p, r in ((V(.10, .235, 7.62), .020), (V(.13, .262, 7.42), .024), (V(.17, .262, 7.20), .020), (V(.24, .14, 7.80), .018)):
        m.append(Corda([p, p * .5 + V(.62, .06, 7.56) * .5 + V(0, .055, 0), V(.70, .0, 7.55), ins], [r * .6, r * 1.15, .026, .016], .075, 5))
    ib = ARM.p(.20, 235, .080)
    for p, r in ((V(.40, -.36, 6.55), .016), (V(.46, -.36, 6.85), .024), (V(.37, -.56, 7.10), .030)):
        m.append(Corda([p, p * .45 + V(.70, -.30, 7.36) * .55, ib], [r * .6, r * 1.2, .020], .075, 5))
    # flesh of the shoulder girdle (no see-through gaps between the cords)
    m.append(Corda([V(.30, .02, 7.62), V(.55, -.06, 7.70), V(.84, -.13, 7.72)], [.13, .115, .10], .12, 5))
    m.append(Corda([V(.34, -.32, 7.62), V(.60, -.27, 7.66), V(.84, -.17, 7.68)], [.13, .115, .09], .12, 5))
    m.append(Elip(V(.44, -.16, 7.30), (.16, .25, .42), .12))
    m.append(Elip(V(.52, -.27, 7.32), (.17, .17, .36), .12))
    m.append(Corda([V(.46, -.22, 6.95), V(.40, -.22, 6.55), V(.30, -.16, 6.15), V(.36, -.10, 5.72)], [.10, .085, .055, .06], .10, 5))
    # serratus fingers
    for j in range(5):
        z = 7.16 - .15 * j; a, yf, yb = tor.corte(z); m.append(Corda([V(a * .97, -.04 - .02 * j, z + .10), V(a * .93, .075, z)], [.024, .012], .045, 4))
    # neck: sternomastoid (two heads), scalenes, trapezius, levator
    m.append(Corda([V(.235, .07, 8.92), V(.185, .125, 8.55), V(.105, .125, 8.14), V(.040, .105, 7.80)], [.024, .031, .028, .019], .045, 6, tag="tendao"))
    m.append(Corda([V(.225, .06, 8.80), V(.185, .085, 8.42), V(.160, .055, 8.10), V(.205, .085, 7.83)], [.016, .020, .018, .012], .04, 6, tag="tendao"))
    m.append(Corda([V(.20, -.01, 8.76), V(.165, -.06, 8.42), V(.215, -.09, 8.10), V(.33, -.05, 7.90)], [.016, .021, .021, .013], .045, 5, tag="tendao"))
    m.append(Corda([V(.075, -.16, 8.90), V(.120, -.235, 8.50), V(.23, -.31, 8.18), V(.48, -.30, 8.02), V(.72, -.22, 7.92), V(.87, -.16, 7.89)], [.024, .040, .048, .040, .030, .016], .10, 5))
    m.append(Corda([V(.165, -.08, 8.76), V(.185, -.20, 8.36), V(.255, -.40, 7.92), V(.25, -.50, 7.72)], [.015, .020, .022, .016], .05, 5, tag="tendao"))
    # spine side cords and small transverse bumps
    m.append(Corda([V(.105, -.30, 5.35), V(.120, -.30, 5.80), V(.130, -.335, 6.25), V(.135, -.44, 6.75), V(.125, -.555, 7.25), V(.105, -.54, 7.65), V(.085, -.40, 8.0)],
                   [.040, .046, .042, .034, .028, .024, .018], .055, 6))
    m.append(Elip(V(.30, -.04, 5.52), (.165, .21, .20), .10))
    m.append(Elip(V(.42, -.13, 7.82), (.30, .17, .09), .12)); m.append(Elip(V(.66, -.24, 7.50), (.13, .12, .20), .12))
    m.append(Corda([V(.21, .06, 6.55), V(.185, .0, 6.20), V(.185, -.01, 5.95), V(.23, .04, 5.65)], [.055, .060, .060, .06], .09, 5))
    # belly: rectus strings, obliques, waist
    m.append(Corda([V(.150, .245, 6.86), V(.120, .125, 6.45), V(.095, .055, 6.05), V(.090, .090, 5.65), V(.060, .165, 5.10)], [.020, .026, .027, .026, .016], .06, 6))
    m.append(Corda([V(.315, .07, 6.50), V(.285, .02, 6.05), V(.335, .10, 5.70), V(.385, .165, 5.52)], [.016, .018, .018, .012], .06, 6))
    m.append(Corda([V(.335, -.13, 6.50), V(.285, -.13, 6.05), V(.40, -.07, 5.66)], [.016, .020, .014], .07, 6))
    # pelvis: iliac crest, groin string, trochanter, thin buttock
    m.append(Corda([V(.395, .195, 5.485), V(.455, .10, 5.615), V(.470, -.05, 5.665), V(.36, -.225, 5.625), V(.165, -.305, 5.47)], [.042, .035, .034, .035, .032], .045, 6, tag="osso"))
    m.append(Corda([V(.385, .195, 5.47), V(.24, .205, 5.18), V(.075, .175, 4.98)], [.015, .016, .014], .05, 5, tag="tendao"))
    m.append(Elip(V(.515, -.05, 5.03), (.062, .085, .10), .07, tag="osso"))
    m.append(Elip(V(.20, -.20, 4.98), (.175, .150, .235), .10))
    return m


def vertebras():
    """Spinous processes from the neck to the sacrum, the most prominent on the hunch."""
    from scipy.interpolate import PchipInterpolator
    tor = Pilha(TORSO); out = []; z = 5.50
    zk = np.array([5.3, 5.9, 6.5, 7.0, 7.45, 7.8, 8.1, 8.45]); prot = PchipInterpolator(zk, [.018, .030, .036, .052, .064, .066, .050, .020])
    pz = PchipInterpolator(SPINE[:, 2], SPINE[:, 1])
    i = 0
    while z < 8.62:
        yb = tor.corte(z)[2] if z < 8.05 else float(pz(z)) - .150 - .10 * sstep(8.45, 8.05, z)
        s = .85 + .30 * sstep(5.4, 7.4, z) - .38 * sstep(7.9, 8.5, z); jx = .010 * np.sin(i * 2.3)
        c = V(jx, yb - float(prot(np.clip(z, 5.3, 8.45))) + .040, z)
        t = .35 * sstep(7.0, 8.2, z); M = np.array([V(1, 0, 0), V(0, np.cos(t), -np.sin(t)), V(0, np.sin(t), np.cos(t))])
        out.append(Elip(c, (.040 * s, .062 * s, .050 * s), .040, M, tag="osso"))
        if z < 8.1:
            for sg in (-1, 1): out.append(Elip(V(sg * .098 * s + jx, yb + .012, z + .045), (.040 * s, .034 * s, .026 * s), .040, tag="osso"))
        z += .152 - .030 * sstep(7.6, 8.4, z); i += 1
    return out


def cabeca():
    """Smooth ovoid: a skull with nothing on it (the faint stretched-skin relief is displaced later, see escultura)."""
    c = lambda x, y, z: HC + V(x, y, z)
    m = [Elip(c(0, -.090, .190), (.410, .520, .505), .2), Elip(c(0, .110, .150), (.352, .400, .520), .22), Elip(c(0, .170, -.180), (.292, .325, .540), .26),
         Elip(c(0, .205, -.430), (.205, .245, .285), .26)]
    for s in (-1, 1):
        m.append(Elip(c(.175 * s, .035, -.390), (.075, .150, .120), .20, tag="osso"))     # jaw angle
    return m


def pescoco():
    return [Corda([V(.075, -.30, 8.02), V(.075, -.185, 8.32), V(.080, -.085, 8.62), V(.09, -.03, 8.86)], [.115, .100, .095, .10], .10, 5),
            Corda([V(-.075, -.30, 8.02), V(-.075, -.185, 8.32), V(-.080, -.085, 8.62), V(-.09, -.03, 8.86)], [.115, .100, .095, .10], .10, 5),
            Corda([V(0, -.24, 7.98), V(0, -.10, 8.26), V(0, .03, 8.52), V(0, .10, 8.80)], [.165, .142, .138, .165], .10, 6),
            Corda([V(0, .205, 8.62), V(0, .185, 8.36), V(0, .130, 8.05), V(0, .075, 7.74)], [.042, .050, .046, .038], .055, 8),
            Elip(V(0, .222, 8.40), (.042, .042, .062), .045)]


def modelo(semente=7):
    """All groups of the whole body, both sides."""
    jit = np.random.default_rng(semente); tor = Pilha(TORSO, 2.35, .06)
    esp = lambda L: [p.espelho(jit) for p in L]
    tl = tronco_lado(tor); br = braco(); pn, toes = perna(); pal = palma()
    corpo = [tor] + pescoco() + tl + esp(tl)
    corpo.append(Corda([V(0, .215, 7.70), V(0, .262, 7.40), V(0, .255, 7.02)], [.035, .034, .022], .05, 6, tag="osso"))    # breastbone
    corpo += vertebras()
    corpo += [Elip(V(0, .10, 7.80), (.035, .06, .07), .05, op="sub")]                                                       # throat pit
    gs = [Grupo("tronco", corpo, .06), Grupo("cabeca", cabeca(), .09)]
    chao = [p for p in pn if p.tag == "chao"]; pn = [p for p in pn if p.tag != "chao"]
    for lado, L in (("R", lambda x: x), ("L", esp)):
        gs.append(Grupo("braco" + lado, L(br), .085)); gs.append(Grupo("perna" + lado, L(pn) + chao, .10)); gs.append(Grupo("palma" + lado, L(pal), .05))
        for nome in DEDOS: gs.append(Grupo("dedo_%s_%s" % (nome, lado), L(dedo(nome)), .030))
        for i, t in enumerate(toes): gs.append(Grupo("artelho%d_%s" % (i, lado), L(t) + chao, .022))
    return gs


# ------------------------------------------------------------------ skeleton segments (regions, masks, weights) ---------
def segmentos():
    """name -> (A, B) of the straight (unwarped) skeleton, both sides. Used for regions, detail coordinates and masks."""
    esp = V(-1, 1, 1); out = {"cabeca": (HC + V(0, .02, -.25), HC + V(0, .02, .25)), "pescoco": (V(0, -.20, 8.02), V(0, .09, 8.66))}
    for i in range(len(SPINE) - 4): out["coluna%d" % i] = (SPINE[i], SPINE[i + 1])
    for s, m in (("R", V(1, 1, 1)), ("L", esp)):
        out["ombro" + s] = (V(.25, -.15, 7.75) * m, SHO * m); out["braco" + s] = (SHO * m, ELB * m); out["antebraco" + s] = (ELB * m, WRI * m)
        out["palma" + s] = (WRI * m, mao(0, .52, 0) * m); out["coxa" + s] = (HIP * m, KNEE * m); out["canela" + s] = (KNEE * m, ANK * m)
        out["bacia" + s] = (V(.10, -.05, 5.35) * m, V(.32, -.03, 5.15) * m)
        out["pe" + s] = (ANK * V(1, 1, .55) * m, BALL * m); out["artelhos" + s] = (BALL * m, TOE * m); out["calcanhar" + s] = (V(.45, -.12, .30) * m, V(.44, -.32, .12) * m)
        for nome in DEDOS:
            P, _ = eixo_dedo(nome)
            for i in range(len(P) - 1): out["%s%d%s" % (nome, i, s)] = (P[i] * m, P[i + 1] * m)
    return out
