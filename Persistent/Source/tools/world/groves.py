"""Deterministic near and far plant inventory. All shapes in the file are references
to the separately modeled Blender exports. Transforms are pre-packed in MultiMesh
row-major order in tiles so scene traversal never touches individual grass blades."""
from landmarks_lib import *
from palette_map import regions,coast,river_x
from scipy.ndimage import gaussian_filter
from collections import defaultdict
rng=np.random.default_rng(29176)
uniform=rng.uniform
blend=['Maple','Lombardy','Almond','Spruce','Frostpine','DatePalm','Saguaro','Brush','Tumble','Granite','Sandstone','Snowrock','Butte','Meadow','Stubble','Foxtail','Wildflower','Rush','Agave','Shelf','Hoodoo','Spine']
# Name, tile edge, near range, far range, collision radius and height.
lifetime=[
 (176,196,763,.298,3.3),(176,192,684,.318,3.4),(176,192,684,.24,3.1),
 (176,181,911,.252,3.2),(176,181,868,.251,3.6),(176,209,856,.236,3.3),(176,154,526,.246,3.6),
 (112,104,277,0,0),(112,92,221,0,0),(148,157,526,1.34,1.57),(148,176,614,1.34,1.1),
 (148,177,587,1.34,1.92),(236,410,1390,3.27,6.89),
 (64,59,0,0,0),(64,57,0,0,0),(69,104,0,0,0),(64,73,0,0,0),(78,105,0,0,0),(88,134,0,0,0), (236,480,1420,7.9,6.21),(236,528,1440,4.68,11.45),(236,462,1320,4.09,6.03)]
zones=exclude_points()
soil=np.hypot(*np.gradient(heightfield,2.5))
records=defaultdict(list)
def noise(x,z,p,q=0.):
    return .43*np.sin(x*p+q+.84*np.cos(z*p*1.74))+.321*np.sin(.74*p*x+1.63*p*z+q*4.5)+.31*np.sin(z*p*.737+x*p*.31+6.*q)+.199*np.cos(z*p*2.216-x*p*2.173)
def allow(pts,clear=1):
    good=np.ones(len(pts),dtype=bool)
    if len(zones):
        kdt=cKDTree(pts)
        idx=kdt.query_ball_point(zones[:,:2],zones[:,2]+clear)
        for ids in idx:good[ids]=False
    return good
def emit(id,x,z,w=1.,h=None,ang=None,dy=0.,clear=0.,shade=1):
    x=np.atleast_1d(x)
    z=np.atleast_1d(z)
    n=len(x)
    if n<1:return
    points=np.column_stack([x,z])
    y=at(x,z)
    w=np.broadcast_to(w,(n,))
    h=(w*uniform(.759,1.216,n)) if h is None else np.broadcast_to(h,(n,))
    slope=map_coordinates(soil,[(z+2000)/2.5,(x+2000)/2.5],order=1,mode='nearest')
    # Trees can grow from a hillside. Tall strata are instead set into a slope.
    max_slope=.61 if id<7 else (1.481 if id<13 or id>=19 else .449)
    good=(y>.5)&(np.abs(x)<1994)&(np.abs(z)<1994)&(slope<max_slope)
    good&=clearance(points)>np.maximum(clear,float(lifetime[id][3])*w+1.34 if id<=12 or id>=19 else .82)
    good&=allow(points,1.2 if id<13 or id>=19 else .24)
    if id<7:good&=y<309.
    if not good.any():return
    if ang is None:ang=uniform(0,math.tau,n)
    ang=np.broadcast_to(ang,(n,))
    brightness=uniform(.712,1.068,n)*shade
    variation=uniform(.784,1.167,n)
    col=np.column_stack([brightness*variation,brightness,brightness*(1.93-variation),uniform(0,1,n)])
    if id<7:
        col[:,0]=np.clip(col[:,0]*1.043,0,1.05)
        col[:,1]*=.917
    if id>=13:col[:,0]*=1.066
    rec=np.column_stack([x,y+dy,z,w,h,ang,col])
    records[id].append(rec[good])
