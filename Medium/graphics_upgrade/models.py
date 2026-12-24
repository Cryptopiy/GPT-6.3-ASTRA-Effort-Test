import struct,json,numpy as np,random as R, math
from math import sin,cos,pi,sqrt
from pathlib import Path
R.seed(863)
rand=R.uniform
folder=Path('Source/assets/imported')
def init(src=None):
 global d,buf
 if src:
  f=open(src,'rb');f.seek(12)
  n,_=struct.unpack('<II',f.read(8));d=json.loads(f.read(n));f.read(8);buf=bytearray(f.read())
 else:
  d=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='Part')],materials=[],meshes=[{}],accessors=[],bufferViews=[],buffers=[{}]);buf=bytearray()
def save(name):
 d['buffers'][0]['byteLength']=len(buf)
 data=json.dumps(d,separators=(',',':')).encode()
 data+=b' '*(-len(data)%4)
 (folder/(name+'.glb')).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(buf)+len(data),len(data),b'JSON')+data+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
def acc(a,t):
 a=np.array(a,dtype='I' if t=='SCALAR' else 'f')
 b=a.tobytes()
 d['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(b)));buf.extend(b)
 h=dict(bufferView=len(d['bufferViews'])-1,componentType=5125 if t=='SCALAR' else 5126,count=len(a),type=t)
 if t=='VEC3':h.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
 d['accessors'].append(h)
 return len(d['accessors'])-1
geo={}
def commit(name='Part'):
 prim=[]
 for m,(v,c,ix) in geo.items():
  mat=next((i for i,k in enumerate(d['materials']) if k.get('name')==m),None)
  if mat is None:
   mat=len(d['materials']);d['materials'].append(dict(name=m,doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=.0,roughnessFactor=.84)))
  a=np.array(v);ix=np.array(ix);p,q,r=a[ix].transpose(1,0,2);norm=np.cross(q-p,r-p)
  normals=np.zeros_like(a,dtype=float)
  for j in range(3):np.add.at(normals,ix[:,j],norm)
  normals/=np.maximum(1e-10,np.linalg.norm(normals,axis=1)[:,None])
  prim.append(dict(attributes=dict(POSITION=acc(v,'VEC3'),NORMAL=acc(normals,'VEC3'),COLOR_0=acc(c,'VEC3')),indices=acc(ix.flatten(),'SCALAR'),material=mat))
  if m=='Leaf':prim[-1]['attributes']['TEXCOORD_0']=acc([[0,0],[1,0],[0,1],[1,1]]*(len(v)//4),'VEC2')
 idx=next(k['mesh'] for k in d['nodes'] if k['name']==name)
 d['meshes'][idx]=dict(name=name,primitives=prim)
 geo.clear()
def strip(rows,m='White',color='ffffff',flip=False):
 v,c,ix=geo.setdefault(m,([],[],[]))
 n=len(rows[0]);o=len(v)
 for i,row in enumerate(rows):
  for j,pt in enumerate(row):
   v.append(pt)
   col=color if isinstance(color,str) else color[i]
   c.append([(k/255)**2.2 for k in bytes.fromhex(col)])
   if i*j:
    b=o+i*n+j
    for tri in [[b-n-1,b-n,b],[b-n-1,b,b-1]]:ix.append(tri[::-1] if flip else tri)
def box(x,y,z,w,h,l,col='ffffff',m='White'):
 for i in range(3):
  for s in [-1,1]:
   def pt(u,v):
    a=[0,0,0];a[i]=s;a[(i+1)%3]=u*s;a[(i+2)%3]=v
    return [x+a[0]*w/2,y+a[1]*h/2,z+a[2]*l/2]
   strip([[pt(u,v) for u in [-1,1]] for v in [-1,1]],m,col)
def ring(x,y,z,w,h,r):
 return [(x+sx*(w-r)+cos(a*pi/2)*r,y+sy*(h-r)+sin(a*pi/2)*r,z) for i,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]) for a in [i+k/6 for k in range(7)]]+[(x+w,y+h-r,z)]
def panel(x,y,z,w,h,r,m,dep=.018):
 a=ring(x,y,z,w,h,r)
 strip([ring(x,y,z-dep,w,h,r),a],m)
 strip([a,[(x,y,z)]*len(a)],m)
