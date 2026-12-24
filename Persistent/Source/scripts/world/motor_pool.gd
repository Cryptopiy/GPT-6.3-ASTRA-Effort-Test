extends RefCounted
# Compact external shells share the same lamp codes and paint uniforms as
# the damageable cars. Civic traffic bodies still own their original solvers.
static var shapes:Dictionary={}
static var parked:ShaderMaterial
static var receivers:Dictionary={}
# Wheel centres in the local mesh. Half track, half wheelbase and the
# offset of the additional rear axle on the three-axle box truck.
const PATCHES:={
	"Mino":Vector3(.751,1.28048,0.), "Courier":Vector3(.853,1.69,0.),
	"Freight":Vector3(1.019,2.305,1.196), "Shuttle":Vector3(1.041,2.8665,0.),
	"Acre":Vector3(.812,1.1785,0.), "Utility":Vector3(.843,1.58652,0.)
}
static var windows:ShaderMaterial

# Linear enamel colours. Use a single material for repeated bodies and a
# stable fourth channel for the plate. Avoid neighbouring matching shades,
# especially where equal-length lots repeat at uniform distances.
const CIVIC_PAINT:=[
	Color(.072,.093,.119),Color(.447,.381,.267),Color(.272,.051,.035),
	Color(.078,.149,.143),Color(.566,.542,.487),Color(.036,.054,.083),
	Color(.314,.351,.378),Color(.151,.049,.043),Color(.181,.251,.302),
	Color(.218,.192,.137),Color(.029,.043,.047),Color(.38,.435,.409),
	Color(.142,.217,.227),Color(.366,.159,.059),Color(.093,.115,.084),
	Color(.47,.467,.423),Color(.142,.127,.106),Color(.072,.088,.148),
]
static func place(issued:Dictionary,point:Vector3)->Color:
	if issued.has(point):return issued[point]
	var nearby:Array[Color]=[]
	for position:Vector3 in issued:
		if point.distance_squared_to(position)<19.5*19.5:nearby.append(issued[position])
	var base:=posmod(roundi(point.x*15.361+point.z*9.739),CIVIC_PAINT.size())
	var selected:Color=CIVIC_PAINT[base]
	var separation:=-1.
	for i in CIVIC_PAINT.size():
		var candidate:Color=CIVIC_PAINT[(base+i*7)%CIVIC_PAINT.size()]
		var closest:=1.
		for other in nearby:
			var diff:=Vector3(candidate.r-other.r,candidate.g-other.g,candidate.b-other.b)
			closest=minf(closest,diff.length_squared())
		if closest>separation:
			selected=candidate
			separation=closest
		if separation>.021:break
	# Numbers 0..31 belong to the moving traffic pool. The centres of
	# integer slots are exactly representable even in a half float.
	selected.a=(32.5+float(issued.size()%224))/256.
	issued[point]=selected
	return selected

static func prepare()->void:
	if not shapes.is_empty() or DisplayServer.get_name()=="headless":return
	shapes=preload("res://scripts/world/mesh_library.gd").read("motor_pool")
	shapes.merge(preload("res://scripts/world/mesh_library.gd").read("vintage"))
	parked=preload("res://scripts/world/finishes.gd").create(preload("res://shaders/coach.gdshader"))
	parked.set_shader_parameter("parked",true)
	parked.set_shader_parameter("lamps",Vector3.ZERO)
	parked.set_shader_parameter("finish",Vector3(.32,.517,.483))
	for m:ArrayMesh in shapes.values():m.surface_set_material(0,parked)
	windows=preload("res://scripts/world/finishes.gd").create(preload("res://shaders/civil_glass.gdshader"))
	var sheets:=preload("res://scripts/world/mesh_library.gd").read("civil_glass")
	for key:String in sheets:
		var body:ArrayMesh=shapes[key]
		body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,sheets[key].surface_get_arrays(0))
		body.surface_set_material(1,windows)

static func shadow(parent:Node3D,size:Vector3,xf:Transform3D,model:="")->MeshInstance3D:
	# Reconstruct the visible road within the volume, including camber
	# and humps. Share a single receiver and material per body profile.
	var patch:Vector3=PATCHES.get(model,Vector3(size.x*.423,size.z*.308,0.))
	var key:=[size,patch]
	if not receivers.has(key):
		var reach:=Vector2(size.x*.779,size.z*.731)
		var volume:=BoxMesh.new()
		volume.size=Vector3(reach.x*2.,.68,reach.y*2.)
		var contact:=ShaderMaterial.new()
		contact.shader=preload("res://shaders/contact.gdshader")
		contact.set_shader_parameter("half_extent",reach)
		contact.set_shader_parameter("tyres",Vector2(patch.x,patch.y)/reach)
		contact.set_shader_parameter("extra_axle",patch.z/reach.y if patch.z>.0 else 4.)
		contact.set_shader_parameter("fade_end",84.)
		contact.set_shader_parameter("opacity",.887 if model!="Acre" else .786)
		volume.material=contact
		receivers[key]=volume
	var dark:=MeshInstance3D.new()
	dark.mesh=receivers[key]
	dark.transform=xf.translated_local(Vector3.UP*.021)
	dark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dark.visibility_range_end=92.
	dark.visibility_range_end_margin=5.
	parent.add_child(dark)
	return dark
