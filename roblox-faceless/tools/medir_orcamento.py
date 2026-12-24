#!/usr/bin/env python3
"""Orçamento de desenho do hotel montado com o kit enviado: MeshParts e triângulos no quadro da câmera do jogador, no pior ponto de cada
ambiente (Story: FACELESS-SISTEMAS). Dois números: "no quadro" (dentro do cone da câmera, sem contar paredes) e "à vista" (descontado o que
paredes e lajes tapam, com todas as portas abertas). Sem redução de detalhe: até 250 studs a Roblox desenha a malha inteira.

uso: bash tests/converter.sh && python3 tools/medir_orcamento.py --tris tris.json [sala ...] | --visibilidade (gera Shared/Visibilidade)
  tris.json = {chave: {parte: triângulos}}; --contar grava esse arquivo lendo a geometria das ferramentas da arte (só leitura, ~30 s)
"""
import json, math, pathlib, subprocess, sys

sys.dont_write_bytecode = True
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
FOV_V, ASPECTO, OLHO = math.radians(75), 19.5 / 9, 4.6


def contar(destino):
    sys.path.insert(0, str(ROOT / "tools" / "modelagem"))
    import kit_base, kit_enviar
    d = {c: {q[0]: len(q[5]) for q in kit_enviar.objetos(c)} for c in sorted(kit_base.PECAS)}
    pathlib.Path(destino).write_text(json.dumps(d))


def tapado(olho, alvos, bmin, bmax):
    """alvos [n, k, 3]: True quando nenhum dos k raios chega livre."""
    n, k, _ = alvos.shape
    if k > 1:  # primeiro só o centro; os cantos, só de quem parece tapado
        r = tapado(olho, alvos[:, -1:], bmin, bmax)
        r[r] = tapado(olho, alvos[r, :-1].reshape(-1, 1, 3), bmin, bmax).reshape(-1, k - 1).all(1)
        return r
    d = alvos.reshape(-1, 3) - olho
    d = np.where(np.abs(d) < 1e-6, 1e-6, d)
    livre = np.ones(n * k, bool)
    for a in range(0, len(bmin), 64):
        t1, t2 = (bmin[a:a + 64][None] - olho) / d[:, None], (bmax[a:a + 64][None] - olho) / d[:, None]
        ent, sai = np.minimum(t1, t2).max(2), np.maximum(t1, t2).min(2)
        livre &= ~((sai > np.maximum(ent, 0)) & (ent < 0.985)).any(1)
    return ~livre.reshape(n, k).any(1)


def visibilidade(olhos, da, alvos, bmin, bmax):
    """Shared/Visibilidade.luau: de cada ambiente, que outros aparecem por algum vão (portas abertas). O cliente esconde o resto."""
    ve = {}
    for sala, x, y, z in olhos:
        v = ve.setdefault(sala, set())
        i = np.nonzero(~np.isin(da, list(v | {sala, "-"})))[0]  # de ambiente já visto não é preciso testar mais nada
        for s in {str(s) for s in da[i[~tapado(np.array([x, y, z], np.float32), alvos[i], bmin, bmax)]]}:
            v.add(s)
            ve.setdefault(s, set()).add(sala)
    for s, l in list(ve.items()):  # ver é mútuo
        for o in l:
            ve.setdefault(o, set()).add(s)
    corpo = "".join(f"\t{s} = {{ " + ", ".join(f"{o} = true" for o in sorted(l)) + " },\n" for s, l in sorted(ve.items()))
    (ROOT / "src/ReplicatedStorage/Shared/Visibilidade.luau").write_text(
        "-- GERADO por tools/medir_orcamento.py --visibilidade (refaça ao mudar paredes ou vãos em HotelDados). NÃO EDITAR.\n"
        "-- De cada ambiente, os outros que aparecem por algum vão com todas as portas abertas.\nreturn {\n" + corpo + "}\n", encoding="utf-8")
    print({s: len(l) for s, l in ve.items()})


