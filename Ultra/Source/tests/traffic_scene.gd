extends SceneTree
# Optional visual QA. Run with a rendering driver, e.g.
# godot --fixed-fps 30 --resolution 960x540 --script tests/traffic_scene.gd
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world := preload("res://scripts/world.gd").new()
	var sky := preload("res://scripts/climate.gd").new()
	var roads := preload("res://scripts/traffic.gd").new()
	var car := RigidBody3D.new()
	var cam := Camera3D.new()
	car.freeze = true
	root.add_child(world)
	world.build()
	root.add_child(sky)
	root.add_child(car)
	root.add_child(cam)
	root.add_child(roads)
	car.global_position = world.roads[0].points[0]
	roads.setup(world,car)
	cam.fov = 51.0
	var h := roads.cars[0]
	for shot in 3:
		var tr: Transform3D = h.body.global_transform if shot!=1 else roads.parked[0].global_transform
		if shot==2:
			sky.hour = 21
			sky.refresh()
			roads.night = true
			h.beep_cd = 5.01
		for k in 4:
			if shot!=1:
				tr = h.body.global_transform
			world.update_focus(tr.origin)
			cam.global_transform = tr
			cam.position = tr*Vector3(-4.9,2.35,-7.6 if shot==2 else 7.6)
			cam.look_at(tr.origin+Vector3.UP)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://traffic_%d.png"%shot)
	print(ProjectSettings.globalize_path("user://"))
	quit()
