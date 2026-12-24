extends SceneTree
const Driver=preload("res://code/driver.gd")
var car
var native:VehicleBody3D
var tick:=0
var accel:=0.
var vmax:=0.
var drift:=0.
var start:=0.
var brake:=0.
var dirt:=0.
var circle:=0.
var air:=0
var minimum:=1.0
var idx:=5
var tests:=[5,0,1,2,3,4,6,7,8,9]
var bench:=true
func box(body,pos,sz):
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=sz
	c.position=pos
	body.add_child(c)
func _initialize():
	start_test.call_deferred()
func start_test():
	var floorbody=StaticBody3D.new()
	box(floorbody,Vector3(0,-1,0),Vector3(20000,2,20000))
	root.add_child(floorbody)
	car=Driver.new()
	root.add_child(car)
	load_car()
	native=VehicleBody3D.new()
	native.position=Vector3(12,.48,0)
	native.mass=1435
	box(native,Vector3(0,.42,0),Vector3(1.95,.71,4.5))
	for s in [-1,1]:
		for t in [-1,1]:
			var w=VehicleWheel3D.new()
			w.position=Vector3(s*.933,.25,t*1.407)
			w.wheel_radius=.357
			w.wheel_rest_length=.19
			w.suspension_stiffness=48
			w.suspension_travel=.25
			w.suspension_max_force=11500
			w.use_as_traction=true
			w.use_as_steering=t<0
			native.add_child(w)
	root.add_child(native)
func load_car():
	idx=tests.pop_front()
	var d=load("res://data/car"+str(idx)+".tres").data
	car.mount(d,Driver.factory(d))
	car.input=Vector3.ZERO
	car.surface=0
	car.place(Transform3D(Basis(),Vector3(0,.089,0)))
	tick=0
	accel=0
	start=0
	vmax=0
	brake=0
	drift=0
	dirt=0
	circle=0
	air=0
	minimum=1
func _physics_process(dt):
	if not car:return false
	tick+=1
	if tick%8==0:OS.delay_usec(750)
	if tick<65:return false
	var t=tick-65
	if t==0:
		car.input=Vector3(0,1,0)
		if bench:native.engine_force=4800
	var sp=car.speed*3.6
	if t<4500:
		if sp>=100 and accel==0:accel=t*.01
		vmax=maxf(sp,vmax)
		drift=maxf(drift,absf(car.position.x))
		if bench and t in [300,600,1200,2400,4400]:print("ab ",t, "  Jolt custom ",snapped(sp,.1)," km/h native ",snapped(native.linear_velocity.length()*3.6,.1)," km/h custom y ",car.position.y," contact ",car.grounded," yaw ",car.rotation.y)
	elif t==4500:
		car.input=Vector3(0,0,1)
	elif t<5900:
		if sp<100 and start==0:start=car.position.z
		if sp<1 and brake==0:brake=start-car.position.z
	elif t==5900:
		if bench:native.queue_free()
		bench=false
		spinup(0,Vector3(0,0,-14))
		car.input=Vector3(.64,.13,0)
	elif t<6500:
		if t>6100:circle=maxf(circle,absf(car.angular_velocity.y*car.fwd)/9.81)
	elif t==6500:
		car.surface=3
		car.input=Vector3(0,1,0)
		spinup(0,Vector3.ZERO)
	elif t==6900:
		dirt=sp
		car.surface=0
		spinup(3,Vector3(0,3,-41))
		car.input=Vector3.ZERO
	elif t<7200:
		if car.grounded==0:air+=1
		minimum=minf(minimum,car.basis.y.y)
	else:
		print("RESULT %s | %.2f | %.1f | %.1f | %.2f | %.2f | %.1f | %.2f | %.3f | %.3f" % [car.spec.title,accel,vmax,brake,circle,drift,dirt,air*.01,minimum,car.position.y])
		if tests.is_empty():return true
		load_car()
	return false
func spinup(h,v):
	car.gear=1
	car.place(Transform3D(Basis(),Vector3(0,h+.032,0)),v)
