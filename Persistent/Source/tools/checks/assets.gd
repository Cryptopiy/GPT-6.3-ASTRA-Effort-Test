extends SceneTree
var models:=0
var meshes:=0
var materials:=0
var triangles:=0
var failed:=0
func check(ok:bool,label:String)->void:
	if ok:return
	failed+=1
	if failed<=22:print("FAIL ",label)
func _initialize()->void:scan.call_deferred()
func scan()->void:
	var groups:Dictionary={"cars":10,"traffic":6,"settlements":43,"props":20,"nature":22}
	for key:String in groups:
		var path:="res://assets/imported/"+key+"/"
		var prior:=models
		for file:String in DirAccess.get_files_at(path):
			if not file.ends_with(".glb"):continue
			inspect(path+file)
		print("FILES ",key," ",models-prior," expected ",groups[key])
		check(models-prior==groups[key],key)
	print("ASSETS ",models," MESHES ",meshes," MATERIAL SLOTS ",materials," TRIANGLES ",triangles," FAILURES ",failed)
	quit(1 if failed else 0)
func inspect(path:String)->void:
	var packed:=load(path) as PackedScene
	check(packed!=null,path)
	if not packed:return
	var asset:=packed.instantiate()
	root.add_child(asset)
	models+=1
	var found:=asset.find_children("*","MeshInstance3D",true,false)
	check(not found.is_empty(),path+" has geometry")
	for node:MeshInstance3D in found:
		var mesh:=node.mesh
		check(mesh!=null and mesh.get_surface_count()>0,path+" nonempty")
		if mesh==null:continue
		meshes+=1
		var box:=node.global_transform*node.get_aabb()
		check(box.is_finite() and box.size.length()>.001,path+" "+String(node.name)+" dimensions")
		for n in mesh.get_surface_count():
			materials+=1
			var mat:=node.get_active_material(n)
			check(mat!=null,path+" "+String(node.name)+" material")
			var arr:=mesh.surface_get_arrays(n)
			var position:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			check(position.size()>=3,path+" points")
			check(arr[Mesh.ARRAY_TEX_UV]!=null and arr[Mesh.ARRAY_TEX_UV].size()==position.size(),path+" UV")
			check(arr[Mesh.ARRAY_NORMAL]!=null and arr[Mesh.ARRAY_NORMAL].size()==position.size(),path+" normals")
			triangles+=(arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null else position.size())/3
	asset.free()
