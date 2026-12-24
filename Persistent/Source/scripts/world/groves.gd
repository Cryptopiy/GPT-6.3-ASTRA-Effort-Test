class_name Groves
extends Node3D
# A coarse spatial index points into the already packed MultiMesh buffers.
# The render lists and collision sets are independent. Each group owns a shared
# render mesh. Only nearby groups can hold collision shapes or detailed leaves.
const BLOCK:=208.
const MAX_NEAR:=166.
const COASTAL:=[7,22,23,24,28,30,31,32,33,34,35,36,37,38]
# In metres per plant, matching billow.LIMITS in the mesh generator.
const BUSH_SPAN:={7:64.,23:78.,24:76.,31:84.}
const PRELOAD_METRES:=7.
class Item:
	var n: int
	var key: String
	var data: PackedFloat32Array
	var cut:Array=[]
	var pos: Vector2
	var extent: float
	var near_m: float
	var far_m: float
	var rad: float
	var collision_sq:=.0
	var high: float
	var offset: int
	var id: int
	var verge: bool
	var variety:=""
	var target:=0
	var stage:=0
	var geometry: MultiMeshInstance3D
	var canopy: MultiMeshInstance3D
	var last_quality:=-1
	var body: StaticBody3D
	var weight:=0.
var models: Array[ArrayMesh]=[]
var proxies: Array[ArrayMesh]=[]
var paint:=ShaderMaterial.new()
var mineral:=ShaderMaterial.new()
var stonework:=ShaderMaterial.new()
var slope:=ShaderMaterial.new()
var library:Dictionary={}
var atlas: RoadAtlas
var art: ArtBank
var items: Array[Item]=[]
var blocks: Dictionary={}
var packed_bounds:=PackedFloat32Array()
var ordered:Array[Item]=[]
var query:Array=[]
var quick_filter:=ClassDB.class_exists(&"LinefallPress") and ClassDB.class_has_method(&"LinefallPress",&"collect") and not OS.get_cmdline_user_args().has("--plain-groves")
var visible_set: Dictionary={}
var solids: Dictionary={}
var packed:=PackedByteArray()
var pending: Array[Item]=[]
var active_count:=0
var radius:=.0
var last:=Vector2(9999,9999)
var prev_collision:=Vector2(9999,9999)
var total:=0
var quality:=1
var tick:=0.
var max_active:=0
var max_solids:=0
var max_creates:=0
var packed_size:=0
var shadow_quality:=true
var last_stream_ms:=0.
var pump_cost:=0
var pump_built:=0
var pump_changed:=0
var shape_bank: Dictionary={}

