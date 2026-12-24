extends Node3D
const Records=preload("res://scripts/records.gd")
const Commands=preload("res://scripts/commands.gd")
var world=preload("res://scripts/world.gd").new()
var v=preload("res://scripts/vehicle.gd").new()
var cam=preload("res://scripts/drive_cam.gd").new()
var sky=preload("res://scripts/climate.gd").new()
var traffic=preload("res://scripts/traffic.gd").new()
var events=preload("res://scripts/festival.gd").new()
var nav=preload("res://scripts/nav.gd").new()
var audio=preload("res://scripts/soundscape.gd").new()
var free_cam:=Camera3D.new()
var styles:Dictionary={}
var purchases:Dictionary={}
var flock=preload("res://scripts/flock.gd").new()
var ui
var inspector=preload("res://scripts/chassis_view.gd").new()
var overlay:=""
var clock:=0.
var region:=""
var region_time:=0.
var mph:=false
var fps:=false
var telemetry:=false
var speedometer:=true
var saving:=true
var history:Array=[]
var backwards:=false
var recover:=0.
var focus:=6.
var snapshot_pending:=false
var save_timer:=0.
var clean:=false
var qa_runner

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	preload("res://scripts/inputs.gd").bind()
	saving=not "--test" in OS.get_cmdline_user_args()
	for node:Node in [sky,world,v,cam,nav,traffic,events,audio,free_cam,flock]:
		node.process_mode=Node.PROCESS_MODE_PAUSABLE
		add_child(node)
	world.build()
	v.world=world
	cam.vehicle=v
	Records.apply(self,Records.read() if saving else {})
	cam.make_current()
	cam.snap()
	world.update_focus(v.position)
	nav.setup(world,v)
	traffic.setup(world,v)
	var puddles:=preload("res://scripts/road_reflection.gd").new()
	add_child(puddles)
	puddles.setup(self)
	audio.setup(v,world,sky)
	traffic.horn.connect(audio.horn)
	events.setup(world,v,traffic)
	flock.setup(world)
	events.notice.connect(notify)
	var optics:=preload("res://scripts/lens.gd").new()
	add_child(optics)
	optics.setup(self)
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	ui=load("res://scripts/display.gd").new()
	canvas.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.setup(self)
	add_child(inspector)
	inspector.setup(self)
	free_cam.far=3400
	free_cam.near=.055
	free_cam.attributes=CameraAttributesPractical.new()
	print("Ridgeway | ",v.spec.title," @ ",v.position," | ",events.events.size()," challenges, ",traffic.active_count()," moving")
	if "--qa" in OS.get_cmdline_user_args() and ResourceLoader.exists("res://tests/gameplay.gd"):
		var args:=OS.get_cmdline_user_args()
		if not saving and ("views1440" in args or "fps1440" in args):
			qa_runner=preload("res://tests/visual_review.gd").new()
		else:
			qa_runner=load("res://tests/gameplay.gd").new()
		qa_runner.start.call_deferred(self)

func notify(title:String,detail:String="",best:bool=false) -> void:
	if ui!=null:ui.toast(title,detail,best)
	audio.chime(best)

func road_spawn(r:int,i:int) -> Transform3D:
	return events.roadside(world.roads[r],i,world.roads[r].width*.235)

func relocate(t:Transform3D) -> void:
	events.cancel()
	history.clear()
	world.update_focus(t.origin)
	v.reset_at(t)
	cam.snap()
	traffic.reset()
	recover=0.
	if nav.target.is_finite():nav.plan(nav.target)

func repair() -> void:
	history.clear()
	recover=0.
	v.repair()

func respawn() -> void:
	var h:Dictionary=world.nearest(v.position)
	var t:=road_spawn(h.road,h.index)
	if t.basis.z.dot(v.basis.z)<0.:
		t=t.translated_local(Vector3(-world.roads[h.road].width*.47,0,0)).rotated_local(Vector3.UP,PI)
	repair()
	relocate(t)

