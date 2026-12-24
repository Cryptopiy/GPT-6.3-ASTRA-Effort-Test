extends Node
var g
var checks:=0
var failed:=0
func verify(ok:bool,what:String):
	checks+=1
	if not ok:
		print("FAIL ",what)
		failed+=1
	else:print("PASS ",what)
func step(n:int):
	for i in n:await get_tree().physics_frame
func action(a:String):
	var e=InputEventAction.new()
	e.action=a
	e.pressed=true
	g._input(e)
func run(game):
	g=game
	var car=g.car
	var ai=g.traffic
	var ev=g.events
	var r=g.road
	await step(12)
	if "--reload" in g.args:
		verify(car.damage>0. and car.wreck.missing.has("MirrorL") and car.wreck.nodes.MirrorR.visible,"saved left-side damage restored")
		verify(g.current==3 and car.cfg.color=="00eecc" and car.cfg.parts[3]==1 and car.cfg.style==1 and g.day.weather==4 and ev.best.size()>=21 and not g.assists.tcs,"restore second process")
		report()
		return
	print("QA solver ",ProjectSettings.get_setting("physics/3d/physics_engine")," step ",Engine.physics_ticks_per_second)
	verify(ai.count>3,"start traffic %d"%ai.count)
	var vehicles={}
	for a in ai.pool:
		if a.on:vehicles[a.k]=true
	for i in [46,6450,9680,4100,3110,6810]:
		g.goto_point(i)
		ai.update(.01,car,g.lens,g.day,true)
		for a in ai.pool:
			if a.on:vehicles[a.k]=true
	verify(vehicles.size()==6,"traffic variants "+str(vehicles))
	g.goto_point(11)
	ai.update(.01,car,g.lens,g.day,true)
	var sample=ai.pool[0]
	sample.i=6
	sample.dir=1
	sample.ahead=r.dirs[6]
	sample.pos=ai.lane(6,1)
	sample.body.position=sample.pos
	ai.decide(sample,car)
	verify(sample.target<11.,"brake approaching player")
	car.teleport(r.home(329),r.bearing(329))
	sample.i=355
	sample.dir=1
	sample.pos=ai.lane(355,1)
	sample.body.position=sample.pos
	sample.v=12.
	await step(140)
	verify(ai.debug_turn>0,"intersection turns %d"%ai.debug_turn)
	var before=ai.collisions
	car.teleport(r.home(11),r.bearing(11))
	sample.dir=1
	sample.ahead=r.dirs[12]
	sample.i=12
	sample.pos=ai.lane(12,1)
	sample.body.position=sample.pos
	sample.v=0.
	car.speed=18
	await step(40)
	verify(ai.collisions>before and car.damage>0,"Jolt impact, traffic recovery count %d; wear %.3f"%[ai.collisions,car.damage])
	g.console("traffic 0")
	g.repair()
	verify(car.damage==0,"repair")
	await impact_checks(car,r)
	for j in 10:
		g.goto_point(13)
		g.open("garage")
		g.select_car(j)
		action("accept")
		Input.action_press("gas")
		await step(162)
		Input.action_release("gas")
		verify(g.current==j and car.speed_kph>18 and car.wheels.size()==4 and car.xyz.distance_to(r.home(13))>3 and car.position.distance_to(car.xyz)<2,"car %s %.1f km/h, heading %.2f"%[car.spec.name,car.speed_kph,car.yaw])
	g.goto_point(11)
	g.select_car(5)
	Input.action_press("gas")
	await step(200)
	Input.action_press("right")
	Input.action_press("hand")
	await step(45)
	verify(car.slip>.035,"drift angle %.2f"%rad_to_deg(car.slip))
	Input.action_release("hand")
	Input.action_release("right")
	Input.action_release("gas")
	var past=car.xyz
	Input.action_press("rewind")
	await step(16)
	verify(g.winding and past.distance_to(car.xyz)>1,"rewind state")
	Input.action_release("rewind")
	await step(3)
	g.goto_point(11)
	Input.action_press("brake")
	await step(75)
	verify(car.gear<0 and car.speed<0,"reverse")
	Input.action_release("brake")
	g.goto_point(250)
	verify(r.surface_at(car.xyz)==1 and r.height(car.xyz)>r.base_height(car.xyz)+2,"elevated concrete bridge")
	for idx in [11,240,9700,9000]:
		print("surface ",idx," ",r.surface_at(r.home(idx)))
	var n=0
	for i in r.total:
		if r.tunnel(i):n+=1
	verify(n>57,"tunnel %.0f m"%(n*4))
	for i in 4:
		action("camera")
		await step(7)
		verify(g.lens.mode==(i+1)%4 and g.lens.position.is_finite(),"camera %d"%g.lens.mode)
	action("console")
	g.ui.submit("car Brio")
	verify(g.menu=="console" and g.current==0,"console by name")
	g.ui.submit("assist auto off")
	action("console")
	action("upgear")
	verify(car.gear==2,"manual upshift")
	action("downgear")
	verify(car.gear==1,"manual downshift")
	for k in ["abs","steer","tcs","esc","auto"]:
		g.console("assist "+k+" off")
		verify(not g.assists[k],"assist "+k)
		g.console("assist "+k+" on")
	for code in ["cars","car 2","fps","speed","speed","tp desert","time 23","traffic 0","respawn","reset","help"]:print(code," => ",g.console(code))
	await step(4)
	verify(g.current==1 and g.fps and g.show_speed and g.day.night and ai.count==0,"console actions")
	for id in r.places:
		g.console("tp "+id)
		verify(car.xyz.distance_to(r.home(r.places[id]))<.23,"tp "+id)
	g.console("time 13")
	g.console("weather rain")
	g.goto_point(1720)
	await step(4)
	verify(g.day.flurry.emitting and not g.day.motes.emitting,"summit snow")
	g.console("weather clear")
	g.goto_point(3560)
	await step(4)
	verify(g.day.flurry.emitting,"arid dust")
	g.goto_point(29)
	Input.action_press("gas")
	await step(470)
	print("gate at ",r.nearest(car.xyz)," speed ",car.speed_kph)
	Input.action_release("gas")
	verify(ev.best.has(ev.list[0].title),"continuous live gate crossing")
	ev.best.clear()
	ev.cooldown.clear()
	g.goto_point(10)
	for state in g.opts.weather:
		g.console("weather "+state)
		await step(6)
		verify(g.day.weather==g.opts.weather.keys().find(state) and g.day.env.fog_density>0 and (g.day.night if state in ["rain","storm"] else not g.day.night),state+" grip %.3f"%car.grip)
	action("worldmap")
	g.ui.map_click(Vector2(299,372)+g.ui.origin,1)
	verify(ev.waypoint>=0 and ev.route.size()>100,"map click and GPS path")
	g.confirm()
	verify(g.menu=="" and ev.waypoint==ev.list[0].a,"event waypoint")
	action("bench")
	for i in range(1,17):
		g.cursor=i
		g.adjust(1)
		g.adjust(-1)
	verify(g.menu=="bench","debug menu")
	g.open("")
	g.console("weather clear")
	g.console("traffic 0")
	for i in ev.list.size():
		var e=ev.list[i]
		g.goto_point(e.a)
		car.speed=24
		car.xyz=e.pos
		car.orient()
		if e.type==3:car.xyz=e.pos+r.dirs[e.a]*4.17
		ev.update(.01)
		if e.type==3:
			for k in 240:
				car.simulate(.01)
				ev.update(.01)
				if ev.active.is_empty():break
		elif e.type==9:
			g.open("photo")
			ev.photo_taken()
			g.open("")
		elif e.type in [1,2,4,5,6,7]:
			if not ev.active.is_empty():
				var checkpoints=ev.gates.duplicate()
				for gate in checkpoints:
					car.xyz=gate
					car.slip=.35
					ev.update(1.8)
		verify(ev.best.has(e.title),"score "+e.title+" = "+str(ev.best.get(e.title,-1)))
	verify(g.current==9 and car.cfg.style==1,"hidden car reward")
	g.goto_point(10)
	g.open("garage")
	g.select_car(3)
	g.tab(1)
	for j in 5:
		g.cursor=j
		g.adjust(1)
	verify(car.cfg.finish==1 and car.cfg.style==1 and car.cfg.stripe==1,"paint, finish, livery and rims")
	g.tab(1)
	var bal=ev.credits
	for j in 6:
		g.cursor=j
		g.adjust(1)
	verify(car.mass<car.spec.mass and bal-ev.credits==12000,"purchase all upgrade slots")
	g.tab(1)
	for j in 8:
		g.cursor=j
		g.adjust(-1)
	verify(car.tuning[7]<0,"eight tuning slots")
	g.open("")
	g.console("paint #00eecc")
	g.console("assist tcs off")
	g.console("weather storm")
	car.bump(19.,-car.right)
	car.sync_view(0.,true,false)
	g.save_state()
	verify(FileAccess.file_exists(g.session_path),"state written")
	for name in ["gas","brake","left","right","hand","camera","garage","rescue","rewind","worldmap","photo"]:
		var keyboard=false
		var controller=false
		for key in InputMap.action_get_events(name):
			if key is InputEventKey:keyboard=true
			if key is InputEventJoypadMotion or key is InputEventJoypadButton:controller=true
		verify(keyboard and controller,"bindings "+name)
	g.open("pause")
	g.confirm()
	verify(g.menu=="","pause/resume")
	report()
