"""kit_paredes.py — módulos de parede, frisos, quinas, pisos e tetos do Hotel Blackwood. Story: FACELESS-KIT"""
import math

import numpy as np

from kit_base import *

P0 = 0.5  # pano da parede
AZ = 5 / 12  # altura de um azulejo


def quarto_curva(a0, b0, a1, b1, n=4, inicio="a"):
    """Quarto de elipse entre dois pontos da seção; começa andando em a (côncavo) ou em b (convexo)."""
    t = np.linspace(0, math.pi / 2, n + 1)[1:]
    if inicio == "a":
        return [(a0 + (a1 - a0) * math.sin(k), b0 + (b1 - b0) * (1 - math.cos(k))) for k in t]
    return [(a0 + (a1 - a0) * (1 - math.cos(k)), b0 + (b1 - b0) * math.sin(k)) for k in t]


RODAPE = [(0, .25), (.60, .25), (.63, .23)] + quarto_curva(.63, .23, .80, .13, 3, "b") + [(.86, .13), (.92, .08)]
CAPA = [(0, .08), (.03, .13), (.09, .15)] + quarto_curva(.09, .15, .17, .23, 3, "a") + [(.20, .25), (.29, .25), (.33, .22), (.35, .11), (.38, .03), (.38, 0)]
CORNIJA = [(0, 0), (0, .06), (.05, .10), (.10, .06), (.15, .06)] + quarto_curva(.15, .06, .62, .40, 5, "a") + [(.66, .40), (.70, .46), (.80, .50), (.86, .50), (.90, .56), (1.05, .56)]
CORNIJA_P = [(0, 0), (0, .05), (.06, .07)] + quarto_curva(.06, .07, .36, .30, 4, "a") + [(.40, .34), (.50, .34)]
ALMOFADA = [(0, 0), (.045, -.05), (.085, -.07), (.125, -.075), (.34, -.012), (.36, 0)]
GUARN = [(0, 0), (0, .10), (.04, .13), (.30, .13), (.33, .10), (.37, .10), (.42, .18), (.52, .18), (.56, .15), (.56, 0)]


def corre(p, mat, xa, xb, z, sec, pontas=(False, False), y=P0, desl=None):
    """Moldura horizontal de xa até xb (xa < xb) na altura z. pontas = fecha em (xa, xb)."""
    p.perfil(mat, [(xb, y, z), (xa, y, z)], sec, Y, desl=desl)
    S = lambda x: np.array([(x, y + b, z + a) for a, b in sec] + [(x, y, z + sec[-1][0]), (x, y, z + sec[0][0])])
    if pontas[0]:
        p.tampa(mat, S(xa), -X)
    if pontas[1]:
        p.tampa(mat, S(xb), X)


def lados(W, corte):
    """Trechos livres [(xa, xb, ponta_a, ponta_b)] de um módulo com um vão central de meia largura 'corte'."""
    h = W / 2
    return [(-h, h, False, False)] if not corte else [(-h, -corte, False, True), (corte, h, True, False)]


def eixos(xa, xb, passo):
    n = max(1, round((xb - xa) / passo))
    return list(np.linspace(xa, xb, n + 1))


VAO = {"porta": (-2.5, 2.5, 0, 8.5), "janela": (-2.5, 2.5, 2.5, 9.5), "duto": (-2.5, 2.5, 0, 5)}  # duto: a flange de duto_grade cobre a borda


def pontos_arco(meia=4.0, nasce=8.4, topo=10.5, n=14):
    """Arco abatido do lado +x ao −x (esquerda -> direita de quem olha)."""
    a = np.linspace(0, math.pi, n + 1)
    return [(meia * math.cos(t), nasce + (topo - nasce) * math.sin(t) ** 0.85 if 0 < t < math.pi else nasce) for t in a]


def pano_arco(p, mat, z0, y, W, desl=(0, 0)):
    """Pano acima e ao lado do arco, de z0 até 12."""
    h, arc = W / 2, pontos_arco()
    for s in (-1, 1):
        a, b = sorted((s * 4.0, s * h))
        p.placa(mat, a, b, z0, 12, y, desl=desl)
    base = max(z0, 0)
    for (x0, za), (x1, zb) in zip(arc[:-1], arc[1:]):
        p.poly(mat, [(x0, y, max(za, base)), (x1, y, max(zb, base)), (x1, y, 12), (x0, y, 12)], desl=desl)


def guarnicao_arco(p, mat):
    arc = [(4.0, 0)] + pontos_arco() + [(-4.0, 0)]
    p.perfil(mat, [(x, P0, z) for x, z in arc], GUARN, Y)
    L = [(x, z) for x, z in arc]  # intradorso
    ac = 0.0
    for (x0, z0), (x1, z1) in zip(L[:-1], L[1:]):
        d = math.hypot(x1 - x0, z1 - z0)
        st = STUDS[mat]
        p.poly(mat, [(x0, P0 + .10, z0), (x0, 0, z0), (x1, 0, z1), (x1, P0 + .10, z1)], None, [(ac / st, 0), (ac / st, .6 / st), ((ac + d) / st, .6 / st), ((ac + d) / st, 0)])
        ac += d
    for s in (-1, 1):  # soco
        a, b = sorted((s * 3.98, s * 4.62))
        p.caixa(mat, a, b, P0, P0 + .24, 0, 1.0, .03, "y- z-", veio=Z)
    p.caixa(mat, -.42, .42, P0 + .02, P0 + .25, 10.42, 11.02, .05, "y-", veio=Z)  # chave do arco


def guarnicao_janela(p, mat, cor_int):
    q = [(2.5, P0, 2.5), (2.5, P0, 9.5), (-2.5, P0, 9.5), (-2.5, P0, 2.5)]
    p.perfil(mat, q, GUARN, Y)
    for (a, b) in zip(q[:-1], q[1:]):  # requadro
        A, B = vec(*a), vec(*b)
        p.poly(mat, [A + Y * .10, A - Y * .5, B - Y * .5, B + Y * .10], veio=B - A, desl=p.acaso())
    p.caixa(mat, -3.2, 3.2, 0, .82 + 0.0, 2.32, 2.5, .04, "y-", veio=X)  # peitoril
    p.caixa(mat, -2.9, 2.9, P0, P0 + .14, 1.96, 2.32, .04, "y- z+", veio=X)


