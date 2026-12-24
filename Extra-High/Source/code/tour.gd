extends RefCounted

# Shared indexed buffers. Keep each breakable panel as its own ArrayMesh.
const BASE="res://assets/tour/"
static var catalog={}
static var materials={}
static func shader(path:String,bindings:Dictionary={}) -> ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=load("res://code/"+path+".gdshader")
	for slot in bindings:mat.set_shader_parameter(slot,load(BASE+bindings[slot]))
	return mat
static func get_material(key:String)->Material:
	if materials.has(key):return materials[key]
	var m=StandardMaterial3D.new()
	m.resource_name=key
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=.74
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	if key=="Paint":
		m=shader("enamel",{"stains":"patina.png"})
	elif key=="Contact":
		m=shader("contact")
	elif key=="Apparel":
		m=shader("apparel")
	elif key=="leaves":
		m=shader("leaves",{"atlas":"canopy.png"})
	elif key=="rock":
		m=shader("basalt",{"cliff":"cliff.jpg","detail":"cliff_n.jpg","occlusion":"cliff_arm.jpg"})
	elif key in ["brick","stone","stucco","rust","bark","pavers","plaster","walk","slate","trim","sign","cloth","glass","metal","bulb"]:
		var tex={"brick":"brick.jpg","stone":"stone.jpg","stucco":"walk.jpg","rust":"rust.jpg","bark":"bark.jpg","pavers":"pavers.jpg","plaster":"patina.png","walk":"walk.jpg","slate":"brick.jpg","trim":"patina.png","sign":"lettering.png","cloth":"patina.png","glass":"patina.png","metal":"patina.png","bulb":"patina.png"}
		m=shader("facade",{"skin":tex[key],"stains":"patina.png"})
		m.set_shader_parameter("layer",tex.keys().find(key))
		if key in ["brick","stone","pavers"]:m.set_shader_parameter("relief",load(BASE+key+"_n.jpg"))
	elif key=="Glass":
		m.albedo_color=Color("485454a9")
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		m.roughness=.11
		m.metallic=.55
	elif key=="Chrome" or key=="Rim":
		m.metallic=.9
		m.roughness=.195
	elif key=="Plate":
		m.albedo_texture=load(BASE+"lettering.png")
	elif key=="Lens":
		m.roughness=.125
		m.metallic=.47
	elif key.begins_with("LED"):
		m.roughness=.21
		m.metallic=.3
		m.emission_enabled=true
		m.emission=Color("f21608") if key=="LEDtail" else Color("fff3dc")
	m.resource_name=key
	materials[key]=m
	return m

static func vectors(f:FileAccess,count:int,type:int,stride:int):
	var hdr=PackedInt32Array([type,count]).to_byte_array()
	hdr.append_array(f.get_buffer(count*stride))
	return bytes_to_var(hdr)

static func kit(file:String)->Dictionary:
	if catalog.has(file):return catalog[file]
	var pack={}
	var f=FileAccess.open(BASE+file+".bin",FileAccess.READ)
	if not f:return pack
	var flex=FileAccess.open(BASE+"flex.bin",FileAccess.READ) if file=="coupe" and FileAccess.file_exists(BASE+"flex.bin") else null
	for item in f.get_32():
		var key=f.get_pascal_string()
		var mesh=ArrayMesh.new()
		var baked=[]
		for j in f.get_32():
			var kind=f.get_pascal_string()
			var count=f.get_32()
			var indices=f.get_32()
			var a=[]
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX]=vectors(f,count,TYPE_PACKED_VECTOR3_ARRAY,12)
			a[Mesh.ARRAY_NORMAL]=vectors(f,count,TYPE_PACKED_VECTOR3_ARRAY,12)
			a[Mesh.ARRAY_TEX_UV]=vectors(f,count,TYPE_PACKED_VECTOR2_ARRAY,8)
			var colors=PackedColorArray()
			colors.resize(count)
			var bytes=f.get_buffer(count*3)
			for k in count:colors[k]=Color8(bytes[k*3],bytes[k*3+1],bytes[k*3+2])
			a[Mesh.ARRAY_COLOR]=colors
			a[Mesh.ARRAY_INDEX]=f.get_buffer(indices*4).to_int32_array()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			mesh.surface_set_material(j,get_material(kind))
			if flex:
				if flex.get_32()!=count:
					flex=null
					baked.clear()
				else:
					baked.append([a,vectors(flex,count,TYPE_PACKED_VECTOR3_ARRAY,12),vectors(flex,count,TYPE_PACKED_VECTOR3_ARRAY,12),vectors(flex,count,TYPE_PACKED_VECTOR3_ARRAY,12),vectors(flex,count,TYPE_PACKED_VECTOR3_ARRAY,12)])
		if not baked.is_empty():mesh.set_meta("flex",baked)
		pack[key]=mesh
	catalog[file]=pack
	return pack
