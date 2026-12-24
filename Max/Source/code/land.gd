extends Node3D
const Net=preload("res://code/network.gd")
var net: Net
const Surfaces=preload("res://code/surfaces.gd")
var streets:=ShaderMaterial.new()
var road:=ShaderMaterial.new()
var earth:=ShaderMaterial.new()
var assets:Dictionary={}
var live:Dictionary={}
var jobs:Dictionary={}
var mutex:=Mutex.new()
var finished:Dictionary={}
var queue:Array=[]
var focus:=Vector2i(-99,-99)
var lamp_points: Array[Vector3]=[]
var tubes: Array[OmniLight3D]=[]
var night:=false
var economy:=false
var light_clock:=0.
# Reuse obstacle shapes and mount them directly on streamed terrain bodies.
var shapes:Dictionary={}
const solid={"Lamp":Vector3(.23,5,.23),"Pole":Vector3(.28,5,.28),"Ash":Vector3(.43,3.8,.43),"Pine":Vector3(.52,4,.52),"Fir":Vector3(.52,4,.52),"Palm":Vector3(.41,4,.41),"Poplar":Vector3(.64,4.5,.64),"Villa":Vector3(10,7,8),"House":Vector3(10,5,8),"Hotel":Vector3(10,10,8),"Fuel":Vector3(14,5,5.9),"Diner":Vector3(14,5,5.9),"Barn":Vector3(10,6,8),"Hangar":Vector3(10,6,8),"Fort":Vector3(32,16,9),"Beacon":Vector3(6,25,6),"Mill":Vector3(2,38,2),"Mesa":Vector3(17,19,18),"Mini":Vector3(1.7,1.48,3.65),"Van":Vector3(1.95,2.25,5.1),"Ute":Vector3(1.87,1.75,4.9),"Rail":Vector3(.24,1.22,4.21),"Arch":Vector3(.5,8,4.34),"Portal":Vector3(.5,8,4.34)}
func start(n:Net,spawn:Vector3)->void:
	net=n
	var bits:=PackedByteArray()
	bits.resize(256*256)
	var rng:=RandomNumberGenerator.new()
	rng.seed=642
	for i in bits.size():bits[i]=rng.randi()%256
	var im:=Image.create_from_data(256,256,false,Image.FORMAT_L8,bits)
	im.generate_mipmaps()
	var tex:=ImageTexture.create_from_image(im)
	road.shader=preload("res://code/road.gdshader")
	earth.shader=preload("res://code/ground.gdshader")
	for m in [earth,road]:m.set_shader_parameter("grain",tex)
	Surfaces.bind(road,{"cavities":"cavities.png","scree":"coast_sand_rocks_02_diff_1k.jpg","asphalt":"aerial_asphalt_01_diff_2k.jpg","relief":"aerial_asphalt_01_nor_gl_2k.jpg","wear":"repairs.png","gravel":"gravelly_sand_diff_1k.jpg","pavers":"cobblestone_floor_08_diff_1k.jpg"})
	Surfaces.bind(earth,{"shadow_atlas":"floor.png","loam":"grass_path_2_diff_2k.jpg","turf":"aerial_grass_rock_diff_2k.jpg","rock":"rock_boulder_dry_diff_2k.jpg","sand":"gravelly_sand_diff_1k.jpg"})
	streets.shader=preload("res://code/streets.gdshader")
	Surfaces.bind(streets,{"cavities":"cavities.png","flora":"flora.png","stone":"rock_boulder_dry_diff_2k.jpg","cracks":"rock_boulder_dry_nor_gl_2k.jpg","wood":"bark_brown_02_diff_1k.jpg","rust":"rusty_metal_02_diff_1k.jpg","wear":"patina.png","brick":"brown_brick_02_diff_1k.jpg","masonry":"medieval_blocks_02_diff_1k.jpg","signs":"signs.png","blocks":"cobblestone_floor_08_diff_1k.jpg"})
	assets.merge(Surfaces.unpack("botany",streets))
	assets.merge(Surfaces.unpack("streets",streets),true)
	assets.merge(Surfaces.unpack("pavement",streets))
	var far:=MeshInstance3D.new()
	var backdrop:ShaderMaterial=earth.duplicate()
	backdrop.set_shader_parameter("distant",true)
	far.mesh=mesh_from(terrain(Vector2i(0,0),256,16,-5.5)[0],backdrop)
	far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)
	for i in 6:
		var l:=OmniLight3D.new()
		l.omni_range=23
		l.light_color=Color("ffcd7a")
		l.light_energy=5.1
		l.omni_attenuation=.77
		l.visible=false
		tubes.append(l)
		add_child(l)
	for d in net.props.values():
		for tag in d.keys():get_asset(tag)
		for tag in ["Lamp","Arch","Portal"]:
			var row:Array=d.get(tag,[])
			for j in range(0,row.size(),5 if tag=="Lamp" else 20):
				lamp_points.append(Vector3(row[j],row[j+1]+(5.25 if tag=="Lamp" else 6.6),row[j+2]))
	ribbons()
	stream(spawn,true)

