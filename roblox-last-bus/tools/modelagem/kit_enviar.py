#!/usr/bin/env python3
"""Envia as malhas das peças ao Roblox e escreve assets/modelos/kit.json (lido pelo build.py e pelo jogo).

python3 -I tools/modelagem/kit_enviar.py confere            conta triângulos, tamanhos e nomes, sem rede
python3 -I tools/modelagem/kit_enviar.py envia [regex]      só as peças novas ou mudadas (assinatura em kit_envios.json)

Várias peças vão no mesmo .glb (um Model = um envio); cada malha se chama "<peca>_1234_<n>" e o servidor de verdade devolve MeshId e tamanho.
A chave da API é posta pelo proxy (nunca aqui). Story: LASTBUS-KIT
"""
import concurrent.futures as cf
import hashlib
import importlib
import json
import os
import re
import subprocess
import sys
import time

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "..")]
import kit_base as K  # noqa: E402

for m in sorted(f[:-3] for f in os.listdir(AQUI) if f.startswith("lb_") and f.endswith(".py")):
    importlib.import_module(m)

RAIZ = os.path.normpath(os.path.join(AQUI, "../.."))
ALVO = os.path.join(RAIZ, "assets/modelos/kit.json")
ENVIOS = os.path.join(RAIZ, "assets/modelos/kit_envios.json")
API = "https://apis.roblox.com"
IDS = json.load(open(os.path.join(RAIZ, "config/ids.json")))
CRIADOR = "7901217110"
LIMITE = 9_000_000
ESPECIAIS = {"vidro", "luz", "liso", "tela"}
MATS = json.load(open(os.path.join(RAIZ, "assets/materiais/receitas.json")))


def curl(*a):
    r = subprocess.run(["curl", "-sS", "-m", "300", *a], capture_output=True, text=True)
    return r.stdout or r.stderr


def quantiza(v, d):
    return (np.round(np.asarray(v), d) + 0.0).tobytes()


def peca(chave):
    """[(nome no jogo, nome no arquivo, (pos, nor, uv, tri), tam, pos do centro)] em coordenadas do Roblox, mais colisões e pontos."""
    p = K.constroi(chave)
    r = []
    for n, ((parte, mat, tom), (pos, nor, uv, tri)) in enumerate(sorted(K.junta_tons(p.final()).items(), key=lambda q: (q[0][0], q[0][1], q[0][2] or ""))):
        q = np.stack([pos[:, 0], pos[:, 2], -pos[:, 1]], 1)
        lo, hi = q.min(0), q.max(0)
        r.append((K.nome_obj(parte, mat, tom), f"{chave}_1234_{n}", (pos, nor, uv, tri), hi - lo, (lo + hi) / 2, mat))
    red = lambda v: [round(float(x), 3) for x in v]
    cols = [dict(p=red((c[0], c[2], -c[1])), t=red((t[0], t[2], t[1])), g=round(g, 2), k=k) for c, t, g, k in p.cols]
    pts = [dict(n=n, p=red((c[0], c[2], -c[1])), g=round(g, 2)) for n, c, g in p.pts]
    return r, cols, pts


def confere(chaves):
    """Limites do Roblox e do jogo: 20 mil triângulos por malha; aviso acima de 9 mil por peça."""
    total, ruim, dados = 0, [], {}
    for c in chaves:
        P = peca(c)
        t = [len(d[3]) for _, _, d, _, _, _ in P[0]]
        total += sum(t)
        dados[c] = P
        for (nome, _, d, tam, _, mat), n in zip(P[0], t):
            if n > 20000 or max(tam) > 2040 or len(d[0]) > 60000:
                ruim.append(f"{c}/{nome}: {n} triângulos, tamanho {np.round(tam, 1)}")
            if mat not in ESPECIAIS and mat not in MATS:
                ruim.append(f"{c}/{nome}: material sem receita")
        if len({n for n, *_ in P[0]}) != len(P[0]):
            ruim.append(f"{c}: nomes repetidos")
        if sum(t) > 9000:
            print(f"  aviso: {c} tem {sum(t)} triângulos")
    print(f"{len(chaves)} peças, {sum(len(p[0]) for p in dados.values())} malhas, {total} triângulos; problemas: {len(ruim)}")
    for x in ruim:
        print("  !!", x)
    if ruim:
        raise SystemExit(1)
    return dados


