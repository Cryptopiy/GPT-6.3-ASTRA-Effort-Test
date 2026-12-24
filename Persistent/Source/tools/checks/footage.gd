extends SceneTree
# 30 fps game capture. Each shot places a car at its start, then uses the
# normal driving controls. The profile is isolated by Linefall.debug_scripted.
const Pilot=preload("res://scripts/systems/road_pilot.gd")
const CUTS: Array[int]=[75,105,60,120,105,90,90,90,135,90,165,90]
const TITLES:=["Title","Valley","Map","Garage","Sprint","Cockpit","Rain","Drift","Jump","Panels","Test","Coast"]
var game:Linefall
var cam:FollowCam
var h
var view:Card
var pilot:Pilot
var stage:=-1
var step:=0
var t:=0.
var elapsed:=0
var target:=0.
var contact:=false
var hit:=false
var strikes:=0
var slides:=0
var records:=0
var path:=""
var fail:=0
var last_stage:=11
var first_stage:=0
var wall:Transform3D
var jump:Transform3D
var pulse:=.0
var marker:=0.

class Card extends Sheet:
	var title:=false
	var amount:=0.
	var dark:=0.
	func _draw()->void:
		begin_layer()
		if title:
			var x:float=61.-31.*(1.-amount)
			var y:=603.
			draw_texture_rect(MARK,Rect2(x+4,y,116,116),false)
			txt(x+146,y+50,"LINEFALL",102,DEEP,SLANT)
			txt(x+143,y+46,"LINEFALL",102,WHITE,SLANT)
			slant(x+136,y+118,424.,46.,LIME,10.)
			txt(x+139,y+139,"Д О Л И Н А    В Е Т Р О В",23,INK,BLACK,408,CENTER)
		if dark>.001:backdrop(Color(.009,.027,.047,dark))

func _initialize()->void:movie.call_deferred()

func spot(road:int,s:float,model:int,v:float,cruise:float,hr:float,sky:int=0,mode:int=0,lateral:float=0.,density:float=0.)->void:
	var r:=game.atlas.roads[road]
	var pose:=r.at(s,1,lateral,.074)
	setup(pose,model,v,hr,sky,mode,density)
	target=cruise
	if cruise>0:
		pilot=Pilot.new(game.driver,r,s)
		pilot.lane_offset=lateral
		pilot.grip=6.02
		pilot.braking=10.42

func setup(pose:Transform3D,model:int,v:float,hr:float,sky:int,mode:int,density:float)->void:
	game.weather.set_hour(hr)
	game.weather.change_weather(sky)
	game.traffic.current_hour=hr
	game.traffic.set_density(density)
	game.switch_car(model,pose)
	game.repair()
	cam.mode=mode
	game.relocate(pose)
	game.driver.teleport(pose,-pose.basis.z*v)
	game.driver.impact.connect(collision)
	cam.recenter()
	h.speed_ratio=game.driver.rpm/game.driver.spec.redline
	h.map_dist=217.+v*2.98
	h.saved_damage=.0
	h.damage_flash=.0
	h.message_t=0.

func collision(p:Vector3,force:float,damage:float)->void:
	print("IMPACT ",stage," frame ",step," at ",p," severity ",force," loss ",damage)
	hit=true
	strikes+=1

func begin()->void:
	print("SCENE ",stage," ",TITLES[stage]," ",elapsed)
	game.nav.clear()
	pilot=null
	cam.static_view=false
	cam.shake=.0
	h.change("drive")
	h.hint_time=.0
	h.message_t=.0
	h.show_ui=true
	hit=false
	t=0.
	match stage:
		0:
			spot(1,1830.,3,0,0,16.62,0,0,2.21,.0)
			cam.static_view=true
			h.show_ui=false
		1:spot(1,1789.,3,27.,61.,15.32,0,0,2.21,.61)
		2:
			h.change("map")
			h.tab(2)
			var m=h.mapview
			for n:int in m.filtered:
				if m.markers[n].key=="crown":h.select(m.filtered.find(n))
		3:
			h.change("garage")
			h.select(2)
		4:spot(1,112.,5,35.,77.,14.83,0,0,1.65,.0)
		5:spot(0,15957.,3,29.,38.,16.83,0,2,1.85,.27)
		6:
			spot(0,16113.,4,31.,39.,19.24,2,0,1.35,.05)
			game.nav.plot(game.driver.position,game.atlas.roads[0].at(17329.).origin,"Лазурный берег")
		7:
			spot(0,2207.,3,19.64,19.69,16.3)
			pilot.grip=5.5
			marker=2238.
			pulse=.0
		8:
			var g:RoadEvents.Gate=game.events.entrances.karst
			jump=g.frame
			setup(jump.translated_local(Vector3(0,.255,25.)),6,31.,14.46,0,0,.0)
			game.driver.accelerator=.28
		9,10:
			wall=game.places.test_wall
			var v:=21. if stage==9 else 49.
			var pos:=wall.translated_local(Vector3(.0,.069,3.52+v*(.953 if stage==9 else 1.76)))
			setup(pos,3,v,15.87 if stage==9 else 16.76,0,0,0)
			if stage==9:
				cam.static_view=true
				h.show_ui=false
		11:
			spot(0,16268.,9,19.,24.,17.44,0,0,1.85,.0)
			cam.static_view=true
			h.show_ui=false
	h.message_t=.0

