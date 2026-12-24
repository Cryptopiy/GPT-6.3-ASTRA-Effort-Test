extends Node3D
const W=[6.1,5.0,7.0,6.0,4.8,4.2,4.3,4.3]
var road:PackedVector3Array
var lengths:PackedInt32Array
var starts:Array[int]=[]
var rid:PackedInt32Array
var terrain:PackedFloat32Array
var base:PackedFloat32Array
var near:PackedInt32Array
var distance:PackedFloat32Array
var mats=[]
var parts=[]
var batches={}
var props={}
var last=Vector2.INF
var roots={}
var scale_lod=1.
var limits={}
var ground=ShaderMaterial.new()
func grid(p:Vector2)->int:
	return clampi(roundi(p.y*.25)+512,0,1024)*1025+clampi(roundi(p.x*.25)+512,0,1024)
func closest(p:Vector2)->int:
	var n=near[grid(p)]
	var best:float=INF
	var id=n
	for i in range(maxi(0,n-2),mini(road.size(),n+3)):
		var d=p.distance_squared_to(flat(road[i]))
		if d<best:
			best=d
			id=i
	return id
func flat(v:Vector3)->Vector2:
	return Vector2(v.x,v.z)
func advance(n:int,k:int)->int:
	var r=rid[n]
	if r<2:return starts[r]+posmod(n-starts[r]+k,lengths[r])
	return clampi(n+k,starts[r],starts[r]+lengths[r]-1)
func tangent(n:int)->Vector2:
	return flat(road[advance(n,2)]-road[advance(n,-2)]).normalized()
func lateral(n:int,p:Vector2)->float:
	return tangent(n).cross(p-flat(road[n]))
func interp(a:PackedFloat32Array,p:Vector2)->float:
	var x=clampf(p.x*.25+512,0,1023.999)
	var z=clampf(p.y*.25+512,0,1023.999)
	var j=int(z)*1025+int(x)
	return lerpf(lerpf(a[j],a[j+1],fmod(x,1)),lerpf(a[j+1025],a[j+1026],fmod(x,1)),fmod(z,1))
func height(p:Vector2)->float:
	var i=grid(p)
	var k=rid[near[i]]
	var d=distance[i]-W[k]
	if d>4:return interp(terrain,p)
	var h=interp(base,p)+.009*(8-k)
	if d< -3:return h
	var n=closest(p)
	return lerpf(h,interp(terrain,p),smoothstep(-.2,1.3,absf(lateral(n,p))-W[rid[n]]))
func region(p:Vector2)->int:
	if p.x< -1230:return 0
	if p.y< -556:return 1
	if p.x>640:return 2
	return 3
func surface(p:Vector2,n:int)->int:
	var k=rid[n]
	if p.distance_to(flat(road[n]))<=W[k]+.23:
		if k>=5:return 2 if k==5 else 3
		if k==0 and n>=477 and n<=653:return 1
		return 0
	return 5 if region(p)==2 or height(p)<5 else 4
func mesh_node(a:Array,m:Material,center:Vector2,radius:float)->void:
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,m)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.cast_shadow=0
	add_child(node)
	parts.append([node,center,radius])
func indices(nx:int,ny:int)->PackedInt32Array:
	var idx=PackedInt32Array()
	for y in ny-1:
		for x in nx-1:
			var i=y*nx+x
			idx.append_array(PackedInt32Array([i,i+nx,i+1,i+1,i+nx,i+nx+1]))
	return idx
func setup():
	var f=FileAccess.open("res://assets/island.bin",FileAccess.READ)
	lengths=f.get_buffer(32).to_int32_array()
	var off=0
	for i in 8:
		starts.append(off)
		for j in lengths[i]:rid.append(i)
		off+=lengths[i]
	road=f.get_buffer(off*12).to_vector3_array()
	const N=1025*1025
	terrain=f.get_buffer(N*4).to_float32_array()
	base=f.get_buffer(N*4).to_float32_array()
	distance=f.get_buffer(N*4).to_float32_array()
	near=f.get_buffer(N*4).to_int32_array()
	var vs=f.get_buffer(N*12).to_vector3_array()
	var ns=f.get_buffer(N*12).to_vector3_array()
	var cs=f.get_buffer(N*16).to_color_array()
	ground.shader=load("res://terrain.gdshader")
	var idx=indices(65,65)
	for y in 16:
		for x in 16:
			var v=PackedVector3Array()
			var normals=PackedVector3Array()
			var colors=PackedColorArray()
			for j in 65:
				var k=(y*64+j)*1025+x*64
				v.append_array(vs.slice(k,k+65))
				normals.append_array(ns.slice(k,k+65))
				colors.append_array(cs.slice(k,k+65))
			var a=[]
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX]=v
			a[Mesh.ARRAY_NORMAL]=normals
			a[Mesh.ARRAY_COLOR]=colors
			a[Mesh.ARRAY_INDEX]=idx
			mesh_node(a,ground,Vector2(x-7.5,y-7.5)*256,1720)
	f=FileAccess.open("res://assets/ribbons.bin",FileAccess.READ)
	for r in 8:
		var m=ShaderMaterial.new()
		m.shader=load("res://road.gdshader")
		m.set_shader_parameter("dirt",r>=5)
		mats.append(m)
		var l=f.get_32()
		var v=f.get_buffer(l*60).to_vector3_array()
		var uv=f.get_buffer(l*40).to_vector2_array()
		var far=f.get_buffer(l*20).to_float32_array()
		for start in range(0,l-1,128):
			var n=mini(129,l-start)
			var a=[]
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX]=v.slice(start*5,(start+n)*5)
			var colors=PackedColorArray()
			var normals=PackedVector3Array()
			for j in range(start*5,(start+n)*5):
				colors.append(Color(far[j],0,0))
				normals.append(Vector3.UP)
			a[Mesh.ARRAY_NORMAL]=normals
			a[Mesh.ARRAY_TEX_UV]=uv.slice(start*5,(start+n)*5)
			a[Mesh.ARRAY_COLOR]=colors
			a[Mesh.ARRAY_INDEX]=indices(5,n)
			mesh_node(a,m,flat(v[(start+n/2)*5]),1120)
