"""kit_cenas.py — ambientes montados só com peças do kit, para conferir o conjunto antes de enviar. Story: FACELESS-KIT"""
import math

import kit_previa as V

poe, decal, luz = V.poe, V.decal, V.luz
E, D = -90, 90  # parede da esquerda (olha para +x) e da direita (olha para −x), com a câmera olhando para +y


def corredor(w, h, am):
    V.inicia(w, h, am, (.02, .03, .05), .10, .75)
    esq = ["corredor_10", "corredor_porta", "corredor_10_b", "corredor_porta", "corredor_10", "corredor_porta_b"]
    dir_ = ["corredor_porta", "corredor_10_c", "corredor_porta", "corredor_10", "corredor_porta", "corredor_10_b"]
    for i, (a, b) in enumerate(zip(esq, dir_)):
        y = -15 + 10 * i
        poe("parede_" + a, -5, y, 0, E)
        poe("parede_" + b, 5, y, 0, D)
        poe("piso_carpete_10", 0, y)
        poe({1: "teto_gesso_10_b", 2: "teto_gesso_10_c"}.get(i, "teto_gesso_10"), 0, y, 12)
        poe("tapete_corredor_10_b" if i == 1 else "tapete_corredor_10", 0, y)
        for lado, m, g in ((-1, a, E), (1, b, D)):
            if "porta" in m:
                poe("porta_quarto_b" if (i, lado) == (2, 1) else "porta_quarto", lado * 5, y, 0, g, 34 if (i, lado) == (1, -1) else 0)
                if (i, lado) == (1, -1):
                    pass
    for lado, y, k in ((-1, -10, "arandela"), (-1, 10, "arandela"), (-1, 30, "arandela_b"), (1, -10, "arandela"), (1, 10, "arandela_b"), (1, 30, "arandela")):
        apagada = k.endswith("_b") or (lado, y) == (1, -10)
        o = poe(k, lado * 4.5, y, 7, E if lado < 0 else D)
        if apagada:
            for f in o.children:
                if f.name.startswith("Luz"):
                    f.data = f.data.copy()
                    f.data.materials.clear()
                    f.data.materials.append(V.material("porcelana"))
        else:
            luz("POINT", (lado * 3.3, y, 7.6), 330, (1, .58, .27), raio=.35)
    poe("parede_corredor_janela", 0, 45, 0, 180)
    poe("janela", 0, 45, 2.5, 180)
    poe("cortina_b", 0, 44.45, 7, 180)
    luz("AREA", (0, 44, 6.4), 2600, (.45, .62, 1), (0, 20, 1), tam=4.5)
    # quarto escuro atrás da porta entreaberta
    luz("POINT", (-9, -5, 6), 40, (.4, .55, 1), raio=1)
    decal("mofo_canto_1", -4.4, -2, 9.6, "x", .8)
    decal("escorrido_1", -4.4, 6.5, 8.3, "x", .8)
    decal("agua_teto_1", 1.5, 14, 11.98, "-z", .9)
    decal("poca", 2.9, 3.5, .02, "z", .7)
    decal("pegadas", 0, -7.6, .11, "z", .9)
    decal("mao_1", -4.4, -11.5, 5.2, "x", 1)
    decal("arranhoes_1", 4.4, 8.6, 6.4, "-x", 1)
    decal("papeis", -2.9, 1.5, .02, "z", .8, 30)
    for y in (-12, 8, 24):
        decal("sombra_movel", -4.3, y, .015, "z", .8)
    V.camera((1.1, -19.5, 5.1), (-.35, 12, 5.0), 21)
    luz("SPOT", (1.4, -19.6, 4.4), 5200, (1, .95, .84), (-.9, 6, 4.2), raio=.12, ang=46)


