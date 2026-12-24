palette()
def wheelset(style,xx,spacing,radius,width,spokes):
    rugged=style in ['rally','suv','pickup']
    vintage=style in ['muscle','roadster']
    ir=radius*(.585 if rugged or vintage else .739)
    for side in [-1,1]:
        side_id='L' if side<0 else 'R'
        for end in [-1,1]:
            tag=('F' if end>0 else 'R')+side_id
            x=xx*side;y=spacing*end;z=radius
            o=Vector((x,y,z));d=Vector((side,0,0));t=width*.5
            part('Wheel_'+tag,o)
            lathe(o,d,[(-t,ir),(-t*.99,radius*.88),(-t*.84,radius*.97),(-t*.69,radius),(t*.69,radius),(t*.91,radius*.962),(t,radius*.865),(t,ir)],'Rubber',36,True,True)
            for g in [-.49,0,.49]:
                lathe(o,d,[(t*g-.006,radius+.001),(t*g+.006,radius+.001)],'Deep',32)
            if rugged:
                for k in range(24):
                    a=k*pi/12
                    for s in [-1,1]:
                        box(o+Vector((t*s*.48,radius*.989*cos(a),radius*.989*sin(a))),(t*.90,.021,.044),'Tread',(a,0,s*.12))
            ring(o+d*(t*1.003),d,radius*.838,.0035,'Tread',32,4)
            if style=='roadster':ring(o+d*t,d,radius*.783,.016,'Stripe',36,6)
            lathe(o,d,[(-t,ir*.97),(t*.87,ir),(t*1.015,ir*.963),(t*1.015,ir*.9),(-t,ir*.89)],'Graphite',32)
            ring(o+d*t,d,ir*.951,.009,'Rim',36,5)
            cyl(o-d*t,o+d*(t+.007),ir*.247,'Rim',16)
            cyl(o+d*(t+.007),o+d*(t+.015),ir*.142,'Graphite',12)
            for j in range(5):
                a=j*2*pi/5
                u=o+Vector((0,.191*ir*cos(a),.191*ir*sin(a)))
                cyl(u+d*t,u+d*(t+.014),.006,'Steel',6)
            # Different spoke patterns. Alternative solid aero rings are selectable in the workshop.
            part('Spokes_'+tag,o)
            for j in range(spokes):
                a=j*2*pi/spokes
                for ang in ([-.13,.13] if style in ['gt','coupe','super','sedan'] else [0.]):
                    p=o+d*(t*.775)+Vector((0,cos(a),sin(a)))*ir*.198
                    q=o+d*(t*.98)+Vector((0,cos(a+ang+.075),sin(a+ang+.075)))*ir*.944
                    cyl(p,q,ir*(.123 if spokes<=6 and not ang else .068),'Rim',6,ir*(.17 if spokes<=6 and not ang else .049))
            part('Aero_'+tag,o)
            lathe(o,d,[(t*.84,.23*ir),(t*.951,.67*ir),(t*.95,.796*ir)],'Rim',32)
            for j in range(9):
                a=j*2*pi/9
                p=o+d*(t*.87)+Vector((0,cos(a),sin(a)))*ir*.756
                q=o+d*(t*.984)+Vector((0,cos(a+.19),sin(a+.19)))*ir*.946
                cyl(p,q,.023,'Rim',5)
            part('Disc_'+tag,o)
            cyl(o+d*(t*.12),o+d*(t*.56),ir*.79,'Steel',28)
            cyl(o+d*(t*.58),o+d*(t*.64),ir*.34,'Graphite',16)
            ring(o+d*(t*.566),d,ir*.591,.004,'Satin',24,4)
            box(o+Vector((t*.475*side,-ir*.597,0)),(.071,ir*.35,ir*.983),'Caliper',bevel=.016)
