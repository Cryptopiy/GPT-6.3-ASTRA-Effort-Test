"""Bake reusable meshes and roadside transforms. Run from game root with Python."""
from math import *
import struct,random as r,numpy as np
from collections import defaultdict
from pathlib import Path


r.seed(775)
R=r.uniform
V=lambda *a:np.array(a,dtype='f')
up=V(0,1,0);east=V(1,0,0);back=V(0,0,1)
def unit(v):return v/max(1e-8,np.linalg.norm(v))
def color(c):return list(bytes.fromhex(c)) if isinstance(c,str) else c
def rotate(a):return V(cos(a),0,sin(a))
def normal(a,b,c):return unit(np.cross(b-a,c-a))
class Model:
 def __init__(self):self.geo=defaultdict(list)
 def face(self,points,c='ffffff',k=0,uv=None,n=None,mat='solid'):
  pts=np.array(points,dtype='f')
  if uv is None:uv=[(0,1),(1,1),(1,0),(0,0)]
  if n is None:n=[normal(*pts[:3])]*len(pts)
  self.geo[mat].append([(x,y,color(c),z,k) for x,y,z in zip(pts,n,uv)])
 def box(self,p,size,c,k=0,a=0,mat='solid',tilt=0):
  x=rotate(a)*size[0]*.5
  z=rotate(a+pi/2)
  y=(up*cos(tilt)+z*sin(tilt))*size[1]*.5
  z=(z*cos(tilt)-up*sin(tilt))*size[2]*.5
  for i,j,h in [(x,y,z),(z,x,y),(y,z,x)]:
   for s in [-1,1]:
    q=p+s*h
    self.face([q-i*s-j,q+i*s-j,q+i*s+j,q-i*s+j],c,k,n=[unit(h)*s]*4,mat=mat)
 def tube(self,a,b,w,c,k=0,count=8,end=None,mat='solid',cap=True):
  a,b=V(*a),V(*b);d=unit(b-a)
  x=unit(np.cross(d,up if abs(d[1])<.9 else back));y=np.cross(d,x)
  if end is None:end=w
  for j in range(count):
   l,h=[x*cos(t*tau/count)+y*sin(t*tau/count) for t in (j,j+1)]
   self.face([a+w*l,a+w*h,b+end*h,b+end*l],c,k,n=[l,h,h,l],mat=mat)
   if cap:self.face([b,b+end*l,b+end*h],c,k,n=[d]*3,mat=mat)
 def leaf(self,a,b,w,kind=0,col='ffffff',axis=None,normal=None):
  a,b=V(*a),V(*b)
  if axis is None:axis=rotate(R(0,tau))
  axis=axis*w*.5
  n=unit((b-a)*.64+up*.54) if normal is None else normal
  self.face([a-axis,a+axis,b+axis,b-axis],col,kind,n=[n]*4,mat='leaf')
 def write(self,f,name):
  f.write(name.encode().ljust(24,b'\0'));f.write(struct.pack('<I',len(self.geo)))
  for mat,F in self.geo.items():
   f.write(mat.encode().ljust(16,b'\0'))
   idx=[];pos=[];norm=[];col=[];uv=[];typ=[]
   for face in F:
    j=len(pos)
    idx.extend([j,j+2,j+1])
    if len(face)==4:idx.extend([j,j+3,j+2])
    for p,n,c,u,k in face:
     pos.append(p);norm.append(n);col.append([*c,255]);uv.append(u);typ.append([k,0])
   f.write(struct.pack('<II',len(pos),len(idx)))
   for a in [pos,norm,np.array(col)/255.,uv,typ]:np.array(a,'<f4').tofile(f)
   np.array(idx,'<i4').tofile(f)
models={}
def model(n):
 m=Model();models[n]=m;return m
def shrub(m,x,y,z,w,h,kind=0,c='ffffff',num=5):
 for i in range(num):
  a=tau*i/num
  d=rotate(a)
  p=V(x,y,z)+d*w*R(0,.15)
  m.leaf(p-up*.11*h,p+d*w*.27+up*h*R(.84,1.31),w*R(.66,1.14),kind,c,rotate(a+pi/2),unit(d+up*.65))
