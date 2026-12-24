"""faceless_poses.py — key poses of the FACELESS (local rotations per bone, degrees, XYZ; see the frame convention in faceless_rig.py).
Hands and feet that must touch something are solved by a small IK; every pose is dropped onto the floor (z = 0).
Usage: python3 faceless_poses.py --out=dir            Story: FACELESS-MONSTRO"""
import os, sys, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy.optimize import least_squares
import faceless_rig as R

DED = ("Thumb", "Index", "Middle", "Ring", "Pinky")


def garra(P, curl, abre=0, varia=8, polegar=None, seed=0):
    """Finger curls: curl = degrees for the 4 phalanges; abre = spread."""
    g = np.random.default_rng(seed + (P == "Left") * 9); o = {}
    for k, d in enumerate(DED[1:]):
        for i in range(4): o["%s%s%d" % (P, d, i + 1)] = [float(np.round(curl[i] + g.normal(0, varia * (.5 if i == 0 else 1)), 1)), 0, float((1.5 - k) * -abre * (1 if P == "Right" else -1)) if i == 0 else 0]
    for i, c in enumerate(polegar or [curl[0] * .4, curl[1] * .7, curl[2] * .8]): o["%sThumb%d" % (P, i + 1)] = [float(np.round(c, 1)), 0, 0]
    return o


def par(nome, r, l=None):
    """Right value and mirrored-equivalent left value."""
    l = r if l is None else l; return {"Right" + nome: list(r), "Left" + nome: [l[0], -l[1], -l[2]]}


def espelho(p):
    """Mirror of a pose: swaps the sides and flips twist and side bend."""
    o = {}
    for k, (r, t) in p.items():
        n = k.replace("Right", "#").replace("Left", "Right").replace("#", "Left"); n = {"CoatFR": "CoatFL", "CoatFL": "CoatFR", "CoatBR": "CoatBL", "CoatBL": "CoatBR"}.get(n, n); n = n.replace("FaceR", "#").replace("FaceL", "FaceR").replace("#", "FaceL"); o[n] = ([r[0], -r[1], -r[2]], [t[0] * (-1 if n in CENTRO else 1), t[1], t[2]])
    return o


CENTRO = ("HumanoidRootPart", "LowerTorso", "Spine1", "Spine2", "UpperTorso", "Neck1", "Neck2", "Head")


