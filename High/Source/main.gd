extends Node3D
const REGIONS=["Коста-Брава","Сьерра Альта","Красный каньон","Долина Оро"]
const SCENIC={"cliffs":313,"ocean":410,"palms":112,"main":899,"village":10940,"mill":8004}
const PLACES=["coast","pass","canyon","valley","bridge","tunnel","jump","loop","dirt","highway"]
const POINTS=[0,2670,7420,10940,452,6240,7688,0,23100,16340]
const SKY=["clear","cloudy","rain","fog","storm"]
const WEATHER=["Ясно","Облачно","Дождь","Туман","Гроза"]
const SURF=["Асфальт","Бетон","Грунт","Гравий","Трава","Песок"]
var world=preload("res://world.gd").new()
var player=preload("res://driver.gd").new()
var weather=preload("res://weather.gd").new()
var cam=Camera3D.new()
var list=[]
var styles=[]
var id=0
var view=0
var heading=0.
var orbit=0.
var cam_snap=true
var mode=""
var race=preload("res://race.gd").new()
var traffic=preload("res://traffic.gd").new()
var events=preload("res://events.gd").new()
var nav=preload("res://navigation.gd").new()
var economy=false
var qa=preload("res://qa.gd").new()
var test=OS.get_environment("DAYBREAK_QA")
var selected=0
var fps=false
var mph=false
var show_speed=true
var density=.8
var best={}
var toast=""
var timer=0.
var save_time=0.
var region=-1
var ui=preload("res://interface.gd").new()
var sound=preload("res://audio.gd").new()
var mark=Vector2.INF
var hide_ui=false
var target=0
var palette=["cbc9c3","ff4c18","f7c439","da1634","9dd84f","28d5c1","3074e7","9b4eff","fc7eaa","efeadf","63788a","272832"]
var file="user://profile.json" if OS.get_environment("DAYBREAK_QA")=="" else "user://test.json"
func _ready():
	preload("res://keys.gd").setup()
	for i in 10:
		var spec=load("res://cars/%s.tres"%i)
		list.append(spec)
		styles.append([spec.paint.to_html(false),0,[0,0,0,0,0,0,0,0]])
	add_child(cam)
	cam.far=2650
	cam.near=.045
	add_child(world)
	world.setup()
	world.dress()
	add_child(nav)
	nav.setup(world)
	add_child(weather)
	weather.setup(world,cam)
	add_child(player)
	player.setup(world)
	player.damage=preload("res://damage.gd").new()
	add_child(player.damage)
	player.damage.setup(player)
	add_child(traffic)
	traffic.setup(self)
	add_child(race)
	race.setup(self)
	events.game=self
	change(0)
	go(0)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.setup(self)
	add_child(sound)
	if DisplayServer.get_name()!="headless":sound.start()
	get_tree().auto_accept_quit=false
	if test=="":restore()
	follow(.016)
	print("READY ",player.position," objects=",world.props.size()," mesh=",world.parts.size()," road=",world.road.size())
	if test=="graphics":preload("res://graphics_check.gd").capture.call_deferred(self)
	elif test=="benchmark":preload("res://graphics_check.gd").perf.call_deferred(self)
	elif test=="shot":capture()
	elif test!="":qa.run(self)
func change(i):
	id=clampi(i,0,9)
	player.spawn(list[id],styles[id])
	cam_snap=true
func go(i):
	if player.damage.severity>0:change(id)
	player.teleport(i)
	traffic.recycle()
	events.cancel()
	world.stream(player.p)
	cam_snap=true
func _physics_process(dt):
	if mode!="":return
	player.damage.tick(dt)
	if player.damage.wreck:return
	player.lamp_mode=weather.daylight<.65 or weather.wet>.35 or (player.n>6288 and player.n<6374)
	if race.active and race.remaining>0:
		race.countdown(dt)
		return
	player.drive(dt,Input.get_action_strength("gas"),Input.get_action_strength("brake"),Input.get_axis("left","right"),Input.is_action_pressed("hand"),weather.wet)
	if player.damage.wreck:return
	if race.active:race.tick(dt)
	else:events.tick(dt)
