"""Panel set for the playable coupe. Wheel pivots, engine bay and controls are retained."""
from geometry import *
import cv2 as cv
from collections import defaultdict
A=defaultdict(Mesh)
white='ffffff';black='101415';slate='23272b';chrome='a5adaf'
b=A['Body']; trim=A['Trim']; rear=A['Apron_Back'];front=A['Apron_Front']
painted=['Body','Bonnet','Mirror_L','Mirror_R','Door_L','Door_R','Bumper_Front','Bumper_Back','WingTips']
ax=1.40729;rad=.411
def bounds(z):
    flare=exp(-((abs(z)-1.4)/.53)**2)
    t=max(0,(abs(z)-1.84)/.45)
    return 1.004+.044*flare-.122*t**2,.913+.033*flare+.054*z/2.29-.052*t*t
def line(m,pts,c,r=.006,n=6):
    for p,q in zip(pts,pts[1:]):m.tube(p,q,r,c,k=n,cap=False)
def rounded(x,y,z,w,h,d,r,c,m,side=1,bevel=.012):
    # Profiled moulding with rounded corners, continuous bevels and recessed seams.
    r=min(r,h*.47,w*.47)
    def ring(shrink,z0):
        points=[]
        for i in range(4):
            u,vv=[(1,1),(-1,1),(-1,-1),(1,-1)][i]
            for a in np.linspace(i*pi*.5,(i+1)*pi*.5,6):
                points.append((x+(w*.5-r)*u+(r-shrink)*cos(a),y+(h*.5-r)*vv+(r-shrink)*sin(a),z+side*z0))
        return points
    d1=min(bevel,d*.39,r*.76)
    rows=[ring(d1,0),ring(0,d1),ring(0,d-d1),ring(d1*.35,d-.23*d1),ring(d1,d)]
    m.grid(rows,c,flip=side<0,wrap=True)
    for i,p in enumerate(rows[-1]):
        face=[(x,y,z+side*d),rows[-1][i-1],p]
        m.face(face if side>0 else face[::-1],c)
def skin(z):
    w,y=bounds(z);d=abs(abs(z)-ax)
    low=.357+sqrt(max(0,rad**2-d**2)) if d<=rad+.00001 else .177
    side=[(.919,low),(.959,low),(.968,low+.014),(.986,low+.18*(y-low)),(.986,low+.36*(y-low)),(.989,low+.64*(y-low)),(1.,y-.064),(1.,y-.034),(.993,y-.011),(.963,y+.014),(.93,y+.025),(.825,y+.033),(.74,y+.038),(.64,y+.042),(.535,y+.056),(.44,y+.057),(.25,y+.052),(.0,y+.056)]
    pts=[(x*w,t,z) for x,t in side]
    return pts+[(-x,y,z) for x,y,z in pts[-2::-1]]
zs=sorted(set([round(q,6) for q in np.linspace(-2.218,2.218,81)]+[round(s*ax+rad*cos(k*pi/24),7) for s in (-1,1) for k in range(25)]+[-.91,.833,-1.272,-2.14]))
zs=[q for i,q in enumerate(zs) if i==0 or q-zs[i-1]>.0001]
def patch(m,a,d,start,stop,c=white):
    rows=[skin(z)[a:d+1] for z in zs if start<=z<=stop]
    m.grid(rows,c)
for a,d in [(0,2),(2,10),(10,12),(12,22),(22,24),(24,32),(32,34)]:
    if a==12:
        for start,end,mesh in [(-3,-2.14,b),(-2.14,-1.272,A['Bonnet']),(-1.272,-.91,b),(.833,3,b)]:patch(mesh,a,d,start,end)
    elif a in [2,24]:
        t='R' if a==2 else 'L'
        for start,end,mesh in [(-3,-.91,b),(-.91,.833,A['Door_'+t]),(.833,3,b)]:patch(mesh,a,d,start,end)
        for z in [-.91,.833]:line(trim,skin(z)[a:d+1],black,.006)
    else:patch(b,a,d,-3,3)
