extends SceneTree
var car=VehicleBody3D.new()
var frames=0
var peak=0.
var t100=-1.
var start_z=0.
func _initialize():
	var road=StaticBody3D.new()
	var ground=CollisionShape3D.new()
	ground.shape=BoxShape3D.new()
	ground.shape.size=Vector3(100,2,8000)
	road.add_child(ground)
	root.add_child(road)
	road.position.y=-1
	car.mass=1390.
	var hull=CollisionShape3D.new()
	hull.shape=BoxShape3D.new()
	hull.shape.size=Vector3(1.96,.72,4.25)
	hull.position.y=.57
	car.add_child(hull)
	for a in [-1.,1.]:
		for b in [-1.,1.]:
			var wheel=VehicleWheel3D.new()
			wheel.position=Vector3(a*.92,.28,b*1.37)
			wheel.use_as_traction=true
			wheel.use_as_steering=b>0
			wheel.wheel_radius=.354
			wheel.wheel_rest_length=.24
			wheel.suspension_stiffness=46
			wheel.suspension_max_force=10600
			car.add_child(wheel)
	root.add_child(car)
	car.position.y=.5
func _physics_process(_dt):
	frames+=1
	if frames<120:return false
	var v=car.linear_velocity.length()
	peak=maxf(peak,v*3.6)
	if v*3.6>=100 and t100<0:t100=(frames-120)/120.
	if frames<120*16:
		car.engine_force=minf(4030.,644*735.5/maxf(v,16.)/4.)
	elif frames==120*16:
		start_z=car.position.z
		car.engine_force=0
		car.brake=41.
	if frames>120*16 and (frames==120*24 or v<.2):
		print("BUILTIN ",ProjectSettings.get_setting("physics/3d/physics_engine")," t100=",t100," peak=",peak," stop=",absf(car.position.z-start_z)," y=",car.position.y," residual ",v)
		return true
	return false
