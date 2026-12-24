collection('Riviera')
def stone(p,r,h,n=7):
 s=random.random()
 link([[(p[0]+r[0]*f*cos(i*tau/n+s),p[1]+r[1]*f*sin(i*tau/n+s),p[2]+r[2]*(k+random.uniform(-.12,.12))) for i in range(n)] for k,f in [(-.95,.51),(-.18,1),(.52,.82),(1,.35)]],colour(h))
wood=colour('674535');tile=colour('c35132');cream=colour('ffebbf');pine=colour('245e50');teal=colour('087a7a')
for variant in range(3):
 tube((0,0,-.56),(0,0,4),.24,wood,7,.12)
 if variant==0:
  for j,c in enumerate(['285547','337156','428251','59974f']):tube((0,0,1.4+j*1.39),(0,0,5.8+j*1.32),2.16-j*.324,colour(c),8,.023)
 if variant==1:
  for j in range(6):
   a=j*tau/5;d=1.65 if j<5 else 0
   stone((d*cos(a),d*sin(a),4.25+(j%3)*.46+int(j==5)*1.42),(2.38,2.1,2.12),['658f41','478048','85a83c','699d3c','599344','9eb438'][j])
 if variant==2:stone((0,0,4.74),(1,1,4.7),'285e43')
 obj(['Fir','Oak','Slim'][variant])
tube((0,0,-.6),(.64,0,5.78),.235,wood,10,.16)
tube((.64,0,5.68),(.56,0,7.48),.178,wood,10,.14)
for j in range(14):
 a=j*2.4;f=Vector((cos(a),sin(a),0));u=Vector((-sin(a),cos(a),0));o=Vector((.56,0,7.4));h=j%4
 for k in range(6):
  def leaf(l,side):
   t=l/6;return o+f*(3.92-.29*h)*t+u*side*(.42*sin(pi*t)+.03)+Vector((0,0,t*(3+h*.44)-t*t*4.9-.17*abs(side)))
  for s in (-1,1):
   poly([leaf(k,0),leaf(k+1,0),leaf(k+1,s),leaf(k,s)],[(0,1,2,3)],colour(['35734a','438b46','77a839','96b62f'][h]))
obj('Palm')
for j,h in enumerate(['9a7d66','ce7245','6f7359']):
 stone((0,0,.45),(2.52,1.92,1.7),h)
 obj(['Rock','Rust','Moss'][j])
for j in range(7):
 a=j*tau/7
 stone((sin(a)*.87,cos(a)*.87,.44),(1.07,.87,.76),['668f31','8da039','528343'][j%3],5)
obj('Bush')
for j in range(28):
 x=random.uniform(-2,2);y=random.uniform(-2,2);h=random.uniform(.35,.95)
 poly([(x,y,-.14),(x+.12,y+.09,-.12),(x+.17,y,h)],[(0,1,2)],colour('adbd50' if j%2 else 'd8b845'))
 if j%3==0:box((x+.17,y,h),(.145,.13,.16),colour('fff1c6' if j%2 else 'f96628'))
obj('Grass')
for j in range(3):
 x=j*.78-.71;h=[2.54,3.8,1.53][j];tube((x,0,-.4),(x,0,h),.23,pine,8)
 if j<2:tube((x,0,1),(x+.78,0,1),.185,pine)
obj('Cactus')
for j in range(4):
 tube((0,0,-1+j*5.8),(0,0,5+j*5.8),3.19-.39*j,cream if j%2==0 else tile,16,2.83-.39*j)
tube((0,0,22),(0,0,22.55),3,black,16)
tube((0,0,22.5),(0,0,25),1.67,amber,12)
tube((0,0,25),(0,0,27.2),2.55,tile,16,.13)
for j in range(12):
 a=j*tau/12;x=1.7*cos(a);y=1.7*sin(a);tube((x,y,22),(x,y,25),.092,black,6)
obj('Beacon')
for level in (1,2):
 H=level*3.3
 box((0,0,H/2-.75),(9,7,H+1.5),cream if level==2 else colour('ea9962'))
 for s in (-1,1):
  box((0,s*1.97,H+.75),(10,4.37,.227),tile,-s*.416)
  for j in range(level):
   for x in [-3,0,3]:
    box((x,s*3.52,1.58+j*3.2),(1.22,.18,1.8),glass)
    for t in (-1,1):box((x+t*.86,s*3.57,1.58+j*3.2),(.45,.13,1.86),teal)
   for y in [-2,1]:box((s*4.51,y,1.58+j*3.2),(.19,1.55,1.73),teal)
  poly([(s*4.5,-3.6,H),(s*4.5,3.6,H),(s*4.5,0,H+1.64)],[(0,1,2)],cream)
 box((2,1,H+1.41),(.74,.89,2.46),cream)
 obj('Villa'+str(level))
