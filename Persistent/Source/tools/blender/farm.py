def barn(id,snow,x,hay=False):
    start('Settlements',id,(x,36,0))
    part('Detail')
    footing(12.05,15.45,top=.434,drop=4.83)
    block(0,0,2.69,12.,15.4,5.372,'Rafter' if snow else 'Bordeaux')
    profile=[(-6.,5.372),(-4.195,8.69),(0.,10.017),(4.195,8.69),(6.,5.372)]
    for s in [-1,1]:
        y=7.699*s
        mesh([(x,y,z) for x,z in profile],[(0,1,2,3,4) if s>0 else (4,3,2,1,0)],'Crate' if snow else 'Crimson')
        for k in range(5):
            x,z=profile[k]
            u,v=profile[(k+1)%5]
            beam((x,y+s*.115,z),(u,y+s*.115,v),.205,.204,'Chalk')
        for x in [-5.729,-3.152,3.152,5.729]:block(x,y+s*.047,2.873,.266,.221,5.11,'Chalk')
        for j in [-1,1]:
            block(j*1.477,y+.057*s,2.44,2.929,.253,4.562,'Firwood' if snow else 'Crimson')
            for sign in [-1.,1.]:
                beam((j*.105,y+.261*s,2.434+2.176*sign),(j*2.916,y+.261*s,2.434-2.176*sign),.158,.134,'Chalk')
            block(j*1.47,y+.19*s,4.735,2.983,.224,.211,'Chalk')
            block(j*.109,y+.196*s,2.471,.18,.228,4.611,'Chalk')
        window(0,y,7.23,pi if s==1 else 0,2.357,2.126,'Rafter',False)
        for j in range(-3,4):
            block(s*6.001,j*2.492,2.931,.193,.266,5.144,'Chalk')
        for j in [-2,0,2]:window(6.01*s,j*2.425,3.42,s*pi/2,2.,1.453,'Cinder',j==0)
    roof='Snow' if snow else 'Satin'
    for k in range(4):
        x,z=profile[k];u,v=profile[k+1]
        a=x*1.091;b=u*1.091
        quad((a,-8.381,z),(b,-8.381,v),(b,8.381,v),(a,8.381,z),roof)
        for s in [-1,1]:beam((a,8.381*s,z),(b,8.381*s,v),.27,.205,'Porcelain')
        beam((a,-8.381,z),(a,8.381,z),.27,.222,'Eaves')
        for i in range(-6,7):beam((a,1.252*i,z),(b,1.252*i,v),.061,.071,'Snow' if snow else 'Panel')
    beam((6.546,-8.381,5.372),(6.546,8.381,5.372),.289,.269,'Eaves')
    block(0,-1.13,10.44,2.762,2.829,1.568,'Chalk')
    for j in range(4):
        a=j*pi/2
        block(sin(a)*1.411,-1.13-cos(a)*1.412,10.652,1.981,.108,.739,'NightPane',a)
    gable(0,-1.13,11.217,2.862,2.843,1.068,'Linen',roof,True,'Eaves')
    finish()
def grain():
    start('Settlements','Grain',(167,36,0))
    part('Detail')
    cyl((0,0,-4),(0,0,1.42),3.383,'Cinder',16)
    cyl((0,0,1.345),(0,0,14.975),3.144,'Anodized',20)
    for i in range(14):cyl((0,0,1.+i),(0,0,1.149+i),3.193,'Satin',20)
    cyl((0,0,14.89),(0,0,17.114),3.47,'Fired',20,.519)
    cyl((0,0,17.),(0,0,17.65),.503,'Cinder',9,.414)
    for x in [-.434,.434]:
        cyl((x,-3.342,.36),(x,-3.342,16.079),.064,'Saffron',6)
    for z in range(30):block(0,-3.344,.643+.51*z,.938,.124,.122,'Badge')
    for z in range(5,16,2):
        ring((0,-3.349,z),(0,0,1),.661,.036,'Signal',9,3)
    finish()
def bale():
    start('Settlements','Harvest',(174,37,0))
    part('Detail')
    cyl((-.94,0,.754),(.94,0,.754),.882,'Wicker',12)
    for s in [-1,1]:
        for radius in [.689,.446,.217]:
            ring((s*.948,0,.754),(1,0,0),radius,.038,'Custard',11,3)
        cyl((s*.592,0,.754),(s*.667,0,.754),.894,'Crate',12)
    finish()
