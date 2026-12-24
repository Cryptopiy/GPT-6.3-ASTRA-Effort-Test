extends SceneTree
# Integration pass through the original driving physics. No coordinate shortcuts.
func _initialize():
	start.call_deferred()
func start():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.test="autopilot"
	g.file="user://autopilot.json"
	g.mode="test"
	g.change(0)
	g.weather.state=0
	g.weather.refresh()
	g.player.assist={"tc":true,"abs":true,"esp":true,"steer":true,"auto":true}
	g.styles[0][2]=[0,0,0,0,0,0,0,0]
	g.player.style_car(g.styles[0])
	var r=g.race
	var p=g.player
	var dt=1./120.
	for i in 5:
		r.selected=i
		r.level=0
		r.start()
		r.countdown(3.1)
		var retries=0
		var before=0.
		var max_speed=0.
		var slow=0
		for j in 165000:
			var k=int(r.progress)
			var goal=r.flat_at(k+int(4+maxf(0,p.speed)*.24))
			var turn=clampf(p.forward().angle_to(goal-p.p)*4.,-1.,1.)
			var a=absf(g.world.tangent(r.point(k)).angle_to(g.world.tangent(r.point(k+27))))
			var desired=clampf(39.-a*32.,12.,38.)
			if i==3:desired=clampf(29.-a*32.,11.,28.)
			p.drive(dt,clampf((desired-p.speed)*.32,0,1),clampf((p.speed-desired)*.23,0,1),turn,false,0.)
			r.tick(dt)
			max_speed=maxf(max_speed,p.speed*3.6)
			if r.finished:break
			if r.progress<before-4:retries+=1
			slow=slow+1 if p.speed<1. else 0
			if slow>480:
				r.recover()
				slow=0
				retries+=1
			before=r.progress
			if retries>4:break
		print("TRACK ",i+1," finished=",r.finished," gates=",r.checked,"/",r.gates.size()," index=",r.progress," t=",r.elapsed," position=",r.position_in_race," top=",max_speed," resets=",retries)
		r.leave()
	quit()
