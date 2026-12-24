"""RIDGEWAY / body shop. Run with tools/mcp runner, ROOT = project directory.
Each body station: longitudinal coordinate in half lengths, fraction of track
envelope, crest of fender and bonnet or deck centre in metres. X right, Y
forward, Z up; wheel centres use the same datum as the game suspension.
"""
import bpy
from contextlib import contextmanager
from math import sin, cos, atan2, pi, sqrt
from mathutils import Vector
# name | L,W,H | axle y, R | eyeline z,y | colour | cabin rear sill,
# rear header, front header, front sill | sill clearance | station curves
CARS = [
('Vela',4.02,1.77,1.45,1.275,.319,1.22,-.02,'46dfad',(-1.855,-1.44,.22,1.09),.135,
 [(-1,.894,.84,.894),(-.94,.973,.922,.951),(-.66,1,.944,.961),(.1,.972,.875,.911),(.64,1,.842,.819),(.84,.977,.76,.742),(.96,.919,.68,.665),(1,.825,.61,.622)]),
('Oris',4.77,1.84,1.46,1.405,.334,1.22,-.08,'708ab3',(-1.91,-1.04,.23,1.22),.145,
 [(-1,.843,.789,.822),(-.95,.928,.89,.913),(-.82,.981,.928,.95),(-.59,1,.935,.965),(0,.985,.876,.909),(.61,1,.851,.847),(.86,.97,.768,.778),(1,.86,.669,.681)]),
('Brava',4.94,1.94,1.36,1.42,.356,1.14,-.31,'f7aa31',(-1.85,-.95,.015,1.03),.148,
 [(-1,.962,.861,.879),(-.966,.977,.879,.854),(-.61,1,.98,.914),(-.27,.927,.84,.886),(.24,.944,.835,.875),(.593,.989,.89,.874),(.927,.974,.802,.789),(1,.954,.774,.761)]),
('Kite',4.29,1.82,1.26,1.265,.322,1.065,-.32,'38bff5',(-1.79,-.866,.031,.964),.115,
 [(-1,.819,.766,.823),(-.919,.958,.812,.848),(-.598,1,.895,.863),(-.19,.926,.751,.783),(.26,.936,.739,.765),(.613,1,.777,.685),(.836,.937,.655,.603),(.971,.851,.553,.541),(1,.714,.485,.488)]),
('Lyra',4.92,1.98,1.32,1.465,.349,1.11,-.39,'7a58ac',(-2.11,-1.19,.018,1.046),.121,
 [(-1,.839,.734,.817),(-.924,.961,.84,.883),(-.578,1,.921,.885),(-.26,.952,.824,.843),(.165,.944,.761,.824),(.61,1,.842,.786),(.82,.96,.758,.717),(.959,.876,.688,.628),(1,.742,.588,.569)]),
('Solis',4.56,2.02,1.17,1.34,.344,.983,.17,'ff5524',(-1.352,-.47,.41,1.348),.099,
 [(-1,.888,.743,.789),(-.948,.951,.827,.822),(-.805,.984,.823,.789),(-.593,1,.876,.794),(-.32,.964,.809,.781),(.07,.909,.638,.703),(.342,.917,.68,.685),(.587,.997,.77,.629),(.786,.962,.66,.547),(.946,.917,.517,.442),(1,.714,.377,.381)]),
('Trek',4.14,1.90,1.44,1.285,.347,1.20,-.04,'3c6be0',(-1.88,-1.402,.212,1.15),.19,
 [(-1,.857,.798,.847),(-.94,.933,.879,.924),(-.795,.997,.901,.913),(-.625,1,.973,.937),(-.393,.916,.901,.907),(.227,.912,.855,.871),(.506,.99,.898,.864),(.687,1,.874,.824),(.834,.95,.786,.751),(1,.822,.666,.711)]),
('Mesa',4.80,2,1.87,1.445,.409,1.60,.12,'e6d093',(-2.301,-2.16,.562,1.246),.252,
 [(-1,.932,1.067,1.091),(-.94,.968,1.101,1.129),(-.605,1,1.106,1.136),(-.227,.971,1.089,1.138),(.365,.974,1.066,1.112),(.608,1,1.082,1.114),(.977,.96,.998,1.049),(1,.896,.984,1.01)]),
('Titan',5.45,2.04,1.90,1.69,.417,1.65,.28,'d35043',(-.813,-.719,.759,1.445),.254,
 [(-1,.923,1.057,1.082),(-.96,.971,1.068,1.092),(-.619,1,1.114,1.131),(-.39,.972,1.09,1.113),(-.297,.929,1.088,1.124),(.315,.95,1.123,1.151),(.629,1,1.092,1.138),(.959,.945,1.059,1.101),(1,.89,1.019,1.038)]),
('Mira',3.89,1.68,1.17,1.185,.306,1.05,-.32,'147963',(-1.126,-.79,.214,.614),.154,
 [(-1,.736,.612,.648),(-.949,.859,.702,.681),(-.788,.96,.765,.724),(-.612,1,.795,.723),(-.28,.911,.684,.676),(.226,.897,.701,.738),(.631,1,.816,.771),(.831,.971,.809,.706),(.96,.897,.739,.643),(1,.777,.64,.569)])
]
def rgb(h):
    return tuple(((int(h[j:j+2],16)/255+.055)/1.055)**2.4 for j in (0,2,4))
def material(name,h,rough=.38,metal=.1,alpha=1,light=0.):
    m=bpy.data.materials.get(name) or bpy.data.materials.new(name)
    c=rgb(h)+(alpha,)
    m.diffuse_color=c
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    for key,value in [('Base Color',c),('Roughness',rough),('Metallic',metal),('Alpha',alpha),('Emission Color',c),('Emission Strength',light)]:
        p.inputs[key].default_value=value
    if metal>.4:p.inputs['Coat Weight'].default_value=.4
    if alpha<1:
        m.surface_render_method='BLENDED'
        m.use_backface_culling=True
    return m
