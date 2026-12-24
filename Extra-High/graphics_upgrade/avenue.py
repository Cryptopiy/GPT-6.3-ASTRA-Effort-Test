from geometry import *
models=defaultdict(Model)
def sign(m,i,x,y,z,w,h,side=False):
 m.box(x,y,z,.157 if side else w+.154,h+.122,w+.115 if side else .18,'302d29','trim')
 u=i%4;v0=i//4
 uv=[((u+a)/4,(v0+b)/16) for a,b in [(.008,.98),(.992,.98),(.992,.02),(.008,.02)]]
 for f in ([-1,1] if side else [1]):
  axis=X*f if side else Z
  m.rect(v(x,y,z)+axis*.096,cross(Y,axis)*w*.5,Y*h*.5,1,'sign',uv)
def tuft(m,o,r,t='64813f',flower=False):
 for k in range(5):
  a=k*2.39
  c=6 if not flower else 2
  i=c%4;j=c//4
  uv=[((i+x)/4,(j+y)/2) for x,y in [(0,1),(1,1),(1,0),(0,0)]]
  m.rect(o+v(cos(a),0,sin(a))*.18*r,v(sin(a),0,-cos(a))*r,Y*.77*r+v(cos(a),0,sin(a))*.45*r,scale(t,uni(.76,1.28)),'leaves',uv,Y)
