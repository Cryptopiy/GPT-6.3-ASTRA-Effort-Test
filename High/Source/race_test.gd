extends RefCounted
var g
var r
var p
var w

var fails=0
func run(game):
	g=game
	r=g.race
	p=g.player
	w=g.world

	checks.call_deferred()
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:fails+=1
func key(k):g.qa.key(k)
func checks():
	g.mark=Vector2(-1500,700)
	key(KEY_G)
	key(KEY_DOWN)
	key(KEY_LEFT)
	check(g.mode=="races" and r.selected==1 and r.level==0,"race selector")
	key(KEY_1)
	key(KEY_ENTER)
	var initial=p.position
	for i in 120:g._physics_process(1./120)
	check(r.active and p.position==initial and r.remaining>1.9 and r.opponents.size()==5,"grid locked")
	key(KEY_ESCAPE)
	var left=r.remaining
	g._physics_process(.5)
	check(r.remaining==left and g.mode=="race_pause","countdown pause")
	key(KEY_ESCAPE)
	r.countdown(3.1)
	for step in 270:g._physics_process(1./120)
	check(r.opponents[4].v>8 and r.opponents[0].s>14,"rival launch")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	check(r.remaining==3. and r.progress==0,"race restart")
	r.countdown(4.)
	var overtakes=0
	var old=6
	var delta=1./120.
	for i in 6000:
		var goal=r.flat_at(int(r.progress)+int(4+p.speed*.25))
		var target=goal-p.p
		var turn=clampf(p.forward().angle_to(target)*4.,-1,1)
		var corner=absf(w.tangent(r.point(int(r.progress))).angle_to(w.tangent(r.point(int(r.progress)+24))))
		var demand=clampf(65.-corner*57.,22.,64.)
		p.drive(delta,clampf((demand-p.speed)*.4,0,1),clampf((p.speed-demand)*.2,0,1),turn,false,0.)
		r.tick(delta)
		if r.position_in_race<old:overtakes+=old-r.position_in_race
		old=r.position_in_race
		if r.finished:break
	print("LIVE FINISH rank=",r.position_in_race," t=",r.elapsed," gates=",r.checked," passed=",overtakes," dist=",r.progress*2)
	check(r.finished and r.standings.size()==6 and r.position_in_race==1 and overtakes>=5,"coastal race from grid with driving model")
	if not r.finished:
		r.leave()
		g.get_tree().quit(1)
		return
	var record=r.best_time()
	g.save_profile()
	key(KEY_ENTER)
	r.countdown(4)
	for i in 4000:
		r.tick(1./60.)
		if r.opponents.all(func(b):return b.time>0):break
	print("RIVAL FINISHES ",r.opponents.map(func(b):return b.time))
	check(r.opponents.all(func(b):return b.time>0) and r.position_in_race==6,"all five rivals can finish independently")
	for j in range(r.finish+1):
		p.p=r.flat_at(j)
		r.tick(.09)
	check(r.finished and r.position_in_race==6 and not r.record_set and r.best_time()==record,"sixth place and previous record")
	key(KEY_ESCAPE)
	check(not r.active and g.mode=="" and g.mark==Vector2(-1500,700) and r.opponents.is_empty(),"free drive resumes")
	g.best.clear()
	g.restore()
	check(is_equal_approx(r.best_time(),record) and r.level==0,"persisted personal best")
	g.traffic.tick(.1)
	check(g.traffic.pool.any(func(b):return b.o.visible),"civilian traffic returns")
	for j in range(1,5):
		g.change([0,1,4,6,8][j])
		key(KEY_G)
		key(KEY_1+j)
		key(KEY_RIGHT)
		key(KEY_ENTER)
		r.countdown(4)
		check(g.traffic.pool.all(func(b):return not b.o.visible),"closed course")
		var first=r.gates[0]
		for k in range(first+6):
			p.p=r.flat_at(k)
			if k>first-10:p.p-=w.tangent(r.point(k)).orthogonal()*(r.width+2.)
			r.tick(.05)
		check(r.checked==0 and r.progress<10,"missed gate recovery")
		key(KEY_R)
		for k in range(r.finish+1):
			p.p=r.flat_at(k)
			r.tick(.064)
			if k==first+8:
				key(KEY_R)
				check(r.checked==1 and int(r.progress)==first,"rejoin from last checkpoint")
				for extra in range(first+1,k+1):
					p.p=r.flat_at(extra)
					r.tick(.03)
		print("ROUTE ",r.selected," ",r.checked,"/",r.gates.size()," progress ",r.progress," t ",r.elapsed," place ",r.position_in_race)
		check(r.finished and r.checked==r.gates.size() and r.standings.size()==6,"finish "+str(j))
		if not r.finished:r.leave()
		else:key(KEY_ESCAPE)
	key(KEY_G)
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	key(KEY_G)
	check(not r.active and g.mode=="","abandon race")
	print("RACE QA COMPLETE failures=",fails)
	g.get_tree().quit(fails)
