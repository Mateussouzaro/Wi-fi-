#!/usr/bin/env python3
"""Sons gravados em estúdio, liberados pela Roblox para uso dentro da plataforma (Creator Store).

Só entram dois donos oficiais: Pro Sound Effects (efeitos) e APM Music (músicas).
  python3 tools/modelagem/sons_pro.py      confere cada id (dono, tipo, duração) e grava assets/audio/profissionais.json
Nada é baixado nem reenviado: o jogo só aponta para o id. Story: FACELESS-AUDIO
"""
import concurrent.futures as cf, json, pathlib, subprocess, sys

RAIZ = pathlib.Path(__file__).resolve().parents[2]
DONOS = {7462895450: "Pro Sound Effects", 7462718749: "APM Music"}
L = True

# nome: (ids, volume, alcance em studs [0 = som na cabeça do jogador], laço, uso)
SONS = {
    # ---- a criatura
    "ele_respira": ([9112863325], .55, 55, L, "respiração pesada dele, sempre presa ao corpo; PlaybackSpeed .82"),
    "ele_respira_perto": ([9113984056, 9113984054, 9113983944], .7, 22, 0, "quando ele está do outro lado da porta do armário ou parado atrás do jogador"),
    "ele_murmura": ([9116964200, 9116964049, 9116964823, 9125694083], .45, 70, 0, "garganta fechada, de vez em quando na patrulha; anuncia a direção dele"),
    "ele_rosna": ([9113973119, 9113971433, 9113972334], .5, 45, 0, "investigando um barulho; PlaybackSpeed .8"),
    "ele_grito": ([9114568392, 9114567451, 9114568532, 9114567638], .8, 220, 0, "o rosto abre e a perseguição começa; corta com fade de .4 s depois de 5 s"),
    "ele_grito_longe": ([9114568703, 9114570561, 9114569897], .35, 400, 0, "eco num andar distante; EqualizerSoundEffect HighGain -18"),
    "ele_abre": ([9113734494, 9113734503], .8, 60, 0, "a pele do rosto rasgando; junto com ele_estalo"),
    "ele_estalo": ([9113542363, 9113546532, 9119559518, 9119560180], .65, 45, 0, "ossos quando inclina a cabeça, vira ou agacha para passar na porta"),
    "ele_pega": ([1839909498, 1845391028], .85, 0, 0, "o golpe da captura, só para quem foi pego"),
    "ele_unhas": ([9118838947, 9118840028, 9120431936], .5, 50, 0, "unhas na parede ou na porta enquanto procura"),
    "ele_duto": ([9116770610, 9125667610], .7, 80, 0, "rastejando dentro do teto ou da passagem de manutenção"),
    "ele_grade_duto": ([9114199890], .75, 90, 0, "arrancando a tampa do duto para sair"),
    "ele_arrasta": ([9113464694, 9119199953], .55, 60, 0, "arrastando a vítima ou um móvel"),
    # ---- portas
    "porta_abre": ([9114829386, 9114829489, 9114829234, 9114829610, 9114829600], .6, 60, 0, "porta de quarto do hotel, abrir e fechar normais"),
    "porta_fecha": ([9114829383, 9114829250, 9114829485, 9114142598], .6, 60, 0, "porta de quarto do hotel fechando"),
    "porta_devagar": ([9120838740, 9120839010, 9120839174, 9120839364, 9120838480], .5, 40, 0, "abrindo agachado, ou porta que se abre sozinha"),
    "porta_bate": ([9114153270, 9114153397, 9114136719], .8, 130, 0, "batida que chama a criatura"),
    "trancada": ([9113366437, 9118062102, 9119571763], .6, 45, 0, "maçaneta de porta trancada"),
    "destranca": ([9116324157, 9116169299, 9116238259], .6, 35, 0, "chave girando"),
    "porta_forcada": ([9114152831, 9114152581, 9114152830], .85, 110, 0, "ele sacudindo a porta com alguém dentro"),
    "porta_quebra": ([9120957463, 9120803189], .9, 150, 0, "a porta cede"),
    "porta_metal": ([9116604303, 9116604318, 9114882298], .6, 80, 0, "portas técnicas e escada de emergência"),
    "batidas": ([9114141047, 9120918608, 9120918621, 9120918417, 9120918534], .6, 60, 0, "alguém batendo na porta; na imitação, três batidas lentas"),
    "socos_porta": ([9114140374, 9114140342, 9114140663, 9114140488], .7, 160, 0, "pancadas longe, em outro corredor"),
    # ---- móveis e esconderijos
    "armario": ([9113817164, 9113817450, 9113817457, 9113817144], .55, 40, 0, "porta do guarda-roupa"),
    "gaveta": ([9114061430, 9114061411, 9114061551], .5, 30, 0, "gaveta de madeira"),
    "arquivo": ([9116570547], .5, 40, 0, "gaveta de metal do escritório"),
    "cama": ([9113384560, 9113384799], .5, 30, 0, "entrar ou sair de baixo da cama"),
    "pano": ([9113824230, 9113824860, 9113822958, 9113823418, 9113823745], .35, 18, 0, "roupa ao agachar, pegar item, mexer no inventário"),
    "cortina": ([9114019660, 9114020303, 9114019384], .5, 40, 0, "cortina do box"),
    # ---- itens
    "chave": ([9116179595], .55, 25, 0, "pegar chaves"),
    "papel": ([9118835414, 9118834542], .45, 18, 0, "abrir documento"),
    "lanterna": ([9119713951, 9119713923], .45, 25, 0, "liga e desliga a lanterna"),
    "interruptor": ([9125609743, 9125609695, 9125609497], .5, 35, 0, "interruptor de luz do quarto"),
    "sino_balcao": ([9125485591, 9125485659, 9125485871], .7, 140, 0, "campainha da recepção; chama a criatura"),
    # ---- energia, porão e garagem
    "gerador_falha": ([9125657802], .75, 110, 0, "tentativa que não pega"),
    "gerador": ([9112769417], .6, 130, L, "gerador ligado"),
    "disjuntor": ([9119717074, 9119717286, 9119717089, 9119716802], .6, 45, 0, "encaixar fusível, ligar chave geral"),
    "faisca": ([9116276051, 9116275998, 9116277954], .55, 60, 0, "curto no quadro de luz"),
    "alavanca": ([9125626484, 9125626281, 9125626478], .75, 70, 0, "alavanca do gerador e do portão"),
    "apagao": ([9117871125, 9117873165], .8, 0, 0, "a energia cai no hotel inteiro"),
    "portao": ([9116983417], .8, 180, 0, "motor do portão da garagem, 13 s; emendar com fade até abrir"),
    "alarme_carro": ([9113719289], .7, 260, 0, "alarme de carro na garagem; chama a criatura"),
    "motor_carro": ([9125346573], .75, 150, 0, "o carro da fuga pegando"),
    # ---- luzes
    "zumbido": ([9112823813, 9112823811], .12, 22, L, "lâmpada velha; no máximo 4 ligadas perto do jogador"),
    "estalo_luz": ([9119583983, 9119583974, 9116276051], .4, 45, 0, "falha de lâmpada"),
    "lampada_quebra": ([9114592245, 9114592716, 9114592102], .6, 80, 0, "a lâmpada estoura quando ele passa"),
    # ---- elevador e telefone
    "elevador": ([9114533605, 9114533171], .6, 60, 0, "cabine em movimento, 40 a 48 s"),
    "elevador_porta": ([9114305290, 9114305596, 9114305607], .6, 70, 0, "porta do elevador, já com o sino"),
    "grade": ([9117909821, 9117913868], .65, 80, 0, "grade pantográfica"),
    "telefone": ([9117304268, 9117303963], .65, 170, 0, "telefone antigo do quarto ou da recepção"),
    # ---- sala de segurança
    "tecla": ([9125418636, 9125418635], .45, 25, 0, "teclado do elevador"),
    "erro": ([9113085665, 9113085764], .4, 40, 0, "código errado"),
    "fita_entra": ([9118329008], .5, 25, 0, "a fita entrando no aparelho"),
    "fita_botao": ([9114213314, 9114213410], .45, 20, 0, "botões do videocassete"),
    "chuvisco": ([9126161244, 9126161287, 9126160991, 9126161345], .35, 40, 0, "falha de imagem no monitor e quando ele está perto do jogador"),
    "tv_liga": ([9119974504], .4, 40, 0, "televisão ligando sozinha; usar os primeiros 4 s"),
    # ---- o hotel vivo (sorteio a cada 18 a 50 s, longe do jogador, nunca durante a perseguição)
    "predio": ([9113134661, 9113134898, 9113135451, 9113134455, 9113135641, 9113135175, 9113135029, 9113135630, 9113134899, 9113136419, 9113136001, 9113135034], .45, 160, 0, "o prédio rangendo e batidas em outros quartos"),
    "tabua": ([9114493393, 9114493410, 9114496277, 9114496099, 9114495966], .4, 45, 0, "tábua que cede sob quem anda"),
    "passos_atras": ([9120836291, 9120836780], .45, 40, 0, "alguém na ponta dos pés, atrás do jogador; para quando ele vira"),
    "sussurro": ([9125440141, 9125440130, 9125440168, 9125440171], .35, 45, 0, "vozes de vento junto à parede"),
    "carrinho": ([9114734918, 9114734856, 9114734394], .5, 120, 0, "carrinho de malas andando sozinho no corredor"),
    "caixa_musica": ([9117044359], .5, 70, 0, "caixinha de música dando corda e parando"),
    "relogio_bate": ([9116466177], .55, 170, 0, "relógio do saguão batendo a meia hora"),
    "gota": ([9114176973, 9114180209], .35, 35, 0, "torneira do banheiro e cano do porão"),
    "metal_longe": ([9119386913, 9119387133, 9119388194, 9119386733, 9114225758], .5, 260, 0, "pancadas graves no porão e na garagem"),
    "tubo_geme": ([9126148927, 9126147232, 9126148043], .4, 120, 0, "cano gemendo"),
    # ---- tempo lá fora
    "chuva": ([9112856768], .3, 0, L, "chuva ouvida de dentro; .3 no saguão, .12 no corredor, 0 no porão"),
    "trovao": ([9120021794, 9120021539], .55, 0, 0, "junto com o clarão da janela, 0,6 a 2 s depois"),
    "vento": ([9113286969], .2, 0, L, "vento na garagem e na escada"),
    "janela": ([9120764870], .35, 50, 0, "caixilho tremendo"),
    # ---- jogador
    "susto_folego": ([9125572450, 9114554949, 9125572759], .5, 18, 0, "puxada de ar no susto"),
    "ofegante": ([9125572110], .4, 18, 0, "sem fôlego depois de correr"),
    "corpo_cai": ([9113479635, 9113479755, 9113480915], .7, 60, 0, "jogador derrubado"),
    # ---- ambiências (na cabeça do jogador, trocam por zona com fade de 2 s)
    "ambiente_hotel": ([9119514343], .22, 0, L, "saguão e corredores"),
    "ambiente_quarto": ([9112775175, 9112775414], .16, 0, L, "dentro dos quartos"),
    "ambiente_subsolo": ([9120406603, 9112795295], .26, 0, L, "porão, geradores e garagem"),
    # ---- música
    "menu": ([1845480542], .35, 90, L, "valsa de salão no gramofone do saguão (3D); equalizador de rádio velho e PlaybackSpeed .94"),
    "agulha": ([9125797069, 9118086936], .5, 90, 0, "a agulha arranha e a valsa morre quando a partida começa"),
    "tensao": ([1839997449, 1839997418], .3, 0, L, "ele está perto mas ainda não viu ninguém; volume segue a distância"),
    "coracao": ([9043365842], .5, 0, L, "escondido com ele perto; PlaybackSpeed de .75 (72 bpm) a 1.35 (130 bpm)"),
    "perseguicao": ([1836325323, 1841476877], .5, 0, L, "perseguição; entra com fade de .3 s e sai em 3 s"),
    "perseguicao_final": ([1838626086], .55, 0, L, "a fuga pela garagem"),
    "susto_leve": ([1839909504, 9117314201, 9120574824, 9120574965], .5, 0, 0, "ele aparece no fim do corredor; porta que abre sozinha"),
    "susto_forte": ([9040287396, 1839909498], .7, 0, 0, "usar no máximo 2 vezes por partida"),
    "revelacao": ([9117320684, 9117320244], .45, 0, 0, "a gravação mostra a pessoa a mais"),
    "vitoria": ([9043603230], .5, 0, 0, "a tela de fuga"),
    "derrota": ([1839909461, 1841991402], .5, 0, 0, "ninguém escapou"),
    "maquina_escrever": ([9120299710, 9120299595, 9120299677, 9120300060], .3, 0, 0, "letra a letra no título do capítulo"),
    # ---- etapa 2b: restaurante, cozinha, lavanderia, laboratório, dutos e passagem
    "jantar_fantasma": ([9112862413, 9112862744, 9112862766], .16, 0, 0, "vozes e talheres de um jantar que não existe; entra baixinho no salão vazio e corta de uma vez quando alguém chega a uma mesa"),
    "cadeira_arrasta": ([9113776775, 9113776616, 9126279953], .5, 55, 0, "cadeira do restaurante que se vira sozinha"),
    "piano_nota": ([9117324671, 9117324943], .3, 90, 0, "cordas do piano batidas lá do fundo; tocar só 1,5 s, com fade"),
    "tampa_prata": ([9117852874], .5, 25, 0, "levantar a tampa do 13º prato"),
    "louca": ([9114117322, 9114117218, 9114117441], .4, 40, 0, "louça tremendo na prateleira e nas mesas quando ele passa perto"),
    "vaivem": ([9114750269, 9114750355], .4, 45, 0, "porta de vaivém da cozinha batendo de volta"),
    "panelas": ([9125720211, 9125719822, 9125720553], .5, 60, 0, "varal de panelas balançando sozinho"),
    "panela_cai": ([9116736647, 9116736663, 9116736883], .7, 110, 0, "tampa ou panela que cai no chão da cozinha; ele ouve"),
    "monta_carga": ([9114203836, 9114203832, 9114204001], .6, 80, 0, "monta-cargas subindo sozinho"),
    "monta_sino": ([9119642861], .5, 70, 0, "sininho do monta-cargas ao chegar"),
    "geladeira_abre": ([9118124760, 9118125659, 9118125101], .55, 35, 0, "trinco e porta da geladeira"),
    "geladeira_fecha": ([9118130262, 9118129571, 9118127666], .55, 35, 0, "geladeira fechando por dentro"),
    "geladeira_zumbe": ([9125446564], .22, 26, L, "motor da geladeira e do tanque"),
    "lavadora": ([9112870980, 9118891774, 9112871139], .5, 60, L, "lavadora trabalhando sozinha"),
    "lavadora_liga": ([9120492411], .6, 40, 0, "o botão girando antes de a lavadora ligar sozinha"),
    "lavadora_porta": ([9120492572], .5, 35, 0, "porta redonda da lavadora"),
    "lencol": ([9113819689, 9113819190, 9113819586, 9113818686], .35, 24, 0, "lençol do varal encostando em alguém"),
    "tanque_borbulha": ([9119223551, 9125959246], .3, 28, 0, "bolha grossa subindo no tanque do laboratório"),
    "vidro_estoura": ([9114590265, 9114592245, 9114592567], .8, 120, 0, "tanque do laboratório estourando nas costas"),
    "passos_molhados": ([9120589946, 9120590107], .4, 50, 0, "alguém molhado indo embora do laboratório"),
    "painel_corre": ([9125441154, 9113807062], .5, 45, 0, "painel do mural recuando e correndo por dentro da parede"),
    "duto_rasteja": ([9119068481, 9119068619, 9119068827], .45, 70, 0, "joelho e mão na chapa do duto; ele ouve"),
}