func impact_checks(car,r):
	var w=car.wreck
	var fresh=car.snapshot()
	var original=w.nodes.Body.mesh
	car.bump(3.,car.forward)
	verify(car.damage==0.,"parking taps ignored")
	car.bump(17.,car.forward-car.right*.58)
	car.sync_view(0.,true,false)
	var saved=car.snapshot()
	verify(w.state[0]>.45 and w.state[1]<.14 and w.state[5]==0. and w.missing.has("LampFL") and w.nodes.LampFR.visible,"front-left collision only breaks the near lamp")
	verify(w.nodes.Body.mesh!=original and w.nodes.Body.mesh.surface_get_arrays(0)[0]!=original.surface_get_arrays(0)[0],"real vertex displacement")
	verify(w.missing.has("BumperF") and w.effects.count>=2 and w.effects.pieces.size()>2,"detached meshes and impact debris")
	g.day.hour=23.
	g.day.update(.1,car,r,false)
	verify(not g.day.beams[0].visible and g.day.beams[1].visible,"individual headlight failure")
	g.day.hour=14.
	car.bump(17.,-car.forward)
	verify(not w.dead and w.state[5]==0.,"multiple contacts on one tick do not duplicate damage")
	w.tick(.21)
	car.bump(25.,-car.forward+car.right*.45)
	car.sync_view(0.,true,false)
	verify(w.missing.has("Wing") and w.missing.has("LampRR") and w.missing.has("Plate") and w.missing.has("GlassBack"),"rear strike removes rear components")
	car.restore(saved)
	verify(w.nodes.Wing.visible and w.nodes.Plate.visible and not w.nodes.BumperF.visible and w.effects.pieces.is_empty(),"rewind one impact")
	car.restore(fresh)
	verify(w.nodes.Body.mesh==original and w.missing.is_empty() and w.nodes.Hood.visible,"rewind back to clean body")
	car.bump(22.,car.right)
	car.sync_view(0.,false,false)
	verify(w.nodes.MirrorL.visible and not w.nodes.MirrorR.visible and not w.nodes.GlassR.visible and w.nodes.GlassL.visible,"independent side glass and mirrors")
	g.select_car(6)
	verify(car.damage==0. and w.nodes.MirrorR.visible,"no transfer to other vehicles")
	g.select_car(5)
	verify(car.damage>0. and not w.nodes.MirrorR.visible,"garage keeps existing damage")
	g.repair()
	for j in 10:
		g.select_car(j)
		for hit in 4:
			w.tick(.25)
			car.bump(23.,car.forward-car.right*.29)
			car.sync_view(.02,false,false)
			if hit==0:verify(car.damage<.4 and w.front>.6 and w.nodes.Hood.visible,"progressive crush "+car.spec.name)
		car.throttle=1.
		car.simulate(.01)
		verify(w.dead and car.rpm==0. and car.drive_load==0. and not w.nodes.Hood.visible and not w.nodes.WheelFL.visible and w.nodes.Body.visible and w.effects.fumes.size()>0,"total loss "+car.spec.name)
		car.rebuild()
		verify(w.missing.is_empty() and w.nodes.WheelFL.visible and w.nodes.Hood.visible and w.effects.pieces.is_empty() and w.effects.fumes.is_empty() and w.nodes.Body.mesh==w.originals.Body,"rebuild "+car.spec.name)
	g.select_car(5)
	g.goto_point(11)
	await step(8)
	var before=car.xyz
	var pos:Vector3=before+car.forward*(car.spec.length*.49+.23)
	var cell=r.cell(pos)
	var previous=r.objects.get(cell,[]).duplicate()
	r.obstacle(pos,.34)
	car.speed=54.
	r.contact(car)
	r.objects[cell]=previous
	await step(6)
	verify(w.dead and car.damage==1. and w.missing.has("Hood"),"frontal obstacle at 194 km/h")
	Input.action_press("gas")
	await step(96)
	verify(car.speed_kph<.01 and car.rpm==0. and w.dead and not g.history.is_empty(),"wreck stops under full throttle and preserves history")
	Input.action_release("gas")
	Input.action_press("rewind")
	await step(4)
	Input.action_release("rewind")
	await step(3)
	verify(not w.dead and car.damage==0. and w.nodes.Hood.visible and w.effects.pieces.is_empty(),"Z recovers from total loss")
	car.bump(60.,car.forward)
	car.sync_view(0.,false,false)
	action("rescue")
	verify(car.damage==0. and w.nodes.WheelFL.visible and car.rpm>0.,"R repairs a write-off")
func report():
	print("RESULT ",checks," checks, ",failed," failures")
	get_tree().quit(0 if failed==0 else 1)
