"""cenas.py: os planos do trailer. Cada plano monta o cenário uma vez e acerta tudo em função do tempo.
blender -b --python marketing/trailer/cenas.py -- <plano> <pasta de saída> [--tam 720x1280] [--am 10] [--passo 2] [--quadros a:b] [--so n,n]
O filme é a 24 quadros por segundo. Saída: m%04d.json em todos (câmera, vento, relâmpagos, onde está cada coisa) e q%04d.exr (cor linear com alfa,
profundidade e número do objeto) a cada --passo quadros; monta.py faz os do meio. Story: LASTBUS-TRAILER"""
import json
import os
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[sys.argv.index("--") + 1:]
sys.argv = [sys.argv[0], "--", "x"]
sys.path.insert(0, AQUI)
from palco import *  # noqa: E402,F403
import palco as P  # noqa: E402
import vento as W  # noqa: E402

op = lambda n, d: ARGS[ARGS.index(n) + 1] if n in ARGS else d
ESTUDIO = os.environ.get("ESTUDIO", "/tmp/estudio")
LARG, ALT = map(int, op("--tam", "720x1280").split("x"))
LED = f"{ESTUDIO}/led.png"
BU = 9                                                        # a pista da direita da avenida
SOL = (.75, -.55, .10)


def clima(de, olha, t=3.0, luz=1.0, sol=2.6, **v):
    """céu do próprio tornado visto de `de`, e o sol baixo do lado certo. Devolve os números do vento para o plano."""
    M = (Vector(olha) - Vector(de)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    M.translation = de
    ceu_do_vento(W.faz(dict(M=[list(r) for r in M], fov=60, asp=1), t, **v), luz)
    if sol:
        d = Vector(v.get("sol", SOL)).normalized()
        V.luz("SUN", tuple(d * 200), sol, (1, .50, .20), (0, 0, 0), 4)
    return v


def clarao(t, *quando):
    """força do relâmpago no instante t: pancada dupla e rabo curto."""
    f = 0
    for a in quando:
        d = t - a
        if 0 <= d < .7:
            f = max(f, math.exp(-d * 26) + .75 * math.exp(-abs(d - .13) * 34) + .30 * math.exp(-d * 6))
    return f


def prova(S, cam):
    """conferência dos três: em pé, correndo, sentados e estendendo a mão."""
    v = clima((0, -20, 4), (0, 200, 60), pos=(-120, 700))
    V.luz("AREA", (-14, -14, 18), 5200, (.75, .85, 1), (0, 0, 4), 9)
    V.chao("asfalto", 400)
    bus = Onibus(led=LED, faroi=0)
    g = [Gente("dono"), Gente("convidado"), Gente("peixe")]
    ajusta("vidro", alfa=.16)
    sem_luz_propria()

    def q(t):
        k = int(t + .01)
        bus.poe(-3, 17, -58, porta=(1, .5), volante=60)
        for i, p in enumerate(g):
            u = (i - 1) * 3.6
            p.cara(("", "susto", "lado", "susto", "")[k % 5])
            if k == 0:
                p.pose(de_pe(u, 0, 180 + 18 * (1 - i)), t=t)
            elif k == 1:
                d, sobe = corrida(t + i * .11, 2.7)
                p.pose(de_pe(u, 0, 150, sobe), **d, vento=(.5, .9, .1), t=t + i)
            elif k == 2:
                p.pose(de_pe(u, 0, 180, 0, 2.0), pd=(88, 6, 86, 0), pe=(88, 6, 86, 0), bd=(46, 6, 0, 38), be=(46, 6, 0, 38), cab=(0, 25 * (i - 1), 0), vento=(.2, .2, 0), t=t)
            elif k == 3:
                p.pose(de_pe(u, 0, 180), tronco=(14, 0, 0), mao_d=(u - 1.5, -2.2, 5.4), mao_e=(u + 1.6, -.6, 3.2), pe_d=(u - .5, -.9, .5), pe_e=(u + .5, 1.1, .6), cab=(-8, 0, 0), vento=(-1, -.3, .2), t=t)
            else:
                p.pose(de_pe(u, 0, 0 + 20 * (1 - i)), vento=(.7, -.5, .1), t=t)
        cam.poe((0, -13.5, 5.2), (0, 0, 3.6), 36)
        return dict(vento=v)
    return 5, q


AMIGOS = ("dono", "convidado", "peixe")
RUA = lambda q: abs(q["u"]) < 27 and q["k"].startswith(("carro", "caminhao", "galhos", "entulho", "poste_caido", "arvore_caida", "cavalete", "cone"))


def pronto(molhado=True):
    ajusta("vidro", alfa=.16)
    if molhado:
        molha(.42, "asfalto", "asfalto_velho", "concreto_piso", "concreto", "calcada")
    sem_luz_propria()


def dirige(bus, p, volante=0, cab=(0, 0, 0), t=0.0, vento=(0, 0, 0), tronco=(6, 0, 0)):
    """senta p no banco do motorista com as duas mãos no volante."""
    W3_ = bus.M @ T3(-3.7, 19.86, 6.86) @ RX(28) @ RZ(volante)
    p.pose(bus.em(-3.7, 17.75, 5.92), tronco=tronco, cab=cab, pd=(82, 8, 58, 8), pe=(82, 10, 62, 4), mao_d=W3_ @ Vector((.98, .15, .16)), mao_e=W3_ @ Vector((-.98, .15, .16)), polo_d=(.9, -.6, -.7), polo_e=(-.9, -.6, -.7),
           vento=vento, t=t)


# ---------------------------------------------------------------- 1 a 3: a rodoviária
def estacao(S, cam, dur=3.3):
    """fim de tarde: os três, de costas, andam até o último ônibus; o letreiro acende."""
    v = clima((56, 40, 6), (54, -400, 160), t=1, sol=2.2, pos=(-60, -1500), forca=0, saia=0)
    cidade((-60, 190), (-330, 110), tira=RUA)
    bus = Onibus(led=LED, faroi=17000)
    g = [Gente(k) for k in AMIGOS]
    raio = Luz("SUN", (-40, -200, 160), 9, (.70, .82, 1), (0, 0, 0), 3)
    pronto()

    def q(t):
        k = 0 if t < 1.25 else .55 if t < 1.33 else .08 if t < 1.42 else 1
        bus.poe(53.6, -19, porta=(suave(2.1, 2.95, t), 0))
        bus.acende(k, k, .55 + .45 * k)
        c = clarao(t, .35)
        raio.forca(c * .5)
        for i, (p, du, dv, fase) in enumerate(zip(g, (0, -3.4, 3.5), (0, -2.2, -3.0), (0, .13, .21))):
            anda = 6.2 * (t - .35 * suave(1.35, 2.6, t) * (t - 1.35)) if t > 1.35 else 6.2 * t
            d, s = andar(t + fase, 3.3)
            d["cab"] = (-6, {0: 14 * suave(.5, 1, t) * (1 - suave(1.2, 1.7, t)), 1: 0, 2: 20 * (1 - suave(1.1, 1.5, t))}[i], 0)
            p.pose(de_pe(56.2 + du, 32 + dv - anda, 180, s), **d, vento=(.10, -.22, .02), t=t + i)
        cam.poe((56.6 + .3 * t, 47.5 - 4.4 * t, 7.0 - .25 * t), (54.6, 0, 8.6 + .2 * t), 52, .3 * treme(t * .3, 2))
        return dict(vento=dict(v, raio=[(-300, -1300, 520, 2.2e5 * c)] if c > .01 else []), t0=1, chuva=0, cor=dict(expo=.7))
    return dur, q


def olhar(S, cam, dur=2.55):
    """de frente: o chão treme, o clarão, e os três olham para cima."""
    v = clima((55, 4, 5), (55, 200, 60), t=1, luz=.8, sol=3.4, pos=(-10, -640), esc=1.45, ceu0=(.13, .10, .085), ceu1=(.045, .062, .072))
    V.luz("AREA", (69, 24, 9), 3800, (1, .50, .20), (55, 14, 5), 6)
    vo = Voando(26, ((38, -14, 1), (72, 34, 18)), (2, 26, 2), 3, (.18, .42))
    cidade((-50, 190), (-50, 420), tira=RUA)
    g = [Gente(k) for k in AMIGOS]
    raio = Luz("SUN", (20, -200, 170), 16, (.70, .82, 1), (0, 0, 0), 3)
    V.luz("AREA", (62, -2, 12), 2600, (.74, .86, 1), (55, 14, 5), 9)
    pronto()

    def q(t):
        c = clarao(t, .72, 1.95)
        raio.forca(c)
        s = suave(.78, 1.0, t)
        for i, (p, u, w, gi) in enumerate(zip(g, (55.2, 52.75, 57.75), (12.6, 15.3, 15.7), (180, 176, 184))):
            p.cara("susto" if t > .84 + .07 * i else ("", "lado", "")[i])
            olha = (-20 * s + 1.5 * treme(t, i) * s, (26 * (1 - s), 0, -22 * (1 - s))[i], 0)
            f = .55 * suave(.7, 1.5, t)
            p.pose(de_pe(u, w + .25 * s, gi, -.03 * s), tronco=(-5 * s, 0, 0), cab=olha, bd=(6 + 16 * s, 6 + 6 * s, 0, 12 + 26 * s), be=(6 + 12 * s, 6 + 6 * s, 0, 12 + 30 * s),
                   vento=(.18 * f, -.95 * f, .12 * f), t=t + i)
        vo.poe(t + 2 * suave(.6, 1.4, t))
        cam.poe((55.25 + .05 * treme(t, 3), 1.2 + 1.0 * t, 4.9 + .06 * treme(t, 5) * (.3 + c)), (55.25, 14, 4.75 + .15 * s), 47, .8 * treme(t * .6, 7) * s)
        return dict(vento=dict(v, raio=[(60, -420, 500, 1.5e6 * c)] if c > .01 else []), t0=1)
    return dur, q


def devorador(S, cam, dur=3.05):
    """a revelação: no fim da avenida, O Devorador enche o céu."""
    a = 150
    v = clima((9, a + 30, 3), (0, a - 600, 200), t=6, sol=2.4, pos=(-14, a - 560), esc=1.42)
    cidade((-170, 170), (a - 560, a + 60), tira=RUA)
    g = [Gente(k) for k in AMIGOS]
    raio = Luz("SUN", (-60, -200, 130), 12, (.70, .82, 1), (0, 0, 0), 3)
    vo = Voando(54, ((-140, a - 330, 14), (150, a - 20, 150)), (62, -14, 6), 4, (.8, 2.4))
    pronto()

    def q(t):
        c = clarao(t, .30, 1.62)
        raio.forca(c)
        for i, (p, u, w, gi) in enumerate(zip(g, (8.4, 4.6, 12.3), (a, a + 1.3, a + 1.6), (180, 176, 186))):
            passo = suave(1.5, 2.2, t) * (1.5 + .5 * i)
            p.pose(de_pe(u, w + passo, gi, 0), tronco=(-7, 0, 0), cab=(-24 + 1.2 * treme(t, i), 0, 0), bd=(10, 16, 0, 30), be=(12, 16, 0, 34), pd=(-14 * suave(1.5, 1.8, t), 3, 10, 0), pe=(12, 3, 6, 0),
                   vento=(.35, -1.0, .15), t=t + i)
        vo.poe(t)
        k = suave(0, 2.0, t)
        cam.poe((8.9 + .06 * treme(t, 3), a + 15.5 + .9 * t, 1.7 + .06 * treme(t, 5)), entre((7.5, a - 30, 9), (2, a - 420, 205), k), 68, 1.0 * treme(t * .5, 7))
        return dict(vento=dict(v, raio=[(150, a - 470, 560, 2.6e6 * c), (-240, a - 700, 520, 1.4e6 * clarao(t, 1.62))] if c > .01 else []), t0=6, chuva=.35,
                    corisco=[dict(t=.30, de=(170, a - 560, 560), ate=(120, a - 520, 0), sem=5), dict(t=1.62, de=(-230, a - 640, 600), ate=(-190, a - 600, 0), sem=9)])
    return dur, q


# ---------------------------------------------------------------- 4: entrar correndo
def embarque(S, cam, dur=1.5):
    """de dentro do ônibus: os três pulam pela porta; o último vem de cara na câmera."""
    v = clima((56, 0, 6), (90, 20, 6), t=8, sol=2.4, pos=(4, -420), esc=1.4)
    cidade((40, 190), (-80, 90))
    bus = Onibus(led=LED, faroi=0, dentro=800)
    g = [Gente(k) for k in AMIGOS]
    pronto()

    def q(t):
        bate = max(math.exp(-max(0, t - a) * 6) * (t > a) for a in (.36, .79, 1.22))
        bus.poe(53.6, -19, porta=(1, 0), cai=-.9 * bate, mergulha=.2 * bate)
        for i, p in enumerate(g):
            x = 15.0 - 15.5 * (t - .43 * i + .42)
            z = 3.9 * suave(8.2, 4.2, x)
            d, s = corrida(t + i * .15, 3.7)
            y, gi = 18.5, 90
            if x < 2.4:                                       # já dentro: cada um para o seu lado
                k = 2.4 - x
                x, y, gi = ((2.4 - .80 * k, 18.5 + .16 * k, 84), (2.4, 18.5 - k, 176), (2.4 - .55 * k, 18.5 - .60 * k, 132))[i]
            p.cara("susto")
            p.pose(bus.em(x, y, z + 2.36 + s, gi), **d, vento=(-.5, -.5, .1), t=t + i)
        cam.poe(bus @ (-1.5 + .1 * treme(t, 1), 14.5, 8.2 + (.05 + .12 * bate) * treme(t, 2)), bus @ (5.4, 18.7, 6.5), 66, 3 + 2 * treme(t, 3))
        return dict(vento=v, t0=8, chuva=.3, cor=dict(expo=.6))
    return dur, q


def pneu(S, cam, dur=1.0):
    """a roda patina no asfalto molhado, pega, e o ônibus arranca."""
    a = 150
    v = clima((20, a - 10, 2), (6, a + 60, 6), t=9, sol=3.0, pos=(-14, a - 420), esc=1.4)
    cidade((-120, 120), (a - 60, a + 330), tira=RUA)
    bus = Onibus(led=LED, faroi=16000)
    V.luz("AREA", (BU + 19, a - 4, 11), 4200, (.74, .86, 1), (BU + 6, a - 11, 1.5), 6)
    V.luz("AREA", (BU + 12, a - 30, 4), 2600, (1, .52, .20), (BU + 6, a - 11, 2), 4)
    pronto()

    def q(t):
        dv = 15 * max(0, t - .22) ** 2
        bus.poe(BU, a + dv, mergulha=2.0 * suave(.12, .4, t), cai=.4 * treme(t, 2))
        gira = math.degrees((dv + 13 * t) / 1.75)
        for eixo, o, x, y in bus.rodas:
            if y < 0:
                o.matrix_local = RX(-gira if x > 0 else gira)
        cam.poe((BU + 13.4, a - 16.0 + dv * .25, 1.0 + .06 * treme(t, 1)), (BU + 6, a - 10.6 + dv * .55, 3.0), 52, -7 + 2 * treme(t, 2))
        return dict(vento=v, t0=9, chuva=.4, agua=dict(p=[BU + 6.2, a - 12.6 + dv, .15], forca=1.0 - .4 * t, vel=[0, 30 * max(0, t - .22), 0]), cor=dict(expo=.10))
    return dur, q


# ---------------------------------------------------------------- 5 a 7: na estrada
def volante(S, cam, dur=2.0):
    """dentro, na frente: um dirige, um aponta e grita, o outro joga os braços para cima; a cidade passa pelas janelas."""
    v0, vel = 330, 58
    v = clima((9, v0 + 40, 9), (9, 0, 60), t=12, sol=2.6, pos=(-30, -40), esc=1.15)
    cidade((-150, 150), (40, v0 + 190), tira=RUA)
    bus = Onibus(led=LED, faroi=0, dentro=520)
    frente = Luz("AREA", (-1.6, 24.5, 9.0), 420, (.62, .78, 1), (-2.4, 16, 8), 2.4, 60, bus.no)
    g = [Gente(k) for k in AMIGOS]
    raio = Luz("SUN", (60, 200, 90), 9, (.70, .82, 1), (0, 0, 0), 3)
    pronto()

    def q(t):
        y = v0 + vel * t
        vira = 38 * math.sin(t * 3.4)
        bus.poe(BU + 1.2 * math.sin(t * 1.7), y, -1.2 * math.cos(t * 1.7), .10 * treme(t, 1), 1.6 * math.sin(t * 3.4) + .5 * treme(t, 2), .5 * treme(t, 3), volante=vira)
        bal = 5 * math.sin(t * 3.4 + .5)
        raio.forca(clarao(t, 1.0))
        g[0].cara("susto")
        olha = suave(.85, 1.05, t) * (1 - suave(1.45, 1.62, t))
        dirige(bus, g[0], vira, cab=(2 + 2 * treme(t, 4), -16 - 26 * olha, -bal * .5), t=t, vento=(0, -.12, .03), tronco=(9 + 2 * treme(t, 5), 0, -bal * .5))
        g[2].cara("susto")
        aponta = suave(.55, .75, t)
        g[2].pose(bus.em(-1.15, 15.7, 6.32 + .06 * treme(t, 6), 6), tronco=(15, 6, bal * .8), cab=(-8, 4, bal * .4), bd=(78 * aponta + 20, 4, 0, 16 * (1 - aponta) + 6 + 4 * treme(t, 7)), mao_e=bus @ (-2.55, 16.6, 8.7), pd=(16, 10, 24, 0), pe=(-6, 12, 14, 0), t=t, vento=(.05, -.1, 0))
        g[1].cara("susto")
        g[1].pose(bus.em(-2.55, 11.4, 6.32 + .06 * treme(t, 8), 8), tronco=(8, 0, -bal), cab=(-4, 6 * treme(t, 9), bal * .5), bd=(166 + 8 * treme(t, 5), 16, 0, 22 + 10 * treme(t, 6)), be=(164 + 8 * treme(t, 7), 18, 0, 24 + 10 * treme(t, 4)), pd=(6, 12, 14, 0), pe=(10, 12, 18, 0), t=t, vento=(0, -.1, 0))
        cam.poe(bus @ (-1.1 + .05 * treme(t, 9), 22.5, 8.9 + .06 * treme(t, 11)), bus @ (-2.95, 15.6, 7.85), 82, 1.4 * treme(t * .7, 12) + bal * .3)
        return dict(vento=v, t0=12, chuva=0, cor=dict(expo=.5))
    return dur, q


def fuga(S, cam, dur=4.55):
    """a perseguição: o ônibus vem para a câmera com o tornado atrás; um carro cai do céu ao lado e ele desvia."""
    v0, vel = 430, 58
    v = clima((9, v0 + 60, 6), (-20, v0 - 300, 120), t=20, sol=2.8, pos=(-96, v0 - 540), esc=1.5)
    cidade((-170, 170), (v0 - 200, v0 + vel * dur + 120), tira=RUA)
    bus = Onibus(led=LED, faroi=6500)
    vo = Voando(60, ((-60, -170, 5), (64, 70, 70)), (30, 34, 3), 8, (.6, 1.6))
    fo = Voando(16, ((-26, -90, 1), (30, 40, 16)), (24, 66, 1), 5, (.35, .7))
    carro = solto("carro_picape")
    raio = Luz("SUN", (-80, -160, 120), 11, (.70, .82, 1), (0, 0, 0), 3)
    pronto()
    cai = 2.0                                                 # o carro bate no chão (uma batida da música)
    alvo = (-3.2, v0 + vel * cai + 13)

    def q(t):
        y = v0 + vel * t
        foge = suave(1.70, 2.45, t)
        u = BU + 1.0 * math.sin(t * 1.5) + 8.5 * foge
        gi = -8.0 * math.sin(math.pi * foge) - 1.0 * math.cos(t * 1.5)
        bus.poe(u, y, gi, .08 * treme(t, 1), -4.6 * math.sin(math.pi * foge) + .6 * treme(t, 2), .6 * treme(t, 3) - .8 * math.sin(math.pi * foge), volante=gi * 6)
        c = clarao(t, .55, 3.1)
        raio.forca(c)
        d = t - cai                                           # o carro: arco pelo céu, bate, quica e rola
        if d < 0:
            carro.matrix_world = T3(alvo[0] + 17 * d, alvo[1] + 84 * d, 2.6 - 33 * d - 7 * d * d) @ RZ(30 + 80 * d) @ RX(64 + 250 * d) @ RY(90 * d) @ T3(0, 0, -3)
        else:
            q1 = min(d, 1.5)
            carro.matrix_world = T3(alvo[0] - 3 * q1, alvo[1] + 40 * q1 * (1 - .30 * q1), 2.6 + abs(math.sin(q1 * 5.0)) * 5.5 * math.exp(-q1 * 2.2)) @ RZ(30 + 40 * q1) @ RX(64 + 330 * q1 * (1 - .28 * q1)) @ RY(20 * q1) @ T3(0, 0, -3)
        vo.poe(t, (0, y, 0))
        fo.poe(t, (0, y + 14, 0))
        cv = v0 + vel * t * .90 + 58 - 2.0 * t
        bate = math.exp(-max(0, t - cai) * 5) * (t > cai)
        cam.poe((3.2 + 1.0 * math.sin(t * .9) + .10 * treme(t, 4) - .8 * foge, cv, 2.7 + (.10 + .5 * bate) * treme(t, 5)), (u * .30 + 1.6, y + 4, 13.4 - 2.6 * foge), 62, 1.2 * treme(t * .5, 6) + 3 * bate * treme(t, 7))
        return dict(vento=dict(v, pos=(-96 + 3 * t, v0 - 540 + (vel + 12) * t), raio=[(120, y - 420, 520, 1.6e6 * c)] if c > .01 else []), t0=20, chuva=.55, corisco=[dict(t=.55, de=(130, v0 - 420, 560), ate=(96, v0 - 400, 0), sem=3)], faisca=dict(p=[alvo[0], alvo[1], .6], t=d) if d >= 0 else None)
    return dur, q


def vaca(S, cam, dur=3.05):
    """silêncio: uma vaca passa voando pela janela e as três cabeças acompanham."""
    v0, vel = 300, 30
    v = clima((-10, v0, 8), (30, v0 + 10, 8), t=30, sol=0, pos=(BU + 520, v0 + 40), esc=1.25)
    V.luz("SUN", (-160, -70, 60), 3.4, (1, .60, .32), (0, 0, 0), 4)
    cidade((-20, 150), (v0 - 60, v0 + 190), tira=RUA)
    bus = Onibus(led=LED, faroi=0, dentro=2200)
    g = [Gente(k) for k in ("dono", "peixe", "convidado")]
    boi = solto("vaca")
    vo = Voando(12, ((-20, -30, 1), (-13, 30, 20)), (0, -16, 1.5), 3, (.25, .5))
    pronto()

    def q(t):
        y = v0 + vel * t
        bus.poe(BU, y, 0, .04 * treme(t, 1), .3 * treme(t, 2), .2 * treme(t, 3))
        vy = 16.5 - 9.3 * t                                   # a vaca ao longo do ônibus
        boi.matrix_world = bus.em(-10.4, vy, 7.6 + .5 * math.sin(t * 2.2), 168 + 9 * t) @ RX(-16 + 10 * math.sin(t * 1.7)) @ RY(24 + 14 * t) @ T3(0, 0, -3.4)
        for i, (p, y0) in enumerate(zip(g, (9.9, 6.3, 2.7))):
            ang = math.degrees(math.atan2(vy + .5 - y0, 10.4 - 4.6))   # a frente deles é o lado de fora; + = para a frente do ônibus
            ang = max(-58, min(58, ang))
            fim = suave(2.2, 2.45, t)
            p.cara("susto" if t > (.55, .75, .95)[i] and t < 2.2 else ("", "", "")[i] if t < 2.2 else ("lado", "susto", "lado")[i])
            p.pose(bus.em(-3.9, y0, 6.32, 90), tronco=(13, 0, 0), cab=(-2, -ang * (1 - fim) + (20, 0, -20)[i] * fim, 0), mao_d=bus @ (-5.75, y0 + .95, 7.35), mao_e=bus @ (-5.75, y0 - .95, 7.35), t=t + i, vento=(0, -.12, 0))
        vo.poe(t, (BU, y, 0))
        cam.poe(bus @ (-28.0, 6.5 - .3 * t, 8.4), bus @ (-5, 6.3 - .25 * t, 9.4), 46, .25 * treme(t * .4, 4))
        return dict(vento=v, t0=30, chuva=.12, cor=dict(expo=.45))
    return dur, q


# ---------------------------------------------------------------- 8: a parada
def _posto(faz):
    bu, bv = -175.55, 1806.45
    v = clima((bu + 14, bv + 30, 5), (bu + 20, bv - 400, 100), t=40, sol=2.2, pos=(bu - 96, bv - 460), esc=1.15)
    cidade((bu - 120, bu + 150), (bv - 330, bv + 130), tira=lambda q: abs(q["u"] - bu) < 12 and abs(q["v"] - bv) < 70 and q["k"].startswith(("carro", "caminhao", "cone", "galhos")))
    for x in (-10, 8, 26):
        V.luz("AREA", (bu + 6 + x, bv + 4, 16.6), 1300, (.86, .95, 1), (bu + 6 + x, bv + 4, 0), 6)
    bus = Onibus(led=LED, faroi=12000, dentro=700)
    return bu, bv, v, bus


def bico(S, cam, dur=2.0):
    """abastecer: o bico no tanque, o olho no céu."""
    bu, bv, v, bus = _posto(0)
    p = Gente("convidado")
    m = mangueira()
    n = V.poe("item_galao")
    n.location = (bu + 10.4, bv + 11.6, .6)
    raio = Luz("SUN", (60, 200, 120), 10, (.70, .82, 1), (0, 0, 0), 3)
    V.luz("AREA", (bu + 17, bv + 17, 8), 1500, (.80, .90, 1), (bu + 9.5, bv + 6.5, 4), 5)
    vo = Voando(20, ((-34, -70, 2), (40, 8, 22)), (30, -8, 1), 6, (.35, .9))
    pronto()

    def q(t):
        c = clarao(t, .95)
        raio.forca(c)
        bus.poe(bu, bv, 0, .02 * treme(t, 1), .25 * treme(t, 2))
        olha = suave(1.0, 1.17, t)
        p.cara("susto" if olha > .4 else "lado" if .45 < t < .85 else "")
        mao = Vector((bu + 8.15, bv + 8.75, 3.35))
        p.pose(de_pe(bu + 9.75, bv + 6.2, 22, .55), tronco=(14 - 10 * olha, 4 - 14 * olha, 0), cab=(12 - 34 * olha, 4 - 36 * olha + 26 * suave(.40, .5, t) * (1 - suave(.82, .92, t)), 0), mao_d=mao + Vector((.35, -.2, .1)), mao_e=mao + Vector((-.05, -.5, .35)), pd=(-10, 8, 8, 0), pe=(14, 10, 16, 0),
               vento=(.45, -.75, .1), t=t)
        m(mao + Vector((.1, -.1, .1)), (bu + 12.6, bv - .5, 6.6), (1.6, -1.6, -2.6), (-.6, 1.2, 1.4))
        vo.poe(t, (bu, bv, 0))
        cam.poe((bu + 16.2 - .7 * t, bv + 17.8 - .5 * t, 2.7 + .05 * treme(t, 5)), (bu + 9.6, bv + 6.3, 4.9 + .3 * olha), 48, .7 * treme(t * .5, 6))
        return dict(vento=dict(v, raio=[(bu - 60, bv - 330, 480, 1.4e6 * c)] if c > .01 else []), t0=40, chuva=.45, corisco=[dict(t=.95, de=(bu - 30, bv - 420, 520), ate=(bu - 52, bv - 410, 0), sem=12)], cor=dict(expo=.45))
    return dur, q


def carga(S, cam, dur=2.3):
    """sobreviver: um corre com caixa demais, o outro vem atrás com o galão, o céu chega."""
    bu, bv, v, bus = _posto(1)
    v = dict(v, pos=(bu + 62, bv - 430), esc=1.0)
    a, b = Gente("peixe"), Gente("convidado")
    cx = solto("pallet_caixas")
    cai = [solto("item_agua"), solto("item_comida")]
    gal = solto("item_galao")
    raio = Luz("SUN", (30, -200, 120), 12, (.70, .82, 1), (0, 0, 0), 3)
    cheia = Luz("AREA", (0, 0, 0), 900, (.86, .93, 1), (0, 0, 0), 4)
    vo = Voando(30, ((-6, -90, 2), (60, 14, 26)), (26, 14, 1), 9, (.35, .9))
    pronto()

    def q(t):
        c = clarao(t, 1.3)
        raio.forca(c)
        bus.poe(bu, bv, 0, .03 * treme(t, 1), .35 * treme(t, 2), porta=(1, 0))
        x, y = bu + 9.1 + .25 * math.sin(t * 3), bv - 15 + 13.6 * t
        d, s = corrida(t, 3.4, .85)
        tomba = 7 * math.sin(t * 6.5)
        d["cab"] = (2, 0, tomba * .4)
        d["tronco"] = (4, 5 * math.sin(t * 11), tomba * .5)
        Q = de_pe(x, y, 0, .05 + s)
        C = Q @ T3(.12 * math.sin(t * 6.5), .25, 4.05) @ RY(tomba)
        d.pop("bd"), d.pop("be")
        a.cara("susto")
        a.pose(Q, **d, mao_d=C @ Vector((1.75, 0, .15)), mao_e=C @ Vector((-1.75, 0, .15)), polo_d=(1, -.2, -.3), polo_e=(-1, -.2, -.3), vento=(.4, .3, .1), t=t)
        cx.matrix_world = C @ Matrix.Diagonal((.74, .74, .74, 1))
        for i, o in enumerate(cai):
            t1 = .55 + .55 * i
            f = max(0, t - t1)
            o.matrix_world = T3(x + (1.6, -1.7)[i] * (.6 + f), bv - 15 + 13.6 * t1 + 7 * f, max(.6, 8.6 + 3 * f - 30 * f * f)) @ RX(300 * f) @ RY(200 * f) if f > 0 else C @ T3((.8, -.8)[i], (.3, -.3)[i], 2.2)
        d, s = corrida(t + .2, 3.7)
        Q = de_pe(x + 1.7, y - 7.5 + 1.5 * t, 4, .05 + s)
        b.cara("susto")
        d.pop("be")
        mg = Q @ Vector((-1.5, .7, .1 + .3 * math.sin(t * 11)))
        b.pose(Q, **d, mao_e=mg, vento=(.4, .2, .1), t=t)
        gal.matrix_world = T3(*mg) @ RZ(90) @ RX(10 * math.sin(t * 11)) @ T3(0, 0, -1.55)
        vo.poe(t, (bu, bv, 0))
        cheia.poe((x + 5, y + 10, 8), (x, y, 5))
        cam.poe((bu + 9.7 + .12 * treme(t, 4), y + 11.0 - .9 * t, 2.3 + .10 * treme(t, 5)), (bu + 9.35, y, 5.9), 62, 1.4 * treme(t * .6, 6))
        return dict(vento=dict(v, raio=[(bu + 40, bv - 330, 480, 1.4e6 * c)] if c > .01 else []), t0=43, chuva=.45, cor=dict(expo=.45))
    return dur, q


# ---------------------------------------------------------------- 9: não deixe ninguém para trás
def resgate(S, cam, dur=4.55):
    """o ônibus saiu; um ficou. Corre, estica a mão... e o amigo puxa."""
    v0, vel = 560, 25
    v = clima((20, v0 + 10, 5), (0, v0 - 300, 90), t=60, sol=2.6, pos=(-70, v0 - 430), esc=1.25, saia=.022)
    cidade((-170, 170), (v0 - 190, v0 + 250), tira=RUA)
    bus = Onibus(led=LED, faroi=26000, dentro=2400)
    a, b, d_ = Gente("peixe"), Gente("convidado"), Gente("dono")
    vo = Voando(56, ((-60, -160, 3), (64, 26, 60)), (26, -22, 3), 11, (.6, 1.7))
    fo = Voando(16, ((-14, -60, .5), (34, 20, 12)), (16, -40, 1), 15, (.3, .6))
    raio = Luz("SUN", (-60, -200, 120), 11, (.70, .82, 1), (0, 0, 0), 3)
    cheia = Luz("AREA", (15, 8, 9), 1700, (.80, .88, 1), (7, -8, 5), 7, 60, bus.no)      # preenche os rostos
    porta = Luz("AREA", (5.2, -3.5, 10.4), 900, (1, .86, .62), (9.5, -4.5, 3), 1.6, 60, bus.no)
    pronto()
    pega = 3.55                                               # as mãos se encontram

    def tempo(t):                                             # câmera lenta em volta do instante da mão
        if t < 2.35:
            return t
        if t < 4.2:
            return 2.35 + (t - 2.35) * .42
        return 2.35 + 1.85 * .42 + (t - 4.2)

    TP = tempo(pega)

    def q(t):
        T = tempo(t)
        y = v0 + vel * T
        bus.poe(BU, y, .5 * math.sin(T * 2), .06 * treme(T, 1), .9 * treme(T * .7, 2), .4 * treme(T, 3), porta=(0, 1))
        c = clarao(t, .9, 4.35)
        raio.forca(c)
        # quem corre: chega aos poucos na porta do meio (y -3.5, x 6.1)
        k = suave(0, TP, T)
        rx, ry = 10.6 - 1.2 * k, -19.5 + 13.1 * k
        puxa = suave(TP, TP + .55, T)
        mao = Vector((8.5, -4.75, 5.9))
        P0 = Vector((rx, ry, 0))
        P1 = Vector((4.6, -3.6, 3.9))
        if puxa <= 0:
            pz = corrida(T, 3.7)
            Q = bus.em(P0.x, P0.y, 0) @ T3(0, 0, 2.42 + pz[1])
            Q = T3(*(Q.translation)) @ RZ(8)
            kw = dict(pz[0])
            est = suave(TP - .95, TP - .1, T)
            if est > 0:
                kw.pop("be")
                alvo = (bus @ mao)
                livre = Q @ Vector((-1.2, 1.2, 2.2))
                kw["mao_e"] = tuple(livre.lerp(alvo, est))
                kw["polo_e"] = (-.7, -.4, -.8)
            kw["cab"] = (-12, 4, 0)
            a.cara("susto")
            a.pose(Q, **kw, vento=(-.1, -1.0, .15), t=T)
        else:
            h = P0.lerp(P1, puxa)
            z = 2.42 + 3.9 * puxa + 1.3 * math.sin(math.pi * puxa)
            Q = bus.em(h.x, h.y, z, 8 + 60 * puxa)
            a.cara("susto" if puxa < .7 else "")
            a.pose(Q, tronco=(18 - 10 * puxa, 0, -10 * (1 - puxa)), cab=(-14, 0, 0), mao_e=tuple(bus @ mao.lerp(Vector((3.2, -3.3, 7.3)), puxa)), bd=(-30, 30, 0, 40), pd=(-26 * (1 - puxa), 10, 50, -20), pe=(30, 12, 70, -10), vento=(-.1, -1.0, .15), t=T)
        # quem puxa: pendurado na porta, uma mão no balaústre
        est = suave(TP - 1.6, TP - .35, T)
        solta = suave(TP + .05, TP + .5, T)
        corpo = bus.em(5.35 + .75 * est - 2.3 * solta, -3.0, 6.25, -90 - 42 * est + 20 * solta)
        b.cara("susto" if t < pega + .3 else "")
        m = (bus @ Vector((7.2, -4.2, 6.6))).lerp(bus @ mao, est) if puxa <= 0 else bus @ mao.lerp(Vector((3.2, -3.3, 7.3)), puxa)
        b.pose(corpo, tronco=(36 * est * (1 - solta) + 4, 0, 10 * est * (1 - solta)), cab=(2 * est - 4, -8 * est, 0), mao_d=tuple(m), polo_d=(.6, -.5, -.6), mao_e=tuple(bus @ (5.75, -.9, 8.6)), polo_e=(-.8, -.5, .1),
               pd=(10, 6, 16, 0), pe=(-8, 10, 10, 0), vento=(-.1, -.95, .1), t=T)
        d_.cara("susto")
        dirige(bus, d_, 0, cab=(0, -60, 0), t=T)
        vo.poe(T, (0, y, 0))
        fo.poe(T, (0, y, 0))
        z = suave(2.2, 3.6, t)
        cp = entre((17.4, 5.6, 3.7), (17.2, 5.4, 5.0), z)
        ca = entre((8.4, -14.0, 6.6), (7.7, -5.2, 5.7), z)
        cam.poe(bus @ (cp[0] + .09 * treme(t, 6), cp[1], cp[2] + .09 * treme(t, 7)), bus @ ca, 60 - 11 * z, 1.4 * treme(t * .5, 8))
        return dict(vento=dict(v, pos=(-70, v0 - 430 + (vel + 8) * T), raio=[(60, y - 380, 480, 1.6e6 * c)] if c > .01 else []), t0=60, chuva=.5, corisco=[dict(t=.9, de=(-10, v0 - 420, 560), ate=(-26, v0 - 400, 0), sem=21)], lento=.42 if 2.35 <= t < 4.2 else 1, clarao=clarao(t, pega) * .0)
    return dur, q


# ---------------------------------------------------------------- 10 e 11: o abrigo
def portao(S, cam, dur=3.05):
    """o portão do abrigo se fecha; o ônibus passa raspando e a porta bate."""
    v = clima((-6, 130, 6), (0, -200, 40), t=80, sol=1.6, pos=(-20, -330), esc=.95, saia=.02, corta=60)
    V.poe("abrigo", 0, 0, 0, 0)
    for k in range(4):
        V.poe("rua_reta_" + "abca"[k], 0, -100 * (k + 1), 0, 0)
    for x, y, g in ((-230, -120, 70), (236, -150, -70), (-250, -420, 80), (250, -430, -80)):
        V.poe("morro_a", x, y, -2, g)
    V.chao("terra", 3000)
    for k in range(6):
        for x in (-12, 12):
            V.luz("AREA", (x, 80 + 28 * k, 22.6), 1500, (1, .88, .68), (x, 80 + 28 * k, 0), 5)
    giro = [Luz("SPOT", (s * 22, 66, 21), 60000, (1, .10, .04), (0, 90, 0), .4, 50) for s in (-1, 1)]
    fl = [solto("abrigo_porta"), solto("abrigo_porta")]
    bus = Onibus(led=LED, faroi=15000, dentro=900)
    p = Gente("dono")
    vo = Voando(40, ((-40, -120, 2), (40, 30, 40)), (6, 46, 1), 21, (.6, 1.4))
    pronto()

    def q(t):
        y = -118 + 92 * t - 9 * t * t if t < 2.4 else -118 + 92 * 2.4 - 9 * 2.4 ** 2 + 18 * (1 - math.exp(-(t - 2.4) * 2.5))
        bus.poe(.5, y, .8 * math.sin(t * 3), .08 * treme(t, 1), .8 * treme(t, 2), -1.8 * suave(2.0, 2.4, t))
        ab = 27.2 * (1 - (.36 * suave(-.4, 1.2, t) + .28 * suave(1.0, 1.75, t) + .36 * suave(1.95, 2.52, t) ** 2))
        fl[0].matrix_world = T3(ab, 60, 0)
        fl[1].matrix_world = T3(-ab, 60, 0) @ RZ(180)
        for i, l in enumerate(giro):
            a = t * 330 + 90 * i
            l.poe((22 * (2 * i - 1), 66, 21), (22 * (2 * i - 1) + 40 * math.sin(math.radians(a)), 66 + 40 * math.cos(math.radians(a)), 6))
        p.cara("susto")
        dirige(bus, p, 0, t=t)
        vo.poe(min(t, 2.45), (0, 30, 0))
        bate = math.exp(-max(0, t - 2.5) * 6) * (t > 2.5)
        cam.poe((-8.5 + .1 * treme(t, 4), 122 - 3 * t, 3.2 + (.08 + .7 * bate) * treme(t, 5)), (.5, 62, 12.6 - 1.5 * suave(.8, 2, t)), 52, 1.0 * treme(t * .5, 6) + 3 * bate * treme(t, 7))
        fora = min(1, ab / 6)
        return dict(vento=dict(v, pos=(-20, -330 + 62 * t)), t0=80, chuva=0, porta=60, fora=fora, cor=dict(expo=.45))
    return dur, q


def escuro(S, cam, dur=2.8):
    """no escuro, luz de emergência: os três respiram. Ainda não acabou."""
    v = dict(forca=0, saia=0, nuvem=0, neblina=0, ceu0=(0, 0, 0), ceu1=(0, 0, 0), corsol=(0, 0, 0))
    ceu(forca=.02)
    bus = Onibus(led=LED, faroi=0, dentro=0)
    g = [Gente(k) for k in ("convidado", "dono", "peixe")]
    verm = Luz("POINT", (-1.6, 7.0, 10.6), 640, (1, .10, .045), None, .35)
    lant = Luz("SPOT", (4.8, 9.5, 5.6), 1100, (.62, .80, 1), (.8, 0, 6.6), .25, 74)
    pronto(False)
    lampadas(0)

    def q(t):
        bus.poe(0, 0, 0)
        pu = .5 + .5 * math.sin(t * 5.6)
        sus = suave(1.72, 1.80, t)                            # a pancada lá fora
        cai = math.exp(-max(0, t - 1.75) * 7) * (t > 1.75)
        verm.forca((.25 + .75 * pu * pu) * (1 - .8 * cai))
        lant.forca(1 - .5 * cai)
        for i, (p, x) in enumerate(zip(g, (-.80, 1.0, 2.80))):
            r = .035 * math.sin(t * 6.8 + i * 1.3)
            y = (0, .45, -.05)[i]
            p.cara("susto" if sus > .5 else "")
            p.pose(bus.em(x, y, 4.42 + r * .6), tronco=(4 + 60 * r - 6 * sus, 0, (5, 0, -5)[i]), cab=(2 - 50 * r - 16 * sus, (-14, 0, 2)[i] * (1 - sus), (8, 0, -8)[i] * (1 - .6 * sus)),
                   pd=(112, 5, 128, 30), pe=(110, 7, 126, 30), mao_d=bus @ (x + .20, y + 1.95, 5.62 + r), mao_e=bus @ (x - .20, y + 2.0, 5.42 + r), polo_d=(1, -.1, -.4), polo_e=(-1, -.1, -.4), t=t + i)
        cam.poe((1.0 + .02 * treme(t, 1), 12.2 - .5 * t, 7.3 + .10 * cai * treme(t * 2, 2)), (1.0, 0, 6.75 + .1 * sus), 42, .4 * treme(t * .3, 4) + 2.5 * cai * treme(t * 2, 5))
        return dict(vento=v, t0=0, chuva=0, cor=dict(expo=.7, vinheta=.6))
    return dur, q


# ---------------------------------------------------------------- 12: o cartaz
def cartaz(S, cam, dur=5.55):
    """os três na frente do último ônibus, o tornado atrás: fundo do nome do jogo (e capa do vídeo)."""
    a = 640
    v = clima((9, a + 60, 4), (0, a - 600, 220), t=100, sol=2.6, pos=(-26, a - 560), esc=1.38)
    cidade((-170, 170), (a - 520, a + 90), tira=RUA)
    bus = Onibus(led=LED, faroi=9000, dentro=700)
    g = [Gente(k) for k in AMIGOS]
    gal = solto("item_galao")
    raio = Luz("SUN", (-70, -200, 130), 7, (.70, .82, 1), (0, 0, 0), 3)
    V.luz("AREA", (BU - 11, a + 47, 9), 4600, (.74, .86, 1), (BU, a + 29, 4), 8)
    V.luz("AREA", (BU + 14, a + 44, 6), 2400, (1, .60, .30), (BU, a + 29, 4), 5)
    vo = Voando(60, ((-130, -330, 10), (150, 10, 150)), (62, -14, 6), 4, (.8, 2.4))
    fo = Voando(18, ((-16, 12, 5.5), (34, 36, 18)), (26, 4, 1), 15, (.2, .45))
    pronto()

    def q(t):
        c = clarao(t, .12, 2.9)
        raio.forca(c)
        bus.poe(BU, a, 0, .02 * treme(t, 1), .2 * treme(t, 2))
        r = .03 * math.sin(t * 2.6)
        d, h, p = g
        d.cara("" if not 3.3 < t < 3.42 else "pisca")
        d.pose(de_pe(BU, a + 30.6, 0, 0), tronco=(-3 + 30 * r, 0, 0), cab=(3 - 20 * r, 0, 0), bd=(6, 14, 0, 26), be=(8, 14, 0, 26), pd=(6, 9, 4, 0), pe=(-4, 9, 4, 0), vento=(.55, .10, .10), t=t)
        h.cara("lado" if t < 1.4 else "")
        Qh = de_pe(BU + 3.9, a + 28.8, 8, 0)
        h.pose(Qh, tronco=(-2 - 30 * r, 2, 0), cab=(2, -8, 3), mao_d=Qh @ Vector((1.22, .30, .10)), mao_e=Qh @ Vector((-1.22, .30, .10)), polo_d=(1, -.5, .2), polo_e=(-1, -.5, .2), pd=(4, 10, 4, 0), pe=(-4, 8, 4, 0), vento=(.34, -.12, .10), t=t + 1)
        p.cara("")
        Qp = de_pe(BU - 3.9, a + 28.8, -8, 0)
        mg = Qp @ Vector((1.55, .35, -.35 + r))
        p.pose(Qp, tronco=(-2 + 24 * r, -2, 0), cab=(-4, 8, -3), mao_d=mg, be=(14, 14, 0, 40), pd=(-4, 9, 4, 0), pe=(6, 10, 6, 0), vento=(.16, -.22, .05), t=t + 2)
        gal.matrix_world = T3(*mg) @ RZ(100) @ T3(0, 0, -1.55)
        vo.poe(t, (0, a, 0))
        fo.poe(t, (0, a, 0))
        k = suave(0, 5.4, t)
        cam.poe((BU + .3 + .04 * treme(t, 3), a + 48.6 - 2.2 * k, 2.3 + .04 * treme(t, 5)), (BU - .1, a + 20, 9.6 + .3 * k), 62, .5 * treme(t * .4, 7))
        return dict(vento=dict(v, raio=[(130, a - 470, 560, 1.3e6 * c)] if c > .01 else []), t0=100, chuva=.35, corisco=[dict(t=.12, de=(170, a - 540, 560), ate=(118, a - 520, 0), sem=31), dict(t=2.9, de=(-250, a - 620, 600), ate=(-215, a - 600, 0), sem=33)], cor=dict(expo=.4))
    return dur, q


PLANOS = {k: f for k, f in list(globals().items()) if callable(f) and getattr(f, "__module__", "") == "__main__" and f.__code__.co_varnames[:2] == ("S", "cam")}

if __name__ == "__main__":
    nome, saida = ARGS[0], ARGS[1]
    os.makedirs(saida, exist_ok=True)
    t0 = time.time()
    S = estudio(LARG, ALT, int(op("--am", 10)))
    cam = Camera(LARG, ALT)
    dur, q = PLANOS[nome](S, cam)
    N, passo = int(round(dur * 24)) + 1, int(op("--passo", 2))
    a, b = (int(x) for x in op("--quadros", f"0:{N}").split(":"))
    so = [int(x) for x in op("--so", "").split(",") if x]
    print(f"PLANO {nome}: montado em {time.time() - t0:.1f} s, {N} quadros, {len(P.MOVEIS)} coisas se mexem", flush=True)
    for i in range(N):
        faz = i in so if so else a <= i < b and i % passo == 0
        if faz and "--falta" in ARGS and os.path.exists(f"{saida}/q{i:04d}.exr") and os.path.exists(f"{saida}/m{i:04d}.json"):
            continue                                   # retomada: só o que ainda não existe
        if not faz and ("--sem-m" in ARGS):
            continue
        t1 = time.time()
        S.frame_set(i)
        meta = q(i / 24) or {}
        meta.update(cam=cam.meta(), t=i / 24, obj=matrizes(), dur=dur)
        json.dump(meta, open(f"{saida}/m{i:04d}.json", "w"))
        if faz:
            S.render.filepath = f"{saida}/q{i:04d}.exr"
            bpy.ops.render.render(write_still=True)
            print(f"QUADRO {nome} {i} {time.time() - t1:.1f} s", flush=True)
