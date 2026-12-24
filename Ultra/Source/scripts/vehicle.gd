extends RigidBody3D

# Both vectors are local to the vehicle. The normal points into the body.
signal crashed(point: Vector3, normal: Vector3, severity: float, zone: int)
signal repaired

# Wheel order FL FR RL RR. Body origin is the shadow centre on the ground,
# -Z forward. Force application coordinates are global offsets from the origin.
const SURF = preload("res://data/cars/pavement.tres")
const PARTS = preload("res://data/cars/upgrades.tres")
const G := 9.81
const LEVELS := ["engine","tires","weight","brakes","suspension","aero"]
const TUNES := ["gearing","pressure","alignment","springs","damping","roll","downforce","bias"]
const CORNERS := ["FL","FR","RL","RR"]
enum Zone { FRONT, REAR, LEFT, RIGHT, ROOF }
var roster: Array[Resource] = []
var spec: Resource
var index := 5
var custom := {}
var assists := {"tc":true,"stability":true,"abs":true,"steering":true,"auto":true}
var world: Node
var enabled := true
var visuals := true
var wet := 0.0
var night := false
var speed := 0.0
var gear := 1
var rpm := 950.0
var redline := 7500.0
var slip := 0.0
var drift_angle := 0.0
var grounded := false
var surface := "asphalt"
var throttle := 0.0
var brake := 0.0
var handbrake := false
var steering := 0.0
var impact := 0.0
var bump := 0.0
var damage := 0.0
var wrecked: bool:
	get:
		return damage >= 1.0
var zones := PackedFloat32Array([0,0,0,0,0])
var lost_wheels := 0
var spin := PackedFloat32Array([0,0,0,0])
var offsets := PackedFloat32Array([0,0,0,0])
var wheel_slip := PackedFloat32Array([0,0,0,0])
var contacts := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var normals := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var patches := PackedInt32Array([0,0,0,0])
var _loads := PackedFloat32Array([0,0,0,0])
var _anchors := PackedVector3Array()
var _ray := PhysicsRayQueryParameters3D.new()
var frame := preload("res://scripts/body_frame.gd").new()
var axles := preload("res://scripts/axle_damage.gd").new()
var _prev_velocity := Vector3.ZERO
var _prev_omega := Vector3.ZERO
var _pending_span := Vector2.ZERO
var _pending_rid := RID()
var _applied_revision := -1
var _model: Node3D
var _input := 0.0
var _shift := 0.0
var _reverse_wait := 0.0
var _impact_lock := 0.0
var _last_zone := -1
# A contact manifold can arrive in two steps, first a single corner, then
# the whole panel. Keep a partial hit for at most one physics tick (8.3 ms).
var _pending_zone := -1
var _pending_normal := Vector3.ZERO
var _pending_point := Vector3.ZERO
var _pending_speed := 0.0
var _pending_impulse := 0.0
var _rebasing := false
var _power_scale: float
var _grip_scale: float
var _spring: float
var _bar: float
var _damper: float
var _aero: float
var _drag: float
var _drive_ratio: float
var _bias: float
var _brake_g: float
var _speed_cap: float

func _init() -> void:
	for i in 10:
		roster.append(load("res://data/cars/%d.tres" % i))
	continuous_cd = true
	max_contacts_reported = 128
	collision_layer = 2
	collision_mask = 1 | 4 | 2
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0
	angular_damp_mode = DAMP_MODE_REPLACE
	angular_damp = 0.18
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.34
	physics_material_override.bounce = 0.075
	_ray.collision_mask = 1

func select(i: int, options: Dictionary = {}) -> void:
	index = clampi(i,0,9)
	spec = roster[index]
	redline = spec.redline
	center_of_mass = spec.center
	frame.setup(self)
	_anchors.clear()
	for n in 4:
		_anchors.push_back(Vector3((spec.dimensions.x * 0.5 - 0.1) * (-1 if n%2==0 else 1), 0, spec.half_base * (-1 if n<2 else 1)))
	axles.setup(self)
	if _model != null:
		_model.free()
		_model = null
	custom = {"paint":spec.color.to_html(false),"finish":0,"rims":0,"rim_color":"d4dbe4","stripes":false,"decal":"f7fbff"}
	for key in LEVELS:
		custom[key] = 0
	for key in TUNES:
		custom[key] = 0.0
	_clear_motion()
	if visuals and ResourceLoader.exists(spec.model_path):
		_model = load("res://scripts/car_visuals.gd").new()
		add_child(_model)
		_model.attach(self)
	configure(options)
	repair()

