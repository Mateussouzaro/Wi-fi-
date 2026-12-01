"""Sculpts a craque in 3D (smooth shapes, painted texture with shading), in separate pieces so the game can
keep swinging its legs and arms: Corpo, BracoE, BracoD, PernaE, PernaD, Bola.

Units are studs, the feet on y = 0, the face looking at -Z (Roblox's front); +X is the craque's right.
Writes to OUT/<id>/:
  <id>.glb          the pieces with UVs only (uploaded to Roblox as a Model; textures go separately)
  <Piece>.png       one texture per piece
  <id>_preview.glb  the same with the textures inside (for the preview render)
  <id>.json         box, pieces, and the pivots of the hips and shoulders (for the Motor6D joints)

Usage: python tools/gen_craque.py OUT banana
"""
import json, math, os, sys
import numpy as np
import trimesh
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sdf3d import (F, Grid, sphere, ellipsoid, cone, chain, slab_y, intersect, bezier, fbm, malha, assar)

OUT = sys.argv[1]
ID = sys.argv[2] if len(sys.argv) > 2 else "banana"
os.makedirs(os.path.join(OUT, ID), exist_ok=True)
DIR = os.path.join(OUT, ID)


def rgb(r, g, b):
    return np.array([r, g, b], F)


def seg_dist(px, py, a, b):
    """distance from 2D points to the segment a-b"""
    ax, ay = a
    bx, by = b
    vx, vy = bx - ax, by - ay
    t = np.clip(((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy), 0, 1)
    return np.sqrt((px - ax - t * vx) ** 2 + (py - ay - t * vy) ** 2)


# ------------------------------------------------------------------ Bananinho Chuteirini
AMARELO, CASCA, CABO = rgb(250, 215, 60), rgb(196, 142, 46), rgb(92, 60, 26)
CAMISA, BRANCO, PRETO = rgb(40, 120, 230), rgb(248, 248, 250), rgb(26, 24, 30)
NUM = 7


def banana():
    C = bezier([(0.05, 2.62, 0.0), (0.20, 4.10, 0.0), (0.10, 5.70, 0.0), (-0.42, 7.15, 0.0)], 44)
    t = np.linspace(0, 1, len(C))
    R = np.interp(t, [0, 0.18, 0.45, 0.66, 0.86, 1.0], [0.74, 0.98, 1.03, 0.93, 0.62, 0.30]).astype(F)

    def eixo(y):
        i = int(np.argmin(np.abs(C[:, 1] - y)))
        return C[i], float(R[i])

    def frente(x, y, fora=0.0):
        """a point on the front of the body at height y, x away from its axis"""
        c, r = eixo(y)
        return np.array([c[0] + x, y, c[2] - math.sqrt(max(r * r - x * x, 0.01)) - fora], F)

    ye = 5.45  # eyes
    ce, re = eixo(ye)
    olhos = [frente(s * 0.37, ye, -0.13) for s in (-1, 1)]
    ym = ye - 0.66  # mouth
    cm, rm = eixo(ym)
    topo = C[-1]

    pecas = {}
    # the body: banana, stem, jersey with sleeves, shorts, eyes, eyebrows
    corpo = {
        "banana": chain(C, R),
        "cabo": cone(topo, topo + np.array([-0.16, 0.46, 0.0], F), 0.16, 0.11),
        "camisa": intersect(chain(C, R + 0.075), slab_y(2.62, 4.25), 0.03),
        "manga": None,
        "short": ellipsoid((0.05, 2.45, 0.0), (0.90, 0.36, 0.74)),
        "olho": None,
        "sobrancelha": None,
    }
    mangas = [cone((eixo(3.92)[0][0] + s * 0.80, 3.92, 0.0), (s * 1.22, 3.72, -0.02), 0.29, 0.27) for s in (-1, 1)]
    corpo["manga"] = (lambda X, Y, Z: np.minimum(mangas[0][0](X, Y, Z), mangas[1][0](X, Y, Z)),
                      np.minimum(mangas[0][1], mangas[1][1]), np.maximum(mangas[0][2], mangas[1][2]))
    esf = [sphere(o, 0.30) for o in olhos]
    corpo["olho"] = (lambda X, Y, Z: np.minimum(esf[0][0](X, Y, Z), esf[1][0](X, Y, Z)),
                     np.minimum(esf[0][1], esf[1][1]), np.maximum(esf[0][2], esf[1][2]))
    sob = [cone(frente(s * 0.12, ye + 0.40, 0.02), frente(s * 0.62, ye + 0.56, 0.02), 0.09, 0.07) for s in (-1, 1)]
    corpo["sobrancelha"] = (lambda X, Y, Z: np.minimum(sob[0][0](X, Y, Z), sob[1][0](X, Y, Z)),
                            np.minimum(sob[0][1], sob[1][1]), np.maximum(sob[0][2], sob[1][2]))
    pecas["Corpo"] = (corpo, ((-1.55, 1.85, -1.40), (1.55, 8.05, 1.30)), 0.018, 14000, 1024)

    def pintar_corpo(P, N, A, rotulo):
        col = np.zeros((len(P), 3), F)
        # banana: yellow, browner to the tip, freckles, the face painted on the front
        m = rotulo == "banana"
        Pm = P[m]
        tt = np.clip((Pm[:, 1] - 6.4) / 0.9, 0, 1)
        c = AMARELO[None] * (1 - tt[:, None]) + CASCA[None] * tt[:, None]
        sard = np.clip((fbm(Pm * 3.3 + 4, 3) - 0.38) / 0.08, 0, 1) * (Pm[:, 1] > 5.0) * 0.75
        c = c * (1 - sard[:, None]) + CASCA[None] * sard[:, None]
        dx, y = Pm[:, 0] - cm[0], Pm[:, 1]
        na_frente = Pm[:, 2] < cm[2] - 0.2
        boca = ((dx / 0.52) ** 2 + ((y - ym - 0.06) / 0.36) ** 2 < 1) & (y < ym + 0.06) & na_frente
        dente = boca & (y > ym - 0.04)
        lingua = boca & ((dx / 0.24) ** 2 + ((y - (ym - 0.24)) / 0.12) ** 2 < 1)
        c[boca] = rgb(96, 18, 34)
        c[dente] = BRANCO
        c[lingua] = rgb(236, 92, 112)
        for s in (-1, 1):
            bochecha = ((dx - s * 0.66) ** 2 + (y - ym - 0.20) ** 2 < 0.16 ** 2) & na_frente
            c[bochecha] = c[bochecha] * 0.6 + rgb(255, 140, 120)[None] * 0.4
        col[m] = c
        col[rotulo == "cabo"] = CABO
        col[rotulo == "sobrancelha"] = rgb(70, 44, 20)
        # the jersey: its base colour is the part's Color (blue, or the mutation's colour), so here it is
        # see-through, only darkened in the folds; collar, hem, cuffs and the number are painted white
        tecido = np.zeros(len(P), bool)
        for nome in ("camisa", "manga"):
            m = rotulo == nome
            Pm = P[m]
            c = np.repeat(rgb(1, 2, 3)[None], len(Pm), 0)  # (marker: the see-through base)
            if nome == "camisa":
                dx, y = Pm[:, 0] - eixo(3.5)[0][0], Pm[:, 1]
                gola = (y > 4.14) | (y < 2.72)
                c[gola] = BRANCO
                for lado in (-1, 1):  # front (-Z) and back (+Z, mirrored)
                    sx = lado  # seen from the front (-Z) the craque's right (+X) is on the left
                    no_lado = (Pm[:, 2] * lado) > 0.25
                    d7 = np.minimum(seg_dist(dx * sx, y, (-0.32, 3.92), (0.32, 3.92)) - 0.10,
                                    seg_dist(dx * sx, y, (0.32, 3.92), (-0.04, 3.04)) - 0.11)
                    c[(d7 < 0) & no_lado] = BRANCO
            else:
                ponta = (np.abs(Pm[:, 0]) > 1.06) & (np.abs(Pm[:, 0]) < 1.15)
                c[ponta] = BRANCO
            col[m] = c
        m = rotulo == "short"
        Pm = P[m]
        c = np.repeat(PRETO[None], len(Pm), 0)
        c[np.abs(Pm[:, 0] - 0.05) > 0.86] = BRANCO
        col[m] = c
        # eyes: white, a black pupil looking a bit inward, a highlight
        m = rotulo == "olho"
        Pm = P[m]
        c = np.repeat(BRANCO[None], len(Pm), 0)
        for s, o in zip((-1, 1), olhos):
            v = (Pm - o) / 0.30
            perto = np.linalg.norm(Pm - o, axis=1) < 0.34
            ox = -0.14 * s
            pup = perto & (v[:, 2] < -0.45) & ((v[:, 0] - ox) ** 2 + (v[:, 1] + 0.04) ** 2 < 0.44 ** 2)
            brilho = pup & ((v[:, 0] - ox - 0.14) ** 2 + (v[:, 1] - 0.12) ** 2 < 0.13 ** 2)
            c[pup] = PRETO
            c[brilho] = BRANCO
        col[m] = c
        # light from above, shadow in the folds
        luz = 0.82 + 0.18 * np.clip(N[:, 1] * 0.6 - N[:, 2] * 0.4 + 0.4, 0, 1)
        sombra = (A ** 1.2) * luz
        base = np.all(col == rgb(1, 2, 3)[None], axis=1)
        out = np.concatenate([col * sombra[:, None], np.full((len(P), 1), 255, F)], 1)
        out[base, :3] = 0
        out[base, 3] = np.clip((1 - sombra[base]) * 0.9, 0, 0.55) * 255
        return out

    # arms and legs: one piece each, with the pivot (shoulder / hip) for the game's joints
    pivos = {}
    for s, lado in ((-1, "E"), (1, "D")):
        ombro = np.array([s * 1.02, 3.86, 0.0], F)
        mao = np.array([s * 1.55, 2.88, -0.22], F)
        pivos["Braco" + lado] = ombro.tolist()
        braco = {"braco": cone(ombro, (s * 1.47, 3.06, -0.16), 0.21, 0.19),
                 "luva": (lambda a, b: (lambda X, Y, Z: np.minimum(a[0](X, Y, Z), b[0](X, Y, Z)), np.minimum(a[1], b[1]), np.maximum(a[2], b[2])))(
                     sphere(mao, 0.30), sphere(mao + np.array([-s * 0.16, 0.12, -0.16], F), 0.13))}
        lo = np.minimum(ombro, mao) - 0.5
        hi = np.maximum(ombro, mao) + 0.5
        pecas["Braco" + lado] = (braco, (lo, hi), 0.014, 2200, 256)
        quadril = np.array([s * 0.42, 2.15, 0.0], F)
        pivos["Perna" + lado] = quadril.tolist()
        perna = {"perna": cone(quadril, (s * 0.44, 1.30, 0.0), 0.21, 0.20),
                 "meia": cone((s * 0.44, 1.33, 0.0), (s * 0.45, 0.40, -0.02), 0.25, 0.24),
                 "chuteira": ellipsoid((s * 0.45, 0.25, -0.20), (0.31, 0.25, 0.53))}
        pecas["Perna" + lado] = (perna, ((s * 0.45 - 0.5, -0.1, -0.85), (s * 0.45 + 0.5, 2.45, 0.45)), 0.014, 2400, 256)
    bola_c = np.array([1.45, 0.72, -1.15], F)
    pecas["Bola"] = ({"bola": sphere(bola_c, 0.72)}, (bola_c - 0.85, bola_c + 0.85), 0.016, 1800, 256)

    phi = (1 + 5 ** 0.5) / 2
    ico = np.array([(0, 1, phi), (0, -1, phi), (0, 1, -phi), (0, -1, -phi), (1, phi, 0), (-1, phi, 0), (1, -phi, 0), (-1, -phi, 0),
                    (phi, 0, 1), (-phi, 0, 1), (phi, 0, -1), (-phi, 0, -1)], F)
    ico /= np.linalg.norm(ico, axis=1, keepdims=True)

    def pintar_membro(P, N, A, rotulo):
        col = np.zeros((len(P), 3), F)
        col[rotulo == "braco"] = AMARELO
        col[rotulo == "perna"] = AMARELO
        col[rotulo == "luva"] = BRANCO
        m = rotulo == "meia"
        Pm = P[m]
        c = np.repeat(BRANCO[None], len(Pm), 0)
        lista = ((Pm[:, 1] > 1.02) & (Pm[:, 1] < 1.11)) | ((Pm[:, 1] > 1.18) & (Pm[:, 1] < 1.27))
        c[lista] = CAMISA
        col[m] = c
        m = rotulo == "chuteira"
        Pm = P[m]
        c = np.repeat(PRETO[None], len(Pm), 0)
        c[Pm[:, 1] < 0.07] = rgb(96, 96, 108)
        lado_x = np.abs(Pm[:, 0]) - 0.45
        c[(np.abs(lado_x) > 0.2) & (Pm[:, 1] > 0.22) & (Pm[:, 1] < 0.31)] = BRANCO
        col[m] = c
        m = rotulo == "bola"
        d = (P[m] - bola_c) / 0.72
        d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-6
        preto = (d @ ico.T).max(1) > 0.935
        c = np.repeat(BRANCO[None], int(m.sum()), 0)
        c[preto] = PRETO
        col[m] = c
        luz = 0.82 + 0.18 * np.clip(N[:, 1] * 0.6 - N[:, 2] * 0.4 + 0.4, 0, 1)
        return col * (A[:, None] ** 1.2) * luz[:, None]

    return pecas, pivos, pintar_corpo, pintar_membro


CRAQUES = {"banana": banana}

pecas, pivos, pintar_corpo, pintar_membro = CRAQUES[ID]()
grades = {}
for nome, (comps, (lo, hi), h, alvo, R) in pecas.items():
    g = Grid(lo, hi, h)
    for rot, shape in comps.items():
        g.apply(shape, "union", 0.05 if rot in ("camisa", "manga", "short", "luva", "chuteira", "meia") else 0.0)
    grades[nome] = (g, comps, alvo, R)


def sdf_total(P):
    d = np.full(len(P), 10.0, F)
    for g, _, _, _ in grades.values():
        d = np.minimum(d, g.sample(P))
    return d


geo, imgs = {}, {}
for nome, (g, comps, alvo, R) in grades.items():
    m = malha(g, alvo)
    nomes = list(comps.keys())

    def pintar(P, N, A, comps=comps, nomes=nomes, nome=nome):
        X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
        D = np.stack([comps[k][0](X, Y, Z) for k in nomes], 1)
        rotulo = np.array(nomes)[np.argmin(D, 1)]
        return (pintar_corpo if nome == "Corpo" else pintar_membro)(P, N, A, rotulo)
    v, f, uv, img = assar(m, sdf_total, R, pintar)
    img.save(os.path.join(DIR, nome + ".png"))
    geo[nome] = (v, f, uv)
    imgs[nome] = img
    print(nome, len(f), "triângulos", flush=True)

cena, previa = trimesh.Scene(), trimesh.Scene()
for nome, (v, f, uv) in geo.items():
    cena.add_geometry(trimesh.Trimesh(v, f, visual=trimesh.visual.TextureVisuals(uv=uv), process=False), node_name=nome, geom_name=nome)
    im = imgs[nome]
    if im.mode == "RGBA":  # (Roblox shows the part's Color under the see-through texels; the preview uses the default)
        fundo = Image.new("RGB", im.size, tuple(int(x) for x in CAMISA))
        fundo.paste(im.convert("RGB"), (0, 0), im.split()[3])
        im = fundo
    mat = trimesh.visual.material.PBRMaterial(baseColorTexture=im, metallicFactor=0.0, roughnessFactor=0.7)
    previa.add_geometry(trimesh.Trimesh(v, f, visual=trimesh.visual.TextureVisuals(uv=uv, material=mat), process=False), node_name=nome, geom_name=nome)
cena.export(os.path.join(DIR, ID + ".glb"))
previa.export(os.path.join(DIR, ID + "_preview.glb"))
allv = np.concatenate([g_[0] for g_ in geo.values()])
caixas = {nome: {"min": g_[0].min(0).round(4).tolist(), "max": g_[0].max(0).round(4).tolist()} for nome, g_ in geo.items()}
info = {"id": ID, "min": allv.min(0).round(4).tolist(), "max": allv.max(0).round(4).tolist(), "pecas": list(geo.keys()),
        "caixas": caixas, "pivos": pivos, "camisa": [int(x) for x in CAMISA]}
json.dump(info, open(os.path.join(DIR, ID + ".json"), "w"), indent=1)
print("ok", info)
