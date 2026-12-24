extends Node3D
var pool=[]
var w
var game
var rng=RandomNumberGenerator.new()
var intersections={}
var reset_pending=true
var honk=0.
func setup(g):
	game=g
	w=g.world
	rng.seed=417
	for i in 21:
		var o=MeshInstance3D.new()
		o.mesh=w.props[["Park0","Park2","Van","Park3","Hauler","Park1","Taxi","Mini"][i%8]]
		add_child(o)
		o.visible=false
		pool.append({"o":o,"n":0,"s":1,"v":0.,"t":0.,"wait":0.,"lane":0.,"p":Vector2.ZERO,"d":Vector2.ZERO})
	for i in range(3,w.road.size()-3,3):
		var v=w.flat(w.road[i])
		for m in [Vector2(8,0),Vector2(0,8),Vector2(-8,0),Vector2(0,-8)]:
			var other=w.near[w.grid(v+m)]
			if w.rid[other]!=w.rid[i]:
				intersections[i]=true
				break
func recycle():
	for a in pool:a.o.visible=false
	reset_pending=true
func place(a):
	var i=a.n
	var j=w.advance(i,a.s)
	var t=w.tangent(i)*a.s
	var center=w.road[i].lerp(w.road[j],a.t)
	a.d=t
	a.p=w.flat(center)-t.orthogonal()*a.lane
	a.o.position=Vector3(a.p.x,w.height(a.p)+.026,a.p.y)
	a.o.rotation=Vector3(atan2(w.road[j].y-w.road[i].y,2.),atan2(-t.x,-t.y),0)
func spawn(a,index):
	var pl=game.player
	var n=pl.n
	if index>4:
		var angle=rng.randf()*TAU
		n=w.near[w.grid(pl.p+Vector2.from_angle(angle)*rng.randf_range(95,321))]
	var dir=1 if rng.randf()>.5 else -1
	var offset=rng.randi_range(90,202) if not reset_pending else (29+index*34)
	if index%3==2:offset=-offset
	if reset_pending and index==0:dir=-1
	if reset_pending and index==1:dir=1
	a.n=w.advance(n,offset)
	a.s=dir
	a.t=0.
	a.wait=0.
	a.v=15.
	a.lane=w.W[w.rid[a.n]]*.475
	place(a)
	if a.p.distance_to(pl.p)<34 or a.p.distance_to(pl.p)>489:return
	for b in pool:
		if b.o.visible and b.p.distance_to(a.p)<16:return
	a.o.visible=true
func tick(dt):
	honk=maxf(0,honk-dt)
	var pl=game.player
	var count=roundi(game.density*20.*(.6+.4*game.weather.daylight)*[1.,.66,.74,.91][w.region(pl.p)])
	for i in pool.size():
		var a=pool[i]
		if i>=count:
			a.o.visible=false
			continue
		if not a.o.visible:
			spawn(a,i)
			continue
		var distance=a.p.distance_to(pl.p)
		if distance>510:
			a.o.visible=false
			continue
		var r=w.rid[a.n]
		var goal=[23.,17.,28.,21.,18.,14.,13.,12.][r]+float(i%4)
		var bend=a.d.dot(w.tangent(w.advance(a.n,18*a.s))*a.s)
		goal*=clampf(bend*1.38-.32,.43,1.)
		var cross=intersections.has(a.n-a.n%3)
		if cross:goal*=.65
		if a.wait>0:
			a.wait-=dt
			if a.wait<=0:a.o.visible=false
			continue
		var diff=pl.p-a.p
		var ahead=diff.dot(a.d)
		if absf(diff.cross(a.d))<2.14 and ahead>0 and ahead<35:
			goal=minf(goal,maxf(0.,(ahead-6)*.83+pl.vel.dot(a.d)*.53))
			if ahead<9 and a.v>3:honk=.21
		if distance<4.19 and absf(diff.cross(a.d))<1.94 and pl.hit_timer<=0 and not pl.damage.wreck:
			pl.impact(diff.normalized(),maxf(4.,a.v*.5),a.d*a.v)
			a.wait=2.1
			a.v=0.
			honk=.31
		for b in pool:
			if not b.o.visible or a.o==b.o:continue
			var delta=b.p-a.p
			if delta.length_squared()>1600:continue
			var d=delta.dot(a.d)
			if d>0 and absf(delta.cross(a.d))<2.2:
				goal=minf(goal,maxf(0,b.v+(d-11)*.77))
			if cross and w.rid[b.n]<r and delta.length()<19 and d>0:goal=0.
		a.v=move_toward(a.v,goal,dt*(4. if goal>a.v else 12.))
		a.t+=dt*a.v*.5
		while a.t>=1:
			var j=w.advance(a.n,a.s)
			if j==a.n:
				j=w.closest(w.flat(w.road[a.n])+a.d*7.)
				if w.rid[j]==r:
					a.o.visible=false
					break
				a.s=1 if w.tangent(j).dot(a.d)>0 else -1
				a.lane=w.W[w.rid[j]]*.475
			a.n=j
			a.t-=1.
		place(a)
	reset_pending=false
