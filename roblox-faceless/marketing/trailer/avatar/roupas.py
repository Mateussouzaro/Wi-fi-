import os
# roupas.py: acha a câmera da foto do manequim (blocos de medida conhecida) e estica cada face da roupa numa textura reta
import numpy as np, sys
from scipy.optimize import least_squares
from scipy.ndimage import map_coordinates, gaussian_filter, zoom
from PIL import Image
P = os.environ.get("ESTUDIO", "/tmp/estudio") + "/avatar/"
# mundo: X para a direita de quem vê, Y para quem vê, Z para cima. foto de 700 px
W = [((-1, .5, 4), (245, 215)), ((1, .5, 4), (425, 235)), ((-1, .5, 2), (258, 387)), ((1, .5, 2), (418.5, 425)),
     ((-2, .5, 4), (171, 212)), ((-2, .5, 2), (193, 370)), ((2, .5, 4), (550.5, 245)), ((2, .5, 2), (517, 452)), ((2, -.5, 4), (564.5, 227)), ((2, -.5, 2), (538, 390)),
     ((-1, .5, 0), (270, 520)), ((0, .5, 0), (333.5, 543)), ((1, .5, 0), (406, 570)), ((1, -.5, 0), (433.5, 521))]
A = np.array([w for w, _ in W], float); B = np.array([p for _, p in W], float)
def proj(v, X):
    c, (a, b, r), f = v[:3], v[3:6], v[6]; d = np.array([np.sin(a) * np.cos(b), -np.cos(a) * np.cos(b), np.sin(b)]); u = np.cross([0, 0, 1], d); u /= np.linalg.norm(u); w = np.cross(d, u)
    u, w = u * np.cos(r) + w * np.sin(r), w * np.cos(r) - u * np.sin(r); q = np.asarray(X, float) - c; z = q @ d
    return np.stack([350 + f * (q @ u) / z, 350 - f * (q @ w) / z], -1)
best = None
for a0 in (-.6, -.3, .3):
    for f0 in (500, 900, 1500):
        s = f0 / 75; c0 = np.array([0, 0, 3]) - s * np.array([np.sin(a0) * .95, -np.cos(a0) * .95, -.3]); r = least_squares(lambda v: (proj(v, A) - B).ravel(), [*c0, a0, -.3, 0, f0], x_scale=[1, 1, 1, .1, .1, .1, 300], max_nfev=400)
        if best is None or r.cost < best.cost: best = r
v = best.x; e = np.linalg.norm(proj(v, A) - B, axis=1); print("câmera", v.round(2), "erro médio %.1f px, pior %.1f" % (e.mean(), e.max()), e.round(1))


def face(img, o, ux, uz, w, h, dens=192, m=.045):
    """o = canto de cima à esquerda; ux, uz = lados (mundo). devolve textura dens px por stud."""
    a, b = np.meshgrid(np.linspace(m, 1 - m, int(w * dens)), np.linspace(m, 1 - m, int(h * dens))); X = np.array(o, float) + a[..., None] * np.array(ux, float) + b[..., None] * np.array(uz, float); p = proj(v, X.reshape(-1, 3))
    T = np.stack([map_coordinates(img[..., k], [p[:, 1] - .5, p[:, 0] - .5], order=3, mode="nearest").reshape(a.shape) for k in range(3)], -1); return T


def nitida(T, g):  # realça o que o aumento amaciou e clareia (a foto da loja é escura)
    b = gaussian_filter(T, (3.2, 3.2, 0)); T = T + 1.1 * (T - b); return np.clip(T * g, 0, 255)


def salva(n, T): Image.fromarray(np.clip(T, 0, 255).astype(np.uint8)).save(P + "tex/" + n + ".png")
def abre(i): 
    a = np.asarray(Image.open(P + "it_%d.png" % i).convert("RGBA"), float); return a[..., :3] * (a[..., 3:] / 255) + (1 - a[..., 3:] / 255) * 20
for quem, camisa, calca, g in (("dono", 79688672678636, 71085196321861, 1.55), ("convidado", 4488962626, 99039943059733, 1.45)):
    S, C = abre(camisa), abre(calca)
    salva(quem + "_tronco", nitida(face(S, (-1, .5, 4), (2, 0, 0), (0, 0, -2), 2, 2), g))
    salva(quem + "_braco_d", nitida(face(S, (-2, .5, 4), (1, 0, 0), (0, 0, -2), 1, 2), g)); salva(quem + "_braco_e", nitida(face(S, (1, .5, 4), (1, 0, 0), (0, 0, -2), 1, 2), g)); salva(quem + "_braco_fora", nitida(face(S, (2, .5, 4), (0, -1, 0), (0, 0, -2), 1, 2, m=.07), g))
    salva(quem + "_perna_d", nitida(face(C, (-1, .5, 2), (1, 0, 0), (0, 0, -2), 1, 2), g)); salva(quem + "_perna_e", nitida(face(C, (0, .5, 2), (1, 0, 0), (0, 0, -2), 1, 2), g)); salva(quem + "_perna_fora", nitida(face(C, (1, .5, 2), (0, -1, 0), (0, 0, -2), 1, 2, m=.07), g))
    salva(quem + "_cos", nitida(face(C, (-1, .5, 4), (2, 0, 0), (0, 0, -2), 2, 2), g))
L = []
for q in ("dono", "convidado"):
    r = [np.asarray(Image.open(P + "tex/%s_%s.png" % (q, n)).resize((int(150 * (2 if n in ("tronco", "cos") else 1)), 300))) for n in ("tronco", "cos", "braco_d", "braco_e", "braco_fora", "perna_d", "perna_e", "perna_fora")]
    L.append(np.concatenate([np.pad(x, ((3, 3), (3, 3), (0, 0)), constant_values=130) for x in r], 1))
Image.fromarray(np.concatenate(L, 0)).save(P + "z4.png")
