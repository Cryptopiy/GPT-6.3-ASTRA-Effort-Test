extends Node3D

# State is shared by the rewind samples until the next impact. Never mutate
# arrays/dictionaries in an existing sample, even when repairing the vehicle.
const METAL := preload("res://scripts/crush.gdshader")
const PAINT := preload("res://scripts/enamel.gdshader")
const GLASS := preload("res://scripts/cracked_glass.gdshader")
const FX := preload("res://scripts/crash_fx.gd")
const ROW_SIZE := 15
const SECTIONS := 13
var _field := Image.create(ROW_SIZE,SECTIONS,false,Image.FORMAT_RGBAF)
var _surface: ImageTexture
var _frozen: ImageTexture
var _revision := -1
var _map: Vector3
var car: RigidBody3D
var view: Node3D
var fx := FX.new()
var state := {}
var parts := {}
var skins := {}
var detached := {}
var _retired := {}
var sources := {}
var _finish := ShaderMaterial.new()
var _film := -1.0
var debris: Array[RigidBody3D] = []
static var _requested_pipelines := false
var _dirty := false
var _pending: Array = []
var _rng := RandomNumberGenerator.new()

func setup(model: Node3D, vehicle: RigidBody3D) -> void:
	view = model
	car = vehicle
	_rng.seed = 147 + car.index
	var size: Vector3 = car.spec.dimensions
	_map = Vector3(4.0/(.96*size.x),car.frame.floor_y,12.0/(.95*size.z))
	_upload()
	_finish.shader = PAINT
	_set_finish(_finish)
	for piece: MeshInstance3D in view.body.find_children("*","MeshInstance3D",true,false):
		var key := String(piece.name).rsplit("_",true,1)[0].trim_prefix("Break_")
		if key.begins_with("Wheel_") or key.begins_with("Disc_") or key.begins_with("Needle") or key=="Steering":
			continue
		parts[key] = piece
		# Save the shared StandardMaterial3D handles for paint changes, loose
		# pieces and garage restores before applying the exterior finish.
		var slots: Array = []
		for j in piece.mesh.get_surface_count():
			var base := piece.get_active_material(j)
			slots.append(base)
			if base == view.shell:
				piece.set_surface_override_material(j,_finish)
		sources[piece] = slots
		piece.extra_cull_margin = 1.0
	add_child(fx)
	fx.setup(car)
	car.crashed.connect(_hit)
	car.repaired.connect(_repair)
	_repair()
	if not _requested_pipelines and RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless":
		_requested_pipelines=true
		_prepare_pipelines()

func _prepare_pipelines() -> void:
	# Forward+ queues pipeline preparation when a mesh enters the scenario.
	# Submit the two body shaders while the world loads. Layer zero is invisible
	# to all cameras. Reuse the actual vertex layouts and release after startup.
	for key in ["Body","Glass"]:
		var mesh := MeshInstance3D.new()
		mesh.layers = 0
		mesh.mesh = parts[key].mesh
		var mat := ShaderMaterial.new()
		mat.shader = METAL if key=="Body" else GLASS
		mat.set_shader_parameter("frame_field",_surface)
		mat.set_shader_parameter("frame_map",_map)
		mesh.material_override = mat
		add_child(mesh)
		get_tree().create_timer(3.,false).timeout.connect(mesh.queue_free)

func _set_finish(mat: ShaderMaterial) -> void:
	var size: Vector3 = car.spec.dimensions
	mat.set_shader_parameter("ageing",1.0 if car.index==5 else 0.53)
	mat.set_shader_parameter("scale_to_body",Vector3(2./size.x,1./size.y,2./size.z))
	mat.set_shader_parameter("water_film",car.wet)

func _process(_dt: float) -> void:
	if car.wet!=_film:
		_film = car.wet
		_finish.set_shader_parameter("water_film",_film)
		if skins.has(view.shell):
			skins[view.shell].set_shader_parameter("water_film",_film)
	sync_frame()

# Also called during rewind, when the normal scene process is paused.
func sync_frame() -> void:
	if _dirty and _revision!=car.frame.revision:
		_upload()

func _upload() -> void:
	var rest: PackedVector3Array = car.frame.rest
	var positions: PackedVector3Array = car.frame.pos
	var heights: PackedFloat32Array = car.frame.profile
	for section in SECTIONS:
		for column in ROW_SIZE:
			var index := column+section*ROW_SIZE
			var d := positions[index]-rest[index]
			_field.set_pixel(column,section,Color(d.x,d.y,d.z,heights[section]))
	if _surface:
		_surface.update(_field)
	else:
		_surface = ImageTexture.create_from_image(_field)
	_revision = car.frame.revision

func clear_effects() -> void:
	for body in debris:
		if is_instance_valid(body):
			body.queue_free()
	debris.clear()
	# The render server still owns the queued meshes until its next flush.
	# Keep just the previous batch of materials alive across that boundary.
	if not detached.is_empty():
		_retired = detached
		detached = {}
	_pending.clear()
	fx.clear()

