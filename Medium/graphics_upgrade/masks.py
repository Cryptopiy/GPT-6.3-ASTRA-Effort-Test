from PIL import Image,ImageDraw,ImageFilter
import numpy as np, random,math
from pathlib import Path
random.seed(74)
np.random.seed(19)
N=2048
def noise(n,m=None):
 a=np.random.rand(m or n,n)
 a=np.pad(a,1,mode='wrap')
 return np.array(Image.fromarray(a.astype('f')).resize((N,N),Image.Resampling.BICUBIC,box=(1,1,n+1,(m or n)+1)))
def field(x): return Image.fromarray(np.clip(x*255,0,255).astype('uint8'))
c=Image.new("L",(N,N))
d=ImageDraw.Draw(c)
def crack(x,y,a,l,w):
 for i in range(l):
  a+=random.gauss(0,.27)
  dx=math.cos(a+random.gauss(0,.48))*8
  dy=math.sin(a+random.gauss(0,.48))*8
  for u in (-N,0,N):
   for v in (-N,0,N):
    d.line((x+u,y+v,x+u+dx,y+v+dy),random.randint(145,255),max(1,round(w*(1-i/l)**.45)))
  if w>2 and random.random()<.045:crack(x,y,a+random.choice([-1,1]),random.randrange(5,35),2)
  x=(x+dx)%N;y=(y+dy)%N
for i in range(56):crack(random.randrange(N),random.randrange(N),random.random()*6.28,random.randrange(28,138),random.uniform(1,5))
b=Image.new('L',c.size)
d=ImageDraw.Draw(b)
for i in range(14):
 x,y=random.randrange(30,1700),random.randrange(30,1650)
 d.rectangle((x,y,x+random.randrange(70,300),y+random.randrange(90,360)),random.randint(75,210),outline=255,width=4)
fine=noise(1024)
fb=.36*noise(8)+.24*noise(19)+.17*noise(43)+.13*noise(97)+.1*fine
damage=np.asarray(c)/255.+np.asarray(c.filter(ImageFilter.GaussianBlur(5)))/140.
patch=np.asarray(b)/255.
Image.merge('RGB',(field(damage),field(patch),field(fb))).save('patina.png')
rust=noise(120,7)*.4+noise(44,11)*.24+fine*.21+fb*.15
Image.merge('RGB',(field(rust),field(fine),field(noise(21)*.5+noise(55)*.3+fine*.2))).resize((1024,1024)).save('grain.png')
