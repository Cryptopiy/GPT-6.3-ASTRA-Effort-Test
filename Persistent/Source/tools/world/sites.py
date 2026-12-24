"""Grade the village streets, viewpoints and small lots on the same 2.5 m physics
heightfield as the road. Reserve space for buildings before placing vegetation."""
from landmarks_lib import *
from palette_map import smooth
import collections
from math import pi,cos,sin
rng=np.random.default_rng(621789)
flat=ROOT/'backups'/'base-relief.lfb'
if not flat.exists():raise RuntimeError('Run tools/world/landscape.py once before this pass.')
heightfield[:]=np.fromfile(flat,dtype='<f4').reshape(heightfield.shape)
raw=heightfield.copy()
ground=np.zeros_like(raw,dtype=np.uint8)
coverage=np.zeros((*raw.shape,3),dtype=np.float32)
objects=[];zones=[];taken=[];pads=[];birds=[];approaches=[];decks=[]
HOMES=['LinenHouse','Bakery','Cottage','Chalet','Seahouse','CoralHouse']
VEHICLES=['Mino','Courier','Freight','Shuttle','Acre','Utility']
def rr(x):return round(float(x),4)
def axis(t):return np.array([cos(t),-sin(t)]),np.array([sin(t),cos(t)])
def facing(i,s,l):
    o,f,r,t=frame(i,s,l)
    return o,t-pi*.5*np.sign(l)
def where(o,t,x,z):
    a,b=axis(t)
    return o+a*x+b*z
def reserve(p,r):
    zones.append([rr(p[0]),rr(p[1]),rr(r)])
def empty(o,r):
    if len(taken)==0:return True
    arr=np.asarray(taken)
    return not (np.sum((arr[:,:2]-o)**2,axis=1)<(arr[:,2]+r)**2).any()
def add(key,p,t=0,y=None,r=0,sc=1,free=False):
    if y is None:y=closest_flat(p)
    objects.append([key,rr(p[0]),rr(y),rr(p[1]),round(float(t),6),rr(sc)])
    if r>0:
        reserve(p,r)
        if not free:taken.append([*p,r])
def yard(o,t,w,d,y,pave=0,feather=7.,protect=3.3,roots=True):
    radius=math.hypot(w,d)*.5+feather+1.2
    ix,iz=np.rint((o+2000)/2.5).astype(int)
    r=int(math.ceil(radius/2.5))
    select=np.s_[max(0,iz-r):iz+r+1,max(0,ix-r):ix+r+1]
    j,i=np.mgrid[max(0,iz-r):min(1601,iz+r+1),max(0,ix-r):min(1601,ix+r+1)]
    u=i*2.5-2000;v=j*2.5-2000
    proximity=clearance(np.stack([u,v],axis=2))
    x=(u-o[0])*cos(t)-(v-o[1])*sin(t)
    z=(u-o[0])*sin(t)+(v-o[1])*cos(t)
    mask=np.hypot(np.maximum(np.abs(x)-w*.5,0),np.maximum(np.abs(z)-d*.5,0))
    strength=smooth((feather-mask)/feather)*smooth((proximity-protect)/3.58)
    h0=heightfield[select]
    target=y if not callable(y) else y(x,z,h0)
    h0+=strength*(target-h0)
    if pave:
        ground[select][(mask<.43)&(proximity>-.096)]=pave
        layer=coverage[select][...,{255:0,205:1,115:2}[pave]]
        dist=np.maximum(np.abs(x)-w*.5,np.abs(z)-d*.5)
        np.maximum(layer,(1.-smooth((dist+1.68)/3.23))*smooth((proximity+1.7)/1.7),out=layer)
    if roots:
        for a in np.linspace(-w*.38,w*.38,1+int(w/9)):
            for b in np.linspace(-d*.38,d*.38,1+int(d/9)):
                reserve(where(o,t,a,b),min(12.,max(4.12,(w+d)*.112)))
