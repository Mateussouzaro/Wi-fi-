#!/usr/bin/env python3
"""Sons de estúdio liberados pela Roblox para uso dentro da plataforma (Creator Store): só entram dois donos oficiais,
Pro Sound Effects (efeitos) e APM Music (músicas). Nada é baixado para o projeto nem reenviado: o jogo só aponta para o id.
  python3 -I tools/audio/sons_pro.py [regex]   confere dono e duração, mede o volume de cada gravação e grava assets/audio/sons.json
O volume de cada som sai da medida (dB) e do alvo da tabela, assim a mistura fica equilibrada sem adivinhar. Story: LASTBUS-SONS
"""
import concurrent.futures as cf, json, os, pathlib, re, subprocess, sys

RAIZ = pathlib.Path(__file__).resolve().parents[2]
DONOS = {7462895450: "Pro Sound Effects", 7462718749: "APM Music"}
MEDIDAS = RAIZ / "assets/audio/medidas.json"
L = True

# nome: (ids, alvo em dB [nível do trecho mais forte que se quer ouvir], alcance em studs [0 = na cabeça], laço, uso[, trecho (de, até) em s])
SONS = {
    # ---- ônibus
    "motor_lento": ([9112973073], -25, 170, L, "marcha lenta do motor a diesel; PlaybackSpeed 1 = 640 rpm", (15.9, 19.4)),
    "motor_giro": ([9112735637], -21, 260, L, "motor puxando; PlaybackSpeed 1 = 1680 rpm", (40.5, 51.5)),
    "motor_fora": ([9112736299], -23, 320, L, "o mesmo motor ouvido de fora; PlaybackSpeed 1 = 1940 rpm", (1, 17)),
    "motor_liga": ([9125346910, 9125346928], -16, 160, 0, "arranque de motor velho"),
    "motor_engasga": ([9125657723, 9125657802], -19, 160, 0, "tentativa que não pega"),
    "buzina": ([9114661198, 9114661361], -9, 900, 0, "uma buzinada"),
    "buzina_dupla": ([9114661215, 9114660891], -8, 1100, 0, "duas buzinadas: chamada"),
    "porta": ([9114660506, 9114660515, 9114660720, 9114660705], -16, 110, 0, "porta sanfonada a ar"),
    "ar": ([9114659986, 9114659994, 9114660025, 9114659843], -17, 130, 0, "freio de mão soltando o ar"),
    "freia": ([9120399077, 9120399191], -18, 240, 0, "pneu arrastando numa freada forte; cortar em 1,5 s"),
    "pista": ([9112886237], -27, 130, L, "pneu rolando no asfalto; volume pela velocidade"),
    "lataria": ([9119682950], -24, 70, L, "molas e lataria rangendo; volume pela velocidade e pelos buracos"),
    "limpador": ([9112906343], -28, 40, L, "limpador de para-brisa"),
    "batida": ([9116546593, 9116546968, 9120369181, 9120368953], -9, 320, 0, "ônibus batendo"),
    "tombo": ([9116546325, 9120479801], -6, 420, 0, "ônibus tombando"),
    "range": ([9126282474, 9126282111, 9126282061], -17, 120, 0, "carroceria torcendo no vento"),
    "catraca": ([9119563157, 9119563672, 9119563016, 9119562986, 9119562872, 9119563685], -20, 45, 0, "passar na catraca"),
    "banco": ([9113470020, 9113470802], -26, 25, 0, "sentar"),
    # ---- tempo
    "vento": ([9113732233, 9113732046], -20, 0, L, "vento em volta; volume pela distância do tornado"),
    "vento_dentro": ([9113203961], -23, 0, L, "assobio nas frestas do ônibus"),
    "tornado": ([9125970753], -11, 0, L, "o ronco grave do Devorador; volume pela distância"),
    "tornado_agua": ([9120549896], -14, 0, L, "o rugido largo dele, PlaybackSpeed .6"),
    "chuva": ([9112858837], -26, 0, L, "chuva forte do lado de fora"),
    "chuva_teto": ([9118033647], -24, 0, L, "chuva no teto do ônibus", (0, 55)),
    "granizo": ([9114658934], -17, 0, L, "pedra de gelo na lata"),
    "folhas": ([9117078622, 9117078532], -24, 60, 0, "folhas e jornais passando no vento"),
    "trovao": ([9120021237, 9120020295, 9120019110, 9120019320], -13, 0, 0, "trovão longe"),
    "raio": ([9116282544, 9116282647, 9116282646, 9116282791], -6, 900, 0, "raio caindo perto"),
    # ---- cidade se desmanchando
    "vidro": ([9113631735, 9119913393, 9118763343, 9114614830, 9114600644], -13, 260, 0, "vidraça estourando"),
    "telhado": ([9119068636, 9119068481, 9119068619, 9118065714], -12, 340, 0, "telha e chapa soltando"),
    "desaba": ([9120828995, 9120957463, 9120957469, 9113966910, 9113967018], -8, 520, 0, "prédio desabando"),
    "poste": ([9116762340, 9116762364, 9116763455], -9, 380, 0, "poste caindo"),
    "faisca": ([9116275998, 9116279561, 9116276946], -16, 160, 0, "fio em curto"),
    "impacto": ([9116523525, 9116523281, 9116523119, 9116522890], -10, 260, 0, "destroço batendo"),
    "galho": ([9120258937, 9120259141, 9120258942], -15, 220, 0, "árvore quebrando"),
    "vaca": ([9113626093, 9113629087, 9113625767], -11, 420, 0, "a vaca"),
    "latido": ([9114370190], -15, 140, 0, "o Caramelo late duas vezes", (4.82, 5.54)),
    "latidos": ([9114370190], -13, 220, 0, "o Caramelo avisando: quatro latidos", (.93, 2.46)),
    "sirene": ([9113073742], -17, 900, 0, "sirene da defesa civil"),
    # ---- lugares e tarefas
    "gerador_puxa": ([9116246945], -17, 90, 0, "puxando a corda do gerador"),
    "gerador": ([9112787430], -24, 130, L, "gerador ligado, PlaybackSpeed .6"),
    "energia": ([9117882503], -17, 0, 0, "a luz voltando"),
    "apagao": ([9117871125, 9117873165], -11, 0, 0, "a luz caindo na avenida"),
    "bomba": ([9114557897], -20, 70, L, "bomba de diesel puxando", (1, 5)),
    "sino": ([9113649171], -17, 60, 0, "sininho da bomba: tanque abastecido"),
    "sino_igreja": ([9113804436], -17, 520, L, "o sino da capela tocando sozinho com o vento do Devorador", (0, 16.4)),
    "manivela": ([9120578289], -18, 80, L, "manivela do tambor"),
    "despeja": ([9117643084, 9117644077], -19, 45, L, "galão sendo despejado"),
    "chave": ([9118046771, 9118048125], -24, 55, L, "chave de catraca no motor ou na roda"),
    "martelo": ([9125672562, 9125672731, 9125671932], -15, 90, 0, "remendando a lataria"),
    "porta_aco": ([9113560801, 9113561044], -15, 140, 0, "porta de aço de enrolar"),
    "porta_ferro": ([9116603727, 9116603454, 9116603597], -17, 90, 0, "saída lateral do mercado"),
    "portao": ([9116983417], -10, 420, 0, "o portão do abrigo fechando"),
    "alavanca": ([9116259834, 9116260150, 9116260154], -13, 90, 0, "alavanca do portão"),
    "busca": ([9120189333, 9120189346], -23, 45, L, "revirando caixas"),
    "maquina": ([9113703887, 9113704200], -17, 60, 0, "máquina de lanche entregando"),
    "geladeira": ([9118124760, 9118125101], -20, 40, 0, "abrir a geladeira"),
    "frigideira": ([9114542867], -26, 45, L, "cozinhando no ônibus", (4, 20)),
    # ---- gente
    "pega": ([9113259885, 9113260699, 9113260851], -23, 30, 0, "guardar na mochila"),
    "galao": ([9125743371, 9125744736], -17, 55, 0, "pegar ou largar coisa pesada"),
    "come": ([9113138415], -24, 25, 0, "comendo; cortar em 2 s"),
    "bebe": ([9114172117, 9114172296], -22, 25, 0, "bebendo"),
    "curativo": ([9113836624, 9113836270], -21, 25, 0, "atadura"),
    "cai": ([9113470178, 9113469292, 9113481976], -15, 70, 0, "alguém caiu"),
    "coracao": ([9043365842], -20, 0, L, "vida por um fio"),
    "ofegante": ([9125572110], -24, 20, 0, "sem fôlego"),
    # ---- interface
    "clique": ([9119717523, 9119717529], -27, 0, 0, "botão"),
    "papel": ([9125723208, 9125722939, 9125722099], -27, 0, 0, "abrir um painel"),
    "placa": ([9120708843, 9120709480, 9120709195], -26, 0, 0, "objetivo novo"),
    "voto": ([9117569237], -20, 0, 0, "carimbo do voto"),
    "erro": ([9113085665, 9113085764], -25, 0, 0, "não pode"),
    "perigo": ([9113399926], -21, 0, 0, "aviso de perigo na tela"),
    "radio_liga": ([9118028978, 9117158538], -23, 60, 0, "sintonizando"),
    "chiado": ([9112851641], -40, 60, L, "chiado do rádio por baixo da voz"),
    # ---- música
    "menu": ([1835539100], -22, 0, L, "violão brasileiro na abertura e na rodoviária"),
    "forro": ([1845873513, 1840862706, 1837199714], -25, 85, 0, "forró no rádio do ônibus: acaba uma, entra outra"),
    "tensao": ([1839631862], -25, 0, L, "ele está chegando"),
    "fuga": ([1838618449, 1835729280], -21, 0, L, "ele está perto"),
    "vitoria": ([1841990283], -14, 0, 0, "portão fechado: samba"),
    "derrota": ([1841186624, 1841186618], -14, 0, 0, "acabou a viagem"),
}


