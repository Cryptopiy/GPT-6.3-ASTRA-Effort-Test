extends Node

# Give offscreen comparisons an explicit native render target. Only instantiate
# one copy of the simulation, including its world, audio nodes and cameras.
func _ready():
	var options=OS.get_cmdline_user_args()
	var scene=preload("res://main.tscn").instantiate()
	if "--native-qhd" in options and ("--preview" in options or "--bench" in options):
		var vp=SubViewport.new()
		vp.size=Vector2i(2560,1440)
		vp.size_2d_override=Vector2i(1600,900)
		vp.size_2d_override_stretch=true
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		vp.own_world_3d=true
		add_child(vp)
		vp.add_child(scene)
	else:
		add_child(scene)

func finish_capture():
	var vp=get_child(0)
	if vp is SubViewport:
		vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		vp.queue_free()
		for i in 4:await get_tree().process_frame
	get_tree().quit()