black=material('CF_Honeycomb','12151c',.38,.36)
rubber=material('Tyre_Performance','20232a',.69,0)
shadow=material('Grille_Depth','070a10',.69,0)
liner=material('Cabin_Nappa','282832',.59,0)
trim=material('PianoBlack','1c2433',.21,.45)
metal=material('SatinMetal','aeb9cb',.26,.74)
chrome=material('Chrome_Chamfer','f4f6fb',.146,.89)
rim=material('Rim_Anthracite','545e72',.234,.62)
ceramic=material('HotCeramic','ae3130',.33,.32)
glass=material('Glass_Solar','1d344c',.113,.33,.516)
head=material('Headlight_LED','d2f6ff',.2,.26,1,.36)
tail=material('Tail_Carmine','ff1026',.205,.16,1,.72)
rev=material('Reverse_Ice','c0cee5',.21,.36)
dash=material('Dash_Fluor','81edff',.27,.22,1,.8)
ivory=material('Enamel','eff0e5',.42,.08)
stripe=material('Stripe_Ivory','f7fbff',.24,.38)
amber=material('Signal','ffae29',.225,.21,1,.48)

def start():
    global verts,faces,mats,smooth
    verts=[]; faces=[]; mats=[]; smooth=[]
def suffix(s):
    return 'L' if s<0 else 'R'
@contextmanager
def section(key):
    # Append disconnected details to the same assembly. Every attachment
    # remains in chassis space, including mesh coordinates used for the UVs.
    global verts,faces,mats,smooth
    previous=verts,faces,mats,smooth
    verts,faces,mats,smooth=sections.setdefault(key,([],[],[],[]))
    try:
        yield
    finally:
        verts,faces,mats,smooth=previous
def v(p):
    verts.append(tuple(p)); return len(verts)-1
def face(m,f,sm=False):
    faces.append(tuple(f)); mats.append(m); smooth.append(sm)
def panel(m,pts,sm=False):
    face(m,[v(p) for p in pts],sm)
def stitch(m,a,b,sm=True,closed=False,flip=False):
    for k in range(0 if closed else 1,len(a)):
        f=(a[k-1],a[k],b[k],b[k-1])
        face(m,f[::-1] if flip else f,sm)
def prism(m,pts,offset,sm=False):
    a=[v(p) for p in pts]; b=[v(Vector(p)+Vector(offset)) for p in pts]
    normal=(Vector(pts[1])-Vector(pts[0])).cross(Vector(pts[2])-Vector(pts[1]))
    if normal.dot(Vector(offset))<0: a.reverse();b.reverse()
    face(m,a[::-1]);face(m,b);stitch(m,a,b,sm,True)
def box(m,x,y,z,w,l,h,bevel=0.,r=0.):
    # Radius trims the four vertical edges; r rotates around x.
    a=w*.5; b=l*.5; c=h*.5; d=min(bevel,.89*a,.89*b)
    p=[(-a,-b),(a,-b),(a,b),(-a,b)] if d<1e-5 else [(-a+d,-b),(a-d,-b),(a,-b+d),(a,b-d),(a-d,b),(-a+d,b),(-a,b-d),(-a,-b+d)]
    prism(m,[(x+i,y+j*cos(r)+c*sin(r),z+j*sin(r)-c*cos(r)) for i,j in p],(0,-h*sin(r),h*cos(r)))
def rod(m,a,b,r,sides=8,r2=0.):
    a=Vector(a); b=Vector(b); axis=(b-a).normalized()
    if axis.length_squared<.02:return
    u=axis.orthogonal().normalized(); d=axis.cross(u)
    vec=[cos(k*2*pi/sides)*u+sin(k*2*pi/sides)*d for k in range(sides)]
    A=[v(a+i*r) for i in vec]; B=[v(b+i*(r2 or r)) for i in vec]
    face(m,A[::-1]); face(m,B); stitch(m,A,B,True,True)
def line(m,pts,r=.005,sides=6):
    for a,b in zip(pts,pts[1:]):rod(m,a,b,r,sides)
def revolve(m,cen,profile,axis=0,n=32):
    # Profile in (axial, radial) coordinates from negative to positive along outer surface
    prev=None
    for offset,r in profile:
        if axis==0:
            row=[v((cen[0]+offset,cen[1]+cos(2*pi*k/n)*r,cen[2]+sin(2*pi*k/n)*r)) for k in range(n)]
        else:
            row=[v((cen[0]+sin(2*pi*k/n)*r,cen[1]+offset,cen[2]+cos(2*pi*k/n)*r)) for k in range(n)]
        if prev:stitch(m,prev,row,True,True)
        prev=row
def emit(name,pivot=(0.,0.,0.)):
    if not faces:return
    name=name+'_'+str(ID)
    me=bpy.data.meshes.new(name)
    me.from_pydata([(x-pivot[0],y-pivot[1],z-pivot[2]) for x,y,z in verts],[],faces)
    me.update()
    slots=list(dict.fromkeys(mats))
    for m in slots:me.materials.append(m)
    uv=me.uv_layers.new(name='UVMap',do_init=False)
    # Box projection by face normal at real world scale.
    indices=[slots.index(m) for m in mats]
    me.polygons.foreach_set('material_index',indices)
    me.polygons.foreach_set('use_smooth',smooth)
    xy=[]
    for f,ids in zip(me.polygons,faces):
        a,b,c=map(abs,f.normal)
        i,j=(1,2) if a>=max(b,c) else (0,2) if b>=c else (0,1)
        for t in ids:xy.extend([verts[t][i],verts[t][j]])
    uv.data.foreach_set('uv',xy)
    # Long lenses, strips and trim would cut across a dent if only the two
    # end vertices were displaced. Split the longer edges with zero smoothing.
    if not name.startswith(('Wheel_', 'Disc_', 'Steering_', 'Needle', 'Interior_')):
        import bmesh
        bm=bmesh.new()
        bm.from_mesh(me)
        span=.133 if name.startswith(('Lights_', 'Break_')) else .186
        long=[f for f in bm.faces if any(e.calc_length()>span for e in f.edges)]
        if long:bmesh.ops.triangulate(bm,faces=long)
        for _ in range(5):
            chosen=[e for e in bm.edges if e.calc_length()>span]
            if not chosen:break
            bmesh.ops.subdivide_edges(bm,edges=chosen,cuts=1,use_grid_fill=True,use_single_edge=True)
        bm.to_mesh(me)
        bm.free()
        me.update()
    obj=bpy.data.objects.new(name,me)
    group.objects.link(obj)
    obj.location=pivot
    start()
