#!/usr/bin/env python3
"""FACELESS: planta vista de cima (3 níveis) a partir dos mesmos dados do jogo (tests/dump_planta.lua) ->
production/qa/evidence/faceless-planta.png. uso (da pasta do jogo): bash tests/converter.sh && python3 tools/render_planta.py
Story: FACELESS-SISTEMAS"""
import math, pathlib, subprocess
from PIL import Image, ImageDraw, ImageFont

RAIZ = pathlib.Path(__file__).resolve().parents[1]
SAIDA = RAIZ.parent / "production" / "qa" / "evidence" / "faceless-planta.png"
E = 9  # pixels por stud
X0, X1, Z0, Z1 = -85, 155, -104, 64
NIVEIS = [("1º ANDAR", 14, (13, 27)), ("TÉRREO", 0, (-1, 12)), ("SUBSOLO", -14, (-15, -2))]
COR = {"saguao": "#5b3a2a", "corredor": "#5a1f2b", "quarto": "#7d6a58", "banheiro": "#8fa3a3", "escritorio": "#4d5636", "tecnico": "#55706a", "concreto": "#5c5c60"}
ITEM = {"cama": "#c9a27a", "guarda": "#8a4b2a", "armario": "#8a4b2a", "balcao": "#6e3b20", "gerador": "#c07a2a", "carro": "#3f4a5c", "coluna": "#c9c2b0", "poca": "#5f86a8", "entulho": "#83776a",
        "tapete": "#7c2435", "jornais": "#d8ceb0", "vela": "#ffcf70", "cabine": "#b08d3e", "elevador": "#b08d3e",
        "geladeira": "#d5dbd2", "lavadora": "#aebfae", "secadora": "#aebfae", "calandra": "#aebfae", "varal": "#e6e0d2", "mesa_banquete": "#e8dcc0", "mesa": "#b98a5a", "cadeira": "#8a4b2a", "piano": "#2b2326",
        "fogao": "#7f8c86", "monta": "#7f8c86", "pia": "#9fb0a8", "bancada": "#9fb0a8", "tanque": "#6fc0b0", "duto": "#6fa0e8"}


def fonte(t, b=True):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if b else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",):
        if pathlib.Path(f).exists():
            return ImageFont.truetype(f, t)
    return ImageFont.load_default()


