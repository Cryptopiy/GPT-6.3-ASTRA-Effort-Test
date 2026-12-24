"""Generate original wear masks, branch cards and shop lettering. Run at project root."""
import cv2 as cv,numpy as np, math,random
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw
from math import sin,cos,pi
out=Path('Source/assets/coast')
r=random.Random(74131)
R=r.uniform
cv.setNumThreads(3)
rng=np.random.default_rng(1285)
def noise(n,a,b=None):
    if b is None:b=a
    x=rng.standard_normal((b,a),dtype='f')
    y,xs=np.mgrid[0:n,0:n].astype('f')
    return cv.remap(x,xs*a/n,y*b/n,cv.INTER_CUBIC,borderMode=cv.BORDER_WRAP)
def save(name,array):
    cv.imwrite(str(out/(name+'.png')),np.clip(array,0,255).astype('uint8')[:,:,[2,1,0,3] if array.shape[2]==4 else [2,1,0]])
n=2048
f=np.zeros((n,n),'uint8')
def crack(x,y,a,d,w,k):
    for i in range(d):
        b=a+R(-.88,.88);l=R(5,16)
        u,v=x+l*cos(b),y+l*sin(b)
        if k and i>1 and r.random()<.094:crack(x,y,a+r.choice([-1,1])*R(.46,1.35),r.randint(3,18),max(w-1,1),k-1)
        cl=int(R(140,255)*(1-.37*i/d))
        cv.line(f,(int(x),int(y)),(int(u),int(v)),cl,max(1,int(w*R(.7,1.7)*(1-.62*i/d))),cv.LINE_AA)
        x,y=u,v
        a+=R(-.26,.26)
        if max(x,y)>n-7 or min(x,y)<7:break
for j in range(44):
    a=pi*.5 if j<30 else 0
    crack(R(50,n-200),R(8,n*.88),a,r.randint(18,121),r.randint(1,4),2)
repair=f*0
for j in range(26):
    x,y=r.randrange(108,n-112),r.randrange(90,n-160)
    w,h=r.randrange(41,210),r.randrange(23,160)
    pts=np.int32(cv.boxPoints(((x,y),(w,h),R(-8,8))))
    cv.fillConvexPoly(repair,pts,r.randint(65,194))
    cv.polylines(f,[pts],True,r.randint(70,123),r.randint(1,3))
for j in range(34):
    x,y=r.randrange(90,n-90),r.randrange(90,n-90)
    w=r.randint(9,53)
    ps=[(x+cos(i*.314)*w*R(.58,1.2),y+sin(i*.314)*w*.55*R(.73,1.27)) for i in range(20)]
    cv.fillPoly(repair,[np.int32(ps)],229)
    cv.polylines(f,[np.int32(ps)],True,201,3)
y,x=np.mgrid[0:n,0:n].astype('f')
x+=noise(n,106)*3+noise(n,580)*1.12
y+=noise(n,130)*2+noise(n,607)*1.1
f=cv.remap(f,x,y,cv.INTER_LINEAR,borderMode=cv.BORDER_WRAP).astype('f')
repair=cv.remap(repair,x,y,cv.INTER_LINEAR,borderMode=cv.BORDER_WRAP)
f+=cv.GaussianBlur(f,(11,11),2.3)*.65+cv.GaussianBlur(f,(37,37),8)*.62
fb=128+sum(noise(n,m)*gain for m,gain in [(8,24),(16,22),(40,15),(64,12),(140,9),(290,7),(700,5)])
save('repairs',np.stack([f,repair,fb],2))
n=1024
grime=116+noise(n,37,5)*24+noise(n,111,12)*17+noise(n,360,35)*13+noise(n,700,460)*16
rust=65+noise(n,61,6)*22+noise(n,251,7)*23+noise(n,458,22)*18+noise(n,670)*10
fine=120+noise(n,4)*14+noise(n,20)*22+noise(n,107)*21+noise(n,284)*17+noise(n,n)*25
save('patina',np.stack([grime,rust,fine],2))
N=512
def card():return np.zeros((N,N,4),'uint8')
def paint(c,k=1):return tuple(max(2,min(int(v*k),255)) for v in c)+(255,)
def line(a,x,y,X,Y,c,w=1):
    cv.line(a,(int(x),int(y)),(int(X),int(Y)),c,w,cv.LINE_AA)
def leaf(a,x,y,ang,l,w,c):
    dx,dy=l*cos(ang),l*sin(ang)
    px,py=dy*w,-dx*w
    cv.fillConvexPoly(a,np.int32([(x,y),(x+dx*.42+px,y+dy*.42+py),(x+dx,y+dy),(x+dx*.55-px,y+dy*.55-py)]),c,cv.LINE_AA)
