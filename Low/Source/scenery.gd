extends RefCounted
var land
var batch=SurfaceTool.new()
var mat=ShaderMaterial.new()
var rng=RandomNumberGenerator.new()
var origin:Vector3
var along:Vector3
var out:Vector3
const UP=Vector3.UP
func panel(a,b,c,d):
 var w=a.distance_to(b)
 var h=a.distance_to(d)
 var normal=(c-a).cross(b-a).normalized()
 batch.set_normal(normal)
 for i in [0,1,2,0,2,3]:
  batch.set_uv([Vector2.ZERO,Vector2(w,0),Vector2(w,h),Vector2(0,h)][i])
  batch.add_vertex([a,b,c,d][i])
func box(x,y,z,w,h,d,color,kind=0,tilt=0.):
 var o=origin+along*x+UP*y+out*z
 var a=along*w*.5
 var b=UP*h*.5
 var c=(out+UP*tilt)*d*.5
 batch.set_color(Color(color).srgb_to_linear())
 batch.set_uv2(Vector2(abs(kind),float(kind<0)))
 panel(o-a-b-c,o+a-b-c,o+a+b-c,o-a+b-c)
 panel(o+a-b+c,o-a-b+c,o-a+b+c,o+a+b+c)
 panel(o-a+b-c,o+a+b-c,o+a+b+c,o-a+b+c)
 panel(o-a-b+c,o+a-b+c,o+a-b-c,o-a-b-c)
 panel(o-a-b+c,o-a-b-c,o-a+b-c,o-a+b+c)
 panel(o+a-b-c,o+a-b+c,o+a+b+c,o+a+b-c)
func flush():
 var node=MeshInstance3D.new()
 node.mesh=batch.commit()
 node.material_override=mat
 node.visibility_range_end=340
 land.add_child(node)
 batch=SurfaceTool.new()
 batch.begin(Mesh.PRIMITIVE_TRIANGLES)
func frame(s,side):
 var p=land.sample(0,s)
 var v=(land.sample(0,s+1)-p).normalized()
 origin=land.xyz(p)
 along=Vector3(v.x,0,v.y)
 out=along.cross(UP)*side
 along*=side