def lerp(a,b,t):return a+(b-a)*t
def spec(y):
    # Hermite interpolation with zero tangent at convex extrema
    t=max(-1.,min(1.,y/L))
    for i in range(1,len(stations)):
        if t<=stations[i][0]+1e-6:break
    A=stations[i-1]; B=stations[i]; gap=B[0]-A[0]; x=(t-A[0])/gap
    def tangent(a,b,c,k):
        if a==b or b==c:return 0.
        p=(b[k]-a[k])/(b[0]-a[0]);q=(c[k]-b[k])/(c[0]-b[0])
        return 2*p*q/(p+q) if p*q>0 else 0.
    vals=[]
    for k in (1,2,3):
        p=tangent(stations[max(0,i-2)],A,B,k)
        q=tangent(A,B,stations[min(i+1,len(stations)-1)],k)
        vals.append(lerp(A[k],B[k],x*x*(3-2*x))+gap*x*(1-x)*((1-x)*p-x*q))
    return vals[0]*W,vals[1],vals[2]
def width(y):return spec(y)[0]
def crest(y):return spec(y)[1]
def deck(y):return spec(y)[2]
def deckpoint(x,y):
    w,h,z=spec(y)
    q=abs(x)/w
    if q<=.54:return z-.012*q/.54
    if q<=.825:return lerp(z-.012,h,(q-.54)/.285)
    return lerp(h,h-.035,(q-.825)/.108)
def sample(a,b,n=16): return [lerp(a,b,i/n) for i in range(n+1)]
def opening(y):
    # Sweep the cut inwards along the front projector housings.
    taper=max(0.,min(1.,(y-L+.41)/.35)) if not (tall or classic) else 0.
    return width(y)*lerp(.718,.557,taper)

def lid_panel(kind,ys):
    # Share the exact cut coordinates with the fixed shoulders. The original
    # painted surface is on the removable part only, with a folded steel edge.
    with section('Break_'+kind):
        upper=lower=None
        for y in ys:
            x=opening(y)
            xs=[-x,-.54*width(y),0,.54*width(y),x]
            row=[v((a,y,deckpoint(a,y))) for a in xs]
            back=[v((a,max(-L+.003,min(L-.003,y)),deckpoint(a,y)-.018)) for a in xs]
            if upper:
                stitch(paint,upper,row)
                stitch(black,back,lower)
                face(trim,[upper[0],row[0],back[0],lower[0]])
                face(trim,[row[-1],upper[-1],lower[-1],back[-1]])
            else:
                stitch(trim,back,row,False)
            upper,lower=row,back
        stitch(trim,upper,lower,False)

    # Dark well and firewalls mask the wheels and passenger compartment.
    # Follow each station to keep even the short, steep noses enclosed.
    # The closing wall must sit behind the end panel. Coplanar dark faces
    # show through bright paint when the GPU quantises their common depth.
    lo,hi=ys[0],ys[-1]
    a,b=max(lo,-L+.046),min(hi,L-.046)
    ys=[a]+[y for y in ys if a<y<b]+[b]
    base=max(floor+.045,min(deck(y) for y in ys)-.298)
    prev=None
    for y in ys:
        x=opening(y)
        z=deckpoint(x,y)-.02
        row=[v(p) for p in [(-x,y,z),(-x*.82,y,base),(x*.82,y,base),(x,y,z)]]
        if prev:stitch(shadow,prev,row,False)
        prev=row
        if y==a or y==b:
            cap=row+[v((q,y,deckpoint(q,y)-.02)) for q in (.54*width(y),0,-.54*width(y))]
            face(black,cap if y==b else cap[::-1])
    # Solis has its engine under the louvred rear deck.
    if (kind=='Hood')==(ID==5):
        for k in range(-4,5):
            box(trim,k*.081,(a+b)/2,base+.011,.029,(b-a)*.85,.022,.011)
        return
    cy=lerp(a,b,.458)
    length=(b-a)*.429
    top=min(deck(y) for y in sample(cy-length*.69,cy+length*.69))-.073
    box(black,0,cy,(base+top)*.5,.582,length,top-base,.046)
    box(rim,0,cy,top-.004,.254,length*.996,.031,.034)
    for k in range(6):
        yy=cy+length*(k-2.5)/6
        box(metal,0,yy,top+.013,.171,.019,.011,.008)
    for s in (-1,1):
        xx=.218*s
        box(ceramic,xx,cy,top-.026,.149,length*1.036,.075,.036)
        for k in (-1,1):
            box(chrome,xx+k*.024,cy,top+.014,.009,length*.78,.007)
        rod(trim,(s*.327,cy-length*.565,base),(s*.327,cy-length*.565,top-.043),.082,12)
        rod(metal,(s*.327,cy-length*.565,top-.047),(s*.327,cy-length*.565,top-.032),.045,12)
        for k in range(4):
            yy=cy+length*(k-1.5)*.181
            line(rim,[(s*.257,yy,top-.037),(s*.337,yy,top-.049),(s*.372,yy+.033,base)],.024,7)
