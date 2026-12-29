#!/usr/bin/env python3
"""kit_enviar.py — confere, empacota e envia as peças do kit; lê as malhas num servidor Roblox e escreve assets/modelos/kit.json.

uso (em roblox-faceless/):
  python3 tools/modelagem/kit_enviar.py confere [regex]    caixa, partes, faces viradas e orçamento contra design/kit.md
  python3 tools/modelagem/kit_enviar.py envia [regex]      sobe só o que mudou (assinatura da geometria) e atualiza kit.json
O proxy injeta a chave da Open Cloud; este script não lê nem imprime chave. Criador fixo: usuário 7901217110.
Story: FACELESS-KIT
"""
import hashlib
import importlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import kit_base as K

FORA = {"kit_base.py", "kit_previa.py", "kit_enviar.py", "kit_cenas.py"}
for m in sorted(f[:-3] for f in os.listdir(AQUI) if f.startswith("kit_") and f.endswith(".py") and f not in FORA):
    importlib.import_module(m)

UNIVERSO, LUGAR, CRIADOR = "10780697961", "112805580385076", "7901217110"
API = "https://apis.roblox.com"
KIT_JSON, ENVIOS = os.path.join(K.RAIZ, "assets/modelos/kit.json"), os.path.join(K.RAIZ, "assets/modelos/kit_envios.json")
MB = 9_000_000
NA_MAO = {"megafone": 4500, "megafone_vip": 4500, "lanterna_especial": 4500, "tenis": 3500, **{"uni_" + n: 9500 for n in ("mensageiro", "governanta", "zelador", "gerente", "honra")}}  # vistos de perto: na mão, no máximo um por jogador, e na vitrine do balcão, um só


def tabela():
    """{chave: (L, A, P, pivô, partes)} lida de design/kit.md."""
    t = open(os.path.join(K.RAIZ, "design/kit.md"), encoding="utf-8").read()
    t = t[t.index("<!-- KIT:INICIO"):t.index("<!-- KIT:FIM")]
    out = {}
    for m in re.finditer(r"^\| `(\w+)` \| ([\d.]+) × ([\d.]+) × ([\d.]+) \| (\w+) \| ([^|]+) \|", t, re.M):
        partes = [] if m[6].strip() == "—" else [q.strip() for q in m[6].split(",")]
        out[m[1]] = (float(m[2]), float(m[3]), float(m[4]), m[5], partes)
    return out


def caixa(L, A, P, piv):
    """Limites (lo, hi) em eixos do Blender."""
    y = {"modulo": (0, P), "parede": (0, P), "lance": (0, P)}.get(piv, (-P / 2, P / 2))
    z = {"parede": (-A / 2, A / 2), "teto": (-A, 0), "piso": (-A, 0)}.get(piv, (0, A))
    return np.array([-L / 2, y[0], z[0]]), np.array([L / 2, y[1], z[1]])


def objetos(chave):
    """[(nome, material, pos, nor, uv, tri)] de uma peça."""
    return [(K.nome_obj(p, m, t), m, *d) for (p, m, t), d in sorted(K.constroi(chave).final().items(), key=lambda q: str(q[0]))]


