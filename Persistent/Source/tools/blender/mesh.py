# Shared model-building vocabulary. Supplied inline to execute_blender_code by studio.py.
import bpy, math, random, mathutils
from math import pi, sin, cos, sqrt, atan2, radians
from mathutils import Vector, Matrix
sc=bpy.context.scene
sc.unit_settings.system='METRIC'
sc.unit_settings.scale_length=1
def collection(name,parent=None):
    if name in bpy.data.collections: return bpy.data.collections[name]
    c=bpy.data.collections.new(name)
    (parent or sc.collection).children.link(c)
    return c
studio_root=collection('LINEFALL')
def color(hexcode):
    v=[int(hexcode[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4 for x in v)+(1,)
def mat(name,h,metal=0.0,rough=.65,glow=0.0,alpha=1):
    m=bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes=True
    c=color(h)[:3]+(alpha,)
    m.diffuse_color=c
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=c
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    p.inputs['Alpha'].default_value=alpha
    if glow:
        p.inputs['Emission Color'].default_value=c
        p.inputs['Emission Strength'].default_value=glow
    if alpha<1: m.surface_render_method='BLENDED'
    m.use_backface_culling=False
    return m
def palette():
    for s in [
        ('Rubber','171922',.02,.79),('Tread','252934',.04,.7),('Graphite','17212c',.52,.34),('Deep','080d15',.09,.62),
        ('Satin','425262',.48,.26),('Forged','c0d1dc',.83,.22),('Rim','c2ced6',.82,.23),('Steel','8495a2',.75,.35),
        ('Caliper','f64d1d',.35,.26),('Glass','254259',.13,.15,0,.61),('Mirrors','99bed2',.85,.13),
        ('LED','e5f8ff',.1,.16,1.3),('Tail','ff1726',.12,.18,.75),('Reverse','cadce0',.42,.23),
        ('Amber','ff9515',.1,.18,.6),('Plate','f8f2d5',.16,.45),('Dash','141b24',.02,.68),
        ('Leather','303846',.07,.56),('Cloth','414c58',.02,.77),('Dial','54edee',0,.3,1.6),
        ('Stripe','f6edce',.25,.25),('Badge','ffcf2b',.45,.24),('GlowBlue','4276ff',.11,.24,.6)
    ]: mat(*s)
def mix(a,b,t):return a+(b-a)*t
def clamp(v,a=0.,b=1.):return min(b,max(a,v))
def interpolate(values,t):
    for a,b in zip(values,values[1:]):
        if t<=b[0]: return mix(a[1],b[1],clamp((t-a[0])/max(.00001,b[0]-a[0])))
    return values[-1][1]
def axes(direction):
    n=Vector(direction).normalized()
    a=n.cross(Vector((0,0,1)) if abs(n.z)<.9 else Vector((0,1,0))).normalized()
    return a,n.cross(a),n
def start(group,ident,loc=(0,0,0)):
    global root,coll,key,parts,offsets
    key=ident
    coll=collection(ident,collection(group,studio_root))
    for old in list(coll.objects):
        me=old.data
        bpy.data.objects.remove(old,do_unlink=True)
        if me and not me.users and isinstance(me,bpy.types.Mesh):bpy.data.meshes.remove(me)
    root=bpy.data.objects.new(ident,None)
    coll.objects.link(root)
    root.empty_display_size=.12
    root.location=loc
    parts={}
    offsets={}
def part(name,pivot=(0,0,0)):
    global current
    current=name
    if name not in parts:
        parts[name]=[[],[],[],[]]
        offsets[name]=Vector(pivot)
def mesh(verts,faces,material,smooth=False):
    dst,polys,mats,sm=parts[current]
    k=len(dst)
    dst.extend(verts)
    polys.extend([tuple(i+k for i in f) for f in faces])
    mats.extend([material]*len(faces))
    sm.extend([smooth]*len(faces))
def quad(a,b,c,d,m): mesh([a,b,c,d],[(0,1,2,3)],m)
def box(o,size,m,rot=None,bevel=0):
    pos=Vector(o); x,y,z=[q*.5 for q in size]
    b=min(bevel,x*.82,y*.82,z*.82)
    matrix=mathutils.Euler(rot).to_matrix() if rot else Matrix.Identity(3)
    if b>0:
        vs=[]
        for h,X,Y in [(-z,x-b,y-b),(-z+b,x,y),(z-b,x,y),(z,x-b,y-b)]:
            f=min(X*.7,Y*.7,b)
            for a,bb in [(-X+f,-Y),(X-f,-Y),(X,-Y+f),(X,Y-f),(X-f,Y),(-X+f,Y),(-X,Y-f),(-X,-Y+f)]:
                vs.append(pos+matrix@Vector((a,bb,h)))
        fs=[tuple(range(7,-1,-1)),tuple(range(24,32))]+[(j+i,j+(i+1)%8,j+8+(i+1)%8,j+8+i) for j in (0,8,16) for i in range(8)]
    else:
        vs=[pos+matrix@Vector(p) for p in [(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]]
        fs=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    mesh(vs,fs,m)
def cyl(a,b,r,m,n=12,r2=None,smooth=False,cap=True):
    a=Vector(a);b=Vector(b)
    u,v,w=axes(b-a)
    if r2 is None:r2=r
    vs=[p+R*(u*cos(2*pi*i/n)+v*sin(2*pi*i/n)) for p,R in [(a,r),(b,r2)] for i in range(n)]
    fs=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    if cap:
        mesh(vs,[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))],m)
    mesh(vs,fs,m,smooth)
def beam(a,b,w,h,m):
    a=Vector(a);b=Vector(b)
    u,v,d=axes(b-a)
    u*=w*.5;v*=h*.5
    verts=[p+u*k+v*j for p in (a,b) for k,j in ((-1,-1),(1,-1),(1,1),(-1,1))]
    mesh(verts,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],m)
