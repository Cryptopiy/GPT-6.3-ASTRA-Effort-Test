from models import *
def tube(a,b,r,s,col,k=7):
 a=np.array(a);b=np.array(b)
 z=b-a;z=z/np.linalg.norm(z)
 u=np.cross(z,[0,0,1] if abs(z[2])<.9 else [1,0,0]);u/=np.linalg.norm(u)
 v=np.cross(z,u)
 strip([[p+h*(u*cos(t)+v*sin(t)) for t in np.linspace(0,2*pi,k+1)] for p,h in [(a,r),(b,s)]],color=col)
def tuft(p,size,n,cols):
 for j in range(n):
  a=rand(0,6.28);l=rand(.3,1)*size
  u=np.array([sin(a),0,cos(a)])
  v=np.array([cos(a),0,-sin(a)])*l*.21
  q=p+u*l*.71+np.array([0,rand(-.25,.84)*l,0])
  strip([[p,p],[q-v,q+v],[q+u*l*.48,q+u*l*.48]],color=[cols[0],R.choice(cols),cols[-1]])
def end(name):
 commit();save(name)
def card(p,u,h):
 q=np.array(p)
 h=np.array(h)
 strip([[q-u,q+u],[q+h-u,q+h+u]],'Leaf')
def bush(p,r,n):
 for i in range(n):
  t=rand(0,pi*2);x=cos(t);z=sin(t)
  v=rand(.08,.72)
  q=np.array(p)+np.array([x*v,rand(-.06,.22),z*v])*r
  card(q,np.array([-z,0,x])*r*rand(.32,.54),np.array([x*.36,rand(.71,1.08)-v*.47,z*.36])*r)
init()
bush([0,0,0],1,52)
end('Heath')
init()
for j in range(115):
 x=rand(-.47,.47);z=rand(-.47,.47);h=rand(.14,.59);a=rand(0,6.28)
 strip([[(x-.021,-.08,z),(x+.021,-.08,z)],[(x+.09*sin(a)+i*.012,h*.72,z+.09*cos(a)) for i in [-1,1]],[(x+.26*sin(a),h,z+.26*cos(a))]*2],color=['272e16',R.choice(['80794c','64632f','5f692f']),'b9ac6c'])
end('Sedge')
init()
for i in range(23):
 y=i*.4
 tube([.29*sin(y*.52),y,0],[.29*sin((y+.4)*.52),y+.412,0],.22-i*.004,.19-i*.004,R.choice(['655143','615245','80614c']))
for i in range(23):
 a=i*2.4;u=np.array([sin(a),0,cos(a)])
 v=np.array([cos(a),0,-sin(a)])
 length=rand(2.4,4.35);rise=rand(.4,2.4)
 def stem(t):return np.array([-.28,9.+rise*sin(t*2.31)-2.4*t*t,0])+u*t*length
 tube(stem(0),stem(.44),.06,.025,'60602f',4)
 for j in range(24):
  t=j/24
  p=stem(t)
  for s in [-1,1]:
   q=p+u*.36+v*s*(.21+.53*sin(pi*t))*rand(.74,1.08)-np.array([0,.52-t*.17,0])
   strip([[p,stem(t+.048)],[q,q+u*.047]],color=['303d18',R.choice(['797738','565a25','767b34','545c25'])])
end('Fan')
init()
tube([0,0,0],[.12,5,0],.31,.1,'554738')
for i in range(58):
 a=i*2.4;r=rand(.45,2.91)
 p=np.array([sin(a)*r,rand(4.4,8.5)-r*.51,cos(a)*r])
 tube([0,2.91,0],p,.085,.018,'514135',4)
 bush(p-[0,.62,0],1.84,8)
end('Grove')
init()
for j in range(11):
 y=1+j*.83
 for i in range(9):
  a=i*2.4+j;v=np.array([cos(a),0,sin(a)])*(2.15-.17*j)
  card([0,y+.34,0],np.array([-sin(a),0,cos(a)])*.82,v+[0,-.77,0])
tube([0,0,0],[0,10,0],.22,.024,'554032')
end('Pine')
init()
for j in range(14):
 x=rand(-.68,.68);z=rand(-.67,.67)
 h=rand(.68,1.58)
 profile=[]
 for y,r in [(-.56,.64),(.11,.71),(.45,.55),(.65,.53),(.76,.42),(.94,.38),(1,.05)]:
  profile.append([(x+r*rand(.61,1.38)*sin(a)+.21*y,h*y+rand(-.14,.14),z+r*rand(.72,1.17)*cos(a)) for a in np.linspace(0,pi*2,10)])
  profile[-1][-1]=profile[-1][0]
 strip(profile,'Crag')
