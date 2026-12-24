"""Ridgeway • scenery atlas, metres. Send via tools/connect.py props.py.
Origin = centre of footprint. Front facades face -Y in Blender (+Z in Godot).
Meshes share one vertex-tinted material and an optional warm emissive material.
"""
import bpy
import math
import random
from pathlib import Path
from math import sin, cos, tau, pi, sqrt

PROP_PATH = Path(ROOT) / "assets/imported/props"
PROP_PATH.mkdir(parents=True, exist_ok=True)
props = bpy.data.collections.get("Props")
if not props:
    props = bpy.data.collections.new("Props")
    bpy.context.scene.collection.children.link(props)

def linear(hexcode):
    rgb = bytes.fromhex(hexcode)
    return tuple((v / 255 / 12.92 if v < 11 else ((v / 255 + .055) / 1.055) ** 2.4) for v in rgb) + (1.,)

def surface(name, glow=False):
    material = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    material.use_nodes = True
    material.use_backface_culling = False
    mat_nodes = material.node_tree.nodes
    shader = mat_nodes.get('Principled BSDF')
    pigment = mat_nodes.get('Tint') or mat_nodes.new('ShaderNodeVertexColor')
    pigment.name = 'Tint'
    pigment.layer_name = 'Tint'
    pigment.location = (-320, 180)
    shader.inputs['Base Color'].default_value = (1,1,1,1)
    shader.inputs['Roughness'].default_value = .78
    material.node_tree.links.new(pigment.outputs['Color'],shader.inputs['Base Color'])
    if glow:
        shader.inputs['Emission Color'].default_value = linear('ffcc73')
        shader.inputs['Emission Strength'].default_value = 1.6
    return material

stone = surface('Rwg_Stone')
glow = surface('Rwg_Light',True)
bulb = 'fff1b6'
ivory, cream, stucco, sand = 'fff2cb','efdfb7','e2c391','c9a87d'
red, orange, brick, tile, shadow = 'd93e36','fa893b','8c3928','cf6037','683426'
charcoal, slate, silver, zinc = '27353e','415664','b4c4c4','768b92'
azure, teal, deep, glass = '2ca0b0','138484','19536b','2a6578'
bark, wood, timber, gold = '694733','976240','b88653','ffd348'

def add(a,b): return tuple(x+y for x,y in zip(a,b))
def sub(a,b): return tuple(x-y for x,y in zip(a,b))
def scale(v,k): return tuple(a*k for a in v)
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(v): return scale(v, 1/sqrt(sum(x*x for x in v)))
def offset(p,a,r,z=0): return (p[0]+r*cos(a),p[1]+r*sin(a),p[2]+z)

def face(c, *coords):
    idx = []
    for pos in coords:
        p = tuple(round(x,5) for x in pos)
        if p not in index:
            index[p] = len(verts)
            verts.append(p)
        i = index[p]
        if i not in idx:
            idx.append(i)
    # Shared end caps and adjacent prism walls must not duplicate polygons.
    key=tuple(sorted(idx))
    if len(idx)>2 and key not in seen_faces:
        seen_faces.add(key)
        faces.append(idx)
        colors.append(c)

def prism(c,lo,hi):
    # Profiles are counterclockwise when seen from the high end.
    face(c,*lo[::-1])
    face(c,*hi)
    for i in range(len(lo)):
        face(c,lo[i-1],lo[i],hi[i],hi[i-1])

def panel(c,poly,y,d):
    # Plate lying in the X-Z plane, with any convex CCW cross-section.
    prism(c,[(x,y+d/2,z) for x,z in poly],[(x,y-d/2,z) for x,z in poly])

def box(c,x,y,z,w,d,h):
    corners = [(x+u*w/2,y+v*d/2) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]
    prism(c, [(u,v,z-h/2) for u,v in corners],[(u,v,z+h/2) for u,v in corners])

def rod(c,a,b,r,r2=None,n=7):
    if r2 is None:
        r2=r
    direction=unit(sub(b,a))
    u=unit(cross((0,1,0) if abs(direction[1])<.9 else (1,0,0),direction))
    v=cross(direction,u)
    ring=[add(scale(u,cos(i*tau/n)),scale(v,sin(i*tau/n))) for i in range(n)]
    prism(c,[add(a,scale(vec,r)) for vec in ring],[add(b,scale(vec,r2)) for vec in ring])

def cyl(c,x,y,z0,z1,r,r2=None,n=12): rod(c,(x,y,z0),(x,y,z1),r,r2,n)

def beam(c,a,b,w,d=None):
    # Rectangular baton. Depth axis follows Y for facade trim and braces.
    if d is None:
        d=w
    axis=unit(sub(b,a))
    u=scale(unit(cross((0,1,0) if abs(axis[1])<.9 else (1,0,0),axis)),w*.5)
    v=scale(unit(cross(axis,u)),d*.5)
    ring=[add(scale(u,x),scale(v,y)) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]
    prism(c,[add(a,p) for p in ring],[add(b,p) for p in ring])

