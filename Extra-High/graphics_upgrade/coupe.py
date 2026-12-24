from geometry import *
# Coupe. The geometry is cut by damage group. Preserve local origin and wheel centres.
models=defaultdict(Model)
P='Paint'; K='rubber'; M='Chrome'; G='Glass'; L='Lens'
def panel(name):return models[name]
def curve(ctrl,t):return float(np.interp(t,*zip(*ctrl)))
def width(z):return curve([(-2.31,.86),(-2.26,.94),(-2.13,.984),(-1.45,1.033),(-.78,.982),(.5,.974),(1.32,1.038),(1.73,1.024),(2.14,.992),(2.25,.965),(2.3,.901)],z)
def belt(z):return curve([(-2.33,.75),(-2.11,.82),(-1.45,.87),(-.94,.865),(.21,.89),(1.1,.98),(1.55,1.005),(2.1,1.01),(2.29,.975)],z)
def floor(z):
 a=min(abs(z+1.4),abs(z-1.41))
 return .146 if a>.426 else (.357+sqrt(max(.0,.422**2-a*a)))
def rim(z):return .036*exp(-((min(abs(z+1.4),abs(z-1.41))/.506)**6))
def side(s,z):
 w=width(z);h=belt(z);y=floor(z);r=rim(z)
 return [v(s*(w+x),y+(h-y)*t,z) for x,t in [(-.077,0),(-.02+r,.015),(.003+r,.048),(.012+r,.15),(.011,.43),(.001,.62),(.008,.827),(-.008,.945),(-.043,1.)]]
def line(m,p,r,c,mat=K):
 for a,b in zip(p,p[1:]):m.pole(a,b,r,c,mat,num=6)
def lid(z,t):
 h=belt(z)+.028*(1-t*t)
 if z<-.97:h+=.045*(1-abs(t)**3)*max(0,min(1,(-z-.94)*2))*min(1,(z+2.32)*2)
 return v((width(z)-.043)*t,h,z)
samp=np.unique(np.r_[np.linspace(-2.29,2.29,89),[-1.4+d*.426 for d in [-1,1]],[1.41+d*.426 for d in [-1,1]],-1.4+.422*np.sin(np.linspace(-pi/2,pi/2,28)),1.41+.422*np.sin(np.linspace(-pi/2,pi/2,28))])
body=panel('Body')
body.box(0,.255,0,1.57,.225,4.36,'111316',K)
for s,suf in [(-1,'L'),(1,'R')]:
 body.grid([side(s,z) for z in samp],1,P,flip=s<0)
 for z0 in [-1.4,1.41]:
  ring=[v(s*(width(z0+.427*sin(t))+.036),.357+.427*cos(t),z0+.427*sin(t)) for t in np.linspace(-pi/2,pi/2,27)]
  line(body,ring,.011,'18191b')
  body.grid([ring,[p-X*s*.258 for p in ring]],'0d0e10',K)
 sill=panel('Sill'+suf)
 sill.box(.963*s,.163,0,.118,.10,1.97,.94,P)
 sill.box(.979*s,.115,0,.133,.04,2.01,'1b1b1c',K)
 for z in (-.87,.74):
  line(body,[v(s*(width(z)+.01),.815,z),v(s*(width(z)+.015),.48,z-.02),v(s*(width(z)+.014),.215,z-.058)],.005,'2c3134')
 body.oval((s*.991,.796,.54),(.027,.025,.113),'aaaaa4',M)
 m=panel('Mirror'+suf)
 m.pole((s*.90,.91,-.77),(s*1.052,1.002,-.78),.035,'232324',K)
 m.oval((s*1.07,1.033,-.782),(.115,.071,.085),1,P,16,8,.75)
 m.oval((s*1.07,1.033,-.709),(.105,.066,.015),'121418',K,16,6,.72)
 m.oval((s*1.07,1.034,-.701),(.094,.057,.015),'8ca8b5',M,16,6,.72)
# Hood, boot, waist rails, rear quarter pillars
for a,b,name in [(-2.29,-1.035,'Hood'),(1.476,2.29,'PanelR')]:
 zs=np.linspace(a,b,24)
 panel(name).grid([[lid(z,t) for t in np.linspace(-1,1,29)] for z in zs],1,P,True)
 for s in [-1,1]:
  line(panel(name),[lid(z,s*.838)+Y*.003 for z in zs],.004,'232421')
  panel('StripeHood' if a<0 else 'Stripe').grid([[lid(z,s*t)+Y*.004 for t in [.042,.229]] for z in zs],'202328',K,s==1)
for s,suf in [(-1,'L'),(1,'R')]:
 zs=np.linspace(-1.035,1.476,37)
 body.grid([[lid(z,s*t) for t in [.83,.93,1]] for z in zs],1,P,s>0)
 line(body,[lid(z,s*.915)+Y*.014 for z in zs],.012,'27292a')
