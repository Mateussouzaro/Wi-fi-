"""faceless_rig.py — skeleton of the FACELESS (numpy only, shared by the system Python and Blender stages).
Local frame of every bone: Y along the bone, +X rotation bends the tip towards the bone's Z ("flex": curls fingers, bends elbows and
knees, leans the spine forward, opens the face flaps, lifts the coat). Y = twist, Z = side.            Story: FACELESS-MONSTRO"""
import json, os
import numpy as np

V = lambda *a: np.array(a, float)
unit = lambda v: np.asarray(v, float) / (np.linalg.norm(v) + 1e-12)


def esqueleto():
    """Straight-space bones: list of (name, parent, head, tail, z axis). Needs faceless_anatomia (system Python)."""
    import faceless_anatomia as A
    sp = [V(0, -.05, 5.25), V(0, -.085, 5.80), V(0, -.15, 6.40), V(0, -.28, 7.00), V(0, -.235, 8.00), V(0, -.07, 8.32), V(0, .06, 8.62), V(0, .12, 9.95)]; fr = V(0, 1, 0)
    B = [("HumanoidRootPart", None, V(0, 0, 5.25), V(0, 0, 5.75), fr)]; ant = "HumanoidRootPart"
    for i, n in enumerate(("LowerTorso", "Spine1", "Spine2", "UpperTorso", "Neck1", "Neck2", "Head")): B.append((n, ant, sp[i], sp[i + 1], fr)); ant = n
    for lado, s in (("Right", 1), ("Left", -1)):
        m = V(s, 1, 1); a = lambda p: np.asarray(p, float) * m; P = lado
        B += [(P + "Shoulder", "UpperTorso", a(V(.16, -.04, 7.88)), a(A.SHO), fr), (P + "UpperArm", P + "Shoulder", a(A.SHO), a(A.ELB), fr), (P + "LowerArm", P + "UpperArm", a(A.ELB), a(A.WRI), fr), (P + "Hand", P + "LowerArm", a(A.WRI), a(A.mao(0, .62, .01)), a(-A.HN))]
        for d in A.DEDOS:
            J, frs = A.eixo_dedo(d); pai = P + "Hand"
            for i in range(len(J) - 1): B.append((P + d + str(i + 1), pai, a(J[i]), a(J[i + 1]), a(-frs[i][1]))); pai = P + d + str(i + 1)
        B += [(P + "UpperLeg", "LowerTorso", a(A.HIP), a(A.KNEE), fr), (P + "LowerLeg", P + "UpperLeg", a(A.KNEE), a(A.ANK), -fr), (P + "Foot", P + "LowerLeg", a(A.ANK), a(A.BALL), V(0, 0, 1)), (P + "Toes", P + "Foot", a(A.BALL), a(A.TOE), V(0, 0, 1))]
        c = P[0]; B += [("CoatF" + c, "UpperTorso", a(V(.30, .16, 7.10)), a(V(.34, .22, 6.45)), a(V(.25, 1, 0))), ("CoatB" + c, "UpperTorso", a(V(.28, -.38, 7.10)), a(V(.30, -.40, 6.45)), a(V(.25, -1, 0)))]
        for i, (h, z) in enumerate(((V(.33, .56, 9.58), 0), (V(.42, .58, 9.20), 0), (V(.33, .60, 8.86), 0))): B.append(("Face" + c + str(i + 1), "Head", a(h), a(h + unit(V(-.86, .50, 0)) * .30), a(V(.50, .86, 0))))
    return B


def quadro(h, t, z):
    y = unit(t - h); x = unit(np.cross(y, z)); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = x, y, np.cross(x, y), h; return M


class Rig:
    def __init__(s, nomes, pais, cab, cau, zz):
        s.nomes, s.pais, s.cab, s.cau, s.zz = list(nomes), list(pais), np.asarray(cab, float), np.asarray(cau, float), np.asarray(zz, float); s.i = {n: k for k, n in enumerate(s.nomes)}; s.rep = [quadro(*p) for p in zip(s.cab, s.cau, s.zz)]; s.inv = [np.linalg.inv(m) for m in s.rep]
        s.loc = [m if not p else np.linalg.inv(s.rep[s.i[p]]) @ m for m, p in zip(s.rep, s.pais)]

    def mundo(s, pose):
        """pose: name -> dict(r=(x,y,z) degrees, t=(x,y,z) studs), both local -> skinning matrices (world posed * inverse rest)."""
        W = []
        for k, n in enumerate(s.nomes):
            p = pose.get(n, {}); L = np.eye(4); L[:3, :3] = giro(p.get("r", (0, 0, 0))); L[:3, 3] = p.get("t", (0, 0, 0)); M = s.loc[k] @ L; W.append(M if not s.pais[k] else W[s.i[s.pais[k]]] @ M)
        s.ult = W; return np.array([w @ i for w, i in zip(W, s.inv)])

    def pele(s, v, wi, wv, Mx):
        q = np.einsum("nkij,nj->nki", Mx[wi][:, :, :3, :3], v) + Mx[wi][:, :, :3, 3]; return (q * wv[..., None]).sum(1)

    def salvar(s, p): json.dump(dict(nomes=s.nomes, pais=s.pais, cab=s.cab.tolist(), cau=s.cau.tolist(), z=s.zz.tolist()), open(p, "w"))

    @staticmethod
    def ler(p): d = json.load(open(p)); return Rig(d["nomes"], d["pais"], d["cab"], d["cau"], d["z"])


def giro(r):
    """Euler XYZ (degrees), same order as Blender: R = Rz Ry Rx."""
    a, b, c = np.radians(r); ca, sa, cb, sb, cc, sc = np.cos(a), np.sin(a), np.cos(b), np.sin(b), np.cos(c), np.sin(c)
    return np.array([[cc * cb, cc * sb * sa - sc * ca, cc * sb * ca + sc * sa], [sc * cb, sc * sb * sa + cc * ca, sc * sb * ca - cc * sa], [-sb, cb * sa, cb * ca]])


def construir(amp):
    import faceless_sdf as S
    B = esqueleto(); w = lambda p: S.destorcer(np.array([p], np.float32), amp)[0].astype(float); return Rig([b[0] for b in B], [b[1] for b in B], [w(b[2]) for b in B], [w(b[3]) for b in B], [b[4] for b in B])


ABERTO = {"Face%s%d" % (c, i + 1): dict(r=(a, 0, 0)) for c in "RL" for i, a in enumerate((58, 70, 66))}      # reference pose of the opened face