func setup(network: RoadAtlas,bank: ArtBank,where: Vector3,level: int) -> void:
	atlas=network
	art=bank
	paint=preload("res://scripts/world/finishes.gd").create(preload("res://shaders/groves.gdshader"))
	mineral=preload("res://scripts/world/finishes.gd").create(preload("res://shaders/outcrop.gdshader"))
	stonework=preload("res://scripts/world/finishes.gd").create(preload("res://shaders/weathered.gdshader"))
	slope=preload("res://scripts/world/finishes.gd").create(preload("res://shaders/stone_slope.gdshader"))
	if DisplayServer.get_name()!="headless":
		# Keep the exact original float sample at every junction.
		var size:=RoadAtlas.COUNT
		var grid:=Image.create_from_data(size,size,false,Image.FORMAT_RF,atlas.detail.to_byte_array())
		var rock_bed:=ImageTexture.create_from_image(grid)
		for material in [stonework,slope]:
			material.set_shader_parameter("rock_bed",rock_bed)
			material.set_shader_parameter("grounded",true)
	library=preload("res://scripts/world/mesh_library.gd").read("habitat")
	for k:String in library:
		var surface:=paint
		match k.trim_suffix("Far"):
			"Granite","Sandstone","Snowrock","Scree","Shale","Spur","Ridge":surface=stonework
			"Butte","Shelf","Hoodoo","Spine":surface=mineral
		if k in ["Spur","Ridge"]:surface=slope
		library[k].surface_set_material(0,surface)
	var index: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/world/groves.json"))
	packed=FileAccess.get_file_as_bytes("res://data/world/groves.lfb")
	total=index.total
	# New verge plants share the original streaming grid without adding physics.
	index.catalog.append_array([
		["Cypress",176,101,704,0,0],["Juniper",124,102,286,0,0],
		["Sage",124,102,243,0,0],["Sedge",68,71,0,0,0],
		["Verge",68,68,0,0,0],["Hay",68,68,0,0,0],
		["Tussock",20,13,39,0,0],["Pebbles",20,24,0,0,0],["Waxberry",20,15,68,0,0],["Gorse",104,169,612,0,0],
		["Marram",22,18,55,0,0],["Ribwort",34,20,61,0,0],["Cushion",48,45,138,0,0],["Heather",32,23,87,0,0],
		["SprayPine",20,21,79,0,0],["Buckthorn",18,18,57,0,0],["SeaOats",13,10,37,0,0],
		["Scree",38,23,72,0,0],["Shale",48,38,116,0,0],["Spur",96,156,407,0,0],["Ridge",96,156,407,0,0],["Sapling",84,66,273,0,0]])
	for family:String in ["fringe","gravel"]:
		var source:="res://data/world/"+family
		var verge:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source+".json"))
		for entry:Array in verge.clusters:
			entry[4]+=packed.size()
			total+=int(entry[3])
		index.clusters.append_array(verge.clusters)
		packed.append_array(FileAccess.get_file_as_bytes(source+".lfb"))
	for key: Array in index.catalog:
		art.fades[key[0]]=maxf(key[2],key[3])
		var model:ArrayMesh=library[key[0]]
		models.append(model)
		proxies.append(library.get(key[0]+"Far",model))
	var crown_cut:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/world/crown_cut.json"))
	for line: Array in index.clusters:
		var g:=Item.new()
		g.pos=Vector2(line[1],line[2])
		g.id=line[0]
		g.offset=line[4]
		if crown_cut.has(str(g.offset)):g.cut=crown_cut[str(g.offset)]
		g.n=line[3]
		var info: Array=index.catalog[g.id]
		g.key=info[0]
		if g.id==5 and g.pos.x>1040. and g.pos.y> -1040.:
			g.variety="Cypress"
		g.extent=float(line[5] if line.size()>5 else info[1])*.721
		g.verge=g.id in COASTAL or g.variety=="Cypress"
		g.near_m=101. if g.variety=="Cypress" else BUSH_SPAN.get(g.id,info[2])
		g.far_m=info[3]
		g.rad=info[4]
		if g.rad>0:g.collision_sq=pow(95.+g.extent*1.14,2)
		g.high=info[5]
		items.append(g)
		var block:=Vector2i((g.pos/BLOCK).floor())
		if not blocks.has(block):blocks[block]=[]
		blocks[block].append(g)
	if quick_filter:cache_bounds()
	set_quality(level)
	refresh(where,true)
	print("Habitat / ",total," placements, ",items.size()," clusters, ",visible_set.size()," resident / ",solids.size()," near solids")

# Preserve x/z block order and insertion order within each block. This
# also keeps ties in the creation queue and tree colliders deterministic.
func cache_bounds()->void:
	var keys:=blocks.keys()
	keys.sort_custom(func(a:Vector2i,b:Vector2i):return a.x<b.x or (a.x==b.x and a.y<b.y))
	for key:Vector2i in keys:ordered.append_array(blocks[key])
	packed_bounds.resize(ordered.size()*5)
	for i in ordered.size():
		var g:=ordered[i]
		var j:=i*5
		packed_bounds[j]=g.pos.x
		packed_bounds[j+1]=g.pos.y
		packed_bounds[j+2]=maxf(g.near_m,g.far_m)
		packed_bounds[j+3]=g.extent+36.
		packed_bounds[j+4]=sqrt(g.collision_sq)
	var ids:=PackedInt32Array()
	ids.resize(ordered.size())
	query=[PackedFloat32Array(),ids]

func nearby(p:Vector2)->Array[Item]:
	var results:Array[Item]=[]
	if quick_filter:
		query[0]=PackedFloat32Array([p.x,p.y,radius])
		var count:int=ClassDB.class_call_static(&"LinefallPress",&"collect",query,packed_bounds)
		if count>=0:
			var ids:PackedInt32Array=query[1]
			results.resize(count)
			for i in count:results[i]=ordered[ids[i]]
			return results
		quick_filter=false
	# Optional extension unavailable. Read the original block list.
	var cell:=Vector2i((p/BLOCK).floor())
	var search:=ceili((1390.*radius+232.)/BLOCK)
	for ix in range(cell.x-search,cell.x+search+1):
		for iz in range(cell.y-search,cell.y+search+1):
			var key:=Vector2i(ix,iz)
			if blocks.has(key):results.append_array(blocks[key])
	return results