end('Bluff')
for i in range(8):
 init()
 kind=i//2
 h=[6.9,9.7][i%2]
 wall=['Plaster','Brick','Masonry','Old'][kind]
 trim=['faf2dd','e5cdaa','c0aba0','857766'][kind]
 accent=['2e776e','8b3a2c','435852','572923','923323','265252','453933','605043'][i]
 def detail(x,y,w,b,c,z=.15,l=.18):box(x,y,z,w,b,l,c)
 box(0,(h-2)/2,-4.5,11.86,h+2,9,['ffdaac','ffffff','fff0cc','baa290'][kind],wall)
 for y in [3.21,h-.36,h]:detail(0,y,12,.18,trim,.12,.43)
 for x in [-5.78,5.78]:
  detail(x,h/2,.27,h,trim)
  detail(x,1.51,.49,3,accent)
 for j in range(4):
  x=-4.25+j*2.83
  detail(x,1.58,2.69,2.96,accent)
  box(x,1.53,.27,2.41,2.58,.075,'243136','Pane')
  for k in [-1,0,1]:detail(x+k*1.17,1.55,.064,2.68,trim,.34)
  detail(x,2.22,2.42,.09,trim,.34)
  for level in range(i%2+1):
   y=4.83+level*2.88
   detail(x,y,1.64,2.24,trim)
   box(x,y,.27,1.38,1.99,.09,R.choice(['283234','434344','253339','4c5150']),'Pane')
   detail(x,y,.077,2,accent,.34)
   detail(x,y+.22,1.41,.092,accent,.34)
   detail(x,y-1.11,1.94,.17,trim,.27,.54)
   detail(x,y+1.11,1.82,.16,trim,.25,.37)
   if kind==2:
    for s in [-1,1]:
     detail(x+s*1.04,y,.44,2,accent,.24)
     for b in range(6):detail(x+s*1.04,y-.72+b*.29,.44,.047,'31261c',.34)
    detail(x,y-.88,1.32,.24,'804132',.47,.36)
    for k in range(14):detail(x+rand(-.61,.61),y+rand(-.86,-.59),.15,.151,R.choice(['4c5f18','a41f25','df535a']),.68)
 if kind==2:
  for s in [-1,1]:
   strip([[(s*6.2,h,z),(0,h+3.1,z)] for z in [-9.3,.51]],color='6c3e2d')
  strip([[(-6,h,.02),(6,h,.02)],[(0,h+3,.02)]*2],wall)
  box(3,h+1,-3,.82,4,.9,'8e6953')
 else:
  detail(0,h+.25,11.87,.46,accent)
  for k in range(18):detail(-5.65+k*.66,h-.16,.21,.27,trim,.32)
 for j in range(2):
  x=-2.83+5.66*j
  for k in range(12):
   c=accent if k%2 or i%2 else trim
   a=x-2.7+.45*k
   strip([[(a,3.16,.27),(a+.45,3.16,.27)],[(a,2.52,1.69),(a+.45,2.52,1.69)]],color=c)
   detail(a+.225,2.41,.45,.24,c,1.69,.041)
 for j in range(4):
  x=-4.25+j*2.83
  detail(x,.38,2.46,.51,accent,.37)
  detail(x,.64,2.45,.04,trim,.4)
  for off in [-.45,.45]:detail(x+off,2.52,.04,.57,trim,.36)
  if j==1:
   detail(x,1.44,.072,2.7,accent,.39)
   detail(x+.15,1.21,.06,.36,trim,.43)
 if kind==3:
  for j in range(13):
   x=rand(-5.7,5.7)
   for k in range(R.randrange(3,14)):tuft(np.array([x,h-.24*k,.47]),.42,5,['172811','394926','505e31'])
 end('Facade'+str(i))
init()
tube([0,-.5,0],[0,9,0],.16,.099,'534238')
for y in [7,8.3]:
 box(0,y,0,2.31,.153,.151,'4d3728')
 for x in [-1,0,1]:tube([x,y,0],[x,y+.26,0],.067,.07,'273239')
end('Utility')
for j in range(3):
 init()
 for s in [-1,1]:
  tube([s*.108,.09,s*.116],[s*.103,.87,0],.068,.102,'2f3440')
  box(s*.105,.067,s*.116+.054,.157,.129,.295,'241e18')
  tube([s*.28,.83,-s*.13],[s*.206,1.37,0],.049,.078,'b77f61')
 tube([0,.78,0],[0,1.414,0],.189,.23,['912c25','f7e9c7','375867'][j],9)
 tube([0,1.37,0],[0,1.68,0],.085,.137,'c89472')
 tube([0,1.63,0],[0,1.76,0],.14,.097,'362619')
 end('Local'+str(j))
init()
box(0,7,0,5,16,5,'ceb895','Masonry')
tube([0,15,0],[0,27,0],3.7,.04,'35404a',8)
box(0,27,0,.108,2.4,.11,'342719');box(0,27.34,0,1.14,.116,.11,'342719')
for s in [-1,1]:
 for i in [-1,1]:
  box(i,12.7,s*2.51,.88,2.32,.04,'272720')
  box(s*2.51,12.7,i,.04,2.32,.88,'272720')
end('Spire')
