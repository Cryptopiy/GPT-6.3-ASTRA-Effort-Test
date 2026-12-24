extends RefCounted

# Two non-contact opponents. Follow race geometry rather than chasing the
# player's velocity so the finish time is repeatable on every difficulty.
var racers: Array[Node3D] = []
var wheels: Array = []
var path := PackedVector3Array()
var meters := PackedFloat32Array()
var progress: Array[float] = []
var distances := [-11.0,-19.0]
var speeds := [22.0,24.0]

func start(parent: Node3D, route: PackedVector3Array) -> void:
	path.clear()
	meters.clear()
	for point in route:
		if path.is_empty():
			meters.append(0.0)
		elif path[-1].distance_squared_to(point)<.001:
			continue
		else:
			meters.append(meters[-1]+point.distance_to(path[-1]))
		path.append(point)
	if meters.size()<2:
		return
	for n in 2:
		var scene: PackedScene = load("res://assets/imported/cars/%d.glb"%[3,6][n])
		var visual: Node3D = scene.instantiate()
		var tires := []
		for mesh: MeshInstance3D in visual.find_children("*","MeshInstance3D",true,false):
			mesh.visibility_range_end = 290.0
			if mesh.name.begins_with("Wheel_"):
				tires.append(mesh)
			for k in mesh.mesh.get_surface_count():
				var mat := mesh.get_active_material(k) as StandardMaterial3D
				if mat and mat.resource_name.begins_with("Paint"):
					mat = mat.duplicate()
					mat.albedo_color = Color(["f05832","18c4c4"][n])
					mesh.set_surface_override_material(k,mat)
		wheels.append(tires)
		racers.append(visual)
		progress.append(0.0)
		parent.add_child(visual)
		distances[n] = -11.0-8*n
		speeds[n] = 22.0 + 2*n
	advance(0.0)

func stop() -> void:
	for actor in racers:
		actor.queue_free()
	wheels.clear()
	racers.clear()
	progress.clear()

func _sample(d: float) -> Vector3:
	var i := clampi(meters.bsearch(d)-1,0,path.size()-2)
	return path[i].lerp(path[i+1],inverse_lerp(meters[i],meters[i+1],d))

func advance(dt: float) -> void:
	for n in racers.size():
		if progress[n]>=1:
			continue
		var d: float = distances[n]
		var pos := _sample(d)
		var f := _sample(d-3).direction_to(_sample(d+3))
		var probe := _sample(d+36).direction_to(_sample(d+49))
		var apex := sqrt((355.0+n*54)/maxf(.03,f.angle_to(probe)))
		var goal := minf(58.0-n*5.0,apex)
		speeds[n] = move_toward(speeds[n],goal,dt*(8.7-n if speeds[n]<goal else 14.0))
		distances[n] += speeds[n]*dt
		progress[n] = clampf(distances[n]/meters[-1],0.0,1.0)
		racers[n].global_transform = Transform3D(Basis.looking_at(f,Vector3.UP),
			pos+Vector3.UP*.066+f.cross(Vector3.UP).normalized()*(1.59 if n==0 else -1.59))
		for wheel: Node3D in wheels[n]:
			wheel.rotation.x = -fmod(d/.348,TAU)
		if progress[n]>=1.0:
			racers[n].visible = false
