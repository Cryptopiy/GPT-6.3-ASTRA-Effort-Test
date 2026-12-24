extends SceneTree
var world
var road
var cycle=0
var distance=0.
var highest=0
var loaded=0
var missing=0
var times=PackedFloat32Array()
var end=0
func _initialize():
	road=preload("res://code/roads.gd").new()
	world=preload("res://code/world.gd").new()
	root.add_child(world)
	world.r=road
	world.dummy=true
	world.stream(road.points[0],true)
func _process(dt):
	var t=Time.get_ticks_usec()
	var k=int(distance/4)%road.loop_end
	var p=road.points[k]
	world.stream(p)
	highest=maxi(highest,world.live.size())
	if not world.live.has(world.cell_of(p)):missing+=1
	loaded=maxi(loaded,world.jobs.size())
	times.append((Time.get_ticks_usec()-t)*.001)
	if distance>=(cycle+1)*road.loop_end*4.:
		cycle+=1
		times.sort()
		print("STREAM LAP ",cycle," resident max ",highest," missing center ",missing," peak tasks ",loaded," published ",world.tile_count," total nodes ",get_node_count()," static bytes ",Performance.get_monitor(Performance.MEMORY_STATIC)," publish p99_ms ",times[int(.99*times.size())]," worst_ms ",times[-1])
		times.clear()
		if cycle==2:return true
	distance+=92./30.
	OS.delay_usec(2200)
	return false
