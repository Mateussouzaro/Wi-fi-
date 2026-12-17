import math
WX, DY = 1000, 24
def yW(z):
    if z <= 286: return 0.2
    if z < 500: return 0.2 + (DY - 0.2) * (z - 286) / 214
    return DY
wangan = [(WX, yW(z), z) for z in (290, 500, 1120)]
for a in range(175, 89, -5): wangan.append((1120 + 120 * math.cos(math.radians(a)), DY, 1120 + 120 * math.sin(math.radians(a))))
spiral = [(1460 + 70 * math.sin(math.radians(k * 5)), DY - (DY - 0.2) * k / 108, 1310 - 70 * math.cos(math.radians(k * 5))) for k in range(109)]
pts2 = [(400, 1630), (400, 1700), (440, 1716)]
legZ = [1716, 1760, 1804, 1848, 1892]; L, R = 262, 598
for k in range(1, 6):
    z = legZ[k - 1]; east = k % 2 == 1; xe = R if east else L
    if k == 5: xe = 410
    pts2.append((xe, z))
    if k == 5:
        for a in range(15, 91, 15):
            r = math.radians(a); pts2.append((410 + math.sin(r) * 20, z + 20 - math.cos(r) * 20))
    if k < 5:
        for a in range(15, 166, 15):
            r = math.radians(a); pts2.append((xe + (1 if east else -1) * math.sin(r) * 22, z + 22 - math.cos(r) * 22))
tot = sum(math.dist(pts2[i], pts2[i - 1]) for i in range(1, len(pts2)))
acc = 0; touge = []
for i, p in enumerate(pts2):
    if i: acc += math.dist(p, pts2[i - 1])
    y = 0.2 if p[1] <= 1705 else 0.2 + 95.8 * min(1, max(0, (acc - 70) / (tot - 70)))
    touge.append((p[0], y, p[1]))
