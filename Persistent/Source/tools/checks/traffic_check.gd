extends SceneTree
var game
var fails:=0
func record(crashed:Civilian)->void:
	var info:="BODY %d %s t %.2f road %d s %.1f dir %d v %.1f goal %.1f target error %.1f turn %.1f"%[crashed.tag,Civilian.MODELS[crashed.model_id],game.traffic.time,crashed.road_id,crashed.s,crashed.dir,crashed.velocity,crashed.goal,crashed.position.distance_to(crashed.target.origin),crashed.turn_length]
	for obj in crashed.get_colliding_bodies():
		var local_pos:=crashed.global_transform.affine_inverse()*obj.position
		info+=" <-> "+obj.name+" pose "+str(local_pos)
	print(info," player gap %.1f"%crashed.position.distance_to(game.driver.position))
func _initialize() -> void:
	go.call_deferred()
func confirm(value: bool,explanation: String) -> void:
	if not value:
		fails+=1
		printerr("FAIL ",explanation)
func ticks(n: int) -> void:
	for t in n:await physics_frame
func go() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.debug_scripted=true
	game.weather.cycle=false
	var flow=game.traffic
	if OS.get_cmdline_user_args().has("trace"):
		for vehicle in flow.pool:vehicle.bumped.connect(record)
	var driver: DriveCar=game.driver
	var r: RoadAtlas.Road=game.atlas.roads[1]
	await ticks(80)
	print("First seed ",flow.active," close ",flow.nearby," goal ",flow.desired())
	confirm(flow.active>=5,"first traffic")
	var moved: Dictionary={}
	for c in flow.pool:
		if c.running:moved[c.tag]=c.position
	await ticks(101)
	var n:=0
	for c in flow.pool:
		if c.running and moved.has(c.tag) and c.position.distance_to(moved[c.tag])>4:n+=1
	confirm(n>3,"lane progress")
	flow.clear()
	flow.spawn_timer=300
	var a=flow.pool[0]
	var s:=1782.
	driver.teleport(r.at(s,1,2.21,.016))
	a.wake(1,r,s-53.,1,flow.rng)
	a.outer=false
	a.velocity=15.5
	a.goal=15.5
	await ticks(640)
	print("Stopping / ",a.position.distance_to(driver.position)," m at ",a.velocity," braking events ",flow.braking_events," crash ",flow.collisions," sim ",a.simulating)
	confirm(a.simulating and a.velocity<.7 and a.position.distance_to(driver.position)>4.,"brake before player")
	flow.clear()
	flow.spawn_timer=300
	driver.teleport(r.at(s,1,2.21,.02),-r.at(s).basis.z*38.)
	a.wake(1,r,s+29.,1,flow.rng)
	a.outer=false
	a.velocity=4.
	a.goal=4.
	await ticks(180)
	print("Physical response ",flow.collisions," body released ",a.crashed," player damage ",driver.damage," velocity ",a.linear_velocity)
	confirm(a.crashed and flow.collisions>0 and driver.damage>0,"contact response")
	var forced:int=flow.collisions
	driver.repair()
	flow.set_density(0)
	await ticks(6)
	confirm(flow.active==0 and flow.nearby==0,"clear")
	flow.set_density(1.)
	game.jump_to("village")
	await ticks(50)
	var midday: int=flow.desired()
	flow.current_hour=1.
	confirm(flow.desired()<midday,"night adaptation")
	game.weather.set_hour(14.)
	for k in 4900:
		await physics_frame
		if k==1800:game.jump_to("harbor")
		if k==3200:game.jump_to("coast")
		if k==4400:game.jump_to("valley")
	print("Traffic pool ",flow.pool.size()," active ",flow.active," close ",flow.nearby," spawned ",flow.spawned," recycled ",flow.pooled," turns ",flow.turns," yields ",flow.yields," bumps ",flow.collisions)
	confirm(flow.turns>0 and flow.active>2 and flow.pooled>3 and flow.yields>0 and flow.active<=flow.pool.size(),"routing, priorities, recycling")
	confirm(flow.collisions==forced,"unexpected traffic collision")
	print("TRAFFIC FAILED ",fails)
	game.free()
	quit(fails)