def tube(points,r,m,n=7,closed=False):
    for a,b in zip(points,points[1:]+([points[0]] if closed else [])):
        if (Vector(a)-Vector(b)).length>.0001:cyl(a,b,r,m,n,cap=False)
def lathe(o,axis,rings,m,n=24,smooth=True,close=False):
    a,b,ax=axes(axis)
    vs=[Vector(o)+ax*t+rad*(cos(i*2*pi/n)*a+sin(i*2*pi/n)*b) for t,rad in rings for i in range(n)]
    fs=[]
    for k in range(len(rings) if close else len(rings)-1):
        j=k*n;h=(k+1)%len(rings)*n
        for i in range(n):fs.append((j+i,j+(i+1)%n,h+(i+1)%n,h+i))
    mesh(vs,fs,m,smooth)
def ring(o,axis,r,th,m,n=24,t=6):
    lathe(o,axis,[(th*sin(i*2*pi/t),r+th*cos(i*2*pi/t)) for i in range(t)],m,n,True,True)
def ellip(o,sz,m,n=9,layers=5,seed=0,jitter=0,smooth=False):
    rng=random.Random(seed)
    vs=[];fs=[]
    for j in range(layers+1):
        a=pi*(j/layers-.5)
        for i in range(n):
            b=2*pi*(i+.5*(j%2))/n
            f=1+jitter*rng.uniform(-1,1)
            vs.append((o[0]+sz[0]*cos(a)*cos(b)*f,o[1]+sz[1]*cos(a)*sin(b)*f,o[2]+sz[2]*sin(a)*(f if 0<j<layers else 1)))
    for j in range(layers):
        for i in range(n):
            a=j*n+i;b=j*n+(i+1)%n
            if j>0:fs.append((a,b,a+n))
            if j<layers-1:fs.append((a+n,b,b+n))
    mesh(vs,fs,m,smooth)
def grid(lines,material,reverse=False,smooth=True):
    n=len(lines[0])
    vs=[v for row in lines for v in row]
    fs=[]
    for j in range(len(lines)-1):
        for i in range(n-1):
            k=j*n+i
            f=(k,k+1,k+n+1,k+n)
            fs.append(f[::-1] if reverse else f)
    mesh(vs,fs,material,smooth)
def finish():
    count=0
    for name,(verts,faces,mats,smooths) in parts.items():
        if not faces:continue
        id=key+'__'+name
        me=bpy.data.meshes.new(id)
        pivot=offsets[name]
        me.from_pydata([Vector(v)-pivot for v in verts],[],faces)
        mlist=list(dict.fromkeys(mats))
        for m in mlist:me.materials.append(bpy.data.materials[m])
        me.polygons.foreach_set('material_index',[mlist.index(m) for m in mats])
        me.polygons.foreach_set('use_smooth',smooths)
        me.validate()
        me.update()
        uv=me.uv_layers.new(name='UVMap')
        for poly in me.polygons:
            normal=poly.normal
            k=max(range(3),key=lambda i:abs(normal[i]))
            for li in poly.loop_indices:
                v=me.vertices[me.loops[li].vertex_index].co
                uv.data[li].uv=(v[(k+1)%3]*.5+.5,v[(k+2)%3]*.5+.5)
        ob=bpy.data.objects.new(id,me)
        coll.objects.link(ob)
        ob.parent=root
        ob.location=pivot
        count+=sum(len(p.vertices)-2 for p in me.polygons)
    bpy.context.view_layer.update()
    print(key,len(coll.objects)-1,'parts',count,'tris')
def save():
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
def export_one(ident,folder):
    c=bpy.data.collections[ident]
    ob=bpy.data.objects[ident]
    old=ob.location.copy()
    hides={item.name:item.hide_get() for item in c.objects}
    bpy.ops.object.select_all(action='DESELECT')
    try:
        ob.location=(0,0,0)
        for x in c.objects:
            x.hide_set(False)
            x.select_set(True)
        bpy.context.view_layer.objects.active=ob
        bpy.context.view_layer.update()
        target=bpy.path.abspath('//assets/imported/'+folder+'/'+ident+'.glb')
        status=bpy.ops.export_scene.gltf(filepath=target,export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_apply=True,export_extras=False)
        assert 'FINISHED' in status
    finally:
        ob.location=old
        bpy.ops.object.select_all(action='DESELECT')
        for x in c.objects:x.hide_set(hides[x.name])
        bpy.context.view_layer.update()
    print('Exported',target)