def roof(z,t):return v(.726*t,1.38-.063*t*t-.108*(z-.181)**2,z)
zs=np.linspace(-.305,.724,17)
body.grid([[roof(z,t) for t in np.linspace(-1,1,25)] for z in zs],1,P,True)
for s,suf in [(-1,'L'),(1,'R')]:
 panel('Stripe').grid([[roof(z,t*s)+Y*.004 for t in [.05,.29]] for z in zs],'202328',K,s>0)
 line(body,[roof(z,s) for z in zs],.027,1,P)
 # side glass, A & C pillars. Slightly convex with a separate rubber bead
 def flank(t,h):
  z=(-1.035+2.23*t)*(1-h)+(-.305+1.029*t)*h
  return lid(z,.917*s)*(1-h)+roof(z,s)*h+X*s*.021*sin(h*pi)
 for low,high,part,mat in [(0,.061,'Body',P),(.061,.87,'Glass'+suf,G),(.87,1,'Body',P)]:
  panel(part).grid([[flank(t,h) for t in np.linspace(low,high,16)] for h in np.linspace(0,1,6)],1,mat,s>0)
 for t in [.065,.68,.863]:
  line(body,[flank(t,h)+X*s*.008 for h in np.linspace(0,1,6)],.03 if t==.68 else .015,'17181a')
 body.grid([[flank(1,h)*(1-a)+(lid(1.476,s*.915)*(1-h)+roof(.724,s)*h)*a for a in [0,.5,1]] for h in np.linspace(0,1,7)],1,P,s>0)
for back in [False,True]:
 a,b=(1.476,.724) if back else (-1.035,-.305)
 def window(t,h):return lid(a,.916*t)*(1-h)+roof(b,t)*h+Y*.018*sin(h*pi)
 for l,r,mat,m in [(-1,-.895,P,body),(-.895,.895,G,panel('GlassBack' if back else 'GlassFront')),(.895,1,P,body)]:
  m.grid([[window(t,h) for t in np.linspace(l,r,24)] for h in np.linspace(0,1,9)],1,mat,not back)
 for t in [-.895,.895]:line(body,[window(t,h)+Y*.006 for h in np.linspace(0,1,12)],.018,'17191a')
 for h in [.016,.973]:line(body,[window(t,h)+Y*.006 for t in np.linspace(-.895,.895,23)],.017,'121315')
 if back:
  for h in np.linspace(.09,.92,10):
   line(panel('GlassBack'),[window(t,h)-Y*.003 for t in np.linspace(-.87,.87,10)],.0016,'37261a')
body.oval((0,1.366,.552),(.042,.05,.106),'252627',K,12)
for x in [-.41,.41]:
 body.oval((x,.937,.349),(.171,.109,.079),'252727',K,14,8,.59)
body.box(0,.833,1.09,1.64,.073,.77,'191c1e',K)
# Rounded fascia, stepped bumpers, bezels & inset lens reflectors
def contour(cx,y,z,w,h,r):
 a=[]
 for X0,Y0,t in [(1,1,0),(-1,1,pi/2),(-1,-1,pi),(1,-1,1.5*pi)]:
  for f in np.linspace(t,t+pi/2,7):
   px=cx+X0*(w/2-r)+cos(f)*r
   a.append(v(px,y+Y0*(h/2-r)+sin(f)*r,z-.068*px*px))
 return a+[a[0]]
def badge(m,x,y,z,w,h,r,mat,c,sgn=1,inside=0):
 steps=[(-.034,-.007),(-.01,0),(-.002,.008),(0,.021)]
 if inside:steps+=[(0,inside-.004),(-.009,inside)]
 else:steps+=[(0,min(h*.31,w*.31)),(0,min(h*.48,w*.48))]
 circles=[contour(x,y,sgn*(z+u),w-2*d,h-2*d,max(.001,min(r-d,h/2-d-.0001,w/2-d-.0001))) for u,d in steps]
 if sgn==-1:
  for ring in circles:
   for p in ring:p[2]+=.136*p[0]**2
 m.grid(circles,c,mat,sgn<0)
 if not inside:
  ring=circles[-1]
  for a,b in zip(ring,ring[1:]):m.face([v(x,y,sgn*(z-.068*x*x)),a,b],c,None,Z*sgn,mat)
for s,k in [(1,'R'),(-1,'F')]:
 b=panel('Panel'+k)
 trim=panel('Grille'+k)
 m=panel('Bumper'+k)
 badge(b,0,.56 if s==1 else .466,2.312,1.958,.899 if s==1 else .64,.152,P,1,s)
 badge(trim,0,.758 if s==1 else .594,2.344,1.896,.294 if s==1 else .243,.102,L,'101519',s)
 badge(trim,0,.758 if s==1 else .594,2.347,1.873,.278 if s==1 else .232,.096,M,'878887',s,.008)
 badge(m,0,.418 if s==1 else .309,2.363,1.973,.389 if s==1 else .26,.088,P,1,s)
 badge(m,0,.173,2.36,1.908,.194,.069,K,'141819',s)
 if s==1:
  badge(m,0,.356,2.375,.564,.224,.042,K,'272722')
  for x in [-.647,.647]:badge(m,x,.283,2.373,.295,.042,.02,L,'912419')
  badge(trim,0,.747,2.358,.24,.046,.017,K,'141515')
  for j in range(6):trim.box((j-2.5)*.032,.754,2.36,.018,.009,.009,'bebcc0',M)
 else:
  badge(m,0,.302,2.374,1.48,.168,.042,K,'090b0e',s)
  for j in range(24):m.box((j-11.5)*.055,.305,-2.379+.068*((j-11.5)*.055)**2,.009,.141,.02,'393734',K)
