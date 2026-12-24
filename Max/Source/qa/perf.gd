extends SceneTree
var g
var previous:=0
func _initialize():go.call_deferred()
func frame(name0:String,n:=4):
	for i in n:await process_frame
	await RenderingServer.frame_post_draw
	var now:=Time.get_ticks_msec()
	print("VIEW ",name0," ms=",(now-previous)/float(n)," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps=",Engine.get_frames_per_second()," nodes=",get_node_count())
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+name0+".png"))
	previous=Time.get_ticks_msec()
func go():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await frame("normal",6)
	g.climate.set_quality(0)
	await frame("light",5)
	await frame("light2",8)
	g.climate.set_quality(1)
	g.teleport(Vector2i(0,2519))
	g.climate.hour=23
	await frame("tunnel3",6)
	g.teleport(Vector2i(0,42))
	g.climate.hour=16.7
	g.climate.weather=0
	await frame("before",6)
	g.open("garage")
	await frame("sierragarage",3)
	g.open("photo")
	g.capture()
	await frame("freeze",3)
	quit()
