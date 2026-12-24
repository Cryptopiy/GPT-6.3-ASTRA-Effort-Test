palette()
for a in [('WhitePaint','f7f1d7',.2,.34),('Marker','f8e289',.07,.42,.94),('Orange','fc552a',.05,.44,.149),('Transit','007769',.14,.434),('Pacific','2374aa',.13,.45),('Signal','ffbf1e',.17,.384,.455),('Hardwood','815234',.11,.795),('Concrete','9fa19f',.04,.79),('Warm','fff7c1',.09,.49),('Beacon','ff3421',.14,.37,2.14),('Corrosion','ca4f32',.518,.332),('Anodized','6f7d88',.72,.42),('Wire','202934',.211,.479),('SlateBlue','153850',.33,.36),('Saffron','db9733',.23,.53),('OceanSteel','45627b',.498,.45)]:
    mat(*a)
routekit=[]
def new(id,loc=None):
    i=len(routekit)
    routekit.append(id)
    start('Roadside',id,loc or (24+4.75*(i%4),-33.-7*(i//4),0))
    part('Detail')
def reflect():
    new('Post')
    box((0,0,.357),(.147,.146,1.49),'WhitePaint')
    box((0,0,.82),(.152,.157,.335),'Graphite')
    box((0,0,.83),(.084,.168,.126),'Marker')
    finish()
def bend():
    new('Chevron')
    cyl((0,0,-.59),(0,0,1.962),.066,'Anodized',6)
    box((0,0,1.793),(1.196,.115,1.171),'Graphite',bevel=.045)
    box((0,-.064,1.793),(1.109,.034,1.092),'Signal')
    for offset in [-.315,.072]:
        for d in [-1,1]:
            p=lambda x,z:(x+offset,-.094,1.793+z*d)
            quad(p(-.054,.455),p(.112,.455),p(.389,0),p(.174,0),'Deep')
    finish()
def turn():
    new('Yield')
    cyl((0,0,-.59),(0,0,2.293),.052,'Anodized',6)
    p=lambda r,t:[(r*cos(k*2*pi/3-pi/2),t,2.095+r*sin(k*2*pi/3-pi/2)) for k in range(3)]
    mesh(p(.741,-.065),[(0,1,2)],'Tail')
    mesh(p(.512,-.072),[(0,1,2)],'WhitePaint')
    finish()
def highway():
    new('Gantry',(64,-26,0))
    for s in [-1.,1.]:
        x=s*10.638
        box((x,0,.141),(1.352,1.112,1.542),'Concrete',bevel=.142)
        for d in [-.308,.308]:
            box((x+d,0,4.49),(.218,.574,7.874),'Anodized')
        for z in range(8):
            beam((x-.366*(-1)**z,0,.941+z*.902),(x+.366*(-1)**z,0,.941+(z+1)*.902),.149,.128,'Steel')
        box((x,0,8.337),(1.083,.72,.319),'SlateBlue')
        for z in [.282,.704]:box((x,0,z),(1.188,1.129,.198),'Signal')
        xx=5.46*s
        box((xx,0,7.334),(8.912,.293,3.017),'Graphite',bevel=.139)
        for side in [-1,1]:
            box((xx,side*.172,7.334),(8.815,.094,2.907),'WhitePaint',bevel=.098)
            box((xx,side*.227,7.334),(8.688,.043,2.78),'Transit' if side*s<0 else 'Pacific',bevel=.063)
            for k in range(3):
                yy=side*.548
                z=8.94
                beam((xx+(k-1)*2.7,0,z-.05),(xx+(k-1)*2.7,yy*1.933,z-.03),.063,.068,'Steel')
                box((xx+(k-1)*2.7,yy*1.79,z-.052),(.744,.387,.058),'Warm')
    for h in [6.67,7.97]:
        box((0,0,h),(21.669,.262,.315),'Anodized')
    for j in range(24):
        x=-10.714+j*.894
        beam((x,0,6.67),(x+.894,0,7.97),.123,.119,'Anodized')
    finish()
def board():
    new('Fingerpost')
    for x in [-1.435,1.435]:
        cyl((x,0,-.961),(x,0,3.352),.081,'Anodized',7)
    box((0,0,2.64),(4.91,.181,1.82),'WhitePaint',bevel=.067)
    box((0,-.099,2.64),(4.808,.049,1.726),'Transit')
    box((0,-.137,2.669),(4.615,.015,.033),'WhitePaint')
    finish()
def pole():
    new('ArcLamp')
    cyl((0,0,-.94),(0,0,1.68),.221,'Graphite',8,.151)
    cyl((0,0,1.58),(0,0,7.262),.138,'Anodized',8,.081)
    tube([(0,0,7.234),(-.218,0,7.735),(-.641,0,8.04),(-2.765,0,8.295)],.083,'Steel')
    box((-2.858,0,8.311),(1.469,.456,.196),'Graphite',(0,.096,0),.063)
    box((-2.863,0,8.196),(1.27,.374,.069),'Warm',(0,.096,0))
    box((0,0,1.),(.374,.383,.094),'Signal')
    finish()
def wires():
    new('UtilityPole')
    cyl((0,0,-1.3),(0,0,9.23),.196,'Hardwood',8,.127)
    for k in [-1,1]:
        beam((0,0,7.318),(k*1.421,0,8.61),.094,.088,'Anodized')
    box((0,0,8.619),(3.83,.177,.188),'Hardwood')
    for k in [-1.59,-.63,.63,1.59]:
        cyl((k,0,8.669),(k,0,8.937),.083,'Steel',6,.154)
        cyl((k,0,8.94),(k,0,9.08),.117,'Graphite',6,.066)
    box((0,0,1.166),(.352,.365,.411),'Marker')
    finish()
def fence():
    new('RanchRail')
    for y in [-1.96,0.]:
        box((0,y,.376),(.166,.19,1.796),'Hardwood')
        box((0,y,1.216),(.183,.211,.142),'WhitePaint')
    for z in [.407,1.012]:
        box((.088,0,z),(.121,4.082,.168),'WhitePaint')
    finish()
def pipe():
    new('Drain')
    box((0,.044,.2),(3.657,.676,1.667),'Concrete',bevel=.05)
    ring((0,-.311,.145),(0,1,0),.637,.122,'Anodized',16,4)
    cyl((0,-.324,.145),(0,-.352,.145),.594,'Deep',14)
    for x in [-.352,-.142,.142,.352]:box((x,-.394,.133),(.037,.037,.871),'SlateBlue')
    finish()
def tower():
    new('Needle',(75,26,0))
    for s in [-1,1]:
        p=lambda x,z:(s*x,0,z)
        box(p(7.01,-2.24),(3.713,5.811,5.307),'Concrete',bevel=.221)
        box(p(7.01,-.116),(3.421,4.88,1.088),'Corrosion',bevel=.251)
        beam(p(7.01,.108),p(8.362,12.07),2.786,1.967,'Corrosion')
        beam(p(8.362,11.94),p(2.135,54.09),2.645,2.108,'Corrosion')
        beam(p(6.468,10.967),p(1.411,53.27),1.363,.711,'WhitePaint')
        for y in [-1,1]:
            beam((s*8.25,y*1.404,11.95),(s*2.132,1.406*y,54.13),.138,.216,'Marker')
        for j in range(9):
            z=16.5+j*4.33
            x=8.362-(z-12)*(.148)
            box((x*s,0,z),(2.43,2.954,.434),'WhitePaint')
            box((x*s,0,z+.33),(2.487,3.116,.26),'SlateBlue')
        cyl(p(2.03,53.6),p(2.03,57.538),.11,'Graphite')
        cyl(p(2.03,57.351),p(2.03,57.87),.29,'Beacon')
    beam((-8.29,0,12.07),(8.29,0,12.07),2.63,1.724,'Corrosion')
    beam((-8.29,0,10.878),(8.29,0,10.878),2.16,.36,'WhitePaint')
    box((0,0,51.93),(5.746,2.211,4.188),'Corrosion',bevel=.378)
    box((0,0,53.992),(6.402,3.181,.765),'WhitePaint',bevel=.126)
    finish()
def railwire():
    new('Cable')
    cyl((0,-.5,0),(0,.5,0),.091,'WhitePaint',6,cap=False)
    finish()
    new('PowerLine')
    cyl((0,-.5,0),(0,.5,0),.024,'Wire',4,cap=False)
    finish()
def warning():
    new('SpeedDisc')
    cyl((0,0,-.92),(0,0,2.539),.064,'Anodized',6)
    cyl((0,.028,2.286),(0,-.079,2.286),.597,'Tail',22)
    cyl((0,-.077,2.286),(0,-.095,2.286),.493,'WhitePaint',22)
    finish()
def guide():
    new('TunnelLight')
    box((0,0,0),(1.983,1.409,.177),'Graphite')
    box((0,0,-.114),(1.819,1.282,.087),'Warm')
    finish()
reflect();bend();turn();highway();board();pole();wires();fence();pipe();tower();railwire();warning();guide()
save()
group_photo('signs',[('Gantry',0,4,.76),('Post',-9,-3,1.73),('ArcLamp',-11,-2,.91),('RanchRail',9,-3,1.31),('Chevron',-5.85,-3,1.19),('Yield',-2.94,-2,1.),('Fingerpost',1.118,-3,.9),('SpeedDisc',5.105,-3,1.085),('UtilityPole',10.,2.,.951),('Drain',7.315,-2,.827)],26.8,3.244,.137,.123)
group_photo('spires',[('Needle',0,0,1.)],131.,26.,.425,.27)

