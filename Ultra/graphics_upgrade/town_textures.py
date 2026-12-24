from PIL import Image,ImageDraw,ImageFilter,ImageFont,ImageEnhance,ImageOps
from io import BytesIO
from pathlib import Path
import urllib.request as web
import json,concurrent.futures,random,math,time
import numpy as np
from random import uniform as R,choice as C
random.seed(49)
np.random.seed(19)
work=Path(__file__).parent
out=work.parent/'Source'/'assets'/'town'
out.mkdir(parents=True,exist_ok=True)
cache=work/'town_cache'
cache.mkdir(exist_ok=True)
assets='red_brick_03 brick_wall_08 plastered_wall_02 rustic_stone_wall_02 wood_peeling_paint_weathered roof_slates_02 concrete_pavement_02 cobblestone_floor_02'.split()
def get(url):
    for i in range(3):
        try:return web.urlopen(web.Request(url,headers={'User-Agent':'RidgewayGodot/1.0 graphics local rebuild'}),timeout=15).read()
        except Exception as e:
            if i>=2:raise
            print(url,e,flush=True)
            time.sleep(i+.3)
def download(entry):
    asset,key=entry
    path=cache/(asset+'_'+key+'.jpg')
    if not path.exists():
        link='https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/%s/%s_%s_1k.jpg'%(asset,asset,key)
        data=get(link)
        Image.open(BytesIO(data)).verify()
        path.write_bytes(data)
        print(path.name,flush=True)
with concurrent.futures.ThreadPoolExecutor(4) as pool:
    list(pool.map(download,[(asset,key) for asset in assets for key in ['diff','nor_gl']]))
