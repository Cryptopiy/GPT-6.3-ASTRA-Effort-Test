extends RefCounted
# Compact indexed geometry. Multiple meshes share the same texture set.
var surfaces={}
var models={}
func shader(name,maps={}):
	var mat=ShaderMaterial.new()
	mat.shader=load("res://"+name+".gdshader")
	bind(mat,maps)
	return mat
func bind(mat,maps):
	for key in maps:mat.set_shader_parameter(key,load("res://detail/"+maps[key]))
func setup(w):
	bind(w.ground,{"grass":"grass_ground_diff.jpg","path":"gravel_road_diff.jpg","rock":"rock_face_03_diff.jpg","mask":"breakup.png"})
	for m in w.mats:
		bind(m,{"asphalt":"worn_asphalt_diff.jpg","grain":"asphalt_06_diff.jpg","path":"gravel_road_diff.jpg","cracks":"fracture.png","mask":"breakup.png","fine":"worn_asphalt_nor_gl.jpg","bump":"asphalt_06_nor_gl.jpg","blocks":"cobblestone_05_diff.jpg","stone":"cobblestone_05_nor_gl.jpg"})
	surfaces.solid=shader("structure",{"rock":"rock_face_03_diff.jpg","face":"rock_face_03_nor_gl.jpg","mask":"breakup.png","brick":"factory_brick_diff.jpg","plaster":"grey_plaster_diff.jpg","stone":"rustic_stone_wall_diff.jpg","wall":"rustic_stone_wall_nor_gl.jpg","metal":"rusty_metal_02_diff.jpg","rust":"rusty_metal_02_nor_gl.jpg","wood":"palm_bark_diff.jpg","pave":"cobblestone_05_diff.jpg","signs":"signs.png"})
	surfaces.leaf=shader("foliage",{"leaves":"canopy.png"})
	var f=FileAccess.open("res://assets/detail.bin",FileAccess.READ)
	while f.get_position()<f.get_length():
		var label=f.get_buffer(24).get_string_from_ascii()
		var mesh=ArrayMesh.new()
		for j in f.get_32():
			var kind=f.get_buffer(16).get_string_from_ascii()
			var count=f.get_32()
			var indices=f.get_32()
			var a=[]
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX]=f.get_buffer(count*12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL]=f.get_buffer(count*12).to_vector3_array()
			a[Mesh.ARRAY_COLOR]=f.get_buffer(count*16).to_color_array()
			a[Mesh.ARRAY_TEX_UV]=f.get_buffer(count*8).to_vector2_array()
			a[Mesh.ARRAY_TEX_UV2]=f.get_buffer(count*8).to_vector2_array()
			a[Mesh.ARRAY_INDEX]=f.get_buffer(indices*4).to_int32_array()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			if not surfaces.has(kind):
				var mat=StandardMaterial3D.new()
				mat.resource_name=kind
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
				mat.albedo_color=Color({"Chrome":"838689","Windows":"293c43","Rubber":"161719","Dark":"18191c","Stop":"6d0908","LED":"ddeaf1"}.get(kind,"ffffff"))
				mat.metallic=.95 if kind=="Chrome" else .25
				mat.roughness=.116 if kind!="Dark" else .44
				if kind=="Rubber":
					mat.roughness=.74
					mat.metallic=.025
				if kind=="Windows":
					mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
					mat.albedo_color=Color(.106,.164,.19,.915)
					mat.metallic=.39
				surfaces[kind]=mat
			mesh.surface_set_material(j,surfaces[kind])
		models[label]=mesh
		w.props[label]=mesh
	for j in 4:
		var obj=load("res://assets/imported/"+["Forma","Riot","Brava","Perla"][j]+".glb").instantiate()
		w.props["Park"+str(j)]=parked(obj,Color(["5c6569","693831","b0a896","49524e"][j]))
		obj.free()
func parked(car,tint):
	var mesh=ArrayMesh.new()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var c=PackedColorArray()
	var indices=PackedInt32Array()
	for obj in car.get_children():
		if str(obj.name).begins_with("Interior") or str(obj.name).begins_with("Engine"):continue
		for j in obj.mesh.get_surface_count():
			var mat=obj.mesh.surface_get_material(j)
			var col=tint if mat.resource_name.begins_with("Paint") else mat.albedo_color
			var q=obj.mesh.surface_get_arrays(j)
			var off=v.size()
			for i in q[Mesh.ARRAY_INDEX]:indices.append(off+i)
			for vertex in q[Mesh.ARRAY_VERTEX]:
				v.append(obj.transform*vertex)
				c.append(col)
			n.append_array(q[Mesh.ARRAY_NORMAL])
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_INDEX]=indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.metallic=.44
	mat.roughness=.32
	mesh.surface_set_material(0,mat)
	var shade=PlaneMesh.new()
	shade.size=Vector2(3.35,5.34)
	shade.center_offset=Vector3.UP*.026
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,shade.get_mesh_arrays())
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="shader_type spatial;render_mode unshaded,depth_draw_never;void fragment(){ALBEDO=vec3(.005);ALPHA=.86*(1.-smoothstep(.22,.51,length(pow(abs(UV-.5),vec2(2.)))*2.));}"
	mesh.surface_set_material(1,m)
	return mesh
