"""sombra_tex.py — UVs, baked procedural textures, painted fur-card strips, final materials, exports and the rig JSON
for O Sombra (called by sombra_param.py). Story: NOITE-SOMBRA

Texture sets (S x S, default 1024), per material slot <m> in pelo casaco mascara olhos botas metal gorro:
  sombra_<m>_cor.png (sRGB) · sombra_<m>_normal.png (tangent, OpenGL +Y) · sombra_<m>_rugosidade.png (R = G = roughness,
  B = metalness: the glTF metallicRoughness layout, and a plain roughness map in R for Roblox) · sombra_olhos_emissivo.png
Masks: mascara_<variante>_{cor,normal,rugosidade}.png.
Fur clumps share the card strips of their material's atlas (u >= UMAX): those pixels are painted here (strands along v,
frost tips), everything else is baked from node formulas in Cycles.
"""
import os, json, math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from noite_comum import Tree, Nd, lin, save_png
import sombra_geo as SG

MATS = SG.MATS


def sel(code, k):
    return (code - float(k)).abs().lt(0.5)


# ------------------------------------------------------------------ shaders (return colour, rough-metal, height) ----------
def sh_pelo(T, P, A, var):
    """v3: soot-black skin (head/neck), leathery grey-black torso with ribs and a knobbly spine (seen through the coat's
    holes), bony grey hands/forearms with knuckles, glossy black hooked talons. Frost only as faint dust."""
    x, y, z = P; code, G, B = A
    n1 = T.noise(T.vec(x * 24.0, y * 24.0, z * 3.0), 3.0, 4.0, 0.6)
    ao = T.ao(0.35, 12)
    pele = T.mul(lin((14, 13, 15)), n1 * 0.8 + 0.5)
    frost = T.noise(T.vec(x * 14.0, y * 14.0, z * 2.5), 2.5, 4.0).ss(0.64, 0.78) * 0.35
    pele = T.mix(frost, pele, lin((86, 92, 104)))
    # ribs (bands along z, curving with |x|) + spine knobs on the back
    rib = ((z * 24.0 + x.abs() * 4.0).sin() * 0.5 + 0.5) ** 3.0 * z.ss(8.2, 8.6) * (1.0 - z.ss(9.7, 10.0))
    sp = ((z * 28.0).sin() * 0.5 + 0.5) ** 4.0 * (1.0 - x.abs().ss(0.02, 0.07))
    bone = (rib + sp).clamp()
    skin = T.mul(lin((30, 28, 31)), n1 * 0.6 + 0.6)
    costela = T.mix(bone, T.mul(skin, 0.55), lin((74, 70, 70)))
    vor = T.voronoi(T.vec(x, y, z), 70.0)
    mao = T.mul(lin((40, 37, 39)), vor.ss(0.0, 0.6) * 0.45 + 0.6)
    knuckle = ((z * 9.0 + y * 3.0).sin() * 0.5 + 0.5) ** 6.0
    mao = T.mix(knuckle * 0.6, mao, lin((78, 74, 72)))
    garra = T.mix(G.ss(0.15, 0.95), lin((8, 7, 7)), lin((36, 32, 30)))
    garra = T.mul(garra, T.noise(T.vec(x * 3.0, y * 3.0, z * 40.0), 2.0, 3.0) * 0.3 + 0.85)
    s3, s4, s6 = sel(code, 3), sel(code, 4), sel(code, 6)
    c = T.mix(s3, pele, mao); c = T.mix(s4, c, garra); c = T.mix(s6, c, costela)
    c = T.mul(c, ao * 0.7 + 0.3)
    r = 0.8 - s3 * 0.2 - s4 * (0.62 - G * 0.1) - s6 * 0.25
    h = n1 * 0.6 * (1.0 - s3 - s4 - s6) + s3 * (vor.ss(0.0, 0.5) * 0.5 + knuckle * 0.6) + s4 * T.noise(T.vec(x * 4.0, y * 4.0, z * 60.0), 3.0, 2.0) * 0.3 \
        + s6 * (bone * 1.4 + n1 * 0.2)
    return c, T.vec(r, r, 0.0), h


