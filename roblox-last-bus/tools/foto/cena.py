"""cena.txt (despejo.lua) -> .rbxmx com só o que a câmera vê, pronto para o Roblox fotografar (a Camera ThumbnailCamera dentro do Model manda na foto).
Limites: luz padrão do Roblox (sem o céu, a chuva, as partículas e as lâmpadas do jogo); gente é caixa cinza. Story: LASTBUS-FOTO
uso: cena.py cena.txt saida.rbxmx [--cam x,y,z --alvo x,y,z --fov 60] [--longe 1200] [--max 6000] [--sem regex] [--giro graus] [--sobe graus]"""
import sys, re, math, copy, pickle, os
import xml.etree.ElementTree as ET
import numpy as np
a=sys.argv[1:]; arq=a.pop(0); saida=a.pop(0)
def opt(n,d=None):
    if n in a:
        i=a.index(n); v=a[i+1]; del a[i:i+2]; return v
    return d
LONGE=float(opt('--longe','1200')); MAX=int(opt('--max','6000')); SEM=opt('--sem'); CHAO=opt('--chao'); GIRO=float(opt('--giro','0')); SOBE=float(opt('--sobe','0'))
cam=opt('--cam'); alvo=opt('--alvo'); fov=opt('--fov')
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../place.rbxlx'); C=os.path.join(os.environ.get('FOTO_TRAB','/tmp/lastbus_foto'),'kit.pkl')
if not os.path.exists(C) or os.path.getmtime(C)<os.path.getmtime(P):
    t=ET.parse(P).getroot()
    nome=lambda i: next((s.text for s in i.find('Properties') if s.get('name')=='Name'),None)
    kit=[i for i in t.iter('Item') if i.get('class')=='Folder' and nome(i)=='Kit'][0]
    D={}
    for m in kit.findall('Item'):
        for p in m.findall('Item'):
            if p.get('class')=='MeshPart': D[(nome(m),nome(p))]=ET.tostring(p,encoding='unicode')
    pickle.dump(D,open(C,'wb'))
D=pickle.load(open(C,'rb'))
L=open(arq,encoding='utf-8').read().splitlines()
c=L[0].split(';'); v=[float(x) for x in c[1].split(',')]
pos=np.array(v[:3]); R=np.array(v[3:]).reshape(3,3); F=float(fov or c[2])
if cam:
    pos=np.array([float(x) for x in cam.split(',')]); al=np.array([float(x) for x in alvo.split(',')])
    f=(al-pos)/np.linalg.norm(al-pos); r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); u=np.cross(r,f); R=np.stack([r,u,-f],1)
if GIRO or SOBE:
    g,s=math.radians(GIRO),math.radians(SOBE)
    R=R@np.array([[math.cos(g),0,math.sin(g)],[0,1,0],[-math.sin(g),0,math.cos(g)]])@np.array([[1,0,0],[0,math.cos(s),-math.sin(s)],[0,math.sin(s),math.cos(s)]])
W,H=768,432; ty=math.tan(math.radians(F/2)); tx=ty*W/H
def cfx(p,R,n='CFrame'):
    return f'<CoordinateFrame name="{n}">'+''.join(f'<{k}>{x:.4f}</{k}>' for k,x in zip('XYZ',p))+''.join(f'<R{i}{j}>{R[i][j]:.6f}</R{i}{j}>' for i in range(3) for j in range(3))+'</CoordinateFrame>'
itens=[]; falta={}
for l in L[1:]:
    q=l.split(';'); tipo,k,n,cf,tam,tr,tinta,cor,mat,forma=q
    if SEM and re.search(SEM,k+'/'+n): continue
    x=np.array([float(z) for z in cf.split(',')]); t=np.array([float(z) for z in tam.split(',')]); raio=np.linalg.norm(t)/2
    p=x[:3]; RR=x[3:].reshape(3,3); d=R.T@(p-pos); z=-d[2]
    if z<-raio or z-raio>LONGE: continue
    # fora do cone da câmera?
    if abs(d[0])-raio*math.sqrt(1+tx*tx)>max(z,0)*tx+raio*0 or abs(d[1])-raio*math.sqrt(1+ty*ty)>max(z,0)*ty: continue
    itens.append((raio/max(z,1),tipo,k,n,p,RR,t,float(tr),tinta,cor,mat,forma))
