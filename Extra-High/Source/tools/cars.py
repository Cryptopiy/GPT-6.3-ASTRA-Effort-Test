exec(open('tools/mesh.py').read())
# name, coachwork, paint, length, width, belt, roof, tyre, front axle, rear axle, back front canopy bases & roof
models=[
 ('Brio','hatch','ffbd24',3.83,1.75,.97,1.49,.31,1.26,-1.22,-1.78,1.04,-1.45,.32),
 ('Linea','saloon','448cf9',4.74,1.86,1.03,1.48,.337,1.43,-1.39,-1.75,1.15,-.98,.43),
 ('Mamba','muscle','9f55ee',4.93,1.96,.99,1.38,.366,1.5,-1.43,-1.8,.75,-.91,.21),
 ('Vela','coupe','06d4b1',4.32,1.88,.86,1.30,.34,1.34,-1.29,-1.73,.94,-.78,.18),
 ('Sirocco','gt','17519a',4.88,2.02,.91,1.31,.36,1.52,-1.41,-1.99,.79,-.91,.06),
 ('Astra','wedge','ff5224',4.65,2.06,.84,1.19,.36,1.4,-1.41,-1.49,1.47,-.78,.48),
 ('Roca','rally','edf4ff',4.14,1.88,1.01,1.48,.36,1.32,-1.31,-1.86,1.08,-1.34,.40),
 ('Sierra','suv','78a64c',4.61,2.03,1.24,1.88,.43,1.36,-1.42,-2.14,1.07,-1.94,.55),
 ('Bison','truck','ed5835',5.42,2.08,1.30,1.91,.455,1.65,-1.67,-.79,1.24,-.62,.71),
 ('Luna','open','ffedb3',3.92,1.7,.81,1.19,.32,1.26,-1.18,-.95,.55,-.78,.25)]
