extends SceneTree
# Repeatable live impact capture. Uses the exported guardrail, true contact
# impulses, a tracking camera and the normal world, vehicle, HUD and audio.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.traffic.density=0.
	g.traffic.reset()
	g.sky.hour=15.8
	g.sky.frozen=true
	g.sky.refresh()
	var car=g.v
	g.v.select(2,{"stripes":true,"decal":"191922","paint":"ffae21","rim_color":"343a45"})
	g.clock=20
	g.region=g.world.region(g.v.position)
	g.region_time=0.
	g.ui.toast_time=0.
	var start:Transform3D=g.road_spawn(0,0)
	g.relocate(start)
	var wall:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(8.,1.0,.36)
	col.position.y=.45
	wall.add_child(col)
	for x in [-2.,2.]:
		var rail=load("res://assets/imported/props/guard.glb").instantiate()
		rail.position.x=x
		rail.scale.y=1.12
		wall.add_child(rail)
	root.add_child(wall)
	wall.global_transform=start.translated_local(Vector3(0.,0.,-29.))
	var shot:=Camera3D.new()
	root.add_child(shot)
	shot.make_current()
	shot.fov=43.
	shot.far=3000.
	var preview:bool="--stills" in OS.get_cmdline_user_args()
	var capture:bool=DisplayServer.get_name()!="headless"
	if preview and capture: RenderingServer.render_loop_enabled=false
	var two:bool="--two" in OS.get_cmdline_user_args()
	var rate:=4 if "--highspeed" in OS.get_cmdline_user_args() else 1
	for index in ((186 if two else 93)*rate):
		var tick:=floori(float(index)/rate)
		var frame:=tick%93
		var instant:=(index%(93*rate))/float(rate)
		var first:=index%rate==0
		var light:=two and tick<93
		if first and tick==93:
			g.respawn()
			g.relocate(start)
		if "--structure" in OS.get_cmdline_user_args():
			var want:= (frame>=58 if light else frame<45)
			if want!=g.inspector.active:g.inspector.toggle()
		if first and frame==11:
			car.linear_velocity=-start.basis.z*(19. if light else 47.)
		var blend:=smoothstep(40. if light else 16.,77. if light else 54.,instant)
		var angle:=lerpf(.39 if light else .59,2.37 if light else 1.94,blend)+maxf(instant-54.,0.)*.007
		var distance:=lerpf(6.8,5.85,blend)
		var shake:float=car.impact*.043
		var focus:Vector3=car.position+start.basis*Vector3(0.,.75,-.46+.015*blend)
		shot.position=car.position+start.basis*Vector3(-distance*sin(angle),2.42+.44*blend+shake*cos(instant*3.3),distance*cos(angle))
		shot.look_at(focus,Vector3.UP)
		if first and frame in [10,26,29,31,36,52,55,61,77,91]:
			print("MOVIE ",frame," ",car.speed," ",car.damage," ",car.position," ",car._model.damage_model.debris.size()," peak=",car.frame.peak," broken=",car.frame.tears)
			if capture and preview:
				RenderingServer.force_draw()
				root.get_texture().get_image().save_png("user://qa-hit%d.png"%tick)
		# The offline writer advances audio only when another frame is sent.
		# Drain the active loops in the last two blocks before ending capture.
		if first and frame==90 and (tick>=93 or not two) and not Engine.get_write_movie_path().is_empty():
			g.audio.set_process(false)
			for player in g.audio.get_children():
				player.stop()
		await process_frame
	if not car.wrecked:
		push_error("Live impact failed")
		quit(1)
	else:
		quit()
