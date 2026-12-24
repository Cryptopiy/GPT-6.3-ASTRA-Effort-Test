from routes import *
import random
rng=random.Random(793)
R=json.loads(pathlib.Path('data/routes.json').read_text())
H=np.fromfile('data/elevation.bin','f').reshape(2049,2049)
P=np.vstack([np.array(r['nodes'])[:,[0,2]] for r in R])
tree=cKDTree(P)
def ht(x,z):return round(float(H[min(2048,max(0,round(1024+z*.5))),min(2048,max(0,round(1024+x*.5)))]),2)
chunks={};count=0;occupied=[]
def put(tag,x,z,a=0,k=1,y=None):
 global count
 cell=str(int((x+2048)//256))+','+str(int((z+2048)//256))
 chunks.setdefault(cell,{}).setdefault(tag,[]).extend([round(x,2),ht(x,z) if y==None else round(y,2),round(z,2),round(a,4),round(k,3)])
 count+=1
def side(r,i,l):
 x,y,z,dx,dz,b,flag,junc=r['nodes'][i]
 return x-l*dz,z+l*dx,math.atan2(-dx,-dz),y+b*l
def road(ri,i,l,tag,turn=0,k=1,at=None):
 x,z,a,y=side(R[ri],i,l)
 put(tag,x,z,a+turn,k,y if at=='deck' else at)
for ri,r in enumerate(R):
 for i,q in enumerate(r['nodes']):
  x,y,z,dx,dz,b,flag,junc=q
  w=r['width']
  if flag==2:
   road(ri,i,0,'Portal' if i==0 or r['nodes'][i-1][6]!=2 else 'Arch',0,(w+.91)/7.35,'deck')
   continue
  if flag==1:road(ri,i,0,'Pier',0,(w+.9)/7.7,y-.26)
  if junc>.07:
   if .08<junc<.29 and i%3==0:
    for s in [-1,1]:road(ri,i,s*(w+.843),'Sign')
   continue
  alpine=z< -741
  town=any(n==ri and abs(u-i)<31 for n,u in [(0,146),(0,4147),(2,257),(0,3189),(0,691)])
  for s in [-1,1]:
   if flag==1 or (alpine and ri==0 and i%165<86) or (x>1310 and s<0 and ri==0 and i%130<76):
    road(ri,i,s*(w+.16),'Rail',0,1,'deck')
   if i%6==0 and not r['surface']:road(ri,i,s*(w+.31),'Post',0,1,'deck')
   if (town or flag==1) and i%10==0:road(ri,i,s*(w+.56),'Lamp',math.pi if s>0 else 0,1,'deck')
   if flag:continue
   if not town and -520<x<741 and z>554 and i%79<26:road(ri,i,s*(w+4),'Fence')
   if town and i%5==0:
    k=rng.choice(['Villa','House','Hotel' if x>1000 else 'House'])
    road(ri,i,s*(w+11),k,s*math.pi/2,.95)
    occupied.append(side(r,i,s*(w+11))[:2])
  if not flag and i%39==0 and ri in [0,1,2,7]:road(ri,i,w+1.6,'Drain',math.pi*.5,1.33)
  if not flag and i%12==0 and ri in [1,2,3,7]:road(ri,i,-w-4,'Pole')
  if i%3==0 and i+9<len(r['nodes']):
   u,v=r['nodes'][i+9][3:5]
   turn=dx*v-dz*u
   if abs(turn)>.275:road(ri,i,-np.sign(turn)*(w+1.22),'Arrow',math.pi if turn<0 else 0)
for ri,i,l,t,k in [(0,49,22,'Barn',1.31),(0,33,-28,'Villa',1.05),(0,93,-24,'Diner',1.11),(0,212,23,'Fuel',1.23),(0,1199,21,'Fuel',1.33),(0,4001,24,'Diner',1.26),(0,1680,65,'Fort',1.51),(0,2721,-66,'Fort',1.04),(0,4132,-68,'Beacon',1.4),(0,693,34,'Hangar',1.3),(0,3593,-43,'Beacon',1),(7,241,29,'Barn',1.34),(3,278,-28,'Fuel',1.16),(0,20,0,'Gate',1),(0,815,0,'Gate',1),(1,42,0,'Gate',1)]:
 road(ri,i,l,t,math.copysign(math.pi/2,l) if l else 0,k)
 occupied.append(side(R[ri],i,l)[:2])
# parking bays at the service stops
for ri,i,s in [(0,212,1),(0,1199,1),(0,93,-1),(0,4001,1),(3,278,-1)]:
 for j,d in enumerate([-4,-2,2,4]):
  x,z,a,y=side(R[ri],i+d,12.12*s)
  put(['Mini','Ute','Van','Mini'][j],x,z,a+.43*s,y=ht(x,z)+.045)
  occupied.append((x,z))
 road(ri,i+6,s*14,'Stand',s*math.pi/2,1.2)
for i in range(7):
 road(0,60+24*i,112+39*math.sin(i),'Mill',.41,1.27)
 road(0,927+22*i,-83,'Mill',1.23,1)
for i in [24,26,28,30,32,34,68,70,72,74,76,78,80,82,84]:
 for s in [-1,1]:road(0,i,8.9*s,'Banner')
for i in range(6):
 x=1774+12*i;z=1120+21*i
 put('Dock',x,z,math.pi*.5,y=0)
 put('Boat',x+17,z+4,.28,1.67,y=0)
for x,z,k in [(-90,863,1.76),(-176,712,1.06),(300,359,2.46),(568,-990,1.75),(-1410,736,1.89),(1020,1110,1.11)]:
 put('Balloon',x,z,.33,k,ht(x,z)+rng.randint(76,123))
skip=cKDTree(occupied)
q=np.random.default_rng(103).uniform(-2028,2028,(67000,2))
D,_=tree.query(q);B,_=skip.query(q)
for (x,z),d,b in zip(q,D,B):
 if d<11 or b<10 or ht(x,z)<1:continue
 tag='Pine';k=rng.uniform(.53,1.66)
 if x>1100:tag=rng.choice(['Palm','Palm','Rock','Scrub','Scrub','Rock'])
 elif z<-610:tag=rng.choice(['Fir' if ht(x,z)>145 else 'Pine','Pine','Rock'])
 elif x< -654 and z> -274:
  tag=rng.choice(['Cactus','Rock','Cactus','Scrub','Rock','Mesa' if d>64 and rng.random()<.3 else 'Rock'])
  if tag=='Mesa':k*=1.7
 elif math.sin(x/75)+math.cos(z/63)<-.25 and d>35:continue
 else:tag=rng.choice(['Ash','Ash','Ash','Poplar','Poplar','Pine','Scrub','Blossom','Rock'])
 if tag=='Rock':k*=rng.uniform(.6,2.1)
 put(tag,x,z,rng.uniform(-3,3),k)
for ri,r in enumerate(R):
 for i,q in enumerate(r['nodes']):
  x,y,z,dx,dz,b,flag,junc=q
  if flag or junc>.01:continue
  for s in [-1,1]:
   if i%3==0 and not r['surface'] and -630<x<1000 and z> -590 and (i+ri*50)%117<59:
    road(ri,i,s*(r['width']+7.54),'Poplar',0,rng.uniform(.72,1.279))
   for j in range(2):
    margin=r['width']+rng.uniform(1.91,7)
    if x< -650 and z> -260:
     if j==1 and i%6==0:road(ri,i,s*margin,'Cactus',0,.81)
    else:road(ri,i,s*margin,'Meadow' if j==0 or z<0 else 'Wheat',rng.random()*2,1.5)
pathlib.Path('data/props.json').write_text(json.dumps(chunks,separators=(',',':')))
print(count)
