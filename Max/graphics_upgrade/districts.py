from geometry import *
from nature import leaf
random.seed(411)
R=random.uniform
pick=random.choice
urban={}
cream='dbc6a0'
iron='393c37'
black='1d2424'
def sign(m,i,x,y,z,w,h):
    u,vv=i%4,i//4
    m.box((x,y,z-.084),(w+.064,h+.064,.148),'37332c',3)
    m.face([(x-w/2,y-h/2,z),(x+w/2,y-h/2,z),(x+w/2,y+h/2,z),(x-w/2,y+h/2,z)],'ffffff',9,[((u+a)/4,(vv+b)/8) for a,b in [(.002,.998),(.998,.998),(.998,.002),(.002,.002)]])
def pane(m,x,y,z,w,h,c,ornate=False):
    m.box((x,y,z+.046),(w+.18,h+.18,.135),c,3)
    m.box((x,y,z+.11),(w,h,.074),'162021')
    m.box((x,y,z+.151),(w-.15,h-.12,.023),pick(['394847','435454','4d5e60','5b6661']),10)
    m.box((x,y,z+.174),(.052,h,.05),c,3)
    for yy in ([y-.31,y+.39] if ornate else [y+.138]):
        m.box((x,yy,z+.176),(w,.048,.045),c,3)
    m.box((x,y-h*.5-.066,z+.141),(w+.38,.145,.32),c,3)
    if ornate:
        m.box((x,y+h*.5+.127,z+.086),(w+.34,.116,.32),c,3)
        m.box((x,y+h*.5+.229,z+.114),(w+.48,.114,.34),c,3)
def awning(m,x,y,z,w,c,striped=True):
    count=13 if striped else 1
    for j in range(count):
        a,b=x-w/2+w*j/count,x-w/2+w*(j+1)/count
        fabric=cream if j%2 else c
        m.face([(a,y-.73,z+1.63),(b,y-.73,z+1.63),(b,y,z),(a,y,z)],fabric,3)
        m.box(((a+b)*.5,y-.858,z+1.63),(b-a,.261,.047),fabric,3)
    for s in [-1,1]:
        X=x+s*w*.5
        m.tube((X,y-1.6,z),(X,y-.81,z+1.61),.019,iron,k=4)
        m.face([(X,y-.75,z+.041),(X,y-.75,z+1.61),(X,y,z+.041)],c,3)
