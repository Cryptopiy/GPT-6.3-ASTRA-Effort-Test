extends Node3D
var car=preload("res://code/drive.gd").new()
var road=preload("res://code/roads.gd").new()
var world=preload("res://code/world.gd").new()
var day=preload("res://code/day.gd").new()
var lens=preload("res://code/lens.gd").new()
var traffic=preload("res://code/traffic.gd").new()
var events=preload("res://code/events.gd").new()
var mixer=preload("res://code/mixer.gd").new()
var ui=preload("res://code/ui.gd").new()
var opts=preload("res://data/options.tres").values
var fleet:Array=[]
var setups:Array=[]
var current:=5
var assists:Dictionary={"abs":true,"tcs":true,"esc":true,"steer":true,"auto":true,"line":true}
var menu:=""
var args=OS.get_cmdline_user_args()
var frame:=0
var test:=false
var testing:=false
var debug:=false
var fps:=false
var mph:=false
var show_speed:=true
var hidden:=false
var tick:=0
var history:Array=[]
var winding:=false
var timer:=0.
var region:=-1
var message:=""
var msg_time:=0.
var region_time:=0.
var last_save:Dictionary={}
var help_time:=16.
var session_path:="user://tour.dat"
var previous:=""
var paused_time:=false
var capture:=false
var bench_times:Array=[]
var bench_wear:=0.0
var last_usec:=0
var timer_frame:=0
var run_frames:=0
var screen_path:=""
var page:=0
var cursor:=0
var settings:=0
var debug_items=["Маршрут","Автомобиль","Время","Погода","Плотность трафика","ABS","Контроль тяги","Стабилизация","Помощь руления","Автокоробка","Телеметрия","Счётчик FPS","Скорость","Графика","Звук","Часы","Навигация","Починить и вернуть","Прервать заезд","Линия торможения"]
var colors=["c5c6c7","ff5224","f9ce3b","54edb3","19d5de","2777ff","7a3fe2","ff317d","a01732","d3ebec","2a313c","e4a374","58994b"]
var finishes=["Глянец","Матовая","Металлик"]
var rims=["c5cfda","22273a","dfaa4d","eeeeed","fa3d28"]
var pages=["ПАРК","СТИЛЬ","ДЕТАЛИ","ТЮНИНГ"]
var position_index:=0
var selected_event:=0
var pause_list=["Вернуться на дорогу","Гараж","Карта и события","Настройки и тесты","Фоторежим","Восстановить машину","Сохранить и выйти"]
var selected_part:=0
func _ready():
	preload("res://code/keys.gd").configure()
	get_tree().auto_accept_quit=false
	testing=("--qa" in args or "--preview" in args or "--bench" in args)
	if testing:session_path="user://test_run.dat"
	for j in 10:
		var s=load("res://data/%d.tres"%j).values
		fleet.append(s)
		setups.append({"color":s.paint,"rim":"c5cfda","finish":0,"style":0,"stripe":1 if j in [2,4,6,9] else 0,"parts":[0,0,0,0,0,0],"tune":[0.,0.,0.,0.,0.,0.,0.,0.]})
	if not testing or "--reload" in args:load_state()
	add_child(world)
	car.aids=assists
	car.road=road
	add_child(car)
	select_car(current)
	goto_point(11)
	if last_save.has("xyz"):
		var place=last_save.xyz
		if abs(place.x)<2040 and abs(place.z)<2040 and road.height(place)>.38:
			place.y=road.height(place)+.04
			car.teleport(place,last_save.yaw)
	add_child(lens)
	add_child(day)
	day.start(opts)
	var preview=args.find("--preview")
	var sector=args.find("--sector")
	if "--bench" in args and sector>=0 and args.size()>sector+2:
		var place_id=args[sector+1]
		if road.places.has(place_id):goto_point(road.places[place_id])
		day.weather=clampi(int(args[sector+2]),0,4)
		day.hour=16.3 if day.weather==0 else 13.
	if preview>=0:
		var token=args[preview+1]
		if road.places.has(token):goto_point(road.places[token])
		if args.size()>preview+2:day.hour=float(args[preview+2])
		if args.size()>preview+3:day.weather=int(args[preview+3])
		if args.size()>preview+4:lens.mode=int(args[preview+4])
		test=true
	if "--lite" in args or not last_save.get("quality",true):day.set_quality(false)
	world.start(road,car.xyz)
	world.quality(day.quality)
	add_child(traffic)
	traffic.setup(road)
	traffic.update(.01,car,lens,day,true)
	add_child(events)
	events.begin(self)
	add_child(mixer)
	var layer=CanvasLayer.new()
	add_child(layer)
	ui.game=self
	layer.add_child(ui)
	if test and token_for_preview() in ["map","bench","garage","pause","console"]:open(token_for_preview())
	if test and "--car" in args:select_car(int(args[args.find("--car")+1]))
	if "--style" in args:
		setups[current].style=1
		setups[current].stripe=1
		select_car(current)
	if test and "--route" in args:events.navigate(410)
	if test and "--fast" in args:
		car.speed=45
		car.gear=3
	if test and "--impact" in args:
		var j=args.find("--impact")
		car.bump(float(args[j+1]),car.forward*float(args[j+2])+car.right*float(args[j+3]))
		if "--settle" in args:
			car.sync_view(0.,day.night,false)
			for i in 100:
				car.wreck.tick(.02)
				car.wreck.effects.step(.02,car)
	if "--bench" in args:
		run_frames=int(args[args.find("--bench")+1])
		car.speed=30
	if "--qa" in args:call_deferred("qa")
	print("SOLARA READY ",car.spec.name," at ",car.xyz," | road samples ",road.total)
