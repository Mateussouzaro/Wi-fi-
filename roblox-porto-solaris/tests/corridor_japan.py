# "Nothing solid on the road": for every stretch of the new roads, a box as wide as the road
# (minus half a stud on each side), from 0.6 to 8 studs above the surface, must be empty.
import json, math, numpy as np
P = json.load(open('parts.json'))
SOLID = [p for p in P if p['c'] in ('Part', 'WedgePart') and p['s'][1] > 0.06 and not p.get('tr') and not p.get('nc') and p['m'] != 'Material.Neon']
B = [(p, np.array(p['p']), np.array(p['r']).reshape(3, 3), np.array(p['s']) / 2) for p in SOLID]
CEN = np.array([b[1] for b in B]); RAD = np.array([np.linalg.norm(b[3]) for b in B])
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
def corridor(name, pts, width):
    bad = {}
    for i in range(len(pts) - 1):
        a, b = np.array(pts[i], float), np.array(pts[i + 1], float)
        L = np.linalg.norm(b - a)
        if L < 1e-6: continue
        f = (b - a) / L; r = np.cross(f, [0, 1, 0.]); r /= np.linalg.norm(r); u = np.cross(r, f)
        R = np.stack([r, u, -f], axis=1); h = np.array([width / 2 - 0.5, 3.7, L / 2])
        c = (a + b) / 2 + u * 4.3
        near = np.where(np.linalg.norm(CEN - c, axis=1) < RAD + np.linalg.norm(h) + 1)[0]
        for j in near:
            p, c2, R2, h2 = B[j]
            if sat(c, R, h, c2, R2, h2): bad[tuple(round(v, 1) for v in p['p'])] = (p['m'], tuple(p['s']))
    print(f"{name}: {'OK' if not bad else 'OBSTÁCULO (' + str(len(bad)) + ')'}")
    for k, v in list(bad.items())[:6]: print('   ', k, v)
    return not bad
exec(open('japan_paths.py').read())
ok = True
ok &= corridor('Wangan (rampa, mar, ponte, curva)', wangan, 40.4)
ok &= corridor('Wangan reta leste', [(1130, 24, 1240), (1375, 24, 1240)], 40.4)
ok &= corridor('Espiral', spiral, 22.6)
ok &= corridor('Touge (serra)', touge, 17.4)
ok &= corridor('Túnel', [(-120, 0.2, 1300), (150, 0.2, 1300)], 23)
for nm, a, b, w in [('Rua Shijo', (150, 1300), (640, 1300), 24), ('Rua Gion', (150, 1460), (640, 1460), 16), ('Rua Karasuma', (400, 1060), (400, 1630), 20),
                    ('Tóquio z1150', (650, 1150), (1100, 1150), 22), ('Tóquio z1300', (650, 1300), (1100, 1300), 26), ('Tóquio z1460', (650, 1460), (1105, 1460), 22),
                    ('Tóquio x700', (700, 1085), (700, 1555), 22), ('Tóquio x850', (850, 1085), (850, 1640), 26), ('Tóquio x1070', (1070, 1085), (1070, 1555), 22),
                    ('Estrada z1640', (400, 1640), (1400, 1640), 22), ('Rota Fuji', (1400, 1405), (1400, 2195), 22), ('Acesso ao pagode', (1050, 1645), (1050, 1752), 16)]:
    ok &= corridor(nm, [(a[0], 0.2, a[1]), (b[0], 0.2, b[1])], w)
print('ALL OK' if ok else 'PROBLEMS')
