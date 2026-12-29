"""regiao2.py — região 2 (km 10 a 25), Vale do Sossego: estrada de roça com curvas, plantações, pasto, sítios, a fazenda (rota A) e a cooperativa (rota B).
Rode tools/mapa/gerar.py para gravar o mapa. Story: LASTBUS-ROCA"""
from base import *

CERCA = 40.0                   # onde os lotes começam (a cerca da peça `beira` fica em 39,5)
FIO = 35.0                     # postes de luz, sempre à esquerda de quem vai
RUA = ["rur_reta_a", "rur_reta_b", "rur_reta_c", "rur_reta_b"]


def rota(lado, s0=0.0, v0=0.0):
    """Eixo da rota pelo lado -1 (fazenda) ou +1 (cooperativa): dois esses antes da bifurcação e dois depois."""
    T = Trilha(s0, v0)
    T.reto(1, "tronco"), T.arco(1), T.reto(2, "esse"), T.arco(-1), T.reto(2, "tronco"), T.arco(-1), T.reto(2, "esse"), T.arco(1), T.reto(4, "tronco")
    T.forquilha(lado)
    T.reto(5, "tronco2"), T.arco(-1), T.reto(2, "esse2"), T.arco(1), T.reto(3, "tronco2"), T.arco(1), T.reto(2, "esse2"), T.arco(-1), T.reto(3, "tronco2")
    T.poe("fim", 236.0)
    return T


def fins(A):
    """enquanto a região 3 não existe, a viagem longa acaba no refúgio daqui."""
    return {"longa": A[-1]["s"] + 60}


