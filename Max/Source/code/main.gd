extends Node3D
const Net=preload("res://code/network.gd")
const Land=preload("res://code/land.gd")
const Driver=preload("res://code/driver.gd")
const Keys=preload("res://code/keys.gd")
var car:=Driver.new()
var net:=Net.new()
var land:=Land.new()
var cam:=preload("res://code/camera.gd").new()
var climate:=preload("res://code/season.gd").new()
var traffic:=preload("res://code/traffic.gd").new()
var events:=preload("res://code/events.gd").new()
var hud
var fx
var pair:=Vector2i(0,42)
var garage:Array=[]
var kits:Array=[]
var current:=5
var menu:=""
var hide_ui:=false
var mph:=false
var speedometer:=true
var telemetry:=false
var sound:=true
var hud_time:=0.
var zone_id:=-1
var region_flash:=0.
var autosave:=0.
var history:=[]
var rewinding:=false
var h_tick:=0
var notice:=""
var detail:=""
var delay:=0.
var savename:="user://profile.json"
var screenshot_busy:=false
var test:=false
var headless:=false
var leaving:=false
var free_input:=true
var frozen_velocity:=Vector3.ZERO
var frozen_spin:=Vector3.ZERO
var hold:=0.
var laps_time:=0.
var time_samples:=[]
var fps_average:=0.
var notice_color:=Color.WHITE
var last_nav:=Vector2i(0,42)
func _ready()->void:
	Keys.bind()
	get_tree().auto_accept_quit=false
	process_mode=Node.PROCESS_MODE_ALWAYS
	headless=DisplayServer.get_name()=="headless"
	test="--qa" in OS.get_cmdline_user_args() or headless
	if test:savename="user://test-profile.json"
	for j in 10:
		var spec:Dictionary=load("res://data/car%d.tres"%j).data
		garage.append(spec)
		kits.append(Driver.factory(spec))
	add_child(land)
	add_child(car)
	add_child(cam)
	add_child(climate)
	add_child(traffic)
	add_child(events)
	var start:=load_game()
	if "--low" in OS.get_cmdline_user_args():climate.quality=0
	land.start(net,start.origin)
	climate.start()
	traffic.start(net,land)
	events.start(self)
	car.mount(garage[current],kits[current])
	car.place(start)
	pair=net.near(start.origin)
	last_nav=pair
	var ui:=CanvasLayer.new()
	add_child(ui)
	hud=load("res://code/hud.gd").new()
	hud.g=self
	ui.add_child(hud)
	fx=load("res://code/effects.gd").new()
	add_child(fx)
	fx.start(self)
	car.crashed.connect(on_crash)
	cam.follow(.01,car,false)
	traffic.update(.01,car,pair,cam,false)
	print("SKYLANE | %s | %s | traffic %d | %s"%[car.spec.title,pair,traffic.active,RenderingServer.get_current_rendering_method()])
	if test and "--test-exit" in OS.get_cmdline_user_args():qa_close()
	var args:=OS.get_cmdline_user_args()
	if not headless and test and ("--graphics-views" in args or "--graphics-bench" in args):
		var audit:=preload("res://code/graphics_qa.gd").new()
		add_child(audit)
		audit.begin.call_deferred(self,"--graphics-bench" in args)
func on_crash(at:Vector3,force:float,final:bool,detached:int)->void:
	fx.burst(at,force,detached)
	if final:
		events.clear()
		region_flash=0
		delay=0
		if cam.mode!=0:cam.change(0)

func qa_close()->void:
	for i in 15:await get_tree().process_frame
	print("QA controlled exit. RPM ",car.rpm," contact ",car.grounded," sound layers ",fx.voices.size())
	shutdown()
