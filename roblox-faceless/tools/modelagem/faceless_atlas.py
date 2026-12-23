"""faceless_atlas.py — one table shared by the UV, bake, texture and game-model stages. Story: FACELESS-MONSTRO"""
# bake name: low pieces, sculpts that are sampled, sculpts that only cast occlusion, cage, ray length, surface grain
CENA = {"Cabeca": (["cabeca"], ["cabeca"], ["casaco_alta"], .035, .09, "rosto"), "Dobras": (["dobrasR", "dobrasL"], ["dobras_alta_R", "dobras_alta_L"], [], .035, .09, "pele"), "Maos": (["mao"], ["maos", "corpo"], ["casaco_alta"], .024, .070, "pele"),
        "Corpo": (["tronco", "pe"], ["corpo", "pes", "cabeca"], ["casaco_alta", "calca_alta"], .035, .10, "pele"), "Casaco": (["casaco"], ["casaco_alta", "corpo", "cabeca"], [], .040, .26, "la"), "Metal": (["metal"], ["metal_alta"], ["casaco_alta", "calca_alta"], .016, .05, "latao"), "Calca": (["calca"], ["calca_alta", "corpo", "pes"], [], .040, .22, "la")}
# game texture: bakes merged into it, occlusion strength (one per bake), colour gain
TEXTURA = {"Cabeca": (("Cabeca", "Dobras"), (.66, .30), 1.0), "Maos": (("Maos",), .70, 1.0), "Corpo": (("Corpo",), .72, 1.0), "Casaco": (("Casaco", "Metal"), .72, 1.18), "Calca": (("Calca",), .72, 1.15)}
