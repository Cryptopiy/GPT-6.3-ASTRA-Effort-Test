import numpy as np, cv2, random as r, math
r.seed(917)
rng=np.random.default_rng(92)
cv2.setNumThreads(3)
W,H=2048,4096
def noise(n):
    a=rng.standard_normal((n*2,n),dtype='float32')
    return cv2.resize(np.pad(a,1,'wrap'),(W+W//n*2,H+W//n*2),interpolation=cv2.INTER_CUBIC)[W//n:W//n+H,W//n:W//n+W]
fiss=np.zeros((H,W),np.uint8)
patch=fiss.copy()
pits=fiss.copy()
def crack(x,y,angle,length,width,depth):
    main=angle
    while length>0:
        l=r.uniform(5,24)
        angle=main*.32+angle*.68+r.gauss(0,.45)
        u,v=x+l*math.cos(angle),y+l*math.sin(angle)
        if depth>0 and r.random()<.085:
            crack(x,y,angle+r.choice([-1,1])*r.uniform(.6,1.52),r.uniform(35,175),width*.65,depth-1)
        cv2.line(fiss,(int(x),int(y)),(int(u),int(v)),r.randint(157,255),max(1,int(width*r.uniform(.65,1.4))),cv2.LINE_AA)
        x,y=u,v
        length-=l
for x in [133,413,708,994,1320,1610,1932]:
    for j in range(7):
        y=r.uniform(0,H)
        crack(x+r.gauss(0,55),y,math.pi*.5+r.uniform(-.11,.11),r.uniform(165,975),r.uniform(1,4.4),2)
for i in range(25):
    crack(r.uniform(0,W),r.uniform(0,H),r.uniform(-.48,.48),r.uniform(80,1150),r.uniform(1,3.8),2)
for i in range(23):
    x,y=r.randint(0,W),r.randint(0,H)
    w,h=r.randint(75,370),r.randint(90,514)
    cv2.rectangle(patch,(x,y),(x+w,y+h),r.randint(114,245),-1)
    cv2.rectangle(fiss,(x,y),(x+w,y+h),r.randint(86,144),3)
for i in range(54):
    x,y=r.randint(0,W),r.randint(0,H)
    for k in range(r.randint(1,6)):
        cv2.ellipse(pits,(x+r.randint(-24,24),y+r.randint(-35,35)),(r.randint(4,23),r.randint(6,29)),r.random()*180,0,360,r.randint(130,255),-1)
        if k==1:crack(x,y,r.random()*6,108,3,1)
grid=np.indices((H,W),np.float32)
for g in grid:g+=noise(32)*8+noise(128)*2.7+noise(512)*1+noise(1024)*.68
def warp(a):return cv2.remap(a,grid[1],grid[0],cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP).astype('f')/255
def blur(a,s):return cv2.GaussianBlur(a,(0,0),s)
mask=np.clip(.68+noise(8)*.36+noise(64)*.21+noise(512)*.22,.04,1.12)
c=warp(fiss)*mask
p=warp(patch)
b=warp(pits)
d=blur(c,5)
f=np.maximum(0,(c*.79+blur(c,1.4)*.55+d*.72)*(1.-p*.65)+b*(.76+noise(256)*.24))
m=blur(p,1.55)
wet=.5+noise(8)*.154+noise(32)*.086+noise(128)*.048+noise(512)*.033+noise(1024)*.025
def save(name,channels):cv2.imwrite('Source/assets/surfaces/'+name+'.png',np.uint8(np.clip(np.stack(channels[::-1],axis=2)*255,0,255)))
save('fracture',[f,m,wet])
height=blur(f*.54+blur(b,2)*1.75-m*.45,1.1)
dx=cv2.Sobel(height,-1,1,0)*.62
dy=-cv2.Sobel(height,-1,0,1)*.62
q=.5/np.sqrt(1+dx*dx+dy*dy)
save('fracture_n',[.5+q*dx,.5+q*dy,.5+q])
