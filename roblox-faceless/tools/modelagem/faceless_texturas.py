"""faceless_texturas.py — finishes the maps: looks colour, roughness and metal up on the sculpt at the baked hit positions, merges the
partial bakes, fills the gutters, halves the size, puts the occlusion in the colour (Roblox has no occlusion slot), weaves the wool and
draws the loose-thread sheet. Output: 1024 PNGs in assets/exportado/texturas.
Usage: python3 faceless_texturas.py --out=pasta_alta [--so=Cabeca,Casaco] [--sai=other_folder]            Story: FACELESS-MONSTRO"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw
import faceless_escultura as E
from faceless_atlas import CENA, TEXTURA
from faceless_sdf import perlin

B = E.OUT; SAI = os.path.normpath(E.opt.get("sai", os.path.join(HERE, "../../assets/exportado/texturas"))); os.makedirs(SAI, exist_ok=True)
PROCS = int(os.environ.get("FACELESS_PROCS", "2"))


def srgb(x): x = np.clip(x, 0, 1); return np.where(x <= .0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - .055)


def oito(x, g): return np.clip(np.round(x * 255 + g.uniform(-.5, .5, x.shape)), 0, 255).astype(np.uint8)


def metade(x):
    if len(x) <= 1024: return x          # trial bakes are already at the final size
    return (x[::2, ::2] + x[1::2, ::2] + x[::2, 1::2] + x[1::2, 1::2]) / 4


def buscar(bake, pos):
    """Colour, roughness and metal of the sculpt at the hit positions (6 nearest vertices, Gaussian weights)."""
    vs, cs, rs, ms = [], [], [], []; lo, hi = pos.min(0) - .05, pos.max(0) + .05
    for n in CENA[bake][1]:
        z = np.load(os.path.join(B, n + ".npz")); k = ((z["v"] > lo) & (z["v"] < hi)).all(1); vs.append(z["v"][k]); cs.append(z["cor"][k]); rs.append(z["rug"][k]); ms.append(z["metal"][k] if "metal" in z.files else np.zeros(k.sum(), np.float32))
    v, c, r, m = np.vstack(vs), np.vstack(cs), np.concatenate(rs), np.concatenate(ms); q, i = cKDTree(v).query(pos, k=6, workers=PROCS); w = np.exp(-(q / (q[:, 2:3] * .9 + 1e-5)) ** 2); w /= w.sum(1, keepdims=True); w = w.astype(np.float32)
    return np.einsum("nk,nkc->nc", w, c[i]).astype(np.float32), (w * r[i]).sum(1), (w * m[i]).sum(1)


def sarja(T, forca):
    """Diagonal rib of heavy wool, in texture space so that every panel has its own grain; worn bald in places."""
    y, x = np.mgrid[0:T, 0:T].astype(np.float32); k = np.float32(4.6); P = np.column_stack([x.ravel() / 90, y.ravel() / 90, np.zeros(T * T, np.float32)]).astype(np.float32); onda = perlin(P * np.float32(2.5), 601).reshape(T, T); gasto = np.clip(.62 + 1.1 * perlin(P, 602).reshape(T, T) + .5 * perlin(P * np.float32(7), 603).reshape(T, T), .12, 1)
    h = np.abs(np.sin(np.pi * ((x + y) / 1.4142 / k + .5 * onda))) ** .7; h = h * (.80 + .20 * np.sin(2 * np.pi * (x - y) / 1.4142 / 6.3 + 5 * onda)) + .25 * np.random.default_rng(5).normal(0, .35, (T, T)).astype(np.float32); h = nd.gaussian_filter(h, .45) * gasto; gy, gx = np.gradient(h); return -gx * forca, gy * forca, (h - h.mean()) * .9


def encosto(nome, parte, pos, cor, rug):
    """Skin next to a hem, a cuff, the collar or the waistband: contact shade and the grime that wet cloth leaves there."""
    if parte not in ("Cabeca", "Maos", "Corpo"): return cor, rug
    d = cKDTree(np.vstack([np.load(os.path.join(B, n + "_sim.npz"))["v"] for n in ("casaco", "calca")])).query(pos, distance_upper_bound=.5, workers=PROCS)[0]; d = np.where(np.isfinite(d), d, .5).astype(np.float32); P = pos.astype(np.float32); n = perlin(P * np.float32(5), 610) + .5 * perlin(P * np.float32(16), 611)
    s = np.exp(-(d / .085) ** 2); g = np.exp(-(np.maximum(d - .02, 0) / (.17 * np.clip(1 + 1.2 * n, .3, 2))) ** 2) * (.30 if parte == "Cabeca" else .62); sujo = np.array([.034, .024, .018], np.float32); cor = cor * (1 - g[:, None]) + (sujo + .28 * cor) * g[:, None]; return cor * (1 - .50 * s)[:, None], rug * (1 - .5 * g) + .72 * .5 * g


def fechar_atlas(nome):
    partes, fao, ganho = TEXTURA[nome]; soma, masc = {}, None
    for p in partes:
        pos = np.load(os.path.join(B, "assado_%s_pos.npy" % p)); T = len(pos); m = np.abs(pos).sum(-1) > 1e-6; c = {k: np.load(os.path.join(B, "assado_%s_%s.npy" % (p, k))).astype(np.float32) for k in ("ao", "normal")}; c["ao"] = 1 - (1 - np.clip(c["ao"][..., :1], 0, 1)) * (fao[partes.index(p)] if isinstance(fao, tuple) else fao); a, b, e = buscar(p, pos[m]); a, b = encosto(nome, p, pos[m], a, b)
        for k, x in (("cor", a), ("rug", b[:, None]), ("metal", e[:, None])): c[k] = np.zeros((T, T, x.shape[1]), np.float32); c[k][m] = x
        soma = c if masc is None else {k: np.where(m[..., None], c[k], soma[k]) for k in soma}; masc = m if masc is None else masc | m
    i = nd.distance_transform_edt(~masc, return_distances=False, return_indices=True); soma = {k: v[i[0], i[1]] for k, v in soma.items()}      # nearest covered texel everywhere
    ao = np.clip(nd.gaussian_filter(soma["ao"][..., 0], 1.2), 0, 1); lat = soma["metal"] > .55; cor = soma["cor"] * ganho * np.where(lat, 2.9, 1) * ao[..., None] * np.power(np.array([1, .94, .92], np.float32), (1 - ao)[..., None] * 1.4)
    n = metade(soma["normal"][::-1]) * 2 - 1; n[..., 2] = np.maximum(n[..., 2], .05); n /= np.linalg.norm(n, axis=-1, keepdims=True); cor, r, me, ao = [metade(x[::-1]) for x in (cor, soma["rug"], soma["metal"], ao[..., None])]; g = np.random.default_rng(1)      # Blender rows start at the bottom
    if nome in ("Casaco", "Calca"):
        pano = 1 - np.clip((cor[..., 1] - (.040 if nome == "Casaco" else .10)) / .03, 0, 1); pano *= 1 - np.clip(me[..., 0] / .15, 0, 1); gx, gy, al = sarja(len(cor), .42); n[..., 0] += gx * pano; n[..., 1] += gy * pano; n /= np.linalg.norm(n, axis=-1, keepdims=True); cor *= (1 + .55 * al * pano)[..., None]
    r = np.clip(r[..., 0] + .05 * (1 - ao[..., 0]), .10, 1); me = np.clip(me[..., 0] * .55, 0, 1) * (me[..., 0] > .02); r = np.where(me > .3, np.maximum(r, .34), r)
    Image.fromarray(oito(srgb(cor), g)).save(os.path.join(SAI, "faceless_%s_cor.png" % nome)); Image.fromarray(oito(n * .5 + .5, g)).save(os.path.join(SAI, "faceless_%s_normal.png" % nome)); Image.fromarray(oito(np.dstack([ao[..., 0], r, me]), g)).save(os.path.join(SAI, "faceless_%s_orm.png" % nome))
    k = metade(masc[::-1, :, None].astype(np.float32))[..., 0] > .9; E.diz("TEX", nome, "cover %.0f%%" % (100 * masc.mean()), "albedo", np.round(cor[k].mean(0), 3), "rough %.2f" % r[k].mean())


def fiapos():
    """Sheet of loose threads: 4 variants x 3 yarns (bottom row wine, middle charcoal, top gold)."""
    S = 4; W, H = 512, 512; im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0)); g = np.random.default_rng(11); d = ImageDraw.Draw(im); tons = [((92, 44, 42), (52, 22, 24)), ((84, 80, 78), (38, 36, 37)), ((150, 122, 74), (74, 58, 36))]
    for linha in range(3):
        for c in range(4):
            x0, y0, w, h = c * W * S // 4, (2 - linha) * H * S // 3, W * S // 4, H * S // 3; n = 26 if linha == 2 else int(g.integers(9, 16)); topo = y0 + .02 * h
            for k in range(n):
                x = x0 + w * (g.uniform(.08, .92) if linha < 2 else (k + .5) / n * .9 + .05); comp = h * (g.uniform(.25, .96) ** (1.0 if linha < 2 else .25)); fase, am, fr = g.uniform(0, 6.3), g.uniform(.01, .075) * w * (1 if linha < 2 else .35), g.uniform(1.0, 3.2); t = np.linspace(0, 1, 60); des = g.normal(0, .12 if linha < 2 else .03) * w
                xs = x + am * np.sin(fase + t * fr * 6.3) * t + des * t ** 1.5; ys = topo + comp * t + (h * .05 * np.sin(t * 9 + fase) if g.random() < .3 else 0); a, b = tons[linha]; m = g.random(); cor = tuple(int(p * (1 - m) + q * m) for p, q in zip(a, b)); gro = g.uniform(1.5, 3.4) * S * (1 if linha < 2 else 1.25)
                for i in range(59): e = gro * (1 - .55 * t[i]); xx = min(max(xs[i], x0 + e), x0 + w - e), min(max(xs[i + 1], x0 + e), x0 + w - e); d.line([(xx[0], min(ys[i], y0 + h - 2)), (xx[1], min(ys[i + 1], y0 + h - 2))], fill=(*cor, 255), width=max(1, int(e)))
            for k in range(9 if linha < 2 else 0): x = x0 + w * g.uniform(.05, .95); d.polygon([(x - w * .07, topo - 2), (x + w * .07, topo - 2), (x + w * g.uniform(-.04, .04), topo + h * g.uniform(.05, .20))], fill=(*tons[linha][1], 255))
    im = im.resize((W, H), Image.LANCZOS); x = np.asarray(im).astype(np.float32); al = x[..., 3]; i = nd.distance_transform_edt(al < 40, return_distances=False, return_indices=True); rgb = x[..., :3][i[0], i[1]]; Image.fromarray(np.dstack([rgb, np.clip(al * 1.15, 0, 255)]).astype(np.uint8)).save(os.path.join(SAI, "faceless_Fiapos_cor.png"))
    for suf, c in (("normal", (128, 128, 255)), ("orm", (255, 235, 0))): Image.new("RGB", (64, 64), c).save(os.path.join(SAI, "faceless_Fiapos_%s.png" % suf))      # flat maps: with colour only, Roblox makes a TextureID instead of a SurfaceAppearance
    print("TEX Fiapos")


if __name__ == "__main__":
    fiapos()
    for n in E.opt.get("so", ",".join(TEXTURA)).split(","): fechar_atlas(n)