def canopy(p,sx,sy,sz,palette,n=6):
    # The layer colours suggest inter-reflection and sunlit shoots.
    bands=[]
    a=rng.uniform(0,pi)
    for f,r in ((-.47,.78),(.29,1.),(.81,.65)):
        a+=.34
        layer=[]
        for i in range(n):
            t=a+i*tau/n
            q=r*rng.uniform(.79,1.12)
            layer.append(add(p,(q*sx*cos(t),q*sy*sin(t),sz*(f+rng.uniform(-.13,.13)))))
        bands.append(layer)
    base=add(p,(0,0,-sz))
    cap=add(p,(sx*.09,sy*-.08,sz))
    for i in range(n):
        face(palette[0],base,bands[0][i],bands[0][i-1])
        for j in range(2):
            lo,hi=bands[j:j+2]
            face(palette[j+rng.choice((0,1,1))],lo[i-1],lo[i],hi[i],hi[i-1])
        face(rng.choice(palette[2:]),bands[-1][i-1],bands[-1][i],cap)

def pine():
    rod(bark,(0,0,-.18),(.14,0,8),.26,.06,6)
    for j,(h,r,t) in enumerate(((2.1,2.13,6.45),(3.7,1.87,7.65),(5.25,1.48,8.93),(7.2,.94,10.1))):
        p=(.03*j,-.04*j,h)
        base=[]
        sides=[]
        for i in range(10):
            a=(i+j*.55)*tau/10
            base.append(offset(p,a,r*rng.uniform(.74,1.12),(-.27 if i%2 else .28)))
            sides.append(offset(p,a+.11,.54*r,(t-h)*.48+rng.uniform(-.23,.14)))
        for i in range(10):
            face('163e35',add(p,(0,0,.5)),base[i],base[i-1])
            face(rng.choice(['205444','285b47','286449','367a50']),base[i-1],base[i],sides[i],sides[i-1])
            face(rng.choice(['36784c','33714c','4b854e','498452']),sides[i-1],sides[i],(.12,-.1,t))
    for i in range(3):
        rod(bark,(0,0,.8),offset((0,0,0),i*tau/3,.49),.15,.1,4)

def oak():
    rod(bark,(0,0,-.22),(-.24,.18,2.75),.53,.35,7)
    root=(-.22,.16,2.27)
    canopy((-.5,.3,6.64),3.13,3,2.47,('305335','407132','68953c','97b84a'),8)
    for i in range(5):
        a=i*tau/5
        bend=offset(root,a,1.33,rng.uniform(.44,1.32))
        top=offset(root,a+.3,rng.uniform(1.94,2.55),rng.uniform(2.4,3.55))
        rod(wood,root,bend,.3,.19,5)
        rod(wood,bend,top,.2,.11,5)
        canopy(top,2.16,1.98,rng.uniform(1.51,2.18),('285634','457636','68a441','9cbe50'),6)

def palm():
    strand=[(0,0,-.2),(.46,.03,2.74),(.52,.12,5.41),(.17,.07,7.17)]
    for i in range(3):
        rod(wood,strand[i],strand[i+1],.3-i*.04,.26-i*.04,7)
    for j in range(1,12):
        k=(j+1)%4/4
        t=(j+1)//4
        if t==3: break
        p=add(scale(strand[t],1-k),scale(strand[t+1],k))
        rod(timber,p,add(p,(0,0,.08)),.304-t*.04,.30-t*.04,7)
    crown=strand[-1]
    for j in range(12):
        a=j*2.399
        length=(3.4,3.2,2.42)[j%3]
        height=(-1.05,-.35,.89)[j%3]
        center=[crown,offset(crown,a,length*.42,1+height*.53),offset(crown,a+.15,length*.79,.65+height*.85),offset(crown,a+.28,length,height-.47)]
        for side in (-1,1):
            wing=[crown,offset(center[1],a+side*pi/2,.61,-.35),offset(center[2],a+side*pi/2,.46,-.35),center[-1]]
            c=['488433','629843','78a63d'][j%3] if side==1 else ['2a662d','387942','598839'][j%3]
            for i in range(3):
                q=(center[i],center[i+1],wing[i+1],wing[i])
                face(c,*(q if side==1 else q[::-1]))
    for i in range(5):
        rod('955529',offset(crown,i*tau/5,.29,-.49),offset(crown,i*tau/5,.32,-.21),.12,.16,5)

def bush():
    palette=('3a5c2a','4f8034','769a3a','94ba43')
    canopy((-.33,0,.55),.89,.94,.88,palette,6)
    canopy((.57,-.25,.38),.79,.71,.65,palette,5)

def rock():
    canopy((0,0,.48),1.46,1.25,1.14,('625648','826c5d','a69276','bcaa90'),8)
    canopy((.93,.44,.15),.81,.66,.62,('645240','997962','ad896f','b6a287'),5)

