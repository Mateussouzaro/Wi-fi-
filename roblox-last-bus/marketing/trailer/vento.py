"""vento.py: ponte para vento.c (tornado volumétrico, quadros do meio, borrão, riscos, brilho e revelação). Story: LASTBUS-TRAILER"""
import ctypes as C
import math
import os
import subprocess

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
SO = os.path.join(os.environ.get("ESTUDIO", "/tmp/estudio"), "vento.so")
if not os.path.exists(SO) or os.path.getmtime(SO) < os.path.getmtime(AQUI + "/vento.c"):
    subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-shared", "-fPIC", AQUI + "/vento.c", "-o", SO, "-lm"], check=True)
L = C.CDLL(SO)
F = C.POINTER(C.c_float)
I = C.POINTER(C.c_int)
pf = lambda a: a.ctypes.data_as(F)
pi = lambda a: a.ctypes.data_as(I)
CORTES = np.array([14, 28, 50, 85, 140, 230, 380, 620, 1000, 1e30], np.float32)


class Vento(C.Structure):
    _fields_ = [("M", C.c_float * 12), ("tfy", C.c_float), ("asp", C.c_float), ("t", C.c_float), ("pos", C.c_float * 2), ("esc", C.c_float), ("alt", C.c_float), ("raio0", C.c_float), ("raio1", C.c_float),
                ("inclina", C.c_float * 2), ("giro", C.c_float), ("forca", C.c_float), ("saia", C.c_float), ("nuvem", C.c_float), ("sol", C.c_float * 3), ("corsol", C.c_float * 3), ("ceu0", C.c_float * 3), ("ceu1", C.c_float * 3),
                ("corfunil", C.c_float * 3), ("corsaia", C.c_float * 3), ("cornuvem", C.c_float * 3), ("raio", (C.c_float * 4) * 4), ("corraio", C.c_float * 3), ("neblina", C.c_float), ("corneb", C.c_float * 3),
                ("longe", C.c_float), ("chuva", C.c_float), ("quadro", C.c_float), ("corta", C.c_float)]


# o céu do fim de tarde: faixa laranja no horizonte, nuvem azul-chumbo em cima, o sol baixo atrás do tornado
PADRAO = dict(pos=(0, 0), esc=1.0, alt=430, raio0=44, raio1=250, inclina=(.10, .05), giro=2.1, forca=.26, saia=.03, nuvem=.030, sol=(.75, -.55, .10), corsol=(1.8, .90, .42), ceu0=(.62, .50, .36), ceu1=(.09, .13, .14),
              corfunil=(.055, .050, .050), corsaia=(.26, .19, .14), cornuvem=(.10, .12, .13), raio=(), corraio=(.75, .86, 1.0), neblina=.00015, corneb=(.32, .27, .22), longe=2600, chuva=0, quadro=0, corta=1e9)


def faz(cam, t, **k):
    """cam = dict(M, fov, asp) gravado por cenas.py; k troca o que for diferente do padrão."""
    v, p = Vento(), dict(PADRAO, **k)
    v.M[:] = [float(x) for l in cam["M"][:3] for x in l]
    v.tfy, v.asp, v.t = math.tan(math.radians(cam["fov"]) / 2), cam["asp"], t
    n = math.sqrt(sum(x * x for x in p["sol"]))
    p["sol"] = [x / n for x in p["sol"]]
    raio = p.pop("raio")
    for a, b in p.items():
        if isinstance(b, (tuple, list)):
            getattr(v, a)[:] = [float(x) for x in b]
        else:
            setattr(v, a, float(b))
    for i, r in enumerate(raio[:4]):
        v.raio[i][:] = [float(x) for x in r]
    return v


