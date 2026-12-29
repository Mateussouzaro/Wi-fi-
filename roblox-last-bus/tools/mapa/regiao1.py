"""regiao1.py — região 1 (km 0 a 10), cidade de Bom Sossego: rota, lotes, lugares, mobiliário e obstáculos.
Planta: u = lateral (direita +), v = frente, giro em graus (anti-horário visto de cima). No Roblox: X = v, Z = u, yaw = giro - 90.
A saída é uma lista de peças fixas, vagas de lote (o servidor sorteia o prédio) e o eixo das duas rotas.
Uso: python3 tools/mapa/regiao1.py (precisa do kit.json com os pontos) -> grava src/ReplicatedStorage/Shared/MapaDados.luau. Story: LASTBUS-CIDADE"""
import json
import math
import os
import random
import sys

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
R, ANG, MEIA, FRENTE = 220.0, 30.0, 28.0, 40.0
KM = 400.0
ARCO = R * math.radians(ANG)
LOTES = {20: ["loja20_a", "loja20_b", "loja20_c", "casa20"], 30: ["casa30", "sobrado30", "puxadinho30", "loja30_a", "loja30_b"],
         40: ["predio40", "casarao40", "loja40"], 50: ["igreja50", "praca50", "terreno50", "galpao50"]}
MUROS = {20: "muro20", 30: "muro30"}
TOLDO = ("loja20_a", "loja20_c", "loja30_a", "loja30_b")      # têm toldo de 4,4 sobre a calçada: não caem no lote de um ponto de ônibus
# Calçada: guia em 28, fachada em 40, toldo até 35,6 (altura 8 a 10). O que é alto fica entre a guia e o toldo.
POSTE = 34.6

# móvel de cada ponto dos lugares: nome do ponto -> peça
MOVEIS = {
    "rodoviaria": {"Banco": "banco_rodov", "BancoDentro": "banco_rodov", "Radio": "radio_emergencia", "Profissoes": "quadro_profissoes", "Partidas": "painel_partidas", "Maquina": "maquina_lanche",
                   "Bebedouro": "bebedouro", "Mesa": "mesa_bar", "Bancada": "bancada_oficina", "Pneus": "pilha_pneus", "Tambor": "tambor_a", "Tambor2": "tambor_b", "Armario": "estante_pecas", "Lixeira": "lixeira",
                   "Extintor": "extintor", "Arvore": "ipe", "Gerador": "compressor", "CarroGaragem": "carro_picape"},
    "posto": {"Diesel": "bomba_diesel", "Gasolina": "bomba_gas", "Gerador": "gerador", "TamborManual": "tambor_manual", "Totem": "totem_preco", "Calibrador": "calibrador", "Pneus": "pilha_pneus", "TamborA": "tambor_a",
              "TamborB": "tambor_b", "GondolaC": "gondola_c", "Geladeira": "geladeira", "Freezer": "freezer", "Maquina": "maquina_lanche", "Extintor": "extintor", "Mesa": "mesa_bar", "Lixeira": "lixeira",
              "Banca": "banca", "CarroA": "carro_hatch", "CarroB": "carro_perua", "Estante": "estante_estoque", "Arvore": "arvore_a", "Entulho": "entulho_a"},
    "mercado": {"Gondola": ["gondola_a", "gondola_b"], "GondolaTombada": "gondola_tombada", "Caixa": "caixa_mercado", "Fruta": "banca_fruta", "Geladeira": "geladeira", "Freezer": "freezer", "Maquina": "maquina_lanche",
                "Extintor": "extintor", "PalletFrio": "pallet_caixas", "EstanteFria": "estante_estoque", "Estante": "estante_estoque", "Pallet": "pallet_caixas", "Carrinho": "carrinho", "Poste": "poste", "PosteCai": "poste",
                "CarroA": "carro_sedan", "CarroB": "carro_hatch", "CarroC": "carro_perua", "CarroD": "carro_sedan", "Oficina": "oficina", "Lixeira": "lixeira", "Tambor": "tambor_b", "Entulho": "entulho_b",
                "Arvore": ["arvore_a", "arvore_b"], "PortaLateral": "mercado_porta_lateral", "PortaDoca": "mercado_porta_doca", "PortaCamara": "camara_porta"},
    "oficina": {"Elevador": "elevador_carro", "Bancada": "bancada_oficina", "EstantePecas": "estante_pecas", "Pneus": "pilha_pneus", "Compressor": "compressor", "TamborA": "tambor_a", "TamborB": "tambor_b",
                "Extintor": "extintor", "Radio": "radio_emergencia", "Lixeira": "lixeira"},
    "abrigo": {"Maca": "banco_rodov", "Caixas": "pallet_caixas", "Mesa": "mesa_bar", "Gerador": "gerador", "Banco": "banco_rodov"},
}


