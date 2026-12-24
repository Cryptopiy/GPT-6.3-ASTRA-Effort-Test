extends Node3D

# Keep this view independent of the body materials so the garage, chipped
# paint, shattered glass and rewinding never need to restore any overrides.
const BENT := Color("ffb753")
const BROKEN := Color("ff5066")
const NODE_TINT := [Color("affaffaf"), BENT, BROKEN]
const EDGE_TINT := [Color.TRANSPARENT,Color("55eff230"),Color("55eff274"),Color("55eff2e5")]
var active := false
var game: Node
var _lines := ImmediateMesh.new()
var _pins := MultiMesh.new()
var _weight := PackedByteArray()
var _condition := PackedByteArray()
var _last_revision := -1
var _last_model := -1

func setup(root: Node) -> void:
	game = root
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	hide()
	var beams := MeshInstance3D.new()
	beams.mesh = _lines
	beams.material_override = _material(9)
	beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beams)
	var joint := SphereMesh.new()
	joint.radius = .014
	joint.height = .028
	joint.radial_segments = 6
	joint.rings = 3
	joint.material = _material(10)
	_pins.transform_format = MultiMesh.TRANSFORM_3D
	_pins.use_colors = true
	_pins.mesh = joint
	var nodes := MultiMeshInstance3D.new()
	nodes.multimesh = _pins
	nodes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodes)

func _material(order: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.no_depth_test = true
	mat.disable_fog = true
	# Fade nearby members when looking out through the windscreen or moving
	# the photo camera inside the car. Keep the distant rail ends visible.
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = .35
	mat.distance_fade_max_distance = 2.5
	mat.render_priority = order
	return mat

func toggle() -> void:
	active = not active
	set_process(active)
	visible = active
	if active:
		_last_revision = -1
		_refresh()

func _process(_dt: float) -> void:
	_refresh()

func _refresh() -> void:
	var car = game.v
	var frame = car.frame
	global_transform = car.global_transform
	# Paused photo mode and rewind keep the same 3D inspection as driving.
	visible = game.overlay in ["","photo"] and frame!=null and not frame.pos.is_empty()
	if not visible: return
	if _last_model != car.index or _weight.size()*2 != frame.links.size():
		_last_model = car.index
		_topology(frame.links,frame.pos.size())
		_last_revision = -1
	if _last_revision == frame.revision: return
	_last_revision = frame.revision
	_redraw(frame.pos,frame.links,frame.strain)

# The neutral cage is 5 wide by 3 high by 13 long. Emphasise the six
# longitudinal rails, dim internal crossmembers and suppress intact braces.
# A yielded or broken diagonal is always drawn regardless of this selection.
func _topology(links: PackedInt32Array, count: int) -> void:
	_pins.instance_count = count
	_condition.resize(count)
	_weight.resize(links.size() >> 1)
	_weight.fill(0)
	for i in _weight.size():
		var a := links[2*i]
		var b := links[2*i+1]
		var x := a%5
		var y := (a%15-x)*.2
		var side := x==0 or x==4
		var level := y!=1.
		match absi(a-b):
			15: _weight[i] = 3 if level and (side or x==2) else (2 if side or level else 1)
			5: _weight[i] = 2 if side else 1
			1: _weight[i] = 2 if level else 1

func _line(a: Vector3, b: Vector3, color: Color) -> void:
	_lines.surface_set_color(color)
	_lines.surface_add_vertex(a)
	_lines.surface_add_vertex(b)

func _redraw(points: PackedVector3Array, links: PackedInt32Array, strain: PackedFloat32Array) -> void:
	_lines.clear_surfaces()
	if links.is_empty(): return
	_condition.fill(0)
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in _weight.size():
		var a := links[2*i]
		var b := links[2*i+1]
		var start := points[a]
		var end := points[b]
		var change := strain[i] if i<strain.size() else 0.
		if change < -1.:
			_condition[a] = 2
			_condition[b] = 2
			_line(start,start.lerp(end,.28),BROKEN)
			_line(end,end.lerp(start,.28),BROKEN)
		elif absf(change)>=.02:
			_condition[a] = maxi(_condition[a],1)
			_condition[b] = maxi(_condition[b],1)
			_line(start,end,Color(BENT,.58+minf(.42,absf(change)*1.8)))
		elif _weight[i]>0:
			_line(start,end,EDGE_TINT[_weight[i]])
	_lines.surface_end()
	for j in points.size():
		var status := _condition[j]
		var radius := 1.0 + status*.32
		_pins.set_instance_transform(j,Transform3D(Basis.from_scale(Vector3.ONE*radius),points[j]))
		_pins.set_instance_color(j,NODE_TINT[status])
