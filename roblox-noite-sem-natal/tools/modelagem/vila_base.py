"""vila_base.py — COPIED from roblox-wild-waters/tools/modelagem/wild_comum.py (unchanged helpers) for the NOITE SEM NATAL
village kit (casa_param.py, props_param.py). Story: NOITE-VILA. The night stage lives in casa_param/props_param.

Pieces:
  Geo      accumulates verts/faces (+ per-face 'param' UVs, per-face material index, per-vertex RGBA 'base'
           colour attribute) and turns them into one Blender mesh object.
  Tree/Nd  a tiny expression DSL over Cycles shader nodes (Nd + Nd -> Math node ...), so procedural textures are
           written like formulas and then BAKED to images (bake_emit / bake_normal). Blender 4.0 Ubuntu build
           has no OSL, hence nodes.
  stage_*  preview scene: Nishita sky + sun + water plane, Cycles CPU (no OIDN in this build -> no denoiser).
Units: 1 Blender unit = 1 stud. Front = +Y, up = +Z; glTF Y-up export -> Roblox front = -Z (LookVector).
"""
import math, os, bpy, bmesh
from mathutils import Vector, Matrix


def lin(c):
    """sRGB 0-255 triple -> linear RGBA."""
    f = lambda v: (v / 255) / 12.92 if v / 255 <= 0.04045 else (((v / 255) + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]), 1.0)


def reset():
    """Empty the startup scene in place. (wm.read_factory_settings from inside a --python script crashed Blender 4.0.2
    intermittently at startup: segfault in the interpreter right after the reload.) Run with --factory-startup."""
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras,
                 bpy.data.images, bpy.data.armatures, bpy.data.actions, bpy.data.curves):
        for d in list(coll): coll.remove(d)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.use_denoising = False
    sc.render.bake.margin = 8
    return sc


