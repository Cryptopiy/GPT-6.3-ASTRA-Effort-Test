extends RefCounted
var game
var races=preload("res://race_test.gd").new()
func run(g):
	game=g
	if g.test=="damage":damage_checks.call_deferred()
	elif g.test=="competition":races.run(g)
	elif g.test=="verify":checks.call_deferred()
	elif g.test=="loop":loop.call_deferred()
	else:views.call_deferred()
func key(k):
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=true
	game._input(e)
func checks():
	var g=game
	var p=g.player
	var w=g.world
	var dt=1./120.
	key(KEY_TAB)
	print("MENU ",g.mode)
	for i in 10:
		key(KEY_1+i if i<9 else KEY_0)
		g.go(0)
		var zero=-1.
		var maxspeed=0.
		var diff=0.
		for j in 120*62:
			p.drive(dt,1,0,0,false,0)
			maxspeed=maxf(maxspeed,p.speed*3.6)
			diff=maxf(diff,absf(p.roll))
			if p.speed*3.6>=100 and zero<0:zero=j*dt
			if p.p.y<1280:
				p.p=w.flat(w.road[0])-w.tangent(0).orthogonal()*2.5
				p.ground_y=w.height(p.p)
		g.go(0)
		p.vel=p.forward()*(100./3.6)
		var pos=p.p
		for j in 120*10:
			p.drive(dt,0,1,0,false,0)
			if p.speed<.1:break
		print("CAR ",i," ",p.spec.title," parts ",p.car.get_child_count()," wheels ",p.wheels.size()," t100 %.2f vmax %.1f braking %.1f roll %.3f"%[zero,maxspeed,p.p.distance_to(pos),diff])
	key(KEY_TAB)
	key(KEY_F3)
	for cmd in ["cars","car 5","car Vela","paint #9944ac","weather rain","tp pass","time 21","traffic 0.5","assist esp off","speed","fps","respawn","reset"]:
		print("CMD ",cmd," ",g.command(cmd))
	g.save_profile()
	g.change(4)
	g.restore()
	print("RESTORE ",g.id," ",p.paint_mat.albedo_color," ",g.weather.hour," ",g.weather.state," ",g.density," ",p.assist)
	key(KEY_ESCAPE)
	key(KEY_F2)
	g.apply_option(0,1,false)
	g.apply_option(0,0,true)
	print("debug tp ",p.n," mode=",g.mode)
	for j in range(5):
		g.command("weather "+g.SKY[j])
		print(g.SKY[j]," ",g.weather.wet)
	g.go(0)
	g.weather.hour=12
	g.weather.refresh()
	g.traffic.tick(.016)
	var q=g.traffic.pool[0].p
	for j in 240:g.traffic.tick(1./60)
	print("TRAFFIC ",g.traffic.pool[0].p.distance_to(q)," cars ",g.traffic.pool.filter(func(a):return a.o.visible).size())
	for k in [165,409,3745,7244,9244]:
		g.go(k)
		var end={165:180,409:818,3745:5396,7244:7674,9244:10004}[k]
		for i in range(k,end):
			p.p=w.flat(w.road[i])
			p.n=i
			p.speed=35.
			p.vel=w.tangent(i)*35
			p.slip=.24
			g.events.tick(2./35)
		print("SCORE ",k," ",g.best)
	g.go(1590)
	for i in range(1590,13727):
		p.n=i%12118
		p.p=w.flat(w.road[p.n])
		p.vel=w.tangent(p.n)*35
		p.speed=35.
		g.events.tick(2./35)
	print("COMBINED LAP ",g.best)
	g.go(7730)
	p.vel=p.forward()*42
	for j in 360:p.drive(dt,0,0,0,false,0.)
	print("JUMP ",p.landing," ",p.air," ",p.p)
	for road in [0,23100]:
		g.go(road)
		for j in 300:p.drive(dt,1,0,0,false,0.)
		print("traction ",road," surface ",p.surface," speed ",p.speed*3.6)
	g.go(0)
	p.vel=p.forward()*19.
	var peak=0.
	for j in 140:
		p.drive(dt,.04,0,1.,false,0.)
		peak=maxf(peak,absf(p.rate*p.speed)/9.81)
	print("skid ",peak)
	g.toggle("tune")
	for j in 7:g.apply_option(j,1,false)
	print("TUNE ",p.tuning," speed ",p.max_kph())
	g.toggle("")
	key(KEY_C)
	g.follow(.016)
	print("CAMERA ",g.view," ",g.cam.position)
	key(KEY_P)
	print("PHOTO ",g.mode)
	key(KEY_P)
	g.quality(true)
	g.quality(false)
	g.nav.update_route(p.p,w.flat(w.road[7920]))
	print("GPS ",g.nav.route.size()," points ",g.nav.path_length," m")
	print("VERIFIED")
	g.shutdown()
