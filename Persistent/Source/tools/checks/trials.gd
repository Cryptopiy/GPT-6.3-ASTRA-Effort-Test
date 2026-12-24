extends SceneTree
const Robot=preload("res://scripts/systems/road_pilot.gd")
var host:Linefall
var car:DriveCar
var events:RoadEvents
var failed:=0
var total:=0
var target:EventSpec
var points:=0.
var reached:=0
var started:=false
var longest_slide:=.0
var slip_ticks:=0
var last_gate:=0
var rank:=1

func _initialize() -> void:run.call_deferred()

func completed(kind:String,n:float,_record:bool)->void:
	if target and target.kind==kind and host.profile.best.has(target.key):
		points=n
		rank=events.rivals.place if kind=="race" else 1
func check(i:int,n:int)->void:
	if events.active and events.active==target:
		reached=i
		last_gate=n
func run()->void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.traffic.set_density(0.)
	host.weather.cycle=false
	host.weather.weather_auto=false
	events=host.events
	events.result.connect(completed)
	events.check.connect(check)
	events.started.connect(func(k:String):
		if target and k==target.key:started=true)
	var keys:=OS.get_cmdline_user_args()
	if keys.is_empty():
		keys=PackedStringArray(["red","salt","avalanche","launch","stock","caravan","ochre","ribbon","hairpin","dust","curve","beach","field","mercury","mistral","sprint","summit","shore","fields","rally"])
	for id:String in keys:
		target=events.by_id[id]
		await trial()
	print("LIVE COURSES ",total," FAILED ",failed," RECORDS ",host.profile.best.size()," CREDITS ",host.profile.credits)
	quit(1 if failed else 0)

func trial()->void:
	var r:RoadAtlas.Road=host.atlas.roads[target.road]
	var drifting:=target.kind=="drift"
	var rolling:=target.kind=="trap"
	var start:=target.distance
	var end:=start+target.length
	var d:=maxf(9.,start-(165. if rolling else 107.))
	host.select_car(6 if r.kind>0 else 3)
	host.repair()
	host.relocate(r.at(d,1,.0,.069))
	car=host.driver
	car.accelerator=0.
	car.brake_key=0.
	car.wheel_input=0.
	car.hand=0.
	var robot:=Robot.new(car,r,d)
	started=false
	last_gate=0
	points=.0
	longest_slide=.0
	slip_ticks=0
	reached=0
	for k in 90:await physics_frame
	var pulse:=.0
	var next:=start+20
	var cap:=75. if r.kind==0 else 42.
	if drifting:
		cap=19.7
		robot.grip*=.75
	var spin_sign:=1.
	var time:=0.
	var peak_angle:=0.
	var ticks:=0
	var drift_err:=0.
	while ticks<25000 and robot.d<end+7.:
		await physics_frame
		ticks+=1
		if not robot.pilot(cap):break
		if not drifting or not events.active:continue
		var tangent:=-r.at(robot.d).basis.z
		var curvature:=(-r.at(robot.d+14.).basis.z).dot(r.at(robot.d).basis.x)/14.
		var slide:=rad_to_deg(atan2(absf(car.lateral_speed),absf(car.forward_speed)+.01))
		var err:=(car.position-r.at(robot.d).origin).dot(r.at(robot.d).basis.x)
		drift_err=maxf(drift_err,absf(err))
		peak_angle=maxf(peak_angle,slide)
		if slide>9.:
			slip_ticks+=1
			time+=.01
			longest_slide=maxf(longest_slide,time)
		else:time=0.
		if robot.d>=next and absf(curvature)<.012 and absf(car.linear_velocity.dot(r.at(robot.d).basis.x))<.77 and robot.d<end-26 and car.speed>14 and absf(err)<.64 and slide<6. and absf(car.angular_velocity.y)<.432 and tangent.dot(-car.basis.z)>.95:
			spin_sign=signf(curvature) if absf(curvature)>.0004 else -spin_sign
			pulse=.475
			next=robot.d+64.
		if pulse>0:
			pulse-=.01
			car.hand=.87
			car.wheel_input=spin_sign*(.95 if pulse>.274 else -.964)
			car.brake_key=0.
			car.accelerator=.74
			if slide>14.45:pulse=0.
		else:
			car.hand=.0
			if slide>9.:car.accelerator=maxf(.342,car.accelerator)
			if slide>6.5:car.wheel_input=clampf(car.wheel_input-.623*spin_sign,-1.,1.)
	car.hand=.0
	car.accelerator=.0
	total+=1
	var ok:=points>0. and car.damage<.01 and (rolling or (started and last_gate>0 and reached==last_gate)) and (not drifting or slip_ticks>10)
	print("OK " if ok else "FAIL ",target.key," score ",points," gates ",reached,"/",last_gate," place ",rank," damage ",snappedf(car.damage,.001)," dx ",snappedf(robot.deviation,.01)," peak v ",snappedf(robot.fastest*3.6,.1)," km/h frame ",ticks," end ",snappedf(robot.d,.01),"/",end," slide ",snappedf(slip_ticks*.01,.01)," s peak ",snappedf(peak_angle,.1)," longest ",snappedf(longest_slide,.02))
	if not ok:failed+=1