func follow(dt):
	var v=absf(player.speed)
	var y=player.yaw
	heading=lerp_angle(heading,y,1.-exp(-dt*8.)) if not cam_snap else y
	if mode in ["garage","tune"]:
		player.cockpit.visible=not player.damage.wreck
		var dir=Basis(Vector3.UP,y+orbit+2.32)
		cam.position=player.position+dir.z*(8.12 if id!=8 else 9.1)+Vector3.UP*2.28
		cam.position.y=maxf(cam.position.y,world.height(world.flat(cam.position))+.48)
		cam.fov=46.
		cam.look_at(player.position+Vector3.UP*.76-dir.x*2.04)
		return
	if mode=="photo":
		var vector=Vector3(Input.get_axis("left","right"),Input.get_axis("downshift","upshift"),Input.get_axis("gas","brake"))
		cam.position+=cam.basis*vector*dt*(32 if Input.is_key_pressed(KEY_SHIFT) else 8)
		return
	var damage=player.damage
	if damage.wreck:
		var angle=y+damage.target+orbit+.24*sin(damage.age*.54)
		var eye=player.position+Basis(Vector3.UP,angle).z*5.85+Vector3.UP*2.36
		eye.y=maxf(eye.y,world.height(world.flat(eye))+.55)
		cam.position=eye
		cam.fov=49.
		cam.h_offset=0.
		cam.look_at(player.position+Vector3.UP*.6)
		cam_snap=true
		return
	var look=PI if Input.is_action_pressed("look") else orbit-Input.get_joy_axis(0,JOY_AXIS_RIGHT_X)*2.97
	var b=Basis(Vector3.UP,heading+look)
	var p=player.position
	var roof=player.spec.roof
	var aim=p+Vector3.UP*(1.11+roof*.15)-b.z*5.
	var pos=p+b.z*(8.58+v*.012+roof*.38)+Vector3.UP*(2.1+roof*.69+v*.005)
	pos.y+=player.pitch*-5.8
	aim.y+=player.pitch*4.
	var fov=47.5+v*.237
	player.cockpit.visible=view!=2
	if view==1 or view==2 or view==3:
		var wheel=player.steer_wheel.position
		var eye=[Vector3.ZERO,Vector3(0,wheel.y+.31,-1.19),Vector3(wheel.x,roof-.064,wheel.z+.395),Vector3(0,.47,-2.97)][view]
		pos=player.to_global(eye)
		aim=pos-player.basis.z*10.-Vector3.UP*.975
		fov=81. if view==2 else 72.
	else:
		pos.y=maxf(pos.y,world.height(world.flat(pos))+.66)
	cam.position=pos if cam_snap or view!=0 else cam.position.lerp(pos,1.-exp(-dt*23))
	cam.fov=fov if cam_snap else lerpf(cam.fov,fov,dt*5.)
	cam.look_at(aim)
	cam.h_offset=sin(Time.get_ticks_msec()*.047)*(.075*damage.flash+.035*player.shock+maxf(v-45.,0.)*.00011)
	cam_snap=false
func _process(dt):
	timer=maxf(0,timer-dt)
	nav.update_route(player.p,mark)
	ui.queue_redraw()
	sound.tick(self)
	if mode in ["garage","tune"]:orbit+=dt*.12
	elif mode=="" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):orbit=lerp_angle(orbit,0,1.-exp(-dt*5.))
	if mode=="" and not race.active:
		var r=world.region(player.p)
		if region!=r:
			if region!=-1:notify(REGIONS[r])
			region=r
		if mark.distance_to(player.p)<18:
			notify("Вы у цели")
			mark=Vector2.INF
		save_time+=dt
		if save_time>12 and test=="":
			save_time=0
			save_profile()
	if mode=="":
		weather.tick(dt,player.position)
		if not race.active:traffic.tick(minf(dt,.15))
	world.stream(player.p)
	follow(minf(dt,.09))
