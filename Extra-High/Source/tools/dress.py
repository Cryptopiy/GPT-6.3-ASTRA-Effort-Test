import numpy as np, random,math,json
from math import sin,cos,atan2,pi
random.seed(735)
rng=random.uniform;pick=random.choice
names=open('tools/kit.py').read().split("names='")[-1].split("'")[0].split()
road=np.fromfile('data/road.bin',np.float32).reshape(-1,11)
land=np.fromfile('data/land.bin',np.float32).reshape(2049,2049)
ix=np.fromfile('data/index.bin',np.uint16).reshape(2049,2049)
props=[];bld=[]
def add(obj,x,y,z,a=0,s=1,rad=0,pitch=0,roll=0):
 props.append((names.index(obj),x,y,z,a,s,rad,pitch,roll))
def probe(x,z):
 i=max(0,min(2047,int((x+2048)*.5)));j=max(0,min(2047,int((z+2048)*.5)))
 dx=x*.5+1024-i;dz=z*.5+1024-j
 h=(1-dz)*((1-dx)*float(land[j,i])+dx*float(land[j,i+1]))+dz*((1-dx)*float(land[j+1,i])+dx*float(land[j+1,i+1]))
 k=ix[j,i];r=road[k];dist=math.hypot(x-r[0],z-r[2])-r[7]
 return h,dist,k
def zone(x,z):
 return 3 if x>1230 else (1 if z<-870 else (2 if z>810 and x<850 else 0))
def at(k,side,obj,scale=1,rad=0,rot=0,snap=False):
 x,y,z,u,v,b,t,w,br,tn,d=[float(q) for q in road[k]]
 x-=side*v;z+=side*u;y+=b*side
 if snap:
  y,dist,_=probe(x,z)
  if y<.4 or dist<rad+2.5:return
 if rad>=3:bld.append((x,z,rad+4))
 slope=0 if snap or k==0 or k==len(road)-1 else math.atan((road[k+1,1]-road[k-1,1])/8)
 add(obj,x,y,z,atan2(-u,-v)+rot,scale,rad,slope,0 if snap else math.atan(b))
for k,row in enumerate(road):
 x,y,z,u,v,b,t,w,br,tn,d=[float(q) for q in row]
 q=zone(x,z)
 if br:at(k,0,'Pier')
 if tn:
  at(k,0,'Portal')
  for side in [-1,1]:
   at(k,side*14,'Snow',2.28)
  add('Crag',x,y+10.8,z,0,2.62)
 if d<22:continue
 for sign in [-1,1]:
  if br or (q==1 and t<2 and sign>0 and k%68<46):at(k,sign*(w+.54),'Rail')
  if k%5==0 and t<2:at(k,sign*(w+.53),'Marker')
  if k%13==1 and t<2 and not br and (q==3 or k%135<39):at(k,sign*(w+1.33),'Lamp',1,0,pi if sign>0 else 0)
  if not tn and not br:
   if t<2 and k%125 in [0,1,2,3,4] and q==0:at(k,sign*(w+3),'Fence',snap=True)
   if q==3 and k%6==0:at(k,sign*(w+rng(3,9)),'Palm' if k%18 else 'Bloom',rng(.72,1.27),.3,rng(-3,3),True)
   if k%35==0 and q==1:at(k,sign*(w+1.44),'Sign',1,0,pi if sign>0 else 0)
   if (k%287<28 or 14<k<42) and k%3==0:at(k,sign*(w+2),'Banner',1,0,pi if sign<0 else 0)
   if k%79==0:at(k,0,'Drain')
   if t<2 and k%2==0:
    at(k,sign*(w+rng(2.6,5)),pick(['Shrub','Grass','Poppy','Grass'] if q!=2 else ['Grass','Cactus','Shrub']),rng(.45,1.04),0,rng(-3,3),True)
for center,group in [(60,['Hotel','House','Port']),(340,['Port','Port','House']),(2830,['Barn','House']),(6810,['Diner','House']),(8130,['House','Hotel','House']),(4890,['House','Hotel']),(10450,['Barn','Barn'])]:
 for j in range(-7,8):
  for s in [-1,1]:
   if random.random()<.7:at(center+j*6,rng(22,29)*s,pick(group),rng(.76,1.18),5,s*pi/2,True)
for k,side,obj,r,s in [(39,-24,'Diner',5,1),(91,30,'Tower',4,1.3),(265,-35,'Fuel',6,1),(3630,-30,'Fuel',6,1.4),(3620,25,'Diner',6,1.3),(2130,-55,'Fort',12,1.33),(2780,45,'Fort',12,1),(4840,-33,'Fuel',7,1.1),(6500,28,'Barn',6,1.42)]:
 at(k,side,obj,s,r,pi,True)
for k in range(4050,4270,26):at(k,rng(39,155),'Windmill',rng(.85,1.54),2,0,True)
for i in range(60):add('Boat',rng(1860,2070),-.05,rng(-1860,1800),rng(-3.14,3.14),rng(.74,3.4))
for x,y,z,s in [(1510,83,1030,1.58),(1750,113,668,1.93),(1100,89,194,1.42),(-760,193,1550,2.7),(-340,144,-210,2.19),(-860,163,-870,1.89)]:
 add('Balloon',x,y,z,0,s)
for x in range(27,170,16):at(x,11.5,'Comet' if x%3 else 'Utility',1,1,0,True)
from scipy.spatial import cKDTree
bt=cKDTree(np.array(bld)[:,:2])
for _ in range(42500):
 x,z=rng(-2025,1850),rng(-2010,2010);y,d,k=probe(x,z);q=zone(x,z)
 if d<6 or y<1.05 or (d<12 and q==3):continue
 if d<45 and bt.query((x,z))[0]<10:continue
 n=sin(x*.018)+sin(z*.024+x*.009)+cos(z*.009)
 if q==0:
  obj=pick(['Oak','Pine','Oak','Olive','Bloom','Shrub','Pine']) if n>-.09 else pick(['Grass','Shrub','Poppy','Wheat'])
 elif q==1:obj=pick(['Pine','Pine','Pine','Crag','Snow' if y>144 else 'Shrub'])
 elif q==2:obj=pick(['Cactus','Mesa','Mesa','Grass','Shrub','Cactus'])
 else:obj=pick(['Palm','Cypress','Pine','Bloom','Olive','Crag'])
 s=rng(.54,1.73)
 if obj in ['Crag','Mesa','Snow']:s*=min(d*.19,rng(1,7))
 if obj=='Pine':s*=1.33
 rad=.3 if obj in ['Pine','Cypress','Oak','Olive','Bloom','Palm','Cactus'] else (1.42 if obj in ['Mesa','Snow','Crag'] else 0)
 add(obj,x,y-.24*s,z,rng(-pi,pi),s,rad*s)
for i in range(32):
 x=rng(-1620,945);z=rng(-730,598)
 for j in range(50):
  for k in range(6):
   xx=x+j*2.7;zz=z+k*4.5
   yy,dd,_=probe(xx,zz)
   if yy>3 and dd>7:add('Wheat',xx,yy,zz,0,1.69)
for j in range(78):
 a=j*math.pi/39;r=rng(3420,3720)
 if cos(a)<.62:add('Snow' if sin(a)<-.2 else 'Mesa',cos(a)*r,-260,sin(a)*r,a,rng(185,380))
from collections import Counter
print(len(props),Counter(names[p[0]] for p in props))
json.dump(names,open('data/palette.json','w'))
np.array(props,np.float32).tofile('data/dress.bin')
