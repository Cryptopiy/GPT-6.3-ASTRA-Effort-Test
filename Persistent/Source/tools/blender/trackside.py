palette()
mat('Accent','e5ff38',.09,.38,.52)
mat('Orange','fc552a',.05,.444,.149)
mat('NightInk','102532',.16,.535)
mat('Plaster','ffefc7',.03,.639)
mat('Ribbon','02d8c7',.15,.386,.84)
def flag():
    start('Roadside','Flag',(20,1,0))
    part('Banner')
    box((0,0,.21),(.748,.647,.394),'Graphite',bevel=.073)
    cyl((0,0,.342),(0,0,5.594),.055,'Steel',10)
    tube([(0,0,1.8),(.039,0,5.71),(.153,0,5.934),(.894,0,6.106)],.041,'Steel')
    mesh([(.039,0,.64),(.794,.119,.925),(.924,0,6.081),(.081,0,5.874)],[(0,1,2,3)],'Accent')
    for s in [-1,1]:
        for j in range(3):
            zz=3.64+.43*j
            quad((.117,s*.127,zz),(.741,s*.127,zz+.27),(.741,s*.127,zz+.456),(.117,s*.127,zz+.186),'NightInk')
    tube([(.781,.127,.925),(.923,0,6.077)],.026,'NightInk')
    box((0,0,.636),(.365,.318,.962),'NightInk',bevel=.032)
    box((0,0,.942),(.379,.331,.153),'Accent')
    finish()
def relic():
    start('Roadside','Relic',(20,3,0))
    part('Prize')
    ring((0,0,1.05),(0,1,0),.884,.052,'Accent',30,7)
    ring((0,0,1.05),(0,1,0),.735,.014,'Orange',30,5)
    cyl((0,-.055,1.05),(0,.055,1.05),.663,'NightInk',12)
    for a in [-1,1]:
        p=lambda x,z:(x*a,.061*a,z+1.05)
        for x in [-.201,.129]:
            quad(p(x-.237,-.317),p(x-.007,-.317),p(x+.274,.317),p(x+.044,.317),'Accent')
    finish()
def ramp():
    start('Roadside','JumpDeck',(20,26,0))
    part('Ramp')
    for j in range(16):
        y=-16.+j
        height=lambda u: .215*(u+16)**1.44/(16**.44)
        z=height(y);b=height(y+1)
        quad((-2.115,y,z),(2.115,y,z),(2.115,y+1,b),(-2.115,y+1,b),'NightInk' if j%2 else 'Graphite')
        for side in [-1,1]:
            a=side*2.119
            quad((a,y,-.44),(a,y+1,-.44),(a,y+1,b),(a,y,z),'Orange' if j%2 else 'NightInk')
            beam((a,y,z+.019),(a,y+1,b+.019),.187,.083,'Accent')
            if j%3==1:
                beam((a*.675,y,z+.059),(0,y+1,b+.059),.369,.042,'Accent')
    quad((-2.115,0,-.374),(2.115,0,-.374),(2.115,0,3.44),(-2.115,0,3.44),'Orange')
    finish()
def rail():
    start('Roadside','Barrier',(20,5,0))
    part('Guard')
    for y in [-1.,1.]:
        box((0,y,.352),(.136,.14,1.076),'Steel')
    for z in [.481,.666]:
        box((0,0,z),(.155,4.036,.128),'Forged')
    box((0,-.977,.742),(.175,.16,.229),'NightInk')
    box((0,-.977,.787),(.188,.181,.083),'Amber')
    finish()
def portal():
    start('Roadside','Portal',(20,-8,0))
    part('Tunnel')
    for side in [-1,1]:
        box((5.82*side,0,1.182),(1.22,1.853,4.626),'Satin',bevel=.114)
        for j in range(5):
            box((5.82*side,-.971,.363+j*.605),(1.05,.066,.331),'Amber' if j%2 else 'Plate',(0,.127*side,0),.023)
        box((7.79*side,.143,1.26),(3.081,1.499,5.26),'Steel')
    for j in range(16):
        a=pi*j/16;b=pi*(j+1)/16
        def arch(t,w,y):return ((5.18+w)*cos(t),y,2.447+(4.32+w)*sin(t))
        for y in [-1.,1.]:
            quad(arch(a,0,y),arch(b,0,y),arch(b,1.21,y),arch(a,1.21,y),'Steel' if j%2 else 'Satin')
        for w in [0,1.21]:
            quad(arch(a,w,-1),arch(a,w,1),arch(b,w,1),arch(b,w,-1),'Graphite')
        beam(arch(a,.331,-1.054),arch(b,.331,-1.054),.12,.087,'Amber')
    finish()
flag();relic();ramp();rail();portal()
save()
for item in ['Flag','Relic','JumpDeck','Barrier','Portal']:export_one(item,'props')
