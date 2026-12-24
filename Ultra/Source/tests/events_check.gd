extends SceneTree
# Integration of real gate geometry, scoring and rivals. Feed sampled car poses,
# then release an actual rally car under Jolt on the ramp for the airborne test.
# godot --headless --fixed-fps 120 --script tests/events_check.gd
const World := preload("res://scripts/world.gd")
const Vehicle := preload("res://scripts/vehicle.gd")
const Traffic := preload("res://scripts/traffic.gd")
const Festival := preload("res://scripts/festival.gd")
var w := World.new()
var v := Vehicle.new()
var t := Traffic.new()
var f := Festival.new()
var fails := 0
var records := 0
var results := ""
var ticks := 0
var items := {}

func _initialize() -> void:
	call_deferred("run")

func expect(condition: bool, what: String) -> void:
	if not condition:
		fails += 1
		print("FAIL ",what)

func heard(title:String,detail:String,record:bool) -> void:
	if record:
		records += 1
	results = detail
	print(title," · ",detail)

func enter(event: Dictionary, speed: float, reverse: bool = false) -> void:
	f.cooldown = 0.0
	v.global_transform = event.tr
	v.speed = speed
	v.linear_velocity = event.tr.basis.z*(1 if reverse else -1)*speed/3.6
	v.grounded = true
	v.drift_angle = 0.0
	f.run(1.0/120.0)
	if event.kind=="photo":
		if not f.best.has(event.id):
			expect(f.nearby==int(event.id),"photo appears at its own marker")
		f.snap()

func drive(event: Dictionary, speed: float) -> void:
	enter(event,speed)
	if event.kind in ["trap","board","photo","find"]:
		return
	expect(int(event.id)==f.active and f.marker.visible,"entered "+event.label)
	if f.active<0:
		return
	var route := f.route
	var racing: bool = event.kind=="race"
	if racing:
		expect(t.race_progress().size()==2,"rivals on start")
	if event.kind=="trial":
		expect(f.length>=20000 and route[0].distance_to(route[-1])<.01,"loop closes after 20 km or more")
	v.drift_angle = 31.0 if event.kind=="drift" else 0.0
	for k in range(1,route.size()):
		var dt := route[k-1].distance_to(route[k])*3.6/speed
		v.global_position = route[k]
		v.linear_velocity = route[k-1].direction_to(route[k])*speed/3.6
		if racing:
			t.rivals.advance(dt)
		f.run(dt)
		ticks+=1
		if f.active<0:
			break
	expect(f.active<0 and not f.marker.visible,"cleared "+event.label)
	if racing:
		expect(t.race_progress().is_empty() and "из 3" in results,"rivals released and placement announced")

func jump(event: Dictionary) -> void:
	f.cooldown = 0.0
	w.update_focus(event.pos)
	for i in 30:
		await physics_frame
		w.update_focus(event.pos)
	v.freeze = false
	var start: Transform3D = event.tr
	start.origin += start.basis.z*33
	v.reset_at(start)
	v.linear_velocity = -start.basis.z*33
	var altitude := -INF
	var speed := 0.0
	var count := 0
	var launch_point := Vector3.ZERO
	var touch_point := Vector3.ZERO
	for i in 560:
		await physics_frame
		f.run(1.0/120.0)
		var local: Vector3 = event.tr.affine_inverse()*v.global_position
		altitude = maxf(altitude,local.y)
		if f.active>=0 and not v.grounded:
			if count==0:
				launch_point = v.global_position
				speed = v.speed
			count+=1
		if f.best.has(event.id):
			touch_point = v.global_position
			break
	v.freeze = true
	var range_m := Vector2(launch_point.x,launch_point.z).distance_to(Vector2(touch_point.x,touch_point.z))
	print("Ramp: %.1f km/h launch, %.2f m above approach, %.2f s airborne, %.2f m horizontal travel" % [speed, altitude, count/120.0, range_m])
	expect(count>35 and altitude>3 and f.best.has(event.id),"live launch, flight and landing")
	expect(absf(f.best.get(event.id,0)-range_m)<2,"jump measures takeoff to touchdown")
	if f.active!=-1:
		f.cancel()

func run() -> void:
	preload("res://scripts/inputs.gd").bind()
	root.add_child(w)
	w.build()
	v.world = w
	v.enabled = false
	v.visuals = false
	v.freeze = true
	root.add_child(v)
	v.select(6)
	v.global_position = w.roads[0].points[0]
	root.add_child(t)
	t.density = 0.0
	t.setup(w,v)
	root.add_child(f)
	f.notice.connect(heard)
	f.setup(w,v,t)
	expect(f.events.size()==19,"expected 19 events")
	for event in f.events:
		items[event.kind] = event
		if event.kind=="jump":
			await jump(event)
		else:
			drive(event,126)
		expect(f.best.has(event.id) and f.best.get(event.id,0)>0,"score for "+event.label)
		if event.kind in ["find","board"]:
			expect(not event.node.visible,"hidden after discovery")
	print("First passes: %d/%d recorded · %d credits · %d sampled frames"%( [f.best.size(),f.events.size(),f.credits,ticks] ))
	expect(records==f.events.size() and f.credits==records*500,"first awards")
	var old_credits := f.credits
	for kind in ["board","find","photo"]:
		enter(items[kind],120)
	expect(old_credits==f.credits, "revisiting collectibles gives no second award")
	var speed_gate: Dictionary = items.trap
	enter(speed_gate,90)
	expect(f.best.get(speed_gate.id)==126.0,"lower speed keeps record")
	enter(speed_gate,210)
	expect(f.best.get(speed_gate.id)==210.0,"higher speed improves record")
	var timed: Dictionary = items.race
	var old_time := float(f.best.get(timed.id,0))
	drive(timed,81)
	expect(f.best.get(timed.id)==old_time,"slower run keeps record")
	drive(timed,222)
	expect(f.best.get(timed.id)<old_time,"faster run improves record")
	enter(timed,120,true)
	expect(f.active==-1, "no reverse race start")
	enter(timed,120)
	v.global_position += Vector3.UP*125
	f.run(.1)
	expect(f.active==-1 and t.race_progress().is_empty() and "Пропущены" in results,"miss cancels race")
	print("Events check: ",fails," failure(s)")
	quit(int(fails>0))
