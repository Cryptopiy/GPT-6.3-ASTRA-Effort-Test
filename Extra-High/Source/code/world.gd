extends Node3D
const Tour=preload("res://code/tour.gd")
var r
var asphalt:=ShaderMaterial.new()
var earth:=ShaderMaterial.new()
var meshes:Dictionary={}
var props:Dictionary={}
var live:Dictionary={}
var jobs:Dictionary={}
var far_tiles:Dictionary={}
var wanted:Dictionary={}
var last:=Vector2i(-500,-500)
var low:=false
var water:MeshInstance3D
var bird_nodes:Array=[]
var assets:Array
var tile_count:=0
func quality(high:bool):
	low=not high
	if dummy:return
	var view=get_viewport()
	view.scaling_3d_scale=1.0 if high else .66
	view.msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold=1.5 if high else 5.2
	for tile in live.values():
		for m in tile.get_children():
			if m is MultiMeshInstance3D:apply_range(m)
	for tile in far_tiles.values():tile.visibility_range_end=3200 if high else 1490
func apply_range(m):
	if not m.has_meta("default_range"):m.set_meta("default_range",m.visibility_range_end)
	m.visibility_range_end=m.get_meta("default_range")*(.55 if low else 1.)
var dummy:=false
func start(road,spawn:Vector3):
	r=road
	dummy=DisplayServer.get_name()=="headless"
	asphalt=Tour.shader("road",{"paving":"road.jpg","chips":"aggregate.jpg","relief":"road_n.jpg","fine":"aggregate_n.jpg","arm":"aggregate_arm.jpg","gravel":"dust.jpg","cobble":"pavers.jpg","cobble_n":"pavers_n.jpg","faults":"faults.png","patina":"patina.png"})
	earth=Tour.shader("earth",{"field_map":"scrub.jpg","det":"scrub_n.jpg","dust":"dust.jpg","dirt_n":"dust_n.jpg","cliff":"cliff.jpg","rock_n":"cliff_n.jpg","noise_map":"patina.png"})
	assets=JSON.parse_string(FileAccess.get_file_as_string("res://data/palette.json"))
	for key in assets:
		var scene=load("res://assets/imported/"+key+".glb").instantiate()
		var m=scene.get_child(0).mesh
		var mat=m.surface_get_material(0)
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.81
		meshes[key]=m
		scene.free()
	if not dummy:
		meshes.merge(Tour.kit("flora"),true)
		meshes.merge(Tour.kit("avenue"),true)
		meshes.merge(Tour.kit("transit"),true)
	load_props()
	if not dummy:
		lay_road()
		water=MeshInstance3D.new()
		water.mesh=PlaneMesh.new()
		water.mesh.size=Vector2(1800,1800)
		water.mesh.subdivide_width=240
		water.mesh.subdivide_depth=240
		water.material_override=Tour.shader("sea",{"tide":"patina.png","coast":"surf.png"})
		add_child(water)
		for i in 7:
			var m=MeshInstance3D.new()
			m.mesh=meshes.Bird
			add_child(m)
			bird_nodes.append(m)
		for x in range(-8,8):
			for z in range(-8,8):
				var cell=Vector2i(x,z)
				far_tiles[cell]=surface(make_tile(cell,8),earth)
		stream(spawn,true)
func cell_of(p:Vector3)->Vector2i:return Vector2i(floori(p.x/256),floori(p.z/256))
func load_props():
	scatter("res://data/dress.bin",assets)
	for key in ["verges","blocks"]:
		var prefix=Tour.BASE+key
		if FileAccess.file_exists(prefix+".json"):
			scatter(prefix+".bin",JSON.parse_string(FileAccess.get_file_as_string(prefix+".json")))
	if not dummy:dress(Vector2i(100,100),self)
