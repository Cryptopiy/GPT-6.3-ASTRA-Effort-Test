import os
src=open(os.path.dirname(bpy.data.filepath)+'/tools/models.py').read()
exec(src[:src.index('for obj in list')]+src[src.index('def collection'):src.index('cars=[')])
colors.update(Sea='149896',Blue='236499',Cream='fff0ca',Sand='b78556',Slate='465769',Mint='36DBB5')
for i,n in enumerate(['Pylon','Portal','Balloon','Wheat','Fence','Vine','Hay','Arrow','Pier','Cottage','LampStrip']):
 collection(n)
 for o in list(group.objects):
  if o.get('vela'):D.objects.remove(o,do_unlink=True)
 start()
 if i==0:
  for s in [-1,1]:
   box((s*6.88,0,10),(1.06,1.7,25),'White',-s*.057,'Y')
   box((s*6.26,0,22.5),(1.16,1.81,.5),'Red')
   box((s*6.26,0,22.94),(.33,.4,.49),'Lamp')
   for q in [-1,1]:
    for j in range(1,6):
     a=Vector((s*6.5,0,16+j*1.06));b=Vector((s*6.05,q*(j*6.5+3),.68))
     box((a+b)/2,(.084,.084,(b-a).length),'White',-math.atan2(b.y-a.y,b.z-a.z))
  box((0,0,17),(13,1.39,1.12),'White')
  box((0,0,-1.2),(16,3.1,2.2),'Slate')
 if i==1:
  for s in [-1,1]:
   box((s*8.78,0,2.65),(6.7,2.4,9.7),'Stone')
   box((s*5.8,0,2.45),(1.,3.4,6.4),'Slate')
   box((s*5.12,0,5.04),(.67,3.4,2.32),'Slate',-s*.79,'Y')
   for j in range(5):box((s*5.8,0,.46+j*.72),(1.03,3.44,.33),'Gold')
  box((0,0,7.18),(24.3,2.51,2.93),'Stone')
  box((0,0,6.1),(10,3.41,1.12),'Slate')
  for s in [-1,1]:
   box((s*2.67,0,5.99),(1.42,3.44,.63),'Sea')
   for j in [-1,1]:box((s*2.67+j*.15,0,6),(.09,3.51,.45),'Lamp',j*.79,'Y')
 if i==2:
  rings=[(2,1.01),(5,3.3),(10,6.2),(14,6.7),(17,5.2),(19,2.85),(19.51,.12)]
  for j in range(16):
   def v(k,a):
    z,r=rings[k]
    return (r*cos(a*pi/8),r*sin(a*pi/8),z)
   for k in range(6):
    mesh([v(k,j),v(k,j+1),v(k+1,j+1),v(k+1,j)],[(0,1,2,3)],'Cream' if j%2 else ('Red' if j%4 else 'Gold'))
  box((0,0,.28),(1.53,1.21,1.21),'Wood')
  for s in [-1,1]:box((s*.66,0,1.31),(.05,.06,1.97),'Dark')
  cyl((0,0,1.47),.26,.81,'Lamp')
 if i==3:
  for j in range(11):
   x=sin(j*3.4)*1.59;y=cos(j*2.1)*1.1
   cyl((x,y,.22),.084,.87,'Gold',4,.052)
   cyl((x,y,.77),.143,.45,'Wall',5,.017)
 if i==4:
  for x in [-2.4,2.4]:box((x,0,.45),(.16,.13,1.81),'Wood')
  for z in [.38,.99]:box((0,0,z),(4.93,.12,.16),'Cream')
 if i==5:
  box((0,0,.43),(.17,.19,1.76),'Wood')
  for x in [-.65,0,.65]:
   cyl((x,0,1),.62,1.14,'Leaf',7,.31)
   cyl((x,.32,.73),.15,.35,'Seat',5,.04)
 if i==6:
  cyl((0,0,.65),.83,1.53,'Wall',16,axis='X')
  for x in [-.42,.42]:cyl((x,0,.65),.848,.07,'Wood',16,axis='X')
 if i==7:
  box((0,0,1.4),(.14,.14,3.5),'Rim');box((0,0,2.53),(1.71,.14,1.86),'Dark')
  for j in [-1,1]:box((0,0,2.53+j*.37),(1.14,.18,.38),'Gold',j*.77,'Y')
 if i==8:
  box((0,0,-.61),(13.3,2.72,1.12),'Slate')
  for j in [-1,1]:
   cyl((j*3.48,0,-9),1.2,17.4,'Rim',12,.89)
   box((j*3.48,0,-1.85),(3.53,2.45,1.85),'White',0)
 if i==9:
  box((0,0,1),(9,7,5),'Wall')
  for j in [-1,1]:
   box((0,j*1.86,4.3),(10.8,4.45,.32),'Slate',-j*.49)
   for x in [-2.88,0,2.88]:
    box((x,j*3.51,1.86),(1.36,.19,1.81),'Glass')
    box((x,j*3.63,1.86),(.083,.14,1.86),'White')
  box((2.5,0,4.71),(.84,.88,3.23),'Stone')
 if i==10:
  box((0,0,5.74),(10,.63,.31),'Dark')
  for s in [-1,1]:
   box((s*2.64,0,5.56),(2.57,.44,.16),'Lamp')
   box((s*5.4,0,2.67),(.21,.68,6.01),'Slate')
 end(n)
 export(n)
 for o in group.objects:o.location+=Vector(((i%5)*40,220+(i//5)*82,0))
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