# ---------------------------------------------------------------- geometry -------------------------------------------
class Geo:
    def __init__(s):
        s.v, s.f, s.uv, s.mat, s.col = [], [], [], [], []

    def vert(s, p, col=(1, 1, 1, 1)):
        s.v.append(tuple(p)); s.col.append(tuple(col) if len(col) == 4 else (*col, 1.0)); return len(s.v) - 1

    def face(s, idx, uv=None, mat=0):
        s.f.append(tuple(idx)); s.uv.append(uv or [(0.0, 0.0)] * len(idx)); s.mat.append(mat)

    def loft(s, rings, col=(1, 1, 1, 1), mat=0, closed=True, cap0=False, cap1=False):
        """Quad strip between consecutive rings (lists of 3D points, same length). mat: int or f(i, j)->int.
        'param' UV = (ring index / n-1, point index / m). Caps are centre fans. Returns vertex index rings."""
        R = [[s.vert(p, col) for p in r] for r in rings]
        n, m = len(R), len(R[0]); segs = m if closed else m - 1
        for i in range(n - 1):
            for j in range(segs):
                j1 = (j + 1) % m
                mi = mat(i, j) if callable(mat) else mat
                s.face((R[i][j], R[i + 1][j], R[i + 1][j1], R[i][j1]),
                       [(i / (n - 1), j / m), ((i + 1) / (n - 1), j / m), ((i + 1) / (n - 1), (j + 1) / m), (i / (n - 1), (j + 1) / m)], mi)
        for flag, ring, pts in ((cap0, R[0], rings[0]), (cap1, R[-1], rings[-1])):
            if flag:
                c = s.vert(sum((Vector(p) for p in pts), Vector()) / len(pts), col)
                mi = mat(-1, -1) if callable(mat) else mat
                for j in range(m):
                    s.face((c, ring[j], ring[(j + 1) % m]), mat=mi)
        return R

    def box(s, c, size, col=(1, 1, 1, 1), mat=0, rot=None):
        """Axis box (optionally rotated by a Matrix) -> 6 quads."""
        hx, hy, hz = (v / 2 for v in size)
        P = [Vector((x, y, z)) for z in (-hz, hz) for y in (-hy, hy) for x in (-hx, hx)]
        if rot is not None: P = [rot @ p for p in P]
        return s.hexa([Vector(c) + p for p in P], col, mat)

    def hexa(s, P, col=(1, 1, 1, 1), mat=0):
        """8 corners in order (x-,y-,z-),(x+,y-,z-),(x-,y+,z-),(x+,y+,z-), then the same at z+."""
        I = [s.vert(p, col) for p in P]
        for q in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
            s.face([I[k] for k in q], mat=mat)
        return I

    def tube(s, path, radii, sides=8, col=(1, 1, 1, 1), mat=0, caps=True, up=Vector((0, 0, 1))):
        """Sweep a circle along a polyline (parallel-transport-lite frame)."""
        rings = []
        for k, p in enumerate(path):
            p = Vector(p)
            a = Vector(path[min(k + 1, len(path) - 1)]) - Vector(path[max(k - 1, 0)])
            t = a.normalized()
            ref = up if abs(t.dot(up)) < 0.95 else Vector((1, 0, 0))
            n1 = t.cross(ref).normalized(); n2 = t.cross(n1)
            r = radii[k] if isinstance(radii, (list, tuple)) else radii
            rings.append([p + r * (math.cos(2 * math.pi * j / sides) * n1 + math.sin(2 * math.pi * j / sides) * n2) for j in range(sides)])
        return s.loft(rings, col, mat, True, caps, caps)

    def sheet(s, G, off, col=(1, 1, 1, 1), mat=0, uv=None):
        """Thin closed solid from a point grid G[i][j]: faces at G +/- off(i, j) plus the rim.
        'param' UV = (i/(n-1), j/(m-1)) on both sides (fins: i = base->edge, j = front->back); uv(i, j) overrides it."""
        n, m = len(G), len(G[0])
        A = [[s.vert(Vector(G[i][j]) + off(i, j), col) for j in range(m)] for i in range(n)]
        B = [[s.vert(Vector(G[i][j]) - off(i, j), col) for j in range(m)] for i in range(n)]
        U = uv or (lambda i, j: (i / (n - 1), j / (m - 1)))
        for i in range(n - 1):
            for j in range(m - 1):
                uv = [U(i, j), U(i + 1, j), U(i + 1, j + 1), U(i, j + 1)]
                s.face((A[i][j], A[i + 1][j], A[i + 1][j + 1], A[i][j + 1]), uv, mat)
                s.face((B[i][j], B[i][j + 1], B[i + 1][j + 1], B[i + 1][j]), [uv[0], uv[3], uv[2], uv[1]], mat)
        loop = [(i, 0) for i in range(n)] + [(n - 1, j) for j in range(1, m)] + \
               [(i, m - 1) for i in range(n - 2, -1, -1)] + [(0, j) for j in range(m - 2, 0, -1)]
        for k in range(len(loop)):
            (i0, j0), (i1, j1) = loop[k], loop[(k + 1) % len(loop)]
            s.face((A[i0][j0], A[i1][j1], B[i1][j1], B[i0][j0]), [U(i0, j0), U(i1, j1), U(i1, j1), U(i0, j0)], mat)
        return A, B

    def obj(s, name, mats=(), smooth_angle=35, recalc=True):
        me = bpy.data.meshes.new(name)
        me.from_pydata(s.v, [], s.f)
        uvp = me.uv_layers.new(name="param")
        for poly, uvs in zip(me.polygons, s.uv):
            for li, uv in zip(poly.loop_indices, uvs):
                uvp.data[li].uv = uv
            poly.material_index = s.mat[poly.index]
        ca = me.color_attributes.new("base", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(s.col):
            ca.data[i].color = c
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        for m in mats: me.materials.append(m)
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        if recalc: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        for p in me.polygons: p.use_smooth = True
        me.use_auto_smooth = True; me.auto_smooth_angle = math.radians(smooth_angle)   # Blender 4.0 API
        return o


def se_ring(c, a, b, n=16, p=2.5, plane="xy", rear=1.0):
    """Superellipse ring (exponent p) centred at c: plane 'xy' (horizontal, b along Y; rear scales -Y half)
    or 'xz' (vertical, for lofts along Y; b along Z)."""
    pts = []
    for j in range(n):
        t = 2 * math.pi * j / n; ct, st = math.cos(t), math.sin(t)
        u = a * math.copysign(abs(ct) ** (2 / p), ct); v = b * math.copysign(abs(st) ** (2 / p), st)
        if plane == "xy":
            pts.append(Vector((c[0] + u, c[1] + (v * rear if v < 0 else v), c[2])))
        else:
            pts.append(Vector((c[0] + u, c[1], c[2] + v)))
    return pts


def split_by_material(o, names):
    """Separate o by material slot -> {name: object}; object named names[slot]."""
    order = [m.name for m in o.data.materials]
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.mesh.separate(type="MATERIAL")
    out = {}
    for ob in [x for x in bpy.context.selected_objects]:
        keep = ob.data.materials[min(p.material_index for p in ob.data.polygons)]   # separate drops unused slots
        slot = order.index(keep.name)
        ob.name = ob.data.name = names[slot]
        ob.data.materials.clear(); ob.data.materials.append(keep)
        for p in ob.data.polygons: p.material_index = 0
        out[names[slot]] = ob
    return out


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = o.data.name = name
    return o


def smart_uv(o, margin=0.006, angle=60, fill=False):
    """Bake-target UV 'UVMap' (made active + first for export); keeps 'param'."""
    me = o.data
    uv = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    me.uv_layers.active = uv; uv.active_render = True
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin=margin)
    bpy.ops.object.mode_set(mode="OBJECT")
    if fill:   # (re-fetch the UV layer: references taken before mode_set dangle) stretch the packed layout to the full 0-1 square (packer leaves a band free on elongated meshes)
        d = me.uv_layers["UVMap"].data; us = [l.uv.x for l in d]; vs = [l.uv.y for l in d]
        u0, u1, v0, v1 = min(us), max(us), min(vs), max(vs); m = margin
        for l in d:
            l.uv = (m + (l.uv.x - u0) / (u1 - u0) * (1 - 2 * m), m + (l.uv.y - v0) / (v1 - v0) * (1 - 2 * m))