func loop():
	var g=game
	var p=g.player
	var w=g.world
	var dt=1./120.
	g.go(0)
	g.mode="loop"
	var s=0
	var worst=0.
	var max_kph=0.
	var stalls=0
	var ticks=0
	var high=0
	var maxbody=0
	while ticks<210000 and s<12117:
		ticks+=1
		var x=p.p
		var i=s
		var d=INF
		for j in range(s,s+7):
			var e=x.distance_squared_to(w.flat(w.road[j%12118]))
			if e<d:
				d=e
				i=j
		s=i
		var k=s%12118
		var v=p.speed
		var goal=w.flat(w.road[(k+int(4+v*.24))%12118])
		var delta=p.forward().angle_to(goal-x)
		var a=absf(w.tangent(k).angle_to(w.tangent((k+27)%12118)))
		var desired=clampf(34.-a*30.,12.,33.)
		p.drive(dt,clampf((desired-v)*.32,0,1),clampf((v-desired)*.23,0,1),clampf(delta*4.,-1,1),false,0.)
		if ticks%80==0:
			w.stream(p.p)
			high=maxi(high,w.roots.size())
			if ticks%800==0:
				await g.get_tree().process_frame
				maxbody=maxi(maxbody,Performance.get_monitor(Performance.MEMORY_STATIC))
		worst=maxf(worst,sqrt(d))
		max_kph=maxf(max_kph,v*3.6)
		if ticks%12000==0:print("PROGRESS ",s," d=",sqrt(d)," speed=",v," mem=",Performance.get_monitor(Performance.MEMORY_STATIC))
		if d>625 or (ticks>500 and p.vel.length()<.5):
			print("STUCK ",s," dist=",sqrt(d)," at ",p.p)
			stalls+=1
			if stalls>14:break
			s+=10
			g.go(s%12118)
			p.vel=p.forward()*10.
	print("LOOP FINISH ",s," time ",ticks*dt," worst m ",worst," top ",max_kph," resets ",stalls," tiles ",high," static ",maxbody)
	g.shutdown()
