"""terminal.py — o mapa do lobby: o terminal das salas, o pátio, a rua e o que se vê em volta.
Medidas nas coordenadas do modelo (x direita, y para o pátio); no mapa a frente olha para -u, e o tornado fica na ponta -x. Story: LASTBUS-SALAS"""
import math
from base import *

GIRO, SALAS, VAO = 90, 8, 24.0
MOVEIS["term_saguao"] = {"Banco": "banco_rodov", "Maquina": "maquina_lanche", "Bebedouro": "bebedouro", "Vaso": "vaso_planta", "Orelhao": "orelhao", "Banca": "banca", "Lixeira": "lixeira", "Extintor": "extintor",
                         "Quadro": "quadro_profissoes", "Mesa": "mesa_bar", "Malas": "carrinho_malas", "MalaA": "mala_a", "MalaB": "mala_b", "Cavalete": "cavalete_a", "Cavalete2": "cavalete_b", "Info": "balcao_info",
                         "Quadrado": "term_painel", "Televisao": "term_tv", "Relogio": "term_relogio"}


def baia_x(k):
    return VAO * (k - (SALAS + 1) / 2)


def monta(kit):
    M = Mapa(kit)

    def poe(chave, x, y, z=0.0, g=0.0, marca=""):
        a, b = gira(x, y, GIRO)
        M.poe(chave, a, b, z, g + GIRO, marca)

    for c in ("term_saguao", "term_teto", "term_patio"):
        poe(c, 0, 0)
    for k in range(1, SALAS + 1):
        poe("term_baia", baia_x(k), 0, marca=f"baia{k}")
        poe(f"term_num{k}", baia_x(k), 0)
    for x in (-60, 0, 60):
        poe("term_poste", x, 112)
    for c, x, y, g in (("poca_a", -52, 71, 10), ("poca_b", 34, 88, 80), ("poca_c", 88, 66, 0), ("poca_d", -6, 100, 40), ("poca_a", -100, 92, 60), ("poca_d", 60, 101, 0), ("poca_c", -22, 84, 170)):
        poe(c, x, y, .07, g)
    for x, y in ((-118, 100), (118, 100), (-118, 40), (-120, -40), (120, -40)):
        poe("ipe" if y > 0 else "arvore_a", x, y, 0, (x * 7 + y) % 360)
    for x, y in ((-126, 20), (-125, 70), (126, 60), (-108, -20), (108, -60), (-110, -70)):
        poe("moita_a" if x < 0 else "moita_b", x, y, 0, (x + y * 3) % 360)
    poe("carro_perua", 119, -14, 0, 4)
    poe("carro_hatch", 109, -15, 0, -3)
    poe("carro_sedan", -118, -14, 0, 184)
    # a rua em frente
    for i, x in enumerate(range(-600, 600, 100)):
        poe(("rua_reta_a", "rua_reta_b", "rua_reta_c")[i % 3], x, 158, 0, -90)
    for x in range(-560, 600, 140):
        poe("poste", x + 20, 158 + 34.6, 0, 180)
    for x, y, g, c in ((-150, 180, 90, "carro_sedan"), (40, 180, 90, "carro_hatch"), (190, 136, -90, "carro_picape"), (-230, 136, -86, "carro_perua"), (96, 181, 92, "caminhao")):
        poe(c, x, y, 0, g)
    poe("ponto_onibus", -20, 158 + 34.4, .5, 180)
    # do outro lado da rua
    x = -330
    for c, w in (("casa30", 30), ("loja30_a", 30), ("muro30", 30), ("sobrado30", 30), ("casarao40", 40), ("loja20_b", 20), ("casa20", 20), ("igreja50", 50), ("loja40", 40), ("predio40", 40), ("loja30_b", 30), ("casa30", 30), ("galpao50", 50),
                 ("sobrado30", 30), ("puxadinho30", 30), ("loja20_a", 20), ("predio40", 40), ("muro30", 30), ("casa20", 20), ("terreno50", 50)):
        poe(c, x + w / 2, 198, .5, 180)
        x += w
    # do lado de cá, depois do muro
    for x, w, c in ((150, 30, "sobrado30"), (180, 40, "loja40"), (220, 30, "casa30"), (250, 40, "predio40"), (-170, 30, "muro30"), (-200, 30, "casa30"), (-230, 30, "muro30"), (-280, 20, "casa20"), (-330, 50, "terreno50")):
        poe(c, x, 118, .5, 0)
    for x, y in ((-190, 20), (-240, -60), (-176, -90), (-300, 40), (190, -10), (230, -70), (176, -100), (-60, -130), (30, -140), (110, -130), (-380, -30), (-360, 150)):
        poe(("arvore_a", "arvore_b", "ipe", "palmeira")[abs(x + y) // 10 % 4], x, y, 0, (x * 3 + y) % 360)
    # morros em volta
    for c, x, y in (("morro_a", 330, 20), ("morro_b", 360, 330), ("morro_a", 60, 430), ("morro_b", -330, 470), ("serra", -80, -520), ("morro_a", -420, -330), ("morro_b", 330, -330)):
        poe(c, x, y, 0, round(math.degrees(math.atan2(x, 30 - y))))         # a frente do morro (só ela existe) olha para o pátio
    return M