func repair() -> void:
	frame.reset()
	center_of_mass = spec.center
	axles.update(self)
	damage = 0.0
	zones.fill(0)
	lost_wheels = 0
	if gear == 0:
		gear = 1
	rpm = maxf(950.0,rpm)
	rebase_motion()
	repaired.emit()

func rebase_motion() -> void:
	# Discard a stale contact manifold after teleportation or rewinding.
	_rebasing = true
	_last_zone = -1
	_pending_zone = -1
	_impact_lock = 0.0
	impact = 0.0
	bump = 0.0

func stats(i: int, options: Dictionary = {}) -> Dictionary:
	var s: Resource = roster[clampi(i,0,9)]
	var engine: float = PARTS.power[clampi(options.get("engine",0),0,2)]
	var curb: float = s.mass * PARTS.weight[clampi(options.get("weight",0),0,2)]
	var brake_force: float = s.brake_g * PARTS.brakes[clampi(options.get("brakes",0),0,2)]
	var lateral: float = PARTS.tires[clampi(options.get("tires",0),0,2)]
	var stiff: float = PARTS.suspension[clampi(options.get("suspension",0),0,2)]
	var aero_level := clampi(options.get("aero",0),0,2)
	var aero_scale: float = 1.0 + 0.48 * float(options.get("downforce",0))
	var drag: float = s.drag * PARTS.drag[aero_level] * (1.0 + 0.07 * (aero_scale-1.0))
	var final: float = s.final_drive * (1.0 + 0.16 * float(options.get("gearing",0)))
	lateral *= 1.0 - absf(options.get("pressure",0)) * 0.055 + 0.022 * float(options.get("alignment",0))
	var aero: float = s.downforce * PARTS.downforce[aero_level] * aero_scale
	var cap: float = minf(s.top_speed * pow(engine*s.drag/drag,0.33333),s.top_speed*s.final_drive/final/0.952)
	return {"mass":curb,"power":s.power*engine,"grip":s.grip[0]*lateral*(1.0 + aero*772.0/(curb*G)),
		"speed":cap,"brakes":brake_force,"spring":s.spring*stiff*(1.0+float(options.get("springs",0))*0.32),
		"coefficient":lateral, "drag":drag,"aero":aero,"final":final}

func configure(options: Dictionary) -> void:
	for key in options:
		if key in LEVELS:
			custom[key] = clampi(int(options[key]),0,2)
		elif key in TUNES:
			custom[key] = clampf(float(options[key]),-1,1)
		elif key in ["paint","rim_color","decal"]:
			custom[key] = Color.from_string(str(options[key]),Color(str(custom[key]))).to_html(false)
		elif key == "finish" or key == "rims":
			custom[key] = clampi(int(options[key]),0,2 if key=="finish" else 1)
		elif key == "stripes":
			custom[key] = bool(options[key])
	var tune := stats(index,custom)
	mass = tune.mass
	frame.set_weight(mass)
	_power_scale = tune.power/spec.power
	_grip_scale = tune.coefficient
	_spring = tune.spring
	_bar = spec.bar*PARTS.suspension[custom.suspension]*(1.0+custom.roll*0.45)
	_damper = spec.damping*sqrt(_spring/spec.spring)*(1.0+custom.damping*0.33)
	_drag = tune.drag
	_aero = tune.aero
	_drive_ratio = tune.final
	_bias = spec.bias + custom.bias * 0.115
	_brake_g = tune.brakes
	_speed_cap = tune.speed/3.6
	if _model:
		_model.paint()

func reset_at(t: Transform3D) -> void:
	global_transform = Transform3D(t.basis.orthonormalized(),t.origin + t.basis.y * 0.105)
	force_update_transform()
	PhysicsServer3D.body_set_state(get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,global_transform)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false
	_clear_motion()
	if _model:
		_model.reset_fx()

func _clear_motion() -> void:
	gear = 0 if wrecked else 1
	rpm = 0 if wrecked else 950
	throttle = 0
	steering = 0
	brake = 0
	_input = 0
	_shift = 0
	_reverse_wait = 0
	drift_angle = 0
	speed = 0
	slip = 0
	handbrake = false
	grounded = false
	rebase_motion()
	offsets.fill(0)
	spin.fill(0)
	wheel_slip.fill(0)
	normals.fill(Vector3.ZERO)