def sh_casaco(T, P, A, var):
    """v3: rotten, desaturated wine/black velvet: big black rot blotches, mould, worn pile, burnt holes/hem (attribute G)
    with charred cores, and frost creeping up from the hem."""
    x, y, z = P; code, G, B = A
    v = T.vec(x, y, z)
    n = T.noise(v, 1.6, 6.0, 0.62)
    c = T.mix(n.ss(0.3, 0.72), lin((14, 7, 9)), lin((46, 13, 19)))
    pile = T.noise(T.vec(x * 2.0, y * 2.0, z * 9.0), 5.0, 4.0)
    c = T.mul(c, pile * 0.5 + 0.72)
    wear = T.noise(T.vec(x + 3.0, y, z), 4.5, 4.0).ss(0.6, 0.72)
    c = T.mix(wear * 0.6, c, lin((58, 40, 40)))
    rot = T.noise(T.vec(x + 7.0, y, z), 2.2, 5.0).ss(0.52, 0.66)
    c = T.mix(rot * 0.85, c, lin((9, 8, 8)))
    mould = T.noise(T.vec(x - 2.0, y, z * 1.4), 6.0, 5.0).ss(0.66, 0.74) * rot
    c = T.mix(mould * 0.6, c, lin((34, 38, 30)))
    patch = T.noise(T.vec(x - 5.0, y, z), 2.6, 5.0).ss(0.66, 0.74)
    b = (G * 1.15 + patch * 0.9 + (T.noise(v, 7.0, 4.0) - 0.5) * 0.5).clamp()
    c = T.mix(b.ss(0.2, 0.45), c, lin((30, 16, 12)))
    c = T.mix(b.ss(0.45, 0.75), c, lin((8, 6, 6)))
    frostz = (1.0 - z.ss(3.0, 5.4)) * T.noise(T.vec(x * 3.0, y * 3.0, z * 3.0), 9.0, 4.0).ss(0.45, 0.65)
    c = T.mix(frostz * 0.8, c, lin((150, 158, 172)))
    forro = T.mul(lin((14, 7, 9)), n * 0.6 + 0.6)
    s2 = sel(code, 2)
    c = T.mix(s2, c, forro)
    c = T.mul(c, T.ao(0.5, 12) * 0.75 + 0.25)
    r = (0.78 + pile * 0.15 - wear * 0.1 + b * 0.1 - s2 * 0.1 - frostz * 0.35).clamp()
    weave = T.noise(T.vec(x * 3.0, y * 3.0, z * 3.0), 60.0, 2.0)
    fold = T.wave(T.vec(x, y, z * 0.15), 3.0, 4.0, 2.0, "X") * 0.4
    h = weave * 0.25 + pile * 0.3 + fold - b * 0.5 - rot * 0.2 + frostz * 0.3
    return c, T.vec(r, r, 0.0), h


def sh_botas(T, P, A, var):
    x, y, z = P; code, G, B = A
    v = T.vec(x, y, z)
    n = T.noise(v, 3.5, 5.0)
    c = T.mix(n.ss(0.3, 0.7), lin((46, 29, 18)), lin((74, 48, 31)))
    scuff = T.noise(v, 7.0, 4.0).ss(0.6, 0.72)
    c = T.mix(scuff * 0.75, c, lin((122, 92, 66)))
    crease = T.wave(T.vec(x, y, z), 6.0, 5.0, 2.0, "Z").ss(0.85, 1.0)
    c = T.mix(crease * 0.6, c, lin((28, 18, 12)))
    mud = (1.0 - z.ss(0.14, 0.5)) * T.noise(v, 5.0, 4.0).ss(0.35, 0.6)
    c = T.mix(mud * 0.85, c, lin((58, 50, 41)))
    s2, s3 = sel(code, 2), sel(code, 3)
    c = T.mix(s2, c, T.mul(lin((24, 21, 19)), n * 0.5 + 0.7))
    c = T.mix(s3, c, T.mul(lin((40, 25, 16)), n * 0.6 + 0.6))
    c = T.mul(c, T.ao(0.3, 12) * 0.7 + 0.3)
    r = (0.48 + scuff * 0.25 + mud * 0.3 + s2 * 0.35).clamp()
    grain = T.voronoi(T.vec(x, y, z), 110.0)
    h = grain * 0.25 - crease * 0.6 + scuff * 0.1
    return c, T.vec(r, r, 0.0), h


def sh_metal(T, P, A, var):
    x, y, z = P; code, G, B = A
    v = T.vec(x, y, z)
    n = T.noise(v, 6.0, 4.0)
    belt = T.mix(T.noise(v, 10.0, 3.0).ss(0.6, 0.75), T.mul(lin((30, 21, 17)), n * 0.5 + 0.75), lin((72, 52, 40)))
    tarn = T.noise(v, 14.0, 4.0).ss(0.45, 0.72)
    brass = T.mix(tarn, lin((176, 128, 60)), lin((84, 60, 30)))
    pat = T.noise(T.vec(x + 3.0, y, z), 22.0, 3.0).ss(0.68, 0.78) * sel(code, 3)
    brass = T.mix(pat * 0.8, brass, lin((66, 90, 70)))
    isb = sel(code, 2) + sel(code, 3)
    c = T.mix(isb, belt, brass)
    c = T.mul(c, T.ao(0.2, 12) * 0.6 + 0.4)
    r = 0.62 * (1.0 - isb) + isb * (0.3 + tarn * 0.3 + pat * 0.3)
    m = isb * (1.0 - pat * 0.9)
    h = T.voronoi(v, 90.0) * 0.3 * (1.0 - isb) + T.noise(v, 30.0, 2.0) * 0.2 * isb
    return c, T.vec(r, r, m), h


