extends SceneTree
var host: Linefall
var ui
var total:=0
var fails:=0
var entries:=0
var console: DriveCommands
func _initialize() -> void:run.call_deferred()
func check(cond: bool,note: String) -> void:
	total+=1
	if not cond:
		fails+=1
		print("FAIL ",note," at ",ui.mode," ",ui.page," ",ui.cursor)
func press(code: Key,unicode:=0) -> void:
	for down: bool in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.physical_keycode=code
		k.unicode=unicode
		k.pressed=down
		Input.parse_input_event(k)
		Input.flush_buffered_events()
	await process_frame
func pad(code: JoyButton) -> void:
	for down: bool in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.button_index=code
		e.pressed=down
		e.device=0
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await process_frame
func text(value: String) -> void:
	for i in value.length():
		var c:=value[i]
		await press(c.to_upper().unicode_at(0),c.unicode_at(0))
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	ui=host.hud
	console=ui.console
	for i in 5:await process_frame
	await press(KEY_QUOTELEFT)
	check(ui.mode=="console" and paused and console.input.visible,"tilde")
	await text("car 1")
	print("GUI text ",console.input.text)
	check(console.input.text=="car 1","text input")
	await press(KEY_ENTER)
	check(host.driver.index==0 and ui.mode=="console","submit while paused")
	await press(KEY_UP)
	check(console.input.text=="car 1","history")
	await press(KEY_F10)
	check(ui.mode=="drive" and not paused,"close")
	await press(KEY_TAB)
	check(ui.mode=="garage" and paused,"Tab")
	check(ui.workshop.i==0 and host.camera.orbit,"turntable")
	for i in 10:
		check(ui.workshop.i==i and ui.workshop.hall.car.car==Catalog.cars[i],"preview "+str(i))
		await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_E)
	check(ui.page==1,"style")
	var config:=host.configs[1]
	var before:=str(config.paint)
	await press(KEY_RIGHT)
	check(before!=config.paint and ui.workshop.hall.car.original_color==Color(config.paint),"color")
	for i in 4:
		await press(KEY_DOWN)
		await press(KEY_RIGHT)
	check(config.finish==1 and config.style==1 and config.stripe and config.rim==1,"visual")
	await press(KEY_DOWN)
	await press(KEY_SPACE)
	check(not host.profile.purchased.has("80dffa"),"cannot buy yet")
	host.profile.credits=2900
	await press(KEY_SPACE)
	check(host.profile.credits==1650 and host.profile.purchased.has("80dffa"),"credits")
	await press(KEY_SPACE)
	check(host.profile.credits==1650,"use purchased paint")
	await press(KEY_E)
	for i in 6:
		await press(KEY_RIGHT)
		await press(KEY_RIGHT)
		await press(KEY_RIGHT)
		check(config.stages[Catalog.UPGRADES[i]]==3,"upgrade "+str(i))
		await press(KEY_DOWN)
	await press(KEY_E)
	for i in 8:
		await press(KEY_RIGHT)
		var t:=Catalog.tunes[i]
		check(config.tune[t.key]!=t.standard,"tune "+t.key)
		await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(host.driver.index==1 and not host.camera.orbit and not paused and ui.mode=="drive","select")
	var stats:=host.driver.stats
	var base:=Catalog.computed(1,Catalog.standard(1))
	check(stats.kw>base.kw and stats.mass<base.mass and stats.brake>base.brake and stats.spring!=base.spring and stats.df>base.df and stats.grip>base.grip,"upgrade stats")
	await press(KEY_F2)
	check(ui.mode=="debug" and ui.panel.list.size()>=18,"debug")
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(host.region==2 and not paused,"canyon teleport")
	await press(KEY_F2)
	await press(KEY_E)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(host.driver.index==2,"debug car")
	await press(KEY_F2)
	await press(KEY_E)
	await press(KEY_E)
	await press(KEY_RIGHT)
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_RIGHT)
	check(host.weather.weather_id==1 and is_equal_approx(host.weather.hour,16.72),"time weather")
	await press(KEY_E)
	for k: String in Catalog.ASSISTS:
		await press(KEY_ENTER)
		check(not host.driver.assists[k],"assist "+k)
		await press(KEY_DOWN)
	await press(KEY_E)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(host.profile.prefs.telemetry,"telemetry")
	await press(KEY_ESCAPE)
	check(not paused,"resume")
	await press(KEY_M)
	check(ui.mode=="map" and ui.mapview.filtered.size()==37,"map")
	await press(KEY_E)
	await press(KEY_E)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(host.nav.destination!=null and host.nav.remaining>0. and host.nav.points.size()>5,"GPS")
	await press(KEY_X)
	check(host.nav.destination==null,"clear")
	await press(KEY_T)
	check(ui.mode=="drive" and not paused,"map teleport")
	await press(KEY_P)
	check(loaded_photo(),"photo")
	for i in 4:await press(KEY_UP)
	await press(KEY_RIGHT)
	check(host.camera.photo_blur>0,"focus")
	await press(KEY_F4)
	check(not ui.photo.shown,"photo UI")
	await press(KEY_ESCAPE)
	check(not paused and not host.camera.photo,"photo exit")
	await press(KEY_ESCAPE)
	check(paused and ui.mode=="pause","pause")
	await press(KEY_UP)
	await press(KEY_ENTER)
	check(ui.mode=="exit","exit confirm")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check(not paused,"decline exit")
	await pad(JOY_BUTTON_BACK)
	check(ui.mode=="garage","pad garage")
	var last: int=ui.cursor
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	check(host.driver.index==posmod(last+1,10) and not paused,"pad select")
	await pad(JOY_BUTTON_START)
	check(paused,"pad pause")
	await pad(JOY_BUTTON_B)
	check(not paused,"pad resume")
	host.jump_to("sprint")
	host.events.start(host.events.entrances.sprint,29.)
	await pad(JOY_BUTTON_START)
	check(ui.retry_available() and ui.mode=="pause","pause event actions")
	await pad(JOY_BUTTON_X)
	check(not paused and not host.events.active and host.events.can_retry(),"pad abandon")
	await pad(JOY_BUTTON_START)
	await pad(JOY_BUTTON_Y)
	check(not paused and not host.events.can_retry() and host.driver.position.distance_to(host.events.approach("sprint",181.).origin)<.5,"pad retry")
	host.events.start(host.events.entrances.sprint,29.)
	await press(KEY_ESCAPE)
	await press(KEY_T)
	check(not paused and not host.events.active and not host.events.can_retry(),"keyboard restart in pause")
	host.jump_to("crash")
	host.driver.damage=.4
	await pad(JOY_BUTTON_START)
	await pad(JOY_BUTTON_Y)
	check(not paused and host.driver.damage==0. and host.places.on_course(host.driver.position),"pad restart crash")
	await press(KEY_F10)
	check(ui.mode=="console","console")
	test_commands()
	await press(KEY_QUOTELEFT)
	check(not paused and not ui.console.input.visible,"console hide")
	for i in 8:await physics_frame
	print("UI TESTS ",total," FAILED ",fails," commands ",entries)
	quit(1 if fails>0 else 0)

