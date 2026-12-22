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


CENAS = {k: v for k, v in globals().items() if callable(v) and k in ("corredor", "saguao", "quarto", "banheiro", "seguranca", "geradores", "garagem", "escritorio")}
