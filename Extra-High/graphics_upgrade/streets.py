from avenue import *
# Compact saloons for the traffic fleet and parked vehicles.
for k in range(6):
 m=models['Comet' if k==0 else 'Parked'+str(k)]
 color=['647278','c1b399','453735','753d30','c3c6c1','354957'][k]
 def row(z,y,w,h):
  return [v(t*w,y+q*h,z) for t,q in [(-.82,0),(-.98,.11),(-1,.47),(-.966,.82),(-.834,1),(0,1.05),(.834,1),(.966,.82),(1,.47),(.98,.11),(.82,0)]]
 z0=1.94+(k%3)*.14
 hull=[row(z,.181,w,h) for z,w,h in [(-z0,.758,.492),(-z0+.11,.849,.575),(-1.32,.904,.633),(-.851,.905,.683),(.5,.91,.708),(1.322,.924,.714),(z0-.089,.892,.709),(z0,.822,.648)]]
 m.grid(hull,color,'metal',True)
 m.face(hull[0],color,None,-Z,'metal');m.face(hull[-1],color,None,Z,'metal')
 h=1.427+(k%2)*.107
 cabin=[row(z,.762,w,top-.762) for z,w,top in [(-1.12,.813,.878),(-.428,.724,h-.051),(-.189,.726,h),(.602,.741,h-.004),(.82,.737,h-.052),(1.46 if k%2 else 1.38,.817,.923)]]
 m.grid(cabin,'32434b','glass',True)
 m.oval((0,h+.002,.18),(.659,.077,.599),color,'metal',16,6,.45)
 m.box(0,.954,1.536,1.446,.054,.534,color,'metal')
 for dx in [-.54,.54]:
  m.box(dx,.667,z0+.033,.438,.189,.067,'34211c','trim')
  m.box(dx,.685,z0+.073,.386,.092,.032,'b72d1e','glass')
  m.box(dx,.615,z0+.073,.381,.032,.014,'976639','metal')
 m.box(0,.549,z0+.056,1.572,.022,.035,'b6b5b4','metal')
 m.box(0,.479,z0+.098,.431,.129,.034,'dfceaa','trim')
 m.box(0,.601,-z0-.071,.831,.224,.036,'191b1d','trim')
 for g in range(4):m.box(0,.528+.047*g,-z0-.095,.789,.016,.033,'999794','metal')
 m.box(0,.27,0,1.69,.211,3.8,'252422','trim')
 m.rect(v(0,.047,0),X*1.414,Z*(z0+.73),1,'Contact',[(0,0),(1,0),(1,1),(0,1)],Y)
 for s in [-1,1]:
  for top,bot in [(-.35,-1.16),(.236,.252),(.79,1.38)]:
   m.pole((s*.641,h-.013,top),(s*.792,.861,bot),.071 if top>.7 else .037,color,'metal',num=5)
  m.oval((s*.953,.942,-.814),(.113,.066,.084),color,'metal',8,4)
  m.box(0,.347,s*z0,1.693,.152,.148,'30302e','trim')
  m.box(0,.391,s*(z0+.077),1.667,.018,.019,'aeaca6','metal')
  m.box(s*.907,.811,.034,.018,.033,2.22,'303336','trim')
  for p0 in [-.079,.748]:m.box(s*.917,.759,p0,.026,.038,.181,'aea99c','metal')
  m.box(0,.466,s*(z0+.068),.379,.131,.039,'dfd6ad','trim')
  for signx in [-1,1]:
   if s==-1:m.oval((signx*.611,.624,-z0-.05),(.201,.09,.04),'d4d7cf','metal',8,4,.42)
   z=s*1.275
   m.pole((.701*signx,.339,z),(.939*signx,.339,z),.338,'191918','trim',num=15)
   m.pole((.923*signx,.339,z),(.943*signx,.339,z),.211,'94938b','metal',num=12)
   m.pole((.942*signx,.339,z),(.948*signx,.339,z),.146,'2c302e','metal',num=10)
   for a in range(6):
    d=v(0,sin(a*pi/3),cos(a*pi/3))
    o=v(.949*signx,.339,z)
    m.pole(o,o+d*.184,.028,'c4c6be','metal',num=4)
