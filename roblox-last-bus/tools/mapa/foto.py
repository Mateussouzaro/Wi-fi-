"""foto.py — fotografa o mapa montado (Blender): só carrega o que está perto da câmera.
blender -b --python tools/mapa/foto.py -- saida.png --cam u,v,z --alvo u,v,z [--raio 260] [--lente 24] [--tam 1100x500] [--ceu tarde] [--sem Telha] [--onibus u,v,rumo] [--luzes 1] [--chao terra|capim] [--destino longa]
--terminal 1: o mapa do lobby, com cam e alvo nas coordenadas do modelo (x, y, z) e um ônibus em cada plataforma"""
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../modelagem")]
a = sys.argv[sys.argv.index("--") + 1:]
sys.argv = [sys.argv[0], "--", "x"]
import previa as V  # noqa: E402
import kit_base as K  # noqa: E402
import base as M1  # noqa: E402
import gerar  # noqa: E402
import terminal  # noqa: E402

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
TERM = op("--terminal", "0") == "1"
gerar.le_kit = Pontos                                        # pontos do modelador, não do último envio
if TERM:
    PARTES = [terminal.monta(Pontos())]
    cam, alvo = ((*M1.gira(q[0], q[1], terminal.GIRO), q[2]) for q in (cam, alvo))
else:
    PARTES = [r[2] for r in gerar.regioes()]
sem = tuple(op("--sem", "").split(","))
r = random.Random(int(op("--semente", 3)))
d = [alvo[0] - cam[0], alvo[1] - cam[1]]
n = max(1e-6, (d[0] ** 2 + d[1] ** 2) ** .5)


def visivel(u, v, folga):
    x, y = u - cam[0], v - cam[1]
    return x * x + y * y < (raio + folga) ** 2 and (x * d[0] + y * d[1]) / n > -folga


FORA = tuple(op("--fora", "").split(","))
DESTINO = op("--destino", "longa")
for q in (q for M in PARTES for q in M.P if q["so"] in ("", DESTINO)):
    f = 340 if q["k"].startswith(("morro", "mercado")) else 120
    if q["k"] not in FORA and visivel(q["u"], q["v"], f + (500 if q["k"].startswith("morro") else 0)):
        V.poe(q["k"], q["u"], q["v"], q["z"], q["g"], sem)
for M, q in ((M, q) for M in PARTES for q in M.lotes):
    k = (random.Random(q["b"] * 31 + int(op("--semente", 3))) if q.get("b") else r).choice(getattr(M, "LOTES", M1.LOTES)[q["w"]])
    if visivel(q["u"], q["v"], 60):
        V.poe(k, q["u"], q["v"], getattr(M, "ALTURA_LOTE", .5), q["g"])
OND = [v3(op("--onibus", ""))] if "--onibus" in a else []
if TERM:                                                     # de frente para o saguão: a frente da peça olha para -y
    OND = [(*M1.gira(terminal.baia_x(k), 27.2, terminal.GIRO), -(180 + terminal.GIRO)) for k in range(1, 9)]
for u, v, g in OND:
    for k in ("onibus_casco", "onibus_dentro", "onibus_bancos", "onibus_cabine", "onibus_cozinha", "onibus_bancada", "onibus_enfermaria", "onibus_estoque"):
        V.poe(k, u, v, 0, -g)
    for x in (5.75, -5.75):
        for y in (12.6, -11.4):
            i, j = M1.gira(x, y, -g)
            V.poe("onibus_roda", u + i, v + j, 1.75, -g + (0 if x > 0 else 180))
if op("--luzes", "0") == "1":
    for t in (t for M in PARTES for t in M.pontos):
        if "Lampada" in t["n"] and visivel(t["u"], t["v"], 0):
            V.luz("POINT", (t["u"], t["v"], t["z"]), 900, (1, .95, .86))
V.chao(op("--chao", "terra"), 5000)
V.camera(cam, alvo, float(op("--lente", 24)))
V.S.render.filepath = os.path.abspath(a[0])
V.bpy.ops.render.render(write_still=True)