def sh_gorro(T, P, A, var):
    x, y, z = P; code, G, B = A
    v = T.vec(x, y, z)
    n = T.noise(T.vec(x + 2.0, y, z), 2.6, 5.0, 0.6)
    c = T.mix(n.ss(0.35, 0.7), lin((20, 8, 10)), lin((54, 15, 21)))
    torn = T.noise(v, 6.0, 4.0).ss(0.64, 0.7) * G.ss(0.3, 0.6)
    c = T.mix(torn, c, lin((22, 7, 9)))
    c = T.mix(T.noise(v, 9.0, 3.0).ss(0.62, 0.74) * 0.5, c, lin((60, 40, 40)))
    c = T.mix(T.noise(T.vec(x + 7.0, y, z), 2.2, 5.0).ss(0.55, 0.68) * 0.8, c, lin((9, 8, 8)))
    band = T.mul(lin((66, 62, 58)), n * 0.5 + 0.7)
    pom = T.mul(lin((84, 80, 76)), n * 0.4 + 0.75)
    c = T.mix(sel(code, 2), c, band); c = T.mix(sel(code, 3), c, pom)
    c = T.mul(c, T.ao(0.3, 12) * 0.6 + 0.4)
    r = 0.88 - torn * 0.0
    h = T.noise(T.vec(x * 3.0, y * 3.0, z * 3.0), 55.0, 2.0) * 0.3 - torn * 0.5 + T.wave(v, 4.0, 5.0, 2.0, "Z") * 0.25
    return c, T.vec(r, r, 0.0), h


