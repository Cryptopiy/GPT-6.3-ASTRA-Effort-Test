extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in 8:await process_frame
	var from:Vector3=g.v.position
	print("start ",from)
	for name in ["coast","desert","mountain","festival"]:
		g.menu("debug_panel")
		g.teleport(name)
		print("target ",g.world.pois[name]," instant ",g.v.position)
		g.menu("")
		for i in 12:await process_frame
		print("after ",g.v.position)
		if g.v.position.distance_to(g.world.pois[name])>15:push_error("Teleport")
	g.swap(1)
	Input.action_press("accelerate")
	for i in 200:await process_frame
	Input.action_release("accelerate")
	var end:Vector3=g.v.position
	Input.action_press("rewind")
	for i in 35:await process_frame
	Input.action_release("rewind")
	for i in 10:await process_frame
	print("rewind ",end," -> ",g.v.position)
	if end.distance_to(g.v.position)<6:push_error("Rewind")
	g.nav.plan(g.world.pois.coast)
	for i in 5:await process_frame
	print("GPS ",g.nav.distance," ",g.nav.guidance)
	if g.nav.distance<2000:push_error("GPS")
	quit()
