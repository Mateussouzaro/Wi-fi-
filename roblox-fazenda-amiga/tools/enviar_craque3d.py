"""Uploads a craque sculpted by tools/gen_craque.py to the owner's Roblox account (Open Cloud; the proxy adds the
API key): the pieces (<id>.glb) as one Model asset and each piece's texture as an Image asset. Records the ids in
data/modelos3d.json and writes src/Modelos3D.lua (ModuleScript in ReplicatedStorage) with, per craque, the model,
the textures, each piece's box, the hip and shoulder pivots and the default jersey colour.

Usage: python tools/enviar_craque3d.py <folder written by gen_craque.py> <id>
"""
import hashlib, json, os, subprocess, sys, time

PASTA, ID = sys.argv[1], sys.argv[2]
DIR = os.path.join(PASTA, ID)
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SAIDA = os.path.join(RAIZ, 'data', 'modelos3d.json')
USER = '7901217110'
feitos = json.load(open(SAIDA)) if os.path.exists(SAIDA) else {}
info = json.load(open(os.path.join(DIR, ID + '.json')))


def curl(args):
    return subprocess.run(['curl', '-s', '-m', '180'] + args, capture_output=True, text=True).stdout


def hashof(f):
    return hashlib.sha1(open(f, 'rb').read()).hexdigest()[:12]


def enviar(tipo, arq, nome, mime):
    req = json.dumps({'assetType': tipo, 'displayName': nome[:50], 'description': 'Chute e Rouba - craque 3D ' + ID,
                      'creationContext': {'creator': {'userId': USER}}})
    for tentativa in range(5):
        out = curl(['-X', 'POST', 'https://apis.roblox.com/assets/v1/assets', '--form-string', 'request=' + req,
                    '-F', 'fileContent=@' + arq + ';type=' + mime])
        try:
            op = json.loads(out)
        except Exception:
            op = {}
        if 'path' in op:
            break
        print(nome, 'erro no envio', out[:300], flush=True)
        time.sleep(6 * (tentativa + 1))
    else:
        return None, None
    for _ in range(120):
        st = json.loads(curl(['https://apis.roblox.com/assets/v1/' + op['path']]) or '{}')
        if st.get('done'):
            r = st.get('response', {})
            if st.get('error'):
                print(nome, 'erro', st['error'], flush=True)
            return r.get('assetId'), (r.get('moderationResult') or {}).get('moderationState')
        time.sleep(3)
    return None, 'timeout'


reg = feitos.get(ID, {})
glb = os.path.join(DIR, ID + '.glb')
if reg.get('modelo_hash') != hashof(glb) or not reg.get('modelo'):
    aid, mod = enviar('Model', glb, 'Craque 3D ' + ID, 'model/gltf-binary')
    print('modelo', aid, mod, flush=True)
    if aid:
        reg['modelo'], reg['modelo_hash'] = str(aid), hashof(glb)
reg.setdefault('texturas', {})
reg.setdefault('texturas_hash', {})
for peca in info['pecas']:
    png = os.path.join(DIR, peca + '.png')
    if reg['texturas_hash'].get(peca) == hashof(png) and reg['texturas'].get(peca):
        continue
    aid, mod = enviar('Image', png, 'Craque 3D ' + ID + ' ' + peca, 'image/png')
    print(peca, aid, mod, flush=True)
    if aid:
        reg['texturas'][peca], reg['texturas_hash'][peca] = str(aid), hashof(png)
reg['info'] = info
feitos[ID] = reg
json.dump(feitos, open(SAIDA, 'w'), indent=1, sort_keys=True)


def lua_v(v):
    return '{ ' + ', '.join(repr(round(x, 4)) for x in v) + ' }'


linhas = ['-- Modelos3D (ModuleScript in ReplicatedStorage): the craques sculpted in 3D (tools/gen_craque.py), uploaded by',
          "-- tools/enviar_craque3d.py to the owner's account. Per craque: the Model asset (its pieces, UVs only), each",
          "-- piece's texture, each piece's box in studs (feet on y = 0, face to -Z), the hip/shoulder pivots and the",
          '-- default jersey colour (the jersey texels are see-through: the piece\'s Color shows, so mutations recolour it).',
          'local M = {}']
for cid in sorted(feitos):
    r = feitos[cid]
    inf = r.get('info', {})
    if not r.get('modelo') or len(r.get('texturas', {})) < len(inf.get('pecas', [])):
        continue
    linhas.append('M.%s = {' % cid)
    linhas.append('\tmodelo = %s,' % r['modelo'])
    linhas.append('\ttexturas = { %s },' % ', '.join('%s = "rbxassetid://%s"' % (p, r['texturas'][p]) for p in inf['pecas']))
    linhas.append('\tcaixas = {')
    for p in inf['pecas']:
        c = inf['caixas'][p]
        linhas.append('\t\t%s = { min = %s, max = %s },' % (p, lua_v(c['min']), lua_v(c['max'])))
    linhas.append('\t},')
    linhas.append('\tpivos = { %s },' % ', '.join('%s = %s' % (p, lua_v(v)) for p, v in sorted(inf['pivos'].items())))
    linhas.append('\tcamisa = %s,' % lua_v(inf['camisa']))
    linhas.append('}')
linhas.append('return M')
open(os.path.join(RAIZ, 'src', 'Modelos3D.lua'), 'w').write('\n'.join(linhas) + '\n')
print('Modelos3D.lua ok:', [c for c in feitos])
