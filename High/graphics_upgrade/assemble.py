exec(open('graphics_upgrade/build.py').read())
exec(open('graphics_upgrade/towns.py').read())
exec(open('graphics_upgrade/coupe.py').read())
out=Path('Source/assets')
print('models',len(models))
p=Path('graphics_upgrade')
for file in ['island.bin','coast.bin']:
 if not (p/file).exists():(p/file).write_bytes((out/file).read_bytes())
f=(p/'island.bin').open('rb')
def read(size,dtype='<f4'):return np.fromfile(f,dtype,size)
L=read(8,'<i4')
P=read(L.sum()*3).reshape(-1,3)
N=1025*1025
Y,base,D=[read(N).reshape(1025,-1) for i in range(3)]
I=read(N,'<i4').reshape(Y.shape)
verts=read(N*3).reshape(1025,1025,3)
norm=read(N*3).reshape(verts.shape)
colors=read(N*4)
X,Z=verts[:,:,0],verts[:,:,2]
def ease(a):
 t=np.clip(a,0,1);return t*t*(3-2*t)
# Carve the coast outside the collision ribbon, blending out around towns/bridges.
coast=ease((I-198)/42)*ease((477-I)/25)
land=ease((X-P[I,0]-6)/15)
noise=np.sin(X*.17+Z*.13)*2+np.sin(Z*.038+X*.09)*6+np.cos(Z*.31+X*.26)*1.6
Y+=coast*land*ease((D-8)/28)*(24+noise+26*ease((D-14)/63))
Y-=coast*(1-land)*ease((D-8)/19)*24
verts[:,:,1]=Y
dz,dx=np.gradient(Y,4.)
norm=np.stack([-dx,np.ones_like(Y),-dz],axis=2);norm/=np.linalg.norm(norm,axis=2)[:,:,None]
with (out/'island.bin').open('wb') as f:
 for a in [L,P,Y,base,D,I,verts,norm,colors]:a.tofile(f)
def at(x,z,A=Y):
 i=int(x*.25+512);j=int(z*.25+512)
 if not (0<=i<1024 and 0<=j<1024):return -50
 a=x*.25+512-i;b=z*.25+512-j
 return (A[j,i]*(1-a)+A[j,i+1]*a)*(1-b)+(A[j+1,i]*(1-a)+A[j+1,i+1]*a)*b
towns=[(90,196),(863,989),(10863,11066),(7971,8092),(12394,12517)]
def town(i):return any(a-2<i<b+2 for a,b in towns)
def near(x,z):return I[round(z*.25+512),round(x*.25+512)]
B=defaultdict(list)
def put(name,x,z,y=None,a=None,s=1,t=0):
 if y is None:y=at(x,z)
 if y<-.22:return
 B[name].append((x,y,z,R(0,tau) if a is None else a,s,t))
with (p/'coast.bin').open('rb') as f:
 while name:=f.read(16):
  name=name.decode().strip()
  v=read(read(1,'<i4')[0]*6).reshape(-1,6)
  for x,y,z,a,s,t in v:
   i=near(x,z)
   if name in ['Villa1','Villa2','Flag']:continue
   if town(i) and at(x,z,D)<29 and name not in ['Gate','Lamp']:continue
   if 197<i<477 and name not in ['Gate','Beacon']:
    if name in ['Slim','Palm','Rail','Post']:continue
    y=at(x,z)
   if name=='Lamp':y=at(x,z,base)+.22
   put(name,x,z,y,a,s,t)
def where(i,d):
 x,y,z=P[i];dx,dy,dz=P[i+1]-P[i-1]
 l=hypot(dx,dz)
 return x-d*dz/l,z+d*dx/l,atan2(-dx,-dz),atan2(dy,l)
def place(n,i,d,s=1,y=None,a=None):
 x,z,ang,t=where(i,d)
 if at(x,z,D)<abs(d)*.8:return
 put(n,x,z,y,a,s)