def lambri(p, mat, W, tipo, zs, passo=2.5, y=P0 + .08, mont=.44, trav=.36):
    """Lambri almofadado entre o rodapé e a capa, desviando do vão."""
    corte = {None: 0, "porta": 3.0, "arco": 4.5, "janela": 3.05}[tipo]
    for xa, xb, pa, pb in lados(W, corte):
        if xb - xa < 0.9:
            p.placa(mat, xa, xb, zs[0], zs[-1], y, veio=Z)
        else:
            p.quadro(mat, eixos(xa, xb, passo), zs, y, mont, trav, ALMOFADA, (1 if pa else .5, 1 if pb else .5, 1, 1))
        corre(p, mat, xa, xb, 0, RODAPE, (pa, pb))
        corre(p, mat, xa, xb, zs[-1], CAPA, (pa, pb))
    if tipo == "janela":
        corre(p, mat, -corte, corte, 0, RODAPE)
        p.quadro(mat, eixos(-corte, corte, 2.05), [zs[0], 2.0], y, mont, .30, ALMOFADA, (1, 1, 1, 1))


def pano(p, mat, z0, W, tipo, y=P0, z1=12, desl=(0, 0)):
    if tipo == "arco":
        pano_arco(p, mat, z0, y, W, desl)
    else:
        p.placa(mat, -W / 2, W / 2, z0, z1, y, [VAO[tipo]] if tipo else [], desl)


def acab_corredor(p, W, tipo, papel="papel_vinho"):
    lambri(p, "mogno", W, tipo, [.92, 3.36])
    pano(p, papel, 3.7 if tipo != "arco" else 3.7, W, tipo, z1=11.2)
    corre(p, "madeira_pintada", -W / 2, W / 2, 10.95, CORNIJA)
    for a, b, pa, pb in lados(W, {"arco": 4.5}.get(tipo, 0) if tipo == "arco" else 0):
        pass
    if tipo == "arco":
        guarnicao_arco(p, "mogno")
    if tipo == "janela":
        guarnicao_janela(p, "mogno", papel)


def acab_escritorio(p, W, tipo):
    acab_corredor(p, W, tipo, "papel_escritorio")


def acab_saguao(p, W, tipo):
    lambri(p, "mogno", W, tipo, [.92, 2.35, 5.05])
    pano(p, "papel_saguao", 5.4, W, tipo, z1=11.2)
    h = W / 2
    for s in (-1, 1):  # meia pilastra em cada emenda
        a, b = sorted((s * (h - .42), s * h))
        sem = "y- z- z+ " + ("x+" if s > 0 else "x-")
        if tipo == "arco":
            continue
        p.caixa("mogno", a, b, P0, P0 + .20, 1.05, 10.3, .03, sem, veio=Z)
        a2, b2 = sorted((s * (h - .50), s * h))
        p.caixa("mogno", a2, b2, P0, P0 + .25, 0, 1.05, .04, "y- z- " + ("x+" if s > 0 else "x-"), veio=Z)
        for z, o, alt in ((10.3, .05, .12), (10.42, .02, .40), (10.82, .07, .16)):
            a3, b3 = sorted((s * (h - .42 - o), s * h))
            p.caixa("mogno", a3, b3, P0, P0 + .20 + o, z, z + alt, .03, "y- " + ("x+" if s > 0 else "x-"), veio=X)
        for k in (0, 1):  # caneluras
            xk = s * (h - .30 + .17 * k)
            p.caixa("mogno", xk - .05, xk + .05, P0 + .2, P0 + .235, 1.4, 9.9, .03, "y-", veio=Z)
    corre(p, "mogno", -h, h, 10.95, CORNIJA)
    n = round(W / (5 / 14))
    for i in range(n):  # dentículos
        x = -h + (i + .5) * W / n
        p.caixa("mogno", x - .10, x + .10, P0 + .05, P0 + .42, 11.30, 11.50, .015, "y- z+", veio=X)
    if tipo == "arco":
        guarnicao_arco(p, "mogno")
    if tipo == "janela":
        guarnicao_janela(p, "mogno", "papel_saguao")


ROD_ALTO = [(0, .22), (.92, .22), (.96, .20)] + quarto_curva(.96, .20, 1.16, .08, 3, "b") + [(1.22, .08), (1.25, 0)]
PORTA_QUADRO = [(0, 0), (0, .06), (.05, .12), (.11, .14), (.16, .12), (.18, .05), (.24, .04), (.24, 0)]


def acab_quarto(p, W, tipo):
    m, corte = "madeira_pintada", {None: 0, "porta": 3.0, "arco": 4.5, "janela": 0}[tipo]
    for xa, xb, pa, pb in lados(W, corte):
        corre(p, m, xa, xb, 0, ROD_ALTO, (pa, pb))
    pano(p, "papel_quarto", 1.2, W, tipo, z1=11.55)
    for xa, xb, pa, pb in lados(W, 3.06 if tipo in ("porta", "janela") else 0):
        corre(p, m, xa, xb, 8.70, PORTA_QUADRO, (pa, pb))
    corre(p, m, -W / 2, W / 2, 11.5, CORNIJA_P)
    if tipo == "janela":
        guarnicao_janela(p, m, "papel_quarto")


def acab_banheiro(p, W, tipo):
    corte = 3.0 if tipo == "porta" else 0
    v = [VAO[tipo]] if tipo else []
    y = P0 + .07
    for mat, a, b, dy in (("azulejo_verde", 0, AZ, .04), ("azulejo_branco", AZ, 15 * AZ, 0), ("azulejo_verde", 15 * AZ, 16 * AZ, .02), ("azulejo_branco", 16 * AZ, 17 * AZ, 0)):
        p.placa(mat, -W / 2, W / 2, a, b, y + dy, v)
        if dy:
            for xa, xb, _, _ in lados(W, corte):
                p.poly(mat, [(xb, y + dy, b), (xa, y + dy, b), (xa, y, b), (xb, y, b)])
                if a > 0:
                    p.poly(mat, [(xb, y, a), (xa, y, a), (xa, y + dy, a), (xb, y + dy, a)])
    topo = 17 * AZ
    for xa, xb, pa, pb in lados(W, corte):
        corre(p, "porcelana", xa, xb, topo, [(0, .07), (.02, .11), (.08, .13), (.14, .11), (.17, .05), (.17, 0)], (pa, pb))
    pano(p, "reboco", topo, W, tipo)


