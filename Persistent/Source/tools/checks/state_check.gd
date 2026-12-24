extends SceneTree

var errors:=0
var ran:=0
var host: Linefall
func _initialize() -> void:
	run.call_deferred()
func wait_for_steps(n: int) -> void:
	for i in n:await physics_frame
func verify(what: bool,id: String) -> void:
	ran+=1
	if not what:
		errors+=1
		print("FAIL ",id)
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	host.traffic.set_density(0.)
	verify(not host.profile.is_enabled,"isolated test")
	await wait_for_steps(70)
	verify(host.driver.contacts==4,"spawn")
	var p:=host.profile
	p.path="user://linefall_state_check.json"
	p.is_enabled=true
	host.switch_car(6,host.driver.transform)
	host.configs[6].paint="aa1122"
	host.configs[6].finish=2
	host.configs[6].stages.engine=3
	host.configs[6].tune.camber=-2.0
	host.driver.refresh(host.configs[6])
	host.jump_to("bridge")
	await wait_for_steps(70)
	host.driver.accelerator=1
	await wait_for_steps(211)
	verify(host.tape.available>1.25,"history inventory")
	var original:=host.driver.global_position
	host.driver.absorb(Vector3(-.87,.45,-1.844),16.9,host.driver.linear_velocity)
	await wait_for_steps(27)
	var damage:=host.driver.damage
	print("Damage ratio ",damage," / missing ",host.driver.shell.lost)
	verify(damage>.1 and host.driver.shell.lost.size()>2,"impact")
	host.weather.set_hour(21.33)
	host.weather.change_weather(4)
	host.camera.mode=2
	p.assists.esc=false
	p.best={"sample":355.8}
	p.credits=1485
	p.photos={"clifflens":true}
	p.collected={"lido":true}
	p.purchased={"cobalt":true}
	host.nav.plot(host.driver.position,host.atlas.poi_pose("mountain").origin,"mountain")
	host.set_volume(.465)
	verify(host.save_game(),"write")
	var saved_pos:=host.driver.position
	var compare:=host.driver.shell.lost.size()
	var path:=p.path
	p.credits=99
	verify(host.save_game(),"rewrite")
	var readback:=RoadProfile.new()
	readback.path=path
	readback.initialize()
	verify(readback.restored and readback.credits==99,"replacement")
	var broken:=FileAccess.open(path,FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	var loaded:=RoadProfile.new()
	loaded.path=path
	loaded.initialize()
	verify(loaded.restored and loaded.credits==1485,"recover backup")
	verify(loaded.photos.has("clifflens") and loaded.collected.has("lido") and loaded.purchased.has("cobalt"),"collections")
	verify(absf(loaded.best.sample-355.8)<.0001,"score")
	verify(loaded.index==6 and loaded.configs[6].paint=="aa1122" and loaded.configs[6].finish==2 and loaded.configs[6].stages.engine==3 and loaded.configs[6].tune.camber==-2.,"garage")
	verify(loaded.prefs.camera==2 and loaded.prefs.weather==4 and absf(loaded.prefs.hour-21.33)<.001 and not loaded.assists.esc and absf(loaded.prefs.volume-.465)<.001,"settings")
	verify(loaded.location.distance_to(saved_pos)<.01 and loaded.destination.distance_to(host.nav.destination)<.01,"world")
	var spawn:=loaded.spawn(host.atlas)
	verify(spawn.origin.distance_to(saved_pos)<.5,"bridge")
	verify(host.tape.start(host.driver),"rewind")
	for i in 41:host.tape.scrub(.01,host.driver)
	host.stop_rewind()
	verify(host.driver.position.distance_to(original)>4 and host.driver.damage==0,"reverse damage")
	host.driver.load_damage(loaded.damage_map[host.driver.spec.model])
	verify(absf(host.driver.damage-damage)<.0001 and host.driver.shell.lost.size()==compare,"restore dents")
	host.driver.absorb(Vector3(.34,.44,2.23),50.,Vector3.ZERO)
	await wait_for_steps(3)
	var wreck:=host.driver.shell.snapshot()
	verify(host.driver.disabled and host.driver.damage>=1.,"destroyed")
	host.switch_car(8,spawn)
	host.switch_car(6,spawn)
	verify(host.driver.disabled and host.driver.shell.lost.size()>=21 and not host.driver.shell.hubs[0].visible,"wreck retained")
	host.reset_car()
	await wait_for_steps(50)
	verify(not host.driver.disabled and host.driver.damage==0 and host.driver.shell.lost.is_empty() and host.driver.shell.hubs[0].visible,"repair and reset")
	var bad:={"version":1,"car":99,"location":["hello",1,0,1,0,2],"settings":{"scale":66},"garage":[{"paint":"No_colour","stages":{"aero":992}}]}
	var noisy:=FileAccess.open(path,FileAccess.WRITE)
	noisy.store_string(JSON.stringify(bad))
	noisy.close()
	var safety:=RoadProfile.new()
	safety.path=path
	safety.initialize()
	verify(safety.index==9 and not safety.loaded_position and safety.prefs.scale==1. and safety.configs[0].stages.aero==3,"bad values")
	host.profile.is_enabled=false
	print("STATE CHECKS ",ran," FAILURES ",errors," WRECK PANELS ",wreck.lost.size())
	quit(1 if errors>0 else 0)

