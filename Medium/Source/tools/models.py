import bpy,math,os
from mathutils import Vector,Matrix
from math import sin,cos,pi
root=os.path.dirname(bpy.data.filepath)
D=bpy.data
for obj in list(D.objects):
 if obj.name in ['Cube','Light','Camera'] or (obj.get('vela') and obj.users_collection[0].name in ['Corsa','Pico','Linea','Rook','Vento','Flux','Terra','Atlas','Bison','Lido']): D.objects.remove(obj,do_unlink=True)
def collection(n):
 global group
 group=D.collections.get(n)
 if not group:
  group=D.collections.new(n);bpy.context.scene.collection.children.link(group)
colors=dict(Paint='ee4727',Dark='171c29',Rubber='10131a',Glass='244055',Rim='cfdbdf',Tail='ff1438',Lamp='fff4cd',Seat='532f28',Gold='ffb432',Wall='ffe1ac',Roof='bd5033',Wood='774632',Leaf='508747',Shade='236451',Top='95b84b',Bark='6f4431',Red='df3933',White='f8f3df',Stone='987b67',Pine='255950',Flower='ffcd37')
def mat(n):
 m=D.materials.get(n) or D.materials.new(n)
 c=tuple((i/255)**2.2 for i in bytes.fromhex(colors[n]))
 m.diffuse_color=(*c,1);m.roughness=.22 if n in ('Glass','Paint','Rim') else .82
 m.metallic=.45 if n in ('Paint','Rim') else 0
 return m
def start():
 global vs,fs,ms
 vs=[];fs=[];ms=[]
def mesh(v,f,m):
 k=len(vs);vs.extend(v);fs.extend([tuple(i+k for i in face) for face in f]);ms.extend([m]*len(f))
def loft(r,m):
 n=len(r[0]);k=len(r)
 faces=[tuple(range(n)),tuple(reversed(range((k-1)*n,k*n)))]
 for j in range(k-1):
  for i in range(n):
   a=j*n+i;b=j*n+(i+1)%n
   faces.append((a,a+n,b+n,b))
 mesh(sum(r,[]),faces,m)
def box(p,d,m,a=0,axis='X'):
 R=Matrix.Rotation(a,3,axis)
 loft([[Vector(p)+R@Vector((x*d[0]/2,y*d[1]/2,z*d[2]/2)) for x,z in [(-1,-1),(1,-1),(1,1),(-1,1)]] for y in (-1,1)],m)
def cyl(p,r,h,m,n=10,t=None,axis='Z'):
 R=Matrix.Rotation(pi/2,3,'Y' if axis=='X' else 'X') if axis!='Z' else Matrix.Identity(3)
 loft([[Vector(p)+R@Vector((q*cos(2*pi*i/n),q*sin(2*pi*i/n),z)) for i in range(n)] for q,z in [(r,-h/2),(r if t==None else t,h/2)]],m)
def end(n,p=(0,0,0)):
 import bmesh
 me=D.meshes.new(n);me.from_pydata(vs,[],fs);me.update()
 names=list(dict.fromkeys(ms))
 for a in names:me.materials.append(mat(a))
 for f,a in zip(me.polygons,ms):f.material_index=names.index(a)
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(me);bm.free()
 uv=me.uv_layers.new()
 for f in me.polygons:
  a=max(range(3),key=lambda i:abs(f.normal[i]))
  for j in f.loop_indices:
   v=me.vertices[me.loops[j].vertex_index].co
   uv.data[j].uv=(v[(a+1)%3]*.1+.5,v[(a+2)%3]*.1+.5)
 ob=D.objects.new(n,me);group.objects.link(ob);ob.location=p;ob['vela']=True
 start()
def export(n):
 bpy.ops.object.select_all(action='DESELECT')
 for o in group.objects:o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=root+'/assets/imported/'+n+'.glb',use_selection=True,export_yup=True,export_cameras=False,export_animations=False)
start()
cars=[
 ('Corsa',4.48,1.96,1.23,.35,-.74,-.26,.31,.63,.68,7),
 ('Pico',3.7,1.72,1.51,.31,-.96,-.78,.31,.71,.88,5),
 ('Linea',4.72,1.85,1.46,.33,-.72,-.42,.28,.69,.89,8),
 ('Rook',4.98,2.02,1.36,.37,-.85,-.39,.18,.48,.84,5),
 ('Vento',4.83,1.95,1.29,.36,-.85,-.45,.12,.53,.77,10),
 ('Flux',4.56,2.09,1.12,.35,-.56,-.21,.35,.81,.61,6),
 ('Terra',4.12,1.87,1.5,.36,-.95,-.67,.25,.68,.88,6),
 ('Atlas',4.8,2.04,1.93,.43,-.99,-.88,.39,.68,1.12,5),
 ('Bison',5.42,2.1,1.85,.44,-.21,-.17,.37,.64,1.1,8),
 ('Lido',3.95,1.67,1.19,.3,-.49,-.28,.13,.47,.7,12)]
