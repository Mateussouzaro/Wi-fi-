"""Uploads the cut pieces of the visual pack as Image assets of the owner (Open Cloud; the proxy adds
the API key) and writes data/imagens.json (name -> asset id) and src/AssetIds.lua.
Only ids returned by Roblox are written. Resumable: names already in imagens.json are skipped.
Usage: upload_imagens.py <folder with lista.json>"""
import sys, os, json, time, subprocess, concurrent.futures as cf
PASTA = sys.argv[1]
RAIZ = os.path.join(os.path.dirname(__file__), '..')
SAIDA = os.path.join(RAIZ, 'data', 'imagens.json')
USER = '7901217110'
lista = json.load(open(os.path.join(PASTA, 'lista.json')))
feitos = json.load(open(SAIDA)) if os.path.exists(SAIDA) else {}
def curl(args):
    r = subprocess.run(['curl', '-s', '-m', '120'] + args, capture_output=True, text=True)
    return r.stdout
def enviar(nome):
    info = lista[nome]
    req = json.dumps({"assetType": "Image", "displayName": ("ME " + nome)[:50], "description": "Magic Era - " + info['desc'],
                      "creationContext": {"creator": {"userId": USER}}})
    for tentativa in range(4):
        out = curl(['-X', 'POST', 'https://apis.roblox.com/assets/v1/assets', '--form-string', 'request=' + req,
                    '-F', 'fileContent=@' + info['arquivo'] + ';type=image/png'])
        try:
            op = json.loads(out)
        except Exception:
            time.sleep(3 * (tentativa + 1)); continue
        if 'path' not in op:
            print(nome, 'erro', out[:200]); time.sleep(5 * (tentativa + 1)); continue
        for _ in range(40):
            st = json.loads(curl(['https://apis.roblox.com/assets/v1/' + op['path']]) or '{}')
            if st.get('done'):
                resp = st.get('response', {})
                return nome, resp.get('assetId'), (resp.get('moderationResult') or {}).get('moderationState')
            time.sleep(2)
    return nome, None, None
pend = [n for n in lista if n not in feitos]
print(len(pend), 'to send')
with cf.ThreadPoolExecutor(4) as ex:
    for nome, aid, mod in ex.map(enviar, pend):
        print(nome, aid, mod)
        if aid:
            feitos[nome] = aid
            json.dump(feitos, open(SAIDA, 'w'), indent=1, sort_keys=True)
# the Lua module with the real ids
linhas = ['-- AssetIds (ModuleScript in ReplicatedStorage): the images of the MAGIC ERA visual pack, uploaded to the',
          "-- owner's account by tools/upload_imagens.py. Every id here was returned by Roblox (none is invented).",
          'local M = {}']
for nome in sorted(feitos):
    linhas.append('M.%s = "rbxassetid://%s"' % (nome, feitos[nome]))
linhas.append('return M')
open(os.path.join(RAIZ, 'src', 'AssetIds.lua'), 'w').write('\n'.join(linhas) + '\n')
print('ids:', len(feitos), 'of', len(lista))