def strip(a,b,w,level1,level2,paving=255,fall=7.,mark=True):
    delta=b-a; length=np.linalg.norm(delta)
    forward=delta/length
    theta=math.atan2(*forward)
    def grade(x,z,h):
        t=np.clip(z/length+.5,0.,1.)
        return level1+t*(level2-level1)
    yard((a+b)*.5,theta,w,length+2,grade,paving,fall,3.35,False)
    if mark:
        for j in np.linspace(0,1,int(length/(w*.55))+2):reserve(a+j*delta,w*.56)
def pullout(i,s,l,w,d,pave=255,dy=0,fall=9):
    side=np.sign(l)
    o,t=facing(i,s,l);a=place(i,s,side*place(i,s)[6])
    y=a[1]-.219+dy
    roadside=np.array([a[0],a[2]])
    yard(o,t,w,d,y,pave,fall)
    for k in [-1,1]:
        pt=place(i,s-side*w*.286*k,side*place(i,s)[6])
        strip(np.array([pt[0],pt[2]]),where(o,t,k*w*.286,d*.5-1.),12.,pt[1]-.14,y,pave,3.2)
    approaches.append([i,s,int(side),w/2+11.])
    pads.append([*map(rr,o),rr(t),rr(y),w,d])
    return o,t,y
def home(model,i,s,dist,turn=0.,slope=1.75):
    o,t=facing(i,s,dist)
    t+=turn
    r=7.34 if model not in ['Campana','Seahouse','CoralHouse'] else 6.37
    if clearance(o)<r+3.91 or not empty(o,r+.11) or max(abs(o))>1975:return False
    y=closest_flat(o)
    if y<4. or max(abs(closest_flat(where(o,t,k,j))-y) for k in [-5.,5.] for j in [-5.,5.])>slope:return False
    add(model,o,t,y,r)
    yard(o,t,r*1.847,r*1.682,y,115,5.)
    if abs(dist)<34.:
        a=place(i,s,np.sign(dist)*(place(i,s)[6]+1.))
        finish=where(o,t,0.,3.9)
        strip(a[[0,2]],finish,3.52,a[1]-.133,y,115,4.77)
    return True
def street(i,lo,hi,sgn,models,l=19.,step=17,noise=3.,slope=2.):
    previous=''
    for s in np.arange(lo,hi,step):
        model=rng.choice([m for m in models if m!=previous] or models)
        if home(str(model),i,s,sgn*(l+rng.uniform(-.883,noise)),rng.uniform(-.093,.093),slope):previous=model
def flock(p,n,h=0.):
    birds.append([rr(p[0]),rr(closest_flat(p)+23.+h),rr(p[1]),n])

