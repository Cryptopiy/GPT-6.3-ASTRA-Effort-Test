extends SceneTree

# godot --headless --fixed-fps 120 --script tests/soft_handling.gd
# Fixed throttle and no steering on the same planar road, with normal assists.
# A local impact is injected at rest. Jolt then drives the complete trajectory.
const Vehicle := preload("res://scripts/vehicle.gd")
const Inputs := preload("res://scripts/inputs.gd")
const RUN_TICKS := 360
var car := Vehicle.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		push_error(description)
		failures += 1
	else:
		print("OK   ",description)

func ticks(n: int) -> void:
	for j in n:
		await physics_frame

func trial(side: int, label: String) -> Dictionary:
	Input.action_release("accelerate")
	car.repair()
	car.reset_at(Transform3D.IDENTITY)
	await ticks(60)
	if side != 0:
		var half: Vector3 = car.spec.dimensions*.5
		car.apply_hit(Vector3(side*.87*half.x,car.spec.radius+.08,-.95*half.z),Vector3.BACK,.30,0)
		await ticks(120)
	# A second start removes any initial transient or change in pose. The
	# shape of the frame and its influence on the axle must survive the reset.
	car.reset_at(Transform3D.IDENTITY)
	await ticks(80)
	var start := car.position
	var i := 0 if side<=0 else 1
	var delta: Vector3 = car.axles.shift[i]
	var toe: float = car.axles.toe[i]
	var condition: float = car.axles.health[i]
	var rub: float = car.axles.rub[i]
	var max_lean := 0.
	Input.action_press("accelerate")
	for j in RUN_TICKS:
		await physics_frame
		max_lean=maxf(max_lean,absf(car.basis.y.x))
	Input.action_release("accelerate")
	var drift := car.position-start
	var yaw := rad_to_deg(car.rotation.y)
	print("%s   hub %s m   toe %.3f deg   health %.3f   rub %.3f   speed %.2f km/h   forward %.3f m   lateral %.3f m   yaw %.2f deg" %
			[label,delta,rad_to_deg(toe),condition,rub,car.speed,-drift.z,drift.x,yaw])
	check(car.lost_wheels==0 and not car.wrecked and car.grounded and max_lean<.6 and -drift.z>10.,label+" stays mobile, no wheel loss")
	return {"offset":delta,"toe":toe,"health":condition,"lateral":drift.x,"speed":car.speed,"yaw":yaw}

func _run() -> void:
	Inputs.bind()
	var ground := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = Vector3(600,4,600)
	ground.add_child(col)
	ground.position.y = -2.
	root.add_child(ground)
	car.visuals = false
	root.add_child(car)
	car.select(5)
	var clean := await trial(0,"Intact")
	var left := await trial(-1,"Front left")
	var right := await trial(1,"Front right")
	var fixed := await trial(0,"Repaired")
	check(absf(clean.lateral)<.10 and clean.health>.99,"Original suspension tracks straight")
	for hit: Dictionary in [left,right]:
		check(hit.offset.length()>.004 and absf(hit.toe)>.001 and hit.health<.999,"Actual hardpoints and geometry change")
		check(absf(hit.lateral-clean.lateral)>.25,"Uncommanded pull with all four wheels present")
	check(left.lateral*right.lateral<0.,"Swapping the damaged corner reverses the pull")
	check(fixed.offset.length()<.002 and absf(fixed.toe)<.001 and fixed.health>.99,"Repair restores axle geometry")
	check(absf(fixed.lateral-clean.lateral)<.1 and absf(fixed.speed-clean.speed)<.5,"Repair restores measured trajectory")
	print("Soft handling: %d/%d"%[checks-failures,checks])
	quit(1 if failures else 0)
