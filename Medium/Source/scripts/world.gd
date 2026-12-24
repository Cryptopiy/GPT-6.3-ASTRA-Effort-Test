extends Node3D
var roads:Array=[]
var heights:PackedFloat32Array
var distances:PackedFloat32Array
var cells:Dictionary={}
var batches:Dictionary={}
var library:Dictionary={}
var obstacles:Dictionary={}
var art=preload("res://scripts/art.gd").new()
var surface=StandardMaterial3D.new()
var asphalt=ShaderMaterial.new()
var last=Vector2i(999,999)
var regions=["Costa Azzurra","Val di Sole","Monte Alba","Canyon Rosso"]
var places=[0,0,0,0,0,0]
var chunks:Dictionary={}
var ramp
var water
var ramp_dir
var pending:Dictionary={}
var ready_tiles:Dictionary={}
var jobs_lock=Mutex.new()
var sites=[]
var lights=[]
var birds=[]
var joins={}
var nav=AStar3D.new()
var road_faces=PackedVector3Array()
var rng=RandomNumberGenerator.new()
func region(p:Vector3)->int:
 if p.x < -1080:return 0
 if p.z < -620:return 2
 if p.x > 670:return 3
 return 1
func cell(p:Vector3)->Vector2i:
 return Vector2i(floori(p.x/64),floori(p.z/64))
func grid(p:Vector3)->int:
 return clampi(roundi(p.x/4)+512,0,1024)+1025*clampi(roundi(p.z/4)+512,0,1024)
func ground(p:Vector3)->float:
 var x=clampf(p.x/4+512,0,1023.99)
 var z=clampf(p.z/4+512,0,1023.99)
 var k=int(x)+1025*int(z)
 # Use the same diagonal as tile() so the tyres meet the visible triangle.
 var u=x-int(x)
 var v=z-int(z)
 if u>v:return (1-u)*heights[k]+(u-v)*heights[k+1]+v*heights[k+1026]
 return (1-v)*heights[k]+(v-u)*heights[k+1025]+u*heights[k+1026]
func nearest(p:Vector3)->Array:
 var best=INF
 var ref=[0,0,INF,p]
 var key=cell(p)
 for x in range(-1,2):
  for z in range(-1,2):
   for id in cells.get(key+Vector2i(x,z),[]):
    var a:Vector3=roads[id.x][id.y]
    var d=(a.x-p.x)**2+(a.z-p.z)**2
    if d<best:
     best=d
     ref=[id.x,id.y,sqrt(d),a]
 if best<INF:
  var r=ref[0]
  var i=ref[1]
  var a:Vector3=ref[3]
  var v=direction(r,i)
  var q=a+v*clampf((p-a).dot(Vector3(v.x,0,v.z)),-2.1,2.1)
  ref[2]=Vector2(q.x-p.x,q.z-p.z).length()
  ref[3]=q
 return ref
func point(r:int,i:int)->Vector3:
 return roads[r][posmod(i,roads[r].size()) if r==0 else clampi(i,0,roads[r].size()-1)]
func direction(r:int,i:int)->Vector3:
 return (point(r,i+1)-point(r,i-1)).normalized()
func side(r:int,i:int)->Vector3:
 return direction(r,i).cross(Vector3.UP).normalized()
func width(r:int)->float:return 5.6 if r==0 else (4.8 if r<6 else 3.9)
func add_prop(n:String,p:Vector3,s:float,a:float,solid:float=0):
 var key=Vector3i(floori(p.x/256),floori(p.z/256),library[n].get_instance_id()%10000000)
 if not batches.has(key):batches[key]=[n,[]]
 batches[key][1].append(Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*s),p))
 if solid>0:
  var c=cell(p)
  var radius=solid*s
  var margin=Vector3(radius+2,0,radius+2)
  var lo=cell(p-margin)
  var hi=cell(p+margin)
  for x in range(lo.x,hi.x+1):
   for z in range(lo.y,hi.y+1):
    c=Vector2i(x,z)
    if not obstacles.has(c):obstacles[c]=[]
    obstacles[c].append(Vector4(p.x,p.z,radius,p.y))
