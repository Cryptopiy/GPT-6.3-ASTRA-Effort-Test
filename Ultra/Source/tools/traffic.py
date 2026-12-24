"""Ridgeway road fleet. Sent through MCP with ROOT set to the verified project."""
import bpy
from math import pi, sin, cos

# Rebuild only this kit. All source meshes are built in metres.
fleet = bpy.data.collections.get("Traffic")
if fleet:
    for obj in list(fleet.objects):
        geo = obj.data
        bpy.data.objects.remove(obj, do_unlink=True)
        if geo and geo.users == 0:
            bpy.data.meshes.remove(geo)
else:
    fleet = bpy.data.collections.new("Traffic")
    bpy.context.scene.collection.children.link(fleet)

def mat(name, color, metal=0, rough=.45):
    label = 'Fleet_' + name
    m = bpy.data.materials.get(label) or bpy.data.materials.new(label)
    m.use_nodes = True
    m.diffuse_color = (*color, 1)
    m.metallic = metal
    m.roughness = rough
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs['Base Color'].default_value = m.diffuse_color
    bs.inputs['Metallic'].default_value = metal
    bs.inputs['Roughness'].default_value = rough
    return m

trim = mat('Trim', (.016,.024,.033), .07, .6)
silver = mat('Chrome', (.52,.57,.61), .75, .23)
window = mat('Glass', (.034,.082,.135), .5, .12)
light = mat('Head', (.95,.95,.86), .15, .19)
tail = mat('Taillight', (.64,.01,.006), .13,.22)
white = mat('Ivory', (.82,.81,.68), .05)
amber = mat('Amber', (1,.32,.01), .1,.23)
rubber = mat('Tread', (.011,.014,.017), .0,.86)
deck = mat('Timber', (.37,.15,.048))
hues = [(.12,.54,.55),(.8,.78,.71),(.92,.18,.036),(.04,.28,.43),(.16,.34,.042),(.52,.057,.05)]
names = ['Nix','Courier','Hauler','Coaster','Till','Boar']

def begin():
    global verts, faces, colors
    verts, faces, colors = [], [], []

def end(name, pos=(0,0,0)):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    slots = {}
    layer = mesh.uv_layers.new(name="UVMap")
    for f, c in zip(mesh.polygons, colors):
        if c not in slots:
            slots[c] = len(slots)
            mesh.materials.append(c)
        f.material_index = slots[c]
        plane = max(range(3), key=lambda axis: abs(f.normal[axis]))
        for l in f.loop_indices:
            v = mesh.vertices[mesh.loops[l].vertex_index].co
            layer.data[l].uv = (.5 + v[(plane+1)%3] / 11, .5 + v[(plane+2)%3] / 11)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = pos
    fleet.objects.link(obj)
    built.append(obj)
    return obj

def loft(sections, c):
    # Sections ordered CCW looking toward the first section.
    n = len(sections[0])
    for i, sec in enumerate(sections):
        b = len(verts)
        verts.extend(sec)
        if i == 0:
            faces.append(tuple(reversed(range(b,b+n))))
            colors.append(c)
        else:
            for u in range(n):
                v = (u+1)%n
                faces.append((b-n+u,b-n+v,b+v,b+u))
                colors.append(c)
    faces.append(tuple(range(b,b+n)))
    colors.append(c)

def block(x, y, z, w, d, h, c, bevel=0, taper=1, rake=0, cut=None):
    bevel = min(bevel, min(w,d,h)*.44)
    rings = []
    layers = [(0,0),(1,0)] if not bevel else [(0,bevel),(bevel/h,0),(1-bevel/h,0),(1,bevel)]
    for t, shrink in layers:
        X = w/2*(1+t*(taper-1))-shrink
        Y = d/2-shrink
        ed = min(cut if cut is not None else bevel*.95, min(X,Y)*.88)
        pts = [(X,-Y),(X,Y),(-X,Y),(-X,-Y)] if ed<=0 else [(X-ed,-Y),(X,-Y+ed),(X,Y-ed),(X-ed,Y),(-X+ed,Y),(-X,Y-ed),(-X,-Y+ed),(-X+ed,-Y)]
        rings.append([(x+u,y+v+rake*t,z+h*(t-.5)) for u,v in pts])
    loft(rings,c)

