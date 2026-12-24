extends RefCounted
var w
var rng=RandomNumberGenerator.new()
var soil
var rust
var wood
var sidewalk
var roof

func texture(n):
 return load("res://art/"+n+(".png" if n in ["grain","patina","sprig"] else ".jpg"))
func material(n,params):
 var m=ShaderMaterial.new()
 m.shader=load("res://scripts/"+n+".gdshader")
 for k in params:m.set_shader_parameter(k,params[k])
 return m
func standard(hex,tex="",size=1.):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(hex)
 if tex!="":
  m.albedo_texture=texture(tex)
  m.uv1_triplanar=true
  m.uv1_world_triplanar=true
  m.uv1_scale=Vector3.ONE/size
  m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 return m
func setup(world):
 w=world
 rng.seed=47593
 var data={"soil":texture("grass_path_2"),"stone":texture("rock_face"),"bump":texture("rock_face_n"),"pattern":texture("grain")}
 soil=material("landscape",data)
 data.rock=true
 var rock=material("landscape",data)
 var names=["Heath","Sedge","Fan","Grove","Pine","Bluff","Utility","Local0","Local1","Local2","Spire"]
 for i in 8:names.append("Facade"+str(i))
 for n in names:
  var model=load("res://assets/imported/"+n+".glb").instantiate()
  var mesh=model.get_child(0).mesh
  w.library[n]=mesh
  model.free()
  for k in mesh.get_surface_count():
   var mat=mesh.surface_get_material(k)
   mat.vertex_color_use_as_albedo=true
   var idx=["Plaster","Brick","Masonry","Old"].find(mat.resource_name)
   if mat.resource_name=="Leaf":
    mesh.surface_set_material(k,material("canopy",{"leaf":texture("sprig"),"pine":n=="Pine"}))
   elif idx>=0:
    mesh.surface_set_material(k,material("masonry",{"kind":idx,"masonry":texture(["worn_brick_wall","brick_wall_04","stone_brick_wall_001","worn_brick_wall"][idx]),"grain":texture("grain")}))
   elif mat.resource_name=="Crag":mesh.surface_set_material(k,rock)
   elif mat.resource_name=="Pane":
    mesh.surface_set_material(k,material("shop",{"grain":texture("grain")}))
 for key in {"Palm":"Fan","Oak":"Grove","Fir":"Pine","Shrub":"Heath","Grass":"Sedge","Rock":"Bluff"}.keys():
  w.library[key]=w.library[{"Palm":"Fan","Oak":"Grove","Fir":"Pine","Shrub":"Heath","Grass":"Sedge","Rock":"Bluff"}[key]]
 var road=material("paving",{"asphalt_tex":texture("worn_asphalt"),"bump":texture("worn_asphalt_n"),"grain":texture("grain"),"cracks":texture("patina"),"cobble":texture("cobblestone_01")})
 w.asphalt=road
 rust=standard("ca9972","rock_face",.86)
 rust.metallic=.27
 rust.roughness=.58
 wood=standard("997454","worn_brick_wall",.71)
 sidewalk=standard("e3d6c6","cobblestone_01",3.9)
 roof=standard("29282a")
func ocean():
 var bytes=PackedByteArray()
 bytes.resize(w.heights.size())
 for i in bytes.size():bytes[i]=int(clampf(-w.heights[i]*9.,0.,255.))
 var depth=ImageTexture.create_from_image(Image.create_from_data(1025,1025,false,Image.FORMAT_R8,bytes))
 w.water.material_override=material("surf",{"noise_tex":texture("grain"),"coast":depth})
func begin():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 return st
func finish(st,m,dist):
 st.set_smooth_group(-1)
 st.generate_normals()
 var o=w.display_mesh(st,m)
 o.visibility_range_end=dist
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
func beam(st,a,b,width,height):
 var d=a.direction_to(b)
 var s=d.cross(Vector3.UP).normalized()
 if s.length_squared()<.1:s=Vector3.RIGHT
 var u=s.cross(d).normalized()
 var corners=[]
 for v in [s*width+u*height,-s*width+u*height,-s*width-u*height,s*width-u*height]:corners.append(v*.5)
 for j in 4:
  var x=corners[j]
  var y=corners[(j+1)%4]
  w.quad(st,a+x,a+y,b+y,b+x,Color.WHITE)
 w.quad(st,b+corners[0],b+corners[1],b+corners[2],b+corners[3],Color.WHITE)
func district(i):
 if i>=57 and i<=116:return 0
 if i>=132 and i<=178:return 1
 if i>=199 and i<=246:return 2
 if i>=280 and i<=327:return 3
 return -1
