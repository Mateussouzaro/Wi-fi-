"""Creates the game passes and developer products of MAGIC ERA (Open Cloud; the proxy adds the API key,
which needs the game-passes and developer-products write permissions for the experience) and writes
src/RobuxIds.lua with the ids Roblox returns. Items already in RobuxIds are skipped.
Usage: criar_robux.py"""
import json, re, subprocess, os
U = '7123596760'
RAIZ = os.path.join(os.path.dirname(__file__), '..')
cfg = open(os.path.join(RAIZ, 'src', 'Config.lua')).read()
ids_path = os.path.join(RAIZ, 'src', 'RobuxIds.lua')
ids = dict((k, int(v)) for k, v in re.findall(r'(\w+) = (\d+)', open(ids_path).read()))
def item(k):
    m = re.search(r'\b' + k + r' = \{ nome = "([^"]+)", icone = "[^"]*", preco = (\d+), desc = "([^"]+)"', cfg)
    return m.group(1), int(m.group(2)), m.group(3)
def post(url, campos):
    args = ['curl', '-s', '-m', '60', '-X', 'POST', url]
    for c, v in campos.items(): args += ['--form-string', '%s=%s' % (c, v)]
    return subprocess.run(args, capture_output=True, text=True).stdout
for k in ['vip', 'moedas2x', 'mochila', 'asas']:
    if ids.get(k): continue
    nome, preco, desc = item(k)
    out = post('https://apis.roblox.com/game-passes/v1/universes/%s/game-passes' % U, {'name': nome, 'description': desc, 'price': str(preco), 'isForSale': 'true'})
    print(k, out[:300])
    m = re.search(r'"gamePassId"\s*:\s*"?(\d+)', out) or re.search(r'"id"\s*:\s*"?(\d+)', out)
    if m: ids[k] = int(m.group(1))
PRODUTOS = ['saco', 'bau', 'pocaoxp', 'trocagrimorio', 'item_lamina', 'item_manto', 'item_anel']
for k in PRODUTOS:
    if ids.get(k): continue
    nome, preco, desc = item(k)
    out = post('https://apis.roblox.com/developer-products/v2/universes/%s/developer-products' % U, {'name': nome, 'description': desc, 'price': str(preco), 'isForSale': 'true'})
    print(k, out[:300])
    m = re.search(r'"productId"\s*:\s*"?(\d+)', out) or re.search(r'"id"\s*:\s*"?(\d+)', out)
    if m: ids[k] = int(m.group(1))
PASSES = ['vip', 'moedas2x', 'mochila', 'asas']
open(ids_path, 'w').write("""-- RobuxIds (ModuleScript in ReplicatedStorage): the ids of the game passes and developer products of
-- MAGIC ERA, written by tools/criar_robux.py with the ids Roblox returned. 0 = not created yet
-- (the shop shows it as coming soon).
return {
	%s,
	%s,
}
""" % (', '.join('%s = %d' % (k, ids.get(k, 0)) for k in PASSES), ', '.join('%s = %d' % (k, ids.get(k, 0)) for k in PRODUTOS)))
print(ids)
