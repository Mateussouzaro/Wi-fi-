#!/usr/bin/env python3
"""Roblox binary place/model files (.rbxl/.rbxm): reader, writer, and a reader for the XML that build.py writes.

Why this exists (copied from roblox-wild-waters/tools/rbxl.py; origin: Roube um Carro, whose map had about 240 thousand instances): as XML it would be far
over the place-upload limit, so build.py writes the game as a binary place (place.rbxl), about 25 MB.

Model: an Inst has a class name, props {name: (kind, value)}, children and a parent. Kinds and values:
  string bytes · bool · int · int64 · float · double · token int · BrickColor int
  Vector2/Vector3/Color3 tuple · Color3uint8 (r, g, b) ints · CFrame (x, y, z, r00 … r22)
  OptionalCFrame CFrame tuple or None · UDim (s, o) · UDim2 (xs, xo, ys, yo) · Faces/Axes int
  NumberRange (min, max) · Rect2D (x0, y0, x1, y1) · NumberSequence [(t, v, e)] · ColorSequence [(t, r, g, b, e)]
  PhysicalProperties None or (density, friction, elasticity, frictionW, elasticityW[, acoustic])
  Font (family, weight, style) · SharedString bytes · Ref Inst or None · Vector3int16 (x, y, z)
UniqueId and SecurityCapabilities values are not kept: Roblox makes new ones on load.

The binary layout follows the community spec of the format (rbx-dom's binary spec): header, META, SSTR, one INST
chunk per class, PROP chunks, PRNT, END; numbers interleaved big-endian, ints zigzagged, floats rotated.
"""
import base64, hashlib, struct
import xml.etree.ElementTree as ET

import lz4.block
import numpy as np

try:
    import zstandard
except ImportError:  # only needed to read files saved by recent Studio versions
    zstandard = None

MAGIC = b"<roblox!\x89\xff\r\n\x1a\n"
SERVICES = {"Workspace", "Lighting", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "StarterGui",
            "SoundService", "MaterialService", "StarterPack", "ReplicatedFirst", "Teams", "Chat", "TextChatService", "Players"}

TYPE = {"string": 0x01, "bool": 0x02, "int": 0x03, "float": 0x04, "double": 0x05, "UDim": 0x06, "UDim2": 0x07, "Faces": 0x09,
        "Axes": 0x0A, "BrickColor": 0x0B, "Color3": 0x0C, "Vector2": 0x0D, "Vector3": 0x0E, "CFrame": 0x10, "token": 0x12,
        "Ref": 0x13, "Vector3int16": 0x14, "NumberSequence": 0x15, "ColorSequence": 0x16, "NumberRange": 0x17, "Rect2D": 0x18,
        "PhysicalProperties": 0x19, "Color3uint8": 0x1A, "int64": 0x1B, "SharedString": 0x1C, "OptionalCFrame": 0x1E, "Font": 0x20}
KIND = {v: k for k, v in TYPE.items()}


class Inst:
    __slots__ = ("cls", "props", "children", "parent", "ref")

    def __init__(self, cls, props=None):
        self.cls, self.props, self.children, self.parent, self.ref = cls, props if props is not None else {}, [], None, None

    @property
    def name(self) -> str:
        v = self.props.get("Name", ("string", b""))[1]
        return v.decode("utf-8", "replace") if isinstance(v, bytes) else str(v)

    def add(self, child):
        child.parent = self
        self.children.append(child)
        return child

    def remove(self):
        if self.parent is not None:
            self.parent.children.remove(self)
            self.parent = None

    def walk(self):
        stack = [self]
        while stack:
            i = stack.pop()
            yield i
            stack.extend(reversed(i.children))


def walk_all(roots):
    for r in roots:
        yield from r.walk()


# ------------------------------------------------------------------ number encodings
def _deinterleave(b, n, size):
    return np.frombuffer(b, dtype=np.uint8, count=n * size).reshape(size, n).T.copy()


def _interleave(rows):  # rows: (n, size) uint8 array
    return np.ascontiguousarray(rows.T).tobytes()


def _u32_from(rows):
    return rows.view(">u4").reshape(-1).astype(np.int64)


def _to_rows(values_u, size):
    dt = ">u4" if size == 4 else ">u8"
    return np.asarray(values_u, dtype=np.uint64).astype(dt).view(np.uint8).reshape(-1, size)


