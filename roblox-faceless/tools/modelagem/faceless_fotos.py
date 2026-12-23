"""faceless_fotos.py — evidence photos of the game model (low mesh + 1024 textures, nothing from the sculpt).
Usage: blender -b --factory-startup -P faceless_fotos.py -- pasta_alta frente,lado,... [--am=64] [--esc=1.0] [--dir=pasta] [--borda=x0,x1,y0,y1]
Views: frente lado costas 34 rosto rosto-aberto maos cena poses            Story: FACELESS-MONSTRO"""
import sys, os, json, math, time
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import numpy as np, bpy
from mathutils import Vector
import faceless_jogo as J

a = sys.argv[sys.argv.index("--") + 1:]; B, QUAIS = a[0], a[1].split(","); opt = dict(x[2:].split("=", 1) for x in a[2:]); AM, ESC = int(opt.get("am", 64)), float(opt.get("esc", 1)); DIR = opt.get("dir", os.path.normpath(os.path.join(AQUI, "../../../production/qa/evidence"))); POSES = json.load(open(os.path.join(B, "poses.json")))


def luz(tipo, p, alvo, e, cor=(1, 1, 1), tam=2.0, ang=50, mistura=.6):
    d = bpy.data.lights.new("l", tipo); d.energy, d.color = e, cor
    if tipo == "AREA": d.shape = "DISK"; d.size = tam
    else: d.shadow_soft_size = tam
    if tipo == "SPOT": d.spot_size, d.spot_blend = math.radians(ang), mistura
    o = bpy.data.objects.new("l", d); o.location = p; o.rotation_euler = (Vector(alvo) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); bpy.context.scene.collection.objects.link(o); return o


def camera(p, alvo, lente, giro=0, foco=None, f=4.0):
    c = bpy.data.cameras.new("c"); c.lens = lente; o = bpy.data.objects.new("c", c); o.location = p; q = (Vector(alvo) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); q.rotate_axis("Z", math.radians(giro)); o.rotation_euler = q; bpy.context.scene.collection.objects.link(o); bpy.context.scene.camera = o
    if foco is not None: c.dof.use_dof = True; c.dof.focus_distance = (Vector(foco) - Vector(p)).length; c.dof.aperture_fstop = f
    return o


def cena(w, h, expo=0.0, mundo=(.010, .012, .016)):
    s = bpy.context.scene; s.render.engine = "CYCLES"; c = s.cycles; c.samples = AM; c.use_denoising = False; c.use_adaptive_sampling = True; c.adaptive_threshold = .02; c.max_bounces = 5; c.diffuse_bounces = 3; c.glossy_bounces = 2; c.transparent_max_bounces = 12; c.sample_clamp_indirect = 2.5; c.sample_clamp_direct = 12; s.render.threads_mode = "FIXED"; s.render.threads = 2
    s.render.resolution_x, s.render.resolution_y = int(w * ESC), int(h * ESC); s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - Medium High Contrast"; s.view_settings.exposure = expo
    if mundo: wd = bpy.data.worlds.new("w"); s.world = wd; wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (*mundo, 1)


