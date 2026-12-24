from geometry import *
import cv2 as cv
from PIL import Image
data=src/'data'
base=root/'graphics_upgrade/original'
road=np.fromfile(data/'road.bin','f').reshape(-1,11)
land=np.fromfile(base/'land.bin','f').reshape(2049,2049)
idx=np.fromfile(data/'index.bin','<u2').reshape(2049,2049)
names=json.loads((data/'palette.json').read_text())
props=np.fromfile(base/'dress.bin','f').reshape(-1,9)
outlist=[]
extra=[]
keys=[]
towns=[(5,102,0),(288,349,1),(2781,2861,2),(8074,8156,3)]
def sm(t):
 t=np.clip(t,0,1)
 return t*t*(3-2*t)
def ground(x,z):
 t=x*.5+1024;u=z*.5+1024
 i=int(np.clip(t,0,2047));j=int(np.clip(u,0,2047))
 dx=t-i;dz=u-j
 return (1-dz)*((1-dx)*float(land[j,i])+dx*float(land[j,i+1]))+dz*((1-dx)*float(land[j+1,i])+dx*float(land[j+1,i+1]))
def coords(k,d):
 x,y,z,u,q,b=map(float,road[k,:6])
 return x-q*d,y+b*d,z+u*d,atan2(-u,-q)
def add(name,x,y,z,rot=0,size=1,r=0,pitch=0,roll=0):
 if name not in keys:keys.append(name)
 extra.append([keys.index(name),x,y,z,rot,size,r,pitch,roll])
def by(k,d,name,size=1,r=0,rot=0,dy=0,snap=False):
 x,y,z,a=coords(k,d)
 add(name,x,(ground(x,z) if snap else y)+dy,z,a+rot,size,r)
# Terrain and physics use one heightfield. Every road vertex and bank stays intact.
z,x=np.mgrid[-2048:2049:2,-2048:2049:2].astype('f')
for lo,hi,style in towns:
 mask=(idx>=lo-4)&(idx<hi+5)
 target=road[idx[mask]]
 dx=x[mask]-target[:,0];dz=z[mask]-target[:,2]
 side=-dx*target[:,4]+dz*target[:,3]
 dist=np.abs(side)
 flat=target[:,1]+target[:,5]*np.clip(side,-8,8)+(dx*target[:,3]+dz*target[:,4])*(road[idx[mask]+1,1]-road[idx[mask]-1,1])*.125
 weight=sm((dist-7.5)/1.46)*sm((47-dist)/18)*sm((idx[mask].astype(float)-lo+4)/6)*sm((hi+5-idx[mask].astype(float))/6)
 land[mask]+=(flat-.115-land[mask])*weight
# Eastern headland. Alternating undercuts, raised rocky spine, beaches, skerries.
a=road[366:727][::-1]
cx=np.interp(z,a[:,2],a[:,0])
h=np.interp(z,a[:,2],a[:,1])
d=(x-cx)*np.interp(z,a[:,2],-a[:,4])
zone=sm((-z-46)/140)*sm((z+1312)/152)
noise=np.sin(x*.117+np.sin(.058*z))+.74*np.cos(.179*z+.145*x)+.47*np.sin(z*.55-.28*x)
seam=sm((-d-8)/19)
mount=(10+29*np.sin(.016*z)**2+20*sm((-d-15)/65)+noise*5.2)*seam
blend=zone*sm((184+d)/64)*sm((-d-8.5)/6)*(idx>365)*(idx<727)
land+=(h+mount-land)*blend
blend=zone*sm((d-8.44)/3.7)
shelf=h-(h+7)*sm((d-8.8)/(13+5*np.sin(z*.093)+noise*2.7))
shelf+=np.clip(noise*1.35,-1.7,1.8)*sm((d-9)/4)
land+=(shelf-land)*blend
land.astype('<f4').tofile(data/'land.bin')
# Signed surf band also accounts for inland water.
dist=cv.distanceTransform((land<.6).astype('u1'),cv.DIST_L2,5)
Image.fromarray(np.uint8(255*np.exp(-dist/7.))).resize((2048,2048)).save(out/'surf.png')
for row in props:
 key=names[int(row[0])]
 x,y,z=map(float,row[1:4])
 k=int(idx[round(max(0,min(2048,z*.5+1024))),round(max(0,min(2048,x*.5+1024)))])
 dx,dz=x-road[k,0],z-road[k,2]
 near=hypot(dx,dz)
 if any(lo-2<=k<=hi+2 for lo,hi,t in towns) and near<36 and key not in ['Gate','Pier','Portal','Ramp','Token','Bird','Balloon']:continue
 if k>702 and k<911 and key in ['Palm','Bloom']:row[0]=names.index('Pine')
 if key=='Banner' and k%3==0:continue
 if 383<=k<=711 and near<166 and key not in ['Rail','Pier','Gate','Token','Ramp','Boat']:
  if key in ['Palm','Marker','Lamp','Banner','Bloom','Cypress']:continue
  if key=='Crag' and near>24:continue
  if key in ['Crag','Pine','Olive','Shrub','Grass','Poppy','Oak']:
   row[2]=ground(x,z)-.23*float(row[5])
   if row[2]<.1:continue
 if key=='Boat' and (ground(x,z)>.1 or (z<0 and z>-1350)):continue
 if key=='Balloon':
  # Keep the festival balloons in the interior, away from the headland.
  if x>1200:continue
 if key=='Boat' and x>1795 and z<300:continue
 if row[5]>17 and key in ['Snow','Mesa']:row[5]*=.39
 outlist.append(row)
