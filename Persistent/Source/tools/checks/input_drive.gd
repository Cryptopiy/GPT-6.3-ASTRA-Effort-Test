extends SceneTree
# Hold the actual mapped keys instead of setting pedal variables. Isolate
# the save file while leaving the normal user-input path in _physics_process.
var scene: Linefall
var car: DriveCar
var tests:=0
var failures:=0

func _initialize() -> void:
	drive.call_deferred()

func expect(ok: bool,what: String) -> void:
	tests+=1
	if not ok:
		print("FAIL ",what," speed ",car.speed," gear ",car.gear," brake ",car.brake," lights ",car.shell.light_state)
		failures+=1

func steps(count: int) -> void:
	for k in count:await physics_frame

func key(code: Key,held: bool) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=held
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func axis(code: JoyAxis,value: float) -> void:
	var event:=InputEventJoypadMotion.new()
	event.device=0
	event.axis=code
	event.axis_value=value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)
	await steps(3)

func drive() -> void:
	scene=load("res://scenes/main.tscn").instantiate()
	scene.debug_scripted=true
	root.add_child(scene)
	car=scene.driver
	scene.debug_scripted=false
	scene.weather.weather_auto=false
	scene.weather.cycle=false
	scene.weather.set_hour(14.)
	scene.traffic.set_density(0.)
	await steps(36)
	expect(not scene.profile.is_enabled and not paused,"isolated")
	expect(car.contacts==4 and scene.hud.mode=="drive","free drive")
	expect(not car.shell.headlamps,"day")
	await tap(KEY_L)
	expect(car.shell.headlamps and car.shell.lamps[0].visible,"headlights on")
	await tap(KEY_L)
	expect(not car.shell.headlamps and not car.shell.lamps[0].visible,"headlights off")
	await tap(KEY_L)
	scene.weather.set_hour(22.)
	await steps(6)
	expect(car.lights_mode==0 and car.shell.headlamps,"night auto")
	scene.weather.set_hour(14.)
	await tap(KEY_N)
	expect(scene.profile.prefs.music,"radio")
	await tap(KEY_U)
	expect(car.shell.imperial,"mph")
	await tap(KEY_U)
	await tap(KEY_F3)
	expect(scene.profile.prefs.show_fps,"fps")
	await tap(KEY_F4)
	expect(not scene.hud.show_ui,"hud off")
	await tap(KEY_F4)
	for mode in [1,2,3,0]:
		await tap(KEY_C)
		expect(scene.camera.mode==mode,"camera "+str(mode))
	key(KEY_V,true)
	await steps(40)
	expect(absf(scene.camera.look.x)>2.6,"rear")
	key(KEY_V,false)
	await steps(45)
	expect(absf(scene.camera.look.x)<.15,"return")
	key(KEY_S,true)
	await steps(162)
	expect(car.gear==-1 and car.forward_speed< -1.7 and car.shell.light_state&4!=0 and car.shell.mats.Reverse.emission_energy_multiplier>2.,"reverse lamps")
	key(KEY_S,false)
	await tap(KEY_R)
	await steps(39)
	expect(car.contacts==4 and car.speed<.3,"road reset")
	axis(JOY_AXIS_TRIGGER_RIGHT,.74)
	axis(JOY_AXIS_LEFT_X,-.62)
	await steps(19)
	expect(car.accelerator>.5 and car.accelerator<1. and car.wheel_input<-.22,"analog gas and steering")
	axis(JOY_AXIS_LEFT_X,0.)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	axis(JOY_AXIS_TRIGGER_LEFT,.64)
	await steps(11)
	expect(car.brake_key>.4 and absf(car.wheel_input)<.001 and car.accelerator==0.,"analog brake")
	axis(JOY_AXIS_TRIGGER_LEFT,0.)
	await tap(KEY_R)
	# Use the same point as F2 and the console. W is the only input on the straight.
	scene.hud.console.execute("tp crash")
	await steps(40)
	var start:=car.position
	key(KEY_W,true)
	await steps(337)
	var mid:=car.speed
	expect(mid>14. and car.gear>=2 and car.damage==.0,"W and auto shift")
	key(KEY_W,false)
	key(KEY_S,true)
	await steps(41)
	expect(car.shell.light_state&2!=0 and car.shell.mats.Tail.emission_energy_multiplier>4. and car.speed<mid,"brake lights")
	key(KEY_S,false)
	key(KEY_A,true)
	await steps(9)
	expect(car.wheel_input<-.9 and absf(car.steer)>.01,"left steering")
	key(KEY_A,false)
	key(KEY_D,true)
	key(KEY_SPACE,true)
	await steps(16)
	expect(car.wheel_input>.9 and car.hand>.9,"right and handbrake")
	key(KEY_SPACE,false)
	key(KEY_D,false)
	await tap(KEY_T)
	await steps(37)
	expect(car.position.distance_to(start)<.35 and car.damage==.0,"T new approach")
	key(KEY_W,true)
	for k in 1800:
		await physics_frame
		if car.disabled:break
	key(KEY_W,false)
	await steps(3)
	print("IMPACT from W / kmh ",snappedf(car.impact_speed*3.6,.1)," parts ",car.shell.lost.size()," time scale ",Engine.time_scale," tape ",scene.tape.available)
	expect(car.disabled and car.damage==1. and car.shell.lost.size()>=22,"wreck")
	expect(Engine.time_scale<.5 and scene.cinematic>0.,"slow motion")
	key(KEY_Z,true)
	await steps(49)
	expect(scene.tape.running and car.damage==0. and not car.disabled and car.shell.lost.is_empty(),"reverse damage")
	key(KEY_Z,false)
	await steps(4)
	expect(not car.freeze and not scene.tape.running and not scene.traffic.disabled and is_equal_approx(Engine.time_scale,1.),"release rewind")
	key(KEY_W,true)
	for k in 250:
		await physics_frame
		if car.disabled:break
	key(KEY_W,false)
	expect(car.disabled,"second impact")
	await tap(KEY_F)
	expect(not car.disabled and car.damage==0. and car.shell.lost.is_empty() and Engine.time_scale==1.,"F repair")
	await tap(KEY_T)
	expect(car.position.distance_to(start)<.31,"T repeat")
	print("INPUT TESTS ",tests," FAILURES ",failures)
	scene.debug_scripted=true
	scene.finish()
