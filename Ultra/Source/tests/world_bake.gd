extends SceneTree
func _initialize() -> void:
	var route := preload("res://scripts/world_routes.gd").new()
	route.build()
	var atlas := preload("res://scripts/world_map.gd").new()
	atlas.bake(route)
	var result := ResourceSaver.save(atlas, "res://scripts/world_map.res", ResourceSaver.FLAG_COMPRESS)
	print("World map baked in ",Time.get_ticks_msec()," ms, result=",error_string(result))
	quit(result)
