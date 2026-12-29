#!/usr/bin/env python3
"""confere.py — olha o mapa inteiro de cima, sem Blender: o que tem corpo em cima da pista, lotes por cima de lotes e uma planta em PNG.
uso: python3 tools/mapa/confere.py [regiao] [planta.png]       Só observa; quem decide se um obstáculo é de propósito é quem lê. Story: LASTBUS-ROCA"""
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../modelagem")]
import kit_base as K  # noqa: E402
for m in sorted(f[:-3] for f in os.listdir(os.path.join(AQUI, "../modelagem")) if f.startswith("lb_") and f.endswith(".py")):
    __import__(m)
from base import *  # noqa: E402,F403
import gerar  # noqa: E402

FEITAS = {}


def feita(k):
    if k not in FEITAS:
        FEITAS[k] = K.constroi(k)
    return FEITAS[k]


class Pontos(dict):
    def get(s, k, d=None):
        if k not in s:
            r = {}
            for n, c, g in feita(k).pts:
                r.setdefault(n, []).append((*c, g))
            s[k] = r
        return s[k]


def cantos(c, t, g, u, v, giro):
    """Os quatro cantos, na planta, de uma colisão da peça posta em (u, v, giro)."""
    r = []
    for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        x, y = gira(a * t[0] / 2, b * t[1] / 2, g)
        x, y = gira(c[0] + x, c[1] + y, giro)
        r.append((u + x, v + y))
    return r


def np_linha(L):
    """Frações de 0 a 1 a cada 6 studs."""
    n = max(1, int(L / 6))
    return [k / n for k in range(n)]


def lateral(P, E):
    """Menor distância entre um polígono pequeno e o eixo da rota (pontos a cada 5)."""
    return min(math.hypot(x - a, y - b) for x, y in P for a, b in E)


if __name__ == "__main__":
    gerar.le_kit = Pontos
    qual = int(sys.argv[1]) if len(sys.argv) > 1 else 2
    _, _, M, A, B = next(r for r in gerar.regioes() if r[0] == qual)
    EIXO = {n: [(u, v) for _, u, v, _ in pontos_da_rota([dict(q) for q in Q], 5.0)] for n, Q in (("A", A), ("B", B))}
    for n, Q in (("A", A), ("B", B)):                         # retas também de 5 em 5
        P = []
        for q in Q:
            m = max(1, round(q["L"] / 5))
            for k in range(m):
                t = q["L"] * k / m
                x, y, h = (q.get("c", 0) * R * (1 - math.cos(t / R)), R * math.sin(t / R), 0) if q["t"] == "arco" else (0, t, 0)
                b = math.radians(q["h"])
                P.append((q["u"] + x * math.cos(b) + y * math.sin(b), q["v"] - x * math.sin(b) + y * math.cos(b)))
        EIXO[n] = P
    r = random.Random(3)
    S = [(q["k"], q["u"], q["v"], q["z"], q["g"], q["so"]) for q in M.P] + [(max(getattr(M, "LOTES", LOTES)[q["w"]], key=lambda k: len(feita(k).cols)), q["u"], q["v"], 0, q["g"], "") for q in M.lotes]
    na_pista, corpos = {}, []
    for k, u, v, z, g, so in S:
        for c, t, gg, tipo in feita(k).cols:
            if tipo == "chao" or c[2] + t[2] / 2 + z < .8 or c[2] - t[2] / 2 + z > 11:
                continue
            P = cantos(c, t, gg, u, v, g)
            corpos.append((k, P))
            for n, E in EIXO.items():
                perto = [e for e in E if abs(e[1] - v) < 420]
                if not perto:
                    continue
                # pontos da borda, não só os cantos: um muro comprido atravessado tem os cantos longe
                Q = [(P[i][0] + (P[(i + 1) % 4][0] - P[i][0]) * f, P[i][1] + (P[(i + 1) % 4][1] - P[i][1]) * f) for i in range(4) for f in np_linha(math.dist(P[i], P[(i + 1) % 4]))]
                d = lateral(Q, perto)
                if d < MEIA - .5:
                    x = na_pista.setdefault((k, round(u), round(v), so), [99, n])
                    if d < x[0]:
                        x[0] = round(d, 1)
                    x[1] = n if n in x[1] else x[1] + n
    print(f"região {qual}: {len(M.P)} peças, {len(M.lotes)} lotes; {len(corpos)} corpos; em cima da pista:")
    for (k, u, v, so), (d, n) in sorted(na_pista.items(), key=lambda q: q[0][2]):
        print(f"  {k:22s} u {u:5d} v {v:6d} rota {n:3s} a {d} do eixo {so}")
    if len(sys.argv) > 2:
        from PIL import Image, ImageDraw
        us, vs = [q[1] for q in S if abs(q[1]) < 520], [q[2] for q in S]
        e = .55
        W, H = int((max(vs) - min(vs) + 100) * e), int(1040 * e)
        im = Image.new("RGB", (W, H), "#C9C79A")
        d = ImageDraw.Draw(im)
        px = lambda u, v: ((v - min(vs) + 50) * e, (u + 520) * e)
        for n, E in EIXO.items():
            d.line([px(*p) for p in E], fill="#55534F", width=int(57 * e))
        for k, u, v, z, g, so in S:
            if k.startswith(("campo", "pasto", "acude", "eucaliptal", "casa", "venda", "capela")):
                d.polygon([px(*[a + b for a, b in zip((u, v), gira(x, y, g))]) for x, y in ((-24.5, -1), (24.5, -1), (24.5, -61), (-24.5, -61))], outline="#7A6B3A", fill={"cana": "#7E9A4A", "milh": "#A8A24A", "gira": "#D9B23A", "deit": "#8C6B4A"}.get(k[6:10], {"acud": "#5E8296", "euca": "#4E6B40"}.get(k[:4], "#B7BF7E")))
        for k, P in corpos:
            d.polygon([px(*p) for p in P], fill="#B03A2E" if not k.startswith(("beira", "rur_", "cerca")) else "#5A4632")
        im.save(sys.argv[2])
