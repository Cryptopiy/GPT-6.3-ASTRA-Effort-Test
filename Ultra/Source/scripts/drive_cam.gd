extends Camera3D

# Direction filtering is independent from translation lag. At 100 m/s even a
# few frames of transform interpolation would leave the car too far ahead.
var vehicle: RigidBody3D
var mode := 0
var enabled := true
var _heading := Vector3.FORWARD
var _yaw := 0.0
var _pitch := 0.0
var _mouse := Vector2.ZERO
var _clock := 0.0
var _arm := 20.0
var _previous := -1
var _wreck_view := 0.0
var _blend := 0.0
var _start := Transform3D.IDENTITY
var _start_fov := 58.0
var _ray := PhysicsRayQueryParameters3D.new()

func _ready() -> void:
	near = 0.037
	far = 3400
	fov = 58
	_ray.collision_mask = 1

func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_mouse.x -= event.relative.x*0.005
		_mouse.y = clampf(_mouse.y - event.relative.y*0.004,-0.67,0.47)

func snap() -> void:
	if not vehicle or not vehicle.spec:
		return
	_heading = -vehicle.global_basis.z
	_previous = mode
	_yaw = 0
	_pitch = 0
	_mouse = Vector2.ZERO
	_blend = 0
	_arm = 20
	_update(0.0,true)

func _process(dt: float) -> void:
	if not enabled or not vehicle or not vehicle.spec:
		return
	if not vehicle.wrecked and Input.is_action_just_pressed("cam_next"):
		mode = (mode+1)%4
	_update(minf(dt,0.2),false)

func _update(dt: float, jump: bool) -> void:
	var t := vehicle.global_transform
	var basis := t.basis.orthonormalized()
	var s: Resource = vehicle.spec
	var size: Vector3 = s.dimensions
	var speed := smoothstep(15.0,310.0,vehicle.speed)
	var braking: float = vehicle.brake
	var current_mode := 4 if vehicle.wrecked else mode
	var wreck_goal := 1.0 if vehicle.wrecked else 0.0
	_wreck_view = wreck_goal if jump else move_toward(_wreck_view,wreck_goal,dt*(1.56 if vehicle.wrecked else 5.0))
	if current_mode != _previous:
		_previous = current_mode
		_start = t.affine_inverse()*global_transform
		_start_fov = fov
		_blend = 1.0
		_mouse = Vector2.ZERO
		_yaw = 0.0
	var back := Input.is_action_pressed("look_back")
	var look := Input.get_axis("look_right","look_left")
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_mouse = _mouse.lerp(Vector2.ZERO,1.0-exp(-dt*7.0))
	var yaw_target := (PI if back else look*1.42+_mouse.x)
	if vehicle.wrecked and not back:
		var side_sign := -1.0 if vehicle.zones[2]>vehicle.zones[3] else 1.0
		yaw_target += side_sign*(1.17 if vehicle.zones[0]>=vehicle.zones[1] else 1.48)*_wreck_view
	if current_mode==2 and not back:
		yaw_target = clampf(yaw_target,-1.46,1.46)
	_yaw = yaw_target if jump else lerp_angle(_yaw,yaw_target,1.0-exp(-dt*16.0))
	_pitch = lerpf(_pitch,_mouse.y,1.0-exp(-dt*12.0))
	_clock += dt
	var aim := -basis.z
	var motion := vehicle.linear_velocity.normalized()
	if vehicle.speed>2. and motion.dot(aim)>0.36:
		aim = aim.slerp(motion,0.28 + speed*0.13)
	aim.y = clampf(aim.y,-0.43,0.43)
	aim = aim.normalized()
	var follow := 1.0 if jump else 1.0-exp(-dt*lerpf(8.0,12.0,speed))
	_heading = _heading.slerp(aim,follow).normalized()
	var view := Transform3D.IDENTITY
	var lens := 55.0
	if current_mode==0 or back or vehicle.wrecked:
		var dir := _heading.rotated(Vector3.UP,_yaw)
		var side := dir.cross(Vector3.UP).normalized()
		dir = dir.rotated(side,_pitch)
		var coastal := smoothstep(1280.,1510.,t.origin.x)*smoothstep(730.,1050.,-t.origin.z)
		var mount := t.origin + Vector3.UP*clampf(size.y*0.71,0.8,1.37)
		var offset := -dir*(size.z*0.5+7.61 + maxf(0,size.y-1.25)*1.04 + speed*0.51 - braking*0.12) + Vector3.UP*(1.65+0.19*speed+1.65*coastal)
		mount.y -= .32*_wreck_view
		offset = offset.lerp(-dir*(size.z*.5+3.6)+Vector3.UP*1.85,_wreck_view)
		_ray.from = mount
		_ray.to = mount+offset
		var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
		var distance := offset.length() if hit.is_empty() else maxf(0.28,mount.distance_to(hit.position)-0.24)
		_arm = minf(distance,_arm+dt*10.0)
		var eye := mount + offset.normalized()*_arm
		var target := mount + dir*(lerpf(7.6,3.8,coastal)*(1.-_wreck_view)+.05*_wreck_view) - Vector3.UP*.19*(1.0-_wreck_view)
		view = Transform3D(Basis.looking_at(target-eye),eye)
		lens = lerpf(43.0+13.0*speed,42.,_wreck_view)
	else:
		var tilt := -0.038
		var point := Vector3.ZERO
		match mode:
			1:
				point = Vector3(0,maxf(s.cockpit.y-0.025,size.y*0.85),-size.z*0.258)
				lens = 65.0+speed*8.0
				tilt = -0.065
			2:
				point = s.cockpit
				lens = 74.0+speed*3.0
				tilt = -0.08
			3:
				point = Vector3(0,0.47,-size.z*0.5-0.135)
				lens = 70.0+speed*9.0
				tilt = 0.0
		view = Transform3D(basis*Basis(Vector3.UP,_yaw)*Basis(Vector3.RIGHT,tilt+_pitch),t*point)
	if _blend>0.0:
		_blend = maxf(0.0,_blend-dt*3.7)
		var k := smoothstep(0.0,1.0,_blend)
		view = view.interpolate_with(t*_start,k)
		lens = lerpf(lens,_start_fov,k)
	var tremor: float = speed*0.006+vehicle.bump*0.021+vehicle.impact*0.097
	view.origin += view.basis * Vector3(cos(_clock*48.0)*0.66,sin(_clock*53.3),sin(_clock*36.9)*0.42)*tremor
	global_transform = view
	fov = lens
