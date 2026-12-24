extends SceneTree
func _initialize():
 for car in ["Corsa","Pico","Oak"]:
  var a=load("res://assets/imported/"+car+".glb").instantiate()
  for i in a.get_children():
   print(i.name," ",i.position," ",i.mesh.surface_get_material(0).resource_name)
  a.free()
 quit()