def cactus():
    stem='408652'
    cyl(stem,0,0,-.2,3.34,.26,.24,8)
    cyl('6d9d52',0,0,3.34,3.53,.24,.09,8)
    for s,h in ((1,1.23),(-1,1.87)):
        p=(s*.67,-.15,h+.31)
        rod('358260',(0,0,h),p,.2,.18,7)
        h2=h+1.14
        cyl(stem,p[0],p[1],h+.18,h2,.18,.15,7)
        cyl('7bad53',p[0],p[1],h2,h2+.12,.15,.045,7)
        for i in range(2):
            rod('fa6345',add(p,(0,0,.91)),add(p,(.09*i,.08,1.05)),.04,.068,5)
    for j in range(6):
        a=j*tau/6
        rod('7da858',offset((0,0,0),a,.257),offset((0,0,3.32),a,.24),.016,.009,3)

def grass():
    for i in range(8):
        a=i*tau/8
        p=offset((0,0,-.052),a,rng.uniform(.05,.31))
        q=offset(p,a+.36,.2,rng.uniform(.29,.67))
        u=offset(p,a+pi/2,.067)
        v=offset(p,a-pi/2,.067)
        c=rng.choice(['679137','80a33d','a2b84e'])
        face(c,u,v,q)

def flower():
    for i in range(3):
        a=i*tau/3
        p=offset((0,0,-.06),a,.115)
        q=offset(p,a,.11,rng.uniform(.43,.59))
        rod('599132',p,q,.019,.014,3)
        petals=[offset(q,j*tau/8,.138 if j%2 else .072,.05 if j%2 else 0) for j in range(8)]
        for j in range(8):
            face('ffce39' if i!=1 else ivory,q,petals[j-1],petals[j])
        rod('ae501e',q,add(q,(0,0,.032)),.054,.044,5)

def wheat():
    for i in range(5):
        a=i*tau/5
        p=offset((0,0,-.07),a,.21)
        tip=offset(p,a,.12,rng.uniform(.91,1.14))
        q=offset(p,a,.07,tip[2]-.16)
        w=offset(p,a+pi/2,.059)
        face('cd9f43',p,w,q)
        q2=offset(q,a+pi/2,.033)
        face('dbb958',q,w,q2)
        tip2=offset(q,a+pi/2,.13,.025)
        face('a49638',offset(p,a,.031,.384),q2,tip2)
        rod(rng.choice(['f2d469','eebd56','f6dc7c']),q,tip,.066,.02,3)

def gable(w,d,h,rise,wall,roof,trim):
    box(wall,0,0,h/2-.35,w,d,h+.7)
    panel(wall,[(-w/2,h),(w/2,h),(0,h+rise)],0,d)
    for s in (-1,1):
        x=s*(w*.5+.37)
        end=h-rise*.74/w
        beam(roof,(0,0,h+rise),(x,0,end),.28,d+.64)
        for side in (-1,1):
            beam(trim,(0,side*(d/2+.35),h+rise),(x,side*(d/2+.35),end),.31,.1)
        box(trim,x,0,end,.16,d+.78,.24)
    rod(trim,(0,-d*.5-.42,h+rise+.16),(0,d*.5+.42,h+rise+.16),.17,n=8)

def window(x,y,z,light=False):
    s=1 if y>0 else -1
    box(cream,x,y,z,1.47,.18,1.8)
    box(bulb if light else glass,x,y+s*.099,z,1.18,.12,1.52)
    box(ivory,x,y+s*.17,z,.064,.05,1.52)
    box(ivory,x,y+s*.17,z+.22,1.18,.05,.067)
    box(stucco,x,y+s*.14,z-.94,1.7,.38,.12)
    for side in (-1,1):
        box(teal,x+.965*side,y+s*.095,z,.47,.085,1.7)
        box(deep,x+.965*side,y+s*.135,z+.59,.47,.046,.083)
        box(deep,x+.965*side,y+s*.135,z-.59,.47,.046,.083)

def house():
    gable(9.2,8.1,5.85,1.86,'f6cd8f',tile,brick)
    box('b79973',0,0,.12,9.32,8.21,.94)
    box(cream,0,0,3.06,9.37,8.21,.14)
    for s in (-1,1):
        for floor in (1.72,4.49):
            for x in (-3.12,3.12):
                window(x,4.048*s,floor,s<0 and floor>3 and x>0)
            for y in (-2.21,1.86):
                box(cream,s*4.61,y,floor,.15,1.6,1.84)
                box(glass,s*4.69,y,floor,.08,1.33,1.61)
                box(cream,s*4.735,y,floor,.04,.08,1.61)
                box(deep,s*4.69,y,floor-.94,.28,1.86,.11)
        window(0,4.048*s,4.49,light=s>0)
        rod(cream,(0,4*s,6.46),(0,4.2*s,6.46),.51,n=14)
        rod(teal,(0,4.2*s,6.46),(0,4.23*s,6.46),.34,n=14)
        for x in (-3.12,3.12):
            box(tile,x,s*4.34,3.4,1.45,.26,.33)
            for j in range(5):
                x1=x-.51+j*.26
                box('578334',x1,s*4.35,3.62,.25,.24,.28)
                box(red if j%2 else gold,x1,s*4.36,3.79,.21,.22,.14)
    box(ivory,0,-4.08,1.43,1.91,.2,2.65)
    box(deep,0,-4.205,1.43,1.61,.095,2.43)
    for s in (-1,1):
        box(teal,.376*s,-4.268,1.37,.61,.06,2.15)
    box(gold,.21,-4.329,1.33,.28,.07,.055)
    box(sand,0,-4.364,.085,2.13,.66,.17)
    box(brick,0,-4.409,2.84,2.38,.93,.16)
    box(stucco,3.39,1.98,6.85,.8,.91,2.2)
    box(cream,3.39,1.98,7.89,1,1.06,.21)
    box(tile,3.39,1.98,8.05,1.08,1.13,.14)
    for i in range(7):
        x=(i+1)*.59
        for s in (-1,1):
            z=7.71-1.86*x/4.6+.15
            box('e07a46',s*x,0,z,.07,8.73,.056)