func load_game(force:=false)->Transform3D:
	var base:=net.pose(0,42)
	if not FileAccess.file_exists(savename) or (test and not force):return base
	var p=JSON.parse_string(FileAccess.get_file_as_string(savename))
	if not p is Dictionary or p.get("version",0)!=1:return base
	current=clampi(int(p.get("car",5)),0,9)
	if p.get("kits",[]).size()==10:
		for i in 10:
			var k:Dictionary=p.kits[i]
			if k.get("up",[]).size()==6 and k.get("tune",[]).size()==8:kits[i].merge(k,true)
	car.assist.merge(p.get("assist",{}),true)
	climate.hour=fposmod(p.get("time",15.65),24.)
	climate.weather=clampi(p.get("weather",0),0,4)
	climate.quality=clampi(p.get("quality",1),0,2)
	climate.locked=p.get("locked",false)
	traffic.density=clampf(p.get("density",.67),0,1)
	events.best=p.get("best",{})
	events.pearl=p.get("pearl",false)
	events.bonus=p.get("bonus",false)
	events.money=p.get("credits",0)
	mph=p.get("mph",false)
	sound=p.get("sound",true)
	cam.mode=clampi(p.get("camera",0),0,3)
	var a:Array=p.get("position",[])
	if a.size()==4:
		var v:=Vector3(a[0],a[1],a[2])
		if v.is_finite() and absf(v.x)<2030 and absf(v.z)<2030 and v.y>0:
			var q:=net.near(v)
			var r:=net.pose(q.x,q.y)
			if v.distance_to(r.origin)<10:
				var b:=r.basis.rotated(r.basis.y,wrapf(a[3]-r.basis.get_euler().y,-PI,PI))
				return Transform3D(b,v+Vector3.UP*.12)
			v.y=net.ground(v.x,v.z)+.39
			if v.y>1.:return Transform3D(Basis(Vector3.UP,a[3]),v)
	return base
func save_game()->void:
	if not car or car.spec.is_empty():return
	var v:=car.position
	if car.grounded<2 or car.basis.y.y<.5 or v.y<.3:v=net.at(pair.x,pair.y,2.77)
	var state:={"version":1,"car":current,"kits":kits,"time":climate.hour,"weather":climate.weather,"quality":climate.quality,"locked":climate.locked,"camera":cam.mode,"mph":mph,"sound":sound,"assist":car.assist,"density":traffic.density,"credits":events.money,"best":events.best,"pearl":events.pearl,"bonus":events.bonus,"position":[v.x,v.y,v.z,car.rotation.y]}
	var f:=FileAccess.open(savename+".tmp",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state))
		f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(savename+".tmp"),ProjectSettings.globalize_path(savename))
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:shutdown()
func shutdown()->void:
	if leaving:return
	leaving=true
	save_game()
	# Let the mixer consume queued stops before Godot releases the driver.
	if fx:fx.silence()
	var drain_until:=Time.get_ticks_msec()+130
	if climate.reflection:
		climate.reflection.free()
		climate.reflection=null
	get_tree().paused=true
	for i in 3:await get_tree().process_frame
	await get_tree().create_timer(.08,true,false,true).timeout
	# Fixed-step and offline runs can finish before the real audio buffer drains.
	var left:=drain_until-Time.get_ticks_msec()
	if left>0:OS.delay_msec(left)
	get_tree().quit()
func tell(a:String,b:="")->void:
	notice=a
	detail=b
	delay=3.28
func swap(index:int)->void:
	current=clampi(index,0,9)
	var where:=car.transform
	car.mount(garage[current],kits[current])
	if fx:fx.clear_crash()
	history.clear()
	events.clear()
	frozen_velocity=Vector3.ZERO
	frozen_spin=Vector3.ZERO
	car.place(where)
	cam.snap=true
	tell(car.spec.title,car.spec.role+"     /     "+car.spec.rank)
func teleport(to:Vector2i,offset:=2.68)->void:
	pair=to
	var t:=net.pose(to.x,to.y,offset)
	if net.chunk(t.origin)!=net.chunk(car.position):land.stream(t.origin,true)
	car.place(t)
	car.repair()
	if fx:fx.clear_crash()
	frozen_velocity=Vector3.ZERO
	frozen_spin=Vector3.ZERO
	events.clear()
	traffic.clear()
	history.clear()
	cam.snap=true
	if events.waypoint.x>=0:events.navigate(events.waypoint)
	tell(net.roads[to.x].name,"ТОЧКА СТАРТА")