def frame_structure(style,W,L,wb,R,fx,low,belt,front,tail):
    # A pressed floor, notched frame rails, two crossmembers, hubs and
    # a separate rear crash structure. Individual rings in the extrusion
    # give the remaining tub enough local topology to concertina.
    w=W*.5
    s=wb*.5
    mid=s-R-.098
    part('Body')
    def rail(x,y1,y2,width,h,z,m,segments=14,bow=.0):
        rings=[]
        for k in range(segments+1):
            a=k/segments
            y=mix(y1,y2,a)
            t=z+bow*sin(pi*a)
            rings.append([(x+width*u*.5,y,t+h*v*.5) for u,v in [(-.8,-1),(.8,-1),(1,-.6),(1,.6),(.8,1),(-.8,1),(-1,.6),(-1,-.6),(-.8,-1)]])
        grid(rings,m,False,False)
        for k in (0,-1):
            verts=rings[k][:-1]
            mesh(verts,[tuple(range(8) if k==0 else range(7,-1,-1))],m)
    rail(0,-mid-.073,mid+.133,W*.805,.123,low+.068,'Graphite',8)
    for y in (-mid,mid):
        box((0,y,low+(belt-low)*.412),(W*.687,.092,(belt-low)*.755),'Graphite',bevel=.023)
        for j in range(-3,4):
            box((j*w*.17,y+.046*(1 if y>0 else -1),low+(belt-low)*.426),(.046,.044,(belt-low)*.521),'Satin',bevel=.014)
    for sign in [-1,1]:
        rail(sign*w*.691,-mid,mid,.071,(belt-low)*.49,low+(belt-low)*.294,'Dash',6)
        rail(sign*w*.444,tail+.119,front-.139,.107,.118,low+.15,'Steel',17,.031)
        for q in [-1,1]:
            y=s*q
            # Rails and triangulated suspension mount, exposed by a lost wheel.
            if sign<0:box((0,y,low+.182),(W*.653,.128,.125),'Satin',bevel=.021)
            cyl((sign*w*.245,y,low+.213),(fx*sign,y,R),.036,'Steel',10)
            cyl((sign*w*.572,y,R),(fx*.986*sign,y,R),.074,'Satin',10,.052)
            cyl((sign*fx*.74,y,R+.246),(sign*fx*.92,y,R-.032),.028,'Steel',8)
            for i in range(4):
                p=Vector((sign*fx*(.778+i*.033),y,R+.19-i*.048))
                ring(p,(sign*.34,0,-1),.057,.009,'Caliper',9,4)
            for side in [-1,1]:
                beam((sign*w*.463,y+.222*side,low+.142),(fx*.914*sign,y,R-.036),.046,.037,'Graphite')
            beam((sign*w*.392,q*mid,belt-.136),(sign*w*.559,y,R+.253),.048,.057,'Steel')
        rail(sign*w*.343,tail+.239,front-.179,.321,.052,low+.065,'Graphite',19)
        beam((sign*w*.612,tail+.151,low+.205),(sign*w*.531,tail+.51,low+.359),.052,.046,'Steel')
        beam((sign*w*.593,front-.181,low+.282),(sign*w*.471,s,low+.22),.051,.049,'Graphite')
    for q in (-1,1):
        # Tapered, fluted crash bars and perforated mounting plates.
        y=tail+.135 if q<0 else front-.149
        for k in range(-3,4):
            x=k*w*.181
            p=(x-w*.091,y-q*.081*(k-.5)**2/9,low+.254)
            b=(x+w*.091,y-q*.081*(k+.5)**2/9,low+.254)
            beam(p,b,.083,.137,'Satin')
            cyl((x,y-q*.092,low+.253),(x,y+q*(.047-.081*k*k/9),low+.253),.039,'Deep',9)
        for a in [-1,1]:
            beam((a*.603*w,y,low+.314),(a*.413*w,q*(s-.156),low+.423),.043,.051,'Steel')
    # Exposed drive unit, differential, transmission and exhaust.
    drive=-1 if style!='super' else 1
    cy=s*drive
    cyl((0,-mid,low+.153),(0,mid,low+.153),.047,'Satin',12)
    cyl((0,cy+drive*.15,low+.232),(0,cy-drive*.268,low+.234),.154,'Satin',12,.089)
    for j in (-1,1):
        cyl((.212*j,cy-.245,low+.268),(.212*j,cy+.252,low+.268),.108,'Graphite',12)
        for rel in (-.195,.0,.195):
            ring((.212*j,cy+rel,low+.268),(0,1,0),.108,.012,'Steel',12,4)
        tube([(.191*j,cy+.241,low+.269),(.314*j,cy+.351,low+.225),(.317*j,cy+.674,low+.173)],.032,'Steel',7)
        tube([(.476*j* w,tail+.26,low+.161),(.323*j,tail+.39,low+.133),(.288*j,-s,low+.111),(.271*j,.214,low+.096)],.036,'Satin',8)
def license_plate(y,z,facing=1,wide=.465):
    numbers={'Pico':'114','Vesper':'216','Ferro':'369','Strale':'742','Caligo':'805','Mirra':'926','Riva':'071','Skarn':'410','Bison':'653','Lido':'032'}
    box((0,y,z),(wide+.034,.029,.131),'Graphite',bevel=.009)
    box((0,y+.016*facing,z),(wide,.011,.114),'Plate',bevel=.003)
    # A small purpose-drawn registration in strokes, visible on the back of the car.
    glyph={'L':[(-2,3),(-2,-3),(2,-3)],'F':[(2,3),(-2,3),(-2,-3),(-2,0),(1,0)],'7':[(-2,3),(2,3),(-1,-3)],'2':[(-2,3),(2,3),(2,0),(-2,0),(-2,-3),(2,-3)],'4':[(-2,3),(-2,0),(2,0),(2,3),(2,-3)],'1':[(0,3),(0,-3)]}
    glyph.update({
      '0':[(-2,3),(2,3),(2,-3),(-2,-3),(-2,3)],
      '3':[(-2,3),(2,3),(2,0),(-1,0),(2,0),(2,-3),(-2,-3)],
      '5':[(2,3),(-2,3),(-2,0),(2,0),(2,-3),(-2,-3)],
      '6':[(2,3),(-2,3),(-2,-3),(2,-3),(2,0),(-2,0)],
      '8':[(-2,0),(-2,-3),(2,-3),(2,3),(-2,3),(-2,0),(2,0)],
      '9':[(2,0),(-2,0),(-2,3),(2,3),(2,-3),(-2,-3)]})
    for i,sym in enumerate('LF '+numbers[key]):
        if sym==' ':continue
        pts=[(-facing*((i-2.5)*.064+a*.0105),y+.024*facing,z+b*.0124) for a,b in glyph[sym]]
        tube(pts,.0068,'Deep',5)
    box((facing*.212,y+.023*facing,z),(.037,.006,.108),'GlowBlue')
