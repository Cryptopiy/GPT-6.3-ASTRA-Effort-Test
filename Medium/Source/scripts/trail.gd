extends MultiMeshInstance3D
var last=Vector3.ZERO
var index=0
var prev=Vector3.ZERO
func _ready():
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 var mesh=PlaneMesh.new()
 mesh.size=Vector2(.225,1.)
 multimesh.mesh=mesh
 multimesh.instance_count=680
 multimesh.visible_instance_count=0
 material_override=StandardMaterial3D.new()
 material_override.albedo_color=Color(.048,.052,.074,.53)
 material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func tick(c):
 var p=c.position-c.forward()*absf(c.wheels[1].position.z)
 p.y-=sin(c.rotation.x)*absf(c.wheels[1].position.z)
 p.y+=.04
 if c.airborne or c.road[2]>c.world.width(c.road[0]) or (c.slip<1.2 and c.spin_slip<1. and not (c.braking and not c.assists.abs)):
  last=Vector3.ZERO
  return
 var side=c.forward().cross(Vector3.UP)*absf(c.wheels[1].position.x)
 if last!=Vector3.ZERO and last.distance_to(p)<.43:return
 if last!=Vector3.ZERO and last.distance_to(p)<3:
  for j in [-1,1]:
   var a=last+prev*j
   var b=p+side*j
   var diff=b-a
   if diff.length_squared()<.001:continue
   var basis=Basis.looking_at(diff.normalized(),Vector3.UP).scaled_local(Vector3(1,1,diff.length()+.05))
   multimesh.set_instance_transform(index,Transform3D(basis,(a+b)*.5))
   index=(index+1)%680
   multimesh.visible_instance_count=mini(680,multimesh.visible_instance_count+1)
 last=p
 prev=side