func stream(p:Vector2):
	if last.distance_to(p)<42:return
	last=p
	update_tiles(p)
	for a in parts:a[0].visible=p.distance_to(a[1])<a[2]*scale_lod

var detail=preload("res://detail.gd").new()
var obstacles={}
var scenery={}
var mat_flat=StandardMaterial3D.new()
func combine(o):
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var v=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	for j in o.mesh.get_surface_count():
		var mat=o.mesh.surface_get_material(j)
		var q=o.mesh.surface_get_arrays(j)
		for k in q[Mesh.ARRAY_INDEX]:
			v.append(q[Mesh.ARRAY_VERTEX][k])
			normals.append(q[Mesh.ARRAY_NORMAL][k])
			colors.append(mat.albedo_color)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,mat_flat)
	return mesh

func dress():
	mat_flat.vertex_color_use_as_albedo=true
	mat_flat.vertex_color_is_srgb=true
	mat_flat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat_flat.roughness=.89
	var kit=preload("res://assets/imported/Riviera.glb").instantiate()
	for j in kit.get_children():props[str(j.name)]=combine(j)
	kit.free()
	for n in ["Taxi","Van","Hauler","Mini"]:
		var o=load("res://assets/imported/"+n+".glb").instantiate()
		props[n]=combine(o.get_child(0))
		o.free()
	detail.setup(self)
	var f=FileAccess.open("res://assets/coast.bin",FileAccess.READ)
	var solid={"Oak":.32,"Palm":.26,"Fir":.25,"Slim":.25,"Villa1":4.9,"Villa2":4.9,"Wind":1.43,"Rock":1.74,"Rust":1.74,"Moss":1.51,"Beacon":3.0,"Bluff":1.66,"Spur":1.66,"Church":2.37,"Utility":.14,"Rail":.35}
	while f.get_position()<f.get_length():
		var n=f.get_buffer(16).get_string_from_ascii().strip_edges()
		var count=f.get_32()
		var q=f.get_buffer(24*count).to_float32_array()
		for j in range(0,count*6,6):
			var v=Vector3(q[j],q[j+1],q[j+2])
			var key=Vector2i(floor(v.x/192),floor(v.z/192))
			if not batches.has(key):batches[key]={}
			if not batches[key].has(n):batches[key][n]=[]
			batches[key][n].append(Transform3D(Basis.from_euler(Vector3(q[j+5],q[j+3],0)).scaled(Vector3.ONE*q[j+4]),v))
			if n.begins_with("Town"):solid[n]=5.0
			if n.begins_with("Park"):solid[n]=1.06
			if solid.has(n):
				var k=Vector2i(round(v.x/16),round(v.z/16))
				if not obstacles.has(k):obstacles[k]=[]
				var center=v
				if n.begins_with("Town"):center-=Basis(Vector3.UP,q[j+3]).z*4.6
				obstacles[k].append(Vector3(center.x,center.z,q[j+4]*solid[n]))
func contact(p:Vector2)->Vector2:
	var idx=Vector2i(round(p.x/16),round(p.y/16))
	for j in range(-1,2):
		for i in range(-1,2):
			var key=idx+Vector2i(i,j)
			if not obstacles.has(key):continue
			for a in obstacles[key]:
				var d=p-Vector2(a.x,a.y)
				if d.length()<a.z+1.07:return d.normalized()*(a.z+1.09-d.length())
	return Vector2.ZERO
func update_tiles(p:Vector2):
	var at=Vector2i(floor(p.x/192),floor(p.y/192))
	for k in roots.keys():
		if Vector2(at-k).length()>5.9*scale_lod:
			roots[k].queue_free()
			roots.erase(k)
	for k in batches:
		if Vector2(at-k).length()>5.4*scale_lod or roots.has(k):continue
		var node=Node3D.new()
		roots[k]=node
		add_child(node)
		for n in batches[k]:
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=props[n]
			var arr=batches[k][n]
			mm.instance_count=arr.size()
			for i in arr.size(): mm.set_instance_transform(i,arr[i])
			var instance=MultiMeshInstance3D.new()
			instance.multimesh=mm
			instance.visibility_range_end=240 if n in ["Bush","Grass","Post","Gorse","Bloom"] else (370 if n in ["Palm","Oak","Fir","Slim","Rock","Rust","Cactus"] else 935)
			if n.begins_with("Park") or n.begins_with("Walk"):instance.visibility_range_end=215
			if n.begins_with("Town"):instance.visibility_range_end=430
			instance.visibility_range_end*=scale_lod
			if n in ["Grass","Post"]:instance.cast_shadow=0
			node.add_child(instance)
