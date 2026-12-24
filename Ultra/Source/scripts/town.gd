extends RefCounted

# Four high streets on the existing ring. Measure in metres along the sampled
# spline, so the same windows, cables and kerbs follow every bend and gradient.
const DISTRICTS := ["harbor","coast","village","valley"]
const LENGTH := 117.0
const EDGE := 8.19
const FACE := 11.92
const KIT := preload("res://assets/town/neighborhood.glb")
const Paving := preload("res://scripts/world_paving.gd")
var mat := ShaderMaterial.new()
var anchors := PackedFloat32Array()
var meshes := {}
var rd: Dictionary
var last_wet := -1.0
var last_night := false
var rng := RandomNumberGenerator.new()
var props := {}
var vertices := PackedVector3Array()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var colors := PackedColorArray()
var pavement := PackedVector3Array()
var shadows := Image.create_empty(512,2048,false,Image.FORMAT_L8)
var street_id := 0
var district_center := 0.
var front := 1
var normals := PackedVector3Array()
var light_pos := PackedVector3Array()

func setup(world: Node3D) -> void:
	rd = world.roads[0]
	for id: String in DISTRICTS:
		anchors.append(rd.km[rd.points.find(world.pois[id])])

func urban(i: int) -> bool:
	for s in anchors:
		if absf(rd.km[i]-s)<LENGTH:
			return true
	return false

func weather(night: bool,wet:float) -> void:
	if last_wet != wet or last_night != night:
		last_night = night
		last_wet = wet
		mat.set_shader_parameter("wetness",wet)
		mat.set_shader_parameter("dusk",float(night))

func build(city) -> void:
	var kit := KIT.instantiate()
	for node: MeshInstance3D in kit.find_children("*","MeshInstance3D",true,false):
		meshes[str(node.name)] = node.mesh
	kit.free()
	mat.shader = preload("res://scripts/town.gdshader")
	mat.set_shader_parameter("masonry",preload("res://assets/town/city_diff.jpg"))
	mat.set_shader_parameter("relief",preload("res://assets/town/city_nor_gl.jpg"))
	mat.set_shader_parameter("retail",preload("res://assets/town/retail.jpg"))
	rng.seed = 72616
	shadows.fill(Color.WHITE)
	for style in anchors.size():
		var parent := Node3D.new()
		parent.name = DISTRICTS[style]
		city.root.add_child(parent)
		district_center = anchors[style]
		for hand: int in [-1,1]:
			street_id = style*2+int(hand==1)
			front = hand
			_block(city,style,hand)
			_walkway(style,hand)
			for k in range(-111,117,6):
				city._reserve(_pose(anchors[style]+k,hand,9.78).origin,5.7)
		if style>=2:
			_branch(city,style)
		if style==2:
			var b := _pose(anchors[style]+46,1,27.7)
			b.origin.y = city.atlas.height_at(b.origin.x,b.origin.z)
			_prop("Belfry",b)
			_solid(city,b,Vector3(7.21,16.9,7.21),0.)
		_commit(parent)
		for key:String in props:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = meshes[key]
			batch.instance_count = props[key].size()
			for i in batch.instance_count:
				batch.set_instance_transform(i,props[key][i])
			var node := MultiMeshInstance3D.new()
			node.name = key
			node.multimesh = batch
			node.material_override = mat
			node.visibility_range_end = 810.0 if key.begins_with("Block") or key=="Belfry" else 300.0
			node.visibility_range_end_margin = 18.
			parent.add_child(node)
		props.clear()
	shadows.generate_mipmaps()
	mat.set_shader_parameter("contacts",ImageTexture.create_from_image(shadows))
	shadows = null
	city.lamps.append_array(light_pos)
	light_pos.clear()
	meshes.clear()

func _pose(s:float, hand:int, lateral:float,dy:=.125) -> Transform3D:
	var i: int = rd.km.bsearch(s)-1
	var f := inverse_lerp(rd.km[i],rd.km[i+1],s)
	var p:Vector3 = rd.points[i].lerp(rd.points[i+1],f)
	var side:Vector3 = rd.side[i].lerp(rd.side[i+1],f)*hand
	p += lateral*side+dy*Vector3.UP
	side.y=0.
	return Transform3D(Basis.looking_at(-side,Vector3.UP,true),p)

