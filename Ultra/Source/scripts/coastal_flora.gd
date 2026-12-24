extends RefCounted

# Branches and blades share a single cutout surface to keep the tree batches
# instanced. The normals describe the volume of each crown, not its cards.
const Atlas = preload("res://scripts/world_map.gd")
const UP := Vector3.UP
var rng := RandomNumberGenerator.new()
var material := ShaderMaterial.new()
var wet := -1.0
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var tints := PackedColorArray()
var uvs := PackedVector2Array()
var sway := PackedVector2Array()
var indices := PackedInt32Array()
var lanes := {}

func weather(rain:float) -> void:
	if absf(wet-rain)>.002:
		wet = rain
		material.set_shader_parameter("wet",wet)

func _vertex(pos:Vector3,n:Vector3,colour:Color,cell:int,u:float,v:float,gust:float) -> void:
	vertices.append(pos)
	normals.append(n.normalized())
	tints.append(colour)
	uvs.append((Vector2(cell%4,floori(cell*0.25))+Vector2(u,v)*.982+Vector2(.009,.009))*.25)
	sway.append(Vector2(0,gust))

func _quad() -> void:
	var j := vertices.size()-4
	indices.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))

func _mesh() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = tints
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_TEX_UV2] = sway
	data[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	m.surface_set_material(0,material)
	vertices.clear()
	normals.clear()
	tints.clear()
	uvs.clear()
	sway.clear()
	indices.clear()
	return m

func _rnd() -> float:
	return rng.randf()

func _axis(angle:float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func _bark(start:Vector3,end:Vector3,lower:float,upper:float,steps:int,cell:int=15) -> void:
	var tangent := (end-start).normalized()
	var right := tangent.cross(Vector3.BACK).normalized()
	var forward := right.cross(tangent)
	for i in steps+1:
		var t := i/float(steps)
		var a := TAU*t
		var n := right*cos(a)+forward*sin(a)
		_vertex(start+n*lower,n,Color(.7,.7,.7),cell,t,1,0)
		_vertex(end+n*upper,n,Color.WHITE,cell,t,0,0)
		if i>0:
			_quad()

func _spray(cell:int,p:Vector3,w:Vector3,v:Vector3,n:Vector3,ao:float=1.0,wind:float=1.0) -> void:
	var side := w.normalized()
	var tip := v.normalized()
	var flip := _rnd()<0.5
	for row in 2:
		for col in 2:
			var u := col-0.5
			var point := p+w*u+v*row
			var normal := n+side*u*.83+tip*(row*.47+.08)
			var lum := ao*(.51+row*.49)
			_vertex(point,normal,Color(lum,lum,lum),cell,1-col if flip else col,1-row,wind*row)
	_quad()

func _palm() -> ArrayMesh:
	var start := Vector3.DOWN*0.42
	for i in 12:
		var t := (i+1)/12.0
		var end := Vector3(.92*sin(t*1.52),9.35*t,-.17*t)
		var r := .18+.085*pow(1.0-t,4)+.083*pow(t,8)
		_bark(start-UP*.032,end+UP*.025,r+.019,r,10,14)
		start = end
	for i in 27:
		var t := i/26.0
		var az := i*2.4+_rnd()*.32
		var v := _axis(az)
		var tilt := -.44+t*1.98+_rnd()*.22
		var roll := _rnd()*.94-.47
		var across := v.cross(UP)
		var p := start-UP*(1-t)*.36
		var length := 2.85+1.77*sin(t*PI)+_rnd()*.69
		for j in 8:
			var u := j/7.0
			var slope := tilt-pow(u,.95)*(1.37+.66*(1-t))
			var tangent := v*cos(slope)+UP*sin(slope)
			var normal := across.cross(tangent).normalized()
			var lateral := across.rotated(tangent,roll+.19*sin(6.7*u+i))
			var width := (.55+_rnd()*.1)*(.33+.67*smoothstep(.0,.32,u))
			var light := (.57+t*.49)*(.83+u*.17)
			var shade := Color(1.0,.62,.44).lerp(Color.WHITE,smoothstep(.03,.24,t))*light
			for side in 2:
				_vertex(p+lateral*width*(side*2-1),normal,shade,12,side,1-u,2.1*u)
			if j>0:
				_quad()
			p += tangent*(length/7)
	return _mesh()

func _oak() -> ArrayMesh:
	var start := Vector3.DOWN*.6
	var joint := Vector3(-.25,2.96,-.17)
	_bark(start,Vector3(0,.61,0),.57,.35,10)
	_bark(Vector3(0,.53,0),joint,.36,.28,10)
	for k in 6:
		var v := _axis(k*2.4)
		var out := joint+v*(1.12+_rnd()*.62)+UP*(1.3+_rnd()*1.34)
		_bark(joint-UP*.28,out,.19,.09,6)
		var fork := out+v*.63+UP*(1.0+_rnd()*.6)
		_bark(out-v*.11,fork,.105,.05,5)
		for j in 3:
			var side := _axis(k*2.4+(j-1)*1.3)
			var center := fork+side*.84+UP*(.48+_rnd()*.56)
			if j==0:
				center = out+UP*.88+side*.8
			if j==2:
				center = fork+UP*1.61-v*1.69
			_bark(out,center,.069,.021,4)
			# One broad interior spray, broken up at the silhouette by thin
			# individually angled shoots. Keep the same per-tree draw budget.
			for i in 5:
				var ray := _axis(i*2.39+k*1.2+j+.57*_rnd())
				var axis := ray.cross(UP)
				var n := (center-joint-UP*2.12).normalized()+ray*.57+UP*.82
				var base := center-UP*(1.14+_rnd()*.46)
				var crown := UP*(2.61+_rnd()*.83)
				var extent := axis*(3.74+_rnd()*1.11)
				if i>0:
					base = center+ray*(.49+_rnd()*.52)+UP*(_rnd()*1.2-.84)
					crown = UP*(.8+_rnd()*1.41)+ray*(.74+.84*_rnd())
					extent = axis*(1.17+_rnd()*1.33)+UP*(_rnd()*1.57-.79)
				_spray((i+j+k)%2,base,extent,crown,n,.93+_rnd()*.07,1.35)
	return _mesh()

func _pine(wind_bent:bool = false) -> ArrayMesh:
	_bark(Vector3.DOWN*.57,UP*6,.276,.145,7)
	_bark(UP*5.93,UP*10,.15,.035,6)
	for tier in 5:
		for spray in 3:
			var radial := _axis(tier*.91+spray*PI/3.)
			var base := UP*(.94+tier*1.61)
			_spray(8,base,radial*(4.17-.78*tier),UP*(3.5-.18*tier),UP,.71,1.)
	for i in 47:
		var t := i/47.0
		var v := _axis(i*2.4+_rnd()*.38)
		var across := v.cross(UP)
		var p := UP*(1.15+t*8.46)
		var span := (2.12+_rnd()*.94)*(1.-t)+.19
		var branch := v*span+UP*((t-.65)*1.6+_rnd()*.36)
		var normal := v+UP*(t+.12)
		_spray(8,p,across*(span*.65+.88)+UP*.38,branch,normal,.69+t*.28,1.36)
		if i%2==0:
			_spray(11,p+v*.36,across*.47+UP*(1.08+span*.43),branch*.91,normal,.71+t*.28,1.28)
	if wind_bent:
		# Match the lean of the original northern coastal tree colliders.
		for i in vertices.size():
			vertices[i].y *= .64
			var h := clampf(vertices[i].y/3.5,0.,1.)
			vertices[i] += Vector3(.48,0,-.04)*h
	return _mesh()

func _canopy(cells:Array,width:float,height:float,count:int) -> ArrayMesh:
	var top := height*.71
	for i in count:
		var a := PI*i/count+_rnd()*.18
		var across := _axis(a)
		var face := across.cross(UP)*(1. if i%2 else -1.)
		var radius := 0. if i<2 else width*(.10+_rnd()*.19)
		var extent := width*(.84+.24*_rnd()) if i<3 else width*(.41+_rnd()*.38)
		var tall := height*(.88+.20*_rnd()) if i<3 else top*(.83+.43*_rnd())
		var p := face*radius*.57-UP*.043
		var cell:int = cells[i%cells.size()]
		var n := face*(.26 if i<2 else .67)+UP*.68
		_spray(cell,p,across*extent,UP*tall+face*radius*.71,n,.90+.10*_rnd(),.46+height*.56)
	return _mesh()


func _blades() -> ArrayMesh:
	# Thin, tapered tips hide the intersections of the lower grass cards.
	for tuft in 7:
		var root := Vector3(_rnd()*1.7-.85,-.045,_rnd()*.59-.295)
		var fresh := _rnd()
		var tone := Color(.81,.64,.4).lerp(Color(.32,.45,.16),fresh)
		for blade in 7:
			var start := root+_axis(_rnd()*TAU)*(_rnd()*.12)
			var lean := _axis(_rnd()*TAU)
			var w := lean.cross(UP)*(.005+_rnd()*.014)
			var tip := start+UP*(.08+_rnd()*.39)+lean*(.04+_rnd()*.26)
			var elbow := start.lerp(tip,.51)+UP*.053
			var n := lean+UP
			for i in 2:
				_vertex(start+w*(i*2-1),n,tone*.21,14,.45,.88,0)
			for i in 2:
				_vertex(elbow+w*(i*2-1)*.52,n,tone*.66,14,.45,.4,.21)
			_quad()
			_vertex(tip,n,tone,14,.45,.16,.52)
			var j := vertices.size()-3
			indices.append_array(PackedInt32Array([j,j+1,j+2]))
	return _mesh()

func _shrub(cells:Array,width:float,height:float,count:int) -> ArrayMesh:
	# A live core and a ring of smaller sprays with radial normals.
	for i in count:
		var core := i<2
		var along := _axis(i*2.35)
		var face := along.cross(UP)
		var axis := along*width*(.96 if core else .42+.21*_rnd())
		var span := height*(1.17 if core else .69+.44*_rnd())
		var radial := width*(.26+.14*_rnd()) if not core else 0.
		var cell:int = cells[i%cells.size()]
		var p := face*radial-UP*span*.17
		var v := UP*span-face*radial*.28
		var n := UP*.51+face*(.18 if core else .73)
		_spray(cell,p,axis,v,n,.84+.16*_rnd(),1.)
	return _mesh()

func build(scenery:RefCounted) -> void:
	rng.seed = Atlas.SEED
	material.shader = preload("res://scripts/coastal_flora.gdshader")
	material.set_shader_parameter("foliage",preload("res://assets/foliage/flora.png"))
	scenery.assets.palm = _palm()
	scenery.assets.oak = _oak()
	scenery.assets.pine = _pine()
	scenery.assets.bush = _shrub([2,3,11],2.42,1.52,10)
	scenery.assets.grass = _canopy([5,7],1.3,.76,3)
	scenery.assets.flower = _canopy([4,7],.92,.74,3)
	scenery.assets.wheat = _canopy([13,6],1.27,1.16,3)
	scenery.assets.heath = _shrub([9,10,9,3],1.53,1.06,7)
	scenery.assets.sedge = _canopy([6,7],1.12,.73,3)
	scenery.assets.scrub = _shrub([3,11,2],2.51,1.47,10)
	scenery.assets.meadow = _canopy([5,5,7,5],1.86,.72,4)
	scenery.assets.thicket = _shrub([2,3,11],4.79,3.18,7)
	scenery.assets.blades = _blades()
	scenery.assets.cypress = _pine(true)
	# Index the verge once. Tile workers never need a scene-tree reference.
	var clearings := {}
	for challenge in preload("res://data/festival.tres").challenges:
		if challenge.kind in ["board","find","photo"]:
			var route:Dictionary = scenery.world.roads[challenge.road]
			var index:int = route.km.bsearch(challenge.start)
			for j in range(index-2,index+3):
				clearings[Vector2i(challenge.road,j)] = true
	for route_id in scenery.world.roads.size():
		var road:Dictionary = scenery.world.roads[route_id]
		var p:PackedVector3Array = road.points
		var side:PackedVector3Array = road.side
		var half_width:float = road.width*.5
		for i in p.size()-1:
			if road.flags[i]!=0 or road.apron[i]<21 or clearings.has(Vector2i(route_id,i)):
				continue
			for signum:int in [-1,1]:
				var a := p[i]+side[i]*half_width*signum
				var b := p[i+1]+side[i+1]*half_width*signum
				var normal := side[i]*signum
				var mid := (a+b)*.5+normal
				var key := Vector2i(floori((mid.x+2048)/256),floori((mid.z+2048)/256))
				if not lanes.has(key):
					lanes[key] = []
				lanes[key].append([a,b,normal,route_id==0 and i<36])

static func _reserved(point:Vector3,exclude:Array) -> bool:
	for pad:Vector3 in exclude:
		if (pad.x-point.x)*(pad.x-point.x)+(pad.y-point.z)*(pad.y-point.z)<pad.z:
			return true
	return false

static func _add(group:Dictionary,id:String,point:Vector3,size:float,r:RandomNumberGenerator) -> void:
	if not group.has(id):
		group[id]=[]
	var b := Basis(UP,r.randf()*TAU).scaled(Vector3(size,size*r.randf_range(.8,1.26),size))
	group[id].append(Transform3D(b,point))

func populate(key:Vector2i,map:Atlas,result:Dictionary,exclude:Array) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 74963+key.x*3623+key.y*3529
	for segment:Array in lanes.get(key,[]):
		var a:Vector3 = segment[0]
		var b:Vector3 = segment[1]
		var normal:Vector3 = segment[2]
		var festival:bool = segment[3]
		var coast := a.x>1080 and (a.z< -312 or a.z>392)
		var arid := a.z>600 and a.x<200
		var patch := sin(a.x*.112+a.z*.07)+cos(a.x*.17-a.z*.31)
		var count := 30 if coast else 18
		if arid:
			count = 4
		if _reserved(a+normal*1.6,exclude):
			continue
		if not arid:
			for j in 3:
				var q := a.lerp(b,(r.randf()*.58+j)/3.0)+normal*r.randf_range(.27,.58)
				q.y = map.height_at(q.x,q.z)
				if q.y<.3:
					continue
				var b_axis := Basis.looking_at(normal).scaled(Vector3(1.,.71+r.randf()*.42,1.0))
				if not result.has("blades"):
					result.blades = []
				result.blades.append(Transform3D(b_axis,q))
		for j in count:
			var id := "meadow"
			var gap := r.randf_range(.32,1.83)
			var size := r.randf_range(.71,1.33)
			var roll := r.randf()
			if j<12:
				if roll<.15 or arid:
					id = "sedge"
				elif roll<.26:
					id = "flower"
				if gap<.54:
					size *= .64
			else:
				gap = r.randf_range(1.03,4.84)
				if j>=23:
					gap = r.randf_range(3.43,8.35)
				if roll<.21 or arid:
					id = "heath"
				elif roll<.32:
					id = "sedge"
				elif patch>-.66 or coast:
					id = "scrub" if roll<.67 else "bush"
					size *= 1.07+.15*patch
					if coast and normal.x>.45:
						size *= .58
			if patch<-.91 and r.randf()<.34:
				continue
			if festival:
				size *= .55
			var point := a.lerp(b,r.randf())+normal*gap
			if gap>3.0 and map.verge[map.index_at(point.x,point.z)]<1:
				continue
			var h := map.height_at(point.x,point.z)
			if h<.36 or absf(h-point.y)>5.5 or (j>=12 and _reserved(point,exclude)):
				continue
			point.y = h-size*.038
			_add(result,id,point,size,r)
	# Low, clustered scrub leaves the sea-facing side open. Large plants avoid
	# the drivable strip, whose actual trunk collisions come from the old seeds.
	var origin := Vector2(key)*256-Vector2.ONE*2048
	if origin.x<850 and origin.y> -530:
		return
	var coastal := origin.x>920
	var headland := origin.x>1070 and origin.y< -900
	var population := 2350 if headland else (1210 if coastal else 480)
	for i in population:
		var x := origin.x+r.randf()*256
		var z := origin.y+r.randf()*256
		if x>1490 and z> -340 and z<570:
			continue
		var d := map.verge[map.index_at(x,z)]
		var h := map.height_at(x,z)
		if d<6 or (headland and h<39.0):
			continue
		if h<1.6 or h>252:
			continue
		var noise := sin(x*.083+z*.044)+sin(x*.132-z*.096)
		if noise<-.72 or absf(h-map.height_at(x+1.6,z+.8))>(4.5 if headland else 2.8):
			continue
		var point := Vector3(x,h-.63,z)
		if _reserved(point,exclude):
			continue
		var size := r.randf_range(.7,1.79)
		if headland:
			size *= .84
			point.y -= .35*size
		_add(result,"thicket",point,size,r)