func open(name0:String)->void:
	if menu==name0:name0=""
	if menu=="" and name0!="":
		frozen_velocity=car.linear_velocity
		frozen_spin=car.angular_velocity
	if menu=="photo":cam.toggle_photo(false)
	if menu=="console":hud.console.release_focus()
	menu=name0
	var paused:=menu!=""
	get_tree().paused=paused
	car.process_mode=Node.PROCESS_MODE_PAUSABLE
	traffic.process_mode=Node.PROCESS_MODE_PAUSABLE
	climate.process_mode=Node.PROCESS_MODE_PAUSABLE
	fx.process_mode=Node.PROCESS_MODE_PAUSABLE
	hud.console.visible=menu=="console"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if menu=="photo":cam.follow(.01,car,false);cam.toggle_photo(true)
	if menu=="console":
		hud.console.clear()
		hud.console.grab_focus.call_deferred()
	if menu=="garage":hud.tab=0;hud.row=current;cam.yaw_offset=0.
	if menu in ["pause","debug"]:hud.row=0
	if menu=="map":hud.cursor=Vector2(car.position.x,car.position.z)
	if not paused:
		cam.snap=true
		car.linear_velocity=frozen_velocity
		car.angular_velocity=frozen_spin
		save_game()
	hud.queue_redraw()
func _input(ev:InputEvent)->void:
	if leaving or not hud:return
	if ev is InputEventMouseMotion and Input.is_action_pressed("look") and menu in ["","photo"]:
		cam.pan(ev.relative)
	if ev is InputEventMouseButton and ev.pressed:
		if menu=="photo" and ev.button_index in [4,5]:cam.fov=clampf(cam.fov+(-4 if ev.button_index==4 else 4),18.,108.)
		elif ev.button_index==MOUSE_BUTTON_LEFT:hud.click(hud.get_local_mouse_position())
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_RIGHT and menu in ["","photo"]:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if ev.pressed else Input.MOUSE_MODE_VISIBLE
	if not ev.is_pressed() or ev.is_echo():return
	if ev.is_action_pressed("toggle"):
		open("console")
		get_viewport().set_input_as_handled()
		return
	if ev.is_action_pressed("back") and (menu!="" or not ev is InputEventJoypadButton):
		open("" if menu!="" else "pause")
		get_viewport().set_input_as_handled()
		return
	if menu=="console":return
	if ev.is_action_pressed("full"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_WINDOWED else DisplayServer.WINDOW_MODE_WINDOWED)
	if ev.is_action_pressed("hide"):hide_ui=not hide_ui
	if ev.is_action_pressed("screen"):capture()
	if ev.is_action_pressed("photo"):open("photo");return
	if ev.is_action_pressed("menu"):open("garage");return
	if ev.is_action_pressed("bench"):open("debug");return
	if ev.is_action_pressed("map"):open("map");return
	if ev.is_action_pressed("info"):telemetry=not telemetry
	if ev.is_action_pressed("units"):mph=not mph
	if menu=="photo":
		if ev.is_action_pressed("focus"):cam.toggle_focus(cam.position.distance_to(car.position))
		if ev.is_action_pressed("lapse"):climate.hour=fposmod(climate.hour+1.,24.)
		if ev.is_action_pressed("weather"):climate.weather=(climate.weather+1)%5
		return
	if menu!="":hud.handle(ev);return
	if ev.is_action_pressed("quick") and events.active>=0:
		events.clear()
		tell("Испытание отменено")
	if ev.is_action_pressed("respawn"):
		teleport(pair)
		tell("МАШИНА ВОССТАНОВЛЕНА","РЕМОНТ ЗАВЕРШЁН")
	if ev.is_action_pressed("switch") and not car.wrecked:cam.change((cam.mode+1)%4)
	if ev.is_action_pressed("light"):car.lights=not car.lights
	if ev.is_action_pressed("vol"):sound=not sound;tell("Звук включён" if sound else "Звук выключен")
	if ev.is_action_pressed("auto"):car.assist.auto=not car.assist.auto;tell("Автомат" if car.assist.auto else "Ручная КПП","Q / E   ПЕРЕДАЧИ")
	if not car.assist.auto:
		if ev.is_action_pressed("higher"):car.shift(1)
		if ev.is_action_pressed("lower"):car.shift(-1)