def poses():
    P = {}
    # standing crooked: weight on one leg, S-shaped spine, head lying on the shoulder, hands hanging below the knees
    P["parado"] = dict(r={"LowerTorso": [4, -6, -7], "Spine1": [9, 4, 9], "Spine2": [15, 5, 9], "UpperTorso": [16, -4, -10], "Neck1": [4, 4, -9], "Neck2": [-12, 0, -8], "Head": [-14, 8, -15], **par("Shoulder", [14, 0, 7], [18, 0, -4]), **par("UpperArm", [44, 6, 12], [48, -4, 10]), **par("LowerArm", [12, 0, 0], [30, 0, 0]), **par("Hand", [8, 0, -4], [-10, 0, 6]),
        **garra("Right", (6, 16, 16, 12), 5), **garra("Left", (2, 24, 26, 18), 8, seed=1), **par("UpperLeg", [9, -8, 2], [3, 6, 5]), **par("LowerLeg", [20, 0, 0], [7, 0, 0]), **par("Foot", [7, 0, 0], [4, 0, 0])}, maos={"Right": lambda p: p("RightUpperArm") + V(.34, .18, -4.22), "Left": lambda p: p("LeftUpperArm") + V(-.52, .72, -3.86)}, pes={"Right": (.52, .42, .40), "Left": (-.40, -.34, .40)}, baixa=.24)
    # walk: contact of the right heel, arms dragging behind the body
    P["andar_a"] = dict(r={"LowerTorso": [8, -8, 4], "Spine1": [8, 4, -3], "Spine2": [12, 5, -3], "UpperTorso": [15, 6, 3], "Neck1": [6, -4, -6], "Neck2": [-12, -3, -5], "Head": [-18, -5, -11], **par("Shoulder", [12, 0, 5]), **par("UpperArm", [-12, 6, 21], [22, 0, 17]), **par("LowerArm", [18, 0, 0], [30, 0, 0]), **par("Hand", [22, 0, 0], [14, 0, 0]),
        **garra("Right", (18, 22, 18, 12)), **garra("Left", (12, 18, 16, 12), seed=1), **par("UpperLeg", [27, 0, 3], [-20, 0, 4]), **par("LowerLeg", [9, 0, 0], [30, 0, 0]), **par("Foot", [6, 0, 0], [-16, 0, 0]), **par("Toes", [4, 0, 0], [28, 0, 0]), "CoatBR": [14, 0, 0], "CoatBL": [8, 0, 0]})
    P["andar_b"] = dict(espelho=("andar_a"))
    # run: long stride, trunk thrown forward, one arm reaching
    P["correr_a"] = dict(r={"LowerTorso": [24, -12, 3], "Spine1": [11, 5, -2], "Spine2": [12, 7, -2], "UpperTorso": [10, 10, 2], "Neck1": [-8, -4, 0], "Neck2": [-20, -4, -3], "Head": [-24, -4, -8], **par("Shoulder", [-8, 0, -4], [30, 0, -8]), **par("UpperArm", [-46, 0, 14], [92, -10, 20]), **par("LowerArm", [38, 0, 0], [24, 0, 0]), **par("Hand", [10, 0, 0], [-22, 0, 0]),
        **garra("Right", (24, 34, 28, 18)), **garra("Left", (-6, 26, 34, 24), 7, seed=1), **par("UpperLeg", [74, 0, 2], [-28, 0, 2]), **par("LowerLeg", [62, 0, 0], [44, 0, 0]), **par("Foot", [4, 0, 0], [-34, 0, 0]), **par("Toes", [10, 0, 0], [30, 0, 0]), "CoatBR": [46, 0, 6], "CoatBL": [52, 0, -4], "CoatFR": [8, 0, 0], "CoatFL": [12, 0, 0]}, sobe=.35)
    P["correr_b"] = dict(espelho=("correr_a"))
    # peeking around a door jamb that stands at x = +0.95 (monster on the -x side, leaning out), fingers wrapped on the edge
    P["espiar"] = dict(r={"LowerTorso": [6, 0, 10], "Spine1": [6, 0, 12], "Spine2": [10, 0, 13], "UpperTorso": [10, 0, 10], "Neck1": [-4, 0, 10], "Neck2": [-10, 0, 10], "Head": [-12, 0, 16], **par("Shoulder", [20, 0, -6], [6, 0, 6]), **par("UpperArm", [62, 0, 10], [4, 0, 20]), **par("LowerArm", [58, 0, 0], [24, 0, 0]), **par("Hand", [6, 0, 0], [20, 0, 0]),
        **garra("Right", (38, 34, 22, 12), 5, 6, [6, 20, 14]), **garra("Left", (16, 22, 18, 12), seed=1), **par("UpperLeg", [24, 0, -10], [6, 0, 8]), **par("LowerLeg", [36, 0, 0], [12, 0, 0]), **par("Foot", [10, 0, 0], [4, 0, 0])}, pes={"Right": (.62, .10, .42), "Left": (-.75, -.15, .40)}, maos={"Right": lambda p: p("Head") + V(-.42, .28, -1.75)})
    # crawling: spider-like, elbows above the back, head hanging and looking up
    P["rastejar"] = dict(r={"HumanoidRootPart": [66, 0, 0], "LowerTorso": [4, 6, 5], "Spine1": [-6, 3, -5], "Spine2": [-6, 4, -5], "UpperTorso": [-4, 6, 4], "Neck1": [-14, 0, -4], "Neck2": [-26, 0, -6], "Head": [-30, 4, -22], **par("Shoulder", [16, 0, -12], [10, 0, -16]), **par("UpperArm", [78, 0, -30], [70, 0, -34]), **par("LowerArm", [52, 0, 0], [66, 0, 0]), **par("Hand", [-52, 0, 0], [-56, 0, 0]),
        **garra("Right", (4, 16, 20, 14), 9, 6, [-8, 10, 12]), **garra("Left", (2, 20, 22, 14), 9, 6, [-8, 10, 12], seed=1), **par("UpperLeg", [104, 0, -34], [82, 0, -30]), **par("LowerLeg", [118, 0, 0], [96, 0, 0]), **par("Foot", [10, 0, 0], [-10, 0, 0]), "CoatBR": [-6, 0, 0], "CoatBL": [-4, 0, 0], "CoatFR": [30, 0, 0], "CoatFL": [34, 0, 0]}, raiz=(0, 0, 2.35), pes={"Right": (1.05, -.35, .42), "Left": (-1.05, -1.15, .42)}, maos={"Right": (1.35, 3.10, .42), "Left": (-1.45, 2.10, .42)}, palma=("Right", "Left"))
    # attack: arms open above the prey, claws spread, face open
    P["atacar_a"] = dict(flor=.90, r={"LowerTorso": [-6, 0, 0], "Spine1": [-6, 0, 0], "Spine2": [-4, 0, 2], "UpperTorso": [-2, 4, 2], "Neck1": [16, 0, 0], "Neck2": [8, 0, 0], "Head": [6, 0, -8], **par("Shoulder", [-4, 0, -22], [-2, 0, -26]), **par("UpperArm", [30, -30, -74], [44, -34, -62]), **par("LowerArm", [52, 0, 0], [40, 0, 0]), **par("Hand", [16, 0, 0], [22, 0, 0]),
        **garra("Right", (-10, 34, 38, 26), 10, 6, [-14, 24, 26]), **garra("Left", (-8, 36, 36, 28), 10, 6, [-14, 24, 26], seed=1), **par("UpperLeg", [30, 0, -8], [-8, 0, -6]), **par("LowerLeg", [34, 0, 0], [22, 0, 0]), **par("Foot", [4, 0, 0], [-8, 0, 0])}, pes={"Right": (.62, .85, .40), "Left": (-.52, -.55, .40)}, baixa=.30)
    P["atacar_b"] = dict(flor=1.0, r={"LowerTorso": [26, 0, 0], "Spine1": [16, 0, 0], "Spine2": [18, 0, 0], "UpperTorso": [16, 0, 0], "Neck1": [-6, 0, 0], "Neck2": [-16, 0, 0], "Head": [-18, 0, 10], **par("Shoulder", [36, 0, -4], [34, 0, -8]), **par("UpperArm", [104, 0, -6], [84, 0, -2]), **par("LowerArm", [20, 0, 0], [38, 0, 0]), **par("Hand", [-8, 0, 0], [0, 0, 0]),
        **garra("Right", (20, 44, 42, 26), 5, 6, [20, 30, 26]), **garra("Left", (24, 40, 40, 28), 5, 6, [20, 30, 26], seed=1), **par("UpperLeg", [56, 0, -4], [-12, 0, -2]), **par("LowerLeg", [52, 0, 0], [30, 0, 0]), **par("Foot", [0, 0, 0], [-24, 0, 0]), **par("Toes", [0, 0, 0], [30, 0, 0]), "CoatBR": [36, 0, 0], "CoatBL": [32, 0, 0]})
    # photo poses: the sealed face looking down at the camera, and both hands held up to the light (back and palm)
    P["rosto_liso"] = dict(r={"Spine2": [10, 0, 0], "UpperTorso": [12, 0, 0], "Neck1": [14, 0, 4], "Neck2": [-10, 0, 5], "Head": [-6, 0, 15], **par("UpperArm", [30, 0, 14]), **par("LowerArm", [16, 0, 0]), **par("Hand", [14, 0, 0]), **garra("Right", (14, 18, 16, 10)), **garra("Left", (14, 18, 16, 10), seed=1)})
    P["maos"] = dict(r={"Spine2": [6, 0, 0], **par("UpperArm", [50, 0, 10], [40, 0, 10]), **par("LowerArm", [70, 0, 0], [40, 0, 0]), **garra("Right", (4, 14, 16, 14), 7, 7, [-6, 12, 14]), **garra("Left", (8, 24, 26, 18), 7, 7, [-4, 16, 18], seed=1)}, maos={"Right": (1.02, 1.75, 6.75), "Left": (-1.30, 2.30, 6.55)}, orienta={"RightHand": (V(-.06, .18, 1), V(-.30, -1, .25)), "LeftHand": (V(.34, .62, -.60), V(.10, .70, .72))}, pes={"Right": (.50, .10, .40), "Left": (-.50, -.10, .40)})
    # opened face: neck stretched towards the camera, the five petals fully open (flor = share of the open flower fitted by faceless_flor.py)
    P["rosto_aberto"] = dict(flor=1.0, r={"Spine2": [10, 0, 0], "UpperTorso": [12, 0, 0], "Neck1": [14, 0, 2], "Neck2": [-10, 0, 1], "Head": [-8, 0, 3], **par("UpperArm", [30, 0, 14]), **par("LowerArm", [16, 0, 0]), **par("Hand", [14, 0, 0]), **garra("Right", (14, 18, 16, 10)), **garra("Left", (14, 18, 16, 10), seed=1)})
    return P