def curl(url, *a):
    return subprocess.run(["curl", "-sS", "-m", "60", *a, url], capture_output=True).stdout


def detalhes(ids):
    r = {}
    for k in range(0, len(ids), 40):
        lote = ids[k:k + 40]
        d = json.loads(curl("https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=" + ",".join(map(str, lote))) or b"{}")
        for x in d.get("data", []):
            a, c = x["asset"], x.get("creator") or {}
            r[a["id"]] = {"nome": a.get("name", ""), "s": a.get("duration"), "dono": c.get("id")}
    return r


def mede(i, de=None, ate=None):
    """nível do décimo de segundo mais forte (percentil 97) do trecho, em dB. Baixa só para medir e apaga."""
    import numpy as np
    loc = json.loads(curl(f"https://assetdelivery.roblox.com/v2/assetId/{i}") or b"{}").get("locations")
    if not loc:
        return None
    som = curl(loc[0]["location"], "--compressed")
    corte = (["-ss", str(de)] if de else []) + (["-to", str(ate)] if ate else [])
    pcm = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", *corte, "-ac", "1", "-ar", "11025", "-f", "f32le", "-"], input=som, capture_output=True).stdout
    x = np.frombuffer(pcm, dtype="<f4")
    n = 1102
    if len(x) < n:
        return round(float(20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-6)), 1) if len(x) else None
    e = [np.sqrt((x[k:k + n] ** 2).mean()) for k in range(0, len(x) - n + 1, n)]
    return round(float(20 * np.log10(np.percentile(e, 97) + 1e-6)), 1)