func orbit(offset:Vector3,focus:Vector3,zoom:float,pan:float=.0)->void:
	var car:=game.driver
	cam.fov=zoom
	cam.position=car.global_transform*offset
	cam.look_at(car.global_transform*focus)
	cam.position-=cam.basis.x*pan

func compose()->void:
	view.title=stage==0 or stage==11
	view.dark=0.
	view.amount=smoothstep(.0,.217,t)
	if stage==0:view.dark=1.-smoothstep(.0,.2,t)
	if stage==11:view.dark=smoothstep(.741,1.,t)
	view.queue_redraw()
	match stage:
		0:
			var angle:=lerpf(-1.171,-.482,t)
			orbit(Vector3(cos(angle)*6.37,1.63-.59*t,sin(angle)*6.37),Vector3.UP*.65,40.7,.84)
		3:
			cam.orbit_manual=-.131+t*.163
			if step==28:h.select(7)
			if step==54:h.select(5)
			if step==83:h.tab(1)
			if step==99:h.adjust(1)
		9:
			cam.position=wall*Vector3(6.74,2.06+t*1.84,2.914+t*1.674)
			cam.look_at(game.driver.position+Vector3.UP*.592)
			cam.fov=46.
		11:orbit(Vector3(-4.31-2.59*t,1.65+3.17*t,5.34+1.11*t),Vector3.UP*.751,45.,1.23)

func drive()->void:
	if paused:return
	var car:=game.driver
	if pilot:
		if not pilot.pilot(target):
			fail+=1
			pilot=null
			return
		if stage==7:
			if pilot.d>=marker:pulse=.475;marker+=65.
			var slip:=rad_to_deg(atan2(absf(car.lateral_speed),absf(car.forward_speed)+.01))
			if pulse>0:
				pulse-=.01
				car.hand=.87
				car.wheel_input=1.*(.95 if pulse>.274 else -.964)
				car.brake_key=.0
				car.accelerator=.74
				if slip>14.45:pulse=.0
			else:
				car.hand=.0
				if slip>9.:car.accelerator=maxf(.342,car.accelerator)
				if slip>6.5:car.wheel_input=clampf(car.wheel_input-.623,-1.,1.)
			if slip>9.:slides+=1
	if stage==8 and (jump.affine_inverse()*car.position).z<0:car.accelerator=.0

func movie()->void:
	var args:=OS.get_cmdline_user_args()
	contact=args.has("--contact")
	for a in args:
		if a.begins_with("from="):first_stage=int(a.get_slice("=",1))
		if a.begins_with("to="):last_stage=int(a.get_slice("=",1))
	path=OS.get_environment("BASE")+"/tests/"
	game=load("res://scenes/main.tscn").instantiate()
	game.debug_scripted=true
	root.add_child(game)
	cam=game.camera
	h=game.hud
	h.hint_time=0.
	game.weather.cycle=false
	game.weather.weather_auto=false
	game.profile.prefs.music=true
	if args.has("--msaa"):root.msaa_3d=Viewport.MSAA_2X
	game.events.result.connect(func(k:String,value:float,_pb:bool):
		if k=="jump":records+=1
		print("RESULT ",stage," ",k," ",value))
	var layer:=CanvasLayer.new()
	layer.layer=5
	root.add_child(layer)
	view=Card.new()
	layer.add_child(view)
	view.mount(game)
	physics_frame.connect(drive)
	for n in range(first_stage,last_stage+1):
		stage=n
		begin()
		for i in CUTS[stage]:
			step=i
			t=float(i)/(CUTS[stage]-1)
			compose()
			if stage==last_stage and step==CUTS[stage]-5:game.sound.shut_down()
			var shot:=i==11 or i==CUTS[stage]/2 or i==CUTS[stage]-9 or (stage==10 and i in [56,63,82,104]) or (stage==9 and i in [30,38]) or (stage==7 and i==59)
			if contact:RenderingServer.render_loop_enabled=shot
			await process_frame
			elapsed+=1
			if contact and shot:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(path+"shot_%02d_%03d.png"%[n,i])
		print("END ",stage," speed ",snappedf(game.driver.speed*3.6,.01)," damage ",snappedf(game.driver.damage,.001)," parts ",game.driver.shell.lost.size()," location ",game.driver.position," slides ",slides," jump ",records)
		if stage==9 and (not hit or game.driver.disabled or game.driver.shell.lost.size()<=2):fail+=1
		if stage==10 and (not game.driver.disabled or game.driver.shell.lost.size()<23):fail+=1
		if stage==8 and not records:fail+=1
		if stage==7 and slides<8:fail+=1
		if stage==4 and not game.events.active:fail+=1
	physics_frame.disconnect(drive)
	RenderingServer.render_loop_enabled=true
	print("CAPTURE ",elapsed," frames ",strikes," strikes ",slides," slide ticks ",records," jumps "," ERRORS ",fail)
	game.end_slow_motion()
	quit(1 if fail else 0)