func views():
	var g=game
	var times=[]
	for label in g.test.split(","):
		g.toggle("")
		g.view=0
		g.change(0)
		g.command("weather clear")
		g.command("time 16.2")
		g.go(0)
		g.mark=Vector2.INF
		match label:
			"dent","crash","wreck","rear":
				var p=g.player
				g.density=0.
				var side=1. if label=="rear" else -1.
				p.damage.strike(p.forward()*side,22. if label=="dent" else 37.)
				if label=="wreck":p.damage.strike(-p.forward(),33.)
				for i in (100 if label=="wreck" else 32):p.damage.tick(.00833)
				if label!="wreck":g.orbit=.72 if side>0 else 2.45
			"race_menu":key(KEY_G)
			"race_grid","race_go","race_run","race_pause","race_podium":
				g.race.selected=0
				g.race.start()
				if label!="race_grid":
					g.race.countdown(3.2)
				if label=="race_pause":key(KEY_ESCAPE)
				if label=="race_run":
					for i in 435:
						g.player.drive(1./120.,1.,0.,0.,false,0.)
						g.race.tick(1./120.)
					g.cam_snap=true
				if label=="race_podium":
					for i in 416:
						g.player.p=g.race.flat_at(i)
						g.race.tick(.073)
					g.player.teleport(415)
			"rolling":
				g.go(106)
				g.player.vel=g.player.forward()*42.
				g.player.gear=4
				g.player.rpm=5450
			"check":
				g.go(437)
				g.events.active=415
				g.events.checkpoints=[505,605,710]
				g.player.vel=g.player.forward()*31.
				g.player.gear=3
			"storm":
				g.go(144)
				g.command("weather storm")
			"fog":
				g.go(2411)
				g.command("weather fog")
			"garage","debug","map","tune","console","pause":g.toggle(label)
			"inside":g.view=2
			"gps":g.mark=g.world.flat(g.world.road[4130])
			"atlas":
				g.mark=g.world.flat(g.world.road[7825])
				g.toggle("map")
			"low":g.quality(true)
			"bridge":g.go(523)
			"evening":
				g.go(155)
				g.command("time 18")
			"high":
				g.go(2650)
				g.change(6)
			"rain":
				g.command("time 20")
				g.command("weather rain")
				g.go(104)
			"desert":
				g.go(7370)
				g.change(8)
			"valley":
				g.go(10930)
				g.change(5)
			"tunnel":g.go(6301)
			"perf":g.fps=true
		g.cam_snap=true
		g.follow(.04)
		for i in (9 if label=="perf" else (34 if label=="wreck" else 3)):
			var t=Time.get_ticks_msec()
			await RenderingServer.frame_post_draw
			if label=="perf" and i>1:times.append(Time.get_ticks_msec()-t)
		print("VIEW ",label," ",times," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		g.get_viewport().get_texture().get_image().save_png("../"+label+".png")
		if g.race.active:g.race.leave()
	g.shutdown()
func damage_checks():
	var g=game
	var p=g.player
	var d=p.damage
	for i in 10:
		g.change(i)
		g.go(0)
		var f=p.forward()
		var mesh=d.parts.Shell.mesh
		p.vel=f*1.5
		p.impact(-f,2.)
		assert(d.severity==0.)
		p.hit_timer=0.
		p.vel=f*22.
		p.impact(-f,2.)
		assert(d.lost.has("Bumper_F") and not d.lost.has("Bumper_R") and d.parts.Shell.mesh!=mesh)
		assert(d.parts.Shell.mesh.get_aabb().size.z<mesh.get_aabb().size.z)
		p.hit_timer=0.
		p.vel=f*21.
		p.impact(-f,2.)
		assert(d.lost.has("Hood") and d.smoke.emitting and not d.wreck)
		d.strike(-f.orthogonal(),15.)
		assert(d.lost.has("Mirror_L"))
		d.strike(f,36.)
		assert(d.wreck and d.lost.has("Wheel_RR"))
		var pos=p.p
		for t in 150:
			d.tick(.008333)
			p.drive(.008333,1.,0.,0.,false,0.)
		assert(pos==p.p and p.speed==0.)
		print("CRASH ",i," ",p.spec.title," parts ",p.car.get_child_count()," loss ",d.severity," detached ",d.lost.size()," stopped ",p.vel," fx ",d.pieces.size())
		key(KEY_R)
		assert(not d.wreck and d.pieces.is_empty() and d.parts.Wheel_FL.visible and d.severity==0.)
		d.strike(p.forward(),24.)
		assert(d.lost.has("Bumper_R") and not d.lost.has("Bumper_F"))
		for t in 1300:d.tick(.008333)
		assert(d.pieces.is_empty())
	g.go(0)
	# Run the regular contact resolvers, without invoking damage directly.
	var f=p.forward()
	var tree=p.p+f*6.
	var cell=Vector2i(round(tree.x/16),round(tree.y/16))
	var obstacles=g.world.obstacles
	var previous=obstacles.get(cell,[]).duplicate()
	obstacles[cell]=[Vector3(tree.x,tree.y,.4)]
	p.vel=f*32.
	for t in 24:
		p.drive(1./120.,0,0,0,false,0.)
		if d.severity>0:break
	print("PROP ",d.severity," ",d.lost.keys()," ",p.p.distance_to(tree))
	assert(d.severity>40 and d.lost.has("Hood") and p.p.distance_to(tree)>2.)
	obstacles[cell]=previous
	g.go(0)
	g.traffic.tick(.016)
	var a=g.traffic.pool[0]
	a.o.visible=true
	a.p=p.p+f*3.9
	a.d=-f
	a.v=18.
	a.wait=0.
	p.vel=f*33.
	g.traffic.tick(.016)
	print("TRAFFIC HIT ",d.severity," ",d.wreck)
	assert(d.wreck)
	g.go(0)
	g.race.start()
	g.race.countdown(4.)
	d.strike(-p.forward(),24.)
	key(KEY_R)
	assert(d.severity>0.)
	d.strike(-p.forward(),54.)
	key(KEY_R)
	assert(g.race.active and g.race.remaining>0 and d.severity==0.)
	d.strike(-p.forward(),54.)
	key(KEY_ESCAPE)
	assert(not g.race.active and not d.wreck)
	print("DAMAGE VERIFIED ",g.race.active," ",d.severity," ",d.pieces.size())
	g.shutdown()