def quarto(w, h, am):
    """Quarto 20 x 25 visto da porta, com o banheiro de 10 x 10 no canto."""
    V.inicia(w, h, am, (.02, .03, .05), .10, .85)
    for x in (-5, 5):
        for y in (-7.5, 2.5):
            poe("piso_madeira_10_b" if (x, y) == (5, 2.5) else "piso_madeira_10", x, y)
            poe("teto_gesso_10_b" if (x, y) == (-5, 2.5) else "teto_gesso_10", x, y, 12)
        poe("piso_madeira_10", x, 12.5)
        poe("teto_gesso_10", x, 12.5, 12)
    for y, a, b in ((-7.5, "10", "10_b"), (2.5, "10_c", "10"), (12.5, "10", "10_b")):
        poe("parede_quarto_" + a, -10, y, 0, E)
        poe("parede_quarto_" + b, 10, y, 0, D)
    poe("parede_quarto_janela_b", 5, 17.5, 0, 180)
    poe("parede_quarto_10", -5, 17.5, 0, 180)
    poe("janela_b", 5, 17.5, 2.5, 180)
    poe("cortina_b", 5, 16.95, 7, 180)
    poe("cama_casal", -5.2, 6.5, 0, E)
    poe("criado_mudo", -8.3, 1.6, 0, E)
    poe("abajur", -8.4, 1.5, 2.6)
    luz("POINT", (-8.3, 1.5, 4.6), 420, (1, .60, .28), raio=.3)
    poe("telefone", -8.0, 2.2, 2.6, E - 20)
    poe("guarda_roupa", 8.0, 5.2, 0, D)
    poe("comoda", 8.6, -2.6, 0, D)
    poe("tv_antiga", 8.5, -2.6, 4.0, D)
    poe("poltrona_b", 4.6, 13.4, 0, 205)
    poe("cadeira_b", -1.4, 13.6, 0, 160)
    poe("malas", 1.6, 9.2, 0, 215)
    poe("planta_morta", -8.2, 15.6, 0)
    poe("quadro_a", -9.5, 6.5, 7.2, E)
    poe("lencol_espelho", 9.45, 10.8, 5.2, D)
    poe("luminaria_teto_b", 0, 4, 12)
    poe("brinquedos", 2.4, 4.2, 0, 200)
    luz("AREA", (5, 16.5, 6.2), 1500, (.45, .62, 1), (0, 2, 1), tam=4.2)
    decal("pegadas", .6, 1.5, .02, "z", .9)
    decal("mofo_canto_2", -9.4, 14.5, 9.6, "x", .9)
    decal("agua_teto_2", 3, 8, 11.98, "-z", .9)
    decal("arranhoes_2", 9.4, 1.2, 5.2, "-x", 1)
    V.camera((.6, -9.6, 5.1), (-1.2, 8, 3.9), 19)
    luz("SPOT", (1.0, -9.7, 4.5), 2600, (1, .95, .84), (1.6, 8, 3.2), raio=.12, ang=50)


def banheiro(w, h, am):
    V.inicia(w, h, am, (.02, .03, .05), .10, .9)
    for x in (-5, 5):
        poe("piso_banheiro_10" if x < 0 else "piso_banheiro_10_b", x, 0)
        poe("teto_gesso_10" if x > 0 else "teto_gesso_10_b", x, 0, 12)
        poe("parede_banheiro_10_b" if x > 0 else "parede_banheiro_10", x, 5, 0, 180)
    poe("parede_banheiro_10", -10, 0, 0, E)
    poe("parede_banheiro_10_b", 10, 0, 0, D)
    poe("banheira_b", -5.4, 2.6, 0, 90)
    poe("cortina_box", -5.4, .4, 0, 90)
    poe("pia", 2.6, 3.3, 0, 180)
    poe("espelho_b", 2.6, 4.42, 6.1, 180)
    poe("vaso_sanitario", 7.4, 2.9, 0, 180)
    poe("lampada_tubular", 0, 0, 12, 0)
    luz("POINT", (2.6, 2.2, 9.4), 500, (.80, .95, .86), raio=.4)
    decal("escorrido_ferrugem", 2.6, 4.42, 2.0, "-y", .7)
    decal("poca", 1.0, -.6, .02, "z", .6)
    decal("mao_1", 5.4, 4.40, 4.8, "-y", 1)
    V.camera((1.4, -4.4, 5.2), (.2, 4.0, 3.9), 19)
    luz("SPOT", (1.8, -4.4, 4.6), 900, (1, .95, .84), (2.6, 4, 4), raio=.12, ang=52)