def confere(chaves):
    tab, avisos, total = tabela(), [], 0
    for c in chaves:
        base = c if c in tab else re.sub(r"_[bc]$", "", c)
        o = objetos(c)
        P = np.concatenate([q[2] for q in o])
        lo, hi, n = P.min(0), P.max(0), sum(len(q[5]) for q in o)
        total += n
        if base not in tab:
            avisos.append(f"{c}: não está no kit.md")
            continue
        L, A, D, piv, partes = tab[base]
        a, b = caixa(L, A, D, piv)
        fora = np.maximum(np.maximum(a - lo, hi - b), 0)
        if (fora > (.12, .40, .50 if piv == "teto" else .22)).any():  # a cornija avança até 1.06 lá no alto; o código não colide com ela
            avisos.append(f"{c}: passa da caixa x {fora[0]:.2f} y {fora[1]:.2f} z {fora[2]:.2f}")
        folga = ((hi - lo) / np.maximum(b - a, .2))
        if folga.min() < .55 and piv not in ("piso", "forro", "modulo") and D > .2:
            avisos.append(f"{c}: menor que a caixa ({', '.join(f'{v:.2f}' for v in hi - lo)}) contra ({L}, {D}, {A})")
        tem = {q[0].split("__")[0] for q in o}
        falta = [q for q in partes if q not in tem]
        if falta:
            avisos.append(f"{c}: faltam as partes {falta}")
        if tem - set(partes) - {"Fixo"}:
            avisos.append(f"{c}: partes a mais {sorted(tem - set(partes) - {'Fixo'})}")
        lim = NA_MAO.get(c) or (1500 if piv == "modulo" else 6000 if max(L, A, D) >= 9 or L * A * D > 200 else 3000)
        if n > lim * 1.25:
            avisos.append(f"{c}: {n} tris (limite {lim})")
        inv = sum(int((((np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])) * nn[t].mean(1)).sum(1) < 0).sum()) for _, _, p, nn, _, t in o)
        if inv:
            avisos.append(f"{c}: {inv} faces viradas")
    falta = sorted(set(tab) - set(K.PECAS))
    print(f"{len(chaves)} peças, {total} tris no total; faltam {len(falta)} chaves do kit.md: {' '.join(falta)}")
    print(*avisos, sep="\n")
    return avisos


def curl(a):
    r = subprocess.run(["curl", "-sS", "-m", "240", "-w", "\n%{http_code}", *a], capture_output=True, text=True)
    b, _, c = r.stdout.rpartition("\n")
    return int(c or 0), b


def sobe(arq, nome):
    req = {"assetType": "Model", "displayName": nome, "description": "FACELESS - pecas originais do hotel.", "creationContext": {"creator": {"userId": CRIADOR}}}
    for t in range(4):
        c, b = curl(["-X", "POST", f"{API}/assets/v1/assets", "--form-string", "request=" + json.dumps(req), "-F", f"fileContent=@{arq};type=model/gltf-binary"])
        if c < 300 and c:
            break
        if c in (401, 403, 400):
            raise SystemExit(f"envio recusado: HTTP {c} {b[:300]}")
        time.sleep(5 * (t + 1))
    op = json.loads(b)
    cam = op.get("path") or f"operations/{op['operationId']}"
    for _ in range(80):
        if op.get("done"):
            break
        time.sleep(3)
        c, b = curl([f"{API}/assets/v1/{cam}"])
        op = json.loads(b) if c == 200 else op
    r = op.get("response") or {}
    if not r.get("assetId"):
        raise SystemExit(f"{nome}: sem assetId ({json.dumps(op)[:400]})")
    return int(r["assetId"]), (r.get("moderationResult") or {}).get("moderationState")


LUAU = """
local H, IS = game:GetService("HttpService"), game:GetService("InsertService")
local out = {}
for _, id in ipairs({%s}) do
	local ok, m = pcall(function() return IS:LoadAsset(id) end)
	if not ok then out[tostring(id)] = tostring(m) continue end
	local l = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("MeshPart") then
			local c = {d.CFrame:GetComponents()}
			for i, v in ipairs(c) do c[i] = math.round(v * 1e4) / 1e4 end
			table.insert(l, {d.Name, d.MeshId, {d.Size.X, d.Size.Y, d.Size.Z}, c, {d.MeshSize.X, d.MeshSize.Y, d.MeshSize.Z}})
		end
	end
	out[tostring(id)] = l
end
%s
return H:JSONEncode(out)
"""
SONDA = """
local AS = game:GetService("AssetService")
local okm, em = pcall(function() return AS:CreateEditableMeshAsync(Content.fromUri("%s")) end)
if okm then
	local v = {}
	for _, i in ipairs(em:GetVertices()) do local p = em:GetPosition(i) table.insert(v, {p.X, p.Y, p.Z}) end
	out.sonda = v
else out.sonda = tostring(em) end
"""


def executa(script):
    arq = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False)
    json.dump({"script": script, "timeout": "240s"}, arq)
    arq.close()
    c, b = curl(["-X", "POST", f"{API}/cloud/v2/universes/{UNIVERSO}/places/{LUGAR}/luau-execution-session-tasks", "-H", "Content-Type: application/json", "--data-binary", f"@{arq.name}"])
    if c >= 300:
        raise SystemExit(f"Luau Execution recusou: HTTP {c} {b[:300]}")
    cam = json.loads(b)["path"]
    for _ in range(100):
        time.sleep(2.5)
        c, b = curl([f"{API}/cloud/v2/{cam}"])
        st = json.loads(b) if c == 200 else {}
        if st.get("state") in ("COMPLETE", "FAILED", "CANCELLED"):
            break
    if st.get("state") != "COMPLETE":
        raise SystemExit(f"Luau Execution: {json.dumps(st)[:500]}")
    return json.loads(st["output"]["results"][0])


