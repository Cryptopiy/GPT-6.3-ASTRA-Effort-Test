def pump(x,y):
    block(x,y,.121,1.83,3.418,.265,'LightCinder',0,.108)
    for j in [-1,1]:
        cyl((x+j*.549,y,.2),(x+j*.549,y,5.573),.158,'Panel',8)
        block(x+.549*j,y,2.162,.352,.409,2.35,'Azure')
        for h in [.694,1.478]:block(x+.549*j,y,h,.375,.457,.147,'Summer')
    block(x,y-.66,1.018,.958,.693,1.566,'Cloud',bevel=.074)
    block(x,y-.66,1.667,1.126,.776,.676,'Capri',bevel=.062)
    block(x,y-1.073,1.655,.778,.096,.391,'Graphite')
    block(x,y-1.137,1.681,.541,.076,.098,'Highlight')
    for j in [-1.,1.]:
        tube([(x+j*.51,y-.663,1.519),(x+j*.813,y-.782,1.305),(x+j*.847,y-.832,.526),(x+j*.682,y-1.082,.449),(x+j*.471,y-1.16,1.224)],.043,'Rubber',5)
        beam((x+j*.477,y-1.169,1.173),(x+j*.289,y-1.173,1.395),.123,.113,'Summer')
        cyl((x,y+1.312*j,.237),(x,y+1.312*j,1.112),.091,'Signal',6)
def station():
    start('Settlements','PitStop',(118,67,0))
    part('Service')
    footing(19.,8.21,'Cinder',0,8.366,.158)
    block(0,8.366,2.298,18.977,8.21,4.491,'Porcelain')
    block(0,8.362,.721,19.093,8.387,.433,'Capri')
    for x in [-7.386,-4.186,-.974,6.676]:
        window(x,4.257,2.137,0,2.914,2.144,'Satin',x>-4.)
    door(2.684,4.151,.278,'Capri')
    block(0,8.194,4.418,20.214,9.404,.616,'Panel')
    block(0,8.011,4.714,20.376,9.825,.462,'Custard')
    block(0,8.475,5.13,18.754,8.381,.399,'PetrolBlue')
    block(0,8.916,5.724,5.019,1.916,1.468,'Satin',bevel=.098)
    for k in range(3):block(-1.589+1.596*k,7.936,5.719,1.268,.098,1.028,'Graphite')
    for x in [-7.412,0.,7.412]:pump(x,-3.716)
    block(0,-3.683,5.544,22.413,10.37,.316,'Cloud',bevel=.124)
    block(0,-3.683,5.759,22.74,10.89,.291,'Signal',bevel=.075)
    block(0,-3.683,6.379,22.731,10.871,1.171,'Azure',bevel=.083)
    block(0,-3.683,6.99,22.888,10.979,.194,'Capri')
    for s in [-1,1]:
        for j in range(4):
            x=(9.673-.673*j)*s
            beam((x,-9.151,6.01),(x+.57*s,-9.151,6.767),.223,.067,'Highlight')
        for y in [-7,-1.385]:
            for x in [3.416,8.794]:block(s*x,y,5.349,2.611,.714,.086,'Ember')
    finish()
def totem():
    start('Settlements','PitTotem',(134,65,0))
    part('Detail')
    block(0,0,.019,3.779,1.518,1.973,'Cinder',bevel=.117)
    for s in [-1,1]:
        block(1.443*s,0,5.569,.436,.681,10.918,'Panel')
    block(0,0,5.578,2.722,.469,7.663,'Azure')
    for h in [3.487,5.122,6.757]:block(0,0,h,2.659,.526,1.039,'HighCarbon')
    block(0,0,9.404,4.54,.91,2.995,'Capri',bevel=.137)
    block(0,0,7.876,4.524,.931,.282,'Signal')
    for s in [-1,1]:
        for i in range(3):
            x=(i-1)*.534
            beam((x-.592,s*.478,8.475),(x+.592,s*.478,10.376),.322,.09,'Cloud' if i else 'Signal')
    finish()