func token_for_preview():return args[args.find("--preview")+1]
func notice(s:String,duration:=2.6):
	message=s
	msg_time=duration
	if mixer.is_inside_tree():mixer.fx("ding",.25)
func select_car(j:int):
	current=posmod(j,10)
	car.equip(fleet[current],setups[current])
	history.clear()
func goto_point(i:int):
	car.teleport(road.home(i),road.bearing(i))
	lens.reset=true
	history.clear()
	if world.r and not world.dummy:world.stream(car.xyz,true)
	if traffic.r:traffic.clear()
	if events.r:events.cancel()
func repair():
	var idx=road.nearest(car.xyz)
	var direction=car.forward.dot(road.dirs[idx])
	goto_point(idx)
	car.rebuild()
	if direction<-.38:car.teleport(road.points[idx]-road.sides[idx]*2.6,road.bearing(idx)+PI)
	notice("Машина восстановлена")
func open(to:String):
	menu=to
	for a in traffic.pool:
		if a.on and to!="":
			a.body.freeze=true
			a.shape.disabled=true
	page=0
	cursor=0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if to!="" else Input.MOUSE_MODE_HIDDEN
	ui.command.visible=to=="console"
	if to=="console":
		ui.command.clear()
		ui.command.grab_focus()
	else:ui.command.release_focus()
	if to!="photo" and lens.photo:lens.studio(false)
	if to=="photo":
		menu=""
		lens.studio(true)
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		
	if to=="garage":lens.reset=true
	car.locked=to!=""
	if to=="":
		if lens.photo:lens.studio(false)
		lens.reset=true
		save_state()
func _physics_process(dt):
	tick+=1
	if menu!="" or lens.photo:
		car.locked=true
		return
	if Input.is_action_pressed("rewind") and (history.size()>0 or winding):
		car.locked=true
		if not winding:
			car.wreck.clear_transients()
			events.cancel()
			traffic.clear()
		winding=true
		for j in 2:
			if history.size():car.restore(history.pop_back())
		return
	if winding:
		car.orient()
		winding=false
	car.locked=false
	car.throttle=Input.get_action_strength("gas")
	car.brake=Input.get_action_strength("brake")
	car.hand=Input.is_action_pressed("hand")
	car.steering_input=Input.get_axis("right","left")
	traffic.update(dt,car,lens,day)
	events.update(dt)
	if tick%2==0 and not car.wreck.dead:
		history.append(car.snapshot())
		if history.size()>520:history.pop_front()
	timer+=dt
	if timer>16:
		timer=0
		save_state()