def drum(x,y,z, width,r,c, sides=16,rounded=0):
    profile = [(-width/2,r),(width/2,r)]
    if rounded:
        profile = [(-width/2,r-rounded),(-width/2+rounded,r),(width/2-rounded,r),(width/2,r-rounded)]
    loft([[(x+t,y+radius*cos(i*2*pi/sides),z+radius*sin(i*2*pi/sides)) for i in range(sides)] for t,radius in profile],c)

def wheel(x,y,r,s,idx):
    begin()
    w = min(.39,r*.64)
    drum(0,0,0,w,r,rubber,20,.033)
    drum(s*w*.48,0,0,.065,r*.64,silver,16,.021)
    drum(s*w*.53,0,0,.051,r*.51,trim,16)
    drum(s*w*.57,0,0,.059,r*.235,silver,12,.016)
    for i in range(6):
        a = 2*pi*i/6
        drum(s*w*.55, r*.355*cos(a),r*.355*sin(a),.035,r*.102,silver,6)
    if tid==4:
        drum(s*w*.58,0,0,.069,r*.27,amber,12,.021)
        for i in range(18):
            a = 2*pi*i/18
            loft([[(t, rad*cos(az),rad*sin(az)) for rad,az in [(r*.93,a-.078),(r*1.025,a-.078),(r*1.025,a+.078),(r*.93,a+.078)]] for t in (-w*.45,w*.45)],rubber)
    end(prefix+'Wheel_'+str(idx)+('L' if s<0 else 'R'), (s*x,y,r))

def sleeper(y,z,w,d,h,rf,rr):
    # Tapered glazed cabin, windscreen headers, upright pillars and canted columns.
    w1 = w*.89
    z1 = z+h
    cabin = []
    for level, half, back, front, bevel in [(z,w/2,y-d*.5,y+d*.5,.087),
            (z1,w1/2,y-d*.5+rr,y+d*.5-rf,.056)]:
        cabin.append([(half-bevel,back,level),(half,back+bevel,level),(half,front-bevel,level),(half-bevel,front,level),
                      (-half+bevel,front,level),(-half,front-bevel,level),(-half,back+bevel,level),(-half+bevel,back,level)])
    loft(cabin, window)
    block(0,y+(rr-rf)/2,z1+.046,w1+.06,d-rr-rf+.13,.12,paint,.05, cut=.166)
    for s in (-1,1):
        for end,offset in [(-1,rr),(1,-rf)]:
            width = .18 if end<0 else .091
            loft([[(s*(half-.031)+du, y+end*(d/2-width*.53)+step+dv, level) for du,dv in [(-.072,-width*.5),(.072,-width*.5),(.072,width*.5),(-.072,width*.5)]]
                  for half,step,level in [(w*.5,0,z),(w1*.5,offset,z1+.04)]],paint)
        if d > 2.0:
            block(s*w*.47,y+(rr-rf)*.22,z+h*.5,.14,.12,h,trim,.02)

def common_parts(w,d,z,mir):
    for s in (-1,1):
        # Headlamps, short corner reflectors, mirrors, tail lamps.
        block(s*w*.352,d*.5+.008,z-.12,w*.21,.058,.126,light,.015)
        block(s*w*.415,-d*.5-.017,z-.18,w*.125,.072,.26,tail,.024)
        block(s*w*.412,-d*.5-.051,z-.158,w*.096,.011,.045,amber)
        block(s*w*.53,mir,z+.135,.195,.145,.116,trim,.033)
        block(s*w*.561,mir,z+.19,.226,.175,.15,paint,.05)
        block(s*w*.561,mir-.085,z+.19,.181,.018,.09,silver,.007)
    for side in [1,-1]:
        block(0,side*(d*.50+.003),z-.457,w*.988,.143,.16,trim,.045)
        block(0,side*(d*.50+.08),z-.437,.423,.021,.136,white,.008)
    block(0,d*.5+.021,z-.226,w*.51,.048,.22,trim,.013)
    for i in range(3):
        block(0,d*.5+.046,z-.152-.061*i,w*.464,.012,.018,silver)