def diner():
    start('Settlements','Diner',(150,65,0))
    part('Detail')
    footing(16.541,9.234,'Cinder',top=.389)
    block(0,0,2.12,16.622,9.208,3.96,'Porcelain')
    for i in range(6):
        block(0,0,.519+i*.179,16.69,9.344,.102,'Panel' if i<5 else 'Cherry')
    block(0,0,2.562,16.75,9.35,2.105,'Windows')
    for j in range(15):
        block(1.184*(j-7),0,2.541,.102,9.459,2.251,'Linen')
    for j in range(8):
        block(0,1.305*(j-3.5),2.541,16.872,.16,2.218,'Cloud')
    for h in [1.475,3.566]:block(0,0,h,17.211,9.813,.244,'Cherry')
    block(0,0,4.016,18.836,11.03,.545,'Wave',bevel=.239)
    block(0,0,4.214,18.948,11.111,.147,'Highlight',bevel=.059)
    block(0,0,4.46,18.745,11.024,.38,'Crimson',bevel=.157)
    block(0,0,4.766,16.4,8.988,.207,'Linen')
    for s in [-1,1]:
        block(5.918*s,1.9,5.109,1.713,3.831,.899,'Panel',bevel=.169)
        for k in range(3):block(5.92*s,1.938+k*.528,5.557,1.092,.193,.049,'Satin')
    block(0,-4.597,2.073,3.82,1.432,3.947,'Chalk')
    door(0,-5.304,.447,'Seafarer')
    for k in [-1.,1.]:
        beam((k*1.143,-6.293,.041),(k*2.301,-6.293,4.583),.218,.218,'Cherry')
    block(0,-5.907,4.423,4.792,2.237,.332,'Cherry')
    block(0,-5.946,4.106,4.92,2.304,.151,'Ember')
    # Folded wing sign and illuminated starburst.
    for y in [-4.938,-4.112]:
        for s in [-1,1]:
            quad((0,y,5.31),(s*5.182,y,4.796),(s*6.278,y,8.151),(0,y,7.18),'Cherry')
            beam((s*5.182,y-.023,4.797),(s*6.278,y-.023,8.151),.143,.099,'Ember')
            beam((s*6.278,y-.023,8.151),(0,y-.023,7.18),.131,.081,'Custard')
    for s in [-1,1]:block(s*3.21,-4.482,5.568,.213,.867,2.134,'Panel')
    cyl((-5.025,-4.999,7.374),(-5.025,-5.364,7.374),1.301,'Oasis',16)
    for j in range(8):
        a=j*pi/4
        r=1.735 if j%2==0 else 1.357
        beam((-5.025,-5.4,7.374),(-5.025+cos(a)*r,-5.4,7.374+sin(a)*r),.138,.098,'Signal')
    finish()
def parasol():
    start('Settlements','Parasol',(165,63,0))
    part('Detail')
    cyl((0,0,-.453),(0,0,3.106),.051,'Anodized',8)
    cyl((0,0,.877),(0,0,.955),.971,'Crate',10)
    for j in range(12):
        a=j*pi/6;b=a+pi/6
        e=lambda angle,z,r:(cos(angle)*r,sin(angle)*r,z)
        m='Cloud' if j%2 else 'Cherry'
        quad(e(a,2.501,2.081),e(b,2.501,2.081),e(b,3.119,.14),e(a,3.119,.14),m)
        quad(e(a,2.319,2.081),e(b,2.319,2.081),e(b,2.501,2.081),e(a,2.501,2.081),m)
    for s in [-1.,1.]:
        block(0,1.012*s,.518,1.531,.438,.13,'Rafter')
        for x in [-.606,.606]:
            block(x,s*.941,.176,.162,.139,.619,'Satin')
            beam((x,s*1.204,.083),(x,s*.416,.859),.132,.158,'Firwood')
    finish()
def belvedere():
    start('Settlements','Vista',(185,66,0))
    part('Detail')
    for j in range(15):
        block(0,.498*(j-7),.077,14.,.482,.236,'Crate')
    for j in range(-3,4):
        x=j*2.264
        for y in [-3.422,3.478]:
            block(x,y,-5.972,.464,.411,12.116,'Rafter')
            if y>0:block(x,y,.688,.24,.25,1.318,'Rafter')
        if j:
            beam((x,3.474,-3.21),(x+(-2.112 if j>0 else 2.112),3.474,-.148),.239,.28,'Rafter')
    for z in [.792,1.391]:
        block(0,3.476,z,13.96,.211,.146,'Rafter')
    for x in [-6.788,6.788]:
        for y in [-3.478,0.]:block(x,y,.69,.234,.248,1.382,'Rafter')
        for z in [.794,1.388]:block(x,0,z,.204,7.258,.158,'Rafter')
    for x in [-3,3]:
        cyl((x,2.199,.1),(x,2.199,1.524),.111,'Panel',8)
        cyl((x,1.944,1.451),(x,2.71,1.688),.185,'Saffron',8,.241)
        cyl((x,2.71,1.688),(x,2.736,1.69),.151,'NightPane',8)
        block(x,2.149,1.065,.317,.367,.376,'Satin')
    finish()
mat('PetrolBlue','1f7b88')
station();totem();diner();parasol();belvedere()
save()
group_photo('motorest',[('PitStop',-15,5,1.),('PitTotem',-.5,-5,1.),('Diner',13,2,1.),('Parasol',7,-7,1.),('Parasol',19,-7,1.)],58.,4.807,.23,.36)
group_photo('vista',[('Vista',1,0,1.),('Parasol',-5,-1.28,1.)],19.,1.269,.325,.317)

