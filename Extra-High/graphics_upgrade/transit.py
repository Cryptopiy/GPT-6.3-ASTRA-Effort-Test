from geometry import *
models=defaultdict(Model)
for name,length,height,hue in [('Van',5.,2.34,'c7c1aa'),('Hauler',7.5,3.29,'684138'),('Bus',9.,3.21,'a8b8b2'),('Utility',5.1,1.89,'454e50'),('Farm',4.,2.4,'777639')]:
 m=models[name]
 l=length/2
 m.rect(v(0,.058,0),X*1.57,Z*(l+.68),1,'Contact',[(0,0),(1,0),(1,1),(0,1)],Y)
 bus=name=='Bus';truck=name=='Hauler';ute=name=='Utility';farm=name=='Farm'
 w=1.09 if truck or bus else .942
 start=-l+.56 if not ute else -l+1.24
 stop=l-.23 if bus else (l-.18 if name=='Van' else -l+2.34)
 m.box(0,.518,0,w*1.77,.346,length-.26,'302e2a','trim')
 m.box(0,.886,0,2*w,.88,length-.135,hue,'metal')
 m.box(0,1.092,0,w*2.013,.09,length-.124,'454944','trim')
 m.box(0,(1.18+height)*.5,(start+stop)/2,w*1.843,height-1.42,stop-start,hue,'metal')
 m.box(0,height-.194,(stop+start)/2,w*1.931,.184,stop-start+.18,'aaa798','metal')
 front=-l+.088
 if truck:
  m.box(0,2.07,1.19,2.23,2.378,length-2.53,'b1a895','metal')
  for s in [-1,1]:
   for i in range(10):m.box(s*1.123,2.12,l-.27-i*.49,.026,2.16,.051,'beb5a4','trim')
   m.box(s*.608,2.14,l-.061,.028,2.01,.047,'534f49','metal')
 if ute:
  m.box(0,1.307,l-.878,1.566,.03,1.56,'303231','trim')
  for s in [-1,1]:m.box(s*.858,1.316,l-.878,.144,.123,1.56,hue,'metal')
 for s in [-1,1]:
  m.box(0,.551,l*s,2.01*w,.251,.193,'292b2a','trim')
  m.box(0,.625,(l+.096)*s,1.965*w,.091,.032,'858885','metal')
  m.box(0,.566,(l+.121)*s,.425,.124,.025,'ded4b3','trim')
  m.box(s*w,1.633,start-.11,.201,.147,.079,'282926','trim')
  m.box(s*w*.758,.838,l-.014,.311,.212,.109,'a92819','metal')
  m.box(s*w*.758,.911,l+.047,.31,.033,.026,'ce9157','trim')
  m.box(s*w*.733,.902,-l+.031,.363,.222,.18,'cecabc','metal')
  if not truck:
   m.box(.392*w*s,(height+1.06)/2,stop+.011,.721*w,height-1.61,.045,'213239','glass')
  n=7 if bus else 2 if ute else 1
  span=(stop-start)/n if name!='Van' else 1.24
  if bus:m.box(s*(w-.04),1.81,0,.065,.874,length-.47,'174540','metal')
  for k in range(n):
   z=start+(k+.5)*span
   m.box(s*.936*w,(height+1.05)*.5,z,.069,height-1.598,span-.071,'19282c','glass')
   m.box(s*.98*w,height-.735,z,.039,.037,span-.053,'867d6a','metal')
  m.box(s*w,1.224,start+1.41,.03,.044,.2,'363432','trim')
  r=.495 if truck or bus or farm else .382
  for z in [l*.666,-l*.66]+([l*.384] if truck else []):
   m.pole((s*w*.727,r,z),(s*(w+.068),r,z),r,'151618','trim',num=16)
   m.pole((s*w,r,z),(s*(w+.076),r,z),r*.605,'90928f','metal',num=12)
   m.pole((s*w,r,z),(s*(w+.081),r,z),r*.317,'343635','metal',num=9)
   m.pole((s*w,r,z),(s*(w+.089),r,z),r*.161,'a5a39a','metal',num=8)
 m.rect(v(0,(height+1.032)/2,start-.141),X*w*.908,Y*(height-1.556)*.5+Z*.13,'293d43','glass')
 m.box(0,.927,front-.071,1.09,.403,.091,'1a1d1b','trim')
 for i in range(5):m.box(0,.782+.074*i,front-.126,1.076,.024,.044,'76736b','metal')
 if bus:
  m.box(0,2.64,front-.039,1.862,.343,.142,'201f1d','trim')
  m.box(0,.822,0,w*2.021,.239,length-.168,'91634e','metal')
save(models,'transit')
