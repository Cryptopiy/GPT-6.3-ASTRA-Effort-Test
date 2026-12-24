import numpy as np
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d
from pathlib import Path
import json
base=Path(__file__).resolve().parents[1]/'data'
def path(points,loop=True):
 p=np.array(points+points[:1] if loop else points)
 t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
 f=CubicSpline(t,p,bc_type='periodic' if loop else 'natural')
 s=f(np.arange(0,t[-1],.8));d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(s,axis=0),axis=1))]
 a=s[np.searchsorted(d,np.arange(0,d[-1],4))]
 print(len(a)*4)
 return a
coast=[(-1580,1120),(-1580,680),(-1510,330),(-1575,20),(-1480,-370),(-1530,-790),(-1280,-1330),(-740,-1690),(-220,-1510),(270,-1770),(700,-1360),(120,-1180),(-540,-1190),(-780,-920),(-300,-810),(460,-940),(1180,-1180),(1520,-1650),(1810,-1340),(1540,-840),(950,-560),(870,-300),(1620,-420),(1770,-30),(1160,290),(1560,630),(1650,1150),(1090,1660),(550,1460),(840,1040),(1040,680),(520,570),(170,1170),(-330,1710),(-980,1590)]
roads=[path(coast),path([(-1540,-760),(-900,-450),(-400,-360),(100,-400),(560,-260),(1180,290)],False),path([(-1580,680),(-960,480),(-440,660),(100,460),(520,570)],False),path([(-980,1590),(-730,930),(-600,250),(-820,-340),(-780,-920)],False),path([(-330,1710),(-140,900),(-270,280),(-160,-300),(-300,-810)],False),path([(550,1460),(380,1100),(560,560),(290,60),(460,-940)],False),path([(-1510,330),(-1270,70),(-740,40),(-380,180),(190,-50),(620,30),(870,-300)],False),path([(-1280,-1330),(-1220,-840),(-1280,-310),(-1080,420),(-1190,920),(-980,1590)],False),path([(1650,1150),(1250,900),(1120,560),(1160,290),(1410,-40),(1300,-370),(1540,-840)],False)]
for a in roads[1:]:
 for j in [0,-1]:a[j]=roads[0][np.argmin(np.linalg.norm(roads[0]-a[j],axis=1))]
def elevation(x,z):
 return 12+np.clip((x+1520)/1700,0,1)*(36+17*np.sin(x/202+z/334)+13*np.cos(z/182)+132*np.clip((-z-180)/1200,0,1))
p=np.vstack(roads);tree=cKDTree(p);h=elevation(*p.T)
tangent=np.vstack([np.gradient(a,axis=0) for a in roads]); dh=np.concatenate([np.gradient(elevation(*a.T)) for a in roads])
out=[]
for a in roads:
 x,z=a.T;out.append(np.round(np.c_[x,elevation(x,z),z],3).tolist())
print('total',len(p)*4)
json.dump(out,open(base/'roads.json','w'))
with open(base/'land.bin','wb') as file:
 for row in [np.arange(-2048,2049,4)]:
  x,z=np.meshgrid(np.arange(-2048,2049,4),row);d,k=tree.query(np.stack([x,z],2))
  y=elevation(x,z)
  mix=np.clip((d-13)/39,0,1);mix=mix*mix*(3-2*mix)
  rough=6*np.sin(z/45+x/27)+4*np.cos(z/19-x/53)+1.3*np.sin(z/7)*np.sin(x/9)
  t=np.clip(((x-p[k,0])*tangent[k,0]+(z-p[k,1])*tangent[k,1])/16,-.52,.52)
  y=h[k]+dh[k]*t-.32*np.clip((11-d)/4,0,1)+(y-h[k]+rough+np.clip(-z-500,0,800)*.052*(1+np.sin(x/84)*np.cos(z/105)))*mix
  shore=-1630+48*np.cos(z/151)
  y-=np.maximum(0,shore-x)*.34
  y-=np.clip((155-np.abs(z+570))/32,0,1)*np.clip((-1250-x)/120,0,1)*22
  y.astype('<f4').tofile(file)
  d.astype('<f4').tofile(file)
# Compact vertex colors for the terrain shader.
