extends SceneTree
# A real 72 km/h contact with a narrow post, followed by three seconds at
# full throttle. Only reset the rigid pose and motion between the two phases.
# Launch in the same orientation to isolate the effect of the bent suspension.

const Vehicle:=preload("res://scripts/vehicle.gd")
const Inputs:=preload("res://scripts/inputs.gd")
var car:=Vehicle.new()
var wall:StaticBody3D
var checks:=0
var failures:=0
var log_hits:Array=[]
func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize() -> void: call_deferred("run")
func box(center:Vector3,size:Vector3) -> StaticBody3D:
	var b:=StaticBody3D.new()
	var c:=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=size
	b.add_child(c)
	b.position=center
	root.add_child(b)
	return b
func ticks(n:int) -> void:
	for k in n: await physics_frame
func impact(p:Vector3,_n:Vector3,_severity:float,_zone:int):
	log_hits.append(p)
func run() -> void:
	Inputs.bind()
	box(Vector3(0,-2,0),Vector3(550,4,550))
	wall=box(Vector3(0,1,-10),Vector3(.24,3,1))
	car.visuals=false
	root.add_child(car)
	car.crashed.connect(impact)
	for i in 10:
		car.select(i)
		var offsets:Array[float]=[]
		for side in [-1,1,0]:
			car.repair()
			log_hits.clear()
			wall.position.x=car.spec.dimensions.x*.413*side
			car.reset_at(Transform3D.IDENTITY)
			await ticks(60)
			car.linear_velocity=Vector3.FORWARD*20.
			await ticks(150)
			var yaw_l:float=rad_to_deg(car.axles.toe[0])
			var yaw_r:float=rad_to_deg(car.axles.toe[1])
			var axle_l:Vector3=car.axles.shift[0]
			var axle_r:Vector3=car.axles.shift[1]
			var prior=car.frame.peak
			check(not log_hits.is_empty() and prior>.12,car.spec.title+" missing impact")
			if not log_hits.is_empty():
				check(-log_hits[0].z>car.spec.dimensions.z*.422,car.spec.title+" post crossed the bumper before contact")
			check(car.lost_wheels==0 and not car.wrecked,car.spec.title+" lost a wheel")
			car.reset_at(Transform3D(Basis.IDENTITY,Vector3(0,0,-40)))
			await ticks(80)
			Input.action_press("accelerate")
			await ticks(360)
			Input.action_release("accelerate")
			print("%s side %d contacts %s damage %.3f peak %.3f toe %.3f %.3f hub L %s R %s speed %.1f lateral %.3f progress %.3f"%[car.spec.title,side,log_hits,car.damage,prior,yaw_l,yaw_r,axle_l,axle_r,car.speed,car.position.x,-40.-car.position.z])
			offsets.append(car.position.x)
		check(offsets[0]<-1. and offsets[1]>1.,car.spec.title+" did not pull toward bent corner")
		check(absf(offsets[2])<minf(-offsets[0],offsets[1]),car.spec.title+" centred hit more asymmetric than sides")
	print("Physical post: %d/%d"%[checks-failures,checks])
	quit(1 if failures else 0)
