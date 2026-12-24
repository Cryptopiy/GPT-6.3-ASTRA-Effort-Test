from geometry import *
import cv2 as cv
from PIL import Image
# Canopy opacity and branch shading, eight cells, nested leaf clumps.
atlas=np.zeros((1024,2048,4),'u1')
for cell in range(8):
 patch=np.zeros((512,512,4),'u1')
 def ink(t):
  return (int(t*.98),int(t),int(t*.85),255)
 def stem(p,q,w,t):cv.line(patch,tuple(np.int32(p)),tuple(np.int32(q)),ink(t),int(w),cv.LINE_AA)
 if cell==0: # pinnate fan
  stem((256,506),(256,9),5,145)
  for s in (-1,1):
   for j in range(85):
    y=491-j*5.6
    l=(.29+.76*sin(y/500*pi))*uni(.72,1.05)
    t=uni(95,245)
    poly=np.int32([[255,y],[256+s*90*l,y-11],[256+s*232*l,y-uni(40,109)*l],[256+s*96*l,y-22],[256,y-9]])
    cv.fillPoly(patch,[poly],ink(t),lineType=cv.LINE_AA)
 elif cell in (1,2,7):
  for i in range(440 if cell!=2 else 162):
   x=uni(47,465)
   dx=(x-256)*uni(-.1,.48)+uni(-67,67)
   h=uni(72,457)*(1-.48*abs(x-256)/215)
   p=(x,515)
   t=uni(76,245)
   for j in range(1,9):
    u=j/8
    q=(x+dx*u*u,514-h*u+u**3*abs(dx)*.56)
    stem(p,q,max(1,(1-u)*uni(3,10)),t*(.33+.67*u))
    p=q
   if cell==2:
    cv.circle(patch,tuple(np.int32(p)),random.randrange(3,10),(255,237,185,255),-1)
   if cell==7:stem(p,(p[0]+dx*.12,p[1]-31),4,207)
 else:
  def branch(base,tip,w,l):
   t=uni(56,126)
   stem(base,tip,w,t)
   dx=tip-base
   if l>0:
    for j in range(5):
     side=(-1)**j
     a=side*uni(.18,1.02)
     start=base+dx*uni(.19,.97)
     end=start+v(cos(a)*dx[0]-sin(a)*dx[1],sin(a)*dx[0]+cos(a)*dx[1])*uni(.3,.68)
     branch(start,end,max(1,w*.52),l-1)
   else:
    for k in range(15):
     p=base+dx*uni(.1,1.29)+v(uni(-19,19),uni(-15,15))
     t=uni(78,251)*min(1.05,1.32-p[1]/723)
     cv.ellipse(patch,tuple(np.int32(p)),(random.randint(2,7),random.randint(6,16)),uni(-80,80),0,360,ink(t),-1,cv.LINE_AA)
  if cell==3: # fir sprays
   for i in range(24):
    b=v(256,495-i*18)
    for s in [-1,1]:
     end=b+v(s*uni(114,228)*(1-i/31),uni(-96,-12))
     stem(b,end,4,91)
     for j in range(34):
      p=b+(end-b)*uni(.02,1.02)
      stem(p,p+v(s*uni(6,36),uni(-47,30)),random.randrange(1,5),uni(73,228))
   stem((256,505),(256,67),6,139)
  else:
   for j in range(6):
    a=uni(-.91,.91)
    branch(v(256,460),v(256+sin(a)*204,475-cos(a)*uni(130,264)),7,2)
 mask=patch[:,:,3].copy()
 mask[:5]=mask[-5:]=0
 mask[:,:4]=mask[:,-4:]=0
 patch[:,:,:3][mask==0]=140
 patch[:,:,3]=mask
 ix=cell%4*512;iy=cell//4*512
 atlas[iy:iy+512,ix:ix+512]=patch
Image.fromarray(atlas).save(out/'canopy.png')
models=defaultdict(Model)
def card(m,o,w,h,c,kind,normal=Y):
 i=kind%4;j=kind//4
 uv=[((i+x)/4,(j+y)/2) for x,y in [(0,1),(1,1),(1,0),(0,0)]]
 m.rect(o,w,h,c,'leaves',uv,normal)
def axis(a):return v(cos(a),0,sin(a))
def palm():
 m=models['Palm']
 def trunk(t):return v(.52*sin(t*.4),t,-.017*t)
 for i in range(9):m.pole(trunk(i-.23),trunk(i+.8),.262-.012*i,'ae9e89','bark',.218-.011*i,8)
 for k in range(29):
  a=k*2.399
  d=axis(a);w=axis(a+pi/2)
  l=uni(2.6,4.35);drop=2.75*k/28
  base=trunk(8.65)
  c=scale(pick(['6e8231','617732','859333','818c41','788733'] if k<25 else ['826c39','866844']),uni(.81,1.22))
  pts=[];uv=[]
  for j in range(7):
   t=j/6
   mid=base+d*(l*t*(.58+.42*sin(drop)))+Y*(t*(4.4-drop*1.14)-t*t*(2.14+.52*drop))
   pts.append([mid-w*.68-Y*.22,mid,mid+w*.68-Y*.22])
   uv.append([(x*.249,(1.0-t)*.499) for x in [0,.5,1]])
   if j and j<5:m.pole(pts[-2][1],mid,.045*(1-t),'737333','bark',num=4)
  m.grid(pts,c,'leaves',False,True,uv)
