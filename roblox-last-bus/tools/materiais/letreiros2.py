"""letreiros2.py — segunda folha de placas: quilômetros 11 a 100, placas da estrada, fazenda, cooperativa e venda (tudo desenhado aqui, nomes inventados).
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