def sh_mascara(T, P, A, var):
    """Porcelain mask in mask-local rest coords from the 'param' UV: x = u - 0.5, z = v - 0.65."""
    code, G, B = A
    u, v = T.uv("param")
    x = u - 0.5; z = v - 0.65
    xr = SG.m_outline(SG.PHI_S)[0]
    q = x * (1.0 / xr)
    zs = -0.20 + q * q * 0.30 - q * q * q * q * 0.02
    dz = (z - zs).abs()
    inmouth = 1.0 - x.abs().ss(xr - 0.03, xr)
    ao = T.ao(0.15, 12)
    dirt = T.noise(T.vec(x * 3.0, z * 3.0, 0.3), 4.0, 5.0)
    c = T.mix(dirt.ss(0.55, 0.8) * 0.55, lin((226, 220, 208)), lin((168, 152, 128)))
    c = T.mul(c, ao * 0.55 + 0.45)
    big = 1.0 if var != "costurada" else 0.45
    # cracks: voronoi edges on distorted coords, only in some cells
    dist = T.noise(T.vec(x * 2.0, z * 2.0, 1.7), 3.0, 3.0)
    cv = T.n("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
    T.feed(T.vec(x * 5.5 + dist * 0.6, z * 5.5 + dist * 0.4, 0.5), cv.inputs["Vector"]); cv.inputs["Scale"].default_value = 1.0
    edge = Nd(T, cv.outputs["Distance"])
    region = T.noise(T.vec(x * 2.5, z * 2.5, 5.1), 2.0, 2.0).ss(0.52 - 0.08 * big, 0.6 - 0.08 * big)
    crack = (1.0 - edge.ss(0.0, 0.05)) * region
    wob = (T.noise(T.vec(x, z * 6.0, 2.2), 3.0, 3.0) - 0.5) * 0.035
    center = (1.0 - (x + wob).abs().ss(0.002, 0.007)) * (z.ss(-0.08 - 0.5 * big, -0.02 - 0.5 * big))
    crack = (crack + center).clamp()
    c = T.mix(crack, c, lin((12, 10, 10)))
    seep = (1.0 - edge.ss(0.0, 0.11)) * region * 0.55                      # tar seeping out of the cracks
    c = T.mix(seep, c, lin((40, 36, 34)))
    # eye sockets: dark holes with a red halo + blood tears
    ex = x.abs() - 0.155; ez = z - 0.125
    ca, sa = math.cos(-0.38), math.sin(-0.38)
    rx_ = ex * ca - ez * sa; rz_ = ex * sa + ez * ca
    e = (rx_ * (1 / 0.10)) * (rx_ * (1 / 0.10)) + (rz_ * (1 / 0.054)) * (rz_ * (1 / 0.054))
    hole = 1.0 - e.ss(0.55, 0.95)
    halo = (1.0 - e.ss(0.9, 2.2)) * (1.0 - hole)
    c = T.mix(halo * 0.75, c, lin((34, 28, 28)))   # soot around the hollow
    c = T.mix(hole, c, lin((3, 3, 3)))
    dn = T.noise(T.vec(x * 9.0, 1.3, 0.0), 2.0, 2.0)
    tear_len = 0.22 + dn * 0.18 + 0.12 * big
    tw = 0.010 + (z - 0.09).abs() * 0.02                                   # black tar runs widen as they fall
    tear = (1.0 - (x.abs() - 0.14 - (dn - 0.5) * 0.05).abs().ss(tw, tw + 0.012)) * z.lt(0.09) * (z - (0.09 - tear_len)).gt(0.0)
    tear2 = (1.0 - (x.abs() - 0.185 - (dn - 0.5) * 0.03).abs().ss(0.006, 0.014)) * z.lt(0.08) * (z - (0.08 - tear_len * 0.6)).gt(0.0)
    tar = (tear + tear2).clamp()
    c = T.mix(tar, c, lin((5, 5, 6)))
    # smile: cut + red thread stitches
    cut = (1.0 - dz.ss(0.004, 0.010)) * inmouth
    fr = ((x * (1 / 0.042) + 0.5).fract() - 0.5).abs() * 0.042
    st = (1.0 - fr.ss(0.0045, 0.0085)) * (1.0 - dz.ss(0.028, 0.036)) * inmouth
    if var == "rasgando":
        st = st * (1.0 - x.ss(-0.04, 0.04)) + st * x.ss(-0.04, 0.04) * (1.0 - dz.ss(0.0, 0.014)) * T.noise(T.vec(x * 30.0, 0.5, 0.0), 2.0, 1.0).gt(0.55)
    if var == "mandibula":
        st = st * 0.0
    stain = (1.0 - dz.ss(0.0, 0.05 + 0.04 * big)) * inmouth * (T.noise(T.vec(x * 6.0, z * 6.0, 3.0), 3.0, 3.0) * 0.6 + 0.4)
    drip = (1.0 - fr.ss(0.003, 0.009)) * (zs - z).gt(0.0) * (1.0 - (zs - z).ss(0.0, 0.05 + 0.1 * dn)) * inmouth   # tar under each stitch
    c = T.mix(stain * (0.45 + 0.35 * big), c, lin((10, 9, 9)))
    c = T.mix(drip, c, lin((5, 5, 6)))
    c = T.mix(cut, c, lin((6, 5, 5)))
    c = T.mix(st, c, lin((178, 16, 22)))
    # cavity + teeth regions
    s2, s3 = sel(code, 2), sel(code, 3)
    cav = T.mix(G.ss(0.0, 0.5), lin((22, 18, 20)), lin((3, 3, 4)))          # darkness, no flesh
    tooth = T.mix(G.ss(0.0, 0.7), lin((70, 64, 56)), lin((198, 192, 178)))
    c = T.mix(s2, c, cav); c = T.mix(s3, c, tooth)
    wet = (tar + drip).clamp()
    r = ((0.2 + dirt.ss(0.55, 0.8) * 0.3 + crack * 0.5 + hole * 0.5 + stain * 0.2) * (1.0 - wet) + wet * 0.08) * (1.0 - s2 - s3) + s2 * 0.7 + s3 * 0.3
    h = (-crack * 1.6 - cut * 1.2 + st * 1.0 + dirt * 0.1 + wet * 0.5) * (1.0 - s2 - s3)
    return c, T.vec(r, r, 0.0), h


def sh_olhos(T, P, A, var):
    x, y, z = P
    M = SG.mask_frame()
    cs = [M @ SG.eye_local(s) for s in (1, -1)]
    d = None
    for cc in cs:
        dd = ((x - cc.x) * (x - cc.x) + (z - cc.z) * (z - cc.z)).sqrt()
        d = dd if d is None else d.min(dd)
    core = 1.0 - d.ss(0.0, 0.05)
    c = T.mix(core, lin((200, 14, 10)), lin((255, 170, 120)))
    return c, T.vec(0.3, 0.3, 0.0), core * 0.0


SH = {"Pelo": sh_pelo, "Casaco": sh_casaco, "Mascara": sh_mascara, "Olhos": sh_olhos, "Botas": sh_botas, "Metal": sh_metal, "Gorro": sh_gorro}


# ------------------------------------------------------------------ bake machinery --------------------------------------
def bake_set(o, specs, S, kind):
    """specs: [(slot material name, shader fn, variant, image)] in slot order. kind: 'cor' | 'rug' | 'nrm'.
    Every slot gets a bake material with its own target image; one Cycles bake fills all of them."""
    keep = list(o.data.materials)
    bms = []
    for mname, fn, var, img in specs:
        m = bpy.data.materials.new(f"_bake_{kind}_{mname}"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial"); T = Tree(nt)
        P = T.pos()
        col, alpha = T.attr("base"); A = T._sep(col.o)
        A = (A[0] * 16.0, A[1], A[2])
        c, rm, h = fn(T, P, A, var)
        if kind == "nrm":
            bump = T.n("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.6; bump.inputs["Distance"].default_value = 0.004
            T.feed(h, bump.inputs["Height"]); bs = T.n("ShaderNodeBsdfPrincipled"); nt.links.new(bump.outputs[0], bs.inputs["Normal"])
            nt.links.new(bs.outputs[0], out.inputs[0])
        else:
            em = T.n("ShaderNodeEmission"); T.feed(c if kind == "cor" else rm, em.inputs["Color"]); nt.links.new(em.outputs[0], out.inputs[0])
        tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img; nt.nodes.active = tex
        bms.append(m)
    for k, m in enumerate(bms): o.data.materials[k] = m      # (materials.clear() would reset every face to slot 0)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    sc = bpy.context.scene; sc.cycles.samples = 16 if kind == "cor" else 1
    bpy.ops.object.bake(type="NORMAL" if kind == "nrm" else "EMIT", margin=6, use_clear=True, uv_layer="UVMap", normal_space="TANGENT")
    for k, m in enumerate(keep): o.data.materials[k] = m
    for m in bms: bpy.data.materials.remove(m)


def new_img(name, S, noncolor):
    img = bpy.data.images.new(name, S, S, alpha=False)
    if noncolor: img.colorspace_settings.name = "Non-Color"
    return img


def is_clump(me, p, uvp):
    mname = me.materials[p.material_index].name
    if mname not in SG.UMAX: return False
    return all(uvp.data[li].uv.x >= SG.UMAX[mname] - 1e-4 for li in p.loop_indices)


def unwrap(o, region_scale=True):
    me = o.data
    uv = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    par = me.uv_layers["param"]
    for li in range(len(me.loops)): uv.data[li].uv = par.data[li].uv
    me.uv_layers.active = uv; uv.active_render = True
    clump = [is_clump(me, p, par) for p in me.polygons]
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    for k, m in enumerate(me.materials):
        idx = [p.index for p in me.polygons if p.material_index == k and not clump[p.index]]
        if not idx: continue
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="DESELECT"); bpy.ops.object.mode_set(mode="OBJECT")
        for i in idx: me.polygons[i].select = True
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.006, area_weight=0.0, scale_to_bounds=True)
        bpy.ops.object.mode_set(mode="OBJECT")
        uvl = me.uv_layers["UVMap"]
        if region_scale and m.name in SG.UMAX:
            um = SG.UMAX[m.name] - 0.012
            for i in idx:
                for li in me.polygons[i].loop_indices:
                    u_, v_ = uvl.data[li].uv; uvl.data[li].uv = (0.006 + u_ * um, 0.006 + v_ * 0.988)
    return clump


# ------------------------------------------------------------------ card strips (numpy) --------------------------------
def _smooth1d(rs, n, cells, amp=1.0):
    """smooth random curve over n samples with ~cells bumps (sum of a few random sines), roughly in [-amp, amp]"""
    u = np.arange(n) / max(n, 1); out = np.zeros(n)
    for k in range(1, 4):
        out += np.sin(2 * np.pi * (u * cells * k * rs.uniform(0.7, 1.3) + rs.uniform(0, 1))) / k
    return out / 1.8 * amp


def paint_strips(cor, nrm, rug, mname, S, seed):
    """v3 MATTED fur cards (the v2 strands read as striped feathers): each strip is painted as a few wet, clumped masses
    (low-frequency) with only a faint strand grain, dark roots, a noise-ragged end (beyond it the card goes black, which
    reads like alpha on an opaque card), darker card edges, and frost only on a few tips."""
    rs = np.random.RandomState(seed)
    PAL = {   # root, mid, tip, frost tip, background, roughness
        "geada": ((5, 5, 6), (17, 16, 19), (30, 29, 34), (118, 126, 140), (3, 3, 4), 0.78),
        "geada2": ((6, 5, 5), (20, 17, 17), (34, 30, 30), (104, 110, 122), (3, 3, 3), 0.8),
        "cabelo": ((4, 4, 5), (13, 12, 15), (20, 19, 23), (60, 64, 72), (2, 2, 3), 0.32),
        "cinza": ((16, 14, 13), (58, 53, 49), (84, 80, 76), (150, 156, 166), (8, 7, 7), 0.85),
        "cinza2": ((14, 12, 11), (48, 43, 40), (72, 68, 64), (140, 146, 156), (7, 6, 6), 0.85),
        "branco": ((30, 28, 26), (74, 70, 66), (96, 92, 88), (150, 156, 166), (16, 15, 14), 0.88)}
    for kind, (u0, u1) in SG.STRIPS[mname].items():
        x0, x1 = int(u0 * S), int(math.ceil(u1 * S))
        w = x1 - x0
        if w <= 2: continue
        H = S
        root, mid, tip, frost, bg, rgh0 = (np.array(c, float) if isinstance(c, tuple) else c for c in PAL[kind])
        v = ((np.arange(H) + 0.5) / H)[:, None]
        uu = (np.arange(w) + 0.5) / w
        third = (uu * 3) % 1.0                           # the card has 3 columns across (edge-ridge-edge)
        mass = _smooth1d(rs, w, 9.0) * 0.5 + 0.5         # clumps across the card
        grain = np.convolve(rs.rand(w), np.ones(3) / 3, "same")
        end = np.clip(0.78 + _smooth1d(rs, w, 13.0, 0.16) + (rs.rand(w) - 0.5) * 0.05, 0.5, 0.99)[None, :]
        # strands of a clump twist slightly along v
        wob = np.sin(v * rs.uniform(5, 9) + uu[None, :] * 20) * 0.04
        prof = np.clip(mass[None, :] + wob, 0, 1)
        lit = 0.62 + 0.5 * prof ** 1.5 + (grain[None, :] - 0.5) * 0.16
        cc = root + (mid - root) * np.clip(v / 0.35, 0, 1)[..., None]
        tt = np.clip((v - 0.6) / 0.35, 0, 1)
        cc = cc * (1 - tt[..., None]) + tip * tt[..., None]
        cc = cc * lit[..., None]
        fr_mask = (_smooth1d(rs, w, 17.0) > 0.55)[None, :] * np.clip((v - (end - 0.1)) / 0.1, 0, 1)
        cc = cc * (1 - fr_mask[..., None] * 0.85) + frost * fr_mask[..., None] * 0.85
        inside = (v < end).astype(float)
        edge = np.clip(np.minimum(third, 1 - third) / 0.22, 0, 1)[None, :]
        shade = (0.45 + 0.55 * edge) * (1 - 0.25 * v)
        cols = cc * (inside * shade)[..., None] + bg * (1 - inside)[..., None]
        cols = np.clip(cols, 0, 255) / 255.0
        hgt = prof * inside + grain[None, :] * 0.15 * inside
        gx = np.gradient(hgt, axis=1); gy = np.gradient(hgt, axis=0)
        k = 1.0
        nx, ny, nz = -gx * k, -gy * k * 0.3, np.ones_like(hgt)
        ln = np.sqrt(nx * nx + ny * ny + nz * nz)
        nm = np.stack([nx / ln, ny / ln, nz / ln], -1) * 0.5 + 0.5
        rough = np.clip(rgh0 + (1 - inside) * 0.1 - prof * 0.06 - fr_mask * 0.2, 0, 1)
        cor[:, x0:x1, :3] = cols; nrm[:, x0:x1, :3] = nm
        rug[:, x0:x1, 0] = rough; rug[:, x0:x1, 1] = rough; rug[:, x0:x1, 2] = 0.0


def img_np(img):
    a = np.empty(img.size[0] * img.size[1] * 4, np.float32); img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)


