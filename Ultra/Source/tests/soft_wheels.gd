extends SceneTree
const Vehicle := preload("res://scripts/vehicle.gd")
const Inputs := preload("res://scripts/inputs.gd")
var car := Vehicle.new()
var count:=0
var failures:=0
func check(ok: bool,text: String) -> void:
	count+=1
	if not ok:
		failures+=1
		push_error(text)
func _initialize() -> void:
	call_deferred("_run")
func ticks(n:int) -> void:
	for j in n:await physics_frame
func evaluate(stage:String) -> void:
	var model=car._model
	model.refresh()
	for i in 4:
		var name:String=car.spec.title+" "+stage+" "+car.CORNERS[i]
		var wheel:MeshInstance3D=model.wheels[i]
		var disc:MeshInstance3D=model.discs[i]
		var p:Vector3=car._anchors[i]+car.axles.shift[i]
		var target:Vector3=p+Vector3.UP*(car.spec.radius+clampf(car.offsets[i],-car.axles.travel[i],car.spec.radius*.23))
		var expected:=car.axles.yaw(i,car.steering)
		var observed:=atan2(-wheel.basis.x.z,wheel.basis.x.x)
		check(wheel.position.distance_to(target)<.0001 and disc.position.distance_to(target)<.0001,name+" shift")
		check(absf(observed-expected)<.0001 and wheel.basis.x.distance_to(disc.basis.x)<.0001,name+" rotation")
		if car.normals[i]!=Vector3.ZERO:
			var contact:Vector3=car.to_local(car.contacts[i])
			check(Vector2(contact.x-p.x,contact.z-p.z).length()<.003,name+" ray")
func _run() -> void:
	Inputs.bind()
	var ground:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(500,4,500)
	ground.add_child(col)
	ground.position.y=-2.
	root.add_child(ground)
	root.add_child(car)
	for i in 10:
		car.select(i)
		car.reset_at(Transform3D.IDENTITY)
		await ticks(48)
		evaluate("initial")
		var dim:Vector3=car.spec.dimensions
		car.apply_hit(Vector3(-.435*dim.x,car.spec.radius+.08,-.475*dim.z),Vector3.BACK,.30,0)
		await ticks(95)
		evaluate("bent")
		car.configure({"rims":1})
		evaluate("alternate wheels")
		print(car.spec.title," FL shift ",car.axles.shift[0]," toe ",rad_to_deg(car.axles.toe[0])," camber ",rad_to_deg(car.axles.camber[0])," health ",car.axles.health[0]," rub ",car.axles.rub[0])
		car.repair()
		await ticks(32)
		evaluate("repaired")
	print("AXLE MESH ",count-failures,"/",count)
	quit(1 if failures else 0)