func teleport(id:String) -> void:
	if not id in world.pois:return
	var near:Dictionary=world.nearest(world.pois[id])
	if id=="highway":
		near={"road":1,"index":0}
	elif id=="festival":near={"road":0,"index":0}
	relocate(road_spawn(near.road,near.index))

func activity(i:int) -> void:
	var e=events.events[i]
	var r=world.roads[e.road]
	var j:=maxi(0,r.km.bsearch(maxf(0,e.start-140)))
	var tr:=road_spawn(e.road,j)
	if e.kind=="jump":tr=events.roadside(r,j)
	relocate(tr)
	nav.plan(e.pos)
	notify(e.label,"К старту   /   "+events.TYPES[e.kind])

func apply_design(index:int) -> bool:
	var d:Dictionary=ui.DESIGNS[index]
	if not purchases.has(d.title):
		if index==3:
			if not "17" in events.best:return false
		elif events.credits>=250:events.credits-=250
		else:return false
		purchases[d.title]=true
	v.configure({"paint":d.paint,"finish":d.finish,"rim_color":d.wheel,"rims":1,"stripes":true,"decal":d.decal})
	audio.chime(true)
	return true

func swap(i:int) -> void:
	styles[str(v.index)]=v.custom.duplicate()
	var at:Transform3D=v.global_transform
	v.select(i,styles.get(str(i),{}))
	relocate(at)
	notify(v.spec.title,"%s   /   %s   /   %d л.с."%[v.spec.tier,v.spec.drive,v.stats(i,v.custom).power])

func _physics_process(dt:float) -> void:
	if get_tree().paused or ui==null:return
	if v.wrecked:
		if events.active>=0:events.cancel()
	else:
		events.run(dt)
	if not v.wrecked and Engine.get_physics_frames()%5==0:
		history.push_back([v.global_transform,v.linear_velocity,v.angular_velocity,v.gear,v.rpm,v._model.damage_model.state,v.frame.snapshot()])
		if history.size()>270:history.pop_front()
	if v.wrecked:return
	if v.position.y<.35 or maxf(absf(v.position.x),absf(v.position.z))>2005:
		respawn()
	elif v.basis.y.y<.13 and v.speed<8.:
		recover+=dt
		if recover>3.:respawn()
	else:recover=0.

func _process(dt:float) -> void:
	if ui==null:return
	ui.tick(dt)
	if backwards:
		if Input.is_action_pressed("rewind") and history.size()>0:
			for i in mini(history.size(),maxi(1,ceili(dt*46))):
				var old=history.pop_back()
				v.global_transform=old[0]
				v.force_update_transform()
				PhysicsServer3D.body_set_state(v.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,v.global_transform)
				v.linear_velocity=old[1]
				v.angular_velocity=old[2]
				v.gear=old[3]
				v.rpm=old[4]
				v.speed=v.linear_velocity.length()*3.6
				v.restore_frame(old[6],old[5])
			cam.snap()
			world.update_focus(v.position)
		else:
			backwards=false
			v.rebase_motion()
			traffic.reset()
			get_tree().paused=false
		return
	if overlay=="photo":
		_fly(dt)
		return
	if not overlay.is_empty():return
	if Input.is_action_pressed("rewind") and history.size()>2:
		backwards=true
		v._model.reset_fx()
		events.cancel()
		get_tree().paused=true
		return
	clock+=dt
	save_timer+=dt
	if saving and save_timer>25:
		save_timer=0.
		Records.save(self)
	sky.run(dt,v.position)
	flock.fly(v.position,dt,sky.night or sky.state=="storm")
	v.wet=sky.wet
	v.night=sky.night
	world.wet=sky.wet
	world.night=sky.night
	world.update_focus(v.position)
	traffic.hour=sky.hour
	traffic.night=sky.night
	var loc:String=world.region(v.position)
	if loc!=region:
		region=loc
		region_time=3.2
	region_time-=dt
	nav.run(dt,events)

