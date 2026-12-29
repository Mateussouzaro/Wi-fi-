"""encaixe.py — confere a arrumação do hotel montado: peça que flutua, que atravessa parede e que entra em outra.

blender -b -t 1 --python tools/modelagem/encaixe.py -- d.txt saida.json      (d.txt de foto_lugar.lua; usa o mesmo cache)
Só observa: lista peça, sala, posição do Roblox e a medida em studs. Story: FACELESS-KIT
"""
import json
import os
import re
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import foto_lugar as F
import kit_base as K
import kit_previa as V

ESTRUTURA = re.compile(r"^(piso|parede|teto|forro|rodape|friso|moldura|porta_|escada|corrimao|guarda|mezanino|coluna|janela|viga|arco|portao|grade_elev|elevador_(cabine|porta|frente)|barrado|sanca|batente)")


def malha(chave, revest, tinta, M, falta):
    vs, fs, n = [], [], 0
    for p, m, me in F.pecas(chave, revest, tinta):
        if p in falta or m == "luz":
            continue
        c = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", c)
        vs.append(c.reshape(-1, 3))
        fs += [[i + n for i in q.vertices] for q in me.polygons]
        n += len(me.vertices)
    if not vs:
        return None
    v = np.concatenate(vs)
    R = np.array(M)
    return v @ R[:3, :3].T + R[:3, 3], fs


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    d = F.le(a[0])
    F.cena(a[0], d, True)
    S = V.S
    for o in bpy.data.objects:
        o.hide_viewport = True
    bpy.data.meshes, V.MALHAS.clear()
    V.material = lambda *k, **q: bpy.data.materials.get("x") or bpy.data.materials.new("x")
    itens, estr_v, estr_f, n = [], [], [], 0
    for chave, revest, esc, mt, falta, tinta, sala, nome, *_ in d["K"]:
        M = F.matriz(mt) @ F.Matrix.Scale(float(esc), 4)
        r = malha(chave, revest, tinta, M, falta.split(","))
        if r is None:
            continue
        v, f = r
        if ESTRUTURA.match(chave):
            estr_v.append(v)
            estr_f += [[i + n for i in q] for q in f]
            n += len(v)
        else:
            itens.append((chave, sala, M, v, f))
    for forma, tam, mt, *resto in d["P"]:
        me = F.bloco(forma, tam, "cimento", "FFFFFF")
        M = np.array(F.matriz(mt))
        c = np.array([q.co for q in me.vertices])
        estr_v.append(c @ M[:3, :3].T + M[:3, 3])
        estr_f += [[i + n for i in q.vertices] for q in me.polygons]
        n += len(c)
    ev = np.concatenate(estr_v)
    casa = BVHTree.FromPolygons([tuple(p) for p in ev], estr_f)
    arv = [BVHTree.FromPolygons([tuple(p) for p in v], f) for *_, v, f in itens]
    lo, hi = np.array([v.min(0) for *_, v, f in itens]), np.array([v.max(0) for *_, v, f in itens])
    fl, par, ent = [], [], []
    rb = lambda p: [round(float(p[0]), 1), round(float(p[2]), 1), round(-float(p[1]), 1)]
    for i, (chave, sala, M, v, f) in enumerate(itens):
        perto = [j for j in range(len(itens)) if j != i and (lo[j] < hi[i] + .4).all() and (hi[j] > lo[i] - .4).all()]
        # apoio: distância mínima dos pontos da peça à casa ou a outra peça
        am = v if len(v) < 700 else v[np.random.default_rng(1).choice(len(v), 700, replace=False)]
        ext = np.concatenate([am, v[np.argsort(v[:, 2])[:40]], v[np.argsort(-v[:, 2])[:20]]])
        dist = 9.0
        for p in ext:
            q = Vector(p)
            for t in [casa] + [arv[j] for j in perto]:
                r = t.find_nearest(q, min(dist, 3))
                if r[0] is not None and r[3] < dist:
                    dist = r[3]
            if dist < .03:
                break
        if dist > .06:
            # quanto descer até encostar no que está embaixo (None = nada embaixo: é peça de parede ou de teto)
            pes = v[v[:, 2] < lo[i][2] + .04]
            ds = [r[3] for q in pes[:: max(1, len(pes) // 60)] for t in [casa] + [arv[j] for j in perto] for r in [t.ray_cast(Vector(q) + Vector((0, 0, .02)), Vector((0, 0, -1)), 2)] if r[0] is not None]
            fl.append((round(dist, 2), chave, sala, rb(v.mean(0)), "descer", round(min(ds) - .02, 2) if ds else None))
        # encolhe 6% e procura cruzamento de superfície
        c = (lo[i] + hi[i]) / 2
        w = c + (v - c) * np.minimum(.94, 1 - .16 / np.maximum(hi[i] - lo[i], .2))
        t = BVHTree.FromPolygons([tuple(p) for p in w], f)
        x = t.overlap(casa)
        if x:
            par.append((len(x), chave, sala, rb(c)))
        for j in perto:
            if j > i:
                x = t.overlap(arv[j])
                if len(x) > 3:
                    ent.append((len(x), chave, itens[j][0], sala, rb(c)))
    # pontos de item: altura real do que há embaixo (centro e quatro lados a 0,3 stud)
    moveis = [(arv[j], itens[j][0]) for j in range(len(itens)) if itens[j][1] != "-"]
    for lista, k, x, y, z in d["I"]:
        q, h = F.bl((float(x), float(y) + 1.4, float(z))), []
        for ox, oy in ((0, 0), (.3, 0), (-.3, 0), (0, .3), (0, -.3)):
            m = (-9e9, "")
            for t, nome in [(casa, "casa")] + moveis:
                hit = t.ray_cast(q + Vector((ox, oy, 0)), Vector((0, 0, -1)), 9)
                if hit[0] is not None and hit[0].z > m[0]:
                    m = (hit[0].z, nome)
            h.append(m)
        alt = [m[0] for m in h]
        ruim = max(alt) - min(alt) > .08
        if ruim or abs(h[0][0] - float(y)) > .03:
            print("APOIO", lista, k, "y", round(float(y), 2), "-> superfície", round(h[0][0], 2), h[0][1], "| somar dy", round(h[0][0] - float(y), 2), "| em volta " + str([(round(a, 2), n) for a, n in h[1:]]) if ruim else "")
    r = dict(flutua=sorted(fl, reverse=True), parede=sorted(par, reverse=True), entra=sorted(ent, reverse=True))
    json.dump(r, open(a[1], "w"), indent=0)
    print("ENCAIXE", len(itens), "peças;", {k: len(x) for k, x in r.items()})
    for k, x in r.items():
        for q in x[:45]:
            print("ENC", k, *q)
