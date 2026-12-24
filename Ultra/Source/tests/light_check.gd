extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var climate = load("res://scripts/climate.gd").new()
	root.add_child(climate)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.rotation.x=.35
	var g = load("res://assets/imported/props/arch.glb").instantiate()
	root.add_child(g)
	cam.position = Vector3(0,1.2,18)
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://sky.png")
	quit()
