extends SceneTree
var g
func _initialize():go.call_deferred()
func shot(name0:String,frames:=3):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	print(name0,"  ",Time.get_ticks_msec(),"ms  draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"  FPS ",Engine.get_frames_per_second())
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+name0+".png"))
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await shot("runHD",8)
	g.open("garage")
	for j in 10:
		g.swap(j)
		g.hud.row=j
		g.cam.yaw_offset=-.31
		await shot("garage%d"%j,2)
	g.open("")
	g.swap(5)
	g.cam.mode=2
	await shot("driver",4)
	g.cam.mode=0
	g.climate.hour=23
	g.teleport(Vector2i(0,2519))
	await shot("night",5)
	g.teleport(Vector2i(0,3808))
	g.climate.hour=11.5
	await shot("sea",5)
	g.teleport(Vector2i(0,43))
	g.open("photo")
	g.capture()
	await shot("capture",4)
	quit()
