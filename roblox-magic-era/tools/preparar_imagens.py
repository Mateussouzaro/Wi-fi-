"""Cuts the owner's MAGIC ERA visual pack (MAGIC_ERA_ROBLOX_ASSETS.zip) into the pieces the game uses.
Nothing is redrawn: every output is a crop of the original PNGs. Some pieces get an alpha channel
from their brightness (effects and icons drawn on a dark board) and the spell icons also get a grey
copy that the game tints with each attribute's colour.
Usage: preparar_imagens.py <folder with the PNGs> <output folder>"""
import sys, os, json
from PIL import Image

SRC, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
def abrir(n): return Image.open(os.path.join(SRC, n)).convert('RGB')
def alfa(im, lo=28, hi=70):
    # dark board → transparent, the drawing stays (a soft ramp keeps the glow)
    im = im.convert('RGBA')
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, _ = px[x, y]
            m = max(r, g, b)
            a = 0 if m <= lo else (255 if m >= hi else int((m - lo) * 255 / (hi - lo)))
            px[x, y] = (r, g, b, a)
    return im
def cinza(im):
    g = im.convert('L').point(lambda v: min(255, int(v * 1.25)))
    return Image.merge('RGB', (g, g, g))
saida = {}
def salvar(nome, im, desc):
    p = os.path.join(OUT, nome + '.png')
    im.save(p)
    saida[nome] = {'arquivo': p, 'desc': desc}

salvar('logo', abrir('01_Logo_Magic_Era.png'), 'Logo MAGIC ERA')
salvar('menu', abrir('02_Menu_Principal.png'), 'Menu principal')
salvar('retrato', abrir('03_HUD_Jogador.png').crop((14, 4, 164, 152)), 'Retrato do HUD')
mag = abrir('04_Painel_Magias.png')
caixas = [(28, 85, 102, 160), (116, 85, 192, 160), (205, 85, 280, 160), (293, 85, 370, 160), (28, 172, 102, 248), (116, 172, 192, 248), (205, 172, 280, 248)]
for i, c in enumerate(caixas, 1):
    ic = mag.crop(c)
    salvar('magia%d' % i, ic, 'Ícone de magia %d' % i)
    salvar('magia%d_cinza' % i, cinza(ic), 'Ícone de magia %d (cinza)' % i)
salvar('mapa', abrir('05_Mapa_Reino_Aurelia.png').crop((12, 36, 446, 340)), 'Mapa do Reino de Aurélia')
inv = abrir('06_Inventario_Equipamentos.png')
for nome, c in {'item_arma': (43, 92, 101, 150), 'item_armadura': (112, 92, 170, 150), 'item_capa': (432, 74, 518, 150),
                'item_botas': (248, 92, 306, 150), 'item_acessorio': (318, 228, 366, 268), 'item_livro': (43, 292, 101, 345),
                'item_bau': (112, 292, 170, 345)}.items():
    salvar(nome, alfa(inv.crop(c), 30, 75), 'Ícone ' + nome)
ef = abrir('07_Efeitos_Magicos.png')
for nome, c in {'ef_onda': (15, 30, 108, 160), 'ef_vortice': (113, 30, 212, 160), 'ef_gelo': (228, 40, 312, 160),
                'ef_circulo': (328, 38, 408, 158), 'ef_pilar': (410, 28, 482, 160), 'ef_corte': (485, 30, 562, 160)}.items():
    salvar(nome, alfa(ef.crop(c), 35, 120), 'Efeito ' + nome)
ico = abrir('08_Icones_Insignias_Moedas.png')
for i, c in enumerate([(10, 4, 64, 72), (66, 4, 122, 72), (123, 4, 180, 72), (183, 4, 240, 72), (243, 4, 302, 72), (303, 4, 364, 72)], 1):
    salvar('insignia%d' % i, alfa(ico.crop(c), 30, 70), 'Insígnia %d' % i)
for nome, c in {'moeda': (13, 88, 62, 150), 'pergaminho': (168, 88, 217, 150), 'bolsa': (214, 88, 264, 150), 'presente': (313, 88, 364, 150)}.items():
    salvar(nome, alfa(ico.crop(c), 30, 70), 'Ícone ' + nome)
salvar('grimorio', abrir('09_Grimorio.png').crop((10, 38, 215, 168)), 'Grimório')
per = abrir('10_Personagens_Referencia.png')
for i, (a, b) in enumerate([(28, 92), (96, 160), (166, 230), (234, 298), (298, 361)], 1):
    salvar('lider%d' % i, per.crop((a, 0, b, 96)), 'Líder %d' % i)
for n, f in {'cenario_vila': '11_Cenario_Vila.png', 'cenario_castelo': '12_Cenario_Castelo.png', 'cenario_floresta': '13_Cenario_Floresta.png',
             'cenario_gelo': '14_Cenario_Gelo.png', 'cenario_vulcao': '15_Cenario_Vulcao.png'}.items():
    salvar(n, abrir(f), 'Cenário ' + n)
json.dump(saida, open(os.path.join(OUT, 'lista.json'), 'w'), ensure_ascii=False, indent=1)
print(len(saida), 'images')