func build():
 rng.seed=274
 var f=FileAccess.open("res://data/land.bin",FileAccess.READ)
 heights=f.get_buffer(4202500).to_float32_array()
 distances=f.get_buffer(4202500).to_float32_array()
 for n in ["Palm","Oak","Fir","Cypress","Casa","Mill","Beacon","Rock","Grass","Shrub","Post","Barn","Chevron","Cactus","Station","Fort","Diner","Sloop","Torch","RoadSign","Pylon","Portal","Balloon","Wheat","Fence","Vine","Hay","Arrow","Pier","Cottage","LampStrip"]:
  var model=load("res://assets/imported/"+n+".glb").instantiate()
  library[n]=model.get_child(0).mesh
  model.free()
 for path in JSON.parse_string(FileAccess.get_file_as_string("res://data/roads.json")):
  var a=PackedVector3Array()
  for coords in path:
   var p=Vector3(coords[0],coords[1],coords[2])
   var c=cell(p)
   if not cells.has(c):cells[c]=[]
   cells[c].append(Vector2i(roads.size(),a.size()))
   a.append(p)
  roads.append(a)
 for j in range(1,6):
  var p=[Vector3.ZERO,Vector3(-600,0,250),Vector3(-220,0,-1510),Vector3(1620,0,-420),Vector3(-1530,0,-790),Vector3(-1580,0,680)][j]
  places[j]=nearest_loop(p)
 surface.vertex_color_use_as_albedo=true
 surface.cull_mode=BaseMaterial3D.CULL_DISABLED
 art.setup(self)
 build_graph()
 for r in roads.size():build_road(r)
 var deck=ConcavePolygonShape3D.new()
 deck.backface_collision=true
 deck.set_faces(road_faces)
 solid(deck,Vector3.ONE)
 road_faces.clear()
 var land=HeightMapShape3D.new()
 land.map_width=1025
 land.map_depth=1025
 var values=heights.duplicate()
 for z in values.size():values[z]*=.25
 land.map_data=values
 solid(land,Vector3.ONE*4).position.y=0
 ramp=load("res://assets/imported/Ramp.glb").instantiate()
 add_child(ramp)
 ramp.position=point(6,57)+Vector3.UP*.26
 ramp_dir=direction(6,57)
 ramp.look_at(ramp.position+ramp_dir)
 dress()
 water=MeshInstance3D.new()
 water.mesh=PlaneMesh.new()
 water.mesh.size=Vector2(14000,14000)
 water.material_override=ShaderMaterial.new()
 water.material_override.shader=load("res://scripts/sea.gdshader")
 add_child(water)
 art.ocean()
func nearest_loop(p:Vector3)->int:
 var best=INF
 var i=0
 for j in roads[0].size():
  var d=roads[0][j].distance_squared_to(p)
  if d<best:best=d;i=j
 return i
func quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
 st.set_color(col)
 for v in [a,b,c,a,c,d]:st.add_vertex(v)
func display_mesh(st:SurfaceTool,m:Material):
 var obj=MeshInstance3D.new()
 obj.mesh=st.commit()
 obj.material_override=m
 obj.visibility_range_end=1050
 add_child(obj)
 return obj