def tris(o):
    dg = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(dg); me = e.to_mesh()
    me.calc_loop_triangles(); n = len(me.loop_triangles); e.to_mesh_clear(); return n


def empty(name, loc, parent=None):
    e = bpy.data.objects.new(name, None); e.location = loc; e.empty_display_size = 0.4
    bpy.context.scene.collection.objects.link(e)
    if parent: e.parent = parent
    return e


def parent_keep(child, parent):
    """Parent without moving: child mesh data re-expressed relative to the parent's origin."""
    bpy.context.view_layer.update()
    child.data.transform(Matrix.Translation(-parent.matrix_world.translation))
    child.parent = parent; child.matrix_parent_inverse = Matrix.Identity(4); child.location = (0, 0, 0)


# ---------------------------------------------------------------- shader DSL -----------------------------------------
class Nd:
    """Wraps one output socket; arithmetic creates ShaderNodeMath nodes."""
    def __init__(s, T, out): s.T, s.o = T, out

    def _m(s, op, b=None, rev=False):
        n = s.T.nt.nodes.new("ShaderNodeMath"); n.operation = op
        a_, b_ = (b, s) if rev else (s, b)
        s.T.feed(a_, n.inputs[0])
        if b is not None or rev: s.T.feed(b_, n.inputs[1])
        return Nd(s.T, n.outputs[0])

    __add__ = lambda s, b: s._m("ADD", b); __radd__ = lambda s, b: s._m("ADD", b, True)
    __sub__ = lambda s, b: s._m("SUBTRACT", b); __rsub__ = lambda s, b: s._m("SUBTRACT", b, True)
    __mul__ = lambda s, b: s._m("MULTIPLY", b); __rmul__ = lambda s, b: s._m("MULTIPLY", b, True)
    __truediv__ = lambda s, b: s._m("DIVIDE", b); __rtruediv__ = lambda s, b: s._m("DIVIDE", b, True)
    __pow__ = lambda s, b: s._m("POWER", b)
    __neg__ = lambda s: s._m("MULTIPLY", -1.0)
    fract = lambda s: s._m("FRACT"); floor = lambda s: s._m("FLOOR"); abs = lambda s: s._m("ABSOLUTE")
    sin = lambda s: s._m("SINE"); cos = lambda s: s._m("COSINE"); sqrt = lambda s: s._m("SQRT")
    min = lambda s, b: s._m("MINIMUM", b); max = lambda s, b: s._m("MAXIMUM", b)
    lt = lambda s, b: s._m("LESS_THAN", b); gt = lambda s, b: s._m("GREATER_THAN", b)
    exp = lambda s: s._m("EXPONENT")
    def clamp(s, lo=0.0, hi=1.0): return s.max(lo).min(hi)
    def ss(s, e0, e1):
        """smoothstep(e0, e1, s) (also works with e0 > e1, giving the falling edge)."""
        t = ((s - e0) / (e1 - e0)).clamp()
        return t * t * (3.0 - 2.0 * t)