for s,k in [(-1,'L'),(1,'R')]:
 lamp=panel('LampR'+k)
 x=s*.563
 badge(lamp,x,.754,2.357,.692,.19,.069,L,'431010')
 badge(lamp,x,.754,2.364,.647,.152,.055,'LEDtail','990e11',1,.022)
 badge(lamp,x,.754,2.365,.587,.089,.024,L,'24191b')
 badge(lamp,x,.748,2.37,.516,.034,.014,'LEDreverse','716d66')
 lamp.box(x,.754,2.352,.011,.183,.017,'131110',K)
 head=panel('LampF'+k)
 for x in [s*.532,s*.794]:
  badge(head,x,.6,2.363,.211,.211,.104,M,'bbbcc0',-1)
  badge(head,x,.6,2.372,.19,.19,.094,'LEDfront','dfe1db',-1,.024)
  badge(head,x,.6,2.377,.129,.129,.064,L,'465669',-1)
 for dx in [.557,.709]:
  m=panel('BumperR')
  m.pole((s*dx,.157,2.15),(s*dx,.157,2.389),.071,'aca9a3',M,num=22)
  m.pole((s*dx,.157,2.388),(s*dx,.157,2.392),.0595,'080808',K,num=22)
wing=panel('Wing')
badge(wing,0,1.003,2.258,1.793,.089,.042,K,'15191c')
wing.oval((0,1.027,2.125),(.886,.034,.132),'17191b',K,26,8,.57)
plate=panel('Plate')
badge(plate,0,.348,2.389,.41,.178,.017,M,'b8b7b2')
plate.rect(v(0,.348,2.394),X*.186,Y*.073,1,'Plate',[(.004,.811),(.247,.811),(.247,.753),(.004,.753)])
for x in [-.175,.175]:plate.oval((x,.406,2.396),(.009,.009,.005),'776550',M,6,3)
# Weld equivalent face corners. Keep distinct normals, colours and the plate UV seam.
# Bake the coefficients of Damage.deform. End compression and side impact are
# linear in the six damage zones. A single mixed term (detail * end) affects z.
def sm(lo,hi,x):
 t=np.clip((x-lo)/(hi-lo),0.,1.)
 return t*t*(3.-2.*t)
spec=json.loads((src/'data/5.tres').read_text().split('values = ')[1])
beltline=spec['belt']
length=spec['length']*.5
half=spec['width']*.5
with (out/'flex.bin').open('wb') as stream:
 for name,part in models.items():
  for mat,surface in part.buf.items():
   pos,nor,uv,c,ix=surface
   columns=[pos,nor,c]+([uv] if mat=='Plate' else [])
   _,unique,inverse=np.unique(np.column_stack(columns).astype('f'),axis=0,return_index=True,return_inverse=True)
   for i in range(4):surface[i]=np.asarray(surface[i])[unique]
   surface[4]=inverse.ravel()[ix]
   x,y,t=surface[0].T
   z=np.abs(t)/length
   edge=np.abs(x)/half
   side=np.clip(.5+.57*x/half,0,1)
   crush=sm(.30,1.09,z)
   flank=(1.-sm(.2,.84,z))*sm(.14,.91,edge)
   upper=sm(beltline*.68,beltline*1.23,y)
   ridge=np.sin(t*17+x*3)*.61+np.sin(t*9.7-y*7)*.39
   pressure=.096*ridge+.078*np.sin(x*9.3+t*6)
   lift=(.095+.17*np.sin(z*8.-4.))*sm(beltline*.34,beltline*.78,y)
   roof=upper*(1.+.16*np.sin(x*7.+t*4.))
   front=np.column_stack((-np.sign(x)*crush*edge*(.116+.085*ridge),crush*(pressure+lift)-roof*.1*z,-np.sign(t)*crush*length*(.326+.072*ridge)))
   lateral=np.column_stack((-np.sign(x)*flank*(.34+.1*ridge),flank*pressure-roof*.15,np.zeros_like(t)))
   collapse=np.column_stack((upper*(.09+.085*np.sin(t*5.)),-roof*.23,-np.sign(t)*crush*length*.054))
   weights=np.column_stack((side,np.where(t<0,0.,4.),.71+.20*np.sin(y*29+x*31+t*18)))
   stream.write(struct.pack('<I',len(x)))
   for buf in [front,lateral,collapse,weights]:buf.astype('<f4').tofile(stream)
save(models,'coupe')
