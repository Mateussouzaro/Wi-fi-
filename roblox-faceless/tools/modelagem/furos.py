"""furos.py — procura buracos no hotel montado: de cada lugar onde se fica em pé, lança raios em todas as direções.

blender -b -t 1 --python tools/modelagem/furos.py -- d.txt livres.txt saida.json [--raios 900] [--parte 1/2] [--so sala,sala]
Como no Roblox, a face de trás de uma malha não aparece (o raio passa); raio que sai para o vazio = buraco que o jogador vê.
livres.txt: linhas "O sala x y z" de tests/dump_pecas.lua. Story: FACELESS-KIT
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import foto_lugar as F
import kit_previa as V


def esfera(n):
    g = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        z = 1 - 2 * (i + .5) / n
        r = math.sqrt(1 - z * z)
        yield Vector((r * math.cos(g * i), r * math.sin(g * i), z))


def escapa(S, dg, p, v):
    """None = bateu em alguma coisa visível; senão o último ponto em que passou por uma face de trás (ou None, None)."""
    o, ult = p.copy(), None
    for _ in range(24):
        ok, loc, nor, _, ob, _ = S.ray_cast(dg, o, v)
        if not ok:
            return True, ult
        if nor.dot(v) < 0 or ob.name.startswith("bloco"):
            return False, None
        ult = (loc.copy(), ob.name)
        o = loc + v * .004
    return False, None


ESCADAS = ("escada_servico", "emerg_alta", "emerg_baixa")


def degrau(S, dg, x, y, z):
    """Altura do primeiro piso visível de cima para baixo."""
    o = F.bl((x, y, z))
    for _ in range(12):
        ok, loc, nor, *_ = S.ray_cast(dg, o, Vector((0, 0, -1)))
        if not ok:
            return None
        if nor.z > .5:
            return loc.z
        o = loc - Vector((0, 0, .004))
    return None


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    op = lambda n, d: a[a.index(n) + 1] if n in a else d
    d = F.le(a[0])
    livres = {}
    for ln in open(a[1]):
        f = ln.rstrip("\n").split("\t")
        if f[0] == "O":
            livres.setdefault(f[1], []).append(tuple(map(float, f[2:5])))
    F.cena(a[0], d, True)
    for o in bpy.data.objects:
        o.hide_viewport = o.name.startswith("marca:")  # a marca não tapa buraco
    dg = bpy.context.evaluated_depsgraph_get()
    S, raios = V.S, list(esfera(int(op("--raios", 900))))
    i, n = map(int, op("--parte", "1/1").split("/"))
    amb = {x[0]: list(map(float, x[1:7])) for x in d["A"]}
    random.seed(7)
    saida = {}
    so = op("--so", "")
    for sala in [r for r in sorted(amb) if not so or r in so.split(",")][i - 1::n]:
        x0, z0, x1, z1, y, alt = amb[sala]
        pts = livres.get(sala, [])
        if sala in ESCADAS:  # nas escadas fica-se em cima do degrau, não no chão da caixa
            pts = [(px, py, pz) for px, py, pz in ((q[0], degrau(S, dg, q[0], y + alt - 1.5, q[2]), q[2]) for q in pts) if py is not None]
        pts = random.sample(pts, min(len(pts), 9)) or [((x0 + x1) / 2, y, (z0 + z1) / 2)]
        furos, tot = [], 0
        for px, py, pz in pts:
            for h in (2.2, 5.0):
                P = F.bl((px, py + h, pz))
                for v in raios:
                    tot += 1
                    fora, ult = escapa(S, dg, P, v)
                    if fora:
                        # onde o raio cruza a caixa da sala (coordenadas do Roblox)
                        w = Vector((v.x, v.z, -v.y))
                        o = (px, py + h, pz)
                        t = min(((lim[1 if w[k] > 0 else 0] - o[k]) / w[k]) for k, lim in ((0, (x0, x1)), (1, (y, y + alt)), (2, (z0, z1))) if abs(w[k]) > 1e-6)
                        c = [o[k] + w[k] * t for k in range(3)]
                        furos.append((*[round(q, 1) for q in c], ult[1] if ult else "-"))
        g = {}
        for x, yy, z, ob in furos:
            k = (round(x / 5) * 5, round(yy / 4) * 4, round(z / 5) * 5)
            g.setdefault(k, []).append(ob)
        saida[sala] = {"pct": round(100 * len(furos) / tot, 3), "pontos": len(pts), "grupos": sorted(([*k, len(q), max(set(q), key=q.count)] for k, q in g.items()), key=lambda q: -q[3])[:8]}
        print("FURO", sala, saida[sala]["pct"], "%", saida[sala]["grupos"][:5], flush=True)
    json.dump(saida, open(a[2], "w"), indent=1)