func shop(i,style):
 var floors=1+(i*17+i/3)%3 if style!=0 else 1+i%2
 var h=3.7+floors*3.1
 var accent=["7a3025","245451","b78d55","354551","63312c"][i%5]
 var trim="dbc69e"
 box(0,.1,9.3,13.2,.37,7.6,"cbbdab",2)
 box(0,.22,5.62,13.2,.29,.26,"ada695")
 box(0,h*.5-.3,15.2,12.85,h+.6,7.6,["dfd2ad","b18768","cfc9a9","806959"][style],-1 if style==3 else 1)
 for y in [3.55,h-.32,h]:
  box(0,y,11.31,13.04,.21,.56,trim)
 for j in range(-2,3):
  var x=j*2.48
  box(x,1.77,11.29,2.36,2.78,.21,"32251b")
  box(x,1.81,11.14,2.13,2.54,.12,"243338",3)
  box(x,2.56,11.05,2.22,.082,.09,trim)
  box(x,1.78,11.05,.065,2.55,.09,trim)
  for k in floors:
   var y=5.1+k*3.1
   box(x,y,11.31,1.47,2.2,.22,trim)
   box(x,y,11.16,1.25,1.99,.12,"354248",3)
   box(x,y,11.06,.062,2.,.09,trim)
   box(x,y+.24,11.06,1.31,.07,.09,trim)
   box(x,y-1.11,11.14,1.68,.17,.54,trim)
   if style==2:
    for side in [-1,1]:box(x+side*.93,y,11.18,.43,2.,.17,accent)
    box(x,y-1,10.87,1.34,.26,.38,"633526")
    box(x,y-.8,10.88,1.29,.19,.4,"486034")
    for t in 9:box(x+rng.randf_range(-.59,.59),y-.66,10.72,.12,.14,.12,"ce5062")
 for x in [-3.1,3.1]:
  box(x,3.11,10.41,5.97,.12,1.9,accent,0,.39)
  box(x,2.63,9.48,5.98,.24,.1,accent)
  box(x,2.55,9.43,5.97,.045,.04,trim)
 box(0,3.96,11.,6.1,.79,.35,accent)
 var label=Label3D.new()
 label.text=["C A F E","OCEAN  INN","MERCADO","RIVIERA","TALLER","MARINA","BAKERY"][i%7]
 label.font_size=64
 label.pixel_size=.009
 label.modulate=Color("fff0cb")
 label.outline_size=3
 label.position=origin+out*10.79+UP*3.96
 label.basis=Basis(-along,UP,-out)
 label.visibility_range_end=105
 land.add_child(label)
 if style==2 and i==26 and out.z<0:
  box(0,8.,21.,5.,16.,5.,"ded1ac",1)
  box(0,15.85,21.,5.5,.41,5.5,trim)
  box(0,14.4,18.42,1.3,2.1,.24,"302521")
  var tower=MeshInstance3D.new()
  tower.mesh=CylinderMesh.new()
  tower.mesh.radial_segments=8
  tower.mesh.top_radius=.04
  tower.mesh.bottom_radius=3.56
  tower.mesh.height=10.
  tower.mesh.material=preload("res://fleet.gd").mat("37404b")
  tower.position=origin+out*21.+UP*21.
  tower.visibility_range_end=420.
  land.add_child(tower)
  box(0,26.4,21.,.12,2.,.12,"282322")
  box(0,26.7,21.,1.24,.12,.12,"282322")
 if i%2==0:
  box(4,3.95,6.45,.19,7.9,.19,"503c2f")
  box(4,7.44,6.45,.16,.15,2.2,"443529")
  for wire in [-.84,0,.84]:
   for step in 12:
    var t=(step+.5)/12.
    var old_along=along
    along+=UP*((t-.5)*.24)
    var x=4+(t-.5)*26.4
    box(x,7.58-3.1*t*(1.-t)-x*(t-.5)*.24,6.45+wire,2.23,.032,.032,"201e1a")
    along=old_along
 else:
  box(3,2.02,6.61,.12,4,.12,"233133")
  box(3,4.14,6.61,.42,.55,.42,"f7e4ba",5)
  box(3,4.47,6.61,.56,.11,.56,"233133")
 if i%3==0:
  for x in [-4.3,-2.8]:
   box(x,.59,6.65,1.42,.65,.79,"785842")
   var q=origin+along*x+out*6.65
   for a in [0.,1.57]:land.prop("shrub",Vector2(q.x,q.z),.98,a)
  box(1,.54,8.56,2.1,.14,.48,"724934")
  box(1,.88,8.78,2.1,.43,.09,"724934")
  for x in [.18,1.82]:box(x,.41,8.56,.09,.38,.43,"282928")
 if style==3:
  for j in 9:
   var q=origin+out*10.8+along*(5.6+sin(j)*.42)
   var m=Transform3D(Basis(Vector3.UP,along.signed_angle_to(Vector3.RIGHT,UP)).scaled(Vector3(.76,1.4,.76)),q+UP*j*.64)
   var chunk=Vector2i((Vector2(q.x,q.z)/280).floor())
   land.batches["vine"+str(chunk)]=land.batches.get("vine"+str(chunk),["shrub",chunk,[]])
   land.batches["vine"+str(chunk)][2].append(m)
 if style==0 and i%3==0:
  var q=origin+out*6.92-along*.35
  var key="palm"+str(Vector2i((Vector2(q.x,q.z)/280).floor()))
  var chunk=Vector2i((Vector2(q.x,q.z)/280).floor())
  if not land.batches.has(key):land.batches[key]=["palm",chunk,[]]
  land.batches[key][2].append(Transform3D(Basis(UP,i).scaled(Vector3.ONE*rng.randf_range(1.5,2.1)),q))
 if style!=3 and i%3!=1:
  person(-1.65,7.3,i)
  if i%5==0:person(-.84,7.74,i+1)
 if style==2:
  for side in [-1,1]:box(0,h+1.01,15.2+side*2.,13.4,.23,4.2,"753b2b",0,-side*.54)
 if i%4==1:
  var parked=load("res://assets/imported/car0%d.glb"%(1+i%8)).instantiate()
  parked.position=origin+out*7.82+UP*.29
  parked.basis=Basis(out,UP,-along)
  for node in parked.get_children():
   if node is GeometryInstance3D:node.visibility_range_end=95
  land.add_child(parked)