for idx,(name,L,W,H,r,u,v,b,c,h,sp) in enumerate(cars):
 collection(name);l=L/2;w=W/2;lo=r*.55; sporty=idx in (0,4,5);truck=idx in (7,8)
 loose=[]
 def detach(label,first):
  nv,nf=first
  loose.append((label,vs[nv:], [tuple(i-nv for i in f) for f in fs[nf:]], ms[nf:]))
  del vs[nv:];del fs[nf:];del ms[nf:]
 def mark():return len(vs),len(fs)
 def ring(y,width,z,base):
  return [(x*w*width,y*l,q) for x,q in [(-.88,base),(.88,base),(1,base+.12),(.995,z-.09),(.84,z),(-.84,z),(-.995,z-.09),(-1,base+.12)]]
 loft([ring(y,x,h+z,lo) for y,x,z in [(-1,.91,.07),(-.91,1,.13),(-.61,1.02,.15),(0,.966,.095),(.63,1,.11),(.92,.95,-.015 if sporty else .06),(1,.87,-.09 if sporty else .02)]],'Paint')
 box((0,0,lo),(.94*W,L*.99,.105),'Dark')
 def top(y,q,z):return [(-w*q,y*l,h+.07),(w*q,y*l,h+.07),(w*q*.94,y*l,z),(-w*q*.94,y*l,z)]
 if idx!=9:
  loft([top(u,.84,h+.16),top(v,.76,H-.035),top(b,.74,H-.035),top(c,.82,h+.14)],'Glass')

 for s in [-1,1]:
  for y1,y2 in [(u,v),(c,b)]:
   if idx==9 and y1==u:continue
   a=Vector((s*w*.833,y1*l,h+.12));d=Vector((s*w*.71,y2*l,H-.03))
   box((a+d)/2,(.085,.074,(a-d).length),'Paint',-math.atan2(d.y-a.y,d.z-a.z))
  if idx in (1,2,6,7,8):box((s*w*.77,(v+b)*l/2,(h+H)/2),(.06,.105,H-h-.08),'Dark')
  first=mark()
  box((s*w*1.047,(c-.12)*l,h+.19),(.21,.17,.105),'Paint')
  box((s*w*1.047,(c-.12)*l-.088,h+.19),(.17,.012,.075),'Glass')
  detach("Break_Mirror"+("L" if s<0 else "R"),first)
  first=mark()
  box((s*w*.98,0,lo+.08),(.09,L*.44,.12),'Dark')
  detach("Break_Skirt"+("L" if s<0 else "R"),first)
  box((s*w*.974,-.29*l,h-.028),(.03,.21,.034),'Rim')
  box((s*w*.56,-l-.012,lo+.14),(.46,.06,.12),'Dark')
  for off in [-.085,.085]:cyl((s*w*.56+off,-l-.065,lo+.14),.064,.14,'Rim',12,axis='Y');cyl((s*w*.56+off,-l-.14,lo+.14),.05,.01,'Rubber',12,axis='Y')
 first=mark()
 box((0,-l-.018,h-.16),(W*.86,.055,.22),'Dark')
 box((0,-l-.055,h-.19),(.37,.015,.097),'White')
 box((0,-l-.065,h-.19),(.24,.01,.023),'Dark')
 detach("Break_Rear",first)
 first=mark()
 box((0,l,h*.58),(W*.68,.04,.145),'Dark')
 detach("Break_Nose",first)
 if idx in (0,5,6):
  first=mark()
  for s in (-1,1):box((s*.52,-.89*l,h+.23),(.05,.12,.25),'Dark')
  box((0,-.9*l,h+.35),(W,.24,.055),'Dark')
  detach("Break_Wing",first)
 if idx==8:box((0,-.59*l,h+.148),(W*.78,l*.68,.045),'Dark')
 if idx==9:
  mesh([(-w*.71,b*l,H),(.71*w,b*l,H),(.83*w,c*l,h+.11),(-.83*w,c*l,h+.11)],[(0,1,2,3)],'Glass')
  box((0,b*l,H),(1.51*w,.045,.046),'Rim')
 if truck:
  box((0,l+.035,h*.64),(W*.51,.09,.43),'Dark')
  for j in range(-4,5):box((j*.11,l+.09,h*.64),(.035,.025,.34),'Rim')
  box((0,l+.06,lo+.072),(W*.94,.22,.145),'Rim')
  for s in (-1,1):
   box((s*w*.68,l+.03,h-.165),(.37,.076,.2),'Dark')
   box((s*w*.68,l+.08,h-.165),(.29,.045,.158),'Lamp')
   if idx==7:box((s*.59,-.23,H+.055),(.056,L*.53,.064),'Dark')
   if idx==8:box((s*.88,-.59*l,h+.195),(.075,l*.69,.083),'Rim')
 if idx in [0,4,5]:
  for s in (-1,1):
   box((s*w*.68,l+.02,lo+.125),(.33,.1,.14),'Dark')
   box((s*w*.68,l+.08,lo+.125),(.24,.017,.02),'Rim')
   if idx==5:
    for j in range(4):box((s*.56,(-.63-j*.069)*l,h+.154-j*.006),(.53,.06,.026),'Dark')
    box((s*w*.996,-.26*l,h*.73),(.048,.46,.17),'Dark',.23,'X')
   if idx==0:
    for j in range(3):box((s*.43,l*.66+.072*j,h+.105-.015*j),(.28,.048,.018),'Dark',-.18)
   if idx==4:box((s*w*.996,.29*l,h*.86),(.034,.33,.085),'Dark')
  box((0,l+.04,lo),(W*.96,.18,.062),'Dark')
 if idx in (3,9):
  box((0,l+.043,h-.16),(W*.47,.086,.22),'Dark')
  for j in range(3):box((0,l+.094,h-.23+j*.07),(W*.44,.023,.014),'Rim')
  box((0,l+.063,lo+.038),(W*.9,.14,.067),'Rim')
  if idx==3:
   box((0,.54*l,h+.145),(.71,.66,.096),'Dark')

 if idx==6:
  for j in [-3,-1,1,3]:
   cyl((j*.123,l+.07,h-.17),.126,.13,'Dark',16,axis='Y')
   cyl((j*.123,l+.145,h-.17),.103,.027,'Lamp',16,axis='Y')
  box((0,-.2,H+.095),(.56,.42,.11),'White')
  for s in (-1,1):
   box((s*w,0,h*.63),(.03,.81,.344),'White')
   for j in range(3):box((s*w*1.01,.19*j-.22,h*.63),(.032,.096,.347),'Gold',-.32)
 if idx in (1,2):
  box((0,l+.03,h-.166),(.63,.066,.091),'Dark')
  box((0,l+.05,lo+.04),(1.48,.12,.061),'Rim')
 box((0,l+.103,h-.154),(.095,.02,.049),'Gold')
 for s in (-1,1):
  for y in (-.635,.63):
   for j in range(13):
    a=j*pi/12
    box((s*(w+.016),l*y+1.065*r*cos(a),r+1.065*r*sin(a)),(.046,r*.31,.051),'Dark',a+pi/2)
 end('Body')
 for s in (-1,1):
  if idx in (3,9):cyl((s*w*.64,l,h-.15),.11,.09,'Lamp',16,axis='Y')
  else:box((s*w*.61,l,h-.17),(.42,.07,.067),'Lamp')
 end('Lights_Front')
 for s in (-1,1):
  for j in range(2 if sporty else 1):box((s*w*.573,-l-.055,h-.1-j*.072),(w*.52,.034,.038 if sporty else .112),'Tail')
 end('Lights_Rear')
 for s in (-1,1):
  box((s*w*.43,-l*.14,h+.2),(.45,.16,.47),'Seat',.15)
  box((s*w*.43,-l*.14,h+.455),(.26,.16,.15),'Dark')
 box((0,l*.35,h+.08),(W*.8,.27,.14),'Dark')
 box((0,l*.226,h+.107),(1.36,.4,.077),'Dark')
 for x in [-.53,-.33]:
  cyl((x,l*.163,h+.145),.079,.046,'Rim',20,axis='Y')
  cyl((x,l*.15,h+.145),.07,.04,'Dark',20,axis='Y')
  box((x,l*.138,h+.161),(.006,.01,.054),'Gold',.6,'Y')
 end('Interior')
 for i in range(16):
  a=2*pi*i/16;box((.16*sin(a),0,.16*cos(a)),(.068,.032,.032),'Dark',a,'Y')
 box((0,0,0),(.31,.05,.047),'Rim');end('Steering',(-.42,l*.24,h+.21))
 for s,side in [(-1,'L'),(1,'R')]:
  for y,ax in [(.63,'F'),(-.635,'R')]:
   p=(s*(w-.082),y*l,r)
   cyl((0,0,0),r,.265,'Rubber',32,axis='X')
   cyl((s*.136,0,0),r*.74,.018,'Rim',32,axis='X')
   cyl((s*.15,0,0),r*.665,.014,'Dark',32,axis='X')
   for i in range(sp):
    a=2*pi*i/sp;box((s*.169,r*.38*cos(a),r*.38*sin(a)),(.032,r*.62,.043),'Gold' if idx==6 else 'Rim',a)
   cyl((s*.18,0,0),.07,.05,'Dark',12,axis='X')
   end('Wheel_'+ax+side,p)
   cyl((0,0,0),r*.48,.018,'Stone',24,axis='X');end('Disc_'+ax+side,(p[0]+s*.158,p[1],r))
 if idx!=9:
  loft([ring(v,.78,H-.018,H-.108),ring((v+b)/2,.77,H+.038,H-.052),ring(b,.75,H-.018,H-.108)],'Paint')
  if idx==3:
   for s in [-1,1]:box((s*.205,-.235,H+.04),(.25,1.09,.017),'Dark')
  end('Roof')
 for label,verts,faces,mats in loose:
  vs,fs,ms=verts,faces,mats
  center=sum((Vector(q) for q in vs),Vector())/len(vs)
  vs=[Vector(q)-center for q in vs]
  end(label,center)
 export(name)
 for o in group.objects:o.location+=Vector(((idx%5)*5,(idx//5)*8,0))
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
print('Saved',len(D.objects))