def resolver(rig, p, pontos):
    """IK + floor contact -> name -> (r, t)."""
    q = {k: dict(r=list(v)) for k, v in p["r"].items()}; [q[k].update(t=t) for k, t in p.get("t", {}).items()]; q.setdefault("HumanoidRootPart", dict(r=[0, 0, 0])); i = rig.i; rp = q["HumanoidRootPart"]; rp["t"] = [0, 0, 0]
    if "raiz" in p: M = np.linalg.inv(rig.loc[0]) @ np.array([*p["raiz"], 1.0]); rp["t"] = M[:3].tolist()
    chao = "raiz" not in p and "pes" not in p
    if "pes" in p and "raiz" not in p: rp["t"] = (rig.loc[0][:3, :3].T @ V(0, 0, -p.get("baixa", .10))).tolist()
    sobra = {}; chaves = [l + "Foot" for l, _ in LADOS if l in p.get("pes", {})] + [l + "Hand" for l, _ in LADOS if l in p.get("palma", ())]; malha = dict(zip(("RightFoot", "LeftFoot", "RightHand", "LeftHand"), pontos))
    for volta in range(4 if chaves else 1):              # planted hands and feet look for the floor one by one
        for membro, juntas, fim in (("pes", ("UpperLeg", "LowerLeg"), "Foot"), ("maos", ("UpperArm", "LowerArm"), "Hand")):
            for lado, alvo in p.get(membro, {}).items():
                a, b = lado + juntas[0], lado + juntas[1]; q.setdefault(a, dict(r=[0, 0, 0])); q.setdefault(b, dict(r=[0, 0, 0])); x0 = np.array(p["r"].get(a, [0, 0, 0]) + p["r"].get(b, [20, 0, 0])[:1], float); alvo = np.array(alvo((rig.mundo(q), lambda n: rig.ult[i[n]][:3, 3])[1]) if callable(alvo) else alvo, float) + V(0, 0, sobra.get(lado + fim, 0)); e = lado + fim

                def erro(x): q[a]["r"] = x[:3].tolist(); q[b]["r"] = [x[3], 0, 0]; rig.mundo(q); return np.r_[(rig.ult[i[e]][:3, 3] - alvo) * 60, (x - x0) * np.array([.10, .16, .10, .06])]
                s = least_squares(erro, x0, bounds=([-170, -80, -170, 1], [170, 80, 170, 150])); erro(s.x); fim_ = np.linalg.norm(rig.ult[i[e]][:3, 3] - alvo)
                if volta == (3 if chaves else 0): print("   ik", e, "err %.3f" % fim_, np.round(s.x))
        vira = {l + "Hand": (V(.35 * s, 1, -.10), V(0, 0, -1)) for l, s in LADOS if l in p.get("palma", ())}; vira.update(p.get("orienta", {})); D = {}
        for b, (w, z) in vira.items(): y = np.asarray(w, float) / np.linalg.norm(w); x = np.cross(y, z); x /= np.linalg.norm(x); D[b] = np.column_stack([x, y, np.cross(x, y)])
        for l, s in LADOS:                               # sole flat = rest orientation turned around the vertical
            if l in p.get("pes", {}): g = np.radians(-s * p.get("abre", 9)); D[l + "Foot"] = np.array([[np.cos(g), -np.sin(g), 0], [np.sin(g), np.cos(g), 0], [0, 0, 1]]) @ rig.rep[i[l + "Foot"]][:3, :3]
        for b, M in D.items():
            local = lambda: (rig.ult[i[rig.pais[i[b]]]][:3, :3] @ rig.loc[i[b]][:3, :3]).T @ M
            if b.endswith("Hand"):                       # most of the twist belongs to the forearm, not to the wrist
                a = b.replace("Hand", "LowerArm"); L = local(); tw = np.degrees(np.arctan2(L[0, 2] - L[2, 0], L[0, 0] + L[2, 2])); q[a]["r"] = R.euler(R.giro(q[a]["r"]) @ R.giro([0, float(np.clip(.8 * tw, -100, 100)), 0])); rig.mundo(q)
            q[b] = dict(r=R.euler(local())); rig.mundo(q)
        Mx = rig.mundo(q)
        for k in chaves: v, wi, wv = malha[k]; sobra[k] = sobra.get(k, 0) - rig.pele(v, wi, wv, Mx)[:, 2].min()
    if chao or "raiz" in p or "pes" in p:
        Mx = rig.mundo(q); z = min(rig.pele(v, wi, wv, Mx)[:, 2].min() for v, wi, wv in pontos); dz = -z + p.get("sobe", 0); M = rig.loc[0][:3, :3].T @ V(0, 0, dz); rp["t"] = (np.array(rp["t"]) + M).tolist()
    return {k: (np.round(v["r"], 2).tolist(), np.round(v.get("t", [0, 0, 0]), 4).tolist()) for k, v in q.items()}