linhas = [ln[3:].split("|") for ln in subprocess.run(["node", "tests/run_t.js", "tests/dump_planta.lua"], cwd=RAIZ, capture_output=True, text=True).stdout.splitlines() if ln.startswith("@@|")]
W, H = int((X1 - X0) * E), int((Z1 - Z0) * E)
img = Image.new("RGB", (W, (H + 40) * len(NIVEIS)), "#14100e")
for n, (nome, y0, (ya, yb)) in enumerate(NIVEIS):
    im = Image.new("RGB", (W, H), "#1b1614")
    d = ImageDraw.Draw(im)
    p = lambda x, z: ((float(x) - X0) * E, (float(z) - Z0) * E)
    dentro = lambda y: ya <= float(y) < yb
    for g in range(X0, X1, 5):
        d.line([p(g, Z0), p(g, Z1)], fill="#211b18")
    for g in range(Z0 + 4, Z1, 5):
        d.line([p(X0, g), p(X1, g)], fill="#211b18")
    for a in linhas:
        if a[0] == "sala" and float(a[7]) <= y0 + 1 and float(a[7]) + float(a[8]) > y0 + 1:
            cheio = abs(float(a[7]) - y0) < 1
            d.rectangle([p(a[3], a[4]), p(a[5], a[6])], fill=COR.get(a[9], "#444") if cheio else "#2a2320")
    for a in linhas:
        if a[0] == "rampa" and ya <= min(float(a[5]), float(a[6])) + 0.5 < yb:
            x0, z0, x1, z1 = map(float, a[1:5])
            for i in range(1, 10):
                t = i / 10
                q = [(x0, z0 + (z1 - z0) * t), (x1, z0 + (z1 - z0) * t)] if a[7] in "NS" else [(x0 + (x1 - x0) * t, z0), (x0 + (x1 - x0) * t, z1)]
                d.line([p(*q[0]), p(*q[1])], fill="#d8b27a", width=2)
    for a in linhas:
        if a[0] == "item" and a[9] in ("chao", "teto", "piso") and dentro(float(a[11]) if a[9] != "teto" else -99):
            pass
    itens = [a for a in linhas if a[0] == "item" and dentro(float(a[3]) - float(a[6]) / 2 + 0.1)]
    for a in sorted(itens, key=lambda a: -float(a[5]) * float(a[7])):
        if a[9] == "teto":
            continue
        cx, cz, sx, sz, rot = float(a[2]), float(a[4]), float(a[5]), float(a[7]), math.radians(float(a[8]))
        pts = [p(cx + dx * sx / 2 * math.cos(rot) + dz * sz / 2 * math.sin(rot), cz - dx * sx / 2 * math.sin(rot) + dz * sz / 2 * math.cos(rot)) for dx, dz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        c = next((v for k, v in ITEM.items() if a[1].startswith(k)), "#b7a184")
        d.polygon(pts, fill=c, outline="#ff5a4a" if a[10] == "esconde" else "#2a201a")
    for a in linhas:
        if a[0] == "caixa" and a[1] == "parede" and dentro(float(a[3]) - float(a[6]) / 2 + 0.1) and float(a[3]) - float(a[6]) / 2 < y0 + 2:
            cx, cz, sx, sz = float(a[2]), float(a[4]), float(a[5]), float(a[7])
            d.rectangle([p(cx - sx / 2, cz - sz / 2), p(cx + sx / 2, cz + sz / 2)], fill="#e9dcc0")
    f8, f11, f22 = fonte(10), fonte(12), fonte(22)
    for a in linhas:  # o que está guardado para a 2b (ainda não existe)
        if a[0] == "reserva" and abs(float(a[6]) - y0) < 1:
            x0, z0, x1, z1 = map(float, a[2:6])
            im2 = Image.new("RGBA", (W, H))
            ImageDraw.Draw(im2).rectangle([p(x0, z0), p(x1, z1)], fill=(90, 150, 255, 45), outline=(120, 175, 255, 255), width=3)
            im.paste(im2, (0, 0), im2)
            d.text(p(x0 + 1, z0 + 1), f"{a[1]}  {x1 - x0:g} x {z1 - z0:g}  (2b)", fill="#a9c8ff", font=f11)
        elif a[0] == "rduto" and min(abs(float(a[2]) - y0), abs(float(a[5]) - y0)) < 1:
            d.line([p(a[1], a[3]), p(a[4], a[6])], fill="#6fa0e8" if a[2] == a[5] else "#b48cff", width=5 * E // 2)
        elif a[0] == "rvao" and abs(float(a[5]) - y0) < 1:
            x, z = (float(a[4]), float(a[3])) if a[2] == "z" else (float(a[3]), float(a[4]))
            m = 2.5
            d.line([p(x - m, z), p(x + m, z)] if a[2] == "z" else [p(x, z - m), p(x, z + m)], fill="#ff7ad9" if a[6] == "secreta" else "#ffffff", width=6)
            d.text(p(x + 0.6, z + 0.6), a[1], fill="#ffd9f3", font=f8)
    for a in linhas:
        if a[0] == "vao" and abs(float(a[5]) - y0) < 1:
            x, z = (float(a[4]), float(a[3])) if a[2] == "z" else (float(a[3]), float(a[4]))
            if a[6] == "janela":
                m = 2.5
                d.line([p(x - m, z), p(x + m, z)] if a[2] == "z" else [p(x, z - m), p(x, z + m)], fill="#8fc3ff", width=5)
            elif a[11] != "-":
                cor = {"-": "#7fd07f", "chave": "#f2c14e", "energia": "#f2c14e", "fusiveis": "#f2c14e", "final": "#f2c14e", "dentro": "#c58bff"}.get(a[8], "#d05050")
                m = 2.5
                d.line([p(x - m, z), p(x + m, z)] if a[2] == "z" else [p(x, z - m), p(x, z + m)], fill=cor, width=5)
                d.text(p(x + 0.6, z + 0.6), a[10][:12], fill="#ffffff", font=f8)
    for a in linhas:
        if a[0] == "ponto" and dentro(float(a[3])):
            c = {"nascer": "#66ddff", "chave": "#ffd84a", "fusivel": "#ff9a3c", "bateria": "#9cff6a", "no": "#ff4a6a", "reflexo": "#ffffff"}[a[1]]
            x, y = p(a[2], a[4])
            r = 3 if a[1] == "no" else 5
            d.ellipse([x - r, y - r, x + r, y + r], fill=c, outline="#000000")
    for a in linhas:
        if a[0] == "sala" and abs(float(a[7]) - y0) < 1 and not a[1].endswith(("h", "b")):
            x, y = p((float(a[3]) + float(a[5])) / 2, (float(a[4]) + float(a[6])) / 2)
            t = a[2]
            w = d.textlength(t, font=f11)
            d.rectangle([x - w / 2 - 3, y - 9, x + w / 2 + 3, y + 8], fill="#14100ecc")
            d.text((x - w / 2, y - 7), t, fill="#ffe9c0", font=f11)
    y = n * (H + 40)
    ImageDraw.Draw(img).text((12, y + 7), f"{nome}   (verde = porta livre, amarelo = tranca do capítulo, roxo = abre por dentro, vermelho = fechada, azul = janela, contorno vermelho = esconderijo, azulado = reservado para a 2b)", fill="#f0d9a8", font=fonte(18))
    img.paste(im, (0, y + 40))
SAIDA.parent.mkdir(parents=True, exist_ok=True)
img.save(SAIDA)
print(SAIDA, img.size)
