extends SceneTree
var game
func _initialize():
	call_deferred("run")
func run():
	root.borderless=true
	root.size=Vector2i(2560,1440)
	game=load('res://main.tscn').instantiate()
	root.add_child(game)
	var args=OS.get_cmdline_user_args()
	var count=120
	if 'quick' in args:count=52
	for scene in ["coast","town","rain","highway"]:
		if args.size()>2 and not scene in args:continue
		var r=game.world.roads[1 if scene=="highway" else 0]
		var j=100
		if scene=="coast":j=r.sections.find(31)+84
		if scene=="town":j=r.points.find(game.world.pois.coast)-14
		if scene=="rain":j=r.points.find(game.world.pois.valley)-14
		game.relocate(game.road_spawn(1 if scene=="highway" else 0,j))
		game.sky.frozen=true
		game.sky.state={"rain":"rain","coast":"cloudy"}.get(scene,"clear")
		game.sky.hour=14.5
		game.sky.refresh()
		for n in 35:await process_frame
		game.cam.snap()
		var timings:=PackedInt32Array()
		Input.action_press("accelerate")
		var t0:=Time.get_ticks_usec()
		var prev:=t0
		for i in count:
			await process_frame
			var now:=Time.get_ticks_usec()
			timings.append(now-prev)
			prev=now
			if now-t0>2800000:break
		Input.action_release("accelerate")
		timings.sort()
		print("BENCH ",scene," ",root.size," ",timings.size()," frames. FPS ",snappedf(timings.size()*1000000./(prev-t0),.1)," median ",timings[timings.size()/2]*.001," p95 ",timings[int(timings.size()*.95)]*.001," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," speed ",game.v.speed," CPU ",Performance.get_monitor(Performance.TIME_PROCESS)*1000.," VRAM ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)
	quit()