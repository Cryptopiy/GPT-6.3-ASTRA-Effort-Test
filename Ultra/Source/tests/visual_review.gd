extends RefCounted

# Optional release QA. -- --test --qa views1440 [view names] or -- --test --qa fps1440
# Always isolate saves with --test. Uses the normal scene, chase camera and UI.
var tree:SceneTree
var root:Window
var game
var target:="user://views1440"

func start(g) -> void:
	game=g
	tree=g.get_tree()
	root=tree.root
	root.borderless=true
	root.size=Vector2i(2560,1440)
	var args=OS.get_cmdline_user_args()
	if "fps1440" in args:
		await measure()
	else:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target))
		await capture(args.slice(args.find("views1440")+1))
	tree.quit()

func capture(args:PackedStringArray) -> void:
	for shot in [
		["start",0,0,"clear",15.65],
		["highway",1,100,"clear",15.65],
		["coast",0,31,"cloudy",13.8],
		["cliff",0,32,"cloudy",13.8],
		["shore",0,"lighthouse","cloudy",13.8],
		["palms",0,"harbor","clear",16.3],
		["town",0,"coast","clear",15.1],
		["village",0,"village","clear",9.6],
		["rain",0,"valley","rain",13.0],
		["night",0,"coast","clear",22.1],
		["garage",0,"festival","clear",15.65]]:
		if not args.is_empty() and not shot[0] in args:continue
		var r=game.world.roads[shot[1]]
		var j=shot[2]
		if j is String:j=r.points.find(game.world.pois[j])-14
		elif j==31:j=r.sections.find(31)+84
		elif j==32:j=r.sections.find(32)-17
		if shot[0]=="shore":j+=48
		game.relocate(game.road_spawn(shot[1],j))
		game.sky.frozen=true
		game.sky.state=shot[3]
		game.sky.hour=shot[4]
		game.sky.refresh()
		game.ui.visible=shot[0] in ["start","garage"]
		for k in 18:
			await tree.process_frame
		game.cam.snap()
		if shot[0]=="garage":
			game.menu("garage")
			game.ui.change_tab(1)
		for k in 3:await tree.process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		print("SHOT ",shot[0]," ",game.v.position," ",im.get_size()," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if im.save_png(target+"/"+shot[0]+".png")!=OK:push_error("Capture failed")

func measure() -> void:
	var count:=260
	for scene in ["coast","town","rain","highway"]:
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
		for n in 64:await tree.process_frame
		game.cam.snap()
		var timings:=PackedInt32Array()
		Input.action_press("accelerate")
		var t0:=Time.get_ticks_usec()
		var prev:=t0
		for i in count:
			await tree.process_frame
			var now:=Time.get_ticks_usec()
			timings.append(now-prev)
			prev=now
			if now-t0>3700000:break
		Input.action_release("accelerate")
		timings.sort()
		print("BENCH ",scene," ",root.size," ",timings.size()," frames. FPS ",snappedf(timings.size()*1000000./(prev-t0),.1)," median ",timings[timings.size()/2]*.001," p95 ",timings[int(timings.size()*.95)]*.001," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," speed ",game.v.speed," VRAM ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)
