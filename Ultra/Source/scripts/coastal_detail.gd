extends RefCounted

var st := SurfaceTool.new()
func _strip(a:Vector3,b:Vector3,c:Vector3,d:Vector3,layer:int) -> void:
	st.set_uv2(Vector2(layer,0.))
	var n:Vector3 = (c-a).cross(b-a).normalized()
	st.set_normal(n)
	for p:Vector3 in [a,b,c,c,d,a]:
		st.set_uv(Vector2(p.x+p.z,p.y))
		st.add_vertex(p)

func _prism(center:Vector3,size:Vector3,layer:int) -> void:
	for i in 3:
		var x := Vector3.ZERO
		var y := Vector3.ZERO
		var z := Vector3.ZERO
		x[i]=size[i]*.5
		y[(i+1)%3]=size[(i+1)%3]*.5
		z[(i+2)%3]=size[(i+2)%3]*.5
		for k in [-1,1]:
			var p:Vector3=center+z*k
			_strip(p-x*k-y,p-x*k+y,p+x*k+y,p+x*k-y,layer)

func rail() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section := PackedFloat32Array([.006,-.071,-.12,-.12,-.054,-.045,-.045,-.054,-.12,-.12,-.071,.006])
	for i in section.size()-1:
		var a:=Vector3(-1.999,.555+.031*i,section[i])
		var b:=Vector3(-1.999,.586+.031*i,section[i+1])
		_strip(a,a+Vector3.RIGHT*3.998,b+Vector3.RIGHT*3.998,b,0)
	for x in [-.984,.984]:
		_prism(Vector3(x,.314,.11),Vector3(.158,1.24,.19),1)
		_prism(Vector3(x,.724,.007),Vector3(.19,.132,.104),1)
		for y in [.65,.815]:
			_prism(Vector3(x,y,-.132),Vector3(.037,.037,.034),2)
	st.index()
	var m:=st.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/patina.gdshader")
	mat.set_shader_parameter("patina",preload("res://assets/surfaces/rusty_metal_02.jpg"))
	mat.set_shader_parameter("grain",preload("res://assets/surfaces/worn_asphalt.jpg"))
	m.surface_set_material(0,mat)
	return m

func _scan(name:String,scale:Vector3,mat:Material) -> ArrayMesh:
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/"+name+".json"))
	var pos:=PackedFloat32Array(data[0])
	var tri:=PackedInt32Array(data[1])
	var points:=PackedVector3Array()
	for i in range(0,pos.size(),3):
		points.append(Vector3(pos[i],pos[i+1],pos[i+2])*scale)
	var b:=SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,tri.size(),3):
		b.add_vertex(points[tri[i]])
		b.add_vertex(points[tri[i+2]])
		b.add_vertex(points[tri[i+1]])
	b.generate_normals()
	b.index()
	var mesh:=b.commit()
	mesh.surface_set_material(0,mat)
	return mesh

func build(s) -> void:
	s.assets.guard=rail()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/world_soil.gdshader")
	mat.set_shader_parameter("outcrop",true)
	mat.set_shader_parameter("rock",preload("res://assets/surfaces/rock_face_03.jpg"))
	mat.set_shader_parameter("face",preload("res://assets/surfaces/rock_face_03_n.jpg"))
	mat.set_shader_parameter("grit",s.world.water.get_shader_parameter("grit"))
	s.assets.rock=_scan("boulder",Vector3(2.85,2.38,2.71),mat)
	s.assets.bluff=s.assets.rock
	s.assets.reef=_scan("shore_stone",Vector3.ONE,mat)
	var rng:=RandomNumberGenerator.new()
	rng.seed=6051
	var ring:Dictionary=s.world.roads[0]
	var last:=-200.
	var shrubs := RandomNumberGenerator.new()
	shrubs.seed=29033
	var crests:=PackedVector3Array()
	for i in range(ring.sections.find(31),ring.sections.find(33)):
		var p:Vector3=ring.points[i]
		var side:Vector3=ring.side[i].normalized()
		var tangent:=side.cross(Vector3.UP).normalized()
		var basis:=Basis(tangent,Vector3.UP,tangent.cross(Vector3.UP)).orthonormalized()
		if ring.km[i]-last>rng.randf_range(6.,13.):
			last=ring.km[i]
			for column in 3:
				var spread:=rng.randf_range(15.8,19.)+column*12.
				var center:=p-side*spread
				var height:=rng.randf_range(3.,7.4)+column*3.1
				center.y=s.atlas.height_at(center.x,center.z)-.26*height
				var block:=basis.rotated(Vector3.UP,rng.randf_range(-.73,.73)+PI*(column%2))
				block=block.rotated(tangent,rng.randf_range(-.51,.49))
				block=block.scaled_local(Vector3(rng.randf_range(4.5,8.),height*.84,3.8+1.6*column))
				s._stamp("bluff",center,block)
		# Dense heath follows the foot of the cut and breaks up the exposed ledges.
		var cover:=sin(p.z*.11+p.x*.041)+cos(p.z*.19)
		if i%3==0:
			var face:=p-side*shrubs.randf_range(14.7,16.2)
			var span:=4.25+sin(p.z*.12)*1.6+1.5*sin(p.z*.053)
			face.y=s.atlas.height_at(face.x,face.z)-.13*span
			var slab:=basis.rotated(Vector3.UP,shrubs.randf_range(-.19,.25))
			slab=slab.rotated(tangent,shrubs.randf_range(-.15,.22)+PI)
			s._stamp("bluff",face,slab.scaled_local(Vector3(6.7,span,3.8)))
		for j in 14:
			var width:=shrubs.randf_range(9.7,22.) if j<6 else shrubs.randf_range(24.,62.)
			var q:=p-side*width+tangent*shrubs.randf_range(-2.2,2.2)
			if cover<-.86 and j%2==0:continue
			var radius:=shrubs.randf_range(.59,1.42)+.47*smoothstep(12.,31.,width)
			q.y=s.atlas.height_at(q.x,q.z)-.38*radius
			if q.y<p.y-2.0:continue
			var leaf:=Basis(Vector3.UP,shrubs.randf()*TAU)
			leaf=leaf.scaled(Vector3(radius,radius*shrubs.randf_range(.73,1.32),radius))
			s._stamp("thicket" if j>=4 else "scrub",q,leaf)
		if i%2==0:
			var center:=p-side*rng.randf_range(10.2,17.)
			center.y=p.y+rng.randf_range(-.4,.74)
			var block:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.,1.12,1.)*rng.randf_range(.62,2.11))
			s._stamp("rock",center,block)
		if i%4==0:
			var center:=p+side*rng.randf_range(36.,86.)
			center.y=-.3
			crests.append(center+side*7.)
			s._stamp("reef",center,basis.scaled_local(Vector3(23.,rng.randf_range(7.,15.),20.)))

	var jets:=MultiMeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(12.,9.)
	mesh.custom_aabb=AABB(Vector3(-12.,-7.,-12.),Vector3(24.,24.,24.))
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=crests.size()
	for i in crests.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,crests[i]))
	jets.multimesh=mm
	var salt:=ShaderMaterial.new()
	salt.shader=preload("res://scripts/sea_spray.gdshader")
	salt.set_shader_parameter("grit",s.world.water.get_shader_parameter("grit"))
	salt.set_shader_parameter("tint",Vector3(1.,1.,1.))
	s.spray=salt
	jets.material_override=salt
	jets.visibility_range_end=995.
	jets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.root.add_child(jets)
