import numpy as np, cv2 as cv, random as r,math
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
p=Path('Source/detail'); p.mkdir(exist_ok=True)
rng=np.random.default_rng(2026)
r.seed(166)
cv.setNumThreads(2)
def noise(n,m,k):
 a=rng.standard_normal((k,k)).astype('f')
 a=np.pad(a,2,mode='wrap')
 return cv.resize(a,(m+4*m//k,n+4*n//k),interpolation=cv.INTER_CUBIC)[2*n//k:2*n//k+n,2*m//k:2*m//k+m]
def fb(n,m):
 return sum(noise(n,m,k)*((4./k)**.38) for k in (4,8,16,32,64,128,256,512))
def save(name,*a):
 Image.fromarray(np.stack(a,2).clip(0,255).astype('uint8')).save(p/(name+'.png'))
n=1024
save('breakup',128+fb(n,n)*47,128+fb(n,n)*56,128+fb(n,n)*55)
# Irregular tar seams with secondary fractures and flaked repair edges.
n,m=4096,2048
crack=np.zeros((n,m),'uint8')
patch=crack.copy()
def path(x,y,a,l,s):
 while l>0 and -20<x<m+20 and -20<y<n+20:
  step=min(l,r.uniform(8,38));l-=step
  a+=r.gauss(0,.27)
  b=a+r.gauss(0,.39)
  u=x+step*math.cos(b);v=y+step*math.sin(b)
  cv.line(crack,(int(x),int(y)),(int(u),int(v)),r.randint(155,255),max(1,int(s*r.uniform(.58,1.3))),cv.LINE_AA)
  if r.random()<.14 and s>1.8:path(x,y,a+r.choice([-1,1])*r.uniform(.6,1.8),r.uniform(40,290),s*.61)
  x,y=u,v
for i in range(72):
 x=r.choice([230,470,760,1100,1330,1700,1940])+r.gauss(0,65)
 y=r.randrange(n)
 path(x,y,r.choice([0,1.5,1.57,1.66,3]),r.uniform(120,870),r.uniform(1,5))
for i in range(19):
 x,y=r.randint(0,m),r.randint(0,n)
 if i%2:cv.ellipse(patch,(x,y),(r.randint(14,79),r.randint(23,87)),0,0,360,245,-1)
 else:cv.rectangle(patch,(x,y),(x+r.randint(130,386),y+r.randint(70,344)),r.randint(90,168),-1)
Y,X=np.indices((n,m),dtype='f')
X+=noise(n,m,256)*4+noise(n,m,1024)*1.6+noise(n,m,64)*8
Y+=noise(n,m,512)*5+noise(n,m,1024)*2+noise(n,m,64)*12
warp=lambda a:cv.remap(a,X,Y,cv.INTER_LINEAR,borderMode=cv.BORDER_WRAP)
patch=warp(patch)
crack=np.maximum(warp(crack),cv.morphologyEx(patch,cv.MORPH_GRADIENT,np.ones((4,4),'uint8')))
blur=cv.GaussianBlur(crack,(0,0),4)
save('fracture',crack,patch,blur)
# Billboard foliage from recursively branching twigs. Bake crown shading into each leaf.
S=768
atlas=Image.new('RGBA',(S*2,S*2))
def tile(kind):
 im=Image.new('RGBA',(S,S))
 d=ImageDraw.Draw(im)
 def leaf(x,y,a,w,l,c):
  dx,dy=math.cos(a),math.sin(a)
  d.polygon([(x,y),(x+dx*l*.4+dy*w,y+dy*l*.4-dx*w),(x+dx*l,y+dy*l),(x+dx*l*.51-dy*w,y+dy*l*.51+dx*w)],fill=c)
 def tw(x,y,a,L,w,k,light):
  a+=r.gauss(0,.165)
  u,v=x+math.cos(a)*L,y+math.sin(a)*L
  d.line((x,y,u,v),(74,65,46),max(1,int(w)))
  if k:
   for j in [-1,0,1]:tw(u,v,a+j*r.uniform(.35,.8),L*r.uniform(.52,.81),w*.65,k-1,light*r.uniform(.76,1.29))
  else:
   for j in range(29):
    t=r.random()
    bright=light*r.uniform(.53,1.45)*(1.12-.68*v/S)
    c=tuple(int(i*bright) for i in [87+r.randrange(26),125,47+r.randrange(25)])
    leaf(x+(u-x)*t+r.gauss(0,7),y+(v-y)*t+r.gauss(0,6),a+r.gauss(0,.95),r.uniform(2,7),r.uniform(7,29),c)
 if kind==0 or kind==3:
  for i in range(24):
   tw(384+r.gauss(0,52),722,r.uniform(-2.51,-.63),r.uniform(110,209),9,4,.55+.036*i)
 elif kind==1:
  for i in range(1200):
   x=r.gauss(384,102);y=r.uniform(690,765)
   a=r.gauss(-1.57,.22)+(x-384)*.0022
   l=r.uniform(87,618)*max(.23,1-abs(x-384)/462)
   b=r.uniform(.48,1.5)
   c=(int(100*b),int(113*b),int(55*b))
   u=x+math.cos(a)*l;v=y+math.sin(a)*l
   d.polygon([(x-4,y),(x+4,y),((x+u)/2+3,(v+y)/2-12),(u,v),((x+u)/2-3,(v+y)/2-12)],c)
   if i%8==0:leaf(u,v,a,4,43,(183,158,103))
 else:
  for j in range(120):
   t=j/120;y=762-710*t
   for s in [-1,1]:
    b=r.uniform(.6,1.34);c=(int(78*b),int(106*b),int(46*b))
    leaf(384,y,-1.57+s*r.uniform(.8,1.37),r.uniform(3,10),r.uniform(230,318)*math.sin(t*math.pi)**.62,c)
  d.line((384,766,384,13),(131,131,69),6)
 if kind==3:
  for i in range(580):
   x=r.randint(80,680);y=r.randint(120,610)
   if im.getpixel((x,y))[3]:d.ellipse((x,y,x+12,y+11),r.choice(['#f13241','#f3b29d','#ffa6b7','#b3171e']))
 # soften borders, preserve leaf colors in transparent texels
 a=np.array(im)
 margin=np.minimum(np.arange(S),np.arange(S)[::-1])
 a[:,:,3]=(a[:,:,3]*(np.minimum(margin[:,None],margin[None,:])/42).clip(0,1)).astype('uint8')
 atlas.paste(Image.fromarray(a),(kind%2*S,kind//2*S))
for i in range(4):tile(i)
atlas.save(p/'canopy.png')
im=Image.new('RGB',(1024,1024))
d=ImageDraw.Draw(im)
for j,s in enumerate(['MARINA','COFFEE','PALMS','MOTEL','SUNDOWN','MARKET','DINER','BAKERY','FIORI','CAFE','CASA','VINO','OLD MILL','GARAGE','HOTEL','DB  1968']):
 x,y=j%2*512,j//2*128
 b,c=[('#46362e','#e7c786'),('#f4dbb3','#9e3825'),('#215352','#f5e1b5'),('#77262b','#f2d4a0')][j%4]
 if j==15:b,c='#cbc0a0','#241c1c'
 d.rectangle((x,y,x+511,y+127),b)
 d.rectangle((x+9,y+8,x+502,y+119),outline=c,width=3)
 f=ImageFont.truetype('C:/Windows/Fonts/georgiab.ttf' if j%2==0 else 'C:/Windows/Fonts/arialbd.ttf',min(86,660//len(s)))
 d.text((x+256,y+62),s,c,font=f,anchor='mm')
im.save(p/'signs.png')
