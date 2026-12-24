extends SceneTree
const Car = preload("res://scripts/vehicle/driver.gd")
var world: Node3D
var runner: Car
var checks := 0
var failures := 0
var data := []
var brief := false
var ground: StaticBody3D

func _initialize() -> void:
	go.call_deferred()

func floor_box(size: Vector3,at: Vector3,layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 8|1
	body.set_meta("surface",0)
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	holder.shape = shape
	body.position = at
	body.add_child(holder)
	world.add_child(body)
	return body

func check(value: bool,msg: String) -> void:
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL / ",msg)

func delay(n: int) -> void:
	for i in n:
		await physics_frame

func create(index: int,visible: bool=false) -> void:
	if is_instance_valid(runner):
		runner.remove_debris()
		runner.free()
	runner = Car.new()
	world.add_child(runner)
	runner.initialize(index,Catalog.standard(index),visible)
	runner.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.095))
	runner.debug_floor = 0
	await delay(110)
	check(runner.contacts==4,"not settled "+str(runner.position))

func straight(index: int) -> void:
	await create(index)
	var name_str: String = runner.spec.model
	var stats := {"model":name_str}
	runner.accelerator=1.0
	var t100 := -1.0
	var vmax := 0.0
	var veer := 0.0
	var grounded := 0
	var ticks := 5550 if not brief else 2270
	for i in ticks:
		await physics_frame
		var speed := runner.speed*3.6
		vmax=maxf(vmax,speed)
		veer=maxf(veer,absf(runner.position.x))
		if t100<0 and speed>=100:
			t100=snappedf(i*.01,.01)
		if runner.contacts>=3:
			grounded+=1
		if brief and i%300==0:
			print("  t ",i*.01," v ",snappedf(speed,.1)," gear ",runner.gear," rpm ",int(runner.rpm)," p ",runner.position," slip ",runner.slip," loads ",runner.loads)
	stats.t100=t100
	stats.vmax=snappedf(vmax,.1)
	stats.veer=snappedf(veer,.001)
	stats.contact_ticks=grounded
	stats.test_ticks=ticks
	stats.top_gear=runner.gear
	print("Acceleration ",stats)
	check(t100>1 and t100<14,name_str+" launch")
	check(grounded>ticks*.985 and veer<3.5,name_str+" high speed")
	check(vmax>runner.spec.vmax*(.746 if brief else .847),name_str+" too slow")
	runner.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.013),Vector3.FORWARD*27.77777778)
	runner.accelerator=0
	runner.brake_key=1
	await delay(2)
	for i in 680:
		await physics_frame
		if runner.speed<.18:
			break
	stats.braking=snappedf(absf(runner.position.z),.1)
	check(runner.speed<.4 and stats.braking<67 and stats.braking>20,name_str+" brake")
	runner.brake_key=0
	runner.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.012),Vector3.FORWARD*18.0)
	runner.wheel_input=.796
	var skid := 0.0
	var mean := 0.0
	var drifts := 0
	for j in 600:
		await physics_frame
		runner.accelerator=clampf((18.25-runner.speed)*.53,0,1)
		var g := absf(runner.angular_velocity.y*runner.forward_speed)/9.81
		if j>200:
			skid=maxf(skid,g)
			mean+=g/399.0
			if runner.slip>.5:
				drifts+=1
	stats.skid_g=snappedf(mean,.01)
	stats.skid_peak=snappedf(skid,.01)
	check(mean>.33 and mean<1.8 and runner.global_basis.y.y>.87,name_str+" corner "+str(mean))
	runner.wheel_input=0
	runner.accelerator=1
	runner.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.018))
	runner.debug_floor=3
	await delay(450)
	stats.gravel_45=snappedf(runner.speed*3.6,.1)
	check(stats.gravel_45>24,name_str+" gravel")
	runner.teleport(Transform3D(Basis.IDENTITY,Vector3(0,3.0,0)),Vector3(0,4,-45))
	runner.debug_floor=0
	runner.accelerator=0
	var flight := 0.0
	for j in 355:
		await physics_frame
		flight=maxf(flight,runner.air_time)
	stats.jump_air=snappedf(flight,.01)
	stats.jump_y=snappedf(runner.position.y,.01)
	stats.jump_up=snappedf(runner.basis.y.y,.01)
	check(flight>.9 and runner.contacts==4 and runner.basis.y.y>.94 and absf(runner.position.y)<.12,name_str+" landing")
	runner.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.016))
	runner.brake_key=1
	await delay(250)
	check(runner.gear==-1 and runner.forward_speed<-4,name_str+" reverse")
	print("SUMMARY ",JSON.stringify(stats))
	data.append(stats)