def house(style,version,width=15.15):
    m=Mesh()
    W=width*.5
    depth=4.7
    village=style==2
    palm=style==0
    ruined=style==3
    height=(3.88+3.09*([1,0,1,1,2,1][version] if ruined or palm else [1,2,1,2,2,1][version]))
    col=pick([['efa783','7dbbb0','e6ca9d','dec3aa','b9a375','95bac1'],['af644a','b37355','915744','c47b62','be9264','b48762'],['d8b890','eed3a5','e4c691','ddb182','b99a79'],['865041','6d4838','665347','835247','80726a','78635a']][style])
    mat=3 if palm else ((2 if version%2==0 else 3) if village else (12 if ruined and version in [2,3] else 1))
    frame=pick(['c0ba99','e5dcc1','6d5f48','6b6654']) if not ruined else '656054'
    shop=pick(['354d46','4a3931','2c3330','664638','29565b','5b3030']) if not ruined else '453f37'
    sign_id=style*8+version
    m.box((0,(height-1.8)*.5,0),(width,height+1.8,depth*2),col,mat)
    m.box((0,.15,0),(width+.17,1.035,depth*2+.18),'8c8172',2)
    for y,h,extrude,color in [(3.67,.17,.22,frame),(height-.33,.094,.1,frame),(height,.24,.31,frame),(height+.16,.116,.39,shop)]:
        m.box((0,y,0),(width+extrude*2,h,depth*2+extrude*2),color,3)
    for x in [-W+.164,W-.164]:
        m.box((x,height*.51,depth+.07),(.302,height,.23),scale(col,.75),mat)
        m.tube((x+.1,-.38,depth+.37),(x+.1,height,depth+.37),.061,iron,7,7)
        for y in (1.3,3.54,6.1):
            if y<height:m.tube((x+.1,y,depth+.37),(x+.1,y+.11,depth+.37),.074,iron,7,6)
    if village or (ruined and version==3):
        roof=pick(['774636','755046','785339','694e42'])
        for s in [-1,1]:
            x=s*(W+.46)
            m.face([(x,height,-5.24),(x,height,5.24),(x,height+3.8,0)],col,mat)
            m.face([(-W-.52,height+.12,5.26*s),(W+.52,height+.12,5.26*s),(W+.52,height+3.84,0),(-W-.52,height+3.84,0)],roof,14)
            m.box((s*W*.63,height+2.86,-1.73),(.8,3.22,.84),scale(col,.72),1)
            m.box((s*W*.63,height+4.42,-1.73),(.98,.234,1.),frame,2)
        m.tube((-W-.54,height+3.84,0),(W+.54,height+3.84,0),.16,roof,14)
    else:
        for j in range(23):
            m.box((-.94*W+1.88*W*j/22,height-.174,depth+.166),(.186,.344,.19),frame,3)
        m.box((0,height+.222,0),(width,.08,depth*2),'534d48',3)
        m.box((W*.46,height+.7,0),(3.1,1.12,2.1),'776f61',12)
        if ruined:m.box((W*.61,height+.98,1.47),(.92,2.113,.97),col,1)
    for level in range(round((height-3.88)/3.09)):
        y=5.163+level*3.09
        for j in range(5):
            x=(j-2)*(width*.184)
            pane(m,x,y,depth,1.195,1.822,frame,style==1)
            if village:
                for s in [-1,1]:
                    m.box((x+s*.997,y,depth+.105),(.525,1.935,.12),shop,12)
                    for dy in [-.79,.79]:m.box((x+s*.997,y+dy,depth+.18),(.53,.07,.065),shop)
                if (level+version+j)%3:
                    m.box((x,y-1.029,depth+.336),(1.24,.216,.32),'955139',3)
                    for dx in [-.36,0,.36]:leaf(m,(x+dx,y-.974,depth+.46),(.716,.475),0.,7,'ffffff',.21)
            if palm and (version%2==1 or version==4):
                m.box((x,y-1.01,depth+.483),(2.65,.13,1.195),cream,3)
                for k in range(9):m.box((x-1.23+k*.305,y-.574,depth+1.),(.031,.88,.036),iron)
                m.box((x,y-.128,depth+1.),(2.6,.049,.043),iron)
    for j in range(3):
        x=(j-1)*width*.299
        m.box((x,1.835,depth+.104),(width*.293,3.38,.161),shop,3)
        if j==1:
            pane(m,x,1.55,depth+.2,1.48,2.65,shop)
            m.box((x+.39,1.17,depth+.419),(.044,.478,.048),cream,7)
            m.box((x,.12,depth+.32),(2.38,.211,.76),'988976',2)
            for s in [-1,1]:pane(m,x+s*1.418,1.74,depth+.22,.644,2.116,shop)
        else:
            pane(m,x,1.808,depth+.19,3.72,2.277,shop)
            for xx in [x-1.184,x+1.184]:m.box((xx,1.77,depth+.356),(.06,2.26,.062),shop,3)
        for u in [-1,1]:
            m.box((x+u*2.091,1.701,depth+.247),(.161,3.39,.31),shop,3)
        if not ruined and j!=1 and version%3!=1:
            awning(m,x,3.432,depth+.47,4.242,shop,(version+j)%4==0)
    sign(m,sign_id,0,3.53,depth+.537,4.83,1.08)
    if palm:
        x=W-1.27
        m.box((x,3.5,6.8),(.145,7.23,.145),iron,7)
        sign(m,sign_id,x,6.62,6.96,4.03,1.13)
        m.box((-.755*W,height*.53,depth+.21),(.68,height*1.07,.399),shop,3)
    if ruined:
        for j in range(6):
            x=pick([-1,1])*R(W*.51,W*.96)
            for u in range(random.randint(4,9)):
                leaf(m,(x+R(-.26,.26),u*.677,depth+R(.41,.6)),(R(.91,2.3),R(1.05,1.68)),R(-.25,.25),pick([0,1,4]),'899c74',.18)
        for j in range(3):m.box((4.3,1.28+j*.41,depth+.44),(3.8,.24,.099),'877862',5)
    return m