def car(i):
 name,t,colr,L,W,b,h,r,F,R,cb,cf,cr,ct=models[i]
 begin(name);a=L/2;w=W/2
 high=t in ('suv','truck');fast=t in ('gt','coupe','wedge');old=t in ('muscle','open')
 paint='Paint'+colr;metal='Metalbac4cf';rim='Rimc0cad6';g='Glass20364b';trim=metal if old else ink
 head='LEDfrontfff6ca';tail='LEDtailff1239';base=.27 if high else (.135 if fast else .18)
 # Individual longitudinal body sections with rounded arch openings and sculpted character lines
 samples=[-a,-a+.085,-a+.27,cb,cr,ct,cf,a-.27,a-.085,a]
 # Extra samples for the deformable sills and bonnet.
 samples.extend(-a+j*L/36 for j in range(1,36))
 for y0 in [R,F]:
  samples.extend(y0+(r+.058)*cos(j*pi/16) for j in range(17))
 def top(y):
  nose=max(0,(y-cf)/(a-cf));deck=max(0,(cb-y)/(a+cb))
  return b-nose**1.7*([.16,.12,.05,.18,.18,.32,.15,.06,.04,.18][i])-.045*deck
 def width(y):return w*(1-(.095 if fast else .043)*max(0,(abs(y)/a-.85)/.15)**2-.023*math.cos(y*2.1))
 for sign in [-1,1]:
  side_id='L' if sign<0 else 'R'
  last=None
  for y in sorted(set(samples)):
   u=width(y)*sign;d=min(abs(y-R),abs(y-F));z=top(y)
   arch=r+sqrt(max(0,(r+.058)**2-d*d)) if d<=r+.05801 else base
   z=max(z,arch+.03)
   sec=[(u*.96,y,arch),(u,y,max(arch+.012,z*.75)),(u,y,z-.05),(u*.917,y,z+.015),(u*.77,y,top(y)+.014),(0,y,top(y)+.038)]
   if last:
    band(paint,last[:5],sec[:5],closed=False)
    if y>cf or y<=cb:band(paint,last[4:],sec[4:],'Hood' if y>cf else 'Body',closed=False)
   else:poly(paint,[(0,y,base)]+sec,'PanelF' if y>0 else 'PanelR')
   last=sec
  poly(paint,[(0,y,base)]+sec,'PanelF' if y>0 else 'PanelR')
  x=sign*(w-.10);bed=R+r+.03;lenrail=F-R-2*r-.09
  box(ink,(sign*(w-.07),(R+F)/2,base+.024),(.16,lenrail,.09),'Sill'+side_id,bevel=.025)
  box(paint,(sign*w,(R+F)/2,base+.085),(.046,lenrail,.058),'Sill'+side_id,bevel=.012)
  for y,ch in [(F,'F'),(R,'R')]:
   wheel='Wheel_'+ch+('L' if sign==-1 else 'R')
   parts[wheel]=(x,y,r)
   def ring(m,x1,x2,rr,n=32,r2=None,part=wheel):tube(m,(x+x1*sign,y,r),(x+x2*sign,y,r),rr,n,part,r2)
   ring(rubber,-.112,.104,r);ring('232635',.104,.134,r,32,r*.92);ring(black,.134,.137,r*.91)
   ring(rim,.137,.139,r*(.66 if high else .78));ring(ink,.139,.14,r*(.60 if high else .72))
   ring(steel,.141,.143,r*.52,24,part='Disc'+ch+side_id);ring('474c60',.144,.146,r*.36)
   box('ed3623',(x+.147*sign,y+.36*r,r),(.018,.053,.15),'Disc'+ch+side_id,bevel=.008)
   for j in range([5,8,5,6,10,5,9,6,5,14][i]):
    ang=j*tau/[5,8,5,6,10,5,9,6,5,14][i]
    tube(rim,(x+.166*sign,y+.035*cos(ang),r+.035*sin(ang)),(x+.15*sign,y+.72*r*cos(ang+.14),r+.72*r*sin(ang+.14)),.029 if not old else .018,5,wheel,.017)
   ring(trim,.161,.175,.077,12);ring(gold,.175,.181,.038,10)
   prev=None
   for j in range(17):
    yy=y+(r+.046)*cos(j*pi/16);zz=r+(r+.046)*sin(j*pi/16);p=(sign*width(yy),yy,zz)
    if prev:tube(ink if high or t=='rally' else paint,prev,p,.041 if high else .024,6)
    prev=p
  # door, handle, mirrors, seats
  for k in range(2 if t in ('saloon','suv','hatch','truck') else 1):
   yy=ct-.65-k*.78
   if yy>cb:box(trim,(sign*width(yy),yy,b-.124),(.046,.18,.034),bevel=.012)
  mirror='Mirror'+side_id
  tube(ink,(sign*w*.82,ct+.22,b+.04),(sign*w*1.095,ct+.12,b+.14),.028,8,mirror)
  box(paint,(sign*w*1.087,ct+.12,b+.16),(.219,.17,.113),mirror,bevel=.036)
  box(steel,(sign*w*1.087,ct+.031,b+.16),(.173,.012,.074),mirror,bevel=.005)
  seat=ct-.58
  for yy,z,d in [(seat,b-.13,(.54,.16,.67)),(seat,b+.177,(.32,.136,.21)),(seat+.23,b-.39,(.52,.47,.1))]:
   box('392538' if old else '1c2433',(sign*.425,yy,z),d,'Interior',bevel=.046)
  box(paint,(sign*.425,seat+.081,b-.1),(.08,.026,.47),'Interior')
 box(black,(0,0,base+.07),(W-.55,L-.16,.17),bevel=.05)
 box(ink,(0,ct-.14,b-.28),(W*.81,1.64,.073),'Interior')
 # The crossmembers, radiator and upper plenum are revealed after a hit.
 for end in [-1,1]:
  y=(a-.13)*end;z=top(a*end)
  box('272c37',(0,y,(z+base)/2),(W*.88,.15,z-base-.04),bevel=.021)
  for k in [-1,1]:
   box('61687a',(0,y+.086*end,(z+base)/2+k*(z-base)*.24),(W*.82,.044,.045),bevel=.01)
  for k in range(-6,7):
   box(ink,(k*W*.053,y+.09*end,(z+base)/2),(.035,.029,(z-base)*.71))
 motor_y=(cf+a)*.5
 box('232938',(0,motor_y,b-.32),(W*.72,a-cf,.20),bevel=.038)
 for s in [-1,1]:
  box('4c5668',(s*.26,motor_y,top(motor_y)-.138),(.37,(a-cf)*.68,.133),bevel=.03)
  for j in range(5):
   box('9098aa',(s*.26,motor_y+(j-2)*.088,top(motor_y)-.068),(.32,.027,.018))
 # canopy, pillars and glass
 u=w*.916;v=w*(.836 if high else .747)
 for side in [-1,1]:
  fl=(u*side,cf,b+.028);fr=(v*side,ct,h-.04);rr=(v*side,cr,h-.04);rl=(u*side,cb,b+.028)
  tube(paint,fl,fr,.044,8)
  if t!='open':
   poly(g,[fl,fr,rr,rl],'GlassL' if side<0 else 'GlassR')
   tube(paint,rr,rl,.083,8);tube(trim,fl,rl,.028,6)
   tube(ink,(u*side,ct-.72,b+.024),(v*side,ct-.72,h-.035),.039,6)
  else:tube(metal,(side*v,ct,h-.035),(0,ct,h-.035),.024)
 for y,Y in [(cf,ct)]+([] if t=='open' else [(cb,cr)]):
  poly(g,[(-u,y,b+.028),(u,y,b+.028),(v,Y,h-.04),(-v,Y,h-.04)],'GlassFront' if y>0 else 'GlassBack')
 if t!='open':box(paint if not t in ('rally','wedge','hatch') else ink,(0,(cr+ct)/2,h-.028),(2*v+.06,ct-cr+.077,.082),bevel=.035)
 box(ink,(0,ct+.36,b-.025),(W*.79,.59,.128),'Interior',bevel=.045)
 box(black,(0,ct+.125,b+.024),(.33,.045,.153),'Interior')
 for j in range(8):box('LEDdash40ebe4',(-.108+.031*j,ct+.098,b+.02),(.018,.012,.058+.041*cos(j)),'Interior')
 steering='Steering';sx=-.425;sy=ct+.046;sz=b-.065;parts[steering]=(sx,sy,sz)
 for j in range(24):
  def pt(k):return (sx+.173*cos(k*tau/24),sy,sz+.163*sin(k*tau/24))
  tube(ink,pt(j),pt(j+1),.022,6,steering)
  if j in [0,12,18]:tube(steel,pt(j),(sx,sy,sz),.018,6,steering)
 tube(ink,(sx,sy-.036,sz),(sx,sy+.036,sz),.063,12,steering)
 # fascias, grille, valances, rear number plate
 for side in [-1,1]:
  end=a*side;z=top(end);code='F' if side>0 else 'R';bumper='Bumper'+code;grille='Grille'+code
  box(trim,(0,end,.096+base),(W*.94,.143,.135),bumper,bevel=.048)
  box(ink,(0,end+.026*side,z*.75),(W*(.85 if side<0 else .57),.064,.168 if not high else .29),grille,bevel=.025)
  for j in range(3):box('262c39',(0,end+.059*side,z*.75-.05+j*.046),(W*(.8 if side<0 else .54),.022,.009),grille)
  for s in [-1,1]:
   lamp='Lamp'+code+('L' if s<0 else 'R')
   if old or t=='suv':
    for count in range(2 if t=='muscle' else 1):
     xx=s*(w*.77-count*.218)
     tube(trim,(xx,end,z-.095),(xx,end+side*.082,z-.095),.109,16,lamp)
     tube(head if side>0 else tail,(xx,end+side*.081,z-.095),(xx,end+side*.09,z-.095),.088,16,lamp)
   else:
    for j in range(2 if t in ['gt','rally','wedge','coupe'] else 1):
     box(head if side==1 else tail,(s*w*.662,end+.072*side,z-.072-.064*j),(.444,.042,.041 if fast else .068),lamp,bevel=.016)
    box(tail if side<0 else head,(s*w*.878,end-side*.06,z-.088),(.042,.311,.052),lamp,bevel=.016)
   if side<0:
    box('LEDreversefff4d8',(s*w*.54,end-.082,z-.205),(.137,.019,.034),lamp)
    for k in range(2 if fast else 1):
     ex=s*(w*.72-.136*k)
     tube(metal,(ex,end,base+.095),(ex,end-.143,base+.095),.066,16,bumper)
     tube(black,(ex,end-.144,base+.095),(ex,end-.147,base+.095),.051,16,bumper)
  box('ffb526',(0,end+side*.075,z-.052),(.1,.02,.035),'Panel'+code)
 box('ffb83d',(0,-a-.084,b*.55),(.468,.034,.116),'Plate',bevel=.012)
 for j in range(7):box(black,(-.15+j*.05,-a-.102,b*.55),(.024,.006,.073 if j!=2 else .041),'Plate')
 if fast:
  for j in range(7):box(black,(-.49+.163*j,-a+.015,base+.021),(.023,.28,.136),'BumperR')
 if t in ('rally','wedge','coupe','hatch','muscle'):
  y=-a+.112;z=(h if t in ('hatch','rally') else b)+(.19 if t=='wedge' else .087)
  for s in [-1,1]:tube(ink,(s*.56,y+.08,b-.03),(s*.56,y,z),.037,6,'Wing')
  box(ink if fast else paint,(0,y,z),(W*.943,.225,.053),'Wing',bevel=.021)
 if t=='truck':
  box(black,(0,-1.7,b+.046),(1.78,1.78,.061))
  for s in [-1,1]:box(paint,(s*.918,-1.7,b+.079),(.105,1.84,.142))
  for j in range(9):box('292c39',(-.74+j*.178,-1.7,b+.077),(.054,1.71,.025))
 if t=='suv':
  tube(rubber,(0,-a,b),(0,-a-.23,b),r,24,'Spare');tube(steel,(0,-a-.23,b),(0,-a-.24,b),r*.61,20,'Spare')
  for s in [-1,1]:box(ink,(s*.65,-.59,h+.052),(.072,2.14,.074))
 if t=='rally':
  for k in [-3,-1,1,3]:tube(head,(k*.117,a,.78),(k*.117,a+.15,.78),.097,14,'LampFL' if k<0 else 'LampFR')
 # Optional race livery, independent surfaces following the deck and canopy.
 stripe='1264bd' if t=='rally' else ('f4f3ec' if t in ['gt','suv','truck'] else '141b29')
 for side in [-1,1]:
  for low,high_y in [(cf+.014,a-.036)]+([] if t in ['suv','hatch','rally','truck','wedge','coupe','gt'] else [(-a+.14,cb-.04)]):
   for j in range(14):
    ya=low+(high_y-low)*j/14;yb=low+(high_y-low)*(j+1)/14
    poly(stripe,[(side*x,y,top(y)+.046-x*.024/(width(y)*.77)) for x,y in [(.049,ya),(.237,ya),(.237,yb),(.049,yb)]],'StripeHood' if low>0 else 'Stripe')
  if t!='open':
   box(stripe,(side*.143,(cr+ct)/2,h+.016),(.188,ct-cr+.01,.005),'Stripe')
 if fast:
  for sign in [-1,1]:
   poly(ink,[(sign*(width(y)+.009),y,z) for y,z in [(-.95,.34),(-.91,b-.09),(-.31,b-.24)]])
  for j in range(4):box(ink,(0,-a+.16+j*.092,b+.03),(.96,.047,.03))
 finish(((i%5-2)*4,(i//5)*7,0))
for idx in globals().get('batch',[5]):car(idx)
save()