def monta(kit_pontos, s0=0.0, v0=0.0):
    M = Mapa(kit_pontos)
    M.r = r = random.Random(210)
    M.chao = ("capim", "CFC9A0", 0)
    M.ALTURA_LOTE = 0
    M.LOTES = {50: ["campo_cana", "campo_milho", "campo_girassol", "pasto_a", "pasto_b", "campo_milho", "campo_cana"], 30: ["casa_sitio30", "venda30", "casa_sitio30"]}
    A, B = rota(-1, s0, v0), rota(1, s0, v0)
    loc = lambda q, x, y: tuple(a + b for a, b in zip((q["u"], q["v"]), gira(x, y, -q["h"])))
    bloco = [0]

    def lote(q, lado, y, chave="", w=50, afasta=0.0, b=None):
        """Lote de 50 com a frente na cerca. chave = peça certa; sem ela, o sorteio da partida escolhe uma lavoura para o bloco inteiro b."""
        u, v = loc(q, lado * (CERCA + afasta), y)
        g = -q["h"] + (90 if lado > 0 else -90)
        if chave:
            M.poe(chave, u, v, 0, g)
        else:
            M.lotes.append(dict(w=w, u=round(u, 3), v=round(v, 3), g=round((g + 180) % 360 - 180, 3), t="", b=b or 0))

    def campo(q, lado, chaves=("", ""), fundo=None):
        """Os dois lotes de um lado de um trecho reto. '' = a lavoura sorteada do bloco atual; None = nada. fundo = o que vai na segunda fileira."""
        for k, ch in enumerate(chaves):
            if ch is not None:
                lote(q, lado, 25 + 50 * k, ch, b=bloco[0] * 2 + (lado > 0))
        if fundo:
            lote(q, lado, 50, fundo, afasta=66)

    def beira(q, lados=(-1, 1), porteira=0):
        for lado in lados:
            for y in (25, 75):
                u, v = loc(q, lado * 28.5, y)
                M.poe("beira_porteira" if porteira == lado and y == 75 else "beira_" + r.choice("abc"), u, v, 0, -q["h"] + (90 if lado > 0 else -90))

    def luz(q):
        """Poste no começo do trecho e o fio até o próximo (reta 100 ou 40; curva para a direita 132, para a esquerda 96)."""
        u, v = loc(q, -FIO, 0)
        M.poe("poste_rural", u, v, 0, -q["h"])
        if q["t"] == "arco":
            M.poe("fio_rural132" if q["c"] > 0 else "fio_rural96", u, v, 0, -q["h"] - 15 * q["c"])
        elif q["L"] in (40, 100):
            M.poe(f"fio_rural{q['L']:.0f}", u, v, 0, -q["h"])

    def sujeira(q, quanto=1.0):
        """O que o vento largou no asfalto: galho, poça, palha. Nada disso segura o ônibus."""
        for _ in range(3):
            if r.random() < .5 * quanto:
                M.poe("poca_" + r.choice("abcd"), *loc(q, r.uniform(-22, 22), r.uniform(8, q["L"] - 8)), .13, r.uniform(0, 360))
        if r.random() < .45 * quanto:
            M.poe("galhos", *loc(q, r.choice([-1, 1]) * r.uniform(8, 24), r.uniform(10, q["L"] - 10)), .12, r.uniform(0, 360))

    def reta(q, k, rua=None):
        M.poe(rua or RUA[k % 4], q["u"], q["v"], 0, -q["h"])
        sujeira(q)

    def curva(q, proximo):
        """A peça de curva dobra para a direita; para a esquerda ela entra de trás para a frente."""
        if q["c"] > 0:
            M.poe("rur_curva", q["u"], q["v"], 0, -q["h"]), M.poe("rur_curva_beira", q["u"], q["v"], 0, -q["h"])
        else:
            M.poe("rur_curva", proximo["u"], proximo["v"], 0, 180 - proximo["h"]), M.poe("rur_curva_beira", proximo["u"], proximo["v"], 0, 180 - proximo["h"])

    def boiada(nome, q, y, lado):
        """Onde uma boiada espera no acostamento (do lado da porteira) para atravessar. O servidor sorteia quais aparecem."""
        u, v = loc(q, 0, y)
        M.pontos.append(dict(n=f"{nome}.{'Direita' if lado > 0 else 'Esquerda'}1", u=round(u, 3), v=round(v, 3), z=0, g=round(-q["h"], 3), so=""))

    def placa(chave, q, y, lado=1, x=32.8):
        M.poe(chave, *loc(q, lado * x, y), 0, 180 - q["h"])

    # ---------------------------------------------------------------- tronco: da boca do túnel até a bifurcação
    n = next(k for k, q in enumerate(A) if q["s"] > s0 + 1500 and q["t"] == "arco")      # primeiro arco da forquilha
    enfeite = [  # por trecho reto do tronco: (esquerda, fundo esquerdo, direita, fundo direito)
        (("eucaliptal50", "eucaliptal50"), None, ("eucaliptal50", "eucaliptal50"), None),
        (("", "casa_sitio30"), "eucalipto_fila", ("pasto_a", "acude50"), None),
        (("", "outdoor3"), None, ("", ""), "eucalipto_fila"),
        (("capela50", "casa_sitio30"), None, ("venda30", "casa_sitio30"), None),                # a vilinha da capela
        (("", ""), "eucaliptal50", ("", ""), None),
        (("pasto_b", "acude50"), None, ("", "campo_girassol"), "eucalipto_fila"),
        (("campo_girassol", "campo_girassol"), None, ("pasto_a", "eucaliptal50"), None),
        (("", ""), "eucalipto_fila", ("", ""), None),
        ((None, None), None, (None, None), None),                                           # pontilhão do Córrego do Sapo
        (("casa_sitio30", "pasto_a"), None, ("banca_beira", ""), "eucaliptal50"),
        (("", ""), None, ("", ""), "eucalipto_fila"),
    ]
    k = -1
    for i, q in enumerate(A[:n]):
        if i:                                                # na boca do túnel ainda não há poste
            luz(q)
        if q["t"] == "arco":
            curva(q, A[i + 1])
            bloco[0] += 1
            continue
        k += 1
        ponte = k == 8
        reta(q, k, "rur_ponte" if ponte else None)
        e = enfeite[k]
        campo(q, -1, e[0], e[1]), campo(q, 1, e[2], e[3])
        if not ponte:
            beira(q, porteira=1 if k in (2, 7) else -1 if k == 5 else 0)
    T = [q for q in A[:n] if q["t"] != "arco"]
    for y, u, g in ((22, 52, 30), (64, 60, -20), (40, 78, 70), (18, -54, 10), (70, -62, 50), (46, -80, -30)):    # margem do córrego
        M.poe(r.choice(["arvore_a", "moita_a", "arvore_b", "moita_b", "capim_alto"]), *loc(T[8], u, y), 0, g)
    placa("placa_verde_abrigo_90", T[0], 78), placa("placa_perigo_curva", T[0], 96, -1), placa("placa_perigo_poeira", T[3], 30), placa("placa_perigo_curva", T[4], 84)
    placa("placa_perigo_boi", T[2], 20), placa("placa_perigo_ponte", T[7], 30), placa("placa_perigo_tornado", T[9], 60)
    placa("placa_verde_fazenda", T[10], 30, -1), placa("placa_verde_cooperativa", T[10], 30)
    M.poe("carreta_rural", *loc(T[4], 14, 46), .06, -T[4]["h"] + 28), M.poe("fardo_feno", *loc(T[4], 4, 22), .1, 40), M.poe("fardo_feno", *loc(T[4], 9, 72), .1, -65)   # a carretinha que perdeu a carga
    M.poe("trator", *loc(T[7], -15, 60), .06, -T[7]["h"] + 24)
    boiada("boiada1", T[5], 66, -1)
    # linha de alta-tensão que atravessa o vale
    q = T[3]
    u, v = loc(q, 0, 62)
    for m in (-1, 0, 1, 2):
        M.poe("torre_alta", u - 120 + 240 * m, v, 0, 90)
    for m in (-1, 0, 1):
        M.poe("cabo_alta", u - 120 + 240 * m, v, 0, -90)
    # ---------------------------------------------------------------- bifurcação e as duas rotas
    q = A[n]
    M.poe("rur_fork", 0, q["v"]), M.poe("rur_trevo_beira", 0, q["v"])
    placa("placa_perigo_curva", A[n - 1], 96, 1)
    M.poe("ipe", 0, q["v"] + 176, 0, 0), M.poe("arvore_a", 2, q["v"] + 212, 0, 40)
    luz(A[n]), luz(A[n + 1])                                  # a linha segue pelo braço da fazenda; a do outro começa sozinha
    for y in range(330, 1700, 66):                           # quebra-vento no meio do vale, entre as duas estradas
        M.poe("eucalipto_fila", 10 * math.sin(y * .011), A[n]["v"] + y, 0, 90)
    for lado, Q in ((-1, A), (1, B)):
        i = n + 2
        bloco[0] += 1
        for k in range(3):                                   # diagonal de ida
            q = Q[i + k]
            reta(q, k), beira(q, porteira=lado if k == 1 else 0), luz(q)
            campo(q, lado, ("", "") if k != 1 else ("pasto_a", "campo_girassol") if lado < 0 else ("", "eucaliptal50"), "eucalipto_fila" if k == 2 else None)
            if k:
                campo(q, -lado, ("", ""))
        curva(Q[i + 3], Q[i + 4]), luz(Q[i + 3])
        j = i + 4
        bloco[0] += 1
        esq = [("", ""), ("pasto_b", "capela50") if lado > 0 else ("casa_sitio30", ""), ("", ""), ("eucaliptal50", "eucaliptal50"), ("", ""), ("", ""), ("acude50", "pasto_a"), ("", ""), ("", ""), ("campo_girassol", "campo_girassol"), ("", "")]
        dire = [("", ""), ("", ""), ("campo_girassol", "outdoor4"), ("pasto_a", "eucaliptal50"), None, None, ("eucaliptal50", "pasto_b"), ("", ""), ("", ""), ("pasto_a", None), ("", "")]
        for k in range(11):
            q = Q[j + k]
            lugar = k in (4, 5)
            reta(q, k + 1, "rur_entrada_d" if lugar else None), beira(q, (-1,) if lugar else (-1, 1), porteira=-1 if k == 2 else 1 if k == 8 else 0), luz(q)
            campo(q, -1, esq[k], "eucalipto_fila" if k in (1, 7) else None)
            if dire[k]:
                campo(q, 1, dire[k])
            if k in (3, 6, 8):
                bloco[0] += 1
        v0_ = Q[j + 4]["v"]
        lugar = "fazenda" if lado < 0 else "cooperativa"
        M.poe(lugar, Q[j]["u"] + CERCA, v0_ + 100, 0, 90, lugar)
        for y in (25, 75, 125, 175):                         # o que se vê atrás do lugar
            lote(Q[j + 4], 1, y, ("pasto_a", "eucaliptal50", "campo_milho", "pasto_b")[int(y // 50) % 4], afasta=104)
        placa("placa_verde_" + lugar, Q[j + 2], 40), placa("placa_perigo_vento", Q[j + 3], 60)
        # obstáculos que pedem direção
        M.poe("arvore_caida", *loc(Q[j + 1], -17, 60), .06, 6 * lado)
        M.poe("trator" if lado > 0 else "carroca", *loc(Q[j + 7], 15, 44), .06, 30), M.poe("fardo_feno", *loc(Q[j + 7], 6, 24), .1, 15 * lado)
        M.poe("cavalete", *loc(Q[j + 7], 14, 10), .06, 12)
        boiada("boiada2" + ("A" if lado < 0 else "B"), Q[j + 8], 62, 1)
        # ponto de resgate depois da parada
        q = Q[j + 9]
        M.poe("ponto_onibus", *loc(q, 35.4, 75), 0, 90), M.poe("sinal_resgate", *loc(q, 35, 95), 0, 90, "resgate2" + ("A" if lado < 0 else "B")), placa("placa_ponto", q, 58, x=31.4)
        curva(Q[j + 11], Q[j + 12]), luz(Q[j + 11])
        bloco[0] += 1
        for k in range(3):                                   # diagonal de volta
            q = Q[j + 12 + k]
            reta(q, k + 2), beira(q), luz(q)
            campo(q, lado, ("", "") if k != 1 else ("", "campo_deitado"))
            if k < 2:
                campo(q, -lado, ("", ""))
        if lado < 0:
            luz(Q[j + 15]), luz(Q[j + 16])
        else:
            M.poe("poste_rural", *loc(Q[j + 15], -FIO, 0), 0, -Q[j + 15]["h"])
    # ---------------------------------------------------------------- junção e reta até o refúgio
    m = next(k for k, q in enumerate(A) if q["t"] == "tronco2")
    v1 = A[m]["v"]
    M.poe("rur_juncao", 0, v1, 0, 180), M.poe("rur_trevo_beira", 0, v1, 0, 180)
    M.poe("ipe", 0, v1 - 178, 0, 0), M.poe("arvore_b", 3, v1 - 214, 0, 0)
    enfeite = [
        (("", ""), "eucalipto_fila", ("casa_sitio30", ""), None), (("pasto_a", ""), None, ("eucaliptal50", "eucaliptal50"), None), (("", ""), None, ("", ""), "eucalipto_fila"),
        (("campo_girassol", "campo_deitado"), None, ("pasto_b", "acude50"), None), (("", ""), None, ("campo_deitado", ""), None),
        (("", ""), None, ("", ""), None), (("eucaliptal50", "pasto_b"), None, ("", ""), None),
        (("", ""), "eucalipto_fila", ("campo_deitado", "campo_deitado"), None), (("pasto_a", "pasto_a"), None, ("", ""), "eucalipto_fila"), (("", ""), None, ("", "outdoor4"), None),
        (("casa_sitio30", ""), None, ("pasto_b", "venda30"), None), (("campo_deitado", "campo_deitado"), None, ("", ""), None),
        (("", ""), "eucaliptal50", ("", "acude50"), None), (("pasto_b", ""), None, ("campo_girassol", "campo_girassol"), "eucalipto_fila"), (("eucaliptal50", "eucaliptal50"), None, ("eucaliptal50", "eucaliptal50"), None),
    ]
    k = -1
    F = []
    for i in range(m, len(A) - 1):
        q = A[i]
        luz(q)
        if q["t"] == "arco":
            curva(q, A[i + 1])
            bloco[0] += 1
            continue
        k += 1
        F.append(q)
        reta(q, k + 1)
        e = enfeite[k]
        campo(q, -1, e[0], e[1]), campo(q, 1, e[2], e[3])
        beira(q, porteira=1 if k in (4, 9) else -1 if k in (2, 11) else 0)
    boiada("boiada3", F[4], 40, 1)
    q = F[1]
    M.poe("sinal_resgate", *loc(q, 35, 60), 0, 90 - q["h"], "resgate2C"), placa("placa_ponto", q, 36, x=31.4)
    placa("placa_verde_abrigo_80", F[0], 60), placa("placa_perigo_tornado", F[2], 40), placa("placa_perigo_curva", F[4], 80), placa("placa_perigo_trator", F[7], 30), placa("placa_verde_refugio", F[12], 40)
    M.poe("arvore_caida", *loc(F[3], 17, 40), .06, 176), M.poe("caminhao", *loc(F[8], -16, 50), .06, -F[8]["h"] - 158)
    M.poe("carreta_rural", *loc(F[12], 16, 70), .06, 38), M.poe("fardo_feno", *loc(F[12], 5, 48), .1, 20), M.poe("carro_picape", *loc(F[13], -20, 40), .06, 172)
    # ---------------------------------------------------------------- quilômetros
    for km in range(11, 26):
        t = km * KM
        for lado, Q in ((-1, A), (1, B)):
            q = [q for q in Q if q["s"] <= t][-1]
            comum = q["t"] in ("tronco", "esse", "tronco2", "esse2")
            if q["L"] == 100 and (lado < 0 or not comum):
                placa(f"placa_km{km}", q, t - q["s"])
    M.poe("poste_rural", *loc(A[-1], -FIO, 0), 0, 0)
    M.so = "longa"
    M.poe("refugio", 0, A[-1]["v"], 0, 0, "refugio")
    M.so = ""
    M.parada = dict(ini=round(A[n + 2 + 4 + 4]["s"] - 70, 1), fim=round(A[n + 2 + 4 + 4]["s"] + 340, 1), s=round(A[n + 2 + 4 + 4]["s"] + 100, 1), A=["fazenda"], B=["cooperativa"])
    # ---------------------------------------------------------------- morros do vale
    k = 0
    while v0 + 200 + 330 * k < A.v + 500:
        v = v0 + 200 + 330 * k
        for l in (-1, 1):
            u = 610 + 90 * math.sin(k * 1.7 + l) + (60 if (k + (l > 0)) % 3 == 0 else 0)
            par = "ab" if k < 3 else "cd"                                       # os últimos morros da cidade; depois, só pasto, café e mata
            M.poe("morro_" + par[(k + (l < 0)) % 2], l * u, v, -.4, 90 * l)
            if k % 2 == (l > 0):
                M.poe("serra", l * 1150, v + 120, -2, 90 * l)
        k += 1
    return M, A, B
