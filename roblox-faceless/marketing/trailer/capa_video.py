# capa_video.py: imagem de capa do vídeo (1080x1920), com o nome dentro da área que TikTok, Reels e Shorts não cortam na grade
import sys; sys.argv = ["x"]
from monta import *
d = still("corredor3"); f = float(d["fov"])
y = revela(camera(luzes("corredor3", lamp=.80, lant=1.15), None, f, 0, mao=(0, 0), zoom=1.02), 7, 1.05)
yy = np.linspace(0, 1, HH, dtype=np.float32)[:, None, None]; som = np.clip((yy - .56) / .16, 0, 1) * (1 - .55 * np.clip((yy - .80) / .2, 0, 1) * 0); y = y * (1 - .86 * som)
l = np.asarray(Image.open(H + "/../lugar/logo_v.png").convert("RGB"), np.float32) / 255; l = np.clip((l - .06) / .94, 0, 1); lw = int(W * .92); l = cv2.resize(l, (lw, int(l.shape[0] * lw / l.shape[1])), interpolation=cv2.INTER_AREA)
c = np.zeros((HH, W, 3), np.float32); y0 = int(HH * .685 - l.shape[0] / 2); x0 = (W - lw) // 2; c[y0:y0 + l.shape[0], x0:x0 + lw] = l; g = cv2.GaussianBlur(c, (0, 0), 26); y = 1 - (1 - np.clip(y, 0, 1)) * (1 - np.clip(c + g * .30, 0, 1))
y = letreiro(y, [("Terror para 1 a 4 jogadores", 54, 1, OSSO, 0)], "capa", 100, 0, 200, .765, treme=False)
Image.fromarray((np.clip(y, 0, 1) * 255 + .5).astype(np.uint8)).save(H + "/prev/capa_video.png"); print("ok")
