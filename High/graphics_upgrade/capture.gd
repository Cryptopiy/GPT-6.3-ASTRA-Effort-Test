extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	root.size=Vector2i(2560,1440)
	var game=load("res://main.gd").new()
	game.file="user://capture.json"
	root.add_child(game)
	game.save_time=-500.
	for shot in [["start",0,16.2,0],["reverse",410,14,1],["coast",313,14,1],["palms",112,16.3,0],["main",899,15.2,0],["village",10940,14,0],["rain",8004,13,2],["night",899,22,2],["garage",0,16.2,0]]:
		game.mode="garage" if shot[0]=="garage" else ""
		game.orbit=0.
		game.ui.visible=game.mode!=""
		game.go(shot[1])
		if shot[0]=="reverse":
			game.player.yaw+=PI
			game.player.clear()
		game.weather.hour=shot[2]
		game.weather.state=shot[3]
		game.weather.refresh()
		for j in 19:
			game.orbit=0.
			game.follow(0.)
			await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		print(shot[0]," ",img.get_size()," ",game.player.position)
		img.save_png(OS.get_environment("DB_OUT")+"/"+shot[0]+".png")
	game.sound.stop()
	game.sound.playback=null
	game.free()
	await process_frame
	await process_frame
	quit()

