"""revela.py — fotografa em luz linear com os passes separados e revela sem chuvisco (este Blender não tem o OpenImageDenoise).
No Blender: passes(S, 'arquivo.npz'). Fora dele: revela('arquivo.npz', nevoa=(cor, força), expo=1) -> imagem float 0-1.
A luz é filtrada separada da cor da textura (à trous guiado por normal, profundidade e variância); a textura fica intacta. Story: FACELESS-KIT"""
import os
import tempfile

import numpy as np

PASSES = {"cor": "Image", "dl": ("DiffDir", "DiffInd"), "dc": "DiffCol", "gl": ("GlossDir", "GlossInd"), "gc": "GlossCol", "n": "Normal", "z": "Depth", "m": "Mist"}


def passes(S, sai, nevoa=(10, 60)):
    """Renderiza e guarda os passes em float16."""
    import bpy
    v = S.view_layers[0]
    for a in ("diffuse_direct", "diffuse_indirect", "diffuse_color", "glossy_direct", "glossy_indirect", "glossy_color", "normal", "z", "mist"):
        setattr(v, "use_pass_" + a, True)
    S.world.mist_settings.start, S.world.mist_settings.depth, S.world.mist_settings.falloff = nevoa[0], nevoa[1] - nevoa[0], "QUADRATIC"
    S.use_nodes = True
    N = S.node_tree
    N.nodes.clear()
    rl = N.nodes.new("CompositorNodeRLayers")
    N.links.new(rl.outputs["Image"], N.nodes.new("CompositorNodeComposite").inputs[0])
    d = tempfile.mkdtemp(prefix="passes")
    o = N.nodes.new("CompositorNodeOutputFile")
    o.base_path = d
    o.format.file_format, o.format.color_depth, o.format.color_mode = "OPEN_EXR", "16", "RGB"
    o.file_slots.clear()
    for k, p in PASSES.items():
        o.file_slots.new(k)
        if isinstance(p, tuple):
            s = N.nodes.new("CompositorNodeMixRGB")
            s.blend_type, s.inputs[0].default_value = "ADD", 1
            N.links.new(rl.outputs[p[0]], s.inputs[1])
            N.links.new(rl.outputs[p[1]], s.inputs[2])
            N.links.new(s.outputs[0], o.inputs[k])
        else:
            N.links.new(rl.outputs[p], o.inputs[k])
    S.render.filepath = os.path.join(d, "nada.png")
    bpy.ops.render.render(write_still=True)
    fora = {}
    for f in os.listdir(d):
        if f.endswith(".exr"):
            im = bpy.data.images.load(os.path.join(d, f))
            w, h = im.size
            b = np.empty(w * h * 4, np.float32)
            im.pixels.foreach_get(b)
            fora[f.rsplit(".", 1)[0].rstrip("0123456789")] = b.reshape(h, w, 4)[::-1, :, :3].astype(np.float16)
            os.remove(os.path.join(d, f))
    np.savez(sai, **fora)


def lum(a):
    return a @ np.array([.2126, .7152, .0722], np.float32)


def sem_faisca(a, k=3.0):
    """Limita cada ponto a k vezes a mediana dos vizinhos."""
    from scipy.ndimage import median_filter
    L = lum(a)
    m = median_filter(L, 5) * k + .02
    return a * np.minimum(1, m / np.maximum(L, 1e-6))[..., None]


def atrous(a, n, z, voltas=5, forca=4.0):
    from scipy.ndimage import gaussian_filter as g
    a, H, W = a.astype(np.float32), a.shape[0], a.shape[1]
    k = np.array([1, 4, 6, 4, 1], np.float32) / 16
    L = lum(a)
    v = np.maximum(g(L * L, 2) - g(L, 2) ** 2, 0)
    for i in range(voltas):
        st, dp, L = 2 ** i, forca * np.sqrt(g(v, 1)) + 1e-4, lum(a)
        s, w, sv = np.zeros_like(a), np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
        for dy in range(-2, 3):
            y = np.clip(np.arange(H) + dy * st, 0, H - 1)
            for dx in range(-2, 3):
                x = np.clip(np.arange(W) + dx * st, 0, W - 1)
                ix = np.ix_(y, x)
                p = np.clip(np.einsum("hwc,hwc->hw", n, n[ix]), 0, 1)
                for _ in range(5):
                    p = p * p
                p = p * np.exp(-np.abs(z - z[ix]) / (.012 * z * (st * max(abs(dx), abs(dy), 1)) ** .5 + 1e-3) - np.abs(L - L[ix]) / dp) * (k[dy + 2] * k[dx + 2])
                s += a[ix] * p[..., None]
                w += p
                sv += v[ix] * p * p
        a, v = s / np.maximum(w, 1e-6)[..., None], sv / np.maximum(w, 1e-6) ** 2
    return a


def revela(arq, nevoa=None, expo=1.0, brilho=1.0, voltas=5):
    """Volta a foto já limpa, com névoa, brilho das luzes e curva de filme (0-1, h x w x 3)."""
    from scipy.ndimage import gaussian_filter as g
    P = {k: v.astype(np.float32) for k, v in np.load(arq).items()}
    z = np.minimum(P["z"][..., 0], 500)
    n = P["n"] / np.maximum(np.linalg.norm(P["n"], axis=-1, keepdims=True), 1e-6)
    resto = np.maximum(P["cor"] - P["dl"] * P["dc"] - P["gl"] * P["gc"], 0)  # néon, lâmpadas, vidro, céu
    dl, gl = atrous(sem_faisca(P["dl"]), n, z, voltas), atrous(sem_faisca(P["gl"], 4), n, z, max(2, voltas - 2), 2.5)
    im = dl * P["dc"] + gl * P["gc"] + sem_faisca(resto, 6)
    if nevoa:
        m = np.clip(P["m"][..., :1], 0, 1) * nevoa[1]
        im = im * (1 - m) + np.array(nevoa[0], np.float32) * m
    im = im * expo
    h = im.shape[0]
    mx = im.max(-1, keepdims=True)
    b = im * np.clip(mx - .9, 0, 6) / np.maximum(mx, 1e-6)  # o brilho guarda a cor da lâmpada
    im = im + brilho * (.30 * g(b, (h / 200, h / 200, 0)) + .28 * g(b, (h / 45, h / 45, 0)) + .22 * g(b, (h / 13, h / 13, 0)))
    x = np.maximum(im, 0)
    x = (x * (2.51 * x + .03)) / (x * (2.43 * x + .59) + .14)  # curva de filme (ACES aproximada)
    return np.clip(x, 0, 1) ** (1 / 2.2)