(work/'town_assets.md').write_text('\n'.join('- [%s](https://polyhaven.com/a/%s) — [CC0](https://polyhaven.com/license), 1K JPG, Diffuse + Normal (OpenGL)'%(s,s) for s in assets)+'\n',encoding='utf-8')
gallery=Image.new('RGB',(1024,512))
for key in ['diff','nor_gl']:
    atlas=Image.new('RGB',(4096,2048))
    for i,asset in enumerate(assets):
        tex=Image.open(cache/(asset+'_'+key+'.jpg')).convert('RGB')
        if key=='diff':
            gallery.paste(tex.resize((256,256)),(256*(i%4),256*(i//4)))
            print(asset,np.asarray(tex).mean(axis=(0,1)))
        tex=Image.fromarray(np.pad(np.array(tex.resize((992,992),Image.Resampling.LANCZOS)),((16,16),(16,16),(0,0)),mode='wrap'))
        atlas.paste(tex,(1024*(i%4),1024*(i//4)))
    atlas.save(out/('city_'+key+'.jpg'),quality=94,subsampling=0)
gallery.save(work/'surfaces.jpg')

shops=[
('PACIFIC','MOTOR INN • VACANCY'),('WAVE','SURF CLUB • EST. 1964'),('HAVEN','SODA  &  ICE CREAM'),('REEF','CAR SERVICE'),('SUNSET','FISH BAR'),('BEACH','RECORD STORE'),('WILD','CAFE  ✦  TAKE AWAY'),('BOULEVARD','OPEN ALL NIGHT'),
('The Abbey','TAVERN  &  GRILL'),('Arcade','GAMES  •  GIFTS'),('Harvest','M A R K E T'),('Porch','BOOKS  &  PRINTS'),('The Corner','ROASTERY  •  BAKERY'),('BANK','M A I N   S T R E E T'),('Scarlet','MUSIC  HOUSE'),('The Forge','TOOLS  •  REPAIRS'),
('Maison du Lac','SALON DE THÉ'),('La Place','CHOCOLATERIE'),('Vignes','CAVE  À  VIN'),('Le Cerf','RESTAURANT'),('Du Marché','BOULANGERIE'),('Le Jardin','HÔTEL  •  TERRASSE'),('Le Matin','BOULANGERIE'),('Lavande','ARTISAN FLEURISTE'),
('GROCERY','FRESH  PRODUCE'),('WORKSHOP','GEAR  &  TOOLS'),('ALPINE','OUTDOOR  EQUIPMENT'),('POST OFFICE','WEEKDAYS   9 — 6'),('GENERAL','M E R C H A N D I S E'),('HARDWARE','PAINT  &  SUPPLIES'),('GOLD RUSH','POOL  HALL'),('VACANCY','ROOMS  FOR  RENT')]
signs=Image.new('RGB',(2048,3072))
def print_line(canvas,text,style,center,w,h,col):
    font=ImageFont.truetype('C:/Windows/Fonts/'+style+'.ttf',180)
    stamp=Image.new('L',(4000,380))
    ImageDraw.Draw(stamp).text((8,8),text,fill=255,font=font,anchor='lt')
    stamp=stamp.crop(stamp.getbbox()).resize((w,h),Image.Resampling.LANCZOS)
    canvas.paste(col,(center[0]-w//2,center[1]-h//2,center[0]-w//2+w,center[1]-h//2+h),stamp)
for i,(title,subtitle) in enumerate(shops):
    surf=Image.new('RGB',(512,256))
    d=ImageDraw.Draw(surf)
    bg,fg=[
        ('#addacf','#a63620'),('#32565a','#f7c595'),('#de9a75','#603027'),('#d8c788','#993323'),('#9b3527','#ffe99f'),('#2c626e','#fedbac'),('#cc6343','#fae3c2'),('#5c2920','#d3c591'),
        ('#4a2d24','#daba7e'),('#38342c','#ccab68'),('#6b2426','#f5d894'),('#394644','#f8da9e'),('#5b2c20','#ffdfb4'),('#342c27','#cfbf9a'),('#832633','#ffc482'),('#28303b','#dbc2a3'),
        ('#79392c','#f0c280'),('#343c41','#eed3ab'),('#484a27','#e2c296'),('#2f4d45','#d8c793'),('#883731','#f1dcbe'),('#40746d','#f1dfb6'),('#47423b','#deceb2'),('#706047','#eac18a'),
        ('#88503e','#dfd1af'),('#898a70','#211d1d'),('#c4b8a3','#562f27'),('#737970','#331e19'),('#513b36','#ceb090'),('#7d5b39','#c7b697'),('#7d5c43','#221f1c'),('#a79a86','#583428')
    ][i]
    d.rectangle((0,0,511,255),fill=bg)
    for k in (19,26):
        d.rounded_rectangle((k,k,511-k,255-k),radius=[16,7,23,1][i//8],outline=fg,width=(4 if k==19 else 2))
    font=['impact','georgiab','timesbi','impact'][i//8]
    print_line(surf,title,font,(259,104),min(430,len(title)*80),108,'#251e1a')
    print_line(surf,title,font,(256,99),min(430,len(title)*80),108,fg)
    print_line(surf,subtitle,'arialbd',(256,191),min(412,len(subtitle)*32),32,fg)
    if i>=24:
        decay=Image.open(cache/(assets[4]+'_diff.jpg')).convert('L').crop((0,0,512,256))
        decay=ImageOps.autocontrast(decay).point(lambda val:max(0,int(150-val)))
        surf=Image.composite(Image.new('RGB',surf.size,'#332c23'),surf,decay)
    tex=Image.open(cache/(assets[2]+'_diff.jpg')).convert('L').crop((0,0,512,256))
    stain=np.asarray(ImageOps.autocontrast(tex),float)
    stain=1+(stain-stain.mean())/250
    surf=Image.fromarray(np.clip(np.array(surf)*stain[:,:,None]+np.random.randn(256,512,1)*6,0,255).astype('uint8'))
    signs.paste(surf,(512*(i%4),256*(i//4)))
for i in range(8):
    wall=Image.new('RGB',(512,512),'#3c3530')
    d=ImageDraw.Draw(wall)
    if i<4:
        # Shadowed recesses, shelves and contents behind the shopfront glass.
        d.rectangle((0,0,511,100),fill='#2b221e')
        for x in range(15,480,100):
            for y in range(130,500,78):
                for _ in range(12):
                    t=C(['#9d692c','#7e6562','#632d26','#1f3331','#78644c','#383227','#c09262'])
                    u=R(x,x+82)
                    d.rectangle((u,y+R(3,53),u+R(6,23),y+68),fill=t)
                d.rectangle((x,y+67,x+102,y+78),fill='#221c1a')
                d.rectangle((x,y+67,x+102,y+68),fill='#937654')
        for x in range(0,512,72+i*35):
            y=int(R(50,150))
            d.line((x,0,x,y),fill='#010101',width=3)
            d.polygon([(x,y-25),(x+18,y),(x-18,y)],fill='#181613')
            d.ellipse((x-19,y-5,x+19,y+6),fill='#ffc785')
        d.rectangle((0,436,512,512),fill='#312c29')
        d.rectangle((100,319,390,454),fill='#181717')
        d.rectangle((80,310,410,323),fill='#5b4434')
    else:
        d.rectangle((0,0,512,180),fill='#201e1c')
        for x in [0,512]:
            for j in range((i-3)*34):
                t=int(R(66,122)*(1.12-.06*(i-4)))
                u=x+j*(1 if x==0 else -1)
                d.line((u,0,x+(u-x)*.72,511),fill=(t,t-7,t-15),width=4)
        for y in range(0,(i-4)*100+26,15):
            d.rectangle((0,y,511,y+13),fill='#574f46')
            d.line((0,y,511,y),fill='#c5b099',width=2)
    signs.paste(wall.filter(ImageFilter.GaussianBlur(2.6)),(512*(i%4),2048+512*(i//4)))
signs.save(out/'retail.jpg',quality=96,subsampling=0)

