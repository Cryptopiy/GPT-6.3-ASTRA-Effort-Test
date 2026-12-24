extends SceneTree

func _init() -> void:
	var list := OS.get_cmdline_user_args()
	if list.is_empty():
		list = ["Strale"]
	for id in list:
		var scene := load("res://assets/imported/cars/"+id+".glb") as PackedScene
		var instance := scene.instantiate()
		root.add_child(instance)
		var found := {}
		var surfaces := {}
		var bounds := AABB()
		for node: Node in instance.find_children("*","MeshInstance3D",true,false):
			var mi := node as MeshInstance3D
			var label := String(mi.name).get_slice("__",1)
			found[label] = mi
			bounds = bounds.merge(mi.transform * mi.get_aabb())
			for index in mi.mesh.get_surface_count():
				var material := mi.mesh.surface_get_material(index)
				assert(material != null)
				surfaces[material.resource_name] = 1
				assert(mi.mesh.surface_get_arrays(index)[Mesh.ARRAY_TEX_UV] != null)
		for k in ["Body","Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR","Interior","Needle_RPM","Needle_Speed","Glass_F","Lights_F","Lights_R","Lights_Reverse","Steering","Disc_FL","Bumper_F","Bumper_R","Hood","Door_L","Door_R"]:
			if not k in found:
				printerr(found.keys())
				quit(1)
				return
		assert(found.Wheel_FL.position.x < 0 and found.Wheel_FL.position.z < 0)
		assert(found.Wheel_RR.position.x > 0 and found.Wheel_RR.position.z > 0)
		assert(found.Wheel_FL.get_aabb().get_center().length() < 0.04)
		assert(found.Lights_F.position.z < 0)
		assert(found.Needle_RPM.position.x<found.Needle_Speed.position.x and found.Needle_Speed.position.x<0)
		assert(found.Needle_Speed.get_aabb().size.x>.06 and found.Needle_RPM.position.y>.65)
		assert(bounds.size.z>3.5 and bounds.size.z<6)
		print(id," / parts ",found.size()," / envelope ",bounds.size," FL ", found.Wheel_FL.position," / materials ",surfaces.keys())
		instance.free()
	quit()
