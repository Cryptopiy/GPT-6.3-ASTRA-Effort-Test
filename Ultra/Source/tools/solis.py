"""Build the Solis fastback shell in chassis space (right, up, rear), in metres.
The original dashboard, wheel pivots, tyres, brakes and interior remain intact.
Run with Python 3 from any directory. No Blender or add-ons are required.
"""
import json, struct
from math import cos, sin, sqrt, exp, pi, tau
from pathlib import Path
from collections import defaultdict

root=Path(__file__).resolve().parents[1]/"assets/imported/cars"
source=(root/"5.glb").read_bytes()
length=struct.unpack_from("<I",source,12)[0]
model=json.loads(source[20:20+length])
buf=bytearray(source[28+length:])
mats=model["materials"]
paint,black,trim,carbon,rim,alloy,caliper,chrome,leather,dial,amber,tire,tail,plate,glass,reverse,head,stripe=range(18)
def material(key,name,code,metal=0.,rough=.25,opacity=1.):
    rgb=[(c/255.)**2.2 for c in bytes.fromhex(code)]
    m={"name":name,"doubleSided":True,"pbrMetallicRoughness":{
        "baseColorFactor":rgb+[opacity],"metallicFactor":metal,"roughnessFactor":rough}}
    if opacity<1: m.update(doubleSided=False,alphaMode="BLEND")
    if key is not None: mats[key]=m; return key
    mats.append(m); return len(mats)-1
material(paint,"Paint_5","cbcbd1",.58,.22)
material(trim,"PianoBlack","181a1d",.48,.21)
material(carbon,"CF_Honeycomb","202225",.22,.47)
material(glass,"Glass_Solar","0d1e20",.31,.109,.706)
material(tire,"Tyre_Performance","191a1b",0.,.8)
material(rim,"Rim_Anthracite","5b5e60",.81,.22)
material(plate,"Enamel","b6ae93",.2,.38)
material(tail,"Tail_Carmine","590913",.34,.23)
material(reverse,"Reverse_Ice","414446",.61,.25)
soot=material(None,"Burnished","393635",.67,.35)
red=material(None,"LipGarnet","410e14",.32,.18)
gray=material(None,"LampSmoke","2a3033",.51,.115)
tint=material(None,"ScreenBand","101418",.2,.12)
def plus(a,b): return tuple(x+y for x,y in zip(a,b))
def sub(a,b): return tuple(x-y for x,y in zip(a,b))
def mul(a,k): return tuple(x*k for x in a)
def unit(a): return mul(a,1/max(1e-12,sqrt(sum(x*x for x in a))))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def blend(a,b,t): return a+(b-a)*t
def between(a,b,t): return plus(mul(a,1-t),mul(b,t))
def samples(a,b,n): return [blend(a,b,i/n) for i in range(n+1)]
def clamp(t): return min(1.,max(0.,t))
def smooth(a,b,t):
    t=clamp((t-a)/(b-a))
    return t*t*(3-2*t)
def cubic(z,table):
    def slope(a,b):return (table[b][1]-table[a][1])/(table[b][0]-table[a][0])
    def tangent(i):
        if i==0: return slope(0,1)
        if i==len(table)-1: return slope(i-1,i)
        l,r=slope(i-1,i),slope(i,i+1)
        return 2*l*r/(l+r) if l*r>0 else 0
    i=next((k for k in range(len(table)-1) if z<table[k+1][0]),len(table)-2)
    a,u=table[i]
    b,v=table[i+1]
    t=clamp((z-a)/(b-a))
    return blend(u,v,t*t*(3-2*t))+t*(1-t)*(b-a)*((1-t)*tangent(i)-t*tangent(i+1))
parts=defaultdict(lambda:defaultdict(lambda:[[],[],[]]))
def grid(p,m,rows,flip=False,wrap=False):
    pos,nrm,ix=parts[p][m]
    w=len(rows[0]); n=len(rows)
    off=len(pos)
    if flip: rows=rows[::-1]
    for j,row in enumerate(rows):
        for i,v in enumerate(row):
            a=row[i-1] if i>0 or wrap else v
            b=row[(i+1)%w] if i<w-1 or wrap else v
            c=rows[max(j-1,0)][i]; d=rows[min(n-1,j+1)][i]
            du=plus(unit(sub(b,v)),unit(sub(v,a)))
            dv=plus(unit(sub(d,v)),unit(sub(v,c)))
            pos.append(v)
            normal=unit(cross(du,dv))
            nrm.append(normal if any(normal) else (0.,1.,0.))
            k=off+j*w+i
            if j<n-1 and (i<w-1 or wrap):
                l=k+1 if i<w-1 else k+1-w
                ix.extend([k,l,l+w,k,l+w,k+w])
