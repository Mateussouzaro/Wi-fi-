"""Flattens a Godot 4 PackedScene (binary) into a list of placed objects in world space,
expanding nested prefab scenes. Output: list of (object_name, 3x4 world matrix)."""
import os, sys, json
sys.path.insert(0, os.path.dirname(__file__))
import godot_rsrc as g

TYPE_INSTANCED = 0x7FFFFFFF
NAME_BITS = 18

def mat_mul(a, b):
    # 3x4 affine (rows: [r0..r2], each 4 = basis row + origin)
    out = []
    for i in range(3):
        row = []
        for j in range(4):
            v = sum(a[i][k] * b[k][j] for k in range(3))
            if j == 3: v += a[i][3]
            row.append(v)
        out.append(row)
    return out
IDENT = [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0]]
def t3d(v):
    m = v[1]
    return [[m[0], m[1], m[2], m[9]], [m[3], m[4], m[5], m[10]], [m[6], m[7], m[8], m[11]]]

class Scene:
    def __init__(self, root_dir, path):
        self.root_dir = root_dir
        self.res = g.load(self.fs(path))
        self.b = [r for r in self.res.resources if r.type == 'PackedScene'][-1].props['_bundled']
    def fs(self, respath):
        return os.path.join(self.root_dir, respath.replace('res://', ''))
    def nodes(self):
        b = self.b
        r = b['nodes']; names = b['names']; variants = b['variants']
        idx = 0
        out = []
        for i in range(b['node_count']):
            parent = r[idx]; owner = r[idx + 1]; typ = r[idx + 2]; name = r[idx + 3] & ((1 << NAME_BITS) - 1); inst = r[idx + 4]; pc = r[idx + 5]
            idx += 6
            props = {}
            for _ in range(pc):
                pn = r[idx] & ((1 << 30) - 1); pv = r[idx + 1]; idx += 2
                props[names[pn]] = variants[pv]
            gc = r[idx]; idx += 1 + gc
            out.append({'parent': parent, 'type': None if typ == TYPE_INSTANCED else names[typ], 'name': names[name],
                        'instance': variants[inst & ((1 << 24) - 1)] if inst != -1 and inst != 0xFFFFFFFF and inst >= 0 else None, 'props': props})
        return out

cache = {}
def flatten(root_dir, path, world=IDENT, out=None, depth=0, stats=None):
    if out is None: out = []
    sc = cache.get(path) or Scene(root_dir, path)
    cache[path] = sc
    nodes = sc.nodes()
    worlds = {}
    for i, n in enumerate(nodes):
        p = n['parent']
        pw = world if (p == 0x7FFFFFFF or p < 0 or p >= len(nodes)) else worlds.get(p, world)
        local = t3d(n['props']['transform']) if isinstance(n['props'].get('transform'), tuple) and n['props']['transform'][0] == 'T3D' else IDENT
        if i == 0 and depth > 0:
            # the root of an instanced scene keeps the transform given by the instancing node
            local = IDENT
        w = mat_mul(pw, local)
        worlds[i] = w
        inst = n['instance']
        if isinstance(inst, g.ExtRef) and depth < 8:
            sub = inst.res[inst.i][1]
            if sub.lower().endswith(('.fbx', '.glb', '.gltf', '.obj')):
                # an imported model file instanced directly: place the whole object
                out.append({'obj': os.path.basename(sub).rsplit('.', 1)[0], 'mesh': os.path.basename(sub), 'm': w, 'node': n['name'], 'whole': True})
            else:
                flatten(root_dir, sub, w, out, depth + 1, stats)
        mesh = n['props'].get('mesh')
        if isinstance(mesh, g.ExtRef) and n['props'].get('visible', True) is not False:
            mpath = mesh.res[mesh.i][1]
            obj = os.path.basename(mpath).split('.')[0]
            out.append({'obj': obj, 'mesh': os.path.basename(mpath), 'm': w, 'node': n['name']})
        mm = n['props'].get('multimesh')
        if mm is not None and stats is not None:
            stats.setdefault('multimesh', []).append((n['name'], mm))
    return out

if __name__ == '__main__':
    root, scene = sys.argv[1], sys.argv[2]
    stats = {}
    placed = flatten(root, scene, stats=stats)
    import collections
    c = collections.Counter(p['obj'] for p in placed)
    print(len(placed), 'meshes placed,', len(c), 'different objects')
    for k, v in c.most_common(25): print('  ', v, k)
    xs = [p['m'][0][3] for p in placed]; ys = [p['m'][1][3] for p in placed]; zs = [p['m'][2][3] for p in placed]
    print('bounds x', min(xs), max(xs), 'y', min(ys), max(ys), 'z', min(zs), max(zs))
    print('multimesh nodes', len(stats.get('multimesh', [])))
    json.dump(placed, open(sys.argv[3], 'w'))
