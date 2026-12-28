"""foto_lugar.py — fotografa no Blender o hotel exatamente como o servidor monta (malhas, texturas, marcas e luzes do jogo).

node tests/run_t.js tools/modelagem/foto_lugar.lua > d.txt
blender -b -t 2 --python tools/modelagem/foto_lugar.py -- d.txt pasta <vista|todas> ... [--tam 480x270] [--am 12] [--luz sim|nao] [--parte 1/2]
Vista = nome de um ambiente (câmera automática na altura dos olhos), de VISTAS, "planta:<y>" (de cima, sem teto) ou
"nome=x,y,z>x,y,z" em coordenadas do Roblox. --luz nao = apagão: só emergência e a lanterna do jogador.
Aproximação: a luz do Blender cai com o quadrado da distância; a do Roblox some no alcance.
--celular lobby|jogo [--luzes 14] = como o telefone mostra (celular.py): luzes do Roblox sem sombra, só as N mais próximas, e a cor da tela.
--fov 70 = câmera do Roblox (graus na vertical) em vez de --lente. Story: FACELESS-KIT
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import kit_base as K
import kit_previa as V

MATJ = json.load(open(os.path.join(K.RAIZ, "assets/materiais/materiais.json")))["materiais"]
REVEST = {"quarto": ("carpete_vinho", "carpete_quarto")}
C = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender
CI = C.inverted()
VISTAS = {
    "saguao_entrada": ((-9, 5.2, 47.5), (3, 7, 10)), "saguao_mezanino": ((-24, 19, 3), (8, 4, 40)), "saguao_recepcao": ((-6, 5, 40), (-29, 5, 32)),
    "corredor_fim": ((-24, 19, -5), (60, 18, -5)), "corredor_curva": ((75, 19, -4), (75, 18, -58)),
    "garagem_portao": ((52, -9, 34), (118, -9, 20)), "elevador_dentro": ((37.5, 5, 30), (22, 5, 30)),
}


def bl(p):
    return Vector((p[0], -p[2], p[1]))


def le(arq):
    d = {k: [] for k in "AKPDLIMC"}
    for ln in open(arq, encoding="utf-8"):
        f = ln.rstrip("\n").split("\t")
        if f[0] in d:
            d[f[0]].append(f[1:])
    return d


def matriz(s):
    n = list(map(float, s.split()))
    r = Matrix(((n[3], n[6], n[9], n[0]), (n[4], n[7], n[10], n[1]), (n[5], n[8], n[11], n[2]), (0, 0, 0, 1)))
    return C @ r @ CI


def tingir(mat, cor):
    """Mesma conta de Acabamentos.tinta: nunca clareia."""
    base = MATJ[mat]["tom"] if mat in MATJ else (255, 255, 255)
    c = [int(cor[i:i + 2], 16) / max(b, 5) for i, b in zip((0, 2, 4), base)]
    m = max(*c, 1)
    return "".join("%02X" % round(255 * x / m) for x in c)


CACHE = {}


def pecas(chave, revest, tinta):
    ch = (chave, revest, tinta)
    if ch not in CACHE:
        t2 = dict(x.split("=") for x in tinta.split(",")) if tinta != "-" else {}
        l = []
        for (p, m, t), d in K.constroi(chave).final().items():
            if revest in REVEST and m == REVEST[revest][0]:
                m = REVEST[revest][1]
            l.append((p, m, V.malha(K.nome_obj(p, m, t), m, d, tingir(m, t2[m]) if m in t2 else t)))
        CACHE[ch] = l
    return CACHE[ch]


def bloco(forma, tam, chave, cor):
    x, y, z = (float(v) / 2 for v in tam.split())
    if forma == "Wedge":
        v = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (x, y, z), (-x, y, z)]
        f = [(0, 1, 2, 3), (3, 2, 4, 5), (0, 5, 4, 1), (1, 4, 2), (0, 3, 5)]
    elif forma == "Cylinder":
        n = 14
        v = [(s * x, y * math.cos(2 * math.pi * i / n), z * math.sin(2 * math.pi * i / n)) for s in (-1, 1) for i in range(n)]
        f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
    else:
        v = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
        f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = bpy.data.meshes.new("bloco")
    me.from_pydata([bl(p) for p in v], [], f)
    lado = K.LADRILHO.get(chave, 5) if hasattr(K, "LADRILHO") else 5
    uv = me.uv_layers.new().data
    for pol in me.polygons:
        eixo = max(range(3), key=lambda i: abs(pol.normal[i]))
        for li in pol.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            q = [c[i] for i in range(3) if i != eixo]
            uv[li].uv = (q[0] / lado, q[1] / lado)
    me.materials.append(V.material(chave, None if cor == "FFFFFF" else cor))
    return me


def fraca(mat, k):
    """O mesmo decalque com Decal.Transparency = 1 - k."""
    if k > .995:
        return mat
    nome = "%s_%.2f" % (mat.name, k)
    if nome not in bpy.data.materials:
        m = mat.copy()
        m.name = nome
        t = m.node_tree
        e, x = t.nodes["Principled BSDF"].inputs["Alpha"], t.nodes.new("ShaderNodeMath")
        x.operation, x.inputs[1].default_value = "MULTIPLY", k
        t.links.new(e.links[0].from_socket, x.inputs[0])
        t.links.new(x.outputs[0], e)
    return bpy.data.materials[nome]


def monta(d, acesa):
    nomes = {}
    for k, m in MATJ.items():
        nomes["FL_" + "".join(p.capitalize() for p in k.split("_"))] = k
    S = V.S
    n = 0
    for chave, revest, esc, mt, falta, tinta, sala, nome, circ, falha, vidro in d["K"]:
        teto = nome == "Forro" or chave.startswith(("lustre", "teto_", "forro_"))
        M = matriz(mt) @ Matrix.Scale(float(esc), 4)
        for p, m, me in pecas(chave, revest, tinta):
            if p in falta.split(","):
                continue
            o = bpy.data.objects.new(chave + ":" + nome, me)
            o.matrix_world = M
            S.collection.objects.link(o)
            n += 1
            if teto:
                o["teto"] = 1
            if m == "luz":
                viva = falha == "-" and circ != "-" and (circ == "sempre" or (circ == "emergencia") != acesa) and circ != "farol"
                o.material_slots[0].link = "OBJECT"
                o.material_slots[0].material = V.material("luz", None, False, V.linear(vidro), 1.6 if chave == "janela" else 9.0) if viva else V.material("porcelana")
                o.visible_diffuse = o.visible_shadow = False
    for chave, parte, tam, mt in d["M"]:  # uma peça solta do kit em outra medida: as cascas dos uniformes (foto_uniforme.lua)
        sx, sy, sz = map(float, tam.split())
        for p, m, me in pecas(chave, "-", "-"):
            if p != parte:
                continue
            v = [[q.co[i] for q in me.vertices] for i in range(3)]
            lo, hi = Vector([min(x) for x in v]), Vector([max(x) for x in v])
            o = bpy.data.objects.new(chave + ":" + parte, me)
            o.matrix_world = matriz(mt) @ Matrix.Diagonal((sx / (hi.x - lo.x), sz / (hi.y - lo.y), sy / (hi.z - lo.z), 1)) @ Matrix.Translation(-(lo + hi) / 2)
            S.collection.objects.link(o)
    for _, tam, mt in d.get("C", []):  # a cabeça de quem está de uniforme: manequim de louça (no jogo é a da pessoa)
        import numpy as np
        import uniformes_retratos as R
        q = np.array([float(v) for v in mt.split()])
        R.porcelana(np.array([float(v) for v in tam.split()]), q[3:].reshape(3, 3).T, q[:3], S)
    sem = set()
    for forma, tam, mt, variante, material, cor, transp, nome, sala in d["P"]:
        chave = nomes.get(variante)
        if not chave:
            sem.add((variante, material, nome))
            chave = "cimento" if material != "Neon" else "luz"
        o = bpy.data.objects.new("bloco:" + nome, bloco(forma, tam, chave, cor))
        o.matrix_world = matriz(mt)
        if nome in ("Teto", "Forro"):
            o["teto"] = 1
        S.collection.objects.link(o)
    for chave, w, h, mt, nivel, *transp in d["D"]:
        w, h = float(w) / 2, float(h) / 2
        me = bpy.data.meshes.new(chave)
        me.from_pydata([bl(p) for p in ((w, -h, -.025), (-w, -h, -.025), (-w, h, -.025), (w, h, -.025))], [], [(0, 1, 2, 3)])
        u = me.uv_layers.new().data
        for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
            u[i].uv = q
        me.materials.append(fraca(V.material(chave, None, True), 1 - float(transp[0]) if transp else 1))
        o = bpy.data.objects.new("marca:" + chave, me)
        o.matrix_world = matriz(mt)
        o.visible_shadow = False
        S.collection.objects.link(o)
    print("montado:", n, "malhas;", len(d["P"]), "blocos;", len(d["D"]), "marcas; sem material:", sem or "nenhum", flush=True)


def cena(arq, d, acesa, w=640, h=360, am=16, expo=None, fios=2):
    """Abre o hotel já montado (arquivo .blend ao lado do despejo) ou monta e guarda."""
    cache = os.path.abspath(arq) + (".aceso" if acesa else ".apagado") + ".blend"
    if os.path.exists(cache) and os.path.getmtime(cache) > os.path.getmtime(arq):
        bpy.ops.wm.open_mainfile(filepath=cache)
        V.S = bpy.context.scene
        V.MATS.clear(), V.MALHAS.clear()
    else:
        V.inicia(64, 64, 1, (.012, .014, .02), .5 if acesa else .25, 1)
        monta(d, acesa)
        bpy.ops.wm.save_as_mainfile(filepath=cache, compress=False)
    r, c = V.S.render, V.S.cycles
    r.resolution_x, r.resolution_y, c.samples = w, h, am
    r.threads_mode, r.threads, r.use_persistent_data = "FIXED", fios, True
    V.S.view_settings.exposure = expo if expo is not None else (.9 if acesa else 1.2)


def limpa_luzes():
    for o in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)


def luzes_celular(d, acesa, olho, quantas, cam=None):
    """As N luzes que o jogo escolheria: as mais próximas, com desconto para as de alcance grande. Lista para celular.ilumina."""
    t = {}
    for tipo, pos, dir_, cor, brilho, alc, ang, circ, sala, falha, peca in d["L"]:
        if circ in ("farol", "carro") or falha == "falha" or circ == "emergencia" and acesa or circ not in ("emergencia", "sempre") and not acesa:
            continue
        p = bl(list(map(float, pos.split())))
        spot = tipo == "SpotLight"
        t.setdefault((pos, peca), []).append(((p - olho).length - float(alc) * .6, (spot, tuple(p), tuple(bl(list(map(float, dir_.split()))).normalized()) if spot else None, V.linear(cor), float(brilho), float(alc), float(ang) if spot else 0)))
    t = sorted((min(x[0] for x in g), i, [x[1] for x in g]) for i, g in enumerate(t.values()))  # os anéis vão com a lâmpada deles
    return [x for _, _, g in t[:quantas] for x in g]


def luzes(d, acesa, olho, raio=75, salas=None):
    """Só as luzes que podem chegar à câmera: as da mesma sala e as próximas do mesmo andar. O resto só daria chuvisco."""
    limpa_luzes()
    n = 0
    for tipo, pos, dir_, cor, brilho, alc, ang, circ, sala, falha, peca in d["L"]:
        p, alc, brilho = bl(list(map(float, pos.split()))), float(alc), float(brilho)
        if (p - olho).length > raio + alc or falha == "falha" or circ == "farol":
            continue
        if salas is not None and sala not in salas and ((p - olho).length > 26 or abs(p.z - olho.z) > 9):
            continue
        if circ == "emergencia" and acesa or circ not in ("emergencia", "sempre") and not acesa:
            continue
        q = bl(list(map(float, dir_.split())))
        o = V.luz("SPOT" if tipo == "SpotLight" else "POINT", p + q * .3, .9 * brilho * alc * alc, V.linear(cor), p + q * 10 if q.length else None, .35, float(ang) or 60)
        o.visible_camera = False  # senão a lâmpada aparece como uma bola branca
        n += 1
    return n


def ar_do_jogo(modo, raiz=None):
    """Ambiente e cor da tela de Config.AMBIENTE, com as mudanças do lobby por cima."""
    import re
    s = open(os.path.join(raiz or K.RAIZ, "src/ReplicatedStorage/Shared/Config.luau"), encoding="utf-8").read()
    r = {}
    for bloco in ("AMBIENTE", "AMBIENTE_LOBBY")[:2 if modo == "lobby" else 1]:
        b = s[s.index("Config." + bloco + " = {"):][:900].split("\n}")[0]
        for k, ex in (("ambiente", r"\bAmbient = \{([^}]*)\}"), ("tinta", r"Tint = \{([^}]*)\}"), ("saturacao", r"Saturation = ([-\d.]+)"), ("exposicao", r"Exposicao = ([-\d.]+)"),
                      ("contraste", r"Contrast = ([-\d.]+)")):
            m = re.search(ex, b)
            if m:
                r[k] = [float(x) for x in m.group(1).split(",")] if "," in m.group(1) else float(m.group(1))
    return r


def cantos(a):
    x0, z0, x1, z1, y, alt = map(float, a[1:7])
    e, cx, cz = 1.7, (x0 + x1) / 2, (z0 + z1) / 2
    X0, X1, Z0, Z1 = x0 + e, x1 - e, z0 + e, z1 - e
    return [((x, y + 5, z), (2 * cx - x, y + 3.6, 2 * cz - z)) for x, z in ((X0, Z0), (X1, Z0), (X0, Z1), (X1, Z1), (cx, Z0), (cx, Z1), (X0, cz), (X1, cz))]


def melhor(a):
    """O canto de onde mais se vê: média das distâncias livres de um leque de raios."""
    S, dg = V.S, bpy.context.evaluated_depsgraph_get()
    m = None
    for p, q in cantos(a):
        P, D = bl(p), (bl(q) - bl(p)).normalized()
        t, perto = 0, 99
        for i in range(-3, 4):
            for j in (-1, 0, 1):
                v = Matrix.Rotation(i * math.radians(11), 3, "Z") @ D
                v.z += j * .22
                ok, loc, *_ = S.ray_cast(dg, P, v.normalized())
                k = (loc - P).length if ok else 60
                t += min(k, 40)
                perto = min(perto, k)
        nota = t - (300 if perto < 1.6 else 0)
        if not m or nota > m[0]:
            m = (nota, p, q)
    return m[1], m[2]


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    op = lambda n, d: a[a.index(n) + 1] if n in a else d
    pos = [x for i, x in enumerate(a) if not x.startswith("--") and (i == 0 or not a[i - 1].startswith("--"))]
    w, h = map(int, op("--tam", "480x270").split("x"))
    acesa = op("--luz", "sim") == "sim"
    d = le(pos[0])
    amb = {x[0]: x for x in d["A"]}
    quais = [v for p in pos[2:] for v in (list(amb) if p == "todas" else [p])]
    i, n = map(int, op("--parte", "1/1").split("/"))
    quais = quais[i - 1::n]
    os.makedirs(pos[1], exist_ok=True)
    cena(pos[0], d, acesa, w, h, int(op("--am", 12)), float(op("--expo", ".9" if acesa else "1.2")), int(op("--fios", 2)))
    modo = op("--celular", None)
    if modo:
        import celular as CEL
        import numpy as np
        CEL.prepara(V.S, int(op("--am", 6)))
        V.S.render.resolution_x, V.S.render.resolution_y = 2 * w, 2 * h
        AR = json.loads(op("--ar", "null")) or ar_do_jogo(modo, op("--config", None))
    for q in quais:
        nome, orto = q.replace(":", "_"), None
        for o in bpy.data.objects:
            if o.get("teto"):
                o.hide_render = q.startswith("planta")
        if "=" in q:
            nome, r = q.split("=")
            p, t = (tuple(map(float, x.split(","))) for x in r.split(">"))
        elif q.startswith("planta"):
            y = float(q.split(":")[1])
            xs = [float(v) for x in d["A"] if float(x[5]) == y for v in (x[1], x[3])]
            zs = [float(v) for x in d["A"] if float(x[5]) == y for v in (x[2], x[4])]
            c = ((min(xs) + max(xs)) / 2, (min(zs) + max(zs)) / 2)
            p, t, orto = (c[0], y + 11, c[1] + .01), (c[0], y, c[1]), max(max(xs) - min(xs), (max(zs) - min(zs)) * w / h) + 6
        elif q in VISTAS:
            p, t = VISTAS[q]
        else:
            p, t = melhor(amb[q])
        P, T = bl(p), bl(t)
        dentro = {x[0] for x in d["A"] if float(x[1]) <= p[0] <= float(x[3]) and float(x[2]) <= p[2] <= float(x[4]) and float(x[5]) - 1 <= p[1] <= float(x[5]) + float(x[6])}
        lc = luzes_celular(d, acesa, P, int(op("--luzes", 14))) if modo else None
        nl = len(lc) if modo else luzes(d, acesa, P, 200 if orto else 75, None if orto else dentro)
        V.camera(P, T, float(op("--lente", 18)), orto)
        if "--fov" in a:
            V.S.camera.data.sensor_fit, V.S.camera.data.angle = "VERTICAL", math.radians(float(op("--fov", 70)))
        if not acesa and not orto and not modo:  # a lanterna do jogador
            u = (T - P).normalized()
            V.luz("SPOT", P + Vector((0, 0, -.8)) + u * .4, 5200, (1, .93, .80), T, .08, 46)
        V.S.render.filepath = os.path.abspath(os.path.join(pos[1], nome + ".png"))
        bpy.ops.render.render(write_still=True)
        if modo:
            g = CEL.le_camadas(V.S)
            if "--guarda" in a:  # para testar cor e brilho sem outro render
                np.savez_compressed(os.path.join(pos[1], nome + ".npz"), olho=np.array(P), luzes=np.array(lc, dtype=object), **g)
            CEL.grava(CEL.tela(g, tuple(P), lc, AR), V.S.render.filepath)
        print("FOTO", nome, "de", [round(v, 1) for v in p], "luzes", nl, flush=True)
