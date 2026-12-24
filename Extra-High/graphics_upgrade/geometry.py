"""Indexed mesh writer for the Slopes scenery and the GT body kit. Right handed, +Y up."""
import numpy as np, struct, random, json, math
from math import *
from pathlib import Path
from collections import defaultdict
root=Path(__file__).resolve().parents[1]
src=root/'Source'
out=src/'assets/tour'
out.mkdir(parents=True,exist_ok=True)
random.seed(5249)
uni=random.uniform
pick=random.choice
def v(*p):return np.array(p,dtype=float)
X,Y,Z=np.eye(3)
def unit(p):return p/(np.linalg.norm(p)+1.e-12)
def col(c):
 if isinstance(c,str):return [int(c[i:i+2],16)/255 for i in [0,2,4]]
 if isinstance(c,(float,int,np.floating)):return [c]*3
 return c
def scale(c,f):return np.clip(np.array(col(c))*f,0.,1.)
def cross(a,b):return v(a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
class Model:
 def __init__(s):
  s.buf=defaultdict(lambda:[[],[],[],[],[]])
  s.mat='plaster'
 def face(s,p,c,uv=None,n=None,mat=None):
  pos,nor,tex,colors,idx=s.buf[mat or s.mat]
  a,b,d=p[:3];t=len(pos)
  if n is None:n=unit(cross(b-a,d-a))
  normal=n if np.ndim(n)==1 else n[0]
  if uv is None:
   i=np.argmax(np.abs(normal))
   uv=[(q[2] if i==0 else q[0],-q[2] if i==1 else -q[1]) for q in p]
  pos.extend(p);nor.extend([n]*len(p) if np.ndim(n)==1 else n)
  tex.extend(uv);colors.extend([col(c)]*len(p))
  for j in range(2,len(p)):idx.extend((t,t+j,t+j-1))
 def rect(s,o,u,w,c,mat=None,uv=None,n=None):
  s.face([o-u-w,o+u-w,o+u+w,o-u+w],c,uv,n,mat)
 def box(s,x,y,z,dx,dy,dz,c,mat=None):
  a,b,d=X*dx*.5,Y*dy*.5,Z*dz*.5;p=v(x,y,z)
  for h,u,w in [(a,b,d),(b,d,a),(d,a,b)]:
   s.rect(p+h,u,w,c,mat)
   s.rect(p-h,w,u,c,mat)
 def pole(s,a,b,r,c,mat=None,top=None,num=7,smooth=True):
  a=np.asarray(a);b=np.asarray(b);axis=unit(b-a)
  ex=unit(cross(axis,X if abs(axis[0])<.9 else Z));ey=cross(axis,ex)
  ring=[ex*cos(t*tau/num)+ey*sin(t*tau/num) for t in range(num)]
  length=np.linalg.norm(a-b)
  for j,q in enumerate(ring):
   h=ring[(j+1)%num]
   t=top if top!=None else r
   s.face([a+r*q,a+r*h,b+t*h,b+t*q],c,[(j/num,length),((j+1)/num,length),((j+1)/num,0),(j/num,0)], [q,h,h,q] if smooth else None,mat)
  if t>0:s.face([b+t*k for k in ring],c,None,axis,mat)
 def oval(s,o,size,c,mat=None,m=10,l=6,power=1):
  size=np.array(size);o=np.array(o)
  def point(j,k):
   t=j*tau/m; a=(k/l-.5)*pi
   q=v(cos(a)*cos(t),sin(a),cos(a)*sin(t))
   return o+np.sign(q)*abs(q)**power*size,unit(np.sign(q)*abs(q)**(2-power)/size)
  row=[[point(j,k) for k in range(l+1)] for j in range(m)]
  for i in range(m):
   for j in range(l):
    a,b=row[i],row[(i+1)%m]
    p,n=zip(a[j],a[j+1],b[j+1],b[j])
    s.face(p,c,None,n,mat)
 def grid(s,arr,c,mat=None,flip=False,smooth=True,uv=None):
  a=np.asarray(arr)
  n=np.cross(np.gradient(a,axis=1),np.gradient(a,axis=0))
  n/=np.maximum(1e-8,np.linalg.norm(n,axis=2,keepdims=True))
  if flip:n=-n
  for i in range(len(a)-1):
   for j in range(len(a[0])-1):
    ix=[(i,j),(i,j+1),(i+1,j+1),(i+1,j)]
    if flip:ix=ix[::-1]
    s.face([a[q] for q in ix],c,[uv[k][h] for k,h in ix] if uv is not None else None,[n[q] for q in ix] if smooth else None,mat)
def save(models,name):
 with (out/(name+'.bin')).open('wb') as f:
  def num(n):f.write(struct.pack('<I',n))
  def text(x):num(len(x));f.write(x.encode('ascii'))
  num(len(models))
  for key,m in models.items():
   text(key);num(len(m.buf))
   for material,(p,n,uv,c,ix) in m.buf.items():
    text(material);num(len(p));num(len(ix))
    for ar in [p,n,uv]:np.asarray(ar,'<f4').tofile(f)
    np.clip(np.array(c)*255,0,255).astype('u1').tofile(f)
    np.asarray(ix,'<i4').tofile(f)
 print(name,len(models),sum(sum(len(a[4]) for a in m.buf.values())//3 for m in models.values()),'triangles')