for style in range(4):
    for k in range(6):urban['Block%d%d'%(style,k)]=house(style,k)
m=Mesh()
m.box((0,8.,0),(5.5,20,5.5),'dbc598',2)
for y in [12.4,17.1,18.1]:
    m.box((0,y,0),(6,.33,6),'967e67',2)
for s in [-1,1]:
    for x in [-.69,.69]:
        m.box((x,15,2.78*s),(.873,2.55,.22),black,12)
        m.box((2.78*s,15,x),(.22,2.55,.873),black,12)
m.tube((0,18,0),(0,28,0),4.13,'454b4d',14,8,.084)
m.tube((0,27.7,0),(0,30,0),.05,iron,7)
m.tube((-.61,29.3,0),(.61,29.3,0),.05,iron,7)
urban['Steeple']=m
# Lamp post and overhead line pole.
m=Mesh()
for y,t,r in [(-.32,.19,.28),(.19,.89,.144),(.89,4.64,.077),(4.64,4.91,.198),(4.91,5.31,.239)]:
    m.tube((0,y,0),(0,t,0),r,iron,7,8,end=.196 if y==4.64 else r*.82)
m.ball((0,5.483,0),(.284,.369,.284),'fce4b8',8)
m.tube((0,5.75,0),(0,5.98,0),.376,iron,7,8,.046)
urban['Lamp']=m
m=Mesh()
m.tube((0,-.6,0),(0,9.731,0),.157,'bc9e79',5,9,.11)
for h in (7.72,9.32):
    m.box((0,h,0),(2.986,.16,.133),'907454',5)
    for x in (-1.364,-.754,.754,1.364):m.tube((x,h,0),(x,h+.282,0),.085,'354141',7)
m.tube((0,6.4,.299),(0,7.23,.299),.236,'959188',7)
urban['Pole']=m

# Sidewalk furniture
m=Mesh()
for x in [-.84,.84]:
    m.box((x,.25,0),(.081,.51,.42),iron,7)
    m.box((x,.716,-.225),(.069,.634,.064),iron,7)
for i in range(4):
    m.box((0,.456,-.185+.124*i),(1.98,.058,.111),'b68859',5)
    m.box((0,.59+.119*i,-.212),(1.98,.109,.045),'b68859',5)
urban['Seat']=m
m=Mesh()
m.tube((0,0,0),(0,1.02,0),.274,'47554a',7,12)
for i in range(5):m.tube((0,.19*i,0),(0,.19*i+.036,0),.295,'43443b',7,12)
m.tube((0,1.,0),(0,1.05,0),.328,iron,7,12)
urban['Bin']=m
m=Mesh()
m.tube((0,0,0),(0,2.38,0),.044,'867661',7)
m.tube((0,2.184,0),(0,2.824,0),1.68,'e5cc98',3,10,.04)
m.tube((0,.78,0),(0,.853,0),.621,cream,3,14)
for s in (-1,1):
    for x in (-.16,.16):
        for z in (-.17,.17):m.box((s*.867+x,.239,z),(.041,.47,.041),iron,7)
    m.box((s*.857,.467,0),(.427,.064,.465),'7d5542',3)
    m.box((s*1.061,.722,0),(.054,.497,.427),'7d5542',3)
