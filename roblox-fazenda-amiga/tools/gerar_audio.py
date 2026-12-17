"""Sound effects and stadium music of CHUTE E ROUBA: CRAQUES BRAINROT.

Made with ElevenLabs (the proxy adds the API key), uploaded as Audio assets of the owner (Open Cloud; the
proxy adds that key too) and recorded in data/audios.json; src/AudioIds.lua gets the ids and the lengths (s).
Resumable: an entry whose description did not change is not made again. Only what is listed in the
command line is made (all when nothing is listed), so the music can wait for the credits.

Usage: python3 tools/gerar_audio.py <folder for the mp3 files> [key ...]
"""
import hashlib, json, os, subprocess, sys, time

PASTA = sys.argv[1]
SO = set(sys.argv[2:])
os.makedirs(PASTA, exist_ok=True)
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SAIDA = os.path.join(RAIZ, 'data', 'audios.json')
USER = '7901217110'
SONS = {
    'sfx_chute': ('a powerful soccer ball kick, the punchy thump of a boot striking a leather football, close up', 1.0),
    'sfx_voo': ('a soccer ball flying very fast through the air, a rising whoosh that fades away', 1.5),
    'sfx_torcida': ('a big football stadium crowd cheering and roaring with excitement after a great play, fans clapping', 3.5),
    'sfx_apito': ('a referee whistle, one short sharp blast on a football pitch', 1.0),
    'sfx_perfeito': ('a bright cartoon success chime with magical sparkles, video game perfect hit reward', 1.5),
    'sfx_moedas': ('cartoon gold coins jingling into a pile, a cheerful cash register cha-ching', 1.2),
    'sfx_alarme': ('a short cartoon police siren alarm, thief alert, two quick wails', 1.6),
    'sfx_missao': ('video game quest complete jingle, a short happy fanfare with xylophone and trumpet', 2.0),
    'sfx_compra': ('a cartoon pop with a sparkle, item bought in a video game shop', 1.0),
    'sfx_cartao': ('a quick cartoon slap whoosh followed by a funny bonk', 1.0),
}
MUSICAS = {
    'mus_estadio': ('Instrumental upbeat Brazilian samba funk anthem for a fun cartoon football video game: batucada drums, surdo, '
                    'tamborim and cuica, bright brass horn riffs, a catchy whistle melody, energetic, playful and sunny, '
                    'seamless loop, no vocals', 60000),
}

feitos = json.load(open(SAIDA)) if os.path.exists(SAIDA) else {}


def hashof(*partes):
    return hashlib.sha1('|'.join(str(p) for p in partes).encode()).hexdigest()[:12]


def curl(args, saida=None):
    cmd = ['curl', '-s', '-m', '300'] + args
    if saida:
        cmd += ['-o', saida, '-w', '%{http_code}']
    return subprocess.run(cmd, capture_output=True, text=True).stdout


def duracao(f):
    out = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', f], capture_output=True, text=True).stdout
    return round(float(out.strip()), 2)


def gerar_som(texto, seg, f):
    corpo = json.dumps({'text': texto, 'duration_seconds': seg, 'prompt_influence': 0.5})
    return curl(['-X', 'POST', 'https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128',
                 '-H', 'Content-Type: application/json', '--data-binary', corpo], f)


def gerar_musica(texto, ms, f):
    corpo = json.dumps({'prompt': texto, 'music_length_ms': ms})
    return curl(['-X', 'POST', 'https://api.elevenlabs.io/v1/music?output_format=mp3_44100_128',
                 '-H', 'Content-Type: application/json', '--data-binary', corpo], f)


def enviar(k, f, desc):
    req = json.dumps({'assetType': 'Audio', 'displayName': ('Craques ' + k)[:50], 'description': 'Chute e Rouba - ' + desc,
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


tarefas = [(k, 'som', t, s) for k, (t, s) in SONS.items()] + [(k, 'musica', t, ms) for k, (t, ms) in MUSICAS.items()]
for k, tipo, texto, seg in tarefas:
    if SO and k not in SO:
        continue
    h = hashof(tipo, texto, seg)
    if feitos.get(k, {}).get('hash') == h and feitos[k].get('id'):
        continue
    f = os.path.join(PASTA, k + '.mp3')
    codigo = gerar_som(texto, seg, f) if tipo == 'som' else gerar_musica(texto, seg, f)
    if codigo != '200':
        print(k, 'ElevenLabs respondeu', codigo, open(f, errors='replace').read()[:300] if os.path.exists(f) else '', flush=True)
        continue
    d = duracao(f)
    aid, mod = enviar(k, f, ('som ' if tipo == 'som' else 'música ') + k)
    print(k, tipo, d, 's ->', aid, mod, flush=True)
    if aid:
        feitos[k] = {'id': str(aid), 'dur': d, 'hash': h, 'mod': mod}
        json.dump(feitos, open(SAIDA, 'w'), indent=1, sort_keys=True, ensure_ascii=False)

linhas = ['-- AudioIds (ModuleScript in ReplicatedStorage): the sound effects and the stadium music, made by',
          "-- tools/gerar_audio.py and uploaded to the owner's account. Every id was returned by Roblox.",
          'local M = { ids = {}, dur = {} }']
for k in sorted(feitos):
    linhas.append('M.ids.%s = "%s" M.dur.%s = %s' % (k, feitos[k]['id'], k, feitos[k]['dur']))
linhas.append('return M')
open(os.path.join(RAIZ, 'src', 'AudioIds.lua'), 'w').write('\n'.join(linhas) + '\n')
print('AudioIds.lua:', len(feitos), 'entries')
