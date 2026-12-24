# Buildings are modules, metres. Front toward Blender -Y / Godot +Z.
palette()
for a in [
 ('Anodized','6f7d88',.72,.42),('Saffron','db9733',.23,.53),('Signal','ffbf1e',.17,.384,.455),('Beacon','ff3421',.14,.37,2.14),('Concrete','9fa19f',.04,.79),
 ('Chalk','faeed3'),('Linen','e9e2cf'),('Pavement','847e76'),('Cobble','787573'),('Eaves','493536'),
 ('Rafter','6a4635'),('Tile','b65332'),('Terracotta','d56d40'),('Fired','a64332'),('Cap','8b3725'),
 ('Porcelain','fff6e8'),('Minaret','eabd7e'),('Nacre','f9d59c'),('Oyster','95bfbe'),('Oasis','15616a'),
 ('Summer','fac650'),('Seafarer','176f8d'),('Wave','51b7bf'),('Peach','ee8c71'),('Moss','496847'),
 ('Windows','476271',.14,.24),('NightPane','253645',.28,.23),('Snow','e1edf5'),('Firwood','a06638'),
 ('Bordeaux','962d33'),('Crimson','c84837'),('Crate','c39360'),('Wicker','d59c46'),('Tar','30383d'),
 ('Panel','767e7e',.54,.41),('CopperRoof','498b80',.38,.45),('HighCarbon','222837',.32,.36),
 ('BrightLime','d8ff32',.0,.35,.32),('Cherry','e84258',.08,.29,.23),('Capri','0e82c5',.04,.41),
 ('Highlight','32eee0',.09,.43,.62),('Ember','ffd07c',.03,.31,.4),('Bloom','c52e57'),
 ('Cinder','797063'),('LightCinder','a09884'),('DryStone','968261'),('DeepStone','5f554c'),
 ('Azure','203e64'),('Nut','322826'),('OrangePaint','ef633d'),('Cloud','f6fff7'),('Custard','ffde85')]:
    mat(*a)
def block(x,y,z,w,d,h,m,angle=0,bevel=0):
    box((x,y,z),(w,d,h),m,(0,0,angle) if angle else None,bevel)
def footing(width,depth,m='Cinder',x=0,y=0,top=.26,drop=2.36):
    block(x,y,top-drop*.5,width+.25,depth+.25,drop,m)
    block(x,y,top-.08,width+.37,depth+.37,.16,'LightCinder')
def gable(x,y,z,w,d,rise,m,roof,side=False,trim='Eaves',frieze=.38,rows=0):
    # Pitched gables. Side means the ridge runs perpendicular to the street.
    def p(a,b,c):return (x-b,y+a,z+c) if side else (x+a,y+b,z+c)
    for s in [-1,1]:
        mesh([p(s*w*.5,-d*.5,-.014),p(s*w*.5,d*.5,-.014),p(s*w*.5,0,rise)],[(0,1,2) if s>0 else (2,1,0)],m)
        slope=2*rise/d
        e=w*.5+frieze
        h=d*.5+frieze
        a=p(-e,h*s,-frieze*slope)
        b=p(e,h*s,-frieze*slope)
        c=p(e,0,rise)
        dd=p(-e,0,rise)
        mesh([a,b,c,dd],[(0,1,2,3) if s<0 else (3,2,1,0)],roof)
        beam(a,b,.14,.2,trim)
        for u in [-e,e]:
            beam(p(u,0,rise),p(u,h*s,-frieze*slope),.17,.17,trim)
        for j in range(rows):
            edge=(j+.5)*h/rows
            beam(p(-e,edge*s,rise-edge*slope+.014),p(e,edge*s,rise-edge*slope+.014),.036,.058,'Cap' if roof in ['Tile','Terracotta','Fired'] else 'Panel')
    beam(p(-w*.5-frieze,0,rise+.035),p(w*.5+frieze,0,rise+.035),.245,.153,trim)