func build_road(r:int):
 var w=width(r)
 var up=Vector3.UP
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_normal(up)
 var count=roads[r].size()-(0 if r==0 else 1)
 for i in count:
  var a=point(r,i)+up*(.14+.017*r)
  var b=point(r,i+1)+up*(.14+.017*r)
  var s=side(r,i)
  var t=side(r,i+1)
  var bridge=r==0 and abs(a.z+570)<167 and a.x< -1300
  var tunnel=r==0 and a.x> -420 and a.x< -210 and a.z< -1100 and a.z> -1320
  var heading=atan2(-s.z,s.x)
  if bridge:
   if i%6==0:add_prop("Pier",a,1,heading)
   if i in [410,448]:add_prop("Pylon",a,1,heading)
  if tunnel:
   if i in [1496,1548]:
    add_prop("Portal",a,1,heading)
    for n in [-1,1]:
     for j in 4:
      add_prop("Rock",a+s*n*(13+j*3)+up*(.9+j*.39),2.34+j*.22,heading+j,1.85)
   if i%2==0:
    for j in [-1,1]:
     if i>1499 and i<1546:add_prop("Rock",a+s*j*(10+sin(i))+up*4.5,2.55,heading+i,1.73)
     if i%6==0:add_prop("Fir",a+s*j*7+up*7.5,1.25,heading)
   if i%4==0:add_prop("LampStrip",a,1,heading)
  if r==0 and not tunnel and not bridge and i%5==0:
   var curve=direction(r,i-3).cross(direction(r,i+6)).y
   if absf(curve)>.239:add_prop("Arrow",a+s*signf(curve)*6.6-up*.4,.86,heading+(PI if curve>0 else 0))
  var color=Color("454953") if r<6 else Color("bf9066")
  if bridge:color=Color("86878b")
  st.set_uv(Vector2(1 if r==0 and art.district(i)==2 else 0,0))
  quad(st,a-s*w,b-t*w,b+t*w,a+s*w,color)
  road_faces.append_array(PackedVector3Array([a-s*w,b-t*w,b+t*w,a-s*w,b+t*w,a+s*w]))
  if r==0 and i%91==29 and not bridge and not tunnel:
   add_prop("RoadSign",a+s*7.2-up*.31,1,atan2(-s.z,s.x))
  if r==0 and i%12==0 and (tunnel or bridge or i in range(48,145)):
   var pole=a+s*6.45-up*.16
   add_prop("Torch",pole,1,atan2(s.x,s.z))
   sites.append(pole+up*6-s*1.5)
  var crossing=joins.has(r*10000+i) or joins.has(r*10000+i-1) or joins.has(r*10000+i+1)
  if not crossing and r<6 and i%3==0:quad(st,a-s*.086+up*.024,b-t*.086+up*.024,b+t*.086+up*.024,a+s*.086+up*.024,Color("ffe397"))
  for signum in [-1,1]:
   var x=s*signum
   var y=t*signum
   var h=a+x*w
   var k=b+y*w
   quad(st,h,k,k+y*1.3-up*.53,h+x*1.3-up*.53,Color("afa695"))
   if r<6 and not crossing:
    quad(st,h-x*.46+up*.024,k-y*.46+up*.024,k-y*.3+up*.024,h-x*.3+up*.024,Color("fff8df"))
   if bridge or tunnel:
    quad(st,h-up*2,k-up*2,k+up*(6 if tunnel else .83),h+up*(6 if tunnel else .83),Color("939ba0"))
    quad(st,h+up*.83,k+up*.83,k+y*.4+up*.83,h+x*.4+up*.83,Color.WHITE)
   if i%7==0 and not tunnel and (r!=0 or i>605) and not joins.has(r*10000+i):add_prop("Post",h+x*.56-up*.37,1,0)
   if i%11==0 and r==0 and not bridge and not tunnel:
    var l=h+x*(6+rng.randf()*4)
    l.y=ground(l)-.28
    if distances[grid(l)]>9 and l.y>0 and not (i>31 and i<45 and signum>0):
     add_prop(["Palm","Cypress","Fir","Cactus"][region(l)],l,rng.randf_range(.84,1.68),rng.randf()*6,.25)
  if tunnel:
   quad(st,a-s*w+up*6,b-t*w+up*6,b+t*w+up*6,a+s*w+up*6,Color("575c66"))
   for tsg in [-1,1]:
    var wall=a+s*tsg*5.57
    var edge=b+t*tsg*5.57
    quad(st,wall+up*1.2,edge+up*1.2,edge+up*1.44,wall+up*1.44,Color("efb632"))
    var top_a=8.5+sin((i-1496)*PI/53)*7.2
    var top_b=8.5+sin((i-1495)*PI/53)*7.2
    quad(st,a+up*top_a,b+up*top_b,b+t*tsg*8+up*(top_b-.58),a+s*tsg*8+up*(top_a-.58),Color("7b875a"))
    quad(st,a+s*tsg*8+up*(top_a-.58),b+t*tsg*8+up*(top_b-.58),b+t*tsg*21-up*2,a+s*tsg*21-up*2,Color("737c59"))
  if i%96==95 or i==count-1:
   display_mesh(st,asphalt)
   st=SurfaceTool.new()
   st.begin(Mesh.PRIMITIVE_TRIANGLES)
   st.set_normal(up)
func barrier(r:int,i:int)->bool:
 if r!=0 or i%88>=66 or (i>=1496 and i<=1548) or point(0,i).z>=-820:return false
 for k in range(-4,5):
  if joins.has(i+k):return false
 return true
func solid(shape:Shape3D,stretch:Vector3):
 var body=StaticBody3D.new()
 var col=CollisionShape3D.new()
 col.shape=shape
 col.scale=stretch
 body.add_child(col)
 add_child(body)
 return body
