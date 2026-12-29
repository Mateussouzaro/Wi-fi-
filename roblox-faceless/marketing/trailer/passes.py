# passes.py -- <fila>: rende os quadros finais. still nome cena est q grupos | layer nome cena est a b | full nome cena est a b
import sys; sys.path.insert(0, os.environ.get("ESTUDIO", "/tmp/estudio") + "/trailer")
from cenas import *
import cenas, estudio
ARGS = sys.argv[sys.argv.index("--") + 1:]; FILA = open(ARGS[0]).read().split("\n"); HZ = len(ARGS) > 1 and ARGS[1] == "h"
OUT = H + "/trailer/passes" + ("_h" if HZ else ""); os.makedirs(OUT, exist_ok=True)
SOBRA = 1.07  # folga em volta para a câmera na mão
S = abre(64, 64, 32, 2); monstro(); some(); C = S.cycles; VL = S.view_layers[0]
cam0 = cenas.camera


def quadro(w, h, folga):
    r = S.render; r.resolution_x, r.resolution_y, r.resolution_percentage = round(w * folga), round(h * folga), 100
    c = S.camera.data; c.angle = 2 * math.atan(math.tan(c.angle / 2) * folga)


def camera_h(p, t, fov=62, giro=0): return cam0(p, t, fov * (.66 if HZ else 1), giro)
cenas.camera = camera_h


def le_exr(p):
    im = bpy.data.images.load(p); im.colorspace_settings.name = "Non-Color"; w, h = im.size; a = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); os.remove(p)
    return a.reshape(h, w, 4)[::-1]


def nos(gr):
    S.use_nodes = True; t = S.node_tree; t.nodes.clear(); rl = t.nodes.new("CompositorNodeRLayers"); fo = t.nodes.new("CompositorNodeOutputFile"); fo.base_path = OUT; fo.format.file_format, fo.format.color_mode, fo.format.color_depth = "OPEN_EXR", "RGB", "32"; fo.file_slots.clear()
    cp = t.nodes.new("CompositorNodeComposite"); t.links.new(rl.outputs["Image"], cp.inputs[0])
    for g in gr:
        dn = t.nodes.new("CompositorNodeDenoise"); dn.prefilter = "ACCURATE"; dn.quality = "HIGH" if hasattr(dn, "quality") else dn.quality
        t.links.new(rl.outputs["Combined_" + g if g != "tudo" else "Noisy Image" if "Noisy Image" in rl.outputs and rl.outputs["Noisy Image"].enabled else "Image"], dn.inputs["Image"]); t.links.new(rl.outputs["Denoising Normal"], dn.inputs["Normal"]); t.links.new(rl.outputs["Denoising Albedo"], dn.inputs["Albedo"])
        fo.file_slots.new("tmp_%d_%s_" % (os.getpid(), g)); t.links.new(dn.outputs[0], fo.inputs[-1])
    fo.file_slots.new("tmp_%d_z_" % os.getpid()); t.links.new(rl.outputs["Depth"], fo.inputs[-1])


for l in FILA:
    a = l.split()
    if not a or a[0].startswith("#"): continue
    modo, nome, cena, est = a[0], a[1], a[2], int(a[3]); t0 = time.time()
    if modo == "still":
        C.max_bounces, C.diffuse_bounces, C.glossy_bounces = 3, 2, 1
        if os.path.exists(OUT + "/" + nome + ".npz"): continue
        q, gr = int(a[4]), a[5].split(","); limpa(); grupos(*gr); getattr(cenas, cena)(est, q); quadro(*((1344, 756) if HZ else (756, 1344)), SOBRA)
        VL.use_pass_z = True; VL.cycles.denoising_store_passes = True; C.use_denoising = False; C.samples = int(a[6]) if len(a) > 6 else 14; S.render.film_transparent = False; nos(["tudo"] + gr); S.frame_set(1); S.render.filepath = OUT + "/tmp_%d" % os.getpid()
        bpy.ops.render.render(); d = {}
        for g in ["tudo"] + gr + ["z"]: x = le_exr(OUT + "/tmp_%d_%s_0001.exr" % (os.getpid(), g)); d[g] = np.minimum(x[..., 0], 6e4).astype(np.float16) if g == "z" else np.clip(x[..., :3], 0, 6e4).astype(np.float16)
        np.savez(OUT + "/" + nome + ".npz", fov=math.degrees(S.camera.data.angle), **d); S.use_nodes = False; VL.cycles.denoising_store_passes = False
        print("PASSE %s %.0f s" % (nome, time.time() - t0), flush=True); continue
    os.makedirs(OUT + "/" + nome, exist_ok=True)
    qs = [x for k in a[4].split(",") for x in (range(int(k.split("-")[0]), int(k.split("-")[-1]) + 1))]; esc = float(a[6]) if len(a) > 6 else .8
    for q in qs:
        sai = OUT + "/%s/%03d.npy" % (nome, q)
        if os.path.exists(sai): continue
        t1 = time.time(); limpa(); grupos(); getattr(cenas, cena)(est, q); lay = modo == "layer"; w, h = (1280, 720) if HZ else (720, 1280); w, h = round(w * esc), round(h * esc)
        C.max_bounces, C.diffuse_bounces, C.glossy_bounces = (2, 1, 1) if lay else (3, 2, 1)
        quadro(w, h, SOBRA if lay else 1); C.use_denoising = True; C.samples = int(a[5]); S.render.film_transparent = lay; S.render.image_settings.file_format = "OPEN_EXR"; S.render.image_settings.color_mode = "RGBA"; S.render.image_settings.color_depth = "16"
        for o in bpy.data.objects:
            if o.type == "MESH": o.is_holdout = lay and not o.name.startswith("Faceless_") and not o.name.startswith("p")or lay and o.name.startswith(("piso", "parede", "porta", "placa", "poltrona", "pa", "pi", "po", "pl"))
        S.render.filepath = OUT + "/tmp_%d_f.exr" % os.getpid(); bpy.ops.render.render(write_still=True); np.save(sai, np.clip(le_exr(S.render.filepath), 0, 6e4).astype(np.float16)); print("QUADRO %s %d %.1f s" % (nome, q, time.time() - t1), flush=True)
    for o in bpy.data.objects:
        if o.type == "MESH" and o.is_holdout: o.is_holdout = False
    S.render.film_transparent = False
    print("PASSE %s %.0f s" % (nome, time.time() - t0), flush=True)
