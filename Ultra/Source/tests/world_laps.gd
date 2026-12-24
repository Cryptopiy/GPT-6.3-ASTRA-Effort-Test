extends SceneTree
# Stream at a simulated 324 km/h, including every bend. 60 updates/s.
# No movement correction or physics input is involved in this stress test.
var world := preload("res://scripts/world.gd").new()

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	root.add_child(world)
	world.build()
	var road: Dictionary = world.roads[0]
	var points: PackedVector3Array = road.points
	var km: PackedFloat32Array = road.km
	var steps := ceili(km[-1]/1.5)
	var failures := 0
	var pace := 760 if "--pace" in OS.get_cmdline_user_args() else 0
	for lap in 3:
		var index := 0
		var timings := PackedInt32Array()
		var peak := 0
		var maximum := 0
		for step in steps:
			var dist := minf(km[-1]-0.001,step*1.5)
			while index+1<km.size()-1 and km[index+1]<dist:
				index += 1
			var player := points[index].lerp(points[index+1],(dist-km[index])/(km[index+1]-km[index]))
			var start := Time.get_ticks_usec()
			world.update_focus(player)
			timings.append(Time.get_ticks_usec()-start)
			var key := Vector2i((player.x+2048.0)/256,(player.z+2048.0)/256)
			if not world.stream.near.has(key):
				failures +=1
			if world.stream.near.size()!=world.stream.completed-world.stream.retired:
				failures +=1
			peak = maxi(peak,world.stream.near.size())
			maximum = maxi(maximum,world.stream.jobs.size())
			if pace:
				OS.delay_usec(pace)
			await process_frame
		# Return to this lap's origin and flush pending queues.
		for i in 60:
			world.update_focus(points[0])
			OS.delay_msec(1)
			await process_frame
		var memory := Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0
		var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		timings.sort()
		print("Lap ",lap+1," samples ",steps," live ",world.stream.near.size()," peak ",peak," created ",world.stream.completed," retired ",world.stream.retired," nodes ",nodes," tasks ",maximum," static MiB ",snappedf(memory,0.01)," p99/p99.9/worst focus µs ",timings[roundi(steps*0.99)],"/",timings[roundi(steps*0.999)],"/",timings[-1]," errors ",failures)
	quit(1 if failures else 0)