def turbine():
    start('Landmarks','AeroTower',(218,13,0))
    part('Mast')
    cyl((0,0,-7),(0,0,1.14),5.48,'Concrete',16)
    cyl((0,0,.67),(0,0,62.13),2.587,'Cloud',16,1.382,True)
    for j in range(3):cyl((0,0,2.545+2*j),(0,0,3.325+2*j),2.566-.04*j,'Oasis' if j!=1 else 'Wave',16)
    block(0,1.228,62,3.979,8.425,3.242,'Linen',bevel=.371)
    block(0,1.552,62.144,4.018,7.06,.648,'Oasis',bevel=.094)
    block(0,4.957,63.77,.794,.817,.422,'Beacon')
    block(0,-2.42,2.388,1.288,.309,2.406,'Seafarer')
    cyl((0,-2.393,62),(0,-3.704,62),1.352,'Steel',12)
    finish()
    start('Landmarks','AeroRotor',(218,9.435,62.))
    part('Spindle')
    cyl((0,.49,0),(0,-.594,0),1.693,'Cloud',16,1.652,True)
    cyl((0,-.605,0),(0,-2.173,0),1.651,'Linen',16,.378,True)
    cyl((0,-2.161,0),(0,-2.422,0),.407,'Oasis',10,.084)
    profile=[(.73,0.,.88,.654),(3.43,-.13,1.176,.543),(6.471,-.463,1.517,.413),(20.351,-.04,.925,.244),(25.49,.211,.693,.21),(26.419,.277,.654,.192),(27.518,.341,.584,.169),(28.388,.404,.535,.151),(30.437,.664,.422,.132),(31.489,.928,.135,.097)]
    for i in range(3):
        a=2*pi*i/3
        def blade(r):
            x,off,w,h=r
            return [(x*cos(a)-(off+t*w)*sin(a),u*h-(off+t*w)*.157,x*sin(a)+(off+t*w)*cos(a)) for t,u in [(-1,0.),(-.51,.85),(.55,.76),(1.,0.),(.63,-.59),(-.48,-.86)]]
        for j in range(len(profile)-1):
            vs=blade(profile[j])+blade(profile[j+1])
            mesh(vs,[(k,(k+1)%6,6+(k+1)%6,6+k) for k in range(6)],'OrangePaint' if j in [4,6,8] else 'Cloud',True)
        mesh(blade(profile[-1]),[tuple(range(6))],'OrangePaint')
    finish()
def lighthouse():
    start('Landmarks','Sole',(256,4,0))
    part('Detail')
    cyl((0,0,-12),(0,0,2.127),7.056,'DeepStone',16,6.266)
    cyl((0,0,1.971),(0,0,3.014),6.651,'LightCinder',16)
    for j in range(5):
        a=2.764+j*5.745;r=5.678-j*.536
        cyl((0,0,a),(0,0,a+5.745),r,'Chalk' if j%2==0 else 'Crimson',20,r-.536)
        for k in range(2):
            theta=(j*.789+pi*k)
            window((r-.307)*sin(theta),-(r-.307)*cos(theta),a+2.744,theta,.89,1.642,light=j%3!=0)
    block(0,-5.524,4.415,3.619,1.66,3.418,'Porcelain')
    door(0,-6.342,2.979,'Fired')
    for j in range(6):block(0,-6.644-j*.593,2.664-j*.51,3.611,.682,1.802,'LightCinder')
    cyl((0,0,30.894),(0,0,32.295),3.033,'Eaves',20,4.621)
    cyl((0,0,32.219),(0,0,32.692),4.688,'Panel',20)
    ring((0,0,33.999),(0,0,1),4.418,.071,'Graphite',24,4)
    for i in range(24):
        x=cos(2*pi*i/24);y=sin(2*pi*i/24)
        cyl((4.419*x,4.419*y,32.69),(4.419*x,4.419*y,34.),.066,'Graphite',5)
        if i%2==0:cyl((2.717*x,2.717*y,32.5),(2.717*x,2.717*y,37.362),.107,'Graphite',5)
    cyl((0,0,32.652),(0,0,33.44),2.886,'Crimson',24)
    cyl((0,0,33.34),(0,0,37.211),2.646,'Ember',24)
    cyl((0,0,37.155),(0,0,37.591),3.302,'Eaves',24)
    cyl((0,0,37.52),(0,0,40.834),3.318,'Crimson',24,.271)
    cyl((0,0,40.482),(0,0,43.139),.118,'Saffron',8)
    ellip((0,0,42.969),(.283,.283,.29),'Beacon',6,3)
    finish()
barn('Granary',False,111);barn('SnowBarn',True,140)
grain();bale();turbine();lighthouse()
save()
group_photo('ranch',[('Granary',-14,1,1.),('Grain',-2,4,1.),('SnowBarn',10,0,1.),('Harvest',1,-7,1.3)],44.5,6.092,.286,.265)
group_photo('landmarks',[('AeroTower',-18,3,.62),('AeroRotor',-18,3-3.565*.62,.62,62*.62),('Sole',23,-3,1.12)],122.,24.884,.278,.145)