CAPA_AZ = [(0, .06), (.02, .10), (.10, .12), (.16, .08), (.18, 0)]


def acab_tecnico(p, W, tipo):
    corte = {None: 0, "porta": 3.0, "arco": 4.05, "duto": 2.95}[tipo]
    y, topo = P0 + .06, 19 * AZ
    for xa, xb, pa, pb in lados(W, corte):
        corre(p, "concreto", xa, xb, 0, [(0, .16), (.30, .16), (.38, .06)], (pa, pb))
        if tipo != "duto":
            p.placa("azulejo_verde", xa, xb, .38, topo, y)
            corre(p, "azulejo_verde", xa, xb, topo, CAPA_AZ, (pa, pb))
    if tipo == "duto":
        p.placa("azulejo_verde", -W / 2, W / 2, .38, topo, y, [VAO[tipo]])
        corre(p, "azulejo_verde", -W / 2, W / 2, topo, CAPA_AZ)
    pano(p, "reboco_podre", topo, W, tipo)
    if tipo == "arco":
        for s in (-1, 1):
            a, b = sorted((s * 4.0, s * 5.0))
        arc = [(4.0, 0)] + pontos_arco() + [(-4.0, 0)]
        p.perfil("concreto", [(x, P0, z) for x, z in arc], [(0, -.5), (0, .10), (.05, .12), (.45, .12), (.5, .08), (.5, 0)], Y)
    z = 11.25
    for r, dz, dy in ((.11, 0, .15), (.07, -.28, .13)):
        p.tubo("ferro", [(-W / 2, P0 + dy, z + dz), (W / 2, P0 + dy, z + dz)], r, 8, False)
    for x in ([-2.5, 2.5] if W == 10 else [0]):
        p.caixa("ferro", x - .07, x + .07, P0, P0 + .27, z - .40, z + .15, .02, "y-")
        p.torno("ferro", [(.15, -.13), (.15, .13)], (x + .55, P0 + .15, z), X, 10)
        for q in (-.13, .13):
            p.torno("ferro", [(0, 0), (.15, 0)] if q < 0 else [(.15, 0), (0, 0)], (x + .55 + q, P0 + .15, z), X, 10)


def acab_concreto(p, W, tipo):
    corte = {None: 0, "porta": 3.0, "arco": 4.0, "duto": 2.95}[tipo]
    pano(p, "bloco_pintado", 0, W, tipo)
    for xa, xb, pa, pb in lados(W, corte):
        corre(p, "concreto", xa, xb, 0, [(0, .10), (.36, .10), (.42, .03), (.42, 0)], (pa, pb))
    if tipo == "arco":
        arc = [(4.0, 0)] + pontos_arco() + [(-4.0, 0)]
        p.perfil("concreto", [(x, P0, z) for x, z in arc], [(0, -.5), (0, .12), (.06, .16), (.40, .16), (.46, .10), (.46, 0)], Y)


ACAB = {k[5:]: v for k, v in list(globals().items()) if k.startswith("acab_")}
TIPOS = {"saguao": ("10", "5", "porta", "arco", "janela"), "corredor": ("10", "5", "porta", "arco", "janela"), "quarto": ("10", "5", "porta", "janela"),
         "banheiro": ("10", "5", "porta"), "escritorio": ("10", "5", "porta", "janela"), "tecnico": ("10", "5", "porta", "arco", "duto"), "concreto": ("10", "5", "porta", "arco", "duto")}


# ------------------------------------------------------------------------------------------------ estrago
def recorta(P, a, b, c):
    """Parte do polígono convexo onde a·p + b >= 0 (Sutherland–Hodgman), interpolando UV e normal."""
    pos, uv, nor = P
    d = pos @ a + b
    out = []
    for i in range(len(pos)):
        j = (i + 1) % len(pos)
        if d[i] >= 0:
            out.append((pos[i], uv[i], None if nor is None else nor[i]))
        if (d[i] >= 0) != (d[j] >= 0):
            t = d[i] / (d[i] - d[j])
            m = lambda A: A[i] + (A[j] - A[i]) * t
            out.append((m(pos), m(uv), None if nor is None else m(nor)))
    if len(out) < 3:
        return None
    return np.array([o[0] for o in out]), np.array([o[1] for o in out]), None if nor is None else np.array([o[2] for o in out])


def fura(p, laco, y0=.3, partes=None):
    """Remove da peça tudo que está dentro do laço convexo [(x, z)] (anti-horário visto da frente) e à frente de y0."""
    L = [vec(x, 0, z) for x, z in laco]
    planos = []
    for i in range(len(L)):
        a, b = L[i], L[(i + 1) % len(L)]
        n = np.cross(b - a, Y)  # para dentro do laço
        n = uni(n)
        if np.dot(np.mean(L, 0) - a, n) < 0:
            n = -n
        planos.append((n, -np.dot(n, a)))
    for k, ps in p.g.items():
        if partes and k[0] not in partes:
            continue
        novo = []
        for q in ps:
            if q[0][:, 1].max() < y0 or any((q[0] @ n + d).max() <= 1e-6 for n, d in planos):
                novo.append(q)
                continue
            resto = q
            for n, d in planos:
                fora = recorta(resto, -n, -d, None)
                if fora is not None and np.linalg.norm(normal_pol(fora[0])) > 1e-6:
                    novo.append(fora)
                resto = recorta(resto, n, d, None)
                if resto is None:
                    break
        p.g[k] = novo