road=np.fromfile(src/'data/road.bin','f').reshape(-1,11)
keys=[];extra=[]
def point(k,d):
 x,y,z,u,q,b=map(float,road[k,:6])
 return v(x-q*d,y+b*d,z+u*d)
def add(name,pos,a=0,size=1,r=0,pitch=0,roll=0):
 if name not in keys:keys.append(name)
 extra.append([keys.index(name),*pos,a,size,r,pitch,roll])
for lo,hi,style in [(5,102,0),(288,349,1),(2781,2861,2),(8074,8156,3)]:
 palm=style==0;main=style==1;bourg=style==2;mill=style==3
 for signx in [-1,1]:
  wires=None
  for k in range(lo,hi+1):
   w=road[k,7]
   if road[k,8] or road[k,10]<18:continue
   j=k-lo+(1 if signx==1 else 0)
   ang=atan2(-road[k,3],-road[k,4])
   a=ang-signx*pi*.5
   s=atan((road[k+1,1]-road[k-1,1])/8)
   walk=3.19 if bourg else 4.12
   def p(d,h=0):return point(k,signx*(w+d))+Y*h
   add('Lane' if bourg else 'Sidewalk',p(.18),a,1.0,0,0,-s*signx)
   if j%3==1 and k+1<=hi and not (palm and j%24==10):
    add('Block%d%d'%(style,(j//3+(3 if signx<0 else 0))%8),p(walk,.076),a,1.,0)
    add('Solid',p(walk+4.19),0,1.,4.7)
   if j%4==0:add('Lantern',p(.79,.18),a,1.,.125)
   if j%5==1 and not mill and not bourg:
    add('Palm' if palm else 'Oak',p(1.025,.207),uni(-pi,pi),uni(.873,1.42) if palm else uni(.77,1.16),.228)
    add('Shrub',p(1.04,.207),uni(-pi,pi),.785)
   if (palm or mill) and j%7==2:
    add('UtilityPole',p(1.12,.2),a,1,.172)
    pt=p(1.12,.2)
    if wires is not None:
     before,prior=wires
     m=models['Cable%d%d%d'%(style,k,signx)]
     add('Cable%d%d%d'%(style,k,signx),before)
     for height,offset in [(9.38,-1.14),(9.38,1.14),(7.87,.84),(7.87,-1.14)]:
      f=v(sin(prior),0,cos(prior))*offset+Y*height
      g=v(sin(a),0,cos(a))*offset+Y*height+pt-before
      q=f
      for t in np.arange(.125,1.01,.125):
       end=(1.-t)*f+t*g-Y*(t*(1.-t)*(3.07+.45*offset))
       m.pole(q,end,.022,'242629','trim',num=4)
       q=end
    wires=pt,a
   if j%7==3:add('Litter',p(.991,.23),a)
   if not mill:
    if j%10==7 and (palm or main or bourg):add('Cafe',p(1.827,.224),a,.87)
    if (j%4==3 or j%9==6) and j%10!=7:
     visitor_key='Walker'+str(random.randrange(8))
     spot=p(uni(1.48,2.1))
     spot[1]=p(.18,.223 if bourg else .2325)[1]
     add(visitor_key,spot,ang+pick([0,pi])+uni(-.37,.37),uni(.949,1.059))
   if mill:
    for _ in range(2):add(pick(['Poppy','Grass','Shrub']),p(uni(.14,1.017),.13),uni(-pi,pi),uni(.37,.80))
    if j%4==0:add('Pine',p(uni(16,28),-.14),uni(-pi,pi),uni(1.62,2.66))
   if j%6==2 and abs(k-11)>2 and (not mill or j%12==2):
    dist=-.964
    if w<6.:dist=-.83
    add('Parked'+str(1+((k+int(signx))%5)),p(dist,.085+.016*(3.-road[k,6])-.006),ang+(pi if signx<0 else 0),.907 if w<6 else 1.,.91,s*signx,atan(road[k,5])*signx)
    for dz in [-1.17,1.17]:add('Solid',p(dist)+v(road[k,3],0,road[k,4])*dz,0,1.,.876)
 if bourg:
  add('Church',point(2822,-22),0.,.986,3.79)
save(models,'avenue')
(out/'blocks.json').write_text(json.dumps(keys))
np.array(extra,'f').tofile(out/'blocks.bin')
print('objects',len(extra))
