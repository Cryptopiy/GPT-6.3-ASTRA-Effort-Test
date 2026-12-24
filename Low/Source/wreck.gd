extends Node3D

# x front, y rear, z left, w right
var dents=Vector4.ZERO
var pieces=[]
var flying=[]
var sparks=CPUParticles3D.new()
var smoke=CPUParticles3D.new()
var rng=RandomNumberGenerator.new()
var body
var source:Mesh
var size:Vector3
var ruined=false
var last_hit=""

func _ready():
 rng.seed=71
 smoke.emitting=false
 smoke.amount=54
 smoke.lifetime=2.1
 smoke.direction=Vector3.UP
 smoke.spread=21
 smoke.initial_velocity_min=.6
 smoke.initial_velocity_max=1.45
 smoke.gravity=Vector3(.43,.9,.13)
 smoke.local_coords=false
 smoke.mesh=SphereMesh.new()
 smoke.mesh.radius=.43
 smoke.mesh.height=.74
 smoke.mesh.radial_segments=7
 smoke.mesh.rings=4
 var m=StandardMaterial3D.new()
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.vertex_color_use_as_albedo=true
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 smoke.mesh.material=m
 smoke.color_ramp=Gradient.new()
 smoke.color_ramp.offsets=PackedFloat32Array([0,.21,.67,1])
 smoke.color_ramp.colors=PackedColorArray([Color(.45,.27,.15,.31),Color(.078,.07,.072,.51),Color(.16,.16,.17,.26),Color(.22,.22,.24,0)])
 smoke.scale_amount_curve=Curve.new()
 smoke.scale_amount_curve.add_point(Vector2(0,.2))
 smoke.scale_amount_curve.add_point(Vector2(1,1.))
 smoke.scale_amount_max=1.8
 add_child(smoke)
 sparks.emitting=false
 sparks.one_shot=true
 sparks.amount=65
 sparks.lifetime=.54
 sparks.explosiveness=.94
 sparks.spread=68
 sparks.initial_velocity_min=2.1
 sparks.initial_velocity_max=11.
 sparks.gravity=Vector3.DOWN*14.
 sparks.mesh=BoxMesh.new()
 sparks.mesh.size=Vector3(.035,.038,.088)
 var hot=StandardMaterial3D.new()
 hot.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 hot.albedo_color=Color("ffc146")
 sparks.mesh.material=hot
 add_child(sparks)

func bind(g):
 clear_debris()
 pieces.clear()
 var d=g.Fleet.DATA[g.index]
 size=Vector3(d[8]*.5,d[9],d[7]*.5)
 for node in g.car.get_children():
  if not node is MeshInstance3D:continue
  var part=String(node.name).get_slice("_",0)
  if part.begins_with("Body"):
   body=node
   source=node.mesh
  else:
   if part.begins_with("Wheel"):part="Wheel"
   pieces.append([node,part,node.transform])
 if g.damage==0.:dents=Vector4.ZERO
 ruined=g.damage>=1.
 if g.damage>0.:apply(g,false)

func clear_debris():
 for item in flying:item[0].queue_free()
 flying.clear()
 sparks.emitting=false
 sparks.restart()
 sparks.emitting=false
 smoke.emitting=false
 smoke.restart()
 smoke.emitting=false

func restore(g,state,dead):
 clear_debris()
 if state!=dents or dead!=ruined:
  dents=state
  ruined=dead
  apply(g,false)


func strike(g,amount,direction):
 var f=Vector2.from_angle(g.angle)
 if direction.length_squared()<.001:direction=f
 var side=direction.dot(-f.orthogonal())
 var fore=direction.dot(f)
 var zone=(0 if fore>0 else 1) if absf(fore)>=absf(side) else (3 if side>0 else 2)
 if amount>8.:
  var radius=size.z if zone<2 else size.x
  sparks.global_position=g.car.global_position+Vector3(direction.x*radius,.39,direction.y*radius)
  sparks.direction=Vector3(direction.x,.68,direction.y)
  sparks.restart()
  sparks.emitting=true
 last_hit=["FRONT","REAR","LEFT","RIGHT"][zone]
 var intensity=clampf((amount-2.)*.0105,.012,.83)
 dents[zone]=minf(1.,dents[zone]+intensity)
 if absf(fore)>.37 and absf(side)>.37:
  var adjacent=(3 if side>0 else 2) if zone<2 else (0 if fore>0 else 1)
  dents[adjacent]=minf(1.,dents[adjacent]+intensity*.42)
 ruined=g.damage>=1.
 apply(g,true)

func warp(v:Vector3):
 var axis=absf(v.z)/size.z
 var face=(dents.x if v.z<0 else dents.y)*smoothstep(.29,1.,axis)
 var lateral=(dents.z if v.x<0 else dents.w)*smoothstep(.24,1.,absf(v.x)/size.x)
 var ripple=sin(13.*v.x+v.z*6.)*.064+cos(v.z*17.-v.y*15.)*.051
 v.z-=signf(v.z)*face*(size.z*.29+ripple)
 v.x-=signf(v.x)*lateral*(size.x*.39+ripple)
 v.y+=(face+lateral)*(ripple+.08*sin(axis*7.))
 if ruined:
  v.x*=.93
  v.z*=.79
  v.y=v.y*.61+.045*sin(v.z*8.+v.x*13.)
 return v

