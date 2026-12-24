# Panel names are the original damage rig's attachment points.
def panel(name):return model('Vela_'+name)
paint='PaintSilver';dark='Dark';chrome='Chrome'
def skin(m,rings,mat,flip=False,close=False):
 a=np.array(rings)
 n=np.cross(np.gradient(a,axis=1),np.gradient(a,axis=0))
 if flip:n=-n
 n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),.0000001)
 for j in range(len(rings)-1):
  for i in range(len(rings[0]) if close else len(rings[0])-1):
   k=(i+1)%len(rings[0])
   sel=[(j,i),(j,k),(j+1,k),(j+1,i)][::(-1 if flip else 1)]
   m.face([a[l] for l in sel],n=[n[l] for l in sel],mat=mat)
def shape(m,p,w,h,d,r,mat):
 rings=[]
 for s,z in [(.75,-d*.5),(.92,-d*.42),(1.,-.28*d),(1.,.32*d),(.975,.45*d),(.92,.5*d)]:
  pts=[]
  for j,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
   for t in range(7):
    a=pi*.5*(j+t/6)
    pts.append(V(*p)+V((sx*(w/2-r)+cos(a)*r)*s,(sy*(h/2-r)+sin(a)*r)*s,z))
  rings.append(pts)
 skin(m,rings,mat,close=True)
 for s in [1,-1]:
  row=rings[-1 if s==1 else 0]
  for i,v in enumerate(row):m.face([V(*p)+back*d*.5*s,row[i-1],v],n=[back*s]*3,mat=mat)
def line(m,x,y,z,w,h,r,l,mat):
 def strip(radius):
  pts=[]
  for j,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
   for i in range(7):
    a=pi*.5*(j+i/6)
    pts.append(V(x+sx*(w/2-r)+cos(a)*radius,y+sy*(h/2-r)+sin(a)*radius,z))
  return pts
 skin(m,[strip(r),strip(r-l)],mat,close=True)
m=panel('Shell')
# Rounded haunches, rolled arches, and a continuous deck.
rings=[]
for z in np.arange(-2.25,2.351,.035):
 q=max(0,(abs(z)-1.81)/.58)
 w=1.018+.046*exp(-((abs(z)-1.4)/.55)**2)-.119*q*q
 top=1.026-.224*max(0,(-z-1.11)/1.14)**1.39-.043*q
 dz=abs(abs(z)-1.37)
 bottom=.164 if dz>.415 else .353+sqrt(max(.0,.415**2-dz*dz))
 pts=[(0,.141),(.749,.157),(.794,bottom),(.964*w,bottom),(.991*w,bottom+.025),(w,max(bottom+.044,top-.187)),(w,top-.103),(.992*w,top-.065),(.974*w,top-.032),(.935*w,top-.009),(.86*w,top+.004),(.779*w,top+.009),(.49*w,top+.014),(0,top+.02)]
 if z< -1.02:pts[-2:]=[(.49*w,top-.211),(0,top-.226)]
 rings.append([V(x,y,z) for x,y in pts]+[V(-x,y,z) for x,y in pts[-2:0:-1]])
skin(m,rings,paint,close=True)
for j in [0,-1]:
 row=rings[j]
 for i,v in enumerate(row):m.face([V(0,.48,v[2]),row[i-1],v],n=[back*(1 if j<0 else -1)]*3,mat=paint)
m=panel('Hood')
skin(m,[[V(x*.803,1.046-.245*((-z-1.02)/1.23)**1.46+.039*(1-x*x),z) for x in np.linspace(-1,1,13)] for z in np.linspace(-2.26,-1.02,29)],paint,True)
m=panel('Glass')
cab=panel('Cab')
rows=[];roof=[];edges=[[],[]]
for z in np.linspace(-1.22,1.69,58):
 h=1.451-.048*z*z-.374*max(0,(-z-.25)/.97)**1.32-.309*max(0,(z-.76)/.93)**1.26
 w=.723+(1.45-h)*.38
 def point(x):return V(x*w,h-.047*x*x,z)
 row=[point(x) for x in np.linspace(-1,1,25)]
 rows.append(row)
 if -.35<z<.92:roof.append([v+up*.019 for v in row])
 for j,s in enumerate([-1,1]):
  e=V(s*.919,1.002,z)
  edges[j].append([e,point(s)])
  if z<-.97 or z>.86:
   u=.072 if z<0 else .128
   cab.face([e,point(s)+up*.011,point(s)+up*.011-east*u*s,e-east*u*s],mat=paint)
skin(m,rows,'Windows',True);skin(cab,roof,paint,True)
for j,side in enumerate(edges):
 s=j*2-1
 skin(m,side,'Windows',j==0)
 for i in range(1,len(side)):
  q,a=side[i-1];t,b=side[i]
  cab.tube(a,b,.038 if b[2]<.76 else .072,'ffffff',count=8,mat=paint,cap=False)
  cab.tube(q,t,.016,'ffffff',count=5,mat=chrome,cap=False)
  if b[2]>.73 or abs(b[2]-.26)<.045:
   cab.face([q+east*.012*s,t+east*.012*s,b+east*.012*s,a+east*.012*s],mat=paint if b[2]>.73 else dark)
