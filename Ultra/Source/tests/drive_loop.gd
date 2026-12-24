extends SceneTree

# A virtual driver sees only samples of the route ahead, the car's orientation
# and speed. It never clamps positions, rotates the car or injects velocity.
# Run with godot --headless --fixed-fps 30 --script tests/drive_loop.gd
const Vehicle = preload("res://scripts/vehicle.gd")
const Inputs = preload("res://scripts/inputs.gd")
var world := preload("res://scripts/world.gd").new()
var car := Vehicle.new()
var points: PackedVector3Array
var target: PackedFloat32Array
var km: PackedFloat32Array
var n: int
var driver := 0
var limit := 97.0
var lateral := 7.5
var lane := 1.75
var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _calc_path() -> void:
	var road: Dictionary = world.roads[0]
	n = road.points.size()-1
	km = road.km
	for i in n:
		points.append(road.points[i]+road.side[i]*lane)
	for i in n:
		var a := points[i]-points[i-2]
		var b := points[(i+2)%n]-points[i]
		var curve := absf(a.normalized().cross(b.normalized()).y)*2.0/(a.length()+b.length())
		target.append(minf(sqrt(lateral/maxf(0.00001,curve)),limit))
	# Apply a backwards braking envelope over the cyclic route.
	for j in range(n*2,0,-1):
		var k := (j-1)%n
		var v := target[j%n]
		target[k] = minf(target[k],sqrt(v*v+2.0*7.0*(km[k+1]-km[k])))

func _follow(k: int) -> void:
	var speed := car.speed/3.6
	var look := 6.6 + speed*0.405
	var ahead := k
	var remain := look + (car.position-points[k]).dot((points[(k+1)%n]-points[k]).normalized())
	while remain>km[ahead+1]-km[ahead]:
		remain -= km[ahead+1]-km[ahead]
		ahead = (ahead+1)%n
	var waypoint := points[ahead].lerp(points[(ahead+1)%n],remain/(km[ahead+1]-km[ahead]))
	var travel := -car.basis.z
	if speed>3:
		travel = travel.slerp(car.linear_velocity.normalized(),0.78)
	var delta := waypoint-car.position
	var curvature := 2.0*delta.dot(travel.cross(Vector3.UP).normalized())/maxf(1,delta.length_squared())
	var steering: float = curvature*(car.spec.half_base*2.0+0.002*speed*speed)
	var lock := deg_to_rad(car.spec.steer_lock)/(1.0+pow(speed/11.5,1.67))+0.015
	var input := clampf(steering/lock,-1,1)
	Input.action_press("right",maxf(0,input))
	Input.action_press("left",maxf(0,-input))
	var diff := target[(k+1)%n]-speed
	Input.action_press("accelerate",clampf(0.11+diff*0.66,0,1))
	Input.action_press("brake",clampf(-diff*0.44,0,1))

func _test() -> void:
	Inputs.bind()
	root.add_child(world)
	world.build()
	_calc_path()
	car.visuals = true
	car.world = world
	root.add_child(car)
	car.select(5)
	var direction := (points[1]-points[-1]).normalized()
	car.reset_at(Transform3D(Basis.looking_at(direction),points[0]))
	for i in 180:
		world.update_focus(points[0])
		await physics_frame
	var start_mem := Performance.get_monitor(Performance.MEMORY_STATIC)
	var near_max := 0
	var starting_count := world.stream.near.size()
	var max_error := 0.0
	var max_height_error := 0.0
	var max_speed := 0.0
	var airborne := 0
	var t := 0
	var now := Time.get_ticks_msec()
	while driver<n and t<180000:
		var k := driver%n
		if car.position.distance_squared_to(points[(k+1)%n])<car.position.distance_squared_to(points[k]):
			driver += 1
			if driver%500==0:
				print("Progress ",km[driver]," m,",car.speed," km/h. Deviation ",max_error)
			k = driver%n
		var d := car.position-points[k]
		var lateral_error := absf(d.dot(world.roads[0].side[k]))
		max_error = maxf(max_error,lateral_error)
		max_height_error = maxf(max_height_error,absf(d.y))
		max_speed = maxf(max_speed,car.speed)
		if lateral_error>4.4:
			errors += 1
		if lateral_error>7.0 or absf(d.y)>2 or car.position.distance_to(points[k])>10:
			print("Lost track at ",driver," m ",km[k]," pos ",car.position," delta ",d," vel ",car.linear_velocity," angle ",car.drift_angle," desired ",target[k])
			break
		if not car.grounded:
			airborne += 1
		_follow(k)
		if t%4==0:
			world.update_focus(car.position)
			near_max = maxi(near_max,world.stream.near.size())
		t += 1
		await physics_frame
	for i in 60:
		world.update_focus(car.position)
		await physics_frame
	var finish_mem := Performance.get_monitor(Performance.MEMORY_STATIC)
	print("Input-driven ",km[mini(driver,n)]," / ",km[n]," m in ",t/120.0," s. Top ",max_speed," km/h. Cross-track error ",max_error," m, vertical delta ",max_height_error," m. Air ticks ",airborne," failures ",errors,". Wall ms ",Time.get_ticks_msec()-now)
	print("Stream start ",starting_count," peak ",near_max," active ",world.stream.near.size()," built ",world.stream.completed," retired ",world.stream.retired,". Static memory MiB ",start_mem/1048576.0," -> ",finish_mem/1048576.0)
	quit(0 if driver==n and errors==0 else 1)
