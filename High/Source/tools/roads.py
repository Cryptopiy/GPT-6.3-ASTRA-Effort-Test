import numpy as np,math,json
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter,map_coordinates
from pathlib import Path
out=Path('assets')
# clockwise, start by the sea
outer=[(-1640,1340),(-1650,1040),(-1635,680),(-1730,440),(-1785,210),(-1760,-130),(-1600,-360),(-1710,-610),(-1780,-855),(-1570,-1080),(-1690,-1370),(-1740,-1700),(-1440,-1810),(-1260,-1550),(-1310,-1090),(-1100,-950),(-1010,-1230),(-1100,-1640),(-882,-1800),(-697,-1590),(-765,-1280),(-550,-1180),(-420,-1510),(-230,-1780),(60,-1660),(25,-1240),(183,-1010),(336,-1140),(386,-1550),(620,-1790),(895,-1640),(827,-1460),(596,-1320),(727,-1193),(1100,-1350),(1330,-1720),(1690,-1750),(1770,-1420),(1480,-1230),(1270,-1020),(1460,-820),(1730,-900),(1790,-660),(1520,-505),(1590,-248),(1840,-50),(1730,242),(1440,422),(1570,643),(1780,940),(1670,1240),(1410,1150),(1170,1040),(1050,1260),(1330,1490),(1670,1630),(1530,1800),(1120,1790),(780,1590),(490,1650),(254,1830),(-70,1770),(-260,1540),(-550,1450),(-759,1740),(-1090,1830),(-1400,1760),(-1620,1570)]
# extra passes along the southern rim
outer[58:59]=[(878,1480),(846,1060),(694,837),(456,1000),(590,1290),(578,1500)]
outer[66:69]=[(-192,1510),(-65,1170),(-224,990),(-458,1150),(-550,1450)]
roads=[outer,[(-1380,1200),(-1280,590),(-1440,-40),(-1190,-510),(-620,-790),(260,-691),(915,-975),(1124,-440),(1320,120),(945,531),(642,563),(30,700),(-615,854),(-1050,1210)],[(-1690,1220),(-1340,1010),(-502,520),(0,0),(574,-505),(1190,-941),(1710,-1500)],[(-1740,-1440),(-1240,-1020),(-744,-519),(0,0),(480,327),(1010,700),(1530,1210),(1630,1700)],[(-1750,300),(-1303,265),(-683,135),(-385,-226),(0,-350),(535,-174),(1150,254),(1700,283)],[(-1200,1800),(-1040,1160),(-714,675),(-793,348),(-1070,-7),(-971,-349),(-650,-951),(-800,-1590)],[(320,-1580),(40,-890),(122,-570),(513,-326),(615,56),(403,420),(133,966),(180,1830)],[(1600,-790),(1100,-598),(974,-224),(875,20),(983,368),(1234,749),(1550,940),(1760,911)]]
# Snap branch ends to the circuit
def sample(points,circuit):
 a=np.array(points+[points[0]] if circuit else points)
 t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a,axis=0),axis=1))]
 c=CubicSpline(t,a,bc_type='periodic' if circuit else 'natural')
 p=c(np.arange(0,t[-1],.55))
 d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
 s=np.arange(0,d[-1],2.)
 return np.array([np.interp(s,d,v) for v in p.T]).T
paths=[]
for i,pts in enumerate(roads):
 if i>=2:
  for j in [0,-1]:pts[j]=paths[0][np.linalg.norm(paths[0]-pts[j],axis=1).argmin()].tolist()
 p=sample(pts,i<2);paths.append(p)
print('Lengths',list(map(lambda p:len(p)*2,paths)),sum(map(len,paths))*2)
print(outer[-24:])
from scipy.ndimage import gaussian_filter1d
X,Z=np.meshgrid(np.arange(-2048,2049,4.),np.arange(-2048,2049,4.))
def ease(a):a=np.clip(a,0.,1.);return a*a*(3-2*a)
def noises(k,s):
 a=gaussian_filter(np.random.default_rng(s).standard_normal(X.shape),k)
 return a/a.std()