np.array(outlist,'f').tofile(data/'dress.bin')
for k in range(387,705):
 x,y,z,a=coords(k,0)
 w=road[k,7]
 if road[k,8]:
  for sign in [-1,1]:
   for off in [1.32,2.95,5.62]:
    by(k,sign*(w+off),'Crag',min(.71*off,1.45),0,uni(-pi,pi),-2.59*min(.71*off,1.45)-.98)
   by(k,sign*(w+1.86),'Shrub',uni(.61,1.32),0,uni(-pi,pi),-.46)
 if not road[k,8]:
  u,vb,q,a=coords(k,w+.54)
  add('Rail',u,vb,q,a,1,0,atan((road[k+1,1]-road[k-1,1])/8),atan(road[k,5]))
 for j in range(4):
  dist=uni(1.65,7.3)
  s=uni(.47,1.17)
  if j==0 and k%2==0:by(k,-w-dist-1.6,'Crag',min((dist+1.12)/3.2,s*1.87),.86,uni(-3,3),-.48,True)
  by(k,-w-dist,'Shrub',s*1.58,0,uni(-3,3),-.11,True)
  by(k,-w-uni(.82,2.1),'Grass',s*1.38,0,uni(-3,3),.015)
  if j<2 and not road[k,8]:
   by(k,w+uni(1.21,3.8),'Shrub',s,0,uni(-3,3),-.1,True)
   by(k,w+uni(.78,1.35),'Poppy' if k%4==0 else 'Grass',s,0,uni(-3,3),.04)
 for j in range(8):
  d=-uni(16.5,103.)
  by(k,d,'Crag' if j<2 else 'Shrub',min(abs(d)*.119,uni(1.2,3.)),0,uni(-3,3),-1.3,True)
 if random.random()<.23:
  x,_,z,a=coords(k,uni(19,63))
  for j in range(random.randint(1,5)):
   add('Crag',x+uni(-7,7),uni(-3.1,-.77),z+uni(-7,7),uni(-pi,pi),uni(.29,1.09),0,uni(-.7,.7),uni(-.9,.9))
 for j in range(13):
  near=uni(1.02,6.6) if j<5 else uni(6.7,37)
  t=-w-near
  x,y,z,a=coords(k,t)
  x+=uni(-.27,.27);z+=uni(-2,2)
  h0=ground(x,z)
  add('Shrub',x,h0-.13,z,a+uni(-pi,pi),min(near*.58,uni(1.25,2.64)))
 for j in range(6):
  x,y,z,a=coords(k,-w-uni(.77,2.93))
  add('Poppy' if j==2 else 'Grass',x,y-.04,z+uni(-1.6,1.6),a+uni(-pi,pi),uni(.73,1.27))
# Irregular spreads of marram and windswept pines near the summit approach.
for k in range(691,875,2):
 if road[k,10]<25:continue
 for j in range(5):
  sign=pick([-1,1])
  d=sign*(road[k,7]+uni(2.4,18.3))
  x,y,z,a=coords(k,d)
  gh=ground(x,z)
  if gh>1.3:add('Shrub' if j<4 or abs(d)<13 else 'Pine',x,gh-.22,z,uni(-pi,pi),uni(.57,1.44))
# Broken bands of grass across all non-urban verges.
for k in range(0,len(road),2):
 if road[k,8] or road[k,9] or road[k,10]<25 or any(lo-2<=k<=hi+2 for lo,hi,t in towns):continue
 if 387<=k<705:continue
 for sign in [-1,1]:
  for j in range(2 if k%12<8 else 1):
   by(k,sign*(road[k,7]+uni(1.15,3.42)),pick(['Grass','Grass','Shrub','Poppy']),uni(.41,1.17),0,uni(-pi,pi),-.055,True)
# Thin broken strips of grass between the pavement and the first line of rocks.
for k in range(387,705):
 if road[k,8] or road[k,10]<12:continue
 w=road[k,7]
 for side in (-1,1):
  density=sin(k*.94+side*1.63)+.4*sin(k*.327)
  for j in range(8 if density>-.43 else 4):
   offset=uni(1.09,2.52) if side==1 else uni(.77,1.67)
   x,y,z,a=coords(k,side*(w+offset))
   along=uni(-2.,2.)
   x+=along*road[k,3];z+=along*road[k,4]
   h=max(y+.086,ground(x,z))
   if j==0 and density>-.28:
    add('Shrub',x,h-.21,z,uni(-pi,pi),min(.68*offset,uni(.66,1.27)))
   else:
    add(pick(['Poppy','Grass','Grass']),x,h-.029,z,uni(-pi,pi),uni(.72,1.48))
def export(name):
 (out/(name+'.json')).write_text(json.dumps(keys))
 np.array(extra,'f').tofile(out/(name+'.bin'))
 print(name,len(extra),len(keys))
export('verges')
