extends SceneTree
# Run with godot --headless --fixed-fps 120 --script tests/crash_physics.gd
# Exercise the actual Jolt solver and the same vehicle and traffic bodies as in play.
const Vehicle := preload("res://scripts/vehicle.gd")
const Driver := preload("res://scripts/traffic_driver.gd")
const Inputs := preload("res://scripts/inputs.gd")
const START := Vector3(24,0,-83)
const CLEAR := Vector3(87,0,0)
var car := Vehicle.new()
var track := Node3D.new()
var hits: Array[Dictionary] = []
var fixes := 0
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ",message)
	failures += int(not ok)

func box(at: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = dimensions
	body.add_child(shape)
	body.position = at
	track.add_child(body)

func record(point: Vector3,normal: Vector3,severity: float,zone: int) -> void:
	print(car.spec.title," ",point," ",normal," ",zone," ",severity," ",car.speed)
	hits.append({"point":point,"normal":normal,"strength":severity,"zone":zone,
		"damage":car.damage,"wheels":car.lost_wheels,"rpm":car.rpm})

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func launch(at: Vector3, yaw: float, velocity: Vector3, fix := true) -> void:
	if fix:
		car.repair()
	hits.clear()
	car.reset_at(Transform3D(Basis(Vector3.UP,yaw),at))
	car.linear_velocity = velocity

func wall(kph: float, yaw := PI/2, fix := true, at := START) -> void:
	launch(at,yaw,Vector3.LEFT*(kph/3.6),fix)
	await ticks(ceil(6.0*120.0*3.6/kph)+14)

func run() -> void:
	Inputs.bind()
	root.add_child(track)
	box(Vector3(0,-2,0),Vector3(500,4,500))
	box(Vector3(17,2,-86),Vector3(2,5,60))
	track.add_child(car)
	car.visuals = false
	car.crashed.connect(record)
	car.repaired.connect(func():fixes+=1)
	car.select(5)
	check(fixes==1 and not car.wrecked,"Selecting a vehicle initializes damage state")
	await wall(35)
	check(hits.size()==1 and car.damage>.07 and car.damage<.17 and car.lost_wheels==0,
		"35 km/h, one dent, no lost wheels, %.1f%% damage"%(100*car.damage))
	check(not hits.is_empty() and hits[0].zone==0 and hits[0].normal.z>.98 and hits[0].point.z < -1.9 and absf(hits[0].point.x)<.15,
		"Rotated car, centered contact on front bumper, normal inward")
	var first_damage := car.damage
	await wall(90,PI/2,false)
	check(hits.size()==1 and car.damage-first_damage>.40 and car.damage-first_damage<.55 and car.zones[0] > .8,
		"90 km/h, damage accumulates by %.1f%%"%(100*(car.damage-first_damage)))
	await wall(90,-PI/2,false)
	check(hits.size()==1 and hits[0].zone==1 and hits[0].normal.z<-.98 and hits[0].strength>.40 and car.wrecked,
		"Rear strike totals damaged car, signal reports uncapped impact")
	await wall(90,0)
	check(hits.size()==1 and hits[0].zone==2 and hits[0].normal.x>.98 and hits[0].point.x<-.8 and absf(hits[0].point.z)<.35 and car.damage>.4,
		"Left side, %.1f%% damage"%(car.damage*100))
	await wall(90,PI)
	check(hits.size()==1 and hits[0].zone==3 and hits[0].normal.x<-.98 and hits[0].point.x>.8 and absf(hits[0].point.z)<.35 and car.damage>.4,
		"Right side, %.1f%% damage"%(car.damage*100))
	await wall(128,PI/2,true,Vector3(24,0,-55.8))
	check(hits.size()==1 and hits[0].point.x>.45 and car.lost_wheels==2 and not car.wrecked,
		"Offset crash tears off the nearest front-right wheel, %.1f%% damage, mask %d"%[car.damage*100,car.lost_wheels])
	car.reset_at(Transform3D(Basis.IDENTITY,CLEAR))
	await ticks(120)
	check(car.lost_wheels==2 and car._loads[1]==0 and car.normals[1]==Vector3.ZERO and car._loads[0]>0,
		"Relocating preserves damage, no suspension or traction from a missing wheel")
	await wall(155)
	check(hits.size()==1 and hits[0].damage==1.0 and hits[0].wheels==3 and hits[0].rpm==0 and car.wrecked,
		"155 km/h, both front wheels detached and engine stalled before signal")
	check(car.linear_velocity.length()>1.0,"Wreck retains rebound velocity")
	car.reset_at(Transform3D(Basis.IDENTITY,CLEAR))
	Input.action_press("accelerate")
	await ticks(240)
	check(car.speed<.5 and car.rpm==0 and car.throttle==0 and car.wrecked,"Reset and throttle cannot revive wreck")
	var before := fixes
	car.repair()
	await ticks(180)
	check(fixes==before+1 and car.damage==0 and car.lost_wheels==0 and car.zones.count(0)==5 and car.rpm>900 and car.speed>8,
		"Explicit repair restores wheels, drivetrain and acceleration")
	Input.action_release("accelerate")
	launch(Vector3(19.07,0,-80),0,Vector3(-2,0,-50))
	await ticks(25)
	check(car.position.x>18.93 and car.linear_velocity.x>-.8 and car.damage==0 and hits.is_empty(),
		"180 km/h grazing pass with only 2 m/s into the wall causes no damage")
	launch(CLEAR,0,Vector3.FORWARD*42)
	await ticks(25)
	Input.action_press("brake")
	await ticks(370)
	Input.action_release("brake")
	check(car.speed<20 and car.damage==0 and hits.is_empty(),"Hard braking on pavement causes no damage")
	launch(CLEAR,0,Vector3.FORWARD*65)
	await ticks(11)
	car.reset_at(Transform3D(Basis.IDENTITY,CLEAR))
	await ticks(20)
	car.linear_velocity = Vector3.BACK*32
	car.rebase_motion()
	await ticks(15)
	check(car.damage==0 and hits.is_empty() and car.impact==0,"Teleport and rewind velocity changes have no impact")
	launch(CLEAR+Vector3.UP*5,0,Vector3.FORWARD*31)
	await ticks(225)
	check(car.grounded and car.damage==0 and hits.is_empty(),"Landing on wheels after a 5 m jump")
	hits.clear()
	car.reset_at(Transform3D(Basis(Vector3.FORWARD,PI),CLEAR+Vector3.UP*4))
	car.linear_velocity = Vector3.DOWN*12
	await ticks(60)
	check(not hits.is_empty() and hits[0].zone==4 and hits[0].normal.y<-.9 and car.zones[4]>.1,"Upside-down roof impact")
	launch(CLEAR,0,Vector3.ZERO)
	await ticks(80)
	var traffic := Driver.new()
	traffic.create(track,0,0,load("res://assets/imported/traffic/0.glb"))
	traffic.spawn(0,0,1,29.4,Transform3D(Basis.IDENTITY,CLEAR+Vector3.BACK*10))
	traffic.advance(1.0/120.0,10,false)
	await ticks(50)
	check(hits.size()==1 and hits[0].zone==1 and car.damage>.13 and car.damage<.5 and car.speed>5,
		"Moving traffic strikes stationary player, %.1f%% damage"%(100*car.damage))
	traffic.retire()
	for i in 10:
		car.select(i)
		await wall(160,PI/2,false)
		check(car.wrecked and hits.size()==1 and car.lost_wheels==3,"Full impact, %s"%car.spec.title)
	car.select(5)
	await wall(349)
	check(car.wrecked and hits.size()==1 and car.lost_wheels==3 and car.position.x>18,
		"349 km/h head-on strike still contacts wall once")
	await wall(180,0)
	check(car.wrecked and hits.size()==1 and car.lost_wheels==5,
		"Full left-side strike detaches both wheels on the hit side")
	await wall(180,PI)
	check(car.wrecked and hits.size()==1 and car.lost_wheels==10,
		"Full right-side strike detaches both wheels on the hit side")
	var mask := car.lost_wheels
	car.apply_hit(Vector3.ZERO,Vector3.BACK,1.,0)
	check(car.lost_wheels==mask and hits.size()==1 and car.damage==1.,
		"Already totaled car cannot emit a second terminal hit")
	car.repair()
	hits.clear()
	car.apply_hit(Vector3(0,.56,-2),Vector3.BACK,.34,0)
	car.apply_hit(Vector3(0,.56,-2),Vector3.BACK,.34,0)
	check(car.lost_wheels in [1,2] and hits.size()==2 and car.zones[0]==1 and not car.wrecked,
		"Repeated hits on one panel can tear off a wheel before destruction")
	car.repair()
	hits.clear()
	for i in 10:
		car.apply_hit(Vector3(0,.56,2),Vector3.FORWARD,.1,1)
	check(car.wrecked and car.damage==1.0 and hits.size()==10 and car.rpm==0,
		"Ten exact 10 percent hits reach the destruction threshold")
	print("Crash physics: ",checks-failures,"/",checks,", ",failures," failure(s)")
	quit(int(failures>0))
