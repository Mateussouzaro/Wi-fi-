#!/usr/bin/env python3
"""Baixa as fontes CC0 (ambientCG e Poly Haven) usadas por gerar.py e decalques.py.

FACELESS_FONTES=<pasta> python3 -I tools/materiais/baixar_fontes.py   (cerca de 400 MB, 20 s). Fica fora do git.
"""
import json,urllib.request,concurrent.futures as cf,os,zipfile,io,time,sys
DEST=os.environ.get('FACELESS_FONTES','fontes')
H={'User-Agent':'texture-fetch/1.0'}
def get(u,t=60): return urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=t).read()
ACG="""Bricks097 Carpet012 Fabric030 Fabric066 LeafSet030 Leather033A Leaking001 Leaking003 Marble014 Marble016 Metal007 Metal038 Metal046B PaintedMetal012 PaintedPlaster015 PaintedPlaster016 PaintedPlaster017 Paper005 Rust009 SurfaceImperfections003 Tiles133A Tiles133D Wallpaper001C Wallpaper002C Wood067 WoodFloor014""".split()
PH="""ceiling_interior concrete_floor_worn_001 cracked_concrete_wall dark_paneled_wood decrepit_wallpaper dirty_concrete metal_plate old_planks_02 quatrefoil_jacquard_fabric rusty_metal_04 wood_peeling_paint_weathered wood_table_worn worn_corrugated_iron worn_tile_floor""".split()
def acg(n):
    d=os.path.join(DEST,n)
    if os.path.isdir(d) and len(os.listdir(d))>1: return n,'ja'
    err=''
    for fmt in ('1K-PNG','1K-JPG'):
        try:
            z=zipfile.ZipFile(io.BytesIO(get(f'https://ambientcg.com/get?file={n}_{fmt}.zip')))
            os.makedirs(d,exist_ok=True)
            for m in z.namelist():
                b=os.path.basename(m)
                if b.lower().endswith(('.png','.jpg')) and 'NormalDX' not in b and not b.startswith('.'):
                    open(os.path.join(d,b.replace(n+'_','').replace(fmt+'_','')),'wb').write(z.read(m))
            return n,'ok'
        except Exception as e: err=repr(e)[:90]
    return n,err
def ph(n):
    d=os.path.join(DEST,n)
    if os.path.isdir(d) and len(os.listdir(d))>2: return n,'ja'
    try:
        j=json.loads(get(f'https://api.polyhaven.com/files/{n}')); os.makedirs(d,exist_ok=True)
        for k,out in (('Diffuse','Color'),('nor_gl','NormalGL'),('Rough','Roughness'),('Displacement','Displacement'),('AO','AmbientOcclusion'),('Metal','Metalness')):
            if k in j and '1k' in j[k]:
                fm=j[k]['1k']; f='png' if 'png' in fm else 'jpg'
                open(f'{d}/{out}.{f}','wb').write(get(fm[f]['url']))
        return n,'ok'
    except Exception as e: return n,repr(e)[:90]
t=time.time()
with cf.ThreadPoolExecutor(10) as ex:
    r=list(ex.map(lambda j:j[0](j[1]),[(acg,a) for a in ACG]+[(ph,p) for p in PH]))
print(round(time.time()-t),'s', sum(x[1] in('ok','ja') for x in r),'de',len(r)); print([x for x in r if x[1] not in('ok','ja')])
