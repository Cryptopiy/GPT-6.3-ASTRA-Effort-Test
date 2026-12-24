extends SceneTree
# Unmodified game entry point, rendered into a native QHD buffer in a small hidden window.
const VIEWS={
	"start":[11,16.3,0], "city":[305,15,0], "garage":[11,16.3,0], "rain":[305,13,2], "night":[11,23,0],
	"mountain":[820,12,1], "valley":[2830,15,0], "seaside":[610,13,1], "village":[2798,15,0],
	"mill":[8100,13,2], "main":[305,15,0], "desert":[3560,14,0], "map":[11,16,0], "impact":[11,15,0],
	"tunnel":[1920,12,0],"snow":[1700,13,2],"bridge":[240,15,0],"palm":[36,16,0],"coast":[660,15,0],"headland":[642,14,1],"old":[8122,12,2],"square":[2810,16,0],"pines":[690,13,1],"strip":[51,16.75,0],"bay":[323,16.3,0]}
func _initialize():
	call_deferred("go")
func go():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	var vp=SubViewport.new()
	vp.size=Vector2i(2560,1440)
	vp.size_2d_override=Vector2i(1600,900)
	vp.size_2d_override_stretch=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.own_world_3d=true
	root.add_child(vp)
	var game=load("res://main.tscn").instantiate()
	game.args=PackedStringArray(["--bench","0"])
	vp.add_child(game)
	game.test=true
	game.paused_time=true
	for n in range(1,args.size()):
		var key=args[n]
		var clean=key.ends_with("-clean")
		var k=key.trim_suffix("-clean")
		var v=VIEWS[k]
		game.open("")
		game.test=false
		game.goto_point(v[0])
		game.day.hour=v[1]
		game.day.weather=v[2]
		game.lens.clock=0.
		game.car.rebuild()
		game.ui.visible=not clean
		game.help_time=12.
		game.region_time=4.
		game.msg_time=0.
		game.traffic.update(.01,game.car,game.lens,game.day,true)
		if k in ["garage","map"]:
			game.open(k)
		if k=="start":
			game.car.speed=39.
			game.car.gear=3
		if k=="impact":game.car.bump(60.,game.car.forward)
		game.timer=0.
		for frame in (93 if k=="impact" else 18):
			await RenderingServer.frame_post_draw
		var pic=vp.get_texture().get_image()
		var base=folder.path_join(key)
		var status=pic.save_png(base+".png")
		print("QHD ",key," ",pic.get_size()," ",status," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		pic.resize(1152,648,Image.INTERPOLATE_LANCZOS)
		pic.save_jpg(base+".jpg",.94)
		game.test=true
	await process_frame
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.queue_free()
	for i in 5:await process_frame
	quit()