def orelhas(P):
    """Triangula um polígono simples 2D (anti-horário) por corte de orelhas; devolve índices."""
    c = lambda a, b, d: (P[b][0] - P[a][0]) * (P[d][1] - P[a][1]) - (P[b][1] - P[a][1]) * (P[d][0] - P[a][0])
    v, out, falha = list(range(len(P))), [], 0
    while len(v) > 3 and falha < len(v):
        a, b, d = v[-1], v[0], v[1]
        if c(a, b, d) > 1e-9 and not any(c(a, b, q) > -1e-9 and c(b, d, q) > -1e-9 and c(d, a, q) > -1e-9 and tuple(P[q]) not in (tuple(P[a]), tuple(P[b]), tuple(P[d])) for q in v[2:-1]):
            out.append((a, b, d))
            v.pop(0)
            falha = 0
        else:
            v.append(v.pop(0))
            falha += 1
    return out + ([tuple(v)] if len(v) == 3 else [])


def fura_laco(p, laco, face, partes=None):
    """Abre o laço simples [(x, z)] no pano plano y = face que o contém, sem emendas em T. Devolve (chave, mapa de UV)."""
    L = [(x, z) for x, z in laco]
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(L, L[1:] + L[:1]))
    L = L if area > 0 else L[::-1]  # anti-horário em (x, z)
    x0, x1, z0, z1 = min(a for a, _ in L), max(a for a, _ in L), min(b for _, b in L), max(b for _, b in L)
    for k, ps in p.g.items():
        for q in ps:
            P, uv, _ = q
            if len(P) != 4 or np.abs(P[:, 1] - face).max() > 1e-4 or not (P[:, 0].min() < x0 and P[:, 0].max() > x1 and P[:, 2].min() < z0 and P[:, 2].max() > z1):
                continue
            A = np.c_[P[:, 0], P[:, 2], np.ones(4)]
            M = np.linalg.lstsq(A, uv, rcond=None)[0]
            U = lambda x, z: np.array([x, z, 1.0]) @ M
            a, b, c, d = P[:, 0].min(), P[:, 0].max(), P[:, 2].min(), P[:, 2].max()
            e0, e1 = max(a, x0 - .12), min(b, x1 + .12)
            p.g[k] = [w for w in ps if w is not q]
            pol = lambda Q: p.g[k].append((np.array([(x, face, z) for x, z in Q]), np.array([U(x, z) for x, z in Q]), None))
            for u, v in ((a, e0), (e1, b)):
                if v - u > 1e-5:
                    pol([(v, c), (u, c), (u, d), (v, d)])
            m = max(range(len(L)), key=lambda i: L[i][0])
            H = [L[(m - i) % len(L)] for i in range(len(L) + 1)]  # horário, começa no ponto mais à direita (x maior)
            fora = [(e1, c), (e1, d), (e0, d), (e0, c)]
            V = fora + [fora[0]] + H
            for i0, i1, i2 in orelhas(V):
                pol([V[i0], V[i2], V[i1]])
            return k, U
    raise ValueError(f"{p.chave}: nenhum pano em y={face} contém o laço")


def rasgo(p, cx, cz, rx, rz, n, irreg=.22):
    """Contorno rasgado em volta de um centro: ondas largas + dentes."""
    r = p.r
    f = [(k, r.uniform(0, 6.28), irreg / k ** .7) for k in (2, 3, 5)]
    out = []
    for i in range(n):
        a = 2 * math.pi * (i + r.uniform(-.3, .3)) / n
        k = 1 + sum(h * math.sin(q * a + s) for q, s, h in f) * .6 + r.uniform(-.09, .09)
        out.append((a, max(k, .45)))
    return out, lambda e=1.0: [(cx + rx * k * e * math.cos(a), cz + rz * k * e * math.sin(a)) for a, k in out]


def buraco(p, cx, cz, rx, rz, n=20, fundo=.08, face=P0, massa="reboco", dentro="tijolo", ripas=True, faixa=.34):
    """Rombo na parede: papel rasgado, faixa de reboco à mostra, quebra na espessura, ripas partidas e alvenaria no fundo."""
    r = p.r
    ang, L = rasgo(p, cx, cz, rx, rz, n)
    fora = L()
    fura_laco(p, fora, face)
    f1 = [1 - faixa * r.uniform(.08, 1.0) for _ in range(n)]
    f1 = [(f1[i - 1] + 2 * f1[i] + f1[(i + 1) % n]) / 4 for i in range(n)]
    dentro_ = lambda f: [(cx + (x - cx) * k, cz + (z - cz) * k) for (x, z), k in zip(fora, f)]
    borda, fim = dentro_(f1), dentro_([k * r.uniform(.93, 1.0) for k in f1])
    for A, ya, B, yb in ((fora, face - .004, borda, face - .02), (borda, face - .02, fim, fundo + .14)):
        for i in range(n):
            j = (i + 1) % n
            for t in (((A[i], ya), (A[j], ya), (B[j], yb)), ((A[i], ya), (B[j], yb), (B[i], yb))):
                P = [(x, y, z) for (x, z), y in t]
                c = vec(cx, face + 1, cz)
                p.poly(massa, P if np.dot(normal_pol(np.array(P)), c - np.mean(P, 0)) > 0 else P[::-1])
    xs, zs = [q[0] for q in borda], [q[1] for q in borda]
    a, b, z0, z1 = min(xs), max(xs), min(zs), max(zs)
    p.placa(dentro, a - .05, b + .05, z0 - .05, z1 + .05, fundo)
    if not ripas:
        return
    z = z0 + .12
    while z < z1 - .1:
        q = r.random()
        if q < .45:  # partida e caída
            c = r.uniform(a + .25 * (b - a), b - .25 * (b - a))
            for u, v, s_ in ((a, c - .12, 1), (c + .12, b, -1)):
                piv = a if s_ > 0 else b
                with p.em(mov(piv, 0, z), rot(Y, r.uniform(-3, 9) * -s_), rot(Z, r.uniform(0, 7) * s_), mov(-piv, 0, -z)):
                    p.caixa("madeira_velha", u, v, fundo + .05, fundo + .12, z, z + .19, .01, "y-", veio=X)
        elif q < .88:
            p.caixa("madeira_velha", a, b, fundo + .05, fundo + .12, z, z + .19, .01, "y-", veio=X)
        z += .31


