def fort():
    start('Landmarks','Fort',(330,12,0))
    part('Masonry')
    rr=random.Random(62246)
    shades=['DeepStone','Cinder','DryStone','LightCinder','Cinder']
    def castle(x,y,r,h,broken,band):
        p=lambda a,z,d:(x+cos(a)*d,y+sin(a)*d,z)
        n=16
        cyl(p(0.,-18,0),p(0.,2.91,0),r+1.746,'DeepStone',n,r+.218)
        cyl(p(0.,2.87,0),p(0.,h-2.627,0),r,'Cinder',n)
        for v in [4.022,h*.486,h-3.34]:
            cyl(p(0.,v-.253,0),p(0.,v+.253,0),r+.252,'LightCinder',n)
        for j in range(n):
            a=(j+.5)*2*pi/n
            for m in range(2):
                if (j+m)%2:continue
                block(*p(a,(.291+m*.413)*h,r*.99),.246,.578,2.191,'Deep',a)
                block(*p(a,(.291+m*.413)*h+1.177,r*.995),.424,1.017,.343,'LightCinder',a)
            for k in range(7):
                v=rr.uniform(3.74,h-3.67)
                block(*p(a,v,r*.98),.153,rr.uniform(.896,1.96),.472,rr.choice(shades),a)
            ht=h+rr.uniform(-.276,.257)
            if broken and (j-3)%n<7:ht-=rr.uniform(1.,3.64)
            low=ht-r*.215-.816
            d=(r+.128)*.934
            length=2.*(r+.471)*sin(pi/n)
            if ht>h-1.601:
                block(*p(a,low,d),r*.329,length,.977,'LightCinder',a)
                block(*p(a,ht-.665,d),r*.307,length,.986,rr.choice(shades),a)
                if j%2==0:block(*p(a,ht+.73,d),r*.281,length*.832,1.976,'LightCinder',a)
            if ht>h-2.258:block(*p(a,(low+h-3.98)*.5,r*.859),r*.257,length*.981,max(.173,low-(h-3.97)),rr.choice(shades),a)
        if band:
            cyl((x,y,h-2.669),(x,y,h+6.671),.152,'Eaves',8)
            for i in range(4):
                x1=x+1.551*i
                x2=x+1.551*(i+1)
                p1=(x1,y+.492*sin(i*1.74),h+6.618-i*.33)
                p2=(x2,y+.492*sin((i+1)*1.74),h+6.288-i*.33)
                quad(p1,p2,(p2[0],p2[1],p2[2]-3.2+.32*i),(p1[0],p1[1],p1[2]-3.52+.32*i),'Bordeaux' if i!=1 else 'Badge')
    castle(-13.2,-6.37,6.15,26.13,False,True)
    castle(12.4,-6.37,5.481,18.33,True,False)
    castle(-16.51,12.41,4.681,15.42,True,False)
    # Keystone entry is open all the way through the gate house.
    for s in [-1,1]:
        block(s*7.675,-6.37,2.457,5.866,4.736,13.141,'DryStone')
        block(s*7.937,-6.37,.529,6.007,5.11,3.641,'DeepStone')
    n=18
    for j in range(n):
        p=lambda t,y,r:(cos(pi*t/n)*r,y,4.991+sin(pi*t/n)*r)
        for y in [-8.731,-3.972]:
            side=1 if y>-6 else -1
            quad(p(j,y,4.778),p(j+1,y,4.778),p(j+1,y,6.156),p(j,y,6.156),rr.choice(shades[2:]))
            q=lambda t:(cos(pi*t/n)*6.156,y,12.156)
            quad(p(j,y,6.156),p(j+1,y,6.156),q(j+1),q(j),'DryStone')
        quad(p(j,-8.731,4.778),p(j+1,-8.731,4.778),p(j+1,-3.972,4.778),p(j,-3.972,4.778),'DeepStone')
    for s in [-1,1]:block(s*7.052,-6.37,10.271,2.289,4.623,3.752,'DryStone')
    block(0,-6.33,12.686,17.974,5.019,1.276,'LightCinder')
    for j in [-3,-2,-1,0,1,2,3]:block(j*2.488,-7.86,13.831,1.316,1.967,1.78-rr.random()*.53,rr.choice(shades))
    block(0,-8.957,10.777,1.567,.654,2.266,'LightCinder')
    block(0,-9.338,10.762,1.076,.219,1.751,'Bordeaux')
    for k in range(8):
        z=rr.uniform(3.,8.)
        block(-14.83,3.214+k*1.612,z*.5-3.14,3.718,1.758,z+6.43,rr.choice(shades))
    for k in range(16):
        x=-12.7+k*1.741
        z=max(.685,5.-k*.55+rr.random()*2.17)
        block(x,13.76,z*.5-3.14,1.871,2.69,z+6.43,rr.choice(shades))
    for i in range(35):
        x=rr.uniform(9.,19.)
        y=rr.uniform(-1.96,15.)
        r=rr.uniform(.54,1.811)
        box((x,y,rr.uniform(-.244,.217)),(r,r*1.32,.871*r),rr.choice(shades),(rr.uniform(-.46,.46),rr.uniform(-.676,.676),rr.random()))
    finish()