def build_car(idx):
    name,style,L,W,H,wb,R,T,low,belt,cowl,ra,rb,deck,cw,drop,tailtone,paint,spokes=FLEET[idx]
    start('Cars',name,((idx%5-2)*3.65,(idx//5)*7,0))
    P='Paint_'+name
    mat(P,paint,.47,.245)
    rugged=style in ['suv','pickup','rally']
    race=style in ['coupe','super','rally']
    retro=style in ['roadster','muscle']
    open_top=style=='roadster'
    half=L*.5;w=W*.5;s=wb*.5
    rr=R+(.103 if rugged else .057)
    fx=w-T*.49-.018
    arch_g=.015 if rugged else .005
    front=half-.046
    tail=-half+.048
    def wid(y):
        t=y/half
        waist=.055 if style in ['gt','super','coupe','roadster'] else .025
        return w*(1-waist*max(0,1-(t/.62)**2)-(.097 if not rugged else .044)*max(0,(abs(t)-.72)/.28)**2+(.015 if t<0 and race else 0))
    def top(y):
        t=y/half
        base=belt+tailtone*clamp((-t-.2)/.8)-drop*clamp((y-cowl*.72)/(half-cowl*.72))**1.58
        if style=='super':base-=.058*clamp(t)
        if open_top:base+=.056*cos(t*3)
        return base
    def bump(y):
        return (.097 if race or style in ['gt','roadster'] else .037)*max(0,1-((abs(y)-s)/.67)**2)**2
    def side_z(y):return top(y)+bump(y)-.015
    def sill(y):return low+(.051 if race else .028)*(abs(y)/half)**4
    def hole(y):
        d=abs(abs(y)-s)
        if d>rr: return sill(y)
        return max(sill(y),R+sqrt(max(0,rr*rr-d*d)))
    def roof(y):
        return H-.020*((y-.5*(ra+rb))/(.5*(ra-rb)))**2
    wheelset(style,fx,s,R,T,spokes)
    frame_structure(style,W,L,wb,R,fx,low,belt,front,tail)
    # Mechanical bays
    part('Engine')
    bay=-1 if style=='super' else 1
    box((0,bay*(s+.08),low+.264),(W*.504,.76,.354),'Satin',bevel=.044)
    box((0,bay*(s+.09),low+.453),(.595,.63,.127),'Graphite',bevel=.044)
    for a in [-1,1]:
        for i in range(4):
            y=bay*(s-.164+i*.164)
            cyl((a*.25,y,low+.43),(a*.447,y,low+.234),.056,'Steel',9)
        box((a*.21,bay*(s+.09),low+.488),(.052,.557,.092),'Caliper',bevel=.013)
    for i in range(10):
        box((0,front-.19,low+.12+i*.033),(W*.604,.082,.016),'Satin')
    # Fenders and sculpted doors. The arch outline is part of the surface topology.
    gapA=-s+rr+.032;gapB=s-rr-.032
    for side in [-1,1]:
        suffix='L' if side<0 else 'R'
        cuts=[(tail,gapA,'Panel_R'+suffix),(gapA,gapB,'Door_'+suffix),(gapB,front,'Panel_F'+suffix)]
        for a,b,id in cuts:
            part(id,(side*w*.824,(a+b)*.5,(low+belt)*.5))
            yy=[mix(a,b,i/11) for i in range(12)]
            if 'Panel' in id:
                mid=s if a>0 else -s
                yy=[x for x in yy if abs(x-mid)>rr+.017]
                yy+= [mid-rr-.012]+[mid-rr*cos(i*pi/20) for i in range(21)]+[mid+rr+.012]
            yy=sorted(set(min(b,max(a,y)) for y in yy))
            lines=[]
            for y in yy:
                ww=wid(y);bot=hole(y);hi=max(bot+.034,side_z(y))
                u=clamp((bot-low)/.24)
                lines.append([(side*ww*k,y,mix(bot,hi,q)) for k,q in [
                  (.904+.072*u,0),(.949+.055*u,.092),(.951+.041*u,.23),(.981+.011*u,.632),(1,.836),(.988,.945),(.936,1)]])
            grid(lines,P,side>0)
            # rolled shoulder
            grid([[(side*wid(y)*.936,y,max(hole(y)+.034,side_z(y))),(side*wid(y)*.856,y,top(y)+.47*bump(y)+.012),(side*wid(y)*.717,y,top(y)+.013)] for y in yy],P,side>0)
            if 'Panel' in id:
                mid=s if a>0 else -s
                arc=[(side*wid(y)*1.002,y,z) for y,z in [(mid-rr,sill(mid))]+[(mid-rr*cos(i*pi/24),R+rr*sin(i*pi/24)) for i in range(25)]+[(mid+rr,sill(mid))]]
                tube(arc,.038 if rugged else .017,'Graphite' if rugged else P,8)
                grid([[p,(p[0]*.708,p[1],p[2]-.009)] for p in arc],'Rubber',side<0)
            else:
                for y in [a+.009,b-.009]+([-.123] if style in ['hatch','sedan','suv','rally','pickup'] else []):
                    tube([(side*wid(y)*k,y,mix(sill(y),side_z(y),f)) for k,f in [(.956,.15),(.983,.627),(1.004,.84),(.99,.949),(.938,1)]],.0055,'Deep',5)
                for y in ([.063,-.705] if style in ['hatch','sedan','rally','suv'] else [a+.205]):
                    box((side*wid(y)*1.002,y,side_z(y)-.121),(.021,.174,.032),'Forged' if retro else 'Graphite',bevel=.008)
                if style=='super':
                    # Sculpted side scoop with a contrasting lower blade.
                    j=gapA+.076
                    heights=[(j,low+.113,belt-.093),(j+.188,low+.136,belt-.137),(j+.72,low+.195,belt-.286),(gapB-.05,low+.205,low+.215)]
                    grid([[(side*wid(t)*m,t,z) for m,z in [(1.021,za),(1.014,zb)]] for t,za,zb in heights],'Deep',side>0,False)
                    for x,a,b in [(.0,-.007,.023),(.04,.035,.062)]:
                        grid([[(side*wid(t)*(1.027+off*.28),t,za+off) for off in (a,b)] for t,za,zb in heights[:-1]],'Satin' if x else P,side>0,False)
                    tube([(side*wid(t)*1.024,t,zb) for t,za,zb in heights],.014,P,7)
                    for k in range(4):
                        y=j+.066+k*.059
                        beam((side*wid(y)*1.023,y,low+.185),(side*wid(y)*1.023,y-.04,belt-.133-.021*k),.022,.021,'Graphite')
                elif style=='coupe':
                    (j,k)=(gapA+.065,gapA+.456)
                    grid([[(side*wid(t)*1.001,t,z) for z in heights] for t,heights in [(j,[low+.135,belt-.177]),(k,[low+.239,belt-.312])]],'Graphite',True,False)
                    beam((side*wid(j)*1.01,j,low+.128),(side*wid(k)*1.01,k,low+.231),.029,.026,P)
        part('Sill_'+suffix,(side*w*.952,0,low+.052))
        box((side*w*.944,(gapA+gapB)*.5,low+.053),(.111,gapB-gapA+.036,.107),'Graphite',bevel=.019)
        if race: box((side*w*.995,0,low+.027),(.041,gapB-gapA,.024),P,bevel=.007)
    # Hood and tail panels are independent deformable lids.
    def lidz(y,u):return top(y)+.013+(.041 if style!='super' else .025)*(1-u*u)+.023*max(0,1-abs(abs(u)-.762)*9)
    for a,b,id in [(cowl,front,'Hood'),(tail,deck,'Hatch')]:
        part(id,(0,(a+b)*.5,top((a+b)*.5)))
        if style=='pickup' and id=='Hatch':
            box((0,(a+b)*.5,low+.426),(W*.766,b-a,.127),'Graphite',bevel=.024)
            for u in range(-6,7):box((u*.103,(a+b)*.5,low+.497),(.036,b-a,.033),'Rubber')
            for sign in [-1,1]:
                box((sign*w*.701,(a+b)*.5,(belt+low+.448)*.5),(.086,b-a,belt-low-.452),'Graphite')
            continue
        us=[-1,-.87,-.76,-.63,-.48,-.23,0,.23,.48,.63,.76,.87,1]
        yy=[mix(a,b,j/12) for j in range(13)]
        grid([[(u*wid(y)*.718,y,lidz(y,u)) for u in us] for y in yy],P)
        for sg in [-1,1]:
            tube([(sg*wid(y)*.714,y,lidz(y,1)+.001) for y in yy],.005,'Deep',5)
            if style in ['super','rally','muscle','gt'] and (id=='Hood' or style=='super'):
                for j in range(5):
                    y=mix(a,b,.21+j*.079)
                    def lvr(t,x):return (wid(t)*x*.718*sg,t,lidz(t,x)+.009)
                    quad(lvr(y,.19),lvr(y,.614),lvr(y+.037,.614),lvr(y+.037,.19),'Deep')
            part('Stripes')
            grid([[(u*wid(y)*.718*sg,y,lidz(y,u)+.005) for u in [.031,.23]] for y in yy],'Stripe',sg<0)
            part(id)
    # Windscreen, rear glass, A/B/C pillars and canopy.
    def window_point(u,t,isfront):
        end=cowl if isfront else deck
        high=ra if isfront else rb
        y=mix(end,high,t)+(.066 if isfront else -.044)*(1-u*u)*sin(t*pi)
        x=u*mix(wid(end)*.904,w*cw,t)
        z=mix(top(end)+.041,roof(high)-.014,t)+(.021+.014*t)*(1-u*u)
        return (x,y,z)
    for forward in [True,False]:
        if not forward and open_top:continue
        part('Glass_F' if forward else 'Glass_Back',(0,.5*(cowl+ra if forward else deck+rb),.5*(H+belt)))
        grid([[window_point(i/8,j/6,forward) for i in range(-8,9)] for j in range(7)],'Glass',forward)
        part('Roof')
        for v in [0,1]:
            tube([window_point(i/8,v,forward) for i in range(-8,9)],.027,'Graphite',7)
        for sg in [-1,1]:
            tube([window_point(sg,j/5,forward) for j in range(6)],.038 if forward else .055,P,9)
    if not open_top:
        yy=[mix(rb,ra,j/9) for j in range(10)]
        grid([[(w*cw*u,y,roof(y)+.04*(1-u*u)) for u in [-1,-.897,-.61,-.3,0,.3,.61,.897,1]] for y in yy],('Graphite' if style in ['super','coupe','hatch','rally'] else P))
        for side in [-1,1]:
            tube([(w*cw*side,y,roof(y)-.013) for y in yy],.038,P,8)
            part('Glass_'+('L' if side<0 else 'R'),(side*w*.818,0,(belt+H)/2))
            def window(t,u):
                p=Vector(window_point(side,t,False)).lerp(Vector(window_point(side,t,True)),u)
                p.x+=side*.026*sin(pi*u)
                return p
            grid([[window(j/4,i/9) for i in range(10)] for j in range(5)],'Glass',side<0)
            part('Roof')
            for u in ([.505,.117] if style in ['hatch','sedan','rally','suv'] else [.183]):
                tube([window(j/4,u) for j in range(5)],.036,'Graphite',7)
            tube([window(0,i/10) for i in range(11)],.028,'Graphite',7)
            grid([[window(j/4,u) for u in [0,.154 if not rugged else .094]] for j in range(5)],P,side<0)
            # bridge between belt and glass seal
            grid([[window(0,i/16),(side*wid(window(0,i/16).y)*.933,window(0,i/16).y,side_z(window(0,i/16).y)-.013)] for i in range(17)],P,side>0)
    else:
        for sign in [-1,1]:
            tube([(sign*.42+.201*cos(i*pi/12),-.705,belt+.278*sin(i*pi/12)) for i in range(13)],.031,'Forged',10)
            box((sign*.724,-.18,belt),(.104,1.683,.062),'Leather',bevel=.025)
    # Cockpit, seat stitching, dash controls, mirrors.
    part('Interior')
    dash_y=cowl-.161
    dash_z=belt-.052
    box((0,dash_y,dash_z-.091),(W*.85,.435,.255),'Dash',bevel=.056)
    box((0,dash_y-.22,dash_z-.056),(W*.807,.033,.053),'Satin',bevel=.012)
    box((0,dash_y-.25,dash_z-.064),(.32,.039,.169),'Deep',(.163,0,0),.012)
    for j in range(4):
        box((-.038+.024*j,dash_y-.275,dash_z-.029-.019*j),(.167-.023*j,.012,.006),'Dial')
    box((0,.087,belt-.309),(.247,1.185,.315),'Leather',bevel=.051)
    cyl((0,.315,belt-.18),(0,.284,belt-.043),.018,'Forged',9)
    ellip((0,.284,belt-.044),(.039,.043,.038),'Graphite',10,5)
    xs=w*.418
    for a in [-1,1]:
        x=a*xs
        for back in ([0,-.632] if style in ['suv','sedan','hatch','rally'] else [0]):
            box((x,.016+back,low+.28),(.497,.492,.145),'Leather',bevel=.063)
            box((x,-.224+back,(low+belt)*.5+.177),(.492,.13,belt-low-.031),'Leather',(.189,0,0),.051)
            box((x,-.278+back,belt+.109),(.252,.141,.198),'Dash',(.14,0,0),.055)
            for j in [-1,1]:
                box((x+j*.193,-.146+back,belt-.147),(.066,.105,.375),P if race else 'Cloth',(.19,0,0),.027)
        # Tears away with its parent door, exposing the seat and sill.
        part('Door_'+('L' if a<0 else 'R'))
        box((a*w*.842,.012,belt-.196),(.104,min(1.55,gapB-gapA),.352),'Dash',bevel=.041)
        box((a*w*.785,.128,belt-.146),(.043,.626,.05),'Satin',bevel=.014)
        part('Interior')
        # dashboard air vents
        for j in [-1,1]:
            x2=(.646+.034*j)*a
            cyl((x2,dash_y-.22,dash_z-.085),(x2,dash_y-.245,dash_z-.085),.026,'Deep',10)
        part('Mirror_'+('L' if a<0 else 'R'),(a*w,cowl-.186,belt+.109))
        beam((a*w*.893,cowl-.165,belt+.062),(a*w*1.094,cowl-.216,belt+.152),.054,.038,'Graphite')
        box((a*w*1.102,cowl-.226,belt+.161),(.211,.132,.113),P,(0,0,-a*.205),.049)
        box((a*w*1.092,cowl-.29,belt+.158),(.167,.014,.076),'Mirrors',(0,0,-a*.205),.006)
        part('Interior')
    # Hooded binnacle, live white speed and red rev needles. Angular sweep
    # in Blender X/Z matches Godot X/Y after GLB import.
    gz=belt+(.056 if H-belt>.445 else .012)
    gy=dash_y-.153
    box((-xs,gy+.063,gz-.027),(.443,.184,.187),'Dash',bevel=.047)
    for a in [-1,1]:
        x=-xs+.099*a
        o=(x,gy-.027,gz)
        cyl(o,(x,gy-.044,gz),.094,'Deep',32)
        ring((x,gy-.046,gz),(0,-1,0),.085,.005,'Satin',32,6)
        for k in range(25):
            q=pi*1.25-k*pi/16
            p=Vector((x,gy-.05,gz))
            v=Vector((cos(q),0,sin(q)))
            beam(p+(.06 if k%2==0 else .066)*v,p+.076*v,.004,.004,'Dial' if k<21 or a>0 else 'Tail')
        cyl(p,(x,gy-.059,gz),.016,'Satin',13)
        p.y=gy-.058
        part('Needle_RPM' if a<0 else 'Needle_Speed',p)
        beam(p+Vector((-.012,0,0)),p+Vector((.065,0,0)),.005,.006,'Tail' if a<0 else 'Dial')
        part('Interior')
        tube([(x+.095*cos(k*pi/16),gy-.072,gz+.095*sin(k*pi/16)) for k in range(17)],.008,'Graphite',6)
    st=Vector((-xs,cowl-.523,belt-.153))
    cyl(st,(-xs,dash_y-.15,belt-.17),.059,'Graphite',14)
    part('Steering',st)
    ring(st,(0,-1,0),.171,.019,'Leather' if not retro else 'Graphite',32,8)
    for k in [0,pi,1.5*pi]:
        q=st+Vector((cos(k)*.164,0,sin(k)*.164))
        cyl(st,q,.033,'Satin',7,.019)
    cyl(st+Vector((0,.043,0)),st-Vector((0,.025,0)),.067,'Dash',16)
    beam(st+Vector((-.014,-.028,-.018)),st+Vector((.01,-.028,.019)),.012,.012,'Badge')
    # Slim centre stripe and thumb switches.
    for a in [-1,1]:
        box(st+Vector((a*.094,-.027,0)),(.045,.012,.042),'Graphite',bevel=.004)
        for k in [-1,1]:
            box(st+Vector((a*.094,-.036,.008*k)),(.021,.006,.005),'Dial')
    if race:
        box(st+Vector((0,0,.172)),(.021,.038,.036),'Badge',bevel=.006)
    # Two different fascias. Rolled bumpers with faceted inset grilles.
    for e in [-1,1]:
        id='F' if e==1 else 'R'
        face=front if e==1 else tail
        fw=wid(face);fz=top(face)
        part('Bumper_'+id,(0,face,.5*(low+fz)))
        ulist=[-1,-.964,-.887,-.71,-.54,-.36,0,.36,.54,.71,.887,.964,1]
        def yp(u):return face+e*(.018-.115*max(0,(abs(u)-.71)/.29)**2)
        def fpos(u,v,extra=0):
            return (u*fw,yp(u)+e*extra,v)
        profile=[(low+.018,.952,-.066),(low+.069,.991,-.019),(low+.113,1,0),(fz-.208,.999,-.004),(fz-.101,.991,-.022),(fz-.018,.949,-.043)]
        grid([[(fw*u*mult,yp(u)+e*yo,z) for u in ulist] for z,mult,yo in profile],P,e>0)
        for a in [-1,1]:
            grid([[(fw*a*mult*.991,yp(a)+e*yo,z),(fw*a*.97,face-e*.227,z)] for z,mult,yo in profile],P,a*e<0)
        grid([[(fw*u*.95,yp(u)-e*.043,fz-.021) for u in ulist],[(fw*u,face-e*.026,lidz(face,u/.72) if abs(u)<=.72 else fz+.006) for u in ulist]],P,e<0)
        # Undercut lip follows the actual crown of each hood and tail panel.
        if style!='pickup' or e==1:
            grid([[(u*fw,face,lidz(face,u/.718) if abs(u)<.718 else top(face)+.012) for u in ulist],[(u*fw*.971,yp(u)-e*.053,fz-.055) for u in ulist]],P,e>0)
        else:
            box((0,face,belt-.052),(fw*1.72,.089,.108),'Graphite',bevel=.02)
        box((0,face+e*.002,low+.038),(W*.903,.206,.078),'Forged' if retro else 'Graphite',bevel=.025)
        if e==1:
            if style=='roadster':
                ellip((0,face+.042,low+.217),(.478,.062,.154),'Forged',22,10,0,0,True)
                ellip((0,face+.069,low+.217),(.433,.047,.129),'Deep',22,10,0,0,True)
                for j in range(-5,6):
                    box((j*.072,face+.115,low+.215),(.012,.014,.223-.0049*j*j),'Forged')
            elif style in ['suv','pickup']:
                box((0,face+.024,low+.467),(1.145,.114,.443),'Graphite',bevel=.054)
                for j in range(-4,5):
                    box((j*.12,face+.089,low+.476),(.055,.034,.356),'Steel' if style=='suv' else 'Satin',bevel=.014)
                box((0,face+.072,low+.086),(1.87,.232,.163),'Graphite',bevel=.042)
                box((0,face+.173,low+.081),(.953,.072,.192),'Steel',bevel=.025)
                for a in [-1,1]:
                    box((.74*a,face+.154,low+.095),(.193,.092,.057),'LED',bevel=.018)
            elif style=='super':
                # Low three-chamber front, with arrow-shaped outer air ducts.
                box((0,face+.042,low+.139),(fw*1.715,.112,.173),'Deep',bevel=.023)
                for a in [-1,1]:
                    for j in range(4):
                        box((a*(.097+.085*j),face+.101,low+.141),(.023,.029,.118),'Graphite',(0,a*.36,0))
                    beam((a*.196,face+.113,low+.211),(a*.432,face+.117,low+.032),.04,.04,P)
                    beam((a*.451,face+.14,low+.046),(a*.859,face+.116,low+.162),.031,.036,'Satin')
                    beam((a*.411,face+.146,low+.043),(a*.828,face+.108,low+.081),.031,.032,P)
                    tube([(a*.03,face+.043,fz+.012),(a*.402,face+.052,fz-.046),(a*.696,face+.061,fz-.02)],.022,P,7)
                box((0,face+.069,low+.014),(W*.878,.176,.045),'Graphite',bevel=.018)
            elif style=='gt':
                for a in [-1,1]:
                    box((a*.247,face+.024,low+.273),(.459,.095,.351),'Graphite',bevel=.044)
                    for v in range(6):
                        box((a*(.07+v*.069),face+.082,low+.268),(.017,.012,.279-.006*(v-2)**2),'Steel')
            elif style=='hatch':
                box((0,face+.026,low+.212),(1.252,.113,.27),'Graphite',bevel=.04)
                box((0,face+.057,fz-.125),(1.035,.078,.074),'Deep',bevel=.012)
                box((0,face+.097,fz-.14),(1.035,.012,.021),'Caliper')
                for a in [-1,1]:
                    box((a*.635,face+.027,low+.22),(.082,.13,.238),P,(0,a*.244,0),.024)
            else:
                box((0,face+e*.013,low+(fz-low)*.417),(fw*1.119,.084,(fz-low)*.445),'Deep',bevel=.035)
                for j in range(5):
                    z=low+(fz-low)*(.257+j*.069)
                    box((0,face+e*.058,z),(fw*(1.037-j*.036),.016,.012),'Forged' if style in ['muscle','sedan'] else 'Satin',bevel=.004)
                if style=='muscle':
                    box((0,face+.018,fz-.123),(W*.835,.071,.196),'Graphite',bevel=.027)
                if style=='sedan':
                    box((0,face+.059,fz-.144),(1.043,.052,.046),'Forged',bevel=.016)
            for a in [-1,1]:
                if (race and style!='super') or style=='gt':
                    box((a*fw*.738,face+.007,low+(fz-low)*.374),(fw*.294,.079,(fz-low)*.34),'Graphite',(0,0,-a*.102),.033)
                    for v in range(3):box((a*fw*.724,face+.051,low+(fz-low)*(.289+v*.085)),(fw*.214,.019,.014),'Satin')
                if style=='super':
                    beam((a*fw*.874,face+.035,low+.05),(a*fw*.605,face+.062,low+.223),.037,.029,P)
            if style=='coupe':
                for a in [-1,1]:
                    beam((a*.44,face+.06,low+.091),(a*.554,face+.061,fz-.127),.056,.064,P)
                    beam((a*.451,face+.061,low+.066),(a*.788,face+.04,low+.117),.035,.039,'Graphite')
                    part('Panel_F'+('L' if a<0 else 'R'))
                    for k in range(3):
                        t=s-.152+k*.079
                        tube([(a*wid(t)*q,t,top(t)+.016+mix(.009,.618,(q-.734)/.164)*bump(t)) for q in [.734,.792,.866,.898]],.009,'Deep',6)
                    part('Bumper_F')
            if style in ['sedan','hatch']:
                for a in [-1,1]:
                    box((a*.681,face+.018,low+.184),(.221,.096,.125),'Graphite',bevel=.037)
                    box((a*.684,face+.072,low+.192),(.147,.012,.027),'LED',bevel=.004)
                    beam((a*.549,face+.082,low+.113),(a*.749,face+.063,low+.115),.019,.021,'Forged')
            if rugged:license_plate(face+(.216 if style!='rally' else .069),low+(.115 if style!='rally' else .217),e)
        elif style=='super':
            # High central outlets in a louvred panel and a rising diffuser.
            box((0,face-.019,low+.342),(fw*1.807,.085,.576),'Graphite',bevel=.049)
            box((0,face-.058,low+.404),(fw*1.673,.032,.331),'Deep',bevel=.012)
            for a in [-1,1]:
                for j in range(6):
                    box((a*fw*.523,face-.079,low+.273+j*.049),(fw*(.571+.037*j),.021,.012),'Satin',(.17,0,0),.004)
                beam((a*.359,face-.097,low+.183),(a*fw*.874,face-.104,low+.455),.062,.059,P)
                beam((a*fw*.865,face-.104,low+.448),(a*fw*.931,face-.018,low+.244),.057,.067,P)
                for i in range(3):
                    x=a*(.334+i*.138)
                    beam((x,face+.05,low+.041),(x,face-.157,low+.093+i*.033),.027,.157,'Deep')
                for j in range(2):
                    x=a*(.075+.143*j)
                    cyl((x,face+.041,low+.438),(x,face-.118,low+.438),.069,'Forged',12)
                    cyl((x,face-.119,low+.438),(x,face-.125,low+.438),.056,'Deep',12)
            license_plate(face-.112,low+.194,e)
        else:
            box((0,face-.019,low+.145),(W*.758,.096,.215),'Graphite',bevel=.033)
            for a in [-1,1]:
                for q in ([.609,.753] if style in ['coupe','gt','super','muscle'] else ([.693] if a<0 or style in ['rally','roadster'] else [])):
                    x=a*q*fw
                    cyl((x,face+.092,low+.149),(x,face-.118,low+.149),.058,'Forged',18)
                    cyl((x,face-.12,low+.149),(x,face-.123,low+.149),.045,'Deep',16)
                for q in ([.121,.262,.42] if race or style in ['gt','muscle'] else []):box((a*q*fw,face-.055,low+.068),(.023,.279,.135),'Rubber',(.115,0,0))
            if style in ['coupe','gt','rally','muscle']:
                for a in [-1,1]:
                    # Split heat outlets between plate and fenders.
                    x=a*fw
                    box((x*.611,face-.025,low+.388),(.346,.086,.143),'Deep',(0,-a*.043,0),.032)
                    for j in range(5):
                        box((a*(fw*.611-.117+j*.057),face-.071,low+.387),(.017,.017,.113-.008*abs(j-2)),'Satin',(0,a*.35,0))
                    box((x*.622,face-.057,low+.284),(.218,.021,.022),'Tail',bevel=.008)
                    beam((x*.793,face-.058,low+.536),(x*.899,face-.009,low+.092),.037,.046,'Graphite')
                box((0,face-.044,low+(fz-low)*.489),(.601,.04,.189),'Graphite',bevel=.017)
            if style in ['hatch','sedan','pickup']:
                head=low+(fz-low)*.489
                box((0,face-.024,head),(.575,.101,.178),'Graphite',bevel=.04)
                box((0,face-.064,head+.102),(.605,.037,.026),'Satin' if style!='sedan' else 'Forged',bevel=.009)
                for a in [-1,1]:
                    box((a*fw*.747,face-.039,low+.278),(.233,.069,.057),'Deep',bevel=.013)
                    box((a*fw*.737,face-.078,low+.278),(.154,.016,.022),'Tail',bevel=.007)
                    if style=='pickup':
                        box((a*fw*.854,face-.025,low+.579),(.021,.055,.54),'Deep')
                        box((a*.521,face-.061,low+.097),(.281,.147,.065),'Steel',bevel=.021)
            if style in ['suv','pickup','rally']:
                for a in [-1,1]:
                    box((a*fw*.76,face-.051,low+.19),(.203,.082,.048),'Tail',bevel=.018)
                box((0,face-.091,low+.055),(.339,.113,.067),'Satin',bevel=.011)
            license_plate(face-.079,low+(fz-low)*.489,e)
        # Black lenses with signatures per model, plus central diagonal insignia.
        zh=fz-(.128 if not rugged else .158)
        if style in ['coupe','super','gt','muscle','sedan','hatch'] and e<0:
            box((0,face+e*.014,zh),(fw*1.797,.092,.161),'Deep',bevel=.037)
        else:
            for a in [-1,1]:box((fw*a*.653,face+e*.006,zh),(fw*.542,.082,.155),'Graphite',(0,0,-a*e*.125),.034)
        for a in [-1,1]:
            beam((a*.011,face+e*.079,zh+.035),(a*.046,face+e*.079,zh-.017),.014,.016,'Forged')
        if e<0:
            part('Lights_Reverse')
            for a in [-1,1]:box((a*fw*.471,face-.069,zh-.042),(.136,.016,.021),'Reverse',bevel=.006)
        part('Lights_'+id,(0,face,zh))
        glow='LED' if e==1 else 'Tail'
        for a in [-1,1]:
            def signal(seq,thick=.014,material=None):
                points=[(u*a*fw,face+e*(.074-.061*max(0,(u-.846)/.154)),zh+z) for u,z in seq]
                tube(points,thick,material or glow,7)
            if style in ['roadster','muscle'] or (style=='rally' and e>0):
                for u in ([.746] if style=='roadster' else [.55,.781]):
                    rad=.091 if style=='roadster' else .068
                    o=Vector((u*a*fw,face+e*.061,zh))
                    cyl(o-Vector((0,e*.114,0)),o,rad+.019,'Forged',20)
                    cyl(o,o+Vector((0,e*.007,0)),rad,'Deep',20)
                    ring(o+Vector((0,e*.014,0)),(0,e,0),rad*.788,.013,glow,22,6)
                    if e==1:cyl(o,o+Vector((0,e*.015,0)),rad*.465,'LED',18)
            elif style in ['suv','pickup']:
                signal([(.52,.064),(.854,.064),(.854,-.068),(.619,-.068)],.021)
                signal([(.476,.04),(.65,.04)],.018)
                if style=='pickup':signal([(.849,-.068),(.849,-.254)],.022)
            elif style=='coupe':
                if e<0:signal([(.096,.027),(.463,.027),(.856,.048),(.903,.012),(.792,-.047),(.658,-.047)],.013)
                else:signal([(.401,.012),(.822,.055),(.875,.041),(.797,-.032),(.55,-.032)],.016)
                for j in range(3):signal([(.532+j*.065,.003),(.568+j*.065,-.031)],.009)
            elif style=='super':
                if e<0:
                    signal([(.094,.018),(.41,.043),(.804,.043),(.913,-.04),(.874,-.143)],.013)
                    signal([(.34,.005),(.767,.005),(.856,-.066)],.012)
                    for j in range(4):signal([(.803-j*.066,-.038),(.761-j*.066,-.081)],.011)
                else:
                    signal([(.395,.026),(.839,.072),(.871,.011),(.708,-.028)],.014)
                    for j in range(3):signal([(.53+j*.061,.011),(.609+j*.061,-.046)],.011)
            elif style=='hatch' or style=='rally':
                signal([(.525,-.041),(.792,-.041),(.864,.042),(.527,.042)],.018)
                if e<0:signal([(.865,.033),(.82,.188)],.014)
            else:
                signal([(.205 if e<0 else .395,.026),(.69,.026),(.859,.046),(.756,-.027),(.574,-.027)],.018)
                signal([(.531,-.026),(.413,-.026)],.013)
            signal([(.89,.054),(.91,.056)],.018,'Amber')
    # Exterior treatments defining each vehicle class.
    part('Spoiler',(0,tail+.156,top(tail)+.17))
    if style=='super':
        # Twin rear sails carry a scalloped black wing.
        for a in [-1,1]:
            grid([[(a*w*u,yy,z) for u,z in [(u-.043,zb),(u,zt),(u+.078,zb)]] for yy,u,zb,zt in [
              (tail+.177,.776,top(tail)+.011,top(tail)+.201),
              (tail+.498,.754,top(tail+.498)+.026,H-.097),
              (deck,.674,top(deck)+.067,H-.046),
              (rb-.053,cw,H-.068,H+.008)]],P,a<0,True)
            beam((a*w*.681,tail+.268,top(tail)+.038),(a*w*.783,tail+.025,top(tail)+.183),.047,.074,'Graphite')
        def tip(u):return (w*u,tail+.038+.174*u*u,top(tail)+.151+.051*u*u)
        grid([[(x,yy+dy,z+dz) for dy,dz in [(-.126,0),(-.056,.029),(.092,.014),(.116,-.007),(-.126,-.019),(-.126,0)]] for x,yy,z in [tip(i*.078) for i in range(-12,13)]],'Graphite',False)
        tube([(x,yy-.126,z) for x,yy,z in [tip(i*.078) for i in range(-12,13)]],.011,P,7)
    elif style in ['rally','coupe','muscle']:
        up=.269 if style=='rally' else (.093 if style=='coupe' else .165)
        z=top(tail)+up
        for a in [-1,1]:
            beam((a*w*.516,tail+.193,top(tail)),(a*w*.516,tail+.071,z),.055,.055,'Graphite')
            box((a*w*.87,tail+.08,z),(.028,.284,.126 if style!='muscle' else .069),P,(.094,0,0),.009)
        box((0,tail+.074,z),(w*1.762,.234,.046),'Graphite' if race else P,(-.088,0,0),.019)
        box((0,tail-.032,z+.013),(w*1.712,.027,.033),P,bevel=.009)
    elif style in ['suv','hatch']:
        box((0,rb-.026,H-.021),(W*cw,.282,.075),P,bevel=.026)
    elif style=='pickup':
        for a in [-1,1]:
            tube([(a*.744,deck-.508,belt),(a*.744,deck-.205,H-.168),(a*.744,deck-.062,belt)],.053,'Satin',9)
        cyl((-.751,deck-.206,H-.168),(.751,deck-.206,H-.168),.054,'Satin',10)
    else:
        box((0,tail+.054,top(tail)+.059),(W*.731,.102,.062),'Forged' if retro else P,bevel=.018)
    if style in ['rally','suv']:
        part('Rack')
        for a in [-1,1]:box((a*.528,(ra+rb)*.5,H+.067),(.055,ra-rb+.08,.08),'Graphite',bevel=.02)
        for y in [ra-.025,rb+.105]:box((0,y,H+.126),(1.22,.052,.054),'Satin',bevel=.014)
        if style=='suv':
            box((0,(ra+rb)*.5,H+.224),(1.104,1.626,.164),'Graphite',bevel=.065)
            for i in range(7):box((-.438+i*.146,(ra+rb)*.5,H+.326),(.052,1.449,.056),'Satin',bevel=.014)
            part('Spare')
            lathe((0,tail-.174,belt+.139),(0,1,0),[(-.14,.24),(-.135,R*.855),(-.108,R),(.094,R),(.13,R*.866),(.141,R*.443)],'Rubber',28,True,True)
            cyl((0,tail-.32,belt+.139),(0,tail,belt+.139),.247,'Rim',20)
            cyl((0,tail-.331,belt+.139),(0,tail,belt+.139),.208,'Graphite',18)
            for k in range(6):
                a=k*pi/3
                beam((.065*cos(a),tail-.352,belt+.139+.065*sin(a)),(.215*cos(a+.186),tail-.341,belt+.139+.215*sin(a+.186)),.047,.034,'Rim')
            cyl((0,tail-.373,belt+.139),(0,tail-.321,belt+.139),.085,'Satin',12)
            ring((0,tail-.343,belt+.139),(0,-1,0),.231,.012,'Steel',25,5)
        else:
            for a in range(5):
                x=(a-2)*.202
                cyl((x,ra-.077,H+.195),(x,ra+.071,H+.195),.092,'Graphite',15)
                cyl((x,ra+.075,H+.195),(x,ra+.082,H+.195),.07,'LED',15)
    if style=='roadster':
        part('Trim')
        for a in [-1,1]:
            tube([(a*wid(y)*1.003,y,side_z(y)-.053) for y in [mix(tail,front,i/24) for i in range(25)]],.014,'Forged',7)
            cyl((a*w*.983,-.714,.272),(a*w*.983,.542,.272),.046,'Forged',14)
    if style=='super':
        part('Vents')
        for j in range(5):
            y=deck+.078+j*.119
            box((0,y,mix(top(deck)+.129,H+.021,j*.137)),(W*.704,.078,.034),'Graphite',(.22,0,0),.008)
    if style in ['suv','pickup']:
        part('Step')
        for sg in [-1,1]:
            box((sg*w,0,low+.019),(.174,wb-R*2-.1,.077),'Steel',bevel=.022)
            box((sg*w,0,low+.064),(.145,wb-R*2-.13,.022),'Rubber',bevel=.008)
    if style=='muscle':
        part('Scoop')
        box((0,s+.149,top(s)+.107),(.596,.648,.128),P,(-.033,0,0),.047)
        box((0,s+.473,top(s)+.093),(.513,.031,.074),'Graphite',bevel=.012)
    finish()
    for obj in coll.objects:
        if '__Aero_' in obj.name or '__Stripes' in obj.name:obj.hide_render=True