noise=noises(6,18);broad=noises(19,25)
def peak(x,z,wx,wz):return np.exp(-((X-x)/wx)**2-((Z-z)/wz)**2)
alps=ease((-Z-350)/950)
east=ease((X-385)/740)*ease((Z+1100)/500)
shore=ease((-X-1230)/440)
raw=(21+145*peak(-536,-1410,1290,703)+105*peak(1280,-1260,731,811)+46*east+7*np.sin(.006*X+.004*Z)+6*np.cos(Z*.008-X*.005)+4*np.cos(X*.009+1.4))* (1-shore)+shore*(9+2*np.sin(.01*Z))
p=np.concatenate(paths)
rid=np.repeat(np.arange(len(paths)),[len(a) for a in paths])
dist,idx=cKDTree(p).query(np.stack((X,Z),2),workers=4)
w=np.choose(rid[idx],[6.1,5.,7.,6.,4.8,4.2,4.3,4.3])
Y=raw+(broad*11+noise*2.4+alps*(23+broad*23+noise*5)+east*(25*ease((broad+.2)*2)))*ease((dist-w-6)/88)
edge=-1725-104*np.cos(.004*Z)-49*np.sin(.014*Z)
Y-=ease((edge-X+70)/136)*45*ease((dist-w-5)/28)
Y-=ease((dist-w-6)/35)*peak(-1790,218,148,208)*51
Y+=ease((dist-w-8)/30)*peak(1195,-1102,117,144)*72
Y-=.32*(1-ease((dist-w)/1.85))
Y-=ease((dist-12)/22)*np.exp(-((X+130+148*np.sin(Z*.006))/39)**2)*19
hill=ease((Y-112)/88);sand=np.maximum(east,ease((6-Y)/4));fields=(np.sin(X*.021+np.sin(Z*.019))>0)*(Z>400)*(X>-1240)*(X<320)
def color(h):return np.array(bytes.fromhex(h).hex() and list(bytes.fromhex(h)))/255.
def mix(a,b,t):return a+(b-a)*t[:,:,None]
C=mix(color('8daa52'),color('d2b958'),fields*.77)
C=mix(C,color('f1c385'),sand)
C=mix(C,color('698466'),alps*.82)
C=mix(C,color('887b76'),hill)
C=mix(C,color('e5eee8'),ease((Y-183+noise*6)/28))
C=mix(C,color('eabd8e'),(1-ease((dist-w)/2.1))*.86)
C=np.clip(C*(1+noise[:,:,None]*.048+broad[:,:,None]*.063),0,1)
def at(a):return map_coordinates(a,[(p[:,1]+2048)/4,(p[:,0]+2048)/4],order=1)
P=np.column_stack([p[:,0],at(raw),p[:,1]]).astype('<f4')
N=np.stack(np.gradient(Y,4.),2)
N=np.stack((-N[:,:,1],np.ones_like(Y),-N[:,:,0]),2);N/=np.linalg.norm(N,axis=2)[:,:,None]
# ground, road contacts, regions
with (out/'island.bin').open('wb') as f:
 np.array([len(a) for a in paths],'<i4').tofile(f);P.tofile(f)
 for a in (Y,raw,dist):a.astype('<f4').tofile(f)
 idx.astype('<i4').tofile(f)
 np.dstack((X,Y,Z)).astype('<f4').tofile(f)
 N.astype('<f4').tofile(f)
 np.dstack((C,np.ones_like(X))).astype('<f4').tofile(f)
# roadway triangle strips generated with cross slope from the same surface
with (out/'ribbons.bin').open('wb') as f:
 for i,path in enumerate(paths):
  closed=i<2
  if closed:path=np.vstack((path,path[:1]))
  tangent=np.gradient(path,axis=0);tangent/=np.linalg.norm(tangent,axis=1)[:,None]
  side=np.stack((-tangent[:,1],tangent[:,0]),1)
  width=[6.1,5.,7.,6.,4.8,4.2,4.3,4.3][i]
  x=np.array([-width-.92,-width,0,width,width+.92])
  coords=path[:,None,:]+side[:,None,:]*x[None,:,None]
  def height(arr):return map_coordinates(arr,[(coords[:,:,1]+2048)/4,(coords[:,:,0]+2048)/4],order=1)
  heights=height(raw)+.009*(8-i)
  heights[:,[0,-1]]-=.356
  v=np.stack((coords[:,:,0],heights,coords[:,:,1]),2)
  # mute paint through junctions
  other=np.concatenate([a for j,a in enumerate(paths) if j!=i])
  far=cKDTree(other).query(path)[0]
  uv=np.zeros((*heights.shape,2));uv[:,:,0]=x/width;uv[:,:,1]=np.arange(len(path))[:,None]*2
  np.array([len(path)],'<i4').tofile(f)
  v.astype('<f4').tofile(f);uv.astype('<f4').tofile(f);np.repeat(ease((far-8)/6),5).astype('<f4').tofile(f)
np.savez('../grid.npz',P=P,R=rid,Y=Y,D=dist,T=idx)
