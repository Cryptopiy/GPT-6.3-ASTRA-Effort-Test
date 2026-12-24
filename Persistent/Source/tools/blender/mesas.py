for n,m in [('Clay','c07751'),('Chestnut','923b26'),('Terra','aa4c29'),('Silt','df9662'),('Redbed','aa543d'),('DarkSand','69342a'),('Ledge','d78148')]:mat(n,m,0,.856)
def stratum(x,y,z,rx,ry,h,tilt,seed,detail):
    shape=random.Random(seed)
    n=14 if detail else 8
    body=[(-.589,1.19),(.114,1.046),(.328,.93),(.383,1.015),(.526,.861),(.567,.823),(.816,.691),(.871,.761),(.933,.744),(.971,.649),(1.,.45)]
    if not detail:body=[body[i] for i in [0,2,6,7,10]]
    phases=[shape.random()*2*pi for i in range(4)]
    U=[]
    for j in range(n):
        theta=j*2*pi/n+shape.uniform(-.116,.116)
        spread=.928+.136*cos(theta*3+phases[0])+.114*sin(theta*2+phases[1])+.078*cos(theta*5+phases[2])
        U.append((theta,spread))
    rows=[]
    for f,w in body:
        run=[]
        for j,(a,amp) in enumerate(U):
            radius=amp*w*shape.uniform(.942,1.09)
            u=rx*radius*cos(a);v=ry*radius*sin(a)
            height=z+h*f+tilt*u+v*.098+.043*h*cos(a*2.+phases[3])
            run.append((x+u+.077*h*f,y+v+.121*h*f,height))
        rows.append(run)
    for j in range(len(rows)-1):
        bands=['Redbed','Terra','Silt','Ledge','Chestnut','Clay','DarkSand','Terra','Ledge','Silt'] if detail else ['Redbed','Clay','Chestnut','Ledge']
        for k in range(n):
            a,b=rows[j],rows[j+1]
            m=(k+1)%n
            quad(a[k],a[m],b[m],b[k],bands[j] if k%5 else bands[max(0,j-1)])
    mesh(rows[-1],[tuple(range(n))],'Silt')
def shelf(id,x,seq):
    start('Nature',id,(x,94.,0))
    for layer in ['Detail','Distance']:
        part(layer)
        for num,a in enumerate(seq):
            stratum(*a,6311+num+int(x),layer=='Detail')
    finish()
    for ob in coll.objects:
        if ob.name.endswith('__Distance'):ob.hide_set(True)
shelf('Shelf',-98.,[(0.,0.,0.,11.83,7.111,7.115,-.14),(-6.9,-2.7,3.82,5.18,4.221,6.992,-.124),(10.,-.328,0.,3.616,3.223,4.733,.161)])
shelf('Hoodoo',-62.,[(0.,0.,0.,6.333,6.128,12.971,.159),(-.54,-.493,8.371,3.707,3.519,10.443,.182),(-4.226,-1.531,0.,2.842,2.193,12.1,.212),(4.72,1.714,0.,2.922,3.716,6.836,.16)])
shelf('Spine',-31.,[(0.,0.,0.,6.233,4.876,7.012,.067),(-3.4,.944,0.,7.344,2.68,4.285,.083),(5.739,-1.536,0.,2.628,4.847,3.563,.189)])
save()
group_photo('strata',[('Shelf',-26,9,1.),('Hoodoo',2,4,1.23),('Spine',22,-4,1.36),('Butte',-11,-14,1.)],88.,7.66,.163,.253)

