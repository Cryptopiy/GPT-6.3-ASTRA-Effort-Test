extends SceneTree
const Events=preload("res://scripts/systems/events.gd")
const Bank=preload("res://scripts/world/art_bank.gd")
var atlas:=RoadAtlas.new()
var save:=RoadProfile.new()
var art:=Bank.new()
var events:=Events.new()
var car:=DriveCar.new()
var fails:=0
var total:=0
var seen: Dictionary={}
var score_id:=""
var simulated:=0
var msg:=""
func _initialize() -> void:
	run.call_deferred()
func verify(value: bool,label: String) -> void:
	total+=1
	if not value:
		fails+=1
		print("FAIL / ",label," / ",msg)
func drive(g: Events.Gate,step:=1.248) -> void:
	var e:=g.spec
	events.reset()
	car.contacts=4
	car.speed=48.
	car.lateral_speed=16.5 if e.kind=="drift" else .4
	car.forward_speed=43.
	var r:=atlas.roads[e.road]
	var s:=-2.32
	var n:=0
	var before:=events.finishes
	while s<e.length+4.5:
		var xf:=r.at(g.start_line+s*g.signum,g.signum,1.97)
		car.position=xf.origin
		car.linear_velocity=-xf.basis.z*car.speed
		events.step(step/car.speed,car)
		if events.active and e.kind=="race":
			verify(events.rivals.visible,"Rivals")
		s+=step
		n+=1
	simulated+=n
	if e.kind in events.MULTI:
		verify(events.finishes==before+1,e.key+" finish d="+str(g.signum))
		if events.finishes==before+1:
			if e.kind=="speed":verify(absf(events.last_score-car.speed*3.6)<1.,"Speed measurement")
			if e.kind=="drift":verify(events.last_score>1000,"Drift")
			if e.kind=="race" or e.kind=="lap":verify(absf(events.last_score-e.length/48.)<.08,"Timing")
	verify(save.best.has(e.key),e.key+" record")
	verify(events.can_retry() and events.retry_gate.spec==e and events.retry_gate.signum==g.signum,e.key+" retry direction")
	if events.retry_gate:
		var pose:=events.approach_from(events.retry_gate)
		var back:=r.at(g.start_line-181.*g.signum,g.signum)
		verify(pose.basis.z.dot(back.basis.z)>.97 and pose.origin.distance_to(back.origin)<7.,e.key+" retry location")
	print("Course ",e.key," d=",g.signum," ",msg)
func run() -> void:
	Catalog.boot()
	atlas.read()
	save.initialize(false)
	root.add_child(events)
	events.setup(atlas,save,art)
	events.notice.connect(func(a: String,b: String,_c: Color):msg=a+" / "+b)
	events.result.connect(func(k: String,_v: float,_p: bool):seen[k]=true)
	root.add_child(car)
	car.initialize(3,Catalog.standard(3),false)
	car.freeze=true
	for e in events.specs:
		var g: Events.Gate=events.entrances[e.key]
		if e.kind in events.MULTI or e.kind=="trap":
			drive(g)
		elif e.kind in ["relic","barn","photo"]:
			events.reset()
			car.position=g.frame.origin
			events.step(.01,car)
			if e.kind=="photo":events.take_photo()
			verify(save.photos.has(e.key) or save.collected.has(e.key),e.key)
	for g in events.gates:
		if g.signum<0:drive(g,1.588)
	verify(events.gates.size()==46,"Gate count")
	verify(events.tokens()==8,"Relics")
	verify(save.photos.size()==4,"Panoramas")
	verify(save.collected.lido,"Barn")
	var route:=Navigator.new()
	root.add_child(route)
	route.setup(atlas)
	for id: String in RoadAtlas.POI:
		route.plot(atlas.poi_pose("valley").origin,atlas.poi_pose(id).origin,id)
		verify(route.destination!=null and route.points.size()>=1,"Path "+id)
		var a:=0
		var way:=route.points.duplicate()
		while a<way.size():
			car.position=way[a]
			route.step(.26,car)
			a+=12
		car.position=way[-1]
		route.step(.26,car)
		verify(route.destination==null,"Arrive "+id)
	# Miss the second gate, go far from the course and ensure the run terminates.
	events.reset()
	var g: Events.Gate=events.entrances.sprint
	g.cooldown=0
	car.linear_velocity=-g.frame.basis.z*30.
	for s: float in [-2.,.248]:
		car.position=g.frame.origin-g.frame.basis.z*s
		events.step(.017,car)
	verify(events.active!=null and not events.can_retry(),"Start guarded")
	car.position=atlas.poi_pose("mountain").origin
	for k in 564:events.step(.01,car)
	verify(events.active==null and events.can_retry(),"Off-course")
	for k in 1280:events.step(.01,car)
	verify(not events.can_retry(),"Retry expires")
	var original: float=save.best.ochre
	events.score(events.by_id.ochre,.0)
	verify(save.best.ochre==original,"Do not overwrite better record")
	print("Actions ",events.starts,"/",events.finishes," fixed steps ",simulated," best ",save.best.size()," types ",seen)
	print("TOTAL ",total," ERROR_COUNT ",fails)
	quit(1 if fails>0 else 0)