def barn():
    gable(11.26,15.3,5.7,2.92,'ae4633',slate,cream)
    box(bark,0,0,.21,11.4,15.42,.8)
    for s in (-1,1):
        for i in range(-7,8):
            box('c15536',5.66*s,i,3.15,.11,.082,5.13)
        for y in (-6,-2,2,6):
            box(cream,5.678*s,y,3.54,.15,1.93,1.36)
            box(deep,5.764*s,y,3.54,.064,1.66,1.1)
            box(ivory,5.813*s,y,3.54,.044,.081,1.1)
        for x in (-5.5,5.5):
            box(cream,x,s*7.62,2.85,.34,.32,5.7)
        box(cream,0,s*7.695,5.58,11.2,.15,.26)
        box(cream,0,s*7.704,2.43,5.26,.25,4.96)
        box(brick,0,s*7.876,2.37,4.93,.13,4.67)
        for l in (-1,1):
            for t in (-1,1):
                beam(cream,(0,7.995*s,2.414+t*2.18),(l*2.42,7.995*s,2.414-t*2.18),.14,.076)
        box(cream,0,s*8.02,2.43,.15,.14,4.83)
        box(ivory,0,7.683*s,6.69,1.78,.16,1.57)
        box(charcoal,0,7.78*s,6.69,1.53,.09,1.31)
        for i in range(-2,3):
            box(wood,0,7.86*s,6.69+i*.233,1.52,.1,.067)
    for j in range(-3,4):
        for s in (-1,1):
            beam(zinc,(0,j*2.2,8.8),(6*s,j*2.2,5.69),.066,.072)

def diner():
    box(sand,0,0,-.08,16,10,.32)
    box('f5d69b',0,1.12,1.83,15.25,7.37,3.6)
    box(teal,0,1.12,.69,15.42,7.47,1.28)
    for z in (.46,.71):
        box(cream,0,1.12,z,15.46,7.51,.07)
    for s in (-1,1):
        for y in (-1.49,.21,1.91,3.61):
            box(silver,s*7.64,y,2.13,.11,1.49,1.87)
            box(glass,s*7.705,y,2.13,.04,1.31,1.68)
        for i in range(4):
            x=s*(1.92+1.57*i)
            box(cream,x,-2.62,2.13,1.51,.15,1.87)
            box(glass,x,-2.713,2.13,1.41,.047,1.69)
            box(azure,x,-2.74,2.65,1.37,.034,.14)
        box(cream,s*.49,-2.62,1.65,.98,.18,3.05)
        box(deep,s*.49,-2.739,1.65,.86,.068,2.84)
        box(gold,s*.16,-2.8,1.52,.042,.056,.58)
        for x in (2.81,5.64):
            cyl(zinc,s*x,-3.86,.12,.91,.063,n=6)
            cyl(ivory,s*x,-3.86,.91,.99,.61)
            for j in (-1,1):
                cyl(charcoal,s*x+j*.86,-3.86,.13,.52,.043,n=5)
                cyl(red,s*x+j*.86,-3.86,.51,.63,.28,n=8)
    box(charcoal,0,.51,3.69,16,8.88,.37)
    box(red,0,.51,3.92,16.08,8.97,.35)
    box(ivory,0,.51,4.13,16.17,9.03,.11)
    box(bulb,0,-3.998,3.927,15.88,.045,.053)
    for i in range(24):
        x=(i-11.5)*.65
        c=red if i%2 else ivory
        # Tilted striped sunshade
        lo=[(x-.324,-4.02,3.01),(x+.324,-4.02,3.01),(x+.324,-2.72,3.46),(x-.324,-2.72,3.46)]
        prism(c,lo,[add(v,(0,0,.086)) for v in lo])
        box(c,x,-4.02,2.96,.648,.08,.24)
    # Glowing cup on a circular teal and lemon enamel marquee.
    for y,r,c in ((-3.79,1.38,teal),(-3.87,1.24,gold),(-3.95,1.18,deep)):
        rod(c,(0,y,4.87),(0,y-.1,4.87),r,n=24)
    rod(ivory,(.55,-4.03,4.77),(.55,-4.09,4.77),.32,n=12)
    rod(deep,(.55,-4.09,4.77),(.55,-4.11,4.77),.19,n=12)
    panel(bulb,[(-.39,4.39),(.39,4.39),(.59,5.03),(-.59,5.03)],-4.16,.09)
    box(ivory,0,-4.15,4.26,1.37,.1,.089)
    for i in (-1,0,1):
        beam(orange,(.22*i,-4.113,5.15),(.22*i+.105,-4.113,5.38),.078)
        beam(orange,(.22*i+.105,-4.113,5.38),(.22*i,-4.113,5.62),.078)

