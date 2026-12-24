extends SceneTree
var host:Linefall
var dist:=.0
var scored:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func run()->void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.weather.cycle=false
	host.weather.weather_auto=false
	host.traffic.set_density(0.)
	host.events.result.connect(func(kind:String,n:float,_pb:bool):
		if kind=="jump":dist=n)
	var cars:=[3,6,8,5,0,1,2,4,7,9]
	if OS.get_cmdline_user_args().has("quick"):cars=cars.slice(0,4)
	for i:int in cars:
		host.select_car(i)
		for id:String in ["karst","clay","crest"]:
			await test(id)
	host.repair()
	for k in 10:await process_frame
	print("RUNUP goals ",scored," failed ",failed)
	quit(1 if failed else 0)
func test(key:String)->void:
	host.repair()
	host.jump_to(key)
	var car:=host.driver
	var g:RoadEvents.Gate=host.events.entrances[key]
	dist=.0
	car.accelerator=.0
	var delay:=int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().has("delay") else 90
	for j in delay:await physics_frame
	car.accelerator=1.
	var entry:=99.
	var lip:=99.
	var flight:=.0
	var speed:=.0
	var worst:=1.
	for j in 1350:
		await physics_frame
		var p:=g.frame.affine_inverse()*car.position
		if p.z<16 and entry==99.:entry=p.x
		if p.z<0 and lip==99.:
			lip=p.x
			speed=car.speed
			car.accelerator=.0
		flight=maxf(flight,car.air_time)
		worst=minf(worst,car.basis.y.y)
		if dist>0 or p.z<-129. or car.disabled:break
	car.accelerator=.0
	var ok:=dist>4. and worst>.55 and not car.disabled
	if ok:
		var record:float=host.profile.best[key]
		var e:=InputEventAction.new()
		e.action="restart_test"
		e.pressed=true
		host._input(e)
		ok=car.position.distance_to(host.events.approach(key,181.).origin)<.02 and car.damage<.001 and not host.events.can_retry() and host.profile.best[key]==record
	if ok:scored+=1
	else:failed+=1
	print("PASS " if ok else "FAIL ",car.spec.model," ",key," entry %.2f lip %.2f air %.2f up %.2f speed %.1f damage %.2f score %.1f"%[entry,lip,flight,worst,speed*3.6,car.damage,dist])
