extends SceneTree
var host: Linefall
var cam:=Camera3D.new()
var car: DriveCar
var title: String
var frame:=0
func _initialize() -> void:go.call_deferred()
func take(key: String,relative: Vector3,target: Vector3=Vector3(0,.53,0),wait:=3) -> void:
	cam.position=car.global_transform*relative
	cam.look_at(car.global_transform*target)
	for i in wait:await process_frame
	await RenderingServer.frame_post_draw
	var name:=title+key
	root.get_texture().get_image().save_png(OS.get_environment("BASE")+"/tests/"+name+".png")
	print("SNAP ",name," damage ",snappedf(car.damage,.01)," lost ",car.shell.lost.size()," contacts ",car.contacts," debris ",car.shell.debris.size()," elev ",car.position.y)
func go() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	host.traffic.set_density(0.)
	host.hud.show_ui=false
	root.add_child(cam)
	cam.fov=52.
	cam.current=true
	var args:=OS.get_cmdline_user_args()
	title=args[0] if args.size()>0 else "crash"
	var id:=int(args[1]) if args.size()>1 else 3
	host.switch_car(id,host.atlas.roads[1].at(1881.,1,3.5,.068))
	car=host.driver
	var ahead:=Vector3(-4.793,2.178,-5.962)
	var behind:=Vector3(4.754,2.613,6.134)
	var front:=Vector3(-.761,.625,-car.spec.size.z*.474)
	var scale:=car.spec.size.z/4.48
	for k in 16:await physics_frame
	await take("whole",ahead*scale)
	car.absorb(front,8.3,car.linear_velocity)
	await take("dent",ahead*scale)
	car.absorb(front*.981,9.5,car.linear_velocity)
	await take("open",ahead*scale)
	for k in 12:await physics_frame
	await take("bonnet",ahead*scale)
	car.absorb(Vector3(car.spec.size.x*.451,.756,.192),14.91,car.linear_velocity)
	await take("door",behind*scale)
	car.absorb(Vector3(.286,.617,car.spec.size.z*.483),12.6,car.linear_velocity)
	await take("rear",behind*scale)
	car.absorb(Vector3(.003,.417,-car.spec.size.z*.47),28.,car.linear_velocity)
	await take("shred",Vector3(-4.997,3.081,7.98)*scale)
	await take("wreck",Vector3(-5.197,2.281,6.341)*scale,Vector3(0,.63,0),15)
	await take("fire",Vector3(-4.585,2.145,-6.941)*scale,Vector3(0,.787,0),21)
	cam.current=false
	host.camera.current=true
	host.camera.recenter()
	host.hud.show_ui=true
	await take("hud",behind*scale)
	host.repair()
	await take("fix",behind*scale)
	host.finish()
