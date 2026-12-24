extends SceneTree
func _initialize():
	go.call_deferred()
func go():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in range(5):await process_frame
	await RenderingServer.frame_post_draw
	print("draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../weather.png"))
	quit()
