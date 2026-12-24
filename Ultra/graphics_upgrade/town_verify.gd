extends SceneTree
func _initialize():
	call_deferred("_test")
func _test():
	var host=preload("res://scripts/world.gd").new()
	root.add_child(host)
	host.build()
	var issues := 0
	var buildings=host.scenery.collider.get_children()
	for b:CollisionShape3D in buildings:
		var half_size:Vector3=b.shape.size*.5
		if b.shape.size.z<4.6:
			continue
		var closest_road=INF
		var closest_id=null
		for road:Dictionary in host.roads:
			var r=.5*road.width
			for c:Vector3 in road.points:
				if c.distance_squared_to(b.position)>900:
					continue
				var p:Vector3=b.to_local(c).abs()-half_size
				var clearance=Vector2(maxf(p.x,0),maxf(p.z,0)).length()-r
				if clearance<closest_road:
					closest_road=clearance
					closest_id=road.name
		if closest_road<2:
			print("Corner ",b.position," clearance ",closest_road," m to ",closest_id)
			issues+=1
	print(buildings.size()," buildings and ",issues," corners closer than 2m to road")
	quit()