def window(x,y,z,angle=0,w=1.18,h=1.49,accent='Oasis',light=True,shutters=False,flower=False):
    def b(ox,oy,oz,X,Y,Z,m):
        block(x+cos(angle)*ox-sin(angle)*oy,y+sin(angle)*ox+cos(angle)*oy,z+oz,X,Y,Z,m,angle)
    b(0,-.035,0,w+.217,.119,h+.221,'Porcelain')
    b(0,-.109,0,w,.053,h,'Windows' if light else 'NightPane')
    b(0,-.152,0,.066,.052,h,'Chalk')
    b(0,-.155,h*.192,w,.055,.059,'Chalk')
    b(0,-.137,-h*.5-.139,w+.39,.327,.153,'LightCinder')
    if shutters:
        for s in [-1.,1.]:
            b(s*(w*.696+.132),-.108,0,w*.373,.108,h+.114,accent)
            for j in [-1.,1.]:b(s*(w*.695+.132),-.171,j*h*.346,w*.381,.061,.077,'Eaves')
    if flower:
        b(0,-.305,-h*.5+.077,w+.103,.373,.245,'Cap')
        b(0,-.265,-h*.5+.249,w+.079,.33,.175,'Moss')
        for j in [-1,1,0]:b(j*w*.326,-.395,-h*.5+.296+.026*j,.213,.198,.24,'Bloom' if j else 'Summer')
def door(x,y,z,m,awning=False):
    block(x,y-.106,z+1.26,1.64,.163,2.52,'Porcelain')
    block(x,y-.206,z+1.179,1.296,.128,2.349,m)
    for j in [-1,1]:
        block(x+.267*j,y-.29,z+1.63,.41,.061,.894,'NightPane')
        block(x+.267*j,y-.294,z+.578,.409,.062,.711,'Eaves')
    block(x+.473,y-.347,z+1.115,.129,.121,.052,'Badge')
    block(x,y-.41,z-.115,2.117,.995,.24,'LightCinder')
    block(x,y-.69,z-.245,2.431,1.451,.14,'Cinder')
    if awning:
        for k in range(-3,4):
            box((x+k*.388,y-.754,z+2.889),(.389,1.619,.083),m if k%2 else 'Porcelain',(.289,0,0))
            block(x+k*.388,y-1.488,z+2.539,.39,.072,.289,m if k%2 else 'Porcelain')
def stack(x,y,z):
    block(x,y,z-.135,.923,.823,3.197,'DryStone')
    block(x,y,z+1.357,1.134,1.034,.293,'Porcelain')
    for s in [-1,1]:cyl((x+.202*s,y,z+1.449),(x+.202*s,y,z+1.961),.168,'Tile',8,.204)
def balcony(x,y,z,w,d):
    block(x,y-.49*d,z,w+.272,d+.179,.21,'LightCinder')
    for h in [.344,1.09]:
        block(x,y-d,z+h,w,.11,.096,'Eaves')
        for s in [-1,1]:block(x+w*.5*s,y-.5*d,z+h,.108,d,.081,'Eaves')
    n=max(5,int(w/.36))
    for i in range(n+1):block(x+(i/n-.5)*w,y-d,z+.547,.089,.118,1.09,'Eaves')
    for s in [-1,1]:
        beam((x+w*.368*s,y,z-1.137),(x+w*.368*s,y-d*.918,z-.1),.2,.152,'Rafter')
def fence(x,y,w,m='Chalk'):
    block(x,y,-.098,w,.353,1.719,m)
    block(x,y,.755,w,.416,.17,'LightCinder')
    for s in [-1.,1.]:
        block(x+w*.5*s,y,.101,.516,.516,1.975,'Cinder')
        block(x+w*.5*s,y,1.083,.591,.591,.148,'Chalk')