def fecho(pts):
    """Fecho convexo anti-horário visto da frente (x para a esquerda), para recortar com fura()."""
    q = sorted(set(pts))
    c = lambda o, a, b: (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    def meia(l):
        h = []
        for t in l:
            while len(h) > 1 and c(h[-2], h[-1], t) <= 0:
                h.pop()
            h.append(t)
        return h[:-1]
    return meia(q) + meia(q[::-1])


def normais_grade(G):
    """Normal de cada ponto de uma grade G[i][j] (mesmo sentido de Peca.malha)."""
    n = np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1))
    return n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)


def tira_papel(p, mat, x, z0, larg, comp, face=P0, verso="papel_velho", massa="reboco"):
    """Faixa de papel descolada do alto: um lado é a emenda do rolo (reta), o outro rasga na diagonal; a ponta cai para a frente."""
    r, s = p.r, p.r.choice((-1, 1))
    pe, zf, xs = r.uniform(.42, .68), z0 - comp, x - s * larg / 2  # xs = emenda
    f = [(k, r.uniform(0, 6.28)) for k in (5, 11)]
    larg_t = lambda t: larg * (pe + (1 - pe) * t ** .85 + .035 * math.sin(f[0][0] * t + f[0][1]) + .02 * math.sin(f[1][0] * t + f[1][1]))
    dob = r.uniform(.02, .16) * s  # a dobra desce para o lado do rasgo
    ts = (0, .13, .28, .44, .6, .78, .93, 1)
    rasgo_ = [(xs + s * larg_t(t) + (r.uniform(-.04, .04) if 0 < t < 1 else 0), zf - abs(dob) * (1 - t) + comp * t) for t in ts]
    laco = [(xs, zf)] + rasgo_ + [(xs + s * larg * .5, z0 - .05), (xs, z0)]
    k, U = fura_laco(p, laco, face)
    q = laco if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(laco, laco[1:] + laco[:1])) > 0 else laco[::-1]
    for i0, i1, i2 in orelhas(q):
        p.poly(massa, [(q[i][0], face - .004, q[i][1]) for i in (i0, i2, i1)])
    raio, L = .11, comp * r.uniform(.74, .92)
    us = [0, .25, .5, .75, 1] if s < 0 else [1, .75, .5, .25, 0]
    dente = {u: r.uniform(-.13, .09) for u in us}
    canto = {0: r.uniform(.0, .22), .25: .04, .5: 0, .75: .06, 1: r.uniform(.10, .40)}
    torce = r.uniform(.05, .30)
    G, D = [], []
    for i in range(12):
        lin = []
        if i < 5:
            a = math.pi * i / 4
            for u in us:
                lin.append((xs + s * larg_t(0) * u, face + .004 + raio * (1 - math.cos(a)), zf - abs(dob) * u + raio * math.sin(a)))
            D.append(raio * a)
        else:
            t = (i - 4) / 7
            for u in us:
                y = face + 2 * raio + .09 * math.sin(2.6 * t) - .10 * t + canto[u] * max(0, t - .5) ** 2 * 4 + torce * u * t * .5
                lin.append((xs + s * larg_t(t) * u + .05 * math.sin(4 * t), max(y, face + .05), zf - abs(dob) * u * (1 - .4 * t) - L * (1 + dente[u] * t ** 3) * t))
            D.append(raio * math.pi + L * t)
        G.append(lin)
    G = np.array(G)
    p.malha(verso, G)  # verso do papel, virado para o ambiente
    uv = np.array([[U(G[i, j, 0], zf + D[i]) for j in range(5)] for i in range(12)])
    p.malha(mat, G - normais_grade(G) * .014, uv, True)


def estraga(p, acab, W, tipo, grau):
    r = p.r
    zt = {"porta": 8.4, "janela": 9.3 if acab != "quarto" else 8.55}.get(tipo)
    lugares = zt and ((3.84, zt, 1.12, 2.3), (-3.84, zt - 1.4, 1.05, 1.6))
    if acab in ("corredor", "saguao", "escritorio"):
        alto = 5.4 if acab == "saguao" else 3.74
        papel = {"corredor": "papel_vinho", "saguao": "papel_saguao", "escritorio": "papel_escritorio"}[acab]
        if grau == "b":
            x, m = (4.05, .62) if tipo else ((-1.25, .94) if W == 10 else (0, .94))
            fura(p, fecho([(x - m, 1.32), (x + m, 1.30), (x + m, 3.0), (x - m, 2.98)]), P0 - .1)  # almofada arrancada
            p.placa("reboco_podre", x - m - .1, x + m + .1, 1.2, 3.1, P0 - .02)
            with p.em(mov(x + .2, P0 + .10, 1.0), rot(X, -7), rot(Y, 13)):
                p.caixa("mogno", -m + .1, m - .14, 0, .07, 0, 1.55, .03, veio=Z)
            for a in lugares or ((W * .27, 10.85, 1.9, 2.5), (-W * .36, 10.85, 1.1, 1.3)):
                tira_papel(p, papel, *a)
        else:
            buraco(p, .9, (alto + 10.6) / 2 - .1, 1.9, (10.2 - alto) * .33, 22)
            fura(p, fecho([(1.4, 1.3), (3.6, 1.28), (3.62, 3.02), (1.42, 3.0)]), P0 - .1)
            p.placa("reboco_podre", 1.3, 3.7, 1.2, 3.1, P0 - .02)
            for x0, g, h in ((-3.1, 18, 2.2), (2.2, -24, 1.7)):
                with p.em(mov(x0, P0 + .22, .1), rot(X, -9), rot(Y, g)):
                    p.caixa("mogno", -.20, .20, 0, .08, 0, h, .03, veio=Z)
            tira_papel(p, papel, -3.7, 10.85, 1.8, 2.6)
            tira_papel(p, papel, 4.1, 10.85, 1.1, 1.8)
    elif acab == "quarto":
        if grau == "b":
            for a in lugares or ((W * .27, 8.6, 1.7, 2.4), (-W * .38, 8.6, 1.0, 1.4))[:2 if W == 10 else 1]:
                tira_papel(p, "papel_quarto", *a)
            if tipo is None:
                buraco(p, -W * .10, 4.6, W * .10, .95, 14)
        else:
            buraco(p, 0.6, 5.0, 2.3, 2.3, 22)
            tira_papel(p, "papel_quarto", -3.75, 8.5, 1.7, 3.0)
            with p.em(mov(-4.7, P0 + .16, 8.55), rot(Y, 9)):  # régua do quadro pendurada
                p.caixa("madeira_pintada", 0, 3.6, 0, .10, -.12, .12, .02, veio=X)
    elif acab == "banheiro":
        buraco(p, W * .16, 3.4, W * .15, 1.5, 18, .30, P0 + .07, "reboco", "reboco_podre", False, .5)
        buraco(p, -W * .24, 9.6, W * .12, 1.1, 14)
    elif acab == "tecnico":
        buraco(p, W * .18, 4.2, W * .16, 1.8, 18, .28, P0 + .06, "reboco", "reboco_podre", False, .5)
        if grau == "c":
            buraco(p, -2.4, 9.7, 1.5, .95, 14, ripas=False)
            buraco(p, -2.9, 2.2, 1.1, 1.0, 14, .28, P0 + .06, "reboco", "concreto", False, .5)
    elif acab == "concreto":
        buraco(p, W * .2, 5.2 if grau == "b" else 4.4, W * (.12 if grau == "b" else .20), 1.0 if grau == "b" else 1.9, 18, .06, P0, "concreto", "tijolo", False)
        if grau == "c":
            for x0, z0 in ((1.2, 5.6), (2.0, 6.0), (2.9, 5.5)):  # vergalhões
                p.tubo("ferrugem", [(x0, .2, z0), (x0 + .1, .55, z0 - .3), (x0 + .2, .72, z0 - 1.1)], .045, 5)


