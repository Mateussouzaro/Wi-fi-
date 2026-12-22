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


CENAS = {k: v for k, v in globals().items() if callable(v) and k in ("corredor", "saguao", "quarto", "banheiro", "seguranca", "geradores", "garagem", "escritorio")}