def sides(w,ys,z):
    for s in (-1,1):
        for y in ys:
            block(s*(w*.5+.004),y,z-.138,.033,.198,.054,silver,.009)
            block(s*w*.5,y-.18,z-.291,.012,.015,.511,trim)

def city():
    block(0,0,.51,1.55,3.58,.59,trim,.096)
    block(0,0,.652,1.77,3.85,.685,paint,.109,cut=.188)
    sleeper(-.231,.99,1.703,2.73,.563,.684,.28)
    block(0,-1.44,1.57,1.493,.238,.076,paint,.032)
    block(0,.02,.98,1.723,3.14,.064,trim,.027)
    sides(1.77,[-1.13,-.12],.965)
    common_parts(1.77,3.85,.968,.866)
    block(0,-1.935,.902,.535,.079,.051,silver,.019)

def courier():
    block(0,0,.605,2.005,4.98,.751,paint,.132)
    sleeper(1.122,.965,1.979,1.691,.924,.509,0)
    block(0,-.974,1.305,1.999,3.126,1.81,paint,.105)
    for s in (-1,1):
        block(s*1.002,-.942,1.233,.021,2.923,.193,amber)
        block(s*1.001,-.906,1.093,.023,2.991,.035,trim)
        block(s*1.002,-.969,.698,.04,2.971,.098,trim)
        block(s*.493,-2.548,1.632,.77,.073,.688,window,.033)
        block(s*.915,-2.543,1.098,.145,.067,.636,tail,.031)
    block(0,-2.537,1.325,.018,.024,1.477,trim)
    sides(2.005,[.71],.933)
    common_parts(2.005,4.98,.946,1.75)

def freight():
    block(0,0,.615,1.99,7.08,.443,trim,.098)
    block(0,2.61,1.108,2.295,2.02,1.125,paint,.114)
    sleeper(2.604,1.657,2.273,1.964,.875,.277,.097)
    block(0,2.513,2.773,2.095,1.731,.581,paint,.138,.9,-.429)
    block(0,-1.077,2.033,2.444,5.201,2.326,white,.078)
    for s in (-1,1):
        for level in [.956,3.126]:
            block(s*1.224,-1.085,level,.053,5.124,.074,silver)
        block(s*1.228,-1.089,1.503,.039,5.153,.339,paint)
        block(s*1.228,-1.089,1.238,.039,5.151,.072,amber)
        for i in range(3):
            block(s*1.238,-1.464+i*.662,2.237,.039,.255,.704,paint,rake=.342)
        block(s*.418,-3.694,2.062,.064,.053,2.041,silver)
        block(s*.975,-3.687,.758,.344,.076,.159,tail)
        block(s*.941,-.063,.61,.411,1.657,.375,silver,.069)
    block(0,-3.686,2,.034,.036,2.182,trim)
    block(0,-3.56,.45,2.22,.193,.141,trim,.044)
    common_parts(2.281,7.213,1.248,3.368)
    block(0,3.68,1.385,1.332,.07,.211,trim)

def coast():
    block(0,0,.964,2.348,8.247,1.366,paint,.16)
    block(0,0,2.142,2.311,8.211,1.188,window,.095,.962,-.063)
    block(0,-.061,2.817,2.27,8.188,.245,white,.091)
    block(0,-1.613,3.014,1.528,2.168,.232,silver,.086)
    for s in (-1,1):
        for i in range(8):
            block(s*1.123,-4+i*1.138,2.172,.118,.116,1.166,trim,.018)
        block(s*1.178,0,1.361,.027,8.041,.214,white)
        block(s*1.178,0,1.174,.027,8.022,.042,amber)
        block(s*1.176,0,.873,.025,7.97,.016,trim)
    for y in [-1.124,3.241]:
        block(1.184,y,1.468,.041,1.013,2.276,trim)
        for s in [-1,1]:
            block(1.206,y+s*.233,1.62,.017,.396,1.796,window)
    common_parts(2.348,8.247,1.032,3.95)
    block(0,4.076,2.515,1.791,.097,.299,trim,.026)
    for i in range(10):
        block(0,-4.13,.591+i*.073,1.34,.052,.03,trim)