def gira(x, y, g):
    c, s = math.cos(math.radians(g)), math.sin(math.radians(g))
    return x * c - y * s, x * s + y * c


class Mapa:
    def __init__(s, pontos):
        s.P, s.lotes, s.pontos, s.kit = [], [], [], pontos
        s.r = random.Random(100)

    def poe(s, chave, u, v, z=0.0, giro=0.0, marca="", moveis=None):
        i = len(s.P)
        s.P.append(dict(k=chave, u=round(u, 3), v=round(v, 3), z=round(z, 3), g=round((giro + 180) % 360 - 180, 3), m=marca))
        for n, L in s.kit.get(chave, {}).items():
            for k, (x, y, zz, g) in enumerate(L):
                a, b = gira(x, y, giro)
                w = (u + a, v + b, z + zz, giro + g)
                base = n.rstrip("0123456789")
                q = MOVEIS.get(chave, {}).get(n) or MOVEIS.get(chave, {}).get(base)
                if q:
                    s.poe(q if isinstance(q, str) else q[k % len(q)], *w, marca=f"{chave}.{n}{k + 1}")
                else:
                    s.pontos.append(dict(n=f"{chave}.{n}{k + 1}", u=round(w[0], 3), v=round(w[1], 3), z=round(w[2], 3), g=round((w[3] + 180) % 360 - 180, 3)))
        return i


def rota(lado):
    """Eixo da rota pelo lado -1 (posto) ou +1 (mercado): pedaços (peça, u, v, rumo, comprimento)."""
    u, v, h, s = 0.0, 0.0, 0.0, 0.0
    L = []

    def reto(n, tipo="reta"):
        nonlocal u, v, s
        for k in range(n):
            L.append(dict(t=tipo, u=u, v=v, h=h, L=100.0, s=s))
            u, v, s = u + 100 * math.sin(math.radians(h)), v + 100 * math.cos(math.radians(h)), s + 100

    def arco(sent):
        nonlocal u, v, h, s
        L.append(dict(t="arco", u=u, v=v, h=h, L=ARCO, s=s, c=sent))
        a = math.radians(h)
        x, y = sent * R * (1 - math.cos(math.radians(ANG))), R * math.sin(math.radians(ANG))
        u, v = u + x * math.cos(a) + y * math.sin(a), v - x * math.sin(a) + y * math.cos(a)
        h, s = h + sent * ANG, s + ARCO

    def curto():
        nonlocal u, v, s
        L.append(dict(t="curto", u=u, v=v, h=h, L=40.0, s=s))
        u, v, s = u + 40 * math.sin(math.radians(h)), v + 40 * math.cos(math.radians(h)), s + 40
    reto(8, "tronco")
    arco(lado), curto(), reto(3, "diag"), arco(-lado), reto(11), arco(-lado), reto(3, "diag2"), curto(), arco(lado), reto(9, "tronco2")
    L.append(dict(t="fim", u=u, v=v, h=h, L=236.0, s=s))
    return L


