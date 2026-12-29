"""letreiros2.py — segunda folha de placas: quilômetros 11 a 100, placas da estrada, fazenda, cooperativa, venda e o terminal das salas (tudo desenhado aqui, nomes inventados).
Chamado por letreiros.py. Story: LASTBUS-ROCA"""
import math


def desenha(L):
    Arte, gota = L.Arte, L.gota
    verde, losango, K, VD, CR = L.verde, L.losango, L.K, L.VD, L.CR

    # -------------------------------------------------------------- quilômetros
    for k in range(11, 101):
        a = Arte(f"km{k}", 64, 96, VD)
        a.r(3, 3, 61, 93, None, "#F2F5EE", 2, 6)
        a.t(32, 26, "km", 22, "#F2F5EE", "overpass", 800)
        a.t(32, 62, str(k), 46, "#F2F5EE", "overpass", 900, larg=52)
    # -------------------------------------------------------------- placas verdes
    verde("via_fazenda", 320, 128, [("FAZENDA", 30), ("BOM DESCANSO", 34)], "esq")
    verde("via_cooperativa", 320, 128, [("COOPERATIVA", 34), ("GRÃO A GRÃO", 30)], "dir")
    verde("via_abrigo_90", 320, 128, [("VALE DO SOSSEGO", 28), ("ABRIGO  90 km", 38)])
    verde("via_abrigo_80", 320, 128, [("SERRARIA PAU-FERRO  20", 24), ("ABRIGO  80 km", 38)])
    verde("via_refugio", 320, 128, [("ABRIGO DA ESTRADA", 30), ("SIGA EM FRENTE", 26)])
    verde("via_passagem", 320, 128, [("TÚNEL DO MORRO", 32), ("ACENDA O FAROL", 26)])
    verde("rio_sossego", 256, 80, [("CÓRREGO DO SAPO", 26)])
    # -------------------------------------------------------------- losangos
    losango("perigo_boi", lambda a: [a.e(60, 60, 27, 14, K), a.p([(36, 50), (50, 40), (62, 48)], K), a.e(92, 56, 10, 9, K), a.l([(96, 48), (106, 40)], K, 3), a.l([(88, 48), (84, 38)], K, 3),
                                     *[a.l([(x, 68), (x - 1, 90)], K, 6) for x in (42, 51, 72, 81)], a.l([(34, 56), (28, 74)], K, 3)])
    losango("perigo_poeira", lambda a: [*[a.e(x, y, r, r * .8, K) for x, y, r in ((44, 74, 13), (62, 66, 17), (82, 72, 13), (56, 84, 11), (74, 84, 11))], *[a.l([(34, y), (94, y)], "#F2B705", 3) for y in (70, 79)], a.l([(40, 46), (86, 46)], K, 4), a.l([(48, 36), (94, 36)], K, 4)])
    losango("perigo_trator", lambda a: [a.e(50, 80, 14, 14, K), a.e(50, 80, 6, 6, "#F2B705"), a.e(86, 86, 9, 9, K), a.r(48, 58, 92, 74, K), a.r(44, 38, 66, 60, K), a.r(49, 43, 61, 55, "#F2B705"), a.l([(80, 58), (80, 44)], K, 4)])
    losango("perigo_ponte", lambda a: [a.l([(34, 70), (94, 70)], K, 7), a.l([(44, 70), (44, 88)], K, 6), a.l([(84, 70), (84, 88)], K, 6), a.d.arc((46 * 2, 60 * 2, 82 * 2, 96 * 2), 180, 360, fill=K, width=10), a.l([(34, 58), (94, 58)], K, 3), *[a.l([(x, 58), (x, 70)], K, 3) for x in (38, 52, 66, 80, 92)]])
    # -------------------------------------------------------------- fazenda
    a = Arte("fazenda", 1024, 170, "#6B4527")
    for k in range(5):                                       # tábuas
        a.r(0, k * 34, 1024, k * 34 + 33, ("#7A5230", "#6E4829", "#845A36", "#70492B", "#7C5432")[k])
        a.l([(0, k * 34 + 33), (1024, k * 34 + 33)], "#3A2414", 2)
    a.t(516, 70, "FAZENDA BOM DESCANSO", 92, "#2A180C", "alfa-slab-one", 400, larg=850)
    a.t(512, 66, "FAZENDA BOM DESCANSO", 92, "#F6E7C1", "alfa-slab-one", 400, larg=850)
    a.t(512, 136, "desde 1952 · leite, queijo e prosa", 34, "#F0C97A", "kalam", 700)
    for s in (-1, 1):                                        # ferradura de cada lado
        cx = 512 + s * 466
        a.d.arc(((cx - 30) * 2, 40 * 2, (cx + 30) * 2, 118 * 2), 130, 50, fill="#D7D2C4", width=24)
    a = Arte("fazenda_leite", 256, 128, "#EFE7D2")
    a.r(4, 4, 252, 124, None, "#2B5DA8", 3, 8)
    a.t(128, 38, "LEITE FRESCO", 34, "#2B5DA8", "alfa-slab-one", 400, larg=230)
    a.t(128, 76, "queijo · doce · ovo caipira", 19, "#3A2A1A", "kalam", 700, larg=230)
    a.t(128, 104, "FECHADO: AS VACAS FUGIRAM", 15, "#B3231B", "overpass", 900, larg=230)
    a = Arte("cuidado_cao", 192, 128, "#E9E4D6")
    a.r(4, 4, 188, 124, None, "#B3231B", 3, 6)
    a.t(96, 32, "CUIDADO", 34, "#B3231B", "overpass", 900)
    a.t(96, 66, "CÃO MANSO", 26, "#22211F", "overpass", 900)
    a.t(96, 98, "morre de saudade", 18, "#22211F", "kalam", 700)
    a = Arte("poco", 192, 64, "#E9E4D6")
    a.t(96, 20, "ÁGUA DO POÇO", 25, "#17557A", "overpass", 900, larg=180)
    a.t(96, 46, "encha o balde", 20, "#22211F", "kalam", 700)
    a = Arte("diesel_tanque", 256, 96, "#C9A227")
    a.r(4, 4, 252, 92, None, "#22211F", 3, 4)
    a.t(128, 34, "ÓLEO DIESEL", 38, "#22211F", "overpass", 900, larg=230)
    a.t(128, 70, "PERIGO · INFLAMÁVEL", 20, "#A3251B", "overpass", 900)
    # -------------------------------------------------------------- cooperativa
    a = Arte("cooperativa", 1024, 150, "#1F6B3E", 1)
    a.r(0, 122, 1024, 150, "#F2B21B")
    a.t(560, 60, "COOPERATIVA GRÃO A GRÃO", 82, "#FFFFFF", "oswald", 700, larg=850)
    a.t(560, 137, "ARMAZENAGEM · INSUMOS · FÉ NO TEMPO BOM", 21, "#17442A", "overpass", 900)
    for k in range(7):                                       # espiga
        for s in (-1, 1):
            a.e(70 + s * 13, 28 + 13 * k, 12, 9, "#F2B21B")
    a.l([(70, 20), (70, 118)], "#C8860F", 4)
    a = Arte("coop_silo", 512, 256, "#C9CDCB")
    a.t(256, 84, "GRÃO A GRÃO", 74, "#1F6B3E", "oswald", 700, larg=480)
    a.t(256, 170, "MILHO · SOJA · SORTE", 34, "#5A6064", "overpass", 900, larg=470)
    a = Arte("balanca", 256, 80, "#22211F")
    a.t(128, 26, "BALANÇA", 30, "#F2B705", "overpass", 900)
    a.t(128, 58, "MÁX 60 t · pare e desligue", 16, "#F4F2EC", "overpass", 800, larg=236)
    a = Arte("escritorio", 192, 64, "#1F6B3E")
    a.t(96, 34, "ESCRITÓRIO", 32, "#FFFFFF", "overpass", 900, larg=176)
    a = Arte("caixa_dagua", 256, 128, "#DDE7EC")
    a.t(128, 40, "ÁGUA DE", 30, "#17557A", "overpass", 900)
    a.t(128, 84, "CAMINHÃO", 40, "#17557A", "overpass", 900, larg=236)
    a = Arte("registro", 192, 64, "#B51E1A")
    a.t(96, 21, "REGISTRO", 28, "#FFFFFF", "overpass", 900)
    a.t(96, 46, "gire p/ abrir", 20, "#FFE3B0", "kalam", 700)
    for n, fundo, cor, t1, t2 in (("saca_milho", "#E9DFC4", "#B3541B", "MILHO", "60 kg"), ("saca_racao", "#DCE4D2", "#2F6F4E", "RAÇÃO", "boi feliz"), ("saca_adubo", "#E4E1DA", "#2B5DA8", "ADUBO", "10-10-10"), ("saca_cafe", "#C9B08A", "#4A2A18", "CAFÉ", "do vale")):
        a = Arte(n, 128, 160, fundo)
        a.e(64, 74, 48, 48, None, cor, 4)
        a.t(64, 70, t1, 34, cor, "alfa-slab-one", 400, larg=86)
        a.t(64, 98, t2, 16, cor, "kalam", 700, larg=70)
        for y in (18, 142):
            a.l([(8, y), (120, y)], cor, 3)
    a = Arte("lousa_preco", 256, 192, "#22302A")
    a.r(4, 4, 252, 188, None, "#7A5230", 6, 4)
    a.t(128, 28, "PREÇO DO DIA", 24, "#F4F2EC", "kalam", 700)
    for k, (t, v) in enumerate((("milho", "72,00"), ("soja", "139,00"), ("chuva", "GRÁTIS"), ("vento", "DEMAIS"))):
        a.t(24, 62 + 32 * k, t, 24, "#F4F2EC", "kalam", 700, "lm")
        a.t(232, 62 + 32 * k, v, 24, "#F6D77A", "kalam", 700, "rm")
    # -------------------------------------------------------------- venda da beira da estrada, capela, sítios, porteiras
    a = Arte("venda", 640, 110, "#C7482B")
    a.r(6, 6, 634, 104, None, "#FFE9B8", 4, 6)
    a.t(320, 46, "VENDA DO SEU TONHO", 58, "#FFE9B8", "alfa-slab-one", 400, larg=600)
    a.t(320, 86, "PÃO DE QUEIJO · RAPADURA · FOFOCA", 20, "#FFD27A", "overpass", 900)
    a = Arte("caldo_cana", 384, 128, "#F0C63C")
    a.t(192, 44, "CALDO DE CANA", 48, "#1F6B3E", "bangers", 400, larg=360)
    a.t(192, 94, "PASTEL · PAMONHA · MILHO VERDE", 22, "#A3251B", "overpass", 900, larg=360)
    a = Arte("capela", 320, 64, "#EFE7D2")
    a.t(160, 34, "CAPELA DO BOM TEMPO", 28, "#2B5DA8", "oswald", 700, larg=300)
    for n, t1, t2 in (("sitio_1", "SÍTIO SOSSEGO", "3 km de prosa"), ("sitio_2", "CHÁCARA DO JOCA", "vende-se galinha"), ("sitio_3", "RANCHO FUNDO", "não buzine: o galo assusta")):
        a = Arte(n, 288, 96, "#7A5230")
        a.r(0, 0, 288, 47, "#845A36")
        a.t(144, 36, t1, 36, "#F6E7C1", "alfa-slab-one", 400, larg=268)
        a.t(144, 74, t2, 21, "#F0C97A", "kalam", 700, larg=268)
    a = Arte("outdoor3", 512, 200, "#7FB3C8")
    a.r(0, 140, 512, 200, "#5E8C3A")
    a.t(256, 48, "O CÉU É O LIMITE", 48, "#FFFFFF", "bangers", 400, contorno="#1E3F5C", esp=2)
    a.t(256, 104, "SEMENTES VENTO SUL", 36, "#1E3F5C", "alfa-slab-one", 400, larg=480)
    a.t(256, 170, "plante hoje · colha no município vizinho", 22, "#F6E7C1", "kalam", 700)
    a = Arte("outdoor4", 512, 200, "#22303A")
    a.t(256, 44, "RÁDIO ESTRADA", 50, "#FFB43A", "bungee", 400, larg=480)
    a.t(256, 96, "98,7 FM", 44, "#FFFFFF", "alfa-slab-one", 400)
    a.t(256, 144, "ouça no volume máximo", 24, "#9FC4D6", "kalam", 700)
    a.t(256, 176, "(o vento está alto)", 20, "#9FC4D6", "kalam", 700)
    # -------------------------------------------------------------- abrigos
    a = Arte("refugio", 1024, 120, "#23485A", 1)
    for k in range(-1, 18):
        a.p([(k * 64, 120), (k * 64 + 32, 120), (k * 64 + 52, 100), (k * 64 + 20, 100)], "#F2B705")
    a.t(512, 36, "ABRIGO DA ESTRADA", 60, "#FFFFFF", "overpass", 900)
    a.t(512, 80, "DEFESA CIVIL · CABE TODO MUNDO, APERTA UM POUQUINHO", 24, "#F2B705", "overpass", 800, larg=960)
    a = Arte("passagem", 1024, 120, "#D7601C", 1)
    for k in range(-1, 18):
        a.p([(k * 64, 120), (k * 64 + 32, 120), (k * 64 + 52, 100), (k * 64 + 20, 100)], "#1E1D1B")
    a.t(512, 34, "ABRIGO DE PASSAGEM", 58, "#FFF4DC", "overpass", 900)
    a.t(512, 80, "DEFESA CIVIL DE BOM SOSSEGO · KM 10 · SAÍDA PARA O VALE", 26, "#2A1206", "overpass", 800, larg=960)
    a = Arte("comporta", 256, 80, "#22211F")
    a.t(128, 26, "COMPORTA", 30, "#F2B705", "overpass", 900)
    a.t(128, 56, "segura o vento por um tempo", 15, "#F4F2EC", "overpass", 800, larg=240)
    terminal(L)


