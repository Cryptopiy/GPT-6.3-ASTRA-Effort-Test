extends MeshInstance3D
const SIZE=200
var cursor=0
var last=[]
func _ready():
 var m=ImmediateMesh.new()
 mesh=m
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.albedo_color=Color("1b1b22")
 material_override=mat
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var marks=[]
func update_marks(g,slide):
 if not slide or g.lift>.02 or g.road[3]>5.3:
  last=[]
  return
 var pair=[]
 var f=Vector2.from_angle(g.angle)
 for side in [-1,1]:
  var center=g.pos-f*1.36+side*f.orthogonal()*.84
  for edge in [-.098,.098]:
   pair.append(g.land.xyz(center+f.orthogonal()*edge,.238+g.road[2]*.023))
 if last and last[0].distance_to(pair[0])<4:
  marks.append(last+pair)
  if marks.size()>SIZE:marks.pop_front()
  mesh.clear_surfaces()
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
  for quad in marks:
   for i in [0,1,4,4,1,5,2,3,6,6,3,7]:mesh.surface_add_vertex(quad[i])
  mesh.surface_end()
 last=pair