func _shift_gear(next: int) -> void:
	next = clampi(next,-1,spec.ratios.size()-1)
	if gear != next:
		gear = next
		_shift = 0.14
		_reverse_wait = 0.0

func _drive(dt: float, v: float, side: float) -> float:
	if wrecked:
		return 0.0
	var accel := Input.get_action_strength("accelerate") if enabled else 0.0
	var stop := Input.get_action_strength("brake") if enabled else 0.0
	handbrake = enabled and Input.is_action_pressed("handbrake")
	_shift = maxf(0,_shift-dt)
	if assists.auto:
		# Reverse is deliberate. Applying the brake from speed first brings
		# the car completely to rest, even on a slight slope.
		if gear > 0 and stop > 0.1 and accel < 0.1 and v < 0.9:
			_reverse_wait += dt
			if _reverse_wait >= 0.22:
				_shift_gear(-1)
		elif gear < 0 and accel > 0.1 and v > -0.8:
			_shift_gear(1)
		else:
			_reverse_wait = 0.0
		if _shift <= 0 and gear > 0:
			if rpm > redline * 0.935 and gear < spec.ratios.size()-1:
				_shift_gear(gear+1)
			elif gear > 1 and rpm < redline * (0.52 if accel>0.3 else 0.33):
				_shift_gear(gear-1)
	elif enabled and _shift <= 0.0:
		if Input.is_action_just_pressed("shift_up"):
			_shift_gear(1 if gear < 0 else gear+1)
		elif Input.is_action_just_pressed("shift_down") and (gear > 1 or v < 1.0):
			_shift_gear(gear-1 if gear>1 else -1)
	if assists.auto and gear < 0:
		var temp := accel
		accel = stop
		stop = temp
	if accel > 0.0 and v * signf(gear) < -0.9:
		stop = accel
		accel = 0.0
	throttle = move_toward(throttle,accel,dt*(6.0 if accel>throttle else 12.0))
	brake = move_toward(brake,stop,dt*12.0)
	var desired := Input.get_axis("left","right") if enabled else 0.0
	var centering := absf(desired)<absf(_input) or signf(_input)!=signf(desired)
	var response := lerpf(5.0,2.4,smoothstep(8.0,48.0,absf(v)))
	_input = move_toward(_input,desired,dt*response*(1.6 if centering else 1.0))
	var lock := deg_to_rad(spec.steer_lock)/(1.0+pow(absf(v)/11.5,1.67)) + 0.015
	steering = _input * lock
	if assists.steering and v > 3.0 and not handbrake:
		steering += clampf(atan2(side,v) * 0.43,-0.22,0.22)
	var ratio: float = spec.ratios[maxi(0,gear)] * _drive_ratio
	var wheel_rpm: float = absf(v) / spec.radius * ratio * 30.0/PI
	var target_rpm := maxf(wheel_rpm,900.0 + 0.22 * redline * throttle)
	if not grounded:
		target_rpm = lerpf(950.0,redline,throttle)
	elif not assists.tc:
		target_rpm += redline * 0.18 * slip * throttle
	rpm = lerpf(rpm,minf(target_rpm,redline),1.0-exp(-dt*17.0))
	var phase := clampf(rpm/redline*8.0,0,7.999)
	var torque := lerpf(spec.torque[int(phase)],spec.torque[int(phase)+1],fmod(phase,1.0))
	var power: float = throttle * torque * ratio * _power_scale * (1.0-0.22*damage) * 0.93 / spec.radius
	power *= 1.0 - smoothstep(0.994,1.005,wheel_rpm/redline)
	power *= 1.0 - smoothstep(0.997,1.016,absf(v)/(15.0 if gear<0 else _speed_cap))
	return signf(gear) * power * (0.10 if _shift>0.035 else 1.0)

func _physics_process(_dt: float) -> void:
	if spec and _applied_revision!=frame.revision:
		_update_hulls()

