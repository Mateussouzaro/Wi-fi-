import sys, math
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
UP='/root/.claude/uploads/4ee7e336-ebe4-5c91-bca2-f002a6adee09/'
OUT='/home/user/Wi-fi-/roblox-guerreiras/arte/'
BLACK='/usr/share/fonts/opentype/inter/InterDisplay-BlackItalic.otf'
BOLD='/usr/share/fonts/opentype/inter/InterDisplay-ExtraBoldItalic.otf'

def soft_cover(im, box, blur=28, dark=0.55, feather=40, shape='rect'):
    """blur + darken a region with soft edges (hides what was there)"""
    x0,y0,x1,y1 = box
    crop = im.crop(box).filter(ImageFilter.GaussianBlur(blur))
    crop = Image.blend(crop, Image.new('RGB', crop.size, (30,8,60)), dark)
    mask = Image.new('L', crop.size, 0)
    d = ImageDraw.Draw(mask)
    if shape == 'ellipse':
        d.ellipse((feather//2, feather//2, crop.size[0]-feather//2, crop.size[1]-feather//2), fill=255)
    else:
        d.rounded_rectangle((feather, feather, crop.size[0]-feather, crop.size[1]-feather), radius=feather, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(feather/2))
    im.paste(crop, (x0,y0), mask)

def gradient(size, top, bottom):
    g = Image.new('RGB', size)
    d = ImageDraw.Draw(g)
    for y in range(size[1]):
        t = y/max(1,size[1]-1)
        d.line([(0,y),(size[0],y)], fill=tuple(int(top[i]+(bottom[i]-top[i])*t) for i in range(3)))
    return g

def fancy_text(im, text, font, center, top_col, bot_col, glow_col, stroke=8, glow=18):
    W,H = im.size
    layer_mask = Image.new('L', (W,H), 0)
    d = ImageDraw.Draw(layer_mask)
    bb = d.textbbox((0,0), text, font=font, stroke_width=stroke)
    w, h = bb[2]-bb[0], bb[3]-bb[1]
    x = int(center[0]-w/2-bb[0]); y = int(center[1]-h/2-bb[1])
    # glow
    gm = Image.new('L', (W,H), 0)
    ImageDraw.Draw(gm).text((x,y), text, font=font, fill=255, stroke_width=stroke+6, stroke_fill=255)
    gm = gm.filter(ImageFilter.GaussianBlur(glow))
    im.paste(Image.new('RGB',(W,H),glow_col), (0,0), gm)
    # dark outline
    om = Image.new('L', (W,H), 0)
    ImageDraw.Draw(om).text((x,y), text, font=font, fill=255, stroke_width=stroke, stroke_fill=255)
    im.paste(Image.new('RGB',(W,H),(25,6,45)), (0,0), om)
    # gradient fill
    fm = Image.new('L', (W,H), 0)
    ImageDraw.Draw(fm).text((x,y), text, font=font, fill=255)
    g = gradient((W,H), top_col, bot_col)
    # make the gradient run over the text height only
    g = gradient((W, h+20), top_col, bot_col)
    full = Image.new('RGB',(W,H))
    full.paste(g, (0, int(center[1]-h/2-10)))
    im.paste(full, (0,0), fm)
    return (x, y, w, h)

def star(im, c, r, col, glow=14):
    W,H = im.size
    pts=[]
    for k in range(10):
        a = -math.pi/2 + k*math.pi/5
        rr = r if k%2==0 else r*0.42
        pts.append((c[0]+math.cos(a)*rr, c[1]+math.sin(a)*rr))
    gm = Image.new('L',(W,H),0); ImageDraw.Draw(gm).polygon(pts, fill=255)
    im.paste(Image.new('RGB',(W,H),col), (0,0), gm.filter(ImageFilter.GaussianBlur(glow)))
    sm = Image.new('L',(W,H),0); ImageDraw.Draw(sm).polygon(pts, fill=255)
    im.paste(Image.new('RGB',(W,H),(255,245,255)), (0,0), sm)

def cover():
    im = Image.open(UP+'7f3ab33e-image.png').convert('RGB')
    for _ in range(3): soft_cover(im, (0,0,350,125), blur=40, dark=0.55, feather=22)   # Roblox logo
    soft_cover(im, (640,0,1010,150), blur=22, dark=0.35, feather=36, shape='ellipse')  # top emblem
    soft_cover(im, (250,500,1320,800), blur=30, dark=0.55, feather=50)     # the title logo
    soft_cover(im, (430,760,1260,941), blur=30, dark=0.55, feather=40)
    soft_cover(im, (1040,730,1250,880), blur=30, dark=0.6, feather=30)   # the rest of "WARRIORS"
    soft_cover(im, (230,590,420,810), blur=30, dark=0.5, feather=34)     # the outline of the old letters
    soft_cover(im, (1140,590,1330,800), blur=26, dark=0.45, feather=34)
    # the tiny emblems on the screens of the small cards (right side)
    for bx, st in (((1452,98,1514,146), True), ((1458,148,1508,196), True), ((1566,124,1612,172), False),
                   ((1376,154,1416,200), False), ((1342,166,1370,204), False), ((1506,358,1552,406), True)):
        soft_cover(im, bx, blur=7, dark=0.25, feather=8)
        if st: star(im, ((bx[0]+bx[2])//2, (bx[1]+bx[3])//2), 11, (255,130,230), glow=5)
    star(im, (825, 70), 46, (255,120,230))
    star(im, (785, 585), 34, (180,120,255))
    fancy_text(im, 'GUERREIRAS', ImageFont.truetype(BLACK, 128), (785, 690), (255,255,255), (205,170,255), (170,80,255), stroke=9, glow=20)
    fancy_text(im, 'ESTELARES', ImageFont.truetype(BLACK, 104), (785, 802), (255,225,250), (255,120,220), (255,60,200), stroke=8, glow=18)
    fancy_text(im, 'K-POP vs DEMÔNIOS', ImageFont.truetype(BOLD, 46), (785, 888), (255,150,230), (255,80,190), (120,20,160), stroke=5, glow=10)
    im.save(OUT+'capa_guerreiras_estelares.png')

def icon():
    im = Image.open(UP+'7f59e291-image.png').convert('RGB')
    soft_cover(im, (500,0,760,200), blur=22, dark=0.35, feather=34, shape='ellipse')   # top emblem
    soft_cover(im, (20,680,1234,1150), blur=32, dark=0.6, feather=50)    # the title logo
    for bx in ((40,140,260,330), (995,140,1215,330)):                    # emblems on the banners
        soft_cover(im, bx, blur=24, dark=0.45, feather=30)
    star(im, (150, 235), 44, (150,120,255))
    star(im, (1104, 235), 44, (150,120,255))
    star(im, (630, 95), 42, (180,120,255))
    star(im, (627, 735), 40, (255,120,230))
    fancy_text(im, 'GUERREIRAS', ImageFont.truetype(BLACK, 150), (627, 860), (255,255,255), (205,170,255), (170,80,255), stroke=10, glow=22)
    fancy_text(im, 'ESTELARES', ImageFont.truetype(BLACK, 128), (627, 985), (255,225,250), (255,120,220), (255,60,200), stroke=9, glow=20)
    fancy_text(im, 'K-POP vs DEMÔNIOS', ImageFont.truetype(BOLD, 60), (627, 1085), (255,150,230), (255,80,190), (120,20,160), stroke=6, glow=12)
    im.save(OUT+'icone_guerreiras_estelares.png')
    im.resize((512,512), Image.LANCZOS).save(OUT+'icone_512.png')

cover(); icon(); print('ok')