def home(id,x0,y0,w,d,floors,rise,m,trim,tile,side,variant):
    start('Settlements',id,(x0,y0,0))
    top=floors*3.275+.302
    part('Foundation')
    footing(w,d)
    part('Detail')
    block(0,0,top*.5,w,d,top,m)
    if variant==2:
        block(0,0,top-1.539,w+.115,d+.102,3.211,'Firwood')
    for floor in range(floors):
        z=floor*3.275+.302
        if floor>0:
            block(0,0,z,w+.276,d+.289,.22,'Chalk' if variant!=2 else 'Eaves')
        for sx in [-1,1]:
            for sy in [-1,1]:
                block(sx*(w*.5-.127),sy*(d*.5-.121),z+1.536,.358,.352,3.23,'Minaret' if variant==3 else ('Eaves' if variant==2 else 'Porcelain'))
        for j in [-1,1]:
            window(w*.312*j,-d*.5,z+1.762,w=min(1.398,w*.151),accent=trim,light=floor==0 or j<0,shutters=w>8.1,flower=variant==0 or (variant==1 and floor>0))
            window(w*.217*j,d*.5,z+1.74,pi,1.19,1.416,trim,j>0)
            for k in [-1,1]:
                window(j*w*.5,k*d*.233,z+1.859,j*pi/2,.94,1.358,trim,(j*k+floor)>0)
        if floor==0:
            door(0,-d*.5,z,trim,variant in [1,3])
        elif variant!=2:
            window(0,-d*.5,z+1.545,0,1.141,1.95,trim,True,False)
            balcony(0,-d*.5,z+.031,w*.325,1.089)
        else:
            window(0,-d*.5,z+1.46,0,1.19,2.371,trim,True)
            balcony(0,-d*.5,z+.106,w*.889,1.42)
            for k in [-2,-1,1,2]:
                block(k*w*.184,-d*.5-.176,z+1.613,.172,.18,3.17,'Eaves')
    gable(0,0,top,d if side else w,w if side else d,rise,m if variant!=2 else 'Firwood',tile,side,'Eaves' if variant==2 else 'Cap',.87 if variant==2 else .464,6)
    if side:
        window(0,-d*.5,top+rise*.372,0,.864,1.,trim,False)
    if variant!=3:stack(w*.289,-.33 if side else .638,top+rise*(.404 if side else .835))
    if variant in [0,2]:
        for j in [-1,1]:fence(w*.362*j,-d*.5-2.52,w*.449,'Crate' if variant==2 else m)
    if variant==3:
        for s in [-1,1]:
            cyl((s*w*.418,-.5*d-.3,.1),(s*w*.418,-.5*d-.3,top),.071,'Panel',6)
    finish()
def belltower():
    start('Settlements','Campana',(177,3,0))
    part('Trunk');footing(6.31,6.31)
    block(0,0,7.83,6.138,6.138,15.77,'Nacre')
    for x in [-2.822,2.822]:
        for y in [-2.822,2.822]:block(x,y,8.057,.599,.599,15.856,'Chalk')
    for h in [1.,9.077,15.39,16.083,21.78]:
        block(0,0,h,6.953,6.953,.424,'LightCinder')
    for i in range(4):
        a=i*pi*.5
        p=lambda x,d,z:(x*cos(a)-d*sin(a),d*cos(a)+x*sin(a),z)
        cyl(p(0,-3.023,12.31),p(0,-3.341,12.31),2.138,'Eaves',24)
        cyl(p(0,-3.347,12.31),p(0,-3.401,12.31),1.886,'Chalk',24)
        for j in range(12):
            q=j*2*pi/12
            beam(p(1.442*cos(q),-3.418,12.31+1.442*sin(q)),p(1.779*cos(q),-3.416,12.31+1.779*sin(q)),.147,.103,'Eaves')
        beam(p(0,-3.45,12.31),p(-.689,-3.45,13.029),.183,.123,'Eaves')
        beam(p(0,-3.46,12.31),p(1.28,-3.46,12.941),.142,.182,'Eaves')
        block(*p(2.639,-2.639,18.845),.965,.965,5.633,'Nacre')
        window(3.069*sin(a),-3.069*cos(a),6.74,a,1.119,2.251,light=False)
    door(0,-3.069,.34,'Oasis')
    lathe((0,0,18.863),(0,0,1),[(-1.47,1.43),(-1.19,1.16),(-.551,.836),(.458,.661),(1.03,.055)],'Badge',12)
    cyl((0,0,19.54),(0,0,21.71),.183,'Eaves')
    c=[(-3.704,-3.704,21.931),(3.704,-3.704,21.931),(3.704,3.704,21.931),(-3.704,3.704,21.931)]
    tip=(0,0,27.977)
    mesh(c+[tip],[(j,(j+1)%4,4) for j in range(4)],'CopperRoof')
    for j in range(4):
        beam(c[j],c[(j+1)%4],.268,.244,'Eaves')
        beam(c[j],tip,.143,.133,'Badge')
    ring((0,0,28.556),(0,1,0),.723,.093,'Badge',12,4)
    cyl((0,0,27.664),(0,0,29.728),.094,'Badge',6)
    finish()

