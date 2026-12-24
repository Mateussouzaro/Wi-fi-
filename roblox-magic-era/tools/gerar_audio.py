"""Story narration (Brazilian Portuguese) and finisher sounds of MAGIC ERA.

The narration texts come from src/Config.lua (C.PROLOGO and C.CAPITULOS: every `id = "...", ... texto = "..."`),
plus the announcer line of the finishing blows; the sounds are described below. Voices and sounds are made
with ElevenLabs (the proxy adds the API key), uploaded as Audio assets of the owner (Open Cloud; the proxy adds
that key too) and recorded in data/audios.json; src/AudioIds.lua gets the ids and the lengths (s).
Resumable: an entry whose text did not change is not made again.

Usage: python3 tools/gerar_audio.py <folder for the mp3 files>
"""
import hashlib, json, os, re, subprocess, sys, time

PASTA = sys.argv[1]
os.makedirs(PASTA, exist_ok=True)
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SAIDA = os.path.join(RAIZ, 'data', 'audios.json')
USER = '7901217110'
VOZ = 'ZgWGwzMsJ3WrDwnUZrDQ'  # "Wesley - Documentary", a deep Brazilian narrator (ElevenLabs voice library)

cfg = open(os.path.join(RAIZ, 'src', 'Config.lua'), encoding='utf-8').read()
falas = {}
for m in re.finditer(r'id = "(\w+)"[^{}]*?texto = "([^"]+)"', cfg, re.S):
    falas[m.group(1)] = m.group(2)
falas['voz_finalizacao'] = 'FINALIZAÇÃO!'
SONS = {
    'sfx_uivo': ('a ghostly wolf howl echoing into the sky over a swirling mystical wind, fantasy', 3.0),
    'sfx_pedra': ('stone petrifying with a crackle, glowing cracks, then a heavy rock statue shattering into pieces', 3.0),
    'sfx_livro': ('magic chains snapping tight, then a giant heavy book slamming shut with a deep boom and fluttering pages', 3.0),
    'sfx_armadura': ('metal armor pieces bursting apart and clattering on the ground, then a holy angelic choir swell of light', 3.5),
    'sfx_colapso': ('a massive stone golem collapsing, deep rumble, boulders crashing down, green magic energy explosion', 4.0),
    'sfx_eclipse': ('a dark magic black hole vortex sucking everything in with a deep rising whoosh, then an implosion boom', 3.0),
    'sfx_cranio': ('a spectral demonic skull rising from the ground with an eerie purple fire roar, then a deep jaw snap', 3.0),
    'sfx_ossos': ('a skeleton collapsing, bones rattling into a pile, then a gust of wind blowing dust away', 3.0),
    'sfx_finalizar': ('cinematic fighting game finishing blow, huge deep impact boom with a slow motion whoosh and a gong', 2.5),
}

# background music (Eleven Music): instrumental, made to loop
MUSICAS = {
    'mus_menu': ('Instrumental epic orchestral fantasy main title theme for a magic knights adventure game: soaring french horns and strings, '
                 'a heroic memorable melody, choir pads, timpani swells, majestic and inspiring, ends calmly so it can loop, no vocals', 80000),
    'mus_aurelia': ('Instrumental fantasy RPG exploration theme for a sunny medieval kingdom of knights and magic: warm strings, wooden flute melody, '
                    'harp arpeggios, light hand percussion and lute, hopeful and adventurous, relaxed tempo, seamless loop, no vocals', 120000),
    'mus_noite': ('Instrumental calm fantasy night theme for a peaceful medieval kingdom under the stars: soft harp, gentle music box, '
                  'warm low strings, slow and dreamy, peaceful and a little magical, seamless loop, no vocals, no drums', 100000),
    'mus_vale': ('Instrumental mysterious fantasy theme for a farming valley watched by a giant ancient horned skull on a forested hill: '
                 'low cellos, eerie distant choir, folk fiddle and hurdy-gurdy, slow tribal drums, melancholic and ominous but beautiful, seamless loop, no vocals', 120000),
    'mus_chefe': ('Instrumental intense fantasy boss battle music against an ancient stone golem: driving orchestral percussion and taiko drums, '
                  'aggressive staccato strings, brass stabs, dark choir chants, fast tempo, epic and dangerous, seamless loop, no vocals', 90000),
}

feitos = json.load(open(SAIDA)) if os.path.exists(SAIDA) else {}


def hashof(*partes):
    return hashlib.sha1('|'.join(str(p) for p in partes).encode()).hexdigest()[:12]