for i in [12,22]:line(trim,[skin(z)[i] for z in zs if -2.14<=z<=-1.272],slate,.007)
for z in [-2.14,-1.272]:line(trim,skin(z)[12:23],slate,.007)
# Body frame, wheel openings and folded rocker panels
trim.box((0,.229,0),(1.63,.163,4.23),black)
for s in (-1,1):
    tag='R' if s>0 else 'L'
    trim.box((s*.955,.194,0),(.102,.068,2.02),slate)
    trim.box((s*1.006,.222,0),(.012,.017,1.97),chrome)
    A['Handle_'+tag].ball((s*1.011,.805,.597),(.024,.024,.119),chrome,k=14)
    for q in [-1,1]:
        pts=[]
        for a in np.linspace(0,pi,31):
            z=ax*q+cos(a)*rad
            pts.append((s*.966*bounds(z)[0],.356+sin(a)*rad,z))
        pts.insert(0,(pts[0][0],.18,pts[0][2]));pts.append((pts[-1][0],.18,pts[-1][2]))
        line(b,pts,white,.019)
        trim.grid([pts,[(x*.77,y,z) for x,y,z in pts]],black)
    # Mirror shell, sealing strip and reflective insert
    stem=A['Stalk_'+tag]
    stem.tube((s*.92,1.,-.841),(s*1.104,1.084,-.87),.028,slate,k=11)
    A['Mirror_'+tag].ball((s*1.119,1.107,-.901),(.117,.067,.088),white,k=20,h=10)
    stem.ball((s*1.121,1.099,-.86),(.123,.074,.044),black,k=20,h=9)
    stem.ball((s*1.123,1.104,-.839),(.116,.064,.031),'677981',k=22,h=9)
# Roof and curved side glass
def roof(z,x):
    return 1.452-.039*(z-.12)**2-.046*(x/.74)**2-.032*(x/.74)**8
b.grid([[(x,roof(z,x),z) for x in np.linspace(.735,-.735,31)] for z in np.linspace(-.455,.797,17)],white)
for s in (1,-1):
    for key,lo,hi in [('Stripe',-2.117,-1.297),('RoofStripe',-.441,.78)]:
        A[key].grid([[(x,(bounds(z)[1]+.058 if key=='Stripe' else roof(z,x)+.004),z) for x in [s*.136+.089,s*.136-.089]] for z in np.linspace(lo,hi,22)],'22282e')
    line(b,[(s*.726,roof(z,.726),z) for z in np.linspace(-.455,.797,18)],white,.023)
    line(trim,[(s*.741,roof(z,.73)-.017,z) for z in np.linspace(-.455,.797,15)],slate,.01)
    def sidepane(u,t):
        z=(-1.235+2.665*u)*(1-t)+(-.414+1.106*u)*t
        x=(.921+.021*cos(z*2.7))*(1-t)+.737*t+.014*sin(pi*t)
        y=(bounds(z)[1]+.033)*(1-t)+(roof(z,.737)-.018)*t
        return s*x,y,z
    pane=A['Window_'+('R' if s>0 else 'L')]
    pane.grid([[sidepane(u,t) for u in np.linspace(0,1,16)] for t in np.linspace(0,1,7)],'40515a',flip=s>0)
    for y in [0,1]:
        points=[sidepane(u,y) for u in np.linspace(0,1,18)]
        line(trim,points,black,.022)
        line(trim,[(x+s*.021,y,z) for x,y,z in points],chrome,.006)
    for u in [.696,1.]:line(trim,[sidepane(u,t) for t in np.linspace(0,1,7)],slate,.022)
for tail in [True,False]:
    s=1 if tail else -1
    z0,z1=(1.551,.829) if tail else (-1.285,-.449)
    def glass(u,t):
        z=z0*(1-t)+z1*t+.037*s*(1-u*u)
        x=u*((.798 if tail else .859)*(1-t)+.692*t)
        y=(bounds(z0)[1]+.058-.025*u*u)*(1-t)+(roof(z1,x)-.002)*t+.019*sin(t*pi)
        return x,y,z
    glasspart=A['Glass' if tail else 'Windshield']
    glasspart.grid([[glass(u,t) for u in np.linspace(-1,1,25)] for t in np.linspace(0,1,13)],'39505b' if tail else '86949d',flip=not tail)
    for q in (-1,1):
        p=[glass(q,t) for t in np.linspace(0,1,17)]
        line(trim,p,black,.016)
        rows=[]
        for j,t in enumerate(np.linspace(0,1,17)):
            x,y,z=p[j]
            X,Y,Z=sidepane(1 if tail else 0,t)
            X=q*abs(X)
            rows.append([(x+(X-x)*i,y+(Y-y)*i+.023*sin(pi*i),z+(Z-z)*i) for i in np.linspace(0,1,7)])
        b.grid(rows,white,flip=q*s<0)
        line(b,[(x+q*.018,y-.003,z) for x,y,z in p],white,.024)
    for t in [0,1]:line(trim,[glass(u,t) for u in np.linspace(-1,1,25)],black,.012)
    if tail:
        for head in [-1,1]:trim.ball((head*.401,1.183,.51),(.156,.142,.126),'191e21',k=14,h=8)
        rounded(0,1.042,1.494,.42,.032,.017,.011,'832020',trim)