func capture():
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("../start.png")
	shutdown()
func notify(s):
	toast=s
	timer=3.
func toggle(name):
	mode="" if mode==name else name
	ui.entry.visible=mode=="console"
	if mode=="console":
		ui.entry.clear()
		ui.entry.grab_focus.call_deferred()
	else:ui.entry.release_focus()
	if mode=="photo":hide_ui=false
	ui.choice=0
	target=world.region(player.p)
	orbit=0.
	cam_snap=true
func _input(e):
	if e is InputEventMouseMotion:
		if mode=="photo":
			cam.rotation.y-=e.relative.x*.004
			cam.rotation.x=clampf(cam.rotation.x-e.relative.y*.004,-1.55,1.55)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):orbit-=e.relative.x*.008
	if e is InputEventMouseButton and e.pressed:
		if mode=="races" and e.button_index==MOUSE_BUTTON_LEFT:
			var mx=e.position.x-ui.size.x*.5
			if mx>=-670 and mx< -20:
				if e.position.y>=220 and e.position.y<620:race.selected=int((e.position.y-220)/80)
				elif e.position.y>=650 and e.position.y<716:race.level=posmod(race.level+(1 if mx> -280 else -1),3)
			elif mx>=230 and mx<650 and e.position.y>750 and e.position.y<831:race.start()
		if mode=="map":
			if e.button_index==MOUSE_BUTTON_LEFT:
				var v=(e.position-ui.size*Vector2(.62,.5))/ui.map_scale
				if absf(v.x)<2048 and absf(v.y)<2048:mark=v
			if e.button_index==MOUSE_BUTTON_RIGHT:mark=Vector2.INF
		if mode=="photo":
			if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:cam.fov=minf(cam.fov+4.,118)
			if e.button_index==MOUSE_BUTTON_WHEEL_UP:cam.fov=maxf(cam.fov-4.,16)
		if mode=="garage" and e.position.x<540 and e.position.y>=195 and e.position.y<725:change(int((e.position.y-195)/53))
	if not (e is InputEventKey or e is InputEventJoypadButton) or not e.pressed or e.is_echo():return
	if race.handle(e):return
	if e.is_action_pressed("console"):
		toggle("console")
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("menu") or (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_B):
		toggle("pause" if mode=="" else "")
		return
	if mode=="console":return
	if e is InputEventKey and e.physical_keycode==KEY_F4 and not e.alt_pressed:
		quality(not economy)
		notify("Экономный режим" if economy else "Высокое качество")
	if e.is_action_pressed("fullscreen"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_WINDOWED else DisplayServer.WINDOW_MODE_WINDOWED)
	if e.is_action_pressed("shot"):
		snap()
		return
	if mode=="photo":
		if e.is_action_pressed("photo"):toggle("")
		if e.is_action_pressed("horn"):hide_ui=not hide_ui
		return
	var accept=e.is_action_pressed("accept") or e.is_action_pressed("hand")
	if mode=="pause" and accept:
		shutdown()
		return
	if e.is_action_pressed("garage"):toggle("garage")
	elif e.is_action_pressed("map") and not (mode!="" and e is InputEventJoypadButton):toggle("map")
	elif e.is_action_pressed("debug") and not (mode!="" and e is InputEventJoypadButton):toggle("debug")
	elif e.is_action_pressed("photo") and mode=="":toggle("photo")
	elif e.is_action_pressed("tune") and (e is InputEventKey or mode==""):toggle("garage" if mode=="tune" else "tune")
	elif mode!="":
		var up=e.is_action_pressed("gas") or e.is_action_pressed("ui_up")
		var down=e.is_action_pressed("brake") or e.is_action_pressed("ui_down")
		var dy=int(down)-int(up)
		var dx=int(e.is_action_pressed("right") or e.is_action_pressed("ui_right"))-int(e.is_action_pressed("left") or e.is_action_pressed("ui_left"))
		var numeric=-1
		if e is InputEventKey and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:numeric=posmod(e.physical_keycode-KEY_1,10)
		if mode=="garage":
			if dy or dx:change(posmod(id+dy+dx,10))
			if numeric>=0:change(numeric)
			if e.is_action_pressed("paint") or e.is_action_pressed("upshift"):styles[id][0]=palette[(palette.find(styles[id][0])+1)%palette.size()]
			if e.is_action_pressed("coat") or e.is_action_pressed("downshift"):styles[id][1]=(int(styles[id][1])+1)%3
			player.style_car(styles[id])
			if accept:toggle("")
		elif mode=="map" and numeric>=0:
			go(POINTS[numeric])
			toggle("")
		elif mode in ["debug","tune"]:
			if dy:ui.choice=posmod(ui.choice+dy,items().size())
			if dx or accept:apply_option(ui.choice,dx,accept)
	else:
		if e.is_action_pressed("reset"):go(player.n)
		if e.is_action_pressed("cam"):
			view=(view+1)%4
			cam_snap=true
		if e.is_action_pressed("units"):mph=not mph
		if e.is_action_pressed("clock"):command("time "+str(fposmod(weather.hour+3,24)))
		if e.is_action_pressed("next_weather"):command("weather "+SKY[(weather.state+1)%5])
		if not player.assist.auto:
			if e.is_action_pressed("upshift"):player.gear=mini(6,player.gear+1)
			if e.is_action_pressed("downshift"):player.gear=maxi(1,player.gear-1)
