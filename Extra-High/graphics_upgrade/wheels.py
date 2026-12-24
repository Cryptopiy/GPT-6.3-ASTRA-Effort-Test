from geometry import *
models={}
for s,name in [(-1,'HubL'),(1,'HubR')]:
 m=models[name]=Model()
 def wheel(x,r,n=48):
  return [v(s*x,r*sin(t),r*cos(t)) for t in np.linspace(0,tau,n+1)]
 def lathe(profile,c,mat='rubber',n=48):
  for a,b in zip(profile,profile[1:]):
   m.grid([wheel(*a,n),wheel(*b,n)],c,mat,s>0)
 lathe([(-.139,.186),(-.143,.297),(-.129,.341),(-.11,.353),(-.08,.361),(-.058,.362),(-.055,.349),(-.048,.349),(-.042,.361),(-.004,.361),(0,.353),(.004,.361),(.052,.36),(.055,.351),(.061,.351),(.065,.361),(.1,.356),(.124,.344),(.141,.316),(.142,.278),(.127,.252),(.11,.24)],'1c1c1e')
 lathe([(.139,.301),(.144,.302),(.144,.305),(.14,.306)],'242428')
 lathe([(.135,.249),(.135,.255),(.114,.269),(.104,.265),(.103,.258),(-.079,.246)],'9a9c9b','Chrome')
 lathe([(.113,.234),(.107,.246),(.128,.25)],'524d46','Rim')
 lathe([(.048,.019),(.048,.203),(.052,.217)],'2a2a29','Chrome')
 for j in range(10):
  a=tau*j/10
  n=v(0,sin(a),cos(a));t=v(0,cos(a),-sin(a))
  for signx in [-1,1]:
   p=X*s*.098+n*.034
   q=X*s*.116+n*.149+t*.024*signx
   r=X*s*.12+n*.239+t*.048*signx
   m.pole(p,q,.017,'646668','Rim',.012,num=5)
   m.pole(q,r,.012,'646668','Rim',.01,num=5)
  if j%2==0:
   p=X*s*.137+n*.046
   m.pole(p-X*s*.035,p,.012,'95999a','Chrome',num=6)
  for rr in [.19,.157]:
   p=X*s*.05+n*rr
   m.pole(p-X*s*.008,p,.006,'131314','rubber',num=4)
 m.pole((0,0,0),(s*.128,0,0),.074,'4b4d50','Rim',num=22)
 m.pole((s*.128,0,0),(s*.137,0,0),.033,'191b1d','Chrome',num=19)
save(models,'wheels')