func build_graph():
 for r in roads.size():
  var path=roads[r]
  for i in path.size():
   var id=r*10000+i
   nav.add_point(id,path[i])
   if i:nav.connect_points(id-1,id)
   if r>0:
    var key=cell(path[i])
    for other in cells[key]:
     if other.x>=r:continue
     var a=point(other.x,other.y)
     if path[i].distance_squared_to(a)<12:
      nav.connect_points(id,other.x*10000+other.y)
      joins[id]=other
      joins[other.x*10000+other.y]=Vector2i(r,i)
 nav.connect_points(0,roads[0].size()-1)
 for r in range(1,roads.size()):
  for i in [0,roads[r].size()-1]:
   var j=nearest_loop(point(r,i))
   var id=r*10000+i
   if not nav.are_points_connected(id,j):nav.connect_points(id,j)
   joins[id]=Vector2i(0,j)
   joins[j]=Vector2i(r,i)
func dress():
 var buildings=[]
 for i in 5:
  add_prop("Balloon",Vector3(-1430+126*i,58+sin(i*2.1)*24,492-90*i),1.75,i)
 for i in 5:
  add_prop("Balloon",Vector3(1020-123*i,171+sin(i)*32,860+56*i),1.88,i)
 var farm_rng=RandomNumberGenerator.new()
 farm_rng.seed=44
 for farm in [Vector3(-948,0,660),Vector3(-550,0,414),Vector3(-600,0,110),Vector3(-199,0,1314),Vector3(-322,0,910),Vector3(-830,0,826),Vector3(-234,0,482)]:
  var grape=farm.x< -630
  for j in range(-15,16):
   for k in range(-9,10):
    var q=farm+Vector3(j*(2.1 if grape else 3.1),0,k*3.67)
    if distances[grid(q)]<14:continue
    q.y=ground(q)-.12
    if abs(k)==9:
     if j%2==0:add_prop("Fence",q,1.,0)
    elif not grape and j%7==0 and k%4==0:add_prop("Hay",q,1,farm_rng.randf())
    else:add_prop("Vine" if grape else "Wheat",q,1.15,0)
  var hut=farm+Vector3(60,0,0)
  hut.y=ground(hut)-.45
  if distances[grid(hut)]>12:
   buildings.append(hut)
   add_prop("Cottage",hut,1.14,.4,4.3)
 for data in [[0,38,"Station",1],[0,96,"Diner",1],[0,1210,"Fort",-1],[0,3005,"Station",1],[0,3750,"Diner",-1],[3,335,"Station",1],[0,4210,"Fort",1]]:
  var r=data[0]
  var i=data[1]
  var off=side(r,i)*data[3]
  var p=point(r,i)+off*(44 if data[2]=="Fort" else 18)
  p.y=ground(p)
  buildings.append(p)
  add_prop(data[2],p,1,atan2(off.x,off.z),6 if data[2]!="Fort" else 12)
  if data[2]=="Station":sites.append(p+Vector3.UP*4)
 for j in 18:add_prop("Sloop",Vector3(-1770-90*sin(j*7.2),0,-990+j*140),1.23,j*.31)
 for j in 6:
  var light=OmniLight3D.new()
  light.light_color=Color("ffce83")
  light.omni_range=19
  light.light_energy=4
  light.visible=false
  add_child(light)
  lights.append(light)
 for j in 12:
  var bird=load("res://assets/imported/Gull.glb").instantiate()
  birds.append(bird)
  add_child(bird)
 for j in 53000:
  var p=Vector3(rng.randf_range(-1970,1970),0,rng.randf_range(-2000,2000))
  if distances[grid(p)]<11:continue
  var blocked=false
  for center in buildings:
   if absf(center.x-p.x)<13 and absf(center.z-p.z)<13:blocked=true;break
  if blocked:continue
  p.y=ground(p)-.1
  if p.y<1:continue
  var n=["Palm","Oak","Fir","Rock"][region(p)]
  if j%5==0:n="Shrub"
  if j%2==0:n="Grass"
  if n=="Oak" and j%3==0:n="Cypress"
  if n=="Rock" and j%3==0:n="Cactus"
  add_prop(n,p,rng.randf_range(.6,1.85),rng.randf()*6,.38 if n in ["Fir","Oak","Palm"] else (1.78 if n=="Rock" else 0))
 for center in [Vector3(-1500,0,810),Vector3(-970,0,510),Vector3(-550,0,-860),Vector3(1100,0,350),Vector3(-1400,0,-1050)]:
  for j in 30:
   var p=center+Vector3(j%6*23,0,floori(j/6.0)*24)
   if distances[grid(p)]<16:continue
   if buildings.any(func(a):return Vector2(a.x-p.x,a.z-p.z).length()<18):continue
   p.y=ground(p)-.45
   add_prop("Casa" if j%6 else "Barn",p,1.2,.2,4)
 for j in 10:
  var p=Vector3(-1340+j*48,0,465-j*46)
  p.y=ground(p)
  if distances[grid(p)]>14:add_prop("Mill",p,1,.5,1)
 var beacon=Vector3(-1620,0,778)
 beacon.y=ground(beacon)
 add_prop("Beacon",beacon,1.23,0,4)
 art.nature()
 for pair in batches.values():
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=library[pair[0]]
  mm.instance_count=pair[1].size()
  for j in mm.instance_count:mm.set_instance_transform(j,pair[1][j])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.visibility_range_end=340 if pair[0] in ["Grass","Shrub","Post","Wheat","Vine","Fence"] else 820
  if pair[0] in ["Grass","Shrub","Post","Wheat","Vine","Fence","Sloop","Balloon"]:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if pair[0] in ["Heath","Sedge","Grass","Shrub","Local0","Local1","Local2"]:
   obj.visibility_range_end=136
   obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  elif pair[0] in ["Palm","Fan","Grove","Oak","Fir","Pine","Rock","Bluff"]:obj.visibility_range_end=340
  add_child(obj)
 batches.clear()
