extends Node3D

# Fixed budget. Two world-space particle systems and a single mesh of the
# most recent tyre prints, updated only when new segments are deposited.
var vehicle: RigidBody3D
var puffs: Array[CPUParticles3D] = []
var marks := ImmediateMesh.new()
var ink := StandardMaterial3D.new()
var shadow := MeshInstance3D.new()
var _missing := 0
var _last: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var _paths: Array[Vector3] = []
var _emit_time := 0.0

func attach(car: RigidBody3D) -> void:
	vehicle = car
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,0.43,0.76,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.73),Color(1,1,1,0.19),Color.TRANSPARENT])
	var mask := GradientTexture2D.new()
	mask.gradient = gradient
	mask.width = 64
	mask.height = 64
	mask.fill = GradientTexture2D.FILL_RADIAL
	mask.fill_from = Vector2(0.5,0.5)
	mask.fill_to = Vector2(1.0,0.5)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = mask
	mat.albedo_color = Color(0.012,0.013,0.025,0.65)
	var plane := PlaneMesh.new()
	var size: Vector3 = car.spec.dimensions
	plane.size = Vector2(size.x*1.59,size.z*1.55)
	var contact := ShaderMaterial.new()
	contact.shader = preload("res://scripts/ground_contact.gdshader")
	contact.set_shader_parameter("tyres",Vector2(size.x*.5-.1,car.spec.half_base))
	contact.set_shader_parameter("extent",plane.size)
	plane.material = contact
	shadow.mesh = plane
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	mat = mat.duplicate()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	var sprite := QuadMesh.new()
	sprite.material = mat
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1,1,1,0.74),Color(1,1,1,0.0)])
	var grow := Curve.new()
	grow.max_value = 2.5
	grow.add_point(Vector2(0,0.23))
	grow.add_point(Vector2(1,2.15))
	for i in 2:
		var puff := CPUParticles3D.new()
		puff.mesh = sprite
		puff.amount = 42
		puff.lifetime = 0.72
		puff.direction = Vector3.UP
		puff.spread = 68
		puff.initial_velocity_min = 0.6
		puff.initial_velocity_max = 2.0
		puff.gravity = Vector3(0,0.84,0)
		puff.color_ramp = fade
		puff.scale_amount_curve = grow
		puff.local_coords = false
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.emitting = false
		add_child(puff)
		puffs.append(puff)
	ink.albedo_color = Color(0.023,0.025,0.042,0.47)
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var skid := MeshInstance3D.new()
	skid.top_level = true
	skid.mesh = marks
	skid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skid)

func clear() -> void:
	_paths.clear()
	_last.fill(Vector3.ZERO)
	marks.clear_surfaces()
	for puff in puffs:
		puff.emitting = false
		puff.restart()

func _process(dt: float) -> void:
	_emit_time += dt
	if _emit_time<0.024:
		return
	_emit_time = 0.0
	shadow.visible = vehicle.grounded
	if shadow.visible:
		if _missing!=vehicle.lost_wheels:
			_missing = vehicle.lost_wheels
			var present := Vector4.ONE
			for i in 4:
				if _missing & (1 << i): present[i]=0.
			shadow.mesh.surface_get_material(0).set_shader_parameter("present",present)
		var front: float = (vehicle.offsets[0]+vehicle.offsets[1])*0.5
		var back: float = (vehicle.offsets[2]+vehicle.offsets[3])*0.5
		shadow.position.y = (front+back)*0.5+0.031
		shadow.rotation.x = atan2(front-back,vehicle.spec.half_base*2.0)
		shadow.rotation.z = atan2(vehicle.offsets[3]-vehicle.offsets[2],vehicle.spec.dimensions.x-0.2)
	var changed := false
	for i in 2:
		var j := i+2
		var grounded: bool = vehicle.normals[j]!=Vector3.ZERO and not (vehicle.lost_wheels & (1<<j))
		var pavement: bool = vehicle.patches[j]<=1
		var wet: bool = vehicle.wet>0.43
		var skidding: bool = vehicle.wheel_slip[j]>0.31 and vehicle.speed>8 and grounded
		var puff := puffs[i]
		puff.emitting = grounded and (skidding or ((not pavement or wet) and vehicle.speed>34))
		if puff.emitting:
			puff.global_position = vehicle.contacts[j]+Vector3.UP*0.1
			puff.color = Color(0.75,0.82,0.86,0.34) if wet else (Color(0.86,0.85,0.84,0.64) if pavement else Color(0.65,0.46,0.29,0.57))
		if not skidding:
			_last[i] = Vector3.ZERO
			continue
		var point: Vector3 = vehicle.contacts[j] + vehicle.normals[j]*0.021
		if _last[i] != Vector3.ZERO:
			var d := point.distance_to(_last[i])
			if d<0.16:
				continue
			if d<7.5:
				var side := global_basis.x*0.105
				_paths.append_array([_last[i]-side,_last[i]+side,point-side,point+side])
				while _paths.size()>4*144:
					_paths.pop_front()
				changed = true
		_last[i] = point
	if changed:
		marks.clear_surfaces()
		marks.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
		for j in range(0,_paths.size(),4):
			for k in [0,1,2,2,1,3]:
				marks.surface_add_vertex(_paths[j+k])
		marks.surface_end()
