# Drives a car-sized box along every new road of the Japan island and checks for obstacles.
import json, math, numpy as np
P = json.load(open('parts.json'))
SOLID = [p for p in P if p['c'] in ('Part', 'WedgePart') and p['s'][1] > 0.06 and not p.get('tr') and not p.get('nc') and p['m'] != 'Material.Neon']
# skip the traffic models' parts (they are not solid for cars) by excluding names used in traffic: they are 'Part' too, so drop parts that belong to vehicles placed at their spawn points
def obb(p): return np.array(p['p']), np.array(p['r']).reshape(3, 3), np.array(p['s']) / 2
B = [(p, obb(p)) for p in SOLID]
C = np.array([b[1][0] for b in B]); RAD = np.array([np.linalg.norm(b[1][2]) for b in B])
def sat(c1, R1, h1, c2, R2, h2):
    T = c2 - c1
    axes = [R1[:, i] for i in range(3)] + [R2[:, i] for i in range(3)]
    for a in range(3):
        for b in range(3):
            v = np.cross(R1[:, a], R2[:, b]); n = np.linalg.norm(v)
            if n > 1e-6: axes.append(v / n)
    for ax in axes:
        if abs(T @ ax) > sum(h1[i] * abs(ax @ R1[:, i]) for i in range(3)) + sum(h2[i] * abs(ax @ R2[:, i]) for i in range(3)) - 1e-3: return False
    return True
def car(q, heading):
    f = np.array(heading, float); f /= np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0.]); r /= np.linalg.norm(r); u = np.cross(r, f)
    return q + u * 4.7, np.stack([r, u, -f], axis=1), np.array([4.75, 3.1, 9.5])
def check(name, pts, ignore=lambda p: False):
    bad = {}
    for i in range(len(pts) - 1):
        a, b = np.array(pts[i], float), np.array(pts[i + 1], float)
        if np.linalg.norm(b - a) < 1e-6: continue
        n = max(1, int(np.linalg.norm(b - a) / 3))
        for k in range(n + 1):
            q = a + (b - a) * k / n
            c, R, h = car(q, b - a)
            near = np.where(np.linalg.norm(C - c, axis=1) < RAD + 12)[0]
            for j in near:
                p, (c2, R2, h2) = B[j]
                if ignore(p): continue
                if sat(c, R, h, c2, R2, h2): bad[tuple(round(v, 1) for v in p['p'])] = (p['m'], tuple(p['s']), tuple(np.round(q, 1)))
    print(f"{name}: {'OK' if not bad else 'BLOCKED (' + str(len(bad)) + ')'}")
    for k, v in list(bad.items())[:5]: print('   ', k, v)
    return not bad
ok = True
# Wangan centre line
WX, DY = 1000, 24
def yW(z):
    if z <= 286: return 0.2
    if z < 500: return 0.2 + (DY - 0.2) * (z - 286) / 214
    return DY
path = [(WX, yW(z), z) for z in (275, 286, 500, 1120)]
for a in range(170, 89, -10): path.append((1120 + 120 * math.cos(math.radians(a)), DY, 1120 + 120 * math.sin(math.radians(a))))
path.append((1460, DY, 1240))
spiral = [(1460 + 70 * math.sin(math.radians(k * 10)), DY - (DY - 0.2) * k / 54, 1310 - 70 * math.cos(math.radians(k * 10))) for k in range(55)]
full = path + spiral[1:] + [(1395, 0.2, 1380)]
def lane(pts, o):
    res = []
    for i in range(len(pts)):
        a, b = np.array(pts[max(0, i - 1)]), np.array(pts[min(len(pts) - 1, i + 1)])
        d = np.array([b[0] - a[0], 0, b[2] - a[2]]); d /= np.linalg.norm(d)
        left = np.array([d[2], 0, -d[0]])
        res.append(tuple(np.array(pts[i]) + left * o))
    return res
for o in (-13.5, -4.5, 4.5, 13.5):
    ok &= check(f'Wangan faixa {o:+}', lane(path, o))
for o in (-5, 5):
    ok &= check(f'Espiral faixa {o:+}', lane(spiral, o))
# touge (same construction as JapaoMontanha.lua)
pts2 = [(400, 1630), (400, 1700), (440, 1716)]
legZ = [1716, 1760, 1804, 1848, 1892]; L, R = 262, 598
for k in range(1, 6):
    z = legZ[k - 1]; east = k % 2 == 1; xe = R if east else L
    if k == 5: xe = 430
    pts2.append((xe, z))
    if k < 5:
        for a in range(15, 166, 15):
            r = math.radians(a); pts2.append((xe + (1 if east else -1) * math.sin(r) * 22, z + 22 - math.cos(r) * 22))
        pts2.append((xe, z + 44))
pts2.append((430, 1912))
tot = sum(math.dist(pts2[i], pts2[i - 1]) for i in range(1, len(pts2)))
acc = 0; touge = []
for i, p in enumerate(pts2):
    if i: acc += math.dist(p, pts2[i - 1])
    y = 0.2 if p[1] <= 1705 else 0.2 + 95.8 * min(1, max(0, (acc - 70) / (tot - 70)))
    touge.append((p[0], y, p[1]))
for o in (-4.2, 4.2):
    ok &= check(f'Touge faixa {o:+}', lane(touge, o))
# tunnel and Kyoto/Tóquio streets
ok &= check('Túnel Kowloon -> Kyoto', [(-120, 0.2, 1294), (150, 0.2, 1294)])
ok &= check('Túnel Kyoto -> Kowloon', [(150, 0.2, 1306), (-120, 0.2, 1306)])
ok &= check('Rua Shijo', [(150, 0.25, 1295), (640, 0.25, 1295)])
ok &= check('Rua Karasuma', [(395, 0.25, 1060), (395, 0.25, 1630)])
for (nm, a, b) in [('Tóquio z1150', (650, 1145), (1100, 1145)), ('Tóquio z1300', (650, 1295), (1100, 1295)), ('Tóquio z1460', (650, 1455), (1110, 1455)),
                   ('Tóquio x700', (705, 1085), (705, 1555)), ('Tóquio x850', (855, 1085), (855, 1640)), ('Tóquio x1070', (1075, 1085), (1075, 1555)),
                   ('Estrada z1640', (400, 1635), (1400, 1635)), ('Rota Fuji', (1395, 1400), (1395, 2190))]:
    ok &= check(nm, [(a[0], 0.25, a[1]), (b[0], 0.25, b[1])])
print('ALL OK' if ok else 'PROBLEMS')
