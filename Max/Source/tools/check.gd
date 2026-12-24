extends SceneTree
func _init():
	var node = load("res://assets/imported/Sirocco.glb").instantiate()
	root.add_child(node)
	for c in node.get_children():
		print(c.name, c.position, c.get_aabb() if c is MeshInstance3D else "")
	quit()
