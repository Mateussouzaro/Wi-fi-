#!/usr/bin/env python3
"""icones.py — os pictogramas da interface (estilo placa de estrada), desenhados aqui em SVG e gravados em atlas 1024x1024 brancos com transparência, 64
por folha (assets/interface/icones.png, icones2.png) + assets/interface/icones.json { nome: [coluna, linha, folha] }. O jogo pinta com ImageColor3.
Ícone novo vai para o fim da lista: a folha já enviada não muda.
uso: python3 tools/interface/icones.py        Story: LASTBUS-INTERFACE"""
import json, math, os, subprocess, tempfile

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
# espaço de 64 x 64; classes: t = traço 5, f = traço 3.4, c = cheio, v = vazado (apaga)
def pol(cx, cy, r, g): return cx + r * math.cos(math.radians(g)), cy + r * math.sin(math.radians(g))
def linha(*p): return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in p)
dentes = "".join(f'<path class="t" d="{linha(pol(32, 32, 21, g), pol(32, 32, 28, g))}"/>' for g in range(0, 360, 45))
estrias = "".join(f'<path class="f" d="{linha(pol(32, 32, 21.5, g), pol(32, 32, 27, g + 7))}"/>' for g in range(0, 360, 24))
I = {
 "volante": '<circle class="t" cx="32" cy="32" r="24"/><circle class="c" cx="32" cy="33" r="7"/><path class="t" d="M9 29 L26 32 M55 29 L38 32 M32 39 V55"/>',
 "banco": '<path class="c" d="M17 8 h13 a5 5 0 0 1 5 5 l3 24 h-18 l-8-23 a5 5 0 0 1 5-6z"/><path class="c" d="M19 40 h28 a5 5 0 0 1 0 10 h-26z"/><path class="t" d="M25 52 V59 M45 52 V59"/>',
 "radar": '<circle class="f" cx="32" cy="32" r="26"/><circle class="f" cx="32" cy="32" r="15"/><path class="c" d="M32 32 L32 6 A26 26 0 0 1 54.5 19z"/><circle class="c" cx="21" cy="40" r="4"/>',
 "mapa": '<path class="t" d="M8 16 L24 10 L40 16 L56 10 V48 L40 54 L24 48 L8 54z"/><path class="f" d="M24 10 V48 M40 16 V54"/><path class="f" d="M13 40 L19 32 M29 30 L35 36 M45 28 L51 20"/>',
 "radio": '<rect class="c" x="16" y="22" width="26" height="36" rx="5"/><path class="t" d="M22 22 V6"/><rect class="v" x="21" y="28" width="16" height="9" rx="2"/><path class="vf" d="M22 44 h14 M22 50 h14"/><path class="f" d="M48 14 q7 9 0 18 M54 9 q11 14 0 28"/>',
 "letreiro": '<rect class="t" x="6" y="16" width="52" height="30" rx="5"/><path class="f" d="M15 27 h20 M41 27 h8 M15 36 h10 M31 36 h18"/>',
 "comida": '<path class="t" d="M18 8 V56 M10 8 V20 q0 7 8 7 t8 -7 V8"/><path class="c" d="M44 6 c-8 6 -9 22 -6 30 h5 v20 a3 3 0 0 0 6 0 V8 q0 -4 -5 -2z"/>',
 "agua": '<path class="c" d="M32 5 C44 22 51 30 51 41 A19 19 0 0 1 13 41 C13 30 20 22 32 5z"/><path class="vf" d="M21 41 a11 11 0 0 0 9 11"/>',
 "raio": '<path class="c" d="M37 4 L13 36 h15 l-5 24 L51 25 H35z"/>',
 "remedio": '<rect class="c" x="7" y="18" width="50" height="37" rx="6"/><path class="t" d="M22 17 V12 q0 -4 4 -4 h12 q4 0 4 4 V17"/><path class="v" d="M32 49 C18 40 19 28 27 28 q4 0 5 4 q1 -4 5 -4 C45 28 46 40 32 49z"/>',
 "mochila": '<path class="t" d="M24 13 q0 -7 8 -7 t8 7"/><path class="c" d="M14 28 a14 14 0 0 1 14 -14 h8 a14 14 0 0 1 14 14 V53 a5 5 0 0 1 -5 5 H19 a5 5 0 0 1 -5 -5z"/><path class="vf" d="M20 40 H44 M32 40 V46 M23 28 H41"/><path class="t" d="M8 36 V50 M56 36 V50"/>',
 "ferramenta": '<path class="c" d="M57 16 a15 15 0 0 1 -20 17 L19 51 a6.5 6.5 0 0 1 -9 -9 L28 24 A15 15 0 0 1 45 6 L37 14 L39 23 L48 25z"/><circle class="v" cx="15" cy="47" r="2.6"/>',
 "galao": '<path class="c" d="M12 22 L22 10 h24 a6 6 0 0 1 6 6 V52 a6 6 0 0 1 -6 6 H18 a6 6 0 0 1 -6 -6z"/><path class="v" d="M27 14 h16 v5 H24z"/><path class="vt" d="M21 29 L43 50 M43 29 L21 50"/>',
 "pneu": f'<circle class="t" cx="32" cy="32" r="24"/>{estrias}<circle class="f" cx="32" cy="32" r="12"/><circle class="c" cx="32" cy="32" r="5"/>',
 "sucata": f'{dentes}<circle class="t" cx="32" cy="32" r="18"/><circle class="t" cx="32" cy="32" r="6"/>',
 "forca": '<path class="c" d="M7 50 V38 q6 1 10 -3 L21 15 q1 -6 7 -5 l5 1 q4 1 2 5 l-6 1 -1 10 q16 -6 25 5 q6 15 -10 19z"/><path class="vf" d="M27 38 q8 -7 17 -3"/>',
 "mao": '<path class="c" d="M25 34 V11 a4.5 4.5 0 0 1 9 0 V27 h2 a4 4 0 0 1 7 1 a4 4 0 0 1 6 2 q4 0 4 5 V43 q0 15 -14 16 h-5 q-8 0 -12 -8 L13 38 q-2 -4 2 -6 q3 -1 6 2z"/>',
 "porta": '<rect class="t" x="11" y="6" width="42" height="52" rx="4"/><path class="t" d="M32 6 V58"/><rect class="c" x="17" y="13" width="9" height="22" rx="2"/><rect class="c" x="38" y="13" width="9" height="22" rx="2"/><circle class="c" cx="27" cy="43" r="2.6"/><circle class="c" cx="37" cy="43" r="2.6"/>',
 "farol": '<path class="c" d="M36 12 q22 2 22 20 t-22 20 q-6 -20 0 -40z"/><path class="t" d="M27 14 L7 10 M25 26 L6 25 M25 38 L6 39 M27 50 L7 54"/>',
 "limpador": '<path class="t" d="M6 28 Q32 6 58 28 L48 44 Q32 32 16 44z"/><path class="t" d="M32 56 L44 25"/><circle class="c" cx="32" cy="56" r="4.5"/>',
 "buzina": '<path class="c" d="M8 26 h9 L42 10 V54 L17 38 H8z"/><path class="t" d="M17 40 l3 14 h7"/><path class="f" d="M49 22 q6 10 0 20 M55 15 q11 17 0 34"/>',
 "freio": '<circle class="t" cx="32" cy="32" r="18"/><path class="t" d="M12 13 Q1 32 12 51 M52 13 Q63 32 52 51"/><path class="t" d="M28 42 V22 h5 a6 6 0 0 1 0 12 h-5"/>',
 "motor": '<path class="c" d="M12 24 h8 v-6 h-5 v-6 h22 v6 h-5 v6 h9 l6 7 h5 V25 h6 v26 h-6 v-6 h-5 l-5 7 H22 l-6 -7 h-4z"/><path class="t" d="M5 27 V46"/><path class="v" d="M31 28 l-7 11 h6 l-2 9 8 -12 h-6z"/>',
 "esquerda": '<path class="tt" d="M42 9 L17 32 L42 55"/>',
 "direita": '<path class="tt" d="M22 9 L47 32 L22 55"/>',
 "acelera": '<path class="tt" d="M11 34 L32 13 L53 34"/><path class="tt" d="M11 55 L32 34 L53 55"/>',
 "pedal": '<rect class="c" x="9" y="15" width="46" height="31" rx="6"/><path class="vf" d="M18 22 V39 M27.3 22 V39 M36.6 22 V39 M46 22 V39"/><path class="t" d="M32 46 V59"/>',
 "camera": '<rect class="c" x="6" y="18" width="38" height="30" rx="6"/><path class="c" d="M47 29 L59 20 V46 L47 37z"/><circle class="v" cx="25" cy="33" r="8"/>',
 "retrovisor": '<path class="t" d="M9 19 Q9 13 15 12 L49 9 Q55 9 55 15 V34 Q55 40 49 40 L15 37 Q9 36 9 30z"/><path class="t" d="M32 40 V56"/><path class="f" d="M41 17 L25 19 L25 30 M20 25 L25 31 L30 25"/>',
 "pessoa": '<circle class="c" cx="32" cy="17" r="11"/><path class="c" d="M11 57 q0 -25 21 -25 t21 25z"/>',
 "correr": '<circle class="c" cx="40" cy="10" r="6.5"/><path class="t" d="M35 20 L26 36 L37 43 L33 58 M26 36 L20 49 L8 50 M35 21 L22 20 L14 29 M36 22 L44 31 L54 28"/>',
 "balao": '<path class="c" d="M12 8 H52 a6 6 0 0 1 6 6 V38 a6 6 0 0 1 -6 6 H32 L18 57 V44 H12 a6 6 0 0 1 -6 -6 V14 a6 6 0 0 1 6 -6z"/><path class="vt" d="M32 15 V28"/><circle class="v" cx="32" cy="36" r="3.4"/>',
 "menu": '<path class="tt" d="M11 16 H53 M11 32 H53 M11 48 H53"/>',
 "fechar": '<path class="tt" d="M14 14 L50 50 M50 14 L14 50"/>',
 "certo": '<path class="tt" d="M9 34 L25 50 L56 15"/>',
 "bateria": '<rect class="c" x="6" y="19" width="52" height="34" rx="5"/><path class="t" d="M14 17 V12 h8 V17 M42 17 V12 h8 V17"/><path class="vt" d="M14 36 h11 M40 36 h11 M45.5 30.5 v11"/>',
 "escudo": '<path class="c" d="M32 4 L56 12 V32 Q56 51 32 60 Q8 51 8 32 V12z"/><path class="vt" d="M21 32 L29 41 L44 23"/>',
 "temperatura": '<path class="t" d="M24 36 V12 a6.5 6.5 0 0 1 13 0 V36 a12.5 12.5 0 1 1 -13 0z"/><circle class="c" cx="30.5" cy="46.5" r="6.5"/><path class="t" d="M30.5 46 V24"/><path class="f" d="M46 14 h9 M46 23 h9 M46 32 h9"/>',
 "tornado": '<path class="t" d="M7 9 H57 M12 20 H51 M19 31 H48 M25 42 H43 M27 53 H35"/>',
 "abrigo": '<path class="c" d="M5 57 V34 A27 27 0 0 1 59 34 V57 H46 V36 A14 14 0 0 0 18 36 V57z"/><path class="t" d="M26 57 V42 M38 57 V42"/>',
 "coracao": '<path class="c" d="M32 57 C2 37 6 9 22 9 Q30 9 32 18 Q34 9 42 9 C58 9 62 37 32 57z"/>',
 "sinal": '<path class="c" d="M26 28 h12 V56 a4 4 0 0 1 -4 4 h-4 a4 4 0 0 1 -4 -4z"/><path class="c" d="M32 2 C41 12 41 18 32 25 C23 18 23 12 32 2z"/><path class="f" d="M14 8 Q8 16 14 25 M50 8 Q56 16 50 25"/>',
 "correia": '<circle class="t" cx="18" cy="40" r="11"/><circle class="t" cx="47" cy="22" r="8"/><path class="t" d="M12 30 L42 12 M25 50 L52 30"/><circle class="c" cx="18" cy="40" r="3.4"/><circle class="c" cx="47" cy="22" r="2.6"/>',
 "coxinha": '<path class="c" d="M33 3 Q36 13 43 23 Q52 34 50 41 H14 Q12 34 22 23 Q30 13 33 3z"/><circle class="v" cx="27" cy="30" r="2.1"/><circle class="v" cx="37" cy="28" r="2.1"/><circle class="v" cx="32" cy="36" r="2.1"/><circle class="v" cx="32" cy="21" r="1.8"/><path class="c" d="M11 45 L17 49 L23 45 L29 49 L35 45 L41 49 L47 45 L53 49 L47 61 H17z"/>',
 "atadura": '<g transform="rotate(-42 32 32)"><rect class="c" x="3" y="20" width="58" height="24" rx="12"/><path class="vf" d="M21 20 V44 M43 20 V44"/><circle class="v" cx="28" cy="28" r="2.2"/><circle class="v" cx="36" cy="28" r="2.2"/><circle class="v" cx="28" cy="36" r="2.2"/><circle class="v" cx="36" cy="36" r="2.2"/></g>',
 "posto": '<path class="c" d="M9 57 V13 a5 5 0 0 1 5 -5 h18 a5 5 0 0 1 5 5 V57z"/><rect class="v" x="15" y="15" width="16" height="13" rx="2"/><path class="t" d="M38 34 h4 q5 0 5 5 V47 a4 4 0 0 0 8 0 V25 L46 14"/><path class="t" d="M5 58 H41"/>',
 "mercado": '<path class="t" d="M5 11 h8 L20 41 H49 L56 20 H16"/><circle class="c" cx="24" cy="53" r="5"/><circle class="c" cx="45" cy="53" r="5"/>',
 "oficina": '<path class="t" d="M7 58 V24 L32 8 L57 24 V58"/><path class="c" d="M15 47 l4 -11 h26 l4 11 v9 H15z"/><circle class="v" cx="22" cy="49" r="2.6"/><circle class="v" cx="42" cy="49" r="2.6"/><path class="f" d="M20 26 h24"/>',
 "alavanca": '<path class="c" d="M9 44 H55 V58 H9z"/><path class="t" d="M30 44 L44 15"/><circle class="c" cx="46" cy="12" r="7.5"/><path class="f" d="M12 27 q3 -13 15 -16 M12 27 l-3 -8 M12 27 l8 -4"/>',
 "trofeu": '<path class="c" d="M17 6 H47 V22 a15 15 0 0 1 -30 0z"/><path class="t" d="M17 11 H8 q0 15 11 15 M47 11 H56 q0 15 -11 15 M32 36 V48"/><path class="c" d="M19 48 H45 V57 H19z"/>',
 "relogio": '<circle class="t" cx="32" cy="35" r="22"/><path class="t" d="M32 22 V36 L41 41 M26 5 H38"/>',
 "seta": '<path class="c" d="M32 4 L54 56 L32 45 L10 56z"/>',
 "lanterna": '<path class="c" d="M20 27 L13 16 V11 h38 V16 L44 27z"/><path class="c" d="M22 31 h20 V55 a5 5 0 0 1 -5 5 H27 a5 5 0 0 1 -5 -5z"/><rect class="v" x="29" y="37" width="6" height="10" rx="3"/><path class="f" d="M18 6 L16 2 M32 6 V2 M46 6 L48 2"/>',
 "manual": '<circle class="t" cx="32" cy="32" r="26"/><path class="t" d="M19 18 V46 M32 18 V46 M45 18 V32 H19"/>',
 "chef": '<path class="c" d="M16 40 Q4 35 8 24 Q12 14 22 17 Q26 6 38 9 Q46 11 46 18 Q58 18 57 29 Q56 37 48 40 V46 H16z"/><path class="c" d="M16 50 H48 V58 H16z"/>',
 "bussola": '<circle class="t" cx="32" cy="32" r="25"/><path class="c" d="M44 20 L36 36 L20 44 L28 28z"/><circle class="v" cx="32" cy="32" r="2.8"/>',
 "tomada": '<path class="c" d="M15 24 H49 V34 A17 17 0 0 1 15 34z"/><path class="t" d="M23 22 V8 M41 22 V8 M32 50 V60"/>',
 "nuvem": '<path class="c" d="M17 38 Q5 37 6 26 Q8 16 19 18 Q23 7 35 9 Q46 11 47 20 Q59 20 58 30 Q57 38 47 38z"/><path class="t" d="M20 46 L16 56 M33 46 L29 56 M46 46 L42 56"/>',
 "estrela": '<path class="c" d="M32 4 L40 24 L61 25 L45 39 L50 60 L32 48 L14 60 L19 39 L3 25 L24 24z"/>',
 "alerta": '<path class="c" d="M32 4 Q35 4 37 7 L60 50 Q62 57 55 58 H9 Q2 57 4 50 L27 7 Q29 4 32 4z"/><path class="vt" d="M32 21 V37"/><circle class="v" cx="32" cy="47" r="3.8"/>',
 "reboque": '<rect class="c" x="22" y="4" width="20" height="13" rx="4"/><path class="tt" d="M32 15 V29 Q47 32 47 44 A15 14 0 0 1 18 46"/><path class="c" d="M10 47 L17 32 L27 45z"/>',
 "luz": '<path class="c" d="M32 5 A19 19 0 0 1 43 39 q-2 2 -2 6 H23 q0 -4 -2 -6 A19 19 0 0 1 32 5z"/><path class="t" d="M24 52 H40 M28 59 H36"/>',
 "som": '<path class="c" d="M6 23 h11 L33 9 V55 L17 41 H6z"/><path class="t" d="M41 22 q7 10 0 20 M49 13 q13 19 0 38"/>',
 "busca": '<circle class="t" cx="27" cy="27" r="18"/><path class="tt" d="M42 42 L56 56"/><path class="f" d="M17 27 a10 10 0 0 1 10 -10"/>',
 "fazenda": '<path class="c" d="M5 30 L15 13 L32 4 L49 13 L59 30 L55 32 V59 H9 V32z"/><rect class="v" x="26" y="14" width="12" height="10" rx="1.5"/><rect class="v" x="20" y="33" width="24" height="26"/><path class="f" d="M20 33 L44 59 M44 33 L20 59"/>',
 "cooperativa": '<path class="c" d="M5 27 L19 14 L33 27 V59 H5z"/><path class="c" d="M37 37 L48 27 L59 37 V59 H37z"/><path class="vf" d="M5 35 H33 M5 47 H33 M37 47 H59"/><path class="f" d="M19 15 V5 H48 V28"/>',
 "balde": '<path class="t" d="M12 23 Q13 6 32 6 T52 23"/><path class="c" d="M9 22 H55 L49 55 a5 5 0 0 1 -5 4 H20 a5 5 0 0 1 -5 -4z"/><path class="vf" d="M14 33 q6 5 12 0 t12 0 t12 0"/>',
 "boi": '<path class="t" d="M17 21 Q4 19 7 6 M47 21 Q60 19 57 6"/><path class="c" d="M19 16 H45 L58 25 L47 32 L44 48 Q42 60 32 60 T20 48 L17 32 L6 25z"/><circle class="v" cx="25" cy="30" r="3"/><circle class="v" cx="39" cy="30" r="3"/><circle class="v" cx="27.5" cy="50" r="2.4"/><circle class="v" cx="36.5" cy="50" r="2.4"/>',
 "poeira": '<path class="t" d="M5 24 H36 a8.5 8.5 0 1 0 -8 -11 M5 36 H50 a8 8 0 1 1 -7 11 M5 48 H25 a5.5 5.5 0 1 1 -5 8"/><circle class="c" cx="51" cy="12" r="3.4"/><circle class="c" cx="58" cy="24" r="2.8"/><circle class="c" cx="34" cy="50" r="2.6"/>',
}
OUTROS = {"ajuda": "coracao", "prof": "pessoa", "sinalizador": "sinal", "ferramentas": "ferramenta", "diesel": "galao", "cozinheiro": "chef", "navegador": "bussola",
          "motorista": "volante", "mecanico": "ferramenta", "medico": "remedio", "meteorologista": "nuvem", "eletricista": "tomada", "explorador": "busca"}