class Tree:
    def __init__(s, nt): s.nt = nt

    def feed(s, src, sock):
        if isinstance(src, Nd): s.nt.links.new(src.o, sock)
        elif isinstance(src, (tuple, list)): sock.default_value = tuple(src) if len(src) == 4 else (*src, 1.0)
        else: sock.default_value = src

    def n(s, typ, **kw):
        node = s.nt.nodes.new(typ)
        for k, v in kw.items(): setattr(node, k, v)
        return node

    def const(s, v):
        node = s.n("ShaderNodeValue"); node.outputs[0].default_value = v; return Nd(s, node.outputs[0])

    def _sep(s, sock):
        sp = s.n("ShaderNodeSeparateXYZ"); s.nt.links.new(sock, sp.inputs[0])
        return tuple(Nd(s, sp.outputs[i]) for i in range(3))

    def pos(s): return s._sep(s.n("ShaderNodeNewGeometry").outputs["Position"])
    def nrm(s): return s._sep(s.n("ShaderNodeNewGeometry").outputs["Normal"])
    def uv(s, name="param"):
        u = s.n("ShaderNodeUVMap"); u.uv_map = name; return s._sep(u.outputs[0])[:2]

    def attr(s, name="base"):
        a = s.n("ShaderNodeAttribute"); a.attribute_name = name
        return Nd(s, a.outputs["Color"]), Nd(s, a.outputs["Alpha"])

    def vec(s, x, y, z):
        c = s.n("ShaderNodeCombineXYZ")
        for i, v in enumerate((x, y, z)): s.feed(v, c.inputs[i])
        return Nd(s, c.outputs[0])

    def noise(s, v, scale=1.0, detail=4.0, rough=0.55, distort=0.0):
        t = s.n("ShaderNodeTexNoise"); s.feed(v, t.inputs["Vector"])
        t.inputs["Scale"].default_value = scale; t.inputs["Detail"].default_value = detail
        t.inputs["Roughness"].default_value = rough; t.inputs["Distortion"].default_value = distort
        return Nd(s, t.outputs["Fac"])

    def wave(s, v, scale=1.0, distort=6.0, detail=3.0, axis="X"):
        t = s.n("ShaderNodeTexWave", wave_type="BANDS", bands_direction=axis, wave_profile="SIN")
        s.feed(v, t.inputs["Vector"]); t.inputs["Scale"].default_value = scale
        t.inputs["Distortion"].default_value = distort; t.inputs["Detail"].default_value = detail
        return Nd(s, t.outputs["Fac"])

    def voronoi(s, v, scale=1.0, feature="F1"):
        t = s.n("ShaderNodeTexVoronoi", feature=feature); s.feed(v, t.inputs["Vector"])
        t.inputs["Scale"].default_value = scale
        return Nd(s, t.outputs["Distance"])

    def ao(s, dist=0.6, samples=16, only_local=False):
        a = s.n("ShaderNodeAmbientOcclusion", samples=samples, only_local=only_local)
        a.inputs["Distance"].default_value = dist
        return Nd(s, a.outputs["AO"])

    def mix(s, fac, a, b, blend="MIX"):
        m = s.n("ShaderNodeMixRGB", blend_type=blend)
        s.feed(fac, m.inputs[0]); s.feed(a, m.inputs[1]); s.feed(b, m.inputs[2])
        return Nd(s, m.outputs[0])

    def mul(s, col, f): return s.mix(1.0, col, f if isinstance(f, Nd) else (f, f, f), "MULTIPLY")