func _input(e):
	if not is_node_ready():return
	if e.is_action_pressed("fullscreen"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if e.is_action_pressed("console"):
		get_viewport().set_input_as_handled()
		if lens.photo:open("")
		open("" if menu=="console" else "console")
		return
	if menu=="console":
		if e.is_action_pressed("cancel"):open("")
		return
	if e.is_action_pressed("shutter"):
		capture=true
		return
	if lens.photo or menu=="":lens.move_lens(e)
	if lens.photo:
		if e.is_action_pressed("cancel") or e.is_action_pressed("photo"):open("")
		if e.is_action_pressed("focus"):lens.focus=0 if lens.focus>0 else maxf(1,lens.position.distance_to(car.xyz)+2)
		if e.is_action_pressed("hide"):hidden=not hidden
		if e.is_action_pressed("camera"):day.hour=fposmod(day.hour+1,24)
		if e.is_action_pressed("units"):day.weather=(day.weather+1)%5
		return
	if e.is_action_pressed("garage"):
		open("" if menu=="garage" else "garage")
		return
	if e.is_action_pressed("bench") and not (e is InputEventJoypadButton):
		open("" if menu=="bench" else "bench")
		return
	if e.is_action_pressed("worldmap") and (menu=="" or e is InputEventKey):
		open("" if menu=="map" else "map")
		return
	if menu!="":
		if e.is_action_pressed("cancel"):open("")
		elif e is InputEventMouseButton and e.pressed:ui.pick_row(e.position,e.button_index)
		elif e.is_action_pressed("prev"):menu_move(-1)
		elif e.is_action_pressed("next"):menu_move(1)
		elif e.is_action_pressed("dec"):adjust(-1)
		elif e.is_action_pressed("inc"):adjust(1)
		elif e.is_action_pressed("accept"):confirm()
		elif e.is_action_pressed("page"):tab(1)
		elif e.is_action_pressed("previous_page"):tab(-1)
		elif e.is_action_pressed("delete"):events.navigate(-1)
		return
	if e.is_action_pressed("pause_game"):open("pause")
	elif e.is_action_pressed("camera"):lens.change()
	elif e.is_action_pressed("photo"):open("photo")
	elif e.is_action_pressed("rescue"):repair()
	elif e.is_action_pressed("upgear") and not assists.auto:car.shift(1)
	elif e.is_action_pressed("downgear") and not assists.auto:car.shift(-1)
	elif e.is_action_pressed("units"):mph=not mph
	elif e.is_action_pressed("hide"):hidden=not hidden
	elif e.is_action_pressed("quality"):day.set_quality(not day.quality)
	elif e.is_action_pressed("delete"):
		events.cancel()
		notice("Свободная поездка")
func tab(dir:int):
	if menu=="garage":
		page=posmod(page+dir,4)
		cursor=0
	elif menu=="map":
		selected_event=posmod(selected_event+dir,events.list.size())
func menu_move(dir:int):
	match menu:
		"garage":
			if page==0:select_car(current+dir)
			else:cursor=posmod(cursor+dir,[10,5,6,8][page])
		"bench":cursor=posmod(cursor+dir,debug_items.size())
		"pause":cursor=posmod(cursor+dir,pause_list.size())
		"map":tab(dir)
func adjust(dir:int):
	if menu=="map":
		tab(dir)
		return
	if menu=="garage":
		var cfg=setups[current]
		match page:
			0:select_car(current+dir)
			1:
				match cursor:
					0:cfg.color=colors[posmod(colors.find(cfg.color)+dir,colors.size())]
					1:cfg.finish=posmod(cfg.finish+dir,3)
					2:cfg.rim=rims[posmod(rims.find(cfg.rim)+dir,rims.size())]
					3:cfg.style=1-cfg.style
					4:cfg.stripe=1-cfg.get("stripe",0)
				select_car(current)
			2:
				var price=2000
				if cfg.parts[cursor]==1:
					cfg.parts[cursor]=0
					events.credits+=price
				elif events.credits>=price:
					cfg.parts[cursor]=1
					events.credits-=price
				else:notice("Нужно 2 000 CR")
				select_car(current)
			3:cfg.tune[cursor]=snappedf(clampf(cfg.tune[cursor]+dir*.1,-1,1),.1)
	elif menu=="bench":
		match cursor:
			0:position_index=posmod(position_index+dir,road.places.size())
			1:select_car(current+dir)
			2:day.hour=fposmod(day.hour+.5*dir,24)
			3:day.weather=posmod(day.weather+dir,5)
			4:traffic.density=snappedf(clampf(traffic.density+.1*dir,0,1),.1)
			5,6,7,8,9:
				var k=assists.keys()[cursor-5]
				assists[k]=not assists[k]
			10:debug=not debug
			11:fps=not fps
			12:mph=not mph
			13:day.set_quality(not day.quality)
			14:mixer.enabled=not mixer.enabled
			15:paused_time=not paused_time
			16:events.gps_enabled=not events.gps_enabled
			17:repair()
			18:events.cancel()
			19:assists.line=not assists.line
func confirm():
	match menu:
		"garage":
			if page==0:open("")
			else:adjust(1)
		"bench":
			if cursor==0:
				goto_point(road.places.values()[position_index])
				open("")
			else:adjust(1)
		"pause":
			match cursor:
				0:open("")
				1:open("garage")
				2:open("map")
				3:open("bench")
				4:open("photo")
				5:
					repair()
					open("")
				6:
					save_state()
					shutdown()
		"map":
			events.navigate(events.list[selected_event].a)
			open("")
func console(line:String)->String:
	var bits=line.to_lower().strip_edges().split(" ",false)
	if not bits.size():return ""
	var param=bits[1] if bits.size()>1 else ""
	var value=bits[2] if bits.size()>2 else ""
	var reply="Готово"
	match bits[0]:
		"help":return "cars · car 1–10 · tp · respawn · time 0–24 · weather · traffic 0–1 · fps · speed\nassist abs/tcs/esc/steer/auto/line on/off · paint #ff5522 · reset · repair · gps 1–24 · cancel"
		"cars":
			var names=[]
			for j in 10:names.append(str(j+1)+" "+fleet[j].name)
			return "   ".join(names)
		"car":
			for j in 10:
				if param==str(j+1) or param==fleet[j].name.to_lower():
					select_car(j)
					return fleet[j].name+"   /   "+fleet[j].rating
			return "car 1–10"
		"respawn","repair","reset":repair()
		"tp":
			if road.places.has(param):goto_point(road.places[param])
			elif param.is_valid_int() and int(param) in range(1,events.list.size()+1):goto_point(maxi(0,events.list[int(param)-1].a-13))
			else:return "tp "+" | ".join(road.places.keys())+" | 1–24"
		"time":
			if not param.is_valid_float():return "time 0–24"
			day.hour=fposmod(float(param),24)
		"weather":
			if not opts.weather.has(param):return "weather "+" | ".join(opts.weather.keys())
			day.weather=opts.weather.keys().find(param)
		"traffic":
			if not param.is_valid_float():return "traffic 0–1"
			traffic.density=clampf(float(param),0,1)
			if traffic.density==0:traffic.clear()
		"assist":
			param={"stability":"esc","traction":"tcs","steering":"steer","automatic":"auto"}.get(param,param)
			if not assists.has(param) or value not in ["on","off"]:return "assist abs/tcs/esc/steer/auto/line on|off"
			assists[param]=value=="on"
		"paint":
			var c=Color.from_string(param,Color.TRANSPARENT)
			if c.a==0:return "paint #ff5522"
			setups[current].color=c.to_html(false)
			select_car(current)
		"gps":
			if int(param)<1 or int(param)>events.list.size():return "gps 1–24"
			events.navigate(events.list[int(param)-1].a)
		"cancel":events.cancel()
		"fps":fps=not fps
		"speed":show_speed=not show_speed
		"debug":debug=not debug
		_:reply="Нет команды. help"
	return reply
func save_state():
	if not events.r or test:return
	var state={"current":current,"setups":setups,"xyz":car.xyz,"yaw":car.yaw,"hour":day.hour,"weather":day.weather,"settings":assists,"records":events.best,"credits":events.credits,"traffic":traffic.density,"mph":mph,"sound":mixer.enabled,"quality":day.quality,"mode":lens.mode,"gps":events.gps_enabled,"paused":paused_time}
	var out=FileAccess.open(session_path+".next",FileAccess.WRITE)
	if out:
		out.store_var(state)
		out.close()
		var dir=DirAccess.open("user://")
		if FileAccess.file_exists(session_path):dir.rename(session_path,session_path+".bak")
		dir.rename(session_path+".next",session_path)
func load_state():
	for f in [session_path,session_path+".bak"]:
		if not FileAccess.file_exists(f):continue
		var data=FileAccess.open(f,FileAccess.READ).get_var()
		if typeof(data)!=TYPE_DICTIONARY or not data.has_all(["setups","current","settings","xyz","yaw","records","credits","traffic","hour","weather"]) or data.setups.size()!=10:continue
		last_save=data
		current=clampi(data.current,0,9)
		setups=data.setups
		assists.merge(data.settings,true)
		day.hour=data.hour
		day.weather=clampi(data.weather,0,4)
		events.best=data.records
		events.credits=data.credits
		traffic.density=data.traffic
		mph=data.get("mph",false)
		mixer.enabled=data.get("sound",true)
		lens.mode=data.get("mode",0)
		events.gps_enabled=data.get("gps",true)
		paused_time=data.get("paused",false)
		return
func shutdown():
	if not active_exit:
		active_exit=true
		set_process(false)
		set_physics_process(false)
		for p in mixer.bank.values():p.stop()
		mixer.process_mode=Node.PROCESS_MODE_DISABLED
		await get_tree().create_timer(.105,true,false,true).timeout
		var entry=get_tree().current_scene
		if get_viewport() is SubViewport and entry and entry.has_method("finish_capture"):
			entry.call_deferred("finish_capture")
		else:get_tree().quit()
var active_exit:=false
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		save_state()
		shutdown()
func _process(dt):
	frame+=1
	day.update(dt,car,road,car.locked or test or paused_time)
	car.sync_view(dt,day.night,lens.mode==2 and menu!="garage" and not lens.photo and not car.wreck.dead)
	lens.cycle(dt,car,road,menu=="garage")
	mixer.update(dt,self)
	if not world.dummy:
		world.stream(car.xyz)
		world.animate(car.xyz,day.time,day.wet)
	if region!=road.region(car.xyz):
		region=road.region(car.xyz)
		region_time=4.5
	if menu=="":
		help_time-=dt
		region_time-=dt
	msg_time-=dt
	ui.queue_redraw()
	if capture:
		capture=false
		ui.hide()
		await RenderingServer.frame_post_draw
		screen_path="user://Solara_"+Time.get_datetime_string_from_system().replace(":","-")+".png"
		var status=get_viewport().get_texture().get_image().save_png(screen_path)
		ui.show()
		if status==OK:
			notice("Снимок сохранён   /   "+screen_path.get_file())
			events.photo_taken()
	if run_frames>0:
		if car.wreck.total!=bench_wear:
			bench_wear=car.wreck.total
			print("IMPACT ",frame," wear ",bench_wear)
		if frame>4:
			var elapsed=(Time.get_ticks_usec()-last_usec)*.001
			bench_times.append(elapsed)
			print("FRAME ",frame," duration ",elapsed," ms FPS ",Engine.get_frames_per_second()," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		last_usec=Time.get_ticks_usec()
		if frame==run_frames+4:
			bench_times.sort()
			var avg=bench_times.reduce(func(a,b):return a+b)/bench_times.size()
			print("PERF ",get_viewport().get_texture().get_size()," ",RenderingServer.get_current_rendering_method()," mean_ms ",avg," mean_fps ",1000/avg," p95_ms ",bench_times[roundi((bench_times.size()-1)*.95)]," static_bytes ",Performance.get_monitor(Performance.MEMORY_STATIC))
			shutdown()
	if test and frame==3 and "--photo-test" in args:
		open("photo")
		lens.focus=9
		capture=true
	if test and frame==18:
		await RenderingServer.frame_post_draw
		var base=OS.get_executable_path().get_base_dir() if not OS.has_feature("editor") else ProjectSettings.globalize_path("res://..")
		var path=base.path_join("shot"+String(token_for_preview()).get_file()+".png")
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT ",path," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," tris")
		shutdown()
func qa():
	var suite=load("res://code/qa.gd").new()
	add_child(suite)
	suite.run(self)