def _parede(acab, tipo, grau=None):
    def f(p):
        W, t = (5 if tipo == "5" else 10), (None if tipo in ("10", "5") else tipo)
        ACAB[acab](p, W, t)
        if grau:
            estraga(p, acab, W, t, grau)
    return f


for _a, _ts in TIPOS.items():
    for _t in _ts:
        PECAS[f"parede_{_a}_{_t}"] = _parede(_a, _t)
for _c in ("saguao_10 bc", "saguao_janela b", "corredor_10 bc", "corredor_porta b", "quarto_10 bc", "quarto_5 b", "quarto_janela b", "banheiro_10 b", "banheiro_5 b", "escritorio_10 b",
           "tecnico_10 bc", "concreto_10 bc"):
    _k, _g = _c.split()
    _a, _t = _k.rsplit("_", 1)
    for _q in _g:
        PECAS[f"parede_{_k}_{_q}"] = _parede(_a, _t, _q)


# ------------------------------------------------------------------------------------------------ frisos, rodapé solto e quinas
@peca("friso_saguao_10", "friso_saguao_5")
def friso_saguao(p):
    W = 5 if p.chave.endswith("_5") else 10
    h = W / 2
    sec = [(0, 0), (0, .25), (.10, .25), (.14, .20), (.40, .20), (.44, .26), (.52, .28), (.56, .20)]
    corre(p, "mogno", -h, h, 0, sec)
    corre(p, "mogno", -h, h, 1.44, [(0, .20), (.04, .26), (.10, .28), (.14, .24)] + quarto_curva(.14, .24, .36, .38, 3, "a") + [(.42, .40), (.56, .40), (.56, 0)])
    p.placa("mogno", -h, h, .56, 1.44, P0 + .20, veio=X)
    for i in range(int(W / 2.5)):
        x = -h + 1.25 + 2.5 * i
        p.aneis("mogno", x - 1.0, x + 1.0, .62, 1.38, [(0, 0), (.05, .05), (.10, .05), (.14, .0), (.18, -.02)], X, P0 + .205)
        with p.em(mov(x, P0 + .19, 1.0), esc(1, 1, 1)):
            p.torno("latao", [(.30, 0), (.30, .05), (.26, .08), (.22, .05), (.10, .045), (0, .075)], (0, 0, 0), Y, 16)


@peca("friso_concreto_10", "friso_concreto_5")
def friso_concreto(p):
    W = 5 if p.chave.endswith("_5") else 10
    corre(p, "concreto", -W / 2, W / 2, 0, [(0, 0), (0, .16), (.06, .22), (1.94, .22), (2.0, .16), (2.0, 0)])


@peca("rodape_solto_10", "rodape_solto_10_b")
def rodape_solto(p):
    if p.chave.endswith("_b"):
        with p.em(mov(0, .05, .0), rot(Y, 2.0)):
            p.caixa("mogno", -4.6, .7, 0, .16, 0, .70, .04, veio=X)
        with p.em(mov(1.3, .10, .0), rot(Y, -4), rot(Z, 3)):
            p.caixa("mogno", 0, 3.3, 0, .16, 0, .70, .04, veio=X)
    else:
        p.perfil("mogno", [(5, 0, 0), (-5, 0, 0)], [(0, .28), (.55, .28), (.60, .24), (.70, .14), (.78, .12), (.80, 0)], Y, tampas=True)


QUINAS = {"corredor": ("mogno", "papel_vinho", 3.74), "saguao": ("mogno", "papel_saguao", 5.43), "escritorio": ("mogno", "papel_escritorio", 3.74),
          "quarto": ("madeira_pintada", "papel_quarto", 1.25), "banheiro": ("porcelana", "azulejo_branco", 17 * AZ), "tecnico": ("concreto", "azulejo_verde", 19 * AZ),
          "concreto": ("concreto", "bloco_pintado", .42)}


