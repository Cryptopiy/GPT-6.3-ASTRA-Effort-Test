import os
source=open(os.path.dirname(bpy.data.filepath)+'/tools/models.py').read()
exec(source[:source.index('for obj in list')]+source[source.index('def collection'):source.index('cars=[')])
from random import Random
rand=Random(5)
for i,n in enumerate(['Cypress','Palm','Fir','Oak','Casa','Beacon','Mill','Rock','Grass','Post','Shrub','Barn','Chevron','Cactus']):
 collection(n)
 for o in list(group.objects):D.objects.remove(o,do_unlink=True)
 if i in (0,1,2,3):
  cyl((0,0,3),.31,6,'Bark',8,.15)
  if i==0:
   cyl((0,0,3),.64,3,'Pine',8,1.02);cyl((0,0,7.5),1.02,6,'Shade',8,.08)
  if i==1:
   for j in range(13):
    a=j*2.4;d=Vector((cos(a),sin(a),0));s=Vector((-sin(a),cos(a),0));p=Vector((0,0,6));k=p+d*1.32+Vector((0,0,rand.uniform(.2,1.3)))
    mesh([p,k+s*.5,k+Vector((0,0,.22)),k-s*.5,p+d*rand.uniform(2,3.6)+Vector((0,0,rand.uniform(-1.7,.6)))],[(0,1,2),(0,2,3),(1,4,2),(2,4,3),(0,3,4,1)],['Top','Leaf','Shade'][j%3])
  if i==2:
   for j in range(4):cyl((0,0,3.7+j*1.58),2.32-j*.33,4.9,'Pine' if j<2 else 'Shade',9,.045)
  if i==3:
   for j in range(7):
    x,y=cos(j*2.4)*2,sin(j*2.4)*2;z=5+j*.44
    cyl((x,y,z),1.3,2,'Leaf',7,2.48);cyl((x,y,z+1.91),2.48,1.82,'Top' if j%2 else 'Leaf',7,.67)
 if i in (4,11):
  box((0,0,2), (8,6,6),'Wall' if i==4 else 'Red')
  for s in [-1,1]:
   box((0,s*1.67,5.57),(8.9,3.9,.36),'Roof' if i==4 else 'Dark',-s*.42)
   for x in [-2.65,0,2.65]:
    for z in [1.4,3.78]:
     box((x,s*3.03,z),(1.18,.1,1.5),'White');box((x,s*3.1,z),(.97,.1,1.31),'Glass')
   box((s*4.02,0,2),( .1,2.6,4),'Wood')
  box((2,1,6),(.78,.8,2.6),'Wall')
 if i==5:
  for j in range(5):cyl((0,0,2+j*5),4-j*.42,5,['White','Red'][j%2],16,3.58-j*.42)
  for z,r,h,m in [(25,3,.6,'Dark'),(27,1.85,3.5,'Lamp'),(29,2.6,.6,'Red')]:cyl((0,0,z),r,h,m,16)
  cyl((0,0,30),2.6,2,'Red',16,.1)
 if i==6:
  cyl((0,0,17),1.45,36,'White',12,.64)
  cyl((0,1,35),1.2,3,'White',10,axis='Y')
  for j in range(3):
   a=j*pi*2/3+.27;box((10*sin(a),2,35+10*cos(a)),(1.12,.42,20),'White',a,'Y')
 if i==7:
  cyl((0,0,.35),2,2,'Stone',7,1.44);cyl((0,0,1.7),1.44,.7,'Stone',7,.68)
 if i in (8,10):
  for j in range(9):
   q=1 if i==8 else 4
   cyl((rand.uniform(-.6,.6)*q,rand.uniform(-.4,.4)*q,.12*q),.13*q,.61*q,'Flower' if j%4==0 and i==8 else 'Leaf',5,.016*q)
 if i in (9,12):
  box((0,0,.6),(.14,.14,1.3 if i==9 else 3),'White');box((0,0,.94),(.155,.155,.26),'Dark');box((0,0,.96),(.16,.16,.079),'Gold')
  if i==12:
   box((0,0,2),(1.4,.16,1.3),'Gold')
   for s in [-1,1]:box((0,0,2+s*.24),(.77,.17,.2),'Dark',s*.77,'Y')
 if i==13:
  cyl((0,0,1.9),.34,4.4,'Shade')
  for s in [-1,1]:
   box((s*.49,0,1.84+s*.32),(1,.33,.36),'Shade');cyl((s*.87,0,2.56+s*.32),.19,1.68,'Leaf')
 end(n);export(n)
 for o in group.objects:o.location.x=i*12;o.location.y=25
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