def hull():
    # Open wheel wells with shadow liners and real silhouette cutouts.
    arch=R+.053 if not tall else R+.09
    fine=[]
    for yc in (-A,A):
        fine.extend([yc-arch-.025,yc+arch+.025])
        for t in sample(0,pi,18):fine.append(yc+arch*cos(t))
    ys=set([round(y,6) for y in sample(-L,L,52)+fine+[rear,front]+[i[0]*L for i in stations] if abs(y)<=L])
    ys=sorted(ys);ys[0]=-L;ys[-1]=L
    for s in (-1,1):
        side=[];upper=[];under=[]
        for y in ys:
            w,h,z=spec(y)
            dist=abs(abs(y)-A)
            if dist<=arch+1e-5:base=R+sqrt(max(0,arch*arch-dist*dist))
            elif dist<arch+.025:base=lerp(R,floor,(dist-arch)/.025)
            else:base=floor
            flank=max(h-.098,base+.028)
            # outer sill to shoulder, then inward onto deck
            ring=[(w*.923,base),(w*.96,lerp(base,flank,.22)),(w*.977,lerp(base,flank,.688)),(w,flank),(w*.992,lerp(flank,h,.47)),(w*.956,h-.026),(w*.9,h-.006),(w*.825,h)]
            row=[v((s*x,y,z1)) for x,z1 in ring]
            lid='Hood' if y>=front-1e-5 else 'Deck' if has_deck and y<=rear+1e-5 else None
            bodyrow=[row[-1],v((s*w*.54,y,z-.012)),v((0,y,z))]
            if lid:
                edge=opening(y)
                bodyrow.insert(1,v((s*edge,y,deckpoint(edge,y))))
            shelf=[row[0],v((s*w*.687,y,base+.008)),v((s*w*.675,y,floor)),v((0,y,floor))]
            if side:
                # upward on deck, outward on flanks
                stitch(paint,side,row,True,False,s>0)
                if y<=rear+1e-5 or last>=front-1e-5:
                    stitch(paint,upper[:2] if lid else upper,bodyrow[:2] if lid else bodyrow,True,False,s>0)
                stitch(shadow,under,shelf,False,False,s<0)
            if y==-L or y==L:
                # Keep support for the lamp clusters. The lower painted
                # valance detaches with the splitter or the rear diffuser.
                yf='F' if y>0 else 'R'
                sign=1 if y>0 else -1
                depth=-sign*.078
                split=lerp(floor,flank,.445)
                sx=s*w*lerp(.96,.977,(.445-.22)/(.688-.22))
                curb=[(0,y,floor),verts[row[0]],verts[row[1]],(sx,y,split),(0,y,split)]
                with section('Break_Bumper'+yf):
                    prism(paint,curb,(0,-sign*.021,0))
                with section('Lights_Front' if y>0 else 'Lights_Rear'):
                    prism(shadow,[(x,y+depth,h1) for x,y,h1 in curb],(0,-sign*.022,0))
                    panel(black,[curb[-1],curb[-2],(sx,y+depth,split),(0,y+depth,split)])
                    box(rim,s*w*.43,y+depth*.7,lerp(floor,split,.54),w*.86,.04,(split-floor)*.39,.009)
                    for k in (.168,.718):
                        box(metal,s*k*w,y+depth*.48,lerp(floor,split,.54),.036,.012,(split-floor)*.6,.004)
                cap=[v((sx,y,split))]+row[2:]+bodyrow[1:]+[v((0,y,split))]
                # triangles as a fan to preserve the curved bumper outline
                center=v((s*w*.51,y,(split+z)*.5))
                for j in range(len(cap)):face(paint,[center,cap[j-1],cap[j]] if s*y<0 else [center,cap[j],cap[j-1]])
            side=row; upper=bodyrow; under=shelf; last=y
        for yc in (-A,A):
            ap=[(yc-arch-.028,floor+.003)]+[(yc-arch*cos(t),R+arch*sin(t)) for t in sample(0,pi,22)]+[(yc+arch+.028,floor+.003)]
            prev=None; outside=tall or ID==6
            for y,z in ap:
                dy,dz=(y-yc)/arch,max(0,z-R)/arch
                w=width(y)
                band=[v((s*w*m,y+dy*d,z+dz*d)) for m,d in [(.919,.002),(1.015,.003),(1.017,.018),(.979,.061 if outside else .046)]]
                if prev:stitch(black if outside else paint,prev,band,True,False,s>0)
                prev=band
        # lower rocker and ground effects
        extent=A-arch-.022
        x=width(0)*.955
        with section('Break_Skirt'+suffix(s)):
            box(black,s*x,0,floor+.018,.099,extent*2,.071,.024)
            box(metal if classic else paint,s*(x+.038),0,floor+.04,.036,extent*1.987,.022)
            if tall:
                box(black,s*(x+.055),0,floor-.036,.181,extent*2,.042,.061)
                box(metal,s*(x+.137),0,floor-.036,.021,extent*1.91,.027)
        # sinuous side shut line, door handles, air intake signature
        end=rear+.22 if tall else max(-A+arch+.06,eyeY-.664)
        if ID==7:end=-1.04
        if ID in (0,1,6):end=-A+.067
        a=min(A-arch-.053,front-.093)
        splitting=[end,a]
        if ID in (0,1,6,7):splitting.insert(1,eyeY-.166)
        for b,c in zip(splitting,splitting[1:]):
            pts=[]
            for y in (b,max(b+.083,-A+arch+.036),c-.036,c):
                if y==b or y==c:
                    ys2=[(1.,crest(y)-.078),(.983,crest(y)-.217)]
                    if y==c:ys2.reverse()
                else:ys2=[(.966,floor+.135)]
                pts.extend([(s*(width(y)*m+.001),y,z1) for m,z1 in ys2])
            if b< -A+arch:
                pts[1]=pts[1][0],b+.041,max(crest(b)-.208,R*2+.053)
                pts.insert(2,(s*width(-A+arch)*.99,-A+arch,R+.099))
            line(trim,pts,.004)
            yp=b+.173
            box(metal if classic or tall else trim,s*(width(yp)+.004),yp,crest(yp)-.111,.029,.146,.027,.013)
        if ID in (3,4,5):
            yc=-A+arch+.06 if ID==5 else A-arch-.038
            d=1 if ID==5 else -1
            p=[(yc,floor+.172),(yc+d*.458,floor+.145),(yc+d*.23,crest(yc)-.149),(yc,crest(yc)-.068)]
            prism(black,[(s*width(y)*.996,y,z) for y,z in p],(s*.018,0,0))
            for j in range(3):
                y=yc+d*(.032+j*.064)
                rod(rim,(s*(width(y)+.022),y,floor+.191),(s*(width(y)+.022),y+d*.04,crest(y)-.117-.033*j),.011)
    lid_panel('Hood',[y for y in ys if y>=front-1e-5])
    if has_deck:lid_panel('Deck',[y for y in ys if y<=rear+1e-5])
    emit('Body')
