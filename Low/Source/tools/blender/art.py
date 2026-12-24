from math import sin,cos,pi,tau,sqrt
from mathutils import Vector,Euler
import bmesh, random
out=root/'assets/imported'
out.mkdir(exist_ok=True,parents=True)
(root/"work").mkdir(exist_ok=True)
scene=bpy.context.scene
for col in list(bpy.data.collections):
    if col.name.startswith('Sierra_'):
        for obj in list(col.objects):bpy.data.objects.remove(obj,do_unlink=True)
        bpy.data.collections.remove(col)
for db in [bpy.data.meshes,bpy.data.materials]:
    for i in list(db):
        if not i.users: db.remove(i)
def material(name,hex,metal=0,rough=.44,glow=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    rgb=tuple((int(hex[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
    m.diffuse_color=rgb
    s=m.node_tree.nodes['Principled BSDF'].inputs
    s['Base Color'].default_value=rgb
    s['Metallic'].default_value=metal
    s['Roughness'].default_value=rough
    if glow:s['Emission Color'].default_value=rgb;s['Emission Strength'].default_value=glow
    return m
rubber=material('Rubber','171823')
black=material('Carbon','242633',.25)
glass=material('Glazing','26405a',.52,.13)
alloy=material('Alloy','b8c8d7',.72,.21)
red=material('Stop','ff1828',0,.24,1.6)
led=material('Daylight','fff5cc',0,.25,1)
orange=material('Amber','ff9e23',0,.31,1)
leather=material('Suede','56382c')
pine=material('Pine','205946')
leaf=material('Laurel','689445')
bark=material('Trunk','684532')
lime=material('Limewash','ffe2af')
tile=material('Terracotta','bd5130')
pool=material('Turquoise','0ba896')
rock=material('Granite','817477')
V=[];F=[];M=[]
def start(name,offset):
    global col,org
    col=bpy.data.collections.new('Sierra_'+name)
    scene.collection.children.link(col)
    org=Vector(offset)
def finish(name,origin=(0,0,0)):
    me=bpy.data.meshes.new(name)
    me.from_pydata([Vector(p)-Vector(origin) for p in V],[],F)
    mats=list(dict.fromkeys(M))
    for m in mats:me.materials.append(m)
    for face,m in zip(me.polygons,M):face.material_index=mats.index(m)
    bm=bmesh.new();bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(me);bm.free()
    me.update()
    uv=me.uv_layers.new(name='UVMap')
    for poly in me.polygons:
        skip=max(range(3),key=lambda j:abs(poly.normal[j]))
        for i in poly.loop_indices:
            co=me.vertices[me.loops[i].vertex_index].co
            uv.data[i].uv=tuple(co[j]*.1+.5 for j in range(3) if j!=skip)
    obj=bpy.data.objects.new(name,me);col.objects.link(obj)
    obj.location=org+Vector(origin)
    if name.startswith("Body"):
        for face in me.polygons:
            if face.material_index==0:face.use_smooth=True
        me.set_sharp_from_angle(angle=.62)
    V.clear();F.clear();M.clear()
def loft(rings,m):
    n=len(rings[0]);a=len(V)
    for r in rings:V.extend(r)
    F.append(tuple(range(a,a+n)));M.append(m)
    for k in range(len(rings)-1):
        for i in range(n):
            b=a+i;c=a+(i+1)%n
            F.append((b,c,c+n,b+n));M.append(m)
        a+=n
    F.append(tuple(range(a,a+n)));M.append(m)
def box(p,size,m,rot=(0,0,0)):
    r=Euler(rot).to_matrix()
    x,y,z=[s/2 for s in size]
    loft([[Vector(p)+r@Vector((i*x,j*y,h)) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for h in [-z,z]],m)
def disc(p,r,d,m,n=24,axis=0):
    def v(t,x):
        q=[cos(t)*r,sin(t)*r];q.insert(axis,x)
        return Vector(p)+Vector(q)
    loft([[v(t*tau/n,x) for t in range(n)] for x in [-d/2,d/2]],m)
def crown(p,r,h,m,n=9):
    loft([[(p[0]+k*r*cos(i*tau/n),p[1]+k*r*sin(i*tau/n),p[2]+z*h) for i in range(n)] for k,z in [(.66,0),(1,.23),(.68,.74),(.18,1)]],m)
def export(name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in col.objects:o.select_set(True);o.location-=org
    bpy.context.view_layer.update()
    res=bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',use_selection=True,export_yup=True,export_cameras=False,export_lights=False)
    assert 'FINISHED' in res
    for o in col.objects:o.location+=org
data=json.loads((Path(__file__).with_name('cars.json')).read_text())
for i,d in enumerate(data):
    start('Car%02d'%i,((i%5-2)*3.45,(i//5)*7,0))
    paint=material('Paint%02d'%i,d[6],.38,.21)
    l,w,h=d[7]/2,d[8]/2,d[9]
    a,b=-d[11],-d[10]
    c=(b-a)*(1-d[12])
    tall=i in [7,8]
    r=.435 if tall else (.31 if i==9 else .345)
    belt=max(h*.595,2*r+.095)
    axle=l*[.65,.66,.62,.66,.65,.69,.66,.66,.66,.67][i]
    sections=[]
    ys=[-l,-l*.95,-l*.85,0,l*.85,l*.96,l]
    for y in [-axle,axle]:
        ys.extend(y+(r+.035)*cos(k*pi/12) for k in range(13))
    for y in sorted(ys):
        u=abs(y/l)
        f=max(0,(u-.8)*5)
        W=w*(1-.093*f-.045*max(0,1-abs(y)/axle))
        z=belt-(.06 if y<0 else [.175,.12,.12,.045,.14,.22,.1,.04,.055,.145][i])*f
        delta=abs(abs(y)-axle)
        low=(r+sqrt(max(0,(r+.035)**2-delta**2))) if delta<=r+.0351 else (.25 if tall else .145)
        low=min(low,z-.065)
        sections.append([(x*W,y,t) for x,t in [(-.93,low),(-1,low+.035),(-1,z-.06),(-.86,z),(-.48,z+.028),(.48,z+.028),(.86,z),(1,z-.06),(1,low+.035),(.93,low)]])
    loft(sections,paint)
    box((0,0,r+.035),(w*1.5,l*1.87,r*1.23),black)
    A=a+c*.43;B=b-c*.57
    if i!=9:
        body_data=(V,F,M);V,F,M=[],[],[]
        loft([[(x*W,y,z) for x,z in [(-1,belt),(-.86,H-.045),(-.69,H),(.69,H),(.86,H-.045),(1,belt)]] for y,W,H in [(a,w*.88,belt+.075),(A,w*.87,h),(B,w*.87,h),(b,w*.87,belt+.075)]],glass)
        pivot=sum((Vector(v) for v in V),Vector((0,0,0)))/len(V)
        finish(("Windows")+"_%02d"%i,pivot)
        V,F,M=body_data
        body_data=(V,F,M);V,F,M=[],[],[]
        box((0,(A+B)/2,h),(w*1.28,B-A,.045),paint)
        pivot=sum((Vector(v) for v in V),Vector((0,0,0)))/len(V)
        finish(("Roof")+"_%02d"%i,pivot)
        V,F,M=body_data
        for s in [-1,1]:
            for Y in [A+.04,B-.04]+([(A+B)/2] if i in [1,2,6,7,8] else []):
                box((s*w*.812,Y,(h+belt)*.5),(.045,.085,h-belt),black,(0,-s*.32,0))
    else:
        body_data=(V,F,M);V,F,M=[],[],[]
        box((0,B,.99),(1.31,.037,.47),glass,(.36,0,0))
        finish("Windows_%02d"%i,(0,B,.99))
        V,F,M=body_data
    for s in [-1,1]:
        box((s*w*.47,0,belt+.08),(.43,.25,.42),leather,(-.16,0,0))
        box((s*w*.47,0,belt+.32),(.27,.16,.16),black)
        body_data=(V,F,M);V,F,M=[],[],[]
        box((s*w*1.02,B,belt+.135),(.23,.17,.103),paint)
        box((s*w*1.02,B-.09,belt+.135),(.17,.02,.069),alloy)
        pivot=sum((Vector(v) for v in V),Vector((0,0,0)))/len(V)
        finish(("MirrorL" if s<0 else "MirrorR")+"_%02d"%i,pivot)
        V,F,M=body_data
        body_data=(V,F,M);V,F,M=[],[],[]
        box((s*w*.96,0,.16),(.067,2*(axle-r-.04),.095),black)
        pivot=sum((Vector(v) for v in V),Vector((0,0,0)))/len(V)
        finish(("SillL" if s<0 else "SillR")+"_%02d"%i,pivot)
        V,F,M=body_data
        box((s*w*.964,-.26,belt-.09),(.035,.2,.036),alloy)
        for y in [-axle,axle]:
            body_data=(V,F,M);V,F,M=[],[],[]
            mid=(s*(w-.097),y,r)
            disc(mid,r,.22,rubber,32)
            disc((s*(w+.017),y,r),r*.747,.024,alloy)
            disc((s*(w+.033),y,r),r*.661,.018,black)
            for k in range(5+i%4):
                t=k*tau/(5+i%4)
                box((s*(w+.045),y+r*.39*cos(t),r+r*.39*sin(t)),(.021,r*.61,.039),alloy,(t,0,0))
            disc((s*(w+.057),y,r),.062,.019,paint)
            finish("Wheel%d_%d_%d"%(i,int(s>0),int(y>0)),mid)
            V,F,M=body_data
    box((0,B,belt+.066),(1.28,.25,.125),black)
    for end in [-1,1]:
        body_data=(V,F,M);V,F,M=[],[],[]
        box((0,end*l,.234 if not tall else .315),(1.77*w,.095,.12),black)
        box((0,end*(l+.022),belt-(.27 if end==1 else .175)),(w*1.69,.045,.17),black)
        for s in [-1,1]:
            if i in [3,9]:
                for x in [.45,.71]:disc((s*x*w,end*(l+.05),belt-.17),.085,.044,red if end<0 else led,16,1)
            else:
                for k in range(2 if i in [0,2,5,6] else 1):
                    box((s*w*.571,end*(l+.05),belt-(.225 if end==1 else .128)-k*.065),(.504*w,.039,.036 if i in [0,5] else .056),red if end<0 else led)
            if end<0:
                disc((s*w*.63,-l-.066,.225),.069,.14,alloy,16,1)
                disc((s*w*.63,-l-.14,.225),.05,.01,rubber,16,1)
        pivot=sum((Vector(v) for v in V),Vector((0,0,0)))/len(V)
        finish(("Nose" if end>0 else "Tail")+"_%02d"%i,pivot)
        V,F,M=body_data
    body_data=(V,F,M);V,F,M=[],[],[]
    box((0,-l-.063,.411 if not tall else .56),(.39,.027,.122),lime)
    for j in range(7):box((-.12+.04*j,-l-.08,.411 if not tall else .56),(.017,.009,.065),black)
    pivot=sum((Vector(v) for v in V),Vector((0,0,0)))/len(V)
    finish(("Plate")+"_%02d"%i,pivot)
    V,F,M=body_data
    if i in [0,5,6]:
        body_data=(V,F,M);V,F,M=[],[],[]
        for s in [-1,1]:box((s*.55,-l+.22,belt+.105),(.052,.176,.25),black)
        box((0,-l+.22,belt+.23),(1.92*w,.28,.049),black if i==5 else paint,(-.11,0,0))
        pivot=sum((Vector(v) for v in V),Vector((0,0,0)))/len(V)
        finish(("Wing")+"_%02d"%i,pivot)
        V,F,M=body_data
    if i in [3,6]:box((0,l*.62,belt+.065),(.68,.63,.09),black)
    if i==8:
        box((0,-1.51,belt+.04),(1.6,1.92,.045),black)
        for s in [-1,1]:box((s*.845,-1.52,belt+.092),(.09,1.96,.18),paint)
    if tall:
        for s in [-1,1]:box((s*.58,(A+B)/2,h+.065),(.055,B-A,.095),alloy)
    # Interior and trim
    if i!=9:
        for s in [-1,1]:
            for start_y,end_y in [(b,B),(a,A)]:
                top=Vector((s*.685*w,end_y,h))
                bottom=Vector((s*.835*w,start_y,belt+.035))
                v=top-bottom
                box((bottom+top)/2,(.065,.063,v.length),paint,v.to_track_quat('Z','Y').to_euler())
    center=Vector((-.34,.53,belt+.078))
    for k in range(24):
        t=k*tau/24
        box(center+Vector((.175*cos(t),0,.175*sin(t))),(.037,.036,.052),black,(0,-t,0))
    box(center,(.31,.04,.039),alloy)
    box(center,(.095,.07,.085),black)
    for x in [-.435,-.25]:
        disc((x,.656,belt+.126),.083,.06,black,24,1)
        disc((x,.62,belt+.126),.071,.018,alloy,24,1)
        disc((x,.605,belt+.126),.063,.017,rubber,24,1)
        box((x,.589,belt+.146),(.008,.01,.065),red,(0,.53,0))
    if i in [0,5,6]:
        for k in range(8):
            box((-.42+k*.12,-l+.39,belt+.038),(.049,.43,.032),black)
    if i==3:
        for s in [-1,1]:box((s*.34,l*.59,belt+.032),(.116,l*.57,.021),lime)
    # Sculpted dashboard, cowl, binnacle and driver controls.
    for side in [-1,1]:
        for k in range(12):
            theta=(k-5.5)*.39
            x=(-.435 if side<0 else -.25)+sin(theta)*.051
            box((x,.584,belt+.126+cos(theta)*.051),(.004,.007,.013),led if k<10 else red,(0,theta,0))
        box((side*w*.78,.19,belt+.067),(.082,.83,.085),leather)
        box((side*.41,-.092,belt+.32),(.32,.13,.21),leather)
        for k in range(6):
            box((side*.45,-.01,belt+.055+k*.034),(.32,.024,.011),black)
        box((side*w*.94,0,.23),(.044,axle*1.36,.037),alloy)
        for j in range(7):
            box((side*(.42+j*.045),-l-.045,.226),(.018,.14,.11),black,(-.24,0,0))
    box((0,.64,belt+.087),(.244,.058,.173),black)
    box((0,.601,belt+.09),(.214,.018,.127),glass)
    for j in range(5):
        box((.002,.589,belt+.054+j*.017),(.085+.065*cos(j),.005,.005),pool)
    for x in [-.071,.072]:
        disc((x,.567,belt+.008),.023,.056,alloy,16,1)
    for x in [-.635,.217,.51]:
        box((x,.687,belt+.071),(.128,.087,.084),black)
        for j in range(4):box((x,.64,belt+.041+j*.017),(.105,.013,.006),alloy)
    if i!=9:
        box((0,.54,h-.102),(.235,.046,.065),black)
        box((0,.515,h-.102),(.212,.012,.047),glass)
        box((0,.54,h-.052),(.031,.03,.091),black)
    for side in [-1,1]:
        # Raised shoulder and rear valance details
        for y in [-axle,axle]:
            for k in range(16):
                t=(k+.5)*pi/16
                box((side*(w-.012),y+cos(t)*(r+.04),r+sin(t)*(r+.04)),(.041,.034,(r+.04)*.209),black,(t,0,0))
    box((0,-l-.041,belt-.12),(.208,.048,.042),alloy)
    for k in range(5):
        box((-.22+k*.11,-l-.048,.19),(.031,.17,.125),rubber,(-.26,0,0))
    # Hood skin and the two retaining rails underneath.
    box((0,l*.655,belt+.031),(.99*w,.49*l,.025),black)
    body_data=(V,F,M);V,F,M=[],[],[]
    loft([[(x*w,y,belt+z+lift) for x,z in [(-.56,.033),(-.52,.061),(0,.074),(.52,.061),(.56,.033)]] for y,lift in [(l*.43,0),(l*.67,0),(l*.81,-.008),(l*.935,-.077)]],paint)
    finish("Hood_%02d"%i,(0,l*.68,belt+.046))
    V,F,M=body_data
    finish('Body%02d'%i)
    export('car%02d'%i)
for idx,kind in enumerate(['pine','oak','cactus','villa','fuel','gate','mill','cliff','tower','arch','palm','post','beacon','ramp']):
    start(kind,((idx%5-2)*20,25+idx//5*22,0))
    if kind in ['pine','oak','palm']:
        disc((0,0,2.6),.24,5.2,bark,8,2)
        if kind=='pine':
            for j in range(4):crown((0,0,1.3+j*1.45),2.14-.37*j,3.38,pine if j<3 else leaf)
        if kind=='oak':
            for j in range(7):crown((1.51*cos(j),1.5*sin(j),3+(j%3)*.7),2.2,3.45,leaf if j%3 else pine)
        if kind=='palm':
            for j in range(13):
                t=j*2.4
                length=2.35+.79*cos(j*3.5)
                rings=[]
                for k in range(6):
                    u=k*.2
                    z=5.15+u*(3.1+sin(j)*1.8)-3.24*u*u
                    w=.015+.43*(sin(pi*u)**.6)
                    rings.append([(cos(t)*u*length-sin(t)*w*x,sin(t)*u*length+cos(t)*w*x,z+dz) for x,dz in [(-1,-.1),(0,.045),(1,-.1),(0,-.035)]])
                loft(rings,leaf if j%3 else pine)
            for k in range(4):crown((.23*cos(k*1.6),.23*sin(k*1.6),4.88),.218,.4,bark,6)
    if kind=='cactus':
        for x,z,h in [(0,2,4),(.74,2.6,1.42),(-.74,1.74,1.24)]:
            disc((x,0,z),.25,h,pine,9,2)
            crown((x,0,z+h/2),.25,.33,leaf)
            if x:box((x/2,0,z-h/2),(.99,.36,.37),pine)
    if kind=='villa':
        box((0,0,2.37),(11,7,5.1),lime)
        for s in [-1,1]:
            box((0,s*1.9,5.65),(12,4.25,.34),tile,(-s*.4,0,0))
            for x in [-4,-2,2,4]:
                for z in [1.43,3.65]:
                    box((x,s*3.51,z),(1.12,.14,1.36),glass)
                    box((x,s*3.6,z-.69),(1.4,.3,.12),tile)
                    for k in [-1,1]:box((x+k*.72,s*3.57,z),(.31,.15,1.34),pool)
            box((0,s*3.55,1.3),(1.43,.2,2.6),bark)
        box((3.68,1,6.2),(.85,.77,2.7),lime)
    if kind=='fuel':
        box((0,0,5.3),(18,9,.79),tile)
        box((0,0,5.4),(18.1,9.1,.19),led)
        for x in [-6,0,6]:
            box((x,0,2.51),(.62,.75,5.12),pool)
            for s in [-1,1]:
                box((x,1.5*s,1),(1.18,.78,2),lime)
                box((x,1.5*s,1.42),(1.22,.82,.55),black)
    if kind in ['gate','arch']:
        for s in [-1,1]:
            box((s*6.38,0,3.15),(.85,.91,6.9),pool if kind=='gate' else rock)
            if kind=='gate':
                for j in range(4):box((s*6.38,0,1+j*.91),(.92,.96,.21),led)
        box((0,0,6.67),(13.62,1,1.02),tile if kind=='gate' else rock)
        if kind=='gate':
            for k in range(21):box(((k-10)*.57,0,6.67),(.3,1.05,.82),lime,(0,.36,0))
    if kind=='mill':
        disc((0,0,14),.7,30,lime,10,2)
        disc((0,0,29),1.34,3,tile,12,1)
        for j in range(3):
            t=j*tau/3
            box((7*sin(t),-1.6,29+7*cos(t)),(1.1,.27,14),lime,(0,t,0))
    if kind=='cliff':crown((0,0,-3),6,10,rock,7)
    if kind=='tower':
        for j in range(6):disc((0,0,1.75+j*3.5),3-.15*j,3.5,tile if j%2 else lime,16,2)
        disc((0,0,21.15),3.25,.5,black,16,2)
        disc((0,0,22.6),1.83,2.5,led,16,2)
        crown((0,0,23.8),2.55,2,tile)
    if kind in ['post','beacon']:
        box((0,0,.51),(.17,.18,1.16),lime)
        box((0,0,.88),(.19,.2,.31),black)
        box((0,0,.88),(.12,.21,.13),orange)
        if kind=='beacon':
            box((0,0,2),(.13,.12,4),alloy)
            disc((0,0,3.74),.74,.13,tile,8,1)
            disc((0,0,3.74),.59,.16,lime,8,1)
    if kind=='ramp':
        box((0,0,1),(6,10.3,.24),tile,(.21,0,0))
        for s in [-1,1]:box((s*2.72,0,1.12),(.21,10.3,.06),led,(.21,0,0))
    if kind=='villa':
        for side in [-1,1]:
            for x in [-4,-2,2,4]:
                box((x,side*3.99,2.89),(1.88,1.1,.12),lime)
                for k in range(7):box((x-.86+k*.286,side*4.44,3.24),(.033,.055,.72),black)
                box((x,side*4.44,3.58),(1.87,.065,.065),black)
            box((0,side*4,2.77),(2.26,1.14,.2),tile)
    finish(kind)
    export(kind)
# Transit
start("agave",(27,32,0))
for k in range(19):
    t=k*2.4
    length=.32+.46*(k/19)
    loft([[(u*length*cos(t)-d*sin(t),u*length*sin(t)+d*cos(t),u*(1.1-length)+h) for d,h in [(-w,0),(0,.055),(w,0),(0,-.022)]] for u,w in [(0,.045),(.52,.11),(1,.003)]],pine if k%2 else leaf)
finish("agave")
export("agave")
for i,kind in enumerate(['shuttle','van','lorry']):
    start(kind,(-9+9*i,89,0))
    body=[pool,lime,tile][i]
    length=[4.5,2.68,3.85][i]
    width=[1.19,1.,1.16][i]
    box((0,0,.61),(width*1.84,length*2,.59),black)
    box((0,0,1.24),(width*2,length*2,1.08),body)
    front=length-1.12
    if i==0:
        box((0,0,2.12),(2.34,8.96,1.04),glass)
        for k in range(8):box((0,-4.32+k*1.22,2.17),(2.38,.082,1.1),body)
        box((0,0,2.75),(2.38,9,.26),lime)
        box((0,0,2.96),(1.58,3,.19),alloy)
    else:
        box((0,front,2.03),(width*1.93,2.17,.97),glass)
        box((0,front,2.57),(width*1.99,2.21,.15),body)
        box((0,-1.08,2.02 if i==1 else 2.34),(width*2,2*length-2.18,1.36 if i==1 else 2.39),lime)
        for j in range(6):box((0,-length+.35+j*(2*length-2.8)/5,2.13),(width*2+.05,.043,1.04),alloy)
        box((0,-length-.03,1.94),(.048,.09,1.57),black)
    for s in [-1,1]:
        box((s*.74*width,length+.04,.91),(.36,.11,.18),led)
        box((s*.77*width,-length-.04,.98),(.29,.09,.34),red)
        box((s*(width+.1),front+.49,1.96),(.21,.16,.36),black)
        for y in [-length+.99,length-.97]:
            disc((s*(width-.08),y,.474),.474,.31,rubber,16)
            disc((s*(width+.09),y,.474),.31,.069,alloy,14)
            disc((s*(width+.14),y,.474),.12,.058,black,12)
    box((0,length+.041,1.18),(1.04,.14,.36),black)
    for z in [1.06,1.17,1.28]:box((0,length+.13,z),(.94,.035,.035),alloy)
    finish(kind)
    export(kind)
assert 'FINISHED' in bpy.ops.wm.save_as_mainfile(filepath=str(master))
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.cycles.use_denoising=False
scene.render.resolution_x=1200
scene.render.resolution_y=720
scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new('Proof')
scene.world.color=(.55,.66,.84)
bpy.ops.object.light_add(type='SUN',rotation=(.4,-.62,-.52))
bpy.context.object.data.energy=3.1
bpy.ops.object.camera_add(location=(6,-24,21))
cam=bpy.context.object
cam.rotation_euler=(Vector((0,3.5,.7))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=22
scene.camera=cam
scene.render.filepath=str(root/'work/fleet.png')
bpy.ops.render.render(write_still=True)
cam.location=(11,111,13)
cam.rotation_euler=(Vector((0,89,1))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=25
scene.render.filepath=str(root/'work/transit.png')
bpy.ops.render.render(write_still=True)
