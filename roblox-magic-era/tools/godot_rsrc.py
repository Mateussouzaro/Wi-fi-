"""Reader for Godot 4 binary resources (.scn / .res / .mesh, 'RSRC' files).
Only reads data; never executes anything from the files."""
import struct, sys

V_NIL, V_BOOL, V_INT, V_FLOAT, V_STRING = 1, 2, 3, 4, 5
V_VECTOR2, V_RECT2, V_VECTOR3, V_PLANE, V_QUAT, V_AABB, V_BASIS, V_T3D, V_T2D = 10, 11, 12, 13, 14, 15, 16, 17, 18
V_COLOR, V_NODE_PATH, V_RID, V_OBJECT, V_INPUT_EVENT, V_DICT, V_ARRAY = 20, 22, 23, 24, 25, 26, 30
V_PBYTE, V_PINT32, V_PFLOAT32, V_PSTRING, V_PVEC3, V_PCOLOR, V_PVEC2 = 31, 32, 33, 34, 35, 36, 37
V_INT64, V_DOUBLE, V_CALLABLE, V_SIGNAL, V_STRING_NAME, V_VEC2I, V_RECT2I, V_VEC3I = 40, 41, 42, 43, 44, 45, 46, 47
V_PINT64, V_PFLOAT64, V_VEC4, V_VEC4I, V_PROJECTION, V_PVEC4 = 48, 49, 50, 51, 52, 53

class ExtRef:
    def __init__(self, i, res): self.i, self.res = i, res
    def __repr__(self): return "ExtRef(%s)" % (self.res[self.i] if self.i < len(self.res) else self.i,)
class IntRef:
    def __init__(self, i): self.i = i
    def __repr__(self): return "IntRef(%d)" % self.i

class Reader:
    def __init__(self, data):
        self.b = data
        self.p = 0
    def u32(self):
        v = struct.unpack_from('<I', self.b, self.p)[0]; self.p += 4; return v
    def i32(self):
        v = struct.unpack_from('<i', self.b, self.p)[0]; self.p += 4; return v
    def u64(self):
        v = struct.unpack_from('<Q', self.b, self.p)[0]; self.p += 8; return v
    def f32(self, n=1):
        v = struct.unpack_from('<%df' % n, self.b, self.p); self.p += 4 * n; return v if n > 1 else v[0]
    def f64(self, n=1):
        v = struct.unpack_from('<%dd' % n, self.b, self.p); self.p += 8 * n; return v if n > 1 else v[0]
    def ustr(self):
        n = self.u32()
        s = self.b[self.p:self.p + n]; self.p += n
        return s.rstrip(b'\x00').decode('utf-8', 'replace')

class Resource:
    pass