def fundo():
    """Dark plaster backdrop with a curved foot."""
    n = 24; pts = [(0, 14)] + [(0 + 0, 14 - i * .0) for i in range(0)]; y, z = [], []
    for i in range(n + 1): t = math.pi / 2 * i / n; y.append(-7 - 3 * math.sin(t)); z.append(3 - 3 * math.cos(t))
    y = [16] + y + [-10]; z = [0] + z + [16]; v = [(x, yy, zz) for yy, zz in zip(y, z) for x in (-26, 26)]; f = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(y) - 1)]; m = bpy.data.meshes.new("fundo"); m.from_pydata(v, [], f); [setattr(p, "use_smooth", True) for p in m.polygons]; o = bpy.data.objects.new("fundo", m); bpy.context.scene.collection.objects.link(o)
    mt = bpy.data.materials.new("fundo"); mt.use_nodes = True; nt = mt.node_tree; b = nt.nodes["Principled BSDF"]; t = nt.nodes.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = .55; t.inputs["Detail"].default_value = 8; g = nt.nodes.new("ShaderNodeNewGeometry"); nt.links.new(g.outputs["Position"], t.inputs["Vector"]); r = nt.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .35; r.color_ramp.elements[1].position = .75; r.color_ramp.elements[0].color = (.030, .032, .036, 1); r.color_ramp.elements[1].color = (.062, .062, .064, 1); nt.links.new(t.outputs["Fac"], r.inputs[0]); nt.links.new(r.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .55; m.materials.append(mt); return o


def parede(P, c, e=260, cor=(.62, .72, .95)):
    """Backdrop turned to the camera at P, with a dim cold wash so that the outline separates from it."""
    v = P - c; o = fundo(); o.rotation_euler = (0, 0, -math.atan2(v.x, v.y)); b = Vector((v.x, v.y, 0)).normalized(); luz("AREA", c - b * 4.5 + Vector((0, 0, 3.5)), c - b * 9.5 + Vector((0, 0, .5)), e, cor, 3.0)


def sombra_macia(obs):
    """Cycles draws saw-toothed shadow edges on low-poly meshes under grazing light; this ray offset hides them (the game does not have the problem)."""
    for o in obs: o.cycles.shadow_terminator_geometry_offset = 1.0 if "Cabeca" in o.name else .25; o.cycles.shadow_terminator_offset = 0


def novo(pose):
    bpy.ops.wm.read_factory_settings(use_empty=True); arm, obs, rig = J.montar(B); J.posar(arm, POSES.get(pose, {})); sombra_macia(obs); return arm, obs


def osso(arm, n, cauda=False): b = arm.pose.bones[n]; return arm.matrix_world @ (b.tail if cauda else b.head)


def estudio(vista):
    """vista: angle of the camera around the monster (0 = front). The lights turn with the camera."""
    g = math.radians(vista); R = lambda x, y, z: Vector((x * math.cos(g) + y * math.sin(g), -x * math.sin(g) + y * math.cos(g), z)); o = fundo(); o.rotation_euler = (0, 0, -g)
    luz("AREA", R(-10.5, 13.0, 10.5), R(0, .5, 5.2), 2900, (1, .93, .84), 3.2); luz("AREA", R(8.5, 5.0, 5.0), R(0, 0, 5), 230, (.62, .74, 1), 5.0); luz("AREA", R(5.5, -6.0, 11.0), R(0, 0, 6.5), 1500, (1, .72, .48), 1.6); luz("AREA", R(-6.5, -5.5, 8.5), R(0, 0, 5.5), 400, (.60, .74, 1), 2.6); return R


def foto(nome):
    t = time.time(); s = None
    if nome in ("frente", "lado", "costas", "34"):
        arm, obs = novo("parado"); ang = {"frente": 0, "lado": 90, "costas": 180, "34": 38}[nome]; R = estudio(ang); cena(900, 1400, .55); camera(R(0, 21.5, 4.6), R(.0, 0, 4.72), 68)
    elif nome in ("rosto", "rosto-aberto"):
        ab = nome != "rosto"; arm, obs = novo("rosto_aberto" if ab else "rosto_liso"); h = osso(arm, "Head"); q = arm.pose.bones["Head"].matrix.to_3x3(); fr, up = q @ Vector((0, 0, 1)), q @ Vector((0, 1, 0)); c = h + up * .62 + fr * .25; lado = fr.cross(Vector((0, 0, 1))).normalized(); base = Vector((fr.x, fr.y, 0)).normalized()
        if ab:                                           # the way he looks at the prey: red light from behind, a weak lamp in front
            cena(1200, 1200, .45); P = c + fr * 6.4 + lado * -.55 + Vector((0, 0, -.15)); camera(P, c - up * .40, 54, 0, c + fr * .30, 5.6); parede(P, c, 330, (1, .20, .12)); luz("AREA", c - base * 2.4 - lado * 3.6 + Vector((0, 0, 1.2)), c, 620, (1, .10, .06), 1.0); luz("AREA", c - base * 2.8 + lado * 3.4 + Vector((0, 0, 1.6)), c, 300, (1, .16, .09), 1.0)
            luz("AREA", c + base * 4.2 - lado * 1.6 + Vector((0, 0, 3.0)), c, 200, (1, .84, .76), 1.1); luz("AREA", c + base * 3.4 + lado * 3.0 + Vector((0, 0, -.6)), c, 60, (1, .55, .45), 2.0)
        else:
            cena(1100, 1300, .55); P = c + base * 5.6 + lado * -1.9 + Vector((0, 0, -.55)); camera(P, c - Vector((0, 0, .18)), 82, 0, c + fr * .45, 5.6); parede(P, c)
            luz("AREA", c + base * 3.6 - lado * -3.4 + Vector((0, 0, 2.6)), c, 210, (1, .93, .84), 1.0); luz("AREA", c - base * 3.0 - lado * 2.6 + Vector((0, 0, 2.2)), c, 230, (1, .66, .40), .9); luz("AREA", c + base * 2.5 - lado * 4.0 + Vector((0, 0, -1.0)), c, 30, (.60, .72, 1), 2.4)
    elif nome == "maos":
        arm, obs = novo("maos"); cena(1500, 1000, .55); r, l = osso(arm, "RightMiddle1"), osso(arm, "LeftMiddle1"); c = (r + l) / 2 + Vector((0, 0, .30)); P = c + Vector((.35, 7.4, .10)); camera(P, c, 59, 0, (r + l) / 2, 2.8); parede(P, Vector((0, 0, c.z)), 200)
        luz("AREA", c + Vector((-3.4, 4.2, 3.2)), c, 300, (1, .93, .84), 1.0); luz("AREA", c + Vector((3.4, -1.6, 2.4)), c, 330, (1, .68, .42), .9); luz("AREA", c + Vector((-3.6, -1.4, .6)), c, 170, (.6, .74, 1), 1.1)
    elif nome == "cena": corredor()
    s = bpy.context.scene
    if "borda" in opt: s.render.use_border = s.render.use_crop_to_border = True; s.render.border_min_x, s.render.border_max_x, s.render.border_min_y, s.render.border_max_y = [float(x) for x in opt["borda"].split(",")]
    s.render.filepath = os.path.join(DIR, "faceless-monstro-%s.png" % nome); s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGB"; bpy.ops.render.render(write_still=True); print("FOTO", nome, "%.0fs" % (time.time() - t), s.render.filepath, flush=True)


def corredor(pose="parado", y=6.5):
    """The kit corridor (kit_cenas.corredor, untouched) with the monster standing against the warm light."""
    import kit_previa as K, kit_cenas as C
    C.corredor(1600, 1000, AM); s = bpy.context.scene
    for o in [o for o in s.objects if o.type == "LIGHT"]: bpy.data.objects.remove(o)
    arm, obs, rig = J.montar(B); J.posar(arm, POSES[pose]); sombra_macia(obs); arm.location = (.35, y, 0); arm.rotation_euler = (0, 0, math.pi + .10); cena(1600, 1000, .55, None)
    for m in bpy.data.materials:
        if m.name.startswith("('luz'"): m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 3.2
    luz("POINT", (-3.3, 10, 7.6), (0, 0, 0), 170, (1, .50, .20), .35); luz("POINT", (3.3, 30, 7.6), (0, 0, 0), 620, (1, .55, .24), .35); luz("AREA", (0, 25, 9.5), (0, 8, 5.5), 1500, (1, .58, .27), 2.6); luz("AREA", (0, 44, 6.4), (0, 20, 1), 700, (.45, .62, 1), 4.0)
    camera((1.0, -13.5, 4.6), (.10, 6.5, 5.35), 33); luz("SPOT", (1.9, -13.0, 3.5), (.20, 6.5, 6.6), 7200, (1, .95, .85), .09, 27, .55)


def poses():
    """Contact sheet: every key pose under the same light."""
    lista = ["parado", "andar_a", "correr_a", "espiar", "rastejar", "atacar_a", "atacar_b", "rosto_aberto"]; ims = []; W, H = int(520 * ESC), int(760 * ESC); t = time.time()
    for n in lista:
        arm, obs = novo(n); R = estudio(34); cena(520, 760, .6); s = bpy.context.scene; camera(R(0, 22, 4.4), R(0, 1.0, 4.6), 60); s.render.filepath = os.path.join(B, "_pose_%s.png" % n); bpy.ops.render.render(write_still=True); im = bpy.data.images.load(s.render.filepath); x = np.empty(W * H * 4, np.float32); im.pixels.foreach_get(x); ims.append(x.reshape(H, W, 4)); print("POSE", n, "%.0fs" % (time.time() - t), flush=True)
    x = np.concatenate([np.concatenate(ims[4:], 1), np.concatenate(ims[:4], 1)], 0); im = bpy.data.images.new("folha", x.shape[1], x.shape[0]); im.pixels.foreach_set(x.ravel()); im.filepath_raw = os.path.join(DIR, "faceless-monstro-poses.png"); im.file_format = "PNG"; im.save(); print("FOTO poses", im.filepath_raw)


for q in QUAIS:
    if q != "nada": poses() if q == "poses" else foto(q)
