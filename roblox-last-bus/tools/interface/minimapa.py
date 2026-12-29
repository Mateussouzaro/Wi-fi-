#!/usr/bin/env python3
"""minimapa.py — desenha o mapa de cima (estilo GPS) com os MESMOS dados do jogo (tools/mapa + kit.json): frente da estrada para cima.
Ladrilhos de 512 x 1024 em fila, dois por imagem de 1024x1024 (assim o Roblox não reduz): minimapa.png, minimapa2.png, minimapa3.png...
uso: python3 tools/interface/minimapa.py -> assets/interface/minimapa*.png + minimapa.json (escala)      Story: LASTBUS-INTERFACE"""
import json, math, os, sys

from PIL import Image, ImageDraw

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
sys.path.insert(0, os.path.join(RAIZ, "tools/mapa"))
import base as R1  # noqa: E402
import gerar  # noqa: E402

V0, U0 = -420.0, -564.0  # studs: X do Roblox (frente) e Z (direita)
K = 2048 / 4512  # px por stud na imagem final
S = 3  # desenha 3x maior e reduz
CHAO, TERRENO, CALCADA, PISTA, FAIXA = (30, 54, 51), (41, 70, 64), (84, 104, 100), (150, 162, 160), (240, 206, 96)
PREDIO, BORDA, PISO, PATIO = (66, 97, 92), (98, 134, 127), (118, 138, 132), (76, 94, 90)
ESPECIAL = {"posto": (224, 169, 44), "mercado": (229, 112, 42), "oficina": (77, 163, 217), "rodoviaria": (58, 160, 160), "abrigo": (88, 196, 138)}


def main():
    kit = json.load(open(os.path.join(RAIZ, "assets/modelos/kit.json")))
    R = gerar.regioes()
    P_, lotes = [q for r in R for q in r[2].P], [q for r in R for q in r[2].lotes]
    quantos = math.ceil((R[-1][3].v - V0) * K / 1024 - .12)  # uma sobra pequena no fim (o túnel do km 10) não vale mais um ladrilho
    quantos += quantos % 2
    V1 = V0 + quantos * 1024 / K
    W, H = int(512 * S), int(quantos * 1024 * S)
    im = Image.new("RGB", (W, H), CHAO)
    d = ImageDraw.Draw(im)
    P = lambda u, v: ((u - U0) * K * S, (V1 - v) * K * S)

    def caixa(q, x0, x1, y0, y1, **k):  # em coordenadas da peça
        pts = []
        for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
            a, b = R1.gira(x, y, q["g"])
            pts.append(P(q["u"] + a, q["v"] + b))
        d.polygon(pts, **k)

    eixo = lambda Q: [P(u, v) for _, u, v, _ in R1.pontos_da_rota(Q)]
    trilhas = [eixo([q for r in R for q in r[lado]]) for lado in (3, 4)]
    volta = P(0, V1), P(0, V0)

    def rio(larg, cor):
        for t in trilhas:
            d.line([volta[1]] + t + [volta[0]], fill=cor, width=max(1, int(larg * K * S)))
            r = larg * K * S / 2
            for x, y in t:
                d.ellipse([x - r, y - r, x + r, y + r], fill=cor)
    rio(330, TERRENO)
    for q in P_:
        if q["k"] == "rua_cruz":
            caixa(q, -118, 118, 22, 78, fill=CALCADA)
    rio(80, CALCADA)
    for q in P_:
        if q["k"] == "rua_cruz":
            caixa(q, -118, 118, 32, 68, fill=PISTA)
    rio(56, PISTA)
    for t in trilhas:
        d.line(t, fill=FAIXA, width=max(1, int(2.4 * K * S)))
    for q in P_:  # pátios dos lugares
        fundo = {"posto": 100, "mercado": 213, "rodoviaria": 93}.get(q["k"])
        if fundo:
            caixa(q, -100, 100, -fundo, 12, fill=PATIO)
    # construções sorteadas (o tamanho é sempre o do lote)
    for q in lotes:
        caixa(q, -q["w"] / 2 + .8, q["w"] / 2 - .8, -35, -1, fill=PREDIO, outline=BORDA)
    for q in P_:
        k = q["k"]
        if k in ESPECIAL:
            for c in kit[k].get("cols", []):
                (x, y, z), (sx, sy, sz), g, tipo = c["p"], c["t"], c["g"], c["k"]
                a, b = R1.gira(x, -z, q["g"])
                n = dict(u=q["u"] + a, v=q["v"] + b, g=q["g"] + g)
                if tipo == "chao":
                    if sx > 8 and sz > 8 and y < 4:
                        caixa(n, -sx / 2, sx / 2, -sz / 2, sz / 2, fill=PISO)
            for c in kit[k].get("cols", []):
                (x, y, z), (sx, sy, sz), g, tipo = c["p"], c["t"], c["g"], c["k"]
                a, b = R1.gira(x, -z, q["g"])
                n = dict(u=q["u"] + a, v=q["v"] + b, g=q["g"] + g)
                if tipo != "chao" and y - sy / 2 < 5 and y + sy / 2 > 3:
                    f = 1.4  # paredes finas somem na escala: engrossa
                    caixa(n, -sx / 2 - f, sx / 2 + f, -sz / 2 - f, sz / 2 + f, fill=ESPECIAL[k])
        elif k in ("arvore_a", "arvore_b", "ipe", "moita_a", "moita_b"):
            x, y = P(q["u"], q["v"])
            r = (9 if k.startswith("arvore") or k == "ipe" else 4) * K * S * .8
            d.ellipse([x - r, y - r, x + r, y + r], fill=(47, 92, 62) if k != "ipe" else (150, 128, 50))
        elif k in ("caminhao", "arvore_caida"):
            caixa(q, -5, 5, -15, 15, fill=(196, 74, 56))
    im = im.resize((512, quantos * 1024), Image.LANCZOS)
    for k in range(0, quantos, 2):
        o = Image.new("RGB", (1024, 1024))
        for c in (0, 1):
            topo = (quantos - 1 - k - c) * 1024
            o.paste(im.crop((0, topo, 512, topo + 1024)), (c * 512, 0))
        o.save(os.path.join(RAIZ, f"assets/interface/minimapa{k // 2 + 1 if k else ''}.png"))
    json.dump({"escala": round(K, 6), "x0": V0, "z0": U0, "largura": 512, "altura": 1024, "n": quantos}, open(os.path.join(RAIZ, "assets/interface/minimapa.json"), "w"))
    print("minimapa ok, px/stud =", round(K, 4), "ladrilhos:", quantos)


main()
