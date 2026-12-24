extends Node3D
var routes=[]
var grid={}
var batches={}
var mesh=SurfaceTool.new()
func height(p):
 var hills=19*sin(p.x*.003)+13*sin(p.y*.005)+8*sin((p.x+p.y)*.007)
 return lerpf(4+2*sin(p.x*.005),hills,smoothstep(-1500,-790,p.y))+smoothstep(600,1830,p.y)*(116+42*sin(p.x*.004))
func xyz(p,up=0.0):
 return Vector3(p.x,height(p)+up,p.y)
func near(p):
 var best=INF
 var hit=[Vector2.ZERO,Vector2.RIGHT,0,INF,0]
 for r in grid.get(Vector2i((p/64).floor()),[]):
  var q=Geometry2D.get_closest_point_to_segment(p,r[0],r[1])
  var d=p.distance_squared_to(q)
  if d<best:
   best=d
   hit=[q,(r[1]-r[0]).normalized(),r[2],sqrt(d),r[3]+r[0].distance_to(q)]
 if best==INF:
  for id in routes.size():
   var s=routes[id].get_closest_offset(Vector3(p.x,0,p.y))
   var q=sample(id,s)
   var d=p.distance_to(q)
   if d<best:
    best=d
    hit=[q,(sample(id,s+1)-sample(id,maxf(s-1,0))).normalized(),id,d,s]
 return hit
func quad(a,b,c,d,col):
 mesh.set_color(Color(col).srgb_to_linear() if typeof(col)==TYPE_STRING else col)
 for v in [a,b,c,a,c,d]: mesh.add_vertex(v)
func strip(a,b,n,left,right,h,col):
 mesh.set_color(Color(col).srgb_to_linear())
 for x in [[a,left],[a,right],[b,right],[a,left],[b,right],[b,left]]:
  mesh.set_uv(Vector2(x[1],0))
  mesh.add_vertex(xyz(x[0]+n*x[1],h))
func road(points,loop=false):
 var curve=Curve3D.new()
 curve.bake_interval=3
 for i in points.size():
  var p=points[i]
  var pre=points[i-1] if i or loop else p
  var post=points[(i+1)%points.size()] if loop or i+1<points.size() else p
  var u=(pre-p).normalized()*min(125,pre.distance_to(p)*.36)
  var v=(post-p).normalized()*min(125,post.distance_to(p)*.36)
  for t in range(0,10):
   var f=t*.1
   var q=p+u*(1-f)*(1-f)+v*f*f
   curve.add_point(Vector3(q.x,0,q.y))
 curve.add_point(curve.get_point_position(0) if loop else Vector3(points.back().x,0,points.back().y))
 var id=routes.size()
 routes.append(curve)
 var length=curve.get_baked_length()
 print("Route ",id," ",length)
 var a=sample(id,0)
 for i in int(ceil(length/8)):
  var b=sample(id,min(length,(i+1)*8))
  var n=(b-a).normalized().orthogonal()
  var h=.19+id*.023
  strip(a,b,n,-6.4,6.4,h-.06,"ad9470")
  strip(a,b,n,-5.4,5.4,h,"616372" if id<4 else "ae714a")
  if id<4:
   for x in [-5,4.85]: strip(a,b,n,x,x+.15,h+.022,"fff4d5")
   if i%2==0: strip(a,b,n,-.09,.09,h+.03,"ffcf65")
  if i%5==0:
   for k in [-7,7]: prop("beacon" if i%50==0 else "post",a+n*k,1.,-(b-a).angle()-PI/2)
  var cell=Vector2i((a/64).floor())
  for x in range(-2,3):
   for y in range(-2,3):
    var key=cell+Vector2i(x,y)
    if not grid.has(key): grid[key]=[]
    grid[key].append([a,b,id,i*8])
  a=b
  if i%36==35:bake_part()
 bake_part()
func sample(id,s):
 var v=routes[id].sample_baked(s)
 return Vector2(v.x,v.z)