def festival():
    i,s=1,1956
    o,t,y=pullout(i,s,43.,99.,54.,255,-.558)
    a,b=axis(t)
    p=lambda x,z:where(o,t,x,z)
    add('Amp',p(-5,-14.),t+.358,y,17.36)
    for x,z,rot in [(22.,18.,.579),(-29.,17.,.097)]:
        add('Monolith',p(x,z),t+rot,y,2.63)
    for x,z in [(37.,-14.),(22.,-14.),(-35.,-13.)]:
        add('Marquee',p(x,z),t,y,6.97)
    for j,(x,z,key) in enumerate([(36.,-14.,'Mino'),(22.,-13.,'Courier'),(-35.,-13.,'Utility'),(37.,2.,'Mino'),(-40.,3.,'Shuttle'),(-32.,4.,'Mino')]):
        add(key,p(x,z),t+3.403+.11*j,y+.088,2.5)
    for k in [-1.,1.]:
        for s in range(1856,2034,13):
            if abs(s-1913)<5:continue
            a,_,_,angle=frame(1,s,k*13.635)
            add('FinRed' if (s//13)%2 else 'FinGold',a,angle+(.5 if k>0 else -.328),None,1.)
    for k in range(7):
        x=p(40.1-k*2.861,18.1)
        add('FinGold' if k%2 else 'FinRed',x,t,y,.724)
    for i,s,x,h,k in [(1,2238,190,96,1.52),(1,2083,-162,77,1.081),(3,1122,262,103,1.43),(0,17959,-116,91,1.13),(0,2892,64,158,1.31)]:
        pt=frame(i,s,x)[0]
        add('Voyager',pt,.2,closest_flat(pt)+h,0,k)
    for s,l in [(2151,-71),(2254,-99),(2355,-61),(2471,-83),(2564,-133),(2173,106),(2269,71),(2362,144),(2451,84),(2266,212)]:
        o,f,r,t=frame(1,s,l)
        if closest_flat(o)<7 or clearance(o)<11.:continue
        y=closest_flat(o)
        yard(o,t,11.,11.,y,115,8.)
        add('AeroTower',o,-.287+rng.uniform(-.175,.115),y,7.93)
    flock(frame(1,2002,92)[0],6,21.)
def keep():
    i,s=0,10249.
    o,t=facing(i,s,-52.)
    y=place(i,s)[1]+3.447
    yard(o,t,46.,42.,y,115,12.)
    entry=place(i,s,-5.1)
    strip(entry[[0,2]],where(o,t,0.,11.),13.,entry[1]-.143,y,115,9.)
    approaches.append([i,s,-1,11.])
    add('Fort',o,t,y,25.23)
    flock(o,6,26.)
    o,t=facing(1,5188.,32.5)
    y=closest_flat(o)+.31
    yard(o,t,19.,23.,y,115)
    add('Sole',o,t+.043,y,14.37)
    home('Cottage',1,5164.,39.,-.16,3.9)
    for j in range(3):
        v,_,_,angle=frame(1,5177+j*13,-24)
        add('DatePalm',v,angle+.9*j,None,1.41,1.3)
    flock(o,9,31.)
    o,t=facing(11,524.,25.)
    y=place(11,524)[1]-.398
    yard(o,t,18,21,y,115,9.)
    add('SnowBarn',o,t,y,11.015)
    approaches.append([11,524,1,19.])
    # Cleared plateau and pull-offs by the pass.
    for i,s,l,dy in [(0,10588,23,-.521),(2,1312,23,-.42),(11,970,23,-.52),(0,19334,-25,-.311)]:
        o,t,y=pullout(i,s,l,35,22,115,dy)
        add('Vista',where(o,t,1.,-6.),t,y+.041,8.168)
        add('Mino',where(o,t,-11.,2.),t-.57,y+.042,2.57)
        add('Utility',where(o,t,11.,2.),t+1.69,y+.042,2.6)
def harbor():
    # Cove with manoeuvring room and a gentle ramp along the cut to the quay.
    xx=np.arange(1601)*2.5-2000
    zz=xx[:,None]
    channel=smooth((108.-np.abs(zz+1256.)+.017*(xx-1772))/53.)*smooth((xx-1722)/24.)
    heightfield[:]+=channel*(-4.2-heightfield)
    o=np.array([1712.,-1256.])
    yard(o,pi*.5,112.,32.,2.03,255,13.)
    for i,s,k in [(0,14846,-1),(0,14927,1)]:
        a=place(i,s,-5.)
        strip(a[[0,2]],o+np.array([-4.,k*30.]),11.,a[1]-.11,2.03,255,11.)
        approaches.append([i,s,-1,14.])
    water=smooth((xx-1723.)/7.1)*smooth((68.-np.abs(zz+1256.))/12.)
    heightfield[:]+=water*(-4.77-heightfield)
    for j in range(-3,4):
        add('Wharf',np.array([1726.,-1256.+16.*j]),.5*pi,2.088)
    for j in [-1.,0.,1.]:
        z=-1256.+j*33.
        for idx in range(2):add('Jetty',np.array([1737.925+19.884*idx,z]),-pi*.5,2.135,0.)
        for side in [-1.,1.]:
            for idx in range(2):
                boat='Marin' if (int(j)+idx+int(side>0))%2==1 else 'Trawler'
                add(boat,np.array([1744.32+14.14*idx,z+side*6.56]),-.5*pi+(.178 if j==0 else -.08),0.)
    for j in [-1.,1.]:
        add('Derrick',o+np.array([10.027,j*16.519]),pi*.5,2.071,4.7)
        add('Cargo',o+np.array([7.123,j*47.377]),.025,2.062,4.91)
        add('Cargo',o+np.array([-2.,j*47.377]),1.569,2.062,4.91)
    add('Freight',o+np.array([-10.,-8.]),.11,2.072,4.29)
    add('Utility',o+np.array([-8.,25.]),.1,2.072,2.82)
    for s in [14687,14740,14794]:
        if s==14740:continue
        home('Seahouse',0,s,-35,.08)
    street(0,14656,15092,1,['Seahouse','CoralHouse','Bakery','Cottage'],20,17)
    street(0,14714,14821,-1,['CoralHouse','Seahouse','Cottage'],21,15)
    street(0,14948,15073,-1,['Bakery','CoralHouse','Seahouse'],21,16)
    street(0,14734,14981,1,['Seahouse','Cottage','LinenHouse'],44,27)
    for k,s in enumerate([14715,14785,14912,15017]):
        p=frame(0,s,35.)[0]
        if empty(p,3.):add('DatePalm',p,k,None,2.18,1.4)
    flock(o,13,14.)
    flock(np.array([1665.,-1332.]),8,26.)
def services():
    for i,s,l in [(0,1918.,-29.7),(9,864.,29.4),(0,17335.,-29.6)]:
        o,t,y=pullout(i,s,l,65.,37.,255,-.134)
        p=lambda x,z:where(o,t,x,z)
        add('PitStop',p(-13.4,-1.5),t,y,14.)
        add('PitTotem',p(5.2,13.94),t-.5*pi*np.sign(l),y,2.27)
        add('Diner',p(17.9,-6.71),t,y,11.)
        for k in [-1,1]:
            add('Parasol',p(17.9+k*5.205,3.735),t,y,2.235)
        for j,model in enumerate(['Utility','Mino','Courier','Mino']):
            v=p(11.818+j*3.298,11.083)
            add(model,v,t+3.14159,y+.028,2.739)
            add('Bay',v,t,y+.026)
        for j in range(3):
            add('Guide',p(-17.174+7.412*j,12.126),t,y+.035)
        for x in [-21.56,-6.79]:add('Planter',p(x,-4.719),t,y+.029,1.14)
        add('Freight',p(-28.137,-4.829),t+pi,y+.053,4.983)
        for k in [-1.,1.]:
            add('FinGold',p(7.19+16.119*(1.+k)*.67,14.719),t,y+.013,1.56)
    for i,s,l in [(4,1524,-23.5),(2,274,25.),(0,18082,24.1),(0,13287,25.)]:
        o,t,y=pullout(i,s,l,36.,25.,255,-.27)
        add('Diner',where(o,t,1.,-5.691),t,y,10.72)
        add('Parasol',where(o,t,6.,4.12),t,y,2.41)
        add('Courier',where(o,t,-12.642,2.79),t+3.121,y+.044,2.86)
        add('Mino',where(o,t,12.632,2.79),t-.278,y+.044,2.68)
def agriculture():
    for i,s,l in [(3,561,36.),(3,731,-39.),(3,1857,-42.),(3,2178,43.),(4,1976,-42.),(12,284,-36.),(1,1534,46.),(14,655,39.),(0,19344,44.),(0,20048,47.),(13,730,41.)]:
        o,t=facing(i,s,l)
        if closest_flat(o)<6 or clearance(o)<25 or not empty(o,21.):continue
        p=lambda x,z:where(o,t,x,z)
        y=closest_flat(o)
        if abs(y-place(i,s)[1])>9:continue
        yard(o,t,47,27,y,205,13.)
        add('Granary',p(-4.,-2.),t,y,10.)
        add('Grain',p(-16.,-4.),t,y,4.4)
        add('Cottage',p(13.,-2.),t-.19,y,8.56)
        add('Acre',p(-14.,7.),t+3.42,y+.035,3.25)
        for j in range(3):add('Harvest',p(4+j*.116,j*1.949+3.),t+.16,y+.042,1.4)
        for k in range(7):
            for j in range(2):
                u=p(31.+9.151*j+rng.uniform(-1.39,1.39),8.-k*8.38+rng.uniform(-1.096,1.96))
                if clearance(u)>8 and closest_flat(u)>3.4 and empty(u,1.47) and abs(closest_flat(u)-y)<3.52:
                    add('Harvest',u,t+rng.uniform(-.286,.338),None,1.47)
        if rng.uniform()<.38:flock(o,5)
def villages():
    home('Campana',3,1212,-29.,0.,3.1)
    for s,l in [(1080,22.),(1142,26.),(1238,22.),(1321,-27.)]:home('Bakery',3,s,l,0.,2.4)
    for sg in [-1,1]:
        street(3,942,1460,sg,HOMES[:3],19.,17,2.71)
        street(3,1081,1361,sg,['Cottage','LinenHouse','CoralHouse','Bakery'],43.,24,4.22)
    for i,s,l in [(3,1182,-13.2),(3,1264,-11.),(3,1292,12.4),(0,14733,11.8),(0,14782,-12.),(0,14991,12.)]:
        o,f,r,t=frame(i,s,l)
        if clearance(o)<5.3 or not empty(o,1.312):continue
        y=closest_flat(o)
        yard(o,t,3.77,6.02,y,115,3.38)
        add('Mino' if s%2 else 'Utility',o,t if l>0 else t+pi,y+.074,2.129)
    flock(frame(3,1202,28.)[0],6,14.)
    for i,start,end,side,models in [
        (0,2260,2392,-1,['Cottage','Bakery']),(4,555,746,-1,['Cottage','LinenHouse','Bakery']),
        (0,7449,7617,1,['Chalet']),(2,2158,2203,1,['Chalet','LinenHouse']),
        (0,10416,10577,-1,['Chalet']),(0,10768,10882,1,['Chalet']),
        (11,117,231,-1,['Chalet']),(2,2025,2118,-1,['Chalet']),(4,2953,3040,1,['LinenHouse','Cottage','Bakery']),
        (0,17841,17979,1,['CoralHouse','Seahouse','LinenHouse']),
        (9,543,738,-1,['LinenHouse','Bakery','CoralHouse']),
        (9,533,658,1,['Cottage','Campana','Seahouse']),
        (4,1749,1818,-1,['Cottage','LinenHouse']),
        (1,4488,4622,1,['CoralHouse','Bakery','Seahouse']),
        (13,1653,1711,1,['LinenHouse','Cottage'])]:
        street(i,start,end,side,models,18.,23,1.55,3.01)
def marina():
    t=frame(1,5248.,0.)[-1]
    o=frame(1,5248.,0.)[0]
    y=place(1,5248.)[1]-.2
    yard(o,t,45.,32.,y,255,8.)
    # Terminal apron, low kerb rail and scenic parking.
    for j in range(-4,5):
        v=where(o,t,j*4.576,-12.)
        add('Turnback',v,t,y+.052,1.267)
    for j in [-1,1]:
        for k in range(4):
            v=where(o,t,16.72*j,1.4+3.329*k)
            add('Bay',v,t-pi*.5*j,y+.03)
            if k==2:add('Utility' if j<0 else 'Mino',v,t-pi*.5*j,y+.052,2.8)
    for i,a,b in [(0,14646,15054),(3,965,1423),(9,545,683),(4,602,727),(1,4481,4623)]:
        for k in [-1,1]:
            for s in np.arange(a,b,6.):
                u=frame(i,s,k*(place(i,s)[6]+1.89))[0]
                reserve(u,2.68)
    for j in range(-5,6):
        reserve(np.array([1711,-1256.+j*10]),23.6)
    for i,s,l in [(0,10202,-15.),(0,10229,-17.),(0,10261,-16.),(1,5121.,21.),(1,5154.,20.)]:
        reserve(frame(i,s,l)[0],11.24)
def test_course():
    # No traffic or scoring gates on this test spur. The public ring keeps
    # both lanes and guard openings, and a return lane skirts the test wall.
    route=0; km=18800.; angle=-.51
    p,f,r,_=frame(route,km,27.)
    heading=r*cos(angle)+f*sin(angle)
    t=math.atan2(-heading[0],-heading[1])
    mouth=place(route,km,place(route,km)[6])
    y=mouth[1]-.183
    origin=p+heading*288.
    at_wall=lambda x,z:where(origin,t,x,z)
    yard(at_wall(0.,134),t,34.,306.,y,255,13.)
    yard(at_wall(0.,8),t,56.,47.,y,255,9.)
    strip(mouth[[0,2]],p+heading*4.,13.5,mouth[1]-.12,y,255,5.7)
    approaches.append([route,km,1,20.])
    add('TestWall',origin,t,y,8.3)
    for k in range(27):add('ScaleStripe',at_wall(0,6.48+k*10),t,y)
    for u in [-1,1]:
        for d in range(50,251,50):add('BrakeBoard',at_wall(7.36*u,d+1.48),t,y,1.26)
        for d in [9.32,13.356,17.391]:add('TireRack',at_wall(u*d,-.61),t,y,1.9)
        for d in [1,22,111,205,269]:
            add('FinGold' if d in [22,205] else 'FinRed',at_wall(8.7*u,d),t-.32*u,y,.724)
        for z in range(0,291,6):reserve(at_wall(14.*u,z),5.626)
    add('Marquee',at_wall(-19.,14.4),t+.5*pi,y,7.12)
    add('Utility',at_wall(-19.,14.4),t+1.228,y+.051,2.7)
    add('Courier',at_wall(20.,11.6),t-1.27,y+.051,2.7)
    add('Cargo',at_wall(22.,.66),t,y,3.98)
    print('Test course',at_wall(0,271.48),origin,'height',y)
def verify():
    counts=collections.Counter(k[0] for k in objects)
    print('Objects',len(objects),'lots',len(pads),'reserved',len(zones),'types',dict(counts))
    print('ground',[(j,int((ground==j).sum())) for j in np.unique(ground)])
    change=np.abs(raw-heightfield)
    ii,jj=np.where(change>.001)
    dist=clearance(np.stack([jj*2.5-2000,ii*2.5-2000],axis=-1))
    print('minimum distance to deck',dist.min(),'max grading',change.max())
    assert dist.min()>3.2
    for k,x,y,z,t,sc in objects:
        r=3.3
        if k in HOMES+['Campana']:r=8.6
        if k in ['Voyager']:continue
        if k!="Turnback" and clearance([x,z])<r:print('Clearance caution',k,x,z,round(clearance([x,z]),1))
        if k not in ['Jetty','Wharf','Voyager','Marin','Trawler']:
            dy=y-closest_flat([x,z])
            if abs(dy)>.341:print('Ground caution',k,x,z,round(dy,2))
    print('Fields and flocks',len(birds))
if __name__=='__main__':
    festival();keep();harbor();services();agriculture();villages();marina();test_course()
    verify()
    (D/'sites.json').write_text(json.dumps({'objects':objects,'exclusion':zones,'pads':pads,'flocks':birds,'approaches':approaches},separators=(',',':')),encoding='utf8')
    (D/'relief.lfb').write_bytes(heightfield.astype('<f4').tobytes())
    (D/'lots.lfb').write_bytes(ground.tobytes())
    from PIL import Image
    Image.fromarray(np.uint8(coverage*255)).save(ROOT/'art'/'lots.png')