def caixa_sala(par, x0, x1, y0, y1, piso, teto, furos=(), z=12):
    """Piso, teto e paredes em módulos de 10. furos = {(lado, índice): chave de parede}; lado em 'EDFT' (esquerda, direita, fundo, trás)."""
    furos = dict(furos)
    nx, ny = round((x1 - x0) / 10), round((y1 - y0) / 10)
    for i in range(nx):
        for j in range(ny):
            poe(piso, x0 + 5 + 10 * i, y0 + 5 + 10 * j)
            poe(teto, x0 + 5 + 10 * i, y0 + 5 + 10 * j, z)
    for j in range(ny):
        for lado, x, g in (("E", x0, E), ("D", x1, D)):
            k = furos.get((lado, j), par)
            if k:
                poe(k, x, y0 + 5 + 10 * j, 0, g)
    for i in range(nx):
        for lado, y, g in (("F", y1, 180), ("T", y0, 0)):
            k = furos.get((lado, i), par)
            if k:
                poe(k, x0 + 5 + 10 * i, y, 0, g)


def saguao(w, h, am):
    """Saguão visto da porta principal: balcão à esquerda, elevadores ao fundo, estar à direita."""
    V.inicia(w, h, am, (.02, .03, .05), .10, .9, threads=2)
    caixa_sala("parede_saguao_10", -20, 20, -10, 30, "piso_saguao_10", "teto_saguao_10",
               {("F", 1): None, ("F", 2): None, ("E", 0): "parede_saguao_janela", ("D", 1): "parede_saguao_10_b", ("D", 0): "parede_saguao_janela_b", ("D", 3): "parede_saguao_10_c", ("T", 0): None, ("T", 1): None, ("T", 2): None, ("T", 3): None})
    for x in (-5, 5):
        poe("elevador_moldura", x, 30, 0, 180)
        poe("elevador_cabine" if x > 0 else "elevador_cabine_b", x, 35.2, 0, 180, esconde=("GradeTras",))
    luz("POINT", (5, 35, 9.6), 420, (1, .66, .34), raio=.4)
    poe("balcao_recepcao", -11.5, 11, 0, E)
    poe("painel_chaves", -19.4, 11, 6.4, E)
    poe("sino_recepcao", -10.8, 9.2, 4.2, E)
    poe("telefone", -11.6, 13.4, 4.2, E + 14)
    poe("tapete_saguao", 1.5, 11)
    for x in (-8, 11):
        for y in (1, 21):
            poe("coluna_saguao", x, y)
    poe("lustre", 1.5, 11, 12)
    luz("POINT", (1.5, 11, 6.6), 1500, (1, .62, .30), raio=1.2)
    poe("poltrona", 15.2, 6.6, 0, D + 16)
    poe("poltrona_b", 15.0, 13.8, 0, D - 22)
    poe("mesa_redonda", 15.9, 10.2)
    poe("jornais", 13.0, 10.6)
    poe("relogio_carrilhao", 18.9, 18.2, 0, D)
    poe("planta_morta", 17.6, 27.6)
    poe("planta_morta", -17.6, 27.0)
    poe("carrinho_malas", 5.6, 3.2, 0, 28)
    poe("malas", 9.4, 5.6, 0, 215)
    poe("cadeira_b", -4.6, 20.2, 0, 130)
    luz("AREA", (-19, -5, 6.4), 900, (.45, .62, 1), (0, 8, 1), tam=4.5)
    luz("AREA", (19, -5, 6.4), 700, (.45, .62, 1), (0, 8, 1), tam=4.5)
    for k, y in (("arandela", 18), ("arandela", 4)):
        poe(k, -19.5, y, 7, E)
        luz("POINT", (-18.2, y, 7.6), 220, (1, .58, .27), raio=.3)
    decal("pegadas", 1.0, 1.6, .13, "z", 1)
    decal("agua_teto_1", -9, 16, 11.9, "-z", 1)
    decal("escorrido_2", 19.4, 12, 8.6, "-x", 1)
    decal("papeis", -6.4, 7.0, .02, "z", 1, 40)
    V.camera((1.2, -13.4, 5.3), (.4, 14, 4.7), 20)
    luz("SPOT", (1.6, -13.4, 4.6), 5200, (1, .95, .84), (-1.5, 14, 4.0), raio=.12, ang=44)