func loaded_photo() -> bool:
	return paused and ui.mode=="photo" and host.camera.photo and host.weather.time_hold

func cmd(line: String) -> String:
	entries+=1
	return console.execute(line)
func test_commands() -> void:
	check(cmd("help").contains("weather") and cmd("cars").contains("Lido"),"console lists")
	for j in 10:
		cmd("car "+str(j+1))
		check(host.driver.index==j and host.driver.shell.wheels.size()==4,"console "+str(j))
	cmd("car riva")
	check(host.driver.index==6,"case-insensitive")
	cmd("сфк 8")
	check(host.driver.index==7,"Cyrillic layout")
	cmd("paint #1234ab")
	check(host.configs[7].paint=="1234ab","paint hex")
	cmd("paint gold")
	check(host.configs[7].paint=="d7a854","named color")
	cmd("traffic 0")
	check(host.traffic.active==0,"traffic off")
	cmd("traffic 0.7")
	check(is_equal_approx(host.traffic.density,.7),"traffic density")
	for k: String in RoadAtlas.POI:
		cmd("tp "+k)
		check(host.driver.position.distance_to(host.atlas.poi_pose(k).origin)<.02,"tp "+k)
	for k: String in host.events.by_id:
		cmd("tp "+k)
		check(host.driver.position.distance_to(host.events.approach(k,181.).origin)<.02,"tp event "+k)
	cmd("tp sea")
	check(host.driver.position.distance_to(host.atlas.poi_pose("coast").origin)<.02,"tp alias sea")
	for j in 5:
		cmd("weather "+Catalog.WEATHER[j])
		check(host.weather.weather_id==j and host.weather.grip==Catalog.weather[j].grip,"weather "+str(j))
	cmd("time 23.5")
	check(host.weather.dark and host.weather.clock_text()=="23:30","dark")
	cmd("speed off")
	cmd("fps on")
	check(not host.profile.prefs.speed and host.profile.prefs.show_fps,"HUD flags")
	for k: String in host.driver.assists:
		cmd("assist "+k+" on")
		check(host.driver.assists[k],"console assist "+k)
	cmd("tp valley")
	cmd("gps coast")
	check(host.nav.remaining>0,"console route")
	cmd("gps clear")
	check(host.nav.destination==null,"console clear")
	cmd("respawn")
	cmd("reset")
	host.driver.damage=.82
	cmd("repair")
	check(host.driver.damage==0,"console repair")
	cmd("car 23")
	cmd("traffic 99")
	cmd("time xyz")
	cmd("weather wd")
	check(host.driver.index==7 and host.traffic.density==.7 and host.weather.weather_id==4,"bad input")