def gas():
    box('b2a890',0,0,-.11,18,12,.38)
    box(cream,0,4.18,1.86,16.98,3.35,3.68)
    box(teal,0,4.18,.62,17.09,3.46,1.16)
    box(deep,0,4.18,3.88,17.25,3.56,.54)
    box(orange,0,4.18,4.16,17.41,3.67,.13)
    for i in range(-4,5):
        h=1.93 if i else 3.14
        z=2.11 if i else 1.67
        box(glass,1.84*i,2.458,z,1.72,.14,h)
        box(azure,1.84*i,2.367,2.54,1.72,.058,.14)
    for x in (-5.91,0,5.91):
        box(silver,x,-1.77,2.61,.44,.48,5.21)
        box(charcoal,x,-1.77,.18,1.48,6.24,.22)
        box('e0ccac',x,-1.77,.27,1.38,6.13,.14)
        box(bulb,x,-1.77,4.94,.21,5.8,.09)
        for y in (-3.51,.16):
            box(teal,x,y,.91,.72,.61,1.3)
            box(ivory,x,y,1.67,.91,.72,.71)
            box(orange,x,y,2.08,.94,.81,.15)
            box(charcoal,x,y-.382,1.74,.58,.07,.32)
            box(gold,x,y-.418,1.74,.36,.044,.069)
            for s in (-1,1):
                for offset_x in (.44,.71):
                    rod(charcoal,(x+s*offset_x,y,.64),(x+s*offset_x,y,1.68),.041,n=5)
                rod(charcoal,(x+s*.44,y,.64),(x+s*.71,y,.64),.042,n=5)
                rod(red,(x+s*.46,y,1.72),(x+s*.71,y,1.68),.065,n=5)
    box('d2c9ab',0,-1.73,5.18,17.8,8.1,.43)
    box(deep,0,-1.73,5.62,17.98,8.24,.61)
    box(orange,0,-1.73,5.39,18.01,8.28,.15)
    box(cream,0,-1.73,5.93,18.01,8.29,.086)
    for x in (-5.91,0,5.91):
        for i in (-1,0,1):
            panel(orange if i==0 else ivory,[(x+i*.535-.42,5.52),(x+i*.535+.04,5.52),(x+i*.535+.39,5.84),(x+i*.535-.071,5.84)],-5.878,.036)