def platform():
    start('Settlements','Jetty',(283,-27,0))
    part('Detail')
    block(0,0,-.31,5.59,19.954,.511,'Eaves')
    for i in range(38):
        block(0,-9.724+i*.5256,-.083,5.99-(i%3)*.018,.505,.161,'Crate' if i%5!=0 else 'Firwood')
    for s in [-1,1]:
        for y in [-9.343,-4.674,0.,4.674,9.343]:
            cyl((s*2.788,y,-9.3),(s*2.788,y,.529),.235,'Rafter',8)
            cyl((s*2.788,y,.456),(s*2.788,y,.657),.253,'Cloud',8)
            if abs(y)>1:
                ring((s*3.044,y,-.462),(1,0,0),.593,.149,'Rubber',10,4)
    finish()
def boat(id,sail,x):
    start('Settlements',id,(x,-29,0))
    part('Hull')
    hull=[(-5.95,1.62,1.083),(-3.9,2.013,.994),(-.789,2.201,.997),(2.3,1.953,1.298),(4.12,1.303,1.758),(5.947,.051,2.062)]
    for s in [-1.,1.]:
        for j in range(len(hull)-1):
            y,r,h=hull[j];v,w,z=hull[j+1]
            a=lambda d,i:(s*r*d,y,h+i)
            b=lambda d,i:(s*w*d,v,z+i)
            quad(a(.486,-h-1.166),b(.486,-z-1.166),b(.962,-.621),a(.962,-.621),'Crimson')
            quad(a(.962,-.621),b(.962,-.621),b(1.,-.236),a(1.,-.236),'Oasis' if sail else 'Capri')
            quad(a(1.,-.236),b(1.,-.236),b(1.,0),a(1.,0),'Cloud')
            quad(a(1.,0),b(1.,0),b(0,0),a(0,0),'Crate')
            beam(a(1.,.013),b(1.,.013),.147,.144,'Rafter')
            if not sail and j<=2:ring(a(1.,-.474),(1,0,0),.413,.117,'Rubber',10,4)
    quad((-1.61,-5.95,1.076),(1.61,-5.95,1.076),(.815,-5.95,-1.132),(-.815,-5.95,-1.132),'Cloud')
    block(0,-.66,1.49,2.836,4.437,.927,'Chalk',bevel=.149)
    if sail:
        cyl((0,.311,1.616),(0,.311,16.611),.139,'Panel',8,.071)
        beam((0,.311,3.01),(-1.688,-4.643,3.),.136,.146,'Graphite')
        for j in range(6):
            p=lambda i:(-.051-1.559*(1.-i/6),.324-4.919*(1-i/6),3.121+2.17*i)
            q=lambda i:(-.046,.198,3.192+2.17*i)
            quad(p(j),p(j+1),q(j+1),q(j),'Cloud' if j not in [2,5] else 'OrangePaint')
        mesh([(.137,.684,14.41),(.677,.815,2.343),(.141,5.676,2.324)],[(0,1,2)],'Chalk')
        for y in [-5.661,5.77]:cyl((0,.312,16.045),(0,y,1.865),.033,'Graphite',4)
    else:
        block(0,-.664,2.724,2.639,3.354,1.876,'Cloud')
        block(0,-.611,3.041,2.761,3.46,1.056,'NightPane')
        for x in [-1.31,1.31]:
            for y in [-2.23,-.673,1.024]:block(x,y,3.063,.127,.163,1.158,'Chalk')
        block(0,-.661,3.701,3.061,3.857,.309,'Seafarer',bevel=.094)
        cyl((.761,-1.701,3.638),(.761,-1.701,4.639),.338,'Graphite',8)
        cyl((0,.33,3.63),(0,.33,7.417),.102,'Panel',7)
        block(0,.339,5.974,2.936,.112,.109,'Panel')
        cyl((0,.33,7.238),(0,.33,7.606),.159,'Beacon',8)
        for s in [-1,1]:
            beam((s*1.667,-5.319,1.112),(s*1.33,-4.914,5.193),.185,.177,'Saffron')
            cyl((s*1.33,-4.914,5.193),(0,.33,6.97),.038,'Panel',4)
        block(0,-4.914,5.193,3.084,.206,.195,'Saffron')
        for j in range(4):block((j%2-.5)*1.175,-4.528+1.087*(j//2),1.43,1.101,.996,.936,'Crate' if j!=2 else 'Seafarer')
    finish()
def container():
    start('Settlements','Cargo',(312,-26,0))
    part('Body')
    for k in range(3):
        x,y,z=[(-1.463,-.424,1.252),(1.413,.596,1.252),(1.413,.229,3.866)][k]
        m=['Capri','OrangePaint','Oasis'][k]
        block(x,y,z,2.542,6.18,2.562,m)
        for j in range(14):
            block(x,y-2.877+j*.441,z,2.689,.199,2.374,m)
        for s in [-1,1]:
            for d in [-1,1]:
                block(x+d*.699,y+3.11*s,z,.078,.138,2.564,'Panel')
                block(x,y+3.12*s,z+d*1.196,2.611,.131,.158,'HighCarbon')
            block(x+.382,y+3.116*s,z+.419,.539,.129,.276,'Cloud')
    finish()
def crane():
    start('Settlements','Derrick',(322,-26,0))
    part('Structure')
    footing(4.678,4.991)
    cyl((0,0,0),(0,0,4.68),1.87,'Satin',12,1.2)
    cyl((0,0,4.659),(0,0,4.927),1.936,'Signal',12)
    block(0,1.233,6.597,3.427,5.298,3.769,'Saffron')
    block(.32,-1.433,7.34,2.641,2.224,3.074,'Azure')
    block(.32,-1.559,7.731,2.805,2.181,1.697,'NightPane')
    for s in [-1.,1.]:
        p=lambda j:(s*(1.452-j*.105),-2.182*j,7.019+1.369*j)
        beam(p(0),p(9),.362,.422,'Signal')
        beam((0,3.019,7.213),(0,.419,13.337),.472,.436,'Signal')
        cyl((0,.419,13.337),p(9),.092,'HighCarbon',6)
    for j in range(9):
        x=(-1)**j
        beam((x*(1.452-j*.105),-2.182*j,7.019+1.369*j),(-x*(1.347-j*.105),-2.182*(j+1),7.019+1.369*(j+1)),.166,.194,'Saffron')
    cyl((0,-19.638,19.33),(0,-19.638,10.279),.073,'Graphite',6)
    ring((0,-19.638,10.076),(1,0,0),.416,.106,'Saffron',8,4)
    finish()
fort();platform();boat('Marin',True,291);boat('Trawler',False,299);container();crane()
save()
group_photo('cliff',[('Fort',1,0,1.)],87.,13.716,.286,.318)
group_photo('lagoon',[('Marin',-14,-1,1.),('Jetty',-7,0,1.,1.1),('Trawler',.2,-2,1.),('Derrick',11,9,1.),('Cargo',16.,3.,1.)],54.,6.771,.313,.379)

