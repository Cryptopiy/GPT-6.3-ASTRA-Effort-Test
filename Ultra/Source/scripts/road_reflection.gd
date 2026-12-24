extends Node
# A low-resolution planar reflection for puddles. Draw only the roadside
# silhouettes, excluding terrain and the road itself from the second pass.
var pass_view:SubViewport
var mirror:Camera3D
var g:Node
var live:=false
var car_id:=-1
var reflection_env:=Environment.new()
var last_pose:=Transform3D.IDENTITY
var last_frame:=-60
var version:=-1

func setup(game:Node) -> void:
	g=game
	process_priority=80
	if DisplayServer.get_name()=="headless":
		set_process(false)
		return

func _include(node:Node) -> void:
	for draw:GeometryInstance3D in node.find_children("*","GeometryInstance3D",true,false):
		draw.set_layer_mask_value(16,true)

func _create() -> void:
	pass_view=SubViewport.new()
	pass_view.size=Vector2i(640,360)
	pass_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(pass_view)
	mirror=Camera3D.new()
	mirror.cull_mask=1<<15
	mirror.far=118.
	mirror.near=.08
	reflection_env.background_mode=Environment.BG_COLOR
	reflection_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	reflection_env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	mirror.environment=reflection_env
	pass_view.add_child(mirror)
	mirror.make_current()
	_include(g.world.scenery.root)
	_include(g.traffic)
	g.world.paving.mat.set_shader_parameter("buildings",pass_view.get_texture())

func _process(_dt:float) -> void:
	var wet:bool=g.sky.wet>.45 and g.sky.high
	if not wet:
		if live:
			live=false
			g.world.paving.mat.set_shader_parameter("mirror_amount",0.)
		return
	if pass_view==null:_create()
	if car_id!=g.v.index:
		_include(g.v)
		car_id=g.v.index
	var src:Camera3D=get_viewport().get_camera_3d()
	if src==null:return
	var frame:=Engine.get_process_frames()
	var t:=src.global_transform
	if live and t.origin.distance_squared_to(last_pose.origin)<.00025 and t.basis.z.dot(last_pose.basis.z)>.999999 and frame-last_frame<4:return
	last_frame=frame
	last_pose=t
	var hit:Dictionary=g.world.nearest(g.v.position)
	var road:Dictionary=g.world.roads[hit.road]
	var i:int=hit.index
	var pt:Vector3=road.points[i]
	var delta:Vector3=road.points[mini(i+1,road.points.size()-1)]-road.points[maxi(0,i-1)]
	var n:Vector3=road.side[i].cross(delta).normalized()
	var h:=n.dot(t.origin-pt)
	mirror.fov=src.fov
	mirror.global_transform=Transform3D(Basis(t.basis.x.bounce(n),-t.basis.y.bounce(n),t.basis.z.bounce(n)),t.origin-n*h*2.)
	var vp:=get_viewport().get_visible_rect().size
	var new_size:=Vector2i(clampi(roundi(360.*vp.aspect()),180,1024),360)
	if pass_view.size!=new_size:pass_view.size=new_size
	reflection_env.background_color=g.sky.env.fog_light_color
	reflection_env.ambient_light_color=g.sky.env.ambient_light_color
	reflection_env.ambient_light_energy=g.sky.env.ambient_light_energy
	pass_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	g.world.paving.mat.set_shader_parameter("mirror_amount",smoothstep(.08,.38,h)*(1.-smoothstep(8.,14.,h)))
	live=true
