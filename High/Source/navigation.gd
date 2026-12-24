extends Node3D
var graph=AStar2D.new()
var w
var last_point=Vector2.INF
var last_start=Vector2.INF
var route=PackedVector2Array()
var path_length=0.
var line_mesh=ImmediateMesh.new()
var mat=StandardMaterial3D.new()
func setup(world):
	w=world
	var node=MeshInstance3D.new()
	node.mesh=line_mesh
	node.cast_shadow=0
	add_child(node)
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("4ef7d9")
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var cells={}
	for r in 8:
		var off=w.starts[r]
		var end=off+w.lengths[r]-1
		var prev=-1
		for j in range(off,end+4,4):
			var idx=mini(j,end)
			var p=w.flat(w.road[idx])
			graph.add_point(idx,p)
			if prev!=-1:graph.connect_points(prev,idx)
			var cell=Vector2i(floor(p.x/12),floor(p.y/12))
			for x in range(-1,2):
				for y in range(-1,2):
					for k in cells.get(cell+Vector2i(x,y),[]):
						if w.rid[k]!=r and graph.get_point_position(k).distance_to(p)<9:graph.connect_points(idx,k)
			if not cells.has(cell):cells[cell]=[]
			cells[cell].append(idx)
			prev=idx
			if idx==end:break
		if r<2:graph.connect_points(off,end)
func update_route(p:Vector2,to:Vector2):
	if to==last_point and (to==Vector2.INF or p.distance_to(last_start)<14):return
	last_point=to
	last_start=p
	line_mesh.clear_surfaces()
	route.clear()
	if to==Vector2.INF:return
	var a=graph.get_closest_point(p)
	var b=graph.get_closest_point(to)
	route=graph.get_point_path(a,b)
	if route.size()<2:return
	path_length=p.distance_to(route[0])+to.distance_to(route[-1])
	line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	for i in range(1,route.size()):
		var v=route[i]-route[i-1]
		path_length+=v.length()
		if i>45:continue
		var u=v.normalized()
		var center=route[i]-u.orthogonal()*2.56
		for side in [-1,1]:
			for offset in [Vector2(0,0),Vector2(.98,side*.9),Vector2(.68,side*.9),Vector2(0,0),Vector2(.31,0),Vector2(.98,side*.9)]:
				var q=center-u*offset.x+u.orthogonal()*offset.y
				line_mesh.surface_add_vertex(Vector3(q.x,w.height(q)+.12,q.y))
	line_mesh.surface_end()
