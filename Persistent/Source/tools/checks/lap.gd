extends SceneTree
const Car=preload("res://scripts/vehicle/driver.gd")
const Ground=preload("res://scripts/world/ground.gd")
const Track=preload("res://scripts/world/roads.gd")
var host: Node3D
var physics: DriveCar
var atlas:=RoadAtlas.new()
var land:=Ground.new()
var roads:=Track.new()
var verbose:=false
var stats: Dictionary
var stream:=false
var fail:=0
func _initialize() -> void:
	pipe.call_deferred()

func pipe() -> void:
	var args:=OS.get_cmdline_user_args()
	stream=args.has("stream")
	verbose=args.has("verbose")
	host=Node3D.new()
	root.add_child(host)
	Catalog.boot()
	atlas.read()
	host.add_child(land)
	land.setup(atlas,atlas.roads[0].points[0],not stream)
	host.add_child(roads)
	roads.setup(atlas,not stream)
	await physics_frame
	await physics_frame
	if not args.has("skipscan"):
		check_lane()
	if not args.has("scan"):
		await lap(0,3,78.0 if args.has("fast") else 58.0)
	if args.has("all"):
		for j in range(1,atlas.roads.size()):
			await lap(j,6 if atlas.roads[j].kind>0 else 3,52.0)
	print("Lap validation / failures ",fail)
	host.free()
	quit(1 if fail>0 else 0)

func check_lane() -> void:
	var q:=PhysicsRayQueryParameters3D.new()
	q.collision_mask=1
	var space:=host.get_world_3d().direct_space_state
	var count:=0
	var worst:=0.
	var terrain_max:=0.
	var missing:=0
	for r in atlas.roads:
		for k in range(r.num-1):
			for off in [-.79,0.,.79]:
				var p:=r.points[k].lerp(r.points[k+1],.43)+r.side[k].lerp(r.side[k+1],.43)*r.widths[k]*float(off)
				q.from=p+Vector3.UP*.87
				q.to=p+Vector3.DOWN*.56
				var h:=space.intersect_ray(q)
				count+=1
				if h.is_empty():
					missing+=1
				else:
					var miss: float=absf(h.position.y-p.y)
					worst=maxf(miss,worst)
					if miss>.115 or int(h.collider.get_meta("surface",0))<0:
						if missing<8:
							print("ROAD DECK ",r.id," ",k," ",miss," ",p," ",h.position)
						missing+=1
	for x in range(-1900,1900,81):
		for z in range(-1900,1900,73):
			var y:=atlas.height(x,z)
			q.from=Vector3(x,y+3.,z)
			q.to=Vector3(x,y-3.,z)
			var h:=space.intersect_ray(q)
			if not h.is_empty() and int(h.collider.get_meta("surface",0))<0:
				terrain_max=maxf(terrain_max,absf(h.position.y-y))
	print("Ground scan / road probes ",count," mismatches ",missing," max deck delta ",worst," max ground delta ",terrain_max)
	if missing>0:fail+=1

func lap(index: int,car: int,limit: float) -> void:
	var r:=atlas.roads[index]
	physics=Car.new()
	host.add_child(physics)
	physics.initialize(car,Catalog.standard(car),false)
	physics.teleport(r.at(1,1,0,.054))
	for t in 50:await physics_frame
	var d:=1.0
	var worst:=0.0
	var altitude:=0.0
	var speed_max:=0.0
	var airborne:=0.0
	var tick:=0
	var i:=0
	var km:=0
	var before:=Performance.get_monitor(Performance.MEMORY_STATIC)
	var mems: Array=[]
	var nodes_max:=0
	var weak:=0
	while d<r.length-3 and tick<roundi(r.length*7):
		await physics_frame
		tick+=1
		var p:=physics.position
		if stream:
			land.request(p+physics.linear_velocity*.66)
			if tick%3==0:land.pump(1)
		var best:=INF
		var base:=i
		for j in range(maxi(0,base-2),mini(base+7,r.num-1)):
			var a:=r.points[j]
			var seg:=r.points[j+1]-a
			var mult:=clampf((p-a).dot(seg)/seg.length_squared(),0,1)
			var proj:=a+seg*mult
			var dif:=p.distance_squared_to(proj)
			if dif<best:
				best=dif
				i=j
				d=lerpf(r.distances[j],r.distances[j+1],mult)
		var frame:=r.at(d)
		var error:=(p-frame.origin).dot(frame.basis.x)
		var y:=p.y-frame.origin.y
		worst=maxf(worst,absf(error))
		altitude=maxf(altitude,absf(y))
		airborne=maxf(airborne,physics.air_time)
		if tick%100==0 and stream:
			nodes_max=maxi(nodes_max,Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if floori(d/1000.)>km:
			km=floori(d/1000.)
			mems.append(roundi(Performance.get_monitor(Performance.MEMORY_STATIC)/1024.))
			if verbose:print("km ",km," t ",tick*.01," v ",physics.speed*3.6," deviation ",error," up ",y," memory ",mems.back())
		if absf(error)>r.widths[i]-.21 or absf(y)>1.5 or physics.disabled or physics.position.y<0:
			print("OFF ",r.id," s ",d," p ",p," speed ",physics.speed*3.6," err ",error," y ",y," air ",physics.air_time," up ",physics.basis.y)
			break
		var speed:=physics.speed
		speed_max=maxf(speed_max,speed)
		var future:=r.at(d+clampf(speed*.19,2.8,13.5))
		var max_steer:=deg_to_rad(physics.spec.lock_deg)/(1.+.043*speed+.00171*speed*speed)
		var v:=maxf(speed,6.0)
		var vz:=physics.linear_velocity.dot(frame.basis.x)
		var curve:=-future.basis.z.dot(frame.basis.x)/clampf(speed*.19,2.8,13.5)
		var required_accel:=clampf(v*v*curve-error*5.4-vz*3.16,-9.5,9.5)
		var rotd:=-physics.angular_velocity.dot(physics.basis.y)
		var yaw:=required_accel/v
		var beta:=atan2(physics.lateral_speed,v)
		var steer:=atan2(physics.spec.wheelbase*yaw,v)+.101*(yaw-rotd)+required_accel*.00075-beta*.317
		physics.wheel_input=clampf(steer/max_steer,-1,1)
		var cap:=limit
		var bound:=7.4 if r.kind==0 else 5.31
		if r.kind>0:cap=minf(42,cap)
		for ahead_index in range(0,115,4):
			var j:=((i+ahead_index)%(r.num-1)) if r.closed else mini(r.num-1,i+ahead_index)
			var corner:=bound/maxf(.0001,absf(r.curve[j]))
			var brake_dist:=maxf(0,ahead_index*4-speed*.448)
			cap=minf(cap,sqrt(corner+2*6.17*brake_dist))
		physics.accelerator=clampf((cap-speed)*.257,0,1)
		physics.brake_key=clampf((speed-cap)*.408,0,1)
		if speed<1.:weak+=1
		else:weak=0
		if weak>470:
			break
	print("LAP ",r.id," ",snappedf(d,.01),"/",snappedf(r.length,.01)," t ",tick*.01," speed ",snappedf(speed_max*3.6,.1)," max side ",snappedf(worst,.001)," max Y ",snappedf(altitude,.001)," flight ",snappedf(airborne,.01)," damage ",physics.damage," memoryKiB ",mems," nodes ",nodes_max," tiles ",land.max_tiles)
	if d<r.length-4:fail+=1
	physics.free()
	await physics_frame