def cabin():
    # Build a glasshouse from bent windscreens, roof rails and side window polygons.
    rw=W*(.76 if tall else .627 if ID==5 else .673)
    lower=lambda s,y:(s*width(y)*.824,y,crest(y)+.004)
    upper=lambda s,y:(s*rw,y,H-.05)
    tint=chrome if ID==9 else trim
    glazing=[]
    for d in (1,-1):
        if d==-1 and ID==9:continue
        a,b=(front,headerF) if d>0 else (rear,headerR)
        bottom=[];top=[]
        for u in sample(-1,1,16):
            bottom.append((u*width(a)*.824,a,deckpoint(u*width(a)*.824,a)+.008))
            top.append((u*rw,b,H-.05*u*u))
        for k in range(1,len(top)):
            q=[bottom[k-1],bottom[k],top[k],top[k-1]]
            glazing.append(q if d<0 else q[::-1])
        line(tint,bottom,.016)
        line(chrome if ID==9 else paint,top,.017 if ID==9 else .032)
        if d==1:
            for s in (-1,1):
                line(trim,[(x,y-.018,z+.012) for x,y,z in bottom[1:8] if s==-1] if s<0 else [(x,y-.018,z+.012) for x,y,z in bottom[8:15]],.008)
    for s in (-1,1):
        side=[lower(s,y) for y in sample(rear,front,24)]
        line(tint,side,.023)
        a=upper(s,headerF);b=upper(s,headerR)
        rod(chrome if ID==9 else paint,side[-1],a,.026 if not tall else .04,12)
        if ID!=9:
            rod(paint,a,b,.038,10)
            rod(paint,b,side[0],.055 if not tall else .068,10,.069 if ID in (3,4,5) else .091)
            # quarter panels in body colour over the side glass
            span=headerR-rear
            p=[side[0],lower(s,rear+min(.41,span*.49+.064)),upper(s,headerR+.084),b]
            prism(paint,p,(s*.034,0,0))
            for i in range(1,len(side)):
                left=upper(s,lerp(headerR,headerF,(i-1)/24))
                right=upper(s,lerp(headerR,headerF,i/24))
                q=[side[i-1],side[i],right,left]
                glazing.append(q if s>0 else q[::-1])
            pillars=[]
            if ID in (0,1,6,7):pillars.append(eyeY-.166)
            if ID==7:pillars.append(-1.07)
            if ID in (2,3,4,5):pillars.append(headerR+.093)
            for y in pillars:
                rod(trim,lower(s,y),upper(s,min(headerF-.052,y-.141)),.047,8)
        # Mirror stalk, painted cap and silvered lens.
        with section('Break_Mirror'+suffix(s)):
            y=min(front-.184,eyeY+.59);x=s*(width(y)+.068);z=crest(y)+.076
            rod(trim,(s*width(y)*.829,y,crest(y)-.004),(x,y,z),.026,8)
            box(black,x,y,z,.22,.14,.082,.061)
            box(paint,x,y+.008,z+.029,.221,.144,.058,.061)
            box(metal,x,y-.069,z+.004,.162,.017,.061,.006)
            box(amber,x+s*.057,y+.072,z-.001,.076,.011,.012)
    if ID!=9:
        prior=None
        for y in sample(headerR,headerF):
            curve=(y-headerR)/(headerF-headerR)
            row=[v((u*rw,y,H-.05*u*u+.018*sin(curve*pi)*(1-u*u))) for u in sample(-1,1,16)]
            if prior:stitch(trim if ID in (0,4,5,7) else paint,prior,row,True)
            prior=row
        if tall:
            for s in (-1,1):
                x=s*rw*.787
                box(black,x,(headerR+headerF)/2,H+.046,.056,headerF-headerR-.089,.061,.022)
                for y in (headerR+.093,headerF-.093):box(metal,x,y,H-.001,.053,.074,.086)
    else:
        for s in (-1,1):
            x=s*.351
            p=[(x+.179*cos(t),-.839,.803+.272*sin(t)) for t in sample(0,pi,14)]
            line(chrome,[(x+.179,-.839,.673)]+p+[(x-.179,-.839,.673)],.027)
    emit('Coachwork')
    with section('Glass'):
        for q in glazing: panel(glass,q)

def interior():
    dx=-W*.4; y=eyeY+.767; z=eyeZ-.288
    # Dash slopes into the cowl, staying behind the raked windshield.
    edge=max(y-.079,min(y+.292,front-.094))
    pt=[(y-.114,z-.169),(y-.114,z+.021),(y-.087,z+.044),(edge,z+.051),(front-.034,min(z+.041,deck(front)-.031)),(front-.034,z-.211)]
    prism(liner,[(-W*.754,b,c) for b,c in pt],(W*1.508,0,0))
    box(metal,0,y-.126,z-.057,W*1.515,.016,.014)
    box(trim,0,y-.116,z-.098,W*1.503,.081,.051,.013)
    for s in (-1,1):
        box(metal,s*.254,y-.128,z-.003,.014,.037,.054)
        for j in range(3):
            box(black,s*W*.619,y-.042+j*.022,z+.049,.156,.013,.013)
    if ID in (0,1,6,7):
        by=eyeY-(.972 if ID==7 else .901)
        box(liner,0,by+.217,floor+.208,W*1.515,.491,.263,.082)
        box(liner,0,by,eyeZ-.344,W*1.467,.201,.506,.062,-.098)
        for s in (-1,1):
            box(liner,s*W*.416,by-.03,eyeZ-.074,.282,.141,.181,.041)
    if ID!=9:
        box(liner,0,rear+.102,min(deck(rear),crest(rear))-.135,W*1.511,.214,.253,.053)
    if ID in (3,4,5):
        box(black,0,eyeY-.612,eyeZ-.319,W*1.482,.142,.463,.021)
    box(black,0,eyeY,floor+.172,.251,1.584,.265,.052)
    box(trim,0,eyeY+.113,floor+.329,.164,.371,.054,.028)
    rod(rim,(0,eyeY+.189,floor+.32),(0,eyeY+.114,floor+.461),.025)
    box(metal,0,eyeY+.114,floor+.472,.063,.091,.055,.031)
    # Instrument binnacle: two analog dial faces, ring markers, illuminated needles.
    gy=y-.161
    box(black,dx,gy+.104,z+.006,.416,.206,.207,.051)
    for s in (-1,1):
        x=dx+s*.095
        rod(metal,(x,gy+.018,z),(x,gy-.014,z),.09,24)
        rod(shadow,(x,gy-.016,z),(x,gy-.021,z),.082,24)
        for i,t in enumerate(sample(-.207*pi,1.207*pi,13)):
            rod(dash if i>3 else ceramic,(x+.062*cos(t),gy-.024,z+.062*sin(t)),(x+.073*cos(t),gy-.024,z+.073*sin(t)),.0023,4)
        rod(chrome,(x,gy-.022,z),(x,gy-.033,z),.008,12)
    box(shadow,0,y-.132,z,.22,.046,.153,.021)
    for k in range(4):box(dash if k==0 else rim,-.036+.014*k,y-.158,z+.042-k*.021,.107+k*.011,.004,.005)
    for s in (-1,1):
        for x in (s*.172,s*W*.682):
            box(shadow,x,y-.131,z-.024,.081,.028,.103,.009)
            for k in range(4):box(rim,x,y-.149,z+.008-k*.021,.078,.008,.006)
        sx=s*W*.4;sy=eyeY-.272
        box(black,sx,sy+.272,floor+.157,.524,.578,.203,.077)
        box(liner,sx,sy,eyeZ-.29,.486,.172,.607,.053,-.131)
        for a in (-1,1):
            box(paint if ID in (3,5,6,9) else trim,sx+a*.206,sy+.058,eyeZ-.302,.075,.172,.509,.036,-.132)
        box(liner,sx,sy-.024,eyeZ-.047,.288,.169,.211,.052)
        for a in (-1,1):
            rod(metal,(sx+a*.078,sy,eyeZ-.142),(sx+a*.078,sy,eyeZ+.004),.011)
        box(liner,s*W*.78,eyeY,crest(eyeY)-.19,.115,1.173,.329,.045)
    emit('Interior')
    for s in (-1,1):
        pivot=(dx+s*.095,gy-.029,z)
        rod(amber,pivot,(pivot[0],pivot[1],z+.065),.0048,6,.002)
        emit('NeedleRPM' if s<0 else 'NeedleSpeed',pivot)
    pivot=(dx,eyeY+.439,eyeZ-.29)
    wx,wy,wz=pivot
    a=.156 if not tall else .179
    revolve(liner,pivot,[(.019*cos(t),a+.02*sin(t)) for t in sample(pi,-pi,9)],1,32)
    for t in (0,pi,pi*1.5):
        rod(rim,pivot,(wx+.94*a*cos(t),wy,wz+.94*a*sin(t)),.027,7,.017)
    rod(trim,(dx,wy-.033,wz),(dx,wy+.063,wz),.074,16,.064)
    rod(metal,(dx,wy-.035,wz),(dx,wy-.039,wz),.022,6)
    box(paint,dx,wy,wz+a,.021,.043,.042,.008)
    emit('Steering',pivot)

