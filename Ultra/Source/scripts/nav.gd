extends Node3D
var world: Node
var v: RigidBody3D
var graph := AStar3D.new()
var ids := {}
var ribbon := MeshInstance3D.new()
var path := PackedVector3Array()
var target := Vector3.INF
var distance := 0.0
var assist := false
var index := 0
var elapsed := 0.
var mesh := ImmediateMesh.new()
var mat := StandardMaterial3D.new()
var guidance := ""

func setup(w:Node, car:RigidBody3D) -> void:
	v=car
	world=w
	for r in world.roads:
		var last := -1
		for p:Vector3 in r.points:
			if not ids.has(p):
				ids[p]=ids.size()
				graph.add_point(ids[p],p)
			if last>=0 and last!=ids[p]:
				graph.connect_points(last,ids[p])
			last=ids[p]
	add_child(ribbon)
	ribbon.mesh=mesh
	ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ribbon.material_override=mat

func stop() -> void:
	target=Vector3.INF
	distance=0.
	path.clear()
	mesh.clear_surfaces()
	guidance=""

func plan(dest:Vector3) -> void:
	var near:Dictionary=world.nearest(dest)
	target=world.roads[near.road].points[near.index]
	var cur:Dictionary=world.nearest(v.global_position)
	var here:Vector3=world.roads[cur.road].points[cur.index]
	path=graph.get_point_path(ids[here],ids[target])
	index=0
	elapsed=1.
	_measure()

func _measure() -> void:
	distance=0.
	for i in range(index,path.size()-1):
		distance+=path[i].distance_to(path[i+1])

func run(dt:float,event) -> void:
	elapsed+=dt
	if elapsed < .115: return
	elapsed=0.
	var points:=PackedVector3Array()
	var pos:=v.global_position
	if event.active>=0 and not event.jumping:
		var route:PackedVector3Array=event.route
		var start:int=event.progress
		points=route.slice(start,start+58)
	elif path.size()>0:
		var best:=INF
		for k in range(maxi(0,index-12),mini(index+42,path.size())):
			var d:=pos.distance_squared_to(path[k])
			if d<best:
				best=d
				index=k
		if pos.distance_to(target)<16:
			stop()
		elif best>400:
			plan(target)
			elapsed=0
		else:
			points=path.slice(index,index+58)
			_measure()
	elif assist:
		var c:Dictionary=world.nearest(pos)
		var road=world.roads[c.road]
		var i:int=c.index
		var sg:=1 if (road.points[mini(road.points.size()-1,i+1)]-road.points[maxi(0,i-1)]).dot(-v.basis.z)>=0 else -1
		for j in 55:
			if i<0 or i>=road.points.size(): break
			points.append(road.points[i]+road.side[i]*sg*road.width*.19)
			i+=sg
	_draw_path(points)

func _draw_path(points:PackedVector3Array) -> void:
	mesh.clear_surfaces()
	if points.size()<3: return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := Color("baff35c0") if path.size()>0 else Color("53ecffb0")
	guidance="ПРЯМО"
	for j in range(0,points.size()-2,2):
		var p:=points[j]+Vector3.UP*.112
		var f:=(points[j+1]-points[j]).normalized()
		var side:=f.cross(Vector3.UP).normalized()
		var lead:=mini(j+9,points.size()-1)
		var ahead:=(points[lead]-points[lead-1]).normalized()
		var angle:=f.signed_angle_to(ahead,Vector3.UP)
		if absf(angle)>.23 and guidance=="ПРЯМО":
			guidance=("НАЛЕВО" if angle>0 else "НАПРАВО")+"  %d м" % roundi(j*3.6)
		var col:=high
		if assist and v.speed>clampf(80./(absf(angle)+.18),46,270):
			col=Color("ff4556eb")
		for s in [-1.,1.]:
			for pt:Vector3 in [p+f*1.25,p+side*s*.63-f*.39,p+side*s*.62-f*1.1,p+f*1.25,p+side*s*.62-f*1.1,p+f*.42]:
				mesh.surface_set_color(col)
				mesh.surface_add_vertex(pt)
	mesh.surface_end()