func engine_example() -> void:
	var body := VehicleBody3D.new()
	body.mass=1375
	body.position=Vector3.UP*.47
	var hull := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(1.85,.71,4.24)
	hull.position.y=.234
	hull.shape=box
	body.add_child(hull)
	for k in 4:
		var tire := VehicleWheel3D.new()
		tire.position=Vector3((1 if k%2 else -1)*.811,.199,1.33 if k<2 else -1.33)
		tire.wheel_radius=.347
		tire.wheel_rest_length=.303
		tire.suspension_travel=.168
		tire.suspension_stiffness=47.8
		tire.suspension_max_force=18450
		tire.damping_relaxation=4.2
		tire.damping_compression=3.26
		tire.wheel_friction_slip=1.36
		tire.wheel_roll_influence=.23
		tire.use_as_traction=k>=2
		tire.use_as_steering=k<2
		body.add_child(tire)
	world.add_child(body)
	await delay(130)
	var t := -1.0
	var peak := 0.0
	for j in 2400:
		var v := body.linear_velocity.length()
		body.engine_force=minf(7400.0,332000*.46/maxf(v,1.0))
		body.apply_central_force(-body.linear_velocity*v*.369)
		await physics_frame
		if t<0 and v*3.6>=100:
			t=j*.01
		peak=maxf(peak,v*3.6)
	print("VehicleBody3D / 24 s / 100 km/h in ",t," peak ",peak," position ",body.position)
	body.engine_force=0
	body.brake=40
	await delay(210)
	body.free()

func crash() -> void:
	await create(3,true)
	var barrier := floor_box(Vector3(16,5,2),Vector3(0,2,-31),2)
	runner.accelerator=1
	runner.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.016),Vector3.FORWARD*19)
	await delay(172)
	print("Crash ",runner.damage," damage ",runner.shell.lost.keys()," debris ",runner.shell.debris.size()," state ",runner.position)
	check(runner.damage>.09 and runner.shell.lost.has("Bumper_F"),"impact detection")
	runner.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.016),Vector3.FORWARD*47)
	await delay(135)
	print("Total ",runner.damage," damage ",runner.shell.lost.keys()," debris ",runner.shell.debris.size())
	check(runner.disabled and runner.shell.lost.size()>16,"destruction")
	runner.repair()
	check(not runner.disabled and runner.shell.lost.is_empty() and runner.shell.debris.is_empty(),"repair")
	barrier.free()
	runner.free()
	await delay(3)

func go() -> void:
	Catalog.boot()
	world=Node3D.new()
	root.add_child(world)
	ground=floor_box(Vector3(5000,3,19000),Vector3(0,-1.5,0),1)
	brief=OS.get_cmdline_user_args().has("brief")
	if not OS.get_cmdline_user_args().has("no-native"):
		await engine_example()
	if brief:
		await straight(3)
	else:
		for i in 10:
			await straight(i)
	await crash()
	var log_file:=FileAccess.open("user://drive_bench.json",FileAccess.WRITE)
	log_file.store_string(JSON.stringify(data,"  "))
	log_file.close()
	print("CHECKS ",checks," failed ",failures)
	world.free()
	quit(1 if failures>0 else 0)