def wheels():
    profile=(.67,.696,.652,.747,.769,.767,.636,.581,.548,.626)[ID]
    spokes=(5,8,5,6,10,5,13,7,6,16)[ID]
    r=R*profile
    for s in (-1,1):
        cx=s*(W-.10)
        for f in (-1,1):
            suffix= ('F' if f>0 else 'R')+('R' if s>0 else 'L')
            yc=f*A;c=(cx,yc,R)
            half=.124 if tall or (f<0 and ID in (2,4,5)) else .104
            def cp(x,y=0.,z=0.):return (cx+s*x,yc+y,R+z)
            def radial(m,contour,n=32):
                revolve(m,c,[(s*x,y) for x,y in (contour if s>0 else contour[::-1])],0,n)
            # rounded sidewall, individual tread channels, rim barrel and turned lip
            profile2=[(-half+.006,r-.006),(-half-.007,r+.011),(-half-.004,R-.037),(-half+.005,R-.014),(-half+.023,R)]
            for i in (-.49,0.,.49):
                x=i*half
                profile2.extend([(x-.006,R),(x-.003,R-.006),(x+.003,R-.006),(x+.006,R)])
            profile2.extend([(half-.023,R),(half-.005,R-.014),(half+.004,R-.037),(half+.007,r+.011),(half-.006,r-.006)])
            radial(rubber,profile2)
            radial(rim,[(-half,r-.005),(half,r-.005),(half,r+.004),(-half,r+.004)])
            radial(chrome,[(half-.018,r+.004),(half+.001,r+.004),(half+.004,r-.009),(half-.009,r-.016)])
            rod(black,cp(-half),cp(-half+.026),r,24)
            for i in range(spokes):
                th=i*2*pi/spokes
                sw=.111 if spokes>=8 else .195
                dirs=(-1,1) if ID in (0,4,5) else (1,)
                for d in dirs:
                    t=d*(.186 if len(dirs)==2 else .063)
                    outline=[(.159,-sw*1.18),(.483,-sw*.86),(.94,-sw*.486+t),(.971,sw*.67+t),(.414,sw*.943),(.211,sw*1.3)]
                    points=[cp(half-.035 +.021*u,u*r*cos(th+j),u*r*sin(th+j)) for u,j in outline]
                    prism(rim,points,(s*.019,0,0))
                if ID in (6,7,8):
                    ang=i*2*pi/spokes
                    for off in (-.064,.064):
                        rod(rubber,cp(off-.025,(R-.01)*cos(ang),(R-.01)*sin(ang)),cp(off+.025,(R-.01)*cos(ang+.057),(R-.01)*sin(ang+.057)),.016,5)
            rod(rim,cp(.04),cp(half-.011),.065,16)
            rod(chrome,cp(half-.01),cp(half-.006),.027,16)
            for j in range(5):
                a=.045*cos(j*2*pi/5);b=.045*sin(j*2*pi/5)
                rod(metal,cp(half-.013,a,b),cp(half-.005,a,b),.008,6)
            emit('Wheel_'+suffix,c)
            rod(metal,cp(.011),cp(.032),r*.774,32)
            rod(trim,cp(.031),cp(.038),r*.387,18)
            for j in range(13):
                t=2*pi*j/13
                a=.64*r*cos(t);b=.64*r*sin(t)
                rod(black,cp(.031,a,b),cp(.033,a,b),.005,5)
            box(ceramic,cx+s*.028,yc-f*r*.663,R,.074,.075,.146,.012)
            emit('Disc_'+suffix,c)
