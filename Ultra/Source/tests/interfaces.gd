extends SceneTree
# Linux QA. Point XDG_DATA_HOME at a disposable "uisave" directory.
# XDG_DATA_HOME="$PWD/../uisave" godot --headless --fixed-fps 60 --script tests/interfaces.gd -- --test
var g
var tests:=0
var failures:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,what:String) -> void:
	tests+=1
	if not ok:
		failures+=1
		push_error("interfaces: "+what)

func settle(n:int=2) -> void:
	for i in n:await process_frame

func keyboard(code:Key,down:bool) -> void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func press(code:Key,frames:int=1) -> void:
	keyboard(code,true)
	await settle(frames)
	keyboard(code,false)
	await settle(1)

func command(text:String) -> String:
	g.ui.input.text=text
	await press(KEY_ENTER)
	check(g.ui.input.text=="" and g.ui.input.has_focus(),"LineEdit submit "+text)
	return g.ui.console_lines[-1]

func pad(button:JoyButton) -> void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=0
		e.button_index=button
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await settle(2)

func run() -> void:
	if not "--test" in OS.get_cmdline_user_args() or OS.get_environment("XDG_DATA_HOME").simplify_path().get_file()!="uisave":
		printerr("Run with -- --test and disposable XDG_DATA_HOME ending in /uisave")
		quit(2)
		return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await settle(30)
	check(not g.saving and g.v.index==5 and g.v.grounded and g.cam.current,"spawn")
	var orig:=float(g.sky.hour)
	await press(KEY_ESCAPE)
	await settle(6)
	check(paused and g.overlay=="pause" and not g.v.enabled and abs(g.sky.hour-orig)<.001,"pause")
	await press(KEY_ENTER)
	check(not paused and g.overlay=="" and g.v.enabled,"resume")
	for i in 4:
		await press(KEY_C)
		check(g.cam.mode==(i+1)%4,"switch camera %d"%i)
	await press(KEY_F1)
	check(paused and g.overlay=="garage" and g.ui.labels().size()==10 and g.ui.row==5,"F1 roster")
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(g.overlay=="" and not paused and g.v.index==6,"select Trek")
	await press(KEY_TAB)
	await press(KEY_E)
	check(g.ui.tab==1 and is_instance_valid(g.ui.model),"studio")
	for group in [g.ui.CUSTOM,g.ui.UP,g.ui.TUNE]:
		for field in group:
			var previous=g.v.custom[field]
			await press(KEY_RIGHT)
			check(g.v.custom[field]!=previous,"change "+field)
			await press(KEY_DOWN)
		await press(KEY_E)
	var upgraded=g.v.stats(g.v.index,g.v.custom)
	var stock=g.v.stats(g.v.index)
	check(upgraded.power>stock.power and upgraded.mass<stock.mass,"upgrade stats")
	await press(KEY_ESCAPE)
	print("garage: ",g.v.spec.title," ",g.v.custom," tests=",tests," failed=",failures)

	await press(KEY_M)
	check(g.overlay=="map","map overlay")
	var old_cursor:Vector2=g.ui.cursor
	await press(KEY_RIGHT,40)
	check(g.ui.cursor.x>old_cursor.x+300,"move map cursor")
	await press(KEY_ENTER)
	await settle(9)
	check(g.overlay=="" and g.nav.target.is_finite() and g.nav.distance>300 and g.nav.mesh.get_surface_count()>0,"waypoint & route line")
	await press(KEY_X)
	check(g.nav.path.is_empty() and not g.nav.target.is_finite(),"cancel GPS")
	await press(KEY_F2)
	check(g.overlay=="debug_panel" and g.ui.tab==0,"debug open")
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	await settle(6)
	check(g.overlay=="" and g.v.position.distance_to(g.world.pois.mountain)<10.,"debug teleport")
	await press(KEY_F2)
	await press(KEY_E)
	check(g.ui.labels().size()==19,"events list")
	await press(KEY_ENTER)
	await settle(5)
	check(g.overlay=="" and abs(g.nav.distance-140)<10,"start approach")
	await press(KEY_X)
	await press(KEY_F2)
	await press(KEY_E)
	await press(KEY_E)
	for i in 12:
		await press(KEY_RIGHT)
		await press(KEY_DOWN)
	check(g.v.index==7 and g.sky.frozen and g.sky.dynamic and g.sky.state=="cloudy" and g.telemetry and g.fps and not g.speedometer and g.mph and not g.sky.high,"debug settings")
	g.v.damage=.5
	await press(KEY_ENTER)
	check(g.v.damage==0. and not paused,"debug repair")
	await press(KEY_F2)
	await press(KEY_Q)
	for i in g.ui.labels().size():
		await press(KEY_RIGHT)
		await press(KEY_DOWN)
	check(g.nav.assist and not g.v.assists.values().has(true),"assists")
	await press(KEY_ESCAPE)
	print("debug & GPS: tests=",tests," failed=",failures)

	await press(KEY_QUOTELEFT)
	check(paused and g.overlay=="console" and g.ui.input.has_focus(),"console focus")
	check("traffic" in await command("help"),"help")
	check("Solis" in await command("cars"),"list cars")
	for i in 10:
		await command("car %d"%(i+1))
		check(g.v.index==i and g.v._model.body!=null,"numbered switch %d"%i)
	await command("car Trek")
	check(g.v.index==6 and g.v.custom.engine==1,"named switch keep style")
	await command("tp coast")
	check(g.v.position.distance_to(g.world.pois.coast)<10.,"console teleport")
	await command("time 23")
	check(g.sky.hour==23. and g.sky.night,"night")
	for state in ["clear","cloudy","rain","fog","storm"]:
		await command("weather "+state)
		check(state==g.sky.state,"climate "+state)
	await command("traffic 0")
	check(g.traffic.density==0. and g.traffic.active_count()==0,"traffic off")
	await command("traffic 0.8")
	check(abs(g.traffic.density-.8)<.001 and g.traffic.active_count()>0,"traffic on")
	await command("assist abs on")
	await command("speed")
	await command("fps")
	await command("paint ee9912")
	check(g.v.assists.abs and g.speedometer and not g.fps and g.v.custom.paint=="ee9912","assists, HUD and paint commands")
	for cmd in ["repair","reset","respawn"]:
		g.v.damage=.8
		await command(cmd)
		check(g.v.damage==0.,"%s command"%cmd)
	await press(KEY_QUOTELEFT)
	await settle(10)
	check(not paused and g.v.position.distance_to(g.world.pois.coast)<10 and g.v.night and g.v.wet>.9,"return to coast at night")
	print("console: tests=",tests," failed=",failures)

	var here:Vector3=g.v.position
	await press(KEY_P)
	check(paused and g.overlay=="photo" and g.free_cam.current,"open photo")
	var start:Vector3=g.free_cam.position
	var old_focus:float=g.focus
	await press(KEY_W,10)
	await press(KEY_BRACKETRIGHT,5)
	await press(KEY_H)
	await press(KEY_F3)
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	Input.parse_input_event(wheel)
	await settle()
	check(g.free_cam.position.distance_to(start)>1 and g.v.position.is_equal_approx(here),"free camera, frozen player")
	check(g.free_cam.attributes.dof_blur_far_enabled and g.focus>old_focus and g.free_cam.fov<g.cam.fov and g.clean,"DOF, focus, FOV, HUD")
	await press(KEY_P)
	check(not paused and not g.clean and g.cam.current,"photo exit")

	g.events.best["0"]=177.2
	g.events.credits=500
	g.Records.save(g)
	var data:Dictionary=g.Records.read()
	check(data.has("styles") and data.get("credits")==500,"profile written")
	g.events.credits=0
	g.events.best.clear()
	g.swap(9)
	g.teleport("farm")
	g.sky.state="clear"
	g.sky.hour=11
	g.mph=false
	g.Records.apply(g,data)
	await settle(15)
	check(g.v.index==6 and g.v.custom.paint=="ee9912" and g.v.custom.engine==1 and abs(g.v.custom.bias-.1)<.001,"restored garage")
	check(g.v.position.distance_to(here)<8 and g.sky.state=="storm" and g.sky.hour==23. and g.mph and g.v.assists.abs and not g.v.assists.tc,"restored world and HUD")
	check(g.events.credits==500 and g.events.best.get("0")==177.2,"restored records")
	g.Records.save(g)
	var bad:=FileAccess.open(g.Records.PATH,FileAccess.WRITE)
	bad.store_string("{}")
	bad.close()
	check(g.Records.read().get("credits")==500,"profile fallback")
	g.Records.save(g)
	# Exercise the button mappings without requiring a physical controller.
	await pad(JOY_BUTTON_START)
	check(g.overlay=="pause","pad pause")
	await pad(JOY_BUTTON_A)
	check(g.overlay=="","pad resume")
	await pad(JOY_BUTTON_DPAD_UP)
	check(g.overlay=="garage","pad garage")
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(g.ui.row==7 and g.overlay=="garage","pad menu down")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.ui.tab==1,"pad next tab")
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.ui.tab==0,"pad previous tab")
	await pad(JOY_BUTTON_B)
	check(g.overlay=="","pad back")
	await pad(JOY_BUTTON_BACK)
	check(g.overlay=="map","pad map")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(g.overlay=="debug_panel","pad debug")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	check(g.overlay=="photo","pad photo")
	await pad(JOY_BUTTON_B)
	check(g.overlay=="","pad photo exit")
	for test in [[JOY_AXIS_TRIGGER_RIGHT,1.0,"accelerate"],[JOY_AXIS_TRIGGER_LEFT,1.0,"brake"],
				 [JOY_AXIS_LEFT_X,-1.0,"left"],[JOY_AXIS_LEFT_X,1.0,"right"],[JOY_AXIS_RIGHT_X,-1.0,"look_left"],[JOY_AXIS_RIGHT_X,1.0,"look_right"]]:
		var stick:=InputEventJoypadMotion.new()
		stick.device=0
		stick.axis=test[0]
		stick.axis_value=test[1]
		Input.parse_input_event(stick)
		Input.flush_buffered_events()
		await settle()
		check(Input.get_action_strength(test[2])>.95,"pad axis "+test[2])
		stick.axis_value=0
		Input.parse_input_event(stick)
		Input.flush_buffered_events()
		await settle()
	print("INTERFACES ",tests-failures,"/",tests," assertions passed")
	quit(1 if failures else 0)