func _physics_process(dt:float)->void:
	if not hud or menu!="":return
	h_tick+=1
	if Input.is_action_pressed("rewind") and history.size()>1:
		if not rewinding:
			events.clear()
			traffic.clear()
			car.damage.clear_pieces()
			fx.clear_crash()
		rewinding=true
		var rec:Array=history.pop_back()
		car.place(rec[0],rec[1])
		car.gear=rec[2]
		car.damage.restore(rec[3])
		car.impact=0.
		return
	rewinding=false
	if h_tick%5==0 and not car.wrecked:
		history.append([car.transform,car.linear_velocity,car.gear,car.damage.snapshot()])
		if history.size()>187:history.pop_front()
	pair=net.near(car.position)
	if car.position.y<-.35 or maxf(absf(car.position.x),absf(car.position.z))>2023:
		teleport(pair);return
	car.wet=climate.wet
	car.surface=net.surface(car.position,pair,car.wet)
	if car.wrecked:
		car.input=Vector3.ZERO
		car.hand=false
	elif free_input:
		car.input=Vector3(Input.get_axis("left","right"),Input.get_action_strength("gas"),Input.get_action_strength("brake"))
		car.hand=Input.is_action_pressed("hand")
	if pair!=last_nav:last_nav=pair
	var z:=net.region(car.position)
	if z!=zone_id:
		region_flash=3.5 if zone_id!=-1 else 0.
		zone_id=z
	traffic.update(dt,car,pair,cam,climate.dark)
	if not car.wrecked:events.update(dt)
	autosave+=dt
	if autosave>20:
		autosave=0
		save_game()
func _process(dt:float)->void:
	if leaving or not hud:return
	dt=minf(dt,.14)
	var cockpit:bool=cam.mode==2 and menu not in ["garage","photo"]
	car.damage.cockpit(cockpit)
	if menu=="":
		hud_time+=dt
		delay=maxf(0,delay-dt)
		region_flash=maxf(0,region_flash-dt)
	land.detail(climate.quality==0)
	land.stream(car.position)
	var tunnel:bool=net.roads[pair.x].nodes[pair.y][6]==2
	climate.update(dt if menu=="" else 0.,car,land,tunnel)
	car.animate(minf(dt,.06),climate.dark or tunnel)
	cam.follow(dt,car,menu=="garage")
	events.draw_route(dt)
	fx.update(dt)
	hud.redraw(dt)
func command(input:String)->String:
	var s:=input.to_lower().strip_edges().split(" ",false)
	if s.is_empty():return ""
	var a:=s[1] if s.size()>1 else ""
	match s[0]:
		"cars":
			var names:=[]
			for d in garage:names.append("%d %s"%[d.id+1,d.title])
			return "  ·  ".join(names)
		"car":
			for d in garage:
				if a==str(d.id+1) or a==d.title.to_lower():swap(d.id);return d.title
			return "car 1..10  /  car sirocco"
		"respawn","reset","repair":teleport(pair)
		"tp":
			if not net.poi.has(a):return "tp   "+"   ".join(net.poi.keys())
			var v:Array=net.poi[a]
			teleport(Vector2i(v[0],v[1]))
			if a=="cliffs":car.place(net.pose(v[0],v[1],-2.68,-1))
		"time":
			if not a.is_valid_float():return "time 0..24"
			climate.hour=fposmod(float(a),24.)
		"weather":
			var k:int=climate.settings.data.ids.find(a)
			if k<0:return "clear cloudy rain fog storm"
			climate.weather=k
		"traffic":
			if not a.is_valid_float():return "traffic 0..1"
			traffic.density=clampf(float(a),0,1)
			traffic.clear()
		"speed":speedometer=not speedometer
		"fps":telemetry=not telemetry
		"assist":
			var aliases:={"traction":"tc","stability":"esc","steering":"steer","automatic":"auto"}
			if aliases.has(a):a=aliases[a]
			if s.size()<3 or not car.assist.has(a) or s[2] not in ["on","off"]:return "assist tc|esc|abs|steer|auto|line on|off"
			car.assist[a]=s[2]=="on"
		"paint":
			if a.is_empty() or not (Color.html_is_valid(a) or Color.from_string(a,Color.TRANSPARENT).a>0.):return "paint red  /  paint #3ba1ff"
			kits[current].paint=Color.from_string(a,Color.WHITE).to_html(false)
			car.apply_kit()
		"help":return "cars   car   respawn   tp   time   weather   traffic   speed   fps   assist   paint   reset   help"
		_:return "Неизвестная команда.  help"
	return "OK    "+input
func capture()->void:
	if screenshot_busy:return
	screenshot_busy=true
	var folder:="user://Photos"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	hud.visible=false
	await RenderingServer.frame_post_draw
	var name0:=folder+"/Skylane_%d.png"%int(Time.get_unix_time_from_system())
	var err:=get_viewport().get_texture().get_image().save_png(name0)
	hud.visible=true
	screenshot_busy=false
	if err==OK:
		events.snap()
		tell("Снимок сохранён",ProjectSettings.globalize_path(name0))
	else:tell("Не удалось сохранить фото")
