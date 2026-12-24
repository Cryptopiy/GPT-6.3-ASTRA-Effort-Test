extends SceneTree
func _initialize():
	start.call_deferred()
func press(k,on):
	var e=InputEventKey.new()
	e.pressed=on
	e.physical_keycode=k
	e.keycode=k
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func start():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.file="user://keycheck.json"
	g.go(0)
	g.density=0.
	press(KEY_W,true)
	for i in 180:await physics_frame
	print("INPUT W ",g.player.speed," m/s")
	assert(g.player.speed>10.)
	press(KEY_W,false)
	press(KEY_D,true)
	var before=g.player.yaw
	for i in 44:await physics_frame
	print("INPUT D ",g.player.yaw-before)
	assert(abs(g.player.yaw-before)>.07)
	press(KEY_D,false)
	press(KEY_TAB,true)
	await process_frame
	print("INPUT TAB ",g.mode)
	assert(g.mode=="garage")
	press(KEY_TAB,false)
	press(KEY_8,true)
	await process_frame
	print("INPUT 8 ",g.player.spec.title)
	assert(g.id==7)
	press(KEY_8,false)
	press(KEY_ENTER,true)
	await process_frame
	print("INPUT ENTER ",g.mode)
	assert(g.mode=="")
	press(KEY_ENTER,false)
	quit()