def le(p):
    return json.load(open(p)) if os.path.exists(p) else {}


def envia(chaves):
    env = le(ENVIOS)
    pend = []
    for c in chaves:
        o = objetos(c)
        h = hashlib.sha256(b"".join(q[0].encode() + q[2].astype("<f4").tobytes() + q[4].astype("<f4").tobytes() + q[5].astype("<i4").tobytes() for q in o)).hexdigest()[:16]
        if env.get(c, {}).get("assinatura") != h:
            pend.append((c, h, o))
    print(f"{len(pend)} peças mudaram de {len(chaves)}")
    pac, tam = [[]], 0
    for q in pend:
        t = sum(len(o[2]) * 32 + len(o[5]) * 6 + 700 for o in q[2])
        if pac[-1] and (tam + t > MB or len(pac[-1]) >= 40):
            pac.append([])
            tam = 0
        pac[-1].append(q)
        tam += t
    pac = [q for q in pac if q]
    dirt = tempfile.mkdtemp(prefix="kit_")

    def um(i):
        arq = os.path.join(dirt, f"kit_{i}.glb")
        K.glb([(f"{c}__{o[0]}", o[1], *o[2:6], (0, 0, 0)) for c, _, os_ in pac[i] for o in os_], arq)
        a, estado = sobe(arq, f"FACELESS kit {time.strftime('%m%d%H%M')} {i + 1}")
        print(f"pacote {i + 1}/{len(pac)}: {len(pac[i])} peças, {os.path.getsize(arq) / 1e6:.1f} MB -> {a} ({estado})", flush=True)
        return a
    if not pac:
        return
    with ThreadPoolExecutor(3) as ex:
        ids = list(ex.map(um, range(len(pac))))
    lido = {}
    for k in range(0, len(ids), 6):
        lido.update(executa(LUAU % (", ".join(map(str, ids[k:k + 6])), "")))
    erros, kit = [], le(KIT_JSON)
    for i, a in enumerate(ids):
        L = lido[str(a)]
        if isinstance(L, str):
            raise SystemExit(f"asset {a}: {L}")
        por = {q[0]: q for q in L}
        for c, h, os_ in pac[i]:
            regs = []
            for nome, mat, pos, nor, uv, tri in os_:
                q = por.get(f"{c}__{nome}")
                if not q:
                    erros.append(f"{c}__{nome}: não voltou do Roblox")
                    continue
                rb = np.stack([pos[:, 0], pos[:, 2], -pos[:, 1]], -1)
                lo, hi = rb.min(0), rb.max(0)
                if np.abs(np.array(q[4]) - (hi - lo)).max() > .02:
                    erros.append(f"{c}__{nome}: tamanho {q[4]} contra {np.round(hi - lo, 3).tolist()}")
                regs.append({"nome": nome, "malha": int(re.search(r"\d+", q[1])[0]), "tam": [round(float(v), 4) for v in q[4]], "pos": [round(float(v), 4) for v in (lo + hi) / 2]})
            kit[c] = regs
            env[c] = {"assinatura": h, "modelo": a}
    print("ERROS:" if erros else "todas as malhas conferem com a geometria", *erros[:20], sep="\n" if erros else " ")
    if erros:
        raise SystemExit(1)
    json.dump(dict(sorted(kit.items())), open(KIT_JSON, "w"), separators=(",", ":"))
    json.dump(dict(sorted(env.items())), open(ENVIOS, "w"), indent=0)
    print(f"kit.json: {len(kit)} peças, {sum(map(len, kit.values()))} malhas")


if __name__ == "__main__":
    f = re.compile(sys.argv[2] if len(sys.argv) > 2 else ".")
    ks = [c for c in K.PECAS if f.search(c)]
    {"confere": confere, "envia": envia}[sys.argv[1]](ks)