def curl(args, saida=None):
    cmd = ['curl', '-s', '-m', '240'] + args
    if saida:
        cmd += ['-o', saida, '-w', '%{http_code}']
    return subprocess.run(cmd, capture_output=True, text=True).stdout


def duracao(f):
    out = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', f], capture_output=True, text=True).stdout
    return round(float(out.strip()), 2)


def gerar_fala(k, texto, f):
    corpo = json.dumps({'text': texto, 'model_id': 'eleven_multilingual_v2',
                        'voice_settings': {'stability': 0.45, 'similarity_boost': 0.8, 'style': 0.35 if k != 'voz_finalizacao' else 0.8, 'use_speaker_boost': True}})
    return curl(['-X', 'POST', 'https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=mp3_44100_128' % VOZ,
                 '-H', 'Content-Type: application/json', '--data-binary', corpo], f)


def gerar_som(texto, seg, f):
    corpo = json.dumps({'text': texto, 'duration_seconds': seg, 'prompt_influence': 0.5})
    return curl(['-X', 'POST', 'https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128',
                 '-H', 'Content-Type: application/json', '--data-binary', corpo], f)


def gerar_musica(texto, ms, f):
    corpo = json.dumps({'prompt': texto, 'music_length_ms': ms})
    return curl(['-X', 'POST', 'https://api.elevenlabs.io/v1/music?output_format=mp3_44100_128',
                 '-H', 'Content-Type: application/json', '--data-binary', corpo], f)


def enviar(k, f, desc):
    req = json.dumps({'assetType': 'Audio', 'displayName': ('ME ' + k)[:50], 'description': 'Magic Era - ' + desc,
                      'creationContext': {'creator': {'userId': USER}}})
    for tentativa in range(4):
        out = curl(['-X', 'POST', 'https://apis.roblox.com/assets/v1/assets', '--form-string', 'request=' + req,
                    '-F', 'fileContent=@' + f + ';type=audio/mpeg'])
        try:
            op = json.loads(out)
        except Exception:
            op = {}
        if 'path' in op:
            break
        print(k, 'erro no envio', out[:300], flush=True)
        time.sleep(5 * (tentativa + 1))
    else:
        return None, None
    for _ in range(60):
        st = json.loads(curl(['https://apis.roblox.com/assets/v1/' + op['path']]) or '{}')
        if st.get('done'):
            resp = st.get('response', {})
            return resp.get('assetId'), (resp.get('moderationResult') or {}).get('moderationState')
        time.sleep(3)
    return None, None


tarefas = [(k, 'fala', t, None) for k, t in falas.items()] + [(k, 'som', t, s) for k, (t, s) in SONS.items()] + \
    [(k, 'musica', t, ms) for k, (t, ms) in MUSICAS.items()]
for k, tipo, texto, seg in tarefas:
    h = hashof(tipo, texto, seg, VOZ if tipo == 'fala' else '')
    if feitos.get(k, {}).get('hash') == h and feitos[k].get('id'):
        continue
    f = os.path.join(PASTA, k + '.mp3')
    if tipo == 'fala':
        codigo = gerar_fala(k, texto, f)
    elif tipo == 'som':
        codigo = gerar_som(texto, seg, f)
    else:
        codigo = gerar_musica(texto, seg, f)
    if codigo != '200':
        print(k, 'ElevenLabs respondeu', codigo, open(f, errors='replace').read()[:300] if os.path.exists(f) else '', flush=True)
        continue
    d = duracao(f)
    aid, mod = enviar(k, f, {'fala': 'narração ', 'som': 'som ', 'musica': 'música '}[tipo] + k)
    print(k, tipo, d, 's ->', aid, mod, flush=True)
    if aid:
        feitos[k] = {'id': str(aid), 'dur': d, 'hash': h, 'mod': mod}
        json.dump(feitos, open(SAIDA, 'w'), indent=1, sort_keys=True, ensure_ascii=False)

linhas = ['-- AudioIds (ModuleScript in ReplicatedStorage): the narration (Brazilian Portuguese) and the finisher',
          "-- sounds, made by tools/gerar_audio.py and uploaded to the owner's account. Every id was returned by Roblox.",
          'local M = { ids = {}, dur = {} }']
for k in sorted(feitos):
    linhas.append('M.ids.%s = "rbxassetid://%s"' % (k, feitos[k]['id']))
    linhas.append('M.dur.%s = %s' % (k, feitos[k]['dur']))
linhas.append('return M')
open(os.path.join(RAIZ, 'src', 'AudioIds.lua'), 'w').write('\n'.join(linhas) + '\n')
print('audios:', len(feitos), 'of', len(tarefas))
