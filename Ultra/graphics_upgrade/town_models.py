"""Parametric high street kit. All dimensions in metres. Front face is local +Z."""
import json,struct,math,random
import numpy as np
from random import uniform as R,choice as C
from pathlib import Path
from math import sin,cos,pi,sqrt,tau
from functools import lru_cache
random.seed(17834)
out=Path(__file__).parent.parent/'Source'/'assets'/'town'
out.mkdir(parents=True,exist_ok=True)
glb={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'bufferViews':[],'accessors':[]}
binary=bytearray()
vertices=[]
indices=[]
def acc(data,kind):
    data=np.asarray(data,dtype='<u4' if kind=='SCALAR' else '<f4')
    d=data.tobytes()
    glb['bufferViews'].append(dict(buffer=0,byteLength=len(d),byteOffset=len(binary)))
    binary.extend(d)
    entry=dict(bufferView=len(glb['bufferViews'])-1,componentType=(5125 if kind=='SCALAR' else 5126),type=kind,count=len(data))
    if kind=='VEC3':
        entry.update(min=data.min(axis=0).tolist(),max=data.max(axis=0).tolist())
    glb['accessors'].append(entry)
    return len(glb['accessors'])-1
def finish(name):
    v=np.asarray(vertices)
    # Occlusion around lintels, cornices and joints, encoded in UV2.g
    if name.startswith('Block'):
        x,y,z=v[:,0:3].T
        shade=(.73+.27*np.clip((y-.08)/.95,0,1))
        shade*=1-.14*np.exp(-np.abs(z-.125)*7)*np.clip(y/.9,0,1)
        shade*=1-.15*np.exp(-np.abs(y-3.68)*5)
        v[:,9]*=shade
    if name.startswith('Passer'):
        v[:,9]*=np.clip(.46+.51*v[:,1]+v[:,4]*.16,.41,1.)
        v[:,8]=21
    prim=dict(attributes=dict(POSITION=acc(v[:,:3],'VEC3'),NORMAL=acc(v[:,3:6],'VEC3'),TEXCOORD_0=acc(v[:,6:8],'VEC2'),TEXCOORD_1=acc(v[:,8:10],'VEC2'),COLOR_0=acc(v[:,10:13],'VEC3')),indices=acc(indices,'SCALAR'))
    glb['scenes'][0]['nodes'].append(len(glb['nodes']))
    glb['nodes'].append(dict(mesh=len(glb['meshes']),name=name))
    glb['meshes'].append(dict(primitives=[prim],name=name))
    print(name,len(indices)//3)
    vertices.clear()
    indices.clear()
def save():
    glb['buffers']=[dict(byteLength=len(binary))]
    info=json.dumps(glb,separators=(',',':')).encode()
    info+=b' '*(-len(info)%4)
    (out/'neighborhood.glb').write_bytes(struct.pack('<III',0x46546c67,2,len(info)+len(binary)+28)+struct.pack('<II',len(info),0x4e4f534a)+info+struct.pack('<II',len(binary),0x004e4942)+binary)
@lru_cache(None)
def col(c):
    return tuple(int(c[i:i+2],16)/255 for i in [0,2,4])
def cross(a,b):
    return a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]
def sub(a,b):
    return a[0]-b[0],a[1]-b[1],a[2]-b[2]
def unit(v):
    k=1/max(.000001,math.hypot(*v))
    return v[0]*k,v[1]*k,v[2]*k
