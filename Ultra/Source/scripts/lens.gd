extends CanvasLayer
var game:Node
var mat:=ShaderMaterial.new()
func setup(g:Node) -> void:
	game=g
	process_priority=97
	if DisplayServer.get_name()=="headless":
		set_process(false)
		return
	# Draw between scene and HUD. Overlays and map text retain native contrast.
	var filter:=ColorRect.new()
	filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	filter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mat.shader=preload("res://scripts/lens.gdshader")
	filter.material=mat
	add_child(filter)
func _process(_dt:float) -> void:
	visible=game.sky.high
	if not visible:return
	var cam:=get_viewport().get_camera_3d()
	if cam==null:return
	var dir:Vector3=game.sky.sky.get_shader_parameter("sunlight")
	var day:float=game.sky.sky.get_shader_parameter("day")
	var cover:float=game.sky.sky.get_shader_parameter("cover")
	var disc:=Vector2(-1.,-1.)
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	var local:=cam.global_basis.inverse()*dir
	if local.z<-.1:
		var ratio:=-.5/(local.z*tan(deg_to_rad(cam.fov*.5)))
		disc=Vector2(.5,.5)+Vector2(local.x/aspect,-local.y)*ratio
	var edge:=maxf(absf(disc.x-.5),absf(disc.y-.5))
	var cloud:=smoothstep(.19,.7,cover)
	mat.set_shader_parameter("disc",disc)
	mat.set_shader_parameter("strength",day*(1.-cloud)*(1.-smoothstep(.47,.59,edge)))
	mat.set_shader_parameter("daylight",day)
	mat.set_shader_parameter("damp",cloud)