func items():
	var arr=[]
	if mode=="tune":
		for j in ui.UP.size():
			var v=int(player.tuning[j])
			arr.append([ui.UP[j],["Сток","Спорт","Трек"][v] if j<6 else ["Обычная","Длинная","Скоростная"][v]])
	else:
		arr=[["Перемещение",ui.NAMES[target]],["Машина",list[id].title],["Время","%02d:00"%weather.hour],["Погода",WEATHER[weather.state]],["Трафик","%d %%"%roundi(density*100)]]
		for j in 5:arr.append([ui.AIDS[j],"Вкл" if player.assist.values()[j] else "Выкл"])
		arr+=[["Телеметрия","Вкл" if fps else "Выкл"],["Вернуть на дорогу","Enter"],["Единицы","миль/ч" if mph else "км/ч"],["Настройка авто","Enter"]]
	return arr
func apply_option(i,dx,accept):
	var delta=1 if accept else dx
	if mode=="tune":
		player.tuning[i]=posmod(int(player.tuning[i])+delta,3)
		return
	match i:
		0:
			if accept:
				go(POINTS[target])
				toggle("")
			else:target=posmod(target+dx,10)
		1:change(posmod(id+delta,10))
		2:weather.hour=fposmod(int(weather.hour)+delta,24)
		3:weather.state=posmod(weather.state+delta,5)
		4:density=posmod(roundi(density*10)+delta,11)*.1
		10:fps=not fps
		11:
			go(player.n)
			toggle("")
		12:mph=not mph
		13:toggle("tune")
		_:
			var key=player.assist.keys()[i-5]
			player.assist[key]=not player.assist[key]
	weather.refresh()
