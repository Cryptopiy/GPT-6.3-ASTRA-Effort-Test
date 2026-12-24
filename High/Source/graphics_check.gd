extends RefCounted
# Explicit QA modes for comparing native and exported rendering.
static func capture(game):
	var root=game.get_tree().root
	root.size=Vector2i(2560,1440)
	game.save_time=-2000.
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
	game.shutdown()
static func perf(game):
	var root=game.get_tree().root
	root.size=Vector2i(2560,1440)
	game.save_time=-2000.
	if OS.get_environment("DB_LOW")=="1":game.quality(true)
	print("DISPLAY ",root.size," SCALE ",root.scaling_3d_scale)
	for shot in [["coast",313,14,1],["palms",112,16.3,0],["rain",8004,13,2]]:
		game.go(shot[1])
		game.weather.hour=shot[2]
		game.weather.state=shot[3]
		game.weather.refresh()
		for j in 17:await RenderingServer.frame_post_draw
		game.player.vel=game.player.forward()*21.
		var samples=[]
		var t=Time.get_ticks_usec()
		var start=t
		for j in 80:
			await RenderingServer.frame_post_draw
			var end=Time.get_ticks_usec()
			samples.append((end-t)*.001)
			t=end
			if t-start>2800000:break
		samples.sort()
		print("BENCH ",shot[0]," n=",samples.size()," fps=%.2f median_ms=%.2f p95_ms=%.2f calls=%d primitives=%d"%[1000000.*samples.size()/(t-start),samples[samples.size()/2],samples[int(samples.size()*.95)],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	game.shutdown()