def emenda(i, de, ate, folga=.6):
    """(de, ate) ajustados para o laço não dar estalo: perto de `ate`, o instante em que a onda mais se parece com a de `de`"""
    import numpy as np
    import scipy.signal as sg
    loc = json.loads(curl(f"https://assetdelivery.roblox.com/v2/assetId/{i}") or b"{}").get("locations")
    som = curl(loc[0]["location"], "--compressed")
    pcm = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-ss", str(max(0, de - 1)), "-to", str(ate + folga + .2), "-ac", "1", "-ar", "22050", "-f", "f32le", "-"], input=som, capture_output=True).stdout
    x, fs = np.frombuffer(pcm, dtype="<f4"), 22050
    base, n = max(0, de - 1), int(.06 * fs)
    a, b = int((ate - folga - base) * fs), min(len(x) - n, int((ate + folga - base) * fs))
    e = np.sqrt(np.convolve(x[a:b + n] ** 2, np.ones(n), "valid"))
    melhor = (-1, 0, 0)
    for o in range(int((de - base) * fs), int((de - base + folga) * fs), int(.012 * fs)):  # o começo também pode andar um pouco
        ref = x[o:o + n]
        c = sg.fftconvolve(x[a:b + n], ref[::-1], "valid")[:len(e)]
        r = c / (e[:len(c)] * np.sqrt((ref ** 2).sum()) + 1e-9)
        k = int(np.argmax(r))
        melhor = max(melhor, (float(r[k]), o, a + k))
    return [round(base + melhor[1] / fs, 4), round(base + melhor[2] / fs, 4)], round(melhor[0], 2)