func animate(p:Vector3,t:float,night:bool):
 water.material_override.set_shader_parameter("clock",t)
 for i in birds.size():
  var a=t*.21+i*.22
  birds[i].position=Vector3(-1600+64*cos(a),28+sin(a*3+i)*1.6+i*.4,990-100*(i%3)+46*sin(a))
  birds[i].rotation=Vector3(0,-a-PI,sin(a*1.4)*.28)
 var active=0
 if night:
  for site in sites:
   if site.distance_squared_to(p)<18500 and active<lights.size():
    lights[active].position=site
    lights[active].visible=true
    active+=1
 for i in range(active,lights.size()):lights[i].visible=false
func harvest():
 for key in pending.keys():
  if not WorkerThreadPool.is_task_completed(pending[key]):continue
  WorkerThreadPool.wait_for_task_completion(pending[key])
  pending.erase(key)
  jobs_lock.lock()
  var arrays=ready_tiles[key]
  ready_tiles.erase(key)
  jobs_lock.unlock()
  if not chunks.has(key) and (last-key).abs().x<=3 and (last-key).abs().y<=3:install(key,arrays)
  break
func install(key,arrays):
 var obj=MeshInstance3D.new()
 obj.mesh=ArrayMesh.new()
 obj.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 obj.material_override=art.soil
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 obj.visibility_range_end=1010
 add_child(obj)
 chunks[key]=obj
func bake(key):
 var data=tile(key.x,key.y)
 jobs_lock.lock()
 ready_tiles[key]=data
 jobs_lock.unlock()
func _exit_tree():
 for job in pending.values():WorkerThreadPool.wait_for_task_completion(job)
func stream(p:Vector3):
 harvest()
 var center=Vector2i(floori(p.x/256),floori(p.z/256))
 if center==last:return
 last=center
 for c in chunks.keys():
  var span=(center-c).abs()
  if maxi(span.x,span.y)>4:
   chunks[c].queue_free()
   chunks.erase(c)
  else:chunks[c].visible=maxi(span.x,span.y)<=3
 for x in range(max(-8,center.x-3),min(8,center.x+4)):
  for z in range(max(-8,center.y-3),min(8,center.y+4)):
   var key=Vector2i(x,z)
   if chunks.has(key):continue
   if maxi(abs(x-center.x),abs(z-center.y))<=1 or DisplayServer.get_name()=="headless":install(key,tile(x,z))
   elif not pending.has(key):pending[key]=WorkerThreadPool.add_task(bake.bind(key))
func tile(cx:int,cz:int):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for iz in 65:
  for ix in 65:
   var x=cx*256+ix*4
   var z=cz*256+iz*4
   var p=Vector3(x,0,z)
   p.y=heights[grid(p)]
   var color=[Color("8eab56"),Color("73994d"),Color("748967"),Color("d69257")][region(p)]
   if p.y>195:color=Color("d8d7c8")
   if p.y<7:color=Color("efd196")
   var n=.91+.05*sin(x*.17+z*.31)+.05*cos(x*.73-z*.44)+.09*sin(z*.056+x*.02)
   if abs(p.x+900)<410 and z>300:n+=.09*sin(floor((x+.38*z)/23)*4)
   st.set_color(Color(color.r*n,color.g*n,color.b*n))
   st.add_vertex(p)
   if ix and iz:
    var i=iz*65+ix
    for j in [i-66,i-65,i,i-66,i,i-1]:st.add_index(j)
 st.generate_normals()
 return st.commit_to_arrays()
