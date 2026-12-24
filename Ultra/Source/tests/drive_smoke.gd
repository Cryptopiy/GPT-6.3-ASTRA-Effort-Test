extends SceneTree

# Run with --fixed-fps 60, add -- --pictures for rendered shots in user://.
const Vehicle = preload("res://scripts/vehicle.gd")
const Inputs = preload("res://scripts/inputs.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	Inputs.bind()
	var floor_body := StaticBody3D.new()
	floor_body.set_script(load("res://tests/drive_floor.gd"))
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(600,5,500)
	floor_body.add_child(collider)
	floor_body.position = Vector3(0,-2.5,0)
	root.add_child(floor_body)
	var screenshots := "--pictures" in OS.get_cmdline_user_args()
	if screenshots:
		var climate = load("res://scripts/climate.gd").new()
		root.add_child(climate)
		var path := MeshInstance3D.new()
		path.mesh = PlaneMesh.new()
		path.mesh.size = Vector2(16,400)
		var pavement := StandardMaterial3D.new()
		pavement.albedo_color = Color("646571")
		path.mesh.material = pavement
		root.add_child(path)
		var arch = load("res://assets/imported/props/arch.glb").instantiate()
		root.add_child(arch)
		arch.position.z = -19
	var vehicle := Vehicle.new()
	vehicle.world = floor_body
	root.add_child(vehicle)
	var cam := preload("res://scripts/drive_cam.gd").new()
	root.add_child(cam)
	cam.vehicle = vehicle
	print("Save folder ",ProjectSettings.globalize_path("user://"))
	for id in [5,0,1,2,3,4,6,7,8,9]:
		vehicle.select(id)
		vehicle.reset_at(Transform3D.IDENTITY)
		cam.snap()
		var model = vehicle._model
		assert(model != null)
		assert(model.steering and model.shell and model.rim and model.stripes)
		assert(model.tail and model.head and model.reverse)
		assert(model.tach and model.needle)
		var spans := Vector3.ZERO
		for j in 4:
			var pivot: Vector3 = model.wheels[j].position
			var target: Vector3 = vehicle._anchors[j]+Vector3.UP*vehicle.spec.radius
			assert(pivot.distance_to(target)<0.01)
			assert(model.discs[j].position.distance_to(target)<0.01)
			spans = spans.max(model.wheels[j].get_aabb().size)
		print(vehicle.spec.title," wheels ",spans," color ",model.shell.albedo_color)
		if screenshots:
			for mode in [0,1,2,3] if id==5 else [0,2]:
				cam.mode = mode
				cam.snap()
				for k in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://vehicle_%d_%d.png"%[id,mode])
		var baseline := vehicle.stats(id)
		vehicle.configure({"paint":"23ffe5","finish":1,"rim_color":"efa733","rims":1,"stripes":true,"weight":2,"engine":2,"tires":1})
		assert(model.stripes.visible)
		assert(model.shell.albedo_color.to_html(false)=="23ffe5")
		assert(model.wheels[0].mesh != model.base_wheels[0])
		assert(vehicle.mass<baseline.mass and vehicle.stats(id,vehicle.custom).power>baseline.power)
		vehicle.night = true
		model.refresh()
		assert(model.lamps[0].visible)
		vehicle.night = false
		vehicle.configure({"rims":0})
		assert(model.wheels[0].mesh == model.base_wheels[0])
		if not screenshots:
			Input.action_press("accelerate")
			for k in 120:
				await physics_frame
			Input.action_release("accelerate")
			assert(vehicle.speed>3.0)
			print("Speed ",vehicle.speed)
	print("ALL MODELS PASS")
	quit()
