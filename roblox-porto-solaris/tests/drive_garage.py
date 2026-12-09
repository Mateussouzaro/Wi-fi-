# Drives a car-sized box along the route térreo -> piso 1 -> piso 2 -> terraço (and the aisles)
# and checks that no solid part of the garage gets in the way (SAT, oriented boxes).
import json, math
import numpy as np
P = json.load(open('parts.json'))
OX, OZ = -640, 1090
G = [p for p in P if OX - 30 < p['p'][0] < OX + 230 and OZ - 30 < p['p'][2] < OZ + 200 and p['c'] in ('Part', 'WedgePart')]
def obb(p):
    R = np.array(p['r']).reshape(3, 3)
    return np.array(p['p']), R, np.array(p['s']) / 2
B = [(p, obb(p)) for p in G if p['s'][1] > 0.06 and p['n'] in ('Part','Base','Raiz') and not (abs(p['p'][2]-(OZ+4))<1.5 and abs(p['p'][1]-3.5)<0.6) and not (p['m'] == 'Material.Neon') ]
def sat(c1, R1, h1, c2, R2, h2):
    T = c2 - c1
    axes = [R1[:, i] for i in range(3)] + [R2[:, i] for i in range(3)]
    for a in range(3):
        for b in range(3):
            v = np.cross(R1[:, a], R2[:, b])
            if np.linalg.norm(v) > 1e-6: axes.append(v / np.linalg.norm(v))
    for ax in axes:
        r1 = sum(h1[i] * abs(ax @ R1[:, i]) for i in range(3))
        r2 = sum(h2[i] * abs(ax @ R2[:, i]) for i in range(3))
        if abs(T @ ax) > r1 + r2 - 1e-3: return False
    return True
LV = [0.3, 14, 28, 42]
def car(x, y, z, heading):
    # car envelope: 9.5 wide, from 0.4 above the road to 7.6, 20 long; heading = (dx, dy, dz) unit
    f = np.array(heading, float); f /= np.linalg.norm(f)
    up0 = np.array([0, 1, 0.])
    r = np.cross(f, up0); r /= np.linalg.norm(r)
    u = np.cross(r, f)
    R = np.stack([r, u, -f], axis=1)
    c = np.array([OX + x, y, OZ + z]) + u * (1.6 + 3.1)
    return c, R, np.array([4.75, 3.1, 9.5])
def check(name, pts):
    bad = set()
    for i in range(len(pts) - 1):
        a, b = np.array(pts[i], float), np.array(pts[i + 1], float)
        if np.linalg.norm(b - a) < 1e-6: continue
        n = max(1, int(np.linalg.norm(b - a) / 3))
        for k in range(n + 1):
            q = a + (b - a) * k / n
            c, R, h = car(q[0], q[1], q[2], b - a)
            for p, (c2, R2, h2) in B:
                if np.linalg.norm(c2 - c) > np.linalg.norm(h2) + 12: continue
                if sat(c, R, h, c2, R2, h2): bad.add((p['n'], p['m'], tuple(round(v, 1) for v in p['p']), tuple(p['s'])))
    print(f"{name}: {'OK' if not bad else 'BLOCKED'}")
    for b in list(bad)[:6]: print('   ', b)
    return not bad
def arc(cx, cz, r, a0, a1, y, n=9):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * k / n)), y, cz + r * math.sin(math.radians(a0 + (a1 - a0) * k / n))) for k in range(n + 1)]
ok = True
L = LV
up = [(194, L[0], -20), (194, L[0], 36)]
for k in range(3):
    y1 = L[k + 1]
    up += [(194, y1, 140)] + arc(173, 140, 21, 0, 90, y1) + arc(144, 140, 21, 90, 180, y1) + arc(144, 36, 21, 180, 270, y1)
    if k < 2: up += arc(173, 36, 21, 270, 360, y1)
ok &= check('SUBIDA completa (rua -> terraço, curvas reais)', up)
down = [(41, L[3], 110)]
for k in range(3, 0, -1):
    y1, y0 = L[k], L[k - 1]
    down += arc(62, 140, 21, 180, 90, y1) + arc(153, 140, 21, 90, 0, y1) + [(174, y0, 36)]
    if k > 1: down += arc(153, 36, 21, 0, -90, y0) + arc(62, 36, 21, -90, -180, y0) + [(41, y0, 110)]
down += [(174, L[0], 0), (174, L[0], -20)]
ok &= check('DESCIDA completa (terraço -> saída, curvas reais)', down)
for k, y in enumerate(LV):
    ok &= check(f'{["térreo","piso 1","piso 2","terraço"][k]}: corredores', [(150, y, 16), (41, y, 16), (41, y, 160), (123, y, 160), (123, y, 16), (150, y, 16)])
print('ALL OK' if ok else 'PROBLEMS')