class Reader:
    def __init__(self, b):
        self.b, self.p = b, 0

    def take(self, n):
        v = self.b[self.p:self.p + n]
        if len(v) != n:
            raise ValueError("truncated file")
        self.p += n
        return v

    def u8(self): return self.take(1)[0]
    def u16(self): return struct.unpack("<H", self.take(2))[0]
    def u32(self): return struct.unpack("<I", self.take(4))[0]
    def i32(self): return struct.unpack("<i", self.take(4))[0]
    def f32(self): return struct.unpack("<f", self.take(4))[0]
    def f64(self): return struct.unpack("<d", self.take(8))[0]
    def string(self): return bytes(self.take(self.u32()))

    def uints(self, n):
        return [int(x) for x in _u32_from(_deinterleave(self.take(4 * n), n, 4))] if n else []

    def ints(self, n):
        u = _u32_from(_deinterleave(self.take(4 * n), n, 4)) if n else np.zeros(0, np.int64)
        return [int(x) for x in (u >> 1) ^ -(u & 1)]

    def floats(self, n):
        if not n:
            return []
        u = _u32_from(_deinterleave(self.take(4 * n), n, 4)).astype(np.uint32)
        u = (u >> np.uint32(1)) | (u << np.uint32(31))
        return [float(x) for x in u.view(np.float32)]

    def int64s(self, n):
        if not n:
            return []
        u = _deinterleave(self.take(8 * n), n, 8).view(">u8").reshape(-1).astype(np.uint64)
        v = (u >> np.uint64(1)).astype(np.int64) ^ -((u & np.uint64(1)).astype(np.int64))
        return [int(x) for x in v]

    def refs(self, n):
        out, acc = [], 0
        for d in self.ints(n):
            acc += d
            out.append(acc)
        return out


class Writer:
    def __init__(self):
        self.parts = []

    def raw(self, b): self.parts.append(bytes(b))
    def u8(self, v): self.parts.append(struct.pack("<B", v))
    def u16(self, v): self.parts.append(struct.pack("<H", v))
    def u32(self, v): self.parts.append(struct.pack("<I", v))
    def i32(self, v): self.parts.append(struct.pack("<i", v))
    def f32(self, v): self.parts.append(struct.pack("<f", v))
    def f64(self, v): self.parts.append(struct.pack("<d", v))

    def string(self, s):
        s = s.encode("utf-8") if isinstance(s, str) else bytes(s)
        self.u32(len(s))
        self.parts.append(s)

    def uints(self, vals):
        if vals:
            self.parts.append(_interleave(_to_rows([int(v) & 0xFFFFFFFF for v in vals], 4)))

    def ints(self, vals):
        if vals:
            v = np.asarray([int(x) for x in vals], dtype=np.int64)
            if v.min() < -2**31 or v.max() >= 2**31:
                raise ValueError("int32 out of range")
            self.uints([int(x) for x in ((v << 1) ^ (v >> 31)) & 0xFFFFFFFF])

    def floats(self, vals):
        if vals:
            u = np.asarray(vals, dtype=np.float32).view(np.uint32)
            u = (u << np.uint32(1)) | (u >> np.uint32(31))
            self.parts.append(_interleave(u.astype(">u4").view(np.uint8).reshape(-1, 4)))

    def int64s(self, vals):
        if vals:
            v = np.asarray([int(x) for x in vals], dtype=np.int64)
            z = ((v << 1) ^ (v >> 63)).view(np.uint64)
            self.parts.append(_interleave(z.astype(">u8").view(np.uint8).reshape(-1, 8)))

    def refs(self, vals):
        prev, d = 0, []
        for v in vals:
            d.append(v - prev)
            prev = v
        self.ints(d)

    def bytes(self):
        return b"".join(self.parts)


# ------------------------------------------------------------------ CFrame rotation ids
_AXES = [(1, 0, 0), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0, -1, 0), (0, 0, -1)]


