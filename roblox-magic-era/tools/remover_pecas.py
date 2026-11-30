"""Opens the Knights' Plaza: removes from src/MapaDados.lua the map pieces whose real meshes stand inside
the plaza circle (found by checking every piece's mesh points above the ground, see PLANO.md).
The list is the line index of each piece in M.PECAS (0-based), so this runs once on a fresh MapaDados."""
import re, sys
REMOVER = [133, 173, 211, 222, 250, 391, 1840, 1847, 1848, 1849, 1877, 1891, 1892, 1902, 1906, 1907, 1909, 1910, 1911, 2075, 2236, 2356, 2375, 2588, 2648, 2649, 2828, 3028, 3135, 3228, 3429, 3665, 3781, 4103, 4112, 4143, 4393]  # every map piece touching the plaza circle (44 studs around (-96, -160)): rocks, bushes, a tree, mud and sand mounds, grass
p = sys.argv[1] if len(sys.argv) > 1 else 'src/MapaDados.lua'
s = open(p).read()
a = s.index('M.PECAS = [[\n') + len('M.PECAS = [[\n')
b = s.index(']]', a)
linhas = s[a:b].rstrip('\n').split('\n')
assert len(linhas) == 4443, 'MapaDados already changed (%d pieces)' % len(linhas)
fica = [l for i, l in enumerate(linhas) if i not in set(REMOVER)]
open(p, 'w').write(s[:a] + '\n'.join(fica) + '\n' + s[b:])
print('pieces', len(linhas), '->', len(fica))
