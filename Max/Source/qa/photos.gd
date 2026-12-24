extends SceneTree
var g
func _initialize():go.call_deferred()
func shot(name0:String,frames:=3):
	for i in range(frames):await process_frame
	await RenderingServer.frame_post_draw
	print(name0,"  ",Time.get_ticks_msec(),"ms  draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"  FPS ",Engine.get_frames_per_second())
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+name0+".png"))
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await shot("drive",7)
	g.open("garage")
	await shot("garage")
	g.hud.set_tab(1)
	await shot("paint")
	g.open("map")
	g.events.navigate(Vector2i(0,3390))
	await shot("map")
	g.open("debug")
	await shot("debug")
	g.open("console")
	g.hud.submit("cars")
	await shot("console")
	g.open("")
	g.cam.mode=2
	await shot("cockpit")
	g.cam.mode=0
	g.climate.weather=2
	g.climate.hour=18.4
	g.teleport(Vector2i(0,3813))
	await shot("coast",5)
	g.climate.hour=22
	g.climate.weather=4
	g.teleport(Vector2i(0,2502))
	await shot("tunnel",5)
	g.climate.hour=9.6
	g.climate.weather=0
	g.teleport(Vector2i(0,2194))
	await shot("high",5)
	g.teleport(Vector2i(3,222))
	g.swap(6)
	await shot("canyon",5)
	g.open("photo")
	await shot("photo")
	quit()
