extends SceneTree
var world := preload("res://scripts/world.gd").new()
var sky := preload("res://scripts/climate.gd").new()
var cam := Camera3D.new()

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	root.add_child(sky)
	root.add_child(world)
	root.add_child(cam)
	cam.fov = 55
	cam.far = 3400.0
	cam.current = true
	world.build()
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = PackedStringArray(["festival","village","canyon","mountain","bridge","harbor","tunnel"])
	for key in args:
		var point: Vector3 = world.pois[key]
		var pts:PackedVector3Array = world.roads[0].points
		var i := pts.find(point)
		var front := (pts[i+1]-point).normalized()
		var right := front.cross(Vector3.UP).normalized()
		var player := point+right*3.12
		var offset := 28.0 if key!="festival" else 6.0
		var height := 8.0 if key!="festival" else 2.1
		cam.position = player-front*offset+Vector3.UP*height
		cam.look_at(player+front*13+Vector3.UP*0.34)
		for tick in 8:
			for m in 6:
				world.update_focus(player)
				OS.delay_msec(2)
			if tick==2 or tick==7:
				await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		print(key," sample ",image.get_size()," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		image.save_png(ProjectSettings.globalize_path("res://../land_"+key+".png"))
	quit()
