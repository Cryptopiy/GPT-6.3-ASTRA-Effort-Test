extends SceneTree
var host: Linefall
var bad:=0
var checks:=0
func verify(ok: bool,title: String) -> void:
	checks+=1
	if not ok:
		bad+=1
		print("FAIL ",title)
func _initialize() -> void:run.call_deferred()
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	host.debug_scripted=true
	root.add_child(host)
	host.traffic.set_density(0.)
	var car:=host.driver
	for id: String in RoadAtlas.POI:
		host.jump_to(id)
		var start:=car.position
		for j in 95:await physics_frame
		print(id," pos ",car.position," drift ",snappedf(car.position.distance_to(start),.01)," contacts ",car.contacts," tilt ",car.basis.y.y," damage ",car.damage)
		verify(car.contacts>=3 and car.basis.y.y>.9 and car.damage==0 and start.distance_to(car.position)<1.87,"Spawn "+id)
	for station: Transform3D in host.places.stations:
		host.relocate(station.translated_local(Vector3(3.77,.19,3.8)))
		for j in 86:await physics_frame
		verify(car.surface==1 and car.contacts==4,"service base")
		car.absorb(Vector3(-.67,.53,-2.19),17.2,Vector3(0.,0.,0.))
		for j in 26:await physics_frame
		verify(car.damage>.1 and host.places.repair_time>0,"servicing with damage")
		for j in 230:await physics_frame
		verify(car.damage==0 and car.shell.damage==0,"real service")
	host.jump_to("ruins")
	for j in 41:await physics_frame
	var start:=car.position
	car.accelerator=.65
	for j in 810:
		await physics_frame
		if start.distance_to(car.position)>40.:break
	print("Gate passage ",car.position," delta ",car.position.distance_to(start)," damage ",car.damage)
	verify(car.damage==0 and start.distance_to(car.position)>=39.,"fort arch")
	print("SITES ",checks-bad,"/",checks)
	quit(int(bad>0))