def load(path):
    r = Reader(open(path, 'rb').read())
    assert r.b[:4] == b'RSRC', 'not a binary resource'
    r.p = 4
    big = r.u32(); real64 = r.u32()
    assert big == 0
    vmaj, vmin, fmt = r.u32(), r.u32(), r.u32()
    rtype = r.ustr()
    md = r.u64()
    flags = r.u32()
    uid = r.u64() if flags & 2 else None
    if flags & 8:
        r.ustr()  # script class
    for _ in range(11):
        r.u32()
    nstr = r.u32()
    strings = [r.ustr() for _ in range(nstr)]
    next_ = r.u32()
    ext = []
    for _ in range(next_):
        t = r.ustr(); pth = r.ustr()
        u = r.u64() if flags & 2 else None
        ext.append((t, pth))
    nint = r.u32()
    internal = [(r.ustr(), r.u64()) for _ in range(nint)]
    realf = (lambda n=1: r.f64(n)) if (real64 or flags & 4) else (lambda n=1: r.f32(n))

    def gstr():
        idx = r.u32()
        if idx & 0x80000000:
            n = idx & 0x7FFFFFFF
            s = r.b[r.p:r.p + n]; r.p += n
            return s.rstrip(b'\x00').decode('utf-8', 'replace')
        return strings[idx]

    def pad4(n):
        extra = (4 - n % 4) % 4
        r.p += extra

    def variant():
        t = r.u32()
        if t == V_NIL: return None
        if t == V_BOOL: return r.u32() != 0
        if t == V_INT: return r.i32()
        if t == V_INT64:
            v = struct.unpack_from('<q', r.b, r.p)[0]; r.p += 8; return v
        if t == V_FLOAT: return r.f32()
        if t == V_DOUBLE: return r.f64()
        if t in (V_STRING, V_STRING_NAME): return r.ustr()
        if t == V_VECTOR2: return realf(2)
        if t == V_VEC2I: return (r.i32(), r.i32())
        if t == V_RECT2: return realf(4)
        if t == V_RECT2I: return tuple(r.i32() for _ in range(4))
        if t == V_VECTOR3: return realf(3)
        if t == V_VEC3I: return tuple(r.i32() for _ in range(3))
        if t == V_VEC4: return realf(4)
        if t == V_VEC4I: return tuple(r.i32() for _ in range(4))
        if t == V_PLANE: return realf(4)
        if t == V_QUAT: return realf(4)
        if t == V_AABB: return realf(6)
        if t == V_T2D: return realf(6)
        if t == V_BASIS: return realf(9)
        if t == V_T3D: return ('T3D', realf(12))
        if t == V_PROJECTION: return realf(16)
        if t == V_COLOR: return r.f32(4)
        if t == V_NODE_PATH:
            w = r.u32()
            nc = w & 0xFFFF
            sc = (w >> 16) & 0x7FFF
            absolute = w & 0x80000000
            names = [gstr() for _ in range(nc)]
            subs = [gstr() for _ in range(sc)]
            return ('NodePath', ('/' if absolute else '') + '/'.join(names) + (':' + ':'.join(subs) if subs else ''))
        if t == V_RID: return ('RID', r.u32())
        if t == V_OBJECT:
            st = r.u32()
            if st == 0: return None
            if st == 1: return ('ExtPath', r.ustr(), r.ustr())
            if st == 2: return IntRef(r.u32())
            if st == 3: return ExtRef(r.u32(), ext)
            raise ValueError('object subtype %d' % st)
        if t in (V_CALLABLE, V_SIGNAL): return None
        if t == V_DICT:
            n = r.u32() & 0x7FFFFFFF
            d = {}
            for _ in range(n):
                k = variant(); v = variant()
                try: d[k] = v
                except TypeError: d[repr(k)] = v
            return d
        if t == V_ARRAY:
            n = r.u32() & 0x7FFFFFFF
            return [variant() for _ in range(n)]
        if t == V_PBYTE:
            n = r.u32(); s = r.b[r.p:r.p + n]; r.p += n; pad4(n); return s
        if t == V_PINT32:
            n = r.u32(); v = struct.unpack_from('<%di' % n, r.b, r.p); r.p += 4 * n; return list(v)
        if t == V_PINT64:
            n = r.u32(); v = struct.unpack_from('<%dq' % n, r.b, r.p); r.p += 8 * n; return list(v)
        if t == V_PFLOAT32:
            n = r.u32(); v = struct.unpack_from('<%df' % n, r.b, r.p); r.p += 4 * n; return list(v)
        if t == V_PFLOAT64:
            n = r.u32(); v = struct.unpack_from('<%dd' % n, r.b, r.p); r.p += 8 * n; return list(v)
        if t == V_PSTRING:
            n = r.u32(); return [r.ustr() for _ in range(n)]
        if t == V_PVEC2:
            n = r.u32(); v = realf(2 * n) if n else (); return [tuple(v[i:i + 2]) for i in range(0, 2 * n, 2)] if n > 1 else ([tuple(v)] if n else [])
        if t == V_PVEC3:
            n = r.u32(); v = realf(3 * n) if n else ()
            if n == 1: v = tuple(v) if isinstance(v, tuple) else (v,)
            return [tuple(v[i:i + 3]) for i in range(0, 3 * n, 3)]
        if t == V_PVEC4:
            n = r.u32(); v = realf(4 * n) if n else (); return [tuple(v[i:i + 4]) for i in range(0, 4 * n, 4)]
        if t == V_PCOLOR:
            n = r.u32(); v = r.f32(4 * n) if n else (); return [tuple(v[i:i + 4]) for i in range(0, 4 * n, 4)]
        raise ValueError('unknown variant type %d at %d' % (t, r.p - 4))

    resources = []
    for path, ofs in internal:
        r.p = ofs
        res = Resource()
        res.path = path
        res.type = r.ustr()
        n = r.u32()
        res.props = {}
        for _ in range(n):
            name = gstr()
            res.props[name] = variant()
        resources.append(res)
    out = Resource()
    out.type, out.ext, out.resources, out.version = rtype, ext, resources, (vmaj, vmin, fmt)
    return out

if __name__ == '__main__':
    res = load(sys.argv[1])
    print(res.type, res.version, len(res.ext), 'ext', len(res.resources), 'internal')
    for t, p in res.ext[:10]: print('  ext', t, p)
    for x in res.resources[-3:]:
        print(' ', x.type, x.path, list(x.props)[:10])