def pontos_da_rota(L, passo=20.0):
    P = []
    for q in L:
        n = max(1, round(q["L"] / passo))
        for k in range(n + (q is L[-1])):
            t = q["L"] * k / n
            if q["t"] == "arco":
                a = t / R
                x, y, dh = q["c"] * R * (1 - math.cos(a)), R * math.sin(a), q["c"] * math.degrees(a)
            else:
                x, y, dh = 0.0, t, 0.0
            b = math.radians(q["h"])
            P.append((q["s"] + t, q["u"] + x * math.cos(b) + y * math.sin(b), q["v"] - x * math.sin(b) + y * math.cos(b), q["h"] + dh))
    return P


def monta(kit_pontos):
    M = Mapa(kit_pontos)
    r = M.r
    A, B = rota(-1), rota(1)

    def quadra(u, v, h, lado, larguras, tipos=None):
        """Fileira de lotes de um lado de um trecho reto que começa em (u, v) no rumo h."""
        t = 0.0
        for k, w in enumerate(larguras):
            x, y = gira(lado * FRENTE, t + w / 2, -h)
            M.lotes.append(dict(w=w, u=round(u + x, 3), v=round(v + y, 3), g=round((-h + (90 if lado > 0 else -90) + 180) % 360 - 180, 3), t=(tipos or {}).get(k, "")))
            t += w

    def enfeita(u, v, h, L=100.0, lados=(-1, 1), postes=True, sem=()):
        """Postes, fiação e mobiliário nas calçadas de um trecho."""
        loc = lambda x, y: tuple(a + b for a, b in zip((u, v), gira(x, y, -h)))
        if postes:
            for y in (25, 75):
                M.poe("poste_trafo" if r.random() < .18 else "poste", *loc(-POSTE, y), .5, -h - 90)
            M.poe("fiacao50", *loc(-POSTE, 25), .5, -h)
            M.poe("fiacao50", *loc(-POSTE, 75), .5, -h)
        for lado in lados:
            for y in (12, 38, 62, 88):
                if r.random() < .40:
                    k = r.choice(["arvore_b", "arvore_b", "ipe", "lixeira", "orelhao", "moita_a", "capim_alto", "cone", "banco"])
                    if k == "banco":
                        k = "lixeira"
                    M.poe(k, *loc(lado * (31.4 if k in ("arvore_b", "ipe", "moita_a", "capim_alto") else 33.8 if k == "orelhao" else 37.0), y + r.uniform(-4, 4)), .5, -h + (90 if lado > 0 else -90))
        for _ in range(3):
            if r.random() < .75:
                M.poe("poca_" + r.choice("abcd"), *loc(r.uniform(-24, 24), r.uniform(8, L - 8)), .115, r.uniform(0, 360))
        if r.random() < .5:
            M.poe("galhos", *loc(r.choice([-1, 1]) * r.uniform(8, 24), r.uniform(10, L - 10)), .1, r.uniform(0, 360))

    def carro(u, v, h, lado, y, torto=0, k=None, x=23.6):
        a, b = gira(lado * x, y, -h)
        M.poe(k or r.choice(["carro_hatch", "carro_sedan", "carro_perua", "carro_picape"]), u + a, v + b, .06, -h + (0 if lado > 0 else 180) + torto)

    def chao(chave, q, inv=False, dg=0):
        M.poe(chave, q["u"], q["v"], 0, -q["h"] + dg)

    combos = [[30, 40, 30], [20, 30, 50], [40, 20, 40], [50, 30, 20], [30, 20, 20, 30], [20, 40, 20, 20], [40, 30, 30], [30, 50, 20]]
    # ---------------------------------------------------------------- atrás da rodoviária e tronco inicial
    for k in range(-3, 0):
        M.poe("rua_reta_a" if k == -3 else "rua_reta_c" if k == -2 else "rua_aberta_d", 0, 100.0 * k)
        quadra(0, 100.0 * k, 0, -1, combos[k])
        if k < -1:
            quadra(0, 100.0 * k, 0, 1, combos[k + 5])
        enfeita(0, 100.0 * k, 0, lados=(-1, 1) if k < -1 else (-1,))
    M.poe("caminhao", 6, -262, .06, 74)       # fecha a avenida atrás da rodoviária
    M.poe("cavalete", -14, -240, .06, 4)
    M.poe("cavalete", 22, -238, .06, -8)
    M.poe("rodoviaria", 40, 0, 0, 90, "rodoviaria")
    tronco = ["rua_aberta_d", "rua_reta_b", "rua_reta_a", "rua_cruz", "rua_reta_c", "rua_reta_a", "rua_reta_b", "rua_reta_a"]
    for k, ch in enumerate(tronco):
        q = A[k]
        chao(ch, q)
        esq, dir_ = combos[(k * 3 + 1) % 8], combos[(k * 5 + 2) % 8]
        if ch == "rua_cruz":
            quadra(0, q["v"], 0, -1, [30]), quadra(0, q["v"] + 70, 0, -1, [30]), quadra(0, q["v"], 0, 1, [30]), quadra(0, q["v"] + 70, 0, 1, [30])
            M.poe("semaforo", -36, q["v"] + 30, .5, 180), M.poe("semaforo", 36, q["v"] + 70, .5, 0)
            M.poe("placa_rua", 34.2, q["v"] + 28, .5, 90)
            for s_ in (-1, 1):       # fecho das ruas laterais
                M.poe("entulho_b", s_ * 104, q["v"] + 50, .06, 90), M.poe("cavalete", s_ * 84, q["v"] + 44, .06, 90), M.poe("cavalete", s_ * 84, q["v"] + 56, .06, 90)
        else:
            quadra(0, q["v"], 0, -1, esq)
            if k > 0:
                quadra(0, q["v"], 0, 1, dir_)
        enfeita(0, q["v"], 0, lados=(-1, 1) if k > 0 else (-1,))
    M.poe("ponto_onibus", -34.4, 160, .5, -90)
    M.poe("placa_verde_abrigo", 33.2, 130, .5, 180), M.poe("placa_perigo_tornado", 33.2, 236, .5, 180), M.poe("placa_limite60", 33.2, 420, .5, 180)
    M.poe("placa_verde_mercado", 33.2, 610, .5, 180), M.poe("placa_verde_posto", -33.2, 610, .5, 180)
    M.poe("portico", 0, 760, 0, 180)
    M.poe("banca", 38, 352, .5, 90)
    for k in range(0, 3):
        M.poe(f"placa_km{k}", 33, 400.0 * k + (30 if k == 0 else 0), .5, 180)
    carro(0, 200, 0, 1, 40), carro(0, 200, 0, -1, 70), carro(0, 400, 0, -1, 30, 14), carro(0, 500, 0, 1, 20), carro(0, 500, 0, 1, 42), carro(0, 600, 0, -1, 55, -9)
    # ---------------------------------------------------------------- bifurcação e as duas rotas
    M.poe("rua_fork", 0, 800)
    M.poe("placa_perigo_curva", -33.2, 790, .5, 180), M.poe("placa_perigo_curva", 33.2, 790, .5, 180)
    M.poe("ipe", 0, 962, 0, 0), M.poe("moita_a", -6, 948, 0, 0), M.poe("moita_b", 5, 950, 0, 40), M.poe("arvore_a", 0, 1000, 0, 0), M.poe("entulho_c", 0, 940, 0, 0)
    for lado, Q in ((-1, A), (1, B)):
        i = 8 + 2
        for k in range(3):          # diagonal de ida
            q = Q[i + k]
            chao(["rua_reta_c", "rua_reta_a", "rua_reta_b"][k], q)
            quadra(q["u"], q["v"], q["h"], lado, combos[(k + 2 + lado) % 8])
            if k > 0:
                quadra(q["u"], q["v"], q["h"], -lado, combos[(k + 5 - lado) % 8])
            enfeita(q["u"], q["v"], q["h"], lados=(lado, -lado) if k else (lado,))
            carro(q["u"], q["v"], q["h"], lado, 30 + 14 * k)
        q = Q[i + 3]                # volta ao rumo reto
        x, y = Q[i + 4]["u"], Q[i + 4]["v"]
        if lado > 0:
            M.poe("rua_curva", x, y, 0, 180)
        else:
            M.poe("rua_curva", q["u"], q["v"], 0, -q["h"])
        j = i + 4
        for k in range(11):
            q = Q[j + k]
            lugar = k in (4, 5)
            chao("rua_entrada_d" if lugar else ["rua_reta_a", "rua_reta_c", "rua_reta_b", "rua_reta_a", "", "", "rua_reta_c", "rua_reta_a", "rua_cruz" if False else "rua_reta_b", "rua_reta_c", "rua_reta_a"][k], q)
            quadra(q["u"], q["v"], 0, -1, combos[(k * 3 + 2 + lado) % 8])
            if not lugar:
                quadra(q["u"], q["v"], 0, 1, combos[(k * 5 + 4 + lado) % 8])
            enfeita(q["u"], q["v"], 0, lados=(-1,) if lugar else (-1, 1))
            if not lugar and k % 2 == 0:
                carro(q["u"], q["v"], 0, r.choice([-1, 1]), r.uniform(20, 80), r.choice([0, 0, 12, -10]))
        v0 = Q[j + 4]["v"]
        M.poe("posto" if lado < 0 else "mercado", Q[j]["u"] + FRENTE, v0 + 100, 0, 90, "posto" if lado < 0 else "mercado")
        M.poe("placa_verde_posto" if lado < 0 else "placa_verde_mercado", Q[j]["u"] + 33.2, v0 - 180, .5, 180)
        M.poe("placa_perigo_vento", Q[j]["u"] + 33.2, v0 - 60, .5, 180)
        # obstáculos que pedem direção (folga de 20+ de cada lado passável)
        M.poe("arvore_caida", Q[j]["u"] - 17, Q[j + 1]["v"] + 60, .06, 6 * lado)
        M.poe("caminhao", Q[j]["u"] + 15, Q[j + 7]["v"] + 40, .06, 24)
        M.poe("cone", Q[j]["u"] + 6, Q[j + 7]["v"] + 18, .06, 0), M.poe("cone", Q[j]["u"] + 11, Q[j + 7]["v"] + 12, .06, 0)
        M.poe("poste_caido", Q[j]["u"] - 34, Q[j + 9]["v"] + 40, .06, -84)
        # ponto de resgate depois da parada
        M.poe("ponto_onibus", Q[j]["u"] + 34.4, Q[j + 10]["v"] + 40, .5, 90), M.poe("sinal_resgate", Q[j]["u"] + 34, Q[j + 10]["v"] + 60, .5, 90, "resgate" + ("A" if lado < 0 else "B"))
        M.poe("placa_ponto", Q[j]["u"] + 31, Q[j + 10]["v"] + 26, .5, 180)
        q = Q[j + 11]              # curva para dentro
        x, y = Q[j + 12]["u"], Q[j + 12]["v"]
        if lado < 0:
            M.poe("rua_curva", q["u"], q["v"], 0, 0)
        else:
            M.poe("rua_curva", x, y, 0, 180 - Q[j + 12]["h"])
        for k in range(3):
            q = Q[j + 12 + k]
            chao(["rua_reta_b", "rua_reta_a", "rua_reta_c"][k], q)
            quadra(q["u"], q["v"], q["h"], lado, combos[(k + 4 + lado) % 8])
            if k < 2:
                quadra(q["u"], q["v"], q["h"], -lado, combos[(k + 1 - lado) % 8])
            enfeita(q["u"], q["v"], q["h"], lados=(lado, -lado) if k < 2 else (lado,))
        for s_ in range(3, 8):     # quilômetros de cada rota
            t = s_ * KM
            q = [q for q in Q if q["s"] <= t][-1]
            if q["t"] in ("reta", "diag", "diag2"):
                a, b = gira(32.6, t - q["s"], -q["h"])
                M.poe(f"placa_km{s_}", q["u"] + a, q["v"] + b, .5, 180 - q["h"])
    # ---------------------------------------------------------------- junção e reta final
    q = [q for q in A if q["t"] == "tronco2"]
    v0 = q[0]["v"]
    M.poe("rua_juncao", 0, v0, 0, 180)
    M.poe("ipe", 0, v0 - 164, 0, 0), M.poe("arvore_a", 0, v0 - 204, 0, 0), M.poe("moita_b", 4, v0 - 150, 0, 0)
    for k, t in enumerate(q):
        chao(["rua_reta_b", "rua_reta_a", "rua_cruz", "rua_reta_c", "rua_reta_a", "rua_reta_b", "rua_reta_a", "rua_reta_c", "rua_reta_a"][k], t)
        if k == 2:
            for l in (-1, 1):
                quadra(0, t["v"], 0, l, [30]), quadra(0, t["v"] + 70, 0, l, [30])
                M.poe("entulho_b", l * 104, t["v"] + 50, .06, 90), M.poe("cavalete", l * 84, t["v"] + 44, .06, 90), M.poe("cavalete", l * 84, t["v"] + 56, .06, 90)
            M.poe("semaforo", -36, t["v"] + 30, .5, 180), M.poe("semaforo", 36, t["v"] + 70, .5, 0)
        elif k < 8:
            quadra(0, t["v"], 0, -1, combos[(k * 3 + 5) % 8]), quadra(0, t["v"], 0, 1, combos[(k * 7 + 3) % 8])
        enfeita(0, t["v"], 0)
    M.poe("sinal_resgate", 34, v0 + 150, .5, 90, "resgateC"), M.poe("placa_ponto", 31, v0 + 130, .5, 180)
    M.poe("placa_verde_provisorio", 33.2, v0 + 330, .5, 180), M.poe("placa_perigo_tornado", 33.2, v0 + 60, .5, 180)
    M.poe("arvore_caida", 17, v0 + 420, .06, 176), M.poe("caminhao", -16, v0 + 610, .06, -160)
    M.poe("carro_sedan", 12, v0 + 640, .06, 35), M.poe("carro_perua", -22, v0 + 480, .06, 170)
    for k, s_ in ((v0 + 400 * 8 - q[0]["s"], 8), (v0 + 3600 - q[0]["s"], 9), (v0 + 3990 - q[0]["s"], 10)):
        M.poe(f"placa_km{s_}", 32.6, k, .5, 180)
    M.poe("abrigo", 0, A[-1]["v"], 0, 0, "abrigo")
    for l in M.lotes:         # atrás de um ponto de ônibus só prédio de fachada lisa
        for q in M.P:
            if q["k"] == "ponto_onibus":
                a, b = gira(q["u"] - l["u"], q["v"] - l["v"], -l["g"])
                if abs(a) < l["w"] / 2 + 9 and 0 < b < 12:
                    l["t"] = "liso"
    # ---------------------------------------------------------------- morros do fundo
    for k in range(-1, 13):
        v = 160 + 330 * k
        for l in (-1, 1):
            u = 470 if v < 700 or v > 3100 else 690 if l > 0 and 1500 < v < 2300 else 560
            if v > 3560:
                u += 120
            M.poe("morro_a" if (k + (l > 0)) % 2 else "morro_b", l * u, v, -.4, 90 * l + 0)
    return M, A, B