# ---------------------------------------------------------------- bake ---------------------------------------------
def _bake_mat(name):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    return m, nt, nt.nodes.new("ShaderNodeOutputMaterial")


def _run_bake(o, m, nt, img, kind, samples):
    tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img; nt.nodes.active = tex
    keep = list(o.data.materials); o.data.materials.clear(); o.data.materials.append(m)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    sc = bpy.context.scene; sc.cycles.samples = samples
    bpy.ops.object.bake(type=kind, margin=8, use_clear=True, uv_layer="UVMap", normal_space="TANGENT")
    o.data.materials.clear()
    for k in keep: o.data.materials.append(k)
    return img


def bake_emit(o, build, size, name, samples=1, alpha=False):
    """build(Tree) -> Nd colour (linear). Baked through an Emission shader into a byte sRGB image."""
    img = bpy.data.images.new(name, size, size, alpha=alpha)
    m, nt, out = _bake_mat(name + "_bake"); T = Tree(nt)
    em = T.n("ShaderNodeEmission"); T.feed(build(T), em.inputs["Color"]); nt.links.new(em.outputs[0], out.inputs[0])
    return _run_bake(o, m, nt, img, "EMIT", samples)


def bake_normal(o, build, size, name, strength=1.0, dist=0.02):
    """build(Tree) -> Nd height; tangent-space normal map (Non-Color)."""
    img = bpy.data.images.new(name, size, size); img.colorspace_settings.name = "Non-Color"
    m, nt, out = _bake_mat(name + "_bake"); T = Tree(nt)
    bump = T.n("ShaderNodeBump"); bump.inputs["Strength"].default_value = strength
    bump.inputs["Distance"].default_value = dist; T.feed(build(T), bump.inputs["Height"])
    bs = T.n("ShaderNodeBsdfPrincipled"); nt.links.new(bump.outputs[0], bs.inputs["Normal"])
    nt.links.new(bs.outputs[0], out.inputs[0])
    return _run_bake(o, m, nt, img, "NORMAL", 1)


def save_png(img, path):
    img.filepath_raw = path; img.file_format = "PNG"; img.save(); img.pack()