urban['Terrace']=m
# People in mid-stride. Separate silhouettes and garment colours.
for k in range(9):
    m=Mesh()
    skin=pick(['c18867','79472d','c89572','d3ab8a','86593f'])
    shirt=pick(['f1dfca','34617a','a75840','7b3338','9c9463','456969','cfaca1'])
    pants=pick(['22282e','2b3b4e','8f8067','6b6656','424b51'])
    hair=pick(['281d1b','442d20','262321','634432','c18d59'])
    step=R(.12,.29)
    for s in [-1,1]:
        foot=(s*.113,.078,s*step)
        knee=(s*.106,.494,step*s*.55-.08)
        m.tube(foot,knee,.056,pants,k=8,end=.082)
        m.tube(knee,(s*.096,.871,0),.087,pants,k=8,end=.096)
        m.ball((foot[0],.066,foot[2]-.064),(.076,.056,.146),'2a2927')
        elbow=(s*.247,1.097,-step*s*.41)
        m.tube((s*.186,1.405,0),elbow,.089,shirt,end=.057)
        wrist=(s*.252,.896,-step*s-.09)
        m.tube(elbow,wrist,.058,skin,end=.041)
        m.ball(wrist,(.048,.088,.054),skin)
    m.ball((0,.868,.01),(.189,.16,.148),pants)
    m.grid([[ (cos(t)*x,height,-sin(t)*z) for t in np.arange(10)*pi/5] for x,height,z in [(.197,.832,.148),(.17,1.12,.129),(.22,1.361,.137),(.208,1.439,.116),(.088,1.494,.09)]],shirt,wrap=True)
    m.tube((0,1.42,0),(0,1.63,-.019),.066,skin)
    m.ball((0,1.648,-.028),(.108,.144,.114),skin)
    m.ball((0,1.728,.004),(.115,.101,.121),hair)
    if k%3==0:m.ball((0,1.596,.058),(.129,.222,.103),hair)
    m.ball((0,1.63,-.141),(.018,.021,.022),skin)
    urban['Local'+str(k)]=m