def np_img(img, a):
    img.pixels.foreach_set(a.astype(np.float32).ravel()); img.update()


def final_material(name, cor, nrm, rug, emis=None, emis_strength=1.0):
    m = bpy.data.materials.get(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); b = nt.nodes.new("ShaderNodeBsdfPrincipled"); nt.links.new(b.outputs[0], out.inputs[0])
    b.inputs["Specular IOR Level"].default_value = 0.5
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = cor; nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    tr = nt.nodes.new("ShaderNodeTexImage"); tr.image = rug; sp = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tr.outputs["Color"], sp.inputs[0]); nt.links.new(sp.outputs[1], b.inputs["Roughness"]); nt.links.new(sp.outputs[2], b.inputs["Metallic"])
    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = nrm; nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
    if emis is not None:
        te = nt.nodes.new("ShaderNodeTexImage"); te.image = emis
        nt.links.new(te.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = emis_strength
    return m


def bake_object(o, slot_specs, S, prefix, TEX, paint=True):
    """Bake colour / rough-metal / normal for every slot of o; paint card strips; save PNGs; return {slot: (cor, nrm, rug)}."""
    tmp = o.copy(); tmp.data = o.data.copy(); bpy.context.scene.collection.objects.link(tmp)
    tmp.modifiers.clear(); tmp.parent = None; tmp.matrix_world = o.matrix_world.copy()
    me = tmp.data; par = me.uv_layers["param"]
    kill = [p.index for p in me.polygons if is_clump(me, p, par)]
    if kill:
        bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.faces[i] for i in kill], context="FACES"); bm.to_mesh(me); bm.free()
    hidden = [ob for ob in bpy.context.scene.objects if ob is not tmp and ob.type == "MESH" and not ob.hide_render]
    for ob in hidden: ob.hide_render = True   # AO must not see the original surfaces sitting on top of the copy
    imgs = {}
    for mname, var, key in slot_specs:
        imgs[mname] = (new_img(f"{key}_cor", S, False), new_img(f"{key}_normal", S, True), new_img(f"{key}_rugosidade", S, True))
    for kind, k in (("cor", 0), ("nrm", 1), ("rug", 2)):
        bake_set(tmp, [(mn, SH[mn], var, imgs[mn][k]) for mn, var, key in slot_specs], S, kind)
    bpy.data.objects.remove(tmp)
    for ob in hidden: ob.hide_render = False
    out = {}
    for mname, var, key in slot_specs:
        cor, nrm, rug = imgs[mname]
        if paint and mname in SG.STRIPS:
            a, b, c = img_np(cor), img_np(nrm), img_np(rug)
            # colour pixels of a byte sRGB image are display-referred values: the strip colours are sRGB already
            paint_strips(a, b, c, mname, S, seed=len(mname) * 7 + 3)
            np_img(cor, a); np_img(nrm, b); np_img(rug, c)
        for img, suf in ((cor, "cor"), (nrm, "normal"), (rug, "rugosidade")):
            save_png(img, os.path.join(TEX, f"{key}_{suf}.png"))
        out[mname] = (cor, nrm, rug)
    return out


