"""Bake foliage cards and bark from Poly Haven CC0 albedo and mask channels."""
import numpy as np
from pathlib import Path
from math import *
from PIL import Image,ImageDraw, ImageEnhance
import random as R
import functools
import cv2
R.seed(6729)
np.random.seed(9973)
rnd=R.random
pick=R.choice
src=Path(__file__).parent/'flora_sources'
dst=src.parents[1]/'Source/assets/foliage'
dst.mkdir(exist_ok=True,parents=True)
S=768
allcards=Image.new('RGBA',(S*4,S*4))
leaves={}
def crop(name,boxes,variant=''):
    diff='_'+variant+'diff.jpg' if variant else '_Diffuse.jpg'
    mask='_'+variant+'alpha.jpg' if variant else '_Alpha.jpg'
    a=Image.open(src/(name+diff)).convert('RGBA')
    a.putalpha(Image.open(src/(name+mask)).convert('L').point(lambda i:255 if i>126 else 0))
    for k,b in boxes.items():
        p=a.crop(tuple(int(i*a.width/325) for i in b))
        p=p.crop(p.getbbox())
        p.thumbnail((108,128))
        leaves[k]=p
crop('shrub_01',{'birch':(137,0,222,140),'green':(72,129,160,287)})
crop('shrub_03',{'gold':(8,95,101,209),'elm':(102,35,165,125)})
crop('shrub_04',{'sage':(71,193,113,314),'sage2':(121,221,159,309),'sage3':(8,228,48,313)})
crop('wild_rooibos_bush',{'brush':(4,4,43,56),'branch':(90,158,150,323)})
crop('island_tree_01',{'cedar':(50,5,111,141),'cedar2':(73,186,121,325)},'leaves_')
crop('fir_tree_01',{'fir':(60,12,138,101),'fir2':(97,130,207,253)},'twig_')
@functools.lru_cache(maxsize=9000)
def leaf(key,rad,angle,light):
    p=leaves[key]
    p=p.resize((max(2,round(rad*p.width/p.height)),rad),Image.Resampling.BILINEAR)
    p=ImageEnhance.Brightness(p).enhance(light*.1)
    return p.rotate(angle,resample=Image.Resampling.BILINEAR,expand=True)
def stamp(key,x,y,size,theta,light):
    p=leaf(key,max(6,round(size/3)*3),round(-theta*18/pi)*10,max(2,round(light*10)))
    canvas.paste(p,(round(x-p.width*.5),round(y-p.height*.5)),p)
def rgb(base,f):
    return tuple(int(min(255,max(0,t*f))) for t in base)
def stem(x,y,theta,L,n,keys,size,light):
    X=x+sin(theta)*L;Y=y-cos(theta)*L
    draw.line((x,y,X,Y),rgb((108,84,53),light*(.6+.5*rnd())),max(1,n))
    if n:
        for i in range(4):
            t=.3+i*.205+rnd()*.1
            q=theta+(1 if i%2 else -1)*(.35+.89*rnd())
            stem(x*(1-t)+t*X,y*(1-t)+t*Y,q,L*(.53+.25*rnd()),n-1,keys,size,light*1.03)
    for k in range(4 if n==0 else 2):
        t=rnd()*.6+.34
        q=theta+(1 if k%2 else -1)*(.18+1.54*rnd())
        r=size*(.6+.6*rnd())
        stamp(pick(keys),x*(1-t)+t*X+.32*sin(q)*r,y*(1-t)+t*Y-.32*cos(q)*r,r,q,light*(.57+.7*rnd()))
def leafy(keys,count,size,lum,stretch=1):
    for i in range(count):
        theta=R.uniform(-1,1)*stretch
        length=R.uniform(127,217)*(1-.24*abs(theta))
        stem(386+R.gauss(0,42),694+rnd()*58,theta,length,3,keys,size,lum*(.6+.34*i/count+.23*rnd()))
def dome(keys,size,lum,stretch=1):
    for k in range(185):
        angle=k*2.39996
        dist=rnd()**.46
        x=384+cos(angle)*265*dist
        y=402+sin(angle)*266*dist
        q=atan2(x-384,461-y)
        z=sqrt(1-dist*dist)
        b=lum*(.48+.38*(k/184)+.26*z)*R.uniform(.75,1.22)
        stem(x,y,q,R.uniform(26,53),2,keys,size,b)
    for k in range(77):
        q=R.uniform(-pi,pi)
        dist=R.uniform(.65,1.05)
        x=384+sin(q)*260*dist
        y=399-cos(q)*260*dist
        stem(x,y,q,R.uniform(21,46),1,keys,size,lum*.92)
def grass(keys,gold,flower=False):
    for i in range(9):
        x0=R.uniform(156,615)
        for k in range(102):
            reach=R.uniform(-223,223)
            h=R.uniform(184,603)*(1-abs(reach)/605)
            x=x0+R.gauss(0,31)
            y=712+rnd()*53
            base=pick(keys)
            lum=.41+.9*rnd()
            curl=rnd()*2.2
            thick=R.uniform(1,4.2)
            for s in range(1,10):
                t=s/9
                X=x+(reach/9)*(.39+1.22*t)
                Y=y-(h/9)*(1.52-t*curl)
                draw.line((x,y,X,Y),rgb(base,lum*(.61+.62*t)),max(1,round(thick*(1-.9*t))))
                x,y=X,Y
        for k in range(5 if gold else 1):
            reach=R.uniform(-163,177);h=R.uniform(381,701);x=x0;y=750
            r=R.uniform(.61,1.33)
            for j in range(1,16):
                X=x+reach/15*(j/7);Y=y-h/15
                draw.line((x,y,X,Y),rgb((160,142,88),r),1)
                x,y=X,Y
                if j>=14 and not flower:
                    for m in range(6):
                        a=x+R.uniform(-10,10)
                        b=y+rnd()*33
                        draw.line((x,b,a,b-6-rnd()*12),rgb((130,132,90),r*rnd()*.39+.73),1)
            if flower:
                for m in range(8):
                    a=x+R.gauss(0,8);b=y+R.gauss(0,6)
                    draw.ellipse((a-4,b-4,a+4,b+4),rgb((255,235,195),r))
                    draw.ellipse((a-1,b-1,a+1,b+1),rgb((244,189,34),r))