func get_asset(tag:String)->Mesh:
	if not assets.has(tag):
		var sc:Node3D=load("res://assets/imported/"+tag+".glb").instantiate()
		var mesh:Mesh=sc.get_child(0).mesh
		var mat=mesh.surface_get_material(0)
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo=true
		assets[tag]=mesh
		sc.free()
	return assets[tag]

func mesh_from(a:Array,m:Material)->ArrayMesh:
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,m)
	return mesh

func ribbons()->void:
	for id in net.roads.size():
		var r:Dictionary=net.roads[id]
		for offset in range(0,r.pos.size()-1,64):
			var v:=PackedVector3Array()
			var n:=PackedVector3Array()
			var uv:=PackedVector2Array()
			var uv2:=PackedVector2Array()
			var colors:=PackedColorArray()
			var ix:=PackedInt32Array()
			for i in range(offset,mini(offset+65,r.pos.size())):
				var a:int=v.size()
				var up:Vector3=r.right[i].cross(net.heading(id,i)).normalized()
				for side in [-1,1]:
					var w:float=side*(r.width+.61)
					v.append(net.at(id,i,w)+Vector3.UP*(id*.007))
					n.append(up)
					uv.append(Vector2(w,i*4))
					uv2.append(Vector2(r.width,1 if r.nodes[i][6]>0 else r.surface))
					var grade:=1. if id==0 and i>3270 and i<4070 else .24
					var village:=0.
					if id==0:village=smoothstep(3086.,3096.,i)*(1.-smoothstep(3256.,3266.,i))
					colors.append(Color(r.nodes[i][7],grade,village))
				if i>offset:ix.append_array(PackedInt32Array([a-2,a,a-1,a,a+1,a-1]))
			var ar:=[]
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX]=v
			ar[Mesh.ARRAY_NORMAL]=n
			ar[Mesh.ARRAY_TEX_UV]=uv
			ar[Mesh.ARRAY_TEX_UV2]=uv2
			ar[Mesh.ARRAY_COLOR]=colors
			ar[Mesh.ARRAY_INDEX]=ix
			var inst:=MeshInstance3D.new()
			inst.mesh=mesh_from(ar,road)
			inst.visibility_range_end=1550
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(inst)
			var body:=StaticBody3D.new()
			var shape:=CollisionShape3D.new()
			shape.shape=inst.mesh.create_trimesh_shape()
			shape.shape.backface_collision=true
			body.add_child(shape)
			inst.add_child(body)