func _prop(key:String,tr:Transform3D) -> void:
	if not props.has(key):
		props[key]=[]
	props[key].append(tr)
	if not key.begins_with("Block") and key!="Belfry":
		_shadow(tr.origin,.61 if key.begins_with("Passer") else (1.55 if key=="Terrace" else .85))

# Bake per-object ambient occlusion into one 8-strip atlas. The strips sit on
# the sidewalk UVs, so shadows follow the slope exactly and have no z-fighting.
func _shadow(point:Vector3,radius:float) -> void:
	var nearest := 1.e8
	var u := 0.
	var v := 0.
	var first:int = rd.km.bsearch(district_center-LENGTH)-1
	var last:int = rd.km.bsearch(district_center+LENGTH)+1
	for i in range(first,last):
		var delta:Vector3=point-rd.points[i]
		var distance:=delta.length_squared()
		if distance<nearest:
			nearest=distance
			u=delta.dot(rd.side[i])*front-6.47
			v=rd.km[i]-district_center+delta.dot(rd.points[i].direction_to(rd.points[i+1]))
	var col:=roundi(street_id*64+u*8)
	var row:=roundi((v+128)*8)
	var extent:=ceili(radius*8)
	for y in range(maxi(0,row-extent),mini(row+extent+1,2048)):
		for x in range(maxi(0,col-extent),mini(col+extent+1,512)):
			var d2:=float((x-col)*(x-col)+(y-row)*(y-row))/(radius*radius*64.)
			if d2<1.:
				var a:float=shadows.get_pixel(x,y).r*(1.-.85*pow(1.-sqrt(d2),2.2))
				shadows.set_pixel(x,y,Color(a,a,a))

# Continue the block down the side street rather than blocking its exit.
func _branch(city,style:int) -> void:
	var link:Dictionary = city.world.roads[17 if style==2 else 3]
	var side := -1 if style==2 else 1
	var layout := [2,0,7,6,4,0,1] if style==2 else [1,5,7,2,4,6,3]
	for i in layout.size():
		var s := 18.+i*12.23
		var j:int=link.km.bsearch(s)-1
		var t:=inverse_lerp(link.km[j],link.km[j+1],s)
		var right:Vector3=link.side[j].lerp(link.side[j+1],t)*side
		right.y=0
		var p:Vector3=link.points[j].lerp(link.points[j+1],t)+right*10.66
		p.y=city.atlas.height_at(p.x,p.z)+.058
		var tr:=Transform3D(Basis.looking_at(-right,Vector3.UP,true),p)
		var name:="Block%02d"%(style*8+layout[i])
		_prop(name,tr)
		_solid(city,tr,Vector3(11.9,meshes[name].get_aabb().size.y-1.6,9.5),4.75)
		if style==2:
			var courtyard:=tr.translated_local(Vector3(i%3-1.,-.01,2.38))
			if i%2==0:
				if not props.has("Terrace"):props["Terrace"]=[]
				props["Terrace"].append(courtyard)
			for k in [-1,1]:
				var planter:=tr.translated_local(Vector3(k*4.,-.01,3.98))
				if not props.has("Pot"):props["Pot"]=[]
				props["Pot"].append(planter)
		else:
			city._stamp("bush",p-right*1.1)

func _solid(city,tr:Transform3D,size:Vector3,depth:float) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = tr.translated_local(Vector3(0,size.y*.5-.16,-depth))
	city.collider.add_child(shape)
	city._reserve(shape.position,12.)
	city.stats["house"] = city.stats.get("house",0)+1

func _parking(city,s:float,hand:int) -> void:
	var spot := _pose(s,hand,6.99,0.)
	var p := spot.origin
	for old:Transform3D in city.world.parking:
		if old.origin.distance_to(p)<6.8:
			return
	var dir := _pose(s-1.6,hand,6.99).origin.direction_to(_pose(s+1.6,hand,6.99).origin)*hand
	var road_side := p.direction_to(_pose(s,hand,8.48,0.).origin)
	spot.basis=Basis.looking_at(dir,road_side.cross(dir).normalized())
	spot.origin.y=city.atlas.height_at(p.x,p.z)+.116
	city.world.parking.append(spot)