def seguranca(w, h, am):
    """Sala de segurança: seis monitores, gravador, vestiário e quadro de força."""
    V.inicia(w, h, am, (.02, .03, .05), .06, .95, threads=2)
    caixa_sala("parede_escritorio_10", -10, 10, -10, 10, "piso_concreto_10", "teto_concreto_10", {("T", 0): None, ("T", 1): None})
    poe("mesa_seguranca", 0, 7.4, 0, 180)
    poe("monitores", 0, 9.55, 6.6, 180)
    poe("gravador_fita", 2.9, 7.2, 2.82, 196)
    poe("fita_video", 1.0, 6.5, 2.82, 160)
    poe("cadeira_escritorio", -.8, 2.9, 0, 24)
    poe("armario_metal", -8.7, 3.4, 0, E)
    poe("armario_metal_b", -8.7, -.4, 0, E)
    poe("arquivo_b", 8.7, 4.6, 0, D)
    poe("caixa_fusiveis", 9.8, .4, 5.4, D)
    poe("mural_jornais", -9.75, -5.6, 6.2, E)
    poe("lampada_tubular", 0, 0, 12)
    poe("extintor", 9.8, 7.8, 4.6, D)
    poe("documento", -2.3, 6.4, 2.83, 170)
    for i, c in enumerate(((.42, .62, .75), (.40, .60, .72), (.38, .58, .7))):
        luz("AREA", (3.3 - 3.3 * i, 7.3, 6.7), 60, c, (3.3 - 3.3 * i, 0, 4.6), tam=2.4)
    luz("POINT", (0, 0, 10.8), 120, (.75, .95, .85), raio=.6)
    decal("poca", 3.6, -1.6, .02, "z", .7)
    decal("mofo_canto_1", -9.5, 8.0, 9.8, "x", 1)
    decal("arranhoes_2", 5.4, 9.5, 5.4, "-y", 1)
    V.camera((1.2, -9.2, 5.2), (-.1, 6, 4.9), 20)
    luz("SPOT", (1.6, -9.2, 4.6), 1500, (1, .95, .84), (-2.4, 7, 4.2), raio=.12, ang=46)


def geradores(w, h, am):
    """Casa de máquinas: gerador, tanque, canos e quadro elétrico sob luz de emergência."""
    V.inicia(w, h, am, (.02, .03, .05), .05, 1.0, threads=2)
    caixa_sala("parede_tecnico_10", -15, 15, -10, 20, "piso_tecnico_10", "teto_concreto_10", {("T", 0): None, ("T", 1): None, ("T", 2): None, ("E", 2): "parede_tecnico_10_b"})
    poe("gerador", 1.0, 10.5, 0, 180 - 12)
    poe("tanque_b", -10.6, 12.6, 0, E + 90)
    poe("quadro_eletrico", 14.6, 8.4, 5.2, D)
    poe("caldeira", 10.4, 15.8, 0, 196)
    for i in range(3):
        poe("tubos_10_b" if i == 1 else "tubos_10", -10 + 10 * i, 4.6, 12)
    poe("tubo_vertical", -13.9, 4.6, 0, E)
    poe("barril", -9.6, 3.0)
    poe("barril", -12.1, 1.4)
    poe("caixas_b", 9.8, .2, 0, 150)
    poe("prateleira_metal_b", -14.0, -3.6, 0, E)
    poe("luz_emergencia", -3.6, 19.6, 9.4, 180)
    luz("POINT", (-3.6, 18.6, 9.2), 520, (1, .10, .05), raio=.3)
    luz("POINT", (10.0, 11.6, 3.9), 420, (1, .42, .12), raio=.5)
    poe("lampada_tubular_b", -2, 2, 12)
    decal("oleo", 1.6, 5.6, .02, "z", 1)
    decal("poca", -5.0, 2.0, .02, "z", 1)
    decal("escorrido_ferrugem", 14.5, 12.8, 8.4, "-x", 1)
    V.camera((-1.4, -9.0, 5.2), (1.2, 10, 4.3), 20)
    luz("SPOT", (-1.0, -9.0, 4.6), 4600, (1, .95, .84), (1.4, 10, 3.4), raio=.12, ang=46)