for i in range(1,len(P)-1):
 if town(i) or 476<i<655 or 6288<i<6373:continue
 w=[6.1,5,7,6,4.8,4.2,4.3,4.3][np.searchsorted(np.cumsum(L),i,side='right')]
 for s in [-1,1]:
  if i%2==0 and 207<i<476 and s==-1:
   x,z,a,t=where(i,-6.76)
   put('Rail',x,z,at(x,z,base)-.06,a+pi/2)
  if i<1600 or r.random()<.42:
   for j in range(3 if 197<i<476 else 1):
    place('Grass',i,s*(w+R(.12,1.68)),R(.65,1.58))
    place(r.choice(['Bush','Gorse','Bush','Bloom' if i%8==0 else 'Bush']),i,s*(w+R(1.27,3.94)),R(.4,1.43) if s==1 else R(.35,.91))
  if 210<i<470:
   if s>0:
    if not i%3:place(r.choice(['Bluff','Spur']),i,R(18,23),R(2.5,4.1))
    for j in range(6):place(r.choice(['Bush','Oak','Gorse','Spur']),i,R(19,86),R(.81,3.54))
   elif not i%6:
    x,z,a,t=where(i,-R(17,60))
    put('Rock',x,z,.04,None,R(.45,1.29))
    place('Rock',i,-R(10,14),R(.4,.96))
  if i<88 and i%3==0:
   place('Bush',i,s*R(9,13),R(.81,1.34))
   if s>0:place('Oak',i,R(15,26),R(.61,1.28))
for i in list(range(210,469))+list(range(8,87)):
 for s in [-1,1]:
  for j in range(3):
   place('Grass',i,s*R(6.32,7.88),R(.46,1.31))
  if s>0:
   for j in range(4):place(r.choice(['Bush','Gorse','Bush']),i,R(9,15),R(.81,2.15))
  elif i%3==0:place('Bush',i,-R(8.2,10.57),R(.48,1.21))
for i in range(7962,8120,3):
 for side in (-1,1):
  for j in range(4):place('Fir',i,side*R(29,82),R(1.24,2.92))
for style,(a,b) in enumerate(towns):
 style=style%4
 for s in [-1,1]:
  last=None
  for i in range(a,b):
   x,z,ang,t=where(i,s*9.04)
   y=at(x,z,base)+.059
   if at(x,z,D)<7.5:last=None;continue
   if (i-a)%2==0:put('Pavement',x,z,y,ang+(pi if s<0 else 0),1,t*s)
   if (i-a)%6==0:
    v,u,_,_=where(i,s*11.56)
    if at(v,u,D)<9.7:continue
    put('Town%d%d'%(style,((i-a)//6+int(s>0)*2)%5),v,u,at(v,u,base)+.19,ang-pi/2*s,1)
    if r.random()<(.32 if style==3 else .6):
     v,u,_,_=where(i+1,s*7.18)
     put('Park'+str(r.randrange(4)),v,u,at(v,u,base)+.079,ang+(pi if s<0 else 0),1,t*s)
    if style!=3:
     for j in range(r.randrange(3)):
      v,u,_,_=where(i+j+1,s*R(8.77,9.59))
      put('Walk'+str(r.randrange(6)),v,u,at(v,u,base)+.21,ang+r.choice([0,pi]),R(.91,1.06))
    else:place('Bush',i,s*10,R(.7,1.22),y+.08)
   if (i-a)%(15 if style==2 else 9)==0:
    v,u,_,_=where(i,s*8.98)
    put('Palm' if style==0 else 'Oak' if style!=3 else 'Fir',v,u,y+.08,None,R(.73,1.36) if style==0 else R(.51,.76))
   if (i-a)%14==0 and style in [0,3]:
    v,u,_,_=where(i,s*8.77)
    o=V(v,at(v,u,base)+.14,u)
    put('Utility',v,u,o[1],ang)
    if last is not None:
     m=model('Wire'+str(i)+('L' if s<0 else 'R'))
     for k in range(4):
      d=[-1.22,-.6,.6,1.22][k]
      for j in range(10):
       def sag(t):return (last-o)*t+up*(8.96-4*t*(1-t)*(1.2+.22*k))+rotate(-ang)*d
       m.tube(sag(j/10),sag((j+1)/10),.021,'211c1a',count=4,cap=False)
     put(list(models)[-1],v,u,o[1],0)
    last=o
   if style==2 and i==10964 and s<0:place('Church',10988,-12.68,1.04)
exec(open('graphics_upgrade/evergreen.py').read())
with (out/'detail.bin').open('wb') as f:
 for name,m in models.items():m.write(f,name)
with (out/'coast.bin').open('wb') as f:
 for n,arr in B.items():
  f.write(n.encode().ljust(16,b' '));f.write(struct.pack('<I',len(arr)));np.array(arr,'<f4').tofile(f)
print('scene instances',sum(map(len,B.values())))