def marcha(v, w, h, passos=220):
    K = len(CORTES)
    S, fundo = np.empty((h, w, K, 4), np.float32), np.empty((h, w, 3), np.float32)
    L.marcha(C.byref(v), w, h, K, pf(CORTES), pf(S), pf(fundo), passos)
    # o sorteio do passo é um desenho de 4 x 4: a média de 4 x 4 o apaga sem borrar o que já é macio
    return media4(S), fundo


def media4(S):
    for e in (0, 1):
        a = np.pad(S, [(2, 1) if i == e else (0, 0) for i in range(S.ndim)], mode="edge")
        n = S.shape[e]
        f = lambda k: a[k:k + n] if e == 0 else a[:, k:k + n]
        S = (f(0) + f(1) + f(2) + f(3)) * .25
    return np.ascontiguousarray(S, np.float32)


def junta(rgba, Z, S, fundo):
    H, W = Z.shape
    h, w, K, _ = S.shape
    o = np.empty((H, W, 3), np.float32)
    L.junta(W, H, pf(rgba), pf(Z), w, h, K, pf(CORTES), pf(S), pf(fundo), pf(o))
    return o


def panorama(v, w=1024, h=512):
    o = np.empty((h, w, 3), np.float32)
    L.panorama(C.byref(v), w, h, pf(o))
    return o


def inv34(M):
    M = np.array(M, np.float64)
    if M.shape == (3, 4):
        M = np.vstack([M, [0, 0, 0, 1]])
    return np.linalg.inv(M)


def movimento(Z, idm, camA, camB, mA, mB, longe=1600):
    """para onde cada pixel do quadro A vai no quadro B. mA, mB = {número: matriz 4x4} dos objetos que andam."""
    H, W = Z.shape
    n = max([0, *map(int, mA)]) + 1
    MV = np.tile(np.eye(4)[:3], (n, 1, 1))
    for k in mA:
        if k in mB:
            MV[int(k)] = (np.array(mB[k]) @ inv34(mA[k]))[:3]
    MV = np.ascontiguousarray(MV, np.float32)
    A, P = np.ascontiguousarray(np.array(camA["M"])[:3], np.float32), np.ascontiguousarray(inv34(camB["M"])[:3], np.float32)
    o = np.empty((H, W, 2), np.float32)
    tf = lambda c: C.c_float(math.tan(math.radians(c["fov"]) / 2))
    L.movimento(W, H, pf(Z), pi(idm), n, pf(MV), pf(A), pf(P), tf(camA), tf(camB), C.c_float(camA["asp"]), C.c_float(longe), pf(o))
    return o


def meio(A, zA, iA, mA, B, zB, iB, mB, f=.5):
    H, W, K = A.shape
    o, z, i = np.empty_like(A), np.empty_like(zA), np.empty_like(iA)
    L.meio(W, H, K, pf(A), pf(zA), pi(iA), pf(mA), pf(B), pf(zB), pi(iB), pf(mB), C.c_float(f), pf(o), pf(z), pi(i))
    return o, z, i


def borra(Cc, Z, mov, obturador=.5, amostras=18):
    H, W = Z.shape
    o = np.empty_like(Cc)
    L.borra(W, H, pf(Cc), pf(Z), pf(mov), C.c_float(obturador), amostras, pf(o))
    return o


def riscos(Cc, Z, R):
    H, W = Z.shape
    R = np.ascontiguousarray(R, np.float32)
    L.riscos(W, H, pf(Cc), pf(Z), len(R), pf(R))


def brilho(Cc, limiar=1.2, forca=.5):
    H, W, _ = Cc.shape
    L.brilho(W, H, pf(Cc), C.c_float(limiar), C.c_float(forca))


def revela(Cc, expo=.35, sat=1.12, contraste=.65, sombra=(-.010, .004, .030), luz=(.030, .010, -.030), vinheta=.45):
    H, W, _ = Cc.shape
    g = np.array([expo, sat, contraste, *sombra, *luz, vinheta], np.float32)
    o = np.empty_like(Cc)
    L.revela(W, H, pf(Cc), pf(g), pf(o))
    return o