func set_quality(level: int) -> void:
	quality=level
	shadow_quality=level>0
	radius=[.64,1.,1.34][quality]
	paint.set_shader_parameter("reach",radius)
	mineral.set_shader_parameter("reach",radius)
	stonework.set_shader_parameter("reach",radius)
	slope.set_shader_parameter("reach",radius)
	last=Vector2(9999,9999)

func moisten(wet:float)->void:
	paint.set_shader_parameter("wet",wet)
	mineral.set_shader_parameter("wet",wet)
	stonework.set_shader_parameter("wet",wet)
	slope.set_shader_parameter("wet",wet)

func update(dt: float,where: Vector3,wet: float,wind: float,level: int) -> void:
	moisten(wet)
	paint.set_shader_parameter("breeze",wind)
	paint.set_shader_parameter("observer",Vector2(where.x,where.z))
	if level!=quality:set_quality(level)
	tick-=dt
	if tick<=0:
		tick=.096
		refresh(where)
	pump(7 if quality>0 else 5)

func refresh(where: Vector3,instant:=false) -> void:
	var p:=Vector2(where.x,where.z)
	# Blended meshes include their matching far silhouette. Keep them
	# resident for a few extra metres ahead of each transition.
	if instant:paint.set_shader_parameter("observer",p)
	var stride:=5.74 if p.x>1090. and p.y> -840. and p.y<1260. else 11.
	if not instant and last.distance_squared_to(p)<stride*stride:return
	var start:=Time.get_ticks_usec()
	last=p
	for g in pending:g.target=0
	pending.clear()
	var wanted: Dictionary={}
	var close: Dictionary={}
	var near_scale:float=[.48,.627,.89][quality]
	var preload_distance:=PRELOAD_METRES if stride<6. else PRELOAD_METRES+6.
	for g:Item in nearby(p):
		var sq:=g.pos.distance_squared_to(p)
		var far:=maxf(g.near_m,g.far_m)*radius+g.extent
		if sq<g.collision_sq:
			close[g]=true
			if not solids.has(g):collision(g)
		if sq>(far+36.)*(far+36.):continue
		var dist:=sqrt(sq)-g.extent
		var lod:float=near_scale if g.id<=11 and not g.verge else 1.
		var hysteresis:=3.5 if (g.verge and g.id!=34) or g.id==39 or g.id==40 else 15.
		var threshold:=g.near_m*radius*lod+(hysteresis if g.stage==2 else 0.)
		if g.verge:threshold+=preload_distance
		g.target=2 if g.far_m<=0 or dist<threshold else 1
		wanted[g]=true
		if g.target!=g.stage or g.last_quality!=quality:
			# Distance remaining to the first newly visible tip matters
			# more than the distance to the centre of a large bush plot.
			g.weight=dist-g.near_m*radius if g.verge and g.target==2 else dist
			pending.append(g)
	for g: Item in solids:
		if close.has(g):continue
		if is_instance_valid(g.body):g.body.queue_free()
		g.body=null
	solids=close
	for g: Item in visible_set.keys():
		if not wanted.has(g):
			g.geometry.queue_free()
			g.geometry=null
			g.canopy=null
			g.stage=0
			visible_set.erase(g)
			if not close.has(g):g.data.clear()
	pending.sort_custom(func(a: Item,b: Item):return a.weight>b.weight)
	if instant:pump(pending.size())
	last_stream_ms=(Time.get_ticks_usec()-start)/1000.
	max_solids=maxi(max_solids,solids.size())

func ensure(g: Item) -> void:
	if g.data.is_empty():
		g.data=packed.slice(g.offset,g.offset+g.n*48).to_float32_array()

func collision(g: Item) -> void:
	ensure(g)
	var body:=StaticBody3D.new()
	body.name=g.key+"Collisions"
	body.position=Vector3(g.pos.x,0,g.pos.y)
	body.collision_layer=2
	body.collision_mask=0
	for n in g.n:
		var i:=n*12
		var scale_x:=Vector2(g.data[i],g.data[i+2]).length()
		if g.id>=9 and g.id<=11 and scale_x<.546:continue
		var radius_m:=maxf(.14,snappedf(g.rad*scale_x,.06))
		var height:=maxf(.6,snappedf(g.data[i+5]*g.high,.2))
		var key:=Vector2i(roundi(radius_m*100),roundi(height*10))
		if not shape_bank.has(key):
			var shape:=CylinderShape3D.new()
			shape.radius=radius_m
			shape.height=height+.74
			shape_bank[key]=shape
		var origin:=Vector3(g.data[i+3],g.data[i+7]+height*.5-.37,g.data[i+11])
		var owner_id:=body.create_shape_owner(body)
		body.shape_owner_set_transform(owner_id,Transform3D(Basis.IDENTITY,origin))
		body.shape_owner_add_shape(owner_id,shape_bank[key])
	g.body=body
	add_child(body)