def fascia():
    # Rear script: bright metal cast letters on inset number plate.
    codes={'A':'25755','B':'65656','E':'74647','I':'72227','K':'55655','L':'44447','M':'57555','O':'25552','R':'65655','S':'74217','T':'72222','U':'55557','V':'55552','Y':'55222'}
    def inset(m,y,depth,pts):
        prism(m,[(x,y,z) for x,z in pts],(0,depth,0))
    def ring(m,x,y,z,r,depth=.02):
        rod(m,(x,y,z),(x,y+depth,z),r,20)
    w=width(-L)
    y=-L
    z=deck(y)-(.174 if not tall else .206)
    with section('Lights_Rear'):
        # upper rear lighting band, smooth bumper facets and louvred diffuser
        h=.194 if tall else .138
        if ID!=9:
            inset(black,y+.002,-.029,[(-.92*w,z+.55*h),(.92*w,z+.55*h),(.871*w,z-.38*h),(.696*w,z-.63*h),(-.696*w,z-.63*h),(-.871*w,z-.38*h)])
            box(chrome if ID in (1,2) else trim,0,y-.033,z-.081,1.404*w,.021,.012)
        for s in (-1,1):
            with section('Break_LampR'+suffix(s)):
                if ID in (2,3,9):
                    for k in range(1 if ID==9 else 2 if ID==3 else 3):
                        x=s*(w*.739-k*.142)
                        ring(chrome if classic else rim,x,y-.052,z,.066,.063)
                        ring(tail,x,y-.061,z,.056,.024)
                        ring(shadow,x,y-.064,z,.035,.01)
                        ring(amber if k==0 else tail,x,y-.066,z,.024,.01)
                elif tall:
                    x=s*w*.848
                    box(trim,x,y-.028,z-.016,.171,.079,.351,.029)
                    box(tail,x,y-.076,z-.016,.137,.042,.318,.021)
                    box(black,x,y-.094,z,.091,.019,.267,.008)
                    box(rev,x,y-.106,z-.066,.078,.013,.033)
                    box(amber,x,y-.106,z+.072,.078,.013,.032)
                else:
                    # signature swept ribbons; Solis has a continuous broad chevron
                    left=(.48,.328,0,.38,.108,.003,.49)[ID]
                    points=[(s*x*w,y-.048,z+dz) for x,dz in [(left,-.023),(.588,.019),(.84,.034),(.771,-.017),(.613,-.034)]]
                    line(tail,points,.0145,8)
                    for j in range(3):
                        box(amber,s*(.802-j*.04)*w,y-.036,z-.027,.018,.024,.022)
                if not tall:box(rev,s*w*.308,y-.039,z-.031,.078,.021,.025)
            with section('Break_BumperR'):
                box(tail,s*w*.797,y-.017,floor+.164,.135,.043,.024,.009)
        with section('Break_BumperR'):
            # number plate recess
            pz=max(floor+.172,z-(.238 if tall else .157))
            box(black,0,y-.024,pz,.423,.055,.121,.021)
            box(ivory,0,y-.055,pz,.368,.012,.093)
            for k,char in enumerate(name.upper()):
                bitmap=codes.get(char,'75557')
                for j,num in enumerate(bitmap):
                    for i in range(3):
                        if int(num)&(4>>i):
                            x=(k-(len(name)-1)/2)*.048+(i-1)*.012
                            box(trim,x,y-.063,pz+(2-j)*.012,.0124,.006,.0124)
            if ID!=9:
                box(black,0,y-.012,floor+.052,w*1.76,.109,.139,.047)
                box(metal if tall else trim,0,y-.058,floor+.068,w*1.088,.071,.079,.029)
                for i in range(-3,4):
                    box(black,i*w*.148,y-.089,floor+.041,.021,.093,.116,.009)
            if classic or tall:box(chrome,0,y-.031,floor+.079,w*1.947,.11,.084,.052)
        for s in (-1,1):
            with section('Break_Exhaust'+suffix(s)):
                for j in range(2 if ID in (2,4,5) else 1):
                    x=s*w*(.723-j*.153)
                    if ID==9 and s==1:continue
                    if ID==5:x=s*w*(.116+j*.149)
                    p=floor+.09
                    ring(chrome,x,y-.14,p,.061,.144)
                    ring(shadow,x,y-.142,p,.049,.021)
                    ring(trim,x,y-.145,p,.038,.014)
        with section('Break_BumperR'):
            if ID in (3,4,5):
                for s in (-1,1):
                    inset(trim,y+.006,-.031,[(s*i*w,floor+j) for i,j in [(.206,.116),(.598,.115),(.833,.212),(.397,.212)]])
                    for j in range(4):
                        x=s*(.385+j*.067)*w
                        rod(black,(x,y-.044,floor+.128),(x+s*.078,y-.044,floor+.204),.011,5)
        if ID in (0,6,7,8):
            box(trim,0,y-.011,z+.128,w*.378,.044,.039,.012)
            box(tail,0,y-.038,z+.117,w*.219,.013,.02)
        if ID==7:
            # Wiper and inner defroster lines on the upright tailgate glass.
            with section('Glass'):
                for t in sample(.103,.871,8):
                    box(black,0,lerp(rear,headerR,t)-.007,lerp(deck(rear),H,t)-.006,W*1.439,.004,.003)
            rod(black,(0,rear-.017,deck(rear)+.038),(.528,rear-.013,deck(rear)+.064),.012)
    # Front grille, splitter, air funnels, light signatures
    y=L;w=width(L)
    high=min(crest(y),deck(y))
    z=high-(.118 if tall or classic else .083)
    low=floor+.043
    with section('Break_BumperF'):
        box(chrome if classic else black,0,y-.012,low-.021,w*1.852,.141,.067,.052)
        gh=z-.026
        inset(shadow,y-.014,.046,[(-w*.443,gh),(w*.443,gh),(w*.36,low),(-w*.36,low)])
        for t in sample(low+.021,gh-.018,5):
            box(metal if classic or tall else rim,0,y+.037,t,w*(.759+.102*(t-low)/(gh-low)),.021,.012)
    for s in (-1,1):
        with section('Break_LampF'+suffix(s)):
            x=s*.705*w
            if classic or tall:
                for j in range(2 if ID==2 else 1):
                    cx=x-s*j*.194
                    ring(chrome,cx,y-.039,z,.104,.112)
                    ring(black,cx,y+.063,z,.094,.016)
                    ring(head,cx,y+.075,z,.081,.018)
                    ring(rev,cx,y+.092,z,.058,.012)
                box(amber,x,y+.029,z-.149,.108,.082,.043,.024)
            else:
                sign=[(s*i*w,z+j) for i,j in [(.453,.003),(.903,.06),(.885,-.041),(.58,-.051)]]
                inset(trim,y-.018,.052,sign)
                line(head,[(s*i*w,y+.047,z+j) for i,j in [(.496,.003),(.882,.042),(.874,-.021)]],.014)
                for i in range(3):ring(head,s*(.63+i*.081)*w,y+.032,z-.019+.007*i,.021,.022)
                # swept projector housings follow headlamp blades onto the fenders
                y0=L-.055
                blade=[]
                for u,q in [(.471,0),(.838,0),(.855,.414),(.738,.282)]:
                    yy=y0-q;xx=s*width(yy)*u
                    blade.append((xx,yy,deckpoint(xx,yy)+.014))
                prism(trim,blade,(0,0,.007))
                line(head,[(xx,yy,zz+.012) for xx,yy,zz in blade[1:3]],.012)
                with section('Break_BumperF'):
                    if z-low>.122:
                        inset(black,y-.006,.037,[(s*i*w,j) for i,j in [(.468,low),(.868,low+.016),(.893,z-.072),(.574,z-.086)]])
                        for j in (0,1):
                            box(rim,x,y+.041,lerp(low,z-.07,.3+j*.469),.212,.021,.011)
            if ID==6:
                for cx in (.093,.284):
                    ring(black,s*cx,y-.048,z-.067,.097,.154)
                    ring(metal,s*cx,y+.104,z-.067,.086,.015)
                    ring(head,s*cx,y+.119,z-.067,.072,.012)