func scatter(path:String,kinds:Array):
	var a=FileAccess.get_file_as_bytes(path).to_float32_array()
	for i in range(0,a.size(),9):
		var key=kinds[int(a[i])]
		var p=Vector3(a[i+1],a[i+2],a[i+3])
		if a[i+6]>0:r.obstacle(p,a[i+6])
		if key in ["Lamp","Lantern"]:r.lamps.append(p+Vector3.UP*(5.42 if key=="Lantern" else 7.7))
		if dummy or not meshes.has(key):continue
		var transform3=Transform3D(Basis.from_euler(Vector3(a[i+7],a[i+4],a[i+8])).scaled(Vector3.ONE*a[i+5]),p)
		var cell=cell_of(p)
		if a[i+5]>17 or key in ["Balloon","Tower","Fort","Windmill","Boat"]:
			cell=Vector2i(100,100)
		if not props.has(cell):props[cell]={}
		if not props[cell].has(key):props[cell][key]=[]
		props[cell][key].append(transform3)
func dress(cell:Vector2i,parent:Node3D):
	if not props.has(cell):return
	for key in props[cell]:
		var list=props[cell][key]
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[key]
		mm.instance_count=list.size()
		for j in list.size():mm.set_instance_transform(j,list[j])
		var m=MultiMeshInstance3D.new()
		m.multimesh=mm
		m.visibility_range_end=670 if cell.x!=100 else 3350
		if key in ["Crag","Mesa","Snow"]:m.visibility_range_end=583 if cell.x!=100 else 1350
		if key=="Boat":m.visibility_range_end=340
		if key.begins_with("Block"):m.visibility_range_end=428
		if key.begins_with("Walker") or key in ["Litter","Cafe"]:m.visibility_range_end=138
		if key.begins_with("Cable"):m.visibility_range_end=296
		if key in ["Pine","Oak","Palm","Bloom","Olive","Cypress"]:m.visibility_range_end=504
		if key in ["Grass","Poppy","Wheat","Shrub","Marker","Fence","Drain"]:m.visibility_range_end=370
		if key in ["Grass","Wheat","Poppy"]:m.visibility_range_end=149
		if key=="Shrub":m.visibility_range_end=226
		if key in ["Grass","Poppy","Wheat","Marker","Drain"] or cell.x==100:m.cast_shadow=0
		m.visibility_range_end_margin=30
		if cell.x!=100:apply_range(m)
		parent.add_child(m)
func animate(p:Vector3,time:float,wet:float):
	asphalt.set_shader_parameter("car_pos",p)
	asphalt.set_shader_parameter("car_dir",get_parent().car.forward)
	water.position=Vector3(snappedf(p.x,7.5),0.,snappedf(p.z,7.5))
	earth.set_shader_parameter("wet",wet)
	asphalt.set_shader_parameter("wet",wet)
	for j in bird_nodes.size():
		var t=time*.13+j*.135
		bird_nodes[j].position=p+Vector3(cos(t)*100,38+sin(t*4)*5+j*.7,sin(t)*141)
		bird_nodes[j].rotation=Vector3(sin(t*9),t,.31*sin(t*3))
func surface(a:Array,mat:Material,parent:Node3D=self)->MeshInstance3D:
	var m=MeshInstance3D.new()
	m.mesh=ArrayMesh.new()
	m.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.material_override=mat
	m.cast_shadow=0
	parent.add_child(m)
	return m
func lay_road():
	var k=0
	while k<r.total:
		var last_point=mini(r.ends[k],k+110)
		var v=PackedVector3Array()
		var normals=PackedVector3Array()
		var tangent=PackedFloat32Array()
		var uv=PackedVector2Array()
		var misc=PackedVector2Array()
		var colors=PackedColorArray()
		var idx=PackedInt32Array()
		for i in range(k,last_point+1):
			var w:float=r.width(i)
			var kind=r.kind(i)
			var surface_type=1 if r.bridge(i) or r.tunnel(i) else (kind if kind>=2 else 0)
			for sign_x in [-1,1]:
				var side=sign_x*(w+.84)
				var pos=r.points[i]+r.sides[i]*side
				v.append(pos+Vector3.UP*(.016*(3-kind)))
				var dir=r.points[mini(r.ends[i],i+1)]-r.points[maxi(r.first[i],i-1)]
				normals.append(r.sides[i].cross(dir).normalized())
				var ax=r.sides[i].normalized()
				tangent.append_array(PackedFloat32Array([ax.x,ax.y,ax.z,1.]))
				uv.append(Vector2(side,i*4))
				misc.append(Vector2(surface_type,w))
				var village=smoothstep(2779.,2784.,i)*smoothstep(-2863.,-2858.,-i)
				var town=1. if i<103 or (i>287 and i<350) or village>.0 or (i>8073 and i<8157) else 0.
				colors.append(Color(smoothstep(7,16,r.junction(i)),village,town))
			if i>k:
				var t=(i-k)*2
				idx.append_array(PackedInt32Array([t-2,t,t+1,t-2,t+1,t-1]))
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_NORMAL]=normals
		a[Mesh.ARRAY_TANGENT]=tangent
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_TEX_UV2]=misc
		a[Mesh.ARRAY_INDEX]=idx
		var strip=surface(a,asphalt)
		strip.visibility_range_end=1360
		strip.layers=2
		k=last_point+1 if last_point==r.ends[k] else last_point
