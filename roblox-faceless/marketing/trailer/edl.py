# edl.py: linha do tempo do trailer (24 quadros por segundo). Usada pela imagem (monta.py) e pelo som (trilha.py)
FPS = 24
FIM = 968
# gancho: (início, fim, imagem ou None = apagado)
GANCHO = [(0, 17, "corredor0"), (17, 21, None), (21, 36, "corredor1"), (36, 39, None), (39, 52, "corredor2"), (52, 56, None), (56, 69, "corredor3"), (69, 87, None)]
SAGUAO = (87, 155); RAIO1, RAIO2 = 100, 134
ELEV = (155, 224); GRADE = (196, 204); APAGA_ELEV = 216
JANTAR = (224, 296); BREU_JANTAR = (254, 262); TIQUE_JANTAR = 280
LAV = [(296, 302, "lav0"), (302, 318, "lav1"), (318, 321, None), (321, 336, "lav2"), (336, 342, None), (342, 354, "lav3"), (354, 358, None)]
ARMARIO = (358, 492); ARM_Q0 = 6; X = 40; ESCONDE = (402, 442)  # no meio do armário, o rosto dos dois principais
IMITA = (492, 552); VIRA = 514
ROSTO = (552, 608); RASGA = 552 + 26
CACA = [(608, 623, "fuga", 0), (623, 626, "lav3", 0), (626, 638, "grade", 0), (638, 641, "rosto", 50), (641, 657, "fuga", 14), (657, 675, "rasteja", 10), (675, 678, "corredor3", 0), (678, 688, "grade", 10), (688, 691, "rosto", 57), (691, 696, None, 0)]
BREU = (696, 748); CINCO = (748, 816); APAGA_CINCO = 808
BOTE = (822, 841); LOGO = 848
s = lambda f: f / FPS
