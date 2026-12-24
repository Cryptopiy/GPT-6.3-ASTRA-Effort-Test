extends RefCounted

# Pooled vehicles keep their original mesh, wheel pivots and individual lamps.
# The near simulation follows the lane via a velocity servo. A hit releases
# that servo, leaving all six axes free for Jolt to resolve the collision.
const SIZES := [
	Vector3(1.77,1.55,3.85), Vector3(2,2.19,5.04), Vector3(2.44,3.2,7.33),
	Vector3(2.35,2.89,8.26), Vector3(2.29,2.58,3.57), Vector3(2.08,1.96,5.27)]
const MASS := [980,2080,4630,5400,2830,2100]
const LIMIT := [36,27,23,22,10,32]
const Finish := preload("res://scripts/traffic_finish.gd")
const VISIBILITY := 375.0

var body := RigidBody3D.new()
var wheels: Array[Node3D] = []
var contact: MeshInstance3D
var head: StandardMaterial3D
var rear: StandardMaterial3D
var kind := 0
var slot := 0
var active := false
var broken := false
var crash_age := 0.0
var road := 0
var d := 0.0
var sign_dir := 1
var target := Transform3D.IDENTITY
var speed := 0.0
var cruise := 0.0
var desired := 0.0
var spin := 0.0
var beep_cd := 0.0
var brake := false
var passing := -1
var offset := 0.0
var approach: Dictionary = {}
var crossing: Dictionary = {}
var yielding := false
var idle_time := 0.0
var _last_flags := -1

func create(parent: Node3D, index: int, type: int, model: PackedScene) -> void:
	slot = index
	kind = type
	body.name = "Driver_%02d" % slot
	body.mass = MASS[type]
	body.freeze = true
	body.continuous_cd = true
	body.collision_layer = 0
	body.collision_mask = 0
	body.max_contacts_reported = 4
	body.contact_monitor = true
	body.can_sleep = false
	body.visible = false
	body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var dims: Vector3 = SIZES[kind]
	box.size = dims - Vector3(.06,.34,.06)
	shape.shape = box
	shape.position.y = dims.y*.5+.13
	body.add_child(shape)
	var art: Node3D = model.instantiate()
	body.add_child(art)
	for mesh: MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end = VISIBILITY
		Finish.dress(mesh,kind,index,false)
		if "Wheel_" in mesh.name:
			wheels.append(mesh)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		for k in mesh.mesh.get_surface_count():
			var mat: StandardMaterial3D = mesh.get_active_material(k)
			var label := mat.resource_name
			if label.begins_with("Fleet_Head") or label.begins_with("Fleet_Taillight"):
				mat = mat.duplicate()
				mesh.set_surface_override_material(k, mat)
				mat.emission_enabled = true
				if label.begins_with("Fleet_Head"):
					head = mat
					head.emission = Color("ffe9bd")
				else:
					rear = mat
					rear.emission = Color("ff1004")
	contact = Finish.contact(art,dims)
	parent.add_child(body)

func spawn(r: int, at: float, way: int, pace: float, tr: Transform3D) -> void:
	road = r
	d = at
	sign_dir = way
	desired = pace
	speed = pace*.85
	target = tr
	body.global_transform = tr
	body.reset_physics_interpolation()
	body.visible = true
	contact.visible = true
	active = true
	broken = false
	crash_age = 0.0
	brake = false
	beep_cd = 0
	passing = -1
	offset = 0
	_last_flags = -1
	yielding = false
	approach.clear()
	crossing.clear()
	idle_time = 0.0

func retire() -> void:
	active = false
	body.visible = false
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.gravity_scale = 0

func collision() -> void:
	contact.visible = false
	broken = true
	brake = true
	body.gravity_scale = 1.0
	body.linear_damp = .09
	body.angular_damp = .5
	body.collision_mask = 7
	speed = 0

func advance(delta: float, distance: float, night: bool) -> void:
	beep_cd = maxf(0,beep_cd-delta)
	idle_time = idle_time+delta if speed<.4 else 0.0
	var flash := beep_cd > 4.48 and (beep_cd>4.83 or beep_cd<4.66)
	var flags := int(night) + 2*int(brake) + 4*int(flash)
	if flags!=_last_flags:
		_last_flags = flags
		if head:
			head.emission_energy_multiplier = 6.0 if flash else (2.9 if night else 0.0)
		if rear:
			rear.emission_energy_multiplier = 2.9 if brake else (.8 if night else 0.0)
	if broken:
		crash_age += delta
		return
	if distance < 82 and body.freeze:
		body.freeze = false
		body.collision_layer = 4
		body.collision_mask = 6
		body.linear_damp = 0
		body.angular_damp = 0
		body.gravity_scale = 0
		body.linear_velocity = -target.basis.z * speed
	elif distance > 103 and not body.freeze:
		body.freeze = true
		body.collision_mask = 0
		body.collision_layer = 0
	if body.freeze:
		body.global_transform = target
	else:
		# Correct angular and cross-track error without teleporting the collider.
		var diff := target.basis.get_rotation_quaternion() * body.global_basis.get_rotation_quaternion().inverse()
		if diff.w < 0:
			diff = -diff
		body.angular_velocity = (Vector3(diff.x,diff.y,diff.z)*44.0).limit_length(3.8)
		body.linear_velocity = -target.basis.z*speed + ((target.origin - body.global_position)*13).limit_length(7)
		spin -= speed*delta
		for wheel in wheels:
			wheel.rotation.x = fmod(spin / maxf(.2,wheel.position.y),TAU)
			if "Wheel_0" in wheel.name:
				wheel.rotation.y = clampf(body.angular_velocity.y*.24,-.4,.4)