# Common vehicle mesh with actual tapered cabin, body crease, bumpers and lamp units.
for i,tag in enumerate(['Mini','Van','Ute','Park0','Park1','Park2','Park3','Park4','Park5']):
    m=Mesh()
    w,L,H=[(.84,1.91,1.46),(.954,2.53,2.067),(.935,2.45,1.719),(.88,2.28,1.392),(.929,2.419,1.54),(.8,1.79,1.47),(.92,2.31,1.449),(.924,2.46,1.6),(.872,1.976,1.467)][i]
    col=['6f8687','c4bcb0','875b43','414c4e','cec7bf','889383','53302a','82735f','425365'][i]
    for s in [-1,1]:
        for q in [-1,1]:
            z=q*L*.632
            m.tube((s*(w-.2),.309,z),(s*(w+.014),.309,z),.313,'161716',0,16)
            m.tube((s*w,.309,z),(s*(w+.023),.309,z),.207,'857e73',7,14)
            m.tube((s*w,.309,z),(s*(w+.028),.309,z),.102,'3d3f41',7,10)
    p=.922 if i!=1 else 1.15
    # Loft the belt, curved glazing and roof together, with different
    # wheelbases, roof profiles and overhangs for each type of traffic.
    def hoop(y,width,a,b,t):
        x=width*w
        rad=min(x*.26,t*L)
        pts=[]
        for sx,sz,limit,start in [(1,1,b,0),(-1,1,b,pi/2),(-1,-1,a,pi),(1,-1,a,3*pi/2)]:
            center=(sx*(x-rad),limit*L-sz*rad)
            for dr in np.arange(4)*pi/6:
                angle=start+dr
                pts.append((center[0]+rad*cos(angle),y,center[1]+rad*sin(angle)))
            if sx==sz:
                pts.append((0,y+.016,limit*L+sz*.032))
            else:
                pts.append((sx*(x+.021),y,(a+b)*L*.5))
        return v(pts)
    back=[.899,.946,.05,.79,.721,.94,.71,.912,.86][i]
    is_wagon=i in (1,5,7)
    roof_tail=back*(.93 if is_wagon else [.61,.91,.26,.432,.624,.913,.543,.92,.73][i])
    roof_nose=[-.197,-.368,-.287,-.138,-.171,-.213,-.155,-.266,-.224][i]
    bottom=[hoop(y,x,-l,l,.083) for y,x,l in [(.191,.838,.887),(.288,.933,.969),(.377,.993,.996),(.447,.987,.996),(.59,.971,1.),(p-.132,1,.989),(p-.065,.994,.968),(p-.023,.954,.941),(p,.923,.926)]]
    glass=hoop(p+.015,.883,-.583,back,.074)
    top=hoop(H-.103,.722,roof_nose,roof_tail,.078)
    m.grid(bottom+[glass],col,13,flip=True,wrap=True)
    mid=glass*.49+top*.51
    mid[:,0]*=1.032
    mid[:,1]+=.017
    m.grid([glass,.92*glass+.08*mid,mid,.91*top+.09*mid,top],'455357',15,flip=True,wrap=True)
    roof=[top,hoop(H-.071,.73,roof_nose-.013,roof_tail+.013,.083),hoop(H-.042,.709,roof_nose+.002,roof_tail-.003,.09),hoop(H-.019,.648,roof_nose+.022,roof_tail-.022,.106),hoop(H,.526,roof_nose+.071,roof_tail-.06,.124)]
    m.grid(roof,col,13,flip=True,wrap=True)
    for outline,cc,num in [(roof[-1],col,13),(bottom[0],'141519',0)]:
        center=np.mean(outline,axis=0)
        center[1]+=.013
        for n in range(20):m.face([outline[n-1],center,outline[n]],cc,num)
    for ring,rad in [(glass,.014),(top,.012)]:
        for j in range(20):m.tube(ring[j-1],ring[j],rad,'b5afa2',7,4,cap=False)
    for j in (1,2,7,8,11,12,17,18):
        for a,b in [(glass,mid),(mid,top)]:m.tube(a[j],b[j],(.041 if j<10 else .025),col,13,6,cap=False)
    for s in [-1,1]:
        pillar=L*(.147 if i!=2 else -.094)
        m.tube((w*s*.901,p,pillar),(w*s*.747,H-.061,pillar+.025),.044,'17191a',13,5)
        if is_wagon:
            m.tube((w*s*.901,p,L*.513),(w*s*.747,H-.061,L*.489),.039,col,13,5)
        m.tube((s*w*.86,p+.04,-.439*L),(s*w*1.027,p+.111,-.402*L),.022,'2a2a2c',7,5)
        m.ball((s*w*1.073,p+.144,-.406*L),(.113,.066,.088),col,13,8,4)
        m.ball((s*w*1.073,p+.145,-.406*L+.038),(.091,.049,.061),'8f9394',7,7,4)
        for q in (-1,1):
            z=q*L*.632
            lines=[]
            for angle in np.linspace(-.19,pi+.19,17):
                lines.append([(s*w*r,.309+sin(angle)*rr,z+cos(angle)*rr) for r,rr in [(.976,.302),(1.04,.318),(1.056,.338),(.997,.387)]])
            m.grid(lines,col,13,flip=s==1)
            m.tube((s*(w+.021),.309,z),(s*(w+.039),.309,z),.199,'958f88',7,19,cap=False)
        if i in (0,3,6):
            for u in (-.123,.082):
                end=v((s*w*.616+u,p-.177,L*1.01))
                m.tube(end-v((0,0,.115)),end,.106,'837d74',7,12)
                m.tube(end,end+v((0,0,.019)),.085,'94211e',13,12)
        else:
            m.box((s*w*.623,p-.161,L*.988),(.462,.152,.073),'912323',13)
            m.box((s*w*.631,p-.16,L*1.012),(.404,.038,.033),'b56237',13)
        m.box((s*w*.635,p-.221,-L),(.49,.158,.061),'cecab5',7)
        m.box((0,.353,s*L*.995),(w*1.87,.129,.054),'434849',7)
        m.box((0,.566,s*L*1.021),(.396,.146,.028),'b4ad97',3)
    if i==2:
        m.box((0,p+.009,L*.456),(w*1.67,.054,L*.711),'2b2c2d')
        for s in (-1,1):m.box((s*w*.872,p+.063,L*.453),(.149,.141,L*.768),col,13)
    m.box((0,.7,-L),(.854,.216,.047),'1e2221')
    # Chrome trim and brightwork on the corners, roof rails and doors.
    for s in (-1,1):
        m.box((s*w*.954,p-.051,0),(.049,.024,L*1.77),'a09889',7)
        m.box((s*w*.965,.364,0),(.048,.041,L*1.84),'4b5357',7)
        m.box((0,.405,s*L*.998),(w*1.86,.047,.057),'bab6a8',7)

        m.box((s*w*.6,p-.262,L*1.016),(.49,.019,.019),'534338',7)
        m.box((0,.586,s*L*1.032),(.336,.077,.018),'3b4142')
        m.box((s*.614,.223,L*.971),(.122,.091,.174),'292e32',7)
        for t in [-.329,.536]:
            m.box((w*.991*s,p-.119,L*t),(.018,.029,.193),'b0afa7',7)
            m.box((w*.993*s,.622,L*t+.146),(.014,.443,.012),'262a2e')
        for q in (-1,1):
            z=q*L*.632
            m.tube((s*(w+.027),.309,z),(s*(w+.036),.309,z),.17,'2b3036',7,13)
            for theta in np.arange(6)*pi/3:
                m.tube((s*(w+.041),.309,z),(s*(w+.039),.309+.155*cos(theta),z+.155*sin(theta)),.021,'bfbdb9',7,4)
        if is_wagon:m.tube((s*.662*w,H+.004,L*roof_nose+.091),(s*.662*w,H+.004,L*roof_tail-.091),.024,'434447',7,5)
    for j in range(5):m.box((0,.64+j*.038,-L-.028),(.79,.014,.025),'666965',7)
    m.box((0,.788,L*.987),(.56,.025,.088),'98968e',7)
    # Modelled creases below the belt line and brake dust at sill height.
    for j,(pt,mask) in enumerate(zip(m.pos,m.mat)):
        if mask[0]==13 and pt[1]<p+.04:
            m.col[j]=scale(m.col[j],min(1.03,.39+pt[1]*.73))
    urban[tag]=m
