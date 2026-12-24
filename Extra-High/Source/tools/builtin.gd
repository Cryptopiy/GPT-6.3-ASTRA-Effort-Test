extends SceneTree
var car: VehicleBody3D
var frame:=0
func shape(o,d):
	var s=CollisionShape3D.new()
	s.shape=BoxShape3D.new()
	s.shape.size=d
	o.add_child(s)
func _initialize():
	var floor_node=StaticBody3D.new()
	shape(floor_node,Vector3(150,.5,4000))
	floor_node.position.y=-.25
	root.add_child(floor_node)
	car=VehicleBody3D.new()
	car.mass=1440
	shape(car,Vector3(1.93,.55,4.55))
	for x in [-.91,.91]:
		for z in [-1.4,1.4]:
			var w=VehicleWheel3D.new()
			w.position=Vector3(x,0,z)
			w.wheel_radius=.36
			w.wheel_rest_length=.28
			w.suspension_stiffness=62
			w.suspension_max_force=21000
			w.use_as_traction=true
			w.use_as_steering=z>0
			car.add_child(w)
	car.position.y=.8
	root.add_child(car)
func _physics_process(delta):
	frame+=1
	if frame>100: car.engine_force=3900
	if frame>900: car.steering=.046
	if frame%200==0:print("BUILTIN ",frame," kph ",car.linear_velocity.length()*3.6," up ",car.basis.y.y)
	return frame>1200
