"""Uploads the GLB models used by the map to the owner's Roblox account (Open Cloud assets API)
and records obj -> assetId in a JSON file. Resumable: already-uploaded objects are skipped."""
import json, os, subprocess, sys, time
S = sys.argv[1]            # scratch dir with glb/ and layout.json
OUT = sys.argv[2]          # json mapping file
USER = "7901217110"
L = json.load(open(os.path.join(S, 'layout.json')))
objs = sorted({p['obj'] for p in L})
done = json.load(open(OUT)) if os.path.exists(OUT) else {}
def curl(args):
    r = subprocess.run(['curl', '-s', '-m', '60'] + args, capture_output=True, text=True)
    try: return json.loads(r.stdout)
    except Exception: return {'raw': r.stdout[:300]}
import threading
lock = threading.Lock()
todo = [o for o in objs if o not in done and os.path.exists(os.path.join(S, 'slavic', 'glb', o + '.glb'))]
def worker():
    while True:
        with lock:
            if not todo: return
            obj = todo.pop(0)
        f = os.path.join(S, 'slavic', 'glb', obj + '.glb')
        req = json.dumps({"assetType": "Model", "displayName": ("ME " + obj)[:50], "description": "Magic Era - mapa",
                          "creationContext": {"creator": {"userId": USER}}})
        r = {}
        for attempt in range(6):
            r = curl(['-X', 'POST', 'https://apis.roblox.com/assets/v1/assets', '--form-string', 'request=' + req,
                      '-F', 'fileContent=@' + f + ';type=model/gltf-binary'])
            if 'operationId' in r: break
            print('retry', obj, r, flush=True)
            time.sleep(8 * (attempt + 1))
        op = r.get('operationId')
        res = {'erro': str(r)[:200]}
        if op:
            res = {'op': op}
            for _ in range(60):
                time.sleep(3)
                st = curl(['https://apis.roblox.com/assets/v1/operations/' + op])
                if st.get('done'):
                    resp = st.get('response', {})
                    res = {'id': resp.get('assetId'), 'mod': resp.get('moderationResult', {}).get('moderationState'), 'err': st.get('error')}
                    break
        with lock:
            done[obj] = res
            json.dump(done, open(OUT, 'w'), indent=0)
            print(len(done), obj, res, flush=True)
threads = [threading.Thread(target=worker) for _ in range(4)]
for t in threads: t.start()
for t in threads: t.join()
print('FIM', len(done), 'enviados de', len(objs))
