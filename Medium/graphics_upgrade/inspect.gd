extends SceneTree
func _initialize():
 for n in ["Heath","Fan","Facade0","Local0","Grove","Bluff","Corsa"]:
  var model=load("res://assets/imported/"+n+".glb").instantiate()
  var mesh=model.get_child(0).mesh
  for k in mesh.get_surface_count():
   var m=mesh.surface_get_material(k)
   var c=mesh.surface_get_arrays(k)[Mesh.ARRAY_COLOR]
   print(n," ",m.resource_name," ",m.vertex_color_use_as_albedo," ",m.albedo_color," ",c[0] if c!=null else "missing")
  model.free()
 quit()