def garagem(w, h, am):
    """Garagem subterrânea: furgão do hotel, sedãs, guarita, cancela e o portão ao fundo."""
    V.inicia(w, h, am, (.02, .03, .05), .05, 1.05, threads=2)
    caixa_sala("parede_concreto_10", -25, 25, -10, 50, "piso_concreto_10", "teto_concreto_10", {("T", i): None for i in range(5)} | {("F", 2): None, ("F", 1): None})
    poe("portao_garagem", -5, 50, 0, 180)
    for x in (-10, 10):
        for y in (0, 20, 40):
            poe("coluna_concreto_b" if (x, y) == (10, 20) else "coluna_concreto", x, y)
    poe("carro_b", 16.4, 15.0, 0, 96)
    poe("carro_a", -16.6, 6.0, 0, -98)
    poe("carro_a_b", -16.2, 25.0, 0, -84)
    poe("carro_a", 17.0, 33.0, 0, 88)
    poe("guarita", 6.6, 42.6, 0, 180)
    poe("cancela_b", -1.5, 38.2, 0, 90)
    poe("alavanca_portao", 7.8, 36.2, 0, 180)
    poe("cone", 3.4, 24.0)
    poe("cone", -5.4, 31.4)
    poe("entulho", -6.6, 14.6, 0, 40)
    poe("barril", 11.6, 23.0)
    for i in range(5):
        poe("tubos_10", -20 + 10 * i, 9, 12)
    for x, y, liga in ((0, 6, 1), (0, 26, 0), (0, 43, 1)):
        poe("lampada_tubular" if liga else "lampada_tubular_b", x, y, 12)
        if liga:
            luz("POINT", (x, y, 10.6), 620, (.78, .95, .84), raio=.7)
    luz("POINT", (6.6, 42.6, 7.4), 160, (1, .62, .30), raio=.3)
    decal("oleo", -4.0, 4.4, .02, "z", 1)
    decal("poca", 3.6, 14.6, .02, "z", 1.3)
    decal("pegadas", 1.2, 6.0, .02, "z", 1)
    decal("rachadura_1", -9.0, 48, 6, "-y", 1)
    V.camera((1.8, -9.6, 5.2), (-.4, 24, 4.5), 21)
    luz("SPOT", (2.2, -9.6, 4.6), 11000, (1, .95, .84), (-.8, 24, 3.4), raio=.12, ang=46)


def mesa_posta(x, y, chave="mesa_jantar", giros=(20, 118, 205, 292), raio=3.5, tortas=()):
    """Mesa redonda com as cadeiras em volta, viradas para o centro; tortas = índices afastados da mesa."""
    poe(chave, x, y, 0, 13 * x)
    for i, g in enumerate(giros):
        a, r = math.radians(g), raio + (1.5 if i in tortas else 0)
        poe("cadeira_jantar_b" if i in tortas else "cadeira_jantar", x + r * math.sin(a), y - r * math.cos(a), 0, g + (34 if i in tortas else 3 * i - 4))


