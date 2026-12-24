from geometry import *
import json,cv2 as cv
orig=Path('graphics_upgrade/original')
routes=json.loads((data/'routes.json').read_text(encoding='utf8'))
h=np.fromfile(orig/'elevation.bin','f').reshape(2049,2049)
base=h.copy()
roads=[np.array(t['nodes']) for t in routes]
towns=[(0,108,187,1),(0,650,707,3),(0,3096,3161,2),(0,3216,3259,2),(0,4081,4198,0),(2,211,255,1)]
cv.setNumThreads(3)
random.seed(9090)
R=random.uniform
pick=random.choice
def sm(t):
    t=np.clip(t,0,1)
    return t*t*(3-2*t)
def side(r,i,d=0):
    x,y,z,dx,dz,b,flag,cross=roads[r][i]
    return np.array([x-dz*d,y+b*d,z+dx*d]),atan2(-dx,-dz)
def ground(x,z):
    a,b=np.clip([1024+x*.5,1024+z*.5],0,2047.999)
    i,j=int(a),int(b)
    return (h[j,i]*(1-a+i)+h[j,i+1]*(a-i))*(1-b+j)+(h[j+1,i]*(1-a+i)+h[j+1,i+1]*(a-i))*(b-j)
def index_at(x,z):return min(2048,max(0,round(1024+z/2))),min(2048,max(0,round(1024+x/2)))
def corridor(road,a,b,dmax,coast=False):
    arr=roads[road][a:b+1]
    x,y,z,dx,dz,bank,flag,cross=arr.T
    z0,x0=index_at(min(x)-dmax,min(z)-dmax);z1,x1=index_at(max(x)+dmax,max(z)+dmax)
    rect=np.s_[z0:z1+1,x0:x1+1]
    Z,X=np.mgrid[z0:z1+1,x0:x1+1]*2-2048
    # Closest sampled centreline, then project to the tangent for the shoulders.
    mask=np.full(X.shape,255,'uint8')
    px=np.int32(np.rint(x*.5+1024-x0));pz=np.int32(np.rint(z*.5+1024-z0))
    mask[pz,px]=0
    dist,label=cv.distanceTransformWithLabels(mask,cv.DIST_L2,5,labelType=cv.DIST_LABEL_PIXEL)
    indices=np.zeros(len(arr)+1,dtype='i')
    indices[label[pz,px]]=np.arange(len(arr))
    k=indices[label]
    along=(X-x[k])*dx[k]+(Z-z[k])*dz[k]
    offset=(Z-z[k])*dx[k]-(X-x[k])*dz[k]
    level=y[k]+bank[k]*offset+along*np.gradient(y)[k]/4.
    t=k+along/4.
    old=h[rect]
    d=np.abs(offset)
    if coast:
        q=sm((t-1)/22)*sm((len(arr)-2-t)/21)
        jut=2.5*np.sin(Z/9)+4*np.cos(Z/22)+9*np.sin(Z/51)
        escarp=sm((d-8.8)/25)*(.64+.17*np.sin(Z/14+X/22)+.38*np.sin(Z/62))
        cliff=level-.17+escarp*(37+34*sm((d-29)/43))+sm((d-10)/11)*(1.7*np.sin(X/3+Z/5)+2.5*np.cos(X/8-Z/5))
        sea=level-.14-sm((d-7.7)/(22+jut))*(level+6)
        amp=q*sm((d-7.8)/2.7)*sm(((dmax-4)-d)/(48 if coast else 18))
        # Steep wooded west slope and an open east face down to sea level.
        amp=np.where(offset>0,amp*sm((142-d)/64),amp)
        old[:]=old*(1-amp)+np.where(offset<0,sea,cliff)*amp
    else:
        blend=sm((t+1)/4)*sm((len(arr)+1-t)/4)*sm((d-8.1)/2.4)*sm((dmax-d)/14)
        old[:]=old*(1-blend)+(level-.204)*blend
corridor(0,3280,3461,635,True)
for r,a,b,style in towns:corridor(r,a-3,b+3,39)
# Keep the entire height field under every original carriageway and its shoulder.
protected=np.zeros_like(h,dtype='uint8')
for ri,arr in enumerate(roads):
    if ri in (0,2):continue  # corridor() leaves these road centres unchanged
    pts=np.int32(np.rint(arr[:,[0,2]]*.5+1024))
    cv.polylines(protected,[pts],False,255,int(ceil(routes[ri]['width']+1.6)))