func _block(city,style:int,hand:int) -> void:
	var start := anchors[style]
	var terraced := style==2
	var abandoned := style==3
	var cables := style==0 or abandoned
	var fork := (terraced and hand==1) or (abandoned and hand==-1)
	var index := 0
	# Offset opposite shops by four plots and interleave residential blocks.
	var layout := [1,6,2,5,0,7,4,3]
	var prev := Vector3.INF
	var last_side := Vector3.ZERO
	for parcel in range(-9,10):
		var x := parcel*12.+hand*.25
		var s := start+x
		if (fork and x>(-43. if terraced else -31.) and x<11.) or (style==1 and x>81 and hand==-1):
			continue
		var wall := _pose(s,hand,FACE+rng.randf_range(-.11,.24))
		var a := _pose(s-6.,hand,FACE)
		var b := _pose(s+6.,hand,FACE)
		# Do not fence off a fork, including the acute angle at the valley turn.
		var short := (terraced and hand==1 and parcel==-4) or (abandoned and hand==-1 and parcel==-3)
		var plot_depth := 4.7 if short else 9.5
		if short:
			wall.basis.z *= plot_depth/9.5
		wall.basis.x *= (b.origin.distance_to(a.origin)+.03)/12.
		var variant:int = layout[(parcel+9+style*3+(4 if hand==1 else 0))%8]
		var name := "Block%02d"%(style*8+variant)
		wall.basis.y*=1.+.076*sin(11.*parcel+hand)
		_prop(name,wall)
		var dim:Vector3 = meshes[name].get_aabb().size
		var tr := wall
		tr.basis=tr.basis.orthonormalized()
		_solid(city,tr,Vector3(11.9*wall.basis.x.length(),(dim.y-1.62)*wall.basis.y.length(),plot_depth),plot_depth*.5)
		if (index+hand)%3==0:
			_parking(city,s+rng.randf_range(-.72,.72),hand)
			if not abandoned and index%2!=0:
				_parking(city,s+7.13,hand)
		if not abandoned:
			if index%3==0 or (terraced and index%2==0):
				_prop("Pot",_pose(s+4.97,hand,FACE-.87))
			if index%5==1 and not terraced:
				_prop("Gazettes",_pose(s+4.8,hand,EDGE+.51))
			elif index%3==2:
				_prop("Bin",_pose(s-4.77,hand,EDGE+.59))
			if (style==1 or terraced) and index%4==0:
				_prop("Terrace",_pose(s+2.86,hand,FACE-1.62))
			if index%4!=0:
				var count:=1 if index%3 else 2
				for j in count:
					var f := _pose(s+rng.randf_range(-2.87,.63),hand,EDGE+1.32+.65*j,.108)
					f.basis = f.basis.rotated(Vector3.UP,rng.randf_range(-.39,.39)+PI*(.5 if index%2==0 else -.5))
					f.basis = f.basis.scaled(Vector3.ONE*rng.randf_range(.91,1.08))
					_prop("Passer%d"%rng.randi_range(0,7),f)
		else:
			var shrub := _pose(s-4.4,hand,FACE-.54)
			city._stamp("bush",shrub.origin,shrub.basis.scaled(Vector3(.5,.47,.54)))
		if not cables and index%2==0:
			var lantern := _pose(s-2.33,hand,EDGE+.44)
			_prop("Lantern",lantern)
			light_pos.append(lantern.origin+lantern.basis.z*.81+Vector3.UP*4.55)
		if style==0 or (style==1 and (index+hand)%2==0) or (style==2 and index%6==4):
			var tree := _pose(s+1.83,hand,EDGE+.63)
			var scale := rng.randf_range(.91,1.28) if style==0 else rng.randf_range(.64,.83)
			_shadow(tree.origin,1.54)
			city._stamp("palm" if style==0 else "oak",tree.origin-Vector3.UP*.096,tree.basis.rotated(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale))
		if cables and index%3==0:
			var pole := _pose(s-3.63,hand,EDGE+.39)
			var side := pole.basis.z
			pole.basis=Basis.looking_at(pole.basis.x)
			_prop("Pylon",pole)
			if is_finite(prev.x) and (pole.origin.distance_to(prev)<64):
				for u:float in [-1.04,-.62,.62,1.04]:
					var h := 7.72 if absf(u)>.8 else 6.61
					_cable(prev+last_side*u+Vector3.UP*h,pole.origin+side*u+Vector3.UP*h,.92+u*.16)
			if hand==1 and index%6==0 and not (abandoned and x<12. and x> -43.):
				_cable(pole.origin+Vector3.UP*7.61,_pose(s-3.63,-1,EDGE+.39).origin+Vector3.UP*7.61,.71)
			prev = pole.origin
			last_side = side
		index += 1

