def sign(m,x,y,z,w,h,j,a=0):
 u=j%2*.5;v=j//2*.125
 d=rotate(a)*w*.5
 p=V(x,y,z)
 m.box(p,(w+.084,h+.084,.14),'443934',a=a)
 for s in [-1,1]:
  q=p+rotate(a+pi/2)*s*.08;e=d*s
  m.face([q-e-up*h/2,q+e-up*h/2,q+e+up*h/2,q-e+up*h/2],'ffffff',9,[(u,v+.125),(u+.5,v+.125),(u+.5,v),(u,v)])
for style in range(4):
 for j in range(5):
  m=model('Town%d%d'%(style,j))
  w=11.94
  h=[7.8,11.3,8.5,7.3][style]+r.choice([-3.1,0,0,0,3.2])
  e=style==2;old=style==3
  trim=r.choice(['cbb799','edd6ae','a99f89','e7dcc8']) if not old else '797265'
  paint=r.choice(['244f50','7d2920','5a4637','243c37','464735','302f36'])
  c,k=[(r.choice(['d6967c','68aa9f','e0b685','efcbba','deedae']),3),(r.choice(['d1b3a5','ffdaa8','ce9167','bca78d']),2),(r.choice(['fff3c9','ffdaa4','dfbb9e']),4 if j%2 else 3),('a39086',2 if j%2 else 6)][style]
  m.box((0,h/2-1,-5.5),(w,h+2,11),c,k)
  for y,W,H,D,col in [(.29,w,.52,.33,trim),(3.75,w,.29,.45,paint),(h-.46,w,.13,.36,trim),(h-.23,w+.17,.21,.65,trim),(h,w+.42,.18,.81,paint)]:
   m.box((0,y,.04),(W,H,D),col)
  for s in [-1,1]:m.box((s*5.73,h*.5,.12),(.42,h,.32),trim,3)
  m.box((3.11,h+.53,-4.41),(.83,2.52,1.4),'d6b7a5',2)
  m.box((3.11,h+1.79,-4.41),(1,.22,1.61),trim)
  if e or old and j%2==0:
   for s in [-1,1]:
    m.face([(-6.42,h,-5.5+s*6.28),(-6.42,h+3,-5.5),(6.42,h+3,-5.5),(6.42,h,-5.5+s*6.28)][::s],'873f28' if e else '635852',5)
    m.face([(s*5.97,h,-11),(s*5.97,h,0),(s*5.97,h+3,-5.5)],c,k)
  for x in [-4.3,-1.47,1.47,4.3]:
   for b in range(int(h/3.38)):
    y=1.69+b*3.35
    W=2.48 if b==0 else 1.24
    H=2.68 if b==0 else 1.98
    m.box((x,y,.084),(W+.21,H+.22,.15),paint if b==0 else trim)
    m.box((x,y,.18),(W,H,.08),'688596' if r.random()<.78 else 'baa582',8)
    for dx in [-1,0,1]:m.box((x+dx*W*.49,y,.24),(.078,H,.072),paint if b==0 else trim)
    m.box((x,y+H*.184,.24),(W,.074,.072),paint if b==0 else trim)
    m.box((x,y-H*.5,.25),(W+.37,.143,.48),trim)
    if b:
     m.box((x,y+H*.5+.145,.21),(W+.34,.162,.29),trim)
     if e:
      for s in [-1,1]:
       m.box((x+s*.984,y,.23),(.51,H,.12),paint,6)
       for l in range(8):m.box((x+s*.984,y-.82+l*.225,.309),(.47,.043,.05),'90725d')
     if (style in [1,2] and r.random()<.75) or old:
      m.box((x,y-H*.5+.09,.47),(W+.02,.25,.36),paint)
      shrub(m,x,y-H*.5+.1,.54,1.23,.57,0 if old else 3,num=3)
    if old and r.random()<.48:
     m.box((x,y,.37),(W,.27,.12),'937055',6)
  if style==1 and j in [0,2,4]:
   for tx in [-3.61,1.46]:
    m.tube((tx,.02,1.75),(tx,.81,1.75),.057,paint)
    m.tube((tx,.81,1.75),(tx,.883,1.75),.49,trim,0,14)
    for dx in [-.73,.73]:
     for dz in [-.211,.211]:
      for xx in [-.175,.175]:m.tube((tx+dx+xx,0,1.75+dz),(tx+dx+xx,.49,1.75+dz),.029,paint)
     m.box((tx+dx,.51,1.75),(.451,.061,.47),paint)
     m.box((tx+dx*1.29,.738,1.75),(.054,.467,.47),paint)
  if not old:
   fabric=r.choice(['7b3423','195750','c79968','76202a','35534c'])
   for i in range(24):
    col=trim if j%2 and i%2 else fabric
    m.box(((i-11.5)*.443,3.11,.94),(.448,.071,1.84),col,tilt=.36)
    m.box(((i-11.5)*.443,2.72,1.79),(.448,.31,.05),col)
  if old:
   for l in range(20):
    y=R(.2,h);x=r.choice([-1,1])*(5.32+.54*sin(y))
    shrub(m,x,y-.55,.51,R(.85,2.24),R(1.02,2.07),0,'7e934f',3)
  sign(m,.12,3.98,.44,4.11,.91,style*4+j%(3 if old else 4))
  if j%2==0 or style==0:
   m.tube((-4.39,5.25,.25),(-4.39,5.25,2.8),.052,'292522')
   sign(m,-4.39,4.68,1.79,2,.81,style*4+j%4,pi*.5)
  for x in ([-5.1] if old else [-5.1,2.94]):
   m.tube((x,.07,1.31),(x,.66,1.31),.26,'92492d',0,10,.39)
   shrub(m,x,.57,1.31,1.01,1.1,0,num=4)