blend=sm(cv.distanceTransform(255-protected,cv.DIST_L2,3)/2)
h[:]=base+(h-base)*blend
h.astype('f').tofile(data/'elevation.bin')
dist=cv.distanceTransform(np.uint8(h<.24),cv.DIST_L2,5)
cv.imwrite(str(out/'shore.png'),np.uint8(255*(1-sm(dist/15.))))
print('terrain',h.min(),h.max())
props={}
def add(tag,p,a=0,k=1):
    x,y,z=p
    cell=f'{int((x+2048)//256)},{int((z+2048)//256)}'
    props.setdefault(cell,{}).setdefault(tag,[]).extend([round(float(e),4) for e in [x,y,z,a,k]])
def place(tag,r,i,d,angle=0,k=1,dy=0,floor=False):
    p,a=side(r,i,d)
    if floor:p[1]=ground(p[0],p[2])
    p[1]+=dy
    add(tag,p,a+angle,k)
def town(x,z):
    for ri,a,b,s in towns:
        t=roads[ri][a:b+1:3]
        if np.min((x-t[:,0])**2+(z-t[:,2])**2)<30**2:return True
    return False
def coastal(x,z):return 1130<x and -1710<z<-1010
existing=json.loads((orig/'props.json').read_text())
for chunk,ts in existing.items():
    for tag,flat in ts.items():
        for x,y,z,ang,k in zip(*[iter(flat)]*5):
            j,i=index_at(x,z)
            new=tag
            in_coast=coastal(x,z)
            if tag=='Rail' and z<-1450 and 486<x<1250 and town(x,z):continue
            if tag=='Palm' and z<-690 and not in_coast:new='Pine'
            if tag=='Cactus' and -1220<x<-791 and 250<z<801:new='Pine'
            if in_coast and tag in ['Palm','Meadow','Post','Rock','Scrub','Rail']:continue
            if tag in ['House','Hotel','Villa','Meadow','Post','Wheat','Ash','Blossom','Pine','Poplar','Rock','Scrub','Cactus','Fir','Palm','Lamp','Mesa','Pole','Fence']:
                if (abs(x)<128 and 800<z<1280 or x<-760 and 250<z<833 or x>500 and z<-1020 or x>1190 and z>930 or abs(x-roads[2][233,0])<200 and abs(z-roads[2][233,2])<200) and town(x,z):continue
            if tag in ['House','Villa','Hotel']:new='Villa'
            if tag not in ['Post','Rail','Pole','Lamp','Arch','Pier','Portal','Sign','Gate','Arrow','Balloon']:
                y+=h[j,i]-base[j,i]
                if y<.15 and h[j,i]<0:continue
            add(new,[x,y,z],ang,k)
# Small clumps remain non-solid, like the existing ground cover.
for ri,arr in enumerate(roads):
    w=routes[ri]['width']
    for i,(x,y,z,dx,dz,bank,flag,cross) in enumerate(arr):
        if flag or cross>.06 or any(ri==r and a-1<=i<=b+1 for r,a,b,_ in towns):continue
        coast=ri==0 and 3288<=i<=3452
        arid=x<-648 and z>-244
        for s in (-1,1):
            if coast and s==-1:place('Rail',ri,i,-w-.16)
            for q in range(9 if coast else 4):
                k=R(.38,1.46) if not arid else R(.24,.62)
                d=w+R(.39,2.18)
                place('Tuft' if random.random()>.34 else 'Dry',ri,i,s*d,R(-pi,pi),k,dy=.116,floor=True)
            count=(10 if s>0 else 4) if coast else (1 if R(0,1)<.68 else 0)
            for q in range(count):
                d=w+R(1.34,22 if coast and s>0 else (7.5 if coast else 5.2))
                k=R(.55,1.66)*min((d-w)*.48,1.55)
                if coast and s<0:k*=.68
                place(pick(['Brush','Brush','Gorse','Scrub']),ri,i,s*d,R(-pi,pi),k*(.55 if arid else 1),floor=True)
        if coast:
            for j in range(6):
                d=R(12,86)
                k=R(1.5,min(15,(d-7)*.49))
                place(pick(['Crag','Crag2']),ri,i,d,R(-pi,pi),k,dy=-k*.33,floor=True)
            for j in range(5):
                place(pick(['Brush','Scrub','Gorse']),ri,i,R(15,77),R(-pi,pi),R(2.,5.),floor=True)
            if R(0,1)<.65:place('Crag2',ri,i,-R(19,43),R(-pi,pi),R(2.2,5.),dy=-R(1,4)-y)
    print(ri,len(props))