func _update_hulls() -> void:
	frame.flush()
	_applied_revision = frame.revision
	var delta:=Vector3.ZERO
	var weights:=0.
	# Same nodal mass distribution as the native solver, relative to the
	# tuned neutral centre. Do not shift the rigid transform on impact.
	if frame.peak>.003:
		for i in frame.pos.size():
			var weight:float=[1.44,1.08,.66][i/5%3]
			if i/15>=4 and i/15<=8:weight*=1.14
			delta+=(frame.pos[i]-frame.rest[i])*weight
			weights+=weight
		delta/=weights
	if damage==0. and frame.yielded==0 and absf(delta.x)<.00001:delta.x=0.
	var new_center:Vector3=spec.center+delta
	if center_of_mass.distance_squared_to(new_center)>.000001 or frame.peak==0:
		center_of_mass=new_center

func restore_frame(saved: PackedFloat32Array, visual: Dictionary) -> void:
	frame.restore(saved)
	axles.update(self)
	_update_hulls()
	_model.damage_model.restore(visual)
	_model.damage_model.sync_frame()
	_model.refresh()

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not spec or freeze:
		return
	var dt := state.step
	var t := state.transform
	var basis := t.basis
	var velocity := state.linear_velocity
	var omega := state.angular_velocity
	var forward := -basis.z
	var up := basis.y
	var v := forward.dot(velocity)
	var side := basis.x.dot(velocity)
	var planar := Vector2(v,side).length()
	speed = planar*3.6
	drift_angle = rad_to_deg(atan2(absf(side),maxf(0.5,absf(v))))
	impact = maxf(0.0,impact-dt*3.5)
	_impact_lock = maxf(0.0,_impact_lock-dt)
	var accel:=Vector3.ZERO
	var alpha:=Vector3.ZERO
	if not _rebasing:
		if state.get_contact_count()>0 or _pending_zone>=0:
			_resolve_impact(state,t)
		else:
			accel=basis.transposed()*((velocity-_prev_velocity)/dt)
			alpha=basis.transposed()*((omega-_prev_omega)/dt)
	_prev_velocity=velocity
	_prev_omega=omega
	frame.advance(dt,accel,alpha)
	axles.update(self)
	_rebasing = false
	if wrecked:
		_stall()
	bump = maxf(bump-4.0*dt,0.0)
	var motor := _drive(dt,v,side)
	var contacts_n := _suspend(state,t,velocity,omega)
	grounded = contacts_n >= 2
	slip = maxf(0,slip-dt*3.5)
	var air_load := _aero*v*v
	state.apply_central_force(-velocity*velocity.length()*_drag)
	if contacts_n>0:
		state.apply_central_force(-up*air_load)
		for i in 4:
			if _loads[i]>0:
				_tire(state,i,motor,dt,velocity,omega,planar)
			elif not (lost_wheels & (1 << i)):
				spin[i] -= v*dt/spec.radius
				wheel_slip[i] = 0
	if grounded and not wrecked:
		# Active yaw control backs off during an intentional handbrake slide.
		var yaw := omega.dot(up)
		var max_yaw: float = spec.grip[patches[0]] * _grip_scale * G * (1+air_load/(mass*G)) / maxf(6.0,absf(v))
		var request := clampf(-tan(steering)*v/(2.0*spec.half_base),-max_yaw,max_yaw)
		var correction := 0.0
		if assists.stability and not handbrake:
			correction = clampf((request-yaw)*3.35 - atan2(side,maxf(3.0,absf(v)))*4.9*signf(v),-5.1,5.1)
		state.apply_torque(up*mass*(correction-yaw*0.4))
		if planar < 1.6 and throttle < 0.035 and (brake>0.05 or handbrake or planar<0.4):
			var tangent := velocity - up*velocity.dot(up)
			state.apply_central_force(-mass*(tangent*15.0 + state.total_gravity.slide(up)))
	elif not wrecked:
		var upright := up.cross(Vector3.UP)
		state.apply_torque((upright*3.8 - omega*1.65)*mass)
	if omega.length_squared()>50:
		state.angular_velocity = omega.limit_length(7.0)

func _stall() -> void:
	gear = 0
	rpm = 0
	throttle = 0
	brake = 0
	handbrake = false
	steering = 0
	_input = 0
	_shift = 0
	_reverse_wait = 0

func _zone_for(n: Vector3) -> int:
	if n.y < -0.65:
		return Zone.ROOF
	if absf(n.x) > absf(n.z):
		return Zone.LEFT if n.x > 0 else Zone.RIGHT
	return Zone.FRONT if n.z > 0 else Zone.REAR

