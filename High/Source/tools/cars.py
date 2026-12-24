# Blender +Y forward. Longitudinal profiles: half width/length, belt, roof, tire, cabin corners, axle, nose slope
cars=[
('Vela','ff4c18',1.01,2.25,.96,1.26,.354,[-1.71,-.74,.24,1.31],1.37,.29),
('Pico','f5d52a',.85,1.85,1.03,1.49,.312,[-1.78,-1.44,.45,1.29],1.21,.13),
('Forma','4081ef',.93,2.41,1.01,1.45,.34,[-1.73,-.98,.48,1.45],1.46,.18),
('Riot','bd242f',1,2.5,.99,1.35,.37,[-1.74,-.66,.32,1.04],1.47,.065),
('Comet','6b4bd9',.94,2.13,.96,1.31,.34,[-1.62,-.89,.14,1.02],1.29,.2),
('Linea','16978a',.99,2.46,.98,1.33,.36,[-2.02,-1.02,.02,.92],1.49,.25),
('Brava','eeeeea',.92,2.07,1.04,1.48,.35,[-1.89,-1.32,.37,1.21],1.29,.15),
('Atlas','b7c488',1,2.38,1.29,1.95,.436,[-2.27,-2.08,.51,1.16],1.48,.075),
('Mesa','df8329',1.04,2.72,1.26,1.82,.42,[-.72,-.62,.53,1.19],1.67,.095),
('Perla','67dfed',.82,1.97,.84,1.22,.30,[-1.1,-.5,.08,.56],1.19,.16)]
def car(i):
 name,h,w,l,b,H,r,(A,B,C,D),ax,slope=cars[i]
 collection(name); paint=mat('Paint'+name,h,.27,.22)
 truck=i in (7,8); muscle=i in (3,9); wing=i in (0,4,6)
 u=.26 if truck else .123
 def top(y):return b-slope*max(0,(y-D)/(l-D))**1.3-.078*max(0,(-y-l*.68)/(.32*l))**2
 def width(y):return w*(1-(.047 if truck else .124)*(abs(y)/l)**6-.039*cos(pi*y/ax)*(.35 if truck else 1))
 ys=sorted(set([-l,l]+[round(l*j/12,4) for j in range(-11,12)]+[s*ax+(r+.055)*cos(t*pi/16) for t in range(17) for s in (-1,1)]))
 rings=[]
 for y in ys:
  x=width(y); z=top(y);d=abs(abs(y)-ax); v=u if d>r+.054999 else r+math.sqrt(max(0,(r+.047)**2-d*d))
  e=max(z-.08,v+.045)
  pts=[(0,u),(.74*x,u),(.76*x,v),(.981*x,v),(x,max(v+.01,e-.13)),(.998*x,e),(.95*x,e+.048),(.79*x,z),(.49*x,z+.008),(0,z+.015)]
  rings.append([(a,y,o) for a,o in pts]+[(-a,y,o) for a,o in pts[-2:0:-1]])
 # Separate the upper skin from the front wings. Keep a recessed engine bay.
 cut=next(j for j,y in enumerate(ys) if y>=D)
 bonnet=[a[7:12] for a in rings[cut:]]
 for a in rings[cut:]:
  for j in range(8,11):a[j]=(a[j][0],a[j][1],a[j][2]-.24)
 link(rings,paint)
 obj("Shell")
 for a,h in zip(rings[cut:],bonnet):
  a[7:12]=h
 link([a+[(x,y,z-.022) for x,y,z in reversed(a)] for a in bonnet],paint)
 obj("Hood")
 length=l-ys[cut]; cy=l-length*.5
 def bay(x,y,z):return (x,y,top(y)+z)
 for j in range(10):
  y=cy+length*(j-4.5)*.093
  box(bay(0,y,-.179),(1.02*w,length*.1,.128),black)
  box(bay(0,y,-.095),(.64*w,.028,.04),rim if j%2 else dark)
 for s in (-1,1):
  for j in range(5):
   a=cy+length*(j-2.5)*.17
   tube(bay(s*w*.507,a,-.108),bay(s*w*.507,a+length*.17,-.108),.048,rim,10)
  box(bay(s*.36*w,cy,-.094),(.044,length*.5,.034),red)
 obj("Engine")
 for s in (-1,1):
  box((s*w*.963,0,u+.021),(.098,2*(ax-r-.06),.093),black)
  box((s*w*.964,-.39,b-.145),(.04,.21,.033),rim)
  for yy in [-ax,ax]:
   for k in range(16):
    def arch(j):
     q=yy+(r+.055)*cos(j*pi/16)
     return (s*width(q)*.99,q,r+(r+.055)*sin(j*pi/16))
    tube(arch(k),arch(k+1),.033 if truck else .014,black if truck else paint,5)
  if i in (0,4,5):
   box((s*w*.966,-.68,.53),(.043,.37,.247),black,.28)
   box((s*w*.988,-.65,.53),(.017,.36,.026),paint,.28)
 obj("Trim")
 for s in (-1,1):
  tube((s*w*.8,D-.29,b),(s*(w+.014),D-.29,b+.096),.025,black)
  box((s*(w+.044),D-.29,b+.113),(.19,.155,.084),paint)
  box((s*(w+.044),D-.37,b+.113),(.143,.015,.053),rim)
  obj("Mirror_L" if s<0 else "Mirror_R")
 # smoked glass greenhouse
 k=w*(.796 if truck else .686);g=.895*w
 if i!=9:
  link([[(-x,y,b-.048),(x,y,b-.048),(v,y,z-.03),(.85*v,y,z),(-.85*v,y,z),(-v,y,z-.03)] for x,y,v,z in [(g*.94,A,g*.925,b+.023),(g,B,k,H),(g,C,k,H),(g*.97,D,g*.94,b+.024)]],glass)
  obj('Glass')
  box((0,(B+C)/2,H-.008),(k*1.99,C-B+.035,.044),paint)
  for s in (-1,1):
   for y,t in [(A,B),(D,C)]:
    tube((s*g*.95,y,b),(s*k,t,H-.014),.043 if y==D else .072,paint,7)
   tube((s*g,-.42,b),(s*k,-.42,H-.018),.049,black,6)
   if truck:box((s*k*.85,(C+B)/2,H+.054),(.052,C-B,.079),black)
 else:
  box((0,-.39,b+.018),(1.38,1.26,.075),black)
  box((0,.31,1.025),(1.34,.028,.55),glass,.76);obj('Glass')
  tube((-.7,.11,H),(.7,.11,H),.024,rim)
  for s in (-1,1):tube((s*.7,.11,H),(s*.7,.52,b),.028,rim)
 if i==8:
  box((0,-1.63,b+.026),(1.72,1.72,.05),rub)
  for s in (-1,1):box((s*.896,-1.67,b+.063),(.1,1.87,.155),black)
  for j in range(7):box(((j-3)*.21,-1.65,b+.063),(.054,1.66,.022),dark)
 obj("Cab")
 if wing:
  for s in (-1,1):
   box((s*w*.59,-l+.19,b+.071),(.038,.164,.35),black,-.27)
   box((s*w*.96,-l+.12,b+.228),(.04,.34,.12),paint)
  box((0,-l+.12,b+.226),(1.93*w,.252,.052),black,-.105)
  box((0,-l-.007,b+.24),(1.89*w,.026,.023),paint)
  obj("Wing")
 if i in (3,6):
  box((0,l*.64,top(l*.64)+.042),(.58,.49,.085),black,-.055)
  box((0,l*.64,top(l*.64)+.093),(.6,.49,.02),paint,-.055)
  obj("Scoop")
 if i==7:
  tube((0,-l,1),(0,-l-.23,1),.418,rub,24)
  tube((0,-l-.23,1),(0,-l-.25,1),.244,rim,20)
  obj("Spare")
 rear=b-.222; front=top(l)-.127
 for s in (-1,1):
  box((0,s*l,u+.017),(1.74*w,.183,.082),rim if muscle else black)
  box((0,s*(l+.017),u+.161),(w*1.56,.053,.2),black)
  for j in range(3):box((0,s*(l+.05),u+.1+j*.05),(1.42*w,.012,.011),dark)
  box((0,s*(l+.017),u+.297),(1.673*w,.114,.084),paint)
  for side in (-1,1):
   box((side*w*.806,s*(l-.045),u+.179),(.12,.24,.25),paint)
  obj("Bumper_F" if s>0 else "Bumper_R")
 for s in (-1,1):
  for j in range(2):
   x=s*(.589*w+j*.127)
   tube((x,-l-.035,u+.138),(x,-l-.131,u+.138),.06,rim,14)
   tube((x,-l-.133,u+.138),(x,-l-.138,u+.138),.047,rub,14)
 obj("Exhaust")
 box((0,-l-.018,rear),(1.74*w,.057,.19),black)
 box((0,-l-.057,rear-.208),(.431,.027,.143),black)
 box((0,-l-.073,rear-.208),(.39,.008,.114),colour('ffe884'))
 for j in range(6):box((-.133+j*.052,-l-.08,rear-.206),(.031,.006,.069),black,.21,'Y')
 for s in (-1,1):
  box((s*.034,-l-.053,rear),(.055,.02,.073),rim,s*.48,'Y')
  if muscle:
   for j in range(2):
    x=s*w*(.48+.242*j)
    for side,z in [(1,front),(-1,rear)]:
     tube((x,side*l,z),(x,side*(l+.059),z),.098,rim,16)
  else:box((s*w*.599,l+.01,front),(.47*w,.081,.129),black)
 # fins, rear lower valance and inlaid running lights
 for j in range(-3,4):
  box((j*.116,-l-.105,u+.057),(.022,.204,.143),black,-.24)
 for s in (-1,1):
  box((s*w*.677,-l-.012,rear-.19),(.28*w,.034,.095),rub)
  for j in range(3):
   box((s*w*.677,-l-.033,rear-.219+j*.032),(.259*w,.02,.011),dark)
 obj("Valance")
 for s in (-1,1):
  box((s*.612*w,l+.043,u+.16),(.306*w,.05,.17),rub)
  for j in range(3):
   box((s*.612*w,l+.074,u+.106+j*.051),(.28*w,.017,.012),dark)
  box((s*.443*w,l+.074,u+.152),(.032,.023,.21),paint,s*.38,'Y')
  if not truck:box((s*.43*w,-l-.019,u+.047),(.143,.04,.023),red)
 obj('Body')
 for s in (-1,1):box((s*.298,-l-.062,rear-.192),(.108,.035,.045),white)
 obj('Reverse')
 for side,z in [(-1,rear),(1,front)]:
  light=red if side<0 else white
  for s in (-1,1):
   if muscle:
    for j in range(2):
     x=s*w*(.48+.242*j);tube((x,side*(l+.057),z),(x,side*(l+.078),z),.081,light,16)
   else:
    n=[1,2,2,1,3,1,3,2,1,1][i]
    for j in range(n):
     x=s*w*(.34+.49*(j+.5)/n)
     box((x,side*(l+.055),z),(.445*w/n,.026,.051 if n==1 else .094),light)
    box((s*.763*w,side*(l+.056),z-.058),(.146*w,.022,.023),light)
    if i==0:box((s*.22,side*(l+.051),z+.016),(.247,.016,.015),light)
   if i==6 and side>0:
    for j in range(2):tube((s*(.12+j*.226),l,.51),(s*(.12+j*.226),l+.156,.51),.102,white,16)
  obj('Lights_F' if side>0 else 'Lights_R')
 # upholstered shelf covering the inner cowl, with contrasting piped rim
 box((0,D-.757,b+.024),(w*1.568,.634,.054),black)
 box((0,D-.755,b+.053),(w*1.565,.625,.013),dark)
 box((0,D-.696,b+.062),(w*1.55,.018,.012),rim)
 box((0,D-.365,b+.018),(1.73*w,.46,.126),dark)
 box((0,D-.5,b-.068),(1.71*w,.19,.228),black)
 box((0,D-.6,b-.042),(1.68*w,.03,.017),rim)
 for j in range(4):
  box((.35*w,D-.604,b+.015-j*.017),(.244,.029,.008),dark)
 for j in [-1,1]:
  cx=-.38*w+j*.073
  tube((cx,D-.565,b+.107),(cx,D-.607,b+.107),.073,black,20)
  tube((cx,D-.607,b+.107),(cx,D-.61,b+.107),.059,rub,20)
  for a in range(12):
   z=a*.396-.687
   box((cx+.049*cos(z),D-.613,b+.107+.049*sin(z)),(.008,.009,.004),white if a>2 else red,-z,'Y')
  tube((cx,D-.615,b+.107),(cx-.026,D-.616,b+.133),.003,red,4)
 box((.031,D-.598,b+.077),(.209,.075,.133),rub)
 box((.031,D-.638,b+.077),(.194,.008,.113),glass)
 for j in range(5):box((.031,D-.646,b+.042+j*.014),(.157-j*.018,.007,.004),rim)
 for s in (-1,1):
  box((s*w*.39,-.47,b+.021),(.462,.155,.44),rub,.13)
  box((s*w*.39,-.52,b+.207),(.261,.15,.154),black)
  box((s*w*.39,-.389,b+.052),(.363,.04,.27),paint,.13)
 obj('Interior')
 p=Vector((-.38*w,D-.621,b+.061))
 for j in range(24):
  def spoke(j):return p+Vector((.159*cos(j*tau/24),0,.159*sin(j*tau/24)))
  tube(spoke(j),spoke(j+1),.018,black,6)
  if j in (0,12,18):tube(p,spoke(j),.021,rim,6)
 box(p,(.115,.054,.085),black);obj('Steering',p)
 for s in (-1,1):
  for end in (-1,1):
   x=s*(width(ax)-.127);y=end*ax;p=(x,y,r)
   def hub(a,c,rr,m,n=32):tube((x+s*a,y,r),(x+s*c,y,r),rr,m,n)
   hub(-.13,.109,r,rub);hub(.108,.124,r*.92,rub);hub(.124,.129,r*.726,rim)
   hub(.129,.131,r*.664,black);hub(.131,.134,r*.526,dark)
   for j in range(5+i%4):
    a=tau*j/(5+i%4);box((x+s*.14,y+r*.408*cos(a),r+r*.408*sin(a)),(.022,r*.577,.037),rim,a+.184)
   hub(.14,.16,.066,black,16);hub(.16,.165,.031,paint,12)
   suffix=('F' if end>0 else 'R')+('L' if s<0 else 'R')
   obj('Wheel_'+suffix,p)
   hub(.134,.135,r*.468,rim,24)
   box((x+s*.136,y-.112,r),(.019,.05,.121),red)
   obj('Disc_'+suffix,p)
 export((i%5)*4,i//5*7)
for i in range(10):car(i)
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)