palm()
for name in ['Oak','Olive','Bloom','Pine','Cypress','Shrub','Grass','Poppy','Wheat']:
 m=models[name]
 if name in ['Grass','Poppy','Wheat']:
  for j in range(6):
   d=axis(j*2.4)
   card(m,d*.2+Y*.286,axis(j*2.4+pi/2)*.48,Y*.39+d*.15,pick(['ac9e62','89924a','988948','78804d']) if name!='Wheat' else 'cdad67',{'Poppy':2,'Grass':1,'Wheat':7}[name])
 elif name in ['Pine','Cypress']:
  pine=name=='Pine'
  m.pole((0,-.36,0),(0,8,0),.24,'78624e','bark',.056,6)
  for j in range(43):
   t=j/43;d=axis(j*2.4)
   r=1.94*(1.-t*.82) if pine else .694*(.45+.53*sin(pi*t))
   card(m,d*.59*r+Y*(1.9+6.9*t),axis(j*2.4+pi/2)*r*.86,d*.72*r+Y*(.87 if not pine else .48),scale('49603d' if pine else '395336',uni(.67,1.25)),3 if pine else 5,unit(d+Y*.6))
 else:
  small=name=='Shrub'
  if not small:m.pole((0,-.56,0),(.03,3.8,.12),.314,'73604f','bark',.143,7)
  for j in range(6 if small else 12):
   d=axis(2.4*j)
   o=d*uni(.04,.64)+Y*uni(.25,.68) if small else d*uni(.22,2.4)+Y*uni(3.21,6.17)
   if not small:m.pole((0,uni(1.9,3.24),0),o,.142,'6c5847','bark',.04,5)
   for k in range(4 if small else 6):
    a=k*2.4+j
    r=uni(.47,.838) if small else uni(1.19,1.84)
    t=axis(a)
    shade=pick(['334938','657046','445937','505d33']) if name!='Olive' else '75825c'
    if name=='Bloom' and k%4==0:shade='ab7466'
    card(m,o+t*.28*r,axis(a+pi/2)*r,Y*.96*r+t*.44*r,scale(shade,uni(.68,1.27)),pick([4,5,6]),unit(t*.52+Y*.64+unit(o)*.32))
for j in range(3):
 m=models[['Crag','Snow','Mesa'][j]]
 pts=[]
 for k in range(11):
  row=[]
  for i in range(22):
   a=tau*i/22
   r=uni(.87,1.12)*(1-(k/10.)**4*.51)*(.92+.141*cos(5*a+.28*k)+.088*sin(9*a))
   row.append(v(2.71*r*cos(a)+.076*k,-1.65+.54*k+uni(-.37,.39)+.63*cos(a),2.51*r*sin(a)))
  pts.append(row+[row[0]])
 pts.append([v(.81,3.87,0)]*23)
 m.grid(pts,['929588','fffdfe','ff9c65'][j],'rock',True,True)
# corrugated guardrail, timber, bolts
m=models['Rail']
for z in [-1.,1.]:
 m.box(.118,.23,z,.201,1.186,.218,'ae8672','bark')
 m.box(.0,.63,z,.155,.216,.144,'75675b','metal')
 for s in [-1,1]:m.pole((0,.63,z),(s*.124,.63,z),.029,'7e6a51','metal',num=6)
for s in [-1,1]:
 m.grid([[v(s*x,.635+y,z) for x,y in [(.012,-.168),(.09,-.127),(.092,-.069),(.024,-.017),(.024,.017),(.092,.069),(.09,.127),(.012,.168)]] for z in [-2.034,2.034]],'ca9580','rust',s<0,False)
# Ribbed desert cacti and clusters of basal leaves.
m=models['Cactus']
for offset,height,width in [(0,3.17,.166),(-.49,2.4,.11),(.47,2.059,.12)]:
 y0=-.51 if not offset else 1.12
 if offset:m.pole((0,y0,0),(offset,y0+.212,.095),width,'4d5d35','trim',num=9)
 m.pole((offset,y0,.095),(offset,height,.095),width,'485937','trim',width*.82,12)
 m.oval((offset,height,.095),(width*.815,width,width*.815),'627142','trim',10,5)
 for j in range(9):
  x=cos(tau*j/9)*width;z=sin(tau*j/9)*width
  m.pole((offset+x,y0,z+.095),(offset+.82*x,height,.82*z+.095),.012,'778854','trim',num=3)
for j in range(14):
 d=axis(j*2.39)
 a=axis(j*2.39+pi/2)*.083
 o=Y*.094+d*.087
 m.face([o-a,o+a,o+d*uni(.31,.74)+Y*uni(.29,.83)],'778348',None,Y,'trim')
save(models,'flora')