# Crown clearance belongs only to the renderer. The immutable 12-float
# transforms above remain the source of every cylinder in the physics world.
func populate(g:Item,m:MultiMesh)->void:
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=not g.cut.is_empty()
	# The GL path needs an explicit white tint when per-instance data
	# shares the vertex stream with custom colors from the mesh.
	m.use_colors=m.use_custom_data and RenderingServer.get_current_rendering_method()==&"gl_compatibility"
	m.instance_count=g.n
	if g.cut.is_empty():
		m.buffer=g.data
		return
	var visual:=PackedFloat32Array()
	var stride:=20 if m.use_colors else 16
	visual.resize(g.n*stride)
	for j in g.n:
		for i in 12:visual[j*stride+i]=g.data[j*12+i]
		if m.use_colors:
			for i in 4:visual[j*stride+12+i]=1.
	for limit:Array in g.cut:
		var k:=(int(limit[0])+1)*stride-4
		for i in 4:visual[k+i]=limit[i+1]
	m.buffer=visual

func pump(maximum: int) -> void:
	var start:=Time.get_ticks_usec()
	pump_built=0
	pump_changed=0
	var amount:=mini(maximum,pending.size())
	for j in amount:
		var g: Item=pending.pop_back()
		var m: MultiMesh
		var previous:MultiMesh
		var draw:ArrayMesh
		if g.variety.is_empty():
			draw=proxies[g.id] if g.target==1 else models[g.id]
		else:
			draw=library[g.variety+("Far" if g.target==1 else "")]
		if g.stage==0:
			pump_built+=1
			ensure(g)
			var node:=MultiMeshInstance3D.new()
			node.name=g.key+"Plot"
			node.position=Vector3(g.pos.x,0,g.pos.y)
			m=MultiMesh.new()
			m.mesh=draw
			populate(g,m)
			node.multimesh=m
			if g.id<=12 or g.id>=41:node.layers=9
			g.geometry=node
			add_child(node)
			visible_set[g]=true
		else:
			pump_changed+=1
			previous=g.geometry.multimesh
			# Setting mesh on a populated MultiMesh forces a synchronous
			# bounding-box rebuild. Bind geometry before uploading transforms.
			if previous.mesh!=draw:
				if g.canopy and g.canopy.multimesh.mesh==draw:
					m=g.canopy.multimesh
				else:
					m=MultiMesh.new()
					m.mesh=draw
					populate(g,m)
				g.geometry.multimesh=m
		g.last_quality=quality
		var cast:=shadow_quality and (g.target==2 or g.verge) and (g.id<=12 or (g.id>=19 and g.id<28) or g.id>=30)
		# On the middle setting, draw the simplified crown silhouettes
		# into shadow cascades instead of repeating all leaves and branches.
		var simple:=cast and g.target==2 and (g.verge or (quality==1 and g.id<=11) or g.id>=30)
		if simple and not g.canopy:
			var proxy:ArrayMesh=proxies[g.id] if g.variety.is_empty() else library[g.variety+"Far"]
			var shadows:=previous
			if not shadows or shadows.mesh!=proxy:
				shadows=MultiMesh.new()
				shadows.mesh=proxy
				populate(g,shadows)
			g.canopy=MultiMeshInstance3D.new()
			g.canopy.multimesh=shadows
			g.canopy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			g.geometry.add_child(g.canopy)
		if g.canopy:g.canopy.visible=simple
		g.geometry.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast and not simple else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.geometry.visibility_range_end=maxf(g.near_m,g.far_m)*radius+g.extent+48.
		g.geometry.visibility_range_end_margin=17.
		g.stage=g.target
	active_count=visible_set.size()
	max_active=maxi(max_active,active_count)
	max_creates=maxi(max_creates,amount)
	pump_cost=Time.get_ticks_usec()-start

