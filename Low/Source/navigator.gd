extends Node3D
var graph=AStar2D.new()
var turns={}
var path=PackedVector2Array()
var distance=0.
var ribbon=MeshInstance3D.new()
var anchor=-1
var target=-1
func setup(world):
 var cells={}
 for road in world.routes.size():
  var length=world.routes[road].get_baked_length()
  for i in range(0,int(length),8):
   var key=road*100000+i
   var point=world.sample(road,i)
   graph.add_point(key,point)
   if i>0:graph.connect_points(key,key-8)
   if road==0 and i+8>=length:graph.connect_points(key,0)
   var cell=Vector2i((point/10).floor())
   var best=5.98
   var match_id=-1
   for x in range(-1,2):
    for y in range(-1,2):
     for k in cells.get(cell+Vector2i(x,y),[]):
      if k>=road*100000:continue
      var d=graph.get_point_position(k).distance_to(point)
      if d<best:
       match_id=k
       best=d
   if match_id>=0:
    graph.connect_points(key,match_id)
    turns[key]=match_id
    turns[match_id]=key
   if not cells.has(cell):cells[cell]=[]
   cells[cell].append(key)
 add_child(ribbon)
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("59f5d5")
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 ribbon.material_override=mat
 ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func clear_route():
 target=-1
 path.clear()
 ribbon.hide()
func route(world,start,goal):
 var a=graph.get_closest_point(start)
 var b=graph.get_closest_point(goal)
 if anchor==a and target==b:return
 anchor=a
 target=b
 path=graph.get_point_path(a,b)
 distance=0.
 var strip=SurfaceTool.new()
 strip.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(1,path.size()):
  var p=path[i-1]
  var q=path[i]
  distance+=p.distance_to(q)
  if i>34:continue
  var f=(q-p).normalized()
  var n=f.orthogonal()*.56
  var m=(p+q)*.5
  for side in [-1,1]:
   var root=m+n*side
   var tip=m+f*.86
   for v in [root,tip,root-f*.32,root-f*.32,tip,tip-f*.32]:strip.add_vertex(world.xyz(v,.41))
 if path.size()>=2:
  ribbon.mesh=strip.commit()
  ribbon.show()
 else:ribbon.hide()
