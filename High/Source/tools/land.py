from collections import defaultdict
import numpy as np,random,math,json
from math import atan2,pi,sin,cos
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
random.seed(194)
rng=np.random.default_rng(917)
a=np.load('../grid.npz')
p=a['P'];r=a['R'];Y=a['Y'];D=a['D']
tree=cKDTree(p[:,[0,2]])
b=defaultdict(list)
def get(x,z,A=Y):
 i=int(x*.25+512);j=int(z*.25+512)
 if not 0<=min(i,j) or max(i,j)>1023:return -50
 t=(x*.25+512)-i;u=(z*.25+512)-j
 return float((A[j,i]*(1-t)+A[j,i+1]*t)*(1-u)+(A[j+1,i]*(1-t)+A[j+1,i+1]*t)*u)
def put(n,x,z,s=1,yaw=None,y=None,pitch=0):
 if y==None:y=get(x,z)
 if y<.25:return
 b[n].append([float(x),float(y),float(z),random.random()*6.28 if yaw==None else float(yaw),float(s),float(pitch)])
def along(i):
 x,y,z=p[i];dx,dy,dz=p[i+1]-p[i-1];d=math.hypot(dx,dz)
 return x,y,z,-dz/d,dx/d,atan2(-dx,-dz),atan2(dy,d)
for i in range(1,len(p)-1):
 if r[i-1]!=r[i+1]:continue
 x,y,z,u,v,ang,pitch=along(i);w=[6.1,5,7,6,4.8,4.2,4.3,4.3][r[i]]
 if i in range(477,654) and i%4==1:put('Bridge',x,z,1,ang,y+.031,pitch)
 if 6290<i<6371 and i%3==0:put('Tunnel',x,z,1,ang,y,pitch)
 if i in [170,415,810,1600,2180,3750,5390,7000,7250,7660,8210,9250,10000,10920,11750]:put('Gate',x,z,1,ang,y,pitch)
 if i==7750:put('Ramp',x+u*2.9,z+v*2.9,1,ang,y+1.01,pitch+.188)
 if 476<i<655 or 6288<i<6373:continue
 if i%2:continue
 for side in [-1,1]:
  def place(n,d,s=1,a=None):
   xx=x+side*u*d;zz=z+side*v*d
   if get(xx,zz,D)>w+.53:put(n,xx,zz,s,a)
  if i%16==0 and r[i]<5:place('Post',w+1.07,1,ang)
  if (z< -755 or (x< -1380 and side==-1 and i>207)) and i%318<150 and r[i]<5:
   if get(x+side*u*(w+.51),z+side*v*(w+.51),D)>w-.5:put('Rail',x+side*u*(w+.62),z+side*v*(w+.62),1,ang+pi/2,y-.164)
  if i%12==0 and (i<70 or i%1500 in range(804,904)):place('Flag',w+1.78,1,ang)
  if x< -1420 and i%14==0 and i<1470:place('Palm',random.uniform(10,16),random.uniform(.85,1.45))
  town=95<i<188 or 871<i<978 or 10880<i<11060 or 7980<i<8080 or 12400<i<12510
  if town and i%14==0:
   place('Villa'+str(random.randint(1,2)),random.uniform(22,29),random.uniform(1,1.6),ang+pi*.5*side)
   place('Lamp',w+2.6,1,ang)
  if i%8==0:
   if random.random()<.79:place(random.choice(['Grass','Bush','Grass','Grass','Rust' if x>650 else 'Moss']),w+random.uniform(2,5),random.uniform(.66,1.27))
   if not town and random.random()<.64:place('Fir' if z< -705 else ('Cactus' if x>650 else 'Slim'),random.uniform(11,24),random.uniform(.71,1.64))
for j in range(31500):
 x,z=rng.uniform(-2010,2010,2)
 if get(x,z,D)<19 or get(x,z)<1:continue
 if x< -1420:n=random.choice(['Rock','Palm','Bush'])
 elif z< -662:n=random.choice(['Rock','Fir','Fir','Fir','Fir','Rock'])
 elif x>641:n=random.choice(['Rust','Rust','Rust','Cactus'])
 elif sin(x*.021)+cos(z*.014)<.12:n=random.choice(['Oak','Slim','Oak','Bush'])
 else:continue
 put(n,x,z,random.uniform(.57,1.87)*(2.4 if n in ['Rock','Rust'] else 1))
for i in [67,842,1674,7290,9730]:
 x,y,z,u,v,ang,t=along(i);put('Fuel',x+u*28,z+v*28,1,ang+pi/2)
for i in [216,1434,5040]:
 x,y,z,u,v,ang,t=along(i);put('Beacon',x-u*28,z-v*28,1.49,0)
for x,z in [(-1474,1030),(-1446,854),(-1472,728),(-1483,611),(-1387,658),(-1448,474),(235,1296),(116,1364),(225,1436),(405,1556)]:
 if get(x,z,D)>16:put('Wind',x,z,random.uniform(.86,1.18),2.45)
print({k:len(v) for k,v in b.items()})
with open('assets/coast.bin','wb') as f:
 for n,q in b.items():
  f.write(n.encode().ljust(16,b' '));np.array([len(q)],'<i4').tofile(f);np.array(q,'<f4').tofile(f)