func _cable(a:Vector3,b:Vector3,sag:float) -> void:
	var old := a
	for j in range(1,13):
		var p := a.lerp(b,j/12.)+Vector3.DOWN*sag*sin(PI*j/12.)
		var d := Vector3.UP*.015
		_face(old-d,p-d,p+d,old+d,8,Color(.117,.109,.092),0.,1.)
		old=p

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tex:int,color:Color,v:float,w:float,start:=-1.) -> void:
	var n: Vector3 = (d-a).cross(b-a).normalized()
	var width := a.distance_to(d)
	var off:=maxf(0.,start)
	vertices.append_array(PackedVector3Array([a,b,c,a,c,d]))
	uv.append_array(PackedVector2Array([Vector2(off,v),Vector2(off,w),Vector2(width+off,w),Vector2(off,v),Vector2(width+off,w),Vector2(width+off,v)]))
	for j in 6:
		uv2.append(Vector2(tex,street_id+2. if start>=0. else 1.))
		colors.append(color)
		normals.append(n)

func _walkway(style:int,hand:int) -> void:
	# Two short ramps at the corner. The deck collider follows the unmodified
	# crown of the road, with a bevel on the curb so cars can still drive over.
	var x := -LENGTH
	var center := anchors[style]
	var corner := (style==2 and hand==1) or (style==3 and hand==-1)
	var entry:float=-35. if style==2 else -20.
	var exit:float=4. if style==2 else 3.
	var back := FACE+1.33
	var stone := 7 if style==2 else 6
	var tint := Color(.87,.86,.81) if style==3 else Color(1.,.98,.93)
	while x<LENGTH:
		var y := minf(x+1.5,LENGTH)
		if not (corner and x>entry and x<exit) and not (style==1 and hand==-1 and x>87.):
			var h1 := minf(1.,(LENGTH-absf(x))*.25)
			var h2 := minf(1.,(LENGTH-absf(y))*.25)
			if corner:
				h1=minf(h1,clampf(maxf(entry-x,x-exit)*.34,0.,1.))
				h2=minf(h2,clampf(maxf(entry-y,y-exit)*.34,0.,1.))
			var prev_a:=Vector3.ZERO
			var prev_b:=Vector3.ZERO
			var prev_r:=6.471
			for i in 6:
				var r:float=[6.471,EDGE-.11,EDGE,EDGE+.23,EDGE+.28,back][i]
				var k:float=[-.012,-.056,.101,.12,.112,.129][i]
				var a := _pose(center+x,hand,r,(k+.02)*h1-.02).origin
				var b := _pose(center+y,hand,r,(k+.02)*h2-.02).origin
				if i>0:
					var paint:Color=[Color.WHITE,Color(.57,.59,.63),Color(.66,.65,.63),Color(1.0,.95,.9),Color(.52,.46,.39),tint][i]
					var texture_id:=stone if i==5 else 6
					_face(prev_a,prev_b,b,a,texture_id,paint,x,y,prev_r-6.471)
					Paving._quad(pavement,prev_a,prev_b,b,a)
				prev_a=a
				prev_b=b
				prev_r=r
			_face(prev_a,prev_b,prev_b+Vector3.DOWN*.64,prev_a+Vector3.DOWN*.64,6,tint,x,y)
		x=y

func _commit(parent:Node3D) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var draw := MeshInstance3D.new()
	draw.name="Pavement"
	draw.mesh=mesh
	draw.material_override=mat
	draw.visibility_range_end=520.
	parent.add_child(draw)
	Paving._physics(parent,pavement)
	vertices.clear()
	uv.clear()
	uv2.clear()
	colors.clear()
	normals.clear()
	pavement.clear()