itens.sort(key=lambda q:-q[0]); total=len(itens); itens=itens[:MAX]
o=['<roblox version="4"><Item class="Model" referent="M0"><Properties><string name="Name">Cena</string></Properties>']
o.append(f'<Item class="Camera" referent="CAM"><Properties><string name="Name">ThumbnailCamera</string>{cfx(pos,R)}{cfx(pos-R[:,2]*30,np.eye(3),"Focus")}<float name="FieldOfView">{F}</float></Properties></Item>')
MATS=dict(SmoothPlastic=272,Plastic=256,Neon=288,Concrete=816,Asphalt=1376,Metal=1088,Glass=1568,Grass=1280,Ground=1360,Mud=1344,Wood=512,Fabric=1312,ForceField=1584)
for i,(s,tipo,k,n,p,RR,t,tr,tinta,cor,mat,forma) in enumerate(itens):
    if tipo=='K':
        x=D.get((k,n))
        if not x: falta[(k,n)]=falta.get((k,n),0)+1; continue
        x=re.sub(r'<CoordinateFrame name="CFrame">.*?</CoordinateFrame>',lambda m:cfx(p,RR),x,flags=re.S)
        x=re.sub(r'<Vector3 name="size">.*?</Vector3>',f'<Vector3 name="size"><X>{t[0]}</X><Y>{t[1]}</Y><Z>{t[2]}</Z></Vector3>',x,flags=re.S)
        x=re.sub(r'<float name="Transparency">[^<]*</float>',f'<float name="Transparency">{tr}</float>',x)
        x=re.sub(r'referent="[^"]*"',lambda m,c=[0]:(c.__setitem__(0,c[0]+1),f'referent="I{i}_{c[0]}"')[1],x)
        x=re.sub(r'(<string name="MaterialVariantSerialized">)[^<]*',r'\1',x)
        if tinta:
            r,g,b=tinta.split(','); x=re.sub(r'<Color3 name="Color">.*?</Color3>',f'<Color3 name="Color"><R>{r}</R><G>{g}</G><B>{b}</B></Color3>',x,flags=re.S)
        o.append(x)
    else:
        rgb=[int(round(float(z)*255)) for z in cor.split(',')] if cor else [160,160,160]
        if n.startswith('Terra/'): rgb,mat=([int(z) for z in CHAO.split(',')],'Grass') if CHAO else ([118,104,72],'Ground')
        o.append(f'<Item class="Part" referent="I{i}"><Properties><string name="Name">{n.split("/")[0]}</string><bool name="Anchored">true</bool>{cfx(p,RR)}<Vector3 name="size"><X>{t[0]}</X><Y>{t[1]}</Y><Z>{t[2]}</Z></Vector3>'
                 f'<Color3uint8 name="Color3uint8">{0xFF000000|rgb[0]<<16|rgb[1]<<8|rgb[2]}</Color3uint8><token name="Material">{MATS.get(mat,272)}</token><float name="Transparency">{tr}</float><token name="shape">{dict(Ball=0,Block=1,Cylinder=2).get(forma,1)}</token><token name="TopSurface">0</token><token name="BottomSurface">0</token></Properties></Item>')
o.append('</Item></roblox>'); open(saida,'w',encoding='utf-8').write(''.join(o))
print(saida,'peças na vista',total,'enviadas',len(itens),'sem molde',list(falta.items())[:5],'%.1f MB'%(os.path.getsize(saida)/1e6))
