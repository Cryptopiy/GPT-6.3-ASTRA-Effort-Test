exec(open('tools/mesh.py').read())
random.seed(735)
def post(m,x,y,z,h,r,n=8,r2=None):tube(m,(x,y,z),(x,y,z+h),r,n,r2=r2)
brown='693d32';sand='e8b877';cream='ffe6ae';cyan='00cec5';coral='fa462c'
foliage=['25604d','267458','428147','83a83d','c8c747']
def build(name):
 begin(name)
 if name in ['Pine','Cypress']:
  post(brown,0,0,-1,7,.22,7,.07)
  for j in range(4):
   z=1.4+j*1.64
   post(['134446','18514b','25684d','33815b'][j],0,0,z,4.91-j*.29,(2.37-j*.35)*(.43 if name=='Cypress' else 1),8,.09)
 elif name in ['Oak','Bloom','Olive']:
  post(brown,0,0,-1,6,.42,7,.21)
  for j in range(7):
   x,y=cos(j*2.4)*2,sin(j*2.4)*2
   z=4.4+j*.35;tube(brown,(0,0,2),(x,y,z),.16,6,r2=.08)
   ball((['a33451','f36266','ff8b82','ffc284'] if name=='Bloom' else foliage)[min(3,j//2)],(x,y,z),(2.78,2.72,2.05),7,rough=.15)
  ball('ffaf91' if name=='Bloom' else '96b343',(0,0,7.62),(2.63,2.8,1.86),7,rough=.12)
 elif name=='Palm':
  tube('896044',(0,0,-.9),(.72,0,5.2),.3,8,r2=.21)
  tube('a37146',(.72,0,5.2),(.95,0,9),.216,8,r2=.16)
  for j in range(16):
   a=j*2.4;u=Vector((cos(a),sin(a),0));v=Vector((-sin(a),cos(a),0));start=Vector((.95,0,8.8));z=j%4*.63
   for s in [-1,1]:
    for k in range(6):
     def chord(t,r):return start+u*t+Vector((0,0,t*(.91+z*.46)-.371*t*t))+v*r*s
     t=k*.64
     poly(foliage[1+(j+int(s))%4],[chord(t,0),chord(t+.65,0),chord(t+.94,.58*(1-t/5)),chord(t+.19,.6*(1-t/4))])
 elif name=='Cactus':
  post('36865d',0,0,-.5,5,.31,8,.21)
  for s in [-1,1]:
   tube('58a25b',(0,0,1.6+s*.56),(s*.92,0,2+s*.56),.21,6);post('428052',s*.92,0,2+s*.56,1.3,.2,6,.13)
   ball(red,(s*.92,0,3.3+s*.56),(.16,.15,.21),5)
 elif name in ['Shrub','Crag','Mesa','Snow']:
  for j in range(3):
   m={'Shrub':['487839','718937','a0ad43'],'Crag':['504f55','68606b','898082'],'Mesa':['ac492d','c77041','ed9150'],'Snow':['536074','9eafba','eeebe6']}[name][j]
   ball(m,(cos(j*2),sin(j*2),.3+j*.23),(1.6,1.65,1.32),6,rough=.27)
 elif name in ['Grass','Poppy','Wheat']:
  for j in range(14):
   a=j*5.61;x=1.22*cos(a);y=1.22*sin(a);z=.33+.45*random.random()
   poly(['8ba13b','a4b84d','677f30'][j%3] if name!='Wheat' else 'e0a133',[(x-.11,y-.1,-.1),(x+.11,y+.1,0),(x+.13,y,z)])
   if name=='Poppy' and j%3==0:ball('ff4f27',(x+.13,y,z),(.112,.1,.075),4)
   if name=='Wheat':tube('ffd980',(x+.14,y,z-.08),(x+.19,y,z+.17),.058,4)
 elif name in ['House','Barn','Hotel','Diner','Port']:
  c={'House':cream,'Barn':'c14432','Hotel':'fff2dd','Diner':'f7984d','Port':'61c8d4'}[name];h=7 if name=='Hotel' else 4
  box(c,(0,0,h/2-1.5),(10,8,h+3))
  for s in [-1,1]:
   poly(c,[(s*5,-4,h),(s*5,4,h),(s*5,0,h+2.7)])
   for x in [-3.5,-1.22,1.22,3.5]:
    for z in [1.9]+([5.2] if h>5 else []):
     box(white,(x,s*4.05,z),(1.62,.17,1.61));box(glass,(x,s*4.16,z),(1.41,.09,1.4));box(white,(x,s*4.22,z),(.1,.09,1.4))
   m='304159' if name in ['Barn','Port'] else 'c44f32'
   q=[(-5.52,0,h+2.86),(5.52,0,h+2.86),(5.52,4.56*s,h-.15),(-5.52,4.56*s,h-.15)]
   poly(m,q);box(brown,(0,4.56*s,h-.23),(11.05,.18,.25))
   for xx in [-5.5,5.5]:tube(brown,(xx,0,h+2.81),(xx,4.56*s,h-.24),.13,5)
  box(brown,(5.05,0,1.5),(.21,4.2,3.41));box(brown,(3,1,h+2),(1,.91,3.5))
  if name=='Diner':
   for j in range(12):box(coral if j%2 else white,(j*.84-4.62,-4.91,3.23),(.85,1.96,.32))
   box(ink,(0,-2,6),(6,.26,1.54))
   for j in range(5):box(gold,(j-2,-2.16,6),(.57,.06,.84))
 elif name=='Fuel':
  for x in [-5,5]:
   post(white,x,0,-.7,6,.35)
   for y in [-2,2]:
    box(coral,(x,y,.8),(1.1,1,1.77));box(white,(x,y,1.54),(1.21,1.1,.9));box(ink,(x,y-.56,1.54),(.81,.08,.55))
  box(coral,(0,0,5.36),(16,11,.85));box(gold,(0,0,5.45),(16.1,11.1,.18))
  post(steel,8,-6,0,8,.2);box(coral,(8,-6,7.5),(2.6,.6,4))
  for j in range(3):box(cream,(8,-6.31,6.7+j*.83),(1.93,.07,.35))
 elif name=='Tower':
  for j in range(6):post(white if j%2==0 else coral,0,0,-3+j*4.7,4.72,4.7-j*.36,14,4.34-j*.36)
  post(ink,0,0,25,1,3.8,14);post(gold,0,0,26,3,2.5,12)
  for i in range(12):post(ink,2.5*cos(i*pi/6),2.5*sin(i*pi/6),26,3,.11)
  post(coral,0,0,29,3,3.36,14,.14);post(ink,0,0,31,3,.09)
 elif name=='Fort':
  for x,y in [(-9,-8),(9,-8),(-9,8),(9,8)]:
   post('997369',x,y,-8,23,4,9,3)
   for j in range(8):box('b59177',(x+cos(j*pi/4)*2.58,y+sin(j*pi/4)*2.58,15.5),(1.33,1.35,2.27))
   box('a78677',(x,0,2.4),(2,18,14))
  box('ae8977',(0,8,2),(19,2,16))
 elif name=='Windmill':
  post('e0e7ed',0,0,-3,40,1.72,10,.73);tube(white,(0,-2,37),(0,3,37),1.13)
  for j in range(3):
   a=j*tau/3+.38;tube(white,(0,-2,37),(cos(a)*17,-1.5,37+sin(a)*17),1.1,5,r2=.12)
 elif name=='Boat':
  tube(white,(0,0,1),(0,0,10),.075);ball('f8e5c9',(0,0,.36),(1.55,4,1),9)
  poly(coral,[(0,0,9.7),(0,0,2),(0,-3.1,2.4)]);poly(cream,[(.1,0,8.7),(.1,0,2),(.1,3.41,2.6)])
 elif name=='Balloon':
  for j in range(16):
   def seg(k):return [(cos(k*tau/16)*r,sin(k*tau/16)*r,z) for z,r in [(3,1),(6,3),(9,4.7),(12,5.1),(15,4),(16.7,2),(17,.01)]]
   band([coral,'ffc438',white,'08bdb7'][j%4],seg(j),seg(j+1),closed=False)
  box(brown,(0,0,1),(1.95,2,1.66));post(steel,0,0,1,3,.2)
 elif name in ['Lamp','Sign','Marker','Banner','Fence','Rail','Portal','Pier','Gate','Ramp','Drain','Bird','Token']:
  if name=='Lamp':
   post(ink,0,0,-1,9,.155,7,.08);tube(ink,(0,0,7.9),(2.45,0,8.3),.08,6);box(cream,(2.52,0,8.26),(1.27,.43,.24))
  if name=='Marker':
   box(white,(0,0,.41),(.165,.138,1.33));box(ink,(0,0,.82),(.17,.16,.279));box(gold,(0,0,.83),(.115,.173,.09))
  if name=='Sign':
   post(steel,0,0,-.6,3,.06);box(ink,(0,0,2.21),(1.33,.1,1.33))
   for s in [-1,1]:tube(gold,(-.27,-.08,2.21+s*.46),(.28,-.08,2.21),.14,4)
  if name=='Banner':
   post(ink,0,0,-.6,6,.054);box(coral,(.51,0,3.71),(1.01,.1,3.4))
   for j in range(3):box(white,(.51,0,2.4+.24*j),(1.014,.116,.115))
  if name in ['Fence','Rail']:
   for j in [-1,1]:box(steel if name=='Rail' else brown,(0,j,.27),(.16,.154,1.4))
   for z in [.46,.82]:box('c3c6c6' if name=='Rail' else '965638',(0,0,z),(.17,4.07,.18))
  if name=='Pier':
   box('a6abb1',(0,0,-.54),(16,4.18,1.04));box('7b828d',(0,0,-8),(7,1.4,15.7))
  if name=='Portal':
   for s in [-1,1]:
    box('444457',(s*7.4,0,2.75),(1.4,4.18,6.47));box(gold,(s*6.66,0,.88),(.1,4.14,.22))
    box('ffe9ba',(s*4.8,0,5.83),(.55,2.87,.21))
   box('373947',(0,0,6.52),(16,4.2,1.32))
  if name=='Drain':tube('6f696a',(-8,0,-1.5),(8,0,-1.5),1.24,10)
  if name=='Gate':
   for s in [-1,1]:box(cyan,(s*7.81,0,3),(.57,.57,8))
   box(ink,(0,0,6.82),(16.3,.65,1.21));box(coral,(0,0,6.24),(16.42,.71,.156))
   for j in range(28):box(white,(-7.55+j*.554,0,6.77+j%2*.42),(.55,.68,.41))
  if name=='Ramp':
   for s in [-1,1]:poly(ink,[(s*3,-5,0),(s*3,5,0),(s*3,5,2.1)])
   for j in range(10):poly(coral if j%2 else gold,[(-3,j-5,j*.21),(3,j-5,j*.21),(3,j-4,(j+1)*.21),(-3,j-4,(j+1)*.21)])
  if name=='Bird':
   for s in [-1,1]:poly(ink,[(0,-.26,0),(0,.28,0),(s*1.21,-.27,.34)])
  if name=='Token':
   tube(gold,(0,-.14,1.62),(0,.14,1.62),1.23,6);tube(ink,(0,-.16,1.62),(0,.16,1.62),.92,6)
   for j in range(3):box(cyan,(0,0,1.22+j*.4),(1.03,.35,.163))
 else:
  idx=['Comet','Van','Bus','Hauler','Farm','Utility'].index(name)
  l=[3.9,5,9,7.5,4,5.1][idx];w=[1.78,1.96,2.35,2.22,2,2][idx]
  m=['e84046','e5e7de','ffaf30','4078b5','75a644','20aaaf'][idx]
  h=[1.41,2.11,3.05,2.8,2.77,1.89][idx];a=l/2
  box(m,(0,0,h*.33+.14),(w,l,h*.5),bevel=.12)
  y=[-.27,0,0,a-1.1,-.69,.35][idx];dl=[2.4,4.45,8.71,1.96,1.68,2.43][idx]
  box(glass,(0,y,h*.76),(w*.925,dl,h*.46),bevel=.11)
  box(m,(0,y,h),(w*.94,dl,.13),bevel=.058)
  if idx==3:box('e7dbbf',(0,-1.16,1.83),(w,5.1,2.56),bevel=.08)
  if idx==1:box(white,(0,-.95,1.42),(w*.96,2.67,1.38),bevel=.05)
  for s in [-1,1]:
   for yy in [a*.61,-a*.61]:
    rad=.35 if idx in [0,1,5] else (.71 if idx==4 and yy<0 else .44)
    tube(black,(s*w*.34,yy,rad),(s*w*.53,yy,rad),rad,12)
    tube(steel,(s*w*.53,yy,rad),(s*w*.54,yy,rad),rad*.64,10)
   for j in range(int(dl)):box(m,(s*w*.46,y-dl*.4+j,h*.78),(.06,.108,h*.44))
   box(cream,(s*w*.32,a,h*.47),(.44,.06,.175));box(red,(s*w*.32,-a,h*.47),(.36,.085,.22))
  box(ink,(0,a,.51),(w*.49,.064,.22));box(white,(0,-a,.48),(.46,.052,.15))
 finish(((names.index(name)%8-4)*24,35+int(names.index(name)/8)*26,0),True)
names='Pine Cypress Oak Bloom Olive Palm Cactus Shrub Crag Mesa Snow Grass Poppy Wheat House Barn Hotel Diner Port Fuel Tower Fort Windmill Boat Balloon Lamp Sign Marker Banner Fence Rail Portal Pier Gate Ramp Drain Bird Token Comet Van Bus Hauler Farm Utility'.split()
for n in names[slice(*globals().get('section',(None,None)))]:build(n)
save()