# Front and rear fascias. All elements detach with their host panel.
for sign in [1,-1]:
    isback=sign==1
    apron=rear if isback else front
    panel=A['Bumper_Back' if isback else 'Bumper_Front']
    y=.802 if isback else .731
    rounded(0,.613,2.061*sign,1.969,.789 if isback else .668,.233,.15,white,panel,sign,.082)
    rounded(0,y,2.283*sign,1.842,.287,.036,.089,'46494b',apron,sign)
    rounded(0,y,2.294*sign,1.822,.266,.031,.081,'10151a',apron,sign)
    rounded(0,.237,2.098*sign,1.895,.207,.19,.09,'171c20',apron,sign,.055)
    rounded(0,.361,2.287*sign,1.804,.019,.016,.009,'343539',apron,sign)
    if isback:
        rounded(0,.478,2.289,.525,.221,.018,.036,'363536',apron)
        rounded(0,.474,2.305,.419,.173,.013,.017,'9b9b8a',apron)
        rounded(0,.475,2.316,.397,.148,.008,.01,'ab9d7b',apron)
        apron.box((0,.53,2.326),(.395,.021,.005),'334148')
        for col,bits in enumerate([0x79cf,0x2492,0x7b6f,0x0000,0x72a4,0x5bc9,0x7a4f]):
            for k in range(15):
                if bits>>(14-k)&1:apron.box((-.162+col*.049+k%3*.014,.5-k//3*.018,2.328),(.014,.019,.004),'322f29')
        for j in range(6):apron.box((-.131+.052*j,.817,2.327),(.023,.011,.008),'989892')
        for j in range(8):apron.box((-.156+.045*j,.421,2.33),(.021,.007,.003),'746548')
    else:
        rounded(0,.448,-2.286,1.55,.184,.023,.059,black,apron,-1)
        for j in range(4):apron.box((0,.378+j*.044,-2.313),(1.43,.018,.015),'35393c')
        for j in range(7):apron.box((0,.743+(j-3)*.03,-2.324),(.822,.008,.016),'4d5050')
    for s in [-1,1]:
        if isback:
            for i in range(2):
                x=s*(.57+i*.159)
                apron.tube((x,.223,2.194),(x,.223,2.34),.073,chrome,k=24)
                apron.tube((x,.223,2.338),(x,.223,2.345),.062,'080a0c',k=24)
            rounded(.665*s,.367,2.288,.223,.026,.014,.014,'75171d',apron)
            x=.544*s
            for z,w,h,r,c,m in [(2.322,.709,.182,.062,'36353a',apron),(2.329,.685,.167,.056,'510e14',apron),(2.338,.652,.138,.049,'8b0d12',A['Lights_Rear']),(2.345,.585,.082,.021,'250f13',apron),(2.352,.556,.046,.017,'38393c',A['Lights_Reverse'])]:
                rounded(x,y,z,w,h,.012,r,c,m)
            for k in range(21):
                apron.box((x-.263+k*.026,y+.001,2.365),(.003,.042,.005),'1c2021')
            apron.box((s*.526,y,2.364),(.012,.163,.012),black)
        else:
            for ix in [0,1]:
                x=(.552+ix*.212)*s
                for z,r,c,m in [(-2.317,.107,chrome,apron),(-2.329,.095,'1f272c',apron),(-2.342,.078,'b6c8c8',A['Lights_Front']),(-2.352,.056,'2c3b43',apron),(-2.363,.035,'b8c2c2',A['Lights_Front'])]:
                    m.tube((x,y,z),(x,y,z-.014),r,c,k=24)
            rounded(.831*s,.477,-2.29,.138,.037,.021,.019,'c67024',apron,-1)
rounded(0,1.027,2.055,1.786,.079,.247,.038,black,A['Wing'],bevel=.03)
rounded(0,1.008,2.006,1.804,.027,.207,.009,white,A['WingTips'])
A['Wing'].ball((0,1.45,.535),(.028,.03,.096),black)
A['Wing'].tube((0,1.459,.539),(0,1.545,.597),.01,black,k=9,end=.004)
# Dashboard cover, two circular instrument binnacles and sculpted steering rim.
trim.box((0,.836,-1.053),(1.72,.168,.34),'181d20')
trim.box((0,.758,-.866),(1.72,.12,.112),'282626')
trim.box((0,.815,-.81),(1.64,.017,.024),'797671')
trim.box((0,.761,.831),(1.72,.135,.091),'24262a')
for s in [-1,1]:
    trim.box((s*.804,.621,-.046),(.047,.442,1.744),'212225')
    trim.box((s*.809,.823,-.166),(.085,.096,1.36),'212425')
    trim.box((s*.781,.822,-.121),(.021,.017,1.054),'716e64')
    cx=-.414+s*.093
    for z,sz,c in [(-.934,.092,'1d2022'),(-.92,.084,'bdb299'),(-.909,.079,'0d1012')]:
        trim.tube((cx,.969,z-.046),(cx,.969,z),sz,c,k=28)
    for k in range(24):
        a=k*.206-.762
        L=.056 if k%3==0 else .064
        trim.tube((cx+L*cos(a),.969+L*sin(a),-.905),(cx+.072*cos(a),.969+.072*sin(a),-.905),.0021,'f6eee1',k=5)
    trim.tube((cx,.969,-.898),(cx+.045*s,1.007,-.898),.004,'fa5627',k=6)
# Textured leather rim, spoke inserts and a centre pad, all in the old pivot's space.
steer=A['Steering']
steer.grid([[((.184+.021*cos(a))*cos(b),(.184+.021*cos(a))*sin(b),.021*sin(a)) for a in np.arange(10)*pi/5] for b in np.linspace(0,2*pi,53)],'202124',wrap=True)
for k in [-1,1]:
    steer.tube((0,0,0),(.17*k,.016,0),.022,'252626',k=9)
    steer.tube((0,-.071,.014),(.159*k,.006,.014),.012,'998d77',k=7)
steer.tube((0,0,0),(0,-.173,0),.025,'424240',k=12)
rounded(0,0,-.034,.166,.146,.094,.049,'292825',steer)
steer.box((0,.184,.023),(.014,.036,.007),'cc9349')
# Project the weathering in vehicle space, so the marks follow each detached panel.
for name,m in A.items():
    p=v(m.pos);n=v(m.norm)
    if name in painted:
        u=np.where(abs(n[:,0])>.68,p[:,2]/4.95,p[:,0]/2.31)
        m.uv=np.c_[.5+u,1.-np.clip(p[:,1]/1.58,0,1)]
    else:
        m.col=np.power(np.array(m.col)/255.,2.12)*255.
bundle('coupe',A)
img=cv.imread(str(out/'patina.png')).astype('f')[:,:,::-1]/255.
streak,oxidation,fleck=img.transpose(2,0,1)
y,x=np.mgrid[0:1024,0:1024].astype('f')/1024.
def sat(v):return np.clip(v,0,1)
dust=sat(.09+(y-.45)*.94+streak*.56+fleck*.55-.49)
runs=sat((streak-.4)*1.58)*sat((y-.37)*1.96)
oxide=sat((oxidation*1.07+streak*.44+fleck*.33-.844)*5)*sat((y-.42)*2.95)
a=np.ones((1024,1024,3),'f')*250
a-=(dust[:,:,None]*[81,96,109]+runs[:,:,None]*[68,79,85]+oxide[:,:,None]*[68,109,128])
cv.imwrite(str(out/'coachwork.png'),np.uint8(np.clip(a[:,:,::-1],34,255)))
print(list(A))