def main(a):
    tris = a[a.index("--tris") + 1]
    if "--contar" in a:
        contar(tris)
    T = json.loads(pathlib.Path(tris).read_text())
    salas = [x for x in a if x not in ("--tris", "--contar", "--visibilidade", tris)]
    r = subprocess.run(["node", "tests/run_t.js", "tests/dump_pecas.lua"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    pec, cai, olhos, sem = [], [], [], set()
    for ln in r.splitlines():
        c = ln.split("\t")
        if c[0] == "P":
            chave = c[2] if c[2] in T else c[2][:-2]
            t = T.get(chave, {}).get(c[3])
            if t is None and c[10] == "MeshPart":
                t = T.get(chave, {}).get(c[3].replace("carpete_quarto", "carpete_vinho"))
                if t is None:
                    sem.add((c[2], c[3])); t = 0
            pec.append(([float(v) for v in c[4:10]], t if t is not None else 12, c[10] == "MeshPart", c[1], c[2]))
        elif c[0] == "B":
            cai.append([float(v) for v in c[1:7]])
        elif c[0] == "O":
            if c[1].startswith("duto") or int(float(c[2]) // 5 + float(c[4]) // 5) % 3 == 0:  # um terço dos pontos basta
                olhos.append((c[1], float(c[2]), float(c[3]) + OLHO, float(c[4])))
    G, tri, malha = np.array([p[0] for p in pec], np.float32), np.array([p[1] for p in pec]), np.array([p[2] for p in pec])
    B = np.array(cai, np.float32); bmin, bmax = B[:, :3] - B[:, 3:] + 0.02, B[:, :3] + B[:, 3:] - 0.02
    cantos = np.array([[x, y, z] for x in (-.9, .9) for y in (-.9, .9) for z in (-.9, .9)] + [[0, 0, 0]])
    alvos = G[:, None, :3] + G[:, None, 3:] * cantos[None]
    raio = np.linalg.norm(G[:, 3:], axis=1)
    print(f"{len(pec)} partes visíveis no hotel, {int(malha.sum())} MeshParts, {int(tri.sum())} triângulos no total", "| sem contagem: " + str(sorted(sem)[:5]) if sem else "")
    mh = math.atan(math.tan(FOV_V / 2) * ASPECTO)
    da = np.array([p[3] for p in pec])
    if "--visibilidade" in a:
        return visibilidade(olhos, da, alvos, bmin, bmax)
    def quadros(o):  # partes no quadro para cada um dos 12 giros
        v = G[:, :3] - o
        for k in range(12):
            y = k * math.pi / 6
            pf, pl = v[:, 0] * math.sin(y) + v[:, 2] * math.cos(y), v[:, 0] * math.cos(y) - v[:, 2] * math.sin(y)
            yield k * 30, (pf > -raio) & (np.abs(pl) * math.cos(mh) - pf * math.sin(mh) < raio) & (np.abs(v[:, 1]) * math.cos(FOV_V / 2) - pf * math.sin(FOV_V / 2) < raio)
    pior, cand = {}, {}
    for sala, x, y, z in olhos:  # candidatos: os pontos que mais veem da própria sala
        if not salas or sala in salas:
            o = np.array([x, y, z], np.float32)
            cand.setdefault(sala, []).append((max(int(tri[d & (da == sala)].sum()) for _, d in quadros(o)), x, y, z))
    for sala, l in cand.items():
        for _, x, y, z in sorted(l, reverse=True)[:8]:
            o = np.array([x, y, z], np.float32)
            tap = tapado(o, alvos, bmin, bmax)
            for giro, dentro in quadros(o):
                vis = dentro & ~tap
                tv = int(tri[vis].sum())
                if tv > pior.get(sala, (0,))[0]:
                    q = {}
                    for i in np.nonzero(vis)[0]:
                        q[pec[i][4]] = q.get(pec[i][4], 0) + int(tri[i])
                    pior[sala] = (tv, int((vis & malha).sum()), int(tri[dentro].sum()), int((dentro & malha).sum()), (x, z), giro, sorted(q.items(), key=lambda e: -e[1])[:7])
    for s, p in sorted(pior.items(), key=lambda e: -e[1][0]):
        print(f"{s:16s} à vista {p[0]:7d} tri {p[1]:4d} malhas | no quadro {p[2]:7d} tri {p[3]:4d} malhas | em {p[4]} giro {p[5]} | {p[6]}")


if __name__ == "__main__":
    main(sys.argv[1:])