def bush(style):
    a=card()
    palette=[(102,118,62),(68,86,52),(145,143,80),(131,149,67),(159,87,56)]
    for j in range(117 if style!=3 else 73):
        angle=R(-2.87,-.25)
        dist=R(.38,.96)
        X=256+cos(angle)*245*dist
        Y=460+sin(angle)*430*dist
        x=R(200,312);y=508
        line(a,x,y,X,Y,paint((68,53,35),R(.45,1.2)),r.randint(1,4))
        for k in range(9):
            b=.25+k*.088
            u=x*(1-b)+X*b;v=y*(1-b)+Y*b
            ang=angle+R(-1.06,1.06)
            dz=R(13,57)
            c=R(.56,1.36)*(.52+.49*(1-v/N)+.26*j/117)
            line(a,u,v,u+cos(ang)*dz,v+sin(ang)*dz,paint((97,78,43),c))
            for i in range(10):
                h=dz*i*.1;an=ang+R(.23,1.23)*(-1 if i%2 else 1)
                col=palette[style]
                if style==4 and (i<7 or j%3):col=(79,102,46)
                if style==4 and col==palette[4]:col=(219,53,59)
                leaf(a,u+h*cos(ang),v+h*sin(ang),an,R(6,19) if style!=3 else R(15,27),.12 if style==1 else .27,paint(col,c*R(.68,1.41)))
    return a
def tuft(dry):
    a=card()
    for i in range(660):
        x=R(92,420);y=R(460,519)
        h=R(60,396)*(1-abs(x-256)/418)
        w=R(-108,108)+(x-256)*.3
        k=R(.52,1.43)
        col=(158,135,80) if dry else (110,124,57)
        for j in range(10):
            t=j*.1;s=t+.1
            X=x+w*s*s;Y=y-h*s
            line(a,x+w*t*t,y-h*t,X,Y,paint(col,k*(.5+.62*s)),max(1,int((1-s)*4)))
        if i%8==0:leaf(a,X,Y,math.atan2(-h,w*1.6),R(13,43),.108,paint((201,176,112),k*1.23))
        if i%37==0 and not dry:cv.circle(a,(int(X),int(Y)),4,paint((244,229,177)), -1,cv.LINE_AA)
    return a
def palm():
    a=card()
    for j in range(98):
        t=j/98
        wide=(1-t**2)**.78*(.67+.35*min(1,t*5))
        y=493-455*t
        for sign in (-1,1):
            x=256+sign*210*wide*R(.72,1.04)
            h=y-R(29,114)*wide
            k=R(.61,1.42)
            c=paint((94,116,54),k)
            cv.fillConvexPoly(a,np.int32([(256,y+5),(256,y-6),((256+x)/2,(y+h)/2-12),(x,h),((256+x)/2,(y+h)/2-3)]),c,cv.LINE_AA)
            line(a,256,y,(256+x)/2,(y+h)/2-8,paint((157,171,89),k))
    line(a,256,512,256,22,paint((120,128,63)),5)
    return a
large=np.vstack([np.hstack([bush(0),bush(1),tuft(False),tuft(True)]),np.hstack([bush(3),bush(2),palm(),bush(4)])])
save('flora',large)
texts=['ROUTE  •  8','PALM MOTEL','TIDE SUPPLY','WAVE RADIO','NORTH PIER','GAS   &   OIL','SUN CLUB','PACIFIC AUTO','MAIN ST.','THE MILL','BAKERY','BOOK SHOP','WEST END','HARDWARE','BROOKS','GRAND HOTEL','LUCIO','FLEURS','PIAZZA','LA POSTE','PENSION','CAFE','LE MARCHE','VINO','REPAIRS','DRY GOODS','EAST MILL','MOTOR INN','PARK HOTEL','GARAGE','IRON HILL','STORAGE']
atlas=Image.new('RGB',(2048,1024))
for j,t in enumerate(texts):
    ink,paper=r.choice([('#ecd496','#273d3a'),('#e3d3b5','#723c2d'),('#533831','#edcb8c'),('#f4dec8','#324654'),('#e3dcc2','#313433')])
    piece=Image.new('RGB',(512,128),paper)
    d=ImageDraw.Draw(piece)
    d.rectangle((6,6,505,121),outline=ink,width=3)
    d.rectangle((11,11,500,116),outline=ink,width=1)
    f=ImageFont.truetype('Source/assets/fonts/OpenSans-Bold.ttf',min(91,int(690/len(t))))
    d.text((256,59),t,fill=ink,font=f,anchor="mm",stroke_width=1)
    atlas.paste(piece,(j%4*512,j//4*128))
atlas.save(out/'signs.png')
print("Generated materials and flora")