def restaurante(w, h, am):
    """Salão do restaurante posto para doze: mesas, banquete encostado, piano e a cozinha acesa atrás da porta de vaivém."""
    V.inicia(w, h, am, (.02, .03, .05), .07, .95, threads=2)
    caixa_sala("parede_saguao_10", -20, 20, -10, 30, "piso_madeira_10", "teto_saguao_10",
               {("F", 1): "parede_saguao_porta", ("F", 2): "parede_saguao_janela", ("E", 1): "parede_saguao_10_b", ("T", 0): None, ("T", 1): None, ("T", 2): None, ("T", 3): None})
    poe("porta_cozinha", -5, 30.5, 0, 180)
    poe("passa_prato", 5, 30.5, 2.5, 180)
    luz("AREA", (5, 33.4, 7), 420, (.72, .95, .82), (5, 20, 3), tam=4)
    luz("AREA", (-5, 33.0, 6.4), 160, (.72, .95, .82), (-5, 20, 4), tam=2)
    mesa_posta(-9.5, 5.0, tortas=(1,))
    mesa_posta(8.6, 4.2, "mesa_jantar_b", tortas=(0, 3))
    mesa_posta(-3.0, 16.0)
    mesa_posta(8.4, 17.2, giros=(40, 140, 230, 320))
    poe("mesa_banquete", 17.0, 12.0, 0, D)
    poe("piano", -15.4, 24.4, 0, 180 - 38)
    poe("banco_piano", -12.6, 20.9, 0, 180 - 30)
    poe("aparador", -18.6, 9.4, 0, E)
    poe("carrinho_servico", 1.6, 24.6, 0, 200)
    poe("lustre_jantar", 0, 10, 12)
    luz("POINT", (0, 10, 8.4), 700, (1, .60, .28), raio=1.2)
    for y in (2, 18):
        poe("arandela", -19.5, y, 7, E)
        luz("POINT", (-18.2, y, 7.6), 200, (1, .58, .27), raio=.3)
    decal("agua_teto_1", -9, 20, 11.9, "-z", 1)
    decal("poca", 2.6, 8.4, .02, "z", 1)
    decal("pegadas", 1.2, .6, .13, "z", 1)
    V.camera((1.6, -9.0, 5.3), (-1.6, 16, 3.9), 20)
    luz("SPOT", (2.0, -9.0, 4.6), 5200, (1, .95, .84), (-2.4, 14, 3.0), raio=.12, ang=46)


def cozinha(w, h, am):
    """Cozinha do restaurante: ilha de inox sob o varal de panelas, fogão com coifa ao fundo, geladeira aberta em fresta."""
    V.inicia(w, h, am, (.02, .03, .05), .06, 1.0, threads=2)
    caixa_sala("parede_tecnico_10", -15, 15, -10, 20, "piso_tecnico_10", "teto_concreto_10", {("T", 0): None, ("T", 1): None, ("T", 2): None, ("D", 1): "parede_tecnico_10_b"})
    poe("fogao_industrial", 1.0, 17.6, 0, 180)
    poe("coifa", 1.0, 17.0, 12, 180)
    poe("bancada_inox", 0, 6.4, 0, 8)
    poe("panelas_teto", 0, 6.4, 12, 8)
    poe("pia_industrial", -13.0, 6.0, 0, E)
    poe("prateleira_louca", -13.6, 14.6, 0, E)
    poe("monta_carga", -8.0, 17.9, 0, 180)
    poe("geladeira_industrial", 12.8, 13.6, 0, D)
    poe("bancada_inox", 13.0, 4.0, 0, D)
    poe("lampada_tubular", -5, 9, 12)
    poe("lampada_tubular_b", 6, 2, 12)
    luz("POINT", (-5, 9, 10.8), 420, (.75, .95, .85), raio=.7)
    luz("POINT", (1, 16.6, 7.6), 70, (1, .42, .16), raio=.4)
    decal("poca", 3.2, 1.0, .02, "z", 1)
    decal("escorrido_2", 14.5, 9.4, 8.6, "-x", 1)
    decal("maos_arrastadas", -14.5, 10.4, 5.0, "x", .8)
    V.camera((2.4, -9.0, 5.3), (-.6, 12, 4.7), 20)
    luz("SPOT", (2.8, -9.0, 4.6), 3600, (1, .95, .84), (-1.2, 12, 3.8), raio=.12, ang=46)