def palm():
    for side in [-1,1]:
        for k in range(86):
            t=k/86
            lum=R.uniform(.58,1.39)
            a=side*R.uniform(270,374)*sin(pi*(t*.8+.17))**.61
            x=384;y=734-689*t
            h=(83+R.uniform(-11,11))*(1-t**3)
            for i in range(9):
                w=4.3-.46*i
                X=x+a/9;Y=y-(h/9)*(1.45-i/9)
                draw.polygon(((x,y-w),(X,Y-w+.46),(X,Y+w-.46),(x,y+w)),rgb((84,103,42),lum*(1-.037*i)))
                draw.line((x,y,X,Y),rgb((139,154,73),lum),1)
                x,y=X,Y
    draw.polygon(((373,768),(384,10),(392,768)),(120,115,56))
    draw.line((383,768,384,13),(181,162,94),3)
def finish(i,ratio):
    global canvas
    a=canvas.crop(canvas.getbbox())
    a=a.resize((S-26,S-26),Image.Resampling.LANCZOS)
    if i in (0,1,2,3,11):
        canopy=Image.new('RGBA',a.size)
        for width,angle in [(238,163),(383,245),(531,119),(590,201),(658,24),(704,84),(742,0)]:
            part=a.resize((width,width),Image.Resampling.LANCZOS).rotate(angle,Image.Resampling.BILINEAR)
            part=ImageEnhance.Brightness(part).enhance(.50+.49*width/742)
            canopy.alpha_composite(part,((742-width)//2,)*2)
        a=canopy
    px=np.asarray(a).astype('float32')
    y,x=np.mgrid[0:1:complex(S-26),0:1:complex(S-26)]
    v=px[:,:,:3]
    if i<14:
        v[:]=v*.75+v.mean(axis=2)[:,:,None]*.25
        v*=np.array(ratio)
        v*=np.minimum(1.3,1.42-.87*y**1.18)[:,:,None]
        v*=np.random.normal(1,.07,(len(y),len(x),1))
    canvas=Image.fromarray(px.clip(0,255).astype('uint8'))
    allcards.paste(canvas,((i%4)*S+13,(i//4)*S+13))
green=[(101,119,50),(68,86,48),(156,154,88),(104,109,66),(93,102,47)]
dry=[(160,134,85),(184,161,96),(183,157,92),(143,123,76),(121,115,50)]
for i in range(16):
    canvas=Image.new('RGBA',(S,S))
    draw=ImageDraw.Draw(canvas)
    ratio=(1,1,1)
    if i==0:dome(['birch','green','gold'],17,.82)
    if i==1:dome(['cedar','cedar2','sage'],18,1.)
    if i==2:
        dome(['sage','sage2','sage3'],13,.81)
        ratio=(.76,.99,.84)
    if i==3:
        dome(['cedar','cedar2','green'],11,.85)
        ratio=(.82,1.,1.16)
    if i==4:grass(green,False,True)
    if i==5:grass(green,False)
    if i==6:grass(dry,True)
    if i==7:
        grass(green+dry,False)
        turf=Image.open(src/'grass_medium_01_Diffuse.jpg').convert('RGBA')
        turf.putalpha(Image.open(src/'grass_medium_01_Alpha.jpg').convert('L'))
        turf=turf.crop((160,760,494,905)).resize((551,224))
        for x in [-69,288]:
            canvas.paste(turf,(x,520),turf)
    if i==8:leafy(['fir','fir2'],18,66,.86,.98)
    if i==9:
        leafy(['brush','brush','sage'],36,24,1.02,1.32)
        ratio=(.84,.93,.92)
    if i==10:
        for k in range(22):stamp('branch',R.uniform(164,607),501,R.uniform(415,680),R.uniform(-.72,.72),1.25)
        leafy(['brush'],18,31,1.23,1.41)
    if i==11:dome(['fir','fir2','cedar2'],19,.97,1.3)
    if i==12:palm()
    if i==13:grass(dry+dry+green,True)
    if i==14:
        cortex=cv2.cvtColor(cv2.imread(str(src/'fir_tree_01_bark_diff.jpg')),cv2.COLOR_BGR2RGB)
        cortex=cv2.resize(cortex,(S,S)).astype(float)
        for y in range(0,S,78):
            mask=Image.new('L',(S,S),128)
            band=ImageDraw.Draw(mask)
            wave=[(x,y+int(6*sin(.07*x)+rnd()*6)) for x in range(0,S+10,9)]
            band.line(wave,64,14)
            band.line([(a,b+5) for a,b in wave],183,6)
            cortex*=np.asarray(mask)[:,:,None]/128
        canvas=Image.fromarray((cortex*1.17).clip(0,255).astype('uint8')).convert('RGBA')
    if i==15:canvas=Image.open(src/'fir_tree_01_bark_diff.jpg').convert('RGBA')
    finish(i,ratio)
allcards.save(dst/'flora.png')
proof=Image.new('RGB',(S*4,S*4),(146,151,154))
proof.paste(allcards,(0,0),allcards)
proof.thumbnail((1320,1320))
proof.save(src/'atlas.jpg',quality=96)