def house(m,kind,j):
 island=kind==0;usa=kind==1;french=kind==2;old=kind==3
 wall=pick([['f6d5aa','bccebd','d7a587','e4caa3','98bebb','d7906a'],['b67558','b9795d','8c4d3d','d99b72','d0ad87'],['e8d0b1','ebc899','ccaa7b','d1ba98'],['855a4b','925f47','877062','9a9585']][kind])
 shade=pick(['2d4039','663833','353634','62452d','414036'])
 trim=pick(['d4c6a9','bfa886','e3cdab','b1aa94'])
 mat='brick' if usa or old else ('stone' if french and j%2==0 else 'stucco')
 floors=pick([[1,2,2],[2,2,3],[2,3,3],[1,2,2]][kind])
 h=floors*3.23+.6;w=11.94 if not island else pick([9.34,11.31,11.81])
 if island and j==0:w=11.82
 m.box(0,h*.5-.8,-5.7,w,h+1.6,11.4,wall,mat)
 m.box(0,.24,.0,w+.08,.83,.3,shade,'trim')
 for x in [-1,1]:
  m.box(x*(w*.5-.181),h/2,.095,.34,h,.235,wall if old else trim,'trim')
  m.pole((x*(w*.5-.42),-.36,.29),(x*(w*.5-.42),h,.29),.045,'544b41','metal',num=5)
 for side in [-1,1]:
  for iz in [-2.,-4.6,-7.2,-9.6]:
   for fl in range(floors):
    m.box(side*(w*.5+.019),fl*3.23+1.97,iz,.124,1.85,1.32,shade,'trim')
    m.box(side*(w*.5+.092),fl*3.23+1.97,iz,.054,1.622,1.061,'374247','glass')
    m.box(side*(w*.5+.135),fl*3.23+2.32,iz,.057,.058,1.148,trim,'trim')
    m.box(side*(w*.5+.088),fl*3.23+1.019,iz,.24,.135,1.448,trim,'trim')
  m.pole((side*w*.5,.13,-.72),(side*w*.5,h,-.72),.078,'59544a','metal')
 for y,t,e in [(3.38,.13,.37),(3.54,.18,.28),(h-.34,.11,.21),(h-.15,.23,.33),(h+.035,.12,.49)]:
  m.box(0,y,-5.56,w+e,t,11.5+e,trim if not old else shade,'trim')
 if french:
  roof=pick(['7b4737','7e5740','804d35','5c554e'])
  for side in [-1,1]:
   u=v(6.39*side,-3.93,0)
   top=v(0,h+3.99,.53)
   m.rect(top+u*.5-Z*6,u*.5,Z*6,roof,'slate',n=unit(v(side*.6,1,0)))
   m.pole(top,top+u,.106,shade,'trim',num=5)
   for z in [0,-11.4]:m.face([v(-5.96,h,z),v(5.96,h,z),v(0,h+3.96,z)],wall,None,Z,mat) if side==1 else None
  m.box(-2.87,h+2.01,-4,.79,4.52,.83,wall,'brick')
  m.box(-2.87,h+4.33,-4,.98,.18,1.,shade,'trim')
  m.box(0,h+1.33,.16,1.19,1.46,.25,shade,'trim')
  m.box(0,h+1.33,.31,.89,1.22,.11,'374044','glass')
 else:
  m.box(0,h+.25,-.28,w,.52,.52,wall,mat)
  m.box(0,h+.54,-.27,w+.16,.14,.77,trim,'trim')
  m.box(-3,h+.46,-4.,1.76,.95,2.1,'89897a','trim')
  if usa or old:
   for x in np.linspace(-w/2+.34,w/2-.34,26):m.box(x,h-.41,.283,.135,.27,.189,trim,'trim')
  if island:
   m.box(-w*.376,h*.6,.34,1.54,h*1.223,.754,shade,'trim')
   for p in [-.52,0,.52]:m.box(-w*.376+p,h*.64,.752,.104,h*1.17,.18,trim,'trim')
 for floor in range(1,floors):
  y=2.047+3.23*floor
  for x in np.linspace(-w*.354,w*.354,4 if w>10 else 3):
   if island and x< -3:continue
   frame=shade if french or old else trim
   m.box(x,y,.129,1.51,2.19,.217,frame,'trim')
   m.box(x,y,.245,1.297,1.92,.044,pick(['33393c','243843','25505a','354144']),'glass')
   for off in [-.41,.295]:m.box(x,y+off,.299,1.3,.048,.067,frame,'trim')
   m.box(x,y,.292,.05,1.95,.072,frame,'trim')
   m.box(x,y-1.10,.23,1.68,.125,.51,trim,'trim')
   m.box(x,y+1.127,.184,1.61,.189,.37,trim,'trim')
   if french:
    for s in [-1,1]:
     m.box(x+s*1.023,y,.135,.497,1.98,.14,shade,'trim')
     for z in np.arange(-.85,.99,.233):m.box(x+s*1.023,y+z,.218,.476,.044,.08,scale(shade,1.21),'trim')
   if (french or usa) and random.random()<.54:
    m.box(x,y-.957,.548,1.24,.313,.346,'804533','trim')
    for s in [-.405,0,.405]:
     tuft(m,v(x+s,y-.724,.66),.34)
     tuft(m,v(x+s,y-.655,.76),.22,pick(['fa7562','f45654','dc4f74','ffe4bc']),True)
 # shop front, dark recess, pane divisions
 m.box(0,1.732,.143,w-.897,3.123,.207,shade,'trim')
 for x in [-.264*w,0,.264*w]:
  wid=w*.328 if x else w*.153
  m.box(x,1.6,.264,wid,2.164,.109,pick(['1f3031','2c393f','252e2f']),'glass')
  m.box(x,2.28,.359,wid,.057,.085,trim,'trim')
  m.box(x,1.6,.34,.058,2.124,.126,shade,'trim')
  for s in [-1,1]:
   m.box(x+wid*.5*s,1.62,.36,.078,2.62,.18,shade,'trim')
   if x: m.box(x+s*.254*wid,1.594,.349,.049,2.14,.086,shade,'trim')
  if not x:m.box(x+.196,1.17,.41,.035,.43,.06,trim,'metal')
 sign(m,kind*12+j,0,3.064,.435,uni(3.21,5.23),.613)
 if j%3!=1:
  awning=pick(['26524c','82382e','b78856','154235','493c35','76413d']) if not old else '6b5c4c'
  for s in [-1,1]:
   x=s*w*.257
   delta=v(0,-.415,.823)
   m.rect(v(x,2.559,1.147),X*w*.163,delta,awning,'cloth')
   m.box(x,2.066,1.967,w*.328,.19,.075,awning,'cloth')
   if j%2:
    for dx in np.linspace(-w*.154,w*.154,14):
     m.rect(v(x+dx,2.568,1.153),X*.043,delta,trim,'cloth')
   for dx in [-w*.16,w*.16]:m.pole((x+dx,2.153,.321),(x+dx,2.153,1.981),.021,'30322d','metal',num=4)
 if (island and j%2==1) or j%3==2:
  m.box(w*.36,4.1,1.52,.077,.081,2.732,shade,'metal')
  sign(m,48+[2,3,4,5,6,7,10,12][j%8] if island else kind*12+8+(j%4),w*.36,3.55,1.814,2.24,.99,True)
 if old:
  for k in range(3):
   x=pick([-1,1])*uni(4.12,5.68)
   for y in np.arange(.03,uni(1.34,h+.66),.342):tuft(m,v(x+sin(y*4.)*.29,y,.473),uni(.377,.851),'495e2e')
  for k in range(8):tuft(m,v(uni(-5.9,5.9),.43,uni(.6,1.41)),uni(.28,.65),'787443')