def _quina(acab):
    def f(p):
        """Canto vivo: ocupa o quadrante +x, +y (frente) a partir do cruzamento dos eixos; duas faces visíveis."""
        mad, pan, z = QUINAS[acab]
        def faixa(mat, z0, z1, o, veio=None, ch=.05):
            p.caixa(mat, 0, P0 + o, 0, P0 + o, z0, z1, ch, "x- y-" + (" z-" if z0 == 0 else ""), veio=veio)
        if acab in ("corredor", "saguao", "escritorio"):
            faixa(mad, 0, .80, .27, Z)
            faixa(mad, .80, z - .35, .14, Z)
            faixa(mad, z - .35, z, .27, Z)
            faixa(mad, z, 10.95, .06, Z, .10)  # cantoneira de madeira protege o papel
            faixa("mogno" if acab == "saguao" else "madeira_pintada", 10.95, 11.35, .12, Z)
            faixa("mogno" if acab == "saguao" else "madeira_pintada", 11.35, 11.68, .34, Z, .16)
            faixa("mogno" if acab == "saguao" else "madeira_pintada", 11.68, 12, .57, Z)
        elif acab == "quarto":
            faixa(mad, 0, 1.0, .24, Z)
            faixa(mad, 1.0, 11.5, .05, Z, .09)
            faixa(mad, 11.5, 12, .36, Z, .08)
        elif acab == "banheiro":
            faixa("azulejo_verde", 0, AZ, .125)
            faixa(pan, AZ, 17 * AZ, .075, ch=.03)
            faixa("porcelana", 17 * AZ, 17 * AZ + .17, .13)
            faixa("reboco", 17 * AZ + .17, 12, .015, ch=.03)
        elif acab == "tecnico":
            faixa("concreto", 0, .38, .17)
            faixa(pan, .38, 19 * AZ, .065, ch=.03)
            faixa(pan, 19 * AZ, 19 * AZ + .18, .12)
            faixa("reboco_podre", 19 * AZ + .18, 12, .015, ch=.03)
        else:
            faixa("concreto", 0, .42, .11)
            faixa(pan, .42, 12, .015, ch=.04)
    return f


for _a in QUINAS:
    PECAS[f"quina_{_a}"] = _quina(_a)


# ------------------------------------------------------------------------------------------------ pisos e tetos
PISOS = {"saguao": "ladrilho_saguao", "madeira": "taco", "carpete": "carpete_vinho", "banheiro": "ladrilho_banheiro", "tecnico": "lajota", "concreto": "cimento"}


def _piso(tipo, T, dano):
    def f(p):
        m, h = PISOS[tipo], T / 2
        p.chao(m, -h, h, -h, h)
        if not dano:
            return
        r = p.r
        if tipo == "madeira":  # tacos soltos e faltando
            for _ in range(7 if T == 10 else 4):
                x, y, g = r.uniform(-h * .7, h * .7), r.uniform(-h * .7, h * .7), r.choice((45, -45)) + r.uniform(-14, 14)
                with p.em(mov(x, y, .02), rot(Z, g), rot(X, r.uniform(-5, 5))):
                    p.caixa("madeira_velha", -.62, .62, -.14, .14, 0, .10, .02, veio=X)
            for _ in range(5 if T == 10 else 3):
                x, y, g = r.uniform(-h * .7, h * .7), r.uniform(-h * .7, h * .7), r.choice((45, -45))
                with p.em(mov(x, y, .006), rot(Z, g)):
                    p.chao("cimento", -.62, .62, -.14, .14)
        elif tipo == "carpete":  # dobra e rasgo
            G = [[(x, y, .012 + .20 * math.exp(-((y - .6 - .25 * math.sin(x * .7)) / .28) ** 2) * (1 - (x / 4.6) ** 2)) for y in np.linspace(-.6, 1.8, 13)] for x in np.linspace(-4.5, 4.5, 11)]
            G = np.array(G)
            p.malha(m, G, G[..., :2] / 5)
        else:  # ladrilhos soltos e cacos
            t = {"saguao": .88, "banheiro": .31, "tecnico": 1.25, "concreto": .9}[tipo]
            for _ in range(9):
                x, y = r.uniform(-h * .75, h * .75), r.uniform(-h * .75, h * .75)
                k, g = r.randint(4, 6), r.uniform(0, 6.28)
                R = t * r.uniform(.18, .52)
                pts = [(x + R * math.cos(g + a) * r.uniform(.7, 1.1), y + R * math.sin(g + a) * r.uniform(.7, 1.1)) for a in np.linspace(0, 2 * math.pi, k + 1)[:-1]]
                e, inc = r.uniform(.05, .11), r.uniform(-.06, .06)
                topo = [(a, b, e + inc * (a - x) / R) for a, b in pts]
                p.poly(m, topo, desl=p.acaso())
                for i in range(k):
                    a, b = topo[i], topo[(i + 1) % k]
                    p.poly("concreto", [(a[0], a[1], 0), (b[0], b[1], 0), b, a])
    return f


for _t in PISOS:
    for _T in (10, 5):
        PECAS[f"piso_{_t}_{_T}"] = _piso(_t, _T, False)
        if _T == 10 or _t == "madeira":
            PECAS[f"piso_{_t}_{_T}_b"] = _piso(_t, _T, True)


@peca("teto_saguao_10", "teto_saguao_10_b")
def teto_saguao(p):
    """Caixotões de 5 studs com moldura funda."""
    passos = [(0, 0), (.06, -.05), (.12, -.05), (.20, -.16), (.30, -.20), (.36, -.20), (.44, -.40), (.55, -.45)]
    with p.em(rot(X, -90)):  # frente (+y) passa a olhar para baixo
        cel = 0
        for x in (-5, 0):
            for z in (-5, 0):
                cel += 1
                b = .45
                for a0, a1, c0, c1, v in ((x, x + 5, z, z + b, X), (x, x + 5, z + 5 - b, z + 5, X), (x, x + b, z + b, z + 5 - b, Z), (x + 5 - b, x + 5, z + b, z + 5 - b, Z)):
                    p.placa("mogno", a0, a1, c0, c1, 0, veio=v, desl=p.acaso())
                miolo = "mogno"
                if p.chave.endswith("_b") and cel == 2:
                    miolo = "madeira_velha"
                p.aneis("mogno", x + b, x + 5 - b, z + b, z + 5 - b, passos, Z, 0, miolo)
                if miolo == "mogno":
                    p.torno("mogno", [(.55, 0), (.55, .05), (.42, .12), (.30, .08), (.14, .10), (0, .20)], (x + 2.5, -.45, z + 2.5), Y, 14)
    if p.chave.endswith("_b"):
        with p.em(mov(-4.4, 4.6, .3), rot(Y, 16), rot(X, 7)):
            p.caixa("mogno", 0, 3.4, -.9, 0, -.08, 0, .03, veio=X)