def tube(p,m,line,r,n=7):
    rows=[]
    for i,v in enumerate(line):
        tangent=unit(sub(line[min(i+1,len(line)-1)],line[max(i-1,0)]))
        if i==0: u=(1,0,0) if abs(tangent[0])<.9 else (0,1,0)
        b=unit(cross(tangent,u));u=cross(b,tangent)
        radius=r if isinstance(r,(int,float)) else r[i]
        rows.append([plus(v,plus(mul(u,radius*cos(tau*j/n)),mul(b,radius*sin(tau*j/n)))) for j in range(n)])
    grid(p,m,rows,wrap=True)
def ellipse(p,m,center,size,n=16):
    x,y,z=center;a,b,c=size
    grid(p,m,[[(x+a*cos(i)*cos(j),y+b*sin(i),z+c*cos(i)*sin(j)) for j in samples(0,tau,n)[:-1]] for i in samples(-1.57,1.57,max(5,n//2))],True,True)
def rect(w,h,r,k=6):
    ring=[]
    for i,(dx,dy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
        for a in samples(pi*i/2,pi*(i+1)/2,k):
            ring.append((dx*(w*.5-r)+r*cos(a),dy*(h*.5-r)+r*sin(a)))
    return ring
def badge(p,m,center,w,h,r,d,e=1,skew=0,arc=0):
    x,y,z=center
    def shape(w,h,r,t):
        return [(x+u+skew*v,y+v,z+e*t-arc*(u+x)**2) for u,v in rect(w,h,r)]
    b=min(r*.65,d*.35)
    rings=[shape(w,h,r,-d),shape(w,h,r,-b),shape(w-b*.5,h-b*.5,r-b*.25,-b*.25),shape(w-2*b,h-2*b,r-b,0.)]
    grid(p,m,rings,e<0,True)
    # Front and inset rear caps use a separate normal from the fillet.
    for ring,rev in ((rings[-1],e<0),(rings[0],e>0)):
        pos,nrm,ix=parts[p][m]
        k=len(pos)
        pos.extend(ring); nrm.extend([(0.,0.,-1. if rev else 1.)]*len(ring))
        for i in range(1,len(ring)-1): ix.extend([k,k+i+int(rev),k+i+1-int(rev)])

body="Body"; cabin="Coachwork"; F=-2.185; R=2.16; front=-1.08; rear=1.57
def width(z):
    return cubic(z,[(F,.928),(-2.10,.953),(-1.43,1.014),(-.74,.978),(-.08,.966),(.68,.994),(1.39,1.031),(1.94,.991),(R,.955)])
def crest(z):
    return cubic(z,[(F,.695),(-2.,.758),(-1.36,.826),(-1.08,.825),(-.45,.795),(.3,.826),(.9,.887),(1.48,.927),(1.9,.918),(R,.911)])
def sill(z):
    return cubic(z,[(F,.70),(-1.9,.773),(-1.2,.804),(-.66,.798),(.0,.804),(.9,.856),(rear,.898),(R,.922)])
def shoulder(z):
    return cubic(z,[(F,.731),(-1.65,.767),(front,.81),(.45,.844),(rear,.824),(R,.773)])
def edge(z):
    return .13+.065*smooth(1.7,2.2,abs(z))
def opening(z):
    # Piecewise arc with a flare behind the tyre.
    t=abs(abs(z)-1.34)
    if t<.409: return .343+.402*sqrt(max(0,1-(t/.409)**2))
    return blend(.343,edge(z),smooth(.409,.445,t))
def flare(z):return exp(-((abs(z)-1.34)/.51)**4)
def outer(z,y):
    lo=opening(z);hi=crest(z); span=hi-lo
    f=flare(z)
    d=y-lo
    hi_f=clamp((hi-y)/.75)
    return width(z)+.017*f*(1-smooth(.027,.047,d))-.014*smooth(.0,.06,hi-y)*smooth(.13,.04,hi-y)-(.018+.028*(1-f))*hi_f-.06*smooth(.33,.125,y)
def skin(z):
    w=width(z);h=crest(z);lo=opening(z);a=shoulder(z)
    low=h-.058
    vals=[lo,lo+.01,min(lo+.027,low-.012),min(lo+.041,low-.008)]
    vals+=samples(vals[-1],low,8)[1:]
    return [(outer(z,y),y) for y in vals]+[(w-.001,h-.035),(w-.008,h-.021),(w-.023,h-.01),(w-.05,h-.003),(w-.082,h),(blend(w-.082,a,.55),blend(h,sill(z),.34)),(a,sill(z))]
zs=sorted(set(samples(F,R,126)+[front,rear]+[s*(1.34+j*d) for s in (-1,1) for j in (-1,1) for d in (.392,.4,.405,.408,.409,.415,.426,.44,.445)]))
for s,suffix in ((1,"R"),(-1,"L")):
    grid(body,paint,[[(s*x,y,z) for x,y in skin(z)] for z in zs],s<0)
    grid(body,black,[[(s*(outer(z,opening(z))-w),opening(z)+dy,z) for w,dy in [(0,0),(.016,.004),(.106,.021),(.32,.021)]] for z in zs],s<0)
    grid(body,black,[[(s*.735,y,z) for y in (.129,crest(z)-.045)] for z in zs],s<0)
    grid(body,leather,[[(s*x,y,z) for x,y in [(shoulder(z),sill(z)),(.77,sill(z)-.035),(.745,.35)]] for z in zs if front<=z<=rear],s>0)
    for axle in (-1.34,1.34):
        tube(body,trim,[(s*outer(z,opening(z)),opening(z),z) for z in zs if abs(z-axle)<.455],.009)
    for m,dx,y,r in [(trim,0,.135,.041),(paint,.018,.167,.022),(chrome,.032,.136,.004)]:
        tube("Break_Skirt"+suffix,m,[(s*(outer(z,y)+dx),y,z) for z in samples(-.922,.922,20)],r)
    door=[(-.845,.784),(-.872,.674),(-.876,.48),(-.856,.245),(-.839,.223),(-.78,.205)]+[(z,.201) for z in samples(-.68,.67,18)]+[(.718,.22),(.741,.266),(.786,.555),(.81,.727),(.826,.856)]
    tube(body,black,[(s*(outer(z,y)+.001),y,z) for z,y in door],.0035)
    for z in (-.845,.826):
        tube(body,black,[(s*x,y+.001,z) for x,y in skin(z)[-7:]],.0033)
    ellipse(body,trim,(s*(width(.593)-.007),.732,.593),(.01,.026,.097))
    ellipse(body,chrome,(s*(width(.593)+.002),.737,.593),(.013,.014,.088))
grid(body,black,[[(-.778,.13,z),(.778,.13,z)] for z in zs])
# Underhood service bay remains when the deck is torn off.
for e in [-1,1]:
    p="Break_Hood" if e<0 else "Break_Deck"
    a,b=(F,front) if e<0 else (rear,R)
    def hood(x,z):
        f=x/shoulder(z)
        rise=.027*(1-f*f)
        if e<0: rise+=.034*smooth(.54,.42,abs(x))*smooth(F,-1.92,z)*smooth(front,-1.28,z)
        return (x,sill(z)+rise,z)
    rows=samples(a,b,24)
    grid(p,paint,[[hood(u*shoulder(z),z) for u in samples(-1,1,42)] for z in rows],True)
    grid(body,black,[[(x,sill(z)-.136,z) for x in (-.77,.77)] for z in rows],True)
    for s in (-1,1):
        tube(body,black,[hood(s*shoulder(z),z) for z in rows],.004)
        for x0,x1 in ((.025,.159),(.173,.193)):
            grid("Stripes" if e<0 else "StripesRear",stripe,[[plus(hood(s*x,z),(0,.003,0)) for x in samples(x0,x1,4)] for z in rows],s>0)
        tube(body,alloy,[(s*.385,sill(z)-.106,z) for z in rows],.032)
        for i in range(5):ellipse(body,carbon,(s*.221,sill(a)-.085,blend(a,b,.2+.144*i)),(.202,.065,.045))
# The top edges of all panes meet the same curved roof crowns.
z1=-.258; z2=.573
def roof_height(z):
    return 1.233-.196*(z-.168)**2
def roof_width(z):return .695-.095*(z-.085)**2
def roof(t,z):
    return (roof_width(z)*t,roof_height(z)-.037*t*t-.014*t**10,z)
grid(cabin,paint,[[roof(t,z) for t in samples(-1,1,44)] for z in samples(z1,z2,18)],True)
for s in [-1,1]:
    for x0,x1 in ((.025,.159),(.173,.193)):
        grid("StripesRoof",stripe,[[plus(roof(s*x/roof_width(z),z),(0,.002,0)) for x in samples(x0,x1,4)] for z in samples(z1,z2,18)],s>0)
ellipse(cabin,trim,(0,1.228,.398),(.033,.016,.083))
tube(cabin,alloy,[(0,1.221,.365),(0,1.273,.426),(0,1.279,.453)],[.016,.009,.002])
def side(t,h,s):
    z0=blend(front,rear,t); zb=blend(z1,z2,t)
    x,y,z=between((shoulder(z0),sill(z0),z0),roof(1,zb),h)
    return (s*(x+.021*sin(h*pi)+.013*sin(t*pi)),y+.052*sin(pi*h),z)
for e in [-1,1]:
    def windscreen(t,h):
        x,y,z=side(0. if e<0 else 1.,h,t)
        return (x,y+(1-t*t)*(.027+.01*h)+.014*h*(1-t**10),z+e*.046*sin(pi*h)*(1-t*t))
    bands=[(-1,-.925,paint),(-.925,-.89,tint),(-.89,.89,glass),(.89,.925,tint),(.925,1,paint)]
    for l,r,mat in bands:
        for a,b,edge_material in [(0,.039,tint),(.039,.918,mat),(.918,1,tint)]:
            active=paint if mat==paint else edge_material
            grid("Glass" if active==glass else cabin,active,[[windscreen(t,h) for t in samples(l,r,28 if mat==glass else 3)] for h in samples(a,b,13 if a==.039 else 3)],e<0)
    for h in [0.,1.]:
        tube(cabin,trim,[windscreen(t,h) for t in samples(-.92,.92,25)],.005)
    for t in [-.924,.924]:
        tube(cabin,trim,[windscreen(t,h) for h in samples(0,1,15)],.004)
    if e>0:
        badge(cabin,black,(0,.961,1.398),.36,.037,.014,.028)
        badge(cabin,tail,(0,.967,1.414),.319,.012,.005,.008)
    else:
        for t in [-.82,.01]:
            tube(cabin,black,[plus(windscreen(t+f,.055+f*.08),(0,.007,0)) for f in samples(0,.71,14)],.008)
            tube(cabin,carbon,[plus(windscreen(t+f,.033+f*.1),(0,.014,0)) for f in samples(.32,.68,8)],.005)
for s,suffix in ((1,"R"),(-1,"L")):
    def pane(u,h):return side(u+(h*.128)*smooth(.04,.696,u)*(1.-smooth(.696,1.,u)),h,s)
    for l,r,mat in [(0,.033,paint),(.033,.05,tint),(.05,.567,glass),(.567,.589,tint),(.589,.745,glass),(.745,.766,tint),(.766,1,paint)]:
        for a,b,q in [(0,.057,tint),(.057,.886,mat),(.886,.93,tint),(.93,1.,paint)]:
            active=paint if mat==paint else q
            grid("Glass" if active==glass else cabin,active,[[pane(t,h) for t in samples(l,r,21 if r-l>.2 else 4)] for h in samples(a,b,12 if a==.057 else 3)],s>0)
    tube(cabin,chrome,[pane(t,.037) for t in samples(.043,.766,31)],.006)
    tube(cabin,paint,[pane(t,.976) for t in samples(0.,1.,25)],.019)
    tube(cabin,paint,[pane(.004,h) for h in samples(.0,1.,17)],.018)
    tube(cabin,trim,[pane(.768,h) for h in samples(.0,.93,17)],.004)
    tube(cabin,alloy,[pane(t,.925) for t in samples(.05,.768,31)],.004)
    p="Break_Mirror"+suffix
    tube(p,trim,[(.798*s,.822,-.765),(.893*s,.842,-.743),(.935*s,.906,-.724)],[.048,.029,.028],10)
    ellipse(p,paint,(1.004*s,.923,-.723),(.106,.066,.073),22)
    ellipse(p,trim,(1.007*s,.916,-.696),(.109,.063,.056),24)
    ellipse(p,alloy,(1.007*s,.918,-.672),(.096,.054,.041),22)
    ellipse(p,gray,(1.007*s,.918,-.666),(.093,.051,.041),22)
    ellipse(p,amber,(1.023*s,.915,-.788),(.055,.007,.008))
    # Headrests, piping and back seats beneath the sloped backlight.
    ellipse(cabin,leather,(s*.396,.95,.187),(.146,.119,.078))
    ellipse(cabin,leather,(s*.365,.686,.966),(.319,.209,.154))
    ellipse(cabin,leather,(s*.365,.866,1.02),(.135,.083,.073))
    tube(cabin,carbon,[(s*.4,.895,.179),(s*.4,.803,.197)],.031)
grid(cabin,leather,[[(x,sill(z)-.018,z) for x in [-.804,.804]] for z in [1.01,1.3,rear]],True)
grid(cabin,leather,[[(x,.767,z) for x in [-.797,.797]] for z in [front,-.806]],True)
# Front and rear endcaps. Blend shoulder sections into a perimeter radius.
for e,z0,part in [(-1,F,"Break_BumperF"),(1,R,"Break_BumperR")]:
    flank=skin(z0)
    top=sill(z0)
    # Eight stations keep the specular strip across the upper lip continuous.
    sections=[(0,0),(.016,.0009),(.034,.004),(.055,.011),(.073,.021),(.087,.037),(.095,.064),(.099,.094)]
    for s in (-1,1):
        grid(part,paint,[[(s*(x-guide),y,z0+e*t) for x,y in flank] for t,guide in sections],s*e<0)
    w=flank[-1][0]
    def ytop(u):return top+.027*(1-u*u)
    grid(part,paint,[[(u*(w-guide),ytop(u),z0+e*t) for u in samples(-1,1,34)] for t,guide in sections],e>0)
    for s in (-1,1):
        grid(part,paint,[[(x*s-.094*s,y,z0+e*.099) for x,y in [flank[i],(w*.82,blend(edge(z0),top,i/(len(flank)-1)))]] for i in range(len(flank))],s>0 if e>0 else s<0)
    wf=w*.82-.094
    grid(part,paint,[[(u*wf,blend(edge(z0),top,t),z0+e*.099) for u in samples(-1,1,25)] for t in samples(0,1,11)],e<0)
    grid(part,paint,[[(u*(w-.094),ytop(u)-v,z0+e*(.099+v*.63)) for u in samples(-1,1,32)] for v in [0,.003,.008,.015,.022,.03,.046]],e>0)
    badge("Lights_Rear" if e>0 else "Lights_Front",carbon,(0,top*.57,z0+e*.01),1.772,top*.73,.061,.071,e)
    for y in [.315,.414,.484]:
        badge("Lights_Rear" if e>0 else "Lights_Front",alloy,(0,y,z0+e*.041),1.63,.042,.011,.029,e)
    grid(part,carbon,[[(x,y,z0+e*t) for x in [-w,w]] for y,t in [(.181,.107),(.129,.057),(.128,-.257)]],e>0)
# Deep twin-loop lamps with shadows around the lens and internal ribs.
p="Break_BumperR"
badge(p,paint,(0,.746,2.284),1.81,.294,.092,.057)
badge(p,chrome,(0,.747,2.287),1.776,.265,.079,.024)
badge(p,trim,(0,.747,2.292),1.775,.259,.077,.034)
badge(p,black,(0,.746,2.297),1.728,.226,.069,.021)
badge(p,carbon,(0,.748,2.303),1.684,.199,.058,.024)
# Bent lower valance, tapered returns and rolled quarter edges.
def valance(t,v):
    y,z,w=v
    return (t*w,y-.013*t*t,z-.048*t**6)
profile=[(.639,2.293,.878),(.598,2.298,.908),(.557,2.303,.928),(.535,2.308,.933),(.501,2.31,.936),(.453,2.306,.935),(.361,2.296,.928),(.309,2.281,.922),(.296,2.272,.914),(.279,2.259,.91),(.224,2.212,.898)]
grid(p,paint,[[valance(t,v) for t in samples(-1,1,46)] for v in profile],True)
for s in [-1,1]:
    grid(p,paint,[[valance(t,v) for t in [s]]+[(s*.947,v[0]-.012,2.207),(s*.956,v[0]-.014,2.158)] for v in profile],s>0)
    tube(p,trim,[valance(t,profile[2]) for t in samples(.98*s,.81*s,7)],.0019)
badge(p,carbon,(0,.235,2.266),1.772,.156,.056,.136)
badge(p,trim,(0,.201,2.28),1.7,.139,.04,.092)
badge(p,black,(0,.171,2.278),1.55,.106,.033,.06)
for x in [-.34,-.232,-.121,.121,.232,.34]:
    badge(p,carbon,(x,.182,2.307),.016,.138,.006,.252)
for s,suffix in ((1,"R"),(-1,"L")):
    lamp="Break_LampR"+suffix
    def lens(mat,w,h,r,z,x=.509,y=.748):
        badge(lamp,mat,(s*x,y,z),w,h,r,.018,1,-.075*s)
    lens(trim,.686,.187,.055,2.307)
    lens(red,.664,.161,.048,2.317)
    lens(tail,.64,.139,.037,2.321)
    lens(red,.611,.104,.024,2.324)
    lens(gray,.594,.086,.02,2.328)
    lens(black,.588,.029,.009,2.333,.509,.771)
    lens(gray,.571,.008,.003,2.334,.509,.737)
    lens(reverse,.099,.022,.006,2.337,.299,.725)
    lens(trim,.008,.147,.002,2.341,.499)
    for i in range(25):
        lens(red,.004,.012,.0017,2.324,.231+i*.023,.688)
    badge(p,gray,(s*.568,.304,2.298),.252,.038,.014,.038)
    badge(p,red,(s*.568,.304,2.302),.23,.024,.009,.014)
    badge(p,trim,(s*.61,.207,2.306),.344,.136,.061,.043)
    badge(p,black,(s*.61,.205,2.311),.323,.119,.05,.024)
    ex="Break_Exhaust"+suffix
    for x in [s*.545,s*.673]:
        for mat,cols in [(carbon,[(2.097,.049),(2.333,.055)]),(soot,[(2.296,.056),(2.359,.056),(2.366,.054),(2.366,.05),(2.362,.048),(2.341,.048)]),(black,[(2.347,.048),(2.317,.044),(2.315,.001)])]:
            grid(ex,mat,[[(x+r*cos(a),.204+r*sin(a),z) for a in samples(0,tau,28)[:-1]] for z,r in cols],wrap=True)
# Unbranded segmented inlay.
for x in [-.121,-.061,0,.061,.121]:
    badge(p,alloy,(x,.747,2.315),.027,.007,.003,.012,skew=.3)
badge(p,trim,(0,.377,2.316),.423,.177,.024,.036)
badge(p,alloy,(0,.372,2.322),.37,.158,.016,.016)
badge(p,black,(0,.372,2.328),.355,.145,.013,.012)
badge(p,plate,(0,.372,2.332),.342,.133,.008,.012)
# Embossed vintage registration, with bezel, lamps and captive screws.
for s in [-1,1]:
    for h in [.32,.426]: ellipse(p,alloy,(s*.145,h,2.334),(.006,.006,.004),8)
    badge(p,trim,(s*.099,.469,2.324),.058,.01,.004,.019)
    badge(p,alloy,(s*.099,.464,2.324),.037,.005,.002,.006)
for i,n in enumerate("H2749V"):
    for segment in {"H":"bcdef","2":"abdeg","7":"abc","4":"bcdf","9":"abcdfg","V":"bcefg"}[n]:
        x=(i-2.5)*.045
        a,b={"a":((-1,1),(1,1)),"b":((1,1),(1,0)),"c":((1,0),(1,-1)),"d":((-1,0),(1,0)),"e":((-1,0),(-1,-1)),"f":((-1,1),(-1,0)),"g":((-1,-1),(1,-1))}[segment]
        tube(p,trim,[(x+dx*.013,.372+dy*.038,2.334) for dx,dy in (a,b)],.004,6)
# Low kick spoiler follows the deck crown.
grid("Break_Wing",trim,[[(t*w,h-.023*t*t-.044*t**20,z-.073*t*t) for t in samples(-1,1,53)] for h,z,w in [(.92,2.067,.803),(.96,2.079,.8),(1.01,2.173,.822),(1.018,2.212,.842),(1.016,2.231,.844),(.994,2.238,.845),(.955,2.22,.823),(.927,2.219,.819),(.92,2.067,.803)]],True)
badge("Break_Wing",red,(0,.978,2.242),.288,.018,.006,.028)
# Front grille, side air curtains and nested circular projector lamps.
p="Break_BumperF"
badge(p,trim,(0,.546,-2.323),1.765,.223,.071,.072,-1)
badge(p,black,(0,.54,-2.332),1.721,.19,.055,.05,-1)
badge(p,carbon,(0,.284,-2.321),1.146,.179,.04,.048,-1)
badge(p,black,(0,.292,-2.328),1.101,.156,.035,.038,-1)
for y in samples(.472,.614,6)+samples(.224,.353,5):
    badge(p,trim,(0,y,-2.334),.902 if y>.4 else 1.045,.009,.004,.042,-1)
for s,suffix in ((1,"R"),(-1,"L")):
    badge(p,trim,(s*.704,.29,-2.31),.226,.112,.032,.048,-1)
    badge(p,black,(s*.704,.29,-2.317),.198,.098,.029,.037,-1)
    badge(p,chrome,(s*.704,.27,-2.325),.174,.014,.006,.024,-1)
    lamp="Break_LampF"+suffix
    for x0 in [.545,.727]:
        x=x0*s
        for mat,r,z in [(trim,.087,-2.338),(chrome,.076,-2.344),(head,.07,-2.347),(gray,.059,-2.35),(alloy,.041,-2.351),(head,.034,-2.355)]:
            badge(lamp,mat,(x,.546,z),r*2,r*2,r*.993,.017,-1)
    badge(lamp,amber,(s*.834,.53,-2.343),.022,.066,.01,.027,-1)
badge(p,trim,(0,.156,-2.337),1.743,.064,.03,.126,-1)

# Forged split spokes, turned lips, deep barrels, five lug nuts and a separate
# tread belt. Entire assemblies share the stock suspension and donor pivots.
for side,s in (("R",1),("L",-1)):
    for axle,half in (("F",.111),("R",.131)):
        p="Wheel_"+axle+side
        def radial(x,r,a):return (s*x, r*cos(a), r*sin(a))
        def lathe(m,profile,n=56):
            grid(p,m,[[radial(x,r,a) for a in samples(0,tau,n)[:-1]] for x,r in profile],s<0,True)
        profile=[(-half+.016,.246),(-half+.006,.253),(-half,.278),(-half,.308),(-half+.005,.326),(-half+.017,.337),(-half+.029,.343)]
        for t in [-.58,-.2,.2,.58]:
            profile.extend([(half*t+offset,.344-h) for offset,h in [(-.006,0),(-.003,.009),(.003,.009),(.006,0)]])
        profile+=[(-x,y) for x,y in reversed(profile[:7])]
        lathe(tire,profile,64)
        for r in [.262,.272,.31,.314]:lathe(tire,[(half-.003,r-.0008),(half+.0015,r),(half-.003,r+.001)],54)
        for j in range(66):
            a=tau*j/66
            for sign in (-1,1):
                grid(p,black,[[radial(half*sign*t,r,a+shift+off) for off in (-.004,.004)] for t,r,shift in [(.616,.3447,.0),(.775,.343,.009),(.884,.338,.026),(.956,.326,.047),(.99,.31,.053)]],s!=sign)
        lip=half-.005
        lathe(carbon,[(-lip,.242),(-lip,.222),(lip,.222),(lip,.242),(lip,.249),(-lip,.249)])
        lathe(rim,[(lip-.123,.241),(lip-.018,.241),(lip-.009,.244),(lip-.003,.249),(lip,.252),(lip-.003,.255),(lip-.018,.255)])
        lathe(chrome,[(lip,.25),(lip+.002,.252),(lip+.002,.254),(lip,.255)])
        lathe(trim,[(lip-.045,.072),(lip-.042,.079),(lip-.032,.073),(lip-.027,.061),(lip-.027,.022)])
        lathe(rim,[(lip-.029,.065),(lip-.025,.057),(lip-.024,.036),(lip-.029,.031)])
        lathe(alloy,[(lip-.023,.032),(lip-.021,.03),(lip-.023,.027)])
        lathe(carbon,[(lip-.022,.028),(lip-.021,.003)])
        for k in range(5):
            phi=k*tau/5
            ellipse(p,black,radial(lip-.026,.047,phi+.628),(.006,.011,.011),10)
            ellipse(p,alloy,radial(lip-.022,.047,phi+.628),(.008,.007,.007),8)
            for sign in (-1,1):
                profile=[(.056,.013,-.024,.12),(.078,.014,-.018,.107),(.11,.014,-.008,.114),(.168,.011,.004,.161),(.207,.01,.002,.194),(.24,.016,-.009,.231),(.244,.019,-.011,.231)]
                line=[]
                for r,b,x,t in profile:
                    line.append([radial(lip+x+dx,r,phi+t*sign+dt*b/r) for dx,dt in [(-.037,-1.34),(-.003,-1),(0,-.8),(0,.75),(-.003,1),(-.037,1.34)]])
                grid(p,rim,line,s<0,True)
                grid(p,alloy,[[plus(row[2],(s*.0007,0,0)),plus(between(row[2],row[3],.205),(s*.0007,0,0))] for row in line],s<0)
for mesh in model["meshes"]:
    if mesh["name"].startswith("Interior"):
        for prim in mesh["primitives"]:
            if prim["material"]==paint:prim["material"]=leather

# Emit compact GLTF arrays. Preserve existing glTF material names so the fleet
# paint kit, lighting, debris and cage shaders discover each surface normally.
def accessor(rows,indices=False):
    offset=len(buf)
    if indices:
        code="H" if max(rows)<65536 else "I"
        buf.extend(struct.pack("<%d%s"%(len(rows),code),*rows))
    else:
        for q in rows:buf.extend(struct.pack("<fff",*q))
    ids=model["bufferViews"];a=model["accessors"]
    ids.append({"buffer":0,"byteOffset":offset,"byteLength":len(buf)-offset,"target":34963 if indices else 34962})
    buf.extend(b"\0"*(-len(buf)%4))
    a.append({"bufferView":len(ids)-1,"componentType":(5123 if code=="H" else 5125) if indices else 5126,"count":len(rows),"type":"SCALAR" if indices else "VEC3"})
    if not indices:
        a[-1].update(min=[min(x) for x in zip(*rows)],max=[max(x) for x in zip(*rows)])
    return len(a)-1
nodes=model["nodes"]
scene=model["scenes"][0]
for idx,node in enumerate(nodes):
    part=node["name"][:-2]
    if part=="Aero":
        scene["nodes"].remove(idx)
        continue
    if part not in parts:
        assert part.startswith(("Wheel_","Disc_","Needle","Steering","Interior")),part
        continue
    prim=[]
    for mat,(pos,normals,indices) in parts.pop(part).items():
        prim.append({"attributes":{"POSITION":accessor(pos),"NORMAL":accessor(normals)},"indices":accessor(indices,True),"material":mat})
    model["meshes"][node["mesh"]]["primitives"]=prim
assert not parts,parts.keys()
model["buffers"][0]["byteLength"]=len(buf)
meta=bytearray(json.dumps(model,separators=(",",":")).encode())
meta.extend(b" "*(-len(meta)%4))
blob=struct.pack("<4sIII4s",b"glTF",2,28+len(meta)+len(buf),len(meta),b"JSON")+meta+struct.pack("<I4s",len(buf),b"BIN\0")+buf
(root/"solis.glb").write_bytes(blob)
print("Solis fastback",len(blob),"bytes")