m=model('Church')
m.box((0,8,0),(5,19,5),'eee8bf',4)
for y in [12,16,17.4]:m.box((0,y,0),(5.5,.28,5.5),'bba385')
for i in range(4):
 for d in [-.82,.82]:
  m.box(rotate(i*pi/2)*2.52+rotate(i*pi/2+pi/2)*d+up*14,(.16,2.89,1),'2e2320',a=i*pi/2)
m.tube((0,17.5,0),(0,29,0),3.7,'445362',0,8,.06)
m.box((0,29.52,0),(.09,2,.09),'322622');m.box((0,29.93,0),(1,.1,.11),'322622')
m=model('Pavement')
m.box((0,-.561,0),(6.14,1.092,4.23),'958c86',7)
for i in range(4):m.box((1.13,.055,-1.54+i*1.03),(3.88,.201,1.02),'ae9f8c',3)
m.box((-.763,.077,.04),(.26,.209,4.24),'c1b6ab',3)
m.box((-1.94,-.103,0),(2.28,.222,4.2),'656668',7)
m=model('Utility')
m.tube((0,-.6,0),(0,9,0),.19,'97704f',6,10,.109)
for h in (7.4,8.7):
 m.box((0,h,0),(2.81,.14,.15),'886649',6)
 for x in [-1.22,-.6,.6,1.22]:m.tube((x,h,0),(x,h+.29,0),.073,'394335')
m.tube((.31,6.21,0),(.31,7.19,0),.325,'777678',0,12)
for i in range(6):
 m=model('Walk'+str(i));suit=['795646','eee0c2','215464','7d2c22','787067','799ba2'][i]
 skin=['bf8769','905c42','e4ad85'][i%3]
 for s in [-1,1]:
  a=V(.096*s,.91,0);b=V(.105*s,.5,.122*s+.05);c=V(.11*s,.091,.226*s)
  m.tube(a,b,.105,'343437',end=.091);m.tube(b,c,.09,'343437',end=.056)
  m.box(c+back*.051,(.136,.122,.258),'352820')
  q=V(.193*s,1.398,0);l=V(.25*s,1.17,-.11*s-.038);t=V(.254*s,.91,-.175*s+.044)
  m.tube(q,l,.082,suit,end=.065);m.tube(l,t,.064,skin,end=.041);m.tube(t,t-up*.109,.049,skin)
 m.tube((0,.84,0),(0,1.4,0),.18,suit,end=.211)
 m.tube((0,1.4,0),(0,1.47,0),.211,suit,end=.088)
 m.tube((0,1.458,0),(0,1.612,0),.068,skin)
 m.tube((0,1.521,.045),(0,1.687,0),.072,skin,end=.111)
 m.tube((0,1.673,0),(0,1.769,-.02),.12,'382a23',end=.089)
 m.tube((0,1.73,-.052),(0,1.55,-.075),.091,'382a23',end=.062)
 m.box((0,1.625,.106),(.031,.041,.039),skin)
