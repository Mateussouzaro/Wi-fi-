"""quadros.py — as duas pinturas do hotel: modela a cena em 3D, renderiza e repinta a óleo. Story: FACELESS-KIT

blender -b -t 2 --python quadros.py -- hotel  saida.png 1024x607 [amostras]
blender -b -t 2 --python quadros.py -- retrato saida.png 704x1024 [amostras]
python3 quadros.py pinta hotel|retrato entrada.png saida.png
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))


# ------------------------------------------------------------------------------------------------ modelos (dentro do Blender)
def modelos():
    from kit_base import X, Y, Z, mov, peca, rot
    from kit_util import emblema3d, oco, prisma

    PEDRA, ARD = "#A79F8C", "#3A3F48"

    def janela(p, x, z, l, a, y, acesa, r, arco=False):
        """Vão com fundo, vidro, caixilho em cruz, peitoril e verga."""
        x0, x1, z0, z1 = x - l / 2, x + l / 2, z, z + a
        with p.cor("#5B4A40"):
            oco(p, "madeira_pintada", x0, x1, y - .9, y, z0, z1, "y+")
        if acesa:
            p.placa("luz", x0, x1, z0, z1, y - .55)
            with p.cor("#6A3B30"):  # cortinas contra a luz
                for s in (-1, 1):
                    k = l * r.uniform(.12, .30)
                    p.placa("tecido_cortina", *sorted((x + s * l / 2, x + s * (l / 2 - k))), z0, z1, y - .5)
        else:
            with p.cor("#1C2430"):
                p.placa("porcelana", x0, x1, z0, z1, y - .55)
        with p.cor("#B8B2A0"):
            for a_, b_, c_, d_ in ((x0, x0 + .28, z0, z1), (x1 - .28, x1, z0, z1), (x - .11, x + .11, z0, z1), (x0, x1, z1 - .28, z1), (x0, x1, z0, z0 + .28), (x0, x1, z0 + a * .55 - .12, z0 + a * .55 + .12)):
                p.caixa("madeira_pintada", a_, b_, y - .52, y - .25, c_, d_, .02)
        with p.cor(PEDRA):
            p.caixa("marmore", x0 - .5, x1 + .5, y, y + .7, z0 - .55, z0, .08)
            p.caixa("marmore", x0 - .5, x1 + .5, y, y + .45, z1, z1 + .9, .08)
            p.caixa("marmore", x - .45, x + .45, y, y + .7, z1 - .05, z1 + 1.35, .08)

    def corpo(p, x0, x1, y, zs, colunas, r, l=3.6, a=7.4, pula=()):
        """Pano de parede de tijolo com fileiras de janelas."""
        vaos, js = [], []
        for i, z in enumerate(zs):
            for x in colunas:
                if (i, x) in pula:
                    continue
                vaos.append((x - l / 2, x + l / 2, z, z + a))
                js.append((x, z))
        p.placa("tijolo", x0, x1, 0, 50, y, vaos)
        for x, z in js:
            janela(p, x, z, l, a, y, r.random() < .24, r)

    @peca("_fachada")
    def fachada(p):
        r = p.r
        W, C = 48, 15
        zs = (3.2, 15.4, 27.4, 39.0)
        corpo(p, -W, -C, 0, zs, [-43, -36, -29, -22], r)
        corpo(p, C, W, 0, zs, [22, 29, 36, 43], r)
        corpo(p, -C, C, 6, zs, [-9.5, 0, 9.5], r, 4.2, 7.8, {(0, 0), (0, -9.5), (0, 9.5)})
        for s in (-1, 1):
            p.poly("tijolo", [(s * C, 0, 0), (s * C, 6, 0), (s * C, 6, 50), (s * C, 0, 50)][::(1 if s > 0 else -1)], (s, 0, 0))
            p.poly("tijolo", [(s * W, -30, 0), (s * W, 0, 0), (s * W, 0, 50), (s * W, -30, 50)][::(1 if s > 0 else -1)], (s, 0, 0))
        with p.cor(PEDRA):
            for x0, x1, y in ((-W, -C, 0), (C, W, 0), (-C, C, 6)):
                p.caixa("marmore", x0 - .3, x1 + .3, y, y + 1.0, 0, 2.2, .1)
                for z, h, d in ((13.2, .9, .7), (25.4, .6, .5), (37.0, .6, .5)):
                    p.caixa("marmore", x0 - d, x1 + d, y, y + d, z, z + h, .08)
                p.perfil("marmore", [(x1 + 1.2, y, 48.6), (x0 - 1.2, y, 48.6)], [(0, 0), (0, .5), (.5, .6), (.9, 1.3), (1.5, 1.5), (1.7, 2.2), (2.2, 2.3), (2.3, 0)], Y)
                n = int((x1 - x0) / 1.7)
                for k in range(n):  # dentículos
                    x = x0 + (k + .5) * (x1 - x0) / n
                    p.caixa("marmore", x - .35, x + .35, y + .4, y + 1.2, 48.1, 48.9, .03)
            for x, y in ((-W, 0), (W, 0), (-C, 6), (C, 6)):  # cunhais
                for k in range(16):
                    l = 1.6 if k % 2 else 1.1
                    p.caixa("marmore", x - l, x + l, y - .2, y + .28, 2.4 + 2.9 * k, 2.4 + 2.9 * k + 2.5, .06)
        # mansarda de ardósia, águas-furtadas, cumeeira e chaminés
        with p.cor(ARD):
            for x0, x1, y, h in ((-W, -C, 0, 13), (C, W, 0, 13), (-C, C, 6, 17)):
                e = 3.0
                a = [(x1, y + 1.0, 51), (x0, y + 1.0, 51), (x0 + (e if x0 != C else 0), y - 7, 51 + h), (x1 - (e if x1 != -C else 0), y - 7, 51 + h)]
                p.poly("madeira_velha", a, (0, 1, .5))
                for s, x in ((-1, x0), (1, x1)):
                    q = [(x, y + 1.0, 51), (x, y - 26, 51), (x - s * e, y - 26, 51 + h), (x - s * e, y - 7, 51 + h)]
                    p.poly("madeira_velha", q if s > 0 else q[::-1], (s, 0, .3))
        for x, y in [(c, 0) for c in (-40, -29, 29, 40)] + [(-7.5, 6), (7.5, 6)]:
            with p.em(mov(x, y - 1.8, 53)):
                with p.cor(ARD):
                    p.caixa("madeira_velha", -2.4, 2.4, -7, 1.6, 0, 6.2, .05)
                    prisma_t = [(-3.1, 6.0), (3.1, 6.0), (0, 9.4)]
                    p.poly("madeira_velha", [(3.1, 2.2, 6.0), (0, 2.2, 9.4), (0, -7, 9.4), (3.1, -7, 6.0)], (1, 0, 1))
                    p.poly("madeira_velha", [(0, 2.2, 9.4), (-3.1, 2.2, 6.0), (-3.1, -7, 6.0), (0, -7, 9.4)], (-1, 0, 1))
                with p.cor(PEDRA):
                    p.poly("marmore", [(a, 1.75, b) for a, b in prisma_t][::-1], (0, 1, 0))
                janela(p, 0, .6, 2.9, 4.7, 1.62, r.random() < .4, r)
        for x, y, h in ((-34, -12, 74), (-18, -14, 78), (19, -14, 78), (35, -12, 74)):
            p.caixa("tijolo", x - 2.2, x + 2.2, y - 1.5, y + 1.5, 50, h, .05)
            with p.cor(PEDRA):
                p.caixa("marmore", x - 2.7, x + 2.7, y - 2, y + 2, h, h + 1.2, .1)
            for k in (-1.1, 1.1):
                p.torno("tijolo", [(.7, h + 1.2), (.55, h + 3.6), (0, h + 3.6)], (x + k, y, 0), Z, 8)
        # medalhão do emblema no alto da torre central
        with p.cor(PEDRA):
            p.torno("marmore", [(0, -.4), (4.8, -.4), (4.8, .5), (4.1, .8), (3.9, .4), (0, .4)], (0, 7.2, 58.5), Y, 28)
        with p.em(mov(0, 7.7, 58.5)):
            emblema3d(p, "latao", 3.6, 0, 1, 5)
        p.tubo("ferro", [(-C + 3, -1, 68), (C - 3, -1, 68)], .16, 4)
        for k in range(17):
            x = -C + 3 + k * 1.5
            p.tubo("ferro", [(x, -1, 68), (x, -1, 69.6)], .10, 3)
        # portal: escada, colunas, cobertura e porta dupla acesa
        with p.cor(PEDRA):
            for k in range(4):
                p.caixa("marmore", -9.5 - 1.2 * k, 9.5 + 1.2 * k, 6, 15.5 + 1.2 * k, 2.2 - .55 * (k + 1), 2.2 - .55 * k, .08)
            for sx in (-1, 1):
                for x in (8.2, 5.4):
                    p.torno("marmore", [(1.0, 2.2), (1.0, 2.8), (.72, 3.2), (.62, 11.0), (.95, 11.6), (.95, 12.0)], (sx * x, 14.2, 0), Z, 14)
        with p.cor("#54262A"):
            p.caixa("madeira_pintada", -10.5, 10.5, 6, 16.2, 12.0, 14.4, .15)
        p.perfil("latao", [(10.6, 16.2, 14.2), (-10.6, 16.2, 14.2)], [(0, 0), (0, .3), (.5, .5), (.6, 0)], Y)
        p.placa("luz", -3.0, 3.0, 2.2, 11.2, 6.35)
        for x0, x1 in ((-3.4, -2.7), (2.7, 3.4), (-.35, .35)):
            p.caixa("mogno", x0, x1, 6.3, 6.9, 2.2, 11.8, .06)
        for s in (-1, 1):
            p.caixa("mogno", *sorted((s * .3, s * 2.9)), 6.4, 6.8, 2.2, 5.2, .06)
            janela(p, s * 9.5, 3.4, 3.8, 7.0, 6, True, r)
            for k in (4.6, 7.2):
                p.caixa("mogno", *sorted((s * .3, s * 2.9)), 6.4, 6.7, k + 1.8, k + 2.1, .03)

    @peca("_terreno")
    def terreno(p):
        r = p.r
        with p.cor("#4A4E38"):
            n, m = 26, 14
            G = [[(-130 + 260 * i / n, 6 + 104 * j / m, (0 if j < 2 else .5 * math.sin(i * 1.3) * math.cos(j * .9)) - .05 * j) for j in range(m + 1)] for i in range(n + 1)]
            p.malha("reboco_podre", G)
        with p.cor("#8B8474"):
            G = [[(s * (6.5 + 4.5 * (j / 8) ** 2) + 5 * math.sin(j * .5) * (j / 8), 16 + 11 * j, .75 - .05 * j) for j in range(9)] for s in (-1, 1)]
            p.malha("cimento", G)

        def galho(P, d, L, R, n):
            d = d / np.linalg.norm(d)
            Q = [P + d * L * k / 3 + np.array([r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.4, .6)]) * L * .07 * k for k in range(4)]
            with p.cor("#3B342E"):
                p.tubo("madeira_velha", [tuple(q) for q in Q], R, 5 if n > 3 else 3, False, raios=[R * (1 - .14 * k) for k in range(4)])
            if n:
                for _ in range(3 if n > 2 else 2):
                    e = d + np.array([r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.25, .9)]) * .85
                    galho(Q[r.choice((2, 3))], e, L * r.uniform(.60, .80), R * .56, n - 1)

        for x, y, L in ((-66, 34, 19), (60, 26, 16), (-44, 62, 13), (76, 60, 22)):
            galho(np.array([x, y, -1.0]), np.array([r.uniform(-.1, .1), 0, 1.0]), L, L * .075, 5)
        # muro baixo, grade de ferro e pilares do portão com lampiões
        for s in (-1, 1):
            with p.cor("#8A8474"):
                p.caixa("marmore", *sorted((s * 13, s * 110)), 82, 84, -1, 2.6, .1)
            for k in range(46):
                x = s * (14.6 + 1.7 * k)
                p.tubo("ferro", [(x, 83, 2.4), (x, 83, 9.2)], .14, 4)
                p.torno("ferro", [(.02, 9.1), (.30, 9.5), (0, 10.4)], (x, 83, 0), Z, 4)
            for z in (3.4, 8.4):
                p.tubo("ferro", [(s * 13, 83, z), (s * 94, 83, z)], .12, 4)
            p.caixa("tijolo", *sorted((s * 10.4, s * 13.8)), 81.2, 84.8, -1, 10.6, .08)
            with p.cor("#A79F8C"):
                p.caixa("marmore", *sorted((s * 10.0, s * 14.2)), 80.8, 85.2, 10.6, 11.6, .12)
            p.torno("ferro", [(.5, 11.6), (.2, 12.0), (.2, 12.8), (.75, 13.0)], (s * 12.1, 83, 0), Z, 6)
            p.torno("luz", [(.55, 13.0), (.85, 15.0), (.2, 15.1)], (s * 12.1, 83, 0), Z, 6)
            p.torno("ferro", [(1.1, 15.0), (.5, 15.9), (0, 16.6)], (s * 12.1, 83, 0), Z, 6)

    @peca("_busto")
    def busto(p):
        """Fundador do hotel em meio corpo: paletó, colete, gravata-borboleta, corrente e alfinete."""
        def loft(mat, aneis, n=28, tampa=False):
            G = []
            for i in range(n + 1):
                a = 2 * math.pi * i / n
                G.append([(cx + rx * math.copysign(abs(math.cos(a)) ** e, math.cos(a)), cy + ry * math.copysign(abs(math.sin(a)) ** e, math.sin(a)), z) for z, rx, ry, cx, cy, e in aneis])
            p.malha(mat, np.array(G))

        with p.cor("#26242A"):
            loft("lona", [(-5.6, 1.62, .95, 0, 0, .9), (-2.6, 1.66, 1.0, 0, 0, .9), (-1.4, 1.80, 1.02, 0, 0, .85), (-.72, 1.86, .92, 0, -.02, .85), (-.38, 1.62, .74, 0, -.06, .9), (-.12, .98, .58, 0, -.08, 1), (.06, .60, .50, 0, -.04, 1)])
            for s in (-1, 1):  # braços
                p.tubo("lona", [(s * 1.15, -.05, -.86), (s * 1.62, -.03, -1.06), (s * 1.90, .02, -1.75), (s * 2.0, .14, -3.0), (s * 1.9, .40, -5.4)], .5, 16, False, raios=[.34, .50, .53, .47, .44])
        # camisa, colete, lapelas
        z = lambda x, zz: .56 + .50 * max(0, 1 - (x / 1.9) ** 2) - .30 * max(0, zz + .75) - .02
        chapa = lambda mat, pts, d, n=6: p.malha(mat, [[(a[0] + (b[0] - a[0]) * t, z(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) + d, a[1] + (b[1] - a[1]) * t) for t in np.linspace(0, 1, n)] for a, b in pts], None, True)
        with p.cor("#D8CFBC"):
            chapa("tecido_cama", [((-.44, .02), (.44, .02)), ((-.34, -.6), (.34, -.6)), ((-.16, -1.5), (.16, -1.5))], .03)
        with p.cor("#5E2A30"):
            chapa("tecido_cortina", [((-.62, -.75), (-.02, -1.55)), ((-.66, -1.6), (-.02, -2.2)), ((-.7, -5.3), (-.02, -5.5))], .035)
            chapa("tecido_cortina", [((.02, -1.55), (.62, -.75)), ((.02, -2.2), (.66, -1.6)), ((.02, -5.5), (.7, -5.3))], .035)
        for k in range(7):
            p.torno("latao", [(.055, 0), (.06, .03), (0, .05)], (.07, z(.07, -1.9 - .5 * k) + .05, -1.9 - .5 * k), Y, 8)
        with p.cor("#17161A"):
            for s in (-1, 1):
                chapa("lona", [((s * .40, .10), (s * .66, .02)), ((s * .52, -.42), (s * 1.06, -.42)), ((s * .60, -.62), (s * 1.18, -.70)), ((s * .55, -.78), (s * 1.02, -.92)), ((s * .34, -2.0), (s * .62, -2.2))], .10, 4)
                p.malha("lona", [[(s * (.05 + .36 * t), z(.3, -.1) + .20 + .05 * math.sin(t * 6), -.12 + q * (.05 + .13 * t)) for q in (-1, -.3, .3, 1)] for t in np.linspace(0, 1, 5)], None, True)
            p.torno("lona", [(0, -.05), (.09, -.04), (.09, .08), (0, .10)], (0, z(.3, -.1) + .20, -.12), Y, 9)
        p.tubo("latao", [(.10, z(.1, -2.3) + .06, -2.35), (.38, z(.38, -2.6) + .09, -2.72), (.68, z(.68, -2.3) + .07, -2.45)], .028, 5)
        with p.em(mov(-.80, z(-.8, -.62) + .14, -.62)):
            emblema3d(p, "latao", .15, 0, 0, 4)
        # pescoço, colarinho e cabeça
        pele = "#C49A7C"
        with p.cor(pele):
            p.torno("couro", [(.40, -.1), (.37, .25), (.40, .62)], (0, .10, 0), Z, 18)
        with p.cor("#DCD4C2"):
            p.torno("tecido_cama", [(.47, .0), (.45, .30), (.42, .31)], (0, .12, 0), Z, 20)
        n, m = 34, 26
        G = np.zeros((n + 1, m + 1, 3))
        for i in range(n + 1):
            a = 2 * math.pi * i / n
            for j in range(m + 1):
                t = math.pi * j / m
                x, y, zz = math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), -math.cos(t)
                k = .60 * (1 - .13 * max(0, -zz) ** 1.6)
                X_, Y_, Z_ = k * x, .72 * y * (1 - .10 * max(0, -zz)), .86 * zz
                if y > 0:  # rosto: testa, órbitas, nariz, boca, queixo
                    f = lambda x0, z0, sx, sz, q: q * math.exp(-((X_ - x0) / sx) ** 2 - ((Z_ - z0) / sz) ** 2)
                    Y_ += f(0, -.10, .10, .16, .16) + f(0, .02, .05, .14, .06) - f(.22, .08, .13, .08, .10) - f(-.22, .08, .13, .08, .10) + f(0, .20, .34, .06, .05) - f(0, -.36, .20, .03, .03) + f(0, -.62, .17, .12, .09) + f(0, -.30, .2, .05, .04)
                G[i, j] = (X_, Y_ + .10, Z_ + 1.36)
        with p.cor(pele):
            p.malha("couro", G)
            for s in (-1, 1):
                p.torno("couro", [(0, -.03), (.13, -.02), (.16, .03), (.11, .05), (0, .02)], (s * .60, .02, 1.32), (s, .35, 0), 10)
        with p.cor("#2B211B"):  # cabelo com risca, costeletas e bigode
            H = np.zeros((n + 1, 14, 3))
            for i in range(n + 1):
                a = 2 * math.pi * i / n
                f, l = math.sin(a), abs(math.cos(a))
                borda = 1.02 + .10 * math.cos(a) if f > .55 else 1.02 + (.55 - f) * 1.15 if f > -.2 else 1.92
                borda += .38 * math.exp(-((f - .18) / .16) ** 2) * l  # costeleta
                for j in range(14):
                    t = borda * (1 - j / 13)
                    e = 1.035 + .018 * math.sin(a * 9 + j * .8) + .055 * math.sin(math.pi * min(1, j / 9)) - .05 * math.exp(-((math.sin(t) * math.cos(a) - .34) / .05) ** 2) * (f > -.3)
                    H[i, j] = (.60 * e * math.sin(t) * math.cos(a), .10 + .72 * e * math.sin(t) * math.sin(a), 1.36 + .86 * e * math.cos(t))
            p.malha("couro", H, None, True)
            for s in (-1, 1):
                p.tubo("couro", [(s * .01, .93, 1.13), (s * .15, .91, 1.10), (s * .30, .80, 1.07), (s * .42, .64, 1.14)], .06, 7, False, raios=[.055, .075, .05, .010])


# ------------------------------------------------------------------------------------------------ render
def hotel(w, h, am):
    import bpy
    import kit_previa as V
    V.inicia(w, h, am, (.10, .13, .20), .55, .55, threads=2)
    bpy.context.scene.render.film_transparent = True
    V.poe("_fachada")
    V.poe("_terreno")
    V.luz("AREA", (-120, 90, 130), 900000, (.62, .74, 1), (0, 0, 24), tam=50)
    V.luz("AREA", (90, -60, 120), 500000, (.50, .62, 1), (10, 0, 50), tam=50)
    V.luz("POINT", (0, 11, 10.5), 5200, (1, .60, .28), raio=.8)
    for s in (-1, 1):
        V.luz("POINT", (s * 12.1, 80, 14.5), 5200, (1, .60, .28), raio=.8)
        V.luz("POINT", (s * 12.1, 88, 14.5), 2600, (1, .60, .28), raio=.8)
        V.luz("AREA", (s * 30, 9, 1.5), 2600, (1, .66, .36), (s * 30, 0, 26), tam=5)
    f = bpy.data.curves.new("letreiro", "FONT")
    f.body, f.size, f.extrude, f.align_x = "HOTEL BLACKWOOD", 2.15, .12, "CENTER"
    f.font = bpy.data.fonts.load("/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf")
    o = bpy.data.objects.new("letreiro", f)
    o.location, o.rotation_euler = (0, 16.35, 12.45), (math.pi / 2, 0, math.pi)
    o.data.materials.append(V.material("latao"))
    bpy.context.scene.collection.objects.link(o)
    V.luz("AREA", (0, 23, 9), 900, (1, .72, .42), (0, 16, 13.4), tam=8)
    V.camera((6.5, 128, 9.5), (-3, 0, 35), 24)


def retrato(w, h, am):
    import bpy
    import kit_previa as V
    V.inicia(w, h, am, (.05, .04, .03), .25, .55, threads=2)
    V.poe("_busto", giro=-14)
    for o in list(bpy.data.objects):  # tecidos e pele lisos: a textura vem das pinceladas
        for fim, cor, rug in (("C49A7C", (.50, .27, .165), .55), ("2B211B", (.030, .019, .012), .62), ("D8CFBC", (.62, .56, .45), .8), ("DCD4C2", (.62, .56, .45), .8)):
            if o.type == "MESH" and fim in o.name.upper():
                b = bpy.data.materials.new(fim)
                b.use_nodes = True
                q = b.node_tree.nodes["Principled BSDF"].inputs
                q["Base Color"].default_value, q["Roughness"].default_value = (*cor, 1), rug
                o.data.materials.clear()
                o.data.materials.append(b)
                for f in o.data.polygons:
                    f.use_smooth = True
    V.luz("AREA", (3.6, 5.2, 4.8), 620, (1, .80, .56), (0, .2, .8), tam=1.6)
    V.luz("AREA", (-5, 3.4, 1.0), 60, (.60, .72, 1), (0, 0, 0), tam=3)
    V.luz("AREA", (-3.4, -2.6, 3.2), 150, (1, .72, .46), (0, 0, .9), tam=1.4)
    V.luz("SPOT", (0, -2.2, -3.6), 170, (.80, .55, .32), (.3, -7, 1.0), raio=1, ang=75)
    m = bpy.data.meshes.new("fundo")
    m.from_pydata([(-14, -7, -9), (14, -7, -9), (14, -7, 12), (-14, -7, 12)], [], [(0, 1, 2, 3)])
    b = bpy.data.materials.new("fundo")
    b.use_nodes = True
    b.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.075, .058, .034, 1)
    b.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
    m.materials.append(b)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("fundo", m))
    V.camera((0, 12.6, -.20), (0, 0, -.62), 62)


# ------------------------------------------------------------------------------------------------ pintura (Python comum)
def ruido(r, h, w, oit=5, base=3):
    from scipy.ndimage import zoom
    s = np.zeros((h, w))
    for k in range(oit):
        n = base * 2 ** k
        g = r.standard_normal((n + 3, int(n * w / h) + 3))
        z = zoom(g, (h / n * 1.0, h / n * 1.0), order=3)[: h + 8, : w + 8]
        s += z[4:4 + h, 4:4 + w][:h, :w] * .5 ** k if z.shape[0] >= h + 4 and z.shape[1] >= w + 4 else 0
    return s / max(1e-6, np.abs(s).max())


def oleo(ref, r, camadas=((34, 11), (20, 7), (11, 4), (6, 2.2)), fino=.045):
    """Repinta por pinceladas da mais larga à mais fina, seguindo os contornos (Hertzmann, 1998)."""
    from PIL import Image, ImageDraw
    from scipy.ndimage import gaussian_filter as g, map_coordinates, sobel
    h, w, _ = ref.shape
    luma = ref @ [.3, .59, .11]
    gx, gy = sobel(g(luma, 2.0), 1), sobel(g(luma, 2.0), 0)
    a, b, c = g(gx * gx, 7), g(gx * gy, 7), g(gy * gy, 7)
    ang = .5 * np.arctan2(2 * b, a - c) + math.pi / 2  # ao longo do contorno
    tela = Image.fromarray((np.clip(ref.mean((0, 1)) * .8, 0, 1) * 255 * np.ones((h, w, 3))).astype("uint8"))
    for i, (L, W) in enumerate(camadas):
        alvo = np.stack([g(ref[..., k], W * .45) for k in range(3)], -1)
        cur = np.asarray(tela, float) / 255
        erro = g(np.abs(cur - alvo).sum(-1), W * .6)
        n = int(h * w / (L * W) * (5.0 if i == 0 else 4.2))
        ys, xs = r.integers(0, h, n), r.integers(0, w, n)
        ok = np.ones(n, bool) if i == 0 else erro[ys, xs] > fino * (1.0 if i < 3 else 1.25)
        d = ImageDraw.Draw(tela)
        for x, y in zip(xs[ok], ys[ok]):
            t = ang[y, x] + r.normal(0, .16)
            l, e = L * r.uniform(.6, 1.15), W * r.uniform(.7, 1.1)
            cor = alvo[y, x] * (1 + r.normal(0, .055)) + r.normal(0, .010, 3)
            u, v = np.array([math.cos(t), math.sin(t)]), np.array([-math.sin(t), math.cos(t)])
            f = r.normal(0, .10) * l
            P = [(-l / 2, -e * .32), (-l * .3, -e / 2), (l * .3, -e / 2 + f * .3), (l / 2, f * .5 - e * .2), (l / 2, f * .5 + e * .25), (l * .3, e / 2 + f * .3), (-l * .3, e / 2), (-l / 2, e * .32)]
            d.polygon([(x + q * u[0] + s * v[0], y + q * u[1] + s * v[1]) for q, s in P], fill=tuple(int(255 * max(0, min(1, k))) for k in cor))
    out = np.asarray(tela, float) / 255
    # cerdas: ruído arrastado ao longo da pincelada
    N = r.standard_normal((h, w))
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    acc, py, px, qy, qx = N.copy(), yy.copy(), xx.copy(), yy.copy(), xx.copy()
    cx, sy = np.cos(ang), np.sin(ang)
    for _ in range(7):
        py, px = py + sy, px + cx
        qy, qx = qy - sy, qx - cx
        acc += map_coordinates(N, [py, px], order=1, mode="reflect") + map_coordinates(N, [qy, qx], order=1, mode="reflect")
    acc /= acc.std()
    rel = g(acc, .5)
    luzrel = np.clip(.5 + (np.roll(rel, 1, 0) - np.roll(rel, -1, 0)) * .30, 0, 1) - .5
    return np.clip(out * (1 + .045 * acc[..., None]) + .035 * luzrel[..., None], 0, 1)


def velho(im, r, cel=26, forca=.42):
    """Verniz amarelado, craquelê, sujeira e bordas escuras."""
    from scipy.ndimage import gaussian_filter as g
    from scipy.spatial import cKDTree
    h, w, _ = im.shape
    yy, xx = np.mgrid[0:h, 0:w]
    m1, m2, m3 = ruido(r, h, w), ruido(r, h, w), ruido(r, h, w, 4, 5)
    pts = np.stack([r.uniform(0, h, h * w // cel ** 2), r.uniform(0, w, h * w // cel ** 2)], 1)
    q = np.stack([yy + 5 * m1 * 3, xx + 5 * m2 * 3], -1).reshape(-1, 2)
    d = cKDTree(pts).query(q, 2)[0]
    borda = (d[:, 1] - d[:, 0]).reshape(h, w)
    trinca = np.clip(1.35 - borda, 0, 1) * np.clip(.45 + 1.6 * m3, 0, 1)
    v = np.minimum(np.minimum(xx, w - xx) / w, np.minimum(yy, h - yy) / h)
    vin = .45 + .55 * np.clip(v * 7, 0, 1) ** .6
    suj = 1 - .30 * np.clip(m1 + .1, 0, 1) - .16 * np.clip(m2, 0, 1)
    o = im * np.array([1.02, .93, .74]) + np.array([.018, .012, .002])
    o = o * (vin * suj)[..., None]
    o = o * (1 - forca * trinca[..., None]) + .03 * g(trinca, 1.0)[..., None]
    return np.clip(o, 0, 1)


def ceu(h, w, r):
    """Céu de fim de noite: nuvens rasgadas, claridade fria atrás do telhado e lua velada."""
    y = np.linspace(0, 1, h)[:, None] * np.ones((1, w))
    x = np.linspace(0, 1, w)[None] * np.ones((h, 1))
    n = ruido(r, h, w, 6, 3) + .5 * ruido(r, h, w, 5, 7)
    lua = np.exp(-(((x - .77) * w / h) ** 2 + (y - .17) ** 2) / .020)
    disco = 1 / (1 + np.exp((np.hypot((x - .77) * w / h, y - .17) - .040) * 420))
    b = np.array([.055, .075, .105]) * (1 - y[..., None]) + np.array([.30, .29, .27]) * y[..., None]
    nuv = np.clip(.5 + .9 * n, 0, 1)[..., None]
    return np.clip(b * (.45 + 1.0 * nuv) + lua[..., None] * np.array([.42, .42, .36]) * (.4 + .6 * nuv) + disco[..., None] * np.array([.75, .72, .60]) * (.25 + .75 * nuv), 0, 1)


def riscos(im, r, cx, cy, rx, ry):
    """Rosto raspado com violência: tinta arrancada até a tela, cortes e lascas."""
    from PIL import Image, ImageDraw
    from scipy.ndimage import gaussian_filter as g
    h, w, _ = im.shape
    m = Image.new("L", (w, h), 0)
    cortes = Image.new("L", (w, h), 0)
    d, dc = ImageDraw.Draw(m), ImageDraw.Draw(cortes)
    for k in range(150):
        a = r.normal(-.95, .30) if r.random() < .68 else r.normal(.75, .30)
        L = rx * r.uniform(1.0, 2.5) if k < 120 else rx * r.uniform(2.4, 4.0)
        x, y = cx + r.normal(0, .42) * rx, cy + r.normal(0, .42) * ry
        c = r.normal(0, .10) * L
        P = []
        for t in np.linspace(-.5, .5, 14):
            q = c * (1 - 4 * t * t) + r.normal(0, .7)
            P.append((x + t * L * math.cos(a) - q * math.sin(a), y + t * L * math.sin(a) + q * math.cos(a)))
        for i in range(13):
            e = max(1, int(r.uniform(1.0, 5.2) * (1 - abs(i - 6) / 8) ** .7 * (1.0 if k < 120 else .45)))
            d.line([P[i], P[i + 1]], 255, e)
        if k % 25 == 0:
            for i in range(13):
                dc.line([P[i], P[i + 1]], 255, max(1, int(5 * (1 - abs(i - 6) / 7))))
    M = np.asarray(m, float) / 255
    n = ruido(r, h, w, 6, 24)
    yy, xx = np.mgrid[0:h, 0:w]
    miolo = np.clip(1.42 - np.hypot((xx - cx) / rx, (yy - cy) / ry) * 1.0 + .60 * n, 0, 1)
    M = np.clip(np.maximum(g(M, .7), (miolo > .60) * .94), 0, 1)
    trama = .5 + .25 * np.sin(xx * 2.1) + .25 * np.sin(yy * 2.1)
    fundo = np.array([.97, .88, .70]) * (.80 + .20 * trama[..., None]) * (.86 + .30 * n[..., None])
    ver = np.array([.33, .045, .035])
    mv = np.clip(ruido(r, h, w, 5, 10) * 2.6 - .30, 0, .88)[..., None]
    fundo = fundo * (1 - mv) + ver * mv
    som = np.clip(np.roll(np.roll(M, 3, 0), 2, 1) - M, 0, 1)
    bri = np.clip(np.roll(np.roll(M, -2, 0), -1, 1) - M, 0, 1)
    o = im * (1 - .75 * som[..., None]) + .22 * bri[..., None]
    o = o * (1 - M[..., None]) + fundo * M[..., None]
    c = g(np.asarray(cortes, float) / 255, .6)[..., None]
    return np.clip(o * (1 - c) + np.array([.015, .010, .008]) * c + .10 * np.clip(np.roll(c, -3, 0) - c, 0, 1), 0, 1)


def pinta(qual, ent, sai):
    from PIL import Image
    r = np.random.default_rng({"hotel": 31, "retrato": 77}[qual])
    I = np.asarray(Image.open(ent).convert("RGBA"), float) / 255
    ref = I[..., :3]
    h, w, _ = ref.shape
    if qual == "hotel":
        a = I[..., 3:]
        C = ceu(h, w, r)
        ref = np.clip(ref, 0, 1) * a + C * (1 - a)
        y = np.linspace(0, 1, h)[:, None, None]
        nev = np.clip(1 - np.abs(y - .80) / .20, 0, 1) * (.5 + .5 * ruido(r, h, w, 4, 4)[..., None])
        ref = ref * (1 - .34 * nev) + np.array([.30, .32, .33]) * .34 * nev
        im = velho(oleo(ref, r, ((26, 9), (14, 5), (8, 2.8), (4.5, 1.6)), .030), r, 24, .34)
    else:
        im = oleo(ref, r)
        im = riscos(im, r, w * .462, h * .243, w * .118, h * .112)
        im = velho(im, r, 24, .40)
    Image.fromarray((np.clip(im * (1.10 if qual == "hotel" else 1.12), 0, 1) * 255).astype("uint8")).save(sai)


if __name__ == "__main__":
    if "--" in sys.argv:
        import bpy
        a = sys.argv[sys.argv.index("--") + 1:]
        modelos()
        w, h = map(int, a[2].split("x"))
        {"hotel": hotel, "retrato": retrato}[a[0]](w, h, int(a[3]) if len(a) > 3 else 40)
        S = bpy.context.scene
        S.render.filepath = os.path.abspath(a[1])
        if S.render.film_transparent:
            S.render.image_settings.color_mode = "RGBA"
        bpy.ops.render.render(write_still=True)
    elif sys.argv[1] == "pinta":
        pinta(*sys.argv[2:5])
    elif sys.argv[1] == "envia":  # assets/modelos/imagens/*.png -> imagens.json
        import json
        aqui = os.path.dirname(os.path.abspath(__file__))
        sys.path.insert(0, os.path.join(aqui, "../materiais"))
        import enviar
        enviar.TEX = os.path.normpath(os.path.join(aqui, "../../assets/modelos/imagens"))
        sai = enviar.TEX + ".json"
        ids = json.load(open(sai)) if os.path.exists(sai) else {}
        for n in sorted(os.listdir(enviar.TEX)):
            if n.endswith(".png") and (n[:-4] not in ids or n[:-4] in sys.argv[2:]):
                _, i, estado = enviar.enviar(n)
                print(n, i, estado)
                if i:
                    ids[n[:-4]] = i
        json.dump(ids, open(sai, "w"), indent=1)