V = lambda *a: np.array(a, float)
LADOS = (("Right", 1), ("Left", -1))


def tudo(pasta):
    rig = R.Rig.ler(os.path.join(pasta, "rig.json")); z = np.load(os.path.join(pasta, "montagem.npz")); pts = [(z[n + "|v"].astype(float), z[n + "|wi"], z[n + "|wv"]) for n in ("pe", "pe_L", "mao", "mao_L")]; out = {}
    arq = os.path.join(pasta, "flor_aberta.json"); aberta = {b: q for b, q in json.load(open(arq)).items() if b in rig.i} if os.path.exists(arq) else {}      # before faceless_flor.py runs there are no petals yet
    for n, p in poses().items():
        print(n)
        if "flor" in p: p["r"].update({b: [x * p["flor"] for x in q["r"]] for b, q in aberta.items()}); p["t"] = {b: [x * p["flor"] for x in q["t"]] for b, q in aberta.items()}
        out[n] = espelho(out[p["espelho"]]) if "espelho" in p else resolver(rig, p, pts)
    d = {n: {k: dict(r=r, t=t) for k, (r, t) in p.items()} for n, p in out.items()}; json.dump(d, open(os.path.join(pasta, "poses.json"), "w")); return rig, d


if __name__ == "__main__": tudo(next(a[6:] for a in sys.argv if a.startswith("--out=")))
