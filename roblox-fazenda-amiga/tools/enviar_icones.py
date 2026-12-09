"""Uploads the interface icons drawn by tools/icones_ui.js (PNG, 256x256, transparent) to the owner's account as
Image assets (Open Cloud; the proxy adds the API key), plus the map textures of tools/texturas_mapa.py (tx_*), records them in data/icones_ui.json and writes
src/IconesUI.lua (ModuleScript in ReplicatedStorage: name -> "rbxassetid://..."). Only new or changed icons go up.

Usage: node tools/icones_ui.js <folder> && python tools/enviar_icones.py <folder>
"""
import hashlib, json, os, subprocess, sys, time
PASTA = sys.argv[1]
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SAIDA = os.path.join(RAIZ, 'data', 'icones_ui.json')
USER = '7901217110'
feitos = json.load(open(SAIDA)) if os.path.exists(SAIDA) else {}


def curl(args):
    return subprocess.run(['curl', '-s', '-m', '120'] + args, capture_output=True, text=True).stdout


for arq in sorted(os.listdir(PASTA)):
    if not ((arq.startswith('ic_') or arq.startswith('tx_')) and arq.endswith('.png')):
        continue
    nome = arq[:-4]
    h = hashlib.sha1(open(os.path.join(PASTA, arq), 'rb').read()).hexdigest()[:12]
    if feitos.get(nome, {}).get('hash') == h:
        continue
    req = json.dumps({'assetType': 'Image', 'displayName': 'Craques UI ' + nome, 'description': 'Chute e Rouba - ícone ' + nome,
                      'creationContext': {'creator': {'userId': USER}}})
    op = {}
    for tentativa in range(4):
        out = curl(['-X', 'POST', 'https://apis.roblox.com/assets/v1/assets', '--form-string', 'request=' + req,
                    '-F', 'fileContent=@' + os.path.join(PASTA, arq) + ';type=image/png'])
        try:
            op = json.loads(out)
        except Exception:
            op = {}
        if 'path' in op:
            break
        time.sleep(5 * (tentativa + 1))
    aid = None
    for _ in range(60):
        st = json.loads(curl(['https://apis.roblox.com/assets/v1/' + op.get('path', '')]) or '{}') if op.get('path') else {}
        if st.get('done'):
            aid = st.get('response', {}).get('assetId')
            break
        time.sleep(2)
    print(nome, aid, flush=True)
    if aid:
        feitos[nome] = {'id': str(aid), 'hash': h}
json.dump(feitos, open(SAIDA, 'w'), indent=1, sort_keys=True)
linhas = ['-- IconesUI (ModuleScript in ReplicatedStorage): the interface icons drawn by tools/icones_ui.js (ic_*) and the',
          "-- map textures of tools/texturas_mapa.py (tx_*), uploaded by tools/enviar_icones.py to the owner's account (Image assets).", 'return {']
for nome in sorted(feitos):
    linhas.append('\t%s = "rbxassetid://%s",' % (nome, feitos[nome]['id']))
linhas.append('}')
open(os.path.join(RAIZ, 'src', 'IconesUI.lua'), 'w').write('\n'.join(linhas) + '\n')
print('IconesUI.lua:', len(feitos))