func _repair() -> void:
	clear_effects()
	var spots := PackedVector3Array()
	spots.resize(5)
	state = {"damage":0.0, "wheels":0, "zones":car.zones.duplicate(), "spots":spots, "lost":{}}
	_sync(false)

func restore(sample: Dictionary) -> void:
	if is_same(sample,state):
		return
	state = sample
	car.damage = state.damage
	car.zones = state.zones.duplicate()
	car.lost_wheels = state.wheels
	_sync(false)

func _hit(point: Vector3, normal: Vector3, severity: float, zone: int) -> void:
	# Impact locations only choose the nearer lamp, mirror or trim piece.
	# The physics lattice tracks all individual bends independently.
	var spots: PackedVector3Array = state.spots.duplicate()
	var prior: float = state.zones[zone]
	spots[zone] = spots[zone].lerp(point,severity*1.55/(prior+severity*1.55))
	var lost: Dictionary = state.lost.duplicate()
	# Near-side fittings fail first. Lost parts never reattach on a later hit.
	var f: float = car.zones[0]
	var r: float = car.zones[1]
	var top: float = car.zones[4]
	if f>.36: lost.BumperF=true
	if r>.36: lost.BumperR=true
	if f>.64: lost.Hood=true
	if r>.68: lost.Deck=true
	if r>.48 or top>.58: lost.Wing=true
	if car.damage>=.61 or top>.37: lost.Glass=true
	for i in 2:
		var side := "L" if i==0 else "R"
		var sign_x := -1.0 if i==0 else 1.0
		var side_hit: float = car.zones[i+2]
		var df := f*(1.0 if sign_x*spots[0].x>=-.025 else .38)
		var dr := r*(1.0 if sign_x*spots[1].x>=-.025 else .38)
		var dz := spots[i+2].z
		if side_hit>.14 or df>.69 or top>.52: lost["Mirror"+side]=true
		if side_hit>.42: lost["Skirt"+side]=true
		if df>.22 or f>.49 or (side_hit>.3 and dz<-.66) or (f>.36 and car.index in [2,6,7,8,9]):
			lost["LampF"+side]=true
		if dr>.22 or r>.49 or (side_hit>.3 and dz>.66) or (r>.36 and car.index in [7,8]):
			lost["LampR"+side]=true
		if dr>.51 or r>.79: lost["Exhaust"+side]=true
	if car.wrecked:
		for key in parts:
			if String(parts[key].name).begins_with("Break_") or key=="Glass":
				lost[key] = true
	state = {"damage":car.damage, "wheels":car.lost_wheels, "zones":car.zones.duplicate(), "spots":spots, "lost":lost}
	_pending.append([point,normal,severity,zone])
	# Rigid bodies can only be created after the physics server has finished.
	if _pending.size()==1:
		_flush.call_deferred()

func _flush() -> void:
	if _pending.is_empty(): return
	_sync(true)
	for h in _pending:
		fx.hit(h[0],h[1],h[2],h[3])
	_pending.clear()

func missing(key: String) -> bool:
	return state.lost.has(key) and parts.has(key)

func stripes() -> void:
	for key in ["Stripes","StripesRear","StripesRoof"]:
		if parts.has(key):
			var off: bool = (key=="Stripes" and missing("Hood")) or (key=="StripesRear" and missing("Deck"))
			parts[key].visible = car.custom.stripes and not off and not car.wrecked

func _sync(eject: bool) -> void:
	if state.damage>0 and _revision!=car.frame.revision:
		_upload()
	for i in 4:
		var keep: bool = (car.lost_wheels & (1<<i)) == 0
		if eject and not keep and view.wheels[i].visible:
			_throw(view.wheels[i],true)
		view.wheels[i].visible = keep
		view.discs[i].visible = keep
	for key in parts:
		if key.begins_with("Stripes"): continue
		var panel: MeshInstance3D = parts[key]
		if eject and state.lost.has(key) and panel.visible and key!="Glass":
			_throw(panel,false)
		panel.visible = not state.lost.has(key)
	_frozen = null
	stripes()
	_apply_skins()
	view._state = -1
	view.refresh()

func _apply_skins() -> void:
	var bent: bool = state.damage>0
	if bent!=_dirty:
		_dirty = bent
		for key in parts:
			var panel: MeshInstance3D = parts[key]
			for j in panel.mesh.get_surface_count():
				var src: StandardMaterial3D = sources[panel][j]
				if not src: continue
				if bent and not skins.has(src):
					skins[src] = _make_skin(src,_surface)
				var clean: Material = _finish if src==view.shell else src
				panel.set_surface_override_material(j,skins[src] if bent else clean)
	if bent:
		for mat: ShaderMaterial in skins.values():
			mat.set_shader_parameter("damage",state.damage)
			mat.set_shader_parameter("wreck",float(car.wrecked))
		sync_paint()

func _make_skin(src: StandardMaterial3D, texture: ImageTexture) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GLASS if src.resource_name.begins_with("Glass") else METAL
	mat.set_shader_parameter("frame_map",_map)
	mat.set_shader_parameter("frame_field",texture)
	if src==view.shell: _set_finish(mat)
	return mat