def forest():
    # Jittered cells avoid both clumped trunks and uniform avenues out in the wild.
    side=6.4
    x,z=np.meshgrid(np.arange(-1994,2000,side),np.arange(-1994,2000,side))
    x=x.ravel()+uniform(-2.66,2.66,x.size)
    z=z.ravel()+uniform(-2.68,2.68,z.size)
    a,d,c=regions(x,z)
    y=at(x,z)
    broad=noise(x,z,.0145,.13)+.49*noise(x,z,.058,.865)
    mask=rng.random(x.size)
    probs=np.where(d>.412,.0142,np.where(a>.398,.364,.099))
    probs*=np.clip(.224+1.56*broad,.079,2.07)
    probs*=np.where(y>242,.317,1.)
    probs*=np.where(c>.5,.464,1.)
    species=np.where(d>.412,6,np.where(a>.391,np.where(y>192+noise(x,z,.041)*19,4,3),np.where(c>.431,5,0)))
    choice=rng.random(x.size)
    species[(species==0)&(choice<.23)]=1
    species[(species==0)&(choice>.938)]=2
    species[(species==0)&(z<4)&(choice>.67)]=3
    for id in range(7):
        ok=(mask<probs)&(species==id)
        emit(id,x[ok],z[ok],uniform(.692,1.59,ok.sum()),clear=3.5)
    # Windbreaks, clumps by the river and paired avenues along selected straights.
    runs=[(1,1430,2370,0,1,16.,19.),(1,2451,3093,0,0,18.,23.),(3,167,842,0,2,9.,13.),(3,1490,2620,0,0,12.,16.),(4,1196,2140,1,1,12.,17.),(0,14553,16547,0,5,13.,15.),(0,17033,19251,0,5,16.,19.),(9,699,2420,0,5,13.,15.),(1,4486,5174,0,5,13.,19.),(0,5531,9605,0,3,12.,16.)]
    for i,start,stop,one,id,dist,step in runs:
        for sign in ([-1] if one else [-1,1]):
            marks=np.arange(start+uniform(0,step*.7),stop,step)
            rr=np.array([place(i,s,sign*(dist+uniform(-1.11,3.91))) for s in marks])
            g=rng.random(len(rr))>.136
            if i==1 and start==1430 and sign==1:g&=~((marks>1770)&(marks<2188))
            if id==3:
                high=rr[:,1]>177.
                emit(4,rr[high&g,0],rr[high&g,2],uniform(.84,1.58,(g&high).sum()),clear=3.11)
                g&=~high
            emit(id,rr[g,0],rr[g,2],uniform(.722,1.235,g.sum()),clear=3.26)
    for sign in [-1,1]:
        z=uniform(-859,1975,827)
        x=river_x(z)+sign*uniform(18,74,len(z))
        emit(0,x,z,uniform(.56,1.29,len(x)),clear=3.48)
def stone():
    # Wind-weathered outcrops and mesas keep clear of road and jump corridors.
    x=uniform(-1980,-394,422)
    z=uniform(467,1970,len(x))
    v=noise(x,z,.023,.72)
    ok=v>.197
    subset=rng.random(len(x))
    for id,lo,hi,w in [(12,.0,.09,2.69),(19,.09,.46,3.076),(20,.46,.61,2.715),(21,.61,.99,2.894)]:
        choose=ok&(subset>=lo)&(subset<hi)
        emit(id,x[choose],z[choose],uniform(.889,w,choose.sum()),clear=47. if id==19 else 32.)
    for i,s,off,id,w in [(5,1492,71.,19,2.58),(5,1567,94.,20,2.131),(5,1532,103.,21,2.39),(0,2137,-91.,20,2.046)]:
        a=place(i,s,off)
        emit(id,a[0],a[2],w,clear=31.)
    for start,end,n in [(-1988,1988,38100)]:
        x=uniform(start,end,n);z=uniform(start,end,n);y=at(x,z)
        a,d,c=regions(x,z)
        slope=map_coordinates(soil,[(z+2000)/2.5,(x+2000)/2.5],order=1,mode='nearest')
        hit=(slope>.208)|(rng.random(n)<d*.23+.025+c*.092)
        species=np.where(d>.44,10,np.where(y>184,11,9))
        for id in [9,10,11]:
            ok=hit&(species==id)
            w=uniform(.375,1.144,n)*(1.+slope*2.24)
            emit(id,x[ok],z[ok],np.clip(w[ok],.33,4.251),clear=3.897,dy=-.142*np.clip(w[ok],.33,4.251))