def lavanderia(w, h, am):
    """Lavanderia do subsolo: varais de lençol no caminho, lavadoras ao fundo, a calha despejando roupa."""
    V.inicia(w, h, am, (.02, .03, .05), .05, 1.0, threads=2)
    caixa_sala("parede_tecnico_10", -15, 15, -10, 20, "piso_tecnico_10", "teto_concreto_10", {("T", 0): None, ("T", 1): None, ("T", 2): None, ("E", 1): "parede_tecnico_10_c"})
    for x, k in ((-9.6, "lavadora_industrial"), (-3.8, "lavadora_industrial_b"), (2.0, "lavadora_industrial")):
        poe(k, x, 17.2, 0, 180)
    poe("secadora", 7.6, 17.4, 0, 180)
    poe("tanque_lavar", -13.0, 9.0, 0, E)
    poe("pilha_lencois", -12.6, 1.4, 0, E)
    poe("calha_saida", 12.6, 12.6, 0, D)
    poe("calandra", 12.2, 2.4, 0, D)
    poe("varal_lencois", -3.6, 4.6, 12, 4)
    poe("varal_lencois_b", 3.4, 9.4, 12, -5)
    poe("lampada_tubular", -5, 12, 12)
    poe("lampada_tubular_b", 5, 0, 12)
    luz("POINT", (-5, 12.6, 10.6), 460, (.75, .95, .85), raio=.7)
    luz("POINT", (9, 13, 9.5), 110, (1, .42, .16), raio=.4)
    decal("poca", 2.6, 1.6, .02, "z", 1)
    decal("pegadas", .6, 3.0, .02, "z", 1)
    decal("escorrido_1", -14.5, 14.0, 8.4, "x", 1)
    V.camera((2.0, -9.0, 5.3), (-.4, 12, 4.9), 20)
    luz("SPOT", (2.4, -9.0, 4.6), 3600, (1, .95, .84), (-.8, 12, 4.2), raio=.12, ang=46)


def laboratorio(w, h, am):
    """Laboratório escondido: a estante dos doze rostos, a mesa sob o foco, o tanque com o uniforme e a máquina de retrato."""
    V.inicia(w, h, am, (.02, .03, .05), .04, 1.0, threads=2)
    caixa_sala("parede_banheiro_10", -15, 15, -10, 20, "piso_tecnico_10", "teto_concreto_10", {("T", 0): None, ("T", 1): None, ("T", 2): None, ("D", 1): "parede_banheiro_10_b"})
    poe("prateleira_rostos", 0, 18.6, 0, 180)
    poe("tanque_vidro", -10.6, 15.2, 0, 160)
    poe("tanque_vidro_b", 10.6, 15.2, 0, 200)
    poe("mesa_exame", .6, 6.4, 0, 180 - 14)
    poe("luz_cirurgica", .6, 6.6, 12, 20)
    luz("SPOT", (.4, 6.6, 7.6), 1500, (.90, .97, 1), (.4, 6.6, 0), raio=.8, ang=92)
    luz("POINT", (-10.6, 15.2, 7.6), 120, (.45, .85, .60), raio=1.0)
    poe("bancada_lab", 13.0, 4.0, 0, D)
    poe("mascara_gesso", 12.2, 6.4, 3.3, D - 20)
    poe("camera_retrato", -6.4, 2.0, 0, 52)
    poe("cadeira_retrato", -12.0, 6.6, 0, E - 34)
    decal("poca", 9.0, 11.6, .02, "z", 1)
    decal("pegadas", 2.6, .4, .02, "z", 1)
    decal("escorrido_2", -14.5, 11.0, 8.6, "x", 1)
    V.camera((2.2, -9.0, 5.3), (-.8, 12, 4.6), 20)
    luz("SPOT", (2.6, -9.0, 4.6), 2600, (1, .95, .84), (-1.0, 12, 4.4), raio=.12, ang=46)