func terrain(key:Vector2i,cells:=128,stride:=2,delta:=0.)->Array:
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var ix:=PackedInt32Array()
	var h:=PackedFloat32Array()
	var line:=cells+1
	v.resize(line*line)
	n.resize(v.size())
	h.resize(v.size())
	ix.resize(6*cells*cells)
	var dem:=net.heights
	var start:=key*128
	var k:=0
	for j in line:
		for i in line:
			var xx:=start.x+i*(stride>>1)
			var zz:=start.y+j*(stride>>1)
			var a:=xx+zz*2049
			var b:=i+j*line
			h[b]=dem[a]+delta
			v[b]=Vector3(xx*2-2048,h[b],zz*2-2048)
			n[b]=Vector3(dem[maxi(0,a-1)]-dem[mini(dem.size()-1,a+1)],4,dem[maxi(a-2049,0)]-dem[mini(a+2049,dem.size()-1)]).normalized()
			if i<cells and j<cells:
				ix[k]=b;ix[k+1]=b+1;ix[k+2]=b+line
				ix[k+3]=b+1;ix[k+4]=b+line+1;ix[k+5]=b+line
				k+=6
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_INDEX]=ix
	return [a,h]

func prepare(key:Vector2i)->Array:
	var result:=terrain(key)
	var all:Dictionary=net.props.get("%s,%s"%[key.x,key.y],{})
	var mult:={}
	for tag in all.keys():
		var rows:Array=all[tag]
		var transforms:Array[Transform3D]=[]
		for j in range(0,rows.size(),5):
			var b:=Basis(Vector3.UP,rows[j+3]).scaled(Vector3.ONE*rows[j+4])
			transforms.append(Transform3D(b,Vector3(rows[j],rows[j+1],rows[j+2])))
		mult[tag]=transforms
	result.append(mult)
	return result
func build(key:Vector2i)->void:
	var result:=prepare(key)
	mutex.lock()
	finished[key]=result
	mutex.unlock()
func add_box(body:StaticBody3D,t:Transform3D,size:Vector3,offset:=Vector3.ZERO)->void:
	var extent:Vector3=(size*t.basis.get_scale()).snapped(Vector3.ONE*.01)
	if not shapes.has(extent):
		var shape:=BoxShape3D.new()
		shape.size=extent
		shapes[extent]=shape
	var slot:=body.create_shape_owner(body)
	body.shape_owner_set_transform(slot,Transform3D(t.basis.orthonormalized(),t*offset))
	body.shape_owner_add_shape(slot,shapes[extent])
func mount(key:Vector2i,result:Array)->void:
	if live.has(key):return
	var block:=StaticBody3D.new()
	live[key]=block
	add_child(block)
	var inst:=MeshInstance3D.new()
	inst.mesh=mesh_from(result[0],earth)
	block.add_child(inst)
	var height:=HeightMapShape3D.new()
	height.map_width=129
	height.map_depth=129
	height.map_data=result[1]
	var floor_shape:=CollisionShape3D.new()
	floor_shape.shape=height
	floor_shape.position=Vector3((key.x-8)*256+128,0,(key.y-8)*256+128)
	floor_shape.scale=Vector3(2,1,2)
	block.add_child(floor_shape)
	var detail:Dictionary=result[2]
	for tag in detail:
		var insts:Array=detail[tag]
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=get_asset(tag)
		multi.instance_count=insts.size()
		for i in insts.size():
			var t:Transform3D=insts[i]
			multi.set_instance_transform(i,t)
			if tag=="Rock" and t.basis.get_scale().x>=.8:
				add_box(block,t,Vector3(2.74,1.38,1.91),Vector3(0,.48,0))
			if tag.begins_with("Block"):add_box(block,t,Vector3(14.86,7,9.34),Vector3(0,2.88,0))
			if tag.begins_with("Park"):add_box(block,t,Vector3(1.71,1.43,4.16),Vector3(0,.692,0))
			if tag=="Steeple":add_box(block,t,Vector3(5.5,19,5.5),Vector3(0,8.,0))
			if solid.has(tag):
				var s:Vector3=solid[tag]
				if tag in ["Arch","Portal"]:
					for j in [-1,1]:add_box(block,t,s,Vector3(j*8,3,0))
					add_box(block,t,Vector3(15.6,1,4.35),Vector3(0,8.5,0))
				else:
					var shift:=Vector3(0,s.y*.43,3.1 if tag in ["Fuel","Diner"] else 0.)
					add_box(block,t,s,shift)
		var mm:=MultiMeshInstance3D.new()
		mm.multimesh=multi
		var grass:bool=tag in ["Meadow","Wheat","Scrub","Post","Tuft","Dry","Brush","Gorse"]
		if tag in ["Brush","Scrub"]:
			mm.add_to_group("hedge")
		elif grass or tag in ["Rock","Blossom"]:mm.add_to_group("detail")
		if tag in ["Ash","Poplar","Fir","Pine","Palm","Cactus","Rock"]:mm.add_to_group("forest")
		mm.lod_bias=.6
		mm.visibility_range_end=205 if grass else (1050 if tag in ["Beacon","Balloon","Mill","Fort","Mesa"] else 639)
		mm.visibility_range_end_margin=12
		mm.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if grass and tag not in ["Scrub","Brush","Gorse"]:mm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		block.add_child(mm)
		if economy:
			if mm.is_in_group("detail"):mm.visible=false
			if mm.is_in_group("forest"):mm.visibility_range_end=282
			if mm.is_in_group("hedge"):mm.visibility_range_end=162

