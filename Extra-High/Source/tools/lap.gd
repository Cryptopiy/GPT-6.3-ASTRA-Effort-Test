extends SceneTree
var road
var car
var world
var fails=0
var tick=0
var travelled=0
var high=0.
var start=0
var max_err=0.
var max_jump=0.
var store=0.
var request=0
var recover=0
var off=0
var stage=-1
var moves=0
var begin=0
var jump=0
var peak=0
func _initialize():
	road=preload("res://code/roads.gd").new()
	world=preload("res://code/world.gd").new()
	root.add_child(world)
	world.r=road
	world.dummy=true
	world.assets=JSON.parse_string(FileAccess.get_file_as_string("res://data/palette.json"))
	world.load_props()
	car=preload("res://code/drive.gd").new()
	car.aids={"abs":true,"tcs":true,"steer":true,"esc":true,"auto":true}
	car.equip(load("res://data/5.tres").values,{"parts":[0,0,0,0,0,0],"tune":[0,0,0,0,0,0,0,0]})
	car.road=road
	car.teleport(road.home(0),road.bearing(0))
	start=Time.get_ticks_msec()
	start_tests()
func start_tests():
	var highest=0.
	var dest=0
	for j in road.total:
		var i=road.nearest(road.points[j])
		var error=absf(road.height(road.points[j])-road.points[j].y)
		if error>highest:
			dest=j
			highest=error
		if j==road.first[j] and road.route(0,j).size()==0:
			print("DISCONNECTED ",j)
	print("height delta ",highest," at ",dest)
	begin=Performance.get_monitor(Performance.MEMORY_STATIC)
func _process(delta):
	for iter in 125:
		var i=travelled%road.loop_end
		var shortest=car.xyz.distance_to(road.home(i))
		for step in range(1,7):
			var k=(i+step)%road.loop_end
			var test=car.xyz.distance_to(road.home(k))
			if test<shortest:
				shortest=test
				travelled=travelled+step
				break
		i=travelled%road.loop_end
		var v=car.speed
		var lookahead=int(clampf(3+v*.118,3,13))
		var point=road.home((i+lookahead)%road.loop_end)
		var aim=point-car.xyz
		var angle=wrapf(atan2(-aim.x,-aim.z)-car.yaw,-PI,PI)
		var accel=car.spec.grip*9.1
		var desired=90.
		for n in range(0,33,3):
			var p=(i+n)%road.loop_end
			var curvature=road.dirs[p].angle_to(road.dirs[(p+5)%road.loop_end])/20.
			desired=minf(desired,sqrt(accel/maxf(.001,curvature)+maxf(0,n-3)*73))
		var rad=atan2(2*car.spec.wb*sin(angle),maxf(aim.length(),.5))
		var limit=deg_to_rad(car.spec.lock)/(1+.0027*v*v)
		car.steering_input=clampf(rad/limit,-1,1)
		car.throttle=clampf((desired-v)*.71,0,1)
		car.brake=clampf((v-desired)*.85,0,1)
		var pos=car.xyz
		car.simulate(.01)
		if car.xyz.distance_to(pos)>2.4:
			print("DISCONTINUITY ",i,car.xyz,pos)
			jump+=1
		if shortest>10 or (tick>400 and v<1):
			print("OFF ",i," speed ",v," dist ",shortest," ",car.xyz," target ",road.home(i))
			car.teleport(road.home((i+6)%road.loop_end),road.bearing((i+6)%road.loop_end))
			car.speed=14.
			travelled+=6
			recover+=1
			if recover>25:return true
		max_err=maxf(max_err,shortest)
		high=maxf(high,car.speed_kph)
		max_jump=maxf(max_jump,absf(car.xyz.y-road.height(car.xyz)))
		if car.surface in [4,5]:off+=1
		tick+=1
		if travelled>=road.loop_end:
			print("LAP time s ",tick*.01," km/h peak ",high," maximum lane sample error ",max_err," height delta ",max_jump," rewinds ",recover," discontinuities ",jump," offroad ticks ",off," jobs ",world.jobs.size()," published ",world.tile_count," tiles ",world.live.size()," mem start ",begin," end ",Performance.get_monitor(Performance.MEMORY_STATIC)," wall ms ",Time.get_ticks_msec()-start)
			car.free()
			return true
	world.stream(car.xyz)
	return tick>140000
