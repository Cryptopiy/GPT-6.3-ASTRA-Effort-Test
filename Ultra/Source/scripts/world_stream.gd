extends RefCounted
# 16x16 terrain partitions. Only immutable map and spawn data reach workers.
const Atlas = preload("res://scripts/world_map.gd")
const CELLS := 64
const WIDTH := CELLS*Atlas.STEP
const STREAM_IN := 530.0
const STREAM_OUT := 682.0
var atlas: Atlas
var near := {}
var far := {}
var jobs := {}
var material := ShaderMaterial.new()
var root: Node3D
var scenery: RefCounted
var last := Vector2(1e6,1e6)
var queue: Array[Vector2i] = []
var topology := {}
var completed := 0
var retired := 0
var streamed_count := 0

func build(parent:Node3D,map:Atlas,grit:Texture2D,decor:RefCounted) -> void:
	root = Node3D.new()
	root.name = "Landscape"
	parent.add_child(root)
	atlas = map
	scenery = decor
	for edge:int in [9,65]:
		topology[edge] = _indices(edge)
	material.shader = preload("res://scripts/world_soil.gdshader")
	material.set_shader_parameter("grit",grit)
	material.set_shader_parameter("scrub",preload("res://assets/surfaces/aerial_grass_rock.jpg"))
	material.set_shader_parameter("leaves",preload("res://assets/surfaces/forest_ground_04.jpg"))
	material.set_shader_parameter("sand",preload("res://assets/surfaces/gravel_road.jpg"))
	material.set_shader_parameter("rock",preload("res://assets/surfaces/rock_face_03.jpg"))
	material.set_shader_parameter("face",preload("res://assets/surfaces/rock_face_03_n.jpg"))
	for z in range(16):
		for x in range(16):
			var key := Vector2i(x,z)
			var tile := _render(_generate(key,8).mesh)
			tile.name = "Horizon_%d_%d" % [x,z]
			far[key] = tile
			root.add_child(tile)

static func _indices(count:int) -> PackedInt32Array:
	var indices := PackedInt32Array()
	for y in range(1,count):
		for x in range(1,count):
			var j := y*count+x
			indices.append_array(PackedInt32Array([j-count-1,j-count,j-1,j-1,j-count,j]))
	for i in count-1:
		for edge in 4:
			var j:int = [i,count*(count-1)+i,i*count,(i+1)*count-1][edge]
			var k:int = j+(1 if edge<2 else count)
			var v:int = count*count+(i*4+edge)*2
			indices.append_array(PackedInt32Array([j,k,v,v,k,v+1]))
	return indices

func _generate(key:Vector2i,stride:int) -> Dictionary:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var heights := PackedFloat32Array()
	var count := int(CELLS/float(stride))+1
	var z_start := key.y*CELLS
	var x_start := key.x*CELLS
	for z in range(z_start,z_start+CELLS+1,stride):
		for x in range(x_start,x_start+CELLS+1,stride):
			var i := z*Atlas.N+x
			var h := atlas.heights[i]
			heights.append(h)
			verts.append(Vector3(x*Atlas.STEP-Atlas.HALF,h,z*Atlas.STEP-Atlas.HALF))
			var du := atlas.heights[i-int(x>0)]-atlas.heights[i+int(x<Atlas.N-1)]
			var dv := atlas.heights[i-int(z>0)*Atlas.N]-atlas.heights[i+int(z<Atlas.N-1)*Atlas.N]
			normals.append(Vector3(du,Atlas.STEP*2,dv).normalized())
			colors.append(Color(atlas.verge[i]/255.0,0,0,1))
	# Skirts close high/low LOD seams beyond the physically drivable ring.
	for i in count-1:
		for edge in 4:
			var j:int = [i,count*(count-1)+i,i*count,(i+1)*count-1][edge]
			var k:int = j+(1 if edge<2 else count)
			verts.append(verts[j]+Vector3.DOWN*22)
			verts.append(verts[k]+Vector3.DOWN*22)
			normals.append(normals[j])
			normals.append(normals[k])
			colors.append(colors[j])
			colors.append(colors[k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = topology[count]
	var plants := {}
	if stride==1 and scenery!=null:
		plants = scenery.plants(key,atlas)
	return {"mesh":arrays,"heights":heights,"plants":plants}

func _render(arrays:Array) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _attach(key:Vector2i,data:Dictionary) -> void:
	if near.has(key):
		return
	var chunk := _render(data.mesh)
	chunk.name = "Heights_%d_%d"%[key.x,key.y]
	var body := StaticBody3D.new()
	var shape := HeightMapShape3D.new()
	shape.map_width = CELLS+1
	shape.map_depth = CELLS+1
	shape.map_data = data.heights
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.scale = Vector3(Atlas.STEP,1.0,Atlas.STEP)
	body.position = Vector3((key.x+0.5)*WIDTH-Atlas.HALF,0,(key.y+0.5)*WIDTH-Atlas.HALF)
	chunk.add_child(body)
	if scenery!=null:
		scenery.add_plants(chunk,data.plants,key)
	near[key] = chunk
	root.add_child(chunk)
	far[key].visible = false
	completed += 1
	streamed_count = near.size()

func _work(key:Vector2i,result:Dictionary) -> void:
	result.data = _generate(key,1)

static func _distance(key:Vector2i,p:Vector2) -> float:
	return (Vector2(key)*WIDTH+Vector2.ONE*(WIDTH*0.5-Atlas.HALF)).distance_to(p)

func update(p:Vector2) -> void:
	if p.distance_squared_to(last)>121:
		last = p
		for key:Vector2i in near.keys():
			if _distance(key,p)>STREAM_OUT:
				far[key].visible = true
				near[key].queue_free()
				near.erase(key)
				retired += 1
		queue.clear()
		var center := Vector2i((p+Vector2.ONE*Atlas.HALF)/WIDTH)
		for x in range(center.x-3,center.x+4):
			for z in range(center.y-3,center.y+4):
				var key := Vector2i(x,z)
				if not far.has(key) or near.has(key):
					continue
				var dist := _distance(key,p)
				if dist<190:
					if jobs.has(key):
						var task:Dictionary = jobs[key]
						WorkerThreadPool.wait_for_task_completion(task.id)
						jobs.erase(key)
						_attach(key,task.result.data)
					else:
						_attach(key,_generate(key,1))
				elif dist<STREAM_IN and not jobs.has(key):
					queue.append(key)
		queue.sort_custom(func(a:Vector2i,b:Vector2i) -> bool:return _distance(a,p)<_distance(b,p))
	var attached := 0
	for key:Vector2i in jobs.keys():
		var entry:Dictionary = jobs[key]
		if not WorkerThreadPool.is_task_completed(entry.id):
			continue
		WorkerThreadPool.wait_for_task_completion(entry.id)
		jobs.erase(key)
		if _distance(key,p)<STREAM_OUT:
			_attach(key,entry.result.data)
			attached += 1
			if attached>=1:
				break
	while jobs.size()<3 and not queue.is_empty():
		var key:Vector2i = queue.pop_front()
		var result := {}
		var id := WorkerThreadPool.add_task(_work.bind(key,result),false,"Ridgeway terrain")
		jobs[key] = {"id":id,"result":result}

func shutdown() -> void:
	for entry in jobs.values():
		WorkerThreadPool.wait_for_task_completion(entry.id)
	jobs.clear()