def field():
    n=144000
    x=uniform(-1996,1996,n);z=uniform(-1996,1996,n)
    a,d,c=regions(x,z)
    y=at(x,z)
    weight=rng.random(n)
    fill=noise(x,z,.048,.875)
    id=np.where(d>.36,8,7)
    id[(weight<.44)&(d>.6)]=18
    for k in [7,8,18]:
        ok=(id==k)&(y<202.)&(fill>.386)
        emit(k,x[ok],z[ok],uniform(.443,1.584,ok.sum()),clear=2.66)
    # Random verges follow each 4 metre spline sample, making fine vegetation
    # concentrate where it is actually legible from a fast vehicle.
    for sign in [-1.,1.]:
        for layer in range(3):
            offset=sign*(road[:,6]+uniform(1.435+2*layer,3.+layer*6.,len(road)))
            x=road[:,0]-road[:,4]*offset
            z=road[:,2]+road[:,3]*offset
            a,d,c=regions(x,z)
            y=at(x,z)
            t=rng.random(len(x))
            ok=(road[:,9]==0)&(road[:,8]>13.)&(y<198.)&(rng.random(len(x))<.937-layer*.146)
            for id in [13,14,16,7,8,18]:
                species=np.where(d>.42,np.where(t<.751,14,np.where(t>.914,18,8)),np.where(t<.701,13,np.where(t<.854,16,7)))
                if layer==0:species=np.where(species==7,13,np.where(species==8,14,species))
                f=ok&(species==id)
                emit(id,x[f],z[f],uniform(.511,1.171,f.sum())*(1.25 if id==13 else .859),clear=1.01)
    for sign in [-1.,1.]:
        z=uniform(-980,1974,1905)
        x=river_x(z)+sign*uniform(9,47,len(z))
        y=at(x,z);good=(y>.38)&(y<3.5)
        emit(17,x[good],z[good],uniform(.711,1.267,good.sum()))
    # Planted rows near the farm roads.
    for i,s,side in [(1,1693,-1),(1,2470,1),(3,641,-1),(3,1501,1),(3,2173,-1),(4,1842,1),(14,868,-1),(12,248,1),(0,20140,-1),(13,901,-1)]:
        p,f,r,ang=frame(i,s,0)
        X,Z=np.meshgrid(np.arange(0,103,3.025),np.arange(18,66,1.62))
        pos=p+X.ravel()[:,None]*f+Z.ravel()[:,None]*r*side
        emit(15,pos[:,0],pos[:,1],uniform(.864,1.054,len(pos)),h=uniform(.888,1.176,len(pos)),ang=ang+.5*math.pi,clear=5.)
def write():
    header=[]
    payload=bytearray()
    total=0
    for k in sorted(records):
        a=np.concatenate(records[k])
        # Quantised cell ordering makes the quality-specific subset reproducible.
        edge,near,far,rad,h=lifetime[k]
        cell=np.floor((a[:,[0,2]]+2000)/edge).astype(int)
        hashes=cell[:,0]+cell[:,1]*128
        order=np.argsort(hashes,kind='stable')
        hashes=hashes[order];a=a[order]
        starts=np.r_[0,np.flatnonzero(hashes[1:]!=hashes[:-1])+1,len(a)]
        for l,r in zip(starts[:-1],starts[1:]):
            data=a[l:r]
            n=len(data)
            i=hashes[l]
            bx=float((i%128+.5)*edge-2000);bz=float((i//128+.5)*edge-2000)
            x,y,z,w,h0,ang,red,green,blue,seed=data.T
            f=np.zeros((n,16),dtype='<f4')
            cs=np.cos(ang)*w;sn=np.sin(ang)*w
            f[:,0]=cs;f[:,2]=sn;f[:,3]=x-bx
            f[:,5]=h0;f[:,7]=y
            f[:,8]=-sn;f[:,10]=cs;f[:,11]=z-bz
            f[:,12:]=data[:,6:]
            header.append([int(k),round(bx,3),round(bz,3),int(n),len(payload)])
            payload.extend(f[:,:12].tobytes())
        total+=len(a)
        print('%-13s'%blend[k],len(a),'instances',len(starts)-1,'groups')
    info={'seed':29176,'catalog':[[key,*lifetime[i]] for i,key in enumerate(blend)],'total':total,'clusters':header}
    (D/'groves.json').write_text(json.dumps(info,separators=(',',':')))
    (D/'groves.lfb').write_bytes(payload)
    print('All',total,len(header),len(payload),'bytes')
if __name__=='__main__':
    forest()
    stone()
    field()
    write()

