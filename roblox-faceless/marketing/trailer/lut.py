import sys; sys.path.insert(0, os.environ.get("ESTUDIO", "/tmp/estudio") + "/trailer")
from estudio import *
S = abre(64, 64, 1); n = 4096; x = 2 ** np.linspace(-14, 8, n); im = bpy.data.images.new("r", n, 1, float_buffer=True); a = np.ones((n, 4), np.float32); a[:, :3] = x[:, None]; im.pixels.foreach_set(a.ravel()); im.update()
S.render.image_settings.file_format, S.render.image_settings.color_depth, S.render.image_settings.color_mode = "PNG", "16", "RGB"; p = H + "/trailer/lut.png"; im.save_render(p, scene=S)
j = bpy.data.images.load(p); j.colorspace_settings.name = "Non-Color"; b = np.empty(n * 4, np.float32); j.pixels.foreach_get(b); np.savez(H + "/trailer/lut.npz", x=x, y=b.reshape(n, 4)[:, :3]); print("LUT", S.view_settings.view_transform, S.view_settings.look, S.view_settings.exposure, b.reshape(n, 4)[::512, 0])