# ------------------------------------------------------------------ rest pose JSON -------------------------------------
C = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))   # Blender (x, y, z) -> Roblox / glTF (x, z, -y)


def to_roblox(M4):
    R = C @ M4.to_3x3() @ C.transposed(); t = C @ M4.translation
    out = Matrix.Identity(4)
    for i in range(3):
        for j in range(3): out[i][j] = R[i][j]
        out[i][3] = t[i]
    return out


def cf(M):
    return [M[0][3], M[1][3], M[2][3], M[0][0], M[0][1], M[0][2], M[1][0], M[1][1], M[1][2], M[2][0], M[2][1], M[2][2]]


def rig_json(rig, path):
    bones = []
    for b in rig.data.bones:
        Mw = to_roblox(b.matrix_local)
        Ml = (to_roblox(b.parent.matrix_local).inverted() @ Mw) if b.parent else Mw
        bones.append({"nome": b.name, "pai": b.parent.name if b.parent else None,
                      "cabeca_blender": [round(x, 5) for x in b.head_local], "cauda_blender": [round(x, 5) for x in b.tail_local],
                      "comprimento": round(b.length, 5),
                      "cframe_modelo_roblox": [round(x, 6) for x in cf(Mw)], "cframe_local_roblox": [round(x, 6) for x in cf(Ml)]})
    d = {"modelo": "O Sombra", "altura_studs": round(max(b.tail_local.z for b in rig.data.bones) * 0.86, 2), "unidade": "stud (1 unidade Blender)",
         "eixos": "Roblox: x = direita do personagem, y = cima, z = trás (frente = -Z). Blender: frente +Y, cima +Z. Conversão (x, y, z)_b -> (x, z, -y)_r.",
         "nota": "CFrame do osso como o exportador glTF grava (eixo Y local do osso = ao longo do osso). cframe_local_roblox = relativo ao pai; "
                 "cframe_modelo_roblox = relativo à origem do modelo (pés em y = 0). Conferir com a sonda (o upload pode girar o modelo).",
         "ossos": bones}
    json.dump(d, open(path, "w"), indent=1, ensure_ascii=False)
    return d


