"""edl.py: a linha do tempo do trailer (24 quadros por segundo, 120 batidas por minuto: uma batida = 12 quadros). Usada por monta.py e som.py.
Story: LASTBUS-TRAILER"""
FPS, BAT = 24, 12
# (início, fim, plano ou None = preto, primeiro quadro do plano)
CORTES = [
    (0, 18, "olhar", 22), (18, 36, "fuga", 4), (36, 60, "cartaz", 1), (60, 72, None, 0),
    (72, 144, "estacao", 4), (144, 204, "olhar", 0), (204, 276, "devorador", 0),
    (276, 312, "embarque", 0), (312, 336, "pneu", 0), (336, 384, "volante", 0), (384, 492, "fuga", 0), (492, 564, "vaca", 0),
    (564, 612, "bico", 0), (612, 660, "carga", 4), (660, 768, "resgate", 0), (768, 840, "portao", 0),
    (840, 858, None, 0), (858, 924, "escuro", 0), (924, 936, None, 0), (936, 1068, "cartaz", 0)]
FIM = CORTES[-1][1]
INI = {}
for _a, _b, _p, _q in CORTES[4:]:
    INI.setdefault(_p, _a)
NOME = INI["cartaz"] + 18                                     # a pancada em que o nome aparece
# letreiros de LED: (início, fim, linhas, altura do centro 0..1)
LETREIROS = [
    (0, 18, ["VOCÊ E SEUS", "AMIGOS."], .185), (18, 36, ["UM ÔNIBUS."], .165), (36, 60, ["UM TORNADO."], .165),
    (INI["devorador"] + 30, INI["embarque"], ["ELE ESTÁ", "VINDO."], .20),
    (INI["bico"], INI["carga"], ["ABASTEÇA."], .165), (INI["carga"], INI["resgate"], ["SOBREVIVA."], .165),
    (INI["resgate"] + 12, INI["resgate"] + 58, ["NÃO DEIXE", "NINGUÉM", "PARA TRÁS."], .235)]  # fecha antes de o amigo estender a mão
# falas: (início, fim, texto, é do rádio)
FALAS = [
    (INI["estacao"] + 5, INI["olhar"] - 2, "Atenção, passageiros:\neste é o último ônibus.", True),
    (INI["embarque"] + 2, INI["pneu"] + 10, "CORRE, GENTE!\nCORRE!", False),
    (INI["volante"] + 5, INI["fuga"] - 2, "ACELERA!\nACELERA!", False),
    (INI["vaca"] + 34, INI["bico"] - 2, "Ué… isso foi\numa vaca?", False),
    (INI["escuro"] + 2, INI["escuro"] + 41, "Faltam noventa quilômetros.", True),
    (INI["escuro"] + 46, INI["cartaz"] - 10, "Boa sorte.", True)]
# câmera debaixo de teto: a chuva só aparece depois desta distância
SECO = dict(embarque=1e9, volante=1e9, escuro=1e9, bico=34, carga=34, estacao=30, portao=1e9)
# luz de cada plano na revelação (em pontos de exposição; o normal é .35)
COR = dict(fuga=dict(expo=.70), resgate=dict(expo=.60), devorador=dict(expo=.60), vaca=dict(expo=.45), estacao=dict(expo=.80), cartaz=dict(expo=.50))
