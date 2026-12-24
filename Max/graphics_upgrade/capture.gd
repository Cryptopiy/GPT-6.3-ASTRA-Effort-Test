extends SceneTree
var game
var target:String
func _initialize():
	go.call_deferred()
func go():
	target=OS.get_environment("SKY_CAP")
	root.borderless=true
	root.size=Vector2i(OS.get_environment("SKY_WIDTH").to_int(),OS.get_environment("SKY_HEIGHT").to_int())
	seed(228)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.climate.locked=true
	game.hide_ui=true
	game.free_input=false
	for q in [["drive",0,42,15.65,0],["garage",0,42,15.65,0],["coast",0,3430,13.,1],["cliffs",0,3375,13.,1],["bay",0,3761,13.,1],["ocean",0,3780,16.,1],["palms",0,4130,16.,0],["main",0,130,16.,0],["village",0,3133,14.,0],["rain",0,674,13.,2],["night",0,140,22.,2],["alps",0,2194,10.,0],["canyon",3,222,16.,0],["motion",0,42,15.65,0],["headland",0,3443,15.,1],["slope",0,3334,15.,1],["coastal_run",0,3398,16.,1],["cockpit",0,132,15.5,0]]:
		if OS.get_environment("SKY_ONLY")!="" and not q[0] in OS.get_environment("SKY_ONLY").split(","):continue
		game.climate.hour=q[3]
		game.climate.weather=q[4]
		game.teleport(Vector2i(q[1],q[2]))
		if q[0] in ["coast","cliffs","bay","headland","coastal_run"]:
			game.car.place(game.net.pose(q[1],q[2],-2.68,-1))
			game.cam.snap=true
		for i in 16:await process_frame
		if q[0]=="motion":
			game.delay=0.
			game.hide_ui=false
			game.car.input=Vector3(0,1,0)
			for i in 114:await process_frame
		if q[0]=="cockpit":
			game.cam.mode=2
			game.cam.snap=true
		if q[0]=="garage":
			game.hide_ui=false
			game.open("garage")
		for i in 6:await process_frame
		RenderingServer.force_draw()
		var img=root.get_texture().get_image()
		print("VIEW ",q[0]," ",img.get_size()," ",game.car.position," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		img.save_png(target+"/"+q[0]+".png")
		game.hide_ui=true
		game.car.input=Vector3.ZERO
		if game.menu!="":
			game.open("")
			game.hide_ui=true
	game.shutdown()
