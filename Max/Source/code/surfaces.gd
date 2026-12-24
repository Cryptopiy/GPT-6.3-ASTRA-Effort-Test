extends RefCounted
# Compact surface bundles produced by graphics_upgrade/geometry.py.
# Loading packed arrays directly avoids per-vertex allocation in GDScript.
static func channel(f:FileAccess,type:int,count:int,stride:int):
	var buffer:=PackedInt32Array([type,count]).to_byte_array()
	buffer.append_array(f.get_buffer(count*stride))
	return bytes_to_var(buffer)

static func unpack(id:String,material:Material=null)->Dictionary:
	var f:=FileAccess.open("res://data/"+id+".bin",FileAccess.READ)
	var result:={}
	for j in f.get_32():
		var key:=f.get_buffer(f.get_32()).get_string_from_ascii()
		var count:=f.get_32()
		var indices:=f.get_32()
		var surface:=[]
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX]=channel(f,TYPE_PACKED_VECTOR3_ARRAY,count,12)
		surface[Mesh.ARRAY_NORMAL]=channel(f,TYPE_PACKED_VECTOR3_ARRAY,count,12)
		surface[Mesh.ARRAY_TEX_UV]=channel(f,TYPE_PACKED_VECTOR2_ARRAY,count,8)
		surface[Mesh.ARRAY_TEX_UV2]=channel(f,TYPE_PACKED_VECTOR2_ARRAY,count,8)
		surface[Mesh.ARRAY_COLOR]=channel(f,TYPE_PACKED_COLOR_ARRAY,count,16)
		surface[Mesh.ARRAY_INDEX]=f.get_buffer(indices*4).to_int32_array()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
		if material:mesh.surface_set_material(0,material)
		result[key]=mesh
	return result

static func bind(mat:ShaderMaterial,params:Dictionary)->void:
	for slot in params:
		mat.set_shader_parameter(slot,load("res://assets/coast/"+params[slot]))
