def car(i):
 tag,L,W,B,H,R,A,back,rr,rf,front,paint=lineup[i]
 begin('GT',tag)
 shell,trim,win,frontlight,red,reverse,cab,wheel,band= [Part() for j in range(9)]
 bonnet,bay,wing,wingtips,roofband=[Part() for _ in range(5)]
 mirrors=[Part(),Part()]; mirrorskin=[Part(),Part()]
 doors=[Part(),Part()]; doortrim=[Part(),Part()]
 fender=[Part(),Part()]; fascia=[Part(),Part()]
 tire=R*.74;truck=i in [7,8];roadster=i==9;sport=i in (3,4,5)
 bottom=R*(.81 if truck else .48); ax=L*A
 def dims(y):
  v=y/L;q=max(0,(abs(v)-.79)/.21)
  fl=math.exp(-((abs(v)-A)/.19)**2)
  return (W*(.962+.038*fl-.082*q*q),B+(.044 if sport else .026)*fl-q*q*(.112 if v>0 and sport else .034)-max(0,v-.41)*(.23 if i==5 else .078))
 arc=R*1.11
 ys=sorted(set([s*L*f for s in [-1,1] for f in [.999,.97,.925,.85,.73,.58,.39,.32,.12,0]]+[s*ax+arc*cos(j*pi/16) for s in [-1,1] for j in range(17)]))
 # Real cuts through the body shell around the bonnet and both doors.
 hs=(front+.035)*L;he=.966*L;doorlen=ax-arc-.052
 ys=sorted(set(ys+[hs,he,-doorlen,doorlen]+[hs+(he-hs)*k/12 for k in range(1,12)]+[doorlen*t/5 for t in range(-4,5)]))
 rings=[]
 for y in ys:
  x,z=dims(y);d=abs(abs(y)-ax)
  low=R+sqrt(max(0,arc**2-d**2)) if d<=arc+.00001 else bottom
  z=max(z,low+.067)
  side=[(.87,low),(.973,low),(1,low+(z-low)*.68),(.997,z-.036),(.94,z+.006),(.76,z+.028),(.46,z+.042)]
  rings.append([(a*x,y,h) for a,h in side]+[(0,y,z+.045)]+[(-a*x,y,h) for a,h in side[::-1]])
 shell.loft(rings,white)
 aperture=set()
 for j in range(len(ys)-1):
  y=.5*(ys[j]+ys[j+1])
  if hs<y<he:aperture.update(j*15+k for k in range(5,9))
  if -doorlen<y<doorlen:aperture.update(j*15+k for k in (1,2,3,10,11,12))
 shell.faces=[face for j,face in enumerate(shell.faces) if j not in aperture]
 def skin(p,rows,shift):
  inner=[[V(v)+V(shift) for v in row[::-1]] for row in rows]
  p.loft([a+b for a,b in zip(rows,inner)],white)
 rows=[ring[5:10] for ring in rings if hs<=ring[0][1]<=he]
 skin(bonnet,rows,(0,0,-.032))
 bonnet.end('Bonnet','Enamel')
 # Recessed mechanical compartment with twin rails, ribs, harness and caps.
 mid=(hs+he)*.5; span=he-hs
 level=min(v[2] for row in rows for v in row)-.07
 bay.box('0c121b',(0,mid,level-.124),(1.61*W,span+.075,.148),b=.024)
 bay.box('394656',(0,mid,level-.044),(.734*W,span*.67,.126),b=.042)
 for j in range(-3,4):
  bay.box('9ba5b4',(j*.076,mid,level+.025),(.028,span*.535,.025),b=.006)
 for s in [-1,1]:
  bay.box('596677',(s*.644*W,mid,level-.017),(.082,span,.08),b=.015)
  bay.tube('ba5930' if s>0 else '627683',(s*.488*W,mid-span*.37,level),(s*.488*W,mid+span*.37,level),.056)
  bay.tube('dab147',(s*.49*W,mid+span*.26,level+.043),(s*.49*W,mid+span*.26,level+.073),.038)
  line=[(s*r[-1][0],r[-1][1],r[-1][2]-.006) for r in rows]
  for a,b in zip(line,line[1:]):bay.beam(black,a,b,.019)
 for r in [rows[0],rows[-1]]:
  for a,b in zip(r,r[1:]):bay.beam(black,a,b,.014)
 bay.end('Bay')
 for si,s in enumerate([-1,1]):
  rows=[ring[10:14] if s<0 else ring[1:5] for ring in rings if -doorlen<=ring[0][1]<=doorlen]
  skin(doors[si],rows,(-s*.05,0,0))
  for row in [rows[0],rows[-1]]:
   for a,b in zip(row,row[1:]):trim.beam(black,a,b,.012)
  cab.box('181e27',(s*W*.685,0,(bottom+B)*.5),(.041,doorlen*1.98,(B-bottom)*.91),b=.019)
  cab.beam('435064',(s*W*.733,-doorlen,.59*B),(s*W*.733,doorlen,.59*B),.043)
  for j in [-1,1]:
   cab.box('6b7785',(s*W*.762,doorlen*j*.77,B*.64),(.036,.09,.185))
  doortrim[si].box(black,(s*.98*W,-L*.226,B*.84),(.022,.167,.031),b=.01)
  if sport:doortrim[si].quad(black,(s*W*.988,-ax+arc+.031,.41),(s*W*.99,-ax+arc+.03,B*.835),(s*W*.983,.13,.52))
  doors[si].end('Door_'+('L' if s<0 else 'R'),'Enamel')
  doortrim[si].end('Handle_'+('L' if s<0 else 'R'))
 trim.box(black,(0,0,bottom+.052),(1.67*W,1.88*L,.135),b=.04)
 # sill, wheel wells and flares
 for s in [-1,1]:
  trim.box(black,(s*W*.951,0,bottom+.014),(.094,2*(ax-arc),.097),b=.023)
  shell.beam(white,(s*W*.987,-ax+arc,.32*B),(s*W*.976,ax-arc,.226*B),.044,.077)
  for a in [-1,1]:
   y=a*ax
   path=[]
   for j in range(19):
    ang=pi*max(0,min(16,j-1))/16
    yp=y+arc*cos(ang);zp=R+arc*sin(ang) if j not in (0,18) else bottom
    path.append((s*dims(yp)[0]*.991,yp,zp))
   for u,v in zip(path,path[1:]):
    (trim if truck or i==6 else shell).beam(black if truck or i==6 else white,u,v,.044 if not truck else .086)
   x=s*(W-.111)
   label=('F' if a==1 else 'R')+('L' if s==-1 else 'R')
   pivot=(x,y,R)
   t,disc,rim,alt=Part(),Part(),Part(),Part()
   def cyl(o,c,p,q,r,n=28):
    o.tube(c,(p*s,0,0),(q*s,0,0),r,n=n)
   def circle(u,r):return [(s*u,r*sin(j*pi/18),r*cos(j*pi/18)) for j in range(36)]
   h=tire*.5
   t.loft([circle(u*h,r*R) for u,r in [(-1,.86),(-.89,.97),(-.71,1),(.71,1),(.9,.975),(1,.89),(1,.74)]],rub)
   cyl(t,black,h*.97,h*1.015,.758*R,36)
   cyl(disc,'63727b',h*.96,h*1.035,.585*R)
   disc.box('f64924',(s*h*1.05,.422*R,0),(.023,.093,.167),b=.011)
   cyl(t,'3c4651',h*1.032,h*1.06,.242*R)
   for o,count in [(rim,[4,7,5,6,11,5,8,6,7,15][i]),(alt,12)]:
    o.loft([circle(h*1.05,R*.715),circle(h*1.071,R*.754),circle(h*1.085,R*.687),circle(h*1.05,R*.715)],white,False)
    for k in range(count):
     aa=k*2*pi/count
     for bend in ([-.12,.12] if i in [3,5,6] and o==rim else [.085]):
      o.beam(white,(s*h*1.09,R*.143*sin(aa),R*.143*cos(aa)),(s*h*1.072,R*.718*sin(aa+bend),R*.718*cos(aa+bend)),.031 if count<9 else .016,.023)
    cyl(o,white,h*1.08,h*1.19,R*.16,12)
   cyl(t,black,h*1.19,h*1.208,R*.099,10)
   for o,n,m in [(t,'Wheel_','Tinted'),(rim,'Rim_','Alloy'),(alt,'Sport_','Alloy'),(disc,'Disc_','Alloy')]:o.end(n+label,m,pivot)
 # glazed cabin, distinct pillar rakes
 wr=W*(.763 if truck else .69 if sport else .724)
 wb=W*.855
 def P(s,y,roof=False):return (s*(wr if roof else wb),y*L,H-.036 if roof else dims(y*L)[1]+.02)
 for s in [-1,1]:
  if not roadster:
   sidepane=Part()
   sidepane.quad(glass,P(s,back),P(s,rr,True),P(s,rf,True),P(s,front))
   sidepane.end('Window_'+('L' if s<0 else 'R'),'Glass')
   shell.beam(white,P(s,back),P(s,rr,True),.112,.117)
   if i in [0,1,6,7,8]:
    q=rr*.68
    trim.beam(black,P(s,q),P(s,q+.024,True),.066,.067)
   trim.beam(black,P(s,back),P(s,front),.036)
  shell.beam(white,P(s,front),P(s,rf,True),.055,.052)
  yy=(front-.077)*L
  si=0 if s<0 else 1; suf='L' if s<0 else 'R'
  mirrors[si].beam(black,(s*.845*W,yy,B+.038),(s*W*1.044,yy,B+.116),.043)
  mirrorskin[si].box(white,(s*1.062*W,yy,B+.123),(.208,.135,.101),b=.041)
  mirrors[si].box('839ab0',(s*1.063*W,yy-.067,B+.121),(.154,.014,.065),b=.005)
  mirrorskin[si].end('Mirror_'+suf,'Enamel')
  mirrors[si].end('Stalk_'+suf)

 if not roadster:
  win.quad(glass,P(-1,back),P(1,back),P(1,rr,True),P(-1,rr,True))
  shell.box(white,(0,(rr+rf)*L/2,H-.026),(wr*2+.091,(rf-rr)*L+.087,.085),b=.041)
  if i==5:
   for j in range(7):
    f=.13+.082*j
    trim.box(black,(0,L*(back+f*(rr-back))-.02,B+.047+f*(H-B-.043)),(W*(1.31-f*.14),.088,.036),(.224,0,0))
 else:trim.beam(black,P(-1,rf,True),P(1,rf,True),.05)
 # windscreen transparent area left open for the driver, with tinted header
 win.quad(glass,P(-1,rf,True),P(1,rf,True),V(P(1,rf,True)).lerp(V(P(1,front)),.087),V(P(-1,rf,True)).lerp(V(P(-1,front)),.087))
 if i==8:
  trim.box(black,(0,-L*.6,B+.06),(W*1.59,L*.72,.076),b=.022)
  for s in [-1,1]:shell.box(white,(s*W*.84,-L*.61,B+.09),(.119,L*.73,.127),b=.035)
  for k in range(-6,7):trim.box('353f4e',(k*.122,-L*.6,B+.1),(.044,L*.663,.011))
 if i==7:
  for s in [-1,1]:trim.box(black,(s*.51,-.68,H+.044),(.073,2.56,.085),b=.028)
  trim.tube(black,(0,-L,.966),(0,-L-.224,.966),.39,n=22)
  shell.tube(white,(0,-L-.226,.966),(0,-L-.238,.966),.28,n=22)
 if i in (3,5,6):
  for s in [-1,1]:wing.beam(black,(s*.551,-L*.925,B),(s*.55,-L*.966,B+.186),.049,.084)
  wing.box('202330',(0,-L*.954,B+.188),(1.88*W,.184,.052),b=.015)
  for s in [-1,1]:wingtips.box(white,(s*.93*W,-L*.955,B+.191),(.033,.229,.096),b=.011)
  wing.end("Wing")
  wingtips.end("WingTips","Enamel")
 # front grille, rear valance, plate, blade clusters, diffuser
 for a in [-1,1]:
  z=dims(L*a)[1];y=a*L
  si=1 if a>0 else 0
  bumper=fascia[si]
  fender[si].box(white,(0,y,z*.343),(1.76*W,.139,.106),b=.036)
  for side0 in [-1,1]:
   fender[si].box(white,(side0*W*.852,y-.046*a,z*.5),(.121,.208,.254),b=.047)
  # Lower crossbar behind the detachable apron.
  trim.box('38414d',(0,y-.004*a,z*.47),(1.42*W,.024,.084),b=.011)
  bumper.box(black,(0,y,z*.55),(1.61*W,.066,z*.348),b=.027)
  bumper.box(black,(0,y*.984,bottom), (1.8*W,.195,.071),b=.032)
  for j in range(4):bumper.box('303947',(0,y+.036*a,z*(.432+j*.068)),(1.45*W,.016,.012))
  for s in [-1,1]:
   light=frontlight if a>0 else red;tint='eeffff' if a>0 else 'ff1528'
   trim.box(black,(s*.526*W,y+a*.017,z*.84),(.662*W,.057,.149),b=.026)
   if i in [2,9,4]:
    for j in range(2 if i!=9 else 1):
     pos=s*W*(.698-j*.229)
     trim.tube(alloy,(pos,y,z*.84),(pos,y+a*.077,z*.84),.105,n=18)
     light.tube(tint,(pos,y+a*.078,z*.84),(pos,y+a*.086,z*.84),.079,n=18)
   else:
    for j in range(2 if i in (5,7,1) else 1):
     light.box(tint,(s*W*.551,y+.05*a,z*.826+.053*j),(.573*W,.023,.032 if i==5 else .047),(0,s*.046,0),.009)
    light.box(tint,(s*W*.829,y+.049*a,z*.794),(.033,.024,.097))
   if a<0:
    reverse.box('cad2dc',(s*W*.706,y-.062,z*.656),(.149,.016,.022))
    for j in range(2 if sport or i==2 else 1):
     pos=s*W*(.752-j*.15)
     bumper.tube(alloy,(pos,y,z*.363),(pos,y-.111,z*.363),.067,n=16)
     bumper.tube('070c14',(pos,y-.114,z*.363),(pos,y-.117,z*.363),.051,n=16)
 if i==5:red.box('ff1528',(0,-L-.046,B*.846),(1.25,.021,.017))
 fascia[0].box('eef2de',(0,-L-.057,B*.547),(.405,.029,.119),b=.013)
 for k,num in enumerate([0b111100111001111,0b101101110101101,0b101101010010010,0b100100100100111,0b101111111111101]):
  for z0 in range(15):
   if num & (1<<(14-z0)):fascia[0].box('1b202b',(-.136+.056*k+.014*(z0%3),-L-.074,B*.578-.014*(z0//3)),(.015,.008,.015))
 for s in [-1,1]:
  fascia[0].beam(alloy,(s*.079,-L-.067,B*.942),(0,-L-.067,B*.897),.013)
  fascia[0].beam(alloy,(s*.044,-L-.069,B*.942),(0,-L-.069,B*.918),.01)
 pane=Part()
 pane.quad('526882',P(-1,rf,True),P(1,rf,True),P(1,front),P(-1,front))
 pane.end('Windshield','Glass')
 for k in range(-3,4):fascia[0].box(black,(k*.141,-L+.027,bottom),(.024,.293,.115))
 for j in [-1,1]:
  for start,end,top in [(front+.035,.966,False),(rr,rf,True)]:
   if top and roadster:continue
   for k in range(10):
    def q(n):return L*(start+(end-start)*n/10)
    def z(n):return H+.02 if top else dims(q(n))[1]+.052
    (roofband if top else band).beam('fbefd5',(j*.14,q(k),z(k)),(j*.14,q(k+1),z(k+1)),.193,.012)
 for j,k in enumerate(["Back","Front"]):
  fascia[j].end("Apron_"+k)
  fender[j].end("Bumper_"+k,"Enamel")
 if not roadster:roofband.end("RoofStripe")
 # Glass fractures follow the actual rake of each pane.
 def fracture(name,p0,p1,p2,p3,offset):
  def surface(u,w):
   return V(p0).lerp(V(p1),u).lerp(V(p3).lerp(V(p2),u),w)+V(offset)
  part=Part()
  x=.36+.18*random.random();z=.39+.17*random.random()
  for j in range(12):
   theta=2*pi*j/12+random.random()*.26
   prev=surface(x,z)
   for k in range(1,7):
    step=k*.09
    u=x+step*cos(theta)+random.uniform(-.021,.021)
    w=z+step*sin(theta)*1.29+random.uniform(-.034,.034)
    if not (.006<u<.994 and .01<w<.99):break
    v=surface(u,w)
    part.beam('cbebfc',prev,v,.008 if k<4 else .004)
    if k in [2,4] and j%3!=1:part.beam('accadb',v,surface(min(.99,u+.052),max(.01,w-.071)),.004)
    prev=v
  part.end("Crack_"+name)
 fracture("Front",P(-1,rf,True),P(1,rf,True),P(1,front),P(-1,front),(0,.01,.006))
 if not roadster:
  fracture("Back",P(-1,back),P(1,back),P(1,rr,True),P(-1,rr,True),(0,-.017,.01))
  for s in [-1,1]:fracture("L" if s<0 else "R",P(s,back),P(s,rr,True),P(s,rf,True),P(s,front),(s*.012,0,0))
 # cockpit
 dash=front*L-.252
 cab.box('192332',(0,dash,B+.03),(1.625*W,.424,.171),b=.067)
 cab.box('3e5062',(0,dash-.221,B+.053),(1.546*W,.025,.041))
 for s in [-1,1]:
  cab.box('192432',(s*W*.383,dash-.942,B+.029),(.48,.157,.491),(-.138,0,0),.064)
  cab.box('2e3b4c',(s*W*.383,dash-1.027,H-.147),(.242,.129,.175),b=.049)
 sx=-W*.397
 for j in [-1,1]:
  x=sx+j*.089
  cab.tube('0b1523',(x,dash-.236,B+.111),(x,dash-.261,B+.111),.079,n=22)
  for k in range(11):
   v=k*.47-.65
   cab.box('e4f9f7',(x+.062*cos(v),dash-.268,B+.11+.062*sin(v)),(.009,.011,.01))
  cab.beam('ff5728',(x,dash-.273,B+.11),(x+.048*j,dash-.274,B+.149),.009)
 cab.box('0c1825',(0,dash-.239,B+.064),(.293,.062,.155),b=.025)
 for j in range(3):cab.box('00e7ee',(-.046,dash-.272,B+.107-.033*j),(.132-.033*j,.007,.007))
 def pt(a):return (.178*cos(a),0,.178*sin(a))
 for k in range(24):wheel.tube('151b25',pt(k*pi/12),pt((k+1)*pi/12),.019,n=7)
 for k in [0,pi,1.5*pi]:wheel.beam('404956',(0,0,0),pt(k),.027,.039)
 wheel.box(black,(0,0,0),(.122,.072,.088),b=.023)
 wheel.box(gold,(0,0,.18),(.016,.046,.043))
 wheel.end('Steering','Tinted',(sx,dash-.442,B+.034))
 for o,n,m in [(shell,'Body','Enamel'),(trim,'Trim','Tinted'),(win,'Glass','Glass'),(frontlight,'Lights_Front','Tinted'),(red,'Lights_Rear','Tinted'),(reverse,'Lights_Reverse','Tinted'),(cab,'Interior','Tinted'),(band,'Stripe','Tinted')]:o.end(n,m)
 print(tag,'assembled')
