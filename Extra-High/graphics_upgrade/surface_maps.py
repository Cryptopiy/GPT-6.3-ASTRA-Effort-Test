import cv2 as cv,numpy as np, random,math
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw
d=Path(__file__).parent
out=d.parent/'Source/assets/tour'
np.random.seed(98)
random.seed(640)
cv.setNumThreads(3)
def save(file,im):
 Image.fromarray(np.uint8(np.clip(im,0,255))).save(out/(file+'.png'),compress_level=2)
def noise(n,m=0):
 r=np.random.randn(m or n,n).astype('f')
 return cv.resize(np.pad(r,1,mode='wrap'),(int(w*(n+2)/n),int(h*((m or n)+2)/(m or n))),interpolation=cv.INTER_CUBIC)[int(h/(m or n)):int(h/(m or n))+h,int(w/n):int(w/n)+w]
w,h=2048,4096
f=np.zeros((h,w),'u1')
u=random.uniform
def crack(p,theta,l,r,depth=0):
 vel=theta
 for j in range(l):
  theta+=u(-.56,.56)+(vel-theta)*.21
  q=p+u(2,10)*np.array([math.cos(theta),math.sin(theta)])
  if random.random()<.033 and depth<2:crack(p,theta+random.choice([-1,1])*u(.62,1.66),random.randrange(5,34),r*.63,depth+1)
  for off in [[0,0],[0,h],[0,-h],[w,0],[-w,0]]:
   cv.line(f,tuple(np.int32(p+off)),tuple(np.int32(q+off)),int(u(170,255)),max(1,int(r*u(.4,1.25)*(1-j/l*.65))),cv.LINE_AA)
  p=q
for i in range(118):
 crack(np.array([u(0,w),u(0,h)]),u(0,6.28),random.randint(13,135),u(.7,4.7))
patch=np.full_like(f,130)
for i in range(24):
 x,y=random.randrange(130,w-240),random.randrange(120,h-440)
 a,b=random.randrange(50,280),random.randrange(75,500)
 if i%3==0:
  cv.rectangle(patch,(x,y),(x+a,y+b),random.randint(42,95),-1)
  cv.rectangle(f,(x,y),(x+a,y+b),140,random.randint(1,5))
 else:
  p=np.array([(int(x+a*.35*math.cos(t)*u(.65,1.0)),int(y+b*.21*math.sin(t)*u(.62,1.))) for t in np.arange(0,6.28,.2)],'i')
  cv.fillPoly(patch,[p],random.randint(28,85))
  cv.polylines(f,[p],True,207,4)
  cv.polylines(f,[p+np.int32(np.random.randn(*p.shape)*6)],True,108,2)
yy,xx=np.indices((h,w),'f')
xx+=noise(320,640)*1.1+noise(86,172)*2
yy+=noise(199,398)*1.4
f=cv.remap(f,xx,yy,cv.INTER_LINEAR,borderMode=cv.BORDER_WRAP)
patch=cv.remap(patch,xx,yy,cv.INTER_LINEAR,borderMode=cv.BORDER_WRAP)
f=np.maximum(f,cv.GaussianBlur(f,(13,13),2))
var=127+noise(8,16)*36+noise(24,48)*20+noise(93,186)*15+noise(512,1024)*14+noise(1024,2048)*10
save('faults',np.dstack((f,patch,var)))
w=h=1024
a=noise(8)*.46+noise(16)*.28+noise(32)*.18+noise(64)*.13+noise(128)*.094+noise(256)*.073+noise(512)*.04
b=noise(23,5)*.54+noise(98,11)*.4+noise(256,22)*.28+noise(512,48)*.2
c=noise(512)*.5+np.random.randn(h,w)*.55
save('patina',128+np.dstack([a,b,c])*62)
# Original type for district shop fronts and vehicle registration.
names=['SOL   MAR','SURF  CLUB','HAVANA','SUNSET','F L O R A','HOTEL  26','SUNRISE','TACOS','BLVD  CAFE','GARAGE','PALMS','RADIO  FM',
       'MERCANTILE','UNION  BANK','L A R K','CINEMA','BAKERY','BOX  OFFICE','BOOKS','PARK HOTEL','CENTRAL','SODA  BAR','RECORDS','MARKET',
       'BOULANGERIE','C A F É','LA POSTE','AUBERGE','FLEURS','FROMAGERIE','ATELIER','ÉPICERIE','VINS','PÂTISSERIE','LE JARDIN','HÔTEL',
       'MILL  SUPPLY','IRONWORKS','HARDWARE','NORTH  END','OFFICE','GENERAL','R E P A I R','DINE  IN','MOTOR  INN','MILL  CREEK','CAFE','STORE',
       'S  64  219','S O L A R A','PARKING','S E R V I C E','MARINA','ROUTE  72','PALM  GROVE','M O T E L','ICE  CREAM','PETROL','DINER','ANTIQUES','COFFEE','BARBER','P I E R','GARAGE']
sheet=Image.new('RGB',(2048,2048))
for i,word in enumerate(names):
 tile=Image.new('RGB',(512,128),'#191d1f')
 pen=ImageDraw.Draw(tile)
 bg,fg=random.choice([('402625','efce96'),('204040','f4e3bf'),('ecd6a7','5a2518'),('e6dbbd','303033'),('243239','e4c795'),('843e31','f7dabc')])
 if i==48:bg,fg='ccbc92','24272b'
 pen.rectangle((2,2,509,125),fill='#'+bg,outline='#'+fg,width=3)
 fontfile=d.parent/'Source/assets/fonts'/('OpenSans-ExtraBold.ttf' if i%3==0 else 'OpenSans-Semibold.ttf')
 font=ImageFont.truetype(str(fontfile),84)
 size=min(84,84*460/max(1,font.getlength(word)))
 font=ImageFont.truetype(str(fontfile),int(size))
 pen.text((256,60),word,font=font,fill='#'+fg,anchor='mm')
 sheet.paste(tile,(512*(i%4),128*(i//4)))
sheet.save(out/'lettering.png')