for style in range(4):
 for j in range(8):house(models['Block%d%d'%(style,j)],style,j)
m=models['Church']
m.box(0,8,0,5.9,18,6,'e0c099','stone')
for y in [12,16,17]:m.box(0,y,0,6.32,.42,6.42,'ceac82','trim')
for s in [-1,1]:
 for j in [-1,0,1]:
  m.box(j*1.5,14,s*3,.84,2.887,.143,'272c2a','glass')
  m.box(s*3,14,j*1.5,.143,2.887,.84,'272c2a','glass')
m.pole((0,17,0),(0,29,0),4.45,'37424b','metal',.12,8,False)
m.pole((0,29,0),(0,31.2,0),.085,'544d3d','metal')
m.box(0,30.5,0,1.18,.117,.127,'544d3d','metal')
m=models['Sidewalk']
m.box(0,-.107,-2.14,4.086,.679,4.32,'e1d8c6','walk')
for i in [-1.5,-.5,.5,1.5]:m.box(i,.117,.035,.985,.281,.266,'b6ac98','trim')
m.box(0,.215,-.257,4.04,.054,.316,'a16b52','brick')
m=models['Lane']
m.box(0,-.122,-1.69,4.143,.69,3.44,'c8b188','pavers')
m.box(0,.11,.046,4.03,.247,.162,'b5a589','trim')
m=models['Lantern']
dark='30302a'
m.pole((0,-.237,0),(0,5.319,0),.101,dark,'metal',.056,8)
for y,t,r in [(.3,.697,.217),(.61,.55,.166),(4.97,.197,.16),(5.16,.08,.28),(5.79,.084,.368)]:m.pole((0,y,0),(0,y+t,0),r,dark,'metal',num=8)
m.pole((0,5.233,0),(0,5.79,0),.21,'ffdfac','bulb',.293,6)
m.pole((0,5.84,0),(0,6.16,0),.373,dark,'metal',.047,8)
for i in range(6):
 a=tau*i/6
 m.pole((.21*cos(a),5.18,.21*sin(a)),(.31*cos(a),5.82,.31*sin(a)),.026,dark,'metal',num=4)
m=models['UtilityPole']
m.pole((0,-.55,0),(0,9.3,0),.162,'8e7357','bark',.131,9)
for y in [7.4,8.93]:
 m.box(0,y,0,.19,.22,2.532,'5a4739','trim')
 for z in [-1.14,-.82,.84,1.134]:m.pole((0,y,z),(0,y+.32,z),.075,'403d34','metal',num=5)
m.pole((.33,6.5,0),(.33,7.53,0),.34,'7a7a72','metal',num=10)
m=models['Cafe']
m.pole((0,0,0),(0,2.79,0),.043,'413427','metal')
m.pole((0,2.12,0),(0,2.76,0),1.357,'e7c89c','cloth',.12,8,False)
m.pole((0,.711,0),(0,.772,0),.634,'935a34','trim',num=12)
for s in [-1,1]:
 m.box(.914*s,.48,0,.433,.076,.471,'765233','trim')
 m.box(1.106*s,.759,0,.07,.555,.471,'74482a','trim')
 for t in [-.171,.171]:
  for q in [-.17,.17]:m.box(.921*s+t,.26,q,.046,.53,.04,dark,'metal')
m=models['Litter']
m.pole((0,0,0),(0,.998,0),.317,'38443c','metal',.361,10)
for h in [.138,.84,1.]:m.pole((0,h,0),(0,h+.043,0),.37,'212420','metal',num=10)
for j in range(8):
 m=models['Walker'+str(j)]
 shirt=['a55e45','6c3740','e5d5b9','527485','48544f','504951','704839','c98555'][j]
 skin=pick(['cf9572','af7253','7d5039'])
 pants=pick(['34465c','554337','4b545a'])
 hair=pick(['4a3022','34271d','845639'])
 from visitor import visitor
 visitor(m,j,skin,pants,hair)