def le_kit():
    k = json.load(open(os.path.join(RAIZ, "assets/modelos/kit.json")))
    r = {}
    for ch, d in k.items():
        for q in d.get("pts", []):
            x, y, z = q["p"]       # Roblox -> peça: (x, z, -y)
            r.setdefault(ch, {}).setdefault(q["n"], []).append((x, -z, y, q["g"]))
    return r


def lua(M, A, B):
    """MapaDados.luau: coordenadas do Roblox (x = frente, z = direita), giro em graus já do Roblox."""
    n = lambda v: ("%.2f" % v).rstrip("0").rstrip(".") if v % 1 else str(int(v))
    pos = lambda q: f"{n(q['v'])}, {n(q['z'])}, {n(q['u'])}, {n((q['g'] - 90 + 180) % 360 - 180)}"
    chaves = sorted({q["k"] for q in M.P})
    ix = {k: i + 1 for i, k in enumerate(chaves)}
    T = {}
    for q in M.P:
        T.setdefault(math.floor(q["v"] / 100), ([], []))[0].append(f"{{{ix[q['k']]}, {pos(q)}" + (f', "{q["m"]}"' if q["m"] else "") + "}")
    for q in M.lotes:
        T.setdefault(math.floor(q["v"] / 100), ([], []))[1].append(f"{{{q['w']}, {n(q['v'])}, 0.5, {n(q['u'])}, {n((q['g'] - 90 + 180) % 360 - 180)}{', 1' if q['t'] == 'liso' else ''}}}")
    o = ["-- GERADO por tools/mapa/regiao1.py. NÃO EDITAR. Story: LASTBUS-CIDADE",
         "-- trechos[n] = { p = peças { chave, x, y, z, giro, marca }, l = lotes { largura, x, y, z, giro, 1 = só prédio sem toldo } } com x de 100*n a 100*(n+1); rotas = { s, x, z, rumo }",
         "local M = {}", f"M.KM = {n(KM)}", f"M.MEIA_PISTA = {n(MEIA)}", f"M.FIM = {n(round(A[-1]['s'] + 60, 2))}",
         "M.CHAVES = { " + ", ".join(f'"{k}"' for k in chaves) + " }",
         "M.LOTES = { " + ", ".join(f"[{w}] = {{ " + ", ".join(f'"{k}"' for k in L) + " }" for w, L in LOTES.items()) + " }",
         "M.LISOS = { " + ", ".join(f"[{w}] = {{ " + ", ".join(f'"{k}"' for k in L if k not in TOLDO) + " }" for w, L in LOTES.items()) + " }", "M.trechos = {"]
    for t in sorted(T):
        o.append(f"\t[{t}] = {{ p = {{ {', '.join(T[t][0])} }}, l = {{ {', '.join(T[t][1])} }} }},")
    o += ["}", "M.pontos = {"]
    for q in sorted(M.pontos, key=lambda q: q["n"]):
        o.append(f"\t{{ \"{q['n']}\", {pos(q)} }},")
    o += ["}", "M.rotas = {"]
    for nome, Q in (("A", A), ("B", B)):
        o.append(f"\t{nome} = {{ " + ", ".join(f"{{{n(round(s_, 2))}, {n(round(v, 2))}, {n(round(u, 2))}, {n(round(h, 2))}}}" for s_, u, v, h in pontos_da_rota(Q)) + " },")
    return "\n".join(o + ["}", "return M"]) + "\n"


if __name__ == "__main__":
    M, A, B = monta(le_kit())
    arq = os.path.join(RAIZ, "src/ReplicatedStorage/Shared/MapaDados.luau")
    open(arq, "w").write(lua(M, A, B))
    print(len(M.P), "peças,", len(M.lotes), "lotes,", len(M.pontos), "pontos; fim da rota em s =", round(A[-1]["s"], 1), "v =", round(A[-1]["v"], 1), "|", os.path.getsize(arq) // 1024, "KB")
