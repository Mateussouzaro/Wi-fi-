"""base.py — o que toda região usa: medidas, móveis de cada lugar, a classe Mapa e a Trilha (eixo da estrada).
Planta: u = lateral (direita +), v = frente, giro em graus (anti-horário visto de cima). No Roblox: X = v, Z = u, yaw = giro - 90.
Cada região (regiaoN.py) tem monta(kit, s0, v0) -> (Mapa, trilha A, trilha B); gerar.py encadeia todas. Story: LASTBUS-CIDADE"""
import json
import math
import os
import random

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
    "fazenda": {"Poco": "poco", "Catavento": "catavento", "Tambor": "tambor_a", "Diesel": "tanque_diesel", "Galinheiro": "galinheiro", "Espantalho": "espantalho", "Bebedouro": "bebedouro_gado", "Boi": ["boi_a", "boi_b"],
                "Feno": "fardo_feno", "Carroca": "carroca", "Trator": "trator", "Carreta": "carreta_rural", "Sacaria": "sacaria_a", "Sacaria2": "sacaria_b", "Ferramentas": "tulha_ferramentas", "Bancada": "bancada_oficina",
                "EstantePecas": "estante_pecas", "Pilha": "fardo_pilha", "Latoes": "latoes", "Arvore": "arvore_a", "Arvore2": "ipe", "Entulho": "entulho_a", "Porteira": "porteira", "Sofa": "sofa_velho", "Mesa": "mesa_roca",
                "Fogao": "fogao_lenha", "Filtro": "filtro_barro", "Geladeira": "geladeira_casa", "Armario": "guarda_louca", "Comoda": "comoda_radio", "Cadeira": "cadeira_balanco", "Cama": "cama_simples", "GuardaRoupa": "guarda_roupa", "Rede": "rede_varanda", "Caixas": "pallet_caixas"},
    "cooperativa": {"Torre": "torre_agua", "Diesel": "bomba_diesel", "Balanca": "guarita_balanca", "Caminhao": "caminhao", "Carreta": "carreta_rural", "Empilhadeira": "empilhadeira", "Sacaria": "sacaria_a", "Sacaria2": "sacaria_b",
                    "SacariaLoja": "sacaria_a", "Milho": "monte_milho", "Pallet": "pallet_caixas", "Compressor": "compressor", "Extintor": "extintor", "Tambor": "tambor_a", "Tambor2": "tambor_b", "Prateleira": "prateleira_agro",
                    "GondolaC": "gondola_c", "Geladeira": "geladeira", "MesaEsc": "mesa_escritorio", "Arquivo": "arquivo_aco", "Radio": "comoda_radio", "Maca": "banco_rodov", "Estante": "estante_estoque", "Filtro": "filtro_barro",
                    "Pneus": "pilha_pneus", "Entulho": "entulho_b", "Arvore": "arvore_b", "Cadeira": "cadeira_balanco"},
    "galinheiro": {"Ave": ["galinha_a", "galinha_b"]},
    "abrigo": {"Maca": "banco_rodov", "Caixas": "pallet_caixas", "Mesa": "mesa_bar", "Gerador": "gerador", "Banco": "banco_rodov"},
    "tunel10": {"Maca": "banco_rodov", "Caixas": "pallet_caixas", "Mesa": "mesa_bar", "Gerador": "gerador", "Banco": "banco_rodov", "Bancada": "bancada_oficina", "Pneus": "pilha_pneus"},
    "refugio": {"Maca": "banco_rodov", "Caixas": "pallet_caixas", "Mesa": "mesa_bar", "Gerador": "gerador", "Banco": "banco_rodov"},
}


def gira(x, y, g):
    c, s = math.cos(math.radians(g)), math.sin(math.radians(g))
    return x * c - y * s, x * s + y * c


class Mapa:
    def __init__(s, pontos):
        s.P, s.lotes, s.pontos, s.kit = [], [], [], pontos
        s.r = random.Random(100)
        s.so = ""             # "curta"/"longa": o que se põe agora só existe nesse destino

    def poe(s, chave, u, v, z=0.0, giro=0.0, marca="", moveis=None):
        i = len(s.P)
        s.P.append(dict(k=chave, u=round(u, 3), v=round(v, 3), z=round(z, 3), g=round((giro + 180) % 360 - 180, 3), m=marca, so=s.so))
        for n, L in s.kit.get(chave, {}).items():
            for k, (x, y, zz, g) in enumerate(L):
                a, b = gira(x, y, giro)
                w = (u + a, v + b, z + zz, giro + g)
                base = n.rstrip("0123456789")
                q = MOVEIS.get(chave, {}).get(n) or MOVEIS.get(chave, {}).get(base)
                if q:
                    s.poe(q if isinstance(q, str) else q[k % len(q)], *w, marca=f"{chave}.{n}{k + 1}")
                else:
                    s.pontos.append(dict(n=f"{chave}.{n}{k + 1}", u=round(w[0], 3), v=round(w[1], 3), z=round(w[2], 3), g=round((w[3] + 180) % 360 - 180, 3), so=s.so))
        return i


class Trilha(list):
    """Pedaços do eixo de um dos braços: dict t (tipo), u, v, h (rumo), L, s, c (sentido do arco)."""
    def __init__(s, s0=0.0, v0=0.0, u0=0.0, h0=0.0):
        super().__init__()
        s.u, s.v, s.h, s.s = u0, v0, h0, s0

    def poe(s, tipo, L):
        s.append(dict(t=tipo, u=s.u, v=s.v, h=s.h, L=L, s=s.s))
        s.u, s.v, s.s = s.u + L * math.sin(math.radians(s.h)), s.v + L * math.cos(math.radians(s.h)), s.s + L

    def reto(s, n, tipo="reta"):
        for _ in range(n):
            s.poe(tipo, 100.0)

    def curto(s):
        s.poe("curto", 40.0)

    def arco(s, sent):
        s.append(dict(t="arco", u=s.u, v=s.v, h=s.h, L=ARCO, s=s.s, c=sent))
        a = math.radians(s.h)
        x, y = sent * R * (1 - math.cos(math.radians(ANG))), R * math.sin(math.radians(ANG))
        s.u, s.v = s.u + x * math.cos(a) + y * math.sin(a), s.v - x * math.sin(a) + y * math.cos(a)
        s.h, s.s = s.h + sent * ANG, s.s + ARCO

    def forquilha(s, lado, diag=3, meio=11):
        """Sai do tronco para o lado -1 ou +1, anda `meio` trechos em paralelo e volta ao eixo."""
        s.arco(lado), s.curto(), s.reto(diag, "diag"), s.arco(-lado), s.reto(meio), s.arco(-lado), s.reto(diag, "diag2"), s.curto(), s.arco(lado)


def pontos_da_rota(L, passo=20.0):
    P = []
    for q in L:
        n = max(1, round(q["L"] / passo)) if q["t"] == "arco" else 1   # reta: só as pontas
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


def le_kit():
    k = json.load(open(os.path.join(RAIZ, "assets/modelos/kit.json")))
    r = {}
    for ch, d in k.items():
        for q in d.get("pts", []):
            x, y, z = q["p"]       # Roblox -> peça: (x, z, -y)
            r.setdefault(ch, {}).setdefault(q["n"], []).append((x, -z, y, q["g"]))
    return r
