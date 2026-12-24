def logo(x,y,z,k):
    def p(u,v,dp=0):return (x+(u-64)*k, y-dp*k, z+(64-v)*k)
    cyl(p(86,40),p(86,40,2),23*k,'OrangePaint',20)
    for v in [[(14,94),(54,27),(68,27),(38,79)],[(14,94),(38,79),(78,79),(84,94)],[(84,94),(78,79),(100,46),(116,46)]]:
        quad(*(p(*w,3) for w in v),'BrightLime')
    quad(p(54,69,4),p(72,39,4),p(84,49,4),p(73,69,4),'Cloud')
def truss(x,y,z,w,d,h,vertical=True):
    p=lambda s,t,l:(x+s*w,y+t*d,z+l*h) if vertical else (x+l*w,y+t*d,z+s*h)
    n=int((h if vertical else w)*.79)
    for j in range(n):
        a=j/n;b=(j+1)/n
        for s in [-.5,.5]:
            beam(p(s,-.5,a),p(-s,-.5,b),.103,.09,'Panel')
            beam(p(s,-.5,a),p(s,.5,b),.084,.079,'Panel')
    for s in [-.5,.5]:
        for t in [-.5,.5]:beam(p(s,t,0),p(s,t,1),.126,.153,'Anodized')
def stage():
    start('Festival','Amp',(93,-80,0))
    part('Shell')
    footing(23,11,'HighCarbon',top=1.317,drop=3.071)
    block(0,1.872,5.723,19.437,6.764,8.836,'Graphite')
    block(0,-1.694,6.871,16.542,.45,7.836,'Deep')
    logo(0,-2.166,7.159,.0867)
    block(0,-3.633,2.336,10.831,1.678,2.327,'HighCarbon',bevel=.212)
    for i in range(22):
        h=1.366*(.529+sin(i*3.987)*.216+cos(i*1.468)*.226)
        block((i-10.5)*.449,-4.495,1.631+h*.5,.285,.106,h,'Cherry' if i%2 else 'Highlight')
    for s in [-1,1]:
        truss(s*10.527,-5.076,1.239,1.074,1.02,11.463)
        truss(s*10.527,4.968,1.239,1.074,1.02,10.671)
        for i in range(4):
            x=s*(6.356+.867*i)
            beam((x-2.419*s,-2.135,3.573),(x+.38*s,-2.135,10.105),.493,.34,'Highlight' if i%2 else 'BrightLime')
        for i in range(3):
            x=8.253*s
            z=2.771+i*2.852
            block(x,-4.152,z,2.184,1.994,2.81,'HighCarbon',bevel=.135)
            cyl((x,-5.224,z),(x,-5.159,z),.897,'Deep',16)
            ring((x,-5.212,z),(0,1,0),.773,.055,'Panel',16,4)
            cyl((x,-5.258,z),(x,-5.175,z),.413,'Satin',12,.562)
        for k in range(3):
            x=s*(10.911+1.752*k)
            z=[19.977,17.621,14.892][k]
            m=['Cherry','BrightLime','Highlight'][k]
            beam((x,-3.831,-1.136),(x+s*3.612,0,z),1.662,1.444,'HighCarbon')
            beam((x,-4.709,1.191),(x+s*3.612,-.93,z-.255),.84,.29,m)
        for k in range(9):
            x=(k+.614)*1.139*s
            cyl((x,-5.931,11.961),(x,-6.429,11.787),.349,'Graphite',8)
            cyl((x,-6.429,11.787),(x,-6.561,11.728),.293,'Ember' if k%3 else 'Highlight',8)
    truss(-11.041,-5.066,12.387,22.082,1.077,.874,False)
    box((0,0,12.32),(23.37,11.847,.371),'Chalk',(-.101,0,0))
    block(0,-5.621,.958,23.036,.518,.252,'Cherry')
    finish()
def marquee():
    start('Festival','Marquee',(118,-80,0))
    part('Detail')
    # Scalloped tent roof with alternating panel seams.
    for j in range(4):
        a=j*pi*.5
        def p(u,v):
            k=(1-v)
            x=(u-.5)*10.149*k
            y=-5.074*k
            z=4.291+4.639*v*v-.854*sin(pi*u)*k+.711*v
            return (x*cos(a)-y*sin(a),x*sin(a)+y*cos(a),z)
        for i in range(8):
            u=i/8;v=(i+1)/8
            for k in range(5):
                b=k/5;c=(k+1)/5
                quad(p(u,b),p(v,b),p(v,c),p(u,c),'Cloud' if i not in [0,7] else 'BrightLime')
            low=lambda u:tuple(Vector(p(u,0))-Vector((0,0,.647)))
            quad(p(u,0),p(v,0),low(v),low(u),'HighCarbon')
            beam(low(u),low(v),.133,.106,'Highlight')
        x,y,z=p(0,0)
        cyl((x,y,-1.716),(x,y,z+.279),.103,'Satin',7)
    cyl((0,0,8.416),(0,0,11.073),.067,'HighCarbon',6)
    mesh([(0,0,11.063),(0,0,9.574),(2.053,.243,10.377)],[(0,1,2)],'Cherry')
    finish()
