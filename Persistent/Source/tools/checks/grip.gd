extends SceneTree
# Measure tires on a common flat surface. No player save data and no graphics required.
var car:DriveCar
var tests:=0
var fails:=0
var flags:=0
var spin:=0.
var skid:=.0
var output:Dictionary={}
func _initialize()->void:run.call_deferred()
func check(ok:bool,id:String)->void:
	tests+=1
	if not ok:
		fails+=1
		print("FAIL ",id)
func boot()->void:
	Catalog.boot()
	var surface:=StaticBody3D.new()
	surface.set_meta("surface",0)
	var shape:=CollisionShape3D.new()
	var pad:=BoxShape3D.new()
	pad.size=Vector3(400.,2.,900.)
	shape.shape=pad
	surface.add_child(shape)
	surface.position.y=-1.
	root.add_child(surface)
func reset(floor_id:int=0,sky:=0,v:=Vector3.ZERO,omega:=Vector3.ZERO,parts:Dictionary={})->void:
	if car:car.free()
	car=DriveCar.new()
	root.add_child(car)
	var cfg:=Catalog.standard(3)
	for k:String in parts:cfg.stages[k]=parts[k]
	car.initialize(3,cfg,false)
	car.debug_floor=floor_id
	car.grip_weather=Catalog.weather[sky].grip
	car.wetness=1. if sky==4 else (.8 if sky==2 else 0.)
	car.teleport(Transform3D(Basis.IDENTITY,Vector3.UP*.014),v,omega)
	flags=0
	spin=.0
	skid=.0
func tick(n:int,stop:=false)->void:
	for j in n:
		await physics_frame
		flags|=car.assist_active
		spin=maxf(spin,car.drive_spin)
		skid=maxf(skid,car.slip)
		if stop and j>=4 and car.speed<.18:return
func halt(id:String,floor_id:int=0,sky:=0,abs_on:=true,parts:Dictionary={})->float:
	reset(floor_id,sky,Vector3.FORWARD*(100./3.6),Vector3.ZERO,parts)
	car.assists.abs=abs_on
	car.brake_key=1.
	await tick(1250,true)
	var d:=absf(car.position.z)
	check(car.speed<.24 and d>13. and d<127.,id+" stopped")
	check(car.surface==(6 if floor_id==0 and sky in [2,4] else floor_id),id+" road")
	check(abs_on or not (flags&1),id+" disabled ABS")
	output[id]=snappedf(d,.01)
	print("STOP ",id," m %.2f grip %.3f flags %d slip %.2f"%[d,car.traction,flags,skid])
	return d
func run()->void:
	boot()
	for j in 7:
		await halt(Catalog.SURFACES[j],j)
	var rain:=await halt("rain",0,2)
	var storm:=await halt("storm",0,4)
	check(flags&1==1,"ABS intervention")
	var locked:=await halt("storm_abs_off",0,4,false)
	check(locked>storm and skid>.24,"locked wheels")
	check(output.asphalt<output.wet and output.wet<rain and rain<storm,"weather")
	check(output.gravel>output.asphalt and output.grass>output.asphalt and output.sand>output.asphalt and output.dirt>output.asphalt,"ground variation")
	var modified:=await halt("tuned",0,0,true,{"tires":3,"brakes":3,"weight":3})
	check(modified<output.asphalt,"upgraded stopping")
	for enabled:bool in [true,false]:
		reset(5)
		car.assists.tcs=enabled
		car.accelerator=1.
		await tick(352)
		print("SAND TCS ",enabled," kmh %.2f spin %.2f flags %d"%[car.speed*3.6,spin,flags])
		check((flags&2!=0)==enabled and (spin<.1 if enabled else spin>1.),"traction control")
		reset(0,0,Vector3(8.,0.,-23.),Vector3(0.,1.35,0.))
		car.assists.steer=enabled
		car.assists.esc=enabled
		await tick(11)
		print("YAW ESC ",enabled," steer %.3f spin %.3f flags %d"%[car.steer,car.angular_velocity.y,flags])
		check((flags&4!=0)==enabled,"stability control")
		check((absf(car.steer)>.01)==enabled,"countersteering")
	reset()
	car.brake_key=1.
	await tick(160)
	check(car.gear<0 and car.forward_speed< -1.75,"automatic reverse")
	car.brake_key=0.
	car.accelerator=1.
	await tick(260)
	check(car.gear>=1 and car.forward_speed>3.5,"forward after reversing")
	reset()
	car.assists.auto=false
	car.shift(1)
	await tick(16)
	check(car.gear==2,"manual second")
	car.shift(-1)
	await tick(16)
	car.shift(-1)
	await tick(16)
	check(car.gear==-1,"manual reverse")
	reset(0,0,Vector3.FORWARD*25.)
	var start:=car.gear
	car.assists.auto=false
	for j in start:
		car.shift(-1)
		await tick(16)
	check(car.gear==1 and car.forward_speed>10.,"reject reverse at speed")
	print("GRIP CHECKS ",tests," FAILURES ",fails)
	car.free()
	quit(1 if fails else 0)