def g(url):
    r = subprocess.run(["curl", "-sS", "-m", "60", url], capture_output=True, text=True)
    return json.loads(r.stdout or "{}")


def main():
    todos = sorted({i for s in SONS.values() for i in s[0]})
    lotes = [todos[i:i + 30] for i in range(0, len(todos), 30)]
    with cf.ThreadPoolExecutor(6) as ex:
        res = list(ex.map(lambda l: g("https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=" + ",".join(map(str, l))), lotes))
    info = {x["asset"]["id"]: x for r in res for x in r.get("data", [])}
    ruins, saida = [], {}
    for nome, (ids, vol, alc, laco, uso) in SONS.items():
        itens = []
        for i in ids:
            x = info.get(i)
            dono = (x or {}).get("creator", {}).get("id")
            if not x or dono not in DONOS or x["asset"].get("typeId") != 3:
                ruins.append(f"{nome} {i}: {'não existe' if not x else x['asset'].get('typeId')} dono {dono}")
                continue
            itens.append({"id": i, "s": x["asset"].get("duration"), "nome": x["asset"].get("name"), "de": DONOS[dono]})
        saida[nome] = {"ids": [k["id"] for k in itens], "vol": vol, "alcance": alc, "laco": bool(laco), "uso": uso, "fonte": itens}
    (RAIZ / "assets/audio/profissionais.json").write_text(json.dumps(saida, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(len(saida), "nomes,", len(todos), "gravações;", len(ruins), "com problema")
    print("\n".join(ruins))
    return bool(ruins)


if __name__ == "__main__":
    sys.exit(main())