ESTILO = """.t{fill:none;stroke:#fff;stroke-width:5.4;stroke-linecap:round;stroke-linejoin:round}.f{fill:none;stroke:#fff;stroke-width:3.8;stroke-linecap:round;stroke-linejoin:round}
.tt{fill:none;stroke:#fff;stroke-width:9;stroke-linecap:round;stroke-linejoin:round}.c{fill:#fff}
.v{fill:#000}.vf{fill:none;stroke:#000;stroke-width:3.8;stroke-linecap:round;stroke-linejoin:round}.vt{fill:none;stroke:#000;stroke-width:5.4;stroke-linecap:round;stroke-linejoin:round}"""


def folha(nomes, arquivo):
    corpo = ""
    for i, n in enumerate(nomes):
        x, y = i % 8 * 128, i // 8 * 128
        # máscara de luminância: branco aparece, preto apaga
        corpo += f'<mask id="m{i}" maskUnits="userSpaceOnUse" x="-2" y="-2" width="68" height="68">{I[n]}</mask><g transform="translate({x + 14},{y + 14}) scale({100 / 64})"><rect x="-2" y="-2" width="68" height="68" fill="#fff" mask="url(#m{i})"/></g>'
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024"><style>{ESTILO}</style>{corpo}</svg>'
    alvo = os.path.join(RAIZ, "assets/interface", arquivo)
    with tempfile.TemporaryDirectory() as d:
        open(d + "/a.html", "w").write(f'<body style="margin:0;background:transparent">{svg}</body>')
        js = f"""const {{chromium}}=require('/opt/node22/lib/node_modules/playwright');(async()=>{{const b=await chromium.launch();const p=await b.newPage({{viewport:{{width:1024,height:1024}}}});
await p.goto('file://{d}/a.html');await p.screenshot({{path:'{alvo}',omitBackground:true}});await b.close()}})()"""
        subprocess.run(["node", "-e", js], check=True)
    print(len(nomes), "ícones ->", alvo)


def main():
    nomes = list(I)
    for k in range(0, len(nomes), 64):
        folha(nomes[k:k + 64], f"icones{k // 64 + 1 if k else ''}.png")
    q = {n: [i % 64 % 8, i % 64 // 8] + ([i // 64 + 1] if i > 63 else []) for i, n in enumerate(nomes)}
    q.update({a: q[b] for a, b in OUTROS.items()})
    json.dump(q, open(os.path.join(RAIZ, "assets/interface/icones.json"), "w"), ensure_ascii=False)


main()
