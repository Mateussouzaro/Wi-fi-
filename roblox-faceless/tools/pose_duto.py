#!/usr/bin/env python3
"""pose_duto.py — as poses dele na ventilação (Story: FACELESS-SISTEMAS): parte do rastejo da arte e o achata até caber no vão livre de 4,5 x 4,5.
Grava src/ReplicatedStorage/Shared/PoseDuto.luau. Lê (sem mudar) assets/fonte/faceless_montagem: esqueleto, malha e poses-chave.
Uso: python3 tools/pose_duto.py     referencial da arte: x para a direita, y para a frente, z para cima; pés em z = 0"""
import json
import os
import sys

import numpy as np
from scipy.optimize import least_squares

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools/modelagem"))
import faceless_rig as R  # noqa: E402

DADOS = os.path.join(RAIZ, "assets/fonte/faceless_montagem")
SAIDA = os.path.join(RAIZ, "src/ReplicatedStorage/Shared/PoseDuto.luau")
MEIO, ALTO = 2.1, 4.3  # meia largura e altura que o corpo pode ocupar
SOBE = (20, 14)  # quanto o cotovelo e o joelho do membro que avança dobram a mais (Config.CORPO_MONSTRO.RASTEJO)
FASES = (np.pi * .25, np.pi * .5, np.pi * .75, np.pi)  # do passo que se conferem além da pose (o esqueleto é torto: o espelho não é igual)
TRONCO = ("HumanoidRootPart", "LowerTorso", "Spine1", "Spine2", "UpperTorso", "Neck1", "Neck2", "Head")
MEMBROS = ("Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")

rig = R.Rig.ler(os.path.join(DADOS, "rig.json"))
BASE = json.load(open(os.path.join(DADOS, "poses.json")))["rastejar"]
Z = np.load(os.path.join(DADOS, "montagem.npz"))
MALHA = [(Z[n + "|v"].astype(float), Z[n + "|wi"], Z[n + "|wv"]) for n in ("cabeca", "casaco", "calca", "mao", "mao_L", "pe", "pe_L", "tronco")]

# onde cada junta precisa ficar: (x, y, z, peso); None = livre
JUNTAS = {
    # rastejando: a mão direita à frente, a esquerda atrás; cotovelos junto do corpo, cabeça entre os ombros olhando para a frente
    "duto": dict(p={"RightHand": (1.1, 4.0, .85, 6), "LeftHand": (-1.15, 2.2, .85, 6), "RightLowerArm": (1.6, 2.6, 2.0, 3), "LeftLowerArm": (-1.6, .9, 2.3, 3), "RightLowerLeg": (.8, .75, .42, 5), "LeftLowerLeg": (-.8, 1.35, .42, 5),
                    "RightFoot": (.95, -1.25, .42, 5), "LeftFoot": (-.95, -.75, .42, 5), "Head": (0, 2.9, 2.75, 8), "UpperTorso": (0, 1.5, 2.45, 4), "LowerTorso": (0, -.1, 2.15, 4)}, olha=(.05, 1, -.12), anda=True),
    # o braço: ajoelhado do lado de fora, a cabeça e o braço direito lá dentro, a mão esquerda firme no chão da boca
    "braco": dict(p={"RightHand": (.55, 6.3, 1.7, 8), "LeftHand": (-1.35, 2.6, .85, 6), "RightLowerArm": (.95, 4.3, 2.2, 1), "LeftLowerArm": (-1.65, 1.5, 2.3, 2), "RightLowerLeg": (.8, .9, .42, 5), "LeftLowerLeg": (-.8, .9, .42, 5),
                     "RightFoot": (.95, -1.1, .42, 5), "LeftFoot": (-.95, -1.1, .42, 5), "Head": (-.35, 3.1, 2.55, 6), "UpperTorso": (-.1, 1.6, 2.35, 4), "LowerTorso": (0, -.1, 2.15, 4)}, olha=(.12, 1, -.05)),
}


def passo(q, fase):
    """A pose naquela fase do passo, como AnimMonstro.rastejar: mistura a pose com o espelho dela, a cabeça sem espelhar; o braço e o joelho que avançam dobram a mais."""
    def par(n):
        return n.replace("Right", "#").replace("Left", "Right").replace("#", "Left")
    w, onda = .8 * (1 - fase / np.pi) + .2 * (.5 + .5 * np.cos(fase)), np.sin(fase)
    m = {}
    for n in q:
        a, b = q[n], q[par(n)]
        r, t = np.array(a["r"], float), np.array(a["t"], float)
        if n not in ("Neck1", "Neck2", "Head"):
            r, t = w * r + (1 - w) * np.array(b["r"]) * [1, -1, -1], w * t + (1 - w) * np.array(b["t"]) * [-1, 1, 1]
        m[n] = dict(r=r, t=t)
    m["LeftLowerArm"]["r"][0] += onda * SOBE[0]
    m["LeftLowerLeg"]["r"][0] += onda * SOBE[1]
    return m


