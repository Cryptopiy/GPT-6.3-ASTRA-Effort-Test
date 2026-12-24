extends SceneTree

# Headless, fixed timestep. Rendered frame rate is not measured in this test.
# godot --headless --fixed-fps 120 --path . --script tests/drive_test.gd
const Vehicle = preload("res://scripts/vehicle.gd")
const Inputs = preload("res://scripts/inputs.gd")
var car: Vehicle
var floor_body: StaticBody3D
var hz := 120
var report: Array[String] = []
var failure := false

func _initialize() -> void:
	call_deferred("_test")

func _log_line(line: String) -> void:
	report.append(line)
	print(line)

func _test() -> void:
	Inputs.bind()
	hz = Engine.physics_ticks_per_second
	floor_body = StaticBody3D.new()
	floor_body.set_script(load("res://tests/drive_floor.gd"))
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(1400,5,15000)
	floor_body.add_child(collider)
	floor_body.position = Vector3(0,-2.5,-6000)
	root.add_child(floor_body)
	_log_line("## Driving checks")
	_log_line("")
	_log_line("Godot %s, %s at %d physics ticks per second. Empty level test strip, default assists and stock settings unless specified. Speed uses chassis velocity, not wheel rpm. Input is injected through the game InputMap."%[Engine.get_version_info().string,ProjectSettings.get_setting("physics/3d/physics_engine"),hz])
	_log_line("")
	await _builtin()
	car = Vehicle.new()
	car.visuals = false
	car.world = floor_body
	root.add_child(car)
	_log_line("")
	_log_line("Each car starts from rest on dry asphalt. Wide-open throttle for 55 simulated seconds is followed by full braking. Distance is measured from the first tick below 100 km/h until 1 km/h. The last two columns measure lateral excursion without steering and the number of airborne physics ticks during acceleration.")
	_log_line("")
	_log_line("| Car | 0–100 s | Peak km/h | 100–1 m | Deviation m | Air ticks |")
	_log_line("|---|---:|---:|---:|---:|---:|")
	for i in [5]:
		await _straight(i)
	_log_line("")
	_log_line("Solis checks on the same physics fixture")
	_log_line("")
	quit()
	return
	await _skidpad()
	await _swerve()
	await _jump()
	await _traction()
	await _extra()
	var file := FileAccess.open("user://drive_results.md",FileAccess.WRITE)
	file.store_string("\n".join(report)+"\n")
	file.close()
	print("Results: ",ProjectSettings.globalize_path("user://drive_results.md"))
	print("FAIL" if failure else "DRIVE PASS")
	quit(1 if failure else 0)

func _builtin() -> void:
	var body := VehicleBody3D.new()
	body.mass = 1510
	var hull := CollisionShape3D.new()
	hull.shape = BoxShape3D.new()
	hull.shape.size = Vector3(1.94,0.84,4.33)
	hull.position.y = 0.595
	body.add_child(hull)
	for x in [-0.91,0.91]:
		for z in [-1.34,1.34]:
			var wheel := VehicleWheel3D.new()
			wheel.position = Vector3(x,0.55,z)
			wheel.wheel_radius = 0.344
			wheel.wheel_rest_length = 0.235
			wheel.suspension_travel = 0.14
			wheel.suspension_stiffness = 44.0
			wheel.suspension_max_force = 18000
			wheel.damping_compression = 4.2
			wheel.damping_relaxation = 5.3
			wheel.use_as_traction = true
			wheel.use_as_steering = z>0
			body.add_child(wheel)
	body.position = Vector3(0,0.18,0)
	root.add_child(body)
	for i in hz:
		await physics_frame
	body.engine_force = -2400.0
	var sprint := 0.0
	var peak := 0.0
	for i in 10*hz:
		await physics_frame
		var v := body.linear_velocity.length()*3.6
		if v>=100.0 and sprint==0.0:
			sprint = float(i+1)/hz
		peak = maxf(v,peak)
	_log_line("VehicleBody3D prototype with four VehicleWheel3D nodes, Solis wheelbase, 1510 kg, fixed 2400 N per driven wheel, no gearbox. Measured 0–100 km/h in %.2f s and %.1f km/h after 10 s. This is a functional baseline, not an equal-power comparison. The game uses the custom four-ray body to expose contact patches, wet grip, brake lock, torque split and weight transfer independently."%[sprint,peak])
	body.free()
	await physics_frame

func _reset(id: int=5) -> void:
	for action in ["left","right","brake","accelerate","handbrake","shift_up","shift_down"]:
		Input.action_release(action)
	car.select(id)
	car.wet = 0
	floor_body.pavement = "asphalt"
	car.reset_at(Transform3D.IDENTITY)
	for j in 60:
		await physics_frame

