extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var cam=Camera3D.new()
	root.add_child(cam)
	var light=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-47,32,0)
	light.light_energy=1.8
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("9ab2cc")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("eaeefe")
	env.ambient_light_energy=0.74
	cam.environment=env
	cam.fov=32
	for n in "Vela Pico Forma Riot Comet Linea Brava Atlas Mesa Perla".split(" "):
		var o=load("res://assets/imported/"+n+".glb").instantiate()
		root.add_child(o)
		if n=="Vela":
			for j in o.get_children(): print(j.name," ",j.position)
		for d in [1,-1]:
			cam.position=Vector3(3.96,2.05,4.88*d)
			cam.look_at(Vector3(0,.72,0))
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("../shots/"+n+str(d)+".png")
		o.free()
	quit()
