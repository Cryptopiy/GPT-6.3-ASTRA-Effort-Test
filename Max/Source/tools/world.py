from routes import *
from scipy.ndimage import gaussian_filter
from scipy.spatial.distance import cdist
from collections import defaultdict
import random
rng=random.Random(7087)
def smooth(t):return np.minimum(1,np.maximum(0,t))**2*(3-2*np.minimum(1,np.maximum(0,t)))
def region(x,z):
 if x>1090:return 3
 if z< -590:return 1
 if x< -648 and z> -244:return 2
 return 0
def peak(x,z,x0,z0,r):return np.exp(-((x-x0)**2+(z-z0)**2)/r**2)
def river(x):return 270+120*np.sin(x/450)+.037*x
def height(x,z):
 a=22+9*np.sin(x/207+.67*z/170)+6*np.cos(z/178)+3.4*np.cos(x/101-z/172)
 a+=142*peak(x,z,-570,-1700,975)+86*peak(x,z,820,-1630,711)+62*peak(x,z,-1630,-1230,672)
 a+=36*peak(x,z,-1320,965,650)+32*peak(x,z,460,1396,484)
 a+=35*peak(x,z,-214,920,440)+25*peak(x,z,840,260,385)
 coast=smooth((x-1125)/546)
 return a*(1-coast)+coast*(12+4*np.sin(z/219.))
R=[];whole=[];bounds=[]
for i,(name,surf,pts,width,limit) in enumerate(roads):
 p,s=resample(pts,i==0);x,z=p.T
 d=np.gradient(p,axis=0);d/=np.linalg.norm(d,axis=1,keepdims=True)
 side=np.stack([-d[:,1],d[:,0]],1)
 bend=(np.gradient(d,axis=0)*side).sum(axis=1)/4
 h=height(x,z);bank=-np.clip(bend*6,-.062,.062)
 bridge=(abs(z-river(x))<64)&(abs(d[:,1])>.49)
 if i==0:bridge|=(z>-35)&(z<355)&(x>1300)
 tunnel=(i==0)&(x>-1460)&(x< -1100)&(z< -1640)
 if i==1:tunnel|=(z< -849)&(z>-1080)
 R.append(dict(name=name,width=width,surface=surf,limit=limit,meters=round(s[-1]),p=p,h=h,d=d,bank=bank,bridge=bridge,tunnel=tunnel,junctions={},cross=np.zeros(len(p)),s=s))
 whole.append(p);bounds.extend([i]*len(p))
# one independent shared junction per crossing
for i,r in enumerate(R):
 for j in range(i):
  a=R[j];dist,k=cKDTree(a['p']).query(r['p'])
  cand=np.where(dist<5.2)[0]
  for g in np.split(cand,np.where(np.diff(cand)>1)[0]+1):
   if not len(g):continue
   v=int(g[dist[g].argmin()]);u=int(k[v])
   if any(abs(v-x)<9 and y[0]==j for x,y in r['junctions'].items()):continue
   a['junctions'][u]=[i,v];r['junctions'][v]=[j,u]
   for r0,n in [(r,v),(a,u)]:
    spread=abs(np.arange(len(r0['p']))-n)
    if r0 is R[0]:spread=np.minimum(spread,len(r0["p"])-1-spread)
    r0['cross']=np.maximum(r0['cross'],smooth(1.-(spread-12)/16))
for i,r in enumerate(R):
 xx,zz=r['p'].T
 ux,uz=-r['d'][:,1],r['d'][:,0]
 grad=(height(xx+ux*2,zz+uz*2)-height(xx-ux*2,zz-uz*2))*.25
 r['bank']=r['bank']*(1-r['cross'])+grad*r['cross']
 r['bridge']&=r['cross']<.1;r['tunnel']&=r['cross']<.1
 print(i,r['name'],round(r['s'][-1]),len(r['junctions']),np.where(r['tunnel'])[0][::25])
p=np.concatenate(whole);tk=cKDTree(p)
offsets=np.cumsum([0]+[len(q) for q in whole])
def cat(name):return np.concatenate([r[name] for r in R])
d=cat('d');h=cat('h');b=cat('bank');wid=np.array([r['width'] for r in R])[bounds]
br=gaussian_filter1d(cat('bridge').astype(float),2)
tu=gaussian_filter1d(cat('tunnel').astype(float),2)
# dense DEM, planar projection at the nearest sampled cross-section
N=2049
z,x=np.mgrid[-2048:2049:2,-2048:2049:2].astype('f')
D=np.empty_like(x);K=np.empty_like(x,dtype='i')
for j in range(0,N,128):
 j2=j+128
 dist,k=tk.query(np.stack([x[j:j2],z[j:j2]],-1),workers=4)
 D[j:j2]=dist;K[j:j2]=k
A=smooth((-z-390)/905);F=smooth((-x-401)/516)*smooth((z+385)/448)
H=height(x,z)
rug=8*np.sin(x/54)*np.cos(z/64)+3*np.sin(x/18+z/28)+2*np.cos(z/13+x/11)
H+=(A*2.6+F+.147)*rug
H+=(87*A+38*F)*smooth((D-16)/166)
H+=39*F*smooth((np.cos(x/83)+np.sin(z/96)-.11)/.49)
H+=12*smooth((D-6)/79)*np.sin(x/86+z/134)
H+=tu[K]*29*peak(x,z,-1264,-1720,214)
H+=tu[K]*30*peak(x,z,125,-970,250)
H-=smooth((x-1610-31*np.sin(z/92))/216)*56
H-=smooth((abs(z)-1880)/160)*50
H-=smooth((-x-1810)/258)*50
riverdist=abs(z-river(x))
H=H*(1-smooth((48-riverdist)/36))-4*smooth((48-riverdist)/36)
H-=smooth((50-np.abs(z-145))/44)*smooth((x-1270)/355)*19
H=np.maximum(-7,H)
dx=x-p[K,0];dz=z-p[K,1]
side=dz*d[K,0]-dx*d[K,1]
hproj=height(x-side*(-d[K,1]),z-side*d[K,0])+b[K]*side
# smooth shoulders, flat under junctions. continuous sealed ribbon about 10 cm above cut.
edge=D-wid[K]
cut=smooth((edge-.55)/23)
base=hproj-.122-.09*smooth(edge/1.9)
H=base*(1-cut)+H*cut
H-=br[K]*smooth((D-6)/8)*5.9
H-=br[K]*smooth((13-edge)/9)*np.minimum(21,hproj+5)
H+=tu[K]*smooth((D-11.3)/4)*14
H=H.astype('f')
H.tofile('data/elevation.bin')
Rout=[]
for i,r in enumerate(R):
 q=np.column_stack((r['p'][:,0],r['h'],r['p'][:,1],r['d'],r['bank'],r['bridge']*1+2*r['tunnel'],r['cross']))
 Rout.append(dict(name=r['name'],width=r['width'],surface=r['surface'],limit=r['limit'],meters=r['meters'],links=r['junctions'],nodes=q.round(5).tolist()))
pathlib.Path('data/routes.json').write_text(json.dumps(Rout,separators=(',',':')))
print('length',sum(r['meters'] for r in R))
for n in [0,1,2,3,4,7]:
 r=R[n]
 for k in range(0,len(r['p']),100 if n==0 else 225):
  if k%200==0 or n>0:print(n,k,*r['p'][k].round().astype(int),'turn',round(np.dot(r['d'][k],r['d'][min(k+25,len(r['p'])-1)]),2))