func make_tile(c:Vector2i,step:int=2)->Array:
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var v=PackedVector3Array()
	var idx=PackedInt32Array()
	var norms=PackedVector3Array()
	var n=int(128.0/step)+1
	for z in n:
		for x in n:
			var xx=c.x*128+x*step
			var zz=c.y*128+z*step
			var y:float=r.land[(zz+1024)*2049+xx+1024]
			var p=Vector3(xx*2,y,zz*2)
			v.append(p)
			var ix=(zz+1024)*2049+xx+1024
			var dx=r.land[ix-1]-r.land[ix+1] if abs(xx)<1024 else 0.
			var dz=r.land[ix-2049]-r.land[ix+2049] if abs(zz)<1024 else 0.
			norms.append(Vector3(dx,4.,dz).normalized())
			if x*z>0:
				var t=z*n+x
				idx.append_array(PackedInt32Array([t-n-1,t-n,t,t-n-1,t,t-1]))
	# Dropped perimeter hides transitions between mesh resolutions.
	for side in 4:
		for j in n:
			var ix=[j,n*(n-1)+j,j*n,j*n+n-1][side]
			var k=v.size()
			v.append(v[ix]-Vector3.UP*17)
			norms.append(norms[ix])
			if j:
				var pre=ix-(1 if side<2 else n)
				idx.append_array(PackedInt32Array([pre,k-1,k,pre,k,ix]))
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=norms
	a[Mesh.ARRAY_INDEX]=idx
	return a
func schedule(c:Vector2i)->void:
	var box=[null]
	var handle=WorkerThreadPool.add_task(func():box[0]=make_tile(c))
	jobs[c]=[handle,box]
func publish(c:Vector2i,a:Array):
	if live.has(c):return
	var root=Node3D.new()
	add_child(root)
	live[c]=root
	if not dummy:
		surface(a,earth,root)
		dress(c,root)
		far_tiles[c].hide()
	tile_count+=1
func stream(p:Vector3,instant:=false):
	var center=cell_of(p)
	if last!=center:
		wanted.clear()
		last=center
		for x in range(-3,4):
			for z in range(-3,4):
				var c=center+Vector2i(x,z)
				if x*x+z*z>11 or c.x< -8 or c.y< -8 or c.x>7 or c.y>7:continue
				wanted[c]=true
				if not live.has(c) and not jobs.has(c):
					if instant and abs(x)+abs(z)<3:publish(c,make_tile(c))
					else:schedule(c)
		for c in live.keys():
			if wanted.has(c):continue
			live[c].queue_free()
			if not dummy:far_tiles[c].show()
			live.erase(c)
	var quota=3
	for c in jobs.keys():
		if WorkerThreadPool.is_task_completed(jobs[c][0]):
			WorkerThreadPool.wait_for_task_completion(jobs[c][0])
			if wanted.has(c):publish(c,jobs[c][1][0])
			jobs.erase(c)
			quota-=1
			if quota<=0:return
func _exit_tree():
	Tour.materials.clear()
	Tour.catalog.clear()
	for job in jobs.values():WorkerThreadPool.wait_for_task_completion(job[0])