for n,h,w in [('Oak',6,4.2),('Fir',10,2.4),('Slim',7,1.65),('Palm',10,3.8)]:
 m=model(n);p=V(0,-.52,0)
 for j in range(7):
  b=V(.43*sin(j*.44),h*(j+1)/7,0)
  m.tube(p,b,.27-j*.017,'b39976',6,8,.255-j*.017,cap=False)
  p=b
 if n=='Palm':
  for j in range(25):
   a=j*2.39;d=rotate(a);q=p;l=R(2.6,4.75)
   for t in range(1,7):
    u=t/6
    v=p+d*l*u+up*(l*(u*(1.46-j*.054)-1.22*u*u))
    # segmented frond with tapered feather silhouettes
    width=(.04+.54*sin((u-.083)*pi)**.62)
    side=rotate(a+pi/2)
    m.tube(q,v,.047*(1-u)+.008,'806630',count=4,cap=False)
    for s in [-1,1]:
     edge=side*s*width-up*.31
     m.face([q+edge,q,v,v+edge],r.choice(['bac068','73824c','96aa62','bfbb74']) if j>16 else 'cddc97',2,[(0,1-u+1/6),(.5,1-u+1/6),(.5,1-u),(0,1-u)],n=[unit(up+side*s*.47)]*4,mat='leaf')
    q=v
  for j in range(11):m.tube(p+rotate(j*2.4)*.24,p+rotate(j*2.4)*.53-up*R(.42,1.36),.138,'a77c49',6,6,.02)
 else:
  for j in range(25 if n=='Oak' else 17):
   f=j/25 if n=='Oak' else j/17
   a=rotate(j*2.4)
   l=w*R(.31,.91)*(1-f*.82 if n!='Oak' else 1-f*f)
   o=up*(h*(.36+.56*f) if n=='Oak' else h*(.18+.8*f))+east*.23
   q=o+a*l+up*.78
   m.tube(o-up*.69,q,.12,'8c7258',6,5,.03,cap=False)
   shrub(m,*list(q-up*1.03),w*(1.04-f*.45) if n!='Slim' else 1.63,R(2.4,3.8),0,r.choice(['a59c66','92ad87','dcd886','cad689']) if n=='Oak' else '759177',3)
for n in ['Bush','Grass','Bloom','Gorse']:
 m=model(n)
 if n=='Grass':shrub(m,0,0,0,1.35,.67,1,'ebe2aa',3)
 elif n=='Bloom':shrub(m,0,0,0,1.8,1,3,'ffffff',4)
 else:
  for i in range(4):shrub(m,*list(rotate(i*2.2)*.49),2.12,R(1.46,2.24),0,'7e9c81' if n=='Bush' else 'ddbd7a',3)
for n in ['Rock','Rust','Moss','Bluff','Spur']:
 m=model(n)
 a=r.random()*31
 rings=[]
 for j in range(10):
  row=[]
  for i in range(17):
   v=i*tau/17;u=(j/9-.5)*3.
   q=rotate(v)*cos(u)+up*sin(u)
   l=1.94*(1+.125*sin(v*4+u+a)+.072*sin(v*7+u*5)+R(-.12,.12))
   p=q*l*V(1.16,.95,1.1)+V(.41*q[1],.75,.16*q[1])
   if n in ['Bluff','Spur']:p[1]=p[1]*1.47-.43
   row.append(p)
  rings.append(row)
 for j in range(9):
  for i in range(17):
   pts=[rings[j][i-1],rings[j+1][i-1],rings[j+1][i],rings[j][i]]
   for a,b,c in [(0,1,2),(2,3,0)]:
    ns=[unit(unit(pts[j]-V(0,.35,0))*.76+.24*normal(pts[a],pts[b],pts[c])) for j in (a,b,c)]
    m.face([pts[a],pts[b],pts[c]],{'Rust':'ffa17c','Moss':'adc39a'}.get(n,'dad8cd'),1,n=ns)
m=model('Rail')
for s in [-1,1]:
 m.box((s*1.02,.37,.09),(.17,1.14,.19),'ac7f62',6)
 for z in [-.12,.12]:
  m.tube((s*1.02,.78,z),(s*1.02,.78,z*1.34),.029,'796352',5)
for y,h,z,w in [(.57,.60,0,-.068),(.60,.66,-.068,-.068),(.66,.735,-.068,.009),(.735,.8,.009,-.068),(.8,.86,-.068,-.068),(.86,.89,-.068,0)]:
 m.face([(-2.04,y,z),(-2.04,h,w),(2.04,h,w),(2.04,y,z)],'f3cdb3',5)
m=model('Lamp')
for y,w,h in [(0,.18,.55),(.55,.114,.31),(.86,.075,4.82),(5.68,.17,.22),(5.9,.26,.08),(6.56,.36,.09)]:
 m.tube((0,y,0),(0,y+h,0),w,'322f2c',0,10,w*.78)
m.tube((0,5.97,0),(0,6.56,0),.215,'fff0bf',10,8,.315)
m.tube((0,6.64,0),(0,6.96,0),.42,'343733',0,8,.03)
for i in range(4):m.tube(rotate(i*pi/2)*.22+up*5.96,rotate(i*pi/2)*.32+up*6.59,.024,'20211c')
