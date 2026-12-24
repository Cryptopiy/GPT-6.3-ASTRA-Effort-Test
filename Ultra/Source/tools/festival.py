import bpy, bmesh, math
from math import sin,cos,pi
import mathutils
D=bpy.data
old=D.collections.get('Festival')
if old:
    for obj in list(old.objects): D.objects.remove(obj,do_unlink=True)
    D.collections.remove(old)
kit=D.collections.new('Festival')
bpy.context.scene.collection.children.link(kit)
def color(label,h,glow=0):
    m=D.materials.get('RW_'+label) or D.materials.new('RW_'+label)
    m.use_nodes=True
    c=tuple((int(h[t:t+2],16)/255)**2.2 for t in (0,2,4))+(1.,)
    m.diffuse_color=c
    n=m.node_tree.nodes.get('Principled BSDF')
    n.inputs['Base Color'].default_value=c
    n.inputs['Roughness'].default_value=.36
    n.inputs['Emission Color'].default_value=c
    n.inputs['Emission Strength'].default_value=glow
    return m
lime=color('Signal','CDFF26',.48)
ink=color('Carbon','14203B')
pearl=color('White','FFF8F0',.2)
red=color('Flare','FF4660',.35)
sea=color('Pool','23C9CE',.25)
steel=color('Rail','627288')
gold=color('Gold','FFAB23',.35)
def finish(obj,c,tag):
    obj.name='RW.'+tag
    for k in list(obj.users_collection): k.objects.unlink(obj)
    kit.objects.link(obj)
    obj.data.materials.append(c)
    group.append(obj)
    return obj
def block(p,d,c,a=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    obj=finish(bpy.context.object,c,'Beam')
    obj.scale=d; obj.rotation_euler[1]=a
def mesh(v,f,c,tag='Panel'):
    m=D.meshes.new(tag)
    m.from_pydata(v,[],f)
    m.update()
    o=D.objects.new(tag,m)
    return finish(o,c,tag)
def save(name,x):
    bpy.ops.object.select_all(action='DESELECT')
    for o in group:o.select_set(True)
    obj=group[0]
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.join()
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    obj.name='RW.'+name
    obj.data.name='RW.'+name
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    uv=bm.loops.layers.uv.verify()
    for f in bm.faces:
        for l in f.loops:
            v=l.vert.co
            l[uv].uv=(v.y if abs(f.normal.x)>.7 else v.x,v.y if abs(f.normal.z)>.7 else v.z)
    bm.to_mesh(obj.data);bm.free()
    bpy.ops.export_scene.gltf(filepath=ROOT+'/assets/imported/props/'+name+'.glb',export_format='GLB',use_selection=True,export_animations=False,export_yup=True)
    obj.location=(x,-50,0)
    group.clear()
group=[]
# Festival truss, 16 m aperture, readable on approach in both directions
for s in [-1,1]:
    for y in [-.48,.48]:
        block((s*8.45,y,3.8),(.19,.19,7.6),steel)
    block((s*8.46,0,3.7),(.82,1.28,7.4),ink)
    block((s*8.46,0,.56),(1.46,1.6,1.12),lime)
    block((s*8.05,0,4.1),(.08,1.3,5.6),pearl)
    for y in [-.68,.68]:
        for i in range(5):
            block((s*8.46,y,1.8+i*.92),(.93,.05,.44),lime,.48*s)
block((0,0,7.35),(18,1.39,1.7),ink)
block((0,0,6.51),(16.5,1.4,.09),lime)
for s in [-1,1]:
    for end in [-1,1]:
        for i in range(8):
            for j in range(4):
                if (i+j)%2==0:block((end*(5.58+i*.421),.71*s,6.73+j*.422),(.42,.06,.423),pearl)
        for i in range(3):block((end*(3.64+i*.46),.735*s,7.4),(.24,.07,1.25),lime,.37)
    bpy.ops.object.text_add(location=(0,.74*s,7.395),rotation=(pi/2,0,pi if s>0 else 0))
    t=bpy.context.object
    t.data.body='RIDGEWAY'
    t.data.align_x='CENTER';t.data.align_y='CENTER'
    t.data.size=1.29;t.data.shear=.27;t.data.extrude=.04
    bpy.ops.object.convert(target='MESH')
    finish(bpy.context.object,pearl,'Wordmark')
save('arch',-45)
# A narrow single race checkpoint pennant, set in pairs in engine
for col,name,x in [(lime,'flag',-33),(red,'flare',-31),(sea,'wave',-29)]:
    block((0,0,.19),(.66,.66,.38),ink)
    block((0,0,2.52),(.09,.09,5.04),steel)
    block((.34,0,2.98),(.65,.08,4.08),col)
    for z in [1.5,1.98,2.46,4.57]:block((.34,0,z),(.67,.095,.18),ink,-.4)
    save(name,x)
for col,name,x in [(red,'canopy',-23),(sea,'pavilion',-14)]:
    for a in (-3,3):
        for b in (-3,3):block((a,b,1.71),(.14,.14,3.42),pearl)
    block((0,0,3.39),(6.65,6.65,.45),col)
    corners=[(-3.32,-3.32,3.6),(3.32,-3.32,3.6),(3.32,3.32,3.6),(-3.32,3.32,3.6)]
    roof=mesh(corners+[(0,0,5.68)],[(i,(i+1)%4,4) for i in range(4)],pearl)
    block((0,-2.1,.63),(5,1,1.26),ink)
    block((0,-2.1,1.27),(5.08,1.08,.12),col)
    save(name,x)
# Balloon with alternating patterned gores
for variant in range(2):
    v=[];f=[]
    n=48
    for h,r in [(3,1.3),(4,1.55),(9,5.6),(12,6.85),(15,7.3),(18,6.6),(20,5.25),(21.8,2.6),(22,.012)]:
        v += [(r*cos(t*2*pi/n),r*sin(t*2*pi/n),h) for t in range(n)]
    for j in range(8):
        for t in range(n):
            a=j*n+t;b=j*n+(t+1)%n
            f.append((a,b,b+n,a+n))
    ball=mesh(v,f,ink,'Gore')
    for c in (pearl,red if not variant else sea,gold if not variant else lime):ball.data.materials.append(c)
    for p in ball.data.polygons:
        j,t=divmod(p.index,n)
        p.material_index=(1 if j in (2,6) else 2+(t//4)%2) if (t//3)%4 else 0
        p.use_smooth=True
    block((0,0,.7),(2,2,1.4),ink)
    block((0,0,1.5),(2.2,2.2,.2),gold)
    for a in (-.85,.85):
        for b in (-.85,.85):block((a,b,2.3),(.07,.07,1.75),steel)
    save('orb'+str(variant),variant*17)
block((0,0,1.12),(2.4,.22,2.24),ink)
for s in (-1,1):
    block((0,0,1.12+s*1.07),(2.42,.27,.1),gold)
    block((1.15*s,0,1.12),(.1,.27,2.13),gold)
    for i in range(3):block((i*.5-.5,0,1.08),(.28,.29,1.32),gold,.34)
save('prize',28)
# Flight ramp. Road width 8, length 12, high end +Y, rise 3.
mesh([(-4,-6,0),(4,-6,0),(4,6,3),(-4,6,3),(-4,6,0),(4,6,0)],[(0,1,2,3),(0,3,4),(2,1,5),(4,3,2,5),(1,0,4,5)],ink)
for i in range(6):
    block((0,-5+i*2,.29+.5*i),(7.9,.58,.06),red if i%2 else pearl)
    group[-1].rotation_euler.x=math.atan(.25)
save('ramp',36)
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
print('Festival',len(kit.objects))
