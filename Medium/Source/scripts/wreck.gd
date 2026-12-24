extends RefCounted
# Front, rear, left, right. Damage always starts from immutable factory meshes.
var zones=Vector4.ZERO
var debris=[]
var missing=0
var smoke
func bind(c):
 for p in c.model.get_children():
  if not p.has_meta("factory"):p.set_meta("factory",p.mesh)
 if smoke==null:
  smoke=CPUParticles3D.new()
  smoke.emitting=false
  smoke.amount=36
  smoke.lifetime=1.9
  smoke.direction=Vector3.UP
  smoke.gravity=Vector3(.24,.58,.18)
  smoke.initial_velocity_min=.65
  smoke.initial_velocity_max=1.6
  smoke.scale_amount_min=.22
  smoke.scale_amount_max=.52
  smoke.scale_amount_curve=Curve.new()
  smoke.scale_amount_curve.max_value=3
  smoke.scale_amount_curve.add_point(Vector2(0,.42))
  smoke.scale_amount_curve.add_point(Vector2(1,2.8))
  smoke.color_ramp=Gradient.new()
  smoke.color_ramp.colors=PackedColorArray([Color(.14,.14,.15,.74),Color(.34,.34,.35,0)])
  smoke.mesh=SphereMesh.new()
  smoke.mesh.radial_segments=8
  smoke.mesh.rings=4
  var mat=StandardMaterial3D.new()
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.vertex_color_use_as_albedo=true
  smoke.mesh.material=mat
  c.add_child(smoke)
 restore(c,0,Vector4.ZERO,true)
func clear():
 for d in debris:d.node.queue_free()
 debris.clear()
func restore(c,value,z,force=false):
 if not force and c.damage==value and zones==z:return
 clear()
 c.damage=value
 zones=z
 refresh(c,false)
 smoke.restart()
 smoke.emitting=c.damage>=.6
func hit(c,kmh,dir):
 if kmh<=10 or c.damage>=1:return
 var n=c.basis.inverse()*dir
 var amount=clampf((kmh-10)/205.,.01,1.)
 var weights=Vector4(maxf(-n.z,0),maxf(n.z,0),maxf(-n.x,0),maxf(n.x,0))
 zones=(zones+weights.normalized()*amount*1.58).clamp(Vector4.ZERO,Vector4.ONE)
 c.damage=minf(1,c.damage+amount)
 refresh(c,true)
func bend(q:Vector3,z:Vector4,dead:bool):
 var end=smoothstep(.42,2.25,absf(q.z))*(z.x if q.z<0 else z.y)
 var side=smoothstep(.25,.98,absf(q.x))*(z.z if q.x<0 else z.w)*clampf(1.3-absf(q.z)*.36,.35,1)
 var crease=sin(q.x*9+q.z*7+q.y*6)
 q.z-=signf(q.z)*end*(.85+.095*crease)
 q.x-=signf(q.x)*side*(.42+.09*crease)
 q.x+=end*.1*crease
 q.y+=maxf(end,side)*(.115+.17*crease)
 if dead:q.y=maxf(.09,q.y*.69-.035+.082*crease)
 return q
func crumple(source,z,dead):
 var result=ArrayMesh.new()
 for i in source.get_surface_count():
  var a=source.surface_get_arrays(i)
  var points=a[Mesh.ARRAY_VERTEX]
  for j in points.size():points[j]=bend(points[j],z,dead)
  a[Mesh.ARRAY_VERTEX]=points
  var ix=a[Mesh.ARRAY_INDEX]
  var normals=a[Mesh.ARRAY_NORMAL]
  if ix!=null and normals!=null:
   for k in range(0,ix.size(),3):
    var n=(points[ix[k+2]]-points[ix[k]]).cross(points[ix[k+1]]-points[ix[k]]).normalized()
    if n.length_squared()>.1:
     for j in 3:normals[ix[k+j]]=n
   a[Mesh.ARRAY_NORMAL]=normals
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  result.surface_set_material(i,source.surface_get_material(i))
 return result
func refresh(c,burst):
 var dead=c.damage>=1
 missing=0
 var z=zones.max(Vector4.ONE*.54) if dead else zones
 for p in c.model.get_children():
  var name=String(p.name)
  var lost=false
  var s=z.z if p.position.x<0 else z.w
  var e=z.x if p.position.z<0 else z.y
  var original=p.get_meta("factory")
  if name.begins_with("Break"):
   if "Mirror" in name:lost=s>.15 or z.x>.64
   elif "Skirt" in name:lost=s>.42
   elif "Nose" in name:lost=z.x>.21
   elif "Wing" in name:lost=z.y>.31
   else:lost=z.y>.2
   lost=lost or dead
  elif name.begins_with("Wheel") or name.begins_with("Disc"):
   lost=dead or (e+s>.93 and s>.16 and e>.17)
   if lost and name.begins_with("Wheel"):missing+=1
  elif name.begins_with("Steering"):lost=dead
  else:
   if name.begins_with("Lights"):lost=dead or (z.x if "Front" in name else z.y)>.38
   if not lost:p.mesh=original if c.damage==0 else crumple(original,z,dead)
  if lost and burst and not p.get_meta("lost",false) and (name.begins_with("Break") or name.begins_with("Wheel")):throw_part(c,p)
  p.set_meta("lost",lost)
  p.visible=not lost
 smoke.position=Vector3(.25,.74,-1.14 if z.x>=z.y else 1.14)
 smoke.emitting=c.damage>=.6
func throw_part(c,p):
 var piece=MeshInstance3D.new()
 piece.mesh=p.mesh
 for j in p.mesh.get_surface_count():piece.set_surface_override_material(j,p.get_active_material(j))
 c.get_parent().add_child(piece)
 piece.global_transform=p.global_transform
 var v=c.forward()*clampf(c.speed*.36,-8,22)+c.basis*p.position.normalized()*randf_range(3,7)
 v.y=randf_range(3,7)
 debris.append({"node":piece,"v":v,"spin":Vector3(randf_range(-8,8),5,7),"time":6.,"radius":.29 if p.name.begins_with("Wheel") else .08})
func tick(c,dt):
 for i in range(debris.size()-1,-1,-1):
  var d=debris[i]
  d.time-=dt
  if d.time<=0:
   d.node.queue_free()
   debris.remove_at(i)
   continue
  var p=d.node
  d.v.y-=19*dt
  p.position+=d.v*dt
  p.rotation+=d.spin*dt
  var ground=c.height(p.position,c.world.nearest(p.position))+d.radius
  if p.position.y<ground:
   p.position.y=ground
   d.v.y=absf(d.v.y)*.34
   d.v*=.8
   d.spin*=.7