for x in (-5,5):
 for y in (-3,3):box((x,y,2.38),(.48,.48,5.8),cream)
 box((x,0,.966),(1,1.2,2.32),tile);box((x,0,1.56),(1.1,1.27,.6),black)
box((0,0,5.5),(16,10,.91),teal);box((0,0,5.3),(16.1,10.1,.18),amber)
obj('Fuel')
tube((0,0,-2),(0,0,46),1.47,cream,12,.71)
box((0,0,46),(2,4,2.5),cream)
for j in range(3):
 a=j*tau/3+.24
 tube((0,-2.4,46),(sin(a)*23,-2.4,46+cos(a)*23),1.2,cream,5,.08)
obj('Wind')
box((0,0,.46),(.132,.15,1.24),white);box((0,0,.869),(.145,.16,.242),black);box((0,0,.88),(.153,.17,.095),amber);obj('Post')
for x in (-1,1):box((x,0,.34),(.11,.166,.974),dark)
box((0,0,.68),(4.04,.21,.33),rim);box((0,0,.69),(4.04,.22,.06),dark);obj('Rail')
for x in (-1,1):box((6.94*x,0,.29),(.65,8.04,.86),colour('97969b'))
for x in (-1,1):
 box((6.94*x,0,1.09),(.195,8.072,.128),rim)
 for j in [-3,-1,1,3]:box((6.94*x,j,.89),(.148,.124,.437),dark)
box((0,0,-.84),(14.6,8.05,1.5),colour('b8a999'))
for x in (-1,1):box((x*5.6,0,-9),(.99,1.42,18),colour('bba88d'))
obj('Bridge')
for s in (-1,1):
 box((7*s,0,2.45),(.84,6.1,6.6),dark)
 box((6.52*s,0,3.85),(.17,5.1,.24),amber)
 box((6.55*s,0,1.2),(.17,6.1,.22),cream)
box((0,0,5.68),(15,6.14,1.2),dark);obj('Tunnel')
for s in [-1,1]:
 box((s*6.81,0,3),(.56,.64,6.65),black)
 for j in range(4):box((s*6.81,0,1+j*1.2),(.6,.67,.6),amber)
box((0,0,6.49),(14.15,.74,1.07),black)
for x in range(-9,10):
 box((x*.52,0,6.5),(.32,.78,.72),cream if x%2 else amber,-.32,'Y')
obj('Gate')
tube((0,0,-.29),(0,0,5.95),.068,black,6)
for j in range(5):box((.51,0,2.41+j*.744),(1,.08,.76),amber if j in (0,4) else tile)
for j in range(3):box((.47,0,3.47+j*.53),(.78,.1,.213),cream,-.36,'Y')
obj('Flag')
tube((0,0,-.5),(0,0,7),.085,dark,8);tube((0,0,7),(1.4,0,7.43),.075,dark)
box((1.4,0,7.36),(.92,.336,.18),white);obj('Lamp')
box((0,0,-.05),(5.8,10,.22),wood)
for s in (-1,1):box((s*2.61,0,.064),(.28,10,.06),amber)
obj('Ramp')
export(0,22)
for j,o in enumerate(group.objects):o.location+=Vector(((j%6-3)*29,(j//6)*24,0))
for j,name in enumerate(['Taxi','Van','Hauler','Mini']):
 collection(name)
 l=[2.26,2.69,3.69,1.89][j];h=[1.5,2.365,3,1.56][j];w=[.88,1,1.19,.85][j]
 c=colour(['efb231','eee9d7','2a8ba4','ba3933'][j])
 box((0,0,.615),(w*2,l*2,.77),c)
 box((0,0,.34),(w*2+.036,l*2+.083,.134),black)
 if j in (0,3):
  link([[(-x,a,.979),(x,a,.979),(x*.855,b,h),(-x*.855,b,h)] for a,b,x in [(-l+.47,-l+.98,w*.944),(l-.806,l-1.49,w*.944)]],glass)
  box((0,-.254,h),(1.66*w,2*l-2.43,.085),c)
 else:
  box((0,-.95,h/2+.39),(w*2,2*l-1.9,h-.71),cream)
  box((0,l-.966,1.56),(1.92*w,1.84,1.22),glass)
  box((0,l-.966,2.18),(2*w,1.88,.16),c)
 for s in (-1,1):
  for k in (-1,1):
   y=k*(l-.746);tube((s*w*.8,y,.332),(s*(w+.05),y,.332),.353,rub,12)
   tube((s*w,y,.332),(s*(w+.055),y,.332),.213,rim,10)
   box((s*w*.69,k*l,.732),(.39,.05,.15),white if k>0 else red)
 obj('Civil');export(j*4,-8)
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)