func crush_mesh():
 if dents==Vector4.ZERO and not ruined:
  body.mesh=source
  return
 var model=ArrayMesh.new()
 for i in source.get_surface_count():
  var arrays=source.surface_get_arrays(i)
  var vertices=arrays[Mesh.ARRAY_VERTEX]
  for k in vertices.size():vertices[k]=warp(vertices[k])
  arrays[Mesh.ARRAY_VERTEX]=vertices
  model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  model.surface_set_material(i,source.surface_get_material(i))
 body.mesh=model

func apply(g,launch):
 crush_mesh()
 for piece in pieces:
  var node=piece[0]
  var part=piece[1]
  var origin=piece[2]
  var p=origin.origin
  var local=dents.z if p.x<0 else dents.w
  var end=dents.x if p.z<0 else dents.y
  var worst=maxf(maxf(dents.x,dents.y),maxf(dents.z,dents.w))
  var broken=ruined
  match part:
   "Nose":broken=ruined or dents.x>=.39
   "Tail":broken=ruined or dents.y>=.39
   "Plate":broken=ruined or dents.y>=.17
   "Wing":broken=ruined or dents.y>=.28
   "MirrorL","MirrorR":broken=ruined or local>=.135 or dents.x>=.68
   "SillL","SillR":broken=ruined or local>=.36
   "Hood":broken=ruined or dents.x>=.56
   "Windows":broken=ruined or worst>=.62
   "Roof":broken=ruined or maxf(dents.z,dents.w)>=.91
   "Wheel":broken=ruined and (p.z<0 or p.x<0)
  if broken and node.visible and launch:
   if part=="Windows":shatter(g,p)
   else:throw_part(g,node,part)
  node.visible=not broken
  if broken or part=="Wheel":continue
  node.transform=origin
  if part in ["Nose","Tail","Plate","Wing","Hood","MirrorL","MirrorR","SillL","SillR"]:
   node.position=warp(p)
   node.rotation.z+=.24*(local+end)*signf(p.x+.01)
   node.rotation.x+=(-.83 if part=="Hood" else .32)*end
  elif part in ["Roof","Windows"]:
   node.scale.x=1.-.18*(dents.z+dents.w)
   node.position.x=(dents.z-dents.w)*.14
 g.headlights.visible=dents.x<.39 and not ruined and (g.hour<8 or g.hour>16 or g.weather!=0)
 g.paint_state=-1.

func throw_part(g,node,part):
 var obj=MeshInstance3D.new()
 obj.mesh=node.mesh
 for j in node.mesh.get_surface_count():
  obj.set_surface_override_material(j,node.get_surface_override_material(j))
 add_child(obj)
 obj.global_transform=node.global_transform
 fling(g,obj,.31 if part=="Wheel" else .095)
func shatter(g,p):
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("92c8df")
 mat.metallic=.68
 mat.roughness=.15
 for i in 18:
  var obj=MeshInstance3D.new()
  obj.mesh=BoxMesh.new()
  obj.mesh.size=Vector3(rng.randf_range(.04,.18),.017,rng.randf_range(.07,.22))
  obj.material_override=mat
  add_child(obj)
  obj.global_position=g.car.to_global(p+Vector3(rng.randf_range(-.65,.65),.06,rng.randf_range(-.7,.7)))
  fling(g,obj,.026)
func fling(g,obj,radius):
 var v=(obj.position-g.car.position).normalized()*rng.randf_range(2.,5.)
 v+=Vector3(g.vel.x,0,g.vel.y).limit_length(28)*.29
 v.y=rng.randf_range(3.,7.4)
 var spin=Vector3(rng.randf_range(-7,7),rng.randf_range(-8,8),rng.randf_range(-6,6))
 flying.append([obj,v,spin,radius,0.])
func advance(g,dt):
 smoke.emitting=g.damage>=.54 or dents.x>.51
 if smoke.emitting:
  smoke.global_position=g.car.to_global(Vector3(.13,.62,-size.z*.53))
  smoke.speed_scale=1. if ruined else .79
 for i in range(flying.size()-1,-1,-1):
  var a=flying[i]
  var node=a[0]
  a[4]+=dt
  if a[4]>9.:
   node.queue_free()
   flying.remove_at(i)
   continue
  a[1].y-=dt*12.5
  node.position+=a[1]*dt
  node.rotation+=a[2]*dt
  var ground=g.land.height(Vector2(node.position.x,node.position.z))+.27+a[3]
  if node.position.y<ground:
   node.position.y=ground
   a[1]*=Vector3(.76,-.34,.76)
   a[2]*=.73