def aero():
    # Bespoke rear decks. The truck has a recessed ribbed bed, the rear-
    # engined coupe a slatted cover, the touring hatch a roof extension.
    if ID==8:
        mid=(-L+rear)*.5
        box(black,0,mid,1.121,W*1.709,L+rear-.086,.054,.042)
        for j in range(-7,8):box(trim,j*.101,mid,1.152,.038,L+rear-.133,.026,.013)
        for s in (-1,1):
            box(paint,s*W*.887,mid,1.153,.172,L+rear,.176,.034)
            box(black,s*W*.887,mid,1.257,.169,L+rear,.046,.021)
        box(paint,0,-L+.052,1.151,W*1.768,.104,.157,.019)
        box(black,0,-L+.046,1.242,W*1.784,.113,.042,.027)
        box(trim,0,-L-.022,1.071,.216,.054,.066,.013)
    if ID==5:
        with section('Break_Deck'):
            mid=(-L+rear)*.5
            box(trim,0,mid,.824,1.117,L+rear-.131,.036,.032)
            for y in sample(-L+.147,rear-.094,7):
                box(black,0,y,.862,1.101,.078,.05,.016,-.323)
                box(rim,0,y-.033,.895,1.07,.016,.009)
        for s in (-1,1):
            p=[(s*.682,headerR,H-.054),(s*.727,rear,.79),(s*.775,-L+.313,.824)]
            prism(paint,p,(s*.087,0,0))
    if ID in (0,6):
        with section('Break_Wing' if ID==0 else 'CoachworkExtension'):
            y=headerR-.134
            box(black,0,y,H-.017,1.31,.312,.051,.091,.108)
            box(tail,0,y-.158,H-.034,.456,.02,.019)
    if ID in (2,3,5,6):
        with section('Break_Wing'):
            y=-L+.147;z=deck(y)+(.141 if ID==6 else .08 if ID in (3,5) else .021)
            for s in (-1,1):
                box(black,s*W*.462,y+.011,z-.078,.047,.151,.168,.021,-.023)
                if ID in (3,5,6):box(paint,s*W*.862,y,z,.035,.207,.091,.011,.051)
            box(black if ID!=2 else paint,0,y,z,W*1.743,.175,.049,.063,-.094)
            box(paint,0,y-.089,z+.021,W*1.712,.017,.012)
    if ID in (2,6):
        with section('Break_Hood'):
            y=(front+L)/2;z=deck(y)+.054
            for s in (-1,1):
                ramp=[(x*s,k,t) for x,k,t in [(.349,y-.443,deck(y-.443)+.004),(.324,y+.266,z+.042),(.347,y+.261,deck(y+.266)-.034)]]
                prism(paint,ramp,(s*.022,0,0))
            ramp=[(-.334,y-.438,deck(y-.438)+.011),(-.334,y+.261,z+.044),(-.334,y+.261,z+.011),(-.334,y-.437,deck(y-.438)-.014)]
            prism(paint,ramp,(.668,0,0))
            box(shadow,0,y+.267,z-.004,.568,.031,.071,.013)
            for x in (-.187,0,.187):box(rim,x,y+.283,z-.004,.011,.011,.064)
    if ID in (3,4,5):
        with section('Break_Hood'):
            for s in (-1,1):
                for y in sample(front+.208,front+.471,4):
                    x=s*width(y)*.467
                    xs=s*width(y)*.696
                    p=[(a,b,deckpoint(a,b)+.009) for a,b in [(x,y),(xs,y),(xs,y-.033),(x,y-.041)]]
                    prism(black,p,(0,0,.009))
    if ID in (0,1,4,6,7):
        rod(black,(0,headerR+.134,H-.011),(0,headerR+.041,H+.118),.029,7,.005)
    emit('Aero')
    for s in (-1,1):
        for a,b in [(front+.004,L-.027)]+([(-L+.014,rear-.006)] if ID!=8 else []):
            with section('Stripes' if a>0 else 'StripesRear'):
                prior=None
                for y in sample(a,b,24):
                    row=[v((x,y,deckpoint(x,y)+.005)) for x in sorted([s*.027,s*.191])]
                    if prior:stitch(stripe,prior,row,True)
                    prior=row
        if ID not in (8,9):
            with section('StripesRoof'):
                previous=None
                for y in sample(headerR+.007,headerF-.007,21):
                    rw=W*(.76 if tall else .627 if ID==5 else .673)
                    q=sin((y-headerR)/(headerF-headerR)*pi)
                    row=[v((x,y,H-.05*(x/rw)**2+.018*q*(1-(x/rw)**2)+.004)) for x in sorted([s*.027,s*.191])]
                    if previous:stitch(stripe,previous,row,True)
                    previous=row

cars=bpy.data.collections.get('Cars')
if not cars:
    cars=bpy.data.collections.new('Cars')
    bpy.context.scene.collection.children.link(cars)
try:
    IDS
except NameError:
    IDS=range(len(CARS))
for ID in IDS:
    name,length,wid,H,A,R,eyeZ,eyeY,colour,greenhouse,floor,stations=CARS[ID]
    L=length/2;W=wid/2
    rear,headerR,headerF,front=greenhouse
    classic=ID in (2,9);tall=ID in (7,8)
    title='RW %02d  %s'%(ID,name)
    group=cars.children.get(title)
    if group:
        for ob in list(group.objects):
            me=ob.data
            bpy.data.objects.remove(ob,do_unlink=True)
            if not me.users:bpy.data.meshes.remove(me)
    else:
        group=bpy.data.collections.new(title);cars.children.link(group)
    paint=material('Paint_'+str(ID),colour,.223,.421)
    sections={}
    has_deck=ID not in (0,6,7,8)
    start()
    hull();cabin();interior();wheels();fascia();aero()
    for piece,(verts,faces,mats,smooth) in sections.items():emit(piece)
    bpy.ops.object.select_all(action='DESELECT')
    for ob in group.objects:ob.select_set(True)
    bpy.context.view_layer.objects.active=group.objects[0]
    path=ROOT+'/assets/imported/cars/'+str(ID)+'.glb'
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_yup=True,export_animations=False)
    for ob in group.objects:
        ob.location.x+=(ID%5-2)*4.5
        ob.location.y+=6+(ID//5)*7
    print(title,len(group.objects),'parts',sum(len(ob.data.polygons) for ob in group.objects),'polygons',path)
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
