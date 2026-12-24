extends Node
# Deterministic gameplay views and real-time sample loop for the exported build.
# Both modes require --qa, a specific user switch and an existing capture folder.
var target:String
var game
var draws:=0
func drawn():
	draws+=1

func begin(host:Node3D,measure:bool):
	game=host
	target=OS.get_environment("SKY_CAP")
	if not target.is_absolute_path() or not DirAccess.dir_exists_absolute(target):
		push_error("Missing SKY_CAP directory")
		game.shutdown()
		return
	# A decorated Win32 window may be clamped to the work area on startup.
	var window:=get_tree().root
	var requested:=Vector2i(OS.get_environment("SKY_WIDTH").to_int(),OS.get_environment("SKY_HEIGHT").to_int())
	if requested.x>0 and requested.y>0:
		window.borderless=true
		window.size=requested
	seed(228)
	game.climate.locked=true
	game.free_input=false
	if measure:
		await speed_test()
	else:
		await capture()
	game.shutdown()

func capture():
	var root:=get_tree().root
	game.hide_ui=true
	for q in [["drive",0,42,15.65,0],["garage",0,42,15.65,0],["coast",0,3430,13.,1],["cliffs",0,3375,13.,1],["bay",0,3761,13.,1],["ocean",0,3780,16.,1],["palms",0,4130,16.,0],["main",0,130,16.,0],["village",0,3133,14.,0],["rain",0,674,13.,2],["night",0,140,22.,2],["alps",0,2194,10.,0],["canyon",3,222,16.,0],["motion",0,42,15.65,0],["headland",0,3443,15.,1],["slope",0,3334,15.,1],["coastal_run",0,3398,16.,1],["cockpit",0,132,15.5,0]]:
		if OS.get_environment("SKY_ONLY")!="" and not q[0] in OS.get_environment("SKY_ONLY").split(","):continue
		game.climate.hour=q[3]
		game.climate.weather=q[4]
		game.teleport(Vector2i(q[1],q[2]))
		if q[0] in ["coast","cliffs","bay","headland","coastal_run"]:
			game.car.place(game.net.pose(q[1],q[2],-2.68,-1))
			game.cam.snap=true
		for i in 16:await get_tree().process_frame
		if q[0]=="motion":
			game.delay=0.
			game.hide_ui=false
			game.car.input=Vector3(0,1,0)
			for i in 114:await get_tree().process_frame
		if q[0]=="cockpit":
			game.cam.mode=2
			game.cam.snap=true
		if q[0]=="garage":
			game.hide_ui=false
			game.open("garage")
		for i in 6:await get_tree().process_frame
		RenderingServer.force_draw()
		var img=root.get_texture().get_image()
		print("VIEW ",q[0]," ",img.get_size()," ",game.car.position," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var result:=img.save_png(target+"/"+q[0]+".png")
		if result!=OK:push_error(error_string(result))
		game.hide_ui=true
		game.car.input=Vector3.ZERO
		if game.menu!="":
			game.open("")
			game.hide_ui=true

func speed_test():
	var root:=get_tree().root
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var view:=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view,true)
	RenderingServer.frame_post_draw.connect(drawn)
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
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
		var frames:=0
		var elapsed:=0
		var times:=[]
		var gpu_times:=PackedFloat32Array()
		var initial:=draws
		var begin:=Time.get_ticks_usec()
		var last:=begin
		var place:Vector3=game.car.position
		while frames<480 and elapsed<2150000:
			game.car.input=Vector3(0,.64,0)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			elapsed=now-begin
			frames+=1
			times.append((now-last)*.001)
			var gpu:=RenderingServer.viewport_get_measured_render_time_gpu(view)
			if gpu>0.:gpu_times.append(gpu)
			last=now
		game.car.input=Vector3.ZERO
		times.sort()
		var row:Dictionary={"scene":q[0],"calls":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),"primitives":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),"frames":frames,"drawn":draws-initial,"seconds":elapsed*.000001,"fps":frames*1e6/elapsed,"p95_ms":times[int(frames*.95)],"meters":game.car.position.distance_to(place),"size":str(root.size),"quality":game.climate.quality,"scale":root.scaling_3d_scale}
		gpu_times.sort()
		row["gpu_count"]=gpu_times.size()
		if not gpu_times.is_empty():
			row["gpu_median_ms"]=gpu_times[gpu_times.size()>>1]
			row["gpu_p95_ms"]=gpu_times[int(gpu_times.size()*.95)]
		print("SAMPLE ",JSON.stringify(row))
		data.append(row)
		var f:=FileAccess.open(target+"/fps.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(data,"  "))
		f.close()
	RenderingServer.frame_post_draw.disconnect(drawn)
	RenderingServer.viewport_set_measure_render_time(view,false)
