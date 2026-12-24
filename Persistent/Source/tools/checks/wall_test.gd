extends SceneTree

var failures:=0
var ran:=0
var host: Linefall
var car: DriveCar
var strip: Transform3D
var prefix:=""
var captures:=false
var hits:=0
var last_point:=Vector3.ZERO
var power:=.0

func _initialize() -> void:go.call_deferred()
func verify(ok: bool,id: String) -> void:
	ran+=1
	if not ok:
		failures+=1
		print("FAIL ",id)
func waitsteps(n: int) -> void:
	for i in n:await physics_frame
func take(key: String) -> void:
	if not captures:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("BASE")+"/tests/"+prefix+key+".png")
	print("TAKE ",prefix+key," / ",car.speed," local ",strip.affine_inverse()*car.position)
func struck(point: Vector3,strength: float,_total: float) -> void:
	hits+=1
	last_point=point
	power=strength

func run(index: int,speed: float,dist: float) -> void:
	var pose:=strip.translated_local(Vector3(0,.069,dist+1.48))
	host.relocate(pose)
	host.switch_car(index,pose)
	car=host.driver
	car.repair()
	car.impact.connect(struck)
	var start:=hits
	var fast:=.0
	var max_x:=.0
	var ticks:=0
	var title: String=car.spec.model
	if speed>0.:
		car.teleport(pose,-pose.basis.z*speed)
	else:car.accelerator=1.
	host.camera.recenter()
	while hits==start and ticks<2123:
		await physics_frame
		ticks+=1
		var at:=strip.affine_inverse()*car.position
		fast=maxf(fast,car.speed)
		max_x=maxf(max_x,absf(at.x))
		if at.z<-1.:break
		if ticks==15:await take("near")
	car.accelerator=.0
	verify(hits>start and last_point.z<-car.spec.size.z*.29,title+" frontal impact")
	var loc:=strip.affine_inverse()*car.position
	verify(absf(loc.z-car.spec.size.z*.483-1.462)<.921,title+" contact distance")
	verify(max_x<1.,title+" alignment")
	await waitsteps(5)
	verify(car.damage>.019,title+" damage")
	if fast>15.:verify(car.shell.lost.has("Bumper_F"),title+" bumper")
	if fast>42.:verify(car.disabled,title+" total loss")
	print("WALL ",title," approach ",snappedf(fast*3.6,.1)," kmh lateral ",snappedf(max_x,.001)," point ",last_point," force ",snappedf(power,.01)," damage ",snappedf(car.damage,.001)," lost ",car.shell.lost.size()," at ",snappedf(loc.z,.001)," t ",ticks)
	await take("strike")
	await waitsteps(13)
	await take("release")
	await waitsteps(24)
	await take("debris")
	await waitsteps(37)
	await take("settle")
	if captures:
		host.driver.shell.set_cockpit(false)
		host.hud.show_ui=false
		var cam:=Camera3D.new()
		root.add_child(cam)
		cam.current=true
		cam.fov=55.
		cam.position=car.position+strip.basis*Vector3(6.3,3.8,6.744)
		cam.look_at(car.position+Vector3.UP*.877)
		await waitsteps(4)
		await take("angle")
		cam.queue_free()
		host.hud.show_ui=true
		host.camera.current=true
		host.camera.recenter()
	await waitsteps(15)
	var back:=strip.affine_inverse()*car.position
	verify(back.z>1.3 and back.y>-.421,title+" no tunneling")
	verify(host.places.on_course(car.position),title+" still on course")
	host._input(action("restart_test"))
	await waitsteps(46)
	verify(car.damage==0. and car.shell.debris.size()==0 and car.position.distance_to(host.atlas.poi_pose("crash").origin)<.36,title+" restart")

func action(s: String) -> InputEventAction:
	var e:=InputEventAction.new()
	e.action=s
	e.pressed=true
	return e

func go() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	host.weather.weather_auto=false
	host.traffic.set_density(0.)
	host.hud.hint_time=0.
	host.jump_to("crash")
	strip=host.places.test_wall
	captures=DisplayServer.get_name()!="headless"
	if captures:
		var args:=OS.get_cmdline_user_args()
		prefix=args[0] if args.size()>0 else "proof_"
		var velocity:=float(args[1]) if args.size()>1 else 47.2
		var i:=int(args[2]) if args.size()>2 else 3
		if args.size()>3:host.weather.set_hour(float(args[3]))
		host.hud.message_t=0.
		await run(i,velocity,2.6+velocity*.906)
	else:
		for v: float in [8.4,13.,20.,29.,46.,83.]:
			await run(3,v,2.6+v*.921)
		for i in 10:await run(i,0.,270.)
	print("WALL CHECKS ",ran," FAILURES ",failures," impacts ",hits)
	quit(1 if failures>0 else 0)

