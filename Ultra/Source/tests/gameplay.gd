extends RefCounted
func start(g) -> void:
	var frame_times:=PackedInt32Array()
	var tree:SceneTree=g.get_tree()
	var args:=OS.get_cmdline_user_args()
	for i in 10:await tree.process_frame
	var captures:=args.slice(args.find("--qa")+1)
	for view in captures:
		if not view.is_valid_filename():continue
		if view=="bench":
			var t0:=Time.get_ticks_usec()
			var prev:=t0
			Input.action_press("accelerate")
			for frame in 32:
				await tree.process_frame
				var current:=Time.get_ticks_usec()
				frame_times.append(current-prev)
				prev=current
			Input.action_release("accelerate")
			frame_times.sort()
			print("Render interval 32 frames, avg=", (prev-t0)/32000.0," ms, median=",frame_times[16]*.001," ms, p95=",frame_times[30]*.001," ms, fps=",32000000.0/(prev-t0))
		elif view in ["frame","xray"]:
			g.inspector.toggle()
		elif view=="corner":
			var s:Vector3=g.v.spec.dimensions
			g.v.apply_hit(Vector3(-s.x*.44,s.y*.39,-s.z*.475),Vector3.BACK,.30,0)
			for i in 10:await tree.process_frame
		elif view=="dent":
			g.Commands.run(g,"damage rear 12")
		elif view=="crash":
			g.Commands.run(g,"damage rear 35")
		elif view=="wreck":
			g.Commands.run(g,"wreck")
			for i in 19:await tree.process_frame
		elif view=="rewind":
			Input.action_press("rewind")
			for i in 9:await tree.process_frame
			Input.action_release("rewind")
			for i in 2:await tree.process_frame
		elif view=="repair":
			g.Commands.run(g,"repair")
			g.cam.snap()
		elif view=="gps":
			g.nav.plan(g.world.pois.harbor)
		elif view=="buy":
			g.ui.change_tab(1)
			g.ui.row=g.ui.CUSTOM.size()
			g.events.credits=500
			g.ui._choose(1,true)
		elif view=="snap":
			g.capture()
			await tree.process_frame
		elif view=="drive":
			Input.action_press("accelerate")
			for i in 160:await tree.physics_frame
			Input.action_release("accelerate")
		elif view=="day":
			g.sky.hour=15.
			g.sky.state="clear"
		elif view=="night":
			g.sky.hour=23.
			g.sky.state="rain"
		elif view=="sunset":
			g.sky.hour=17.5
		elif view=="free":
			g.menu("")
		elif view=="style":
			g.ui.change_tab(1)
		elif view in ["garage","pause","map","debug_panel","photo","console"]:
			g.menu(view)
		elif view in g.world.pois:
			g.teleport(view)
		elif view.is_valid_int():
			g.cam.mode=int(view)
			g.cam.snap()
		g.sky.refresh()
		for k in 5:await tree.process_frame
		await RenderingServer.frame_post_draw
		var snap=tree.root.get_texture().get_image()
		var name="user://qa-"+view+".png"
		snap.save_png(name)
		print("VIEW ",view," damage=",g.v.damage," peak=",g.v.frame.peak," torn=",g.v.frame.tears," ",g.v.position," km/h=",g.v.speed," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps=",Engine.get_frames_per_second()," path=",ProjectSettings.globalize_path(name))
	tree.quit()
