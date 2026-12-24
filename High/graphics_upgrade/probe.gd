extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var cam=Camera3D.new()
	root.add_child(cam)
	var p=ReflectionProbe.new()
	root.add_child(p)
	p.visible=OS.get_environment("DB_PROBE")!="disabled"
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	root.add_child(m)
	m.position.z=-4.
	for t in 24:await RenderingServer.frame_post_draw
	if OS.get_environment("DB_PROBE")=="cleanup":
		p.free()
		m.free()
		for t in 8:await RenderingServer.frame_post_draw
	quit()