def quad(a,b,c,d,paint='ffffff',tex=8,shade=1,uv=None,norms=None):
    e,f=sub(b,a),sub(d,a)
    n=unit(cross(e,f))
    i=len(vertices)
    if uv is None:
        w=math.hypot(*e)
        h=math.hypot(*f)
        if tex>=10:w=h=1
        uv=[(0,h),(w,h),(w,0),(0,0)]
    rgb=col(paint)
    for j,p in enumerate([a,b,c,d]):
        ao=shade[j//2] if isinstance(shade,tuple) else shade
        vertices.append((*p,*(norms[j] if norms else n),*uv[j],tex,ao,*rgb))
    indices.extend([i,i+1,i+2,i,i+2,i+3])
def box(x,y,z,w,h,d,c,tex=8,shade=1):
    l,r=x-w*.5,x+w*.5
    b,t=y-h*.5,y+h*.5
    f,k=z+d*.5,z-d*.5
    quad((l,b,f),(r,b,f),(r,t,f),(l,t,f),c,tex,shade)
    quad((r,b,k),(l,b,k),(l,t,k),(r,t,k),c,tex,shade)
    quad((l,b,k),(l,b,f),(l,t,f),(l,t,k),c,tex,shade)
    quad((r,b,f),(r,b,k),(r,t,k),(r,t,f),c,tex,shade)
    quad((l,t,f),(r,t,f),(r,t,k),(l,t,k),c,tex)
    quad((l,b,k),(r,b,k),(r,b,f),(l,b,f),c,tex,.64)
def pane(x,y,z,w,h,c='ffffff',tex=8,shade=1):
    l,r=x-w*.5,x+w*.5
    b,t=y-h*.5,y+h*.5
    quad((l,b,z),(r,b,z),(r,t,z),(l,t,z),c,tex,shade)
def tube(a,b,r,c,tex=8,n=7,r2=None):
    if r2 is None:r2=r
    v=unit(sub(b,a))
    x=unit(cross(v,(0,1,0) if abs(v[1])<.9 else (0,0,1)))
    y=cross(v,x)
    def ring(p,t,rad):return tuple(p[j]+rad*(x[j]*cos(t)+y[j]*sin(t)) for j in range(3))
    for j in range(n):
        t=tau*j/n
        s=tau*(j+1)/n
        quad(ring(a,t,r),ring(a,s,r),ring(b,s,r2),ring(b,t,r2),c,tex)
def lathe(x,y,z,rings,c,tex=8,n=8):
    def ring(r,t):return x+cos(t)*r[1],y+r[0],z+sin(t)*(r[2] if len(r)>2 else r[1])+(r[3] if len(r)>3 else 0)
    for a,b in zip(rings,rings[1:]):
        for j in range(n):
            t=tau*j/n
            s=tau*(j+1)/n
            quad(ring(a,s),ring(a,t),ring(b,t),ring(b,s),c,tex)
def ell(x,y,z,w,h,d,c,tex=8,n=7):
    lathe(x,y,z,[(h*sin(q),w*cos(q),d*cos(q)) for q in (-1.565,-.74,0,.74,1.565)],c,tex,n)
def blades(x,y,z,w,h,d,count,flowers=False):
    for j in range(count):
        color=C(['414727','233522','313624','273424','59622d','5e6131','676643','4e652e','304126'])
        if flowers and j>count*.64:color=C(['e99384','f1a974','a43c31','ce3237','e7ddd0'])
        a=x+R(-w,w)
        b=y+R(-h,h)
        k=z+R(-d,d)
        v=R(.02,.07) if flowers else R(.04,.11)
        quad((a-v,b,k),(a,b-v,k+v*.45),(a+v,b,k),(a,b+v,k-v),color)
def garden(x,y,z):
    box(x,y,z,1.34,.21,.33,'8b4730',8,(.57,1))
    box(x,y+.105,z,1.4,.046,.37,'aa6547')
    box(x,y+.15,z,1.29,.17,.33,'2b381c')
    blades(x,y+.19,z+.17,.69,.14,.12,64,True)
def street_sign(i,x,y,z,w,h,along=False):
    if along:
        for s in [-1,1]:
            q=w*.5*s
            quad((x+.05*s,y-h*.5,z+q),(x+.05*s,y-h*.5,z-q),(x+.05*s,y+h*.5,z-q),(x+.05*s,y+h*.5,z+q),'ffffff',32+i)
        box(x,y,z,.085,h+.07,w+.08,'362c21')
    else:
        pane(x,y,z+.055,w,h,'ffffff',32+i)
        box(x,y,z,w+.055,h+.065,.08,'43382e')
def awning(x,w,c,stripes,old):
    y=3.00
    n=max(1,int(w/.19)) if stripes else 1
    for j in range(n):
        l=x-w*.5+w*j/n
        r=l+w/n
        colr='ddd1ae' if j%2 else c
        tex=4 if old else 8
        quad((l,y-.64,1.63),(r,y-.64,1.63),(r,y,.08),(l,y,.08),colr,tex)
        pane((l+r)*.5,y-.73,1.63,w/n,.185,colr,tex)
    for k in [-1,1]:
        a=x+k*w*.48
        tube((a,y-1.11,.1),(a,y-.64,1.63),.022,'252522',n=4)
    tube((x-w*.5,y-.64,1.6),(x+w*.5,y-.64,1.6),.027,'45403b',n=4)
    if not old:
        for i in range(11):
            a=x-w*.5+w*(i+.5)/11
            color=c
            quad((a-w/22,y-.815,1.63),(a-w/32,y-.877,1.632),(a+w/32,y-.877,1.632),(a+w/22,y-.815,1.63),color)
def window(x,y,kind,c,frame,flower):
    w=1.09 if kind==2 else 1.37
    h=1.76
    old=kind==3
    box(x,y,.044,w+.34,h+.26,.12,frame)
    pane(x,y,.107,w+.14,h+.1,'221f1a',8,.55)
    pane(x,y,.111,w,h,'ffffff',C([14,15,16,17]),(.93,.65))
    for s in [-1,1]:
        box(x+s*(w*.5+.03),y,.161,.09,h+.14,.12,c)
    box(x,y-.88,.17,w+.38,.145,.38,frame,8,(.67,1))
    box(x,y+.97,.141,w+.41,.16,.28,frame,8,(.66,1))
    box(x,y+.29,.162,w,.064,.076,c)
    box(x,y,.158,.057,h,.088,c)
    if kind==2:
        for side in (-1,1):
            u=x+side*.92
            box(u,y,.126,.48,h,.17,c,8,(.71,.96))
            for j in range(11):
                pane(u,y-.77+.15*j,.214,.41,.122,c,8,(.3,.9))
            for q in [-1,1]:
                box(u,y+q*.62,.23,.44,.048,.045,'2c2620')
    if kind==1:
        for q in [-1,1]:
            pane(x+q*.34,y+.58,.131,.037,.58,c)
        box(x,y+1.12,.13,w+.55,.09,.38,frame)
    if flower:garden(x,y-.78,.44)
def shop(style,i):
    old=style==3
    branch=style*8+i
    levels=[(1,2,1,1,0,1,0,2),(2,1,1,1,2,1,1,2),(1,2,1,1,1,2,2,1),(1,1,0,1,1,0,1,2)][style][i]
    h=3.94+levels*3.07
    if old:h-=.16
    colors=[
        'e69f82 86d8d1 ffa786 fff9da fad6b7 f5e4bd dba581 a9c6be',
        'e9a47e dda489 ffe2bd f9ddcc eca792 f7efde b5c6b4 fba967',
        'ffe2c8 fff8ec dac29c ffd69a f7d0ac f9c293 f2d9bf efe2ce',
        'be8b71 ccc0ab a98973 b4a388 8a7b65 b3a98a f4c2b9 a48476'][style].split()
    tex=[[2,2,2,2,1,2,2,2],[0,0,1,0,0,1,2,0],[2,3,2,3,2,2,3,2],[0,4,0,4,0,1,0,1]][style][i]
    facade=colors[i]
    if tex==0: facade='f2dac8' if not old else 'ab9787'
    if tex==4: facade='f3e7d3'
    trims=['f8e9ca 57a9ac ffd996 46868a f9eed1 ecb78c e4d8c1 d46e5c','2f3e33 684936 254747 4c3a2a 3e3a32 705343 4f2e29 2e342e','744232 435147 975c3f 674332 564036 815034 47443a 78432b','614b33 4c483e 6e6c63 393d38 493e36 414944 634c41 70675b'][style].split()
    trim=trims[i]
    frame=C(['bca489','cbb7a0','ead5b0','e2c3a0','d9c6a9']) if not old else C(['695e53','786d5f','594f46'])
    if style==0:frame='f4eddd'
    canvas=C(['7e2a1e','9a492b','31534e','3a3731','883a2e','6b2931','376963','b79a71'])
    # Storefront wall plane z=0. Foundation submerges below sloping support.
    box(0,(h-1.65)*.5,-4.75,11.86,h+1.65,9.5,facade,tex,(.54,1))
    box(0,-.29,-4.75,11.94,1.45,9.58,frame,1,(.4,.8))
    # Stone quoins, upper lintels, articulated cornice and parapet
    for s in (-1,1):
        a=s*5.58
        box(a,h*.5,.055,.44,h,.24,frame if style!=2 else facade,2,(.7,1))
        if style in (1,2):
            for j in range(0,int(h/.41),2):
                box(a,j*.41+.14,.126,.52,.36,.15,frame,2)
        box(s*5.18,h*.5,.245,.085,h,.13,'403c35',9)
        for k in range(levels):
            for n in range(3):
                z=-1.85-2.95*n
                y=5.19+k*3.07
                box(s*5.95,y,z,.08,1.8,1.34,frame)
                box(s*6,y,z,.036,1.6,1.14,'272622',9)
                if style==2 or style==3:
                    for side in (-1,1):
                        box(s*6.04,y,z+.822*side,.138,1.79,.396,trim)
                    box(s*6.04,y-.885,z,.227,.098,1.4,frame)
                    box(s*6.04,y,z,.039,1.7,.046,trim)
                box(s*6.02,y+.17,z,.024,.055,1.13,trim)
    for y,d,t in [(3.77,.27,.15),(h-.12,.36,.23),(h+.045,.51,.1)]:
        box(0,y,-4.66,12.11,t,9.54+d,frame,8,(.58,1))
    if style==2 or (old and i%3==1):
        # Double pitched slate roof, ridge along street. Two gabled ends.
        peak=h+1.84+.18*(i%4)
        for sign in (-1,1):
            a=6.022*sign
            b=-4.75+5.25*sign
            quad((-a,h,b),(a,h,b),(a,peak,-4.75),(-a,peak,-4.75),'604c3e' if old else C(['795341','7b625c','67544b','796159']),5)
            # Vertical gable ends with coplanar UVs and raised fascia boards.
            u=5.93*sign
            quad((u,h,0),(u,h,-9.5),(u,peak,-4.75),(u,peak,-4.75),facade,tex,.95,[(0,peak-h),(9.5,peak-h),(4.75,0),(4.75,0)])
            for j in [-1,1]:
                tube((a,h,-4.75+5.25*j),(a,peak,-4.75),.092,'614e42',n=5)
            box(0,h-.06,b,12.05,.162,.125,'655246')
            if sign==1:pane(0,h-.08,.563,11.93,.131,'635649')
            box(2.64*sign,peak-.43,-4.75,.71,2.1,.68,'ab846b',0)
            box(2.64*sign,peak+.65,-4.75,.85,.138,.81,'7f6a58')
        tube((-6.034,peak,-4.75),(6.034,peak,-4.75),.121,'5a4739')
    else:
        box(0,h+.25,-.1,11.87,.46,.31,facade,tex)
        box(0,h+.51,-.1,12.02,.1,.49,frame)
        if style!=0:
            for j in range(28):
                box(j*.416-5.62,h-.36,.161,.161,.29,.26,frame)
        if levels and i%2==0:
            box(3.21,h+.37,-4,1.1,2.61,.91,facade,0)
            box(3.21,h+1.73,-4,1.19,.15,1,frame)
    for row in range(levels):
        for j in range(4):
            window((j-1.5)*2.71,5.25+3.07*row,style,trim,frame,(style==2 and (j+row+i)%3!=0) or (style==1 and i%4==0 and j%2==0))
    residence=(style==2 and i%2==0) or (style==1 and i in (0,6)) or (style==0 and i in (2,4,7)) or (style==3 and i in (1,6))
    if residence and levels and not old:
        # Projecting upper gallery and ironwork.
        for center in ([-2.65,2.65] if style!=0 else [0]):
            width=4.64 if style!=0 else 9.7
            box(center,4.173,.58,width,.177,1.48,frame,2)
            for y in (4.38,4.99,5.08):
                box(center,y,1.34,width,.052,.044,trim if style==0 else '312f2c')
            for n in range(int(width/.147)+1):
                u=center-width*.5+n*.147
                box(u,4.623,1.34,.029,.84,.026,trim if style==0 else '312f2c')
            for s in (-1,1):
                box(center+s*width*.5,5.08,.731,.052,.052,1.22,'393631')
                if style!=0:garden(center+s*.97,4.883,1.455)
    if residence and (style==2 or style==1 or (style==0 and i!=2)):
        box(0,1.44,.093,1.86,2.866,.377,frame,2)
        box(0,1.349,.239,1.539,2.691,.186,trim,8,(.56,.94))
        box(0,2.876,.159,2.138,.19,.562,frame)
        for s in (-1,1):
            box(s*.4,.66,.336,.643,.744,.077,trim,8,.69)
            box(s*.4,1.753,.336,.643,1.165,.077,trim,8,.75)
            for j in [0,1]:
                window(s*(2.08+j*2.087),1.838,style,trim,frame,style==2 and j==1)
        ell(.168,1.201,.391,.047,.051,.041,'c09b63',9,n=6)
        finish('Block%02d'%branch)
        return
    # Shopfront bays and recessed doors
    box(0,1.87,.061,10.17,3.8,.18,trim,8,(.55,.97))
    for s in (-1,1):
        middle=s*2.914
        pane(middle,1.59,.16,3.95,2.21,'ffffff',10+((i+s)%4),(.93,.66))
        for j in range(4):
            box(middle+(j-1.5)*1.32,1.61,.191,.069,2.34,.12,trim)
        box(middle,2.27,.191,4.03,.095,.15,trim)
        box(middle,.44,.19,4.03,.11,.21,trim)
        for a in [1.01,4.91]:
            box(a*s,1.42,.206,.23,2.84,.18,trim)
            box(a*s,.26,.23,.35,.47,.23,frame)
            box(a*s,2.81,.23,.35,.14,.24,frame)
        pane(.433*s,1.53,.168,.72,1.8,'ffffff',11,(.85,.61))
        box(.133*s,1.21,.233,.038,.37,.075,'b29361',9)
    box(0,.039,.266,1.97,.086,.36,frame)
    box(0,2.92,.17,10.4,.08,.28,trim)
    box(0,3.66,.136,10.44,.08,.38,trim)
    if i%2==0 and style!=0:
        street_sign(branch,0,3.297,.213,3.25,.67)
    elif style==0 and i in (0,1,3,5):
        street_sign(branch,0,3.297,.213,3.25,.67)
    else:
        for j in range(13):
            box(j*.68-4.08,3.284,.182,.578,.436,.089,trim,8,.68)
    if (i%4!=3 and not old) or (old and i in (0,3,5)):
        for s in (-1,1):
            awning(s*2.94,4.22,canvas,i%4==3 and not old,old)
    if (i%2==1 and style!=0) or (style==0 and i not in (0,1,3,5)):
        tube((-4.44,3.6,.25),(-4.44,3.6,2.27),.047,'2f3029')
        for z in (.76,1.91):
            tube((-4.44,3.58,z),(-4.44,3.29,z),.015,'37322b',n=4)
        street_sign(branch,-4.44,2.946,1.346,1.65,.739,True)
    if style==0 and i in (0,1,3,5):
        a=4.62
        box(a,h*.5+2.14,.42,1.09,h-1.06,.68,trim)
        for k in [-1,1]:
            box(a+k*.484,h*.5+2.14,.773,.066,h-1.25,.11,'ffdb87',20)
        street_sign(branch,a,5.21,1.021,1.6,.76,True)
    if old:
        # Draped ivy, lifted away from wall to cast shadows
        for s in [-1,1]:
            if R(0,1)<.27: continue
            x=s*5.32
            for k in range(int(h*2.5)):
                t=h-k*.4
                x+=R(-.12,.12)
                blades(x,t,.422,R(.18,.52),.32,.21,30)
                if k%4==0:
                    blades(x-s*.72,t+.24,.342,.57,.27,.12,48)
        for j in range(4):
            blades(R(-5,5),.09,.51,.55,.13,.24,36)
    finish('Block%02d'%branch)
for style in range(4):
    for i in range(8):
        shop(style,i)

# Village landmark with louvres, stepped base, four clock faces, spire and finial
box(0,6.65,0,7.23,20.2,7.23,'f0d7b6',3)
for j in range(4):
    q=j*pi*.5
    def rotate(p):
        x,y,z=p
        return cos(q)*x-sin(q)*z,y,cos(q)*z+sin(q)*x
    def slab(x,y,z,w,h,d,c):
        x,y,z=rotate((x,y,z))
        box(x,y,z,d if j%2 else w,h,w if j%2 else d,c)
    for s in [-1,1]:
        slab(s*3.04,8,3.682,.61,17,.47,'d1bd9a')
        slab(s*1.28,13.97,3.682,1.56,3.31,.27,'403833')
        for k in range(14):
            slab(s*1.28,12.41+k*.217,3.841,1.56,.124,.147,'6b5b4b')
        for n in [-1,1]:
            slab(s*1.28+.792*n,13.97,3.808,.178,3.34,.24,'ecdcc6')
        slab(s*1.28,15.65,3.78,1.987,.18,.27,'ddc8ad')
    for n in range(32):
        a,b=n*tau/32,(n+1)*tau/32
        quad(rotate((1.57*cos(a),9.78+1.57*sin(a),3.657)),rotate((1.57*cos(b),9.78+1.57*sin(b),3.657)),rotate((0,9.78,3.657)),rotate((0,9.78,3.657)),'443d32')
    for n in range(12):
        t=n*tau/12
        tube(rotate((1.13*cos(t),9.78+1.13*sin(t),3.675)),rotate((1.46*cos(t),9.78+1.46*sin(t),3.675)),.061,'f0dba9',n=4)
    for end in [(1.05,10.48,3.69),(-.39,10.51,3.69)]:
        tube(rotate((0,9.78,3.688)),rotate(end),.064,'f4d18d',n=5)
for y in [7.73,11.97,16.73]:
    box(0,y,0,7.91,.236,7.91,'d7b794')
    box(0,y+.159,0,8.04,.12,8.04,'e1c5a5')
lathe(0,0,0,[(16.95,5.75),(18.84,3.75),(29.46,.06)],'404b5a',5,8)
ell(0,29.52,0,.26,.26,.26,'c2a15a',9)
tube((0,29.52,0),(0,31.42,0),.079,'413832')
tube((-.55,30.77,0),(.55,30.77,0),.065,'413832')
finish('Belfry')
# Utility lines, brackets, isolated transformers and porcelain insulators
lathe(0,0,0,[(-.86,.203),(7.94,.124),(7.96,.002)],'80604e',4,10)
for h in [7.43,6.32]:
    box(0,h,0,2.38,.133,.154,'60493d',4)
    for s in [-1,1]:
        tube((0,h-.6,0),(.89*s,h,0),.032,'433731',n=4)
        for k in (.62,1.047):
            lathe(s*k,h,0,[(.06,.027),(.195,.033),(.2,.078),(.285,.072),(.341,.043)],'49453b',9,6)
lathe(.414,0,0,[(4.83,.21),(4.86,.242),(5.84,.242),(5.87,.267),(5.94,.23),(6,.002)],'7d847f',9,12)
for h in (2,2.6,4.55,5.14,5.76):
    box(0,h,0,.365,.059,.36,'34332d',9)
finish('Pylon')
# Cast iron street lamp, globe, bins and utility boxes
metal='2b302d'
lathe(0,0,0,[(-.31,.21),(.13,.21),(.16,.18),(.74,.136),(.81,.184),(.87,.133),(.998,.086),(3.85,.049),(3.86,.113),(3.96,.116),(4.19,.084),(4.31,.24),(4.39,.247)],metal,9,10)
ell(0,4.63,0,.272,.325,.272,'fbebce',20,10)
for s in (-1,1):
    for k in (-1,1):
        tube((s*.128,4.34,k*.128),(s*.225,4.908,k*.225),.016,metal,9,n=4)
lathe(0,0,0,[(4.907,.347),(4.996,.353),(5.109,.089),(5.26,.028)],metal,9,8)
finish('Lantern')
lathe(0,0,0,[(-.063,.232),(.109,.251),(.913,.247),(.971,.281),(.99,.165),(1,.001)],'333931',9,12)
for i in range(18):
    a=tau*i/18
    box(.241*sin(a),.52,.241*cos(a),.044,.765,.044,'475044')
finish('Bin')
for s,c in [(-1,'355e6d'),(1,'754937')]:
    x=s*.27
    box(x,.363,0,.451,.733,.343,c,9)
    box(x,.848,.027,.444,.256,.404,c)
    box(x,.913,.237,.374,.091,.042,'2a2a27')
    pane(x,.563,.184,.324,.183,'cebfa2')
    for n in range(4):
        pane(x,.513+n*.032,.19,.263,.014,'74654f')
finish('Gazettes')
lathe(0,0,0,[(-.106,.201),(.06,.232),(.64,.36),(.645,.388),(.716,.397),(.728,.001)],'964d31',8,12)
ell(0,.937,0,.36,.404,.37,'344025')
blades(0,.977,0,.37,.31,.381,126)
finish('Pot')
tube((0,0,0),(0,2.717,0),.044,'654429',9)
lathe(0,0,0,[(2.13,1.347),(2.28,1.344),(2.672,.059)],'e5cd9f',8,10)
lathe(0,0,0,[(.697,.057),(.729,.529),(.789,.522),(.79,.001)],'784735',8,14)
for k in [-1,1]:
    box(.809*k,.434,0,.403,.068,.456,'725036')
    for t in [-1,1]:
        for u in [-1,1]:
            tube((.809*k+.226*t,0,.187*u),(.809*k+.159*t,.412,.18*u),.023,metal,9,n=5)
        tube((.959*k,.411,.18*t),(1.051*k,.973,.182*t),.021,metal,9,n=5)
    box(1.034*k,.87,0,.06,.114,.421,'734e3a')
finish('Terrace')
for i in range(8):
    # Proportional clothed sidewalk figures, offset strides and articulated silhouettes.
    skin=['b67d53','d7a47e','965f41','875139','c98d67','9e603f','ecc09f','b3734e'][i]
    hair=C(['422c1e','271f1a','181514','5d4127','c4a172'])
    cloth=['efe9da','213e52','ab7440','8a403b','c48851','495447','c0d0d6','64423e'][i]
    pants=C(['354249','485059','223137','583736','7b6b59','464342'])
    shoe=C(['e0d9ce','362c24','65534b','202323'])
    female=i%2==0
    stance=R(.061,.241)
    for k in [-1,1]:
        ankle=(k*.118,.113,k*stance)
        knee=(k*.111,.491,k*.48*stance+.051)
        hip=(k*.098,.884,0)
        tube(ankle,knee,.056,pants,n=8,r2=.085)
        tube(knee,hip,.089,pants,n=8,r2=.119)
        ell(*knee,.085,.092,.091,pants)
        ell(ankle[0],.081,ankle[2]+.051,.077,.075,.148,shoe)
        shoulder=(k*(.19 if female else .221),1.376,0)
        elbow=(shoulder[0]*1.18,1.101,-k*stance*.61-.04)
        wrist=(shoulder[0]*1.23,.864,-k*stance+.075)
        tube(shoulder,elbow,.089,skin,r2=.047)
        tube(elbow,wrist,.055,skin,r2=.034)
        ell(*elbow,.046,.054,.047,skin)
        ell(*wrist,.037,.081,.044,skin)
        ell(*shoulder,.089,.092,.102,cloth)
        tube(shoulder,tuple(a*.46+b*.54 for a,b in zip(shoulder,elbow)),.09,cloth,r2=.079)
    lathe(0,0,0,[(.782,.137,.111),(.85,.193,.14),(.957,.196,.137),(1.09,.153,.102)],pants,n=10)
    chest=.196 if female else .232
    lathe(0,0,0,[(.916,.203,.151),(1.118,.163 if female else .19,.127),(1.28,chest,.154,.021),(1.414,chest,.129),(1.493,.071,.089)],cloth,n=10)
    tube((0,1.437,0),(0,1.568,.017),.07,skin)
    lathe(0,0,.023,[(1.507,.054,.068,.062),(1.579,.102,.107,.026),(1.677,.106,.112),(1.758,.051,.056)],skin,n=11)
    lathe(0,0,.006,[(1.673,.112,.129),(1.743,.113,.132),(1.786,.076,.087),(1.797,.002,.001)],hair,n=10)
    ell(0,1.651,-.06,.104,.121,.092,hair)
    if female:
        ell(0,1.511,-.119,.09,.181,.064,hair)
    ell(0,1.61,.153,.021,.029,.026,skin,n=5)
    for s in [-1,1]:
        ell(s*.046,1.643,.134,.015,.007,.008,'4e3929',n=5)
    # Shoes, belts, collars, cuffs and woven bags.
    for k in (-1,1):
        lathe(k*.118,0,k*stance+.051,[(.006,.068,.134),(.045,.072,.149)],'27251e',n=8)
        ell(k*.101,1.601,.032,.019,.036,.021,skin,n=6)
    if i%3==1:
        lathe(0,0,.026,[(1.679,.116,.156,.016),(1.736,.116,.135),(1.786,.076,.087),(1.8,.002,.001)],cloth,n=12)
        ell(0,1.697,.147,.117,.012,.084,cloth)
    lathe(0,0,0,[(1.427,.126,.118),(1.48,.082,.097),(1.514,.069,.076)],C([cloth,'353031','ccc5b4']),n=10)
    if i in (0,3,5,6):
        tube((-.152,1.43,.107),(.214,.943,.111),.023,'4e392b',n=4)
        tube((-.152,1.43,-.117),(.214,.943,-.109),.023,'4e392b',n=4)
        ell(.219,.943,.037,.091,.146,.159,'70422d')
    if i in (0,1,2,7):
        tube((-.103,1.636,.124),(.103,1.636,.124),.011,'30251d',n=4)
        for s in (-1,1):
            ell(s*.052,1.631,.141,.04,.027,.014,'232327')
    finish('Passer%d'%i)
save()

