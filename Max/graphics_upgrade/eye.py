import numpy as np, struct
from pathlib import Path
p=open('Source/data/coupe.bin','rb')
def n():return int.from_bytes(p.read(4),'little')
eye=np.array([-.41342,1.1016,-.407])
hits=[]
for _ in range(n()):
 name=p.read(n()).decode()
 count=n();length=n()
 a=np.frombuffer(p.read(count*12),'f').reshape(-1,3)
 p.read(count*44)
 ix=np.frombuffer(p.read(length*4),'i').reshape(-1,3)
 for delta in [0,.15,.45,-.18]:
  b=a[ix]-eye
  b[:,:,1]+=delta*b[:,:,2]
  c=b[:,:,:2]
  cross=c[:,:,0]*np.roll(c[:,:,1],1,axis=1)-np.roll(c[:,:,0],1,axis=1)*c[:,:,1]
  hit=b[((cross.min(axis=1)>=0)|(cross.max(axis=1)<=0))&(b[:,:,2].max(axis=1)<0)]
  if len(hit):hits.append((name,delta,round(float(hit[:,:,2].max()),3)))
print(hits)
