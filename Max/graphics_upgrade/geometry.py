"""Indexed mesh writer. Metres, Y up, car looks down -Z. RGB stored in display space."""
from math import *
from pathlib import Path
import numpy as np, struct, random
data=Path('Source/data')
out=Path('Source/assets/coast')
def rgb(c):
    if isinstance(c,str):return tuple(bytes.fromhex(c))
    return c
def scale(c,v):return tuple(min(255,max(0,int(t*v))) for t in rgb(c))
def unit(a):return a/max(.000001,np.linalg.norm(a))
def v(a):return np.array(a,dtype='f')
def basis(a,b):
    d=unit(v(b)-v(a))
    x=unit(np.cross(d,(1,0,0) if abs(d[1])>.83 else (0,1,0)))
    return x,np.cross(d,x)
class Mesh:
    def __init__(self):
        self.pos=[];self.norm=[];self.col=[];self.uv=[];self.mat=[];self.ix=[]
    def face(self,points,c,kind=0,uv=None,n=None):
        p=v(points);i=len(self.pos);k=len(p)
        if n is None:n=[unit(np.cross(p[1]-p[0],p[-1]-p[0]))]*k
        elif np.asarray(n).ndim==1:n=[n]*k
        if uv is None:uv=[(0,1),(1,1),(1,0),(0,0)][:k]
        self.pos.extend(p);self.uv.extend(uv);self.norm.extend(n)
        self.col.extend([rgb(c)]*k);self.mat.extend([(kind,0)]*k)
        for j in range(1,k-1):self.ix.extend([i,i+j+1,i+j])
    def box(self,p,size,c,m=0,angle=0):
        x,y,z=size
        a=v((cos(angle)*x*.5,0,-sin(angle)*x*.5));b=v((0,y*.5,0));d=v((sin(angle)*z*.5,0,cos(angle)*z*.5))
        t=v(p)
        for l,h,w in [(a,b,d),(d,b,-a),(d,a,b)]:
            for s in (-1,1):
                q=t+w*s
                self.face([q-l*s-h,q+l*s-h,q+l*s+h,q-l*s+h],c,m)
    def tube(self,a,b,r,c,m=0,k=7,end=None,cap=True):
        x,y=basis(a,b)
        arr=np.arange(k)*2*pi/k
        norm=np.cos(arr)[:,None]*x+np.sin(arr)[:,None]*y
        p=v(a)+norm*r;q=v(b)+norm*(r if end==None else end)
        for j in range(k):
            self.face([p[j-1],p[j],q[j],q[j-1]],c,m,n=[norm[j-1],norm[j],norm[j],norm[j-1]])
        if cap:
            for j in range(2,k):
                self.face([q[0],q[j-1],q[j]],c,m)
                self.face([p[0],p[j],p[j-1]],c,m)
    def grid(self,lines,c,kind=0,flip=False,wrap=False,smooth=True):
        p=v(lines)
        a,b=p.shape[:2]
        if flip:p=p[:,::-1]
        if wrap:
            dx=np.roll(p,-1,axis=1)-np.roll(p,1,axis=1)
        else:dx=np.gradient(p,axis=1)
        dy=np.gradient(p,axis=0)
        n=np.cross(dx,dy)
        n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),.0000001)
        if smooth:
            i=len(self.pos)
            self.pos.extend(p.reshape(-1,3));self.norm.extend(n.reshape(-1,3))
            self.col.extend([rgb(c)]*(a*b));self.mat.extend([(kind,0)]*(a*b))
            self.uv.extend((x/(b-1),y/(a-1)) for y in range(a) for x in range(b))
        for y in range(a-1):
            for x in range(0,b if wrap else b-1):
                k=(x+1)%b
                if smooth:
                    z=i+y*b+x;w=z-x+k
                    self.ix.extend([z,w+b,w,z,z+b,w+b])
                else:self.face([p[y,x],p[y,k],p[y+1,k],p[y+1,x]],c,kind)
    def ball(self,p,s,c,m=0,k=9,h=6):
        lines=[[v(p)+v((cos(t)*cos(a),sin(t),-cos(t)*sin(a)))*v(s) for a in np.arange(k)*2*pi/k] for t in np.linspace(-1.567,1.567,h)]
        self.grid(lines,c,m,wrap=True)
    def export(self,f):
        assert self.ix and len(self.norm)==len(self.pos)==len(self.col)==len(self.uv)
        f.write(struct.pack('<II',len(self.pos),len(self.ix)))
        for arr,t in [(self.pos,'f'),(self.norm,'f'),(self.uv,'f'),(self.mat,'f'),(self.col,'B'),(self.ix,'i')]:
            a=np.asarray(arr,dtype=t)
            if t=='B':a=np.column_stack([a,np.full(len(a),255,'uint8')]).astype('f')/255.
            f.write(a.tobytes())
def bundle(file,objects):
    with open(data/(file+'.bin'),'wb') as f:
        f.write(struct.pack('<I',len(objects)))
        for name,mesh in objects.items():
            f.write(struct.pack('<I',len(name))+name.encode())
            mesh.export(f)
    print(file,len(objects),sum(len(m.ix)//3 for m in objects.values()),(data/(file+'.bin')).stat().st_size)