# ------------------------------------------------------------------ driver ---------------------------------------------
def run(corpo, MASKS, rig, S, TEX, OUT, FONTE, state):
    rig.data.pose_position = "REST"
    sc = bpy.context.scene
    unwrap(corpo)
    slots = [(m.name, "costurada", "sombra_" + m.name.lower()) for m in corpo.data.materials]
    imgs = bake_object(corpo, slots, S, "sombra", TEX)
    # eyes: emissive mask = brightness of the eye colour
    ecor = imgs["Olhos"][0]; a = img_np(ecor)
    em = bpy.data.images.new("sombra_olhos_emissivo", S, S); e = np.ones_like(a)
    lum = np.clip(a[..., 0] * 0.6 + a[..., 1] * 0.4, 0, 1); e[..., 0] = e[..., 1] = e[..., 2] = np.clip(0.55 + lum * 0.6, 0, 1)
    np_img(em, e); save_png(em, os.path.join(TEX, "sombra_olhos_emissivo.png"))
    for m in corpo.data.materials:
        cor, nrm, rug = imgs[m.name]
        final_material(m.name, cor, nrm, rug, emis=(ecor if m.name == "Olhos" else None), emis_strength=1.0)
    # masks: their own material + textures each
    for var, o in MASKS.items():
        unwrap(o, region_scale=False)
        mm = bpy.data.materials.new("Mascara_" + var); mm.use_nodes = True
        o.data.materials.clear(); o.data.materials.append(bpy.data.materials["Mascara"])
        mi = bake_object(o, [("Mascara", var, "mascara_" + var)], S, "mascara_" + var, TEX, paint=False)
        o.data.materials.clear(); o.data.materials.append(mm)
        final_material(mm.name, *mi["Mascara"])
        o.hide_render = True
    # source blend (single skinned mesh, 7 slots) ------------------------------------------------------------------
    rig.data.pose_position = "POSE"
    rj = rig_json(rig, os.path.join(OUT, "sombra_rig.json"))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(FONTE, "sombra.blend"), compress=True)
    export_all(corpo, MASKS, rig, OUT, state, rj)


