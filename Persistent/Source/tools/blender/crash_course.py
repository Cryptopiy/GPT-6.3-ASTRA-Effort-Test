# Dedicated instrumented safety-test straight. Positive Y faces the wall.
def surface_board():
    start('ProvingGround','BrakeBoard',(242,-90,0))
    part('Board')
    for x in [-.57,.57]:
        block(x,0,.729,.069,.083,1.73,'Anodized')
        block(x,0,.103,.295,.333,.191,'HighCarbon')
    block(0,0,1.128,1.756,.136,1.088,'HighCarbon',bevel=.066)
    block(0,-.071,1.56,1.694,.016,.133,'Signal')
    block(0,-.072,.696,1.69,.018,.111,'Cloud')
    finish()
    start('ProvingGround','ScaleStripe',(246,-90,0))
    part('Track')
    # Run-out guides, centerline diamonds, alternating edge strips and stencils.
    for side in [-1,1]:
        x=4.105*side
        for i in range(8):
            block(x,i*1.25-4.375,.029,.725,1.251,.005,'OrangePaint' if i%2==0 else 'Snow')
        block(3.34*side,0,.031,.146,10.,.005,'Porcelain')
        block(6.07*side,0,.03,.079,10.,.005,'Signal')
        for j in range(5):
            block(5.81*side,j*2-4,.031,.457 if j else 1.04,.133,.005,'Snow')
        quad((side*.955,-1.,.028),(side*.955,-.537,.028),(0,.248,.028),(0,-.186,.028),'Cloud')
    finish()

def tire_pack():
    start('ProvingGround','TireRack',(257,-90,0))
    part('Rack')
    for i in [-2,-1,0,1,2]:
        for j in range(4):
            m='Saffron' if (i+j+3)%4==0 else 'Rubber'
            lathe((i*.821,0,.134+.234*j),(0,0,1),[(-.117,.22),(-.111,.342),(-.072,.396),(.072,.396),(.111,.342),(.117,.22)],m,14,False,True)
    for i in [-.5,.5]:
        block(i*4.,0,.364,.081,.81,.872,'Anodized')
    block(0,-.407,.43,4.11,.032,.083,'Tread')
    finish()

def crash_wall():
    start('ProvingGround','TestWall',(220,-90,0))
    part('Foundation')
    block(0,0,1.294,13.43,2.312,3.572,'Concrete',bevel=.143)
    block(0,0,.43,13.79,2.512,1.08,'HighCarbon',bevel=.083)
    for x in [-5.86,-3.6,0.,3.6,5.86]:
        beam((x,1.113,2.739),(x,3.417,.151),.566,.652,'Anodized')
        block(x,2.328,.236,.883,3.025,.576,'Cinder',bevel=.067)
    block(0,-1.197,1.583,12.674,.158,2.882,'HighCarbon',bevel=.063)
    for i in range(-6,7):
        x=i*.933
        block(x,-1.29,1.559,.901,.059,2.578,'OrangePaint' if abs(i)>1 else 'Signal')
        for j in [.372,2.63]:
            cyl((x,-1.29,j),(x,-1.326,j),.039,'Graphite',6)
    for s in [-1,1]:
        block(s*6.287,-1.323,1.52,.492,.086,2.966,'Cloud')
        for i in range(5):
            block(s*6.287,-1.372,.201+i*.594,.491,.021,.298,'Graphite')
        for i in range(4):
            x=s*(2.56+.869*i)
            for j in [-1,1]:
                quad((x,-1.335,1.546+j*1.02),(x-s*.369,-1.335,1.546+j*1.02),(x-s*1.043,-1.335,1.546),(x-s*.674,-1.335,1.546),'Graphite')
        block(s*6.336,0,3.2,.704,1.258,.278,'HighCarbon',bevel=.087)
        block(s*6.336,-.08,3.464,.511,.83,.286,'Signal',bevel=.078)
        block(s*4.395,.263,3.71,.351,.561,1.76,'Anodized')
    part('Target')
    cyl((0,-1.351,1.573),(0,-1.423,1.573),1.317,'Graphite',36)
    ring((0,-1.442,1.573),(0,1,0),1.242,.042,'Cloud',36)
    for i in range(32):
        a=i*pi/16;b=a+pi/16
        p=lambda q:(sin(q)*1.118,-1.46,1.573+cos(q)*1.118)
        mesh([(0,-1.46,1.573),p(a),p(b)],[(0,1,2)],'Signal' if (i//8)%2 else 'Graphite')
    block(0,.02,4.402,10.83,.872,1.542,'HighCarbon',bevel=.114)
    block(0,-.424,3.815,10.669,.037,.086,'Signal')
    for s in [-1,1]:
        for i in range(3):
            box((s*(4.136+.354*i),-.43,4.475),(.203,.049,.769),'Beacon' if i==0 else 'Cloud',(0,s*.269,0))
    finish()
surface_board()
tire_pack()
crash_wall()
save()
group_photo('proof',[('TestWall',-1.,2.,1.),('BrakeBoard',7.,0.,1.),('TireRack',-7.4,-.6,1.),('ScaleStripe',-1.,-4.14,1.)],21.5,1.911,.238,.375)