func build(world):
 land=world
 rng.seed=6134
 land.street_material=mat
 mat.shader=preload("res://street.gdshader")
 mat.set_shader_parameter("brick",preload("res://brick_wall_04Diffuse.jpg"))
 mat.set_shader_parameter("old",preload("res://worn_brick_wallDiffuse.jpg"))
 mat.set_shader_parameter("stone",preload("res://cobblestone_pavementDiffuse.jpg"))
 mat.set_shader_parameter("stain",preload("res://fracture.png"))
 batch.begin(Mesh.PRIMITIVE_TRIANGLES)
 foliage()
 palms()
 for style in 4:
  var start=[265,1450,1820,4490][style]
  for side in [-1,1]:
   for j in 23:
    var s=start+j*13.2
    frame(s,side)
    var q=origin+out*12.
    var site=Vector2(q.x,q.z)
    if land.near(site)[3]<10 or land.ocean(site):continue
    shop(j+style*7+side+1,style)
   flush()
 coast()
func foliage():
 var shrub=QuadMesh.new()
 shrub.size=Vector2(2.5,1.63)
 shrub.center_offset=UP*.73
 shrub.material=ShaderMaterial.new()
 shrub.material.shader=preload("res://bush.gdshader")
 shrub.material.set_shader_parameter("leaves",preload("res://thicket.png"))
 land.library["shrub"]=shrub
 for s in range(0,25910,3):
  if (s>250 and s<580) or (s>1440 and s<2135) or (s>4480 and s<4800):continue
  var p=land.sample(0,s)
  var n=(land.sample(0,s+1)-p).normalized().orthogonal()
  for side in [-1,1]:
   var q=p+n*side*rng.randf_range(6.6,10.1)
   if land.ocean(q) or land.near(q)[3]<6.3:continue
   var scale=rng.randf_range(.33,1.34)
   for a in [0.,1.57]: land.prop("shrub",q,scale,a+s)
func coast():
 var stone=ShaderMaterial.new()
 stone.shader=preload("res://crag.gdshader")
 stone.set_shader_parameter("noise_map",preload("res://fracture.png"))
 stone.set_shader_parameter("surface_tex",preload("res://rock_faceDiffuse.jpg"))
 if land.library.has("cliff"):
  var cliff=land.library["cliff"]
  for i in cliff.get_surface_count():cliff.surface_set_material(i,stone)
  var outcrop=SphereMesh.new()
  outcrop.radius=5.6
  outcrop.height=13.8
  outcrop.radial_segments=32
  outcrop.rings=18
  outcrop.material=stone
  land.library["outcrop"]=outcrop
 for s in range(760,1340,4):
  frame(s,1)
  box(0,.52,5.98,.21,1.12,.24,"604131")
  for y in [.69,.87]:box(0,y,5.88,4.12,.17,.11,"9b6343",4)
  box(0,.91,5.85,4.12,.054,.18,"ba9376",4)
  if s%100==0:flush()
  for level in 4:
   var bank=origin-out*(11.2+level*3.1)
   var bank_pos=Vector2(bank.x,bank.z)
   var bank_key="outcrop"+str(Vector2i((bank_pos/280).floor()))
   if land.library.has("outcrop"):
    land.prop("outcrop",bank_pos,.69+level*.33,s)
    var base=land.batches[bank_key][2].back()
    base.origin.y-=3.1
    land.batches[bank_key][2][-1]=base
   var slope=origin-out*(10.3+level*3.1)+along*rng.randf_range(-2.,2.)
   var q=Vector2(slope.x,slope.z)
   var h=level*2.1+rng.randf_range(.12,1.05)
   var key="shrub"+str(Vector2i((q/280).floor()))
   for a in [0.,1.57]:
    land.prop("shrub",q,rng.randf_range(1.7,3.8),s+a)
    var tr=land.batches[key][2].back()
    tr.origin.y+=h
    land.batches[key][2][-1]=tr
  if s%28<13:
   var verge=origin+out*6.72
   for a in [0.,1.57]:land.prop("shrub",Vector2(verge.x,verge.z),rng.randf_range(.59,1.06),s+a)
  for j in 6:
   var q=origin-out*rng.randf_range(7.6,14.)+along*rng.randf_range(-2.,2.)
   for a in [0.,1.57]:land.prop("shrub",Vector2(q.x,q.z),rng.randf_range(1.05,2.48),s+a)
  if land.library.has("outcrop"):
   if s%12==0:
    var rock=origin+out*rng.randf_range(11.,16.)
    var q2=Vector2(rock.x,rock.z)
    land.prop("outcrop",q2,rng.randf_range(.58,.93),s)
    var key="outcrop"+str(Vector2i((q2/280).floor()))
    var placement=land.batches[key][2].back()
    placement.origin.y-=rng.randf_range(5.8,9.2)
    land.batches[key][2][-1]=placement
   for k in [1,2,4]:
    var q=origin-out*(11.+k*8.+rng.randf_range(-2.,6.))
    land.prop("outcrop",Vector2(q.x,q.z),k*rng.randf_range(.62,1.15),s)
 flush()