var library={}
var obstacles={}
var chunks={}
var regions=["COSTA AZUL","ALTO PINO","MESA ROJA","VALLE VERDE"]
func region(p):
 if p.y < -1270:return 0
 if p.y > 730:return 1
 if p.x > 530:return 2
 return 3
func ocean(p):
 return p.y < -1870 or (p.y < -1370 and p.x > -775 and p.x < -365)
func ground(p):
 return xyz(p,-32 if ocean(p) else 0)
func prop(kind,p,s=1.,yaw=0.):
 if not library.has(kind):
  var ref=load("res://assets/imported/"+kind+".glb").instantiate()
  library[kind]=ref.get_child(0).mesh
  ref.free()
 var chunk=Vector2i((p/280).floor())
 var key=kind+str(chunk)
 if not batches.has(key):batches[key]=[kind,chunk,[]]
 batches[key][2].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*s),xyz(p)))
 if kind in ["villa","mill","tower","cliff","pine","palm","oak","cactus","fuel"]:
  var cell=Vector2i((p/24).floor())
  if not obstacles.has(cell):obstacles[cell]=[]
  var radius=s*{"villa":5,"fuel":3,"mill":.8,"tower":3,"cliff":5}.get(kind,.3)
  if kind=="villa":obstacles[cell].append([p,0.,Vector2(5.5,3.5)*s,-yaw])
  elif kind=="fuel":
   for k in [-6,0,6]:add_collider(p+Vector2(k,0).rotated(-yaw),.68)
  else:obstacles[cell].append([p,radius])
 if kind in ["gate","arch"]:
  for k in [-6.38,6.38]:add_collider(p+Vector2(k,0).rotated(-yaw),.49)
func add_collider(p,radius):
 var cell=Vector2i((p/24).floor())
 if not obstacles.has(cell):obstacles[cell]=[]
 obstacles[cell].append([p,radius])
func separate(p,item):
 var delta=p-item[0]
 if item.size()>2:
  var local=delta.rotated(-item[3])
  delta-=local.clamp(-item[2],item[2]).rotated(item[3])
 return delta