# Every pavement follows the actual bank and grade rather than a flat plaza.
networks={}
for r,a,b,style in towns:
    road=routes[r]
    w=road['width']
    village=style==2
    curb=w+(1.02 if village else 1.84)
    front=curb+(2.92 if village else 3.78)
    group=Mesh()
    origin=side(r,(a+b)//2)[0]
    def pt(i,d,y=0):
        pos,_=side(r,i,d)
        pos[1]+=y
        return pos-origin
    for s in (-1,1):
        poles=[]
        for i in range(a,b):
            if roads[r][i][6] or roads[r][i][7]>.11:continue
            for u,uy,vv,vy,c,t in [(w+.49,-.038,curb,.006,'756f68',3),(curb,-.39,curb,.137,'847d70',3),(curb,.137,curb+.218,.152,'aaa08f',3),(curb+.218,.147,curb+.637,.145,'946b53' if style==1 else 'a69c88',11),(curb+.637,.14,front+1.6,.145,'a29985' if style!=3 else '68685a',11 if village else 3)]:
                row=[pt(i,s*u,uy),pt(i,s*vv,vy),pt(i+1,s*vv,vy),pt(i+1,s*u,uy)]
                group.face(row if s>0 else row[::-1],c,t)
            for x in [0,.5]:
                q=pt(i,s*(curb+.637),.147)
                d=pt(i+1,s*(curb+.637),.147)
                l=pt(i,s*(front+.17),.159)
                j=pt(i+1,s*(front+.17),.159)
                group.face([q+(d-q)*x,q+(d-q)*(x+.005),l+(j-l)*(x+.005),l+(j-l)*x],'635f52')
            if i%4==2:
                place('Block%d%d'%(style,random.randrange(6)),r,i,s*(front+4.7),-s*pi*.5,k=R(.977,1.017),dy=.046)
                if style!=3 and R(0,1)<.47:place('Local'+str(random.randrange(9)),r,i,s*(curb+R(.94,1.92)),pick([pi,0])+R(-.26,.26),R(.88,1.047),.146)
                if style==3:
                    for j in range(3):place('Gorse',r,i+j-1,s*(curb+R(.3,2.7)),R(-pi,pi),R(.48,.97),.122)
            if i%7==(1 if s>0 else 4) and style!=3:
                place('Lamp',r,i,s*(curb+.41),0,1,.142)
            elif i%5==(2 if s>0 else 1):
                if style in (1,0) or random.random()<.54:
                    place('Palm' if style==0 else ('Ash' if style!=3 else 'Pine'),r,i,s*(curb+.68),R(-2,2),R(1.05,1.5) if style==0 else R(.65,1.02),.116)
                    place('Scrub',r,i,s*(curb+.68),R(-pi,pi),.59,.138)
            elif i%8==5 and style!=3:place(pick(['Terrace','Seat','Bin']),r,i,s*(curb+1.68),-s*pi*.5,.92,.151)
            if style!=3 and i%3==0:
                place('Local'+str(random.randrange(9)),r,i,s*(curb+R(1.33,2.38)),pick([pi,0])+R(-.18,.18),R(.89,1.07),.148)
            if i%3==(1 if s>0 else 2) and R(0,1)<(.46 if style==3 else .72):
                place('Park'+str(random.randrange(6)),r,i,s*(curb-1.153),pi if s<0 else 0,R(.91,1.003),.008)
            if style in [0,3] and i%8==0:
                place('Pole',r,i,s*(curb+.45),0,1,.14)
                poles.append(i)
        def cable(p,q,depth):
            mid=None
            for u in np.linspace(0,1,13):
                k=p+(q-p)*u-v((0,sin(u*pi)*depth,0))
                if mid is not None:group.tube(mid,k,.017,'201e1c',0,3,cap=False)
                mid=k
        for i,j in zip(poles,poles[1:]):
            for x,y in [(-1.3,9.71),(.72,9.71),(1.32,7.99),(-.74,7.99)]:
                cable(pt(i,s*(curb+.45)+x,y),pt(j,s*(curb+.45)+x,y),R(.68,1.65))
            if s==1 and i%16==0:cable(pt(i,curb+.45,8.34),pt(i,-curb-.45,8.34),.75)
    if village:place('Steeple',r,b-1,-21,pi*.5,.96)
    key='Paving'+str(a)
    networks[key]=group
    add(key,origin)
bundle('pavement',networks)
(data/'props.json').write_text(json.dumps(props,separators=(',',':')))
print(sum(len(flat)//5 for ts in props.values() for flat in ts.values()))

import ambient
