palette()
for k,c in [
    ('Bark','775038'),('OakBark','614736'),('SnowBark','958576'),('Leaf','568832'),('Bud','7fa632'),('LightLeaf','98b933'),
    ('SilkLeaf','a4bc58'),('ShadeLeaf','345e2b'),('Wood','9b7948'),('DryLeaf','b47e22'),('Needle','236049'),
    ('FirDark','133e34'),('Pine','357056'),('MistPine','62836e'),('Frost','e3eaf4'),('Cypress','446f2f'),
    ('Cacti','518855'),('Spines','8cb96a'),('PalmLeaf','59873d'),('PalmTip','98b347'),('Coconut','5d391e'),
    ('Blossom','f79797'),('Petal','fef2d6'),('Sprout','658b31'),('Grass','7ea430'),('Straw','d4a442'),('Wheat','ffcd5a'),
    ('Stand','94aa4a'),('Ochre','be6631'),('Shale','636369'),('Flint','828284'),('Lichen','716d58'),('StoneTop','b6aa8d'),
    ('SandTop','e29955'),('SandRed','8c422b'),('Flower','f8d026'),('Iris','9e72da'),('CoralBud','ee5031')]:
    mat(k,c,0.0,.867)
plants=[]
def begin(id):
    i=len(plants)
    plants.append(id)
    start('Nature',id,(-45.+(i%6)*9,32.+10*(i//6),0))
    part('Detail')
def done():
    finish()
    for ob in coll.objects:
        if ob.name.endswith('__Distance'):ob.hide_set(True)
def vec(x,y,z=0):return Vector((x,y,z))
def ray(theta):return vec(cos(theta),sin(theta))
def crown(o,sz,m,jitter=.221,seed=1,n=6,layers=3):
    ellip(o,sz,m,n,layers,seed,jitter)
def oak(id,narrow,bloom):
    begin(id)
    R=random.Random(531+narrow)
    trunk=(0,0,4.7+narrow*2)
    cyl((0,0,-.566),(.04,.14,2.6),.355,'OakBark',7,.218)
    cyl((.04,.14,2.41),trunk,.23,'Bark',6,.11)
    for i in range(5):
        a=i*1.256
        cyl(ray(a)*.744+vec(0,0,-.25),(0,0,.56),.116,'OakBark',4,.239,False,False)
    for i in range(13):
        a=2.399*i
        th=i/12.
        radius=(1-th)**.54*2.48*(1.-.62*narrow)
        pt=ray(a)*radius+vec(R.uniform(-.36,.36),R.uniform(-.33,.33),3.83+th*(3.66+4.2*narrow))
        if i<9:cyl((.014,.07,1.81+th*3.74),pt,.169-th*.08,'Bark',5,.062,False,False)
        m=(['ShadeLeaf','Leaf','Bud','LightLeaf','SilkLeaf'] if not bloom else ['Leaf','Blossom','Blossom','Petal','Blossom'])[min(4,int(th*4.21+R.uniform(-.43,.67)))]
        size=R.uniform(.955,1.415)*(1-.37*narrow)
        crown(pt,(size*1.44,size*1.35,1.57+.49*narrow),m,.286,i+31)
        for j in range(2):
            v=pt+ray(a+(j-.5)*1.37)*size*1.041+vec(0,0,-.44+j*.99)
            crown(v,(.67*size,.76*size,.787),m if j==0 else ('Bud' if not bloom else 'Blossom'),.37,i+81+j,n=5,layers=2)
    part('Distance')
    cyl((0,0,-.7),(.02,0,4.5),.262,'Bark',4,.161,False,False)
    if narrow:crown((0,0,6.7),(1.843,1.77,5.76),'Cypress',.175,129,5,4)
    else:
        for j in range(3):
            x=ray(j*2.15)*1.39+vec(0,0,5.09+j*.806)
            crown(x,(2.68,2.6,2.76),['Leaf','Bud','LightLeaf'][j] if not bloom else 'Blossom',.17,153+j,5,2)
    done()
def pine(id,snow):
    begin(id)
    cyl((0,0,-.87),(.02,0,12.7),.27,'Bark' if not snow else 'SnowBark',7,.046)
    R=random.Random(19)
    for j in range(7):
        H=2.14+j*1.452+R.uniform(-.184,.242)
        r=2.731-.291*j+R.uniform(-.187,.18)
        count=10 if j<=4 else 7
        A=j*2.4
        def ringverts(t,f):
            return [ray(A+k*2*pi/count)*r*f*R.uniform(.764,1.213)+vec(0,0,t+R.uniform(-.303,.303)) for k in range(count)]
        lo=ringverts(H,1)
        hi=ringverts(H+.985,.585)
        def b(i):return (i+1)%count
        base=vec(0,0,H+.455)
        for a in range(count):
            m=['FirDark','Needle','Pine','MistPine'][min(3,j//2+(1 if a%4==1 else 0))]
            top=vec(0,0,H+2.978-j*.079)
            need_snow=snow and (a+2*j)%4!=0
            mesh([lo[a],lo[b(a)],hi[b(a)],hi[a]],[(0,1,2,3)],'Frost' if need_snow else m)
            mesh([hi[a],hi[b(a)],top],[(0,1,2)],'Frost' if snow else m)
            mesh([lo[b(a)],lo[a],base],[(0,1,2)],'FirDark')
            if j<=5 and (a+j)%3!=2:
                tip=lo[a]+ray(A+a*2*pi/count)*R.uniform(.12,.63)+vec(0,0,R.uniform(-.844,-.205))
                mesh([lo[a],hi[a],lo[b(a)],tip],[(0,1,3),(3,1,2)],'Frost' if need_snow else m)
                mid=hi[a].lerp(tip,.7)
                d=ray(A+a*2*pi/count+pi/2)*.34
                mesh([mid-d,hi[a],mid+d,tip+vec(.128,-.049,-.207)],[(0,1,3),(2,3,1)],'Pine' if j>=3 else 'Needle')
        if j<=2:
            for a in range(0,count,3):cyl((0,0,H+.321),lo[a],.087,'Bark',4,.025,False,False)
    part('Distance')
    cyl((0,0,-.7),(0,0,4.63),.22,'Bark',4,.14,False,False)
    for j in range(4):
        h=2+j*2.732
        cyl((0,0,h),(0,0,h+5.11-j*.41),2.84-.521*j,'Frost' if j>=0 and snow else ['FirDark','Needle','Pine','MistPine'][j],6,.026,False,False)
    done()
def palm():
    begin('DatePalm')
    tip=vec(0,0,0)
    for i in range(10):
        start=vec(.017*i*i,0,.93*i-.56)
        tip=vec(.017*(i+1)**2,0,.93*(i+1)-.56)
        cyl(start,tip,.35-i*.013,'Bark' if i%2 else 'Wood',8,.285-i*.012,False,False)
    for i in range(15):
        a=i*2.4;phase=i/14
        d=ray(a);side=ray(a+pi/2)
        n=5
        def stem(t):return tip+d*t*(4.637-phase*1.44)+vec(0,0,(3.97+phase*2.11)*t-(6.558-phase*2.89)*t*t)
        for k in range(n):
            l=stem(k/n);r=stem((k+1)/n)
            for s in [-1,1]:
                v=side*.699*s
                w=sin((k+.84)/5*pi)**.45
                leaf=l+v*w+d*.485+vec(0,0,-.317*w)
                end=r+v*w*.738+d*.447+vec(0,0,-.525*w)
                quad(l,r,end,leaf,'PalmLeaf' if (i+k)%3 else 'PalmTip')
                if k%2==1:mesh([r,end,end+d*.285+vec(0,0,-.116)],[(0,1,2)],'PalmLeaf')
    for i in range(5):crown(tip+ray(i*1.534)*.361+vec(0,0,-.342),(.252,.244,.353),'Coconut',.08,i,5,3)
    part('Distance')
    cyl((0,0,-1),tip,.295,'Bark',5,.2,False,False)
    for i in range(9):
        d=ray(i*2.4)
        r=ray(i*2.4+pi/2)*.883
        q=tip+d*1.958+vec(0,0,.708)
        end=tip+d*4+vec(0,0,i*.38-2.34)
        mesh([tip,q-r,q+r,end],[(0,1,2),(1,3,2)],'PalmLeaf' if i%2 else 'PalmTip')
    done()
def cactus():
    begin('Saguaro')
    for i,(x,y,h) in enumerate([(0,0,5.33),(.991,.283,3.71),(-.812,.24,4.43),(-.41,-.63,2.316)]):
        low=1.2+.474*(i%3) if i else -.677
        w=.182 if i else .269
        if i:
            cyl((0,0,low-.189),(x,y,low+.08),w,'Cacti',7,w*.871)
            crown((x,y,low+.025),(w,w,.206),'Cacti',.06,i,7,3)
        cyl((x,y,low),(x,y,h),w,'Cacti',8,w*.824)
        crown((x,y,h),(w*.833,w*.833,w*1.22),'Cacti',.05,i,8,3)
        for j in range(4):
            a=ray(j*pi*.5)
            cyl(vec(x,y,low)+a*w,vec(x,y,h)+a*w*.819,.019,'Spines',3,.011,False,False)
        if i%2==1:crown((x,y,h+.199),(.11,.112,.126),'CoralBud',.2,i,6,2)
    part('Distance')
    cyl((0,0,-.7),(0,0,5.52),.27,'Cacti',5,.214,False,False)
    for s in [-1,1]:
        cyl((0,0,1.57),(s*.84,0,2.09),.19,'Cacti',4,.18,False,False)
        cyl((s*.84,0,2.),(s*.84,0,4.+s*.39),.18,'Cacti',4,.15,False,False)
    done()
oak('Maple',False,False)
oak('Lombardy',True,False)
oak('Almond',False,True)
pine('Spruce',False)
pine('Frostpine',True)
palm()
cactus()
save()
group_photo('tree_stand',[(id,-22.+j*7.13,(-1 if j%2==0 else 1),1) for j,id in enumerate(plants)],52.,5.,.05,.128)