func sync_paint() -> void:
	if view.shell: _paint(_finish,view.shell,false)
	if not _dirty: return
	for src: StandardMaterial3D in skins:
		_paint(skins[src],src,true)

func _paint(mat: ShaderMaterial, src: StandardMaterial3D, powered: bool) -> void:
	mat.set_shader_parameter("tint",src.albedo_color)
	if mat.shader == GLASS: return
	mat.set_shader_parameter("rough",src.roughness)
	mat.set_shader_parameter("metal",src.metallic)
	mat.set_shader_parameter("coat",src.clearcoat if src.clearcoat_enabled else 0.0)
	if powered and src.emission_enabled:
		var c := src.emission.srgb_to_linear()
		mat.set_shader_parameter("glow",Vector3(c.r,c.g,c.b)*src.emission_energy_multiplier)

func _copy_mesh(body: RigidBody3D, original: MeshInstance3D, offset: Vector3) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = original.mesh
	piece.position = -offset
	piece.scale = original.scale
	for j in piece.mesh.get_surface_count():
		var mat: StandardMaterial3D = sources[original][j] if sources.has(original) else original.get_active_material(j)
		if mat:
			var key := [mat,mat.albedo_color,mat.metallic,mat.roughness,_frozen]
			if not detached.has(key):
				if _frozen:
					var bent := _make_skin(mat,_frozen)
					_paint(bent,mat,false)
					detached[key] = bent
				else:
					var loose: StandardMaterial3D = mat.duplicate()
					loose.emission_enabled = false
					loose.cull_mode = BaseMaterial3D.CULL_DISABLED
					detached[key] = loose
			piece.set_surface_override_material(j,detached[key])
	body.add_child(piece)

func _throw(panel: MeshInstance3D, wheel: bool) -> void:
	var box := panel.mesh.get_aabb()
	var center := box.get_center()*panel.scale
	var body := RigidBody3D.new()
	body.top_level = true
	body.collision_layer = 8
	body.collision_mask = 1
	body.mass = 19.0 if wheel else clampf(box.get_volume()*40.0,1.0,14.0)
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = .53 if wheel else .28
	body.physics_material_override.friction = .62
	body.continuous_cd = true
	var collision := CollisionShape3D.new()
	if wheel:
		var tire := CylinderShape3D.new()
		tire.radius = car.spec.radius
		tire.height = box.size.x
		collision.shape = tire
		collision.rotation.z = PI*.5
	else:
		# All non-wheel pieces have the shared body origin. Freeze the bent
		# surface once per batch and fit the loose box to the warped bounds.
		if not _frozen:
			_frozen = ImageTexture.create_from_image(_field)
		center += car.frame.sample(center)
		var bounds := AABB(center,Vector3.ZERO)
		for corner in 8:
			var p := box.get_endpoint(corner)
			bounds = bounds.expand(p+car.frame.sample(p))
		var hull := BoxShape3D.new()
		hull.size = (bounds.size*.87).max(Vector3.ONE*.06)
		collision.position = bounds.get_center()-center
		collision.shape = hull
	body.add_child(collision)
	_copy_mesh(body,panel,center)
	if car.custom.stripes:
		if panel==parts.get("Hood"): _copy_mesh(body,parts.Stripes,center)
		if panel==parts.get("Deck") and parts.has("StripesRear"): _copy_mesh(body,parts.StripesRear,center)
	add_child(body)
	var basis_world := panel.global_basis.orthonormalized()
	var pos := panel.global_position+basis_world*center
	var here := car.to_local(pos)
	var away := Vector3(here.x*2.4,0,here.z*.56).normalized()
	var hit: Array = _pending[-1]
	var normal: Vector3 = hit[1]
	var power: float = maxf(hit[2],.57 if car.wrecked else .14)
	# A wall redirects panels away from the contact, with a slight lateral bias.
	if away.dot(normal)<-.45:
		away = away.slide(normal) + normal*.34 + Vector3(signf(here.x+.01),0,0)*.66
	away = (car.global_basis*away).normalized()
	body.global_transform = Transform3D(basis_world,pos+Vector3.UP*.075)
	body.linear_velocity = car.linear_velocity.limit_length(30.0)*.73 + away*(_rng.randf_range(2.,5.)+3.*power) + Vector3.UP*(_rng.randf_range(1.7,3.6)+3.2*power)
	body.angular_velocity = Vector3(_rng.randf_range(-7.,7.),_rng.randf_range(-5.,5.),_rng.randf_range(-7.,7.))
	if wheel:
		body.angular_velocity += basis_world.x*-12.0
	debris.append(body)
	# At most one rigid body per lost part, released together on repair or rewind.
	get_tree().create_timer(12.0,false).timeout.connect(_expire.bind(weakref(body)))

func _expire(ref: WeakRef) -> void:
	var body = ref.get_ref()
	if is_instance_valid(body):
		debris.erase(body)
		body.queue_free()