cab.tube((0,1.42,.619),(0,1.542,.688),.041,'ffffff',count=9,end=.011,mat=dark)
for s in [-1,1]:
 for z in [-.908,.689]:
  cab.tube((s*1.018,.228,z),(s*1.042,.947,z+.039),.006,'ffffff',count=5,mat=dark)
 cab.tube((s*1.027,.894,.354),(s*1.032,.894,.553),.016,'ffffff',count=8,mat=chrome)
 mirror=panel('Mirror_'+('L' if s<0 else 'R'))
 mirror.tube((s*.899,1.007,-.713),(s*1.074,1.099,-.711),.039,'ffffff',count=10,mat=dark)
 shape(mirror,(s*1.089,1.091,-.712),.235,.117,.198,.047,paint)
 shape(mirror,(s*1.089,1.091,-.61),.198,.091,.012,.043,chrome)
m=panel('Wing')
shape(m,(0,1.046,2.251),1.82,.096,.264,.039,dark)
m=panel('Bumper_R')
# Convex rear skin with a return under the sill.
rings=[]
for y,d,w in [(.188,2.27,.85),(.242,2.341,.922),(.292,2.394,.96),(.333,2.42,.97),(.409,2.431,.978),(.512,2.438,.985),(.589,2.429,.984),(.656,2.41,.977),(.743,2.376,.96),(.825,2.306,.937)]:
 rings.append([V(u*w,y,d-.049*u*u-.157*u**12) for u in np.linspace(-1,1,39)])
skin(m,rings,paint)
shape(m,(0,.217,2.297),1.941,.193,.292,.096,dark)
shape(m,(0,.839,2.257),1.945,.359,.31,.141,paint)
shape(m,(0,.372,2.439),.401,.197,.036,.021,dark)
line(m,0,.372,2.462,.374,.178,.018,.01,chrome)
m.face([(-.172,.3,2.464),(.172,.3,2.464),(.172,.445,2.464),(-.172,.445,2.464)],k=9,uv=[(.5,1),(1,1),(1,.875),(.5,.875)])
for s in [-1,1]:shape(m,(s*.64,.351,2.439),.237,.028,.021,.012,'Stop')
m=panel('Valance')
shape(m,(0,.815,2.394),1.843,.259,.095,.102,dark)
line(m,0,.815,2.443,1.805,.237,.088,.007,chrome)
for j in range(-2,3):shape(m,(j*.059,.812,2.446),.033,.013,.012,.005,chrome)
tail=panel('Lights_R')
for s in [-1,1]:
 x=s*.536
 line(m,x,.813,2.447,.667,.153,.049,.008,chrome)
 line(tail,x,.813,2.45,.64,.135,.044,.024,'Stop')
 shape(m,(x,.813,2.453),.012,.158,.008,.003,dark)
m=panel('Reverse')
for s in [-1,1]:shape(m,(s*.531,.813,2.451),.473,.033,.016,.009,'LED')
m=panel('Exhaust')
for s in [-1,1]:
 for x in [.536,.687]:
  m.tube((x*s,.203,2.254),(x*s,.203,2.495),.066,'ffffff',count=24,mat=chrome)
  m.tube((x*s,.203,2.495),(x*s,.203,2.498),.054,'ffffff',count=24,mat=dark)
m=panel('Bumper_F')
shape(m,(0,.476,-2.208),1.942,.609,.315,.113,paint)
shape(m,(0,.337,-2.355),1.492,.201,.079,.053,dark)
shape(m,(0,.173,-2.259),1.9,.079,.232,.035,dark)
m=panel('Body')
shape(m,(0,.68,-2.347),1.88,.234,.112,.096,dark)
for j in range(6):m.box((0,.617+j*.026,-2.408),(.737,.006,.014),'ffffff',mat=chrome)
m=panel('Lights_F')
for s in [-1,1]:
 for x in [.52,.743]:
  line(m,s*x,.69,-2.415,.181,.181,.09,.019,'LED')
  shape(m,(s*x,.69,-2.416),.11,.11,.015,.05,'LED')
# Wheel vertices are relative to the stock hub transforms.
for axle in ['R','F']:
 for s in [-1,1]:
  m=panel('Wheel_'+axle+('L' if s<0 else 'R'))
  def turn(x,radius,a):return V(s*x,radius*cos(a),radius*sin(a))
  def lathe(profile,mat):
   skin(m,[[turn(x,t,a) for a in np.linspace(0,tau,49)] for x,t in profile],mat,flip=s<0)
  lathe([(-.114,.231),(-.132,.311),(-.116,.342),(-.084,.354),(.078,.354),(.108,.348),(.126,.327),(.132,.299),(.129,.265),(.123,.25),(.102,.244),(-.104,.244)],'Rubber')
  for y in [.273,.316]:lathe([(.13,y-.002),(.134,y),(.13,y+.002)],dark)
  lathe([(-.101,.246),(.111,.253),(.13,.25),(.133,.24),(.124,.233),(.066,.23)],chrome)
  lathe([(.102,.232),(.11,.23),(.107,.21),(.075,.21)],dark)
  for j in range(5):
   a=tau*j/5
   for q in [-1,1]:
    v=turn(.117,.052,a+.124*q)
    u=turn(.109,.241,a+.159*q)
    m.tube(v,u,.017,'ffffff',count=7,end=.011,mat=chrome)
   m.tube(turn(.118,.039,a),turn(.141,.039,a),.008,'ffffff',count=6,mat=chrome)
  m.tube(turn(.048,0,0),turn(.128,0,0),.059,'ffffff',count=24,mat=dark)
  m.tube(turn(.128,0,0),turn(.14,0,0),.024,'ffffff',count=24,mat=chrome)
