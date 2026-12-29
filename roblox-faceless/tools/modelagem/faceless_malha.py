"""faceless_malha.py — small Blender helpers: numpy <-> mesh, remesh, decimate, seams, unwrap (imported by the Blender stages).
Story: FACELESS-MONSTRO"""
import bpy, bmesh, os
import numpy as np


def criar(nome, v, f, uv=None):
    m = bpy.data.meshes.new(nome); f = np.asarray(f); k = f.shape[1]; m.vertices.add(len(v)); m.vertices.foreach_set("co", np.asarray(v, np.float32).ravel()); m.loops.add(f.size); m.loops.foreach_set("vertex_index", f.astype(np.int32).ravel())
    m.polygons.add(len(f)); m.polygons.foreach_set("loop_start", np.arange(0, f.size, k, dtype=np.int32)); m.polygons.foreach_set("loop_total", np.full(len(f), k, np.int32)); m.update(calc_edges=True); m.validate()
    if uv is not None: u = m.uv_layers.new(name="UVMap"); u.data.foreach_set("uv", np.asarray(uv, np.float32)[f.ravel()].ravel())
    o = bpy.data.objects.new(nome, m); bpy.context.scene.collection.objects.link(o); return o


def ativo(o):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o


def ler(o):
    m = o.data; v = np.empty(len(m.vertices) * 3, np.float32); m.vertices.foreach_get("co", v); return v.reshape(-1, 3), [tuple(p.vertices) for p in m.polygons]


def por(o, v): o.data.vertices.foreach_set("co", np.asarray(v, np.float32).ravel()); o.data.update()


def liso(o):
    o.data.polygons.foreach_set("use_smooth", np.ones(len(o.data.polygons), bool)); o.data.update()


def quadri(o, alvo, seed=0):
    ativo(o); bpy.ops.object.quadriflow_remesh(use_mesh_symmetry=False, use_preserve_sharp=False, use_preserve_boundary=True, smooth_normals=False, mode="FACES", target_faces=alvo, seed=seed); return len(o.data.polygons)


def reduzir(o, tris, peso=None):
    """Collapse decimation to a triangle count; peso (0..1 per vertex) protects vertices."""
    ativo(o); n = sum(len(p.vertices) - 2 for p in o.data.polygons); m = o.modifiers.new("d", "DECIMATE"); m.decimate_type = "COLLAPSE"; m.ratio = min(1, tris / n); m.use_collapse_triangulate = True
    if peso is not None:
        g = o.vertex_groups.new(name="_p"); q = np.round(np.clip(peso, 0, 1) * 20).astype(int)
        for k in np.unique(q): g.add(np.nonzero(q == k)[0].tolist(), k / 20, "REPLACE")
        m.vertex_group = "_p"; m.invert_vertex_group = True; m.vertex_group_factor = 1.0
    bpy.ops.object.modifier_apply(modifier="d"); o.vertex_groups.clear(); return len(o.data.polygons)


def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)