func flush():
 for batch in batches.values():
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.mesh=library[batch[0]]
  m.instance_count=batch[2].size()
  for j in m.instance_count:m.set_instance_transform(j,batch[2][j])
  var node=MultiMeshInstance3D.new()
  node.multimesh=m
  node.visibility_range_end=915 if batch[0] in ["cliff","tower","mill"] else (215 if batch[0] in ["post","agave","beacon"] else 465)
  node.set_meta("distance",node.visibility_range_end)
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if batch[0] in ["post","beacon","agave"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  add_child(node)
  if not chunks.has(batch[1]):chunks[batch[1]]=[]
  chunks[batch[1]].append(node)
 batches.clear()
var last_chunk=Vector2i(999,999)
func stream(p):
 request_tiles(p)
 var here=Vector2i((p/280).floor())
 if here==last_chunk:return
 last_chunk=here
 for key in chunks:
  var show_chunk=here.distance_squared_to(key)<29
  for obj in chunks[key]:obj.visible=show_chunk
func structure(id,s,kind,offset=0.):
 var p=sample(id,s)
 var f=(sample(id,s+2)-p).normalized()
 prop(kind,p+f.orthogonal()*offset,1.,-f.angle()-PI/2)
func dressing():
 for i in 11600:
  var p=Vector2(randf_range(-2000,2000),randf_range(-1900,2000))
  var zone=region(p)
  if ocean(p) or (zone==2 and i%3) or near(p)[3]<11:continue
  if zone==1 and near(p)[3]>33 and i%7==0:
   prop("cliff",p,randf_range(1.5,4.3))
  else:prop(["palm","pine","cactus","oak"][zone],p,randf_range(.68,1.47),randf()*TAU)
 for i in range(15,25500,14):
  var p=sample(0,i)
  var n=(sample(0,i+2)-p).normalized().orthogonal()
  var q=p+n*randf_range(8.3,14)*(1 if randf()>.5 else -1)
  if region(q) in [0,2] and not ocean(q) and near(q)[3]>7.5:prop("agave",q,randf_range(.65,1.4),randf()*TAU)
 for j in 36:
  var q=sample(0,305+j*14)+Vector2(0,(-1 if j%2 else 1)*12)
  if near(q)[3]>9:prop("palm",q,1.28+sin(j)*.21,j)
 for s in [380,1500,4500,7500,11500,15500,19300,21400]:
  for j in 10:
   var p=sample(0,s+j*29)
   var n=(sample(0,s+j*29+2)-p).normalized().orthogonal()
   var site=p+n*(20 if j%2 else -20)
   if near(site)[3]>12 and not ocean(site):prop("fuel" if j==4 else "villa",site,1.,-n.angle())
 for j in 8:structure(0,370+j*68,"mill",-65)
 structure(0,575,"tower",46)
 for id in routes.size():
  for s in range(500,int(routes[id].get_baked_length()),500):
   structure(id,s,"gate")
 for s in range(17400,17600,5):
  structure(0,s,"arch")
  var p=sample(0,s)
  var q=sample(0,s+5)
  var n=(q-p).normalized().orthogonal()
  for k in [-6.45,6.45]:
   var a=p+n*k
   var b=q+n*k
   quad(xyz(a),xyz(b),xyz(b,7),xyz(a,7),"635965")
  quad(xyz(p-n*6.7,7),xyz(q-n*6.7,7),xyz(q+n*6.7,7),xyz(p+n*6.7,7),"403d48")
 for s in range(770,1320,5):
  var p=sample(0,s)
  var q=sample(0,s+5)
  var n=(q-p).normalized().orthogonal()
  for k in [-6.2,6.2]:
   var a=p+n*k
   var b=q+n*k
   quad(xyz(a,.65),xyz(b,.65),xyz(b,1.02),xyz(a,1.02),"aebcc2")
   quad(xyz(a,-18),xyz(b,-18),xyz(b,.15),xyz(a,.15),"676471")
 var sea=MeshInstance3D.new()
 sea.mesh=PlaneMesh.new()
 sea.mesh.size=Vector2(6200,2900)
 sea.mesh.subdivide_width=540
 sea.mesh.subdivide_depth=320
 sea.position=Vector3(0,-6,-2760)
 sea.mesh.material=water
 add_child(sea)
 structure(0,2210,"ramp")
func _ready():
 materials()
 seed(417)
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var path=[]
 for row in 6:
  var y=-1650+row*660
  var signx=1 if row%2==0 else -1
  for x in [-1600,-820,0,820,1600]:
   path.append(Vector2(x*signx,y+sin(row+x*.004)*130))
 path.append(Vector2(-1890,1500))
 path.append(Vector2(-1890,-1500))
 road(path,true)
 for x in [-1250,-400,510,1370,1550,-850]:
  var line=[]
  for j in 9: line.append(Vector2(x+112*sin(j*1.35+x),-1830+j*456))
  road(line)
 dressing()
 if DisplayServer.get_name()!="headless":preload("res://scenery.gd").new().build(self)
 bake_part()
 flush()
func bake_part():
 mesh.generate_normals()
 var ground=MeshInstance3D.new()
 ground.mesh=mesh.commit()
 ground.material_override=pavement
 ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ground.visibility_range_end=1120
 add_child(ground)
 mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 return ground
func at_crossing(p,id):
 for seg in grid.get(Vector2i((p/64).floor()),[]):
  if seg[2]<id and Geometry2D.get_closest_point_to_segment(p,seg[0],seg[1]).distance_squared_to(p)<95:return true
 return false
var base_mat=ShaderMaterial.new()
var pavement=ShaderMaterial.new()
var street_material
var water=ShaderMaterial.new()
var live={}
var jobs={}
var wanted={}
var detail=true
var geo_center=Vector2i(999,999)
func materials():
 var rng=RandomNumberGenerator.new()
 rng.seed=520
 var im=Image.create(256,256,false,Image.FORMAT_L8)
 for x in 256:
  for y in 256:im.set_pixel(x,y,Color.WHITE*rng.randf())
 im.generate_mipmaps()
 var tex=ImageTexture.create_from_image(im)
 for mat in [base_mat,pavement]:
  mat.shader=preload("res://terrain.gdshader")
  mat.set_shader_parameter("grain",tex)
  mat.set_shader_parameter("road",mat==pavement)
  var urls={"asphalt":"worn_asphaltDiffuse.jpg","relief":"worn_asphaltnor_gl.jpg","grass":"sparse_grassDiffuse.jpg","stone":"cobblestone_pavementDiffuse.jpg","cracks":"fracture.png"}
  for key in urls:
   mat.set_shader_parameter(key,load("res://"+urls[key]))
 water.shader=preload("res://water.gdshader")
 water.set_shader_parameter("surf",preload("res://fracture.png"))
func tile_data(key:Vector2i,box:Array):
 var verts=PackedVector3Array()
 var idx=PackedInt32Array()
 var colors=PackedColorArray()
 var normals=PackedVector3Array()
 var palette=[Color("afac82"),Color("526445"),Color("aa7152"),Color("809754")]
 for j in 31:
  for i in 31:
   var p=Vector2(key)*300+Vector2(i,j)*10.
   verts.append(ground(p))
   var c=palette[region(p)].srgb_to_linear()
   colors.append(c.darkened(.035*sin(p.y*.03)+.055*sin(p.x*.06)))
   normals.append(Vector3(height(p-Vector2.RIGHT)-height(p+Vector2.RIGHT),2,height(p-Vector2.DOWN)-height(p+Vector2.DOWN)).normalized())
   if i<30 and j<30:
    var n=j*31+i
    idx.append_array(PackedInt32Array([n,n+1,n+32,n,n+32,n+31]))
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=verts
 arr[Mesh.ARRAY_INDEX]=idx
 arr[Mesh.ARRAY_COLOR]=colors
 arr[Mesh.ARRAY_NORMAL]=normals
 box.append(arr)
func attach(key,arrays):
 var node=MeshInstance3D.new()
 var m=ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 node.mesh=m
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.material_override=base_mat
 live[key]=node
 add_child(node)
func request_tiles(p):
 var center=Vector2i((p/300.).floor())
 if geo_center==center:return
 geo_center=center
 wanted.clear()
 var radius=3 if detail else 2
 for x in range(-radius,radius+1):
  for y in range(-radius,radius+1):
   var key=center+Vector2i(x,y)
   if key.x < -7 or key.x>6 or key.y < -7 or key.y>6:continue
   wanted[key]=true
   if live.has(key) or jobs.has(key):continue
   var result=[]
   if abs(x)<=1 and abs(y)<=1:
    tile_data(key,result)
    attach(key,result[0])
   else:
    jobs[key]=[WorkerThreadPool.add_task(tile_data.bind(key,result)),result]
 for key in live.keys():
  if not wanted.has(key):
   live[key].queue_free()
   live.erase(key)
func _process(_dt):
 var budget=4
 for key in jobs.keys():
  var job=jobs[key]
  if WorkerThreadPool.is_task_completed(job[0]):
   WorkerThreadPool.wait_for_task_completion(job[0])
   jobs.erase(key)
   if wanted.has(key):
    attach(key,job[1][0])
    budget-=1
    if budget==0:break
func _exit_tree():
 for job in jobs.values():WorkerThreadPool.wait_for_task_completion(job[0])
 jobs.clear()

func quality_mode(enabled):
 detail=enabled
 for key in chunks:
  for node in chunks[key]:
   node.visibility_range_end=node.get_meta("distance")*(1. if enabled else .64)
 geo_center=Vector2i(999,999)