def main():
    filtro = re.compile(sys.argv[1] if len(sys.argv) > 1 else ".")
    med = json.loads(MEDIDAS.read_text()) if MEDIDAS.exists() else {}
    falta = {}
    for nome, s in SONS.items():
        t = s[5] if len(s) > 5 else (None, None)
        for i in s[0]:
            k = f"{i}:{t[0]}-{t[1]}"
            if k not in med and filtro.search(nome):
                falta[k] = (i, *t)
    info = detalhes(sorted({i for s in SONS.values() for i in s[0]}))
    with cf.ThreadPoolExecutor(6) as ex:
        for k, v in zip(falta, ex.map(lambda a: mede(*a), falta.values())):
            if v is None:
                print("sem medida:", k)
            else:
                med[k] = v
    saida, erros = {}, 0
    for nome, s in SONS.items():
        ids, alvo, alcance, laco, uso = s[:5]
        t = s[5] if len(s) > 5 else None
        vols = []
        for i in ids:
            d = info.get(i)
            if not d or d["dono"] not in DONOS:
                print(f"  ! {nome}: {i} não é da biblioteca oficial ({d})")
                erros += 1
            m = med.get(f"{i}:{t[0] if t else None}-{t[1] if t else None}")
            vols.append(round(min(10, 10 ** ((alvo - m) / 20)), 3) if m is not None else 0.5)
        saida[nome] = {"ids": ids, "vols": vols, "alcance": alcance, "laco": bool(laco), "uso": uso}
        if t:
            k = f"{ids[0]}:{t[0]}-{t[1]}:laço"
            if laco and k not in med:
                med[k], nota = emenda(ids[0], *t)
                print(f"{nome}: laço {med[k]} encaixe {nota}")
            saida[nome]["regiao"] = med[k] if laco else list(t)
        if filtro.pattern != ".":
            if filtro.search(nome):
                print(nome, saida[nome]["vols"], [info.get(i, {}).get("nome") for i in ids])
    MEDIDAS.write_text(json.dumps(med, indent=0, sort_keys=True) + "\n")
    (RAIZ / "assets/audio/sons.json").write_text(json.dumps(saida, ensure_ascii=False, indent=1) + "\n")
    altos = [f"{n}={max(q['vols'])}" for n, q in saida.items() if max(q["vols"]) >= 6]
    print(f"{len(saida)} sons, {sum(len(q['ids']) for q in saida.values())} gravações, {erros} erros; reforço alto: {altos}")
    return erros


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
