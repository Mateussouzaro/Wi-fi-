"""lb_onibus_medidas.py — medidas do ônibus usadas pela malha, pela pintura e pelo jogo (studs; x = direita, y = frente, z = cima).
Story: LASTBUS-ONIBUS"""
import numpy as np

L2, W2 = 23.0, 6.5                      # meio comprimento e meia largura
ZB, PISO, ZJ0, ZJ1, ZCAL, ZT = 1.2, 3.9, 6.4, 10.6, 11.35, 12.5   # saia, piso, janelas, calha, teto
EIXO_F, EIXO_T, RODA, ARCO, ZR = 12.6, -11.4, 1.75, 2.25, 1.75
PORTA1, PORTA2 = (16.2, 20.6), (-6.4, -0.6)
JAN_D = [(0.1, 3.75), (4.15, 7.8), (8.2, 11.85), (12.25, 15.75), (-10.75, -7.1), (-14.8, -11.15), (-18.85, -15.2)]
JAN_E = [(17.1, 21.4), (12.95, 16.45), (9.05, 12.55), (5.15, 8.65), (1.25, 4.75), (-2.65, 0.85), (-6.55, -3.05), (-10.45, -6.95), (-14.35, -10.85), (-18.25, -14.75)]
TAMPA_DIESEL, BAGAGEIRO = (9.1, 3.1), (1.0, 7.4)      # y, z da tampa; y0, y1 do bagageiro (lado direito)
_Z = [1.2, 1.5, 4.1, 6.4, 10.6, 11.35, 11.85, 12.2, 12.38]
_X = [6.32, 6.46, 6.5, 6.46, 6.2, 6.08, 5.72, 5.05, 4.1]


def lx(z):
    """Meia largura da carroceria na altura z."""
    return float(np.interp(z, _Z, _X))


# atlas da pintura (2048 x 2048): 4 faixas de 512 px. v = 1 no topo da imagem.
ESC = 2048 / 46.0                      # px por stud
ZA = 12.55


def uv_e(y, z):
    return ((L2 - y) / 46, 1 - (ZA - z) / 11.5 * .25)


def uv_d(y, z):
    return ((y + L2) / 46, .75 - (ZA - z) / 11.5 * .25)


def uv_f(x, z):
    return ((6.6 - x) / 46, .5 - (ZA - z) / 11.5 * .25)


def uv_t(x, z):
    return ((13.2 + x + 6.6) / 46, .5 - (ZA - z) / 11.5 * .25)


def uv_porta(i, a, z):
    """Folha de porta i (0 = da frente, 1 = do meio); a = 0..1 na largura."""
    return ((27.2 + 3.4 * i + a * (2.2, 2.9)[i]) / 46, .5 - (ZA - z) / 11.5 * .25)


def uv_teto(x, y):
    return ((y + L2) / 46, .25 - (x + 6.5) / 13 * .25)