def fin():
    start('Festival','Monolith',(136,-80,0))
    part('Detail')
    block(0,0,.31,3.618,2.449,2.857,'HighCarbon',bevel=.25)
    block(0,0,7.547,3.346,1.821,13.41,'HighCarbon',bevel=.181)
    for s in [-1,1]:
        for i in range(3):
            a=3.615+1.544*i
            beam((-1.396,.986*s,a-1.144),(1.412,.986*s,a+.681),.638,.265,'BrightLime' if i else 'Cherry')
        block(s*1.66,0,8.861,.133,1.667,10.413,'Highlight')
    logo(0,-1.021,11.688,.028)
    cyl((.659,1.018,12.175),(.659,1.094,12.175),.584,'Cherry',16)
    for j in range(2):
        beam((-.578+.622*j,1.082,10.925),(.232+.622*j,1.082,12.37),.229,.164,'BrightLime')
    finish()
def banner(id,m,x):
    start('Festival',id,(x,-80,0))
    part('Detail')
    cyl((0,0,-1.),(0,0,8.571),.082,'Graphite',8,.061)
    tube([(0,0,8.453),(.226,.029,8.869),(.604,.078,9.037),(1.369,-.066,8.988)],.061,'Panel',6)
    def p(i,u):
        t=i/10
        return (u*(1.146+.218*t),(.129*sin(t*6.5)+.136*sin(11.*t*u))*u,2.268+t*(6.368+.384*u)+.145*sin(u*3.044))
    for i in range(10):
        for k in range(3):
            a=k/3;b=(k+1)/3
            quad(p(i,a),p(i,b),p(i+1,b),p(i+1,a),'HighCarbon' if i in [2,5,6,7] else m)
    for y in [-.324,.324]:
        beam((.256,y,5.659),(.836,y,7.004),.22,.093,'Cloud')
        beam((.608,y,5.635),(1.172,y,7.004),.178,.084,m)
    finish()
def balloon():
    start('Festival','Voyager',(162,-80,0))
    part('Detail')
    profile=[(2.968,1.118),(4.322,1.518),(7.678,4.623),(10.492,6.611),(13.733,7.62),(16.167,7.84),(19.266,7.137),(21.699,5.686),(23.144,3.886),(24.063,1.741),(24.194,.066)]
    n=16
    for i in range(n):
        angle=i*2*pi/n
        for j in range(len(profile)-1):
            for k in range(2):
                def p(q,r):
                    a=angle+pi*r/n
                    z,d=profile[q];d*=1.041 if r==1 else 1
                    return (cos(a)*d,sin(a)*d,z)
                m=['Cherry','Cherry','OrangePaint','Custard','Chalk','BrightLime','Wave','Capri'][i%8]
                if j in [1,6,7]:m='Azure' if j!=6 else 'HighCarbon'
                quad(p(j,k),p(j,k+1),p(j+1,k+1),p(j+1,k),m)
    for x in [-.89,.89]:
        for y in [-.81,.81]:
            cyl((x,y,1.186),(x,y,3.531),.049,'Eaves',4)
    block(0,0,.699,2.131,1.804,1.392,'Crate',bevel=.214)
    block(0,0,1.376,2.226,1.927,.182,'Eaves')
    cyl((0,0,2.154),(0,0,3.741),.223,'Ember',7,.618)
    finish()
def gull():
    start('Nature','Gull',(173,-80,0))
    part('Body')
    ellip((0,0,0),(.111,.419,.115),'Chalk',7,4)
    ellip((0,.264,.074),(.103,.122,.112),'Porcelain',6,3)
    cyl((0,.356,.065),(0,.546,.052),.057,'Summer',5,.019)
    quad((-.143,-.552,.066),(.123,-.56,.051),(.079,-.221,0),(-.064,-.224,0),'Chalk')
    for s in [-1,1]:
        data=[(.012,.152,-.226,.023),(.336,.24,-.217,.183),(.679,.072,-.219,.106),(.962,-.211,-.322,.006),(1.076,-.38,-.411,-.117)]
        for j in range(4):
            a,b,c,d=data[j];u,v,w,q=data[j+1]
            quad((a*s,b,d),(a*s,c,d),(u*s,w,q),(u*s,v,q),'Cloud' if j<2 else 'Graphite')
    finish()
stage();marquee();fin();banner('FinGold','BrightLime',141);banner('FinRed','Cherry',145)
balloon();gull();save()
group_photo('venue',[('Amp',-9,3,1.),('Monolith',10,0,1.),('Marquee',18,-4,1.),('FinRed',-23,-9,1.),('FinGold',-18,-9,1.),('Voyager',25,14,.79,4.)],67.,10.,.087,.266)
group_photo('gull',[('Gull',0,0,1.,.682)],2.62,.555,.289,.361)

