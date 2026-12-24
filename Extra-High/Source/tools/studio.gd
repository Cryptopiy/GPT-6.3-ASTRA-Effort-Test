extends SceneTree
func _initialize():
	call_deferred("showroom")
func showroom():
	var world=Node3D.new()
	root.add_child(world)
	var cam=Camera3D.new()
	world.add_child(cam)
	cam.fov=37
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("889fbe")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=0.89
	cam.environment=env
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.91,.51,0)
	sun.light_energy=1.8
	world.add_child(sun)
	for vehicle in OS.get_cmdline_user_args():
		var model=load("res://assets/imported/"+vehicle+".glb").instantiate()
		world.add_child(model)
		for mesh in model.get_children():
			print(mesh.name,mesh.position,mesh.get_aabb().size)
			for j in mesh.mesh.get_surface_count():
				var mat=mesh.mesh.surface_get_material(j)
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		for side in [1,-1]:
			cam.position=Vector3(4.95,2.02,4.4*side)
			cam.look_at(Vector3(0,.83,0))
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+vehicle+str(side)+".png"))
		model.queue_free()
		await process_frame
	quit()
