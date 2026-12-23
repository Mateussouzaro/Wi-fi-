"""faceless_dados.py — turns the authored poses into values the game can use directly (Bone.Transform) and writes the data sheets.
It needs the probe of the uploaded model: the rest CFrame of every bone in Roblox gives the constant between both conventions, so nothing
about axes is assumed.   Outputs: assets/exportado/faceless_poses.json, faceless_info.json
Usage: python3 faceless_dados.py --out=pasta_alta --sonda=assets/exportado/faceless_sonda.json            Story: FACELESS-MONSTRO"""
import os, sys, json, struct
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
import faceless_rig as R

EXP = os.path.normpath(os.path.join(HERE, "../../assets/exportado")); opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if "=" in a)
m4 = lambda c: np.vstack([np.column_stack([np.array(c[3:], float).reshape(3, 3), c[:3]]), [0, 0, 0, 1]])


def encaixe(rig, sonda):
    """W (Blender world -> Roblox world, rigid) from the bone heads, and per bone A = (W . blender rest)^-1 . roblox rest."""
    nomes = [n for n in rig.nomes if n in sonda["ossos"]]; P = np.array([rig.cab[rig.i[n]] for n in nomes], float); Q = np.array([sonda["ossos"][n][:3] for n in nomes]); p0, q0 = P.mean(0), Q.mean(0); U, _, Vt = np.linalg.svd((Q - q0).T @ (P - p0)); D = np.diag([1, 1, np.sign(np.linalg.det(U @ Vt))]); W = np.eye(4); W[:3, :3] = U @ D @ Vt; W[:3, 3] = q0 - W[:3, :3] @ p0
    erro = np.abs((W[:3, :3] @ P.T).T + W[:3, 3] - Q).max(); A = {n: np.linalg.inv(W @ rig.rep[rig.i[n]]) @ m4(sonda["ossos"][n]) for n in nomes}; return W, A, erro


def transformar(pose, A):
    """Blender local basis (t, XYZ degrees) -> the 12 numbers of CFrame for Bone.Transform."""
    o = {}
    for n, p in pose.items():
        B = np.eye(4); B[:3, :3] = np.asarray(R.giro(p["r"]))[:3, :3]; B[:3, 3] = p.get("t", (0, 0, 0)); T = np.linalg.inv(A[n]) @ B @ A[n]
        if np.abs(T - np.eye(4)).max() > 1e-5: o[n] = np.round(np.r_[T[:3, 3], T[:3, :3].ravel()], 5).tolist()
    return o


def conferir(rig, W, A, pose, posado):
    """Largest distance between the joints predicted here and what the server answered."""
    rig.mundo(pose); return max(np.linalg.norm((W @ rig.ult[rig.i[n]])[:3, 3] - np.array(c[:3])) for n, c in posado.items())


def malhas_glb(p):
    """Triangles, vertices and alpha mode of every mesh that is really inside the exported GLB."""
    b = open(p, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; g = json.loads(b[20:20 + n]); o = {}
    for m in g["meshes"]: q = m["primitives"]; mt = g["materials"][q[0]["material"]]; o[m["name"]] = dict(tris=sum(g["accessors"][x["indices"]]["count"] // 3 for x in q), vertices=sum(g["accessors"][x["attributes"]["POSITION"]]["count"] for x in q), material=mt["name"], alfa=mt.get("alphaMode", "OPAQUE"))
    return o, len(g["skins"][0]["joints"])


def ficha(rig, S, W, erro, giro, P):
    """Data sheet for whoever programs the monster: only facts measured on the exported file and on the server."""
    M, nj = malhas_glb(os.path.join(EXP, "faceless.glb")); idp = os.path.join(EXP, "../modelos/ids.json"); ids = json.load(open(idp))["modelos"].get("faceless", {}) if os.path.exists(idp) else {}; f = W[:3, :3] @ np.array([0, 1, 0])
    return {"asset": ids, "unidade": "1 unidade = 1 stud", "altura_repouso_studs": 10.0, "raiz": {"osso": "HumanoidRootPart", "altura_do_chao": round(float(rig.cab[0][2]), 3)}, "no_servidor": {"tamanho_com_a_RootPart": np.round(S.get("extents", [0]), 2).tolist(), "RootPart": "Part invisivel 2x2x1 com CanCollide ligado, centrada na origem do modelo: no chao, entre os pes. Os ossos sao filhos dela e cada malha esta presa a ela por Motor6D. Para apoiar o monstro, RootPart vai para o ponto do chao; desligar CanCollide das pecas e usar uma caixa propria", "doubleSided": "desligado nas malhas (o importador ignora o pedido do glTF); o verso do tecido ja vem modelado"},
            "frente_do_asset": {"vetor_no_modelo": np.round(f, 3).tolist(), "nota": "o envio pelo Open Cloud gira o modelo 180 graus em Y: o codigo desfaz com CFrame.Angles(0, math.pi, 0) para a frente virar -Z" if f[2] > 0 else "a frente do modelo ja e -Z"},
            "total_triangulos": sum(m["tris"] for m in M.values()), "malhas": M, "ossos": nj, "influencias_por_vertice": 4, "texturas": "1024: cor, normal OpenGL, metal/rugosidade; Faceless_Fiapos usa transparencia",
            "abrir_rosto": "fechado = todos os ossos Face* em zero; aberto = pose rosto_aberto (r e t). Petalas FaceU, FaceR, FaceRD, FaceLD, FaceL: 1-4 do pe a ponta, A e B alargam os lados; FaceG traz a garganta, FaceC recolhe o topo do cranio. Fechado, a malha Faceless_Flor pode sumir", "espelhar_pose": "trocar Right/Left e inverter o sinal de ry e rz (e de tx)", "palma": "eixo +Z do osso Hand", "poses": sorted(P),
            "conferencia_no_servidor": {"erro_max_posicao_dos_ossos_studs": round(float(erro), 5), "desvio_max_dos_eixos": round(float(giro), 5)}}


if __name__ == "__main__":
    B = opt["out"]; rig = R.Rig.ler(os.path.join(B, "rig.json")); P = json.load(open(os.path.join(B, "poses.json"))); S = json.load(open(opt["sonda"])); W, A, erro = encaixe(rig, S); print("rest fit max error %.5f studs" % erro); print("W rotation\n", np.round(W[:3, :3], 4)); giro = max(np.abs(a[:3, :3] - np.eye(3)).max() for a in A.values()); print("bone frame offset (0 = same axes as Blender): %.5f" % giro)
    T = {n: transformar(p, A) for n, p in P.items()}
    if S.get("posado") and opt.get("pose"): print("posed joints max error %.5f studs" % conferir(rig, W, A, P[opt["pose"]], S["posado"]))
    if "so_pose" in opt: print(json.dumps(T[opt["so_pose"]], separators=(",", ":"))); sys.exit()
    # build.py reads {pose: {bone: {r, t}}}: local frame of the bone, R = Rz Ry Rx, degrees, studs
    json.dump({n: {k: dict(r=v["r"], t=v.get("t", [0, 0, 0])) for k, v in p.items() if any(v["r"]) or any(v.get("t", []))} for n, p in P.items()}, open(os.path.join(EXP, "faceless_poses.json"), "w"), separators=(",", ":")); print("poses", len(P))
    json.dump(ficha(rig, S, W, erro, giro, P), open(os.path.join(EXP, "faceless_info.json"), "w"), indent=1, ensure_ascii=False); print("info", os.path.join(EXP, "faceless_info.json"))