func streets():
 var up=Vector3.UP
 var last={}
 var cable=begin()
 var walk=begin()
 for i in range(57,328):
  var kind=district(i)
  if kind<0:continue
  var a=w.point(0,i)+up*.14
  var b=w.point(0,i+1)+up*.14
  for signum in [-1,1]:
   var side=w.side(0,i)*signum
   var next=w.side(0,i+1)*signum
   var yaw=atan2(-side.x,-side.z)
   if w.joins.has(i):continue
   var p=a+side*7.75
   var q=b+next*7.75
   beam(walk,p-up*.089,q-up*.089,4.29,.49)
   if i%3==0:
    var base=a+side*(10.47+.24*sin(i*7.31))
    if w.distances[w.grid(base)]<7.4:continue
    if signum==1 and abs(i-96)<4:continue
    w.add_prop("Facade"+str(kind*2+rng.randi_range(0,1)),base,1.,yaw)
    if i%9==0:
     var panel=MeshInstance3D.new()
     panel.mesh=BoxMesh.new()
     panel.mesh.size=Vector3(3.88,.8,.166)
     panel.material_override=standard(["224742","432021","453729","583431"][kind])
     panel.position=base-side*.58+up*3.54
     panel.rotation.y=yaw
     panel.visibility_range_end=144
     w.add_child(panel)
     var label=Label3D.new()
     label.text=["MARINA","PALMS","BAY  09","DINER","BOOKS","COFFEE","MARKET","BISTRO","FLEURS","GARAGE","MOTEL","POST"][kind*3+(i/9+signum)%3]
     label.position=base-side*.685+up*3.54
     label.rotation.y=yaw
     label.font_size=64
     label.pixel_size=.011
     label.outline_size=16
     label.modulate=Color("ffdda8")
     label.visibility_range_end=92
     w.add_child(label)
   if i%6==0:
    var pole=a+side*6.58
    w.add_prop("Utility" if kind in [0,3] else "Torch",pole,1.,yaw)
    w.sites.append(pole+up*5)
    if kind in [0,3]:
     if last.has(signum) and pole.distance_to(last[signum])<28:
      for x in [-1,0,1]:
       var prev=last[signum]+up*8.53+side*x
       for j in range(1,9):
        var t=j*.125
        var here=last[signum].lerp(pole,t)+up*(8.53-3.1*t*(1.-t))+side*x
        beam(cable,prev,here,.048,.048)
        prev=here
     last[signum]=pole
   if i%6==3 and i%13!=2:w.add_prop(["Fan","Grove","Grove","Grove"][kind],p-up*.1,rng.randf_range(.66,1.09),yaw+i)
   if i%5==1 and kind!=3 and i%6!=3 and i%13!=2:
    w.add_prop("Local"+str(rng.randi_range(0,2)),a+side*8.22+up*.16,rng.randf_range(.92,1.05),yaw+1.3*signum)
   if i%4==0 and kind!=3 and i%6!=0 and i%13!=2:
    w.add_prop("Local"+str((i/4+signum)%3),a+side*9.1+up*.16,1.02,yaw-1.6)
   if kind==3 or i%7==0:w.add_prop("Heath",a+side*9.67,1.,yaw)
   if i%13==2 and i%6!=0:
    var parked=load("res://assets/imported/"+["Pico","Linea","Rook"][i%3]+".glb").instantiate()
    w.add_child(parked)
    parked.position=a+side*6.98+up*.16
    parked.rotation.y=yaw+PI*.5
    for part in parked.get_children():
     part.visibility_range_end=125
     for k in part.mesh.get_surface_count():
      var paint=part.mesh.surface_get_material(k)
      if paint.resource_name=="Paint":
       paint=paint.duplicate()
       paint.albedo_color=Color(["5c2e20","d0cbbb","313942","737972"][i%4])
       part.set_surface_override_material(k,paint)
 w.add_prop("Spire",w.point(0,229)-w.side(0,229)*17,1.27,0.)
 finish(walk,sidewalk,485)
 finish(cable,roof,245)
func nature():
 streets()
 var up=Vector3.UP
 for start in range(0,w.roads[0].size(),60):
  var metal=begin()
  var posts=begin()
  var built=false
  for i in range(start,mini(start+60,w.roads[0].size())):
   var a=w.point(0,i)+up*.14
   var b=w.point(0,i+1)+up*.14
   if district(i)>=0 or (i>1490 and i<1554) or (i>386 and i<480) or w.joins.has(i):continue
   var coast=i<57 or (i>=328 and i<604) or (a.x< -1450 and a.z>1100)
   for s in [-1,1]:
    var x=w.side(0,i)*s
    if w.barrier(0,i) or (coast and s<0):
     built=true
     var h=a+x*5.73
     var k=b+w.side(0,i+1)*s*5.73
     for y in [.56,.71]:
      beam(metal,h+up*y,k+up*y,.122,.145)
     beam(posts,h+x*.14-up*.46,h+x*.14+up*.84,.19,.18)
     var mid=h.lerp(k,.5)+x*.14
     beam(posts,mid-up*.46,mid+up*.84,.19,.18)
    if not coast and i%3!=0:continue
    for j in (5 if coast else 2):
     var p=a.lerp(b,rng.randf())+x*rng.randf_range(5.73,9.3)
     p.y=w.ground(p)-.08
     if w.distances[w.grid(p)]<4.:continue
     w.add_prop("Heath" if j%3==0 else "Sedge",p,rng.randf_range(.66,1.81),rng.randf()*6.)
    if coast and s<0 and i%2==0:
     for j in 3:
      var q=a+x*(11.+j*3.6)
      q.y=w.ground(q)
      if q.y>1.:w.add_prop("Heath",q,1.45+j*.45,i+j)
    if coast and s>0 and i%2==0 and abs(i-38)>5:
     var p=a+x*rng.randf_range(16.,21.)
     p.y=w.ground(p)-1.
     w.add_prop("Bluff",p,rng.randf_range(4.5,7.6),rng.randf()*6.)
     for j in 3:
      var q=a+x*(12.5+j*1.41)
      q.y=w.ground(q)+1.4+j*1.13
      w.add_prop("Heath",q,3.+j*.64,i+j)
     for j in 4:
      var q=a+x*rng.randf_range(8.7,12.6)
      q.y=w.ground(q)
      w.add_prop("Heath",q,rng.randf_range(1.7,3.8),rng.randf()*6.)
  if built:
   finish(metal,rust,350)
   finish(posts,wood,210)
