extends SceneTree
var host: Linefall
var errors:=0
var ran:=0
var fx: RoadEffects
var shots:=false
var prefix:=""
func _initialize() -> void:go.call_deferred()

func verify(test: bool,id: String) -> void:
	ran+=1
	if not test:
		print("FAIL ",id)
		errors+=1

func step(frames: int) -> void:
	for i in frames:await physics_frame

func snap(label: String) -> void:
	if not shots:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("BASE")+"/tests/"+prefix+label+".png")
	print("SHOT ",label," velocity ",host.driver.speed," contacts ",host.driver.contacts," skid ",fx.tracks.count," puffs ",fx.haze.count)

func runout(path: String,pace: float,turn: float,hand: float) -> void:
	var frame:=host.atlas.poi_pose(path)
	host.relocate(frame)
	var car:=host.driver
	car.teleport(frame,-frame.basis.z*pace)
	car.hand=hand
	car.wheel_input=turn
	car.accelerator=.34
	host.camera.recenter()
	await step(41)

func test_fx() -> void:
	await runout("gravel",24.,0.,0.)
	verify(fx.haze.count>0 and fx.dust_count>3 and host.driver.surface==3,"gravel dust")
	verify(fx.tracks.count>4,"gravel tracks")
	await snap("grit")
	await runout("dirt",24.,0.,0.)
	verify(fx.haze.count>0 and host.driver.surface==2,"dirt dust")
	await snap("clay")
	await runout("valley",29.,.66,1.)
	verify(fx.rubber_count>0 and fx.haze.count>=3 and fx.tracks.count>8,"skid")
	await snap("sliding")
	await step(23)
	await snap("drifting")
	host.weather.change_weather(4)
	await runout("valley",25.,0.,0.)
	verify(host.driver.surface==6 and fx.spray_count>5 and fx.rain.active and not fx.rain.lens.visible,"water")
	await snap("puddles")
	host.camera.mode=2
	host.camera.recenter()
	await step(4)
	verify(fx.rain.lens.visible,"windscreen")
	await snap("through")
	host.relocate(host.atlas.roads[0].at(9022.,1,1.45,.065))
	await step(7)
	verify(fx.under_cover and not fx.rain.active and not fx.rain.lens.visible,"dry tunnel")
	verify(fx.haze.count==0 and fx.tracks.count==0,"relocate")
	await snap("protected")
	print("Particles / dust ",fx.dust_count," rubber ",fx.rubber_count," spray ",fx.spray_count)
	host.weather.change_weather(0)
	host.camera.mode=0
	host.jump_to("valley")
	host.driver.accelerator=0.
	await step(4)
	verify(not fx.under_cover and not fx.rain.active,"clear")

func fleet(i: int) -> void:
	host.switch_car(i,host.atlas.poi_pose("valley"))
	var car:=host.driver
	await step(62)
	var name:=car.spec.model
	var prev:=car.global_position
	verify(car.shell.batch.visible and not car.shell.batch.panels.visible and car.shell.batch.mesh.get_surface_count()==1,name+" combined")
	car.shell.set_cockpit(true)
	car.shell.animate(.173,car.spin,car.travel,car.stats.camber,car.spec.redline*.8,50.,3)
	verify(car.shell.nodes.Needle_RPM.rotation.z<.2 and car.shell.readouts[1].text=="180" and car.shell.readouts[2].text=="3",name+" meters")
	car.shell.set_cockpit(false)
	var front:=Vector3(-car.spec.size.x*.264,car.spec.size.y*.391,-car.spec.size.z*.46)
	car.absorb(front,8.866,Vector3.ZERO)
	await step(9)
	var shell:=car.shell
	verify(not shell.batch.visible and shell.batch.panels.visible and shell.nodes.Hood.is_visible_in_tree(),name+" separate")
	verify(car.damage>.059 and car.damage<.239,name+" mild damage")
	verify(shell.nodes.Hood.mesh!=shell.originals.Hood,name+" crumple")
	verify(fx.sparks.count>0 and fx.haze.count>0,name+" sparks and haze")
	car.absorb(front,14.29,Vector3.ZERO)
	await step(9)
	verify(shell.lost.has("Hood") and shell.lost.has("Glass_F") and not shell.nodes.Hood.visible,name+" bonnet")
	verify(fx.glass.count>4,name+" glass")
	var recall:=shell.snapshot()
	car.absorb(Vector3(.494*car.spec.size.x,.61,-.08),15.73,Vector3.ZERO)
	await step(12)
	verify(shell.lost.has("Door_R") and not shell.nodes.Door_R.visible,name+" door")
	verify(not car.disabled and car.damage>.38,name+" partial")
	car.absorb(front*-.94,48.0,Vector3.ZERO)
	await step(32)
	verify(car.disabled and car.damage==1. and not shell.hubs[2].visible,name+" wrecked")
	var wheels:=0
	var panels:=0
	for part in shell.debris:
		if part and is_instance_valid(part) and part.name.begins_with("Loose_Wheel_"):
			if part.get_child(0).get_child_count()==3:wheels+=1
		else:panels+=1
	verify(wheels==4 and panels>=13 and shell.debris.size()<=32,name+" loose parts")
	verify(fx.fire.count>=3 and fx.haze.count>7 and fx.hot.visible,name+" fire")
	car.accelerator=1.
	await step(104)
	var drop:=prev.y-car.position.y
	verify(drop>.082 and drop<.43 and car.speed<.1 and car.rpm<1.,name+" resting on skidplate")
	print("WRECK ",name," / parts ",shell.lost.size()," wheels ",wheels," panels ",panels," height lost ",snappedf(drop,.001)," speed ",snappedf(car.speed,.01)," flames ",fx.fire.count," slivers ",fx.splinters)
	car.accelerator=0.
	host.repair()
	verify(shell.batch.visible and not shell.batch.panels.visible,name+" batching restored")
	verify(fx.fire.count==0 and fx.glass.count==0 and fx.haze.count==0 and not fx.hot.visible,name+" clear")
	verify(shell.lost.is_empty() and shell.debris.is_empty() and shell.hubs[1].visible and shell.nodes.Door_R.visible and shell.nodes.Hood.mesh==shell.originals.Hood,name+" visual repair")
	await step(71)
	verify(car.speed<.32 and absf(car.position.y-prev.y)<.041 and car.contacts==4 and not car.disabled,name+" fixed")
	car.load_damage(recall)
	verify(not shell.batch.visible and shell.batch.panels.visible,name+" damage recovered")
	verify(shell.lost.has("Hood") and shell.hubs[2].visible and not shell.lost.has("Door_R"),name+" restore partial")
	host.repair()

func go() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	host.traffic.set_density(0.)
	host.hud.show_ui=false
	fx=host.effects
	shots=DisplayServer.get_name()!="headless"
	prefix="fx1_"
	await test_fx()
	if not shots:
		for i in 10:await fleet(i)
		await step(1530)
		verify(fx.haze.count+fx.fire.count+fx.glass.count+fx.sparks.count==0,"settled")
		verify(host.find_children("Loose_*","RigidBody3D",true,false).is_empty(),"clean up")
	print("EFFECT CHECKS ",ran," FAILURES ",errors)
	quit(1 if errors>0 else 0)