func detail(low:bool)->void:
	if low==economy:return
	economy=low
	focus=Vector2i(-99,-99)
	for o in get_tree().get_nodes_in_group("detail"):o.visible=not low
	for o in get_tree().get_nodes_in_group("forest"):o.visibility_range_end=282 if low else 639
	for o in get_tree().get_nodes_in_group("hedge"):o.visibility_range_end=162 if low else 205

func stream(pos:Vector3,force:=false)->void:
	var home:=net.chunk(pos)
	var radius:=1 if economy else 2
	if home!=focus or force:
		focus=home
		queue.clear()
		for k in live.keys():
			if abs(k.x-home.x)>radius or abs(k.y-home.y)>radius:
				live[k].queue_free()
				live.erase(k)
		for z in range(maxi(0,home.y-radius),mini(16,home.y+radius+1)):
			for x in range(maxi(0,home.x-radius),mini(16,home.x+radius+1)):
				var k:=Vector2i(x,z)
				if live.has(k):continue
				if force and k.distance_to(home)<=1.45:mount(k,prepare(k))
				elif not jobs.has(k):queue.append(k)
		queue.sort_custom(func(a,b):return a.distance_squared_to(home)<b.distance_squared_to(home))
	for k in jobs.keys():
		if WorkerThreadPool.is_task_completed(jobs[k]):
			WorkerThreadPool.wait_for_task_completion(jobs[k])
			jobs.erase(k)
			mutex.lock()
			var data:Array=finished[k]
			finished.erase(k)
			mutex.unlock()
			if abs(k.x-home.x)<=radius and abs(k.y-home.y)<=radius:mount(k,data)
			break
	while jobs.size()<3 and queue.size()>0:
		var key:Vector2i=queue.pop_front()
		jobs[key]=WorkerThreadPool.add_task(build.bind(key))

func illumination(dt:float,pos:Vector3,on:bool)->void:
	light_clock-=dt
	if light_clock>0 and night==on:return
	light_clock=.35
	night=on
	var near:=[]
	for pt in lamp_points:
		if pt.distance_squared_to(pos)<12100 and (on or (pt.y>94 and absf(pt.y-pos.y)<12. and absf(pt.x)<1470. and pt.z< -845. and pt.x<250.)):near.append(pt)
	near.sort_custom(func(a,b):return a.distance_squared_to(pos)<b.distance_squared_to(pos))
	for j in tubes.size():
		tubes[j].visible=j<near.size()
		if j<near.size():tubes[j].position=near[j]
func _exit_tree()->void:
	for job in jobs.values():WorkerThreadPool.wait_for_task_completion(job)