func command(s:String)->String:
	var q=s.to_lower().strip_edges().split(" ",false)
	if q.size()==0:return ""
	var arg=q[1] if q.size()>1 else ""
	match q[0]:
		"help":return "cars • car • tp • time • weather • traffic • assist • paint • respawn • reset • speed • fps • units • clear"
		"cars":
			var names=[]
			for i in 10:names.append(str(i+1)+" "+list[i].title)
			return "  /  ".join(names)
		"car":
			for i in 10:
				if arg==str(i+1) or arg==list[i].title.to_lower():
					change(i)
					return list[i].title
			return command("cars")
		"tp":
			if arg in SCENIC:
				go(SCENIC[arg])
				if arg=="ocean":
					player.yaw+=PI
					player.clear()
			elif arg in PLACES:go(POINTS[PLACES.find(arg)])
			else:return " • ".join(PLACES+SCENIC.keys())
		"time":
			if not arg.is_valid_float():return "time 0..24"
			weather.hour=fposmod(float(arg),24.)
		"weather":
			if arg not in SKY:return " • ".join(SKY)
			weather.state=SKY.find(arg)
		"traffic":
			if not arg.is_valid_float():return "traffic 0..1"
			density=clampf(float(arg),0.,1.)
		"assist":
			if q.size()!=3 or not player.assist.has(arg) or q[2] not in ["on","off"]:return "assist tc|abs|esp|steer|auto on|off"
			player.assist[arg]=q[2]=="on"
		"paint":
			var c=Color.from_string(arg,Color.TRANSPARENT)
			if c.a==0:return "paint red / #0099ff"
			styles[id][0]=c.to_html(false)
			player.style_car(styles[id])
		"speed":show_speed=not show_speed
		"fps":fps=not fps
		"units":mph=not mph
		"respawn":go(player.n)
		"reset":go(0)
		"clear":ui.lines.clear()
		_:return "help"
	weather.refresh()
	return "OK"
func snap():
	var before=ui.visible
	ui.visible=false
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	var filename="user://Daybreak_%d.png"%int(Time.get_unix_time_from_system())
	img.save_png(filename)
	ui.visible=before
	notify("Снимок сохранён   •   "+filename.get_file())
func save_profile():
	var f=FileAccess.open(file,FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"id":id,"styles":styles,"x":player.p.x,"z":player.p.y,"yaw":player.yaw,"time":weather.hour,"sky":weather.state,"assist":player.assist,"density":density,"records":best,"mph":mph,"view":view,"fps":fps,"speed":show_speed,"low":economy,"race_track":race.selected,"race_level":race.level}))
func restore():
	if not FileAccess.file_exists(file):return
	var data=JSON.parse_string(FileAccess.get_file_as_string(file))
	if not data is Dictionary or not data.has("styles") or data.styles.size()!=10:return
	race.selected=clampi(int(data.get("race_track",0)),0,race.TRACKS.size()-1)
	race.level=clampi(int(data.get("race_level",1)),0,2)
	styles=data.styles
	change(int(data.id))
	player.p=Vector2(clampf(data.x,-2020,2020),clampf(data.z,-2020,2020))
	player.n=world.closest(player.p)
	player.yaw=data.yaw
	player.clear()
	if world.height(player.p)<0:go(player.n)
	for key in player.assist.keys():player.assist[key]=data.assist.get(key,true)
	density=data.density
	best=data.records
	mph=data.mph
	view=int(data.view)
	fps=data.fps
	show_speed=data.speed
	if data.get("low",false):quality(true)
	weather.hour=data.time
	weather.state=int(data.sky)
	weather.refresh()
	world.stream(player.p)
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():shutdown()
func shutdown():
	if test=="":save_profile()
	sound.stop()
	sound.playback=null
	await get_tree().create_timer(.2).timeout
	get_tree().quit()
func quality(low):
	economy=low
	weather.sun.shadow_enabled=not low
	weather.probe.visible=not low
	weather.env.ssao_enabled=not low
	weather.env.glow_enabled=not low
	weather.refresh()
	get_viewport().scaling_3d_scale=.69 if low else 1.
	world.scale_lod=.54 if low else 1.
	world.last=Vector2.INF
	for k in world.roots.values():k.queue_free()
	world.roots.clear()
