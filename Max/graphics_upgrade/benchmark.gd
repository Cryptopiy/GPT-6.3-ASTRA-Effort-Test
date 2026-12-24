extends SceneTree
# Count completed draws, including any gaps caused by the window manager.
var game
var draws:=0
func _initialize():
	go.call_deferred()
func drawn():
	draws+=1
func go():
	root.borderless=true
	root.size=Vector2i(2560,1440)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.frame_post_draw.connect(drawn)
	seed(228)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.free_input=false
	game.climate.locked=true
	var data:=[]
	print("BENCH ",RenderingServer.get_video_adapter_name()," / ",RenderingServer.get_current_rendering_method()," ",root.size," scale ",root.scaling_3d_scale)
	for q in [["drive",42,15.65,0],["coast",3430,13.,1],["palms",4130,16.,0],["main",130,16.,0],["village",3133,14.,0],["rain",674,13.,2],["night",140,22.,2]]:
		if OS.get_environment("SKY_ONLY")!="" and not q[0] in OS.get_environment("SKY_ONLY").split(","):continue
		game.climate.hour=q[2]
		game.climate.weather=q[3]
		game.teleport(Vector2i(0,q[1]))
		if q[0]=="coast":
			game.car.place(game.net.pose(0,q[1],-2.68,-1))
			game.cam.snap=true
		for i in 36:
			await process_frame
			await RenderingServer.frame_post_draw
		var frames:=0
		var elapsed:=0
		var times:=[]
		var initial:=draws
		var begin:=Time.get_ticks_usec()
		var last:=begin
		var place:Vector3=game.car.position
		while frames<480 and elapsed<2150000:
			game.car.input=Vector3(0,.64,0)
			await process_frame
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			elapsed=now-begin
			frames+=1
			times.append((now-last)*.001)
			last=now
		game.car.input=Vector3.ZERO
		times.sort()
		var row={"scene":q[0],"calls":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),"primitives":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),"frames":frames,"drawn":draws-initial,"seconds":elapsed*.000001,"fps":frames*1e6/elapsed,"p95_ms":times[int(frames*.95)],"meters":game.car.position.distance_to(place),"size":str(root.size),"quality":game.climate.quality,"scale":root.scaling_3d_scale}
		print("SAMPLE ",JSON.stringify(row))
		data.append(row)
		var f:=FileAccess.open(OS.get_environment("SKY_CAP")+"/fps.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(data,"  "))
		f.close()
	game.shutdown()