func menu(next:String) -> void:
	if backwards:return
	if next==overlay:next=""
	clean=false
	overlay=next
	get_tree().paused=not next.is_empty()
	v.enabled=next.is_empty()
	cam.enabled=v.enabled
	if next=="photo":
		free_cam.transform=cam.transform
		free_cam.fov=cam.fov
		free_cam.make_current()
		focus=free_cam.position.distance_to(v.position)
	else:
		cam.make_current()
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.open(next)
	if next.is_empty() and saving:Records.save(self)

func _fly(dt:float) -> void:
	var move:=Vector3(Input.get_axis("left","right"),Input.get_axis("lower","lift"),Input.get_axis("accelerate","brake"))
	free_cam.translate_object_local(move.limit_length(1.)*dt*(36. if Input.is_action_pressed("fast") else 7.5))
	free_cam.rotation.y+=Input.get_axis("look_right","look_left")*dt
	if Input.get_connected_joypads().size()>0:
		free_cam.rotation.x-=Input.get_joy_axis(Input.get_connected_joypads()[0],JOY_AXIS_RIGHT_Y)*dt
	focus=clampf(focus+Input.get_axis("focus_near","focus_far")*dt*9.,.2,450.)
	free_cam.attributes.dof_blur_far_distance=focus
	free_cam.attributes.dof_blur_near_distance=focus
	free_cam.attributes.dof_blur_amount=.1

func capture() -> void:
	if snapshot_pending or DisplayServer.get_name()=="headless":return
	snapshot_pending=true
	ui.hide()
	await RenderingServer.frame_post_draw
	var pic:=get_viewport().get_texture().get_image()
	var file:="user://RW_"+Time.get_datetime_string_from_system().replace(":","-")+".png"
	var err:=pic.save_png(file)
	ui.show()
	snapshot_pending=false
	if err==OK:
		notify("Снимок сохранён",file.get_file())
		events.snap()
	else:notify("Ошибка записи снимка")

func _input(e:InputEvent) -> void:
	if ui==null or backwards:return
	if e.is_action_pressed("console"):
		menu("console")
		get_viewport().set_input_as_handled()
		return
	if overlay=="console":
		if e.is_action_pressed("back"):menu("")
		return
	if e.is_action_pressed("fullscreen"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e.is_action_pressed("hide_hud"):clean=not clean
	if e.is_action_pressed("xray"):inspector.toggle()
	if e.is_action_pressed("capture") and (e is InputEventKey or overlay=="photo"):capture()
	if overlay=="photo":
		if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			free_cam.rotation.y-=e.relative.x*.004
			free_cam.rotation.x=clampf(free_cam.rotation.x-e.relative.y*.004,-1.54,1.54)
		if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
			free_cam.fov=clampf(free_cam.fov+(3 if e.button_index==5 else -3),9.,104.)
		if e.is_action_pressed("horn"):
			var attr=free_cam.attributes
			attr.dof_blur_far_enabled=not attr.dof_blur_far_enabled
			attr.dof_blur_near_enabled=attr.dof_blur_far_enabled
		if e.is_action_pressed("back") or e.is_action_pressed("photo"):menu("")
		return
	if not overlay.is_empty() and (e.is_action_pressed("back") or e.is_action_pressed("pause")):
		menu("")
		return
	if not overlay.is_empty() and ui.handle(e):return
	for a:String in ["garage","map","photo","debug_panel","pause"]:
		if e.is_action_pressed(a):
			menu(a)
			return
	if not overlay.is_empty():return
	if e.is_action_pressed("respawn"):respawn()
	if e.is_action_pressed("cancel_race"):
		events.cancel()
		nav.stop()
	if e.is_action_pressed("line"):nav.assist=not nav.assist
	if e.is_action_pressed("units"):mph=not mph

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and saving and ui!=null:Records.save(self)