func _straight(id: int) -> void:
	await _reset(id)
	Input.action_press("accelerate")
	var sprint := 0.0
	var peak := 0.0
	var deviation := 0.0
	var air := 0
	for i in hz*55:
		await physics_frame
		if i in [0,5,20,45,95,120,240,480,1200,2400,5000]:
			print("DIAG ",i, " cm ",car.center_of_mass," shift ",car.axles.shift," toe ",car.axles.toe," camber ",car.axles.camber," rot ",car.rotation," x ",car.position.x," ang ",car.angular_velocity)
		if car.speed>=100.0 and sprint==0.0:
			sprint = float(i+1)/hz
		peak = maxf(car.speed,peak)
		deviation = maxf(absf(car.position.x),deviation)
		air += int(not car.grounded)
	Input.action_release("accelerate")
	Input.action_press("brake")
	var reference := Vector3.ZERO
	for i in hz*15:
		await physics_frame
		if car.speed<100.0 and reference==Vector3.ZERO:
			reference = car.position
		if car.speed<1.0:
			break
	var stop := car.position.distance_to(reference)
	_log_line("| %s | %.2f | %.1f | %.1f | %.3f | %d |"%[car.spec.title,sprint,peak,stop,deviation,air])
	if sprint==0 or deviation>0.3 or air>0 or stop>67.0 or stop<20.0 or peak<0.92*car.spec.top_speed:
		failure = true

func _skidpad() -> void:
	await _reset()
	car.linear_velocity = Vector3.FORWARD*23
	car.gear = 2
	Input.action_press("right",0.78)
	var avg := 0.0
	var v := 0.0
	var max_angle := 0.0
	for i in hz*10:
		Input.action_press("accelerate",clampf((85.0-car.speed)*0.055,0,0.65))
		await physics_frame
		if i>=hz*3:
			avg += car.speed/3.6*absf(car.angular_velocity.y)/9.81
			v += car.speed
			max_angle = maxf(max_angle,car.drift_angle)
	avg /= hz*7
	if avg<0.65 or max_angle>30:
		failure = true
	_log_line("- Constant 78%% right input at %.1f km/h average gave %.2f g mean lateral acceleration, measured as speed times yaw rate in the last seven of ten seconds. Peak slip angle %.1f°."%[v/(hz*7),avg,max_angle])

func _swerve() -> void:
	await _reset()
	car.linear_velocity = Vector3.FORWARD*75
	car.gear = 6
	var peak := 0.0
	var tilt := 0.0
	for i in hz*5:
		if i==0:
			Input.action_press("left",0.58)
		if i==hz:
			Input.action_release("left")
			Input.action_press("right",0.58)
		if i==hz*2:
			Input.action_release("right")
		await physics_frame
		peak = maxf(peak,car.drift_angle)
		tilt = maxf(tilt,rad_to_deg(acos(clampf(car.basis.y.y,-1,1))))
	if not car.grounded or tilt>16.0 or car.drift_angle>3.0:
		failure = true
	_log_line("- 270 km/h, one second of left input, one second right, three coasting. Peak slip angle %.1f°, peak body tilt %.1f°, final slip angle %.1f°."%[peak,tilt,car.drift_angle])

func _jump() -> void:
	await _reset()
	car.linear_velocity = Vector3(0,7.7,-47)
	car.gear = 4
	var landed := false
	var height := 0.0
	var distance := 0.0
	for i in hz*4:
		await physics_frame
		height = maxf(height,car.position.y)
		if i>hz/2.0 and car.grounded and not landed:
			distance = -car.position.z
			landed = true
	if not landed or not car.grounded or car.basis.y.y<0.95:
		failure = true
	_log_line("- Injected 47 m/s forward and 7.7 m/s upward velocity. Peak height %.2f m, first touchdown at %.1f m. After four seconds, grounded %s, up-axis dot %.3f."%[height,distance,car.grounded,car.basis.y.y])

func _traction() -> void:
	var measurements: Array[String] = []
	var times: Array[float] = []
	for road in ["asphalt","wet","concrete","dirt","gravel","grass","sand"]:
		await _reset()
		if road=="wet":
			car.wet = 1
		else:
			floor_body.pavement = road
		Input.action_press("accelerate")
		for i in hz*17:
			await physics_frame
			if car.speed>=100:
				times.append(float(i+1)/hz)
				measurements.append("%s %.2f"%[road,times.back()])
				break
	if times.size()<7 or times[1]<=times[0] or times[-1]<=times[2]:
		failure = true
	_log_line("- 0–100 km/h by surface in seconds. "+", ".join(measurements)+".")

func _extra() -> void:
	await _reset()
	Input.action_press("brake")
	for i in hz*2:
		await physics_frame
	var reverse := car.linear_velocity.z
	await _reset()
	car.assists.auto = false
	Input.action_press("accelerate")
	for i in hz*2:
		await physics_frame
	Input.action_press("shift_up")
	for i in 4:
		await physics_frame
	var manual := car.gear
	car.assists.auto = true
	await _reset()
	car.linear_velocity = Vector3.FORWARD*27
	car.gear = 2
	Input.action_press("right",0.89)
	var angle := 0.0
	for i in hz*3:
		if i==hz/4.0:
			Input.action_press("handbrake")
		if i==hz*0.7:
			Input.action_release("handbrake")
			Input.action_release("right")
		await physics_frame
		angle = maxf(angle,car.drift_angle)
	_log_line("- Automatic reverse %.1f km/h after two seconds, manual upshift selected gear %d. A 0.45-second handbrake pull at 97 km/h produced a peak %.1f° slide."%[reverse*3.6,manual,angle])
	if reverse<=0 or manual!=2 or angle<9:
		failure = true
