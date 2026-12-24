extends SceneTree
func _initialize():call_deferred("trial")
func trial():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.session_path="user://passing.dat"
	g.open("pause")
	var ai=g.traffic
	var r=g.road
	var car=g.car
	car.teleport(r.home(18),r.bearing(18))
	ai.clear()
	var trail=ai.pool[0]
	var lead=ai.pool[1]
	for a in [trail,lead]:
		a.on=true
		a.i=104 if a==lead else 99
		a.dir=1
		a.k=2 if a==lead else 0
		a.ahead=r.dirs[a.i]
		a.pos=ai.lane(a.i,a.dir)
		a.body.position=a.pos
		a.v=16. if a==lead else 25.
		a.target=a.v
		a.body.show()
		a.cool=5.
		a.s=0.
	ai.density=.12
	ai.decide(trail,car)
	var widest=0.
	for i in 720:
		ai.update(.01,car,g.lens,g.day)
		widest=maxf(widest,absf(trail.offset))
	print("Overtake count=",ai.overtakes," max lateral offset=",widest," final lateral offset=",trail.offset," index gain=",trail.i-lead.i)
	var ok=ai.overtakes>0 and widest>4.5 and absf(trail.offset)<.25 and trail.i>lead.i
	quit(0 if ok else 1)
