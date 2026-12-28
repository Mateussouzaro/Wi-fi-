"""foto.py — fotografa o mapa montado (Blender): só carrega o que está perto da câmera.
blender -b --python tools/mapa/foto.py -- saida.png --cam u,v,z --alvo u,v,z [--raio 260] [--lente 24] [--tam 1100x500] [--ceu tarde] [--sem Telha] [--onibus u,v,rumo] [--luzes 1]"""
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../modelagem")]
a = sys.argv[sys.argv.index("--") + 1:]
sys.argv = [sys.argv[0], "--", "x"]
import previa as V  # noqa: E402
import kit_base as K  # noqa: E402
import regiao1 as M1  # noqa: E402

op = lambda n, d: a[a.index(n) + 1] if n in a else d
v3 = lambda t: tuple(map(float, t.split(",")))


class Pontos(dict):
    """Pontos de cada peça, lidos do próprio modelador."""
    def get(s, k, d=None):
        if k not in s:
            r = {}
            for n, c, g in K.constroi(k).pts:
                r.setdefault(n, []).append((*c, g))
            s[k] = r
        return s[k]


w, h = map(int, op("--tam", "1100x500").split("x"))
V.inicia(w, h, int(op("--am", 12)), op("--ceu", "tarde"), float(op("--expo", .6)))
cam, alvo, raio = v3(op("--cam", "0,-60,14")), v3(op("--alvo", "0,60,8")), float(op("--raio", 240))
M, A, B = M1.monta(Pontos())
sem = tuple(op("--sem", "").split(","))
r = random.Random(int(op("--semente", 3)))
d = [alvo[0] - cam[0], alvo[1] - cam[1]]
n = max(1e-6, (d[0] ** 2 + d[1] ** 2) ** .5)


def visivel(u, v, folga):
    x, y = u - cam[0], v - cam[1]
    return x * x + y * y < (raio + folga) ** 2 and (x * d[0] + y * d[1]) / n > -folga


FORA = tuple(op("--fora", "").split(","))
for q in M.P:
    f = 340 if q["k"].startswith(("morro", "mercado")) else 120
    if q["k"] not in FORA and visivel(q["u"], q["v"], f + (500 if q["k"].startswith("morro") else 0)):
        V.poe(q["k"], q["u"], q["v"], q["z"], q["g"], sem)
for q in M.lotes:
    k = r.choice(M1.LOTES[q["w"]])
    if visivel(q["u"], q["v"], 60):
        V.poe(k, q["u"], q["v"], .5, q["g"])
if "--onibus" in a:
    import math
    u, v, g = v3(op("--onibus", ""))
    for k in ("onibus_casco", "onibus_dentro", "onibus_bancos", "onibus_cabine", "onibus_cozinha", "onibus_bancada", "onibus_enfermaria", "onibus_estoque"):
        V.poe(k, u, v, 0, -g)
    for x in (5.75, -5.75):
        for y in (12.6, -11.4):
            i, j = M1.gira(x, y, -g)
            V.poe("onibus_roda", u + i, v + j, 1.75, -g + (0 if x > 0 else 180))
if op("--luzes", "0") == "1":
    for t in M.pontos:
        if "Lampada" in t["n"] and visivel(t["u"], t["v"], 0):
            V.luz("POINT", (t["u"], t["v"], t["z"]), 900, (1, .95, .86))
V.chao("terra", 5000)
V.camera(cam, alvo, float(op("--lente", 24)))
V.S.render.filepath = os.path.abspath(a[0])
V.bpy.ops.render.render(write_still=True)