def farm():
    block(0,0,.768,1.136,3.435,.572,trim,.104)
    block(0,.792,1.243,1.205,1.924,.801,paint,.118)
    block(0,.015,1.371,1.29,.427,.535,paint,.033)
    block(0,-.773,1.19,1.5,1.769,.563,paint,.125)
    sleeper(-.707,1.444,1.475,1.601,1.038,.138,.078)
    block(0,1.756,1.228,1.022,.056,.61,trim)
    for s in (-1,1):
        block(s*.982,-1.05,1.54,.587,1.559,.106,paint,.041)
        block(s*.474,1.807,1.412,.236,.095,.171,light,.033)
        block(s*1.043,-1.838,1.501,.192,.082,.095,tail,.024)
        block(s*.655,-.786,2.625,.13,.123,.152,amber,.035)
        block(s*.801,-.009,1.021,.461,.535,.071,silver,.022)
    block(-.436,.293,1.963,.099,.125,1.039,trim,.029)
    block(-.436,.292,2.471,.123,.244,.083,trim,.027)
    block(0,-1.8,.79,.542,.334,.214,silver,.05)

def ranch():
    block(0,0,.557,1.889,5.194,.482,trim,.118)
    block(0,.911,.881,2.079,3.443,.782,paint,.122)
    block(0,-1.649,.864,2.075,1.979,.535,paint,.065)
    block(0,-1.688,1.148,1.829,1.628,.086,deck)
    for s in (-1,1):
        block(s*.975,-1.659,1.221,.161,1.981,.248,paint,.052)
        block(s*.975,-1.659,1.328,.166,1.984,.071,trim,.029)
        block(s*.87,-.736,1.579,.086,.146,.71,silver,.024)
        block(s*.94,-1.018,1.568,.079,.134,.718,silver,.016,rake=.431)
    block(0,-2.558,1.18,1.948,.169,.228,paint,.034)
    block(0,-.733,1.906,1.782,.168,.108,silver,.036)
    sleeper(.29,1.244,2.012,2.016,.714,.5,.052)
    sides(2.079,[-.392],1.203)
    common_parts(2.079,5.245,1.215,.994)

wheels = [[(.817,1.214,.31),(.817,-1.188,.31)],
          [(.933,1.59,.354),(.933,-1.49,.354)],
          [(1.063,2.641,.49),(1.067,-1.348,.49),(1.067,-2.644,.49)],
          [(1.08,2.278,.499),(1.08,-2.55,.499)],
          [(.933,1.25,.473),(1.063,-1.063,.746)],
          [(.948,1.612,.411),(.948,-1.663,.411)]]

for tid, recipe in enumerate([city,courier,freight,coast,farm,ranch]):
    built = []
    prefix = 'Fleet_'+names[tid]+'_'
    paint = mat('Paint_'+names[tid], hues[tid],.27,.265)
    begin()
    recipe()
    # Wheel-arch flares, built as concentric bands over the tires.
    for x,y,r in wheels[tid]:
        if tid==4:
            continue
        for s in (-1,1):
            extent = x+min(.39,r*.64)/2
            for seg in range(12):
                a0, a1 = seg*pi/12, (seg+1)*pi/12
                loft([[(xx,y+rad*cos(a),r+rad*sin(a)) for rad,a in [(r*1.023,a0),(r*1.134,a0),(r*1.134,a1),(r*1.023,a1)]] for xx in sorted((s*(extent-.181),s*(extent+.029)))],trim)
    end(prefix+'Body')
    for idx,(x,y,r) in enumerate(wheels[tid]):
        for s in (-1,1):
            wheel(x,y,r,s,idx)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in built:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = built[0]
    path = ROOT+'/assets/imported/traffic/'+str(tid)+'.glb'
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_yup=True,export_animations=False)
    for obj in built:
        obj.location.x += (tid-3)*5
        obj.location.y -= 20
    print(prefix, len(built), 'objects', path)
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