def assinatura(p):
    h = hashlib.sha256()
    for nome, _, (pos, nor, uv, tri), _, _, _ in p[0]:
        h.update(nome.encode())
        h.update(quantiza(pos, 4) + quantiza(nor, 2) + quantiza(uv, 4) + np.asarray(tri, "<i4").tobytes())
    return h.hexdigest()


def pacotes(dados, trab):
    os.makedirs(trab, exist_ok=True)
    fila, atual, peso = [], [], 0
    for c, (p, _, _) in dados.items():
        b = sum(d[0].nbytes // 8 * 4 * 8 // 3 + d[3].size * 4 for _, _, d, _, _, _ in p)
        if atual and (peso + b > LIMITE or len(atual) >= 40):
            fila.append(atual)
            atual, peso = [], 0
        atual.append(c)
        peso += b
    fila.append(atual)
    r = []
    for i, cs in enumerate(fila):
        arq = f"{trab}/kit_{i}.glb"
        K.glb([(nome, "m", np.asarray(pos), np.asarray(nor), np.asarray(uv), np.asarray(tri), (0, 0, 0)) for c in cs for _, nome, (pos, nor, uv, tri), _, _, _ in dados[c][0]], arq)
        r.append((arq, cs))
    return r


def manda(item):
    arq, cs = item
    req = {"assetType": "Model", "displayName": f"LB_Kit_{hashlib.sha256(open(arq, 'rb').read()).hexdigest()[:10]}", "description": "Pecas do LAST BUS",
           "creationContext": {"creator": {"userId": CRIADOR}}}
    o = {}
    for t in range(6):
        try:
            o = json.loads(curl("-X", "POST", f"{API}/assets/v1/assets", "--form-string", "request=" + json.dumps(req),
                                "-F", f"fileContent=@{arq};type=model/gltf-binary"))
        except json.JSONDecodeError:
            o = {}
        if o.get("path"):
            break
        time.sleep(5 * (t + 1))
    if not o.get("path"):
        raise SystemExit(f"{arq}: {json.dumps(o)[:300]}")
    for _ in range(150):
        try:
            q = json.loads(curl(f"{API}/assets/v1/{o['path']}"))
        except json.JSONDecodeError:
            q = {}
        if q.get("done"):
            r = q.get("response") or {}
            if not r.get("assetId"):
                raise SystemExit(f"{arq} recusado: {json.dumps(q)[:300]}")
            return int(r["assetId"]), arq, cs
        time.sleep(3)
    raise SystemExit(f"{arq}: tempo esgotado")


LUAU = """-- @SEM_HARNESS
local IS = game:GetService("InsertService")
local function n(v) return math.round(v * 1000) / 1000 end
local r = {}
for _, id in ipairs({ %s }) do
    local ok, m = pcall(function() return IS:LoadAsset(id) end)
    if ok then
        for _, d in ipairs(m:GetDescendants()) do
            if d:IsA("MeshPart") then
                table.insert(r, { d.Name, d.MeshId, n(d.MeshSize.X), n(d.MeshSize.Y), n(d.MeshSize.Z), d.TextureID ~= "" })
            end
        end
    else
        table.insert(r, { "ERRO " .. id, tostring(m) })
    end
end
local H = game:GetService("HttpService")
for i = 1, #r, 40 do
    print("MALHAS " .. H:JSONEncode(table.move(r, i, math.min(#r, i + 39), 1, {})))
end
return 0
"""


def le_malhas(ids, trab):
    arq = os.path.join(RAIZ, "../production/qa/lastbus-versoes-saved.json")
    v = max(map(int, json.load(open(arq)))) if os.path.exists(arq) else 10  # a sessão só usa o InsertService: qualquer versão do lugar serve
    r = {}
    for i in range(0, len(ids), 5):
        arq = f"{trab}/le_{i}.luau"
        open(arq, "w").write(LUAU % ", ".join(map(str, ids[i:i + 5])))
        s = subprocess.run([sys.executable, "-I", os.path.join(RAIZ, "tools/testar_no_roblox.py"), str(IDS["universo"]), str(IDS["lugar"]), str(v), "--script", arq],
                           capture_output=True, text=True)
        m = re.search(r"^MALHAS (.*)$", s.stdout, re.M)
        if not m:
            raise SystemExit("leitura no Roblox falhou:\n" + (s.stdout + s.stderr)[-900:])
        for q in re.findall(r"^MALHAS (.*)$", s.stdout, re.M):
            for x in json.loads(q):
                r[x[0]] = x
    for k, x in r.items():
        if k.startswith("ERRO"):
            raise SystemExit(f"{k}: {x[1]}")
    return r


def envia(padrao):
    chaves = sorted(K.PECAS)
    dados = confere(chaves)
    velho = json.load(open(ENVIOS)) if os.path.exists(ENVIOS) else {}
    kit = json.load(open(ALVO)) if os.path.exists(ALVO) else {}
    ass = {c: assinatura(dados[c]) for c in chaves}
    fazer = {c: dados[c] for c in chaves if (velho.get(c, {}).get("sha") != ass[c] or c not in kit) and (not padrao or re.search(padrao, c))}
    print("para enviar:", len(fazer), "peças")
    trab = os.environ.get("KIT_TRAB", "/tmp/lb_kit_envio")
    if fazer:
        with cf.ThreadPoolExecutor(4) as ex:
            feitos = list(ex.map(manda, pacotes(fazer, trab)))
        for i, arq, cs in feitos:
            print(f"  {os.path.basename(arq)}: {len(cs)} peças -> asset {i}", flush=True)
        do = {c: i for i, _, cs in feitos for c in cs}
        L = le_malhas([i for i, _, _ in feitos], trab)
        for c in fazer:
            r = []
            for nome, n, _, tam, pos, _ in dados[c][0]:
                x = L.get(n)
                if not x or not re.fullmatch(r"rbxassetid://\d+", x[1]) or x[5]:
                    raise SystemExit(f"malha faltando ou com textura embutida: {c}/{nome} {x}")
                if np.abs(np.array(x[2:5]) - tam).max() > .02 + .002 * tam.max():
                    raise SystemExit(f"tamanho diferente: {c}/{nome} {x[2:5]} != {np.round(tam, 3)}")
                r.append(dict(nome=nome, malha=x[1], tam=[round(float(v), 3) for v in tam], pos=[round(float(v), 3) for v in pos]))
            kit[c] = dict(partes=r)
            velho[c] = dict(sha=ass[c], pacote=do[c])
    for c in chaves:
        if c in kit:
            kit[c]["cols"], kit[c]["pts"] = dados[c][1], dados[c][2]
    for c in list(kit):
        if c not in K.PECAS:
            print("  peça retirada do kit:", c)
            kit.pop(c)
            velho.pop(c, None)
    os.makedirs(os.path.dirname(ALVO), exist_ok=True)
    json.dump(dict(sorted(velho.items())), open(ENVIOS, "w"), indent=0)
    json.dump(dict(sorted(kit.items())), open(ALVO, "w"), separators=(",", ":"), ensure_ascii=False)
    print("kit.json:", len(kit), "peças,", sum(len(v["partes"]) for v in kit.values()), "malhas")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["envia"]:
        envia(a[1] if len(a) > 1 else None)
    elif a[:1] == ["confere"]:
        confere([c for c in sorted(K.PECAS) if len(a) < 2 or re.search(a[1], c)])
    else:
        raise SystemExit(__doc__)
