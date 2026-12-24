from PIL import Image,ImageDraw,ImageFilter
import numpy as np,random as r,math
r.seed(12);np.random.seed(23)
N=2048
im=Image.new("L",(N,N));d=ImageDraw.Draw(im)
def crack(x,y,a,l,w):
 for i in range(l):
  a+=r.uniform(-.45,.45)
  u=x+math.cos(a)*r.uniform(4,17);v=y+math.sin(a)*r.uniform(4,17)
  for X in [-N,0,N]:
   for Y in [-N,0,N]:
    if -30<x+X<N+30 and -30<y+Y<N+30:d.line((x+X,y+Y,u+X,v+Y),r.randint(125,245),r.randint(1,w))
  if w>1 and r.random()<.085:crack(x,y,a+r.choice([-1,1]),r.randint(6,29),w-1)
  x,y=u,v
for i in range(55):crack(r.randrange(N),r.randrange(N),r.random()*6, r.randint(33,114),r.randint(2,4))
def noise(k):
 return np.asarray(Image.fromarray(np.random.randint(0,256,(k,k),dtype='uint8')).resize((N,N),Image.Resampling.BICUBIC),float)
a=np.asarray(im)*.79+np.asarray(im.filter(ImageFilter.GaussianBlur(5)))*.95
b=noise(12)*.48+noise(38)*.25+noise(96)*.16+noise(420)*.11
p=Image.new("L",(N,N));d=ImageDraw.Draw(p)
for j in range(18):
 x,y=r.randint(70,1700),r.randint(70,1600);d.rectangle((x,y,x+r.randint(55,240),y+r.randint(100,375)),r.randint(90,220),245,4)
Image.fromarray(np.clip(np.stack([a,b,np.asarray(p)],2),0,255).astype('uint8')).save('Source/fracture.png')
im=Image.new('RGBA',(768,512));d=ImageDraw.Draw(im)
def branch(x,y,a,l,k,t):
 u=x+math.sin(a)*l;v=y-math.cos(a)*l
 d.line((x,y,u,v),(65,53,35),max(1,k))
 if k:
  for j in [-1,0,1]:branch(u,v,a+j*r.uniform(.18,.7),l*r.uniform(.55,.83),k-1,t)
 else:
  for j in range(12):
   X=u+r.gauss(0,7);Y=v+r.gauss(0,7);h=r.uniform(3,12);L=r.uniform(.4,1.35)*t*(1-Y/680)
   d.line((X,Y,X+r.uniform(-9,9),Y-h),tuple(int(c*L) for c in (143,158,87)),r.randint(2,5))
for i in range(39):branch(384+r.uniform(-110,110),500,r.uniform(-1.25,1.25),r.uniform(60,125),4,r.uniform(.67,1.24))
for i in range(700):
 x=r.randrange(30,739);h=r.expovariate(.032)+14
 d.line((x,512,x+r.uniform(-.42,.42)*h,512-h),(r.randint(72,144),116,57),2)
im.save("Source/thicket.png")
