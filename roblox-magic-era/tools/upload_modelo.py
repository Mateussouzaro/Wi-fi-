"""Uploads one GLB as a Model asset of the owner (Open Cloud; the proxy adds the API key) and records
name -> asset id in data/modelos_extra.json. Usage: upload_modelo.py <name> <file.glb> [description]"""
import sys, os, json, time, subprocess
NOME, ARQ = sys.argv[1], sys.argv[2]
DESC = sys.argv[3] if len(sys.argv) > 3 else 'Magic Era'
RAIZ = os.path.join(os.path.dirname(__file__), '..')
SAIDA = os.path.join(RAIZ, 'data', 'modelos_extra.json')  # (modelos.json is the pack's mapping)
USER = '7901217110'
feitos = json.load(open(SAIDA)) if os.path.exists(SAIDA) else {}
def curl(args):
    return subprocess.run(['curl', '-s', '-m', '180'] + args, capture_output=True, text=True).stdout
req = json.dumps({"assetType": "Model", "displayName": ("ME " + NOME)[:50], "description": DESC,
                  "creationContext": {"creator": {"userId": USER}}})
for tentativa in range(5):
    out = curl(['-X', 'POST', 'https://apis.roblox.com/assets/v1/assets', '--form-string', 'request=' + req,
                '-F', 'fileContent=@' + ARQ + ';type=model/gltf-binary'])
    try:
        op = json.loads(out)
    except Exception:
        op = {}
    if 'path' in op or 'operationId' in op:
        break
    print('erro', out[:300]); time.sleep(6 * (tentativa + 1))
caminho = op.get('path') or ('operations/' + op['operationId'])
for _ in range(120):
    st = json.loads(curl(['https://apis.roblox.com/assets/v1/' + caminho]) or '{}')
    if st.get('done'):
        resp = st.get('response', {})
        aid = resp.get('assetId')
        print(NOME, aid, (resp.get('moderationResult') or {}).get('moderationState'), st.get('error'))
        if aid:
            feitos[NOME] = aid
            json.dump(feitos, open(SAIDA, 'w'), indent=1, sort_keys=True)
        break
    time.sleep(3)
