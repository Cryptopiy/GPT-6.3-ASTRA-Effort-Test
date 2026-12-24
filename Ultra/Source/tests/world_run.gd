extends SceneTree
var world := preload("res://scripts/world.gd").new()
func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	root.add_child(world)
	world.build()
	print("Static atlas: ",world.scenery.stats," parking: ",world.parking.size())
	await physics_frame
	var points: PackedVector3Array = world.roads[0].points
	var missed := 0
	var hits := {}
	var space := world.get_world_3d().direct_space_state
	for k in points.size():
		var p:Vector3 = points[k]+world.roads[0].side[k]*3.25
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP,p+Vector3.DOWN)
		var test_result := space.intersect_ray(ray)
		if test_result.is_empty() or absf(test_result.position.y-p.y)>0.045:
			missed += 1
			if missed<4:
				print("GROUND CONTACT ERROR ",p," result ",test_result)
		var surface := world.surface(p)
		hits[surface] = hits.get(surface,0)+1
	print("Driveable loop surfaces ",hits," contact errors ", missed," of ",points.size())
	for i in range(30):
		world.update_focus(points[i])
		await process_frame
	print("Stream active: ",world.stream.near.size())
	quit()