def duto(w, h, am):
    """Dentro do duto, de quatro: dois trechos, a luz vazando na chapa rasgada, o encontro dos três e a rampa descendo."""
    V.inicia(w, h, am, (.02, .03, .05), .015, 1.0, threads=2)
    for y, k, g in ((-10, "duto_reto", 0), (-5, "duto_reto", 180), (0, "duto_fresta", 0), (5, "duto_reto", 0), (10, "duto_t", 0), (15, "duto_reto", 0), (20, "duto_curva", 180)):
        poe(k, 0, y, 0, g)
    poe("duto_reto", 5, 10, 0, 90)
    for i in range(3):
        poe("duto_rampa", 10 + 5 * i, 10, -2.8 * (i + 1), E)
    luz("AREA", (3.6, -.9, 2.4), 60, (.72, .95, .82), (0, -.9, 1.6), tam=1.2)
    luz("POINT", (12, 10, .2), 26, (1, .10, .05), raio=.4)
    decal("arranhoes_2", 0, 3.4, .29, "z", .8)
    V.camera((.35, -9.6, 2.75), (-.10, 8, 2.15), 18)
    luz("SPOT", (.75, -9.6, 2.2), 620, (1, .95, .84), (.1, 6, 1.9), raio=.08, ang=52)


def passagem(w, h, am):
    """Quarto do jornalista com o painel do mural aberto pela metade e a boca do duto na parede do lado (só para conferir as peças)."""
    V.inicia(w, h, am, (.02, .03, .05), .05, 1.0, threads=2)
    caixa_sala("parede_quarto_10", -10, 10, -10, 10, "piso_madeira_10", "teto_gesso_10", {("T", 0): None, ("T", 1): None, ("F", 0): "parede_quarto_passagem", ("F", 1): "parede_quarto_rasgada", ("D", 1): "parede_concreto_duto"})
    for o in V.bpy.data.objects:
        if o.name.startswith("Painel") and o.parent is None or o.name.startswith("Painel"):
            o.location = o.location + V.Vector((2.6, -.36, 0))
    poe("duto_grade", 10, 5, 0, D, 0)
    luz("POINT", (-5, 14, 6), 160, (.72, .95, .82), raio=1)
    luz("POINT", (5, 14, 6), 160, (.72, .95, .82), raio=1)
    poe("lampada_tubular", 0, 0, 12)
    luz("POINT", (0, 0, 10.6), 200, (1, .62, .30), raio=.6)
    V.camera((-2.4, -9.2, 5.3), (1.2, 10, 4.8), 18)
    luz("SPOT", (-2.0, -9.2, 4.6), 2600, (1, .95, .84), (1.0, 10, 4.4), raio=.12, ang=52)


def boca(w, h, am):
    """A porta de MANUTENÇÃO entreaberta no corredor, o armário arrombado e os sapatos em fila."""
    V.inicia(w, h, am, (.02, .03, .05), .02, 1.0, threads=2)
    for x, k in ((-10, "parede_corredor_10"), (0, "parede_corredor_porta"), (10, "parede_corredor_10")):
        poe(k, x, 10, 0, 180)
    for x in (-10, 0, 10):
        poe("piso_carpete_10", x, 5, 0)
        poe("piso_carpete_10", x, -5, 0)
        poe("teto_gesso_10", x, 5, 12)
    poe("porta_servico", 0, 10, 0, 180, 0, ("Folha",))
    poe("armario_boca", 0, 10 + 5.4, 0, 180)
    V.camera((-1.5, 4.9, 5.1), (.75, 14.5, 1.9), 23)
    luz("SPOT", (-1.1, 4.7, 4.4), 1500, (1, .95, .84), (.7, 14, 1.9), raio=.08, ang=60)
    luz("POINT", (-7, 2, 9), 60, (1, .62, .30), raio=.6)


CENAS = {k: v for k, v in globals().items() if callable(v) and getattr(v, "__code__", None) and v.__code__.co_varnames[:3] == ("w", "h", "am")}