def ripado(p, x0, x1, y0, y1, z):
    """Forro aberto: barrotes e ripas acima do gesso."""
    p.chao("madeira_velha", x0, x1, y0, y1, z + .46, baixo=True, veio=X, desl=(.3, .1))
    r = p.r
    for x in np.arange(math.ceil(x0 / 1.6) * 1.6, x1, 1.6):
        p.caixa("madeira_velha", x - .16, x + .16, y0, y1, z + .20, z + .46, .02, "z+ y- y+", veio=Y)
    y = y0 + .1
    while y < y1 - .1:
        a, b = (x0, x1) if r.random() > .4 else ((x0, x0 + (x1 - x0) * r.uniform(.2, .5)) if r.random() < .5 else (x1 - (x1 - x0) * r.uniform(.2, .5), x1))
        p.caixa("madeira_velha", a, b, y, y + .20, z + .12, z + .19, .01, "z+", veio=X)
        y += .36


def furo_teto(p, cx, cy, rx, ry, n=12):
    r = p.r
    lac = fecho([(cx + rx * math.cos(a) * r.uniform(.8, 1.08), -(cy + ry * math.sin(a) * r.uniform(.8, 1.08))) for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]])
    # recorta no plano xz local: gira a peça para tratar o teto como parede
    M = rot(X, 90)[:3, :3]
    for k, ps in p.g.items():
        p.g[k] = [(P @ M.T, u, None if q is None else q @ M.T) for P, u, q in ps]
    lac = [(x, -z) for x, z in lac]
    lac = fecho([(x, z) for x, z in [(a, -b) for a, b in lac]])
    fura(p, lac, -1)
    N = len(lac)
    c = np.mean(lac, 0)
    f = [r.uniform(.86, .95) for _ in range(N)]
    for i in range(N):
        j = (i + 1) % N
        A = lambda k, q, y: (c[0] + (lac[k][0] - c[0]) * q, y, c[1] + (lac[k][1] - c[1]) * q)
        P = [A(i, 1, 0), A(j, 1, 0), A(j, f[j], -.13), A(i, f[i], -.13)]
        if normal_pol(np.array(P))[1] < 0:
            P = P[::-1]
        p.poly("reboco", P)
    for k, ps in p.g.items():
        p.g[k] = [(P @ M, u, None if q is None else q @ M) for P, u, q in ps]
    xs, zs = [q[0] for q in lac], [q[1] for q in lac]
    ys = sorted((float((vec(0, 0, z) @ M)[1]) for z in (min(zs), max(zs))))
    ripado(p, min(xs), max(xs), ys[0], ys[1], 0)


def _gesso(T, g):
    def f(p):
        h = T / 2
        p.chao("teto_gesso", -h, h, -h, h, 0, baixo=True)
        if g == "c":
            furo_teto(p, .8, -.4, 2.7, 2.3)
            for x, y, a in ((2.4, 1.2, 28), (-1.2, -2.0, -20)):  # placa e ripa penduradas
                with p.em(mov(x, y, .1), rot(Z, a), rot(Y, 62)):
                    p.caixa("madeira_velha", 0, 1.9, -.1, .1, -.03, .03, .01, veio=X)
        elif g == "b":
            furo_teto(p, h * .25, h * .15, h * .30, h * .26, 10)
    return f


for _T, _gs in ((10, "bc"), (5, "b")):
    PECAS[f"teto_gesso_{_T}"] = _gesso(_T, None)
    for _q in _gs:
        PECAS[f"teto_gesso_{_T}_{_q}"] = _gesso(_T, _q)


@peca("teto_concreto_10", "teto_concreto_10_b", "teto_concreto_5")
def teto_concreto(p):
    h = 2.5 if "_5" in p.chave else 5
    p.chao("concreto", -h, h, -h, h, .5, baixo=True)
    for x in np.arange(-h + 1.25, h, 2.5):
        p.caixa("concreto", x - .30, x + .30, -h, h, 0, .5, .05, "z+ y- y+")
    # viga de borda: encosta no topo da parede e, entre dois módulos, vira a viga mestra
    for s in (-1, 1):
        p.caixa("concreto", *sorted((s * h, s * (h - .62))), -h, h, 0, .5, .05, "z+ y- y+ " + ("x+" if s > 0 else "x-"))
        p.caixa("concreto", -h, h, *sorted((s * h, s * (h - .62))), 0, .5, .05, "z+ x- x+ " + ("y+" if s > 0 else "y-"))
    if p.chave.endswith("_b"):
        for y in (-1.2, -.7, -.2):
            p.tubo("ferrugem", [(-3.6, y, .34), (-2.6, y + .05, .30), (-1.9, y, .06), (-1.3, y - .05, .30)], .04, 5)


@peca("tapete_corredor_10", "tapete_corredor_10_b")
def tapete_corredor(p):
    dano = p.chave.endswith("_b")
    xs = [-2.5, -2.46, -2.2, -1.1, 0, 1.1, 2.2, 2.46, 2.5]
    ys = np.linspace(-5, 5, 25 if dano else 11)
    def z(x, y):
        a = .075 + .018 * math.sin(2 * math.pi * y / 10 + x) * math.cos(1.3 * x) if abs(x) < 2.4 else .055
        if dano:
            a += .34 * math.exp(-((y - .8 - .28 * x) / .42) ** 2) * max(0, 1 - (x / 2.6) ** 2) + .16 * math.exp(-((y + 2.4 - .1 * x) / .34) ** 2)
        return 0 if abs(x) == 2.5 else a
    G = np.array([[(x, y, z(x, y)) for y in ys] for x in xs])
    p.malha("passadeira", G, np.stack([G[..., 0] / 5 + .5, G[..., 1] / 5], -1))


@peca("tapete_saguao")
def tapete_saguao(p):
    xs, ys = [-9, -8.93, -5, 0, 5, 8.93, 9], [-7, -6.93, -3.5, 0, 3.5, 6.93, 7]
    G = np.array([[(x, y, 0 if abs(x) == 9 or abs(y) == 7 else .08 + .015 * math.sin(x * .9 + y)) for y in ys] for x in xs])
    p.malha("tapete_saguao", G, np.stack([G[..., 0] / 18 + .5, G[..., 1] / 14 + .5], -1))
