extends SceneTree
# Follow the centre line at 270 km/h to sample streaming traffic and its
# off-camera spawning policy. This is not a player vehicle dynamics test.
# godot --headless --fixed-fps 30 --script tests/traffic_lap.gd
class Atlas extends RefCounted:
	var routes := preload("res://scripts/world_routes.gd").new()
	var roads: Array
	func build() -> void:
		routes.build()
		roads = routes.roads
	func nearest(p: Vector3) -> Dictionary:
		var h := routes.closest(p)
		return {road=h.x,index=h.y}

var w := Atlas.new()
var v := RigidBody3D.new()
var cam := Camera3D.new()
var traffic := preload("res://scripts/traffic.gd").new()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	w.build()
	v.freeze = true
	v.collision_layer = 0
	v.collision_mask = 0
	root.add_child(v)
	root.add_child(cam)
	root.add_child(traffic)
	v.global_position = w.roads[0].points[0]
	cam.global_position = v.global_position+Vector3.UP*2
	cam.look_at(w.roads[0].points[8])
	traffic.setup(w,v)
	var seen := {}
	var near := {}
	var active_slots := {}
	var previous: Dictionary = {}
	var started := Time.get_ticks_msec()
	var peak := 0
	var closest := INF
	var worst_gap := 0.0
	var worst_location := 0.0
	var gap := 0.0
	var spawns := 0
	var empty := 0
	var helpers := traffic.get_child_count()
	var density_samples := 0
	var visual_pop := 0
	var regions := {}
	var collisions := 0
	var sim_ticks := 0
	var distance := 0.0
	var total: float = w.roads[0].km[-1]
	while distance<total:
		var tr := traffic.lanes.pose(0,distance,1,1.0/1.92)
		v.global_transform = tr
		cam.global_transform = tr.translated_local(Vector3(0,2.5,6))
		await physics_frame
		var close := 0
		var moving := 0
		var active := {}
		for driver in traffic.cars:
			if not driver.active:
				continue
			var p: Vector3 = driver.body.global_position
			var dist := p.distance_to(v.global_position)
			active[driver.slot] = p
			if driver.broken:
				collisions+=1
			if sim_ticks>40 and (not previous.has(driver.slot) or p.distance_squared_to(previous[driver.slot])>200):
				spawns+=1
				if dist<369 and cam.is_position_in_frustum(p):
					visual_pop+=1
			if dist<85:
				close+=1
				near[driver.kind]=true
			closest = minf(closest,dist)
			moving += 1
			seen[driver.kind]=true
			regions[driver.road] = true
			active_slots[driver.slot]=true
		if close==0:
			gap+=75./120.
			if gap>worst_gap:
				worst_location = distance
				worst_gap = gap
		else:
			gap = 0.0
		previous=active
		density_samples += moving
		peak=maxi(peak,moving)
		empty += int(moving==0)
		distance+=75./120.
		sim_ticks += 1
	var wall := float(Time.get_ticks_msec()-started)/1000.0
	print("Full lap %.1f m | %.2fs CPU-host wall | %d slots reused | peak %d | mean %.1f | empty %d | worst gap %.1f m without a neighbour in 85m" % [distance, wall, active_slots.size(),peak,float(density_samples)/sim_ticks,empty,worst_gap])
	print("Largest gap ended at ",worst_location)
	print("types seen ",seen.keys()," near ",near.keys()," routes ",regions.keys()," spawns ",spawns," visual pops ",visual_pop," crashed NPC ticks ",collisions," closest ",closest)
	var ok := seen.size()==6 and empty==0 and spawns>35 and visual_pop==0 and traffic.get_child_count()==helpers and not regions.has(8)
	print("Traffic lap ","PASS" if ok else "FAIL")
	quit(int(not ok))