def export_all(corpo, MASKS, rig, OUT, state, rj):
    sc = bpy.context.scene
    # body: split per material slot on a copy (Roblox: one SurfaceAppearance per MeshPart), same armature
    cp = corpo.copy(); cp.data = corpo.data.copy(); sc.collection.objects.link(cp)
    bpy.ops.object.select_all(action="DESELECT"); cp.select_set(True); bpy.context.view_layer.objects.active = cp
    bpy.ops.mesh.separate(type="MATERIAL")
    parts = list(bpy.context.selected_objects)
    info_parts = {}
    for ob in parts:
        used = {p.material_index for p in ob.data.polygons}
        keep = ob.data.materials[min(used)]
        ob.name = ob.data.name = "Sombra_" + keep.name
        ob.data.materials.clear(); ob.data.materials.append(keep)
        for p in ob.data.polygons: p.material_index = 0
        for uvn in [u.name for u in ob.data.uv_layers if u.name != "UVMap"]: ob.data.uv_layers.remove(ob.data.uv_layers[uvn])
        for a in [a.name for a in ob.data.color_attributes]: ob.data.color_attributes.remove(ob.data.color_attributes[a])
        pts = [v.co for v in ob.data.vertices]
        info_parts[ob.name] = {"tris": sum(len(p.vertices) - 2 for p in ob.data.polygons),
                               "caixa_min_blender": [round(min(p[i] for p in pts), 3) for i in range(3)],
                               "caixa_max_blender": [round(max(p[i] for p in pts), 3) for i in range(3)]}
    bpy.ops.object.select_all(action="DESELECT")
    for ob in parts: ob.select_set(True)
    rig.select_set(True)
    glb = os.path.join(OUT, "sombra_corpo.glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
                              export_skins=True, export_animations=False, export_cameras=False, export_lights=False,
                              export_image_format="JPEG", export_jpeg_quality=88, export_def_bones=False)
    for ob in parts: bpy.data.objects.remove(ob)
    # masks: rigid, world placement = where they sit on the head
    head = rig.data.bones["Head"]
    info_masks = {}
    for var, o in MASKS.items():
        o.hide_render = False
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        keep_uv = [u.name for u in o.data.uv_layers if u.name != "UVMap"]
        dup = o.copy(); dup.data = o.data.copy(); sc.collection.objects.link(dup)
        for uvn in keep_uv: dup.data.uv_layers.remove(dup.data.uv_layers[uvn])
        for a in [a.name for a in dup.data.color_attributes]: dup.data.color_attributes.remove(dup.data.color_attributes[a])
        bpy.ops.object.select_all(action="DESELECT"); dup.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"mascara_{var}.glb"), export_format="GLB", use_selection=True,
                                  export_yup=True, export_apply=False, export_image_format="JPEG", export_jpeg_quality=88)
        pts = [v.co for v in dup.data.vertices]
        lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
        cen = (lo + hi) / 2
        rel = to_roblox(head.matrix_local).inverted() @ (C @ cen)
        info_masks[var] = {"tris": sum(len(p.vertices) - 2 for p in dup.data.polygons),
                           "tamanho_roblox": [round(x, 3) for x in (hi.x - lo.x, hi.z - lo.z, hi.y - lo.y)],
                           "centro_caixa_relativo_osso_Head_roblox": [round(x, 4) for x in rel]}
        bpy.data.objects.remove(dup); o.hide_render = True
    info = {"modelo": "O Sombra", "historia": "NOITE-SOMBRA", "tris_corpo": state["tris"], "influencias_max": state["inf_max"],
            "altura_studs": round(max(v.co.z for v in corpo.data.vertices) * 0.86, 2), "frente": "Blender +Y = Roblox -Z (antes do upload)", "partes_corpo": info_parts,
            "mascaras": info_masks, "ossos": [b["nome"] for b in rj["ossos"]],
            "texturas": "assets/exportado/texturas/sombra_<material>_{cor,normal,rugosidade}.png 1024 (normal OpenGL; rugosidade R=G, B=metal) + sombra_olhos_emissivo.png",
            "olhos": "a máscara emissiva pode não sobreviver ao upload: no jogo, Sombra_Olhos Material = Neon, cor vermelha (+ PointLight)"}
    json.dump(info, open(os.path.join(OUT, "sombra_info.json"), "w"), indent=1, ensure_ascii=False)
    print("EXPORTED", json.dumps({k: v["tris"] for k, v in info_parts.items()}), json.dumps({k: v["tris"] for k, v in info_masks.items()}))