def corpo(q):
    M = rig.mundo(q)
    return np.concatenate([rig.pele(v, wi, wv, M) for v, wi, wv in MALHA])


def resolver(alvo):
    q = {k: dict(r=list(v["r"]), t=list(v["t"])) for k, v in BASE.items()}
    juntas = [n for n in TRONCO] + [l + m for l in ("Right", "Left") for m in MEMBROS]
    x0 = np.array([a for n in juntas for a in q[n]["r"]] + q["HumanoidRootPart"]["t"])
    eixos = np.array([[.05, .12, .10] if n in TRONCO else [.03, .05, .03] for n in juntas]).ravel()
    olha = R.unit(np.array(alvo["olha"], float))
    amostra = [(v[::9], wi[::9], wv[::9]) for v, wi, wv in MALHA]

    def por(x):
        for k, n in enumerate(juntas):
            q[n]["r"] = x[k * 3:k * 3 + 3].tolist()
        q["HumanoidRootPart"]["t"] = x[-3:].tolist()
        return rig.mundo(q)

    def passa(M):  # o que sai da chapa, a pele que mais sai primeiro
        v = np.concatenate([rig.pele(*a, M) for a in amostra])
        return [np.sort(np.maximum(f, 0))[-60:] * 7 for f in (np.abs(v[:, 0]) - MEIO, v[:, 2] - ALTO, -v[:, 2] - .02)]

    def erro(x):
        M = por(x)
        e = [(rig.ult[rig.i[n]][:3, 3] - np.array(v[:3])) * v[3] for n, v in alvo["p"].items()]
        e.append((rig.ult[rig.i["Head"]][:3, 2] - olha) * 6)
        e += passa(M)
        if alvo.get("anda"):
            for fase in FASES:
                e += passa(rig.mundo(passo(q, fase)))[:2]
        e.append((x - x0)[:-3] * eixos)
        return np.concatenate(e)

    s = least_squares(erro, x0, max_nfev=60)
    por(s.x)
    return q


def main():
    linhas = ["-- GERADO por tools/pose_duto.py: não edite. As poses dele na ventilação, no formato de Shared/RigMonstro (rx, ry, rz em graus, tx, ty, tz).", "local P = {}"]
    for nome, alvo in JUNTAS.items():
        q = resolver(alvo)
        v = corpo(q)
        print("%-6s x %.2f..%.2f  frente %.2f..%.2f  altura %.2f..%.2f" % (nome, v[:, 0].min(), v[:, 0].max(), v[:, 1].min(), v[:, 1].max(), v[:, 2].min(), v[:, 2].max()))
        if alvo.get("anda"):
            for fase in np.linspace(0, np.pi, 9):
                v = corpo(passo(q, fase))
                print("   fase %.2f: x %.2f..%.2f  altura %.2f..%.2f" % (fase, v[:, 0].min(), v[:, 0].max(), v[:, 2].min(), v[:, 2].max()))
            corpo(q)
        for n in alvo["p"]:
            print("   %-14s %s" % (n, np.round(rig.ult[rig.i[n]][:3, 3], 2)))
        print("   rosto olha para", np.round(rig.ult[rig.i["Head"]][:3, 2], 2))
        itens = []
        for n in rig.nomes:
            if n in q and any(abs(a) > 1e-3 for a in q[n]["r"] + q[n]["t"]):
                itens.append("%s = { %s }" % (n, ", ".join("%g" % round(a, 2 if k < 3 else 4) for k, a in enumerate(q[n]["r"] + q[n]["t"]))))
        linhas.append("P.%s = { %s }" % (nome, ", ".join(itens)))
        if os.environ.get("POSE_DIR"):  # para fotografar a pose no Blender
            json.dump(q, open(os.path.join(os.environ["POSE_DIR"], "pose_%s.json" % nome), "w"))
    linhas.append("return P")
    open(SAIDA, "w").write("\n".join(linhas) + "\n")


if __name__ == "__main__":
    main()