init('graphics_upgrade/Corsa.glb')
rows=[]
for z in sorted(set(list(np.arange(-2.2,2.21,.04))+[-2.34,-2.33,-2.3,-2.26,2.26,2.29,2.31,2.32])):
 dz=max(0,abs(z)-2.15)
 width=1.012+.041*math.exp(-((abs(z)-1.4)/.56)**2)-4.72*dz*dz
 arch=max(0,.416**2-(abs(z)-1.418)**2)
 base=.215 if arch==0 else .345+sqrt(arch)
 top=.93+.044*math.tanh(z)+.025*math.cos(z*4)-dz*.24
 half=[(width-.115,base),(width-.045,base+.008),(width-.022,base+.035),(width,.746),(width-.009,top-.058),(width-.043,top-.012),(width-.12,top+.011),(.72,top),(.62,top-.034),(.55,top-.018),(.0,top+.001)]
 rows.append([(x,y,z) for x,y in half]+[(-x,y,z) for x,y in half[-2::-1]])
strip(rows,'Paint')
# close ends
panel(0,.572,2.324,.906,.355,.133,'Paint',.12)
box(0,.55,-2.28,1.74,.575,.13,m='Paint')
box(0,.23,0,1.72,.15,4.52,m='Dark')
panel(0,.742,2.349,.901,.151,.078,'Dark',.13)
panel(0,.742,2.354,.868,.127,.067,'Rubber')
panel(0,.246,2.337,.871,.105,.07,'Dark',.15)
panel(0,.385,2.347,.227,.091,.028,'Dark')
panel(0,.388,2.351,.195,.068,.011,'Rim')
for i in [-1,1]:
 panel(.517*i,.737,2.366,.318,.092,.043,'Dark')
 panel(.543*i,.351,2.35,.143,.014,.011,'Dark')
 for j in [.55,.69]:
  panel(j*i,.233,2.397,.062,.059,.059,'Rim',.14)
  panel(j*i,.233,2.4,.052,.05,.05,'Rubber')
 box(.995*i,.809,.35,.024,.029,.21,m='Rim')
 box(.899*i,.825,.015,.04,.05,2.12,m='Dark')
for i in range(-2,3):box(i*.042,.745,2.374,.022,.014,.01,m='Rim')
for j,n in enumerate([119,124,62,0,91,111,63,102]):
 for i in range(7):
  if n&(1<<i):
   x,y=[(0,1),(1,.5),(1,-.5),(0,-1),(-1,-.5),(-1,.5),(0,0)][i]
   box((j-3.5)*.041+x*.013,.389+y*.033,2.356,.026 if x==0 else .005,.005 if x==0 else .032,.006,m='Dark')
box(0,.322,-2.349,1.48,.145,.041,m='Dark')
for i in [-1,1]:
 box(.714*i,.309,-2.374,.21,.035,.01,m='Rim')
 box(.965*i,.41,-1.99,.034,.105,.25,m='Dark')
 box(.995*i,.76,-.382,.022,.035,.79,m='Dark')
for i in range(-5,6):box(i*.098,.332,-2.373,.017,.127,.013,m='Rim')
box(0,.605,-2.354,1.736,.264,.04,m='Dark')
for i in range(5):box(0,.53+i*.04,-2.376,1.03,.011,.01,m='Rim')
commit('Body')
for i in [-1,1]:
 x=.517*i
 strip([ring(x,.737,2.379,.305,.078,.04),ring(x,.737,2.38,.278,.047,.021)],'Tail')
 box(x,.737,2.381,.521,.012,.006,m='Tail')
 box(x,.737,2.386,.014,.16,.01,m='Dark')
 box(x,.352,2.359,.29,.021,.01,m='Tail')
commit('Lights_Rear')
for i in [-1,1]:box(i*.676,.635,-2.38,.36,.065,.016,m='Lamp')
commit('Lights_Front')
# greenhouse
roof=[]
for z,y,w in [(-1.32,.9,.863),(-1.18,1.,.844),(-.59,1.337,.719),(-.49,1.368,.709),(-.35,1.389,.711),(.28,1.393,.713),(.57,1.365,.734),(.68,1.333,.745),(1.4,1.016,.86),(1.57,.936,.887)]:
 roof.append([(w*t,y-.062*t*t,z) for t in np.linspace(-1,1,25)])
for i in range(len(roof)-1):
 strip(roof[i:i+2],'Glass' if i in (0,1,7,8) else 'Paint',flip=True)
 for k in (0,22):strip([[ (x,y+.006,z) for x,y,z in row[k:k+3]] for row in roof[i:i+2]],'Paint',flip=True)
for k,s in [(0,-1),(24,1)]:
 for i in range(1,9):
  a,b=[row[k] for row in roof[i:i+2]]
  strip([[(s*.91,.866,z),(x,y,z)] for x,y,z in (a,b)],'Paint' if i>=7 else 'Glass',flip=s<0)
 box(.827*s,1.074,.34,.036,.426,.074,m='Dark')
commit('Roof')
box(0,.005,.16,1.76,.059,.202,m='Dark')
commit('Break_Wing')
box(0,-.19,.022,1.65,.054,.03,m='Dark')
commit('Break_Rear')
save('Corsa')