def arch(x,y,z,r,height,depth,width,palette,n=12):
    # Segmental arch with individual voussoirs and an oversized keystone.
    for i in range(n):
        a,b=pi*i/n+.003,pi*(i+1)/n-.003
        lip=width*(1.32 if i==n//2 else 1)
        poly=[(x+(r+dr)*cos(t),z+(height+dr)*sin(t)) for t,dr in ((a,0),(a,lip),(b,lip),(b,0))]
        panel(palette[i%len(palette)],poly,y,depth)

def castle():
    # Half-ruined stronghold, with a craggy curtain wall and arched gate.
    limestone=['cdb18c','c1a383','b29777','c5ac88']
    for x,y,h in ((-10,-10,14.74),(10,-10,16.55),(-10,10,11.49),(10,10,13.49)):
        cyl(limestone[1],x,y,-2.2,2.43,4.22,3.48)
        cyl(limestone[0],x,y,2.4,h-.88,3.49,3.11)
        cyl(limestone[2],x,y,h-1.1,h-.54,3.18,3.54)
        cyl(limestone[1],x,y,h-.54,h,3.54,3.61)
        cyl(bark,x,y,h,h+.06,3.1)
        for i in range(12):
            a=i*tau/12
            if i in (1,5,6) and y>0: continue
            p=offset((x,y,h-.12),a,3.15)
            beam(limestone[i%4],p,add(p,(0,0,1.43)),1.03,.91)
        for j in range(6):
            a=(2*j+.5)*tau/12
            for z in (h*.46,h*.77):
                r=3.45-(z-2.41)*.39/(h-3.28)
                q=offset((x,y,z),a,r*.966)
                rod(charcoal,add(q,(0,0,-.78)),add(q,(0,0,.78)),.16,n=6)
        for j in range(17):
            a=(j%12+.5)*tau/12
            z=rng.uniform(3.23,h-2)
            r=3.45-(z-2.41)*.39/(h-3.28)
            p=offset((x,y,z),a,r*.966)
            t=(-sin(a)*.54,cos(a)*.54,0)
            beam(wood if j%7==0 else limestone[j%4],sub(p,t),add(p,t),.374,.123)
    for s in (-1,1):
        box(limestone[2],s*9.95,0,3.53,2.34,19.4,10.1)
        box(limestone[0],s*9.95,0,8.46,2.46,19.4,.39)
        box(limestone[1],s*6.5,-10,3.66,7,2.82,10.44)
        for i in range(-3,4):
            if s>0 and i<0: continue
            box(limestone[i%4],s*9.95,i*1.92,9.123,2.1,1,1.26)
        for j in range(4):
            if s>0 and j==2: continue
            box(limestone[j],s*(2*j+.81),-10,9.36,1.13,2.72,1.17)
        for j in range(6):
            box(limestone[j%4],s*3.344,-10,.32+j*.76,.82,3.05,.72)
    box(limestone[1],0,-10,8.015,6.1,2.81,1.74)
    arch(0,-10,4.4,2.92,2.82,3.12,.9,limestone,11)
    for i in range(8):
        a,b=i*pi/8,(i+1)*pi/8
        panel(limestone[1],[(3.04*cos(b),4.4+2.79*sin(b)),(3.04*cos(a),4.4+2.79*sin(a)),(3.04*cos(a),7.76),(3.04*cos(b),7.76)],-10,2.71)
    for j in range(-4,5):
        h=2+abs(j)*1.53+rng.uniform(-1,1)
        box(limestone[j%4],j*1.93,10,h/2-.61,1.92,2.1,h+1.22)
    for j in range(13):
        x=rng.uniform(-7.1,7.1)
        canopy((x,10+rng.uniform(-2,1.71),.4),1.3,.92,1.37,limestone,5)

def lighthouse():
    cyl('a28c72',0,0,-.84,1,4.17,3.66,20)
    for i in range(5):
        cyl(ivory if i%2==0 else red,0,0,1+3.72*i,1+3.72*(i+1),3.57-.284*i,3.57-.284*(i+1),20)
    for i in range(1,7):
        z=2.14+i*2.53
        a=-pi/2+i*pi/2
        p=offset((0,0,z),a,3.57-.284*(z-1)/3.72)
        rod(cream,p,offset(p,a,.12),.46,n=12)
        rod(deep,offset(p,a,.12),offset(p,a,.16),.34,n=12)
    box(stucco,0,-3.51,2.17,1.61,.36,2.76)
    box(deep,0,-3.73,2.19,1.31,.1,2.45)
    for i in range(5):
        box('bdb699',0,-3.78-i*.32,.74-i*.16,1.89,.39,1.08)
    cyl(slate,0,0,19.59,20.15,2.16,3.26,20)
    cyl(cream,0,0,20.15,20.59,3.26,n=20)
    cyl(red,0,0,20.59,21.22,1.91,n=16)
    cyl(bulb,0,0,21.22,23.7,1.78,n=16)
    for j in range(16):
        a,b=j*tau/16,(j+1)*tau/16
        p=offset((0,0,20.56),a,3.06)
        rod(slate,p,add(p,(0,0,1.14)),.055,n=4)
        for z in (21.16,21.66):
            rod(slate,offset((0,0,z),a,3.06),offset((0,0,z),b,3.06),.056,n=4)
        if j%2==0:
            x,y,_=offset((0,0,0),a,1.8)
            cyl(slate,x,y,21.19,23.79,.093,n=6)
    cyl(slate,0,0,23.64,23.99,2.28,n=16)
    cyl(red,0,0,23.99,25.49,2.29,.19,16)
    cyl(gold,0,0,25.46,26.26,.16,.036,6)

def turbine():
    cyl('a4a18f',0,0,-.8,.61,3.08,n=12)
    cyl('fbf6e9',0,0,.61,34.9,1.42,.68,10)
    for z in (2.4,4):
        cyl('a1c3bd',0,0,z,z+.35,1.53-z*.021,n=10)
    box('edf2e7',0,.12,35,3.12,5.62,2.7)
    box(azure,0,.05,35.3,3.17,5.68,.46)
    rod('e4e9e1',(0,-2.51,35),(0,-4.72,35),1.46,.45,12)
    for i in range(3):
        a=i*tau/3+pi/2+.13
        def point(r,t):
            return (r*cos(a)-t*sin(a),35+r*sin(a)+t*cos(a))
        for lo,hi,w1,w2,c in ((.52,4,.4,1.43,ivory),(4,17,1.43,.47,'fafaf4'),(17,18.57,.47,.33,orange),(18.57,20.5,.33,.09,'f3f2e9')):
            poly=[point(lo,-.38*w1),point(hi,-.38*w2),point(hi,w2),point(lo,w1)]
            panel(c,poly,-3.51,.24)
    cyl(bulb,0,1.1,36.37,36.72,.15,n=6)

def windmill():
    cyl(sand,0,0,-.9,1.8,3.58,3.16,16)
    cyl(cream,0,0,1.8,12.94,3.16,2.08,16)
    cyl(timber,0,0,12.94,13.3,2.78,n=16)
    cyl(tile,0,0,13.3,16.74,2.86,.22,16)
    cyl(wood,0,0,16.74,17.22,.26,.06,n=7)
    for i in range(8):
        a=i*pi/4
        p=offset((0,0,6.61),a,2.65)
        rod(teal,p,offset(p,a,.15),.44,n=8)
    box(deep,0,-3.234,1.45,1.5,.36,2.88)
    rod(wood,(0,-1.36,10.66),(0,-3.07,10.66),.48,n=10)
    rod(gold,(0,-3.07,10.66),(0,-3.19,10.66),.28,n=10)
    for i in range(4):
        a=i*pi/2+.45
        def position(r,t): return (r*cos(a)-t*sin(a),-2.92,10.66+r*sin(a)+t*cos(a))
        beam(bark,position(0,0),position(8.05,0),.21)
        beam(wood,position(2,1.72),position(7.95,1.72),.13)
        for r in range(2,9):
            beam(bark,position(r,0),position(r,1.72),.12)
        panel(ivory,[(x,z) for x,_,z in [position(2.02,.14),position(7.91,.14),position(7.91,1.74),position(2.02,1.74)]],-2.866,.064)

def boat():
    deck=[(-1.14,-4.78),(1.14,-4.78),(1.72,-2.19),(1.72,1.87),(.94,3.77),(0,5),(-.94,3.77),(-1.72,1.87),(-1.72,-2.19)]
    def hull(z,f): return [(x*f,y*f,z) for x,y in deck]
    for z1,z2,r1,r2,c in ((-.47,.51,.7,.93,deep),(.51,.72,.93,.96,orange),(.72,1.02,.96,1,ivory),(1.02,1.08,1,1.024,bark)):
        prism(c,hull(z1,r1),hull(z2,r2))
    prism(timber,hull(1.081,.958),hull(1.11,.953))
    box(ivory,0,-.69,1.46,2.27,3.45,.71)
    box(deep,0,-.86,2,2.07,2.44,.61)
    box(cream,0,-.86,2.36,2.24,2.6,.16)
    rod(silver,(0,.66,1.1),(0,.66,11.64),.109,.053)
    rod(silver,(0,.66,2.92),(0,-3.74,2.92),.084)
    for y1,y2,z in ((.52,-3.56,10.94),(.79,4.42,9.75)):
        for lo,hi,c in ((0,.09,azure),(.09,.15,gold),(.15,.79,ivory),(.79,1,orange)):
            profile=[(y1,3+lo*(z-3)),(y1+(y2-y1)*(1-lo),3+lo*(z-3)),(y1+(y2-y1)*(1-hi),3+hi*(z-3)),(y1,3+hi*(z-3))]
            if y1>y2: profile.reverse()
            prism(c,[(-.026,y,t) for y,t in profile],[(.026,y,t) for y,t in profile])
    for s in (-1,1):
        for i in range(3):
            rod(slate,(s*1.15,-2+i*1.17,1.45),(s*1.18,-2+i*1.17,1.45),.19,n=10)
            p=(s*1.76,-1.5+i*1.49,.72)
            rod(orange,p,add(p,(0,0,.71)),.15,n=7)

def lamp():
    cyl(slate,0,0,-.2,.52,.22,.17,8)
    cyl(zinc,0,0,.51,6.52,.106,.062,8)
    prev=(0,0,6.5)
    for i in range(1,6):
        p=(0,-.59*(1-cos(i*pi/10)),6.5+.59*sin(i*pi/10))
        rod(zinc,prev,p,.068,n=6)
        prev=p
    rod(zinc,prev,(0,-1.63,7.09),.066,n=6)
    box(slate,0,-1.84,7.07,.52,1.23,.135)
    box(bulb,0,-1.84,6.976,.42,1.07,.094)
    cyl(orange,0,0,.61,.77,.132,n=8)

def pole():
    cyl(wood,0,0,-.26,7.84,.154,.109,7)
    box(bark,0,0,7.43,2.27,.16,.17)
    for s in (-1,1):
        beam(slate,(0,0,6.77),(.82*s,0,7.4),.072)
        for x in (.49,.94):
            cyl(cream,x*s,0,7.47,7.86,.095,.068,6)
            cyl(zinc,x*s,0,7.71,7.76,.12,n=6)
    cyl(zinc,0,0,2.04,2.29,.17,n=7)

def sign():
    cyl(zinc,0,0,-.16,2.6,.072,n=6)
    box(charcoal,0,0,2.19,1.41,.11,1.34)
    box('ffbf31',0,-.064,2.19,1.31,.032,1.24)
    for i in (-1,1):
        beam(charcoal,(.34,-.102,2.19),(-.28,-.102,2.19+.442*i),.203,.046)

def fence():
    for x in (-1.05,1.05):
        box(wood,x,0,.513,.154,.171,1.42)
        box(timber,x,0,1.246,.162,.177,.074)
    for h in (.47,1):
        box(timber,0,-.13,h,4,.11,.16)

def guard():
    for x in (-1,1):
        box(zinc,x,.054,.31,.13,.162,.91)
        box(cream,x,-.059,.725,.11,.12,.29)
        box(orange,x,-.129,.811,.11,.052,.12)
    for i in range(4):
        z=.386+.098*i
        beam(silver if i%2 else zinc,(0,-.122-.072*(i%2),z),(0,-.122-.072*((i+1)%2),z+.098),4,.038)

def post():
    box(cream,0,0,.46,.149,.116,1.25)
    box(charcoal,0,0,.888,.16,.124,.266)
    box(orange,0,-.072,.889,.074,.021,.169)
    box(silver,0,.072,.889,.075,.021,.168)

def portal():
    # Lower straight approach section leaves 16 m x 8 m entirely clear.
    for s in (-1,1):
        box('766e63',9.43*s,0,3.5,2.81,3.04,9.02)
        box('9d9280',9.43*s,0,8.04,2.86,3.21,.5)
        box('595348',9.43*s,0,.718,2.86,3.22,1.98)
        for j in range(7):
            box('b5a487' if j%2 else 'aa977b',8.655*s,0,2.129+j*.865,1.29,3.37,.823)
        box(zinc,8.124*s,-1.77,2.12,.352,.139,3.34)
        for j in range(5):
            box(orange,8.124*s,-1.845,.757+j*.67,.354,.063,.36)
    arch(0,0,8,8,2.34,3.43,1.32,['ab9d84','bdae93','b49e7d'],17)
    for i in range(16):
        a,b=i*pi/16,(i+1)*pi/16
        panel('867c6e',[(8.12*cos(b),8+2.37*sin(b)),(8.12*cos(a),8+2.37*sin(a)),(8.12*cos(a),11.55),(8.12*cos(b),11.55)],0,3.03)
    for s in (-1,1):
        box('897f71',s*9.41,0,9.8,2.89,3.02,3.58)
        box(bulb,s*3.91,-1.755,10.584,1.04,.17,.23)
    box('706656',0,0,11.76,21.93,3.51,.53)
    box('c7b69d',0,0,12.14,22.06,3.72,.26)

def bridgepier():
    box('a99983',0,0,.32,13.68,4.41,1.38)
    box('b6ab93',0,0,9.29,16,3.62,1.42)
    for s in (-1,1):
        x=s*4.66
        box('aeaa95',x,0,4.49,2.23,2.79,8.05)
        for t in (-1,1):
            beam('c8bca1',(x,0,5.4),(x+t*2.2,0,8.84),1.716,2.752)
            box('867f71',x,1.414*t,4.42,.86,.159,6.82)
        box('736c60',x,0,9.82,3.38,3.64,.34)

def emit(recipe,ordinal):
    global verts,index,faces,colors,rng,seen_faces
    seen_faces=set()
    name=recipe.__name__
    label="Ridge_"+name
    existing=props.objects.get(label)
    if existing:
        oldmesh=existing.data
        bpy.data.objects.remove(existing,do_unlink=True)
        if not oldmesh.users:
            bpy.data.meshes.remove(oldmesh)
    verts,index,faces,colors=[],{},[],[]
    rng=random.Random(4715+ordinal)
    recipe()
    mesh=bpy.data.meshes.new(label)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(stone)
    if bulb in colors: mesh.materials.append(glow)
    mesh.update()
    mesh.uv_layers.new(name="UVMap")
    tint=mesh.color_attributes.new(name="Tint",type="FLOAT_COLOR",domain="CORNER")
    layer=mesh.uv_layers['UVMap']
    palette={c:linear(c) for c in set(colors)}
    for poly,c in zip(mesh.polygons,colors):
        poly.material_index=int(c==bulb)
        axis=max(range(3),key=lambda a:abs(poly.normal[a]))
        for l in poly.loop_indices:
            p=mesh.vertices[mesh.loops[l].vertex_index].co
            layer.data[l].uv=(p[(axis+1)%3]*.125+.5,p[(axis+2)%3]*.125+.5)
            tint.data[l].color=palette[c]
    obj=bpy.data.objects.new(label,mesh)
    props.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.context.view_layer.update()
    target=str(PROP_PATH/(name+'.glb'))
    status=bpy.ops.export_scene.gltf(filepath=target,export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
    assert 'FINISHED' in status, (name,status)
    print(name, len(mesh.polygons), 'faces', tuple(round(v,2) for v in obj.dimensions))
    # Only arrange the editable atlas after exporting the zero-based geometry.
    obj.location=((ordinal%6-2.5)*36,38+ordinal//6*41,0)
    obj.select_set(False)

recipes=(pine,oak,palm,bush,rock,cactus,grass,flower,wheat,house,barn,diner,gas,castle,lighthouse,turbine,boat,lamp,pole,sign,fence,guard,post,portal,bridgepier,windmill)
for ordinal in globals().get('IDS',range(len(recipes))):
    emit(recipes[ordinal],ordinal)
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
