extends RefCounted

# More than one silhouette can use each traffic body. The lane controller,
# collision box and steering pivots stay in their original coordinate frames.
const MODELS := ["Compact","Saloon","Utility","Pickup","Roadster"]
const COLORS := [
	"363a3c","b6b9b7","7e302c","445366","dfd8c6","4a6162","867569",
	"1e2429","aeb1b0","cec3ab","303e51","605f5d","754f3e","7f9596",
	"983c2c","b7bbc1","323835","d8dad7","526566","897a64","313234"
]
const CONTACT := preload("res://scripts/ground_contact.gdshader")

static func library() -> Array[PackedScene]:
	var result: Array[PackedScene]=[]
	for i in 6:
		result.append(load("res://assets/imported/traffic/%d.glb"%i))
	for i in MODELS.size():
		var path: String="res://assets/imported/traffic/%s.glb"%MODELS[i]
		var fallback: int=[0,0,1,5,0][i]
		result.append(load(path) if ResourceLoader.exists(path) else result[fallback])
	return result

static func variant(kind:int,slot:int,parked:bool) -> int:
	match kind:
		0:return [7,6,7,6,10,7,6,7,10][(slot*7+int(parked))%9]
		1:return 8 if parked or slot%3 else 1
		5:return 9
	return kind

static func dress(mesh:MeshInstance3D,kind:int,index:int,parked:bool) -> void:
	mesh.lod_bias=.46
	if "Wheel_" in mesh.name:
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	for k in mesh.mesh.get_surface_count():
		var source:=mesh.get_active_material(k) as StandardMaterial3D
		if not source:continue
		var label:=source.resource_name
		if label.begins_with("Fleet_Paint"):
			var paint:=source.duplicate() as StandardMaterial3D
			var palette_index: int=(index*13+kind*3+9*int(parked))%COLORS.size()
			paint.albedo_color=Color(COLORS[palette_index]) if kind!=4 else Color("4a5b38")
			paint.roughness=.29
			paint.metallic=.42
			paint.clearcoat_enabled=true
			paint.clearcoat=.41
			paint.clearcoat_roughness=.22
			mesh.set_surface_override_material(k,paint)
		elif label.begins_with("Fleet_Glass"):
			source.albedo_color=Color("142127")
			source.metallic=.62
			source.roughness=.18
		elif label.begins_with("Fleet_Ivory"):
			source.albedo_color=Color("9e9989")
		elif label.begins_with("Fleet_Amber"):
			source.albedo_color=Color("ad641c")
		elif label.begins_with("Fleet_Chrome"):
			source.albedo_color=Color("82878a")
		elif label.begins_with("Fleet_Taillight"):
			source.albedo_color=Color("660d13")
		elif label.begins_with("Fleet_Head"):
			source.albedo_color=Color("b1b1aa")

static func contact(parent:Node3D,size:Vector3) -> MeshInstance3D:
	var shadow:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(size.x*1.53,size.z*1.36)
	var mat:=ShaderMaterial.new()
	mat.shader=CONTACT
	mat.set_shader_parameter("tyres",Vector2(size.x*.5-.1,size.z*.297))
	mat.set_shader_parameter("extent",plane.size)
	plane.material=mat
	shadow.mesh=plane
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visibility_range_end=88.
	shadow.position.y=.051
	parent.add_child(shadow)
	return shadow
