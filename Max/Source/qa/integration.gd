extends SceneTree
var game
var failures:=[]
func _initialize():go.call_deferred()
func frames(n:int):
	for i in n:await process_frame
func check(ok:bool,label:String):
	print("OK " if ok else "FAIL ",label)
	if not ok:failures.append(label)
func press(code:Key):
	var k=InputEventKey.new()
	k.physical_keycode=code
	k.keycode=code
	k.pressed=true
	game._input(k)
func go():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(18)
	var g=game
	var c=g.car
	var h=g.hud
	var e=g.events
	var net=g.net
	check(c.grounded==4 and c.surface==0,"spawn and contact")
	var initial=g.traffic.pool[0].body.position
	await frames(51)
	check(g.traffic.active>4 and initial.distance_to(g.traffic.pool[0].body.position)>5,"traffic movement")
	press(KEY_QUOTELEFT)
	await frames(1)
	check(h.console.visible and h.console.has_focus(),"console focus")
	for cmd in ["cars","weather storm","time 23","assist tc off","assist esc off","traffic 0","speed","fps","paint #1c197f","respawn","help","reset","tp alps"]:
		h.submit(cmd)
	check(g.climate.weather==4 and g.climate.hour==23 and not c.assist.tc and not c.assist.esc and g.traffic.density==0 and not g.speedometer and g.telemetry and c.setup.paint=="1c197f" and g.pair.y==2265,"commands")
	press(KEY_ESCAPE)
	await frames(20)
	check(g.traffic.active==0 and c.wet==1 and g.climate.dark and c.lamp.visible,"night wet road and headlamp")
	for w in ["clear","cloudy","rain","fog","storm"]:
		g.command("weather "+w)
		await frames(2)
		print("WEATHER ",w," fog ",g.climate.env.fog_density," grip ",c.grip)
	press(KEY_TAB)
	check(g.menu=="garage","garage opens")
	await frames(2)
	for j in 10:
		press(KEY_DOWN)
		check(c.mesh.size()>=26 and c.mesh.Wheel_FL.position.z<0 and c.mesh.Wheel_FR.position.x>0 and c.mesh.Wheel_RL.position.z>0,"car "+c.spec.title)
	press(KEY_2)
	press(KEY_RIGHT)
	press(KEY_DOWN)
	press(KEY_RIGHT)
	press(KEY_DOWN)
	press(KEY_RIGHT)
	check(c.setup.rim==1 and c.setup.finish==1 and c.mesh.Sport_FL.visible,"paint and wheels")
	press(KEY_3)
	for j in 6:
		press(KEY_RIGHT)
		press(KEY_DOWN)
	check(c.effective.hp>c.spec.hp and c.mass<c.spec.mass,"upgrades")
	press(KEY_4)
	for j in 8:
		press(KEY_RIGHT)
		press(KEY_DOWN)
	check(c.setup.tune[0]==102 and c.setup.tune[5]==105,"tuning")
	press(KEY_TAB)
	await frames(4)
	press(KEY_F2)
	h.row=17
	press(KEY_RIGHT)
	h.row=15
	press(KEY_LEFT)
	check(g.climate.weather==0 and g.current==4,"debug actions")
	press(KEY_F2)
	press(KEY_M)
	h.cursor=Vector2(-1300,600)
	press(KEY_ENTER)
	check(e.route.size()>50,"GPS graph")
	for j in 4:press(KEY_C);await frames(8)
	check(g.cam.mode==0,"four cameras")
	press(KEY_P)
	press(KEY_F)
	press(KEY_G)
	press(KEY_T)
	await frames(2)
	check(g.menu=="photo" and g.cam.focused and paused,"photo freeze, focus, weather and time")
	press(KEY_P)
	g.command("tp valley")
	g.command("car sirocco")
	g.command("weather clear")
	g.command("time 14")
	g.command("assist tc on")
	g.command("assist esc on")
	await frames(9)
	g.save_game()
	var paint0=g.kits[5].paint
	g.kits[5].paint="00ff00"
	g.current=0
	g.climate.weather=3
	var t=g.load_game(true)
	check(g.current==5 and g.climate.weather==0 and g.kits[5].paint==paint0 and g.kits[5].up[0]==1 and t.origin.distance_to(c.position)<1.,"save and restore file")
	e.reset_nav()
	g.free_input=false
	for ix in [0,3,5,9,13,18]:
		var item=e.items[ix]
		var rid=int(item[2])
		g.teleport(Vector2i(rid,item[3]))
		await frames(3)
		var distance=0.
		for k in range(int(item[3]),int(item[4])+2):
			c.position=net.at(rid,k)
			c.speed=32.
			c.linear_velocity=net.heading(rid,k)*32.
			c.grounded=4
			c.slip=.418
			g.pair=Vector2i(rid,k)
			if ix==13:c.position=e.points[ix]
			e.update(.12)
			if ix==18:e.snap()
			distance+=4.
		check(e.best.has(item[1]),"event "+str(item[1])+" "+str(e.best.get(item[1])))
		e.clear()
	g.command("car kite")
	g.command("time 14")
	g.teleport(Vector2i(3,245))
	await frames(3)
	# The ramp is on a bend. Aim at the centre of its actual launch lip.
	var approach=net.pose(3,245)
	var direction=(net.at(3,256,2.68)-approach.origin).normalized()
	approach.basis=Basis.looking_at(direction,Vector3.UP)
	c.place(approach,direction*36.)
	c.input=Vector3(0,.67,0)
	var air=0
	var ramp_clearance=0.
	for j in 120:
		await physics_frame
		if g.pair.x==3 and g.pair.y in range(253,260):ramp_clearance=maxf(ramp_clearance,c.position.y-net.at(3,g.pair.y).y)
		if c.grounded==0:air+=1
	for j in 380:
		await physics_frame
		if c.grounded==0:air+=1
	print("JUMP clearance ",ramp_clearance," ground ",c.grounded," air ",air," pos ",g.pair," best ",e.best)
	check(e.best.has("Карьер") and ramp_clearance>3.6,"jump from ramp")
	g.teleport(Vector2i(0,234))
	c.input=Vector3.ZERO
	await frames(9)
	check(g.land.live.size()<=25,"stream pool")
	print("FINISHED failures ",failures)
	quit(1 if failures.size()>0 else 0)
