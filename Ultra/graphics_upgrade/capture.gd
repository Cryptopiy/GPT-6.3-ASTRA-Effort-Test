extends SceneTree
var game
var target:String
func _initialize():
	call_deferred("run")
func run():
	root.borderless=true
	root.size=Vector2i(2560,1440)
	var args=OS.get_cmdline_user_args()
	target=args[1]
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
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
		if args.size()>2 and not shot[0] in args:continue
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
			await process_frame
		game.cam.snap()
		if shot[0]=="garage":
			game.menu("garage")
			game.ui.change_tab(1)
		for k in 3:await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		print("SHOT ",shot[0]," ",game.v.position," ",im.get_size()," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		im.save_png(target+"/"+shot[0]+".png")
	quit()