def terminal(L):
    """Placas do terminal rodoviário (o lobby): plataformas, bilheteria, mural da estrada, boletim da TV, cartazes."""
    Arte, losango, K = L.Arte, L.losango, L.K
    VT, CR, AM, VM = "#1F5F66", "#F3EBD6", "#F2B705", "#B3231B"
    # -------------------------------------------------------------- mural: a estrada inteira, do terminal ao abrigo
    a = Arte("mural_rota", 1024, 256, "#E7D3A4")
    for y0, y1, c in ((0, 60, "#7E9AA3"), (60, 96, "#A9B5AE"), (96, 126, "#CDBF95")):
        a.r(0, y0, 1024, y1, c)
    for x, y, r, c in ((120, 40, 70, "#6B7F89"), (220, 26, 90, "#748892"), (360, 34, 60, "#879AA0"), (520, 22, 80, "#8FA2A6"), (700, 30, 70, "#9BABAC"), (880, 24, 80, "#A9B7B3")):
        a.e(x, y, r, r * .32, c)
    a.p([(0, 126), (90, 92), (200, 122), (330, 86), (470, 120), (610, 84), (760, 118), (900, 78), (1024, 104), (1024, 150), (0, 150)], "#8C9A62")
    a.p([(0, 140), (160, 116), (340, 138), (540, 112), (740, 138), (930, 108), (1024, 124), (1024, 256), (0, 256)], "#A9A55C")
    for k in range(16):                                      # sulcos da roça
        a.l([(150 + 9 * k, 150), (120 + 14 * k, 216)], "#8F8A44", 2)
    P = [(0, 206)]
    for k in range(1, 65):                                   # a estrada
        x = 1024 * k / 64
        P.append((x, 200 + 17 * math.sin(x / 82) - x * .035))
    a.l(P, "#3E4144", 25)
    a.l(P, "#55585A", 21)
    for q in range(0, 64, 2):
        a.l(P[q:q + 2], "#F2C94C", 2.4)
    # o Devorador, na ponta de cá
    for k in range(13):
        z = k / 12
        a.e(44 + 9 * math.sin(k * .9), 168 - 150 * z, 7 + 46 * z ** 1.5, 5 + 11 * z, ("#4D575E", "#5E6970")[k % 2])
    # cidade
    for x, h, c in ((112, 46, "#D9B38C"), (132, 62, "#C98F6B"), (156, 38, "#E3D2B0"), (176, 54, "#B7C4B1")):
        a.r(x, 168 - h, x + 19, 168, c, "#4A3F33", 1)
        for i in range(2):
            for j in range(int(h / 14)):
                a.r(x + 3 + 8 * i, 171 - h + 13 * j, x + 8 + 8 * i, 178 - h + 13 * j, "#4C5B61")
    # fazenda, boi
    a.p([(244, 164), (244, 138), (262, 124), (280, 138), (280, 164)], "#A8442E")
    a.r(255, 146, 269, 164, "#F3EBD6")
    a.e(302, 156, 11, 6, "#F3EBD6", "#3A2A1A", 1.4)
    a.e(314, 152, 4.5, 4, "#3A2A1A")
    for x in (295, 299, 306, 310):
        a.l([(x, 160), (x, 168)], "#3A2A1A", 2)
    # mata e serraria
    for x, h in ((352, 40), (368, 54), (386, 46), (404, 60), (424, 42)):
        a.r(x - 2, 158, x + 2, 168, "#5B3E26")
        for j in range(3):
            a.p([(x - 14 + 3 * j, 160 - h * .30 * j), (x + 14 - 3 * j, 160 - h * .30 * j), (x, 160 - h * .30 * j - h * .42)], ("#2F5D3A", "#37694A", "#417755")[j])
    # cidade alagada
    a.e(520, 166, 62, 11, "#4E86A0")
    for x, c in ((484, "#D9B38C"), (512, "#E3D2B0"), (540, "#C98F6B")):
        a.r(x, 142, x + 18, 165, c, "#4A3F33", 1)
        a.p([(x - 3, 143), (x + 21, 143), (x + 9, 130)], "#8E3F2A")
    for k in range(4):
        a.l([(474 + 26 * k, 171), (486 + 26 * k, 169), (496 + 26 * k, 171)], "#CFE3EA", 1.6)
    # viaduto partido
    a.l([(604, 140), (650, 140)], "#8E8A80", 7)
    a.l([(674, 146), (712, 140)], "#8E8A80", 7)
    for x in (612, 640, 684, 706):
        a.r(x - 3, 142, x + 3, 168, "#7A766D")
    a.p([(650, 137), (658, 143), (650, 146)], "#8E8A80")
    # base militar
    a.d.pieslice(((744) * 2, 134 * 2, (796) * 2, 200 * 2), 180, 360, fill="#6E7F5C", outline="#39432F", width=3)
    a.p([(806, 160), (850, 152), (858, 144), (862, 152), (856, 158), (812, 166)], "#9BA5A0")
    a.p([(828, 156), (820, 142), (828, 142), (840, 155)], "#7F8A86")
    # raios
    for x, y in ((884, 92), (906, 78), (928, 96)):
        a.p([(x, y), (x + 9, y), (x + 4, y + 24), (x + 11, y + 24), (x - 5, y + 62), (x, y + 34), (x - 6, y + 34)], "#FFE27A")
    # abrigo
    a.p([(950, 172), (968, 112), (1000, 98), (1024, 108), (1024, 172)], "#6B7A4C")
    a.d.pieslice((968 * 2, 128 * 2, 1012 * 2, 208 * 2), 180, 360, fill="#3E4144", outline="#F2B705", width=6)
    a.r(0, 226, 1024, 256, VT)
    for x, t in ((146, "BOM SOSSEGO"), (276, "VALE DO SOSSEGO"), (392, "PAU-FERRO"), (516, "PORTO RASO"), (658, "SERRA QUEBRADA"), (796, "BASE ARARA"), (902, "CHAPADA DOS RAIOS"), (992, "ABRIGO")):
        a.t(x, 236, t, 11, CR, "overpass", 900)
    for x, t in ((146, "km 0"), (276, "km 10"), (392, "km 25"), (516, "km 40"), (658, "km 55"), (796, "km 70"), (902, "km 85"), (992, "km 100")):
        a.t(x, 248, t, 10, AM, "overpass", 800)
    a.t(512, 22, "BR-EL NIÑO", 34, "#F7F2E2", "alfa-slab-one", 400, contorno="#3B4A50", esp=1.6)
    a.t(512, 48, "a estrada que o vento não levou (ainda)", 17, "#F7F2E2", "kalam", 700, contorno="#3B4A50", esp=1)
    # -------------------------------------------------------------- cartazes
    a = Arte("cartaz_amigos", 192, 256, "#F2B705")
    a.r(8, 8, 184, 248, None, "#22211F", 3, 6)
    a.t(96, 38, "VIAJE COM", 28, "#22211F", "bangers", 400)
    a.t(96, 72, "OS AMIGOS", 34, VM, "bangers", 400, larg=170)
    for i in range(12):                                      # doze lugares
        x, y = 34 + 25 * (i % 6), 116 + 44 * (i // 6)
        c = ("#2B6E8C", "#B3231B", "#1F6B3E", "#7A3B8C", "#22211F", "#D7601C")[i % 6]
        a.e(x, y - 9, 7, 7, c)
        a.r(x - 9, y, x + 9, y + 18, c, None, 0, 5)
    a.t(96, 204, "1 a 12 por ônibus", 21, "#22211F", "overpass", 900, larg=170)
    a.t(96, 228, "o lanche é por sua conta", 15, "#5A4A1A", "kalam", 700)
    a = Arte("cartaz_ninguem", 192, 256, "#22303A")
    a.r(8, 8, 184, 248, None, AM, 3, 6)
    a.t(96, 40, "NÃO DEIXE", 30, "#FFFFFF", "alfa-slab-one", 400, larg=168)
    a.t(96, 74, "NINGUÉM", 34, AM, "alfa-slab-one", 400, larg=168)
    a.t(96, 106, "PARA TRÁS", 28, "#FFFFFF", "alfa-slab-one", 400, larg=168)
    a.r(38, 134, 154, 184, "#E9E4D6", None, 0, 8)            # ônibus
    a.r(38, 160, 154, 170, "#1F5F66")
    for x in range(5):
        a.r(44 + 21 * x, 141, 60 + 21 * x, 156, "#22303A")
    for x in (62, 130):
        a.e(x, 186, 11, 11, "#15120F")
        a.e(x, 186, 4, 4, "#9AA3A5")
    a.t(96, 214, "conte a turma", 20, "#9FC4D6", "kalam", 700)
    a.t(96, 234, "antes de fechar a porta", 15, "#9FC4D6", "kalam", 700)
    a = Arte("cartaz_vagas", 192, 256, "#EFE7D2")
    a.r(8, 8, 184, 248, None, "#2B5DA8", 3, 4)
    a.t(96, 32, "CONTRATA-SE", 25, "#2B5DA8", "overpass", 900, larg=170)
    for i, t in enumerate(("motorista", "mecânico", "médico", "cozinheiro", "eletricista", "meteorologista", "navegador", "explorador")):
        y = 60 + 19 * i
        a.r(24, y - 6, 36, y + 6, None, "#22211F", 1.6)
        if i in (0, 3):
            a.l([(25, y), (30, y + 6), (40, y - 9)], VM, 2.6)
        a.t(46, y, t, 17, "#22211F", "kalam", 700, "lm")
    a.t(96, 222, "salário: chegar vivo", 17, VM, "kalam", 700)
    a.t(96, 239, "início imediato", 12, "#22211F", "overpass", 700)
    # -------------------------------------------------------------- boletim da televisão
    a = Arte("tv_boletim", 320, 180, "#123A4F", 1)
    a.p([(30, 30), (150, 16), (236, 40), (252, 96), (206, 140), (120, 146), (52, 118), (22, 74)], "#2F7A56")
    a.p([(60, 50), (140, 40), (190, 62), (188, 100), (120, 118), (70, 96)], "#3B8D65")
    a.l([(40, 104), (96, 86), (148, 92), (212, 62)], "#F2E9C8", 3)
    for k in range(3):
        a.d.arc(((96 - 10 - 9 * k) * 2, (84 - 8 - 8 * k) * 2, (96 + 10 + 9 * k) * 2, (84 + 8 + 8 * k) * 2), 20 + 80 * k, 280 + 80 * k, fill="#FFFFFF", width=9 - 2 * k)
    a.e(96, 84, 4, 4, VM)
    a.p([(212, 62), (222, 50), (228, 64)], AM)
    a.r(0, 0, 320, 24, VM)
    a.t(160, 13, "PLANTÃO DO TEMPO", 18, "#FFFFFF", "overpass", 900)
    a.r(0, 138, 320, 180, "#0B1D28")
    a.t(10, 151, "TORNADO GIGANTE SEGUE A RODOVIA", 15, AM, "overpass", 900, "lm", larg=300)
    a.t(10, 169, "Defesa Civil: vão de ônibus. Todos juntos.", 14, "#E8F0F2", "overpass", 700, "lm", larg=300)
    a.r(250, 34, 312, 56, "#22211F")
    a.t(281, 45, "AO VIVO", 13, "#FF6A5A", "overpass", 900)
    # -------------------------------------------------------------- plataformas
    for k in range(1, 9):
        a = Arte(f"plat{k}", 96, 96, VT)
        a.r(4, 4, 92, 92, None, CR, 3, 10)
        a.t(48, 18, "PLATAFORMA", 11, CR, "overpass", 900)
        a.t(48, 58, str(k), 66, AM, "overpass", 900)
    for n, w, t in (("bilheteria2", 400, "BILHETERIA"), ("lanchonete2", 400, "LANCHONETE DA PARTIDA"), ("sanitarios", 256, "SANITÁRIOS"), ("guarda_volumes", 300, "GUARDA-VOLUMES"), ("informacoes", 256, "INFORMAÇÕES")):
        a = Arte(n, w, 60, VT)
        a.r(4, 4, w - 4, 56, None, CR, 2, 6)
        a.t(w / 2, 32, t, 36, CR, "oswald", 700, larg=w - 24)
    a = Arte("embarque", 512, 60, VT)
    a.t(256, 32, "EMBARQUE", 40, CR, "oswald", 700)
    for x in (70, 440):
        a.p([(x - 16, 34), (x, 14), (x + 16, 34)], AM)
        a.r(x - 6, 32, x + 6, 48, AM)
    a = Arte("horarios", 256, 128, "#EFE7D2")
    a.r(4, 4, 252, 124, None, VT, 3, 4)
    a.r(4, 4, 252, 30, VT)
    a.t(128, 18, "HORÁRIOS", 20, CR, "overpass", 900)
    for i, (t, v) in enumerate((("Abrigo", "quando lotar"), ("Praia", "suspenso"), ("Casa da avó", "sempre"), ("Céu", "evite"))):
        a.t(16, 45 + 21 * i, t, 17, "#22211F", "overpass", 800, "lm")
        a.t(240, 45 + 21 * i, v, 17, VM, "kalam", 700, "rm")
    a = Arte("tarifa", 256, 128, "#EFE7D2")
    a.r(4, 4, 252, 124, None, VM, 3, 4)
    a.t(128, 30, "PASSAGEM", 30, VM, "overpass", 900)
    a.t(128, 66, "GRÁTIS", 42, "#1F6B3E", "alfa-slab-one", 400)
    a.t(128, 100, "a volta é que não tem preço", 16, "#22211F", "kalam", 700)
    a = Arte("so_onibus", 96, 96, "#E9E6DC")
    a.e(48, 48, 44, 44, "#FFFFFF", VM, 8)
    a.r(28, 30, 68, 62, "#22211F", None, 0, 5)
    a.r(32, 35, 64, 48, "#FFFFFF")
    for x in (37, 59):
        a.e(x, 63, 5, 5, "#22211F")
    a = Arte("relogio", 128, 128, "#F4F0E2")
    a.e(64, 64, 62, 62, "#F4F0E2", "#22211F", 3)
    for k in range(60):
        s, c = math.sin(math.radians(6 * k)), -math.cos(math.radians(6 * k))
        g = k % 5 == 0
        a.l([(64 + (48 if g else 53) * s, 64 + (48 if g else 53) * c), (64 + 57 * s, 64 + 57 * c)], "#22211F", 3.4 if g else 1.2)
    a.t(64, 88, "BOM SOSSEGO", 10, VT, "overpass", 900)
