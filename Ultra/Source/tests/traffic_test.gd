extends SceneTree
# Run: godot --headless --fixed-fps 120 --script tests/traffic_test.gd
const Traffic := preload("res://scripts/traffic.gd")
const World := preload("res://scripts/world.gd")
var host := World.new()
var sim := Traffic.new()
var car := RigidBody3D.new()
var failures := 0
var horns := 0
var frames := 0

func check(value: bool, message: String) -> void:
	print("OK  " if value else "FAIL ", message)
	failures += int(not value)

func _initialize() -> void:
	call_deferred("run")

func tick(count: int) -> void:
	for i in count:
		await physics_frame
		frames+=1

func run() -> void:
	root.add_child(host)
	host.build()
	car.freeze = true
	car.collision_layer = 2
	car.collision_mask = 4
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2,1.4,4.3)
	shape.shape = box
	shape.position.y = .85
	car.add_child(shape)
	root.add_child(car)
	root.add_child(sim)
	car.position = host.roads[0].points[0]
	sim.horn.connect(func(_pos:Vector3):horns+=1)
	sim.setup(host,car)
	var node_count := sim.get_child_count()
	check(sim.cars.size()==22 and sim.active_count()>5, "Pool and opening population %d/%d"%[sim.active_count(),sim.cars.size()])
	check(Traffic.junctions(host.roads).size()==host.routes.junctions.size(), "All junctions inferred from shared samples")
	var good := true
	for c in sim.cars:
		if c.wheels.size()<4 or not c.head or not c.rear:
			good = false
	check(good, "Wheel pivots and lamp surfaces")
	var peak_air_gap := 0.0
	var overlaps := 0
	for vehicle in sim.parked:
		for wheel in vehicle.find_children("*Wheel*","MeshInstance3D",true,false):
			var p: Vector3 = wheel.global_position - vehicle.global_basis.y*wheel.position.y
			var gap := absf(p.y-host.height_at(p.x,p.z))
			peak_air_gap = maxf(peak_air_gap,gap)
		for building: CollisionShape3D in host.scenery.collider.get_children():
			var p: Vector3 = building.to_local(vehicle.global_position)
			var half: Vector3 = building.shape.size * .5
			if absf(p.x)<half.x+2 and absf(p.z)<half.z+2:
				overlaps += 1
	check(sim.parked.size()>0 and overlaps==0,"No parking overlaps with buildings")
	check(peak_air_gap<.18,"Largest parked wheel/terrain deviation %.3f m"%peak_air_gap)
	var active := sim.active_count()
	sim.night = true
	sim.hour = 2.0
	await tick(80)
	check(sim.active_count()<active and sim.active_count()>0, "Scaled after midnight to %d"%sim.active_count())
	sim.density = 0
	await tick(50)
	check(sim.active_count()==0, "Traffic off")
	sim.night = false
	sim.hour = 12.0
	sim.density = 1.0
	await tick(50)
	check(sim.active_count()>active,"Rush to %d when density set to 1"%sim.active_count())
	for c in sim.cars:
		c.retire()
	sim._refresh = 1000.0
	var p := sim.lanes.pose(0,83,1)
	car.global_transform = p
	sim._last = p.origin
	var hatch = sim.cars[0]
	hatch.cruise = .84
	hatch.spawn(0,19,1,20,sim.lanes.pose(0,19,1))
	await tick(780)
	var gap: float = hatch.body.global_position.distance_to(car.global_position)
	check(hatch.speed<1.5 and gap>4 and gap<14 and not hatch.broken, "Stopped behind player, %.2f metres clearance centre-to-centre"%gap)
	check(horns>0,"Proximity horn")
	check(not hatch.body.freeze and hatch.body.collision_layer==4, "Nearby physics body active")
	sim.night = true
	await tick(20)
	check(sim._beams[0].visible and sim._beams[0].light_energy>0 and hatch.head.emission_energy_multiplier>2.0,"Nighttime headlight projector")
	sim.night = false
	car.global_transform = hatch.body.global_transform.translated(-hatch.body.global_basis.z*3.65)
	await tick(20)
	check(hatch.broken and hatch.body.gravity_scale>0,"Impact releases servo")
	await tick(910)
	check(not hatch.active or hatch.crash_age>7.0, "Stopped obstacle age")
	sim._balance(false)
	check(not hatch.broken or not hatch.active,"Wreck recovered from pool")
	for c in sim.cars:
		c.retire()
	# Overtake a farm vehicle on the opening straight.
	car.global_transform = sim.lanes.pose(0,2,1)
	sim._last = car.global_position
	var tractor = sim.cars[4]
	tractor.cruise = .96
	hatch.cruise = 1
	tractor.spawn(0,100,1,10,sim.lanes.pose(0,100,1))
	hatch.spawn(0,72,1,25,sim.lanes.pose(0,72,1))
	sim._plan(hatch)
	check(hatch.passing==tractor.slot, "Clear opposing lane selected")
	await tick(760)
	check(hatch.d>tractor.d and hatch.offset<.05 and not hatch.broken, "Overtake completed and returned to lane")
	hatch.retire()
	tractor.retire()
	# Follow a branch through the give-way apron.
	var link: Dictionary = host.roads[2]
	car.global_position = link.points[0]
	sim._last = car.global_position
	hatch.spawn(2,51,-1,14,sim.lanes.pose(2,51,-1))
	await tick(580)
	check(hatch.yielding and hatch.d<22 and hatch.d>11 and not hatch.broken, "Yield to crossing player on priority road")
	car.global_position += Vector3(0,25,42)
	await tick(760)
	check(hatch.road!=2 and not hatch.broken, "Connected turn onto primary")
	hatch.retire()
	sim.start_race(host.roads[0].points.slice(0,90))
	await tick(270)
	check(sim.race_progress().size()==2 and sim.race_progress()[0]>.05 and sim.race_progress()[0]<1, "Two rivals in progress")
	await tick(1400)
	check(sim.race_progress()==[1.0,1.0], "Rivals finish")
	sim.stop_race()
	await tick(5)
	check(sim.race_progress().is_empty(),"Race stopped")
	check(node_count==sim.get_child_count(),"Unchanged pooled body count")
	print("Traffic test: ",failures," failure(s) in ",frames," frames, ",sim.parked.size()," parked.")
	quit(int(failures>0))