def final_mat(name, col_img, rough=0.6, metal=0.0, nrm_img=None, alpha=False, nrm_strength=1.0, spec=0.5, rough_img=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    b.inputs["Specular IOR Level"].default_value = spec
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = col_img; nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if rough_img is not None:   # glTF metallicRoughness layout: G = roughness, B = metalness
        tr = nt.nodes.new("ShaderNodeTexImage"); tr.image = rough_img; sp = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(tr.outputs["Color"], sp.inputs[0]); nt.links.new(sp.outputs[1], b.inputs["Roughness"]); nt.links.new(sp.outputs[2], b.inputs["Metallic"])
    if alpha:
        nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"]); m.blend_method = "HASHED"; m.shadow_method = "HASHED"
    if nrm_img is not None:
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = nrm_img
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = nrm_strength
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
    return m


# ---------------------------------------------------------------- preview stage ----------------------------------
def stage(water_z=0.0, sun_elev=28, sun_rot=140, strength=0.35, sun_energy=3.2, floor_z=-6.0, water=True,
          water_rgb=(22, 44, 40), floor_rgb=(60, 58, 40), size=400, murk=0.55):
    """Sky + sun + (optional) water plane that reflects at grazing angles and shows murky depth up close."""
    sc = bpy.context.scene
    w = bpy.data.worlds.new("Sky"); sc.world = w; w.use_nodes = True
    sky = w.node_tree.nodes.new("ShaderNodeTexSky"); sky.sky_type = "NISHITA"
    sky.sun_elevation = math.radians(sun_elev); sky.sun_rotation = math.radians(sun_rot); sky.sun_disc = False
    bg = w.node_tree.nodes["Background"]; w.node_tree.links.new(sky.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = strength
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
    sun.data.energy = sun_energy; sun.data.angle = math.radians(2.5)
    sun.rotation_euler = (math.radians(90 - sun_elev), 0, math.radians(sun_rot + 90))
    made = [sun]
    if water:
        bpy.ops.mesh.primitive_plane_add(size=size, location=(0, 0, water_z)); wp = bpy.context.object; wp.name = "Water"
        m = bpy.data.materials.new("Water"); m.use_nodes = True; nt = m.node_tree; T = Tree(nt); nt.nodes.clear()
        out = T.n("ShaderNodeOutputMaterial")
        gl = T.n("ShaderNodeBsdfGlossy"); gl.inputs["Roughness"].default_value = 0.04
        tr0 = T.n("ShaderNodeBsdfTransparent"); T.feed(lin(water_rgb), tr0.inputs[0])
        mk = T.n("ShaderNodeBsdfDiffuse"); T.feed(lin(water_rgb), mk.inputs[0])
        tr = T.n("ShaderNodeMixShader"); tr.inputs[0].default_value = murk
        nt.links.new(tr0.outputs[0], tr.inputs[1]); nt.links.new(mk.outputs[0], tr.inputs[2])
        lw = T.n("ShaderNodeLayerWeight"); lw.inputs["Blend"].default_value = 0.35
        x, y, z = T.pos()
        h = T.noise(T.vec(x * 0.35, y * 1.1, z), 1.6, 3, 0.5) * 0.6 + T.noise(T.vec(x * 3, y * 4, z), 2.0, 2) * 0.25
        bump = T.n("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.22; bump.inputs["Distance"].default_value = 0.25
        T.feed(h, bump.inputs["Height"]); nt.links.new(bump.outputs[0], gl.inputs["Normal"]); nt.links.new(bump.outputs[0], lw.inputs["Normal"])
        mx = T.n("ShaderNodeMixShader"); nt.links.new(lw.outputs["Fresnel"], mx.inputs[0])
        f2 = T.n("ShaderNodeMath", operation="POWER"); nt.links.new(lw.outputs["Fresnel"], f2.inputs[0]); f2.inputs[1].default_value = 0.7
        nt.links.new(f2.outputs[0], mx.inputs[0])
        nt.links.new(tr.outputs[0], mx.inputs[1]); nt.links.new(gl.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], out.inputs[0])
        wp.data.materials.append(m); made.append(wp)
        wp.visible_shadow = False
    bpy.ops.mesh.primitive_plane_add(size=size, location=(0, 0, floor_z)); fl = bpy.context.object; fl.name = "Floor"
    fm = bpy.data.materials.new("Floor"); fm.use_nodes = True; T = Tree(fm.node_tree); x, y, z = T.pos()
    b = fm.node_tree.nodes["Principled BSDF"]
    T.feed(T.mul(lin(floor_rgb), T.noise(T.vec(x, y, z), 0.3, 4) * 0.8 + 0.6), b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 0.9
    fl.data.materials.append(fm); made.append(fl)
    return made


def camera(lens=40, target=(0, 0, 0)):
    sc = bpy.context.scene
    tgt = empty("CamTarget", target)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens = lens; cam.data.clip_end = 2000
    tc = cam.constraints.new("TRACK_TO"); tc.target = tgt; tc.track_axis = "TRACK_NEGATIVE_Z"; tc.up_axis = "UP_Y"
    return cam, tgt


def render(path, res=(1280, 720), samples=96):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.cycles.samples = samples; sc.cycles.max_bounces = 6; sc.cycles.use_adaptive_sampling = True
    sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"
    sc.render.filepath = path; bpy.ops.render.render(write_still=True); print("RENDERED", path)
