extends SceneTree
var host: Linefall
var fail:=0
var jumps:=0
var jump_length:=.0
var text:=""
func _initialize() -> void:run.call_deferred()
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	host.traffic.set_density(0)
	host.message.connect(func(a: String,b: String,_c: Color):text=a+" / "+b)
	host.events.result.connect(func(kind: String,n: float,_pb: bool):
		if kind=="jump":
			jumps+=1
			jump_length=n)
	for k in [6,3,8]:
		host.switch_car(k,host.driver.transform)
		for key: String in ["karst","clay","crest"]:
			await launch(key,28. if k==8 else 31.)
	print("Jump failures ",fail," / ",jumps," scored")
	quit(1 if fail>0 else 0)
func launch(key: String,v: float) -> void:
	var g: RoadEvents.Gate=host.events.entrances[key]
	var car:=host.driver
	var p:=g.frame.translated_local(Vector3(0,.255,25.))
	host.relocate(p)
	car.repair()
	car.teleport(p,-p.basis.z*v)
	var start:=jumps
	var h:=-INF
	var air:=.0
	var top:=.0
	car.accelerator=.28
	text=""
	jump_length=0.
	var worst:=1.
	var lift:=.0
	for i in 417:
		await physics_frame
		var rel:=g.frame.affine_inverse()*car.position
		top=maxf(top,car.speed)
		if rel.z<.0:
			car.accelerator=0
			if lift<=0.:lift=car.speed
		h=maxf(h,rel.y)
		air=maxf(air,car.air_time)
		worst=minf(worst,car.basis.y.y)
		if i>320 and start<jumps and car.contacts>=2:break
	print(car.spec.model," ",key," top speed ",snappedf(top*3.6,.1)," launch ",snappedf(lift*3.6,.1)," height ",snappedf(h,.01)," air ",snappedf(air,.01)," up ",snappedf(worst,.01)," damage ",snappedf(car.damage,.01)," score ",snappedf(jump_length,.1)," notice ",text)
	if jumps==start or jump_length<10 or worst<.3 or car.disabled:fail+=1