func person(x,z,i):
 var skin=["975f43","c08460","784530"][i%3]
 var shirt=["d7cbb2","862f24","35485a","374731"][i%4]
 var old=origin
 origin+=along*x+out*z+UP*.29
 for side in [-1,1]:
  oval(Vector3(.065*side,.44,.095*side),Vector3(.155,.85,.155),"27303a")
  oval(Vector3(.098*side,.07,.095*side),Vector3(.26,.12,.17),"241e19")
  oval(Vector3(-.043*side,1.11,.231*side),Vector3(.11,.6,.11),skin)
  oval(Vector3(0,1.31,.221*side),Vector3(.17,.28,.16),shirt)
 oval(Vector3(0,1.11,0),Vector3(.31,.78,.47),shirt)
 oval(Vector3(0,1.59,0),Vector3(.22,.31,.2),skin)
 oval(Vector3(-.027,1.69,0),Vector3(.23,.16,.22),"34251f")
 origin=old
func oval(pos,size,color):
 var center=origin+pos.x*along+UP*pos.y+out*pos.z
 batch.set_color(Color(color).srgb_to_linear())
 batch.set_uv2(Vector2.ZERO)
 for j in 6:
  var dir=along*cos(j*PI/3.)*size.x+out*sin(j*PI/3.)*size.z
  var next=along*cos((j+1)*PI/3.)*size.x+out*sin((j+1)*PI/3.)*size.z
  for k in 4:
   var a=k*PI/4.-PI/2.
   var b=a+PI/4.
   var y=UP*size.y
   panel(center+(dir*cos(a)+y*sin(a))*.5,center+(dir*cos(b)+y*sin(b))*.5,center+(next*cos(b)+y*sin(b))*.5,center+(next*cos(a)+y*sin(a))*.5)
func palms():
 var tree=SurfaceTool.new()
 tree.begin(Mesh.PRIMITIVE_TRIANGLES)
 var src=land.library["palm"]
 var trunk=src.surface_get_arrays(0)
 for idx in trunk[Mesh.ARRAY_INDEX]:
  tree.set_color(Color("614630").srgb_to_linear())
  tree.set_normal(trunk[Mesh.ARRAY_NORMAL][idx])
  tree.add_vertex(trunk[Mesh.ARRAY_VERTEX][idx])
 for i in 17:
  var angle=i*2.4
  var dir=Vector3(cos(angle),0,sin(angle))
  var side=dir.cross(UP)
  var length=rng.randf_range(2.4,3.8)
  var rise=2.6-i*.19
  var root=UP*5.15
  for j in 15:
   var t=j/15.
   var u=(j+1)/15.
   var a=root+dir*t*length+UP*(rise*t+3.2*t*(1.-t))
   var b=root+dir*u*length+UP*(rise*u+3.2*u*(1.-u))
   for k in [-1,1]:
    tree.set_color(Color("627539").lerp(Color("273d23"),rng.randf()).srgb_to_linear())
    tree.set_normal((UP+side*k*.59).normalized())
    var tip=a+(side*k*.48+dir*.43-UP*rng.randf_range(.21,.56))*(.36+sin(t*PI)*.72)
    for v in [a,b,tip]:tree.add_vertex(v)
 var m=tree.commit()
 var leaf=StandardMaterial3D.new()
 leaf.vertex_color_use_as_albedo=true
 leaf.cull_mode=BaseMaterial3D.CULL_DISABLED
 leaf.roughness=.91
 m.surface_set_material(0,leaf)
 land.library["palm"]=m