func _resolve_impact(state: PhysicsDirectBodyState3D, t: Transform3D) -> void:
	# Jolt stores pre-solve velocities at the contact points. Only velocity
	# into the surface counts, including that of a moving car hitting us.
	var strongest := -1
	var closing := 1.65
	var inv := t.inverse()
	if _pending_zone >= 0:
		for i in state.get_contact_count():
			var local_n := inv.basis * state.get_contact_local_normal(i)
			if state.get_contact_collider(i)!=_pending_rid or local_n.dot(_pending_normal) < 0.95:
				continue
			var added := state.get_contact_impulse(i).dot(state.get_contact_local_normal(i))
			if added > 0.0:
				_pending_impulse += added
				var contact:=inv*state.get_contact_local_position(i)
				var averaged:=_pending_point.lerp(contact,added/_pending_impulse)
				if _pending_span.x>.2:
					if _pending_zone<2:averaged.x=_pending_point.x
					else:averaged.z=_pending_point.z
				_pending_point=averaged
		_finish_hit(_pending_point,_pending_normal,_pending_speed,_pending_impulse,_pending_zone,_pending_span)
		_pending_zone = -1
		if wrecked:
			return
	var zone := -1
	for i in state.get_contact_count():
		var n := state.get_contact_local_normal(i)
		var local_n := inv.basis * n
		if local_n.y > 0.65:
			continue # Suspension and underbody landings have their own bump FX.
		var approach := (state.get_contact_collider_velocity_at_position(i) - state.get_contact_local_velocity_at_position(i)).dot(n)
		if approach <= closing:
			continue
		var face := _zone_for(local_n)
		if _impact_lock > 0.0 and face == _last_zone:
			continue
		strongest = i
		closing = approach
		zone = face
	if strongest < 0:
		return
	# Accumulate each point in a shared compound contact manifold only once.
	var normal := state.get_contact_local_normal(strongest)
	var other := state.get_contact_collider(strongest)
	var point := Vector3.ZERO
	var count := 0
	var lo:=Vector3.INF
	var hi:=-Vector3.INF
	var impulse := 0.0
	for i in state.get_contact_count():
		if state.get_contact_collider(i) == other and state.get_contact_local_normal(i).dot(normal) > 0.95:
			var contact:=inv * state.get_contact_local_position(i)
			point += contact
			lo=lo.min(contact)
			hi=hi.max(contact)
			impulse += maxf(0.0,state.get_contact_impulse(i).dot(normal))
			count += 1
	if impulse <= 0.0:
		return
	point /= count
	# CCD may report just the first convex piece that touches. Intersect
	# the real obstacle across the current skin to distinguish a pole from
	# a building. A previously crushed corner is only loaded if it reaches.
	if closing>3. and zone!=Zone.ROOF:
		var probe:=PhysicsRayQueryParameters3D.new()
		probe.exclude=[get_rid()]
		probe.collision_mask=collision_mask
		var space:=state.get_space_state()
		for j in (5 if zone<2 else 13):
			var anchor:=j+(0 if zone==0 else 180) if zone<2 else j*15+(0 if zone==2 else 4)
			for h in [0,5,10]:
				var local:=frame.pos[anchor+h]
				var at:=t*local
				probe.from=at+normal*.29
				probe.to=at-normal*.098
				var found:=space.intersect_ray(probe)
				if not found.is_empty() and found.rid==other and found.normal.dot(normal)>.78:
					lo=lo.min(local)
					hi=hi.max(local)
	var extent:=(hi-lo)*.5
	var span:=Vector2(extent.x if zone<2 else extent.z,extent.x if zone==Zone.ROOF else extent.y)
	# Convex pieces share edges. A flat barrier can produce several contacts
	# at a seam, so count the footprint once instead of weighting duplicates.
	if zone<2:point.x=(lo.x+hi.x)*.5
	else:point.z=(lo.z+hi.z)*.5
	if zone!=Zone.ROOF:point.y=(lo.y+hi.y)*.5
	var axis := inv.basis * normal
	if impulse < mass*closing*0.92 and closing > 3.0:
		_pending_rid=other
		_pending_span=span
		_pending_point = point
		_pending_normal = axis
		_pending_zone = zone
		_pending_speed = closing
		_pending_impulse = impulse
	else:
		_finish_hit(point,axis,closing,impulse,zone,span)

