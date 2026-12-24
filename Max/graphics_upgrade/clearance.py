from pathlib import Path
import numpy as np,json
base=Path('Source/data')
a=np.fromfile('graphics_upgrade/original/elevation.bin','f').reshape(2049,2049)
b=np.fromfile(base/'elevation.bin','f').reshape(2049,2049)
rs=json.loads((base/'routes.json').read_text('utf8'))
obs=[]
props=json.loads((base/'props.json').read_text('utf8'))
for d in props.values():
    for name,l in d.items():
        if name.startswith(('Block','Park','Steeple')) or name in ('Palm','Lamp','Ash','Pole','Pine'):
            for x,y,z,yaw,k in zip(*[iter(l)]*5):
                if not name.startswith(('Block','Park','Steeple')):continue
                obs.append((name,x,z,yaw,k))
n=0
for r,road in enumerate(rs):
    path=np.array(road['nodes'])
    x,y,z,dx,dz,bank,flag,junc=path.T
    changes=0
    for d in [0,road['width']*.85,-road['width']*.85]:
        i,j=np.rint((np.stack((z+dx*d,x-dz*d))+2048)/2).astype(int)
        changes+=np.count_nonzero(np.abs(a[i,j]-b[i,j])>.05)
    print(r,'altered samples on the road',changes,'of',len(x)*3)
    for name,xx,zz,yaw,k in obs:
        d=((x-xx)**2+(z-zz)**2)
        if min(d)>30**2:continue
        side,width=(7.43,4.67) if name.startswith('Block') else ((.86,2.08) if name.startswith('Park') else (2.75,2.75))
        px=x-xx;pz=z-zz
        xx1=np.clip(abs(px*np.cos(yaw)-pz*np.sin(yaw))-side*k,0,None)
        zz1=np.clip(abs(pz*np.cos(yaw)+px*np.sin(yaw))-width*k,0,None)
        clearance=(xx1**2+zz1**2)**.5
        if np.min(clearance)<road['width']*.49+1.35:
            print('close',r,name,np.argmin(clearance),np.min(clearance));n+=1
print('close checks',n)