def _rot_from_id(i):
    r, u = _AXES[(i - 1) // 6], _AXES[(i - 1) % 6]
    b = (r[1] * u[2] - r[2] * u[1], r[2] * u[0] - r[0] * u[2], r[0] * u[1] - r[1] * u[0])
    return (r[0], u[0], b[0], r[1], u[1], b[1], r[2], u[2], b[2])


_ROT_ID = {}
for _i in range(2, 36):
    _r, _u = _AXES[(_i - 1) // 6], _AXES[(_i - 1) % 6]
    if sum(a * b for a, b in zip(_r, _u)) == 0:
        _ROT_ID[tuple(float(x) for x in _rot_from_id(_i))] = _i


def _read_cframes(c, n):
    rots = []
    for _ in range(n):
        k = c.u8()
        rots.append(tuple(c.f32() for _ in range(9)) if k == 0 else tuple(float(x) for x in _rot_from_id(k)))
    x, y, z = c.floats(n), c.floats(n), c.floats(n)
    return [(x[i], y[i], z[i], *rots[i]) for i in range(n)]


def _write_cframes(w, vals):
    for v in vals:
        rot = tuple(float(np.float32(x)) for x in v[3:12])
        k = _ROT_ID.get(rot)
        if k:
            w.u8(k)
        else:
            w.u8(0)
            for x in rot:
                w.f32(x)
    w.floats([v[0] for v in vals])
    w.floats([v[1] for v in vals])
    w.floats([v[2] for v in vals])


# ------------------------------------------------------------------ values
def _read_values(c, t, n, sstr):
    k = KIND.get(t)
    if k == "string":
        return [c.string() for _ in range(n)]
    if k == "bool":
        return [bool(b) for b in c.take(n)]
    if k == "int":
        return c.ints(n)
    if k == "float":
        return c.floats(n)
    if k == "double":
        return [c.f64() for _ in range(n)]
    if k == "UDim":
        s, o = c.floats(n), c.ints(n)
        return list(zip(s, o))
    if k == "UDim2":
        xs, ys, xo, yo = c.floats(n), c.floats(n), c.ints(n), c.ints(n)
        return list(zip(xs, xo, ys, yo))
    if k in ("Faces", "Axes"):
        return list(c.take(n))
    if k in ("BrickColor", "token"):
        return c.uints(n)
    if k == "Color3":
        r, g, b = c.floats(n), c.floats(n), c.floats(n)
        return list(zip(r, g, b))
    if k == "Vector2":
        x, y = c.floats(n), c.floats(n)
        return list(zip(x, y))
    if k == "Vector3":
        x, y, z = c.floats(n), c.floats(n), c.floats(n)
        return list(zip(x, y, z))
    if k == "CFrame":
        return _read_cframes(c, n)
    if k == "OptionalCFrame":
        if c.u8() != 0x10:
            raise ValueError("OptionalCFrame without CFrame array")
        cfs = _read_cframes(c, n)
        if c.u8() != 0x02:
            raise ValueError("OptionalCFrame without bool array")
        has = c.take(n)
        return [cf if h else None for cf, h in zip(cfs, has)]
    if k == "Ref":
        return c.refs(n)
    if k == "Vector3int16":
        return [struct.unpack("<hhh", c.take(6)) for _ in range(n)]
    if k == "NumberSequence":
        return [[(c.f32(), c.f32(), c.f32()) for _ in range(c.u32())] for _ in range(n)]
    if k == "ColorSequence":
        return [[tuple(c.f32() for _ in range(5)) for _ in range(c.u32())] for _ in range(n)]
    if k == "NumberRange":
        return [(c.f32(), c.f32()) for _ in range(n)]
    if k == "Rect2D":
        a, b, cc, d = c.floats(n), c.floats(n), c.floats(n), c.floats(n)
        return list(zip(a, b, cc, d))
    if k == "PhysicalProperties":
        out = []
        for _ in range(n):
            flag = c.u8()
            if flag & 1:
                v = [c.f32() for _ in range(5)]
                if flag & 2:
                    v.append(c.f32())
                out.append(tuple(v))
            else:
                out.append(None)
        return out
    if k == "Color3uint8":
        r, g, b = c.take(n), c.take(n), c.take(n)
        return list(zip(r, g, b))
    if k == "int64":
        return c.int64s(n)
    if k == "SharedString":
        return [sstr[i] for i in c.uints(n)]
    if k == "Font":
        out = []
        for _ in range(n):
            fam = c.string().decode("utf-8")
            weight, style = c.u16(), c.u8()
            c.string()  # cached face id: Roblox fills it again
            out.append((fam, weight, style))
        return out
    return None  # UniqueId, SecurityCapabilities, Content and anything newer: not kept


def _write_values(w, kind, vals, sstr_index):
    if kind == "string":
        for v in vals:
            w.string(v)
    elif kind == "bool":
        w.raw(bytes(1 if v else 0 for v in vals))
    elif kind == "int":
        w.ints(vals)
    elif kind == "float":
        w.floats(vals)
    elif kind == "double":
        for v in vals:
            w.f64(v)
    elif kind == "UDim":
        w.floats([v[0] for v in vals]); w.ints([v[1] for v in vals])
    elif kind == "UDim2":
        w.floats([v[0] for v in vals]); w.floats([v[2] for v in vals]); w.ints([v[1] for v in vals]); w.ints([v[3] for v in vals])
    elif kind in ("Faces", "Axes"):
        w.raw(bytes(vals))
    elif kind in ("BrickColor", "token"):
        w.uints(vals)
    elif kind in ("Color3", "Vector2", "Vector3", "Rect2D"):
        for j in range(len(vals[0])):
            w.floats([v[j] for v in vals])
    elif kind == "CFrame":
        _write_cframes(w, vals)
    elif kind == "OptionalCFrame":
        w.u8(0x10)
        _write_cframes(w, [v if v is not None else (0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) for v in vals])
        w.u8(0x02)
        w.raw(bytes(0 if v is None else 1 for v in vals))
    elif kind == "Ref":
        w.refs([-1 if v is None else v.ref for v in vals])
    elif kind == "Vector3int16":
        for v in vals:
            w.raw(struct.pack("<hhh", *v))
    elif kind in ("NumberSequence", "ColorSequence"):
        for seq in vals:
            w.u32(len(seq))
            for key in seq:
                for x in key:
                    w.f32(x)
    elif kind == "NumberRange":
        for a, b in vals:
            w.f32(a); w.f32(b)
    elif kind == "PhysicalProperties":
        for v in vals:
            if v is None:
                w.u8(0)
            else:
                w.u8(3 if len(v) == 6 else 1)
                for x in v:
                    w.f32(x)
    elif kind == "Color3uint8":
        for j in range(3):
            w.raw(bytes(int(v[j]) for v in vals))
    elif kind == "int64":
        w.int64s(vals)
    elif kind == "SharedString":
        w.uints([sstr_index[v] for v in vals])
    elif kind == "Font":
        for fam, weight, style in vals:
            w.string(fam); w.u16(weight); w.u8(style); w.string(b"")
    else:
        raise ValueError(f"cannot write kind {kind}")


# ------------------------------------------------------------------ read
def _chunk_data(raw, clen, ulen):
    if not clen:
        return raw
    if raw[:4] == b"\x28\xb5\x2f\xfd":
        if zstandard is None:
            raise RuntimeError("this file uses zstd: pip install zstandard")
        return zstandard.ZstdDecompressor().decompress(raw, max_output_size=ulen)
    return lz4.block.decompress(raw, uncompressed_size=ulen)


def read(path_or_bytes):
    """Returns (roots, meta): the top-level instances in file order and the META entries."""
    b = path_or_bytes if isinstance(path_or_bytes, (bytes, bytearray)) else open(path_or_bytes, "rb").read()
    if not b.startswith(MAGIC):
        raise ValueError("not a binary Roblox file")
    r = Reader(b)
    r.take(len(MAGIC))
    if r.u16() != 0:
        raise ValueError("unknown binary version")
    r.i32(); r.i32(); r.take(8)
    classes, by_ref, sstr, meta, order = {}, {}, [], {}, []
    while r.p < len(b):
        name = r.take(4)
        clen, ulen = r.u32(), r.u32()
        r.take(4)
        c = Reader(_chunk_data(r.take(clen if clen else ulen), clen, ulen))
        if name == b"META":
            for _ in range(c.u32()):
                k = c.string().decode()
                meta[k] = c.string().decode()
        elif name == b"SSTR":
            c.u32()
            for _ in range(c.u32()):
                c.take(16)
                sstr.append(c.string())
        elif name == b"INST":
            cid = c.u32()
            cls = c.string().decode()
            c.u8()
            refs = c.refs(c.u32())
            classes[cid] = (cls, refs)
            for rf in refs:
                by_ref[rf] = Inst(cls)
                by_ref[rf].ref = rf
        elif name == b"PROP":
            cid = c.u32()
            pname = c.string().decode()
            t = c.u8()
            cls, refs = classes[cid]
            vals = _read_values(c, t, len(refs), sstr)
            if vals is None:
                continue
            kind = KIND[t]
            for rf, v in zip(refs, vals):
                by_ref[rf].props[pname] = (kind, v)
        elif name == b"PRNT":
            c.u8()
            n = c.u32()
            for a, p in zip(c.refs(n), c.refs(n)):
                order.append(a)
                if p >= 0:
                    by_ref[p].add(by_ref[a])
        elif name == b"END\x00":
            break
    for i in by_ref.values():  # Ref values: file referents -> instances
        for k, (kind, v) in list(i.props.items()):
            if kind == "Ref":
                i.props[k] = ("Ref", by_ref.get(v) if v is not None and v >= 0 else None)
    seen = set()
    roots = []
    for rf in order + sorted(by_ref):
        if rf not in seen and by_ref[rf].parent is None:
            roots.append(by_ref[rf])
        seen.add(rf)
    return roots, meta


# ------------------------------------------------------------------ write
def _chunk(name, data, compress=True):
    if compress:
        comp = lz4.block.compress(data, store_size=False)
        return name + struct.pack("<III", len(comp), len(data), 0) + comp
    return name + struct.pack("<III", 0, len(data), 0) + data


def write(roots, path=None, meta=None):
    """Writes the trees under roots as a binary file. Every instance of a class must have the same property
    names (see fill_missing). Returns the bytes."""
    insts = list(walk_all(roots))
    for n, i in enumerate(insts):
        i.ref = n
    by_class = {}
    for i in insts:
        by_class.setdefault(i.cls, []).append(i)
    names = sorted(by_class)

    sstr, sstr_index = [], {}
    for cls in names:
        for i in by_class[cls]:
            for kind, v in i.props.values():
                if kind == "SharedString" and v not in sstr_index:
                    sstr_index[v] = len(sstr)
                    sstr.append(v)

    out = [MAGIC + struct.pack("<Hii", 0, len(names), len(insts)) + b"\0" * 8]
    meta = dict(meta or {"ExplicitAutoJoints": "true"})
    w = Writer(); w.u32(len(meta))
    for k, v in meta.items():
        w.string(k); w.string(v)
    out.append(_chunk(b"META", w.bytes()))
    if sstr:
        w = Writer(); w.u32(0); w.u32(len(sstr))
        for s in sstr:
            w.raw(hashlib.md5(s).digest()); w.string(s)
        out.append(_chunk(b"SSTR", w.bytes()))
    for cid, cls in enumerate(names):
        lst = by_class[cls]
        service = all(i.parent is None for i in lst) and cls in SERVICES
        w = Writer(); w.u32(cid); w.string(cls); w.u8(1 if service else 0); w.u32(len(lst)); w.refs([i.ref for i in lst])
        if service:
            w.raw(b"\x01" * len(lst))
        out.append(_chunk(b"INST", w.bytes()))
    for cid, cls in enumerate(names):
        lst = by_class[cls]
        pnames = sorted(lst[0].props)
        for i in lst:
            if sorted(i.props) != pnames:
                raise ValueError(f"{cls} instances have different properties: {set(pnames) ^ set(i.props)} (use fill_missing)")
        for p in pnames:
            kinds = {i.props[p][0] for i in lst}
            if len(kinds) != 1:
                raise ValueError(f"{cls}.{p} has several kinds: {kinds}")
            kind = kinds.pop()
            w = Writer(); w.u32(cid); w.string(p); w.u8(TYPE[kind])
            _write_values(w, kind, [i.props[p][1] for i in lst], sstr_index)
            out.append(_chunk(b"PROP", w.bytes()))
    w = Writer(); w.u8(0); w.u32(len(insts))
    w.refs([i.ref for i in insts]); w.refs([i.parent.ref if i.parent is not None else -1 for i in insts])
    out.append(_chunk(b"PRNT", w.bytes()))
    out.append(_chunk(b"END\x00", b"</roblox>", compress=False))
    data = b"".join(out)
    if path:
        with open(path, "wb") as f:
            f.write(data)
    return data


# Values for properties an instance does not carry (an instance from build.py's XML has only a few). Data that
# belongs to one instance (collision and mesh data, references, a pivot, any long or binary text) is left empty,
# which is what the XML place had; a plain setting takes the value most instances of that class already have.
NEUTRAL = {"AttributesSerialize": ("string", b""), "Tags": ("string", b""), "SourceAssetId": ("int64", -1),
           "DefinesCapabilities": ("bool", False), "SerializedOverrides": ("string", b"")}
BLANK = {"SharedString": b"", "Ref": None, "OptionalCFrame": None}


def _plain_text(v):
    if len(v) > 64:
        return False
    try:
        v.decode("utf-8")
    except UnicodeDecodeError:
        return False
    return True


def fill_missing(roots, log=None):
    """Gives every instance of a class the same property names: missing values from NEUTRAL, else the most common
    value among the instances of that class that have it. log(cls, prop, count, value) is told about each fill."""
    by_class = {}
    for i in walk_all(roots):
        by_class.setdefault(i.cls, []).append(i)
    for cls, lst in by_class.items():
        allp = set()
        for i in lst:
            allp.update(i.props)
        for p in sorted(allp):
            missing = [i for i in lst if p not in i.props]
            if not missing:
                continue
            kind = next(i.props[p][0] for i in lst if p in i.props)
            if p in NEUTRAL:
                fill = NEUTRAL[p]
            elif kind in BLANK:
                fill = (kind, BLANK[kind])
            else:
                count = {}
                for i in lst:
                    if p in i.props:
                        k, v = i.props[p]
                        count.setdefault((k, repr(v)), [0, (k, v)])[0] += 1
                fill = max(count.values(), key=lambda c: c[0])[1]
                if kind == "string" and not _plain_text(fill[1]):
                    fill = ("string", b"")
            for i in missing:
                i.props[p] = fill
            if log:
                log(cls, p, len(missing), fill)


# ------------------------------------------------------------------ XML (what build.py writes)
def _f(e, k):
    return float(e.find(k).text)


def _xml_value(e):
    tag = e.tag
    if tag in ("string", "ProtectedString"):
        return "string", (e.text or "").encode("utf-8")
    if tag == "BinaryString":
        return "string", base64.b64decode((e.text or "").strip())
    if tag == "Content":
        u = e.find("url")
        return "string", ((u.text or "") if u is not None else "").encode("utf-8")
    if tag == "bool":
        return "bool", (e.text or "").strip() == "true"
    if tag == "int":
        return "int", int(e.text)
    if tag == "int64":
        return "int64", int(e.text)
    if tag == "float":
        return "float", float(e.text)
    if tag == "double":
        return "double", float(e.text)
    if tag == "token":
        return "token", int(e.text)
    if tag == "Vector3":
        return "Vector3", (_f(e, "X"), _f(e, "Y"), _f(e, "Z"))
    if tag == "Vector2":
        return "Vector2", (_f(e, "X"), _f(e, "Y"))
    if tag == "Color3":
        return "Color3", (_f(e, "R"), _f(e, "G"), _f(e, "B"))
    if tag == "Color3uint8":
        v = int(e.text)
        return "Color3uint8", ((v >> 16) & 255, (v >> 8) & 255, v & 255)
    if tag == "CoordinateFrame":
        return "CFrame", tuple(_f(e, k) for k in ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"))
    if tag == "OptionalCoordinateFrame":  # WorldPivotData dos modelos do kit
        c = e.find("CFrame")
        return "OptionalCFrame", None if c is None else tuple(_f(c, k) for k in ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"))
    if tag == "PhysicalProperties":
        if (e.find("CustomPhysics").text or "").strip() != "true":
            return "PhysicalProperties", None
        return "PhysicalProperties", tuple(_f(e, k) for k in ("Density", "Friction", "Elasticity", "FrictionWeight", "ElasticityWeight"))
    if tag == "UDim2":
        return "UDim2", (_f(e, "XS"), int(e.find("XO").text), _f(e, "YS"), int(e.find("YO").text))
    if tag == "Ref":
        return "Ref", (e.text or "null").strip()
    raise ValueError(f"XML property type not handled: <{tag} name={e.get('name')!r}>")


def read_xml(text):
    """The <Item>s of a Roblox XML file as Inst trees (roots in file order)."""
    root = ET.fromstring(text)
    by_referent, refs = {}, []

    def item(e):
        i = Inst(e.get("class"))
        by_referent[e.get("referent")] = i
        props = e.find("Properties")
        for p in props if props is not None else []:
            kind, v = _xml_value(p)
            i.props[p.get("name")] = (kind, v)
            if kind == "Ref":
                refs.append((i, p.get("name")))
        for c in e.findall("Item"):
            i.add(item(c))
        return i

    roots = [item(e) for e in root.findall("Item")]
    for i, k in refs:
        v = i.props[k][1]
        i.props[k] = ("Ref", by_referent.get(v))
    return roots
