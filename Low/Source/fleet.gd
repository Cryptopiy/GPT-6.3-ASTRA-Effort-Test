extends RefCounted
const DATA=[
["Vela GT","A","RWD",284,9.4,1.02,"bcbfc3",4.65,1.95,1.29,-1.25,.96,.48],
["Pico","C","FWD",191,6.2,.98,"ffd534",3.72,1.71,1.53,-1.16,1.63,.81],
["Solano","B","FWD",219,7.3,.96,"b6d5e1",4.85,1.86,1.51,-1.45,1.66,.63],
["Tormenta","A","RWD",267,10.2,.78,"773898",4.96,2.02,1.38,-.94,1.45,.65],
["Brisa","B","RWD",241,8.4,1.1,"10b5aa",4.16,1.82,1.26,-1.32,.98,.62],
["Ion R","S","AWD",338,13.4,1.18,"ff2051",4.55,2.09,1.12,-1.72,.88,.39],
["Lince RS","A","AWD",230,10.8,1.19,"3978ff",4.12,1.84,1.49,-1.16,1.59,.74],
["Mesa","C","AWD",184,5.6,.85,"85954b",4.82,2.03,1.95,-1.43,2.14,.89],
["Cobre","C","AWD",199,6.1,.81,"be612a",5.48,2.1,1.88,-1.38,.47,.83],
["Flor","D","RWD",172,5.3,.92,"ffefc2",3.91,1.65,1.22,-.65,1.01,.71]]
static func mat(c,shine=false):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(c)
 m.roughness=.24 if shine else .78
 m.metallic=.32 if shine else 0
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 return m
static func put(p,m,pos,material):
 var n=MeshInstance3D.new()
 n.mesh=m
 n.position=pos
 n.material_override=material
 p.add_child(n)
 return n
static func box(p,pos,size,m):
 var b=BoxMesh.new()
 b.size=size
 return put(p,b,pos,m)
static var models={}
static func build(i,paint="",finish=0):
 if not models.has(i):models[i]=load("res://assets/imported/car%02d.glb"%i)
 var p=models[i].instantiate()
 for part in p.get_children():
  if part.name.begins_with("Wheel"):part.add_to_group("wheel")
  if not part is MeshInstance3D:continue
  if DisplayServer.get_name()=="headless":continue
  for j in part.mesh.get_surface_count():
   var src=part.mesh.surface_get_material(j)
   if src.resource_name.begins_with("Paint"):
    var m=ShaderMaterial.new()
    m.shader=preload("res://paint.gdshader")
    m.set_shader_parameter("paint_color",Color(paint) if paint!="" else (Color("bcbfc3") if i==0 else src.albedo_color))
    m.set_shader_parameter("offset",part.position)
    m.set_shader_parameter("dirt",preload("res://fracture.png"))
    m.set_shader_parameter("metalness",[.57,.02,.8][finish])
    m.set_shader_parameter("finish",[.2,.84,.26][finish])
    m.set_shader_parameter("end_z",DATA[i][7]*.5)
    part.set_surface_override_material(j,m)
    p.set_meta("paint_shader",m)
   if src.resource_name=="Glazing":
    var tinted=src.duplicate()
    tinted.albedo_color=Color("31424a")
    tinted.roughness=.13
    tinted.metallic=.48
    tinted.cull_mode=BaseMaterial3D.CULL_BACK
    part.set_surface_override_material(j,tinted)
   if src.resource_name=="Stop":
    var lamp=src.duplicate()
    part.set_surface_override_material(j,lamp)
    if part.name.begins_with("Tail"):
     lamp.albedo_color=Color("761524")
     lamp.emission=Color("ad0d14")
     p.set_meta("lamp",lamp)
  if i==0:
   if part.name.begins_with("Wing"):
    part.scale=Vector3(.96,.24,1.15)
    part.position.y=.83
    part.position.z=2.14
    part.material_override=mat("212124",true)
   if part.name.begins_with("Tail"):tail_trim(part)
   if part.name.begins_with("Plate"):
    var tag=Label3D.new()
    tag.text="S  84-17"
    tag.font_size=42
    tag.pixel_size=.00175
    tag.modulate=Color("202020")
    tag.outline_size=0
    tag.position.z=.013
    part.add_child(tag)
    box(part,Vector3(0,0,.009),Vector3(.351,.11,.005),mat("c7b998"))
 return p
# Single draw call per distant traffic vehicle. Preserve the original mesh nearby.
static var proxies={}
static func proxy(node,kind):
 if not proxies.has(kind):
  var data=SurfaceTool.new()
  data.begin(Mesh.PRIMITIVE_TRIANGLES)
  for part in node.get_children():
   if not part is MeshInstance3D:continue
   for j in part.mesh.get_surface_count():
    var src=part.mesh.surface_get_material(j)
    var arrays=part.mesh.surface_get_arrays(j)
    var verts=arrays[Mesh.ARRAY_VERTEX]
    var indices=arrays[Mesh.ARRAY_INDEX]
    var normals=arrays[Mesh.ARRAY_NORMAL]
    var c=src.albedo_color.srgb_to_linear()
    data.set_color(c)
    for k in indices if indices!=null else range(verts.size()):
     data.set_normal(part.basis*normals[k])
     data.add_vertex(part.transform*verts[k])
  data.index()
  var m=data.commit()
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  m.surface_set_material(0,mat)
  proxies[kind]=m
 for child in node.get_children():
  if child is MeshInstance3D:child.visibility_range_end=42.
 var far=MeshInstance3D.new()
 far.mesh=proxies[kind]
 far.visibility_range_begin=42.
 far.visibility_range_end=320.
 far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.add_child(far)

static func bezel(parent,center,w,h,r,width,color):
 var tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var prev=[]
 for j in 37:
  var k=int(j%36/9)
  var a=k*PI*.5+(j%9)*PI/16.
  var dir=Vector3(cos(a),sin(a),0)
  var corner=Vector3((w*.5-r)*[1,-1,-1,1][k],(h*.5-r)*[1,1,-1,-1][k],0)
  var pair=[corner+dir*r,corner+dir*(r-width)+Vector3.BACK*.005]
  if j:
   for v in [prev[0],pair[0],pair[1],prev[0],pair[1],prev[1]]:tool.add_vertex(v)
  prev=pair
 tool.generate_normals()
 put(parent,tool.commit(),center,mat(color,true))
static func tail_trim(part):
 var center=Vector3(0,.625,2.4)-part.position
 bezel(part,center,1.79,.215,.084,.037,"242326")
 bezel(part,center+Vector3.BACK*.002,1.81,.23,.09,.009,"a7a5a0")
 for side in [-1,1]:
  var pos=center+Vector3(side*.554,0,.002)
  bezel(part,pos,.557,.135,.049,.021,"4b1015")
  box(part,pos+Vector3.BACK*.004,Vector3(.012,.111,.008),mat("211a1b"))
  box(part,pos+Vector3(0,-.309,.001),Vector3(.229,.025,.02),mat("821e18",true))
