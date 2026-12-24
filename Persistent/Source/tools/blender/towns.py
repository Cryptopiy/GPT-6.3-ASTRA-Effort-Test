def quay():
    start('Settlements','Wharf',(268,44,0))
    part('Detail')
    block(0,0,-3.747,16.04,4.238,7.398,'Cinder')
    block(0,0,-.356,16.037,4.374,.683,'LightCinder')
    for j in range(16):
        x=j-7.5
        block(x,-2.163,.036,1.,.333,.097,'Signal' if (j//2)%2==0 else 'HighCarbon')
    for x in [-5.315,5.315]:
        for z in [-.42,-.726]:block(x,-2.212,z,1.173,.27,.129,'Chalk')
        ring((x,-2.398,-1.055),(0,1,0),.68,.221,'Rubber',12,5)
        cyl((x,-1.229,.0),(x,-1.229,.399),.153,'Graphite',8)
        cyl((x,-1.229,.354),(x,-1.229,.477),.245,'Saffron',8)
    finish()
def promenade():
    start('Roadside','Promenade',(278,50,0))
    part('Detail')
    block(1.18,0,-.426,2.36,4.046,.967,'Cinder')
    for j in range(4):
        y=j-1.5
        block(.116,y,.032,.236,.989,.215,'Linen')
        block(1.291,y,.042,2.097,.995,.122,'LightCinder' if j!=1 else 'Concrete')
    finish()
def bench():
    start('Roadside','Bench',(287,50,0))
    part('Detail')
    for k in [-1,1]:
        x=k*.783
        block(x,-.078,.15,.094,.45,.673,'HighCarbon')
        box((x,.188,.635),(.106,.116,1.132),'Satin',(-.183,0,0))
    for j in range(4):block(0,-.334+j*.141,.507,2.103,.123,.092,'Firwood')
    for j in range(3):block(0,.18+j*.029,.783+j*.152,2.103,.083,.129,'Crate')
    finish()
def jardiniere():
    start('Roadside','Planter',(293,50,0))
    part('Detail')
    block(0,0,.112,1.833,.773,.734,'Terracotta',bevel=.097)
    block(0,0,.412,1.941,.871,.184,'Chalk',bevel=.036)
    for j in range(5):
        x=.35*(j-2)
        ellip((x,0,.6+.02*j),(.44,.426,.463),'Moss',6,3,121+j,.136)
        for k in [-1,1]:
            ellip((x,.217*k,.791+.083*cos(j+k)),(.162,.228,.181),'Cherry' if (k+j)%2==0 else 'Summer',5,2,34+j,.101)
    finish()
def barrier_end():
    start('Roadside','Turnback',(301,50,0))
    part('Detail')
    for s in [-1.,1.]:
        x=1.539*s
        for j in [-1.,1.]:
            beam((x,.523*j,-.143),(x,0,1.443),.191,.161,'Panel')
        block(x,.047,1.56,.275,.292,.266,'Beacon',bevel=.064)
    block(0,0,1.018,4.356,.246,.84,'Porcelain')
    for j in range(6):
        x=-2.021+j*.68
        quad((x,-.129,.604),(x+.333,-.129,.604),(x+.599,-.129,1.43),(x+.266,-.129,1.43),'Fired')
    finish()
def paint_bay():
    start('Roadside','Bay',(311,50,0))
    part('Lines')
    for x in [-1.634,1.634]:block(x,0,.019,.099,5.351,.022,'Chalk')
    block(0,2.612,.019,3.27,.101,.023,'Chalk')
    block(0,1.959,.084,2.061,.327,.164,'Cinder')
    for j in [-1,0,1]:block(j*.763,1.944,.161,.458,.346,.029,'Signal')
    finish()
def slip():
    start('Roadside','Guide',(321,50,0))
    part('Lines')
    for j in [-1.,1.]:
        beam((0,.713,.021),(j*.821,-.189,.021),.211,.034,'Chalk')
    beam((0,.655,.021),(0,-1.486,.021),.279,.024,'Chalk')
    finish()
quay();promenade();bench();jardiniere();barrier_end();paint_bay();slip()
save()
group_photo('balustrade',[('Wharf',0,4.,1.),('Promenade',-7,-2.,1.),('Planter',-6.,-2.,1.,.12),('Bench',-2.96,-2.,1.),('Turnback',1.,-1.,1.),('Bay',5.753,-1.,1.),('Guide',5.86,-3.,1.)],19.01,1.095,.38,.463)

