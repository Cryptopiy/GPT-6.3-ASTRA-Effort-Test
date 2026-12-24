extends SceneTree
# Run with a rendering driver to review the traffic masters in engine.
func _initialize() -> void:
	call_deferred("_preview")

func _preview() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("c9deef")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d9e6ff")
	e.ambient_light_energy = 0.49
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	stage.add_child(env)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.scale *= 60
	var neutral := StandardMaterial3D.new()
	neutral.albedo_color = Color("8796a1")
	ground.material_override = neutral
	stage.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.57
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-45,42,0)
	stage.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 13.6
	cam.position = Vector3(0,12,27)
	stage.add_child(cam)
	cam.look_at(Vector3.UP)
	for i in 6:
		var model: Node3D = load("res://assets/imported/traffic/%d.glb"%i).instantiate()
		stage.add_child(model)
		model.position = Vector3((i%3-1)*7.25,0,-6.2 if i<3 else 6.2)
		model.rotation_degrees.y = -45
		print(i," ",model.get_child(0).name," ",model.get_child(1).position)
	for facing in 2:
		for k in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("user://fleet%d.png"%facing))
		for j in range(4,10):
			stage.get_child(j).rotation_degrees.y += 180
	print(ProjectSettings.globalize_path("user://"))
	quit()
