extends SceneTree
# Two full-speed launches onto the same Jolt barrier. The second launch
# resets only rigid motion. Distances are recorded on the contact signal.
const Vehicle:=preload("res://scripts/vehicle.gd")
const Inputs:=preload("res://scripts/inputs.gd")
var car:=Vehicle.new()
var checks:=0
var failures:=0
var records:Array=[]
var wall:StaticBody3D
func _initialize() -> void:call_deferred("run")
func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:failures+=1
	print("OK   " if ok else "FAIL ",label)

func box(center:Vector3,size:Vector3) -> StaticBody3D:
	var b:=StaticBody3D.new()
	var c:=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=size
	b.add_child(c)
	b.position=center
	root.add_child(b)
	return b

func impact(p:Vector3,_n:Vector3,_severity:float,_side:int) -> void:
	records.append([-car.position.z,p,car.damage])
	print("CONTACT travelled=%.4f m  local=%s  loss=%.2f%%"%[-car.position.z,p,car.damage*100.])

func ticks(count:int) -> void:
	for i in count:await physics_frame

func launch(speed:float) -> float:
	records.clear()
	car.reset_at(Transform3D.IDENTITY)
	await ticks(65)
	car.linear_velocity=Vector3.FORWARD*speed
	await ticks(ceil(10./speed*120)+90)
	check(records.size()==1,"Single barrier hit")
	return -1. if records.is_empty() else records[0][0]

func extent() -> float:
	var deepest:=0.
	for shape in car.frame.shapes:
		for p in shape.points:deepest=maxf(deepest,-p.z)
	return deepest

func run() -> void:
	Inputs.bind()
	box(Vector3(0,-2,0),Vector3(550,4,550))
	wall=box(Vector3(0,1,-10),Vector3(9,3,1))
	car.visuals=false
	root.add_child(car)
	car.select(5)
	car.crashed.connect(impact)
	var f=car.frame
	check(f.pos.size()==195 and f.links.size()==3422 and f.shapes.size()==24,"195 nodes, 1711 beams, 24 convex hulls")
	var intact:float=extent()
	var first:float=await launch(21.)
	var bent:float=extent()
	var peak:float=f.peak
	print("EXTENT intact %.4f m  bent %.4f m  peak %.4f m  yielded %d  broken %d  plastic work %.1f J"%[intact,bent,peak,f.yielded,f.tears,f.work])
	check(peak>.12 and f.yielded>10 and f.work>500,"Permanent changes remain after unloading")
	check(bent<intact-.095 and car.center_of_mass.z>car.spec.center.z+.003,"Jolt hull and centre of mass follow node positions")
	var nodes:PackedVector3Array=f.pos
	var state:PackedFloat32Array=f.snapshot()
	var second:float=await launch(21.)
	print("SECOND contact change %.4f m  additional crush %.4f m"%[second-first,f.peak-peak])
	check(second>first+.075,"Second impact travels further into the previously occupied space")
	check(f.peak>peak+.01 and f.pos!=nodes,"Second collision further deforms the structure")
	f.restore(state)
	check(f.pos==nodes and absf(extent()-bent)<.0001,"Restoring exact nodes also restores the Jolt collision shape")
	car.repair()
	var repaired:float=await launch(21.)
	check(absf(repaired-first)<.04,"Repair restores original collision distance")
	car.repair()
	car.freeze=true
	car.reset_at(Transform3D.IDENTITY)
	var hit:=Vector3(-.86,.42,-intact)
	f.strike(hit,Vector3.BACK,24.,0,Vector2(.14,.19))
	for i in 3:f.advance(1./120,Vector3.ZERO,Vector3.ZERO)
	var moving:PackedFloat32Array=f.snapshot()
	for i in 55:f.advance(1./120,Vector3.ZERO,Vector3.ZERO)
	var target:PackedVector3Array=f.pos
	var temp:float=f.peak
	f.restore(moving)
	for i in 55:f.advance(1./120,Vector3.ZERO,Vector3.ZERO)
	check(f.pos==target and is_equal_approx(temp,f.peak),"Deterministic continuation in middle of impact, including constraints and velocities")
	var near:Vector3=f.sample(hit)
	var far:Vector3=f.sample(Vector3(-hit.x,hit.y,hit.z))
	print("OFFSET near=%.3f m far=%.3f m"%[near.z,far.z])
	check(near.z>far.z+.12,"Left and right structure retain different intrusion")
	car.repair()
	f.strike(hit,Vector3.BACK,2.,0,Vector2(.4,.2))
	for i in 3:f.advance(1./120,Vector3.ZERO,Vector3.ZERO)
	var elastic:float=f.peak
	for i in 125:f.advance(1./120,Vector3.ZERO,Vector3.ZERO)
	check(elastic>.001 and f.peak<.002 and f.yielded==0,"Elastic recovery below yield")
	car.repair()
	f.strike(hit,Vector3.BACK,46.,0,Vector2(.45,.2))
	for i in 95:f.advance(1./120,Vector3.ZERO,Vector3.ZERO)
	check(f.tears>0 and f.strain.count(-2.)==f.tears,"Ruptured beams no longer constrain the cage")
	car.repair()
	check(f.pos==f.rest and f.tears==0 and f.work==0 and absf(extent()-intact)<.001,"Complete structural repair")
	print("Soft collision: %d/%d"%[checks-failures,checks])
	quit(1 if failures else 0)