# Existing service buildings, sheds and village houses also get real surface detail.
for key,col,w,d,H in [('Villa','dfc5aa',5,4,6),('Barn','873f30',5.5,4.6,6),('Hangar','78736a',5.5,4.9,5.3),('Diner','8a9b91',7,3,4),('Fuel','b37844',7,3,4)]:
    m=Mesh()
    m.box((0,H*.5-.53,0),(w*2,H+1,d*2),col,12 if key=='Barn' else 1)
    for s in (-1,1):
        m.face([(s*w,H-.03,-d),(s*w,H-.03,d),(s*w,H+2.6,0)],col,12)
        m.face([(-w-.41,H-.089,s*(d+.31)),(w+.41,H-.089,s*(d+.31)),(w+.41,H+2.63,0),(-w-.41,H+2.63,0)],'634f41',14)
        for t in (-1,1):
            m.box((s*(w-.1),H*.49,t*d),(.21,H+.18,.26),'b0a293',3)
            for x in [-w*.64,w*.64]:
                pane(m,x,2.145,d,1.51,1.96,'ad9a79')
                if H>5.5:pane(m,x,4.7,d,1.51,1.47,'ad9a79')
            m.box((w*s,2.3,d*t*.5),(.213,1.631,1.43),cream,3)
            m.box(((w+.117)*s,2.3,d*t*.5),(.08,1.48,1.29),'41484a',10)
    m.box((0,1.7,d+.089),(w*.63,3.8,.26),'645448',12)
    if key in ['Villa','Barn','Hangar']:
        for s in [-1,1]:
            for x in [-w*.58,0,w*.58]:
                m.box((x,2.13,-d-.09),(1.60,1.88,.21),cream,3)
                m.box((x,2.13,-d-.21),(1.36,1.67,.074),'454948',10)
                m.box((x,2.13,-d-.26),(.068,1.67,.09),cream,3)
                m.box((x,2.26,-d-.26),(1.36,.068,.09),cream,3)
    if key in ['Fuel','Diner']:
        sign(m,5 if key=='Fuel' else 10,0,3.95,d+.3,5.7,1.35)
        awning(m,0,3.36,d+.21,11.,'795047')
        if key=='Fuel':
            for s in (-1,1):
                m.box((s*4,2.,9),(.25,4,.32),'6d5244',7)
                m.box((s*4,1.,9),(1.6,2.,.84),'a77854',3)
            m.box((0,4.21,9),(12,.42,5),'b48455',3)
    urban[key]=m
from haulage import fleet
fleet(urban)
bundle('streets',urban)
