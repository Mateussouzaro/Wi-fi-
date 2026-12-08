"""Runs tests/teste_no_roblox.luau in a real Roblox server (Open Cloud Luau Execution; the proxy adds the API key)
against a saved version of the place, prints the server output and exits 1 if anything failed.
Copied from roblox-porto-solaris-novo/tools/testar_no_roblox.py. Refuses any pair but this game's.

Usage: python3 tools/testar_no_roblox.py <universe> <place> <version>
"""
import json, os, subprocess, sys, time

U, P, V = sys.argv[1:4]
if (U, P) != ('10781707792', '111847059153946'):
    sys.exit('recusado: só o universo 10781707792 / lugar 111847059153946')
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
script = open(os.path.join(RAIZ, 'tests', 'teste_no_roblox.luau'), encoding='utf-8').read()


def curl(args):
    return subprocess.run(['curl', '-sS', '-m', '60'] + args, capture_output=True, text=True).stdout


url = f'https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}/versions/{V}/luau-execution-session-tasks'
out = curl(['-X', 'POST', url, '-H', 'Content-Type: application/json', '--data-binary', json.dumps({'script': script, 'timeout': '120s'})])
tarefa = json.loads(out)
if 'path' not in tarefa:
    print('não consegui criar a tarefa:', out[:500])
    sys.exit(2)
for _ in range(90):
    st = json.loads(curl(['https://apis.roblox.com/cloud/v2/' + tarefa['path']]))
    if st.get('state') in ('COMPLETE', 'FAILED', 'CANCELLED'):
        break
    time.sleep(3)
logs = json.loads(curl(['https://apis.roblox.com/cloud/v2/' + tarefa['path'] + '/logs']))
for entrada in logs.get('luauExecutionSessionTaskLogs', []):
    for m in entrada.get('messages', []):
        print(m)
print('estado:', st.get('state'), '| retorno:', st.get('output'), '| erro:', st.get('error'))
sys.exit(0 if st.get('state') == 'COMPLETE' and st.get('output', {}).get('results') == [0] else 1)
