# capa_dupla.py: capa do vídeo com os três personagens principais fugindo dele (1080x1920; o que importa fica na área 3:4 que aparece na grade)
import sys; sys.argv = ["x"]
from monta import *
d = still("capa_dupla"); f = float(d["fov"]); a = luzes("capa_dupla", lamp=1.0, lant=1.35, ele=1.7, resto=1.2)
y = revela(camera(a, None, f, 0, mao=(0, 0), zoom=1.01), 7, 1.75, grao=.016)
# um pedaço do lustre estourado aparecia entre o capuz e o ombro: vira um pedaço do forro, copiado de logo ao lado, no tom do que está em volta
r = y[868:918, 716:792]; m = (r[..., 1] > .52).astype(np.uint8); m[:, 64:] = 0; m[46:] = 0; m[:13] = 0; m = cv2.dilate(m, np.ones((3, 3), np.uint8), iterations=2); m[(r[..., 0] - r[..., 1] > .33) & (r[..., 1] < .4)] = 0
q = y[833:883, 660:736]; q = q / q[m > 0].mean(0) * np.concatenate([y[888:908, 716:722].reshape(-1, 3), y[888:896, 752:770].reshape(-1, 3)]).mean(0)
k = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.2)[..., None]; k = np.maximum(k * .9, m[..., None]); k[(r[..., 0] - r[..., 1] > .33) & (r[..., 1] < .4)] = 0; y[868:918, 716:792] = r * (1 - k) + q * k
yy = np.linspace(0, 1, HH, dtype=np.float32)[:, None, None]; som = np.clip((yy - .60) / .14, 0, 1); y = y * (1 - .80 * som)
l = np.asarray(Image.open(H + "/../lugar/logo_v.png").convert("RGB"), np.float32) / 255; l = np.clip((l - .06) / .94, 0, 1); lw = int(W * .92); l = cv2.resize(l, (lw, int(l.shape[0] * lw / l.shape[1])), interpolation=cv2.INTER_AREA)
c = np.zeros((HH, W, 3), np.float32); y0 = int(HH * .745 - l.shape[0] / 2); x0 = (W - lw) // 2; c[y0:y0 + l.shape[0], x0:x0 + lw] = l; g = cv2.GaussianBlur(c, (0, 0), 26); s_ = cv2.GaussianBlur(c.max(-1), (0, 0), 14)[..., None]; y = y * (1 - np.clip(s_ * 1.6, 0, .75)); y = 1 - (1 - np.clip(y, 0, 1)) * (1 - np.clip(c + g * .30, 0, 1))
y = letreiro(y, [("Terror para 1 a 4 jogadores", 54, 1, OSSO, 0)], "capa", 100, 0, 200, .825, treme=False)
Image.fromarray((np.clip(y, 0, 1) * 255 + .5).astype(np.uint8)).save(H + "/prev/capa_dupla.png"); print("ok")