func _finish_hit(point: Vector3, normal: Vector3, closing: float, impulse: float, zone: int, span: Vector2) -> void:
	var speed_in := sqrt(closing * minf(closing,impulse / mass))
	impact = maxf(impact,clampf((speed_in-1.65)/11.5,0.0,1.0))
	if speed_in <= 3.0:
		return
	var severity := pow(clampf((speed_in-3.0)/39.0,0.0,1.0),1.24)
	apply_hit(point,normal,severity,zone,speed_in,span)

func apply_hit(point: Vector3, normal: Vector3, severity: float, zone: int, closing:=0., span:=Vector2(.18,.16)) -> void:
	if not spec or severity <= 0.0 or zone < 0 or zone >= zones.size():
		return
	if not is_finite(severity) or not point.is_finite() or not normal.is_finite():
		return
	severity = minf(1.0,severity)
	var half: Vector3 = spec.dimensions * 0.5
	point = point.clamp(Vector3(-half.x,0,-half.z),Vector3(half.x,2*half.y,half.z))
	_impact_lock = 0.12
	_last_zone = zone
	var speed_in:=closing if closing>0 else 3.+39.*pow(severity,1./1.24)
	frame.strike(point,normal,speed_in,zone,span)
	# The structure still deforms if the inert wreck rolls into another
	# obstacle. Only the gameplay destruction event is latched.
	if wrecked:return
	damage = minf(1.0,damage+severity)
	if is_equal_approx(damage,1.0):
		damage = 1.0
	zones[zone] = minf(1.0,zones[zone]+severity*1.55)
	if zone != Zone.ROOF and (severity >= 0.52 or (zones[zone] >= 0.92 and severity >= 0.15)):
		_lose_nearest_wheel(point)
	if wrecked:
		_stall()
		if lost_wheels == 0:
			_lose_nearest_wheel(point)
		if (lost_wheels & (lost_wheels-1)) == 0:
			_lose_nearest_wheel(point)
	crashed.emit(point,normal,severity,zone)

func _lose_nearest_wheel(point: Vector3) -> void:
	var nearest := -1
	var best := INF
	for i in 4:
		if lost_wheels & (1 << i):
			continue
		var distance := point.distance_squared_to(_anchors[i])
		if distance < best:
			nearest = i
			best = distance
	if nearest >= 0:
		lost_wheels |= 1 << nearest

func _suspend(state: PhysicsDirectBodyState3D, t: Transform3D, velocity: Vector3, omega: Vector3) -> int:
	var up := t.basis.y
	var count := 0
	var first := -1
	var com: Vector3 = t.basis * center_of_mass
	var rest := mass*G*0.25
	for i in 4:
		_loads[i] = 0.0
		normals[i] = Vector3.ZERO
		var stroke_limit: float = axles.travel[i]
		offsets[i] = -stroke_limit
		if lost_wheels & (1 << i):
			wheel_slip[i] = 0.0
			continue
		# The spring seat, the wheel centre and the tyre force all move with
		# this corner of the lattice, including changes in wheelbase and track.
		var foot: Vector3 = t*(_anchors[i]+axles.shift[i])
		_ray.from = foot + up * (spec.radius + 0.32)
		_ray.to = foot - up * stroke_limit
		var hit := state.get_space_state().intersect_ray(_ray)
		if hit.is_empty() or hit.normal.dot(up)<0.28:
			continue
		count += 1
		contacts[i] = hit.position
		normals[i] = hit.normal
		var patch := SURF.names.find(world.surface(hit.position)) if world else 0
		patches[i] = maxi(0,patch)
		if first==-1:
			first = i
			surface = SURF.names[patches[i]]
		var stroke := clampf((contacts[i]-foot).dot(up),-stroke_limit,stroke_limit)
		offsets[i] = stroke
		var travel_speed := (velocity+omega.cross(contacts[i]-t.origin-com)).dot(normals[i])
		var spring_load: float = rest*(1.0 + spec.center.z/_anchors[i].z)
		var condition: float = axles.health[i]
		var spring_force := (spring_load+stroke*_spring)*(.48+.52*condition)
		var damping := travel_speed*_damper*(.23+.77*condition)
		_loads[i] = spring_force-damping
		bump = maxf(bump,clampf((-travel_speed-0.85)/6.5,0.0,1.0))
	for i in 4:
		if normals[i]==Vector3.ZERO:
			continue
		var roll := 0.0 if lost_wheels & (1 << (i^1)) else (offsets[i]-offsets[i^1])*_bar
		roll *= .2 + .8*minf(axles.health[i],axles.health[i^1])
		_loads[i] = clampf(_loads[i]+roll,0.0,rest*9.0)
		state.apply_force(normals[i]*_loads[i],contacts[i]-t.origin)
	return count

