extends SceneTree
var g
var previous:=0
func _initialize():go.call_deferred()
func shot(name0:String,n:=4):
	for i in n:await process_frame
	await RenderingServer.frame_post_draw
	var now:=Time.get_ticks_msec()
	print("VIEW ",name0," dt_ms=",(now-previous)/float(n)," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps=",Engine.get_frames_per_second())
	previous=now
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+name0+".png"))
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await shot("start",7)
	await shot("steady",8)
	g.open("garage")
	g.swap(8)
	g.hud.row=8
	await shot("pickup",3)
	g.open("")
	g.swap(5)
	g.teleport(Vector2i(0,2519))
	g.climate.hour=23
	await shot("fixed_tunnel",4)
	g.teleport(Vector2i(0,42))
	g.climate.hour=15.65
	g.open("photo")
	await shot("still",3)
	quit()