func _tire(state: PhysicsDirectBodyState3D, i: int, motor: float, dt: float, velocity: Vector3, omega: Vector3, planar: float) -> void:
	var basis := state.transform.basis
	var offset := contacts[i]-state.transform.origin
	var normal := normals[i]
	var surface_id := patches[i]
	var front := i<2
	var condition: float = axles.health[i]
	var rub: float = axles.rub[i]
	var direction := (-basis.z).rotated(basis.y,axles.yaw(i,steering))
	direction = direction.slide(normal).normalized()
	var right := direction.cross(normal)
	var patch_velocity := velocity + omega.cross(offset - basis*center_of_mass)
	var longitudinal := patch_velocity.dot(direction)
	var lateral := patch_velocity.dot(right)
	var angle := atan2(lateral,maxf(4.0,absf(longitudinal)))
	# Camber thrust falls away at rest so a bent upright cannot drive the car.
	angle += sin(axles.camber[i])*.075*smoothstep(.25,4.,absf(longitudinal))
	var mu: float = spec.grip[surface_id] * _grip_scale * lerpf(1.0,SURF.wet_grip[surface_id],wet)
	mu *= (.63+.37*condition)*(1.-absf(axles.camber[i])*.84)
	if surface_id>=2:
		mu *= 1.0 - custom.pressure*0.075
	var limit := mu * _loads[i]
	var share: float = spec.front_split if front else 1.0-spec.front_split
	var pair_load := _loads[i] + _loads[i^1]
	var split := lerpf(0.5,_loads[i]/maxf(1.0,pair_load),spec.lsd)
	var demand := motor*share*split
	var excess := maxf(0.0,absf(demand)/maxf(limit,mass*1.1)-1.0)
	var spinout := clampf(excess*(0.11 if assists.tc else 1.25),0.0,1.0)
	var stop := brake*mass*G*_brake_g*0.5*(_bias if front else 1.0-_bias)
	var jammed := rub>.94
	var locked: bool = jammed or (handbrake and not front) or (not assists.abs and stop>limit*1.02)
	if jammed or (handbrake and not front):
		stop = limit*1.5
		demand = 0.0
	if locked:
		limit *= 0.80
	elif assists.tc:
		demand = clampf(demand,-limit*0.945,limit*0.945)
	var resistance: float = SURF.resistance[surface_id] * _loads[i] * (1.0-custom.pressure*0.12)
	resistance += _loads[i]*(.053*(1.-condition)+.54*rub)
	resistance += mass * maxf(0.0,1.0-throttle)*0.115
	var max_stop := absf(longitudinal)*mass*0.19/dt
	var force := demand - signf(longitudinal) * minf(stop+resistance,max_stop)
	var slide := smoothstep(0.14,0.74,absf(angle))
	var side_scale := lerpf(1.0,SURF.rear_sliding[surface_id],slide)
	if not front:
		side_scale *= float(spec.tail) * (1.0 + 0.02*custom.alignment)
	if locked:
		side_scale *= 0.19
	elif not assists.tc:
		side_scale *= 1.0-spinout*0.55
	var lateral_force := -limit*tanh(angle*SURF.lateral_stiffness[surface_id])*side_scale
	# Friction circle lets a corner or slide consume some drive/braking grip.
	var longitudinal_force := clampf(force,-limit,limit)*(1.0-0.22*spinout)
	var pair := Vector2(longitudinal_force,lateral_force).limit_length(limit)
	state.apply_force(direction*pair.x+right*pair.y,offset)
	var wheel_speed := longitudinal + signf(demand)*spinout*10.0
	if locked:
		wheel_speed = 0.0
	spin[i] = fmod(spin[i]-wheel_speed*dt/spec.radius,TAU)
	wheel_slip[i] = maxf(spinout, maxf(slide,1.0 if locked else 0.0)*smoothstep(1.4,7.5,planar))
	slip = maxf(slip,wheel_slip[i])
